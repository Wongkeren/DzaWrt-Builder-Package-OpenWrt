# jarviswrt 2.9 — MESIN SAJA, tanpa menu LuCI/ACL/plugin rpcd.
# 2.8: remot lokal + jauh. SSH/dropbear yang sudah ada mendengar
# semua antarmuka, jadi aplikasi bisa konek lokal via alamat LAN
# (mis. 192.168.1.1, tanpa Tailscale, HP/PC di WiFi/LAN yang sama)
# atau jauh via alamat Tailscale. Status menampilkan dua alamat
# itu (lan_ip + tailscale_ip) agar aplikasi deteksi/simpan dua-
# duanya; diag memeriksa kesiapan lokal (SSH jalan + alamat LAN)
# dan jauh (tailscale0 ada/tidak, jujur bila belum terpasang).
# Pola mesin saja 2.7-r3 yang terbukti reboot aman TIDAK berubah:
# nol LuCI/ACL/plugin/init/rc.d, install minimal, saklar OFF.
# Isolasi hardware Farid: minimaltest bisa boot; +LuCI app 2.5 stuck;
# 2.6 menu sederhana tanpa ACL pun stuck di reyrey-wrt. Maka 2.7
# satu paket mesin pola minimaltest, fitur lengkap di aplikasi HP,
# saklar manual default OFF via aplikasi/CLI jarviswrt on|off|mode|key.
# jarviswrt 2.5 — inti bersama: kunci, log, status, perangkat, token,
# 2.5: isolasi hardware Farid membuktikan minimaltest (mesin saja,
# tanpa LuCI app/plugin rpcd, install tidak menyentuh uhttpd/rpcd)
# BISA BOOT, sedangkan 2.4 penuh install saklar OFF stuck. Maka 2.5
# menghapus seluruh kelas itu: tidak ada plugin /usr/libexec/rpcd/
# jarviswrt (rpcd mengeksekusi plugin saat start S12 sebelum network
# S20), preinst/prerm kosong, postinst hanya ensure-key, install
# tidak restart rpcd/uhttpd, tidak menulis config uhttpd, tidak
# cleanup/migrate saat install. LuCI memanggil CLI luci-* sekali
# jalan lewat ubus file exec bawaan. Filter rfc1918 hanya diterapkan
# saat toggle eksplisit pengguna (webui/mode/remote), bukan install;
# webui_enabled bawaan 0 agar saklar ON saja tidak menyentuh uhttpd.
# kontrol layanan whitelist (svc_*) + deteksi Tiny File Manager.
# 2.4: mode akses access_mode=webui|termfile (bawaan webui, perilaku
# lama utuh). termfile = Hanya Terminal+File: Web UI LuCI TIDAK
# efektif apa pun webui_enabled (rfc1918_filter dipaksa 1, LuCI
# tertutup dari Tailscale), File Manager native via perintah file_*
# whitelist SSH (TinyFM menempel di LuCI jadi tidak dipakai di mode
# ini). Tetap TANPA daemon/monitor/init/rc.d/port baru/proses menetap.
# 2.2 = 2.1 + pembersihan total sisa r5-r8 saat upgrade (preinst
# hapus file lama dulu, postinst cleanup-old diperkuat), diag
# BERSIH/KOTOR, status luci_paths/tinyfm LuCI/WAN active/boot.
# Desain boot bersih/saklar manual OFF tidak berubah sama sekali.
# DESAIN TANPA PROSES MENETAP: tidak ada daemon/supervisor/monitor/
# instance uhttpd tambahan. Berkas ini hanya dibaca sesaat oleh
# jarviswrt-cmd (dipanggil via SSH yang sudah ada), CLI lokal, dan
# CLI luci-* sekali jalan (LuCI via ubus file exec bawaan,
# TANPA plugin rpcd khusus sejak 2.5); semuanya keluar bersih.
# Nol proses JarvisWrt saat idle, nol port baru, nol aktivasi di
# jalur boot (tidak ada init/rc.d/hotplug; uci-defaults hanya boot
# pertama paket untuk membuat kunci). Reboot = tanpa JarvisWrt.
# Semua path bisa dioverride lewat env JARVISWRT_* (uji sandbox).

JW_KEY_FILE="${JARVISWRT_KEY_FILE:-/etc/jarviswrt/key}"
JW_LOG_FILE="${JARVISWRT_LOG_FILE:-/tmp/jarviswrt/cmd.log}"
JW_TMPDIR="${JARVISWRT_TMPDIR:-/tmp/jarviswrt}"
JW_LEASES="${JARVISWRT_LEASES:-/tmp/dhcp.leases}"
JW_PROC="${JARVISWRT_PROC:-/proc}"
JW_THERMAL_DIR="${JARVISWRT_THERMAL_DIR:-/sys/class/thermal}"
JW_NIKKI_INIT="${JARVISWRT_NIKKI_INIT:-/etc/init.d/nikki}"
JW_UHTTPD_INIT="${JARVISWRT_UHTTPD_INIT:-/etc/init.d/uhttpd}"
JW_OLD_INIT="${JARVISWRT_OLD_INIT:-/etc/init.d/jarviswrt}"
JW_RC_D="${JARVISWRT_RC_D:-/etc/rc.d}"
JW_OLD_MONITOR="${JARVISWRT_OLD_MONITOR:-/usr/lib/jarviswrt/monitor.sh}"
JW_OLD_SUPERVISOR="${JARVISWRT_OLD_SUPERVISOR:-/usr/lib/jarviswrt/supervisor.sh}"
JW_OLD_WWW="${JARVISWRT_OLD_WWW:-/usr/lib/jarviswrt/www}"
JW_OLD_WWW_CMD="${JARVISWRT_OLD_WWW_CMD:-/www/cgi-bin/jarviswrt}"
JW_OLD_WWW_DIR="${JARVISWRT_OLD_WWW_DIR:-/www/jarviswrt}"
JW_LIB_DIR="${JARVISWRT_LIB_DIR:-/usr/lib/jarviswrt}"
JW_HOTPLUG_D="${JARVISWRT_HOTPLUG_D:-/etc/hotplug.d}"
JW_UCI_DEFAULTS_D="${JARVISWRT_UCI_DEFAULTS_D:-/etc/uci-defaults}"
JW_MENU_D="${JARVISWRT_MENU_D:-/usr/share/luci/menu.d}"
JW_CONTROLLER_D="${JARVISWRT_CONTROLLER_D:-/usr/lib/lua/luci/controller}"
JW_STATE_FILE="${JARVISWRT_STATE_FILE:-/tmp/jarviswrt.state}"
JW_WEB_STATE_FILE="${JARVISWRT_WEB_STATE_FILE:-/tmp/jarviswrt.webui.state}"
JW_RC_LOCAL="${JARVISWRT_RC_LOCAL:-/etc/rc.local}"
JW_CRONTAB_D="${JARVISWRT_CRONTAB_D:-/etc/crontabs}"
JW_SYSCTL_D="${JARVISWRT_SYSCTL_D:-/etc/sysctl.d}"
JW_MODULES_D="${JARVISWRT_MODULES_D:-/etc/modules.d}"
JW_PREINIT_D="${JARVISWRT_PREINIT_D:-/lib/preinit}"
JW_KEEP_D="${JARVISWRT_KEEP_D:-/lib/upgrade/keep.d}"
JW_RPCD_D="${JARVISWRT_RPCD_D:-/usr/libexec/rpcd}"
JW_OLD_ACL="${JARVISWRT_OLD_ACL:-/usr/share/rpcd/acl.d/luci-app-jarviswrt.json}"
JW_OLD_MENU="${JARVISWRT_OLD_MENU:-/usr/share/luci/menu.d/luci-app-jarviswrt.json}"
JW_OLD_OVERVIEW="${JARVISWRT_OLD_OVERVIEW:-/www/luci-static/resources/view/jarviswrt/overview.js}"
JW_PSTORE="${JARVISWRT_PSTORE:-/sys/fs/pstore}"
JW_KILL_WAIT="${JARVISWRT_KILL_WAIT:-3}"
JW_STOP_WAIT="${JARVISWRT_STOP_WAIT:-5}"
JW_AGENT_VERSION="2.9"
JW_BASE64="${JARVISWRT_BASE64:-base64}"
JW_DELAY="${JARVISWRT_DELAY:-2}"
JW_INIT_D="${JARVISWRT_INIT_D:-/etc/init.d}"
JW_TINYFM_CFG="${JARVISWRT_TINYFM_CFG:-/etc/config/tinyfilemanager}"
JW_TINYFM_WWW="${JARVISWRT_TINYFM_WWW:-/www/tinyfilemanager}"
JW_TINYFM_MENU="${JARVISWRT_TINYFM_MENU:-/usr/share/luci/menu.d/luci-app-tinyfilemanager.json}"
JW_TINYFM_INIT="${JARVISWRT_TINYFM_INIT:-/etc/init.d/tinyfilemanager}"
# Jeda restart uhttpd utama (rpcd LuCI: beri respons terkirim dulu).
JW_RESTART_DELAY="${JARVISWRT_RESTART_DELAY:-0}"

# Saklar utama Remote MANUAL, bawaan OFF: hanya enabled=1 eksplisit
# yang ON; opsi hilang/rusak = OFF (fail-closed). Ini izin config
# saja, bukan proses: OFF = jarviswrt-cmd menolak semua perintah
# remote; ON = perintah SSH whitelist diterima. Pilihan tersimpan
# UCI dan dihormati sesudah reboot tanpa menyalakan apa pun.
jw_enabled() {
	if [ -n "${JARVISWRT_ENABLED:-}" ]; then [ "${JARVISWRT_ENABLED:-}" = 1 ]; return; fi
	local e
	e=$(uci -q get jarviswrt.main.enabled 2>/dev/null)
	[ "$e" = 1 ]
}

# Web UI lewat LuCI UTAMA yang sudah ada (port 80), bukan instance
# baru. Efektif hanya bila saklar Remote ON dan webui_enabled=1.
jw_webui_enabled() {
	if [ -n "${JARVISWRT_WEBUI_ENABLED:-}" ]; then [ "${JARVISWRT_WEBUI_ENABLED:-}" = 1 ]; return; fi
	local e
	e=$(uci -q get jarviswrt.main.webui_enabled 2>/dev/null)
	[ "$e" = 1 ]
}

# Mode akses (2.4): webui (bawaan, perilaku lama persis) atau
# termfile (Hanya Terminal+File). Nilai hilang/rusak = webui
# (fail ke perilaku lama yang sudah dikenal, bukan membuka apa pun:
# Web UI tetap butuh saklar ON + webui_enabled=1).
jw_access_mode() {
	if [ -n "${JARVISWRT_ACCESS_MODE:-}" ]; then
		[ "$JARVISWRT_ACCESS_MODE" = termfile ] && { echo termfile; return; }
		echo webui; return
	fi
	if [ "$(uci -q get jarviswrt.main.access_mode 2>/dev/null)" = termfile ]; then
		echo termfile
	else
		echo webui
	fi
}

jw_termfile() { [ "$(jw_access_mode)" = termfile ]; }

# Efektif hanya mode webui + saklar ON + webui_enabled=1. Di mode
# termfile Web UI tidak pernah efektif apa pun webui_enabled,
# sehingga jw_apply_webui_filter selalu memaksa rfc1918_filter=1.
jw_webui_effective() { jw_enabled && jw_webui_enabled && ! jw_termfile; }

jw_rfc1918_filter() { uci -q get uhttpd.main.rfc1918_filter 2>/dev/null; }

