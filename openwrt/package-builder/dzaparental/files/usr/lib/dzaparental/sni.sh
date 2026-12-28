#!/bin/sh
# Lapisan SNI: putus koneksi aplikasi yang tidak bergantung pada DNS router (mis. TikTok)
# Dipasang di raw/PREROUTING, jadi berjalan sebelum proxy transparan (Nikki/OpenClash)
# dzaparental 4.1 — lapisan SNI (iptables-nft raw/PREROUTING), whitelist menang atas SNI.
. /usr/lib/dzaparental/common.sh
T=/tmp/parental
# Memo pola per kategori dalam satu jalan sni.sh: pola sub membaca
# berkas subs tiap panggilan, padahal hasilnya sama selama apply.
pola() {
  eval "local _v=\${_pc_$1:-}"
  if [ -n "$_v" ]; then echo "$_v"; return; fi
  _v=$(_pola_raw "$1")
  eval "_pc_$1=\"\$_v\""
  echo "$_v"
}
_pola_raw() {
  case $1 in
    tiktok) echo "tiktok byteoversea ibytedtos ibyteimg byteimg muscdn musical.ly ttlivecdn tlivecdn ttwstatic ttoversea sgsnssdk isnssdk";;
    youtube) echo "youtube googlevideo ytimg youtu.be ggpht yt3.";;
    whatsapp) echo "whatsapp wa.me whatsapp.net static.whatsapp.net mmg.whatsapp.net cdn.whatsapp.net graph.whatsapp.com";;
    sosmed) echo "facebook fbcdn fbsbx fb.com messenger instagram cdninstagram threads.net twitter twimg telegram discord snapchat sc-cdn linkedin licdn pinterest pinimg reddit redditmedia line.me line-apps line-scdn";;
    streaming) echo "netflix nflxvideo nflximg vidio hotstar disneyplus disney spotify spotifycdn scdn.co bilibili primevideo aiv-cdn twitch ttvnw kick.com viu.com iflix hbomax max.com wetv visionplus rctiplus iqiyi bstation deezer joox soundcloud sndcdn";;
    games) echo "garena freefiremobile mobilelegends moonton youngjoygame roblox.com rbxcdn.com pubgmobile gpubgm igamecj proximabeta intlgame hoyoverse mihoyo supercell clashofclans clashroyale brawlstars epicgames fortnite riotgames steamcontent steampowered callofduty photonengine exitgames playstation xboxlive nintendo blizzard ubisoft battle.net";;
    ewallet) echo "shopee tokopedia lazada lazcdn blibli bukalapak dana.id gopay gojek ovo.id linkaja flip.id klikbca bca.co.id bri.co.id bni.co.id bankmandiri bsi.co.id cimbniaga permatabank danamon ocbc.id maybank midtrans xendit doku kredivo akulaku traveloka tiket.com";;
    # Web Porn + Anti Iklan WAJIB punya pola SNI (r8): sebelumnya dua
    # kategori ini hanya diblokir lewat DNS, jadi query yang tidak
    # lewat dnsmasq grup (fake-ip Nikki, DoH browser, cache) lolos
    # total walau saklarnya aktif — kategori aplikasi selamat karena
    # punya pola SNI. Daftar DNS tetap penuh (6.521 + 916 domain);
    # pola SNI dikurasi: kata kunci generik (porn/.xxx/.sex/.adult/
    # hentai menutup ribuan suffix daftar) + platform besar, total
    # 72 pola dewasa / 60 pola iklan per grup agar CPU STB tidak
    # memindai ribuan aturan string tiap paket 443. Whitelist tetap
    # menang (aturan RETURN ditulis sebelum DROP).
    dewasa) echo "porn .xxx .sex .adult hentai nsfw erotic camgirl sexvid sexcam sextube xvideos xnxx xhamster pornhub redtube youporn spankbang eporner tube8 beeg chaturbate stripchat livejasmin myfreecams bongacams camsoda streamate imlive flirt4free jerkmate camster cam4 onlyfans fansly rule34 e621 hanime nhentai exhentai e-hentai sankaku gelbooru hitomi.la javhd javlibrary javbus missav jable thisav avgle netflav supjav vjav brazzers bangbros realitykings naughtyamerica playboy penthouse hustler adultfriendfinder pornpics thumbzilla xozilla motherless literotica f95zone kemono liveporn bonga 91porn";;
    ads) echo "doubleclick googlesyndication googleadservices googleads adnxs amazon-adsystem criteo taboola outbrain popads popcash propellerads exoclick juicyads trafficjunky adsterra mgid revcontent zergnet scorecardresearch quantserve chartbeat hotjar admob mopub openx pubmatic casalemedia lijit media.net bluekai demdex adsrvr adtech serving-sys innovid moatads adroll quantcast adform flashtalking sizmek doubleverify adsafeprotected connatix nativo rubiconproject appnexus smartadserver bidswitch sharethrough teads triplelift indexexchange sovrn adskeeper adcash hilltopads monetag pushground";;
    kustom) head -n 100 $D/black 2>/dev/null;;
    *) grep "^$1|" $DZ_SHARE/subs | cut -d'|' -f6;;
  esac
}
# nama perintah berbeda antar versi/paket: utamakan varian -nft, cadangannya nama biasa
pick() { command -v $1-nft >/dev/null && echo $1-nft || echo $1; }
rst() { command -v $1-nft-restore >/dev/null && echo $1-nft-restore || echo $1-restore; }
clear_all() {
  for x in iptables ip6tables; do
    x=$(pick $x); command -v $x >/dev/null || continue
    $x -t raw -S PREROUTING 2>/dev/null | grep -E -- '-j (PC|PCTL)$' | sed 's/^-A/-D/' | while read -r rule; do $x -t raw $rule; done
    for c in $($x -t raw -S 2>/dev/null | awk '$1=="-N" && ($2 ~ /^PCTL[0-9]*$/ || $2 ~ /^PC[0-9]*$/){print $2}'); do $x -t raw -F $c; done
    for c in $($x -t raw -S 2>/dev/null | awk '$1=="-N" && ($2 ~ /^PCTL[0-9]*$/ || $2 ~ /^PC[0-9]*$/){print $2}'); do $x -t raw -X $c; done
  done 2>/dev/null
  rm -f $T/sni
}
state() { # $1 = aktif|idle|gagal, $2 = sebab yang bisa ditindaklanjuti
  mkdir -p $T; echo "$1" > $T/sni.state
  if [ -n "$2" ]; then echo "$2" > $T/sni.reason; else rm -f $T/sni.reason; fi
}
# uji apakah kernel mendukung pencocokan teks + MAC
cek() {
  REASON=""
  for x in iptables ip6tables; do
    c=$(pick $x); r=$(rst $x)
    command -v $c >/dev/null && command -v $r >/dev/null || { REASON="perintah $x belum ada (pasang paket $x-nft)"; return 1; }
    $c -t raw -N PCTLTEST 2>/dev/null
    $c -t raw -A PCTLTEST -m mac --mac-source 02:00:00:00:00:01 -j RETURN 2>/dev/null || REASON="kernel belum mendukung pencocokan MAC (kmod-ipt-core / kmod-nft-compat)"
    [ -n "$REASON" ] || $c -t raw -A PCTLTEST -p tcp --dport 443 -m string --algo bm --icase --string uji -j DROP 2>/dev/null || REASON="kernel belum mendukung pencocokan teks (pasang iptables-mod-filter dan kmod-ipt-filter yang sesuai versi kernel)"
    $c -t raw -F PCTLTEST 2>/dev/null; $c -t raw -X PCTLTEST 2>/dev/null
    [ -z "$REASON" ] || return 1
  done
  return 0
}
[ "$1" = clear ] && { clear_all; : > $T/sni.cats 2>/dev/null; state idle "lapisan SNI dimatikan dari konfigurasi"; exit 0; }
[ "$1" = cek ] && { cek; r=$?; [ $r = 0 ] || echo "$REASON"; exit $r; }
# apply
dz_sync_config
. "$DZ_CONF"
[ "${SNI_ENABLED:-1}" = 1 ] || { clear_all; state idle "dimatikan dari konfigurasi"; exit 0; }
SIG=$( { cat $T/groups $T/pre $DZ_WHITE_EFF $D/black 2>/dev/null; echo "quic=${QUIC_BLOCK:-1}"; } | sha256sum | cut -d' ' -f1)
# Ada kata SNI yang perlu ditegakkan? Sejak r8 Anti Iklan/Web Porn
# juga punya pola SNI, jadi idle hanya bila semua grup benar-benar
# tanpa kategori (master mati / semua Bebas / semua override mati).
WORDS_ALL=$(while IFS=: read -r g rest; do
  cats=${rest%%|*}
  for c in $cats; do pola $c; done
done < $T/groups 2>/dev/null | tr ' ' '\n' | grep -E '^[A-Za-z0-9._-]{4,}$' | sort -u)
# Kategori efektif yang ditegakkan SNI, untuk status jujur di UI/CLI.
awk -F: '{split($2,a,"|"); print a[1]}' $T/groups 2>/dev/null | tr ' ' '\n' | grep -v '^$' | sort -u | tr '\n' ' ' | sed 's/ $//' > $T/sni.cats
if [ -z "$WORDS_ALL" ]; then
  clear_all; : > $T/sni.cats
  state idle "tidak ada aturan SNI yang perlu ditegakkan (semua kategori termasuk Anti Iklan/Web Porn mati untuk semua grup)"
  echo "$SIG" > /tmp/parental.sni.sig
  exit 0
