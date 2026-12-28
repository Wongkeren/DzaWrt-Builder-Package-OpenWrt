#!/bin/sh
# Menyusun dnsmasq + nftables dari konfigurasi
# dzaparental 4.1 — engine resmi (rombak v3.58): UCI /etc/config/parental sumber kebenaran.
. /usr/lib/dzaparental/common.sh
FINAL=/tmp/parental; T=/tmp/parental.new.$$
trap 'rm -rf "$T"' EXIT
R=$(cat /tmp/parental.rev 2>/dev/null)
dz_sync_config
. "$DZ_CONF"
[ -n "$PORN" ] || case " $DEF " in *" dewasa "*) PORN=1;; *) PORN=0;; esac  # konfigurasi lama: Web Porn dulu bagian dari DEF
ALL="ads dewasa games sosmed streaming tiktok youtube whatsapp ewallet kustom mlbb freefire pubg codm roblox hoyoverse supercell steam epic pcgame konsol facebook instagram telegram line twitter discord snapchat pinterest reddit netflix disney prime hbo vidio wetv vision asia spotify musik twitch meeting remote"
# Susun di direktori staging. Penyaring lama tetap jalan sampai konfigurasi baru lolos validasi;
# procd yang menghentikan instance dnsmasq lama saat service restart (bukan pkill dari engine).
rm -rf $T; mkdir -p $T $FINAL; : > $T/groups; : > $T/chains; : > $T/devmap
QD=$D/log; mkdir -p $QD; [ "${QLOG:-1}" = 1 ] || rm -f $QD/q*.log
# Saklar utama mati = tidak memfilter dan tidak mencatat log baru
# (log lama dipertahankan, dashboard menampilkan keadaan mati).
[ "${PARENTAL:-0}" = 1 ] || QLOG=0
# DNS upstream (4.1 multi-pilih): preset yang dicentang (boleh >1) +
# entri manual, masing-masing DoH lewat instance https-dns-proxy sendiri
# (127.0.0.1#5380, #5381, ...) bila proxy terpasang, selain itu IP plain
# preset/manual. Tanpa preset & manual: perilaku lama 4.0 persis
# (mode default/plain/doh dari dns_mode/dns_plain/dns_doh).
UP=""; EFF=default; DOH_N=0; : > $T/doh.list
P=$(command -v https-dns-proxy || command -v https_dns_proxy)
add_plain() { # $1 = daftar IP spasi
  local x
  for x in $1; do
    case "
$UP
" in *"server=$x
"*) ;; *) UP="$UP
server=$x" ;; esac
  done
}
add_doh() { # $1 = URL DoH, $2 = IP bootstrap koma, $3 = IP plain cadangan
  if [ -n "$P" ] && [ -n "$1" ]; then
    case "
$(cat $T/doh.list)
" in *"|$1|"*) return ;; esac
    echo "$((5380+DOH_N))|$1|${2:-1.1.1.1,8.8.8.8}" >> $T/doh.list
    UP="$UP
server=127.0.0.1#$((5380+DOH_N))"
    DOH_N=$((DOH_N+1))
  elif [ -n "$3" ]; then
    add_plain "$3"
  fi
}
if [ -n "${DNS_PRESETS:-}" ] || [ -n "${DNS_MANUAL_PLAIN:-}" ] || [ -n "${DNS_MANUAL_DOH:-}" ]; then
  for id in $DNS_PRESETS; do
    pr=$(dz_dns_preset "$id") || continue
    p_plain=${pr%%|*}; p_doh=${pr#*|}
    if [ -n "$p_doh" ]; then
      add_doh "$p_doh" "$(echo "$p_plain" | tr ' ' ',')" "$p_plain"
    else
      add_plain "$p_plain"
    fi
  done
  [ -n "${DNS_MANUAL_PLAIN:-}" ] && add_plain "$DNS_MANUAL_PLAIN"
  [ -n "${DNS_MANUAL_DOH:-}" ] && add_doh "$DNS_MANUAL_DOH" "${DNS_MANUAL_BOOT:-}" ""
  UP=${UP#
}
  if [ -n "$UP" ]; then
    plain_n=$(echo "$UP" | grep -vc '^server=127\.0\.0\.1#53[0-9][0-9]$')
    if [ "$DOH_N" -gt 0 ] && [ "$plain_n" -gt 0 ]; then EFF=mix
    elif [ "$DOH_N" -gt 0 ]; then EFF=doh
    else EFF=plain; fi
    [ "$DOH_N" -gt 0 ] && [ -z "$P" ] && logger -t parental "DoH dipilih tetapi https-dns-proxy belum terpasang, memakai IP plain preset/manual"
  fi
else
  case "${DNS_MODE:-default}" in
    plain) add_plain "$DNS_PLAIN"; UP=${UP#
}; [ -n "$UP" ] && EFF=plain;;
    doh) add_doh "$DNS_DOH" "${DNS_BOOT:-}" ""; UP=${UP#
}
      if [ "$DOH_N" -gt 0 ]; then EFF=doh
      else logger -t parental "DoH dipilih tetapi https-dns-proxy belum terpasang, memakai DNS bawaan router"; fi;;
  esac
