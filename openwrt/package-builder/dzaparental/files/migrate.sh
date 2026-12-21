#!/bin/sh
# 6.2: migrasi boot DIAM TOTAL bila sudah migrated. Dulu blok awal
# tetap men-source common.sh, dz_ensure_dirs, membaca UCI, dan bisa
# commit parental di tiap pemanggilan boot/postinst — churn yang
# tidak perlu di detik-detik boot. Sekarang: sudah migrated_v4=1
# DAN semua opsi tambahan (default_cats/metaai_exempt/game_*) ada
# DAN tidak ada opsi game per-perangkat warisan = keluar seketika,
# hanya beberapa baca UCI, tanpa source/tulis/commit apa pun.
# Konfigurasi yang belum lengkap tetap jatuh ke jalur migrasi penuh
# di bawah (sekali jalan, satu commit).
if [ "$(uci -q get parental.main.migrated_v4 2>/dev/null)" = 1 ] &&
   uci -q get parental.main.default_cats >/dev/null 2>&1 &&
   uci -q get parental.main.metaai_exempt >/dev/null 2>&1 &&
   uci -q get parental.main.game_enabled >/dev/null 2>&1 &&
   uci -q get parental.main.game_apps >/dev/null 2>&1 &&
   ! uci -q show parental 2>/dev/null | grep -q '\.game='; then
	exit 0
fi
# 6.0: restart uhttpd/cron/firewall warisan TIDAK dijalankan
# selama masa boot (<180 dtk, uci-defaults): layanan itu membaca
# konfigurasi saat start-nya sendiri, restart di tengah boot
# hanya churn yang bisa mengganggu LAN/LuCI.
# dzaparental 4.1 — migrasi sekali jalan dari skrip satu-file v3.x ke UCI.
# Dipanggil hanya dari postinst (6.3: tanpa uci-defaults/boot); penanda UCI migrated_v4 membuat
# pemanggilan berikutnya tidak melakukan apa-apa (pengaturan v4 tidak ditimpa).
. /usr/lib/dzaparental/common.sh
dz_ensure_dirs

# Config warisan bisa belum punya option default_cats sama sekali
# (terlihat di hardware: hanya ads/porn, kategori tidak pernah aktif).
# Buat option-nya (kosong = belum ada kategori global) supaya toggle
# kategori di UI dan `uci show parental` konsisten; nilai yang sudah
# ada tidak disentuh.
if [ -f /etc/config/parental ] && uci -q get parental.main >/dev/null 2>&1; then
	_mig_dirty=0
	uci -q get parental.main.default_cats >/dev/null 2>&1 || {
		uci set parental.main.default_cats=''
		_mig_dirty=1
	}
	# Pengecualian bawaan Muse/Meta AI (4.1-r4): config lama tanpa
	# option ini dianggap NYALA; buat option-nya supaya saklar UI dan
	# `uci show parental` konsisten. Nilai yang sudah ada tidak disentuh.
	uci -q get parental.main.metaai_exempt >/dev/null 2>&1 || {
		uci set parental.main.metaai_exempt='1'
		_mig_dirty=1
	}
	# Performa Game 5.2: config 5.1 belum punya opsi ini. Bawaan
	# MATI (perilaku blokir persis 5.1); nilai yang sudah ada
	# tidak disentuh, setting lain tidak diubah sama sekali.
	uci -q get parental.main.game_enabled >/dev/null 2>&1 || {
		uci set parental.main.game_enabled='0'
		_mig_dirty=1
	}
	uci -q get parental.main.game_apps >/dev/null 2>&1 || {
		uci set parental.main.game_apps='mlbb,freefire,pubg,hoyoverse'
		_mig_dirty=1
	}
	# 5.2-r2: Mode Game global saja (saran Farid). Opsi game
	# per-perangkat dari 5.2-r1 dibersihkan; setting perangkat
	# lain (mode/kategori/nama/jadwal/override) tidak disentuh.
	_game_dirty=0
	for _sec in $(uci -q show parental |
		sed -n "s/^parental\.\([^.=]*\)=device$/\1/p"); do
		if uci -q get "parental.$_sec.game" >/dev/null 2>&1; then
			uci -q delete "parental.$_sec.game"
			_game_dirty=1
		fi
	done
	[ "$_game_dirty" = 1 ] && _mig_dirty=1
	# 5.8: satu commit saja. Commit parental beruntun = reload
	# trigger procd beruntun (restart berantai saat postinst/boot).
	[ "$_mig_dirty" = 1 ] && uci commit parental
