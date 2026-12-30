#!/bin/sh
# Generator profil mihomo dzatunnel (paket uji sandbox) 1.44.0-r1.
# : Proxy sendiri (akun VPN + grup), Profil sendiri
# (yaml per profil), Setting Mixin + Proxy Config dari UCI
# dzatunnel.setting diterapkan generator di atas profil.
# Rule parental selalu ditambahkan generator saat Save & Apply.
# Port tetap dzatunnel: mixed 6890, DNS 6453, controller 7090.
set -u
BASE=${DZ_BASE:-/etc/dzatunnel}
RUN=${DZ_RUN:-$BASE/run}
mkdir -p "$RUN/ui"
# Outbound Interface (1.44.0-r1, seperti Nikki): default
# unmodified = generator TIDAK menimpa interface-name profil,
# Direct-Modem/dialer, maupun akun VPN; jalur persis seperti
# ditulis user (mis. akun wwan0 tetap keluar modem). auto lama
# diperlakukan unmodified: dulu auto mengambil default route
# pertama (wlan0 metric 10) lalu mengganti wwan0 jadi wlan0,
# speedtest ketahan di WiFi. Hanya pilihan eksplisit
# usb0/wwan0/wlan0/eth0 yang mengarahkan interface-name
# usb0/wwan0 ke pilihan itu.
MODEM_IFACE=${DZ_MODEM_INTERFACE:-$(uci -q get dzatunnel.setting.modem_interface)}
case "$MODEM_IFACE" in
  unmodified|auto|'') MODEM_IFACE=unmodified ;;
  *[!A-Za-z0-9_.-]*) MODEM_IFACE=unmodified ;;
esac
# Provider kategori disalin (bukan symlink) supaya salinan akun
# proxy bisa diarahkan interface modemnya tanpa mengubah file
# akun asli pengguna di $BASE/providers/proxy.
rm -rf "$RUN/providers"
mkdir -p "$RUN/providers/proxy"
for pf in "$BASE"/providers/*.yaml; do
  # Baris #noblock tidak ikut diblokir: dibuang dari salinan
  # provider yang dipakai rule-set (mis. ggpht/gvt di youtube).
  [ -f "$pf" ] && sed '/#noblock/d' "$pf" > "$RUN/providers/$(basename "$pf")" 2>/dev/null
done
for af in "$BASE"/providers/proxy/*.yaml; do
  [ -f "$af" ] || continue
  if [ "$MODEM_IFACE" = "unmodified" ]; then
    cp "$af" "$RUN/providers/proxy/$(basename "$af")"
  else
    sed -E "s/^([[:space:]]*interface-name:[[:space:]]*)['\"]?(usb0|wwan0)['\"]?[[:space:]]*$/\1$MODEM_IFACE/" "$af" > "$RUN/providers/proxy/$(basename "$af")"
  fi
  chmod 600 "$RUN/providers/proxy/$(basename "$af")" 2>/dev/null
done
OUT=$RUN/config.yaml.tmp
: > "$OUT"
profile=${DZ_PROFILE:-$(uci -q get dzatunnel.main.profile)}
case "$profile" in
  user|editor|parental|proxy|modem) profile=contoh ;;
esac
case "$profile" in
  ''|*[!a-z0-9_-]*)
    echo "Profil belum dipilih atau id profil tidak valid: '$profile'" >&2
    rm -f "$OUT"; exit 1 ;;
esac
PFILE=$BASE/profiles/$profile.yaml
if [ ! -f "$PFILE" ]; then
  echo "File profil tidak ketemu: $PFILE (profil '$profile' sudah dihapus?)" >&2
  rm -f "$OUT"; exit 1
fi
mode=$(sed -n 's/^# dz-mode:[[:space:]]*\([a-z]*\).*/\1/p' "$PFILE" | head -1)
case "$mode" in direct|proxy|modem) ;; *) mode=proxy ;; esac

