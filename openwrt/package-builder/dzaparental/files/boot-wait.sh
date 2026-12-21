#!/bin/sh
# dzaparental 6.0 — penunda boot: tunggu IP LAN naik + DHCP/DNS
# utama siap, baru terapkan filter (saklar nyala) atau bersihkan
# sisa DNS lama (saklar mati). Selama menunggu tidak menyentuh
# nft/iptables/uci/dnsmasq sama sekali, jadi boot/LuCI/ping LAN
# tidak bisa diganggu dzaparental. Batas tunggu 300 detik: sesudah
# itu tetap jalan agar filter tidak hilang selamanya bila LAN
# memang tidak naik.
. /usr/lib/dzaparental/common.sh
tok="$1"
waited=0
while :; do
	# Token diganti waiter/start lain atau sudah diterapkan manual:
	# berhenti diam-diam, jangan restart berantai.
	[ "$(cat /tmp/parental.boot.waiter 2>/dev/null)" = "$tok" ] || exit 0
	[ -e /tmp/parental.boot.applied ] && exit 0
	dz_sync_config
	. "$DZ_CONF"
	if dz_lan_ready "${LAN_IF:-br-lan}"; then
		# Jeda menetap singkat sesudah LAN/DHCP naik.
		sleep "${DZ_BOOT_SETTLE:-10}"
		[ "$(cat /tmp/parental.boot.waiter 2>/dev/null)" = "$tok" ] || exit 0
		[ -e /tmp/parental.boot.applied ] && exit 0
		break
	fi
	[ "$waited" -ge "${DZ_BOOT_MAX:-300}" ] && break
	sleep "${DZ_BOOT_POLL:-5}"
	waited=$((waited + ${DZ_BOOT_POLL:-5}))
done
rm -f /tmp/parental.boot.waiter
dz_sync_config
. "$DZ_CONF"
if [ "${PARENTAL:-0}" = 1 ]; then
	logger -t parental "boot: LAN/DHCP siap, menerapkan filter dzaparental"
	"${DZ_INIT:-/etc/init.d/dzaparental}" restart >/dev/null 2>&1
else
	# Saklar mati: hanya bersihkan sisa pengarahan DNS versi lama
	# sekarang sesudah LAN siap (idempoten, bersih = tanpa commit).
	dz_restore_main_dns
	dz_clean_main_dns off
	: > /tmp/parental.boot.applied
fi
exit 0