fi
# 5.4: migrasi TIDAK menyentuh layanan https-dns-proxy sama
# sekali (sentuhan itu memicu loop reload procd saat boot).
[ "$(uci -q get parental.main.migrated_v4)" = 1 ] && exit 0
[ -f /etc/config/parental ] || exit 0
uci -q get parental.main >/dev/null || {
	uci set parental.main=parental
}

old_val() { # <kunci> — baca /etc/parental/conf lama tanpa mengeksekusinya
	sed -n "s/^$1=//p" "$D/conf" 2>/dev/null | head -n 1 | sed "s/^\"//; s/\"$//; s/^'//; s/'$//"
}

if [ -f "$D/conf" ]; then
	logger -t parental "dzaparental 4.1: migrasi konfigurasi lama ke UCI"
	# Cadangan utuh pengaturan lama sebelum diubah (tanpa log query yang
	# besar); bisa dipulihkan manual bila migrasi bermasalah.
	if tar -czf /etc/parental-previous.tgz -C / etc/parental/conf \
		etc/parental/devices etc/parental/white etc/parental/black \
		etc/parental/remote etc/parental/lists 2>/dev/null; then
		chmod 600 /etc/parental-previous.tgz
		logger -t parental "dzaparental 4.1: cadangan lama di /etc/parental-previous.tgz"
	fi
	uci set parental.main.enabled="$(old_val PARENTAL | grep -x '[01]' || echo 0)"
	uci set parental.main.ads="$(old_val ADS | grep -x '[01]' || echo 1)"
	porn=$(old_val PORN | grep -x '[01]')
	[ -n "$porn" ] || case " $(old_val DEF) " in *" dewasa "*) porn=1 ;; *) porn=0 ;; esac
	uci set parental.main.porn="$porn"
	uci set parental.main.default_cats="$(dz_cats "$(old_val DEF)" | tr ' ' '\n' | grep -vx dewasa | tr '\n' ' ' | sed 's/ $//')"
	lan=$(old_val LAN_IF)
	[ -n "$lan" ] && uci set parental.main.lan_if="$lan"
	case "$(old_val DNS_MODE)" in default|plain|doh)
		uci set parental.main.dns_mode="$(old_val DNS_MODE)" ;; esac
	uci set parental.main.dns_plain="$(old_val DNS_PLAIN)"
	uci set parental.main.dns_doh="$(old_val DNS_DOH)"
	uci set parental.main.dns_boot="$(old_val DNS_BOOT)"
	uci set parental.main.qlog="$(old_val QLOG | grep -x '[01]' || echo 1)"
	# perangkat lama -> section UCI device
	while IFS='|' read -r mac mode cats name sched dporn; do
		mac=$(echo "$mac" | tr 'A-F' 'a-f' | grep -E '^([0-9a-f]{2}:){5}[0-9a-f]{2}$')
		[ -n "$mac" ] || continue
		sec="dev_$(echo "$mac" | tr -d ':')"
		uci set "parental.$sec=device"
		uci set "parental.$sec.mac=$mac"
		case "$mode" in filter|bebas|blokir) ;; *) mode=filter ;; esac
		uci set "parental.$sec.mode=$mode"
		if [ "$cats" = default ]; then uci set "parental.$sec.cats=default"
		else uci set "parental.$sec.cats=$(dz_cats "$cats" | tr ' ' '\n' | grep -vx dewasa | tr '\n' ',' | sed 's/,$//')"; fi
		uci set "parental.$sec.name=$(echo "$name" | tr -cd 'A-Za-z0-9 ._-')"
		echo "$sched" | grep -qE '^[0-9]{2}:[0-9]{2}-[0-9]{2}:[0-9]{2}$' &&
			uci set "parental.$sec.sched=$sched"
		echo "$dporn" | grep -qx '[01]' && uci set "parental.$sec.porn=$dporn"
	done < "$D/devices"
	# arsipkan konfigurasi lama tanpa PIN/hash-nya (v4 memakai login LuCI)
	mkdir -p "$D/migrated-v3"
	grep -vE '^(PIN|PIN_HASH|PIN_DEFAULT)=' "$D/conf" > "$D/migrated-v3/conf" 2>/dev/null
	[ -f "$D/devices" ] && cp "$D/devices" "$D/migrated-v3/devices"
	chmod 600 "$D/migrated-v3/conf" "$D/migrated-v3/devices" 2>/dev/null
	rm -f "$D/conf" "$D/devices" "$D/gui.crt" "$D/gui.key" "$D/.gui-cert-v2" "$D/installer.sh"