# --- Setting (Mixin + Proxy Config) dari UCI, default  ---
sget() { v=$(uci -q get "dzatunnel.setting.$1"); echo "${v:-$2}"; }
sbool() { [ "$(sget "$1" "$2")" = "1" ] && echo true || echo false; }
sq() { printf "'%s'" "$(printf %s "$1" | sed "s/'/''/g")"; }
yaml_list() { # $1=indent $2=key $3..=items
  ind=$1; key=$2; shift 2
  if [ $# -eq 0 ]; then printf '%s%s: []\n' "$ind" "$key" >> "$OUT"; return; fi
  printf '%s%s:\n' "$ind" "$key" >> "$OUT"
  for it in "$@"; do printf '%s  - %s\n' "$ind" "$(sq "$it")" >> "$OUT"; done
}
# Sub-blok dns profil (untuk overwrite nameserver mati).
profile_dns_sub() { # $1=key
  awk -v key="$1" '
    /^dns:/{indns=1;next}
    indns && /^[^[:space:]#]/{indns=0}
    indns && $0 ~ "^  " key ":" {on=1;print;next}
    on && /^  [a-z-]+:/{on=0}
    on && indns{print}
  ' "$PFILE"
}
profile_has_dns_sub() { profile_dns_sub "$1" | grep -q .; }
# Sub-blok profil yang tidak dikelola Setting dipertahankan seperti
# deep-merge Nikki (yq .*): tun/dns/sniffer profil tidak dibuang
# seluruhnya, hanya subkey yang dikelola Setting yang diganti.
profile_extra_sub() { # $1=section $2=managed keys regex
  awk -v sec="$1" -v managed="$2" '
    $0 ~ "^" sec ":" {insec=1;next}
    insec && /^[^[:space:]#]/{insec=0}
    insec && /^  [a-z0-9-]+:/ {key=$0; sub(/^  /,"",key); sub(/:.*/,"",key); on=(key !~ managed)}
    on && insec{print}
  ' "$PFILE"
}

# 1) Sisa pengaturan profil yang tidak dikelola Setting.
overwrite_hosts=$(sget overwrite_hosts 0)
awk -v ow_hosts="$overwrite_hosts" '
  /^# --- Mixin File Content/{mix=1;next}
  /^# === SETTING DZATUNNEL SELESAI/{mix=0;next}
  mix{next}
  /^# (Nama:|dz-mode:|dz-final:|=== SETTING DZATUNNEL|=== RULE PARENTAL|GeoSite\.dat\/GeoIP\.dat)/{next}
  /^(mixed-port|port|socks-port|redir-port|tproxy-port|external-controller|external-ui|external-ui-name|external-ui-url|secret|authentication|skip-auth-prefixes|allow-lan|bind-address|mode|log-level|ipv6|unified-delay|tcp-concurrent|find-process-mode|interface-name|keep-alive-idle|keep-alive-interval|disable-keep-alive|profile|dns|tun|sniffer|geodata-mode|geo-auto-update|geo-update-interval|geox-url|routing-mark|proxies|proxy-providers|proxy-groups|rule-providers|rules):/{skip=1;next}
  /^hosts:/{skip=(ow_hosts=="1"); if(!skip)print; next}
  /^[^[:space:]#]/{skip=0}
  !skip{print}
' "$PFILE" >> "$OUT"

# 1b) Blok Setting hasil generator (Mixin + Proxy Config).
{
  echo "# === SETTING DZATUNNEL (Mixin + Proxy Config, dari menu Setting) ==="
  echo "mixed-port: 6890"
  http_port=$(sget http_port 6893); socks_port=$(sget socks_port 6894)
  redir_port=$(sget redir_port 6891); tproxy_port=$(sget tproxy_port 6892)
  [ "$http_port" != "0" ] && echo "port: $http_port"
  [ "$socks_port" != "0" ] && echo "socks-port: $socks_port"
  [ "$redir_port" != "0" ] && echo "redir-port: $redir_port"
  [ "$tproxy_port" != "0" ] && echo "tproxy-port: $tproxy_port"
  echo "allow-lan: $(sbool allow_lan 1)"
  bind_address=$(sget bind_address '')
  [ -n "$bind_address" ] && echo "bind-address: $(sq "$bind_address")"
  echo "mode: $(sq "$(sget mode rule)")"
  echo "log-level: $(sq "$(sget log_level warning)")"
  echo "ipv6: $(sbool ipv6 1)"
  echo "unified-delay: $(sbool unify_delay 1)"
  echo "tcp-concurrent: $(sbool tcp_concurrent 1)"
  echo "find-process-mode: $(sq "$(sget match_process off)")"
  outbound=$(sget outbound_interface '')
  # Unmodified: interface-name atas profil user dipertahankan
  # persis; hanya outbound_interface eksplisit yang menimpanya.
  [ -n "$outbound" ] || outbound=$(sed -n "s/^interface-name:[[:space:]]*['\"]\{0,1\}\([A-Za-z0-9_.-]*\).*/\1/p" "$PFILE" | head -1)
  [ -n "$outbound" ] && echo "interface-name: $(sq "$outbound")"
  echo "disable-keep-alive: $(sbool disable_tcp_keep_alive 1)"
  echo "keep-alive-idle: $(sget tcp_keep_alive_idle 600)"
  echo "keep-alive-interval: $(sget tcp_keep_alive_interval 15)"
  routing_mark=$(sget routing_mark '')
  [ -n "$routing_mark" ] && echo "routing-mark: $routing_mark"
  echo "external-controller: 0.0.0.0:7090"
  echo "external-ui: ./ui"
  echo "external-ui-name: $(sq "$(sget ui_name yacd)")"
  ui_url=$(sget ui_url YACD)
  case "$ui_url" in http://*|https://*) echo "external-ui-url: $(sq "$ui_url")";; esac
  api_secret=$(sget api_secret dzatunnel)
  [ -n "$api_secret" ] && echo "secret: $(sq "$api_secret")"
  if [ "$(sget overwrite_authentication 1)" = "1" ] && [ "$(sget auth_enable 1)" = "1" ]; then
    echo "authentication:"
    echo "  - $(sq "$(sget auth_username dzatunnel):$(sget auth_password dzatunnel)")"
  fi
  # shellcheck disable=SC2046
  set -- $(sget skip_auth_prefixes '')
  [ $# -gt 0 ] && yaml_list "" "skip-auth-prefixes" "$@"
  echo "profile:"
  echo "  store-selected: $(sbool save_proxy_selection 1)"
  echo "  store-fake-ip: $(sbool fake_ip_cache 1)"
  # Geo hanya bila database benar-benar ada di run/; tanpa
  # GeoSite.dat/GeoIP.dat geodata-mode membuat error GEO dan
  # percobaan unduh yang bisa mengganggu start (log 1.1.0).
  if [ -f "$RUN/GeoSite.dat" ] && [ -f "$RUN/GeoIP.dat" ]; then
    echo "geodata-mode: $(sbool geodata_mode 0)"
    echo "geo-auto-update: $(sbool geo_auto_update 0)"
  else
    echo "# GeoSite.dat/GeoIP.dat belum ada: geodata dimatikan"
    echo "geodata-mode: false"
    echo "geo-auto-update: false"
  fi
  echo "geo-update-interval: $(sget geo_update_interval 24)"
  echo "geox-url:"
  echo "  geoip: $(sq "$(sget geox_geoip https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.dat)")"
  echo "  geosite: $(sq "$(sget geox_geosite https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat)")"
  echo "  mmdb: $(sq "$(sget geox_mmdb https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.metadb)")"
  echo "  asn: $(sq "$(sget geox_asn https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/GeoLite2-ASN.mmdb)")"
  # DNS
  echo "dns:"
  echo "  enable: $(sbool dns_enable 1)"
  echo "  cache-algorithm: $(sq "$(sget dns_cache_algorithm arc)")"
  # WAJIB dikutip: listen: [::]:6453 tanpa kutip dibaca YAML
  # sebagai flow sequence rusak ("yaml: line 44: did not find
  # expected node content", hardware 1.7.0). Kutip bawaan dari
  # nilai tersimpan dibuang dulu supaya tidak dobel.
  dns_listen=$(sget dns_listen '[::]:6453')
  dns_listen=$(printf %s "$dns_listen" | sed -e "s/^'//" -e "s/'$//" -e 's/^"//' -e 's/"$//')
  echo "  listen: $(sq "$dns_listen")"
  echo "  ipv6: $(sbool dns_ipv6 1)"
  dns_mode=$(sget dns_mode fake-ip)
  [ "$dns_mode" != "normal" ] && echo "  enhanced-mode: $(sq "$dns_mode")"
  if [ "$dns_mode" = "fake-ip" ]; then
    echo "  fake-ip-range: $(sq "$(sget fake_ip_range 198.18.0.1/16)")"
    fake_ttl=$(sget fake_ip_ttl '')
    [ -n "$fake_ttl" ] && echo "  fake-ip-ttl: $fake_ttl"
    # shellcheck disable=SC2046
    set -- $(sget fake_ip_filter '+.lan +.local +.localhost +.home.arpa +.in-addr.arpa +.ip6.arpa +.msftconnecttest.com +.msftncsi.com +.pool.ntp.org time.*.com time.*.gov time.*.apple.com time.windows.com *.stun.playstation.net xbox.*.microsoft.com *.srv.nintendo.net *.n.n.srv.nintendo.net *.xboxlive.com stun.*.* stun.*.*.* +.arkoselabs.com +.funcaptcha.com +.push.apple.com captive.apple.com connectivitycheck.gstatic.com connectivitycheck.android.com connectivitycheck.platform.hicloud.com +.ts.net')
    yaml_list "  " "fake-ip-filter" "$@"
    echo "  fake-ip-filter-mode: $(sq "$(sget fake_ip_filter_mode blacklist)")"
  fi
  echo "  respect-rules: $(sbool respect_rules 1)"
  echo "  prefer-h3: $(sbool doh_http3 1)"
  echo "  use-system-hosts: $(sbool use_system_hosts 1)"
  echo "  use-hosts: $(sbool use_hosts 1)"
  echo "  direct-nameserver-follow-policy: $(sbool direct_nameserver_follow_policy 0)"
} >> "$OUT"
profile_extra_sub dns '^(enable|cache-algorithm|listen|ipv6|enhanced-mode|fake-ip-range|fake-ip-range6|fake-ip-ttl|fake-ip-filter|fake-ip-filter-mode|respect-rules|prefer-h3|use-system-hosts|use-hosts|direct-nameserver-follow-policy|default-nameserver|nameserver|proxy-server-nameserver|direct-nameserver|nameserver-policy)$' >> "$OUT"
# Nameserver: dari profil bila overwrite mati dan profil punya,
# selain itu dari Setting.
emit_ns() { # $1=yaml key $2=uci key $3=overwrite_key $4=default list
  ykey=$1; ukey=$2; owkey=$3; deflist=$4
  if [ "$(sget "$owkey" 0)" != "1" ] && profile_has_dns_sub "$ykey"; then
    profile_dns_sub "$ykey" >> "$OUT"
  else
    # shellcheck disable=SC2046
    set -- $(sget "$ukey" "$deflist")
    yaml_list "  " "$ykey" "$@"
  fi
}
emit_ns default-nameserver default_nameserver overwrite_nameserver "1.1.1.1 8.8.8.8"
emit_ns nameserver nameserver overwrite_nameserver "https://1.1.1.1/dns-query https://8.8.8.8/dns-query"
emit_ns proxy-server-nameserver proxy_server_nameserver overwrite_proxy_server_nameserver_policy "https://1.1.1.1/dns-query https://8.8.8.8/dns-query"
emit_ns direct-nameserver direct_nameserver overwrite_nameserver "https://1.1.1.1/dns-query https://8.8.8.8/dns-query"
if [ "$(sget overwrite_nameserver_policy 0)" != "1" ] && profile_has_dns_sub nameserver-policy; then
  profile_dns_sub nameserver-policy >> "$OUT"
fi
{
  # TUN: Proxy Config menentukan mode; Mixin TUN menentukan detail.
  tcp_mode=$(sget tcp_mode tun); udp_mode=$(sget udp_mode tun)
  tun_on=0
  if [ "$(sget proxy_enable 1)" = "1" ] && [ "$(sget tun_enable 1)" = "1" ] \
     && { [ "$tcp_mode" = "tun" ] || [ "$udp_mode" = "tun" ]; }; then tun_on=1; fi
  echo "tun:"
  [ "$tun_on" = "1" ] && echo "  enable: true" || echo "  enable: false"
  echo "  device: $(sq "$(sget tun_device dzatunnel)")"
  echo "  stack: $(sq "$(sget tun_stack system)")"
  echo "  inet4-address: [198.18.0.1/30]"
  tun_mtu=$(sget tun_mtu 1500); echo "  mtu: $tun_mtu"
  echo "  gso: $(sbool tun_gso 0)"
  gso_max=$(sget tun_gso_max_size ''); [ -n "$gso_max" ] && echo "  gso-max-size: $gso_max"
  # IPv6 wajib masuk TUN juga: tanpa inet6-address trafik dan
  # DNS IPv6 client lolos di luar tunnel ke resolver operator
  # (dnscheck masih mengenali operator). dns-hijack any:53
  # menangkap 53 tcp/udp IPv4+IPv6 ke DNS mihomo 6453.
  if [ "$(sget ipv6 1)" = "1" ]; then
    echo "  inet6-address: [fdfe:dcba:9876::1/126]"
  fi
  # : TUN tanpa auto-route/strict-route. Trafik
  # client dimasukkan firewall.sh (nft mark + policy routing
  # tabel 6890, TCP redirect 6891). Auto-route mihomo
  # menangkap trafik router sendiri dan membuat health
  # tun_client=0 lalu mematikan tunnel yang jalan (1.6.0).
  echo "  auto-route: false"
  echo "  auto-detect-interface: false"
  echo "  strict-route: false"
  # LAN, alamat privat, dan subnet upstream (tethering usb0,
  # modem wwan0 CGNAT 100.64/10, WiFi wlan0) tidak boleh masuk
  # TUN: tanpa pengecualian ini trafik DIRECT bisa berputar
  # balik ke TUN dan internet client mati (log 1.1.0).
  # Interface upstream yang dipakai dialer/Direct-Modem WAJIB
  # dikecualikan dari TUN supaya trafik keluar modem tidak
  # berputar balik masuk TUN (loop). Pilihan modem selalu masuk
  # daftar, termasuk eth0 yang dulu tidak ada.
} >> "$OUT"
profile_extra_sub tun '^(enable|device|stack|mtu|gso|gso-max-size|inet4-address|inet6-address|auto-route|auto-detect-interface|strict-route|dns-hijack)$' >> "$OUT"
# DNS hijack TUN seperti Nikki: overwrite dari Setting (default
# tcp/udp any:53), selain itu dns-hijack profil dipertahankan.
# Dulu selalu [] sehingga trafik yang masuk TUN tidak di-hijack.
if [ "$(sget overwrite_dns_hijack 1)" = "1" ]; then
  # shellcheck disable=SC2046
  set -- $(sget dns_hijack 'tcp://any:53 udp://any:53')
  yaml_list "  " "dns-hijack" "$@"
elif profile_extra_sub tun '^x$' | grep -q '^  dns-hijack:'; then
  awk '/^tun:/{t=1;next} t&&/^[^[:space:]#]/{t=0} t&&/^  dns-hijack:/{on=1;print;next} on&&/^  [a-z-]+:/{on=0} on&&t{print}' "$PFILE" >> "$OUT"
else
  yaml_list "  " "dns-hijack"
fi
{
  # Sniffer
  echo "sniffer:"
  echo "  enable: $(sbool sniffer_enable 1)"
  echo "  force-dns-mapping: $(sbool sniff_redir_host 1)"
  echo "  parse-pure-ip: $(sbool sniff_pure_ip 1)"
  echo "  override-destination: $(sbool sniffer_override_destination 1)"
  echo "  sniff:"
} >> "$OUT"
emit_sniff() { # $1=proto $2=key $3=default ports
  proto=$1; skey=$2; defports=$3
  # shellcheck disable=SC2046
  set -- $(sget "$skey" "$defports")
  [ $# -eq 0 ] && return
  printf '    %s:\n      ports:\n' "$proto" >> "$OUT"
  for port in "$@"; do printf '        - %s\n' "$port" >> "$OUT"; done
}
if [ "$(sget overwrite_sniff_by_protocol 1)" = "1" ]; then
  emit_sniff HTTP sniff_http_ports "80 8080"
  emit_sniff TLS sniff_tls_ports "443 8443"
  emit_sniff QUIC sniff_quic_ports "443 8443"
fi
profile_extra_sub sniffer '^(enable|force-dns-mapping|parse-pure-ip|override-destination|sniff)$' >> "$OUT"
# Mixin File Content pengguna (sudah divalidasi backend).
if [ -s "$BASE/mixin-content.yaml" ]; then
  echo "# --- Mixin File Content pengguna ---" >> "$OUT"
  cat "$BASE/mixin-content.yaml" >> "$OUT"
fi
echo "# === SETTING DZATUNNEL SELESAI ===" >> "$OUT"

# 2) Proxy + grup. Akun VPN dari proxy.yaml; proxy-providers dan
#    proxy-groups dari file profil bila profil punya sendiri (profil
#    bawaan unggahan), selain itu dari proxy.yaml. Grup Parental-Umum
#    ditambahkan menunjuk GLOBAL profil bila belum ada.
extract_section() {
  # $1=file $2=section
  awk -v sec="$2" '
    $0 ~ "^" sec ":" {on=1;print;next}
    on && (/^[^[:space:]#]/ || /^# ===/) {on=0}
    on{print}
  ' "$1"
}
has_section() { grep -q "^$2:" "$1"; }
if [ "$mode" = "direct" ]; then
  echo "proxies: []" >> "$OUT"
  if has_section "$PFILE" proxy-groups; then
    extract_section "$PFILE" proxy-groups >> "$OUT"
  else
    cat >> "$OUT" <<'PEOF'
proxy-groups:
  - name: Parental-Umum
    type: select
    proxies: [DIRECT]
PEOF
  fi
else
  PROXY=$BASE/proxy.yaml
  if [ ! -f "$PROXY" ]; then
    echo "File proxy tidak ketemu: $PROXY" >&2
    rm -f "$OUT"; exit 1
  fi
  placeholders=$(grep -nE '^[[:space:]]*[^#].*(contoh\.invalid|server-kamu\.example\.com|Contoh-[A-Za-z]+-GANTI|password:[[:space:]]*"?GANTI"?[[:space:]]*$)' "$PROXY" || true)
  if [ -n "$placeholders" ]; then
    echo "Proxy masih contoh dan belum bisa di-apply. Ganti dulu di tab Proxy, baris contoh:" >&2
    echo "$placeholders" >&2
    rm -f "$OUT"; exit 1
  fi
  has_section "$PROXY" proxies || { echo "proxy.yaml: bagian proxies: tidak ada" >&2; rm -f "$OUT"; exit 1; }
  extract_section "$PROXY" proxies >> "$OUT"
  # Proxies profil asli ikut dipakai (seperti Nikki), bukan dibuang:
  # grup profil bisa menunjuk proxy yang hanya ada di profil.
  # Nama yang sudah ada di proxy.yaml tidak diduplikat.
  if has_section "$PFILE" proxies; then
    existing=$(grep -oE '^  - name: .*' "$OUT" | sed 's/^  - name: //' | tr -d "'\"" )
    extract_section "$PFILE" proxies | tail -n +2 | awk -v existing="$existing" '
      BEGIN{n=split(existing,a,"\n"); for(i=1;i<=n;i++) seen[a[i]]=1}
      /^  - name: /{name=$0; sub(/^  - name: /,"",name); gsub(/['"'"'"]/,"",name); skip=(name in seen)}
      !skip{print}
    ' >> "$OUT"
  fi
  # Proxy-providers profil + proxy.yaml digabung, profil menang
  # bila nama sama (seperti deep-merge Nikki).
  if has_section "$PFILE" proxy-providers || has_section "$PROXY" proxy-providers; then
    echo "proxy-providers:" >> "$OUT"
    pp_seen=""
    for ppf in "$PFILE" "$PROXY"; do
      has_section "$ppf" proxy-providers || continue
      extract_section "$ppf" proxy-providers | tail -n +2 | awk -v seen="$pp_seen" '
        BEGIN{n=split(seen,a," "); for(i=1;i<=n;i++) s[a[i]]=1}
        /^  [A-Za-z0-9_.-]+:/{key=$0; sub(/^  /,"",key); sub(/:.*/,"",key); skip=(key in s); if(!skip) print key > "/dev/stderr"}
        !skip{print}
      ' >> "$OUT" 2>/tmp/dz-pp-keys.$$
      pp_seen="$pp_seen $(cat /tmp/dz-pp-keys.$$ 2>/dev/null | tr '\n' ' ')"
      rm -f /tmp/dz-pp-keys.$$
    done
  fi
  if has_section "$PFILE" proxy-groups; then
    extract_section "$PFILE" proxy-groups >> "$OUT"
  elif has_section "$PROXY" proxy-groups; then
    extract_section "$PROXY" proxy-groups >> "$OUT"
  else
    echo "proxy-groups tidak ada di profil maupun proxy.yaml" >&2
    rm -f "$OUT"; exit 1
  fi
fi
if ! grep -q 'name: Parental-Umum' "$OUT"; then
  if grep -q 'name: GLOBAL' "$OUT"; then
    cat >> "$OUT" <<'GEOF'
  - name: Parental-Umum
    type: select
    proxies: [GLOBAL, DIRECT]
GEOF
  else
    cat >> "$OUT" <<'GEOF'
  - name: Parental-Umum
    type: select
    proxies: [DIRECT]
GEOF
  fi
fi

# 3) Rule parental hasil generator (Kontrol/Performa Game).
cat >> "$OUT" <<'EOF'
# === RULE PARENTAL HASIL GENERATOR MULAI (jangan diubah manual) ===
rule-providers:
EOF
for p in "$BASE"/providers/*.yaml; do
  n=$(basename "$p" .yaml)
  printf '  %s:\n    type: file\n    behavior: classical\n    path: ./providers/%s.yaml\n' "$n" "$n" >> "$OUT"
done
# Rule-providers profil asli dipertahankan (seperti Nikki): tanpa ini
# rule profil yang menunjuk provider-nya sendiri gagal/dibuang dan
# semua trafik jatuh ke MATCH Parental-Umum.
if has_section "$PFILE" rule-providers; then
  # Provider kategori hasil generator tidak diduplikat saat profil
  # final permanen disimpan ulang (idempoten, 1.44.0-r1).
  gen_providers=$(for p in "$BASE"/providers/*.yaml; do basename "$p" .yaml; done | tr '\n' ' ')
  extract_section "$PFILE" rule-providers | tail -n +2 | awk -v gen="$gen_providers" '
    BEGIN{n=split(gen,a," "); for(i=1;i<=n;i++) seen[a[i]]=1}
    /^  [A-Za-z0-9_.-]+:/{key=$0; sub(/^  /,"",key); sub(/:.*/,"",key); skip=(key in seen)}
    !skip{print}
  ' >> "$OUT"
fi
echo "rules:" >> "$OUT"
echo "  # dz-parental-mulai (rule Control/Game, diperbarui saat Save)" >> "$OUT"
parental_rules=$(sget parental_rules 1)
if [ "$parental_rules" = "1" ]; then
for d in $(uci -q get dzatunnel.main.whitelist); do
  echo "  - 'DOMAIN-SUFFIX,$d,DIRECT'" >> "$OUT"
done
for d in $(uci -q get dzatunnel.main.blocklist); do
  echo "  - 'DOMAIN-SUFFIX,$d,REJECT'" >> "$OUT"
done
anti=$(uci -q get dzatunnel.main.anti_iklan)
porn=$(uci -q get dzatunnel.main.web_porn)
perf_domains() {
  awk -F'|' -v g="$1" '$1==g{print $NF}' "$BASE/subs.txt"
}
idx=0
bebas_ips=""
while uci -q get dzatunnel.@device[$idx] >/dev/null; do
  ip=$(uci -q get dzatunnel.@device[$idx].ip)
  devmode=$(uci -q get dzatunnel.@device[$idx].mode)
  if [ "$devmode" = "filter" ] && [ -n "$ip" ]; then
    for k in $(uci -q get dzatunnel.@device[$idx].kategori_diblokir); do
      echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(RULE-SET,$k)),REJECT'" >> "$OUT"
    done
    for g in $(uci -q get dzatunnel.@device[$idx].performa_game); do
      for d in $(perf_domains "$g"); do
        case "$d" in
          *.*) echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(DOMAIN-SUFFIX,$d)),DIRECT'" >> "$OUT" ;;
          *) echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(DOMAIN-KEYWORD,$d)),DIRECT'" >> "$OUT" ;;
        esac
      done
    done
    # QUIC ditahan HANYA untuk kategori yang sedang diblokir
    # (1.44.0-r1): rule lama menolak semua QUIC perangkat
    # terfilter, jadi YouTube yang blokirnya dilepas tetap
    # offline karena QUIC-nya masih REJECT. Sekarang QUIC
    # kategori terblokir jatuh ke TCP dan kena rule parental,
    # kategori yang dilepas QUIC-nya kembali normal.
    for k in $(uci -q get dzatunnel.@device[$idx].kategori_diblokir); do
      echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(NETWORK,UDP),(DST-PORT,443),(RULE-SET,$k)),REJECT'" >> "$OUT"
      echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(NETWORK,UDP),(DST-PORT,8443),(RULE-SET,$k)),REJECT'" >> "$OUT"
    done
    [ "$anti" = "1" ] && echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(NETWORK,UDP),(DST-PORT,443),(RULE-SET,antiiklan)),REJECT'" >> "$OUT"
    [ "$porn" = "1" ] && echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(NETWORK,UDP),(DST-PORT,443),(RULE-SET,adult)),REJECT'" >> "$OUT"
    [ "$anti" = "1" ] && echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(RULE-SET,antiiklan)),REJECT'" >> "$OUT"
    [ "$porn" = "1" ] && echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(RULE-SET,adult)),REJECT'" >> "$OUT"
  elif [ -n "$ip" ]; then
    bebas_ips="$bebas_ips $ip"
  fi
  idx=$((idx+1))
