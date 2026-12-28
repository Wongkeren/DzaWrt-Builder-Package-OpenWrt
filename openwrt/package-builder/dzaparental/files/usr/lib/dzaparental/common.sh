#!/bin/sh
# dzaparental 4.1 — pustaka bersama.
# Sumber kebenaran konfigurasi: UCI /etc/config/parental.
# File runtime gaya v3.58 (conf/devices) disusun ulang dari UCI ke /tmp
# setiap penerapan, supaya logika engine yang sudah teruji tidak berubah.
# Daftar bawaan ada di /usr/share/dzaparental (milik paket), data pengguna
# (white/black/remote/log) tetap di /etc/parental.

DZ_VERSION="1.0"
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

# Sub-game yang bisa diberi performa (menu Performa Game): hanya id
# sub-kategori games yang dikenal, urutan dinormalkan. Performa bukan
# kategori blokir: ia pengecualian di bawah blokir (lihat engine.sh).
DZ_GAME_SUBS="mlbb freefire pubg codm roblox hoyoverse supercell steam epic pcgame konsol"
dz_game_perf() {
	echo "$1" | tr ',' ' ' | tr -cd 'a-z ' | tr ' ' '\n' |
		grep -xE "$(echo "$DZ_GAME_SUBS" | tr ' ' '|')" |
		sort -u | tr '\n' ' ' | sed 's/ $//'
}

# Jam malam sah hanya 00:00-23:59 di kedua ujungnya; format saja
# (99:99-88:88) tidak cukup, perbandingan string di sched.sh akan
# menghasilkan blokir aneh.
dz_sched_valid() {
	echo "$1" | grep -Eq '^([01][0-9]|2[0-3]):[0-5][0-9]-([01][0-9]|2[0-3]):[0-5][0-9]$'
}

