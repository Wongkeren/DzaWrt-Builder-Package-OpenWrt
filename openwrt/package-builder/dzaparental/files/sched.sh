#!/bin/sh
# Jam malam per perangkat: isi set nft "jadwal" sesuai jam sekarang (tanpa restart dnsmasq).
# Dipanggil cron tiap menit. "force" = terapkan ulang walau tidak berubah.
# dzaparental 4.1 — jam malam + rotasi log berbasis umur (dipanggil procd tiap menit).
. /usr/lib/dzaparental/common.sh
dz_sync_config
. "$DZ_CONF"
dz_rotate_logs
# Unduh daftar online otomatis (4.1-r3): cek ringan tiap menit,
# autoupdate.sh yang memutuskan (belum pernah/basi + internet
# terdeteksi + backoff). Di latar belakang agar jam malam tidak
# tertahan probe jaringan. Menggantikan unduhan mingguan lama.
( /usr/lib/dzaparental/autoupdate.sh ) </dev/null >/dev/null 2>&1 &
M=""
# jam belum sinkron (NTP) -> jangan blokir apa pun
if [ "$PARENTAL" = 1 ] && [ "$(date +%Y)" -ge 2024 ]; then
  M=$(awk -F'|' -v n="$(date +%H:%M)" '
    $2 != "bebas" && $5 ~ /^[0-9][0-9]:[0-9][0-9]-[0-9][0-9]:[0-9][0-9]$/ {
      a=substr($5,1,5); b=substr($5,7,5)
      if ((a<b && n>=a && n<b) || (a>b && (n>=a || n<b))) printf "%s%s",(k++?", ":""),$1
    }' "$DZ_DEVICES")
fi
[ "$1" != force ] && [ "$M" = "$(cat /tmp/parental.sig 2>/dev/null)" ] && exit 0
if { echo "flush set inet parental jadwal"; [ -n "$M" ] && echo "add element inet parental jadwal { $M }"; } | nft -f - 2>/dev/null; then
  echo "$M" > /tmp/parental.sig
  # jam malam mulai/selesai: koneksi lama diputus agar benar-benar fresh ("force" sudah ditangani engine)
  [ "$1" != force ] && /usr/lib/dzaparental/flush.sh $(echo "$M" | tr ',' ' ')
fi
exit 0