done
# Anti Iklan umum (1.8.0): saklar anti_iklan berlaku untuk semua
# client, bukan hanya perangkat terfilter. Perangkat bebas
# dikecualikan (tetap lewat Parental-Umum), whitelist dan performa
# game di atas tetap menang, urutan curfew/kategori tidak berubah.
if [ "$anti" = "1" ]; then
  for ip in $bebas_ips; do
    echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(RULE-SET,antiiklan)),Parental-Umum'" >> "$OUT"
  done
  echo "  - 'RULE-SET,antiiklan,REJECT'" >> "$OUT"
fi
# Adult Block global (1.44.0-r1, diagnosis hardware Farid):
# web_porn=1 berlaku untuk semua client, bukan hanya perangkat
# terfilter. Perangkat bebas dikecualikan lewat Parental-Umum,
# sama seperti Anti Iklan global. Whitelist di atas tetap menang.
if [ "$porn" = "1" ]; then
  for ip in $bebas_ips; do
    echo "  - 'AND,((SRC-IP-CIDR,$ip/32),(RULE-SET,adult)),Parental-Umum'" >> "$OUT"
  done
  echo "  - 'RULE-SET,adult,REJECT'" >> "$OUT"
fi
fi
for b in $(sget bypass ''); do
  case "$b" in
    */*) echo "  - 'IP-CIDR,$b,DIRECT,no-resolve'" >> "$OUT" ;;
    *) echo "  - 'DOMAIN-SUFFIX,$b,DIRECT'" >> "$OUT" ;;
  esac
done
echo "  # dz-parental-selesai" >> "$OUT"
# Rule profil asli dipertahankan sesudah rule parental, sebelum MATCH
# (seperti Nikki). Dulu rule profil dibuang generator sehingga semua
# trafik, termasuk speedtest, jatuh ke MATCH Parental-Umum -> GLOBAL
# Gabungan round-robin dan sering kena proxy jauh (5-9 Mbps), padahal
# di Nikki rule profil mengarahkan trafik ke grup jalurnya (46 Mbps).
# MATCH profil sendiri dibuang, MATCH terakhir tetap Parental-Umum.
if has_section "$PFILE" rules; then
  extract_section "$PFILE" rules | tail -n +2 | awk '
    /# dz-parental-mulai/{skip=1;next}
    /# dz-parental-selesai/{skip=0;next}
    !skip{print}
  ' | grep -vE "^[[:space:]]*-[[:space:]]*['\"]?MATCH," >> "$OUT" || true
fi
echo "  - $(sq "MATCH,$(sget final_match Parental-Umum)")" >> "$OUT"
echo "# === RULE PARENTAL HASIL GENERATOR SELESAI ===" >> "$OUT"
# Unmodified (default): interface-name profil/akun tidak diubah
# sama sekali. Pilihan eksplisit: Direct-Modem/dialer/akun
# mengikuti interface terpilih; Direct-WiFi (wlan0) tidak diubah.
# REJECT di Proxies dihapus (1.44.0-r1): blokir lewat Control.
awk '
  /^  - name: .*Anti Iklan[[:space:]]*$/ {skip=1; next}
  /^  - name: .*18\+[[:space:]]*$/ {skip=1; next}
  /^  - name:/ {skip=0}
  /^[^[:space:]]/ {skip=0}
  !skip {print}
' "$OUT" > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
sed -i -E '/^[[:space:]]*-[[:space:]]*REJECT[[:space:]]*$/d; s/, REJECT\]/]/g; s/\[REJECT, /[/g' "$OUT"
[ "$MODEM_IFACE" = "unmodified" ] || sed -i -E "s/^([[:space:]]*interface-name:[[:space:]]*)['\"]?(usb0|wwan0)['\"]?[[:space:]]*$/\1$MODEM_IFACE/" "$OUT"
mv "$OUT" "$RUN/config.yaml"
echo "Profil '$profile' (mode $mode) ditulis ke $RUN/config.yaml (outbound interface=$MODEM_IFACE)"