# Terapkan filter LuCI utama sesuai keadaan efektif: efektif ->
# rfc1918_filter=0 (LuCI bisa dibuka via IP Tailscale 100.64/10,
# login tetap berlaku, firewall WAN tetap blokir); tidak efektif
# -> =1 (bawaan OpenWrt). Restart uhttpd utama HANYA bila nilai
# berubah. Risiko jujur: saat efektif, perangkat lain di tailnet
# bisa melihat halaman login LuCI di port 80.
jw_apply_webui_filter() {
	local want cur
	if jw_webui_effective; then want=0; else want=1; fi
	cur=$(jw_rfc1918_filter)
	[ "$cur" = "$want" ] && return 0
	uci set "uhttpd.main.rfc1918_filter=$want" 2>/dev/null || return 1
	uci commit uhttpd 2>/dev/null || return 1
	[ -x "$JW_UHTTPD_INIT" ] || return 0
	case "$JW_RESTART_DELAY" in
	''|0) "$JW_UHTTPD_INIT" restart >/dev/null 2>&1 ;;
	*)
		if command -v setsid >/dev/null 2>&1; then
			setsid sh -c "sleep $JW_RESTART_DELAY; exec \"$JW_UHTTPD_INIT\" restart" >/dev/null 2>&1 &
		else
			( sleep "$JW_RESTART_DELAY"; "$JW_UHTTPD_INIT" restart ) >/dev/null 2>&1 &
		fi
		;;
	esac
}

# Pastikan section config ada (config terhapus pengguna).
jw_ensure_config() {
	uci -q get jarviswrt.main >/dev/null 2>&1 && return 0
	uci set jarviswrt.main=jarviswrt 2>/dev/null || return 1
	uci commit jarviswrt 2>/dev/null
}

jw_remote_set() { # $1 = 1|0
	jw_ensure_config || return 1
	uci set "jarviswrt.main.enabled=$1" 2>/dev/null || return 1
	uci set "jarviswrt.main.remote_manual=1" 2>/dev/null || return 1
	uci set "jarviswrt.main.v2_migrated=1" 2>/dev/null || return 1
	uci commit jarviswrt 2>/dev/null || return 1
	jw_apply_webui_filter
}

jw_webui_set() { # $1 = 1|0
	jw_ensure_config || return 1
	uci set "jarviswrt.main.webui_enabled=$1" 2>/dev/null || return 1
	uci commit jarviswrt 2>/dev/null || return 1
	jw_apply_webui_filter
}

# Ganti mode akses + terapkan filter seketika: ke termfile filter
# dipaksa 1 (LuCI tertutup dari Tailscale, restart uhttpd utama
# hanya bila berubah); ke webui perilaku lama (filter mengikuti
# saklar+webui_enabled). webui_enabled tidak diubah: pilihan lama
# Farid utuh saat kembali ke mode webui.
jw_mode_set() { # $1 = webui|termfile
	case "$1" in webui|termfile) ;; *) return 1 ;; esac
	jw_ensure_config || return 1
	uci set "jarviswrt.main.access_mode=$1" 2>/dev/null || return 1
	uci commit jarviswrt 2>/dev/null || return 1
	jw_apply_webui_filter
}

# Migrasi sekali ke 2.0: config lama (r8 ke bawah) belum punya
# penanda v2_migrated. Upgrade TIDAK menyalakan apa pun: enabled
# dipaksa 0 sekali + filter LuCI dikembalikan 1 (lewat apply,
# karena tidak efektif). Kunci/config lain dipertahankan.
# Sesudah itu pilihan manual Farid yang dihormati.
jw_migrate_v2() {
	local m
	jw_ensure_config || return 1
	m=$(uci -q get jarviswrt.main.v2_migrated 2>/dev/null)
	if [ "$m" != 1 ]; then
		uci set "jarviswrt.main.enabled=0" 2>/dev/null || return 1
		uci set "jarviswrt.main.remote_manual=1" 2>/dev/null || return 1
		uci set "jarviswrt.main.v2_migrated=1" 2>/dev/null || return 1
		uci commit jarviswrt 2>/dev/null || return 1
		jw_log migrate_v2 "remote OFF (manual, bawaan 2.0)"
	fi
	# 2.5: migrate TIDAK menerapkan filter uhttpd (kelas install-
	# time yang dihindari); filter hanya toggle eksplisit pengguna.
}

# --- Sisa lama r5-r8: deteksi + pembersihan total (2.2) -------------
# Paket 2.2 sendiri NOL proses menetap (tanpa init/rc.d/hotplug/
# monitor/supervisor/uhttpd tambahan). Yang berbahaya adalah SISA
# versi lama di overlay yang tidak dimiliki paket baru sehingga
# opkg tidak menghapusnya: init lama + symlink rc.d S*/K* (atau file
# biasa), monitor.sh/supervisor.sh, docroot www lama, www cmd,
# hotplug, uci-defaults lama, state, section uhttpd khusus
# (18080/18098 — uhttpd utama memulai SEMUA section config-nya),
# dan proses yatimnya. Config/kunci pengguna BUKAN file lama:
# /etc/config/jarviswrt dan /etc/jarviswrt/key tidak pernah disentuh.

# PID diri + leluhur (jangan pernah membunuh jalur pemanggil sendiri).
jw_self_pids() {
	local p=$$ ppid i=0
	while [ -n "$p" ] && [ "$p" != 0 ] && [ "$i" -lt 16 ]; do
		echo "$p"
		ppid=$(awk '/^PPid:/ {print $2}' "$JW_PROC/$p/status" 2>/dev/null)
		[ -n "$ppid" ] || ppid=$PPID
		[ "$ppid" = "$p" ] && break
		p=$ppid; i=$((i+1))
	done
}

# Apakah cmdline proses $1 adalah sisa lama yang teridentifikasi
# AMAN? Syarat ketat agar uhttpd utama/pengguna tidak pernah
# terbunuh: hanya token yang menyebut jarviswrt lama (monitor/
# supervisor/init lama, docroot jarviswrt/www). Port 18080/18098
# saja BUKAN alasan membunuh (bisa aplikasi pengguna) — port itu
# hanya ditandai diag KOTOR untuk diperiksa manual.
# Proses paket baru (jarviswrt-cmd, /usr/bin/jarviswrt) dikecualikan.
jw_old_proc_match() { # $1=pid
	local tok prev="" argv0="" home="" port_old=0 match=0 first=1
	while IFS= read -r tok; do
		[ -n "$tok" ] || continue
		if [ "$first" = 1 ]; then argv0=${tok##*/}; first=0; fi
		case "$tok" in
		*/jarviswrt-cmd|/usr/bin/jarviswrt|jarviswrt-cmd) return 1 ;;
		"$JW_OLD_MONITOR"|"$JW_OLD_SUPERVISOR"|"$JW_OLD_INIT"|\
		*/jarviswrt/monitor.sh|*/jarviswrt/supervisor.sh|\
		*/init.d/jarviswrt)
			match=1 ;;
		*/jarviswrt/www|*/jarviswrt/www/*)
			match=1 ;;
		esac
		case "$prev" in
		-h) home=$tok ;;
		-p) case "$tok" in *:18080|*:18098|18080|18098) port_old=1 ;; esac ;;
		esac
		case "$tok" in
		-h?*) home=${tok#-h} ;;
		-p*:18080|-p*:18098|-p18080|-p18098) port_old=1 ;;
		esac
		prev=$tok
	done <<EOF
$(tr '\0' '\n' < "$JW_PROC/$1/cmdline" 2>/dev/null)
EOF
	[ "$match" = 1 ]
}

# Daftar "pid cmdline" proses sisa lama yang masih hidup.
jw_old_procs() {
	local p pid self
	self=" $(jw_self_pids | tr '\n' ' ') "
	for p in "$JW_PROC"/[0-9]*/cmdline; do
		[ -f "$p" ] || continue
		pid=${p#"$JW_PROC"/}; pid=${pid%/cmdline}
		case "$self" in *" $pid "*) continue ;; esac
		kill -0 "$pid" 2>/dev/null || continue
		jw_old_proc_match "$pid" || continue
		printf '%s %s\n' "$pid" \
			"$(tr '\0' ' ' < "$p" 2>/dev/null)"
	done
}

# TERM lalu KILL sesudah JW_KILL_WAIT detik (proses bandel yang
# mengabaikan TERM adalah akar stuck r5-r8; sekali TERM tidak cukup).
jw_kill_old_procs() {
	local pids pid i alive
	pids=$(jw_old_procs | awk '{print $1}')
	[ -n "$pids" ] || return 0
	for pid in $pids; do kill "$pid" 2>/dev/null; done
	i=0
	while [ "$i" -lt "$JW_KILL_WAIT" ]; do
		alive=0
		for pid in $pids; do
			kill -0 "$pid" 2>/dev/null && alive=1
		done
		[ "$alive" = 0 ] && return 0
		sleep 1; i=$((i+1))
	done
	for pid in $pids; do kill -9 "$pid" 2>/dev/null; done
	return 0
}

# Jalankan perintah dengan batas waktu: init lama yang menggantung
# saat stop tidak boleh menggantung postinst/preinst (kelas bug
# yang sama dengan stuck shutdown). Wrapper dibunuh TERM->KILL;
# anak yatimnya dibersihkan jw_kill_old_procs sesudahnya.
jw_run_timeout() { # $1=detik, sisanya perintah
	local limit=$1 pid i=0
	shift
	"$@" >/dev/null 2>&1 &
	pid=$!
	while kill -0 "$pid" 2>/dev/null; do
		if [ "$i" -ge "$limit" ]; then
			kill "$pid" 2>/dev/null
			sleep 1
			kill -9 "$pid" 2>/dev/null
			break
		fi
		sleep 1; i=$((i+1))
	done
	wait "$pid" 2>/dev/null
	return 0
}

# Section uhttpd sisa lama: nama mengandung jarviswrt ATAU home
# mengandung jarviswrt. Port 18080/18098 saja TIDAK cukup (bisa
# milik aplikasi pengguna lain) — itu hanya dilaporkan diag.
jw_uhttpd_old_sections() {
	local sec home
	for sec in $(uci -q show uhttpd 2>/dev/null \
		| sed -n 's/^uhttpd\.\([^.=]*\)=uhttpd$/\1/p'); do
		[ "$sec" = main ] && continue
		home=$(uci -q get "uhttpd.$sec.home" 2>/dev/null)
		case "$sec" in *jarviswrt*) echo "$sec"; continue ;; esac
		case "$home" in *jarviswrt*) echo "$sec" ;; esac
	done
}

# Port TCP mendengarkan? Definisi penuh di bawah (jw_port_listening
# dipakai diag/leftovers sebelum definisinya — shell membaca semua
# fungsi dulu sebelum memanggil, jadi urutan tidak masalah).

