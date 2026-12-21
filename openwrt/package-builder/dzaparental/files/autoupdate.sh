#!/bin/sh
# dzaparental 4.1-r4 — unduh daftar online OTOMATIS saat Saklar Utama
# dinyalakan (keputusan Farid 15:03: BUKAN saat install, supaya
# install terasa cepat). Dipanggil dari:
#   - backend UI saat Saklar Utama diubah ke AKTIF (force)
#   - hotplug iface ifup (WAN/wwan/tether naik, termasuk putus-nyambung)
#   - sched.sh tiap menit (jaring pengaman: boot, Nikki tunnel telat
#     naik, hotplug terlewat) — ceknya ringan, hanya stat berkas.
# Gerbang utama: parental.main.enabled harus '1'. Master mati = tidak
# unduh apa pun. Unduhan hanya jalan bila daftar belum pernah berhasil
# diunduh atau sudah basi (>24 jam) dan internet terdeteksi. Offline
# tidak berisik: status UI "menunggu internet" + retry backoff
# 1,2,4,8,16, maks 30 menit, selama master tetap aktif.
R=${DZ_AUTOUPDATE_REMOTE:-/etc/parental/remote}
STATE=${DZ_AUTOUPDATE_STATE:-/tmp/parental.autoupdate}
STATUS=${DZ_AUTOUPDATE_STATUS:-/tmp/parental.update.status}
STALE=${DZ_AUTOUPDATE_STALE:-86400}
UPDATE_SH=${DZ_UPDATE_SH:-/usr/lib/dzaparental/update.sh}
mkdir -p "$R" /var/lock 2>/dev/null

# Satu pengecek saja: hotplug + sched + postinst tidak boleh dobel.
exec 8>/var/lock/parental-autoupdate.lock
if command -v flock >/dev/null; then
	flock -n 8 || exit 0
fi

# 5.8 masa tenang boot: unduh daftar + restart layanan tidak di
# 180 detik pertama (kecuali force dari Saklar Utama). Sched tiap
# menit mencoba lagi sesudah boot menetap.
if [ "$1" != force ]; then
  _up=${DZ_UPTIME:-$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 999999)}
  [ "${_up:-999999}" -lt 180 ] && exit 0
fi
now=$(date +%s)
# Daftar dianggap perlu diunduh bila belum ada hasil unduhan sama
# sekali, atau .updated lebih tua dari STALE detik. Jam belum sinkron
# (tahun <2024) dan daftar sudah ada: jangan unduh ulang membabi buta.
due=0
if [ ! -s "$R/ads.list" ] || [ ! -f "$R/.updated" ]; then
	due=1
elif [ "$(date +%Y)" -ge 2024 ]; then
	mt=$(stat -c %Y "$R/.updated" 2>/dev/null || echo 0)
	[ $((now - mt)) -gt "$STALE" ] && due=1
fi
if [ "$due" = 0 ]; then
	rm -f "$STATE"
	exit 0
fi
# Saklar Utama mati: jangan unduh apa pun (termasuk sesudah install).
# Status Sistem jujur soal kapan unduhan otomatis akan jalan.
_enabled=${DZ_AUTOUPDATE_ENABLED:-$(uci -q get parental.main.enabled 2>/dev/null)}
if [ "$_enabled" != 1 ]; then
	echo "daftar online diunduh otomatis saat Saklar Utama dinyalakan $(date '+%d/%m/%Y %H:%M:%S')" > "$STATUS"
	exit 0
fi
# Updater lain sedang jalan: biarkan, cek lagi menit berikutnya.
if [ -e /tmp/parental.updating ]; then
	mt=$(stat -c %Y /tmp/parental.updating 2>/dev/null || echo 0)
	[ $((now - mt)) -lt 1200 ] && exit 0
fi
# Backoff antar percobaan gagal (force = abaikan jadwal retry).
next=0; fails=0
[ -f "$STATE" ] && read -r next fails < "$STATE"
case "$next" in ''|*[!0-9]*) next=0 ;; esac
case "$fails" in ''|*[!0-9]*) fails=0 ;; esac
[ "$1" != force ] && [ "$now" -lt "$next" ] && exit 0

probe() {
	# Uji sandbox bisa mengganti probe (fixture/stub).
	[ -n "$DZ_AUTOUPDATE_PROBE_CMD" ] && { eval "$DZ_AUTOUPDATE_PROBE_CMD"; return $?; }
	if command -v curl >/dev/null; then
		# IPv4 dulu (router Farid: AAAA tanpa rute IPv6 global),
		# lalu tanpa paksaan; dua host daftar sebagai cadangan.
		curl -4 -fsI --connect-timeout 5 --max-time 10 \
			https://github.com/MetaCubeX/meta-rules-dat >/dev/null 2>&1 && return 0
		curl -fsI --connect-timeout 5 --max-time 10 \
			https://cdn.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@meta >/dev/null 2>&1 && return 0
		return 1
	fi
	wget -q --spider -T 10 https://github.com/MetaCubeX/meta-rules-dat 2>/dev/null
}

gagal_jadwalkan() {
	fails=$((fails + 1))
	delay=60; i=1
	while [ "$i" -lt "$fails" ] && [ "$delay" -lt 1800 ]; do
		delay=$((delay * 2)); i=$((i + 1))
	done
	[ "$delay" -gt 1800 ] && delay=1800
	echo "$((now + delay)) $fails" > "$STATE"
	echo "$delay"
}

if ! probe; then
	delay=$(gagal_jadwalkan)
	echo "menunggu internet — daftar online diunduh otomatis saat koneksi terdeteksi (percobaan berikutnya ±$((delay / 60)) menit) $(date '+%d/%m/%Y %H:%M:%S')" > "$STATUS"
	exit 0
fi

# Internet terdeteksi: unduh sekarang. update.sh punya lock sendiri
# dan menulis status berjalan/sukses/sebagian + sebab gagal.
if "$UPDATE_SH" restart; then
	rm -f "$STATE"
else
	gagal_jadwalkan >/dev/null
fi
exit 0