fi

# Daftar anti-iklan/dewasa lokal milik Nikki/OpenClash dipakai bila ada
# (sama seperti installer v3.58), supaya Anti Iklan + Web Porn langsung
# jalan sebelum daftar online pertama selesai diunduh.
mkdir -p "$D/lists"
for pair in "reject antiiklan" "adult adult"; do
	set -- $pair
	[ -s "$D/lists/$2.yaml" ] && continue
	for src in /etc/nikki/run/providers/rule /etc/openclash/rule_provider; do
		if [ -f "$src/$1.yaml" ]; then
			cp "$src/$1.yaml" "$D/lists/$2.yaml"
			logger -t parental "dzaparental 4.1: daftar $2 disalin dari $src"
			break
		fi
	done
done

# Bersihkan sisa GUI lama v3.x (HTTPS :18099/iframe/PIN tidak dipakai lagi).
if [ -x /etc/init.d/parental ]; then
	/etc/init.d/parental stop >/dev/null 2>&1
	/etc/init.d/parental disable >/dev/null 2>&1
	rm -f /etc/init.d/parental
fi
rm -rf /www/parental
rm -f /usr/bin/parental-update /usr/bin/parental-engine /usr/bin/parental-sni \
	/usr/bin/parental-sched /usr/bin/parental-flush \
	/usr/share/luci/menu.d/luci-app-parental.json \
	/www/luci-static/resources/view/parental.js
if uci -q get uhttpd.parental >/dev/null; then
	uci -q delete uhttpd.parental && uci commit uhttpd
	[ "$(dz_uptime)" -ge 180 ] && ( sleep 5; /etc/init.d/uhttpd restart >/dev/null 2>&1 ) </dev/null >/dev/null 2>&1 &
fi
if [ -f /etc/crontabs/root ] && grep -q '/usr/bin/parental-' /etc/crontabs/root; then
	sed -i '\#^[^#]*/usr/bin/parental-\(update\|sched\)#d' /etc/crontabs/root
	[ "$(dz_uptime)" -ge 180 ] && ( sleep 5; /etc/init.d/cron restart >/dev/null 2>&1 ) </dev/null >/dev/null 2>&1 &
fi
if [ -f /etc/sysupgrade.conf ]; then
	sed -i '\#^/usr/bin/parental-#d; \#^/etc/init\.d/parental$#d; \#^/www/parental/#d; \#^/usr/share/luci/menu\.d/luci-app-parental\.json$#d; \#^/www/luci-static/resources/view/parental\.js$#d' \
		/etc/sysupgrade.conf
fi
rm -f /tmp/luci-indexcache* /tmp/luci-modulecache*

# 5.4: DoH dilayani proxy internal dzaparental (port 55353+);
# layanan https-dns-proxy tidak disentuh dan boleh dicopot pengguna.

# Flow offloading membuat paket melewati filter; matikan (dicatat untuk
# dikembalikan saat paket dicopot, sama seperti v3.58).
if [ "$(uci -q get firewall.@defaults[0].flow_offloading)" = 1 ]; then
	: > /etc/parental.offload
	[ "$(uci -q get firewall.@defaults[0].flow_offloading_hw)" = 1 ] &&
		echo hw > /etc/parental.offload
	uci set firewall.@defaults[0].flow_offloading=0
	uci set firewall.@defaults[0].flow_offloading_hw=0
	uci commit firewall
	[ "$(dz_uptime)" -ge 180 ] && ( sleep 5; /etc/init.d/firewall restart >/dev/null 2>&1 ) </dev/null >/dev/null 2>&1 &
	logger -t parental "dzaparental: flow offloading dimatikan agar filter tidak dilewati"
fi

uci set parental.main.migrated_v4=1
uci commit parental
exit 0