fi
[ -n "$UP" ] || UP="server=127.0.0.1#53"
[ "$DOH_N" -gt 0 ] && echo "$P" > $T/doh.bin
echo $EFF > /tmp/parental.dns
# Whitelist harus menang di SEMUA lapisan, termasuk IP/nft: CIDR Meta
# (meta.yaml) ikut men-drop IP muse.ai walau DNS+SNI sudah lolos
# (kejadian hardware 14:21). Dua jalur pengecualian:
#  a) statis: resolve domain whitelist saat apply lewat upstream plain
#     pertama (bukan DNS router, menghindari fake-ip Nikki);
#  b) dinamis: dnsmasq nftset= mengisi set yang sama dengan IP persis
#     yang diterima klien saat ia me-resolve domain whitelist.
# Set dicek (accept) sebelum semua drop CIDR di chain grup. IP bersama
# CDN bisa ikut lolos di lapisan IP, tetapi DNS+SNI tetap memblokir
# domain lain di IP yang sama.
WHITE4=""; WHITE6=""
if [ -s $DZ_WHITE_EFF ]; then
  _wsrv=$(echo "$UP" | sed -n 's/^server=\([0-9][0-9.]*\)$/\1/p' | head -n 1)
  [ -n "$_wsrv" ] || _wsrv=1.1.1.1
  # Resolve whitelist PARALEL + cache 10 menit (r6): jalur lama
  # serial timeout 5 dtk/domain (s.d. 50 domain) adalah penyumbang
  # terbesar apply lambat di STB. IP dinamis tetap dijaga nftset=.
  mkdir -p /tmp/parental-cache
  _wh=$( { cat $DZ_WHITE_EFF; echo "$_wsrv"; } | sha256sum | cut -d' ' -f1 )
  _wc=/tmp/parental-cache/white-ips.$_wh
  if [ -f "$_wc" ] && [ $(( $(date +%s) - $(stat -c %Y "$_wc" 2>/dev/null || echo 0) )) -lt 600 ]; then
    . "$_wc"
  else
    _wto=""; command -v timeout >/dev/null && _wto="timeout 3"
    _wd=$(mktemp -d /tmp/parental-white.XXXXXX)
    _wn=0
    for _w in $(head -n 50 $DZ_WHITE_EFF); do
      _wn=$((_wn+1))
      ( $_wto nslookup "$_w" "$_wsrv" 2>/dev/null | awk '/^Name:/{f=1;next} f&&/^Address/{print $NF}' > $_wd/$_wn ) &
      [ $((_wn % 10)) = 0 ] && wait
    done
    wait
    for _ip in $(cat $_wd/* 2>/dev/null); do
      case "$_ip" in
        *.*.*.*) case " $WHITE4 " in *" $_ip "*) ;; *) WHITE4="$WHITE4 $_ip" ;; esac ;;
        *:*) case " $WHITE6 " in *" $_ip "*) ;; *) WHITE6="$WHITE6 $_ip" ;; esac ;;
      esac
    done
    rm -rf "$_wd"
    printf 'WHITE4="%s"\nWHITE6="%s"\n' "$WHITE4" "$WHITE6" > "$_wc.tmp" && mv "$_wc.tmp" "$_wc"
  fi
fi
# Blokir manual ditegakkan juga di lapisan IP (5.0): domain black
# di-resolve statis (paralel+cache sama seperti whitelist) masuk set
# black4/black6; grup berkategori kustom men-drop IP itu di 80/443.
# Whitelist accept ditulis sebelum drop ini, jadi whitelist tetap
# satu-satunya pengecualian. IP bersama CDN bisa ikut tertahan di
# lapisan IP saja; DNS+SNI tetap per-domain.
BLACK4=""; BLACK6=""
if [ -s $D/black ] && [ "${PARENTAL:-0}" = 1 ]; then
  _bsrv=$(echo "$UP" | sed -n 's/^server=\([0-9][0-9.]*\)$/\1/p' | head -n 1)
  [ -n "$_bsrv" ] || _bsrv=1.1.1.1
  mkdir -p /tmp/parental-cache
  _bh=$( { cat $D/black; echo "$_bsrv"; } | sha256sum | cut -d' ' -f1 )
  _bc=/tmp/parental-cache/black-ips.$_bh
  if [ -f "$_bc" ] && [ $(( $(date +%s) - $(stat -c %Y "$_bc" 2>/dev/null || echo 0) )) -lt 600 ]; then
    . "$_bc"
  else
    _bto=""; command -v timeout >/dev/null && _bto="timeout 3"
    _bd=$(mktemp -d /tmp/parental-black.XXXXXX); _bn=0
    for _b in $(head -n 50 $D/black); do
      _bn=$((_bn+1))
      ( $_bto nslookup "$_b" "$_bsrv" 2>/dev/null | awk '/^Name:/{f=1;next} f&&/^Address/{print $NF}' > $_bd/$_bn ) &
      [ $((_bn % 10)) = 0 ] && wait
    done
    wait
    for _ip in $(cat $_bd/* 2>/dev/null); do
      case "$_ip" in
        *.*.*.*) case " $BLACK4 " in *" $_ip "*) ;; *) BLACK4="$BLACK4 $_ip" ;; esac ;;
        *:*) case " $BLACK6 " in *" $_ip "*) ;; *) BLACK6="$BLACK6 $_ip" ;; esac ;;
      esac
    done
    rm -rf "$_bd"
    printf 'BLACK4="%s"\nBLACK6="%s"\n' "$BLACK4" "$BLACK6" > "$_bc.tmp" && mv "$_bc.tmp" "$_bc"
  fi
fi
_b4=$(echo $BLACK4 | tr ' ' ','); _b6=$(echo $BLACK6 | tr ' ' ',')
_w4=$(echo $WHITE4 | tr ' ' ','); _w6=$(echo $WHITE6 | tr ' ' ',')
{ echo "set white4 { type ipv4_addr; flags interval; auto-merge; $([ -n "$_w4" ] && echo "elements = { $_w4 }") }"
  echo "set white6 { type ipv6_addr; flags interval; auto-merge; $([ -n "$_w6" ] && echo "elements = { $_w6 }") }"
  echo "set black4 { type ipv4_addr; flags interval; auto-merge; $([ -n "$_b4" ] && echo "elements = { $_b4 }") }"
  echo "set black6 { type ipv6_addr; flags interval; auto-merge; $([ -n "$_b6" ] && echo "elements = { $_b6 }") }"
} >> $T/chains
quoted() { for i in $1; do printf '"%s",' $i; done; }
IFS_Q=$(quoted "$LAN_IF"); IFS_Q=${IFS_Q%,}
IFS_Q="$IFS_Q, \"wlan*\", \"phy*-ap*\""
# Memo src per apply: daftar kategori yang sama dibaca domains() dan
# cidrs() berkali-kali (per grup), hasilnya sama selama satu apply.
src() {
  if [ -f $T/src.$1 ]; then cat $T/src.$1; return; fi
  _src_raw "$1" > $T/src.$1
  cat $T/src.$1
}
_src_raw() {
  l=$(grep "^$1|" $DZ_SHARE/subs)
  if [ -n "$l" ]; then
    IFS='|' read -r k g n h rest <<SUB
$l
SUB
    awk -v H="$h" 'BEGIN{c=split(H,a,";")} /^ +# /{on=0; for(i=1;i<=c;i++) if(index($0,"# " a[i])) on=1} on' $DZ_SHARE/lists/$g.yaml
    cat $D/remote/s_$1.list 2>/dev/null; return
  fi
  f=$DZ_SHARE/lists/$1.yaml; r=""
  # anti-iklan/dewasa: file lokal lama (Nikki/OpenClash/salin manual) menang, lalu bawaan paket
  [ $1 = ads ] && { f=$D/lists/antiiklan.yaml; [ -f "$f" ] || f=$DZ_SHARE/lists/antiiklan.yaml; r=$D/remote/ads.list; }
  [ $1 = dewasa ] && { f=$D/lists/adult.yaml; [ -f "$f" ] || f=$DZ_SHARE/lists/adult.yaml; }
  [ $1 = adult ] && { f=$D/lists/adult.yaml; [ -f "$f" ] || f=$DZ_SHARE/lists/adult.yaml; }
  [ $1 = adult ] && r=$D/remote/porn.list
  case $1 in games|sosmed|streaming|tiktok|youtube|whatsapp) r=$D/remote/$1.list;; esac
  for x in $f $r; do [ -f $x ] && { cat $x; echo; }; done
}
domains() { # cache persisten antar penerapan: daftar hanya diurai ulang bila file daftar berubah
  C=/tmp/parental-cache; mkdir -p $C
  stale=0; [ -f $C/c.$1 ] || stale=1
  for f in $DZ_SHARE/lists/*.yaml $D/lists/*.yaml $D/remote/*.list $D/black; do
    [ -f "$f" ] && [ "$f" -nt $C/c.$1 ] && stale=1
  done
  if [ $stale = 1 ]; then
    src $1 | tr -d '\r' | sed -nE "/#noblock/d; s/^[[:space:]]*-[[:space:]]*'?(DOMAIN(-SUFFIX)?,|\+\.)([A-Za-z0-9._-]+).*/\3/p; s/^(\+\.)?([A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*)\$/\2/p" > $C/c.$1.n
    [ $1 = dewasa ] && domains adult >> $C/c.$1.n
    [ $1 = kustom ] && cat $D/black >> $C/c.$1.n
    mv $C/c.$1.n $C/c.$1
  fi
  cat $C/c.$1
}
cidrs() { src $1 | sed -nE '/#noblock/d; s/^[[:space:]]*-[[:space:]]*IP-CIDR6?,([0-9A-Fa-f:.\/]+).*/\1/p'; }
# CIDR performa: baris #noblock ikut (range server game yang sengaja
# tidak diblokir di lapisan IP, mis. Roblox) — untuk set accept.
cidrs_all() { src $1 | sed -nE 's/^[[:space:]]*-[[:space:]]*IP-CIDR6?,([0-9A-Fa-f:.\/]+).*/\1/p'; }
meta() { cat $DZ_SHARE/lists/meta.yaml $D/remote/meta.yaml 2>/dev/null | sed -nE 's/^- IP-CIDR6?,([0-9A-Fa-f:.\/]+).*/\1/p'; }
effective() {
  E=""
  for c in $ALL; do
    if [ $c = ads ]; then [ $PARENTAL = 1 ] && [ $ADS = 1 ] && E="$E ads"
    elif [ $c = dewasa ]; then [ $PARENTAL = 1 ] && [ "$PORN" = 1 ] && E="$E dewasa"  # Web Porn: saklar Global, semua perangkat yang difilter
    elif [ $c = kustom ]; then [ $PARENTAL = 1 ] && [ -s $D/black ] && E="$E kustom"  # daftar Blokir: semua perangkat yang difilter, seperti Whitelist
    elif [ $PARENTAL = 1 ]; then case " $1 " in *" $c "*) E="$E $c";; esac; fi
  done
  E=${E# }
}
# Performa efektif satu perangkat/grup: sub-game performa yang TIDAK
# sedang diblokir. Prioritas (keputusan Farid 2026-12-29, semantik lama
# dipertahankan): whitelist > blokir (blocklist, kategori/sub-game,
# jam malam, Blokir total) > performa > Anti Iklan/Web Porn/SNI/QUIC/
# 853/DoH. Jam malam & Blokir total ditegakkan chain blok/jadwal
# sebelum grup ini, jadi tidak perlu dicek di sini. $1=kategori
# efektif, $2=daftar performa diminta; hasil di PERF.
perf_effective() {
  PERF=""
  [ "${PARENTAL:-0}" = 1 ] || return
  case " $1 " in *" games "*) return ;; esac
  local s
  for s in $2; do
    case " $1 " in *" $s "*) ;; *) PERF="$PERF $s" ;; esac
  done
  PERF=${PERF# }
}
group() { # $1 = daftar kategori, $2 = performa efektif; hasil di G
  G=$(awk -F: -v k="$1|$2" '$2==k{print $1}' $T/groups); [ -n "$G" ] && return
  G=$(($(wc -l < $T/groups)+1)); echo "$G:$1|$2" >> $T/groups
  # Domain performa grup ini (pengecualian setara whitelist khusus
  # grup): domain sub-game performa, kecuali yang tercakup blocklist
  # manual — blokir tetap menang atas performa di DNS juga.
  : > $T/perf$G.domains
  if [ -n "$2" ]; then
    for c in $2; do domains $c; done | sort -u |
      awk 'FILENAME!="-"{b[$1]=1;next}
        {d=$0;n=split(d,p,".");skip=0
         for(i=n;i>0;i--){s="";for(j=i;j<=n;j++)s=s (s?".":"") p[j];if(s in b){skip=1;break}}
         if(!skip)print d}' $D/black - > $T/perf$G.domains
  fi
  # Cache konfigurasi grup: kombinasi kategori yang sama tidak disusun ulang.
  mkdir -p /tmp/parental-cache
  GK=$( { echo "r4metaai|$1|perf:$2|$UP|${QLOG:-1}|${PARENTAL:-0}|${METAAI_EXEMPT:-1}|$LAN_IF"; cat $DZ_WHITE_EFF $D/black 2>/dev/null; ls -l $DZ_SHARE/lists $D/lists $D/remote 2>/dev/null; } | sha256sum | cut -d' ' -f1 )
  # Grup berperforma tidak memakai cache konfigurasi: nama set nftset
  # performa memuat nomor grup, cache lama bisa menunjuk set grup lain.
  if [ -z "$2" ] && [ -f /tmp/parental-cache/g.$GK ]; then
    sed "s/^port=.*/port=$((5400+G))/; s|^pid-file=.*|pid-file=$FINAL/d$G.pid|; s|^log-facility=.*|log-facility=$QD/q$G.log|" /tmp/parental-cache/g.$GK > $T/d$G.conf
  else
  { echo "port=$((5400+G))"; echo "pid-file=$FINAL/d$G.pid"; for i in $LAN_IF; do echo "interface=$i"; done
    printf 'bind-dynamic\nno-resolv\n'; echo "$UP"
    # Grup berperforma: cache DNS lebih besar agar domain game tidak
    # sering resolve ulang. max-ttl tetap 10 untuk semua: dnsmasq
    # tidak punya TTL per-domain yang aman, menaikkan se-grup akan
    # menunda blokir kategori lain yang baru dinyalakan.
    if [ -n "$2" ]; then printf 'cache-size=4000\nmax-ttl=10\nmax-cache-ttl=10\nneg-ttl=1\n'
    else printf 'cache-size=1000\nmax-ttl=10\nmax-cache-ttl=10\nneg-ttl=1\n'; fi
    [ "${QLOG:-1}" = 1 ] && { echo "log-queries=extra"; echo "log-facility=$QD/q$G.log"; }
    # DNS terenkripsi (DoH) & iCloud Private Relay dimatikan agar filter tidak bisa dilewati
    [ -n "$1" ] && for h in use-application-dns.net mask.icloud.com mask-h2.icloud.com dns.google dns64.dns.google cloudflare-dns.com chrome.cloudflare-dns.com mozilla.cloudflare-dns.com one.one.one.one family.cloudflare-dns.com security.cloudflare-dns.com dns.quad9.net dns10.quad9.net dns.adguard-dns.com family.adguard-dns.com dns.nextdns.io doh.opendns.com doh.familyshield.opendns.com doh.cleanbrowsing.org freedns.controld.com protective.joindns4.eu child.joindns4.eu noads.joindns4.eu child-noads.joindns4.eu dns.alidns.com doh.pub cloudflare-ech.com; do echo "local=/$h/"; done
    for c in $1; do domains $c; done | sort -u |
      awk '{n=split($0,p,".");r="";for(i=n;i>0;i--)r=r (r?".":"") p[i];print r"\t"$0}' | sort |
      awk -F'\t' 'FILENAME!="-"{w[$1]=1;next}
        {d=$2;n=split(d,p,".");skip=0
         for(i=n;i>0;i--){s="";for(j=i;j<=n;j++)s=s (s?".":"") p[j];if(s in w){skip=1;break}}
         if(skip)next
         # daftar terurut per label terbalik: induk selalu sebelum anaknya
         if(parent!="" && substr(d,length(d)-length(parent))=="."parent)next
         parent=d;print "local=/"d"/"}' $DZ_WHITE_EFF $T/perf$G.domains -
    sed 's|.*|server=/&/#|' $DZ_WHITE_EFF
    # Domain performa: resolve normal (server=/#) walau Anti Iklan/
    # Web Porn/kategori lain memuatnya; blocklist sudah disaring dari
    # daftar ini, jadi blokir manual tetap menang.
    sed 's|.*|server=/&/#|' $T/perf$G.domains
    # IP hasil resolve whitelist masuk set pengecualian nft (dinamis)
    while read -r _w; do
      [ -n "$_w" ] || continue
      echo "nftset=/$_w/4#inet#parental#white4"
      echo "nftset=/$_w/6#inet#parental#white6"
    done < $DZ_WHITE_EFF
    # IP hasil resolve domain performa masuk set accept grup ini
    # (dinamis, persis IP yang diterima klien): TCP+UDP ke IP itu
    # melewati drop SNI/QUIC/853/DoH/kategori di chain grup.
    while read -r _w; do
      [ -n "$_w" ] || continue
      echo "nftset=/$_w/4#inet#parental#perf4_$G"
      echo "nftset=/$_w/6#inet#parental#perf6_$G"
    done < $T/perf$G.domains
  } > $T/d$G.conf
  # Validasi tiap konfigurasi sebelum diterapkan. Bila opsi log tidak didukung, buang log saja lalu uji lagi.
  if ! dnsmasq --test -C $T/d$G.conf >/dev/null 2>&1; then
    sed -i '/^log-queries=/d; /^log-facility=/d' $T/d$G.conf
    if ! dnsmasq --test -C $T/d$G.conf >/dev/null 2>&1; then
      # dnsmasq tanpa dukungan nftset: pengecualian whitelist dinamis
      # mati, yang statis (resolve saat apply) tetap jalan.
      sed -i '/^nftset=/d' $T/d$G.conf
      logger -t parental "dnsmasq tanpa nftset: pengecualian IP whitelist hanya statis"
    fi
    dnsmasq --test -C $T/d$G.conf >/dev/null 2>&1 || { logger -t parental "Konfigurasi dnsmasq grup $G tidak sah, aturan lama dipertahankan"; mkdir -p $FINAL; echo gagal > $FINAL/sni.state; echo "engine berhenti sebelum SNI: konfigurasi dnsmasq grup $G tidak sah (cek logread -e parental)" > $FINAL/sni.reason; exit 1; }
    logger -t parental "Log query dimatikan untuk grup $G (konfigurasi log tidak didukung)"
  fi
  [ -z "$2" ] && cp $T/d$G.conf /tmp/parental-cache/g.$GK
  fi
  wa=0; fb=0
  case " $1 " in *" whatsapp "*) wa=1;; *" sosmed "*) fb=1;; esac
  { for c in $1; do cidrs $c; done; [ $wa = 1 ] && meta; } | sort -u > $T/ip
  # sosmed diblokir tetapi WhatsApp tidak: IP Meta diblokir kecuali port chat/telepon WhatsApp
  : > $T/fb; [ $fb = 1 ] && meta | sort -u > $T/fb
  m4=$(grep -v : $T/fb | tr '\n' ','); m6=$(grep : $T/fb | tr '\n' ',')
  f4=""; [ -n "$m4" ] && f4="elements = { ${m4%,} }"
  f6=""; [ -n "$m6" ] && f6="elements = { ${m6%,} }"
  v4=$(grep -v : $T/ip | tr '\n' ','); v6=$(grep : $T/ip | tr '\n' ',')
  e4=""; [ -n "$v4" ] && e4="elements = { ${v4%,} }"
  e6=""; [ -n "$v6" ] && e6="elements = { ${v6%,} }"
  # Set accept performa: CIDR statis sub-game (termasuk #noblock)
  # + IP dinamis dari nftset dnsmasq di atas.
  : > $T/pip; for c in $2; do cidrs_all $c; done | sort -u > $T/pip
  pv4=$(grep -v : $T/pip | tr '\n' ','); pv6=$(grep : $T/pip | tr '\n' ',')
  pe4=""; [ -n "$pv4" ] && pe4="elements = { ${pv4%,} }"
  pe6=""; [ -n "$pv6" ] && pe6="elements = { ${pv6%,} }"
  { echo "set perf4_$G { type ipv4_addr; flags interval; auto-merge; $pe4 }"
    echo "set perf6_$G { type ipv6_addr; flags interval; auto-merge; $pe6 }"
    echo "set a$G { type ipv4_addr; flags interval; auto-merge; $e4 }"
    echo "set b$G { type ipv6_addr; flags interval; auto-merge; $e6 }"
    echo "set m$G { type ipv4_addr; flags interval; auto-merge; $f4 }"
    echo "set p$G { type ipv6_addr; flags interval; auto-merge; $f6 }"
    echo "chain n$G { meta l4proto { tcp, udp } th dport 53 counter redirect to :$((5400+G)); }"
    echo "chain f$G {"
    if [ -n "$1" ]; then
    echo " fib daddr type local tcp dport { 1080, 7890, 7891, 7893 } drop"
    echo " fib daddr type local accept"
    echo " ip daddr @white4 accept"
    echo " ip6 daddr @white6 accept"
    # Blokir manual sesudah whitelist, sebelum performa: blokir dan
    # whitelist acuan utama, performa tidak boleh melewatinya.
    case " $1 " in *" kustom "*)
      echo " ip daddr @black4 meta l4proto { tcp, udp } th dport { 80, 443 } counter drop"
      echo " ip6 daddr @black6 meta l4proto { tcp, udp } th dport { 80, 443 } counter drop";;
    esac
    # Performa game (TCP+UDP): accept sesudah whitelist & blocklist,
    # sebelum drop ACK/853/QUIC/DoH-IP/kategori/port game. Sub-game
    # yang diblokir tidak pernah masuk daftar ini (perf_effective),
    # jadi blokir selalu menang; yang diizinkan tidak lagi melewati
    # hambatan dzaparental sendiri.
    if [ -n "$2" ]; then
      echo " ip daddr @perf4_$G counter accept"
      echo " ip6 daddr @perf6_$G counter accept"
    fi
    # Blokir manual sesudah whitelist, sebelum performa: blokir dan
    # whitelist acuan utama, performa tidak boleh melewatinya.
    # koneksi yang sudah terbuka sebelum diblokir diputus, agar aplikasi menyambung ulang lewat filter
    echo " tcp dport { 80, 443, 5222 } tcp flags & (syn | ack) == ack ct state new drop"
    echo " meta l4proto { tcp, udp } th dport 853 drop"
    # QUIC (UDP/443) ditahan untuk grup terfilter (saklar quic,
    # bawaan nyala): QUIC mengenkripsi SNI, tanpa ini kategori
    # termasuk Web Porn/Anti Iklan bisa dilewati. Bebas/master
    # mati grupnya kosong sehingga tidak ikut tertahan.
    [ "${QUIC_BLOCK:-1}" = 1 ] && echo " udp dport 443 counter drop"
    echo " ip daddr { 1.1.1.1, 1.0.0.1, 8.8.8.8, 8.8.4.4, 9.9.9.9, 149.112.112.112, 208.67.222.222, 208.67.220.220, 94.140.14.14, 94.140.15.15, 45.90.28.37, 45.90.30.37, 76.76.2.2, 76.76.10.2, 185.228.168.9, 185.228.169.9, 86.54.11.11, 86.54.11.211, 77.88.8.8, 223.5.5.5, 119.29.29.29 } meta l4proto { tcp, udp } th dport 443 drop"
    echo " ip6 daddr { 2606:4700:4700::1111, 2606:4700:4700::1001, 2001:4860:4860::8888, 2001:4860:4860::8844, 2620:fe::fe, 2620:fe::9 } meta l4proto { tcp, udp } th dport 443 drop"
    echo " ip daddr @a$G counter drop"
    echo " ip6 daddr @b$G counter drop"
    echo " ip daddr @m$G tcp dport != 5222 drop"
    echo " ip daddr @m$G udp dport != 3478 drop"
    echo " ip6 daddr @p$G tcp dport != 5222 drop"
    echo " ip6 daddr @p$G udp dport != 3478 drop"
    [ $wa = 1 ] && { echo " tcp dport { 5222, 5223 } drop"; echo " udp dport 3478 drop"; }
    # Game: setelah login, server game dihubungi langsung lewat IP + port khusus (tanpa DNS/SNI), jadi port-nya ikut diblokir.
    # Mobile Legends memakai TCP 30000-30999. Hapus blok "case" ini jika ada aplikasi lain yang ikut terganggu.
    case " $1 " in *" games "*) ;; *" mlbb "*) echo " tcp dport 30000-30999 drop";; esac
    case " $1 " in *" games "*)
      echo " tcp dport { 30000-30999, 6006, 6674, 7006, 7889, 8001-8012, 9006, 10000-10019, 11000-11019, 12006, 12008, 13006, 13004, 14000, 17000, 17500, 18081, 18082, 20000-20002, 20371, 39003, 39006, 39698, 39779, 39800, 65010, 65050 } drop"
      echo " udp dport { 6006, 6008, 7008, 8008, 8011, 8700, 9008, 9030, 10000-10019, 10039, 10096, 10100, 10491, 10612, 11000-11019, 11455, 12008, 12070-12460, 13008, 13748, 13894, 13972, 17000, 17500, 20000-20002, 41182-41192, 7085-7995 } drop"
      # HTTPDNS Tencent/Alibaba/Baidu: dipakai game untuk mengabaikan DNS router; dengan ini game jatuh kembali ke DNS biasa yang sudah difilter
      echo " ip daddr { 119.29.29.29, 119.28.28.28, 182.254.116.116, 182.254.118.118, 203.107.1.1, 203.107.1.33, 203.107.1.34, 203.107.1.65, 203.107.1.66, 180.76.76.200 } tcp dport { 80, 443 } drop";;
    esac
    fi
    echo "}"
  } >> $T/chains
}
: > $T/pre; : > $T/nat
while IFS='|' read -r mac mode cats name sched porn dads gperf; do
  [ -n "$mac" ] || continue
  # default/kosong (warisan lama) = ikut global; none = tidak ada
  # kategori aplikasi sendiri. none BUKAN Bebas: Anti Iklan/Web Porn
  # global tetap diwarisi kecuali override per-perangkat eksplisit 0,
  # dan blokir manual tetap berlaku (bug hardware 5.0-r1: chain
  # perangkat cats=none kosong sehingga porn/ads global lolos).
  explicit_none=0
  if [ "$cats" = default ] || [ -z "$cats" ]; then cats=$(echo $DEF | tr ' ' ',')
  elif [ "$cats" = none ]; then cats=""; explicit_none=1; fi
  if [ $mode = blokir ] && [ $PARENTAL = 1 ]; then
    echo "ether saddr $mac goto blok" >> $T/pre; echo "ether saddr $mac accept" >> $T/nat; continue
  fi
  if [ $mode = bebas ]; then
    # Bebas/nonaktif menang total atas global: tanpa kategori, tanpa
    # Anti Iklan, tanpa Web Porn, tanpa blocklist kustom.
    E=""
  elif [ $explicit_none = 1 ]; then
    # Kategori aplikasi mati untuk perangkat ini, tetapi Anti
    # Iklan/Web Porn mengikuti global kecuali override eksplisit 0;
    # override eksplisit 1 tetap menyalakan walau global mati.
    # Semantik ini harus sama persis dengan effectiveCats() di UI.
    E=""
    if [ $PARENTAL = 1 ] && { [ "$dads" = 1 ] || { [ "$dads" != 0 ] && [ $ADS = 1 ]; }; }; then E="$E ads"; fi
    if [ $PARENTAL = 1 ] && { [ "$porn" = 1 ] || { [ "$porn" != 0 ] && [ "$PORN" = 1 ]; }; }; then E="$E dewasa"; fi
    # Blocklist manual tetap berlaku untuk perangkat Filter walau
    # semua kategori mati (bug: cats=none lolos dari kustom).
    [ $PARENTAL = 1 ] && [ -s $D/black ] && E="$E kustom"
    E=${E# }
  else
    G_PORN=$PORN; [ -n "$porn" ] && PORN=$porn
    G_ADS=$ADS; [ -n "$dads" ] && ADS=$dads
    effective "$(echo $cats | tr ',' ' ')"
    PORN=$G_PORN; ADS=$G_ADS
  fi
  # Performa perangkat: default/kosong ikut global, none mati,
  # daftar eksplisit menang. Bebas/Blokir total tidak dapat performa
  # (Bebas memang tanpa filter; Blokir total/jam malam menang).
  case "$gperf" in
    default|"") perf_req=${GAME_PERF:-} ;;
    none) perf_req="" ;;
    *) perf_req=$(echo "$gperf" | tr ',' ' ') ;;
  esac
  [ $mode = bebas ] && perf_req=""
  perf_effective "$E" "$perf_req"
  group "$E" "$PERF"; echo "$mac|$G|$E|$PERF" >> $T/devmap
  echo "ether saddr $mac counter goto f$G" >> $T/pre
  [ $PARENTAL = 1 ] && echo "ether saddr $mac goto n$G" >> $T/nat
