#!/bin/sh
# dzaparental 4.1 — pustaka bersama.
# Sumber kebenaran konfigurasi: UCI /etc/config/parental.
# File runtime gaya v3.58 (conf/devices) disusun ulang dari UCI ke /tmp
# setiap penerapan, supaya logika engine yang sudah teruji tidak berubah.
# Daftar bawaan ada di /usr/share/dzaparental (milik paket), data pengguna
# (white/black/remote/log) tetap di /etc/parental.

DZ_VERSION="6.1"
D=/etc/parental
DZ_SHARE=/usr/share/dzaparental
DZ_RUNTIME=/tmp/parental-runtime
DZ_CONF=$DZ_RUNTIME/conf
DZ_DEVICES=$DZ_RUNTIME/devices
# Pengecualian bawaan Muse/Meta AI (4.1-r4, permintaan Farid): domain
# ini selalu diizinkan di semua lapisan (DNS+SNI+IP) selama saklar
# metaai_exempt menyala, TANPA menulis apa pun ke whitelist manual
# pengguna (/etc/parental/white tetap murni milik pengguna).
# l.meta.ai tercakup meta.ai; hatch.metaaivm.com tercakup metaaivm.com
# (backend chat, CNAME ke facebook.com — tanpa ini chat pending saat
# Sosmed diblokir). Facebook/Instagram tetap terblokir.
DZ_META_DOMAINS="muse.ai meta.ai metaaivm.com"
# Whitelist efektif runtime = manual + pengecualian bawaan (bila nyala).
DZ_WHITE_EFF=$DZ_RUNTIME/white.eff

# 5.8 anti loop boot: uptime detik (override DZ_UPTIME untuk uji).
dz_uptime() {
	if [ -n "${DZ_UPTIME:-}" ]; then echo "$DZ_UPTIME"; return; fi
	cut -d. -f1 /proc/uptime 2>/dev/null || echo 999999
}

# 5.8: restart dnsmasq utama TIDAK sinkron di dalam start/stop
# dzaparental. Dulu setiap restart dzaparental = stop mengembalikan
# DNS utama (commit dhcp + restart dnsmasq) lalu start memasang lagi
# (commit dhcp + restart dnsmasq): dua restart layanan lain di dalam
# start_service, memicu trigger/rantai procd dan churn saat boot
# sampai STB seperti gagal boot (5.6 di hardware, ping mati).
# Sekarang dijadwalkan tertunda dan digabung (coalesce): hanya
# permintaan terakhir yang jalan, sekali, sesudah keadaan menetap.
dz_dnsmasq_restart_deferred() {
	local tok n
	mkdir -p /tmp/parental 2>/dev/null
	n=$(cat /tmp/parental.dnsmasq-restart.n 2>/dev/null)
	case "$n" in ''|*[!0-9]*) n=0 ;; esac
	n=$((n+1)); echo "$n" > /tmp/parental.dnsmasq-restart.n
	tok="$$-$(date +%s)-$n"
	echo "$tok" > /tmp/parental.dnsmasq-restart.req
	( sleep "${DZ_DNSMASQ_DELAY:-3}"
	  [ "$(cat /tmp/parental.dnsmasq-restart.req 2>/dev/null)" = "$tok" ] || exit 0
	  rm -f /tmp/parental.dnsmasq-restart.req
	  "${DZ_DNSMASQ_INIT:-/etc/init.d/dnsmasq}" restart >/dev/null 2>&1
	) </dev/null >/dev/null 2>&1 &
}

# 6.0 BOOT INERT (bukti hardware Farid 21-12-2026): install 5.9
# belum aktif lalu reboot tetap gagal boot/ping mati. Audit: init
# START=99 tetap menjalankan off-paksa lama saat boot walau Saklar
# Utama mati (nft delete, sni.sh clear = iptables raw, kill proses,
# restore DNS utama = commit dhcp + restart dnsmasq tertunda), dan
# bila konfigurasi lama masih aktif engine langsung memuat nft/SNI/
# flush di detik-detik boot sebelum LAN/DHCP menetap. Sekarang:
# start pertama sesudah boot (uptime <180) TIDAK menyentuh apa pun;
# pekerjaan ditunda ke boot-wait.sh yang menunggu IP LAN naik +
# dnsmasq utama mendengar (DHCP siap), baru menerapkan filter atau
# membersihkan sisa DNS lama. Saran Farid: set DNS/filter hanya
# sesudah IP LAN/DHCP naik.
dz_lan_ready() { # $1 = iface LAN
	if [ -n "${DZ_LAN_READY:-}" ]; then [ "$DZ_LAN_READY" = 1 ]; return; fi
	local lan="${1:-br-lan}"
	command -v ip >/dev/null 2>&1 || return 1
	ip -o addr show dev "$lan" 2>/dev/null | grep -q ' inet ' || return 1
	# DHCP/DNS utama siap: dnsmasq mendengar UDP 53 (atau prosesnya
	# hidup bila netstat tidak ada).
	if command -v netstat >/dev/null 2>&1; then
		netstat -lnu 2>/dev/null | grep -q ':53[[:space:]]' || return 1
	else
		pidof dnsmasq >/dev/null 2>&1 || return 1
	fi
	return 0
}

dz_spawn_boot_waiter() {
	mkdir -p /tmp/parental 2>/dev/null
	local tok="$$-$(date +%s)"
	echo "$tok" > /tmp/parental.boot.waiter
	if command -v setsid >/dev/null 2>&1; then
		setsid "${DZ_BOOT_WAIT:-/usr/lib/dzaparental/boot-wait.sh}" "$tok" </dev/null >/dev/null 2>&1 &
	else
		nohup "${DZ_BOOT_WAIT:-/usr/lib/dzaparental/boot-wait.sh}" "$tok" </dev/null >/dev/null 2>&1 &
	fi
}