# Semua sisa lama yang terdeteksi, satu per baris (kosong = bersih).
jw_leftovers() {
	local f
	for f in "$JW_RC_D"/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		[ -d "$f" ] && [ ! -L "$f" ] && continue
		echo "rc.d: $f"
	done
	[ -e "$JW_OLD_INIT" ] && echo "init lama: $JW_OLD_INIT"
	# 2.5 tidak punya plugin rpcd; berkas ini sisa <=2.4.
	[ -e "$JW_RPCD_D/jarviswrt" ] && echo "plugin rpcd lama: $JW_RPCD_D/jarviswrt"
	# 2.6 tidak punya berkas ACL; isolasi Farid: minimaltest+LuCI app
	# 2.5 (ACL dibaca rpcd S12) stuck, minimaltest saja bisa boot.
	[ -e "$JW_OLD_ACL" ] && echo "ACL rpcd lama: $JW_OLD_ACL"
	# 2.7 tanpa menu LuCI sama sekali (2.6 menu sederhana pun stuck
	# di reyrey-wrt); berkas ini sisa luci-app <=2.6.
	[ -e "$JW_OLD_MENU" ] && echo "menu LuCI lama: $JW_OLD_MENU"
	[ -e "$JW_OLD_OVERVIEW" ] && echo "overview LuCI lama: $JW_OLD_OVERVIEW"
	[ -e "$JW_OLD_MONITOR" ] && echo "monitor lama: $JW_OLD_MONITOR"
	[ -e "$JW_OLD_SUPERVISOR" ] && echo "supervisor lama: $JW_OLD_SUPERVISOR"
	[ -e "$JW_OLD_WWW" ] && echo "www lama: $JW_OLD_WWW"
	[ -e "$JW_OLD_WWW_CMD" ] && echo "www cmd lama: $JW_OLD_WWW_CMD"
	[ -e "$JW_OLD_WWW_DIR" ] && echo "www dir lama: $JW_OLD_WWW_DIR"
	for f in "$JW_HOTPLUG_D"/*/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		echo "hotplug lama: $f"
	done
	for f in "$JW_UCI_DEFAULTS_D"/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		[ "$f" = "$JW_UCI_DEFAULTS_D/99-jarviswrt-key" ] && continue
		echo "uci-defaults lama: $f"
	done
	# Berkas asing di /usr/lib/jarviswrt: paket baru hanya core.sh.
	for f in "$JW_LIB_DIR"/*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		[ "$f" = "$JW_LIB_DIR/core.sh" ] && continue
		[ "$f" = "$JW_OLD_MONITOR" ] && continue
		[ "$f" = "$JW_OLD_SUPERVISOR" ] && continue
		[ "$f" = "$JW_OLD_WWW" ] && continue
		echo "berkas lama: $f"
	done
	for f in "$JW_SYSCTL_D"/*jarviswrt* "$JW_MODULES_D"/*jarviswrt* \
		"$JW_PREINIT_D"/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		echo "berkas boot lama: $f"
	done
	# rc.local/crontab tidak pernah ditulis paket JarvisWrt mana pun
	# (terbukti daftar berkas r1-r8/2.0-2.2); bila menyebut
	# jarviswrt itu jalur boot lain yang harus diperiksa manual.
	# cleanup-old TIDAK mengedit berkas pengguna ini.
	if [ -f "$JW_RC_LOCAL" ] && grep -qi jarviswrt "$JW_RC_LOCAL" 2>/dev/null; then
		echo "rc.local menyebut jarviswrt (periksa manual): $JW_RC_LOCAL"
	fi
	for f in "$JW_CRONTAB_D"/*; do
		[ -f "$f" ] || continue
		grep -qi jarviswrt "$f" 2>/dev/null && \
			echo "crontab menyebut jarviswrt (periksa manual): $f"
	done
	[ -e "$JW_STATE_FILE" ] && echo "state lama: $JW_STATE_FILE"
	[ -e "$JW_WEB_STATE_FILE" ] && echo "state lama: $JW_WEB_STATE_FILE"
	jw_old_procs | while read -r line; do
		[ -n "$line" ] && echo "proses lama: $line"
	done
	jw_port_listening 18080 && echo "port 18080 mendengarkan"
	jw_port_listening 18098 && echo "port 18098 mendengarkan"
	jw_uhttpd_old_sections | while read -r sec; do
		[ -n "$sec" ] && echo "section uhttpd lama: uhttpd.$sec"
	done
	return 0
}

jw_boot_clean() { [ -z "$(jw_leftovers)" ]; }

# Peringatan periksa-manual (BUKAN sisa lama terbukti, tidak membuat
# diag KOTOR): section uhttpd ber-listen 18080/18098 yang nama/home-
# nya bukan jarviswrt (bisa aplikasi pengguna/firmware), listen_http
# uhttpd.main yang tidak standar, overlay hampir penuh, pstore
# berisi (jejak panic boot sebelumnya).
jw_warnings() {
	local sec lh
	for sec in $(uci -q show uhttpd 2>/dev/null \
		| sed -n 's/^uhttpd\.\([^.=]*\)=uhttpd$/\1/p'); do
		lh="$(uci -q get "uhttpd.$sec.listen_http" 2>/dev/null) $(uci -q get "uhttpd.$sec.listen_https" 2>/dev/null)"
		case "$lh" in
		*:18080*|*:18098*|*" 18080"*|*" 18098"*)
			case "$sec" in *jarviswrt*) ;;
			*) echo "section uhttpd.$sec listen $lh — port lama JarvisWrt tapi nama bukan jarviswrt, periksa manual (tidak dihapus otomatis)" ;;
			esac ;;
		esac
	done
	lh=$(uci -q get uhttpd.main.listen_http 2>/dev/null)
	case "$lh" in
	''|*0.0.0.0:80*|*'[::]:80'*|80|*' 80') ;;
	*) echo "uhttpd.main.listen_http tidak standar: $lh — LuCI bisa gagal bind di boot bila IP itu belum ada" ;;
	esac
	local pct
	pct=${JARVISWRT_OVERLAY_PCT:-$(df -P /overlay 2>/dev/null | awk 'NR==2 {gsub(/%/,"",$5); print $5}')}
	case "$pct" in ''|*[!0-9]*) ;;
	*) [ "$pct" -ge 90 ] && echo "overlay terpakai ${pct}% — hampir penuh, opkg/boot bisa gagal" ;;
	esac
	if [ -d "$JW_PSTORE" ] && [ -n "$(ls -A "$JW_PSTORE" 2>/dev/null)" ]; then
		echo "pstore berisi: $(ls "$JW_PSTORE" 2>/dev/null | tr '\n' ' ')— jejak kernel panic boot sebelumnya, simpan isinya"
	fi
	return 0
}

# Pembersihan sisa r8 ke bawah + plugin rpcd <=2.4. 2.5: HANYA
# manual lewat `jarviswrt cleanup-old`, TIDAK pernah saat install
# (install tidak menyentuh layanan/config sistem). Urutan: disable (cegah boot
# berikut) -> stop berbatas waktu -> hapus instance procd -> bunuh
# proses yatim TERM/KILL -> hapus semua berkas lama -> hapus
# section uhttpd lama + kembalikan rfc1918_filter bila saklar
# tidak efektif, restart uhttpd utama SEKALI hanya bila berubah.
# Config/kunci pengguna tidak disentuh. Selalu rc 0.
jw_cleanup_old() {
	local f sec
	if [ -x "$JW_OLD_INIT" ]; then
		jw_run_timeout "$JW_STOP_WAIT" "$JW_OLD_INIT" disable
		jw_run_timeout "$JW_STOP_WAIT" "$JW_OLD_INIT" stop
	fi
	if command -v ubus >/dev/null 2>&1; then
		for sec in jarviswrt jarviswrt-webui jarviswrt_webui; do
			ubus call service delete \
				"{\"name\":\"$sec\"}" >/dev/null 2>&1
		done
	fi
	jw_kill_old_procs
	for f in "$JW_RC_D"/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		[ -d "$f" ] && [ ! -L "$f" ] && continue
		rm -f "$f"
	done
	rm -f "$JW_OLD_INIT" "$JW_RPCD_D/jarviswrt" "$JW_OLD_ACL" "$JW_OLD_MENU" "$JW_OLD_OVERVIEW" "$JW_OLD_MONITOR" "$JW_OLD_SUPERVISOR" \
		"$JW_OLD_WWW_CMD" "$JW_STATE_FILE" "$JW_WEB_STATE_FILE"
	rm -rf "$JW_OLD_WWW" "$JW_OLD_WWW_DIR"
	for f in "$JW_HOTPLUG_D"/*/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		rm -rf "$f"
	done
	for f in "$JW_UCI_DEFAULTS_D"/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		[ "$f" = "$JW_UCI_DEFAULTS_D/99-jarviswrt-key" ] && continue
		rm -rf "$f"
	done
	for f in "$JW_SYSCTL_D"/*jarviswrt* "$JW_MODULES_D"/*jarviswrt* \
		"$JW_PREINIT_D"/*jarviswrt*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		rm -rf "$f"
	done
	# Berkas asing /usr/lib/jarviswrt selain core.sh paket baru.
	for f in "$JW_LIB_DIR"/*; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		[ "$f" = "$JW_LIB_DIR/core.sh" ] && continue
		rm -rf "$f"
	done
	# 2.5: cleanup-old manual TIDAK menulis config uhttpd dan
	# TIDAK restart uhttpd/rpcd (kelas yang dihindari total).
	# Section uhttpd lama tetap terdeteksi diag/leftovers untuk
	# dihapus manual pengguna bila memang sisa JarvisWrt.
	return 0
}

# Port 80 LuCI utama terbukti mendengarkan? Cek /proc/net/tcp{,6}
# state 0A LISTEN, alamat 0.0.0.0 / :: / IP tailscale0, port 0050.
jw_ip_hex() { # ipv4 -> hex little-endian ala /proc/net/tcp
	local a b c d
	IFS=. read -r a b c d <<EOF
$1
EOF
	case "$a$b$c$d" in *[!0-9]*|'') return 1 ;; esac
	printf '%02X%02X%02X%02X' "$d" "$c" "$b" "$a"
}

jw_port80_listening() {
	local ts hex f
	ts=$(jw_tailscale_ip)
	hex=""
	[ -n "$ts" ] && hex=$(jw_ip_hex "$ts" 2>/dev/null)
	for f in "$JW_PROC/net/tcp" "$JW_PROC/net/tcp6"; do
		[ -f "$f" ] || continue
		awk -v tshex="$hex" '
			NR>1 && $4=="0A" {
				split($2, a, ":")
				if (a[2]=="0050" && (a[1]=="00000000" || \
				    a[1]=="00000000000000000000000000000000" || \
				    (tshex!="" && a[1]==tshex))) found=1
			}
			END {exit !found}' "$f" 2>/dev/null && return 0
	done
	return 1
}

# webui_listening = efektif && port 80 listen (bukan klaim config).
jw_webui_listening() {
	jw_webui_effective || return 1
	jw_port80_listening
}

jw_webui_state() {
	if jw_termfile; then echo "nonaktif (mode Hanya Terminal+File)"; return; fi
	if ! jw_enabled; then echo "nonaktif (saklar Remote OFF)"; return; fi
	if ! jw_webui_enabled; then echo nonaktif; return; fi
	if [ -z "$(jw_tailscale_ip)" ]; then echo menunggu-tailscale; return; fi
	if [ "$(jw_rfc1918_filter)" != 0 ]; then
		echo "gagal rfc1918_filter LuCI utama belum 0 (toggle Web UI sekali lagi / jarviswrt diag)"
		return
	fi
	if jw_port80_listening; then echo aktif
	else echo "gagal port 80 LuCI utama tidak mendengarkan"; fi
}

# Acak hex TANPA od/xxd/hexdump/base64: BusyBox OpenWrt Farid tidak
# punya od (bug r1: kunci gagal dibuat saat install). Sumber utama
# UUID acak kernel /proc/sys/kernel/random/uuid (CSPRNG kernel,
# selalu ada di OpenWrt, tanpa perintah eksternal selain cat/tr
# BusyBox). Tiap UUID = 32 hex (~122 bit entropi); gabung secukupnya.
# Cadangan terakhir hexdump/od HANYA bila ada di sistem.
jw_random_hex() { # $1 = jumlah byte -> hex 2x lipat
	local need out u
	need=$(( $1 * 2 )); out=""
	while [ "${#out}" -lt "$need" ]; do
		u=$(cat "${JARVISWRT_UUID_FILE:-$JW_PROC/sys/kernel/random/uuid}" 2>/dev/null | tr -d ' \t\r\n-')
		case "$u" in ''|*[!0-9a-fA-F]*) break ;; esac
		out="$out$u"
	done
	if [ "${#out}" -ge "$need" ]; then
		printf '%s' "$out" | head -c "$need"
		return 0
	fi
	if command -v hexdump >/dev/null 2>&1; then
		head -c "$1" /dev/urandom | hexdump -v -e '1/1 "%02x"'
	elif command -v od >/dev/null 2>&1; then
		head -c "$1" /dev/urandom | od -An -tx1 | tr -d ' \n'
	fi
}

jw_key() {
	[ -f "$JW_KEY_FILE" ] && cat "$JW_KEY_FILE" 2>/dev/null | tr -d ' \t\r\n'
}

jw_write_key() { # $1 = kunci baru; atomik, mode 600
	local dir tmp
	dir=$(dirname "$JW_KEY_FILE")
	mkdir -p "$dir" || return 1
	tmp="$JW_KEY_FILE.tmp.$$"
	( umask 077; printf '%s\n' "$1" > "$tmp" ) || return 1
	chmod 600 "$tmp" 2>/dev/null
	mv "$tmp" "$JW_KEY_FILE" || return 1
	chmod 600 "$JW_KEY_FILE" 2>/dev/null
}

# Buat kunci hanya bila belum ada / terlalu pendek. Upgrade & sysupgrade
# mempertahankan kunci lama (berkas bukan milik paket, ada di keep.d).
jw_ensure_key() {
	local k
	k=$(jw_key)
	if [ "${#k}" -ge 24 ]; then
		chmod 600 "$JW_KEY_FILE" 2>/dev/null
		echo "$k"; return 0
	fi
	k=$(jw_random_hex 24) # 48 karakter hex
	[ "${#k}" -ge 24 ] || return 1
	jw_write_key "$k" || return 1
	echo "$k"
}

jw_regen_key() {
	local k
	k=$(jw_random_hex 24)
	[ "${#k}" -ge 24 ] || return 1
	jw_write_key "$k" || return 1
	# Token konfirmasi lama ikut dibatalkan.
	rm -f "$JW_TMPDIR"/token-* 2>/dev/null
	echo "$k"
}

# Log perintah terbatas: waktu, cmd, hasil. KUNCI TIDAK PERNAH ditulis.
jw_log() { # $1=cmd $2=hasil
	local dir size lines tmp
	dir=$(dirname "$JW_LOG_FILE")
	mkdir -p "$dir" 2>/dev/null || return 0
	printf '%s %s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >> "$JW_LOG_FILE" 2>/dev/null
	size=$(wc -c < "$JW_LOG_FILE" 2>/dev/null); size=${size:-0}
	lines=$(wc -l < "$JW_LOG_FILE" 2>/dev/null); lines=${lines:-0}
	if [ "$size" -gt 32768 ] || [ "$lines" -gt 200 ]; then
		tmp="$JW_LOG_FILE.tmp.$$"
		tail -n 100 "$JW_LOG_FILE" > "$tmp" 2>/dev/null && mv "$tmp" "$JW_LOG_FILE"
	fi
}

jw_tailscale_ip() {
	if [ -n "${JARVISWRT_TAILSCALE_IP+x}" ]; then
		printf '%s' "$JARVISWRT_TAILSCALE_IP"; return
	fi
	ip -4 addr show dev tailscale0 2>/dev/null \
		| sed -n 's/^[[:space:]]*inet \([0-9.]*\)\/.*/\1/p' | head -n 1
}

