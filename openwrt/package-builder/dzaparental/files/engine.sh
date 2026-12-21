#!/bin/sh
# Menyusun dnsmasq + nftables dari konfigurasi
# dzaparental 4.1 — engine resmi (rombak v3.58): UCI /etc/config/parental sumber kebenaran.
. /usr/lib/dzaparental/common.sh
FINAL=/tmp/parental; T=/tmp/parental.new.$$
trap 'rm -rf "$T"' EXIT
R=$(cat /tmp/parental.rev 2>/dev/null)
dz_sync_config
. "$DZ_CONF"
# r8: master mati jangan menyusun apa pun (dulu tetap resolve
# whitelist, membangun grup, dan menyiapkan DoH walau mati).
if [ "${PARENTAL:-0}" != 1 ]; then
  dz_off_normal master-off
  exit 0
fi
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
# entri manual, masing-masing DoH lewat proxy DoH internal dzaparental
# sendiri (127.0.0.1#55353, #55354, ...; 5.4, tanpa https-dns-proxy),
# selain itu IP plain
# preset/manual. Tanpa preset & manual: perilaku lama 4.0 persis
# (mode default/plain/doh dari dns_mode/dns_plain/dns_doh).
UP=""; EFF=default; DOH_N=0; : > $T/doh.list
P=""; command -v socat >/dev/null 2>&1 && [ -x /usr/lib/dzaparental/doh-proxy.sh ] && P=/usr/lib/dzaparental/doh-proxy.sh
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
    echo "$((55353+DOH_N))|$1|${2:-1.1.1.1,8.8.8.8}" >> $T/doh.list
    UP="$UP
server=127.0.0.1#$((55353+DOH_N))"
    DOH_N=$((DOH_N+1))
    # r8 anti-DNS-nyangkut: IP plain penyedia yang sama ikut jadi
    # upstream CADANGAN sesudah DoH. Dulu upstream hanya proxy
    # port DoH internal; proxy hidup tetapi tidak mendengar = semua
    # DNS timeout dan internet mati. Dengan strict-order di
    # konfigurasi grup, DoH tetap dicoba dulu dan plain hanya
    # dipakai bila DoH gagal/timeout. Penyaringan grup (local=)
    # tidak berubah sama sekali.
    [ -n "$3" ] && add_plain "$3"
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
  [ -n "${DNS_MANUAL_DOH:-}" ] && add_doh "$DNS_MANUAL_DOH" "${DNS_MANUAL_BOOT:-}" "$(echo "${DNS_MANUAL_BOOT:-}" | tr ',' ' ')"
  UP=${UP#
}
  if [ -n "$UP" ]; then
    plain_n=$(echo "$UP" | grep -vc '^server=127\.0\.0\.1#553[5-7][0-9]$')
    if [ "$DOH_N" -gt 0 ] && [ "$plain_n" -gt 0 ]; then EFF=mix
    elif [ "$DOH_N" -gt 0 ]; then EFF=doh
    else EFF=plain; fi
    [ "$DOH_N" -gt 0 ] && [ -z "$P" ] && logger -t parental "DoH dipilih tetapi proxy DoH internal belum siap (socat), memakai IP plain preset/manual"
  fi
else
  case "${DNS_MODE:-default}" in
    plain) add_plain "$DNS_PLAIN"; UP=${UP#
}; [ -n "$UP" ] && EFF=plain;;
    doh) add_doh "$DNS_DOH" "${DNS_BOOT:-}" "$(echo "${DNS_BOOT:-}" | tr ',' ' ')"; UP=${UP#
}
      if [ "$DOH_N" -gt 0 ]; then
        # r8: cadangan plain ikut upstream -> status jujur mix.
        if echo "$UP" | grep -qv '^server=127\.0\.0\.1#553[5-7][0-9]$'; then EFF=mix; else EFF=doh; fi
      else logger -t parental "DoH dipilih tetapi proxy DoH internal belum siap (socat), memakai DNS bawaan router"; fi;;
  esac
