#!/bin/sh
# 1.44.0-r1: hanya mihomo milik DzaTunnel (cmdline path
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
# Update rule provider sehari sekali + manual (1.44.0-r1).
# Tanpa regenerate config: file provider yaml diperbarui di tempat,
# mihomo memuat ulang provider. List lama tidak dirusak: hasil =
# gabungan list lama + list sumber, tanpa duplikat, urutan lama
# dipertahankan, baris baru ditambahkan terurut. Gagal unduh =
# file lama utuh.
BASE=${DZ_BASE:-/etc/dzatunnel}
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
SRC=${DZ_RULES_SRC:-https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite}
WGET=${DZ_WGET:-wget}
log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null; }
# provider:sumber(s) geosite MetaCubeX
MAP="antiiklan:category-ads-all adult:category-porn youtube:youtube tiktok:tiktok games:category-games streaming:category-entertainment whatsapp:whatsapp sosmed:facebook,instagram,telegram,discord"
mkdir -p "$BASE/providers" 2>/dev/null
updated=0; failed=0
for pair in $MAP; do
  name=${pair%%:*}; srcs=${pair#*:}
  file="$BASE/providers/$name.yaml"
  tmp=$(mktemp) || continue
  got=0
  oldifs=$IFS; IFS=,
  for src in $srcs; do
    if "$WGET" -q -T 30 -O "$tmp.src" "$SRC/$src.yaml" 2>/dev/null && grep -q 'payload:' "$tmp.src"; then
      # payload classical: - DOMAIN-SUFFIX,... / - '+.domain'
      sed -n 's/^[[:space:]]*-[[:space:]]*//p' "$tmp.src" | tr -d "'\"" >> "$tmp.raw"
      got=1
    fi
  done
  IFS=$oldifs
  if [ "$got" != 1 ] || [ ! -s "$tmp.raw" ]; then
    failed=$((failed+1)); rm -f "$tmp" "$tmp.src" "$tmp.raw"; continue
  fi
  # Normalisasi sumber geosite (+.domain / domain) ke classical.
  awk '{
    gsub(/\r/,""); line=$0
    if (line ~ /^(DOMAIN|DOMAIN-SUFFIX|DOMAIN-KEYWORD|IP-CIDR|IP-CIDR6|GEOSITE|PROCESS-NAME),/) print line
    else if (line ~ /^\+\./) print "DOMAIN-SUFFIX," substr(line,3)
    else if (line ~ /^[A-Za-z0-9][A-Za-z0-9.-]*\.[A-Za-z]{2,}$/) print "DOMAIN-SUFFIX," line
  }' "$tmp.raw" | sort -u > "$tmp.new"
  # Gabung: baris lama persis (komentar + payload) dipertahankan,
  # hanya payload sumber yang belum ada ditambahkan. Tanpa duplikat.
  if [ -f "$file" ]; then
    grep -E '^[[:space:]]*-[[:space:]]' "$file" | sed 's/^[[:space:]]*-[[:space:]]*//' | tr -d "'\"" | sort -u > "$tmp.old"
    # Buang dari tambahan yang sudah ada di lama.
    grep -vxF -f "$tmp.old" "$tmp.new" > "$tmp.add" || true
    cp "$file" "$tmp.out"
    # Sisipkan tambahan sebelum akhir file (payload di akhir).
    while IFS= read -r line; do
      [ -n "$line" ] && printf '  - %s\n' "$line" >> "$tmp.out"
    done < "$tmp.add"
  else
    { echo "payload:"; sed 's/^/  - /' "$tmp.new"; } > "$tmp.out"
  fi
  if [ -s "$tmp.out" ]; then
    mv "$tmp.out" "$file"; updated=$((updated+1))
  else
    failed=$((failed+1))
  fi
  rm -f "$tmp" "$tmp.src" "$tmp.raw" "$tmp.new" "$tmp.old" "$tmp.add" "$tmp.out"
done
log "Rules updated: $updated providers, $failed failed"
# Muat ulang provider di mihomo yang berjalan, tanpa restart.
if dz_mihomo_running && command -v curl >/dev/null 2>&1; then
  secret=$(uci -q get dzatunnel.setting.api_secret 2>/dev/null)
  for pair in $MAP; do
    name=${pair%%:*}
    if [ -n "$secret" ]; then
      curl -fsS -m 3 -X PUT -H "Authorization: Bearer $secret" "http://127.0.0.1:7090/providers/rules/$name" >/dev/null 2>&1
    else
      curl -fsS -m 3 -X PUT "http://127.0.0.1:7090/providers/rules/$name" >/dev/null 2>&1
    fi
  done
fi
echo "updated=$updated failed=$failed"
[ "$failed" = 0 ]