# 2.8 remot lokal: alamat LAN STB untuk koneksi tanpa Tailscale
# (HP/PC di WiFi/LAN yang sama). Sumber berurutan: status ubus
# interface lan (alamat yang benar-benar aktif), config UCI
# network.lan.ipaddr, lalu alamat br-lan. Kosong = jujur tidak
# terdeteksi, aplikasi jangan menebak.
jw_lan_ip() {
	local v out
	if [ -n "${JARVISWRT_LAN_IP+x}" ]; then
		printf '%s' "$JARVISWRT_LAN_IP"; return
	fi
	out=$(ubus call network.interface.lan status 2>/dev/null)
	if [ -n "$out" ]; then
		v=$(printf '%s' "$out" | jsonfilter -e '@["ipv4-address"][0].address' 2>/dev/null)
		case "$v" in [0-9]*.[0-9]*.[0-9]*.[0-9]*) printf '%s' "$v"; return ;; esac
	fi
	v=$(uci -q get network.lan.ipaddr 2>/dev/null)
	v=${v%%/*}
	case "$v" in [0-9]*.[0-9]*.[0-9]*.[0-9]*) printf '%s' "$v"; return ;; esac
	ip -4 addr show dev br-lan 2>/dev/null \
		| sed -n 's/^[[:space:]]*inet \([0-9.]*\)\/.*/\1/p' | head -n 1
}

# Antarmuka tailscale0 ada? Override sandbox
# JARVISWRT_TAILSCALE_PRESENT=0|1.
jw_tailscale_present() {
	if [ -n "${JARVISWRT_TAILSCALE_PRESENT:-}" ]; then
		[ "$JARVISWRT_TAILSCALE_PRESENT" = 1 ]; return
	fi
	[ -n "$(jw_tailscale_ip)" ] && return 0
	ip link show dev tailscale0 >/dev/null 2>&1
}

# SSH/dropbear: pintu masuk remot lokal DAN jauh (satu layanan,
# dengar semua antarmuka). Port dari config dropbear, bawaan 22.
jw_ssh_port() {
	local p
	p=$(uci -q get dropbear.@dropbear[0].Port 2>/dev/null)
	case "$p" in ''|*[!0-9]*) p=22 ;; esac
	echo "$p"
}

jw_dropbear_installed() {
	[ -x "$JW_INIT_D/dropbear" ] || pidof dropbear >/dev/null 2>&1
}

# SSH benar-benar mendengarkan di portnya? Bukti /proc/net/tcp{,6}.
# Override sandbox JARVISWRT_SSH_LISTENING=0|1.
jw_ssh_listening() {
	if [ -n "${JARVISWRT_SSH_LISTENING:-}" ]; then
		[ "$JARVISWRT_SSH_LISTENING" = 1 ]; return
	fi
	jw_port_listening "$(jw_ssh_port)"
}

jw_json_escape() {
	printf '%s' "$1" | tr -d '\000-\037\177' | sed 's/\\/\\\\/g; s/"/\\"/g'
}

jw_json_str() { printf '"%s"' "$(jw_json_escape "$1")"; }

# Angka bulat valid atau null.
jw_int_or_null() {
	case "$1" in ''|*[!0-9-]*) echo null ;; *) echo "$1" ;; esac
}

jw_devices_count() {
	if [ -f "$JW_LEASES" ]; then
		awk 'NF>=4 {n++} END {print n+0}' "$JW_LEASES" 2>/dev/null
	else
		echo 0
	fi
}

# Array JSON perangkat dari DHCP leases: [{"name":..,"ip":..,"mac":..}]
jw_devices_json() {
	local first=1 expiry mac ip name rest
	printf '['
	if [ -f "$JW_LEASES" ]; then
		while read -r expiry mac ip name rest; do
			[ -n "$mac" ] && [ -n "$ip" ] || continue
			[ "$name" = "*" ] && name=""
			[ "$first" = 1 ] || printf ','
			first=0
			printf '{"name":%s,"ip":%s,"mac":%s}' \
				"$(jw_json_str "$name")" "$(jw_json_str "$ip")" "$(jw_json_str "$mac")"
		done < "$JW_LEASES"
	fi
	printf ']'
}

# --- Deteksi SEMUA WAN (r3) -------------------------------------------
# Sumber kandidat: zone firewall "wan", member mwan3, interface UCI
# bernama WAN/modem/tether, dan device default route. Bukan tebakan
# satu interface "wan" (r2: kartu WAN "-" eth1 padahal internet jalan
# lewat tether/modem). Hanya perintah BusyBox/base: uci ubus ip
# jsonfilter awk sed grep sort.

jw_wan_candidates() {
	{
		# Zone firewall bernama wan: daftar network-nya.
		uci show firewall 2>/dev/null | awk '
			/^firewall\.@zone\[[0-9]+\]\.name=.wan.$/ { z=$0; sub(/\.name=.*/,"",z); wan[z]=1 }
			/^firewall\.@zone\[[0-9]+\]\.(network|list network)=/ {
				sec=$0; sub(/\.(network|list network)=.*/,"",sec)
				val=$0; sub(/^[^=]*=/,"",val); gsub(/'"'"'/,"",val)
				pending[sec]=pending[sec]" "val
			}
			END { for (s in wan) print pending[s] }' | tr ' ' '\n'
		# Member mwan3.
		uci show mwan3 2>/dev/null | sed -n "s/^mwan3\.[^.]*\.interface='\(.*\)'$/\1/p"
		# Interface UCI yang namanya jalur internet.
		uci show network 2>/dev/null | sed -n "s/^network\.\([^.=]*\)=interface$/\1/p" | \
			grep -E '^(wan|wan6|wwan[0-9]*|wwand[0-9]*|tether_[A-Za-z0-9_]+|modem[A-Za-z0-9_]*|usb[0-9]+)$'
		echo wan; echo wan6
		# Device default route (pseudo, dibuang bila sudah ada logisnya).
		ip route show default 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p'
		ip -6 route show default 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p'
	} 2>/dev/null | awk 'NF && !seen[$0]++ && $0!="lan" && $0!="loopback" && \
		$0!="br-lan" && $0!="lo" && $0!="tailscale0" && $0 !~ /^(tun|utun|nikki|clash)/'
}

# Baris default route: "dev gateway src metric" per keluarga.
jw_default_routes() { # $1 = -4 / -6
	ip $1 route show default 2>/dev/null | awk '{
		dev=""; gw=""; src=""; metric=0
		for (i=1;i<=NF;i++) {
			if ($i=="dev") dev=$(i+1)
			else if ($i=="via") gw=$(i+1)
			else if ($i=="src") src=$(i+1)
			else if ($i=="metric") metric=$(i+1)
		}
		if (dev!="") print dev, gw, src, metric
	}'
}