fi
[ -n "$UP" ] || UP="server=127.0.0.1#53"
# r9: deteksi loop/bentrok DNS SEBELUM resolve statis dan sebelum
# aturan apa pun dimuat. Upstream yang menunjuk DNS lain lokal
# (Nikki 1053/OpenClash 7874/proxy asing), dnsmasq grup sendiri
# (5401+), atau DNS utama yang rantainya menunjuk balik dibatalkan
# dulu agar query tidak muter sampai hang. Masih ada upstream aman
# = filter lanjut; tidak ada = penerapan dibatalkan aman (off
# normal, internet hidup, alasan tampil), bukan hang.
if ! dz_dns_guard_upstream "$T/doh.list"; then
  _loop_reason="DNS bentrok/loop terdeteksi, penerapan dibatalkan aman: $DZ_DNS_DROPPED. Perbaiki upstream DNS dzaparental/DNS utama (jangan arahkan ke Nikki/OpenClash/port grup parental), lalu nyalakan lagi."
  logger -t parental "$_loop_reason"
  dz_off_normal dns-loop
  mkdir -p $FINAL
  echo gagal > $FINAL/sni.state
  echo "$_loop_reason" > $FINAL/sni.reason
  echo "$_loop_reason" > /tmp/parental.apply.error
  echo "$_loop_reason" > /tmp/parental.dnsloop
  exit 1
fi
if [ -n "$DZ_DNS_DROPPED" ]; then
  logger -t parental "upstream DNS bentrok dibatalkan, filter lanjut dengan upstream aman: $DZ_DNS_DROPPED"
  echo "$DZ_DNS_DROPPED" > /tmp/parental.dnsloop
else
  rm -f /tmp/parental.dnsloop
fi
# EFF dihitung ulang dari upstream hasil guard (jujur untuk status).
if [ "${DZ_DNS_FALLBACK:-0}" = 1 ]; then EFF=default
elif [ "$DOH_N" -gt 0 ]; then
  if echo "$UP" | grep -qv '^server=127\.0\.0\.1#553[5-7][0-9]$'; then EFF=mix; else EFF=doh; fi