dz_ensure_dirs() {
	mkdir -p "$D" "$D/log" "$D/remote" "$D/lists" "$DZ_RUNTIME"
	touch "$D/white" "$D/black"
	chmod 700 "$D" 2>/dev/null
	chmod 600 "$D/white" "$D/black" 2>/dev/null
}

# Hanya kategori yang dikenal engine; urutan dinormalkan.
dz_cats() {
	echo "$1" | tr ',' ' ' | tr -cd 'a-z ' | tr ' ' '\n' |
		grep -xE 'ads|dewasa|games|sosmed|streaming|tiktok|youtube|whatsapp|ewallet|kustom|mlbb|freefire|pubg|codm|roblox|hoyoverse|supercell|steam|epic|pcgame|konsol|facebook|instagram|telegram|line|twitter|discord|snapchat|pinterest|reddit|netflix|disney|prime|hbo|vidio|wetv|vision|asia|spotify|musik|twitch|meeting|remote' |
		sort -u | tr '\n' ' ' | sed 's/ $//'
}

dz_bool() { [ "$1" = 1 ] && echo 1 || echo 0; }

# Performa Game 5.2: hanya game yang dikenal subs (kategori games)
# yang boleh dipilih. Id sama dengan subs + SUBS di overview.js.
DZ_GAME_APPS_ALL="mlbb freefire pubg codm roblox hoyoverse supercell steam epic pcgame konsol"
dz_game_apps() {
	local out="" id
	for id in $(echo "$1" | tr ',' ' '); do
		case " $DZ_GAME_APPS_ALL " in *" $id "*) ;; *) continue ;; esac
		case " $out " in *" $id "*) ;; *) out="$out $id" ;; esac
	done
	echo "${out# }"
}

# Preset DNS pilihan cepat (4.1): boleh dicentang lebih dari satu.
# Format keluaran: "IP plain (spasi)|URL DoH (boleh kosong)".
# Alamat sesuai dokumentasi resmi tiap penyedia; DoH dipakai bila
# proxy DoH internal dzaparental, IP plain jadi bootstrap sekaligus
# cadangan bila DoH gagal. Daftar id ini harus sama dengan
# DNS_PRESETS di overview.js.
dz_dns_preset() {
	case "$1" in
	adguard-family) echo "94.140.14.15 94.140.15.16|https://family.adguard-dns.com/dns-query" ;;
	cloudflare-family) echo "1.1.1.3 1.0.0.3|https://family.cloudflare-dns.com/dns-query" ;;
	opendns-family) echo "208.67.222.123 208.67.220.123|https://doh.familyshield.opendns.com/dns-query" ;;
	cleanbrowsing-family) echo "185.228.168.168 185.228.169.168|https://doh.cleanbrowsing.org/doh/family-filter/" ;;
	controld-family) echo "76.76.2.4 76.76.10.4|https://freedns.controld.com/family" ;;
	dns4eu-child) echo "86.54.11.12 86.54.11.212|https://child.joindns4.eu/dns-query" ;;
	dns4eu-child-noads) echo "86.54.11.11 86.54.11.211|https://child-noads.joindns4.eu/dns-query" ;;
	yandex-family) echo "77.88.8.7 77.88.8.3|" ;;
	adguard) echo "94.140.14.14 94.140.15.15|https://dns.adguard-dns.com/dns-query" ;;
	controld-ads) echo "76.76.2.2 76.76.10.2|https://freedns.controld.com/p2" ;;
	dns4eu-noads) echo "86.54.11.13 86.54.11.213|https://noads.joindns4.eu/dns-query" ;;
	quad9) echo "9.9.9.9 149.112.112.112|https://dns.quad9.net/dns-query" ;;
	cloudflare-malware) echo "1.1.1.2 1.0.0.2|https://security.cloudflare-dns.com/dns-query" ;;
	cleanbrowsing-security) echo "185.228.168.9 185.228.169.9|https://doh.cleanbrowsing.org/doh/security-filter/" ;;
	controld-malware) echo "76.76.2.1 76.76.10.1|https://freedns.controld.com/p1" ;;
	dns4eu-protective) echo "86.54.11.1 86.54.11.201|https://protective.joindns4.eu/dns-query" ;;
	comodo) echo "8.26.56.26 8.20.247.20|" ;;
	cloudflare) echo "1.1.1.1 1.0.0.1|https://cloudflare-dns.com/dns-query" ;;
	google) echo "8.8.8.8 8.8.4.4|https://dns.google/dns-query" ;;
	opendns) echo "208.67.222.222 208.67.220.220|https://doh.opendns.com/dns-query" ;;
	quad9-open) echo "9.9.9.10 149.112.112.10|https://dns10.quad9.net/dns-query" ;;
	alibaba) echo "223.5.5.5 223.6.6.6|https://dns.alidns.com/dns-query" ;;
	dnspod) echo "119.29.29.29|https://doh.pub/dns-query" ;;
	telkom) echo "202.134.0.155 202.134.1.10|" ;;
	verisign) echo "64.6.64.6 64.6.65.6|" ;;
	*) return 1 ;;
	esac
}

# Saring daftar id preset: hanya yang dikenal, tanpa dobel, urutan tetap.
dz_dns_presets_clean() {
	local out="" id
	for id in $(echo "$1" | tr ',' ' '); do
		dz_dns_preset "$id" >/dev/null 2>&1 || continue
		case " $out " in *" $id "*) ;; *) out="$out $id" ;; esac
	done
	echo "${out# }"
}