# TSV per WAN: score name device proto up ipv4 ipv6 gw gw6 is_default
# score kecil = tampil dulu (default, lalu up ber-IP, up, down).
jw_wans_tsv() {
	local def4 def6 cand out device l3 proto up ipv4 ipv6 gw gw6 isdef score metric
	local dgw dsrc dmetric seen_dev=""
	def4=$(jw_default_routes -4)
	def6=$(jw_default_routes -6)
	jw_wan_candidates | while read -r cand; do
		[ -n "$cand" ] || continue
		out=$(ubus call "network.interface.$cand" status 2>/dev/null)
		device=""; proto=""; up=false; ipv4=""; ipv6=""; gw=""; gw6=""
		if [ -n "$out" ]; then
			device=$(printf '%s' "$out" | jsonfilter -e '@.l3_device' 2>/dev/null)
			[ -n "$device" ] || device=$(printf '%s' "$out" | jsonfilter -e '@.device' 2>/dev/null)
			proto=$(printf '%s' "$out" | jsonfilter -e '@.proto' 2>/dev/null)
			[ "$(printf '%s' "$out" | jsonfilter -e '@.up' 2>/dev/null)" = true ] && up=true
			ipv4=$(printf '%s' "$out" | jsonfilter -e '@["ipv4-address"][0].address' 2>/dev/null)
			ipv6=$(printf '%s' "$out" | jsonfilter -e '@["ipv6-address"][0].address' 2>/dev/null)
			gw=$(printf '%s' "$out" | tr ',{}[]' '\n' | awk '/"target": *"0\.0\.0\.0"/{f=1} f&&/"nexthop":/{gsub(/[" ]/,"");sub(/nexthop:/,"");print;exit}')
			gw6=$(printf '%s' "$out" | tr ',{}[]' '\n' | awk '/"target": *"::"/{f=1} f&&/"nexthop":/{gsub(/[" ]/,"");sub(/nexthop:/,"");print;exit}')
		else
			# Pseudo dari default route: hanya bila device ini benar
			# memegang default route (anti WAN hantu AKTIF tanpa IP).
			printf '%s\n%s\n' "$def4" "$def6" | awk -v d="$cand" '$1==d{f=1} END{exit !f}' || continue
			ip link show dev "$cand" >/dev/null 2>&1 || continue
			device="$cand"; proto="route"; up=true
		fi
		[ -n "$device" ] || device="$cand"
		# Pseudo device yang sudah diwakili interface logis: buang.
		if [ "$cand" = "$device" ]; then
			case " $seen_dev " in *" $device "*) continue ;; esac
		fi
		seen_dev="$seen_dev $device"
		# IP/gateway cadangan dari ip addr + default route device ini.
		[ -n "$ipv4" ] || ipv4=$(ip -4 addr show dev "$device" 2>/dev/null \
			| sed -n 's/^[[:space:]]*inet \([0-9.]*\)\/.*/\1/p' | head -n 1)
		[ -n "$ipv6" ] || ipv6=$(ip -6 addr show dev "$device" scope global 2>/dev/null \
			| sed -n 's/^[[:space:]]*inet6 \([0-9a-fA-F:]*\)\/.*/\1/p' | head -n 1)
		isdef=false; metric=""
		dmetric=$(printf '%s\n' "$def4" | awk -v d="$device" '$1==d{print $4;exit}')
		[ -n "$dmetric" ] && metric="$dmetric"
		dgw=$(printf '%s\n' "$def4" | awk -v d="$device" '$1==d{print $2;exit}')
		dsrc=$(printf '%s\n' "$def4" | awk -v d="$device" '$1==d{print $3;exit}')
		if printf '%s\n' "$def4" | awk -v d="$device" '$1==d{f=1} END{exit !f}'; then
			isdef=true; up=true
			[ -n "$gw" ] || gw="$dgw"
			[ -n "$ipv4" ] || ipv4="$dsrc"
		fi
		dgw=$(printf '%s\n' "$def6" | awk -v d="$device" '$1==d{print $2;exit}')
		if printf '%s\n' "$def6" | awk -v d="$device" '$1==d{f=1} END{exit !f}'; then
			isdef=true; up=true
			[ -n "$gw6" ] || gw6="$dgw"
		fi
		if [ "$isdef" = true ]; then score=0
		elif [ "$up" = true ] && { [ -n "$ipv4" ] || [ -n "$ipv6" ]; }; then score=1
		elif [ "$up" = true ]; then score=2
		else score=3; fi
		printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' \
			"$score" "$cand" "$device" "$proto" "$up" "$ipv4" "$ipv6" "$gw" "$gw6" "$isdef" "$metric"
	done | awk -F '|' '
		# Gabung wan+wan6 device sama jadi satu baris (IPv6 ikut).
		{
			key=$3
			if (key in row) {
				split(row[key], a, "|")
				if (a[7]=="" && $7!="") a[7]=$7
				if (a[9]=="" && $9!="") a[9]=$9
				if ($5=="true") a[5]="true"
				if ($10=="true") { a[10]="true"; a[1]=0 }
				if (a[11]=="" && $11!="") a[11]=$11
				if ($1<a[1]) a[1]=$1
				row[key]=a[1]"|"a[2]"|"a[3]"|"a[4]"|"a[5]"|"a[6]"|"a[7]"|"a[8]"|"a[9]"|"a[10]"|"a[11]
			} else { row[key]=$0; order[++n]=key }
		}
		END {
			# Jalur utama = default route metric terkecil (IPv4).
			# Metric sama = utama bersama (ECMP), ditandai apa adanya.
			min=""
			for (i=1;i<=n;i++) { split(row[order[i]], a, "|")
				if (a[10]=="true" && a[11]!="") { if (min=="" || a[11]+0<min+0) min=a[11] } }
			for (i=1;i<=n;i++) { split(row[order[i]], a, "|")
				prim="false"
				if (a[10]=="true" && (min=="" || a[11]==min)) prim="true"
				print row[order[i]]"|"prim }
		}' | sort -t "|" -k1,1n -k11,11n -k2,2
}

jw_wans_json() { # array JSON; TSV dari stdin bila diberi, else deteksi
	local first=1 score name device proto up ipv4 ipv6 gw gw6 isdef metric isprim
	printf '['
	while IFS="|" read -r score name device proto up ipv4 ipv6 gw gw6 isdef metric isprim; do
		[ -n "$name" ] || continue
		local active=false
		if [ "$up" = true ] && { [ -n "$ipv4" ] || [ -n "$ipv6" ]; }; then
			active=true
		fi
		printf '%s{"name":%s,"device":%s,"proto":%s,"up":%s,"active":%s,"ipv4":%s,"ipv6":%s,"gateway":%s,"gateway6":%s,"is_default":%s,"metric":%s,"is_primary":%s}' \
			"$([ "$first" = 1 ] && echo '' || echo ',')" \
			"$(jw_json_str "$name")" "$(jw_json_str "$device")" \
			"$([ -n "$proto" ] && jw_json_str "$proto" || echo null)" "$up" "$active" \
			"$([ -n "$ipv4" ] && jw_json_str "$ipv4" || echo null)" \
			"$([ -n "$ipv6" ] && jw_json_str "$ipv6" || echo null)" \
			"$([ -n "$gw" ] && jw_json_str "$gw" || echo null)" \
			"$([ -n "$gw6" ] && jw_json_str "$gw6" || echo null)" "$isdef" \
			"$(jw_int_or_null "$metric")" "${isprim:-false}"
		first=0
	done
	printf ']'
}

jw_wan() { # kompatibel lama: "device ipv4" WAN default/pertama
	jw_wans_tsv | head -n 1 | awk -F '|' '{print $3, $6}'
}

jw_nikki_running() {
	[ -x "$JW_NIKKI_INIT" ] || return 1
	pidof mihomo >/dev/null 2>&1 && return 0
	pidof clash >/dev/null 2>&1 && return 0
	pidof nikki >/dev/null 2>&1 && return 0
	ubus call service list '{"name":"nikki"}' 2>/dev/null \
		| grep -Eq '"instances":\{[^}]' && return 0
	return 1
}

# --- Kontrol layanan whitelist (2.1) ----------------------------------
# Pemetaan TETAP kunci -> nama init script kandidat (urutan coba).
# Tidak ada shell bebas: jarviswrt-cmd hanya meneruskan kunci+aksi dari
# daftar perintah tetap ke sini. Layanan tidak terpasang (init script
# tidak ada/tidak executable) = error jujur not_installed, bukan sukses
# palsu. Ini hanya memanggil init script layanan LAIN sekali jalan;
# JarvisWrt sendiri tetap tanpa daemon/init/rc.d.
jw_svc_candidates() { # $1=kunci
	case "$1" in
	openclash) echo "openclash" ;;
	tomato) echo "tomato tomato-tunnel tomatotunnel" ;;
	nikki) echo "nikki" ;;
	adguard) echo "adguardhome adguard-home" ;;
	controlmanager) echo "controlmanager" ;;
	firewall) echo "firewall" ;;
	rpcd) echo "rpcd" ;;
	uhttpd) echo "uhttpd" ;;
	*) return 1 ;;
	esac
}

jw_svc_label() { # $1=kunci -> nama tampil untuk pesan
	case "$1" in
	openclash) echo "OpenClash" ;;
	tomato) echo "Tomato" ;;
	nikki) echo "Nikki" ;;
	adguard) echo "AdGuard Home" ;;
	controlmanager) echo "Control Manager" ;;
	firewall) echo "Firewall" ;;
	rpcd) echo "rpcd" ;;
	uhttpd) echo "uhttpd" ;;
	*) echo "$1" ;;
	esac
}

# Cetak path init script terpasang untuk kunci, atau gagal (rc 1).
# Override lama JARVISWRT_NIKKI_INIT/JARVISWRT_UHTTPD_INIT dihormati.
jw_svc_init() { # $1=kunci
	local name
	# Control Manager sengaja tanpa init script (keamanan boot):
	# terpasang = CLI /usr/bin/controlmanager ada.
	if [ "$1" = controlmanager ]; then
		[ -x /usr/bin/controlmanager ] && { echo "/usr/bin/controlmanager"; return 0; }
		return 1
	fi
	case "$1" in
	nikki) [ -x "$JW_NIKKI_INIT" ] && { echo "$JW_NIKKI_INIT"; return 0; } ;;
	uhttpd) [ -x "$JW_UHTTPD_INIT" ] && { echo "$JW_UHTTPD_INIT"; return 0; } ;;
	esac
	for name in $(jw_svc_candidates "$1"); do
		if [ -x "$JW_INIT_D/$name" ]; then
			echo "$JW_INIT_D/$name"; return 0
		fi
	done
	return 1
}

# Enabled = symlink rc.d S<nn><nama> (pola rc.common enable).
jw_svc_enabled() { # $1=nama init
	local f
	for f in "$JW_RC_D"/S[0-9][0-9]"$1"; do
		[ -L "$f" ] && return 0
	done
	return 1
}

# Running BusyBox-safe tanpa od/ss dan tanpa memanggil init status
# (init script sebagian layanan berat di-source): instance procd via
# ubus, pidof nama proses yang dikenal, khusus firewall tabel nft fw4,
# uhttpd juga terbukti dari port 80 yang mendengarkan.
jw_svc_running() { # $1=kunci $2=nama init
	local p
	case "$1" in
	firewall)
		command -v nft >/dev/null 2>&1 && \
			nft list table inet fw4 >/dev/null 2>&1 && return 0
		return 1 ;;
	esac
	ubus call service list "{\"name\":\"$2\"}" 2>/dev/null \
		| grep -Eq '"instances":\{[^}]' && return 0
	case "$1" in
	openclash) set -- clash clash_meta openclash ;;
	tomato) set -- tomato tomato-tunnel tomatotunnel ;;
	nikki) set -- mihomo clash nikki ;;
	adguard) set -- AdGuardHome adguardhome adguard-home ;;
	controlmanager)
		# Jalan = tabel nft filter terpasang (tanpa init/procd).
		command -v nft >/dev/null 2>&1 && nft list table inet controlmanager >/dev/null 2>&1 && return 0
		return 1 ;;
	rpcd) set -- rpcd ;;
	uhttpd)
		pidof uhttpd >/dev/null 2>&1 && return 0
		jw_port80_listening && return 0
		return 1 ;;
	*) return 1 ;;
	esac
	for p in "$@"; do
		pidof "$p" >/dev/null 2>&1 && return 0
	done
	return 1
}

# Objek JSON services: semua kunci selalu ada, jujur per layanan.
jw_services_json() {
	local first=1 key init name installed running enabled
	printf '{'
	for key in openclash tomato nikki adguard controlmanager firewall rpcd uhttpd; do
		init=$(jw_svc_init "$key")
		if [ -n "$init" ]; then
			installed=true; name=$(basename "$init")
			if jw_svc_running "$key" "$name"; then running=true; else running=false; fi
			if [ "$key" = controlmanager ]; then
				[ "$(uci -q get controlmanager.main.enabled 2>/dev/null)" = 1 ] && enabled=true || enabled=false
			elif jw_svc_enabled "$name"; then enabled=true; else enabled=false; fi
		else
			installed=false; running=false; enabled=false
		fi
		[ "$first" = 1 ] || printf ','
		first=0
		printf '"%s":{"installed":%s,"running":%s,"enabled":%s}' \
			"$key" "$installed" "$running" "$enabled"
	done
	printf '}'
}

