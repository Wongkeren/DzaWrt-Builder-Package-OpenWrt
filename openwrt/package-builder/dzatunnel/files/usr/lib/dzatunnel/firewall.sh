#!/bin/sh
# Firewall / transparent proxy dzatunnel (1.55.0-r1),
# - : TCP Redirect, UDP TUN. Bukan TUN auto-route
#   penuh: auto-route mihomo menangkap trafik router sendiri dan
#   cek curl --interface dari router gagal walau TUN sehat
#   (tun_client=0 di 1.6.0, health mematikan tunnel yang jalan).
#   hijack: DNS hijack, bypass alamat privat/reserved, lalu
#   trafik LAN di-redirect (TCP), di-mark + policy routing ke
#   TUN (UDP), atau TPROXY. Kita samakan dengan port sendiri:
#   redirect 6891, tproxy 6892, DNS 6453, TUN dzatunnel.
# - Direct: trafik yang rule mihomo putuskan DIRECT keluar
#   lewat interface upstream (usb0/wwan0/wlan0) ;
#   alamat privat/LAN bypass sebelum masuk proxy.
# Tabel + ip rule/route sendiri, dihapus bersih saat Stop.
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
NFT=${DZ_NFT:-nft}
IP=${DZ_IP:-ip}
TUN_MARK=0x1a90
TPROXY_MARK=0x1a91
TUN_TABLE=6890
TPROXY_TABLE=6891
svc_log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null
}
lan_iface() {
  d=$(uci -q get network.lan.device)
  [ -n "$d" ] || d=$(uci -q get network.lan.ifname)
  echo "${d:-br-lan}"
}
tun_iface() {
  d=$(uci -q get dzatunnel.setting.tun_device)
  echo "${d:-dzatunnel}"
}
mode_of() { # $1=uci key $2=default
  m=$(uci -q get "dzatunnel.setting.$1")
  case "$m" in
    redir|redirect) echo redirect ;;
    tproxy) echo tproxy ;;
    tun) echo tun ;;
    *) echo "$2" ;;
  esac
}
policy_up() {
  lan=$(lan_iface); tun=$(tun_iface)
  tcp_mode=$(mode_of tcp_mode tun)
  udp_mode=$(mode_of udp_mode tun)
  # Policy routing : paket ter-mark diarahkan ke
  # tabel sendiri. TUN: default dev TUN. TPROXY: local dev lo.
  if [ "$tcp_mode" = tun ] || [ "$udp_mode" = tun ]; then
    "$IP" rule del fwmark $TUN_MARK table $TUN_TABLE 2>/dev/null
    "$IP" rule add fwmark $TUN_MARK table $TUN_TABLE priority 6890 2>/dev/null
    "$IP" -6 rule del fwmark $TUN_MARK table $TUN_TABLE 2>/dev/null
    "$IP" -6 rule add fwmark $TUN_MARK table $TUN_TABLE priority 6890 2>/dev/null
    # TUN dibuat mihomo sesudah start; tunggu sampai muncul
    # ( tun_timeout 30) lalu pasang route tabelnya.
    (
      # Tutup fd ekstra (1.55.0-r1): waiter ini di-spawn dari
      # init start_service; tanpa ini ia mewarisi fd lock procd
      # rc.common dan start berikutnya menggantung menunggu lock.
      exec 3>&- 4>&- 5>&- 6>&- 7>&- 8>&- 9>&-
      i=0
      while [ "$i" -lt 30 ]; do
        if "$IP" link show "$tun" >/dev/null 2>&1; then
          "$IP" route replace default dev "$tun" table $TUN_TABLE 2>/dev/null
          "$IP" -6 route replace default dev "$tun" table $TUN_TABLE 2>/dev/null
          svc_log "TUN ready"
          exit 0
        fi
        sleep 1; i=$((i+1))
      done
      svc_log "TUN failed to start"
    ) >/dev/null 2>&1 &
  fi
  if [ "$tcp_mode" = tproxy ] || [ "$udp_mode" = tproxy ]; then
    "$IP" rule del fwmark $TPROXY_MARK table $TPROXY_TABLE 2>/dev/null
    "$IP" rule add fwmark $TPROXY_MARK table $TPROXY_TABLE priority 6891 2>/dev/null
    "$IP" route replace local default dev lo table $TPROXY_TABLE 2>/dev/null
    "$IP" -6 rule del fwmark $TPROXY_MARK table $TPROXY_TABLE 2>/dev/null
    "$IP" -6 rule add fwmark $TPROXY_MARK table $TPROXY_TABLE priority 6891 2>/dev/null
    "$IP" -6 route replace local default dev lo table $TPROXY_TABLE 2>/dev/null
    svc_log "TPROXY ready"
  fi
}
policy_down() {
  "$IP" rule del fwmark $TUN_MARK table $TUN_TABLE 2>/dev/null
  "$IP" -6 rule del fwmark $TUN_MARK table $TUN_TABLE 2>/dev/null
  "$IP" route flush table $TUN_TABLE 2>/dev/null
  "$IP" -6 route flush table $TUN_TABLE 2>/dev/null
  "$IP" rule del fwmark $TPROXY_MARK table $TPROXY_TABLE 2>/dev/null
  "$IP" -6 rule del fwmark $TPROXY_MARK table $TPROXY_TABLE 2>/dev/null
  "$IP" route flush table $TPROXY_TABLE 2>/dev/null
  "$IP" -6 route flush table $TPROXY_TABLE 2>/dev/null
  return 0
}
# 1.55.0-r1: accept TUN WAJIB di dalam chain inet fw4.
# Accept di tabel sendiri tidak final antar base chain; fw4
# tetap men-drop forward LAN->TUN (terbukti di hardware Farid:
# insert manual ke fw4 langsung membuat internet klien jalan).
fw4_down() {
  for chain in forward input; do
    "$NFT" -a list chain inet fw4 "$chain" 2>/dev/null | \
    while read -r line; do
      case "$line" in
        *dzatunnel-tun*"# handle "*)
          h=${line##*# handle }
          "$NFT" delete rule inet fw4 "$chain" handle "$h" 2>/dev/null ;;
      esac
    done
  done
  return 0
}
fw4_up() {
  lan=$(lan_iface); tun=$(tun_iface)
  [ "$(uci -q get dzatunnel.setting.lan_proxy_enable)" = 0 ] && return 0
  l=$(uci -q get dzatunnel.setting.lan_interfaces); [ -n "$l" ] && lan=$l
  fw4_down
  "$NFT" insert rule inet fw4 forward iifname "$lan" oifname "$tun" counter accept comment '"dzatunnel-tun"' 2>/dev/null
  "$NFT" insert rule inet fw4 forward iifname "$tun" oifname "$lan" counter accept comment '"dzatunnel-tun"' 2>/dev/null
  "$NFT" insert rule inet fw4 input iifname "$tun" counter accept comment '"dzatunnel-tun"' 2>/dev/null
  return 0
}

