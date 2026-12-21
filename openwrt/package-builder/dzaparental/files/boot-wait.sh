#!/bin/sh
# dzaparental 6.3 — penunda resume (hotplug LAN ifup): tunggu IP LAN naik + DHCP/DNS
# utama siap, baru terapkan filter (saklar nyala) atau bersihkan
# sisa DNS lama (saklar mati). Selama menunggu tidak menyentuh
# nft/iptables/uci/dnsmasq sama sekali, jadi boot/LuCI/ping LAN
# tidak bisa diganggu dzaparental.
# 6.2: waiter INERT sampai LAN siap, TANPA batas waktu paksa.
# Dulu sesudah 300 detik waiter tetap menerapkan filter walau LAN
# tidak pernah naik (foto HDMI Farid: Ethernet link down sebelum
# procd ubus, ping/LuCI mati) — menerapkan filter/DNS di keadaan
# LAN mati hanya menambah churn dan tidak menolong apa pun.
# Sekarang waiter menunggu terus (poll ringan) sampai LAN/DHCP
# benar-benar siap, token diganti, atau sudah diterapkan manual.
# Filter tidak hilang: begitu LAN naik, filter langsung diterapkan.
. /usr/lib/dzaparental/common.sh
tok="$1"
# 6.2: sinkron konfigurasi SEKALI sebelum menunggu. Selama poll
# waiter tidak menulis apa pun (dulu dz_sync_config jalan tiap
# 5 detik menulis runtime conf terus-menerus).
dz_sync_config
. "$DZ_CONF"
while :; do
	# Token diganti waiter/start lain atau sudah diterapkan manual:
	# berhenti diam-diam, jangan restart berantai.
	[ "$(cat /tmp/parental.boot.waiter 2>/dev/null)" = "$tok" ] || exit 0
	[ -e /tmp/parental.boot.applied ] && exit 0
	if dz_lan_ready "${LAN_IF:-br-lan}"; then
		# Jeda menetap singkat sesudah LAN/DHCP naik.
		sleep "${DZ_BOOT_SETTLE:-10}"
		[ "$(cat /tmp/parental.boot.waiter 2>/dev/null)" = "$tok" ] || exit 0
		[ -e /tmp/parental.boot.applied ] && exit 0
		break
	fi
	sleep "${DZ_BOOT_POLL:-5}"
done
rm -f /tmp/parental.boot.waiter
dz_sync_config
. "$DZ_CONF"
if [ "${PARENTAL:-0}" = 1 ]; then
	logger -t parental "boot: LAN/DHCP siap, menerapkan filter dzaparental"
	# 6.3: tandai boot sudah terlihat agar start_service tidak
	# menunda lagi ke waiter kedua; LAN/DHCP sudah siap di sini.
	: > /tmp/parental.boot.seen
	"${DZ_INIT:-/usr/lib/dzaparental/dzaparental}" restart >/dev/null 2>&1
else
	# Saklar mati: hanya bersihkan sisa pengarahan DNS versi lama
	# sekarang sesudah LAN siap (idempoten, bersih = tanpa commit).
	dz_restore_main_dns
	dz_clean_main_dns off
	: > /tmp/parental.boot.applied
fi
exit 0
