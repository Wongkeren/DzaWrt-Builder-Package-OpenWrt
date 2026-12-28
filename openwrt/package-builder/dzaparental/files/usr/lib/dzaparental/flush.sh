#!/bin/sh
# Putus koneksi perangkat yang difilter saja (per IP), bukan seluruh conntrack router,
# agar perubahan blokir langsung berlaku tanpa mengganggu perangkat Bebas, VPN, dan router sendiri.
# Pemakaian: parental-flush [--open] [mac ...]
#   tanpa argumen = semua perangkat non-Bebas yang terlihat di LAN.
#   --open = arah membuka blokir: tanpa jeda reset, koneksi lama
#   tetap diputus per IP supaya sambungan ulang langsung lewat
#   aturan baru dan tidak ikut ke-reset jeda.
# dzaparental 4.1 — putus koneksi perangkat yang diubah saja.
. /usr/lib/dzaparental/common.sh
dz_sync_config
. "$DZ_CONF" 2>/dev/null
open=0
case "$1" in --open) open=1; shift ;; --close) shift ;; esac
q=""; for i in ${LAN_IF:-br-lan}; do q="$q\"$i\","; done; q="$q\"wlan*\",\"phy*-ap*\","
bebas=$(awk -F'|' '$2=="bebas"{print $1}' "$DZ_DEVICES" 2>/dev/null)
bebas=$(echo $bebas) # satu baris, untuk pencocokan di awk
exempt=""; [ -n "$bebas" ] && exempt="ether saddr { $(echo $bebas | tr '\n' ',' | sed 's/,$//; s/,/, /g') } accept"
# jeda singkat 3 detik: TCP lama di-reset (termasuk IPv6), QUIC/UDP 443
# ditahan sebentar supaya menyambung ulang lewat filter. Dulu 30 detik:
# sesudah blokir DIMATIKAN perangkat tampak offline setengah menit
# (temuan hardware Farid), padahal aturannya sudah terbuka.
tok=""
if [ $open = 1 ]; then
  # membuka blokir: jeda reset dari penutupan sebelumnya dicabut
  # sekarang juga, jangan menunggu 3 detiknya habis.
  nft delete table inet parental_jeda 2>/dev/null
  rm -f /tmp/parental.jeda
else
tok="$$-$(date +%s)"; echo $tok > /tmp/parental.jeda
only=""; [ -n "$*" ] && only="ether saddr != { $(echo "$@" | tr ' ' ',') } accept"
nft -f - 2>/dev/null <<NFT || logger -t parental "Jeda pemutusan koneksi gagal dipasang"
table inet parental_jeda {}
delete table inet parental_jeda
table inet parental_jeda {
  chain pre { type filter hook prerouting priority -195; policy accept;
    iifname != { ${q%,} } accept
    $exempt
    $only
    fib daddr type { local, broadcast, multicast } accept
    udp dport 443 drop
    ct state new tcp flags & (syn | ack) == ack reject with tcp reset
  }
}
NFT
fi
# Kumpulkan IP target: argumen MAC (mis. dari jam malam), atau semua klien LAN non-Bebas.
targets="$*"
ips=$(
  { ip neigh show 2>/dev/null | awk '{for(i=2;i<NF;i++) if($i=="lladdr"){print tolower($(i+1)), $1; break}}'
    awk '{print tolower($2), $3}' /tmp/dhcp.leases 2>/dev/null
  } | awk -v bebas=" $bebas " -v targets=" $targets " '
      { mac=$1; ip=$2
        if (targets != "  ") { if (index(targets, " " mac " ") == 0) next }
        else if (index(bebas, " " mac " ") > 0) next
        if (!(ip in seen)) { seen[ip]=1; print ip } }'
)
deleted=0
if command -v conntrack >/dev/null && [ -n "$ips" ]; then
  for ip in $ips; do
    case $ip in *:*) fam="-f ipv6";; *) fam="";; esac
    conntrack $fam -D -s "$ip" >/dev/null 2>&1 && deleted=1
    conntrack $fam -D -d "$ip" >/dev/null 2>&1 && deleted=1
  done
fi
# Cadangan global hanya untuk flush tanpa target spesifik yang IP-nya
# sama sekali tidak terpetakan. Target spesifik (satu/beberapa MAC)
# yang tidak terpetakan dilewati saja: flush global akan memutus
# perangkat Bebas/VPN padahal perubahan hanya untuk perangkat itu.
# Bila IP terpetakan tapi tidak ada entri conntrack (perangkat idle),
# juga jangan flush global.
if [ $deleted = 0 ] && [ -z "$ips" ]; then
  if [ -n "$targets" ]; then
    logger -t parental "dzaparental-flush: IP perangkat target tidak terpetakan, flush dilewati"
  else
    logger -t parental "dzaparental-flush: IP perangkat tidak terpetakan, memakai flush conntrack global"
    if command -v conntrack >/dev/null; then conntrack -F >/dev/null 2>&1
    elif [ -w /proc/net/nf_conntrack ]; then echo f > /proc/net/nf_conntrack 2>/dev/null; fi
  fi
fi
# hanya pemanggilan terakhir arah menutup yang mencabut jeda
[ $open = 0 ] && ( sleep 3; [ "$(cat /tmp/parental.jeda 2>/dev/null)" = "$tok" ] && nft delete table inet parental_jeda ) </dev/null >/dev/null 2>&1 &
exit 0
