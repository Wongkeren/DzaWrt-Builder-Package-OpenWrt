#!/bin/sh
# Watcher edit TinyFM (1.59.0-r1): akun/proxy/profil yang diubah
# langsung di file (TinyFM/terminal) terdeteksi dari mtime+ukuran
# file SUMBER saja, lalu diuji config dan di-reload otomatis.
# Folder run tidak dipantau dan snapshot diperbarui sesudah aksi
# sendiri, jadi tidak ada loop reload. Gagal uji = config lama
# tetap jalan, sebabnya dicatat di Log Service.
BASE=${DZ_BASE:-/etc/dzatunnel}
RUN=${DZ_RUN:-$BASE/run}
SVC_LOG=${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}
INIT=${DZ_INIT:-/etc/init.d/dzatunnel}
SYNC=${DZ_SYNC:-/usr/lib/dzatunnel/sync.sh}
GENERATE=${DZ_GENERATE:-/usr/lib/dzatunnel/generate.sh}
ACTION_LOCK=${DZ_ACTION_LOCK:-/tmp/dzatunnel-action.lock}
INTERVAL=${DZ_WATCH_INTERVAL:-5}
svc_log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$SVC_LOG" 2>/dev/null
}
snapshot() { # $1=akun|profil
  if [ "$1" = akun ]; then
    for _f in "$BASE"/providers/proxy/*.yaml; do
      [ -f "$_f" ] && stat -c '%Y %s %n' "$_f" 2>/dev/null
    done
  else
    for _f in "$BASE"/profiles/*.yaml "$BASE/proxy.yaml"; do
      [ -f "$_f" ] && stat -c '%Y %s %n' "$_f" 2>/dev/null
    done
  fi
}
find_binary() {
  b=$(uci -q get dzatunnel.main.binary)
  [ -n "$b" ] && [ -x "$b" ] && { echo "$b"; return; }
  for c in /usr/bin/mihomo /usr/libexec/mihomo /usr/bin/clash-meta; do
    [ -x "$c" ] && { echo "$c"; return; }
  done
  command -v mihomo 2>/dev/null
}
apply_change() { # $1=akun|profil
  profile=$(uci -q get dzatunnel.main.profile)
  [ -n "$profile" ] && [ -f "$BASE/profiles/$profile.yaml" ] || return 1
  bin=$(find_binary); [ -n "$bin" ] || { svc_log "Watcher: mihomo binary not found"; return 1; }
  bak="$RUN/config.yaml.bak-watch"
  [ -f "$RUN/config.yaml" ] && cp "$RUN/config.yaml" "$bak" 2>/dev/null
  if [ "$1" = profil ]; then
    # Profil/proxy berubah: generate ulang final seperti Save
    # di LuCI, supaya grup/akun terbaru ikut. Gagal = pulihkan.
    if ! gen_out=$(DZ_PROFILE="$profile" "$GENERATE" 2>&1); then
      [ -f "$bak" ] && mv "$bak" "$RUN/config.yaml"
      svc_log "Watcher: generate failed, running config kept: $gen_out"
      return 1
    fi
  else
    cp "$BASE/profiles/$profile.yaml" "$RUN/config.yaml" 2>/dev/null || return 1
  fi
  DZ_BASE="$BASE" DZ_RUN="$RUN" sh "$SYNC" all "$BASE/profiles/$profile.yaml" >/dev/null 2>&1
  if ! test_out=$(SAFE_PATHS="$BASE" "$bin" -t -d "$RUN" 2>&1); then
    [ -f "$bak" ] && mv "$bak" "$RUN/config.yaml"
    svc_log "Watcher: config test failed, running config kept: $(printf '%s' "$test_out" | tail -n 1)"
    return 1
  fi
  rm -f "$bak"
  if [ "$1" = profil ]; then
    # Tulis final permanen ke file profil (marker dz-final),
    # sama seperti Save LuCI; snapshot sesudah ini diperbarui
    # pemanggil supaya tulisan sendiri tidak memicu loop.
    pf="$BASE/profiles/$profile.yaml"
    pname=$(sed -n 's/^# Nama:[[:space:]]*//p' "$pf" 2>/dev/null | head -1); pname=${pname:-$profile}
    pmode=$(sed -n 's/^# dz-mode:[[:space:]]*\([a-z]*\).*/\1/p' "$pf" 2>/dev/null | head -1); pmode=${pmode:-proxy}
    { printf '# Nama: %s\n# dz-mode: %s\n# dz-final: 1\n' "$pname" "$pmode"
      grep -vE '^# (Nama:|dz-mode:|dz-final:)' "$RUN/config.yaml"
    } > "$pf.tmp" && mv "$pf.tmp" "$pf" && chmod 600 "$pf" 2>/dev/null
    DZ_BASE="$BASE" DZ_RUN="$RUN" sh "$SYNC" secret "$pf" >/dev/null 2>&1
  fi
  if timeout -k 2 8 "$INIT" reload >>"$SVC_LOG" 2>&1; then
    uci set dzatunnel.main.pending=0; uci commit dzatunnel 2>/dev/null
    svc_log "Watcher: external edit applied ($1), service reloaded"
    return 0
  fi
  svc_log "Watcher: reload failed after external edit ($1); see Service Log"
  return 1
}
snap_akun=$(snapshot akun); snap_profil=$(snapshot profil)
while :; do
  sleep "$INTERVAL"
  [ "$(uci -q get dzatunnel.main.applied)" = "1" ] || { snap_akun=$(snapshot akun); snap_profil=$(snapshot profil); [ -n "$DZ_WATCH_ONCE" ] && exit 0; continue; }
  [ "$(uci -q get dzatunnel.main.enabled)" = "0" ] && { snap_akun=$(snapshot akun); snap_profil=$(snapshot profil); [ -n "$DZ_WATCH_ONCE" ] && exit 0; continue; }
  now_akun=$(snapshot akun); now_profil=$(snapshot profil)
  kind=""
  [ "$now_profil" != "$snap_profil" ] && kind=profil
  [ -z "$kind" ] && [ "$now_akun" != "$snap_akun" ] && kind=akun
  if [ -n "$kind" ]; then
    # Debounce: tunggu edit selesai ditulis TinyFM.
    sleep "${DZ_WATCH_DEBOUNCE:-2}"
    if mkdir "$ACTION_LOCK" 2>/dev/null; then
      printf '%s\nwatcher\n%s\n' "$$" "$(date +%s)" > "$ACTION_LOCK/owner" 2>/dev/null
      apply_change "$kind"
      rm -rf "$ACTION_LOCK" 2>/dev/null
      # Snapshot sesudah aksi sendiri: anti-loop.
      snap_akun=$(snapshot akun); snap_profil=$(snapshot profil)
    else
      svc_log "Watcher: another action is running, external edit will retry"
    fi
  fi
  [ -n "$DZ_WATCH_ONCE" ] && exit 0
done