# Preset DNS pilihan cepat (4.1): boleh dicentang lebih dari satu.
# Format keluaran: "IP plain (spasi)|URL DoH (boleh kosong)".
# Alamat sesuai dokumentasi resmi tiap penyedia; DoH dipakai bila
# https-dns-proxy ada, IP plain jadi bootstrap sekaligus cadangan
# bila proxy tidak terpasang. Daftar id ini harus sama dengan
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
	# Cache sinkronisasi: sched memanggil ini tiap menit dan status
	# tiap polling UI, padahal UCI/whitelist jarang berubah. Bila hash
	# isi /etc/config/parental + whitelist dan perangkat LAN sama
	# persis dengan sinkronisasi terakhir, hasil runtime yang ada
	# dipakai ulang. Semantik aturan tidak berubah: input sama,
	# keluaran sama; input berubah sedikit pun, sinkronisasi penuh.
	local _sync_key _sync_lan
	_sync_lan=$(uci -q get network.lan.device 2>/dev/null)
	[ -n "$_sync_lan" ] || _sync_lan=$(uci -q get network.lan.ifname 2>/dev/null)
	_sync_key=$( { cat /etc/config/parental "$D/white" 2>/dev/null; echo "lan=$_sync_lan"; } | sha256sum | cut -d' ' -f1 )
	if [ -f "$DZ_CONF" ] && [ -f "$DZ_DEVICES" ] && [ -f "$DZ_WHITE_EFF" ] &&
	   [ "$(cat "$DZ_RUNTIME/sync.key" 2>/dev/null)" = "$_sync_key" ]; then
		return 0
	fi
	local enabled ads porn sni quic qlog metaai def gperf lan dns_mode dns_plain dns_doh dns_boot retention
	local dns_presets dns_manual_plain dns_manual_doh dns_manual_boot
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
		config_get gperf main game_perf ""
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
	else
		enabled=0; ads=1; porn=1; sni=1; quic=1; qlog=1; metaai=1; def=""; gperf=""; lan=""
		dns_mode=default; dns_plain=""; dns_doh=""; dns_boot=""; retention=30
		dns_presets=""; dns_manual_plain=""; dns_manual_doh=""; dns_manual_boot=""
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
	case "$retention" in ''|*[!0-9]*) retention=30 ;; esac
	[ "$retention" -gt 3650 ] && retention=3650
	def=$(dz_cats "$def" | tr ' ' '\n' | grep -vx dewasa | tr '\n' ' ' | sed 's/ $//')
	gperf=$(dz_game_perf "$gperf")
	{
		echo "PARENTAL=$(dz_bool "$enabled")"
		echo "ADS=$(dz_bool "$ads")"
		echo "DEF=\"$def\""
		echo "GAME_PERF=\"$gperf\""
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
	} > "$DZ_CONF.tmp"
	mv "$DZ_CONF.tmp" "$DZ_CONF"
	chmod 600 "$DZ_CONF"

	: > "$DZ_DEVICES.tmp"
	if [ -f /lib/functions.sh ] && [ -f /etc/config/parental ]; then
		_dz_dev_cb() {
			local mac mode cats name sched dporn dads gperf
			config_get mac "$1" mac ""
			config_get mode "$1" mode filter
			config_get cats "$1" cats ""
			config_get name "$1" name ""
			config_get sched "$1" sched ""
			config_get dporn "$1" porn ""
			config_get dads "$1" ads ""
			config_get gperf "$1" game_perf "default"
			mac=$(echo "$mac" | tr 'A-F' 'a-f' | grep -E '^([0-9a-f]{2}:){5}[0-9a-f]{2}$')
			[ -n "$mac" ] || return 0
			case "$mode" in filter|bebas|blokir) ;; *) mode=filter ;; esac
			# default = ikut global; none = semua kategori mati untuk
			# perangkat ini (off per-perangkat menang atas global on);
			# kosong = warisan lama, tetap ikut global.
			if [ "$cats" = default ] || [ "$cats" = none ]; then :
			else cats=$(dz_cats "$cats" | tr ' ' '\n' | grep -vx dewasa | tr '\n' ',' | sed 's/,$//'); fi
			name=$(echo "$name" | tr -cd 'A-Za-z0-9 ._-' | head -c 30)
			dz_sched_valid "$sched" || sched=""
			dporn=$(echo "$dporn" | grep -x '[01]')
			dads=$(echo "$dads" | grep -x '[01]')
			# game_perf perangkat: default = ikut global, none =
			# tidak ada performa untuk perangkat ini, selain itu
			# daftar sub-game eksplisit (koma).
			if [ "$gperf" = default ] || [ "$gperf" = none ]; then :
			else gperf=$(dz_game_perf "$gperf" | tr ' ' ',')
				[ -n "$gperf" ] || gperf=none; fi
			echo "$mac|$mode|$cats|$name|$sched|$dporn|$dads|$gperf" >> "$DZ_DEVICES.tmp"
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
	echo "$_sync_key" > "$DZ_RUNTIME/sync.key"
}

# Rotasi log berbasis umur + pengaman ruang.
# Baris log dnsmasq: "Dec 17 21:00:00 dnsmasq[..]: ..." (tanpa tahun).
# Umur dihitung dengan aritmetika hari-sipil murni (BusyBox awk tanpa mktime).
# Dijalankan paling sering sekali sehari (penanda tanggal), kecuali dipaksa.
dz_rotate_logs() {
	local days=${LOG_RETENTION_DAYS:-30} force=$1
	case "$days" in ''|*[!0-9]*) days=30 ;; esac
	# Pengaman ruang dicek tiap pemanggilan (sched tiap menit), bukan
	# hanya rotasi harian: file log tidak boleh membesar tanpa batas
	# di overlay STB dalam sehari. Batas 50 MB per grup; lewat itu
	# sisakan 32 MB terakhir (ratusan ribu query terbaru tetap ada).
	# "Tanpa batas" adalah tampilan/pemakaian log-nya, bukan disk-nya.
	local f
	for f in "$D"/log/q*.log; do
		[ -f "$f" ] || continue
		if [ "$(stat -c %s "$f" 2>/dev/null || wc -c < "$f")" -gt 52428800 ]; then
			tail -c 33554432 "$f" | tail -n +2 > "$f.n" &&
				cat "$f.n" > "$f"
			rm -f "$f.n"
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
		awk -v days="$days" -v now="$(date +%s)" -v cy="$(date +%Y)" -v cm="$(date +%m)" '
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
