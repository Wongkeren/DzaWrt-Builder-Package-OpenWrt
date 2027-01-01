#!/bin/sh
# Worker update DzaTunnel (1.60.0-r1). Jalan di latar supaya
# progress tetap terbaca walau postinst me-restart rpcd.
# --check-only: hanya deteksi (cron harian), tidak memasang apa pun.
# Tanpa argumen: memasang update, HANYA dipanggil sesudah klik
# tombol Update di LuCI. Akun/profil/aturan tidak ditimpa:
# conffiles + seed sekali, dan daftar file pengguna diverifikasi
# masih ada sesudah upgrade.
. "${DZ_UPDATE_LIB:-/usr/lib/dzatunnel/update.sh}"
BASE="${DZ_BASE:-/etc/dzatunnel}"
STATUS="${DZ_SELF_STATUS:-/tmp/dzatunnel-self-update.status}"
LOG="${DZ_SELF_LOG:-/tmp/dzatunnel-self-update.log}"
LOCK="${DZ_SELF_LOCK:-/tmp/dzatunnel-self-update.lock}"
SVC_LOG="${DZ_SVC_LOG:-/var/log/dzatunnel-service.log}"

log() { printf '%s %s\n' "$(date '+%H:%M:%S')" "$*" >> "$LOG"; }
set_status() { # state step message
  {
    echo "state=$1"; echo "step=$2"; echo "message=$3"
    echo "installed=${DZ_UP_INSTALLED:-}"; echo "latest=${DZ_UP_LATEST:-}"
    echo "was_running=${WAS_RUNNING:-0}"; echo "updated_at=$(date +%s)"
  } > "$STATUS.tmp.$$" && mv -f "$STATUS.tmp.$$" "$STATUS"
  log "$2: $3"
  printf '%s DzaTunnel self-update: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$3" >> "$SVC_LOG" 2>/dev/null
}
user_files() {
  { [ -f /etc/config/dzatunnel ] && echo /etc/config/dzatunnel
    find "$BASE/profiles" "$BASE/providers/proxy" -type f 2>/dev/null
  } | sort
}

if [ "${1:-}" = "--check-only" ]; then
  dz_check_self_update 1 >/dev/null 2>&1
  exit $?
fi

mkdir "$LOCK" 2>/dev/null || exit 0
trap 'rmdir "$LOCK" 2>/dev/null' EXIT INT TERM
: > "$LOG"
WAS_RUNNING=0
pidof mihomo >/dev/null 2>&1 && WAS_RUNNING=1
BEFORE=$(user_files)
set_status running check "Checking for a DzaTunnel update..."
dz_check_self_update 1; _rc=$?
case "$DZ_UP_STATE" in
  offline) set_status failed offline "Could not check for updates (offline?). Nothing was changed."; exit 1;;
  failed|unknown) set_status failed check "Update check failed. Nothing was changed. See $LOG."; exit 1;;
  same|older) set_status done up-to-date "DzaTunnel $DZ_UP_INSTALLED is already the latest ($DZ_UP_LATEST). Nothing was changed."; exit 0;;
esac
set_status running download "Update available: $DZ_UP_INSTALLED -> $DZ_UP_LATEST. Installing, do not power off..."
if [ "$(dz_pm)" = apk ]; then
  "${DZ_APK:-apk}" add --upgrade dzatunnel >> "$LOG" 2>&1; _rc=$?
else
  _ipk="/tmp/dzatunnel-$DZ_UP_LATEST.ipk"
  if "${DZ_WGET:-wget}" -q -O "$_ipk" "$DZ_UP_URL" >> "$LOG" 2>&1 && [ -s "$_ipk" ]; then
    "${DZ_OPKG:-opkg}" install "$_ipk" >> "$LOG" 2>&1; _rc=$?
  else _rc=1; fi
  rm -f "$_ipk"
fi
if [ "$_rc" != 0 ]; then
  set_status failed install "Update to $DZ_UP_LATEST failed. DzaTunnel $DZ_UP_INSTALLED was left in place; accounts, profiles and rules were not changed. See $LOG."
  exit 1
fi
NEW=$(dz_installed_version)
if [ -n "$NEW" ] && [ "$(dz_update_state "$NEW" "$DZ_UP_LATEST")" = older ]; then
  set_status failed verify "Update finished but version is still $NEW, expected $DZ_UP_LATEST. See $LOG."
  exit 1
fi
MISSING=""
printf %s "$BEFORE" | while IFS= read -r _f; do
  [ -n "$_f" ] && [ ! -e "$_f" ] && echo "missing: $_f" >> "$LOG"
done
grep -q '^missing: ' "$LOG" 2>/dev/null && MISSING=" (see $LOG)"
if [ -n "$MISSING" ]; then
  set_status failed verify "Updated to ${NEW:-$DZ_UP_LATEST}, but user files are missing:$MISSING. Restore them before applying."
  exit 1
fi
DZ_UP_INSTALLED="${NEW:-$DZ_UP_LATEST}"
set_status done done "DzaTunnel updated to $DZ_UP_INSTALLED. Accounts, profiles and rules preserved. Refresh LuCI, then Restart Service or Save & Apply to run the new version."
exit 0
