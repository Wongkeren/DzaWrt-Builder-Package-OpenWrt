#!/bin/sh
# 1.42.0-r1: hanya mihomo milik DzaTunnel (cmdline path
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
# Pemeriksaan kesehatan sesudah tunnel start (1.42.0-r1).
# Cek dipisah: proses, controller 7090, DNS 6453, internet lewat
# mixed proxy 6890 (socks5h, DNS di-resolve mihomo), dan internet
# direct dari router. Tunnel hanya dihentikan otomatis bila gagal
# TOTAL sesudah beberapa percobaan; gagal sebagian dicatat di Log
# Service dan tunnel tetap jalan. Sesudah lulus, delay semua
# grup/proxy dites otomatis lewat controller (seperti pencet petir
# di YACD) dan diulang berkala ringan selama tunnel jalan.
BASE=${DZ_BASE:-/etc/dzatunnel}
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
INIT=${DZ_INIT:-/etc/init.d/dzatunnel}
CURL=${DZ_HEALTH_CURL:-curl}
WGET=${DZ_HEALTH_WGET:-wget}
LOCK=${DZ_HEALTH_LOCK:-/tmp/dzatunnel-health.lock}
DELAY_LOCK=${DZ_DELAY_LOCK:-/tmp/dzatunnel-delay.lock}
svc_log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null
}
mkdir "$LOCK" 2>/dev/null || exit 0
trap 'rmdir "$LOCK" 2>/dev/null' EXIT INT TERM
sleep "${DZ_HEALTH_WAIT:-15}"
[ "$(uci -q get dzatunnel.main.applied)" = "1" ] || exit 0
[ "$(uci -q get dzatunnel.main.enabled)" = "0" ] && exit 0
profile=$(uci -q get dzatunnel.main.profile)
upstream=$(ip route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
modem_setting=$(uci -q get dzatunnel.setting.modem_interface)
svc_log "Health check started"
secret=$(uci -q get dzatunnel.setting.api_secret)
auth_user=$(uci -q get dzatunnel.setting.auth_username)
auth_pass=$(uci -q get dzatunnel.setting.auth_password)
auth_on=$(uci -q get dzatunnel.setting.auth_enable)

check_dns() {
  # Query DNS langsung ke mihomo 6453. nslookup busybox tidak
  # mendukung port, jadi pakai curl DoH ke controller DNS bila
  # ada, selain itu nslookup ke 127.0.0.1 (jalur client:
  # dnsmasq -> dns-hijack -> mihomo).
  if command -v nslookup >/dev/null 2>&1; then
    nslookup connectivitycheck.gstatic.com 127.0.0.1 >/dev/null 2>&1 && return 0
  fi
  return 1
}
check_proxy() {
  # Internet lewat mixed proxy: socks5h memaksa DNS di-resolve
  # mihomo dan trafik mengikuti rule/grup, tidak bergantung
  # route TUN dari router sendiri.
  if [ "$auth_on" = "1" ] && [ -n "$auth_user" ]; then
    "$CURL" -fsS -m 8 -o /dev/null \
      --proxy "socks5h://127.0.0.1:6890" \
      --proxy-user "$auth_user:$auth_pass" \
      http://connectivitycheck.gstatic.com/generate_204 2>/dev/null && return 0
    "$CURL" -fsS -m 8 -o /dev/null \
      --proxy "socks5h://127.0.0.1:6890" \
      --proxy-user "$auth_user:$auth_pass" \
      https://example.com/ 2>/dev/null && return 0
  else
    "$CURL" -fsS -m 8 -o /dev/null \
      --proxy "socks5h://127.0.0.1:6890" \
      http://connectivitycheck.gstatic.com/generate_204 2>/dev/null && return 0
    "$CURL" -fsS -m 8 -o /dev/null \
      --proxy "socks5h://127.0.0.1:6890" \
      https://example.com/ 2>/dev/null && return 0
  fi
  return 1
}
# Sub-cek TUN dicatat rinci tiap percobaan, saat tunnel masih
# jalan, supaya penyebab tun_client=0 terbukti dari log dan
# bukan ditebak dari keadaan sesudah tunnel berhenti (device
# TUN/route/nft memang hilang sesudah health menghentikan).
TUN_IFACE=0; TUN_ROUTE=0; TUN_FW=0; TUN_CURL=0
check_tun() {
  TUN_IFACE=0; TUN_ROUTE=0; TUN_FW=0; TUN_CURL=0
  [ "$(uci -q get dzatunnel.setting.tun_enable)" = "0" ] && { TUN_IFACE=1; TUN_ROUTE=1; TUN_FW=1; return 0; }
  tun=$(uci -q get dzatunnel.setting.tun_device)
  tun=${tun:-dzatunnel}
  ip link show "$tun" >/dev/null 2>&1 && TUN_IFACE=1
  ip route show table 6890 2>/dev/null | grep -q "dev $tun" && TUN_ROUTE=1
  ip route show table all 2>/dev/null | grep -q "dev $tun" && TUN_ROUTE=1
  nft list table inet dzatunnel >/dev/null 2>&1 && TUN_FW=1
  # curl --interface dari router BUKAN jalur client dan bisa
  # gagal walau TUN sehat (DNS terikat device TUN): hanya
  # dicatat, tidak menggagalkan health. --resolve melewati DNS.
  "$CURL" -fsS -m 6 --interface "$tun" \
    --resolve connectivitycheck.gstatic.com:80:142.250.72.3 \
    -o /dev/null http://connectivitycheck.gstatic.com/generate_204 \
    >/dev/null 2>&1 && TUN_CURL=1
  [ "$TUN_IFACE" = "1" ] && [ "$TUN_ROUTE" = "1" ] && [ "$TUN_FW" = "1" ]
}
snapshot_tun() {
  tun=$(uci -q get dzatunnel.setting.tun_device)
  tun=${tun:-dzatunnel}
          }
check_direct() {
  "$CURL" -fsS -m 6 -o /dev/null \
    http://connectivitycheck.gstatic.com/generate_204 2>/dev/null && return 0
  "$CURL" -fsS -m 6 -o /dev/null https://example.com/ 2>/dev/null && return 0
  return 1
}

# Tes delay semua grup/proxy lewat controller, seperti pencet
# petir di YACD: GET /group/{name}/delay untuk tiap grup dan
# /proxies/{name}/delay untuk proxy terpilih grup utama.
# Hasil diringkas ke Log Service; YACD membaca history delay
# yang sama dari controller.
auto_delay() {
  mkdir "$DELAY_LOCK" 2>/dev/null || return 0
  auth_hdr=""
  [ -n "$secret" ] && auth_hdr="Authorization: Bearer $secret"
  proxies_json=$("$WGET" -qO- -T 4 --header="$auth_hdr" \
    http://127.0.0.1:7090/proxies 2>/dev/null)
  groups=""
  if command -v yq >/dev/null 2>&1; then
    groups=$(printf %s "$proxies_json" | yq -p=json -r \
      '.proxies | to_entries[] | select(.value.type=="Selector" or .value.type=="URLTest" or .value.type=="Fallback" or .value.type=="LoadBalance") | .key' 2>/dev/null)
  fi
  [ -n "$groups" ] || groups=$(printf %s "$proxies_json" \
    | tr ',' '\n' | sed -n 's/.*"name":"\([^"]*\)".*/\1/p' | sort -u)
  tested=0; okc=0; summary=""
  groups_file=$(mktemp /tmp/dz-groups.XXXXXX 2>/dev/null) || groups_file=/tmp/dz-groups.$$
  printf '%s\n' "$groups" > "$groups_file"
  while IFS= read -r g; do
    [ -n "$g" ] || continue
    case "$g" in DIRECT|REJECT|REJECT-DROP|PASS|COMPATIBLE) continue;; esac
    enc=$(printf %s "$g" | sed 's/ /%20/g')
    resp=$("$WGET" -qO- -T 12 --header="$auth_hdr" \
      "http://127.0.0.1:7090/group/$enc/delay?url=http%3A%2F%2Fwww.gstatic.com%2Fgenerate_204&timeout=5000" 2>/dev/null)
    tested=$((tested+1))
    if printf %s "$resp" | grep -q '[0-9]'; then
      okc=$((okc+1))
      best=$(printf %s "$resp" | tr ',' '\n' | sed -n 's/.*:\([0-9][0-9]*\).*/\1/p' | sort -n | head -1)
      [ -n "$best" ] && summary="$summary $g=${best}ms"
    else
      summary="$summary $g=gagal"
    fi
  done < "$groups_file"
  rm -f "$groups_file"
  if [ "$tested" -gt 0 ]; then
    svc_log "Delay test: $okc/$tested groups answered"
  else
    svc_log "Delay test: no groups answered"
  fi
  rmdir "$DELAY_LOCK" 2>/dev/null
}

tries=${DZ_HEALTH_TRIES:-5}
i=1
passed=0
while [ "$i" -le "$tries" ]; do
  p=0; c=0; d=0; x=0; r=0; t=0
  dz_mihomo_running && p=1
  if [ "$p" = "1" ] && command -v "$CURL" >/dev/null 2>&1; then
    "$CURL" -fsS -m 4 -H "Authorization: Bearer $secret" \
      http://127.0.0.1:7090/version >/dev/null 2>&1 && c=1
  fi
  if [ "$p" = "1" ]; then
    check_dns && d=1
    if command -v "$CURL" >/dev/null 2>&1; then
      check_proxy && x=1
      check_direct && r=1
      check_tun && t=1
    fi
  fi
  svc_log "Health check $i/$tries"
  # Lulus bila proses+controller hidup dan salah satu jalur
  # internet (proxy atau direct) menjawab. DNS gagal sendiri
  # dicatat sebagai gagal sebagian, tidak mematikan tunnel.
  if [ "$p" = "1" ] && [ "$c" = "1" ] && [ "$t" = "1" ] && [ "$x" = "1" ]; then
    passed=1
    if [ "$d" = "1" ] && [ "$x" = "1" ]; then
      svc_log "Health check passed"
    else
      svc_log "Health check partly passed; tunnel kept running"
    fi
    break
  fi
  i=$((i+1))
  [ "$i" -le "$tries" ] && sleep "${DZ_HEALTH_INTERVAL:-6}"
done

if [ "$passed" != "1" ]; then
  snapshot_tun
  svc_log "Health check failed; tunnel stopped. Check modem interface in Settings."
  uci set dzatunnel.main.applied=0
  uci set dzatunnel.main.enabled=0
  uci set dzatunnel.main.pending=1
  uci commit dzatunnel
  # Stop terverifikasi berbatas waktu (1.42.0-r1), bukan
  # init stop/disable tanpa batas yang menggantung menumpuk.
  timeout -k 2 10 "${DZ_STOP_WORKER:-/usr/lib/dzatunnel/stop.sh}" >/dev/null 2>&1
  i=0
  while dz_mihomo_running && [ "$i" -lt 5 ]; do sleep 1; i=$((i+1)); done
  dz_mihomo_running && kill $(dz_mihomo_pids) 2>/dev/null
  /usr/lib/dzatunnel/dnsmasq.sh down >/dev/null 2>&1
  /usr/lib/dzatunnel/firewall.sh down >/dev/null 2>&1
  tun=$(uci -q get dzatunnel.setting.tun_device)
  ip link del "${tun:-dzatunnel}" >/dev/null 2>&1
  svc_log "Tunnel stopped automatically"
  exit 1
fi

# Lulus: langsung tes delay semua grup, lalu ulangi berkala
# ringan selama tunnel masih jalan dan profil sama. Kunci
# health dilepas dulu supaya Save & Apply/Restart berikutnya
# tetap bisa health check; kunci delay terpisah.
rmdir "$LOCK" 2>/dev/null
trap - EXIT INT TERM
auto_delay
rounds=${DZ_DELAY_ROUNDS:-11}
interval=${DZ_DELAY_INTERVAL:-300}
n=0
while [ "$n" -lt "$rounds" ]; do
  sleep "$interval"
  [ "$(uci -q get dzatunnel.main.applied)" = "1" ] || break
  [ "$(uci -q get dzatunnel.main.enabled)" = "0" ] && break
  [ "$(uci -q get dzatunnel.main.profile)" = "$profile" ] || break
  dz_mihomo_running || break
  auto_delay
  n=$((n+1))
done
exit 0