fw_up() {
  lan=$(lan_iface); tun=$(tun_iface)
  tcp_mode=$(mode_of tcp_mode tun)
  udp_mode=$(mode_of udp_mode tun)
  command -v "$NFT" >/dev/null 2>&1 || {
    svc_log "Firewall failed: nft not found"
    return 1
  }
  # Aturan per mode, dibangun seperti .
  nat_rules=""
  mark_rules=""
  # 1.55.0-r1: semua Setting diterapkan di firewall.
  sget() { v=$(uci -q get "dzatunnel.setting.$1"); echo "${v:-$2}"; }
  [ "$(sget lan_proxy_enable 1)" = 1 ] && lan=$(sget lan_interfaces "$lan")
  if [ "$(sget proxy_enable 1)" != 1 ] || [ "$(sget lan_proxy_enable 1)" != 1 ]; then
    svc_log "Firewall ready (proxy disabled in Settings)"
    "$NFT" delete table inet dzatunnel 2>/dev/null; fw4_down; policy_down; return 0
  fi
  v4=$(sget ipv4_proxy 1); v6=$(sget ipv6_proxy 1)
  # DNS hijack per Setting IPv4/IPv6.
  [ "$(sget ipv4_dns_hijack 1)" = 1 ] && nat_rules="$nat_rules
    iifname \"$lan\" meta nfproto ipv4 udp dport 53 redirect to :6453
    iifname \"$lan\" meta nfproto ipv4 tcp dport 53 redirect to :6453"
  [ "$(sget ipv6_dns_hijack 1)" = 1 ] && nat_rules="$nat_rules
    iifname \"$lan\" meta nfproto ipv6 udp dport 53 redirect to :6453
    iifname \"$lan\" meta nfproto ipv6 tcp dport 53 redirect to :6453"
  # Fake-IP ping hijack: ICMP ke range fake-ip masuk TUN.
  [ "$(sget fakeip_ping_hijack 1)" = 1 ] && nat_rules="$nat_rules
    iifname \"$lan\" ip daddr 198.18.0.0/15 meta l4proto icmp redirect"
  # Bypass alamat privat/reserved/LAN: direct, tidak masuk proxy.
  bypass="ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 100.64.0.0/10, 169.254.0.0/16, 224.0.0.0/4, 240.0.0.0/4, 127.0.0.0/8 } return
    ip6 daddr { ::1/128, fe80::/10, fc00::/7, ff00::/8 } return"
  # Toggle IPv4/IPv6 Proxy Setting diterapkan (dulu dibaca tapi
  # tidak dipakai): keluarga yang mati tidak masuk tunnel.
  nfproto=""
  [ "$v4" = 1 ] && nfproto="ipv4"
  [ "$v6" = 1 ] && nfproto="${nfproto:+$nfproto, }ipv6"
  [ -n "$nfproto" ] || nfproto="ipv4"
  if [ "$tcp_mode" = redirect ]; then
    nat_rules="$nat_rules
    $bypass
    iifname \"$lan\" meta nfproto { $nfproto } meta l4proto tcp redirect to :6891"
  fi
  if [ "$tcp_mode" = tun ]; then
    mark_rules="$mark_rules
    iifname \"$lan\" meta nfproto { $nfproto } meta l4proto tcp meta mark set meta mark and 0xffffe000 or $TUN_MARK counter accept"
  fi
  if [ "$udp_mode" = tun ]; then
    mark_rules="$mark_rules
    iifname \"$lan\" meta nfproto { $nfproto } meta l4proto udp meta mark set meta mark and 0xffffe000 or $TUN_MARK counter accept"
  fi
  if [ "$tcp_mode" = tproxy ]; then
    [ "$v4" = 1 ] && mark_rules="$mark_rules
    iifname \"$lan\" meta nfproto ipv4 meta l4proto tcp tproxy ip to :6892 meta mark set $TPROXY_MARK"
    [ "$v6" = 1 ] && mark_rules="$mark_rules
    iifname \"$lan\" meta nfproto ipv6 meta l4proto tcp tproxy ip6 to :6892 meta mark set $TPROXY_MARK"
  fi
  if [ "$udp_mode" = tproxy ]; then
    [ "$v4" = 1 ] && mark_rules="$mark_rules
    iifname \"$lan\" meta nfproto ipv4 meta l4proto udp tproxy ip to :6892 meta mark set $TPROXY_MARK"
    [ "$v6" = 1 ] && mark_rules="$mark_rules
    iifname \"$lan\" meta nfproto ipv6 meta l4proto udp tproxy ip6 to :6892 meta mark set $TPROXY_MARK"
  fi
  "$NFT" delete table inet dzatunnel 2>/dev/null
  if "$NFT" -f - <<EOF
table inet dzatunnel {
  chain prerouting_mark {
    type filter hook prerouting priority -150; policy accept;
    ct direction reply return
    fib daddr type local return
    udp dport 53 return
    tcp dport 53 return
    $bypass$mark_rules
  }
  chain prerouting_nat {
    type nat hook prerouting priority -100; policy accept;$nat_rules
  }
}
EOF
  then
    sysctl -w net.ipv4.conf.all.rp_filter=2 >/dev/null 2>&1
    sysctl -w "net.ipv4.conf.$lan.rp_filter=2" >/dev/null 2>&1
    sysctl -w net.ipv4.conf.all.route_localnet=1 >/dev/null 2>&1
    policy_up
    fw4_up
    svc_log "Firewall ready (TCP $tcp_mode, UDP $udp_mode)"
    return 0
  fi
  svc_log "Firewall failed"
  return 1
}
fw_down() {
  command -v "$NFT" >/dev/null 2>&1 && fw4_down
  command -v "$NFT" >/dev/null 2>&1 && \
    "$NFT" delete table inet dzatunnel 2>/dev/null
  policy_down
  svc_log "Firewall removed"
  return 0
}
case "$1" in
  up) fw_up ;;
  down) fw_down ;;
  fw4-include)
    # Dipanggil fw4 saat reload: pasang ulang accept TUN hanya
    # bila tunnel memang sedang aktif (tabel dzatunnel ada).
    "$NFT" list table inet dzatunnel >/dev/null 2>&1 && fw4_up
    exit 0 ;;
  *) echo "pakai: $0 up|down" >&2; exit 1 ;;
esac
