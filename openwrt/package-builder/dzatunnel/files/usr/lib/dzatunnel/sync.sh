#!/bin/sh
# Sinkronisasi provider + secret controller (1.59.0-r1).
# Akar bug Tety-Wrt 2027-01-01: profil final dipakai langsung
# tanpa generate, jadi salinan di run/providers tidak pernah
# diperbarui. Akun hasil rename/huruf besar (Akun-1.yaml) tidak
# masuk run, akun yang dihapus sumbernya tetap hidup di run
# sebagai contoh lama, dan YACD menampilkan contoh itu.
# Mirror ini case-sensitive apa adanya: sumber menang, file run
# yang sumbernya sudah terhapus ikut dihapus. File sumber user
# tidak pernah ditimpa/dihapus di sini.
BASE=${DZ_BASE:-/etc/dzatunnel}
RUN=${DZ_RUN:-$BASE/run}
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
sync_log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null
}
# Mirror satu folder provider: $1=relatif (providers|providers/proxy)
# $2=mode (rule|proxy). Rule membuang baris #noblock seperti
# generator; proxy disalin persis (interface-name user utuh,
# Outbound Unmodified tidak diubah di jalur sinkron ini).
mirror_dir() {
  _rel=$1; _mode=$2
  mkdir -p "$BASE/$_rel" "$RUN/$_rel" 2>/dev/null || return 1
  for _dst in "$RUN/$_rel"/*.yaml; do
    [ -f "$_dst" ] || continue
    _b=${_dst##*/}
    [ -f "$BASE/$_rel/$_b" ] || rm -f "$_dst"
  done
  for _src in "$BASE/$_rel"/*.yaml; do
    [ -f "$_src" ] || continue
    _b=${_src##*/}
    if [ "$_mode" = rule ]; then
      sed '/#noblock/d' "$_src" > "$RUN/$_rel/$_b.tmp" 2>/dev/null \
        && mv "$RUN/$_rel/$_b.tmp" "$RUN/$_rel/$_b" || return 1
    else
      cp "$_src" "$RUN/$_rel/$_b.tmp" 2>/dev/null \
        && mv "$RUN/$_rel/$_b.tmp" "$RUN/$_rel/$_b" || return 1
      chmod 600 "$RUN/$_rel/$_b" 2>/dev/null
    fi
  done
  return 0
}
# Provider yang dirujuk profil aktif harus ada di run sesudah
# mirror. Yang hilang dicatat jelas (nama file saja, tanpa isi)
# supaya tidak diam-diam memakai salinan contoh lama.
check_referenced() { # $1=file profil
  [ -f "$1" ] || return 0
  _missing=""
  sed -n "s/^[[:space:]]*path:[[:space:]]*//p" "$1" 2>/dev/null | while IFS= read -r _p; do
    _p=$(printf %s "$_p" | sed "s/^['\"]//; s/['\"][[:space:]]*$//; s/[[:space:]]*$//")
    case "$_p" in ./providers/*.yaml) _p=${_p#./} ;; providers/*.yaml) ;; *) continue ;; esac
    [ -f "$RUN/$_p" ] || echo "$_p"
  done > "$RUN/.missing-providers" 2>/dev/null
  if [ -s "$RUN/.missing-providers" ]; then
    _missing=$(tr '\n' ' ' < "$RUN/.missing-providers")
  fi
  rm -f "$RUN/.missing-providers"
  if [ -n "$_missing" ]; then
    sync_log "Provider file missing in run (source not found):$_missing"
    echo "Provider file missing:$_missing" >&2
    return 2
  fi
  return 0
}
sync_providers() { # $1=file profil aktif (boleh kosong)
  mirror_dir providers rule || return 1
  mirror_dir providers/proxy proxy || return 1
  check_referenced "$1"
}
# Secret controller: profil final adalah sumber kebenaran yang
# dijalankan mihomo. UCI setting.api_secret disinkronkan darinya
# supaya Reload/YACD/health tidak memakai secret kosong/beda
# (401 diam-diam di Tety-Wrt: UCI kosong, config berisi).
profile_secret() { # $1=file
  awk '/^secret:/{sub(/^secret:[[:space:]]*/,""); gsub(/^["'"'"']|["'"'"'][[:space:]]*$/,""); print; exit}' "$1" 2>/dev/null
}
sync_secret() { # $1=file profil aktif
  [ -f "$1" ] || return 0
  _s=$(profile_secret "$1")
  [ -n "$_s" ] || return 0
  if [ "$(uci -q get dzatunnel.setting.api_secret)" != "$_s" ]; then
    uci set dzatunnel.setting.api_secret="$_s" 2>/dev/null
    uci commit dzatunnel 2>/dev/null
    sync_log "Controller secret synced from active profile"
  fi
  return 0
}
case "$1" in
  providers) sync_providers "$2" ;;
  secret) sync_secret "$2" ;;
  all) sync_providers "$2"; _rc=$?; sync_secret "$2"; exit $_rc ;;
  *) echo "usage: sync.sh providers|secret|all [profile-file]" >&2; exit 1 ;;
esac