# Jalankan aksi layanan whitelist. rc: 0 ok, 2 not_installed, 1 gagal.
# JW_SVC_INIT_NAME diisi nama init yang dipakai (untuk data respons).
# enable = init enable + start; disable = init stop + disable (disable
# tetap dijalankan walau stop gagal, tapi hasil akhir jujur gagal);
# restart = init restart.
JW_SVC_INIT_NAME=""
# Flag UCI enabled/enable layanan: Nikki/OpenClash/AdGuard menolak
# start diam-diam (exit 0) bila flag-nya 0 — akar "Enable Berhasil
# tapi tetap MATI" di STB Farid. Set dulu sebelum start, 0 saat
# disable, hanya opsi yang memang ada di config layanan itu.
jw_svc_setuci() { # $1=kunci $2=0|1
	local cfg sec opt
	case "$1" in
	openclash) set -- openclash ;;
	tomato) set -- tomato tomato-tunnel tomatotunnel ;;
	nikki) set -- nikki ;;
	adguard) set -- adguardhome adguard-home ;;
	*) return 0 ;;
	esac
	for cfg in "$@"; do
		[ -f "/etc/config/$cfg" ] || continue
		for sec in $(uci -q show "$cfg" 2>/dev/null \
			| sed -n "s/^$cfg\.\([^.=]*\)=.*/\1/p" | sort -u); do
			for opt in enabled enable; do
				uci -q get "$cfg.$sec.$opt" >/dev/null 2>&1 \
					&& uci set "$cfg.$sec.$opt=$2"
			done
		done
		uci commit "$cfg" >/dev/null 2>&1
	done
}

jw_svc_action() { # $1=kunci $2=restart|enable|disable
	local init rc=0 i=0
	# Control Manager tanpa init: enable=start, disable=stop, restart=apply.
	if [ "$1" = controlmanager ]; then
		[ -x /usr/bin/controlmanager ] || return 2
		JW_SVC_INIT_NAME="controlmanager"
		case "$2" in
		enable) timeout 90 /usr/bin/controlmanager start >/dev/null 2>&1 || rc=1 ;;
		disable) timeout 30 /usr/bin/controlmanager stop >/dev/null 2>&1 || rc=1 ;;
		restart) timeout 90 /usr/bin/controlmanager apply >/dev/null 2>&1 || rc=1 ;;
		esac
		if [ "$2" = disable ]; then
			jw_svc_running controlmanager controlmanager && rc=1
		elif [ "$2" = enable ]; then
			jw_svc_running controlmanager controlmanager || rc=1
		fi
		return $rc
	fi
	init=$(jw_svc_init "$1") || return 2
	JW_SVC_INIT_NAME=$(basename "$init")
	case "$2" in
	restart)
		jw_svc_setuci "$1" 1
		"$init" restart >/dev/null 2>&1 || rc=1
		jw_svc_running "$1" "$JW_SVC_INIT_NAME" \
			|| "$init" start >/dev/null 2>&1 ;;
	enable)
		jw_svc_setuci "$1" 1
		"$init" enable >/dev/null 2>&1 || rc=1
		[ "$rc" = 0 ] && { "$init" start >/dev/null 2>&1 || rc=1; } ;;
	disable)
		jw_svc_setuci "$1" 0
		"$init" stop >/dev/null 2>&1 || rc=1
		"$init" disable >/dev/null 2>&1 || rc=1 ;;
	*) return 1 ;;
	esac
	# Verifikasi keadaan sebenarnya, bukan kode keluar init:
	# enable/restart wajib proses jalan, disable wajib berhenti.
	if [ "$2" = disable ]; then
		while jw_svc_running "$1" "$JW_SVC_INIT_NAME" && [ "$i" -lt 5 ]; do
			sleep 1; i=$((i + 1))
		done
		jw_svc_running "$1" "$JW_SVC_INIT_NAME" && rc=1
	else
		while ! jw_svc_running "$1" "$JW_SVC_INIT_NAME" && [ "$i" -lt 10 ]; do
			sleep 1; i=$((i + 1))
		done
		jw_svc_running "$1" "$JW_SVC_INIT_NAME" || rc=1
	fi
	return $rc
}

# Port TCP mendengarkan? /proc/net/tcp{,6} state 0A LISTEN.
jw_port_listening() { # $1=port desimal
	local hex f
	hex=$(printf '%04X' "$1" 2>/dev/null) || return 1
	for f in "$JW_PROC/net/tcp" "$JW_PROC/net/tcp6"; do
		[ -f "$f" ] || continue
		awk -v p="$hex" '
			NR>1 && $4=="0A" { split($2, a, ":"); if (a[2]==p) found=1 }
			END {exit !found}' "$f" 2>/dev/null && return 0
	done
	return 1
}

# Port pertama dari nilai listen_http uci ("0.0.0.0:80 [::]:80" / "80").
jw_listen_http_port() { # $1=nilai listen_http
	local first port
	first=$(printf '%s' "$1" | awk '{print $1}')
	case "$first" in
	*:*) port=${first##*:} ;;
	*) port=$first ;;
	esac
	case "$port" in ''|*[!0-9]*) return 1 ;; esac
	echo "$port"
}