# Susun $DZ_CONF + $DZ_DEVICES dari UCI. Aman dipanggil berulang.
dz_sync_config() {
	dz_ensure_dirs
	local enabled ads porn sni quic qlog metaai def lan dns_mode dns_plain dns_doh dns_boot retention
	local dns_presets dns_manual_plain dns_manual_doh dns_manual_boot game_enabled game_apps
	if [ -f /lib/functions.sh ] && [ -f /etc/config/parental ]; then
		. /lib/functions.sh
		config_load parental
		config_get enabled main enabled 0
		config_get ads main ads 1
		config_get porn main porn 1
		config_get sni main sni 1
		config_get quic main quic 1
		config_get qlog main qlog 1
		config_get metaai main metaai_exempt 1
		config_get def main default_cats ""
		config_get lan main lan_if ""
		config_get dns_mode main dns_mode default
		config_get dns_plain main dns_plain ""
		config_get dns_doh main dns_doh ""
		config_get dns_boot main dns_boot ""
		config_get dns_presets main dns_presets ""
		config_get dns_manual_plain main dns_manual_plain ""
		config_get dns_manual_doh main dns_manual_doh ""
		config_get dns_manual_boot main dns_manual_boot ""
		config_get retention main log_retention_days 30
		config_get game_enabled main game_enabled 0
		config_get game_apps main game_apps "mlbb,freefire,pubg,hoyoverse"
	else
		enabled=0; ads=1; porn=1; sni=1; quic=1; qlog=1; metaai=1; def=""; lan=""
		dns_mode=default; dns_plain=""; dns_doh=""; dns_boot=""; retention=30
		dns_presets=""; dns_manual_plain=""; dns_manual_doh=""; dns_manual_boot=""
		game_enabled=0; game_apps="mlbb freefire pubg hoyoverse"
	fi
	[ -n "$lan" ] || lan=$(uci -q get network.lan.device 2>/dev/null)
	[ -n "$lan" ] || lan=$(uci -q get network.lan.ifname 2>/dev/null)
	# hanya nama antarmuka yang sah yang boleh masuk aturan nft
	local clean="" i
	for i in $lan; do
		echo "$i" | grep -qE '^[A-Za-z0-9_.-]{1,15}$' && clean="$clean $i"
	done
	lan=${clean# }
	[ -n "$lan" ] || lan=br-lan
	case "$dns_mode" in default|plain|doh) ;; *) dns_mode=default ;; esac
	dns_plain=$(echo "$dns_plain" | tr -cd '0-9a-fA-F:.# ' | tr -s ' ' | sed 's/^ //; s/ $//')
	dns_doh=$(echo "$dns_doh" | tr -d ' ' | grep -E '^https://[A-Za-z0-9._:/-]+$')
	dns_boot=$(echo "$dns_boot" | tr -cd '0-9a-fA-F:.,')
	dns_presets=$(dz_dns_presets_clean "$dns_presets")
	dns_manual_plain=$(echo "$dns_manual_plain" | tr -cd '0-9a-fA-F:.# ' | tr -s ' ' | sed 's/^ //; s/ $//')
	dns_manual_doh=$(echo "$dns_manual_doh" | tr -d ' ' | grep -E '^https://[A-Za-z0-9._:/-]+$')
	dns_manual_boot=$(echo "$dns_manual_boot" | tr -cd '0-9a-fA-F:.,')
	game_apps=$(dz_game_apps "$game_apps")
	case "$retention" in ''|*[!0-9]*) retention=30 ;; esac
	[ "$retention" -gt 3650 ] && retention=3650
	def=$(dz_cats "$def" | tr ' ' '\n' | grep -vx dewasa | tr '\n' ' ' | sed 's/ $//')
	{
		echo "PARENTAL=$(dz_bool "$enabled")"
		echo "ADS=$(dz_bool "$ads")"
		echo "DEF=\"$def\""
		echo "PORN=$(dz_bool "$porn")"
		echo "SNI_ENABLED=$(dz_bool "$sni")"
		echo "QUIC_BLOCK=$(dz_bool "$quic")"
		echo "LAN_IF=\"$lan\""
		echo "DNS_MODE=$dns_mode"
		echo "DNS_PLAIN=\"$dns_plain\""
		echo "DNS_DOH=\"$dns_doh\""
		echo "DNS_BOOT=\"$dns_boot\""
		echo "DNS_PRESETS=\"$dns_presets\""
		echo "DNS_MANUAL_PLAIN=\"$dns_manual_plain\""
		echo "DNS_MANUAL_DOH=\"$dns_manual_doh\""
		echo "DNS_MANUAL_BOOT=\"$dns_manual_boot\""
		echo "METAAI_EXEMPT=$(dz_bool "$metaai")"
		echo "QLOG=$(dz_bool "$qlog")"
		echo "LOG_RETENTION_DAYS=$retention"
		echo "GAME_ENABLED=$(dz_bool "$game_enabled")"
		echo "GAME_APPS=\"$game_apps\""
	} > "$DZ_CONF.tmp"
	mv "$DZ_CONF.tmp" "$DZ_CONF"
	chmod 600 "$DZ_CONF"

	: > "$DZ_DEVICES.tmp"
	if [ -f /lib/functions.sh ] && [ -f /etc/config/parental ]; then
		_dz_dev_cb() {
			local mac mode cats name sched dporn dads
			config_get mac "$1" mac ""
			config_get mode "$1" mode filter
			config_get cats "$1" cats ""
			config_get name "$1" name ""
			config_get sched "$1" sched ""
			config_get dporn "$1" porn ""
			config_get dads "$1" ads ""
			mac=$(echo "$mac" | tr 'A-F' 'a-f' | grep -E '^([0-9a-f]{2}:){5}[0-9a-f]{2}$')
			[ -n "$mac" ] || return 0
			case "$mode" in filter|bebas|blokir) ;; *) mode=filter ;; esac
			# default = ikut global; none = semua kategori mati untuk
			# perangkat ini (off per-perangkat menang atas global on);
			# kosong = warisan lama, tetap ikut global.
			if [ "$cats" = default ] || [ "$cats" = none ]; then :
			else cats=$(dz_cats "$cats" | tr ' ' '\n' | grep -vx dewasa | tr '\n' ',' | sed 's/,$//'); fi
			name=$(echo "$name" | tr -cd 'A-Za-z0-9 ._-' | head -c 30)
			sched=$(echo "$sched" | grep -E '^[0-9]{2}:[0-9]{2}-[0-9]{2}:[0-9]{2}$')
			dporn=$(echo "$dporn" | grep -x '[01]')
			dads=$(echo "$dads" | grep -x '[01]')
			# kolom ke-8 bekas saklar game per-perangkat (5.2-r1):
			# dikosongkan, Mode Game sekarang global saja (5.2-r2).
			echo "$mac|$mode|$cats|$name|$sched|$dporn|$dads|" >> "$DZ_DEVICES.tmp"
		}
		config_foreach _dz_dev_cb device
	fi
	# satu baris per MAC (yang terakhir menang)
	awk -F'|' '{ line[$1]=$0 } END { for (m in line) print line[m] }' \
		"$DZ_DEVICES.tmp" | sort > "$DZ_DEVICES"
	rm -f "$DZ_DEVICES.tmp"
	chmod 600 "$DZ_DEVICES"
	# Whitelist efektif: manual pengguna + pengecualian bawaan Muse/
	# Meta AI bila saklarnya nyala. Berkas manual TIDAK diubah.
	{
		cat "$D/white" 2>/dev/null
		[ "$(dz_bool "$metaai")" = 1 ] && printf '%s\n' $DZ_META_DOMAINS
	} | tr -d '\r' | grep -E '^[A-Za-z0-9._-]+$' | sort -u > "$DZ_WHITE_EFF.tmp"
	mv "$DZ_WHITE_EFF.tmp" "$DZ_WHITE_EFF"
	chmod 600 "$DZ_WHITE_EFF"
}