elif echo "$UP" | grep -qv '^server=127\.0\.0\.1#53$'; then EFF=plain
else EFF=default; fi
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
# r7: resolve statis WAJIB berbatas waktu keras. coreutils-timeout
# tidak dinyatakan sebagai dependensi paket; tanpa timeout, nslookup
# ke upstream yang sedang sakit menggantung lama di tengah restart
# (dnsmasq grup belum jalan, internet mati). Watchdog membunuh
# nslookup sesudah 2 detik bila timeout tidak tersedia.
_nslookup() { # $1=domain $2=server; keluaran: daftar IP
  if command -v timeout >/dev/null; then
    timeout 2 nslookup "$1" "$2" 2>/dev/null
  else
    nslookup "$1" "$2" 2>/dev/null & _np=$!
    ( sleep 2; kill $_np 2>/dev/null ) & _nk=$!
    wait $_np 2>/dev/null; kill $_nk 2>/dev/null
  fi | awk '/^Name:/{f=1;next} f&&/^Address/{print $NF}'
}
WHITE4=""; WHITE6=""
if [ -s $DZ_WHITE_EFF ]; then
  _wsrv=$(echo "$UP" | sed -n 's/^server=\([0-9][0-9.]*\)$/\1/p' | head -n 1)
  [ -n "$_wsrv" ] || _wsrv=1.1.1.1
  # Resolve whitelist PARALEL + cache 1 jam (r6/r7): jalur lama
  # serial timeout 5 dtk/domain (s.d. 50 domain) adalah penyumbang
  # terbesar apply lambat di STB. IP dinamis tetap dijaga nftset=.
  mkdir -p /tmp/parental-cache
  _wh=$( { cat $DZ_WHITE_EFF; echo "$_wsrv"; } | sha256sum | cut -d' ' -f1 )
  _wc=/tmp/parental-cache/white-ips.$_wh
  if [ -f "$_wc" ] && [ $(( $(date +%s) - $(stat -c %Y "$_wc" 2>/dev/null || echo 0) )) -lt 3600 ]; then
    . "$_wc"
  else
    _wd=$(mktemp -d /tmp/parental-white.XXXXXX)
    _wn=0
    for _w in $(head -n 50 $DZ_WHITE_EFF); do
      _wn=$((_wn+1))
      ( _nslookup "$_w" "$_wsrv" > $_wd/$_wn ) &
      [ $((_wn % 20)) = 0 ] && wait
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
  if [ -f "$_bc" ] && [ $(( $(date +%s) - $(stat -c %Y "$_bc" 2>/dev/null || echo 0) )) -lt 3600 ]; then
    . "$_bc"
  else
    _bd=$(mktemp -d /tmp/parental-black.XXXXXX); _bn=0
    for _b in $(head -n 50 $D/black); do
      _bn=$((_bn+1))
      ( _nslookup "$_b" "$_bsrv" > $_bd/$_bn ) &
      [ $((_bn % 20)) = 0 ] && wait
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
src() {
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
meta() { cat $DZ_SHARE/lists/meta.yaml $D/remote/meta.yaml 2>/dev/null | sed -nE 's/^- IP-CIDR6?,([0-9A-Fa-f:.\/]+).*/\1/p'; }
# Performa Game 5.2 (tambahan saja; aturan blokir 5.1 tidak diubah):
# domain game terpilih disusun dari daftar subs yang sama dengan
# kategori games. Domain yang tercakup blokir manual DIBUANG dari
# pengecualian game (blokir manual tetap menang). Pengecualian ini
# hanya dipakai grup varian Game (global, semua perangkat Filter)
# di bawah; saat Mode Game mati semua grup persis seperti 5.1.
: > $T/game.domains; GAME4=""; GAME6=""
if [ "${PARENTAL:-0}" = 1 ] && [ "${GAME_ENABLED:-0}" = 1 ] && [ -n "${GAME_APPS:-}" ]; then
  for _ga in $GAME_APPS; do domains $_ga; done | sort -u > $T/game.domains.raw
  awk -v bf="$D/black" 'BEGIN{while((getline x<bf)>0)if(x!="")b[x]=1}
    {d=$0;skip=0;for(x in b)if(d==x||substr(d,length(d)-length(x))=="."x){skip=1;break}
     if(!skip)print d}' $T/game.domains.raw > $T/game.domains
  rm -f $T/game.domains.raw
  # IP statis game (paralel+cache, pola sama whitelist/blacklist):
  # benih set nft per-grup + pengecualian QUIC di lapisan SNI.
  # IP dinamis menyusul lewat nftset dnsmasq grup Game.
  if [ -s $T/game.domains ]; then
    _gsrv=$(echo "$UP" | sed -n 's/^server=\([0-9][0-9.]*\)$/\1/p' | head -n 1)
    [ -n "$_gsrv" ] || _gsrv=1.1.1.1
    mkdir -p /tmp/parental-cache
    _gh=$( { cat $T/game.domains; echo "$_gsrv"; } | sha256sum | cut -d' ' -f1 )
    _gc=/tmp/parental-cache/game-ips.$_gh
    if [ -f "$_gc" ] && [ $(( $(date +%s) - $(stat -c %Y "$_gc" 2>/dev/null || echo 0) )) -lt 3600 ]; then
      . "$_gc"
    else
      _gd=$(mktemp -d /tmp/parental-game.XXXXXX); _gn=0
      for _g in $(head -n 60 $T/game.domains); do
        _gn=$((_gn+1))
        ( _nslookup "$_g" "$_gsrv" > $_gd/$_gn ) &
        [ $((_gn % 20)) = 0 ] && wait
      done
      wait
      for _ip in $(cat $_gd/* 2>/dev/null); do
        case "$_ip" in
          *.*.*.*) case " $GAME4 " in *" $_ip "*) ;; *) GAME4="$GAME4 $_ip" ;; esac ;;
          *:*) case " $GAME6 " in *" $_ip "*) ;; *) GAME6="$GAME6 $_ip" ;; esac ;;
        esac
      done
      rm -rf "$_gd"
      printf 'GAME4="%s"\nGAME6="%s"\n' "$GAME4" "$GAME6" > "$_gc.tmp" && mv "$_gc.tmp" "$_gc"
    fi
  fi
fi
echo $GAME4 | tr ' ' '\n' | grep . > $T/game.ips4
echo $GAME6 | tr ' ' '\n' | grep . > $T/game.ips6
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
group() { # $1 = daftar kategori, $2 = 1 bila varian Performa Game; hasil di G
  # Varian Game adalah grup TERPISAH dengan kategori yang sama persis:
  # aturan blokirnya identik, hanya ditambah pengecualian/prioritas
  # trafik game terpilih. Grup biasa tidak berubah dari 5.1.
  _gf=${2:-0}
  G=$(awk -F: -v k="$1" -v g="$_gf" '$2==k && $3==g{print $1}' $T/groups); [ -n "$G" ] && return
  G=$(($(wc -l < $T/groups)+1)); echo "$G:$1:$_gf" >> $T/groups
  # Cache konfigurasi grup: kombinasi kategori yang sama tidak disusun ulang.
  mkdir -p /tmp/parental-cache
  GK=$( { echo "r9dns|$1|game=$_gf|${GAME_APPS:-}|$UP|${QLOG:-1}|${PARENTAL:-0}|${METAAI_EXEMPT:-1}|$LAN_IF"; cat $DZ_WHITE_EFF $D/black $T/game.domains 2>/dev/null; ls -l $DZ_SHARE/lists $D/lists $D/remote 2>/dev/null; } | sha256sum | cut -d' ' -f1 )
  if [ -f /tmp/parental-cache/g.$GK ]; then
    sed "s/^port=.*/port=$((5400+G))/; s|^pid-file=.*|pid-file=$FINAL/d$G.pid|; s|^log-facility=.*|log-facility=$QD/q$G.log|" /tmp/parental-cache/g.$GK > $T/d$G.conf
  else
  # Daftar pengecualian DNS grup ini: whitelist efektif selalu;
  # varian Game menambah domain game terpilih (sudah tanpa yang
  # tercakup blokir manual). Grup biasa = whitelist efektif saja,
  # persis 5.1.
  _gw=$DZ_WHITE_EFF
  if [ "$_gf" = 1 ]; then
    cat $DZ_WHITE_EFF $T/game.domains 2>/dev/null | sort -u > $T/gwhite.$G
    _gw=$T/gwhite.$G
  fi
  { echo "port=$((5400+G))"; echo "pid-file=$FINAL/d$G.pid"; for i in $LAN_IF; do echo "interface=$i"; done
    printf 'bind-dynamic\nno-resolv\nstrict-order\n'; echo "$UP"; printf 'cache-size=1000\nmax-ttl=10\nmax-cache-ttl=10\nneg-ttl=1\n'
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
         parent=d;print "local=/"d"/"}' $_gw -
    sed 's|.*|server=/&/#|' $DZ_WHITE_EFF
    # IP hasil resolve whitelist masuk set pengecualian nft (dinamis)
    while read -r _w; do
      [ -n "$_w" ] || continue
      echo "nftset=/$_w/4#inet#parental#white4"
      echo "nftset=/$_w/6#inet#parental#white6"
    done < $DZ_WHITE_EFF
    # Game: domain game diteruskan ke upstream + IP-nya masuk set
    # game PER-GRUP (bukan white4 global) agar perangkat lain tidak
    # ikut lolos di lapisan IP.
    if [ "$_gf" = 1 ]; then
      sed 's|.*|server=/&/#|' $T/game.domains
      while read -r _w; do
        [ -n "$_w" ] || continue
        echo "nftset=/$_w/4#inet#parental#g4$G"
        echo "nftset=/$_w/6#inet#parental#g6$G"
      done < $T/game.domains
    fi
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
  cp $T/d$G.conf /tmp/parental-cache/g.$GK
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
  _g4e=""; _g6e=""
  if [ "$_gf" = 1 ]; then
    _g4=$(echo $GAME4 | tr ' ' ','); _g6=$(echo $GAME6 | tr ' ' ',')
    [ -n "$_g4" ] && _g4e="elements = { $_g4 }"
    [ -n "$_g6" ] && _g6e="elements = { $_g6 }"
  fi
  { echo "set a$G { type ipv4_addr; flags interval; auto-merge; $e4 }"
    echo "set b$G { type ipv6_addr; flags interval; auto-merge; $e6 }"
    echo "set m$G { type ipv4_addr; flags interval; auto-merge; $f4 }"
    echo "set p$G { type ipv6_addr; flags interval; auto-merge; $f6 }"
    if [ "$_gf" = 1 ]; then
      echo "set g4$G { type ipv4_addr; flags interval; auto-merge; $_g4e }"
      echo "set g6$G { type ipv6_addr; flags interval; auto-merge; $_g6e }"
    fi
    echo "chain n$G { meta l4proto { tcp, udp } th dport 53 counter redirect to :$((5400+G)); }"
    echo "chain f$G {"
    if [ -n "$1" ] || [ "$_gf" = 1 ]; then
    echo " fib daddr type local tcp dport { 1080, 7890, 7891, 7893 } drop"
    echo " fib daddr type local accept"
    echo " ip daddr @white4 accept"
    echo " ip6 daddr @white6 accept"
    if [ "$_gf" = 1 ]; then
      # Performa Game: blokir manual tetap menang atas game, jadi
      # drop black ditulis SEBELUM accept game. Sesudah itu trafik
      # ke IP game terpilih ditandai DSCP EF (prioritas; tanpa meta
      # mark agar routing Nikki tidak terganggu) dan diterima —
      # termasuk QUIC/UDP443 ke IP game itu saja. Trafik lain
      # lanjut ke semua aturan blokir 5.1 di bawah, tidak berubah.
      case " $1 " in *" kustom "*)
        echo " ip daddr @black4 meta l4proto { tcp, udp } th dport { 80, 443 } counter drop"
        echo " ip6 daddr @black6 meta l4proto { tcp, udp } th dport { 80, 443 } counter drop";;
      esac
      echo " ip daddr @g4$G meta l4proto { tcp, udp } ip dscp set ef counter accept"
      echo " ip6 daddr @g6$G meta l4proto { tcp, udp } ip6 dscp set ef counter accept"
      case " ${GAME_APPS:-} " in *" mlbb "*)
        # Server Mobile Legends dihubungi langsung via TCP
        # 30000-30999 (tanpa DNS/SNI): prioritaskan + terima hanya
        # selama Mode Game global memilih MLBB.
        echo " meta nfproto ipv4 tcp dport 30000-30999 ip dscp set ef counter accept"
        echo " meta nfproto ipv6 tcp dport 30000-30999 ip6 dscp set ef counter accept";;
      esac
    fi
    if [ -n "$1" ]; then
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
    case " $1 " in *" kustom "*)
      echo " ip daddr @black4 meta l4proto { tcp, udp } th dport { 80, 443 } counter drop"
      echo " ip6 daddr @black6 meta l4proto { tcp, udp } th dport { 80, 443 } counter drop";;
    esac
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
    fi
    echo "}"
  } >> $T/chains
}
: > $T/pre; : > $T/nat
while IFS='|' read -r mac mode cats name sched porn dads dgame; do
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
  # Mode Game GLOBAL (5.2-r2, saran Farid): satu saklar global +
  # pilihan game, tanpa saklar per perangkat. Efektif untuk semua
  # perangkat Filter selama master + global Game menyala dan ada
  # game terpilih. Bebas/Blokir total/master mati = tidak ada
  # pengecualian game sama sekali (tidak berubah).
  dev_game=0
  if [ $PARENTAL = 1 ] && [ "${GAME_ENABLED:-0}" = 1 ] && [ $mode = filter ] && [ -n "${GAME_APPS:-}" ]; then dev_game=1; fi
  group "$E" "$dev_game"; echo "$mac|$G|$E|$dev_game" >> $T/devmap
  echo "ether saddr $mac counter goto f$G" >> $T/pre
  [ $PARENTAL = 1 ] && echo "ether saddr $mac goto n$G" >> $T/nat