done < "$DZ_DEVICES"
effective "$DEF"
perf_effective "$E" "${GAME_PERF:-}"
group "$E" "$PERF"; echo "*|$G|$E|$PERF" >> $T/devmap; echo "counter goto f$G" >> $T/pre
[ $PARENTAL = 1 ] && echo "goto n$G" >> $T/nat
for f in $QD/q*.log; do [ -f "$f" ] || continue; n=${f##*/q}; n=${n%.log}; grep -q "^$n:" $T/groups || rm -f "$f"; done
{ echo "table inet parental {}"; echo "delete table inet parental"; echo "table inet parental {"
  echo "set jadwal { type ether_addr; }"
  cat $T/chains
  echo "chain blok { fib daddr type local tcp dport { 1080, 7890, 7891, 7893 } drop; fib daddr type local accept; drop; }"
  echo "chain pre { type filter hook prerouting priority -190; policy accept;"
  echo "iifname != { $IFS_Q } accept"; echo "fib daddr type { broadcast, multicast } accept"
  echo "ether saddr @jadwal goto blok"; cat $T/pre; echo "}"
  echo "chain dns { type nat hook prerouting priority -120; policy accept;"
  echo "iifname != { $IFS_Q } accept"; cat $T/nat; echo "}"; echo "}"
} > $T/rules.nft
nft -c -f $T/rules.nft 2>/dev/null || { logger -t parental "Aturan nft tidak sah, aturan lama dipertahankan"; mkdir -p $FINAL; echo gagal > $FINAL/sni.state; echo "engine berhenti sebelum SNI: aturan nft tidak sah (cek logread -e parental)" > $FINAL/sni.reason; exit 1; }
# Tukar staging menjadi direktori aktif, baru terapkan nft + SNI.
rm -rf $FINAL.old; [ -d $FINAL ] && mv $FINAL $FINAL.old
mv $T $FINAL; trap - EXIT; T=$FINAL
if ! nft -f $T/rules.nft; then
  logger -t parental "Gagal memuat aturan nft"
  mkdir -p $FINAL; echo gagal > $FINAL/sni.state
  echo "engine berhenti sebelum SNI: gagal memuat aturan nft (cek logread -e parental)" > $FINAL/sni.reason
  rm -rf $FINAL; [ -d $FINAL.old ] && mv $FINAL.old $FINAL
  exit 1
fi
rm -rf $FINAL.old
/usr/lib/dzaparental/sched.sh force
if [ "${SNI_ENABLED:-1}" = 1 ]; then
  /usr/lib/dzaparental/sni.sh apply || logger -t parental "Lapisan SNI tidak aktif; DNS + IP tetap jalan"
else
  /usr/lib/dzaparental/sni.sh clear
fi
# Putus koneksi lama agar aturan baru langsung berlaku. Arahnya
# dibedakan pemanggil (rpcd): perangkat yang blokirnya dibuka
# di-flush --open (tanpa jeda reset), yang ditutup seperti biasa.
# Tanpa penanda perangkat: saklar utama mati / penanda buka global
# = arah membuka untuk semua, selain itu arah menutup.
close_macs=$(cat /tmp/parental.flush-macs 2>/dev/null)
open_macs=$(cat /tmp/parental.flush-open-macs 2>/dev/null)
global_open=0; [ -e /tmp/parental.flush-open ] && global_open=1
rm -f /tmp/parental.flush-macs /tmp/parental.flush-open-macs /tmp/parental.flush-open
if [ -n "$close_macs" ] || [ -n "$open_macs" ]; then
  [ -n "$close_macs" ] && /usr/lib/dzaparental/flush.sh $close_macs
  [ -n "$open_macs" ] && /usr/lib/dzaparental/flush.sh --open $open_macs
elif [ $global_open = 1 ] || [ "${PARENTAL:-0}" != 1 ]; then
  /usr/lib/dzaparental/flush.sh --open
else
  /usr/lib/dzaparental/flush.sh
fi
exit 0