fi
# Cache tanda tangan hanya sah bila aturan SNI benar-benar masih
# terpasang ($T/sni ada). stop_service membersihkan aturan + state
# idle; tanpa cek ini apply berikutnya keluar diam-diam dan SNI
# hilang walau konfigurasi tidak berubah (restart layanan).
if [ -f $T/sni ] && [ "$SIG" = "$(cat /tmp/parental.sni.sig 2>/dev/null)" ]; then exit 0; fi
clear_all
cek || { state gagal "$REASON"; logger -t parental "Lapisan SNI tidak tersedia ($REASON), hanya DNS + IP"; exit 1; }
{ echo "*raw"; echo ":PCTL - [0:0]"
  awk -F: '{print ":PCTL"$1" - [0:0]"}' $T/groups
  # /sys/class/net selalu ada; perintah ip bisa saja tidak terpasang.
  for i in $LAN_IF $(ls /sys/class/net 2>/dev/null | grep -E '^(wlan|phy[0-9]+-ap)'); do echo "-A PREROUTING -i $i -j PCTL"; done
  # urutan perangkat sama persis dengan aturan nft
  sed -nE 's/^ether saddr ([0-9a-f:]+) (counter )?goto f([0-9]+)$/-A PCTL -m mac --mac-source \1 -g PCTL\3/p; s/^ether saddr ([0-9a-f:]+) goto blok$/-A PCTL -m mac --mac-source \1 -j RETURN/p; s/^(counter )?goto f([0-9]+)$/-A PCTL -g PCTL\2/p' $T/pre
  while IFS=: read -r g rest; do
    cats=${rest%%|*}; perf=${rest#*|}; [ "$perf" = "$rest" ] && perf=""
    # Endpoint DoH umum ikut diputus di SNI untuk grup terfilter:
    # DNS grup sudah memblokir namanya dan nft memblokir IP terkenalnya,
    # tetapi DoH ke IP lain/cache tetap lolos tanpa ini (r8). Proxy
    # DoH router sendiri tidak lewat chain LAN ini, jadi tidak putus.
    words=$( { for c in $cats; do [ $c = kustom ] || pola $c; done
      [ -n "$cats" ] && echo "dns.google cloudflare-dns.com mozilla.cloudflare-dns.com one.one.one.one dns.quad9.net dns.adguard-dns.com family.adguard-dns.com dns.nextdns.io doh.opendns.com doh.cleanbrowsing.org freedns.controld.com dns.alidns.com doh.pub use-application-dns.net mask.icloud.com cloudflare-ech.com encrypted-client-hello"
    } | tr ' ' '\n' | grep -E '^[A-Za-z0-9._-]{4,}$' | sort -u)
    # Kata blokir manual dipisah: urutan SNI = whitelist RETURN >
    # blokir manual DROP > performa RETURN > kategori DROP. Blokir
    # dan whitelist acuan utama; performa hanya menang atas aturan
    # lain (Anti Iklan/Web Porn/kategori/DoH) untuk sub-game yang
    # diizinkan. Sub-game yang diblokir tidak ada di $perf (engine).
    kwords=""
    case " $cats " in *" kustom "*) kwords=$(pola kustom | tr ' ' '\n' | grep -E '^[A-Za-z0-9._-]{4,}$' | sort -u) ;; esac
    pwords=""
    [ -n "$perf" ] && pwords=$(for c in $perf; do pola $c; done | tr ' ' '\n' | grep -E '^[A-Za-z0-9._-]{4,}$' | sort -u)
    [ -n "$words$kwords" ] || continue
    # Whitelist menang atas SNI: mis. com-facebook-aura.uptodown.com tidak
    # ikut terblokir kata "facebook" bila uptodown.com ada di whitelist.
    for w in $(cat $DZ_WHITE_EFF 2>/dev/null); do echo "-A PCTL$g -p tcp --dport 443 -m string --algo bm --icase --from 0 --to 4096 --string $w -j RETURN"; done
    for w in $kwords; do echo "-A PCTL$g -p tcp --dport 443 -m string --algo bm --icase --from 0 --to 4096 --string $w -j DROP"; done
    for w in $pwords; do echo "-A PCTL$g -p tcp --dport 443 -m string --algo bm --icase --from 0 --to 4096 --string $w -j RETURN"; done
    # Drop QUIC TIDAK ditulis di sini lagi: nft chain grup sudah
    # membuang UDP/443 sesudah accept whitelist & performa, jadi
    # keduanya benar-benar menang atas QUIC (dulu drop dobel di raw
    # ini membuang QUIC whitelist/performa sebelum nft sempat accept).
    # SNI ada di ClientHello awal; batasi pemindaian agar CPU router kecil tidak terbebani tiap paket besar.
    for w in $words; do echo "-A PCTL$g -p tcp --dport 443 -m string --algo bm --icase --from 0 --to 4096 --string $w -j DROP"; done
    # chat WhatsApp tidak memakai SNI: kenali awalan protokolnya ("WA" + versi)
    case " $cats " in *" whatsapp "*)
      for port in 80 443 5222; do for h in 574105 574106; do
        echo "-A PCTL$g -p tcp --dport $port -m string --algo bm --hex-string |$h| --from 40 --to 160 -j DROP"
      done; done;; esac
  done < $T/groups
  echo "COMMIT"
} > $T/sni.rules
ERR=$({ $(rst iptables) -n < $T/sni.rules && $(rst ip6tables) -n < $T/sni.rules; } 2>&1 >/dev/null)
if [ $? = 0 ]; then echo 1 > $T/sni; state aktif ""; echo "$SIG" > /tmp/parental.sni.sig
else clear_all; state gagal "gagal memuat aturan SNI: $(echo "$ERR" | head -n 1)"; logger -t parental "Gagal memuat aturan SNI: $ERR"; exit 1; fi
