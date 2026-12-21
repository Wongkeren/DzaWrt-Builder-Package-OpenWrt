#!/bin/sh
# Putus koneksi perangkat yang difilter saja (per IP), bukan seluruh conntrack router,
# agar perubahan blokir langsung berlaku tanpa mengganggu perangkat Bebas, VPN, dan router sendiri.
# Pemakaian: parental-flush [mac ...]  (tanpa argumen = semua perangkat non-Bebas yang terlihat di LAN)
# dzaparental 4.1 — putus koneksi perangkat yang diubah saja.
. /usr/lib/dzaparental/common.sh
dz_sync_config
. "$DZ_CONF" 2>/dev/null
q=""; for i in ${LAN_IF:-br-lan}; do q="$q\"$i\","; done; q="$q\"wlan*\",\"phy*-ap*\","
bebas=$(awk -F'|' '$2=="bebas"{print $1}' "$DZ_DEVICES" 2>/dev/null)
bebas=$(echo $bebas) # satu baris, untuk pencocokan di awk
exempt=""; [ -n "$bebas" ] && exempt="ether saddr { $(echo $bebas | tr '\n' ',' | sed 's/,$//; s/,/, /g') } accept"
# jeda singkat 3 detik: TCP lama di-reset (termasuk IPv6), QUIC/UDP 443
# ditahan sebentar supaya menyambung ulang lewat filter. Dulu 30 detik:
# sesudah blokir DIMATIKAN perangkat tampak offline setengah menit
# (temuan hardware Farid), padahal aturannya sudah terbuka.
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
# Kumpulkan IP target: argumen MAC (mis. dari jam malam), atau semua klien LAN non-Bebas.
targets="$*"
ips=$(
  { ip neigh show 2>/dev/null | awk '$2=="lladdr"{print tolower($3), $1}'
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
# Cadangan terakhir: hanya bila IP target sama sekali tidak terpetakan (tabel neighbor kosong)
# -> cara lama global, supaya blokir tetap langsung berlaku. Dicatat di log agar ketahuan.
# Bila IP terpetakan tapi tidak ada entri conntrack (perangkat idle), jangan flush global:
# itu akan memutus perangkat lain padahal perubahan hanya untuk satu perangkat.
_up=$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 999999)
if [ $deleted = 0 ] && [ -z "$ips" ] && [ "${_up:-999999}" -ge 180 ]; then
  logger -t parental "dzaparental-flush: IP perangkat tidak terpetakan, memakai flush conntrack global"
  if command -v conntrack >/dev/null; then conntrack -F >/dev/null 2>&1
  elif [ -w /proc/net/nf_conntrack ]; then echo f > /proc/net/nf_conntrack 2>/dev/null; fi
fi
# hanya pemanggilan terakhir yang mencabut jeda
( sleep 3; [ "$(cat /tmp/parental.jeda 2>/dev/null)" = "$tok" ] && nft delete table inet parental_jeda ) </dev/null >/dev/null 2>&1 &
exit 0
