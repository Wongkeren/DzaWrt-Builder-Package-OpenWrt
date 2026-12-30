#!/bin/sh
# 1.49.0-r1: hanya mihomo milik DzaTunnel (cmdline path
# dzatunnel/dzaparental-mihomo lama). Nikki/OpenClash tidak disentuh.
dz_mihomo_pids() {
  for _dzd in ${DZ_PROC:-/proc}/[0-9]*; do
    [ -r "$_dzd/cmdline" ] || continue
    _dzcmd=$(tr '\0' ' ' 2>/dev/null < "$_dzd/cmdline") || continue
    case "$_dzcmd" in
      *mihomo*"/etc/dzatunnel/"*|*mihomo*"/etc/dzaparental-mihomo/"*|*clash-meta*"/etc/dzatunnel/"*|*clash-meta*"/etc/dzaparental-mihomo/"*)
        echo "${_dzd##*/}" ;;
    esac
  done
}
dz_mihomo_running() { [ -n "$(dz_mihomo_pids)" ]; }
# Stop/Disable sinkron terverifikasi (1.49.0-r1).
# Diagnosis hardware 1.10.0-r1: worker async menggantung di
# "timeout 3 init stop" (init stop menunggu procd, TERM dari
# timeout tidak membunuh ash yang menunggu anaknya), health.sh
# tidak terbunuh karena pidof sh tidak cocok dengan comm script
# (health.sh), rpcd sudah menjawab "Stop selesai" padahal
# mihomo masih hidup.
# Urutan baru, semuanya terbatas waktu dan diverifikasi:
# 1. bunuh health/delay/stop lama lewat pindai /proc/*/cmdline
# 2. kill mihomo langsung (TERM, tunggu, KILL), verifikasi mati
# 3. firewall down + TUN dibersihkan
# 4. init disable saja (symlink); procd instance dibersihkan
#    init stop/disable berbatas keras, tanpa ubus delete
# Keluar 0 hanya bila proses benar-benar mati.
INIT=${DZ_INIT:-/etc/init.d/dzatunnel}
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
FW=${DZ_FIREWALL:-/usr/lib/dzatunnel/firewall.sh}
PROC=${DZ_PROC:-/proc}
svc_log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null
}
kill_workers() {
  for d in "$PROC"/[0-9]*; do
    p=${d##*/}
    [ "$p" = "$$" ] && continue
    [ "$p" = "$PPID" ] && continue
    [ -r "$d/cmdline" ] || continue
    cmd=$(tr '\0' ' ' 2>/dev/null < "$d/cmdline") || continue
    case "$cmd" in
      *dzatunnel/health.sh*|*dzatunnel/stop.sh*|*init.d/dzatunnel\ running*|*init.d/dzatunnel\ start*|*init.d/dzatunnel\ reload*|*init.d/dzatunnel\ restart*|*init.d/dzatunnel\ enable*|*init.d/dzatunnel\ disable*)
        kill -9 "$p" 2>/dev/null && svc_log "Stopping"
        ;;
    esac
  done
}
kill_workers
# Stop procd normal , berbatas keras: instance
# dihentikan procd dulu. Tanpa ubus service delete (1.49.0-r1):
# menghapus definisi service saat instance berhenti membuat
# start berikutnya menggantung dan pesan Not found membingungkan.
timeout -k 1 3 "$INIT" stop >/dev/null 2>&1
rm -rf /tmp/dzatunnel-init.lock \
  /tmp/dzatunnel-stop.lock \
  /tmp/dzatunnel-health.lock \
  /tmp/dzatunnel-delay.lock 2>/dev/null
if dz_mihomo_running; then
  kill $(dz_mihomo_pids) 2>/dev/null
  i=0
  while dz_mihomo_running && [ "$i" -lt 2 ]; do
    sleep 1; i=$((i+1))
  done
fi
if dz_mihomo_running; then
  svc_log "Stopping"
  kill -9 $(dz_mihomo_pids) 2>/dev/null
  i=0
  while dz_mihomo_running && [ "$i" -lt 1 ]; do
    sleep 1; i=$((i+1))
  done
fi
kill_workers
[ -x "${DZ_DNSMASQ:-/usr/lib/dzatunnel/dnsmasq.sh}" ] && "${DZ_DNSMASQ:-/usr/lib/dzatunnel/dnsmasq.sh}" down >/dev/null 2>&1
[ -x "$FW" ] && DZ_SVC_LOG="$SVC_LOG" "$FW" down >/dev/null 2>&1
# 1.49.0-r1: link TUN dibersihkan mihomo sendiri saat exit;
# hapus manual memicu spam "read tun: not pollable" di start
# berikutnya. Proses sudah terverifikasi mati di atas.
timeout -k 1 3 "$INIT" disable >/dev/null 2>&1
# Bersihkan instance procd lama + lock rc.common (1.49.0-r1):
# instance running=false yang tertinggal dan lock procd yang
# dipegang anak sleep yatim membuat init start berikutnya
# menggantung tanpa log start_service (diagnosis Farid).
# Aman di sini: proses mihomo sudah terverifikasi mati di atas
# sebelum baris ini bila stop berhasil; delete berbatas waktu.
if ! dz_mihomo_running; then
  timeout -k 1 2 ubus call service delete '{"name":"dzatunnel"}' >/dev/null 2>&1
  rm -f "${DZ_PROCD_LOCK:-/var/lock/procd_dzatunnel.lock}" 2>/dev/null
  svc_log "Stopped"
fi
if dz_mihomo_running; then
  svc_log "Stop failed. DzaTunnel process is still running; try Stop again from LuCI."
  exit 1
fi
svc_log "Stopped"
exit 0
