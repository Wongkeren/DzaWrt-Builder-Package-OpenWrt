#!/bin/sh
# dzaparental 4.1 — unduh daftar online (MetaCubeX .list) ke /etc/parental/remote.
R=/etc/parental/remote; F=/tmp/parental.updating; mkdir -p $R; OK=0; FAIL=0
LOG=/tmp/parental.update.log; STATUS=/tmp/parental.update.status
# Basis unduhan bisa diganti untuk uji sandbox (fixture lokal).
BASE1=${DZ_UPDATE_BASE1:-https://github.com/MetaCubeX/meta-rules-dat/raw/meta}
BASE2=${DZ_UPDATE_BASE2:-https://cdn.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@meta}
DEADLINE=$(( $(date +%s) + ${DZ_UPDATE_DEADLINE:-900} ))
ERRORS=""
catat() { echo "$(date '+%H:%M:%S') $*" >> $LOG; echo "$*"; }
gagal_catat() { # sebab spesifik, ditampilkan di UI tab Sistem
  case "
$ERRORS" in *"$1"*) ;; *) ERRORS="$ERRORS
$1" ;; esac
  catat "GAGAL: $1"
}
DOMAIN='^(\+\.)?[A-Za-z0-9._-]+$'
# Satu updater saja (cron + tombol manual tidak boleh saling menimpa file sementara).
exec 9>/var/lock/parental-update.lock
if command -v flock >/dev/null; then flock -n 9 || { echo "Pembaruan daftar sedang berjalan."; exit 0; }
elif command -v lock >/dev/null; then lock /var/lock/parental-update; LOCKED=1; fi
W=$(mktemp -d /tmp/parental-update.XXXXXX) || exit 1
: > $LOG; echo "berjalan $(date '+%d/%m/%Y %H:%M:%S')" > $STATUS
touch $F; trap 'rm -rf "$W"; rm -f $F; [ -n "$LOCKED" ] && lock -u /var/lock/parental-update' EXIT
# Ruang disk: daftar online beberapa MB; gagal jelas bila sempit.
AVAIL=$(df -k /etc 2>/dev/null | awk 'NR==2{print $4}')
if [ -n "$AVAIL" ] && [ "$AVAIL" -lt 8192 ]; then
  gagal_catat "ruang disk /etc tinggal ${AVAIL}KB (perlu >8MB); bersihkan overlay dulu"
  echo "gagal $(date '+%d/%m/%Y %H:%M:%S') 0 berhasil, 1 gagal" > $STATUS
  exit 2
fi

# ambil <path> <file> <pola> <min>: coba GitHub lalu jsDelivr, sah jika baris yang cocok lebih dari <min>
ambil() {
  if [ "$(date +%s)" -gt "$DEADLINE" ]; then
    gagal_catat "batas waktu pembaruan tercapai; jaringan terlalu lambat/terputus"
    return 1
  fi
  for u in $BASE1/$1 $BASE2/$1; do
    rm -f "$2"
    if command -v curl >/dev/null; then
      # IPv4 dulu: di router Farid DNS mengembalikan AAAA saja tanpa
      # rute IPv6 global, curl memilih IPv6 lalu menggantung. Bila
      # IPv4 gagal, coba sekali lagi tanpa paksaan (IPv6 murni).
      err=$(curl -4 -fsSL --connect-timeout 10 --max-time 30 \
        -o "$2" "$u" 2>&1); rc=$?
      if [ $rc != 0 ]; then
        err=$(curl -fsSL --connect-timeout 10 --max-time 30 \
          -o "$2" "$u" 2>&1); rc=$?
      fi
      if [ $rc != 0 ]; then
        case $rc in
          6) sebab="DNS tidak bisa menyelesaikan nama server unduhan (cek DNS/Nikki fake-ip)" ;;
          7) sebab="tidak bisa menyambung ke server unduhan (cek internet/Nikki)" ;;
          22) sebab="server unduhan menjawab HTTP error untuk $1" ;;
          28) sebab="unduhan timeout (jaringan lambat/terputus)" ;;
          35|51|58|60) sebab="sertifikat TLS gagal diverifikasi (cek ca-bundle & jam router)" ;;
          *) sebab="curl gagal kode $rc: $(echo "$err" | head -n 1)" ;;
        esac
        gagal_catat "$sebab [$u]"
        continue
      fi
    else
      err=$(wget -O "$2" -T 30 -t 1 "$u" 2>&1); rc=$?
      if [ $rc != 0 ]; then
        gagal_catat "wget gagal kode $rc untuk $u: $(echo "$err" | tail -n 1) (pasang curl untuk sebab lebih jelas)"
        continue
      fi
    fi
    if [ "$(grep -cE "$3" "$2" 2>/dev/null)" -gt "$4" ]; then return 0; fi
    gagal_catat "isi unduhan $1 tidak sah/kosong (captive portal atau daftar berubah)"
  done
  rm -f "$2"
  return 1
}
# Tolak hasil yang jauh lebih kecil dari daftar lama (unduhan terpotong / halaman captive portal).
masuk_akal() { # <file-baru> <file-lama>
  [ -s "$1" ] || return 1
  [ -s "$2" ] || return 0
  new=$(grep -c . "$1"); old=$(grep -c . "$2")
  [ "$old" -lt 20 ] || [ $((new * 2)) -ge "$old" ]
}