done < "$DZ_DEVICES"
effective "$DEF"
# Perangkat tanpa pengaturan sendiri ikut global: varian Game juga
# berlaku untuk grup bawaan ini (semua perangkat Filter).
def_game=0
if [ $PARENTAL = 1 ] && [ "${GAME_ENABLED:-0}" = 1 ] && [ -n "${GAME_APPS:-}" ]; then def_game=1; fi
group "$E" "$def_game"; echo "*|$G|$E|$def_game" >> $T/devmap; echo "counter goto f$G" >> $T/pre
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
nft_err=$(nft -c -f $T/rules.nft 2>&1) || { logger -t parental "Aturan nft tidak sah, aturan lama dipertahankan: $nft_err"; mkdir -p $FINAL; echo gagal > $FINAL/sni.state; echo "engine berhenti sebelum SNI: aturan nft tidak sah (cek logread -e parental)" > $FINAL/sni.reason; echo "Aturan nft tidak sah: $(echo "$nft_err" | head -n 1)" > /tmp/parental.apply.error; exit 1; }
# r9: port dnsmasq grup (5401+) yang direbut layanan DNS lain
# membuat instance grup gagal bind berputar dan redirect DNS
# klien jatuh ke layanan asing. Batalkan aman sebelum swap/nft.
if ! _badport=$(dz_group_port_conflict "$T/groups"); then
  _loop_reason="Port DNS grup parental $_badport direbut layanan DNS lain, penerapan dibatalkan aman agar tidak bentrok/hang. Matikan layanan DNS lain di port itu atau ubah portnya, lalu nyalakan dzaparental lagi."
  logger -t parental "$_loop_reason"
  dz_off_normal dns-loop
  mkdir -p $FINAL
  echo gagal > $FINAL/sni.state
  echo "$_loop_reason" > $FINAL/sni.reason
  echo "$_loop_reason" > /tmp/parental.apply.error
  echo "$_loop_reason" > /tmp/parental.dnsloop
  exit 1