# Rotasi log berbasis umur + pengaman ruang.
# Baris log dnsmasq: "Dec 17 21:00:00 dnsmasq[..]: ..." (tanpa tahun).
# Umur dihitung dengan aritmetika hari-sipil murni (BusyBox awk tanpa mktime).
# Dijalankan paling sering sekali sehari (penanda tanggal), kecuali dipaksa.
dz_rotate_logs() {
	DZ_NICE=""; command -v nice >/dev/null && DZ_NICE="nice -n 10"
	local days=${LOG_RETENTION_DAYS:-30} force=$1
	case "$days" in ''|*[!0-9]*) days=30 ;; esac
	# r7: pengaman ukuran dicek TIAP panggilan (sched tiap menit),
	# bukan hanya rotasi harian. Log query extra tumbuh cepat;
	# 30 MB+ membuat parse dashboard dan tulis eMMC dnsmasq berat
	# sampai internet hang. Batas 16 MB/berkas, sisakan 150000
	# baris terakhir (dnsmasq membuka log append, aman dipotong).
	local f
	for f in "$D"/log/q*.log; do
		[ -f "$f" ] || continue
		if [ "$(wc -c < "$f")" -gt 16777216 ]; then
			tail -n 150000 "$f" > "$f.n" && cat "$f.n" > "$f"; rm -f "$f.n"
		fi
	done
	local stamp=/tmp/parental.logrotate.stamp today
	today=$(date +%Y%m%d)
	if [ "$force" != force ] && [ "$(cat "$stamp" 2>/dev/null)" = "$today" ]; then
		return 0
	fi
	echo "$today" > "$stamp"
	for f in "$D"/log/q*.log; do
		[ -f "$f" ] || continue
		[ "$days" -gt 0 ] || continue
		${DZ_NICE:-} awk -v days="$days" -v now="$(date +%s)" -v cy="$(date +%Y)" -v cm="$(date +%m)" '
			BEGIN { ms="JanFebMarAprMayJunJulAugSepOctNovDec" }
			function epoch(y,m,d,hh,mm,ss,   era,yoe,mp,doy,doe) {
				if (m <= 2) { y--; m += 12 }
				era = int(y/400); yoe = y - era*400; mp = m - 3
				doy = int((153*mp+2)/5) + d - 1
				doe = yoe*365 + int(yoe/4) - int(yoe/100) + doy
				return (era*146097 + doe - 719468) * 86400 + hh*3600 + mm*60 + ss
			}
			{
				mi = (index(ms,$1)+2)/3
				if (mi < 1 || mi > 12 || $2 !~ /^[0-9]+$/) { print; next }
				y = cy; if (mi > cm) y--
				split($3,t,":")
				# selisih zona waktu lokal diabaikan (<1 hari); cukup untuk retensi harian
				if (epoch(y,mi,$2,t[1],t[2],t[3]) >= now - days*86400) print
			}' "$f" > "$f.n" && cat "$f.n" > "$f"
		rm -f "$f.n"
	done
}

dz_json_escape() {
	printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\000-\037'
}