# --- Path menu LuCI asli dari menu.d terpasang (2.2) -----------------
# Kunci menu.d (mis. "admin/services/nikki") adalah path LuCI ASLI
# di router itu — dibaca, bukan ditebak. detected=false berarti
# path adalah standar terbaik dan APK harus menandainya belum
# terverifikasi di router tersebut. Tomato tidak punya standar
# yang kami yakini -> path null bila tidak terdeteksi.
JW_MENU_KEYS=""
JW_MENU_KEYS_LOADED=0
jw_menu_keys() {
	if [ "$JW_MENU_KEYS_LOADED" = 0 ]; then
		# Pindai lokasi menu SEBENARNYA di STB, bukan tebakan:
		# 1) kunci menu.d modern ("admin/system/tinyfm",
		#    "admin/Nas/tinyfm", variasi lain apa pun);
		# 2) controller LuCI lama: entry({"admin","Nas","tinyfm"})
		#    di /usr/lib/lua/luci/controller/**.lua.
		# Link File Manager mengikuti lokasi yang ketemu ini.
		JW_MENU_KEYS=$(
			grep -h -o '"admin/[^"]*"' \
				"$JW_MENU_D"/*.json 2>/dev/null | tr -d '"'
			grep -r -h -o 'entry[[:space:]]*([[:space:]]*{[^}]*}' \
				"$JW_CONTROLLER_D" 2>/dev/null \
			| sed 's/^entry[[:space:]]*([[:space:]]*{//; s/}$//' \
			| tr ',' '\n' \
			| sed 's/^[[:space:]]*["'\'']//; s/["'\''][[:space:]]*$//' \
			| awk 'NF { if ($0 == "admin") { if (path != "") print path; path = $0 }
				else if (path != "") path = path "/" $0 }
				END { if (path != "") print path }'
		)
		JW_MENU_KEYS_LOADED=1
	fi
	printf '%s\n' "$JW_MENU_KEYS"
}

# Cetak "path detected(0/1)": segmen terakhir kunci menu cocok pola
# $1 (regex), terpendek menang (induk sebelum subhalaman).
jw_luci_path_for() { # $1=pola segmen $2=standar (boleh kosong)
	local found
	found=$(jw_menu_keys | awk -v pat="$1" '
		{ n=split($0, a, "/"); seg=tolower(a[n]);
		  if (seg ~ "^(" pat ")$")
			print length($0), $0 }' | sort -n | head -n 1 \
		| cut -d" " -f2-)
	if [ -n "$found" ]; then
		echo "$found 1"
	elif [ -n "$2" ]; then
		echo "$2 0"
	else
		echo " 0"
	fi
}

jw_luci_path_entry() { # $1=pola $2=standar
	local res path det
	res=$(jw_luci_path_for "$1" "$2")
	det=${res##* }; path=${res% *}
	[ "$path" = "$det" ] && path=""
	printf '{"path":%s,"detected":%s}' \
		"$([ -n "$path" ] && jw_json_str "$path" || echo null)" \
		"$([ "$det" = 1 ] && echo true || echo false)"
}

jw_luci_paths_json() {
	printf '{"openclash":%s,"tomato":%s,"nikki":%s,"adguard":%s,"controlmanager":%s,"jarviswrt":%s,"tinyfm":%s}' \
		"$(jw_luci_path_entry 'openclash' 'admin/services/openclash')" \
		"$(jw_luci_path_entry 'tomato|tomato-tunnel|tomatotunnel' '')" \
		"$(jw_luci_path_entry 'nikki' 'admin/services/nikki')" \
		"$(jw_luci_path_entry 'adguardhome|adguard-home|adguard' 'admin/services/adguardhome')" \
		"$(jw_luci_path_entry 'controlmanager' 'admin/services/control-manager')" \
		"$(jw_luci_path_entry 'jarviswrt' 'admin/services/jarviswrt')" \
		"$(jw_luci_path_entry 'tinyfm|tinyfilemanager' 'admin/system/tinyfm')"
}

jw_leftovers_json() { # $1 opsional: daftar leftovers siap pakai
	local first=1 line
	printf '['
	if [ -n "${1:-}" ]; then printf '%s\n' "$1"; else jw_leftovers; fi \
	| while IFS= read -r line; do
		[ -n "$line" ] || continue
		printf '%s%s' "$([ "$first" = 1 ] && echo '' || echo ',')" \
			"$(jw_json_str "$line")"
		first=0
	done
	printf ']'
}

# Deteksi Tiny File Manager best-effort & jujur:
# {"installed":bool,"port":number|null,"path":string}
# Terpasang bila ada config UCI / docroot /www/tinyfilemanager / menu
# LuCI NAS / init tinyfilemanager. Di builder Farid TinyFM dilayani
# uhttpd UTAMA (menu NAS LuCI, iframe /tinyfilemanager/), jadi port =
# listen_http uhttpd.main; instance uhttpd khusus ber-home tinyfile-
# manager dan opsi port di config TinyFM dicek lebih dulu. Tidak
# terpasang -> port null, path "". Port tidak diketahui -> null.
jw_tinyfm_json() {
	local installed=false port="" path="" v sec home lh
	local luci_res luci_path luci_det behind auth
	# Path menu LuCI asli hasil PINDAI menu.d + controller di STB
	# (admin/system/tinyfm, admin/Nas/tinyfm, variasi lain); menu LuCI = di belakang login
	# LuCI, jadi APK membuka /cgi-bin/luci/<luci_path> memakai
	# sesi LuCI yang sama. Path langsung /tinyfilemanager/ punya
	# login TinyFM sendiri. detected=false: luci_path standar
	# belum terverifikasi, auth jujur "unknown".
	luci_res=$(jw_luci_path_for 'tinyfm|tinyfilemanager' \
		'admin/system/tinyfm')
	luci_det=${luci_res##* }; luci_path=${luci_res% *}
	if [ -f "$JW_TINYFM_CFG" ] || [ -d "$JW_TINYFM_WWW" ] || \
	   [ -d /www/tinyfm ] || [ -f "$JW_TINYFM_MENU" ] || \
	   ls "$JW_MENU_D"/*tiny* >/dev/null 2>&1 || \
	   [ -x "$JW_TINYFM_INIT" ] || [ "$luci_det" = 1 ]; then
		installed=true; path="/tinyfilemanager/"
	fi
	if [ "$installed" = false ]; then
		printf '{"installed":false,"port":null,"path":"","luci_path":null,"luci_detected":false,"behind_luci_login":false,"auth":"unknown"}'
		return 0
	fi
	if [ "$luci_det" = 1 ]; then
		behind=true; auth=luci
	else
		behind=false; auth=unknown
	fi
	# Opsi port eksplisit di config TinyFM (bila ada).
	v=$(uci -q get tinyfilemanager.@main[0].port 2>/dev/null)
	[ -n "$v" ] || v=$(uci -q get tinyfilemanager.main.port 2>/dev/null)
	case "$v" in ''|*[!0-9]*) ;; *) port=$v ;; esac
	# Instance uhttpd khusus yang home-nya TinyFM: path akar instance.
	if [ -z "$port" ]; then
		for sec in $(uci -q show uhttpd 2>/dev/null \
			| sed -n 's/^uhttpd\.\([^.=]*\)=uhttpd$/\1/p'); do
			home=$(uci -q get "uhttpd.$sec.home" 2>/dev/null)
			case "$home" in
			*tinyfilemanager*)
				lh=$(uci -q get "uhttpd.$sec.listen_http" 2>/dev/null)
				port=$(jw_listen_http_port "$lh")
				[ -n "$port" ] && { path="/"; break; }
				;;
			esac
		done
	fi
	# Bawaan builder: uhttpd utama melayani /www/tinyfilemanager/.
	if [ -z "$port" ]; then
		home=$(uci -q get uhttpd.main.home 2>/dev/null)
		case "$home" in
		''|/www|/www/)
			lh=$(uci -q get uhttpd.main.listen_http 2>/dev/null)
			port=$(jw_listen_http_port "$lh")
			if [ -z "$port" ] && jw_port_listening 80; then port=80; fi
			;;
		esac
	fi
	printf '{"installed":true,"port":%s,"path":%s,"luci_path":%s,"luci_detected":%s,"behind_luci_login":%s,"auth":%s}' \
		"$(jw_int_or_null "$port")" "$(jw_json_str "$path")" \
		"$(jw_json_str "$luci_path")" \
		"$([ "$luci_det" = 1 ] && echo true || echo false)" \
		"$behind" "$(jw_json_str "$auth")"
}

# Objek data status sesuai protokol (tanpa pembungkus ok/cmd).
# Status WiFi sungguhan: radio ada/tidak, enabled = ada radio yang
# tidak disabled di UCI, running = ada interface wireless yang up.
jw_wifi_json() {
	local present=false enabled=false running=false sec dis d
	for sec in $(uci -q show wireless 2>/dev/null \
		| sed -n 's/^wireless\.\([^.=]*\)=wifi-device$/\1/p'); do
		present=true
		dis=$(uci -q get "wireless.$sec.disabled" 2>/dev/null)
		[ "$dis" = 1 ] || enabled=true
	done
	for d in /sys/class/net/*; do
		[ -d "$d/wireless" ] || [ -e "$d/phy80211" ] || continue
		[ "$(cat "$d/operstate" 2>/dev/null)" = up ] && running=true
	done
	printf '{"present":%s,"enabled":%s,"running":%s}' "$present" "$enabled" "$running"
}

jw_status_json() {
	local hostname uptime_s load1 mem_total mem_avail temp_c
	local wan wan_iface wan_ip wans wans_tsv nikki ts_ip count
	local lan_ip ts_present ssh_port ssh_listening webui_url_lan
	hostname=$(uci -q get system.@system[0].hostname 2>/dev/null)
	[ -n "$hostname" ] || hostname=$(cat "$JW_PROC/sys/kernel/hostname" 2>/dev/null)
	[ -n "$hostname" ] || hostname="OpenWrt"
	uptime_s=$(awk '{printf "%d", $1}' "$JW_PROC/uptime" 2>/dev/null)
	load1=$(awk '{print $1}' "$JW_PROC/loadavg" 2>/dev/null)
	case "$load1" in ''|*[!0-9.]*) load1=null ;; esac
	mem_total=$(awk '/^MemTotal:/ {print $2}' "$JW_PROC/meminfo" 2>/dev/null)
	mem_avail=$(awk '/^MemAvailable:/ {print $2}' "$JW_PROC/meminfo" 2>/dev/null)
	temp_c=null
	local f v max=0
	for f in "$JW_THERMAL_DIR"/thermal_zone*/temp; do
		[ -f "$f" ] || continue
		v=$(cat "$f" 2>/dev/null)
		case "$v" in ''|*[!0-9]*) continue ;; esac
		[ "$v" -gt "$max" ] && max=$v
	done
	[ "$max" -gt 0 ] && temp_c=$(awk -v v="$max" 'BEGIN {printf "%.1f", v/1000}')
	wans_tsv=$(jw_wans_tsv)
	wans=$(printf '%s\n' "$wans_tsv" | jw_wans_json)
	# WAN utama hanya dari interface AKTIF (up + ber-IP); yang
	# mati/tidak ber-IP tetap ada di wans dengan active=false
	# agar APK menyaringnya, tapi tidak jadi wan_iface/wan_ip.
	wan=$(printf '%s\n' "$wans_tsv" | awk -F '|' \
		'$5=="true" && ($6!="" || $7!="") {print $3, $6; exit}')
	wan_iface=${wan%% *}; wan_ip=${wan#* }
	[ "$wan_ip" = "$wan" ] && wan_ip=""
	if jw_nikki_running; then nikki=true; else nikki=false; fi
	ts_ip=$(jw_tailscale_ip)
	lan_ip=$(jw_lan_ip)
	if jw_tailscale_present; then ts_present=true; else ts_present=false; fi
	ssh_port=$(jw_ssh_port)
	if jw_ssh_listening; then ssh_listening=true; else ssh_listening=false; fi
	count=$(jw_devices_count)
	local remote_en webui_en webui_port webui_url webui_listening webui_state webui_error
	if jw_enabled; then remote_en=true; else remote_en=false; fi
	if jw_webui_enabled; then webui_en=true; else webui_en=false; fi
	if jw_webui_listening; then webui_listening=true; else webui_listening=false; fi
	webui_state=$(jw_webui_state)
	webui_error=""
	case "$webui_state" in gagal*) webui_error=${webui_state#gagal } ;; esac
	[ "$webui_listening" = true ] && { webui_state="aktif"; webui_error=""; }
	local boot_left boot_clean
	boot_left=$(jw_leftovers)
	if [ -z "$boot_left" ]; then boot_clean=true; else boot_clean=false; fi
	webui_port=80
	webui_url=""
	# Mode termfile: LuCI tertutup dari tailnet, URL tidak ditawarkan.
	if [ -n "$ts_ip" ] && ! jw_termfile; then
		webui_url="http://$ts_ip/cgi-bin/luci/"
	fi
	# 2.8: LuCI lokal via LAN selalu jalan dari jaringan sendiri
	# (mode termfile hanya menutup jalur Tailscale, bukan LAN).
	webui_url_lan=""
	[ -n "$lan_ip" ] && webui_url_lan="http://$lan_ip/cgi-bin/luci/"
	local access_mode
	access_mode=$(jw_access_mode)
	printf '{"hostname":%s,"uptime_s":%s,"load1":%s,"mem_total_kb":%s,"mem_avail_kb":%s,"temp_c":%s,"wan_iface":%s,"wan_ip":%s,"wans":%s,"nikki":%s,"devices_count":%s,"tailscale_ip":%s,"lan_ip":%s,"tailscale_present":%s,"ssh_port":%s,"ssh_listening":%s,"remote_addresses":{"lan":%s,"tailscale":%s},"agent":"2.9","access_mode":%s,"remote_enabled":%s,"webui_enabled":%s,"webui_port":%s,"webui_url":%s,"webui_url_lan":%s,"webui_listening":%s,"webui_state":%s,"webui_error":%s,"wifi":%s,"services":%s,"tinyfm":%s,"luci_paths":%s,"boot":{"clean":%s,"leftovers":%s}}' \
		"$(jw_json_str "$hostname")" \
		"$(jw_int_or_null "$uptime_s")" "$load1" \
		"$(jw_int_or_null "$mem_total")" "$(jw_int_or_null "$mem_avail")" \
		"$temp_c" \
		"$([ -n "$wan_iface" ] && jw_json_str "$wan_iface" || echo null)" \
		"$([ -n "$wan_ip" ] && jw_json_str "$wan_ip" || echo null)" \
		"$wans" "$nikki" "$(jw_int_or_null "$count")" \
		"$([ -n "$ts_ip" ] && jw_json_str "$ts_ip" || echo null)" \
		"$([ -n "$lan_ip" ] && jw_json_str "$lan_ip" || echo null)" \
		"$ts_present" "$(jw_int_or_null "$ssh_port")" "$ssh_listening" \
		"$([ -n "$lan_ip" ] && jw_json_str "$lan_ip" || echo null)" \
		"$([ -n "$ts_ip" ] && jw_json_str "$ts_ip" || echo null)" \
		"$(jw_json_str "$access_mode")" \
		"$remote_en" "$webui_en" "$(jw_int_or_null "$webui_port")" \
		"$([ -n "$webui_url" ] && jw_json_str "$webui_url" || echo null)" \
		"$([ -n "$webui_url_lan" ] && jw_json_str "$webui_url_lan" || echo null)" \
		"$webui_listening" "$(jw_json_str "$webui_state")" \
		"$([ -n "$webui_error" ] && jw_json_str "$webui_error" || echo null)" \
		"$(jw_wifi_json)" "$(jw_services_json)" "$(jw_tinyfm_json)" \
		"$(jw_luci_paths_json)" \
		"$boot_clean" "$(jw_leftovers_json "$boot_left")"
}

# Token konfirmasi reboot/poweroff: sekali pakai, 60 detik, terikat cmd.
jw_token_issue() { # $1=cmd -> mencetak token
	local tok tmp
	mkdir -p "$JW_TMPDIR" || return 1
	chmod 700 "$JW_TMPDIR" 2>/dev/null
	tok=$(jw_random_hex 16)
	tmp="$JW_TMPDIR/token-$1.tmp.$$"
	( umask 077; printf '%s %s\n' "$tok" "$(( $(date +%s) + 60 ))" > "$tmp" ) || return 1
	mv "$tmp" "$JW_TMPDIR/token-$1" || return 1
	echo "$tok"
}

jw_token_consume() { # $1=cmd $2=token -> 0 bila sah (token selalu hangus)
	local claimed tok exp now
	mkdir -p "$JW_TMPDIR" 2>/dev/null
	claimed="$JW_TMPDIR/token-$1.claimed.$$"
	# rename atomik: hanya satu pemakai yang berhasil mengambil token.
	mv "$JW_TMPDIR/token-$1" "$claimed" 2>/dev/null || return 1
	read -r tok exp < "$claimed"
	rm -f "$claimed"
	now=$(date +%s)
	[ -n "$2" ] && [ "$2" = "$tok" ] || return 1
	case "$exp" in ''|*[!0-9]*) return 1 ;; esac
	[ "$now" -le "$exp" ]
}


