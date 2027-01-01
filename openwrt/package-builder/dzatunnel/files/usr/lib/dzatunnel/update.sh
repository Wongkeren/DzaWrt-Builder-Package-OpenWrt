#!/bin/sh
# Deteksi update DzaTunnel sendiri (1.60.0-r1).
# 25.x: feed bertanda tangan DzaWrt (apk). 24.x: release GitHub
# package (.ipk, opkg). Hanya deteksi di sini; memasang update
# wajib klik pengguna lewat self-update.sh, tidak pernah otomatis.
DZ_SELF_VERSION="1.60.0-r1"
DZ_FEED_URL="https://github.com/Wongkeren/DzaWrt-Builder-Package-OpenWrt/releases/download/dzawrt-feed-25.12/packages.adb"
DZ_KEY_URL="https://raw.githubusercontent.com/Wongkeren/DzaWrt-Builder-Package-OpenWrt/main/keys/dzawrt-signing.pub"
DZ_GITHUB_API="${DZ_GITHUB_API:-https://api.github.com/repos/Wongkeren/DzaWrt-Builder-Package-OpenWrt/releases?per_page=15}"
DZ_CHANGELOG_URL="${DZ_CHANGELOG_URL:-https://raw.githubusercontent.com/Wongkeren/DzaWrt-Builder-Package-OpenWrt/main/openwrt/package-builder/dzatunnel/changelog.txt}"
DZ_SELF_CACHE="${DZ_SELF_CACHE:-/tmp/dzatunnel-self-update.cache}"
DZ_SELF_CACHE_TTL="${DZ_SELF_CACHE_TTL:-21600}"