# r8 OFF PAKSA (permintaan Farid): Saklar Utama mati harus benar-benar
# mati SEKETIKA, bukan menunggu antrean apply dan bukan menyisakan
# proses. Kejadian hardware 21-12: saklar sudah mati tetapi
# proxy DoH lama masih hidup, portnya tidak mendengar, dan DNS
# utama router masih menunjuk 127.0.0.1#5380 sehingga internet mati
# walau dzaparental nonaktif. Helper ini dipakai init (stop dan
# start saat master mati), engine (guard master mati), backend LuCI
# (klik MATI langsung dibersihkan sinkron), dan verifikasi apply.
# Aturan blokir tidak disentuh: yang dibersihkan hanya runtime.

# Kembalikan DNS utama (dnsmasq router) yang pernah diarahkan paket
# proxy DoH lama ke 127.0.0.1#5380-5399 / internal 55353+. Hanya entri port DoH
# dzaparental yang dibuang; server DNS lain pilihan pengguna utuh.
# Permintaan Farid 5.4: saat dzaparental dimatikan TIDAK BOLEH ada
# noresolv tersisa — opsi noresolv DIHAPUS total (bukan diset 0)
# agar dnsmasq utama kembali persis DNS bawaan WAN/router.
dz_clean_main_dns() {
	local changed=0 sec servers keep s sec_changed
	for sec in $(uci -q show dhcp 2>/dev/null | sed -n "s/^dhcp\.\([^.=]*\)=dnsmasq$/\1/p"); do
		servers=$(uci -q get "dhcp.$sec.server" 2>/dev/null)
		keep=""; sec_changed=0
		for s in $servers; do
			case "$s" in
			127.0.0.1#53[89][0-9]|::1#53[89][0-9]|127.0.0.1#553[5-7][0-9]|::1#553[5-7][0-9]) sec_changed=1 ;;
			*) keep="$keep $s" ;;
			esac
		done
		# $1=off (saklar mati): noresolv apa pun nilainya dibuang,
		# kembali DNS bawaan. Saat nyala hanya dibuang bila tidak
		# ada server tersisa (noresolv tanpa server = DNS mati),
		# agar DNS khusus pengguna lain tidak diganggu.
		if { [ "$1" = off ] || [ -z "$keep" ]; } && \
		   uci -q get "dhcp.$sec.noresolv" >/dev/null 2>&1; then
			uci -q delete "dhcp.$sec.noresolv"
			sec_changed=1
		fi
		[ "$sec_changed" = 1 ] || continue
		changed=1
		if [ -n "$servers" ]; then
			uci -q delete "dhcp.$sec.server"
			for s in $keep; do uci add_list "dhcp.$sec.server=$s"; done
		fi
	done
	if [ "$changed" = 1 ]; then
		uci commit dhcp
		dz_dnsmasq_restart_deferred
		logger -t parental "DNS utama dikembalikan dari port proxy DoH lama/internal"
	fi
}

# 5.9 DNS UTAMA TIDAK LAGI DIARAHKAN KE DZAPARENTAL.
# Bukti hardware Farid 21-12-2026: pasang aman tanpa set DNS,
# sesudah DNS utama lokal diganti 127.0.0.1#55353 + noresolv
# (fitur 5.5-5.8) reboot gagal boot (ping mati), berulang.
# Pengarahan di tengah boot dihapus; 6.0 memasangnya kembali
# hanya sesudah IP LAN/DHCP naik (dz_set_main_dns_doh). Klien LAN tetap terfilter
# penuh: nft mengarahkan DNS klien ke dnsmasq grup dzaparental
# yang upstream-nya proxy DoH internal 55353+. DNS utama router
# (tab Forwards) tetap pilihan pengguna (mis. Google) dan tidak
# disentuh saat start/stop/restart, jadi tidak ada commit dhcp /
# restart dnsmasq berantai saat boot. Sisa pengarahan versi lama
# dibersihkan sekali oleh dz_restore_main_dns/dz_clean_main_dns
# (idempoten: sudah bersih = tidak commit, tidak restart).
DZ_MAIN_DNS_BAK=/etc/parental/main-dns.bak
# Kembalikan DNS utama persis seperti sebelum dzaparental
# mengarahkannya (cadangan main-dns.bak), tanpa noresolv buatan
# dzaparental. Tanpa cadangan: perilaku bersih lama (buang entri
# port DoH, hapus noresolv).
dz_restore_main_dns() {
	if [ ! -f "$DZ_MAIN_DNS_BAK" ]; then
		dz_clean_main_dns off
		return 0
	fi
	local changed=0 sec servers noresolv s cur curnr
	while IFS='|' read -r sec servers noresolv; do
		[ -n "$sec" ] || continue
		cur=$(uci -q get "dhcp.$sec.server" 2>/dev/null)
		curnr=$(uci -q get "dhcp.$sec.noresolv" 2>/dev/null)
		[ "$cur" = "$servers" ] && [ "$curnr" = "$noresolv" ] && continue
		uci -q delete "dhcp.$sec.server"
		for s in $servers; do uci add_list "dhcp.$sec.server=$s"; done
		if [ -n "$noresolv" ]; then
			uci set "dhcp.$sec.noresolv=$noresolv"
		else
			uci -q delete "dhcp.$sec.noresolv"
		fi
		changed=1
	done < "$DZ_MAIN_DNS_BAK"
	# 5.8: cadangan TIDAK dihapus di restore. Restart dzaparental
	# melewati stop (restore) lalu start (set lagi); menghapus
	# cadangan di tengah membuat DNS pengguna hilang bila crash
	# di antara keduanya. Cadangan dibuang hanya saat Saklar
	# Utama mati/reset (dz_off_normal), dan diperbarui di set bila
	# pengguna mengganti DNS utama saat dzaparental mati.
	if [ "$changed" = 1 ]; then
		uci commit dhcp
		dz_dnsmasq_restart_deferred
		logger -t parental "DNS utama dikembalikan ke bawaan pengguna (tanpa noresolv dzaparental)"
	fi
}