# gabung <layanan...>: satukan beberapa daftar ke /tmp/pc-gabung, gagal jika ada satu saja yang gagal
gabung() {
  : > $W/gabung; lengkap=0
  for x in "$@"; do
    if ambil geo/geosite/$x.list $W/part "$DOMAIN" 0; then { cat $W/part; echo; } >> $W/gabung
    else lengkap=1; fi
  done
  return $lengkap
}

# simpan <file> <pola pengecualian>: buang domain terlarang, validasi, lalu ganti secara atomik
simpan() {
  grep -vE "(^|\.)($2)\$" $W/gabung | grep -E "$DOMAIN" | sort -u > $W/simpan
  masuk_akal $W/simpan "$1" && mv $W/simpan "$1"
}

# daftar tunggal: nama:geosite:minimal
for p in ads:category-ads-all:100 porn:category-porn:100 tiktok:tiktok:5 youtube:youtube:5 whatsapp:whatsapp:5 'games:category-games:100' 'sosmed:category-social-media-!cn:100'; do
  n=${p%%:*}; min=${p##*:}; g=${p#*:}; g=${g%:*}
  if ambil geo/geosite/$g.list $W/$n "$DOMAIN" $min && masuk_akal $W/$n $R/$n.list; then
    mv $W/$n $R/$n.list; OK=$((OK+1)); catat "Diunduh: $g"
  else FAIL=$((FAIL+1)); catat "GAGAL unduh $g (daftar lama dipertahankan)"; fi
done

# streaming: gabungan beberapa layanan (category-entertainment tidak dipakai karena ikut memblokir game)
# fast.com (tes kecepatan) tidak diblokir
if gabung netflix disney primevideo hbo spotify twitch bilibili iqiyi viu vimeo dailymotion && simpan $R/streaming.list 'fast\.com'; then
  OK=$((OK+1)); catat "Diunduh: streaming"
else FAIL=$((FAIL+1)); catat "GAGAL unduh streaming (daftar lama dipertahankan)"; fi

# daftar per sub-grup
catat "Mengunduh daftar per aplikasi..."
while IFS='|' read -r k g n h online sni; do
  [ "$online" = - ] && continue
  # WhatsApp punya saklar sendiri; Facebook tidak ikut memblokir Instagram
  ex='fast\.com|whatsapp\.(com|net)|wa\.me'
  [ $k = facebook ] && ex="$ex|instagram\.com|cdninstagram\.com|threads\.net"
  if gabung $online && simpan $R/s_$k.list "$ex"; then :; else FAIL=$((FAIL+1)); catat "GAGAL unduh daftar $n (daftar lama dipertahankan)"; fi
done < /usr/share/dzaparental/subs

# rentang IP Meta terbaru (Facebook/WhatsApp)
if ambil geo/geoip/facebook.list $W/meta '^[0-9a-fA-F:.]+/[0-9]+' 20; then
  tr -d '\r' < $W/meta | sed -nE 's/^([0-9.]+\/[0-9]+)$/- IP-CIDR,\1/p; s/^([0-9a-fA-F]*:[0-9a-fA-F:]*\/[0-9]+)$/- IP-CIDR6,\1/p' > $W/meta.yaml
  if masuk_akal $W/meta.yaml $R/meta.yaml; then mv $W/meta.yaml $R/meta.yaml; OK=$((OK+1)); catat "Diunduh: IP Meta"; else FAIL=$((FAIL+1)); fi
else FAIL=$((FAIL+1)); fi
if [ $OK -eq 0 ]; then
  catat "Tidak ada daftar yang berhasil diunduh; daftar lama utuh."
fi
_up=${DZ_UPTIME:-$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 999999)}
if [ "$1" = restart ] && [ $OK -gt 0 ] && [ "${_up:-999999}" -lt 180 ]; then
  catat "Daftar terunduh saat boot; restart dzaparental ditunda sampai boot menetap (apply manual bila perlu)."
elif [ "$1" = restart ] && [ $OK -gt 0 ]; then
  catat "Menerapkan ulang aturan (SNI/anti-iklan/web-porn)..."
  ( lock /var/lock/parental; /usr/lib/dzaparental/dzaparental restart; lock -u /var/lock/parental )
fi
[ $OK -gt 0 ] && date '+%d/%m/%Y %H:%M' > $R/.updated
if [ $FAIL -eq 0 ]; then
  echo "sukses $(date '+%d/%m/%Y %H:%M:%S') $OK berhasil, 0 gagal" > $STATUS
  catat "Pembaruan selesai: $OK berhasil."
  exit 0
fi
echo "sebagian $(date '+%d/%m/%Y %H:%M:%S') $OK berhasil, $FAIL gagal" > $STATUS
catat "Pembaruan selesai sebagian: $OK berhasil, $FAIL gagal. Sebab:"
echo "$ERRORS" >> $LOG
exit 2