# Bandingkan versi x.y.z-rN: cetak -1, 0, atau 1.
dz_ver_cmp() {
  _a=$(printf %s "$1" | sed 's/^v//'); _b=$(printf %s "$2" | sed 's/^v//')
  _ar=${_a##*-r}; _br=${_b##*-r}
  case "$_a" in *-r*) _a=${_a%-r*};; *) _ar=0;; esac
  case "$_b" in *-r*) _b=${_b%-r*};; *) _br=0;; esac
  case "$_ar" in *[!0-9]*|'') _ar=0;; esac
  case "$_br" in *[!0-9]*|'') _br=0;; esac
  _i=1
  while [ "$_i" -le 4 ]; do
    _x=$(printf %s "$_a" | cut -d. -f"$_i"); _y=$(printf %s "$_b" | cut -d. -f"$_i")
    case "$_x" in *[!0-9]*|'') _x=0;; esac
    case "$_y" in *[!0-9]*|'') _y=0;; esac
    [ "$_x" -lt "$_y" ] && { echo -1; return; }
    [ "$_x" -gt "$_y" ] && { echo 1; return; }
    _i=$((_i+1))
  done
  [ "$_ar" -lt "$_br" ] && { echo -1; return; }
  [ "$_ar" -gt "$_br" ] && { echo 1; return; }
  echo 0
}
# Keadaan: newer | same | older | unknown
dz_update_state() {
  [ -n "$1" ] && [ -n "$2" ] || { echo unknown; return; }
  case "$(dz_ver_cmp "$1" "$2")" in
    -1) echo newer;; 0) echo same;; 1) echo older;; *) echo unknown;;
  esac
}
dz_pm() {
  [ -n "${DZ_PM:-}" ] && { echo "$DZ_PM"; return; }
  if command -v apk >/dev/null 2>&1 && [ -d /etc/apk ]; then echo apk; else echo opkg; fi
}
dz_installed_version() {
  if [ "$(dz_pm)" = apk ]; then
    "${DZ_APK:-apk}" list -I dzatunnel 2>/dev/null | sed -n 's/^dzatunnel-\([^ ]*\) .*/\1/p' | head -1
  else
    "${DZ_OPKG:-opkg}" list-installed dzatunnel 2>/dev/null | sed -n 's/^dzatunnel - //p' | head -1
  fi
}
dz_ensure_feed() {
  _feeds="${CUSTOMFEEDS_LIST:-/etc/apk/repositories.d/customfeeds.list}"
  _key="${DZAWRT_KEY_FILE:-/etc/apk/keys/dzawrt-signing.pub}"
  if ! { [ -s "$_key" ] && grep -q '^-----BEGIN PUBLIC KEY-----' "$_key" 2>/dev/null; }; then
    mkdir -p "$(dirname -- "$_key")" 2>/dev/null
    _tmp="$_key.tmp.$$"; rm -f "$_tmp"
    if "${DZ_WGET:-wget}" -q -O "$_tmp" "$DZ_KEY_URL" 2>/dev/null \
       && grep -q '^-----BEGIN PUBLIC KEY-----' "$_tmp" 2>/dev/null \
       && grep -q '^-----END PUBLIC KEY-----' "$_tmp" 2>/dev/null; then
      chmod 644 "$_tmp" 2>/dev/null; mv -f "$_tmp" "$_key" 2>/dev/null
    else rm -f "$_tmp"; fi
  fi
  grep -q 'dzawrt-feed-25.12' "$_feeds" 2>/dev/null || {
    mkdir -p "$(dirname -- "$_feeds")" 2>/dev/null
    printf '%s\n' "$DZ_FEED_URL" >> "$_feeds" 2>/dev/null
  }
}
# Versi dzatunnel tertinggi yang terlihat apk sesudah apk update.
dz_latest_apk() {
  "${DZ_APK:-apk}" update >/dev/null 2>&1 || return 2
  _best=""
  for _v in $("${DZ_APK:-apk}" list dzatunnel 2>/dev/null | sed -n 's/^dzatunnel-\([^ ]*\) .*/\1/p'); do
    [ -z "$_best" ] || [ "$(dz_ver_cmp "$_v" "$_best")" = 1 ] && _best="$_v"
  done
  [ -n "$_best" ] || return 1
  echo "$_best"
}
# Release 24.x: aset dzatunnel_<versi>_all.ipk dari release
# package-24 terbaru. Cetak "<versi> <url>".
dz_latest_ipk() {
  _json=$("${DZ_WGET:-wget}" -qO- "$DZ_GITHUB_API" 2>/dev/null) || return 2
  [ -n "$_json" ] || return 2
  _url=$(printf %s "$_json" | tr ',' '\n' \
    | sed -n 's/.*"browser_download_url":[[:space:]]*"\([^"]*package-24[^"]*\/dzatunnel_[^"]*\.ipk\)".*/\1/p' | head -1)
  [ -n "$_url" ] || _url=$(printf %s "$_json" | tr ',' '\n' \
    | sed -n 's/.*"browser_download_url":[[:space:]]*"\([^"]*\/dzatunnel_[^"]*\.ipk\)".*/\1/p' | head -1)
  [ -n "$_url" ] || return 1
  _ver=$(printf %s "$_url" | sed -n 's/.*\/dzatunnel_\([^_]*\)_.*\.ipk/\1/p')
  [ -n "$_ver" ] || return 1
  echo "$_ver $_url"
}
# Ringkasan changelog hanya bila versi di changelog cocok dengan
# versi terbaru, supaya tidak menampilkan catatan versi lain.
dz_changelog_for() {
  _txt=$("${DZ_WGET:-wget}" -qO- "$DZ_CHANGELOG_URL" 2>/dev/null) || return 0
  printf %s "$_txt" | grep -q "DzaTunnel $1" || return 0
  printf %s "$_txt" | sed -n 's/^en: //p' | head -1 | cut -c1-600
}
dz_cache_get() { sed -n "s/^$1=//p" "$DZ_SELF_CACHE" 2>/dev/null | head -1; }
# Cek update; hasil di cache + variabel DZ_UP_*.
# Kembali: 0 ok, 2 offline, 1 gagal.
dz_check_self_update() {
  _force="${1:-0}"; _now=$(date +%s 2>/dev/null || echo 0)
  _at=$(dz_cache_get checked_at)
  if [ "$_force" != 1 ] && [ -n "$_at" ] && [ "$_now" -gt 0 ] \
     && [ $((_now-_at)) -lt "$DZ_SELF_CACHE_TTL" ] \
     && [ -n "$(dz_cache_get state)" ] && [ "$(dz_cache_get state)" != offline ]; then
    DZ_UP_INSTALLED=$(dz_cache_get installed); DZ_UP_LATEST=$(dz_cache_get latest)
    DZ_UP_STATE=$(dz_cache_get state); DZ_UP_SOURCE=$(dz_cache_get source)
    DZ_UP_URL=$(dz_cache_get url); DZ_UP_CHECKED_AT="$_at"
    DZ_UP_CHANGELOG=$(cat "$DZ_SELF_CACHE.changelog" 2>/dev/null)
    return 0
  fi
  DZ_UP_INSTALLED=$(dz_installed_version)
  [ -n "$DZ_UP_INSTALLED" ] || DZ_UP_INSTALLED="$DZ_SELF_VERSION"
  DZ_UP_URL=""; DZ_UP_LATEST=""; DZ_UP_CHANGELOG=""
  if [ "$(dz_pm)" = apk ]; then
    DZ_UP_SOURCE="feed"
    dz_ensure_feed
    DZ_UP_LATEST=$(dz_latest_apk); _rc=$?
  else
    DZ_UP_SOURCE="github"
    _pair=$(dz_latest_ipk); _rc=$?
    DZ_UP_LATEST=$(printf %s "$_pair" | cut -d' ' -f1)
    DZ_UP_URL=$(printf %s "$_pair" | cut -d' ' -f2-)
  fi
  if [ "$_rc" = 2 ]; then DZ_UP_STATE=offline
  elif [ "$_rc" != 0 ] || [ -z "$DZ_UP_LATEST" ]; then DZ_UP_STATE=failed
  else DZ_UP_STATE=$(dz_update_state "$DZ_UP_INSTALLED" "$DZ_UP_LATEST"); fi
  [ "$DZ_UP_STATE" = newer ] && DZ_UP_CHANGELOG=$(dz_changelog_for "$DZ_UP_LATEST")
  DZ_UP_CHECKED_AT="$_now"
  {
    echo "checked_at=$_now"; echo "installed=$DZ_UP_INSTALLED"
    echo "latest=$DZ_UP_LATEST"; echo "state=$DZ_UP_STATE"
    echo "source=$DZ_UP_SOURCE"; echo "url=$DZ_UP_URL"
  } > "$DZ_SELF_CACHE.tmp.$$" 2>/dev/null && mv -f "$DZ_SELF_CACHE.tmp.$$" "$DZ_SELF_CACHE" 2>/dev/null
  printf %s "$DZ_UP_CHANGELOG" > "$DZ_SELF_CACHE.changelog" 2>/dev/null
  case "$DZ_UP_STATE" in offline) return 2;; failed|unknown) return 1;; *) return 0;; esac
}
