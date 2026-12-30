#!/bin/sh
# 1.51.0-r1: saat DzaTunnel aktif, dnsmasq router juga
# dibelokkan ke DNS mihomo (127.0.0.1#6453), seperti Nikki,
# supaya terminal router (apk update, wget) ikut tunnel dan
# tidak tergantung DNS upstream modem/WiFi yang bisa mati.
# Saat stop/disable/gagal, dnsmasq dikembalikan persis ke
# upstream semula (resolv.conf.auto mengikuti metric).
# Anti loop: mihomo sendiri resolve lewat nameserver profil,
# bukan dnsmasq. Perubahan UCI dhcp TIDAK di-commit, jadi
# reboot selalu mulai dari config asli; tunnel yang aktif
# memasang ulang sesudah TUN siap.
UCI=${DZ_UCI:-uci}
IP=${DZ_IP:-ip}
DNSMASQ_INIT=${DZ_DNSMASQ_INIT:-/etc/init.d/dnsmasq}
STATE=${DZ_DNSMASQ_STATE:-/tmp/dzatunnel-dnsmasq.state}
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
svc_log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null
}
dns_port() {
  p=$("$UCI" -q get dzatunnel.setting.dns_listen)
  p=${p##*:}; p=${p%\'*}; p=${p%\"*}
  case "$p" in ''|*[!0-9]*) p=6453;; esac
  echo "$p"
}
tun_iface() {
  d=$("$UCI" -q get dzatunnel.setting.tun_device)
  echo "${d:-dzatunnel}"
}
fakeip_route_up() {
  [ "$("$UCI" -q get dzatunnel.setting.dns_mode)" = "normal" ] && return 0
  # Jawaban fake-ip untuk router sendiri harus masuk TUN,
  # kalau tidak apk/wget connect ke 198.18.x tanpa route.
  "$IP" route replace 198.18.0.0/15 dev "$(tun_iface)" 2>/dev/null
}
fakeip_route_down() {
  "$IP" route del 198.18.0.0/15 dev "$(tun_iface)" 2>/dev/null
  return 0
}
dns_up() {
  [ "$("$UCI" -q get dzatunnel.setting.dns_enable)" = "0" ] && return 0
  port=$(dns_port)
  cur=$("$UCI" -q get 'dhcp.@dnsmasq[0].server')
  if [ "$cur" = "127.0.0.1#$port" ] && [ -f "$STATE" ]; then
    fakeip_route_up
    return 0
  fi
  # Simpan upstream asli sekali saja; up berulang tidak
  # boleh menimpa simpanan dengan nilai mihomo sendiri.
  if [ ! -f "$STATE" ]; then
    {
      printf 'server=%s\n' "$cur"
      printf 'noresolv=%s\n' "$("$UCI" -q get 'dhcp.@dnsmasq[0].noresolv')"
    } > "$STATE"
  fi
  "$UCI" -q delete 'dhcp.@dnsmasq[0].server'
  "$UCI" add_list "dhcp.@dnsmasq[0].server=127.0.0.1#$port" >/dev/null
  "$UCI" set 'dhcp.@dnsmasq[0].noresolv=1'
  # Sengaja tanpa uci commit dhcp: reboot = config asli.
  fakeip_route_up
  "$DNSMASQ_INIT" restart >/dev/null 2>&1
  svc_log "Router DNS via DzaTunnel (127.0.0.1#$port)"
}
dns_down() {
  fakeip_route_down
  [ -f "$STATE" ] || return 0
  old_server=$(sed -n 's/^server=//p' "$STATE")
  old_noresolv=$(sed -n 's/^noresolv=//p' "$STATE")
  rm -f "$STATE"
  "$UCI" -q delete 'dhcp.@dnsmasq[0].server'
  for s in $old_server; do
    "$UCI" add_list "dhcp.@dnsmasq[0].server=$s" >/dev/null
  done
  if [ -n "$old_noresolv" ]; then
    "$UCI" set "dhcp.@dnsmasq[0].noresolv=$old_noresolv"
  else
    "$UCI" -q delete 'dhcp.@dnsmasq[0].noresolv'
  fi
  "$DNSMASQ_INIT" restart >/dev/null 2>&1
  svc_log "Router DNS restored to upstream"
}
# up-wait: dipanggil latar dari init sesudah procd start.
# dnsmasq baru dibelokkan sesudah mihomo + TUN benar-benar
# siap; bila gagal, dnsmasq tidak disentuh sama sekali.
dns_up_wait() {
  i=0
  while [ "$i" -lt 30 ]; do
    [ "$("$UCI" -q get dzatunnel.main.applied)" = "1" ] || return 0
    [ "$("$UCI" -q get dzatunnel.main.enabled)" = "0" ] && return 0
    if "$IP" link show "$(tun_iface)" >/dev/null 2>&1; then
      sleep 1
      dns_up
      return 0
    fi
    sleep 1; i=$((i+1))
  done
  svc_log "Router DNS not redirected: TUN not ready"
  return 0
}
case "$1" in
  up) dns_up ;;
  up-wait) dns_up_wait ;;
  down) dns_down ;;
  *) echo "pakai: $0 up|up-wait|down" >&2; exit 1 ;;
esac