fi
# Tukar staging menjadi direktori aktif. r7: aturan nft dimuat
# PALING AKHIR, sesudah SNI + flush. Dulu nft (termasuk redirect
# DNS port 53 ke dnsmasq grup 5401+) dimuat sebelum SNI/flush,
# padahal instance dnsmasq grup baru dijalankan procd sesudah
# engine selesai — selama jeda itu DNS klien diarahkan ke port
# yang belum ada pendengarnya dan internet terasa mati, apalagi
# bila SNI/flush lambat karena CPU sibuk. Isi rules.nft tidak
# berubah sama sekali, hanya urutan pemuatannya.
rm -rf $FINAL.old; [ -d $FINAL ] && mv $FINAL $FINAL.old
mv $T $FINAL; trap - EXIT; T=$FINAL
if [ "${SNI_ENABLED:-1}" = 1 ]; then
  /usr/lib/dzaparental/sni.sh apply || logger -t parental "Lapisan SNI tidak aktif; DNS + IP tetap jalan"
else
  /usr/lib/dzaparental/sni.sh clear
fi
# putus koneksi lama agar aturan baru langsung berlaku (hanya perangkat yang diubah bila ada)
/usr/lib/dzaparental/flush.sh $(cat /tmp/parental.flush-macs 2>/dev/null); rm -f /tmp/parental.flush-macs
if ! nft_err=$(nft -f $T/rules.nft 2>&1); then
  logger -t parental "Gagal memuat aturan nft: $nft_err"
  echo "Gagal memuat aturan nft: $(echo "$nft_err" | head -n 1)" > /tmp/parental.apply.error
  # Gagal = kembali ke DNS bawaan router tanpa filter, jangan
  # tinggalkan redirect ke dnsmasq grup yang tidak jalan.
  nft delete table inet parental 2>/dev/null
  mkdir -p $FINAL; echo gagal > $FINAL/sni.state
  echo "engine gagal memuat aturan nft; filter mati, DNS bawaan router dipakai (cek logread -e parental)" > $FINAL/sni.reason
  rm -rf $FINAL; [ -d $FINAL.old ] && mv $FINAL.old $FINAL
  exit 1
fi
rm -rf $FINAL.old
# Jam malam sesudah tabel nft ada (sched menulis set jadwal).
/usr/lib/dzaparental/sched.sh force
exit 0