# 6.0 SET DNS UTAMA SESUDAH LAN NAIK (saran Farid): DNS utama
# router diarahkan ke proxy DoH internal 127.0.0.1#55353 + noresolv
# HANYA bila IP LAN sudah naik + DHCP/DNS utama siap dan engine
# sudah berhasil (filter jalan). Di 5.5-5.8 pengarahan ini dipasang
# di tengah boot dan reboot gagal boot; di 6.0 start boot inert dan
# boot-wait menunggu LAN, jadi set DNS terjadi sesudah boot menetap.
# Server pengguna sebelumnya disimpan sekali ke main-dns.bak dan
# dikembalikan persis saat saklar mati (dz_restore_main_dns).
# Idempoten: sudah persis = tidak commit, tidak restart dnsmasq.
dz_set_main_dns_doh() { # $1 = iface LAN
	[ -s /tmp/parental/doh.list ] || return 0
	dz_lan_ready "${1:-br-lan}" || { logger -t parental "set DNS utama ditunda: LAN/DHCP belum siap"; return 0; }
	local changed=0 sec cur curnr bak=""
	for sec in $(uci -q show dhcp 2>/dev/null | sed -n "s/^dhcp\.\([^.=]*\)=dnsmasq$/\1/p"); do
		cur=$(uci -q get "dhcp.$sec.server" 2>/dev/null)
		curnr=$(uci -q get "dhcp.$sec.noresolv" 2>/dev/null)
		[ "$cur" = "127.0.0.1#55353" ] && [ "$curnr" = 1 ] && continue
		# Cadangan hanya dari keadaan pengguna asli (belum ada
		# entri port DoH dzaparental), agar tidak menimpa cadangan
		# bagus dengan keadaan pengarahan sendiri.
		case " $cur " in *" 127.0.0.1#55353 "*) ;; *) bak="$bak$sec|$cur|$curnr
" ;; esac
		uci -q delete "dhcp.$sec.server"
		uci add_list "dhcp.$sec.server=127.0.0.1#55353"
		uci set "dhcp.$sec.noresolv=1"
		changed=1
	done
	if [ -n "$bak" ]; then
		mkdir -p "$(dirname "$DZ_MAIN_DNS_BAK")" 2>/dev/null
		printf '%s' "$bak" > "$DZ_MAIN_DNS_BAK"
		chmod 600 "$DZ_MAIN_DNS_BAK" 2>/dev/null
	fi
	if [ "$changed" = 1 ]; then
		uci commit dhcp
		dz_dnsmasq_restart_deferred
		logger -t parental "DNS utama diarahkan ke dzaparental 127.0.0.1#55353 (LAN/DHCP sudah siap)"
	fi
}

# 5.4: dzaparental TIDAK menyentuh layanan https-dns-proxy sama
# sekali — tidak stop, tidak disable, tidak ubus delete, tidak
# commit konfigurasinya, tidak membunuh prosesnya. Sentuhan itu
# (r8-r9/5.3) memicu trigger reload procd berantai saat boot
# sampai STB seperti gagal boot. DoH kini dilayani proxy internal
# dzaparental sendiri (doh-proxy.sh, port 55353+) sebagai instance
# procd dzaparental; paket https-dns-proxy boleh dicopot pengguna.
# 6.1: off-paksa dihapus total (perintah Farid) — tidak ada lagi
# pembunuhan proses yatim (proxy DoH/dnsmasq grup) dari jalur mati.
# Instance dihentikan procd secara normal saat service stop.

# r9 DETEKSI LOOP/BENTROK DNS (permintaan Farid): DNS yang bentrok
# membuat query muter-muter sampai hang — mis. upstream parental
# diarahkan ke DNS Nikki (1053) yang mati/tidak dihidupkan, ke
# OpenClash (7874), ke dnsmasq grup parental sendiri (5401+), atau
# ke DNS utama router (53) yang upstream-nya sendiri menunjuk balik
# ke Nikki/grup parental. Guard ini memeriksa upstream SEBELUM
# aturan dimuat: entri yang loop/bentrok DIBATALKAN (dibuang);
# bila upstream aman masih ada filter lanjut seperti biasa, bila
# tidak ada lagi engine membatalkan penerapan secara aman (off
# paksa, internet tetap hidup, alasan jelas di dashboard/log).
# Aturan blokir tidak disentuh sama sekali.

# Daftar alamat IP milik router sendiri (loopback + semua interface).
dz_local_addrs() {
	echo "127.0.0.1 ::1 0.0.0.0 ::"
	[ -n "${DZ_LOCAL_ADDRS:-}" ] && echo "$DZ_LOCAL_ADDRS"
	command -v ip >/dev/null 2>&1 && \
		ip -o addr show 2>/dev/null | awk '{split($4,a,"/"); if (a[1]!="") print a[1]}'
	uci -q get network.lan.ipaddr 2>/dev/null
}

dz_addr_is_local() { # $1=addr $2=daftar alamat lokal (spasi/baris)
	case "$1" in
	127.*|::1|0.0.0.0|::) return 0 ;;
	esac
	case " $(echo $2) " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

# 0 = ada yang mendengar port itu, 1 = tidak ada, 2 = tidak bisa cek.
dz_port_listening() { # $1=port
	command -v netstat >/dev/null 2>&1 || return 2
	{ netstat -lnu 2>/dev/null; netstat -lnt 2>/dev/null; } | \
		grep -q ":$1[[:space:]]"
}

