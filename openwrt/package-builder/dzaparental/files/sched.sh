#!/bin/sh
# Jam malam per perangkat: isi set nft "jadwal" sesuai jam sekarang (tanpa restart dnsmasq).
# Dipanggil cron tiap menit. "force" = terapkan ulang walau tidak berubah.
# dzaparental 4.1 — jam malam + rotasi log berbasis umur (dipanggil procd tiap menit).
. /usr/lib/dzaparental/common.sh
dz_sync_config
. "$DZ_CONF"
dz_rotate_logs
# r8 watchdog DoH: proxy hidup tetapi portnya tidak mendengar
# membuat DNS grup timeout. Cek tiap menit; instance yang portnya
# hilang dibunuh agar procd respawn menjalankannya lagi. Jeda
# 2 menit antar tindakan agar tidak berputar membunuh.
if [ "$PARENTAL" = 1 ] && [ -s /tmp/parental/doh.list ] && command -v netstat >/dev/null; then
  _listen=$(netstat -lnu 2>/dev/null; netstat -lnt 2>/dev/null)
  _bad=""
  while IFS='|' read -r _port _url _boot; do
    [ -n "$_port" ] || continue
    echo "$_listen" | grep -q ":$_port[[:space:]]" || _bad="$_bad $_port"
  done < /tmp/parental/doh.list
  if [ -n "$_bad" ]; then
    _now=$(date +%s); _last=$(cat /tmp/parental.dohwatch 2>/dev/null || echo 0)
    if [ $((_now - _last)) -ge 120 ]; then
      echo "$_now" > /tmp/parental.dohwatch
      logger -t parental "proxy DoH internal tidak mendengar port$_bad; instance dimulai ulang"
      # 5.6: proxy exec menjadi socat; pola lama "doh-proxy.sh serve"
      # tidak pernah cocok, watchdog tidak pernah membunuh apa pun.
      # 5.8: bunuh hanya instance port yang hilang, bukan semua
      # proxy (membunuh semua = procd respawn semua = churn DNS).
      for _port in $_bad; do
        for _p in $(pgrep -f "UDP4-LISTEN:$_port," 2>/dev/null); do
          kill "$_p" 2>/dev/null
        done
      done
    fi
  fi
fi
# r9: deteksi loop/bentrok DNS runtime tiap menit. Menangkap
# perubahan sesudah parental jalan (mis. DNS utama diubah menunjuk
# Nikki 1053 padahal grup memakai DNS utama, atau Nikki DNS
# dimatikan sehingga upstream lokal mati): langsung batalkan aman
# (off paksa) agar query tidak muter sampai hang. Grup yang
# upstream-nya plain/DoH sendiri tidak terpengaruh DNS utama/Nikki.
if [ "$PARENTAL" = 1 ] && [ "$1" != force ] && ! dz_runtime_dns_loop; then
  _loop_reason="DNS bentrok/loop terdeteksi saat jalan, dzaparental dibatalkan aman: $DZ_DNS_DROPPED. Perbaiki upstream DNS/DNS utama (jangan arahkan ke Nikki/OpenClash/port grup parental), lalu restart dzaparental."
  # 5.8 latch anti loop: force_off membunuh instance dnsmasq grup/
  # socat yang masih terdaftar di procd dengan respawn, jadi procd
  # menghidupkannya lagi dan cek menit berikutnya force_off lagi —
  # siklus bunuh-respawn tanpa henti. Sekali saja: latch alasan,
  # lalu stop layanan betulan di latar agar instance dicabut procd
  # (tidak respawn). Start manual berikutnya membersihkan latch.
  _latch=$(printf '%s' "$_loop_reason" | sha256sum | cut -d' ' -f1)
  if [ "$_latch" = "$(cat /tmp/parental.dnsloop.latch 2>/dev/null)" ]; then
    exit 0
  fi
  echo "$_latch" > /tmp/parental.dnsloop.latch
  logger -t parental "$_loop_reason"
  dz_force_off dns-loop
  ( sleep 2; "${DZ_INIT:-/etc/init.d/dzaparental}" stop >/dev/null 2>&1 ) </dev/null >/dev/null 2>&1 &
  mkdir -p /tmp/parental
  echo gagal > /tmp/parental/sni.state
  echo "$_loop_reason" > /tmp/parental/sni.reason
  echo "$_loop_reason" > /tmp/parental.apply.error
  echo "$_loop_reason" > /tmp/parental.dnsloop
  exit 0
fi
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
