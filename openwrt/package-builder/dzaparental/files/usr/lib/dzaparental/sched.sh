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
    $2 != "bebas" && $5 ~ /^([01][0-9]|2[0-3]):[0-5][0-9]-([01][0-9]|2[0-3]):[0-5][0-9]$/ {
      a=substr($5,1,5); b=substr($5,7,5)
      if ((a<b && n>=a && n<b) || (a>b && (n>=a || n<b))) printf "%s%s",(k++?", ":""),$1
    }' "$DZ_DEVICES")
fi
old=$(cat /tmp/parental.sig 2>/dev/null)
[ "$1" != force ] && [ "$M" = "$old" ] && exit 0
if { echo "flush set inet parental jadwal"; [ -n "$M" ] && echo "add element inet parental jadwal { $M }"; } | nft -f - 2>/dev/null; then
  echo "$M" > /tmp/parental.sig
  # Jam malam mulai/selesai: koneksi lama diputus agar benar-benar
  # fresh ("force" sudah ditangani engine). Yang di-flush selisihnya:
  # yang baru masuk jam malam arah menutup, yang baru lepas arah
  # membuka. Dulu yang di-flush hanya yang masih terblokir, jadi
  # perangkat yang selesai jam malam duluan tidak pernah di-flush
  # dan koneksinya bisa nyangkut.
  if [ "$1" != force ]; then
    diff_macs() { # $1 daftar, $2 pengecualian -> anggota $1 di luar $2
      for m in $(echo "$1" | tr ',' ' '); do
        case " $(echo "$2" | tr ',' ' ') " in
          *" $m "*) ;;
          *) printf '%s ' "$m" ;;
        esac
      done
    }
    masuk=$(diff_macs "$M" "$old")
    lepas=$(diff_macs "$old" "$M")
    [ -n "$masuk" ] && /usr/lib/dzaparental/flush.sh $masuk
    [ -n "$lepas" ] && /usr/lib/dzaparental/flush.sh --open $lepas
  fi
fi
exit 0