# Rantai DNS utama router aman dipakai sebagai upstream grup?
# Aman: server publik, server DoH 538x, atau tanpa server dengan
# noresolv mati (DNS bawaan WAN). Tidak aman: server menunjuk
# dnsmasq grup parental (540x, loop), dirinya sendiri (53, loop),
# DNS lokal lain (1053 Nikki/7874 OpenClash/dll, bisa menunjuk
# balik), atau noresolv nyala tanpa server (DNS mati/muter).
dz_main_dns_chain_safe() {
	DZ_MAIN_REASON=""
	local locals sec servers noresolv s addr port
	locals=$(dz_local_addrs)
	for sec in $(uci -q show dhcp 2>/dev/null | sed -n "s/^dhcp\.\([^.=]*\)=dnsmasq$/\1/p"); do
		servers=$(uci -q get "dhcp.$sec.server" 2>/dev/null)
		noresolv=$(uci -q get "dhcp.$sec.noresolv" 2>/dev/null)
		if [ -z "$servers" ]; then
			if [ "$noresolv" = 1 ]; then
				DZ_MAIN_REASON="DNS utama router noresolv tanpa server (DNS mati)"
				return 1
			fi
			continue
		fi
		for s in $servers; do
			case "$s" in
			*#*) addr=${s%#*}; port=${s##*#} ;;
			*) addr=$s; port=53 ;;
			esac
			addr=$(echo "$addr" | tr -d '[]')
			dz_addr_is_local "$addr" "$locals" || continue
			case "$port" in
			553[5-7][0-9]) ;; # DoH internal dzaparental: rantai berakhir di HTTPS publik
			540[1-9]|54[1-9][0-9])
				DZ_MAIN_REASON="DNS utama menunjuk dnsmasq grup parental $addr#$port (loop)"
				return 1 ;;
			53)
				DZ_MAIN_REASON="DNS utama menunjuk dirinya sendiri $addr#53 (loop)"
				return 1 ;;
			*)
				DZ_MAIN_REASON="DNS utama menunjuk DNS lokal lain $addr#$port (Nikki/OpenClash/dll, rawan loop)"
				return 1 ;;
			esac
		done
	done
	return 0
}

# Saring $UP (global, baris server=...): buang upstream loop/bentrok.
# $1 = berkas doh.list (port DoH milik dzaparental sendiri).
# Hasil: UP bersih, DOH_N disesuaikan, DZ_DNS_DROPPED berisi alasan
# entri yang dibatalkan, DZ_DNS_FALLBACK=1 bila jatuh ke DNS utama.
# Return 0 = boleh lanjut, 2 = tidak ada upstream aman, batalkan.
dz_dns_guard_upstream() {
	DZ_DNS_DROPPED=""; DZ_DNS_FALLBACK=0
	local locals own_doh kept="" entry e addr port why listen
	locals=$(dz_local_addrs)
	own_doh=""
	[ -n "$1" ] && [ -f "$1" ] && own_doh=$(cut -d'|' -f1 "$1" 2>/dev/null | tr '\n' ' ')
	for entry in $UP; do
		e=${entry#server=}
		case "$e" in
		*#*) addr=${e%#*}; port=${e##*#} ;;
		*) addr=$e; port=53 ;;
		esac
		addr=$(echo "$addr" | tr -d '[]')
		why=""
		case "$port" in ''|*[!0-9]*) why="port upstream tidak sah ($e)" ;; esac
		if [ -z "$why" ] && dz_addr_is_local "$addr" "$locals"; then
			case "$port" in
			553[5-7][0-9])
				# 5.6: rentang port DoH internal dzaparental sendiri
				# (55353-55379) dikenali dari rentangnya, TIDAK bergantung
				# doh.list. Kejadian 5.4 di hardware: guard runtime salah
				# menganggap upstream sendiri 55353-55355 "DNS lokal lain
				# (rawan loop)" lalu mati normal, nft/SNI mati. Proxy DoH
				# exec menjadi socat, jadi proses sendiri dikenali dari
				# pola UDP4-LISTEN, bukan "doh-proxy.sh serve" (pola lama
				# tidak pernah cocok dengan proses yang jalan).
				# Port direbut layanan lain tetap dibatalkan: ada yang
				# mendengar tetapi bukan socat dzaparental sendiri.
				if dz_port_listening "$port" && \
				   ! pgrep -f "UDP4-LISTEN:$port," >/dev/null 2>&1 && \
				   ! pgrep -f "doh-proxy.sh serve $port" >/dev/null 2>&1; then
					why="port DoH internal $port direbut layanan DNS lain"
					case " $own_doh " in
					*" $port "*)
						grep -v "^$port|" "$1" > "$1.n" 2>/dev/null; mv "$1.n" "$1" 2>/dev/null
						DOH_N=$((DOH_N-1)); [ "$DOH_N" -lt 0 ] && DOH_N=0
						;;
					esac
				fi
				;;
			*)
				case " $own_doh " in
				*" $port "*) ;; # tercatat milik sendiri di doh.list
				*)
				case "$port" in
				540[1-9]|54[1-9][0-9])
					why="upstream $addr#$port adalah dnsmasq grup parental sendiri (loop)" ;;
				53)
					if ! dz_main_dns_chain_safe; then
						why="upstream DNS utama $addr#53 bentrok: $DZ_MAIN_REASON"
					fi ;;
				53[89][0-9])
					why="upstream $addr#$port adalah proxy DoH bukan milik dzaparental (rawan nyangkut/bentrok)" ;;
				1053)
					listen=""; dz_port_listening "$port" || listen=", port tidak mendengar (Nikki DNS mati?)"
					why="upstream $addr#$port adalah DNS Nikki (fake-ip/loop$listen)" ;;
				7874)
					listen=""; dz_port_listening "$port" || listen=", port tidak mendengar (OpenClash DNS mati?)"
					why="upstream $addr#$port adalah DNS OpenClash (fake-ip/loop$listen)" ;;
				*)
					listen=""; dz_port_listening "$port" || listen=", port tidak mendengar"
					why="upstream $addr#$port adalah DNS lokal lain (rawan loop$listen)" ;;
				esac
				;;
				esac
				;;
			esac
		fi
		if [ -n "$why" ]; then
			DZ_DNS_DROPPED="${DZ_DNS_DROPPED:+$DZ_DNS_DROPPED; }$why"
		else
			kept="$kept
