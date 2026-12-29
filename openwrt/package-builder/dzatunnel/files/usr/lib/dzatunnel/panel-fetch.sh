#!/bin/sh
# Unduh panel dashboard (YACD default / MetaCubeXD) dari release resmi.
# Panel TIDAK dibundel di paket supaya file kecil. Dipanggil installer
# saat install, cron harian (update sendiri saat ada internet), seed
# (latar belakang bila panel belum ada), dan tombol Update Dashboard
# memakai jalur rpcd yang sama.
# Gagal unduh: panel lama dipertahankan, exit 1.
ROOT=${IPKG_INSTROOT:-}
BASE=${DZ_BASE:-$ROOT/etc/dzatunnel}
UI="$BASE/run/ui"
WGET=${DZ_WGET:-wget}
LOCK=${DZ_PANEL_LOCK:-/tmp/dzatunnel-panel-fetch.lock}
LOG=${DZ_SVC_LOG:-/tmp/log/dzatunnel-service.log}
mkdir "$LOCK" 2>/dev/null || exit 0
trap 'rmdir "$LOCK" 2>/dev/null' EXIT INT TERM
panel=$(uci -q get dzatunnel.main.panel 2>/dev/null)
case "$panel" in metacubexd) ;; *) panel=yacd;; esac
if [ "$panel" = yacd ]; then
  api="https://api.github.com/repos/MetaCubeX/Yacd-meta/releases/latest"
else
  api="https://api.github.com/repos/MetaCubeX/metacubexd/releases/latest"
fi
tag=$("$WGET" -qO- -T 15 "$api" 2>/dev/null | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
current=$(cat "$UI/.yacd-version" 2>/dev/null)
if [ -z "$tag" ]; then
  echo "$(date '+%Y-%m-%d %H:%M:%S') Dashboard update check failed (no internet?)" >> "$LOG" 2>/dev/null
  exit 1
fi
if [ "$current" = "$tag" ] && [ "$(cat "$UI/.panel-name" 2>/dev/null)" = "$panel" ] && [ -f "$UI/index.html" ]; then
  echo "panel $panel $tag already latest"
  exit 0
fi
if [ "$panel" = yacd ]; then
  dl="https://codeload.github.com/MetaCubeX/Yacd-meta/tar.gz/refs/heads/gh-pages"
else
  dl="https://github.com/MetaCubeX/metacubexd/releases/download/$tag/compressed-dist.tgz"
fi
tmp=${DZ_PANEL_TMP:-/tmp/dzatunnel-panel-fetch}
rm -rf "$tmp"; mkdir -p "$tmp/ui"
if "$WGET" -q -T 60 -O "$tmp/panel.tgz" "$dl" \
   && { tar -xzf "$tmp/panel.tgz" -C "$tmp/ui" --strip-components=1 2>/dev/null || tar -xzf "$tmp/panel.tgz" -C "$tmp/ui"; }; then
  [ -f "$tmp/ui/index.html" ] || { found=$(find "$tmp/ui" -name index.html | head -1); [ -n "$found" ] && cp -a "$(dirname "$found")/." "$tmp/ui/"; }
fi
if [ -f "$tmp/ui/index.html" ]; then
  mkdir -p "$UI"
  rm -rf "$UI"/* "$UI"/.[!.]* 2>/dev/null
  cp -a "$tmp/ui/." "$UI/"
  printf '%s\n' "$tag" > "$UI/.yacd-version"
  printf '%s\n' "$panel" > "$UI/.panel-name"
  chmod -R a+rX "$UI" 2>/dev/null
  rm -rf "$tmp"
  echo "$(date '+%Y-%m-%d %H:%M:%S') Dashboard updated: $panel $tag" >> "$LOG" 2>/dev/null
  echo "panel $panel $tag installed"
  exit 0
fi
rm -rf "$tmp"
echo "$(date '+%Y-%m-%d %H:%M:%S') Dashboard download failed; current panel kept" >> "$LOG" 2>/dev/null
exit 1