# --- File Manager native mode termfile (2.4) --------------------------
# Hanya dipanggil jarviswrt-cmd saat access_mode=termfile (gerbang di
# sana). Sekali jalan lalu keluar, tanpa proses menetap. Pemegang
# kunci+SSH pada dasarnya root (Terminal juga root), jadi batas di
# sini adalah pengaman kecelakaan + validasi masukan, bukan tembok
# keamanan baru: path absolut, tanpa kontrol/newline, komponen
# .. dan . ditolak, slash ganda dirapikan, hapus/timpa path sistem
# kritis ditolak (termasuk target symlink bila readlink -f ada).
# base64 wajib untuk download/upload: tidak ada = error no_base64
# jujur, tidak ada pengganti diam-diam.

jw_has_base64() { command -v "$JW_BASE64" >/dev/null 2>&1; }

# Normalisasi+validasi path. Cetak path bersih atau gagal rc1.
jw_file_path() { # $1=path mentah
	local p clean
	p=$1
	[ -n "$p" ] || return 1
	case "$p" in /*) ;; *) return 1 ;; esac
	# Tolak karakter kontrol (termasuk newline/tab/DEL).
	clean=$(printf '%s' "$p" | tr -d '\001-\037\177')
	[ "$clean" = "$p" ] || return 1
	# Rapikan slash ganda + buang slash akhir (kecuali root).
	p=$(printf '%s' "$p" | sed 's://*:/:g')
	while [ "$p" != / ]; do
		case "$p" in */) p=${p%/} ;; *) break ;; esac
	done
	[ -n "$p" ] || return 1
	# Komponen .. atau . di mana pun ditolak (anti lolos dari cek
	# path kritis lewat /etc/../etc dsb).
	case "$p" in */../*|*/..|*/./*|*/.) return 1 ;; esac
	printf '%s' "$p"
}

# Path sistem kritis: tidak boleh dihapus/ditimpa sebagai target
# persis (isi di dalamnya tetap bisa dikelola satu-satu).
jw_file_protected() { # $1=path bersih
	case "$1" in
	/|/etc|/usr|/bin|/sbin|/lib|/lib64|/overlay|/rom|/proc|/sys|\
	/dev|/www|/root|/etc/config|/etc/init.d|/etc/rc.d|/usr/bin|\
	/usr/sbin|/usr/lib|/usr/share|/bin/busybox|/usr/bin/busybox)
		return 0 ;;
	esac
	return 1
}

# Target symlink ter-resolve bila readlink -f tersedia (BusyBox
# readlink -f umumnya ada); kosong bila tidak bisa.
jw_file_resolved() { # $1=path
	readlink -f "$1" 2>/dev/null
}

jw_file_type() { # $1=path
	if [ -L "$1" ]; then echo link
	elif [ -d "$1" ]; then echo dir
	elif [ -f "$1" ]; then echo file
	else echo other; fi
}

# Ukuran byte: stat bila ada; cadangan wc -c untuk berkas biasa;
# direktori/lainnya 0. Selalu angka.
jw_file_size() { # $1=path
	local s
	s=$(stat -c %s "$1" 2>/dev/null)
	case "$s" in ''|*[!0-9]*)
		if [ -f "$1" ] && [ ! -L "$1" ]; then
			s=$(wc -c < "$1" 2>/dev/null | tr -d ' ')
		fi
		;;
	esac
	case "$s" in ''|*[!0-9]*) s=0 ;; esac
	echo "$s"
}

# mtime epoch: stat bila ada, else 0 (jujur tidak diketahui).
jw_file_mtime() { # $1=path
	local m
	m=$(stat -c %Y "$1" 2>/dev/null)
	case "$m" in ''|*[!0-9-]*) m=0 ;; esac
	echo "$m"
}

# Izin oktal 4 digit (mis. 0755) seperti Tiny File Manager;
# kosong bila stat tidak bisa (jujur tidak diketahui).
jw_file_perms() { # $1=path
	local p
	p=$(stat -c %a "$1" 2>/dev/null)
	case "$p" in ''|*[!0-9]*) echo "" ; return ;; esac
	while [ "${#p}" -lt 4 ]; do p="0$p"; done
	echo "$p"
}

# Pemilik "user:group"; cadangan uid:gid; kosong bila tidak bisa.
jw_file_owner() { # $1=path
	local o
	o=$(stat -c %U:%G "$1" 2>/dev/null)
	case "$o" in ''|*:) o=$(stat -c %u:%g "$1" 2>/dev/null) ;; esac
	case "$o" in ''|*:) echo "" ;; *) echo "$o" ;; esac
}

# data file_list: {path,parent,entries:[...],truncated}
# Urut direktori dulu lalu nama (LC_ALL=C). Maks 500 entri.
# rc: 0 ok, 3 not_found, 4 not_dir.
jw_file_list_json() { # $1=path bersih
	local path=$1 parent total=0 shown=0 truncated=false
	local f name rank list first=1 target
	[ -e "$path" ] || [ -L "$path" ] || return 3
	[ -d "$path" ] || return 4
	parent=$(dirname "$path")
	list=$(
		for f in "$path"/* "$path"/.[!.]* "$path"/..?*; do
			[ -e "$f" ] || [ -L "$f" ] || continue
			name=${f##*/}
			if [ -d "$f" ] && [ ! -L "$f" ]; then rank=0; else rank=1; fi
			printf '%s %s\n' "$rank" "$name"
		done | LC_ALL=C sort
	)
	printf '{"path":%s,"parent":%s,"entries":[' \
		"$(jw_json_str "$path")" "$(jw_json_str "$parent")"
	if [ -n "$list" ]; then
		total=$(printf '%s\n' "$list" | wc -l | tr -d ' ')
		while IFS= read -r line; do
			shown=$((shown+1))
			[ "$shown" -gt 500 ] && break
			name=${line#? }
			f="$path/$name"
			[ "$path" = / ] && f="/$name"
			[ "$first" = 1 ] || printf ','
			first=0
			target=""
			[ -L "$f" ] && target=$(readlink "$f" 2>/dev/null)
			printf '{"name":%s,"type":"%s","size":%s,"mtime":%s,"perms":%s,"owner":%s,"target":%s}' \
				"$(jw_json_str "$name")" "$(jw_file_type "$f")" \
				"$(jw_file_size "$f")" "$(jw_file_mtime "$f")" \
				"$(jw_json_str "$(jw_file_perms "$f")")" \
				"$(jw_json_str "$(jw_file_owner "$f")")" \
				"$([ -n "$target" ] && jw_json_str "$target" || echo null)"
		done <<EOF
$list
EOF
	fi
	[ "$total" -gt 500 ] && truncated=true
	printf '],"truncated":%s}' "$truncated"
}

# data file_download satu chunk mentah maks 49152 byte.
# rc: 0 ok, 3 not_found, 5 is_dir, 6 no_base64, 7 not_file.
jw_file_download_json() { # $1=path bersih $2=offset
	local path=$1 offset=$2 size next eof=false b64
	[ -e "$path" ] || [ -L "$path" ] || return 3
	[ -d "$path" ] && return 5
	[ -f "$path" ] || return 7
	jw_has_base64 || return 6
	size=$(jw_file_size "$path")
	if [ "$offset" -ge "$size" ]; then
		next=$offset; eof=true; b64=""
	else
		b64=$(tail -c "+$((offset+1))" "$path" 2>/dev/null \
			| head -c 49152 | "$JW_BASE64" | tr -d '\n')
		next=$((offset+49152))
		if [ "$next" -ge "$size" ]; then next=$size; eof=true; fi
	fi
	printf '{"path":%s,"size":%s,"offset":%s,"next_offset":%s,"eof":%s,"data_b64":%s}' \
		"$(jw_json_str "$path")" "$size" "$offset" "$next" "$eof" \
		"$(jw_json_str "$b64")"
}

# Tulis satu chunk upload (base64 sudah divalidasi charset di cmd).
# Decode ke tmp dulu: base64 rusak tidak merusak berkas tujuan.
# rc: 0 ok, 4 parent bukan direktori, 5 tujuan direktori,
#     6 no_base64, 8 protected, 9 decode gagal, 1 gagal tulis.
# Sukses: cetak ukuran akhir.
jw_file_upload() { # $1=path bersih $2=data_b64 $3=truncate|append
	local path=$1 tmp parent resolved
	jw_file_protected "$path" && return 8
	resolved=$(jw_file_resolved "$path")
	if [ -n "$resolved" ] && [ "$resolved" != "$path" ]; then
		jw_file_protected "$resolved" && return 8
	fi
	[ -d "$path" ] && return 5
	parent=$(dirname "$path")
	[ -d "$parent" ] || return 4
	jw_has_base64 || return 6
	mkdir -p "$JW_TMPDIR" 2>/dev/null || return 1
	tmp="$JW_TMPDIR/upload.$$"
	rm -f "$tmp"
	if ! printf '%s' "$2" | "$JW_BASE64" -d > "$tmp" 2>/dev/null; then
		rm -f "$tmp"; return 9
	fi
	if [ "$3" = truncate ]; then
		cat "$tmp" > "$path" 2>/dev/null || { rm -f "$tmp"; return 1; }
	else
		cat "$tmp" >> "$path" 2>/dev/null || { rm -f "$tmp"; return 1; }
	fi
	rm -f "$tmp"
	jw_file_size "$path"
}

# rc: 0 ok (termasuk sudah ada sebagai direktori), 8 protected,
#     10 sudah ada bukan direktori, 1 gagal.
jw_file_mkdir() { # $1=path bersih
	jw_file_protected "$1" && return 8
	[ -d "$1" ] && return 0
	[ -e "$1" ] || [ -L "$1" ] && return 10
	mkdir "$1" 2>/dev/null || return 1
}

# rc: 0 ok, 3 not_found, 8 protected, 11 direktori tidak kosong
#     (butuh confirm yes-recursive), 1 gagal.
jw_file_delete() { # $1=path bersih $2=confirm (yes|yes-recursive)
	local path=$1 resolved
	jw_file_protected "$path" && return 8
	resolved=$(jw_file_resolved "$path")
	if [ -n "$resolved" ] && [ "$resolved" != "$path" ]; then
		# Symlink ke path kritis: menghapus symlink-nya sendiri
		# aman, tapi rekursif lewat symlink ditolak total.
		if [ "$2" = yes-recursive ] && jw_file_protected "$resolved"; then
			return 8
		fi
	fi
	[ -e "$path" ] || [ -L "$path" ] || return 3
	if [ -d "$path" ] && [ ! -L "$path" ]; then
		if [ "$2" = yes-recursive ]; then
			rm -rf "$path" 2>/dev/null || return 1
		else
			rmdir "$path" 2>/dev/null || return 11
		fi
	else
		rm -f "$path" 2>/dev/null || return 1
	fi
	[ ! -e "$path" ] && [ ! -L "$path" ]
}

# Rename dalam folder yang sama (2.9, File Manager PC ala TinyFM).
# $1=path bersih $2=nama baru (basename saja, tanpa slash).
# rc: 0 ok, 3 tidak ditemukan, 8 protected, 10 tujuan sudah ada,
#     12 nama baru tidak sah, 1 gagal.
jw_file_rename() { # $1=path $2=nama-baru ; cetak path baru
	local path=$1 name=$2 parent dst
	case "$name" in ''|.|..|*/*) return 12 ;; esac
	[ "$(printf '%s' "$name" | tr -d '\001-\037\177')" = "$name" ] || return 12
	jw_file_protected "$path" && return 8
	[ -e "$path" ] || [ -L "$path" ] || return 3
	parent=$(dirname "$path")
	dst="$parent/$name"
	[ "$parent" = / ] && dst="/$name"
	jw_file_protected "$dst" && return 8
	[ "$dst" = "$path" ] && { printf '%s' "$dst"; return 0; }
	[ -e "$dst" ] || [ -L "$dst" ] && return 10
	mv "$path" "$dst" 2>/dev/null || return 1
	printf '%s' "$dst"
}