$entry"
		fi
	done
	UP=${kept#
}
	if [ -n "$UP" ]; then
		return 0
	fi
	# Semua upstream dibatalkan: jatuh ke DNS utama hanya bila
	# rantainya terbukti aman; selain itu batalkan penerapan.
	if dz_main_dns_chain_safe; then
		UP="server=127.0.0.1#53"
		DZ_DNS_FALLBACK=1
		return 0
	fi
	DZ_DNS_DROPPED="${DZ_DNS_DROPPED:+$DZ_DNS_DROPPED; }tidak ada upstream aman tersisa ($DZ_MAIN_REASON)"
	return 2
}

# Port dnsmasq grup (5401+) direbut layanan lain? $1 = berkas groups.
# Cetak port yang bentrok; return 1 bila ada. Instance grup lama
# milik dzaparental sendiri bukan bentrok (procd menggantinya).
dz_group_port_conflict() {
	local g port
	for g in $(cut -d: -f1 "$1" 2>/dev/null); do
		case "$g" in ''|*[!0-9]*) continue ;; esac
		port=$((5400+g))
		if dz_port_listening "$port" && \
		   ! pgrep -f "dnsmasq -C /tmp/parental/d$g\.conf" >/dev/null 2>&1; then
			echo "$port"
			return 1
		fi
	done
	return 0
}

# Cek runtime (sched tiap menit): konfigurasi grup yang sedang jalan
# mengandung upstream loop/bentrok? Menangkap perubahan sesudah
# parental jalan, mis. DNS utama diubah menunjuk Nikki padahal grup
# memakai DNS utama, atau upstream lokal lain menyusup. Return 1 +
# DZ_DNS_DROPPED berisi alasan bila bentrok.
dz_runtime_dns_loop() {
	DZ_DNS_DROPPED=""
	local confs up_save doh_save
	confs=$(ls /tmp/parental/d*.conf 2>/dev/null)
	[ -n "$confs" ] || return 0
	up_save=$UP; doh_save=${DOH_N:-0}
	UP=$(grep -h '^server=' $confs 2>/dev/null | grep -v '^server=/' | sort -u)
	DOH_N=$(wc -l < /tmp/parental/doh.list 2>/dev/null || echo 0)
	case "$DOH_N" in ''|*[!0-9]*) DOH_N=0 ;; esac
	# Salinan doh.list agar guard tidak mengubah berkas aktif.
	cp /tmp/parental/doh.list /tmp/parental.dohcheck 2>/dev/null || : > /tmp/parental.dohcheck
	if dz_dns_guard_upstream /tmp/parental.dohcheck; then
		# Entri dibuang dari salinan = konfigurasi jalan bentrok,
		# walau masih ada upstream aman di atas kertas: instance
		# yang jalan tetap memakai upstream bentrok itu.
		if [ -n "$DZ_DNS_DROPPED" ]; then
			UP=$up_save; DOH_N=$doh_save
			return 1
		fi
		UP=$up_save; DOH_N=$doh_save
		return 0
	fi
	UP=$up_save; DOH_N=$doh_save
	return 1
}

# 6.1 MATI NORMAL (off-paksa dihapus, perintah Farid): jalur mati
# hanya melepas milik dzaparental sendiri — tabel nft, aturan SNI,
# berkas status — dan mengembalikan DNS utama pengguna. TIDAK
# membunuh proses apa pun (proxy DoH internal/dnsmasq grup
# dihentikan procd normal saat service stop), TIDAK menyentuh
# https-dns-proxy/layanan lain. Alasan: off-paksa r8 yang
# mematikan https-dns-proxy terbukti nyangkut/loop di hardware.
dz_off_normal() { # $1 = alasan (master-off|stop|verify|reset|dns-loop)
	nft delete table inet parental 2>/dev/null
	nft delete table inet parental_jeda 2>/dev/null
	[ -x /usr/lib/dzaparental/sni.sh ] && \
		/usr/lib/dzaparental/sni.sh clear >/dev/null 2>&1
	dz_restore_main_dns
	case "$1" in
	master-off|reset)
		rm -f "$DZ_MAIN_DNS_BAK" /tmp/parental.dnsloop.latch ;;
	esac
	rm -f /tmp/parental/sni /tmp/parental/doh.list /tmp/parental/doh.bin \
		/tmp/parental.sni.sig /tmp/parental.sig /tmp/parental.jeda
	mkdir -p /tmp/parental
	echo idle > /tmp/parental/sni.state
	echo "Saklar Utama mati" > /tmp/parental/sni.reason
	: > /tmp/parental/sni.cats
	echo default > /tmp/parental.dns
	logger -t parental "mati normal (${1:-off}): nft+SNI dilepas, DNS utama dikembalikan, tanpa membunuh proses"
}
