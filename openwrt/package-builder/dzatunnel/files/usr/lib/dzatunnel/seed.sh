#!/bin/sh
# Seed profil/proxy/akun bawaan HANYA SEKALI di awal (1.46.0-r1).
# Sesudah itu milik user sepenuhnya seperti Nikki: bebas edit/hapus,
# TIDAK dibuat ulang sendiri. Marker .seeded-awal menandainya.
ROOT=${IPKG_INSTROOT:-}
BASE=${DZ_BASE:-$ROOT/etc/dzatunnel}
TPL=${DZ_TEMPLATES:-$ROOT/usr/share/dzatunnel/templates}
mkdir -p "$BASE/profiles" "$BASE/providers/proxy" "$BASE/run/ui" 2>/dev/null
# Rule bawaan dari template (1.46.0-r1): paket tidak lagi memasang
# berkas rule langsung ke /etc, jadi upgrade tidak membuat duplikat
# *.apk-new. Di sini hanya disalin bila belum ada; rule yang sudah
# terupdate/diedit user tidak ditimpa.
for f in "$TPL"/providers/*.yaml; do
  [ -f "$f" ] || continue
  b=${f##*/}
  [ -f "$BASE/providers/$b" ] || cp "$f" "$BASE/providers/$b" 2>/dev/null
done
[ -f "$BASE/subs.txt" ] || cp "$TPL/subs.txt" "$BASE/subs.txt" 2>/dev/null
if [ ! -f "$BASE/.seeded-awal" ]; then
for p in contoh; do
  if [ ! -f "$BASE/profiles/$p.yaml" ] && [ -f "$TPL/profiles/$p.yaml" ]; then
    cp "$TPL/profiles/$p.yaml" "$BASE/profiles/$p.yaml"
  fi
done
# Profil contoh lama (0.7 ke bawah) dipindah ke cadangan.
# Bawaan paket hanya 1 profil contoh; profil pengguna tidak disentuh.
for p in parental proxy modem dzawrt-direct-only-noparent; do
  if [ -f "$BASE/profiles/$p.yaml" ]; then
    mkdir -p "$BASE/profiles-cadangan-0.8" 2>/dev/null
    [ -f "$BASE/profiles-cadangan-0.8/$p.yaml" ] || mv "$BASE/profiles/$p.yaml" "$BASE/profiles-cadangan-0.8/$p.yaml"
    rm -f "$BASE/profiles/$p.yaml"
  fi
done
if [ ! -f "$BASE/proxy.yaml" ]; then
  migrated=0
  for old in "$BASE/editor.yaml" "$BASE/proxy-editor.yaml"; do
    if [ -f "$old" ] && grep -q '^proxies:' "$old" && ! grep -q 'contoh\.invalid' "$old"; then
      {
        echo "# === PROXY PENGGUNA (aman diedit) ==="
        awk '/^proxies:/{on=1} /^proxy-groups:/{on=1} /^(rule-providers|rules):/{on=0} /^# === (EDITOR YAML|RULE PARENTAL)/{on=0} on{print}' "$old"
        echo "# === PROXY PENGGUNA SELESAI ==="
      } > "$BASE/proxy.yaml"
      migrated=1; break
    fi
  done
  if [ "$migrated" = 0 ] && [ -f "$TPL/proxy.yaml" ]; then
    cp "$TPL/proxy.yaml" "$BASE/proxy.yaml"
  fi
fi
for a in account-1 account-2; do
  if [ ! -f "$BASE/providers/proxy/$a.yaml" ] && [ -f "$TPL/accounts/$a.yaml" ]; then
    cp "$TPL/accounts/$a.yaml" "$BASE/providers/proxy/$a.yaml"
  fi
done
touch "$BASE/.seeded-awal" 2>/dev/null
fi
# Panel pilihan: YACD (default) atau MetaCubeXD. Panel TIDAK dibundel
# (file kecil); diunduh dari release resmi saat install / cron harian /
# Update Dashboard. Bila belum ada atau beda pilihan, unduh di latar
# belakang supaya seed tidak memblokir LuCI.
PANEL=$(uci -q get dzatunnel.main.panel 2>/dev/null)
case "$PANEL" in metacubexd) ;; *) PANEL=yacd;; esac
run_panel=$(cat "$BASE/run/ui/.panel-name" 2>/dev/null)
if [ ! -f "$BASE/run/ui/index.html" ] || [ "$run_panel" != "$PANEL" ]; then
  FETCH=${DZ_PANEL_FETCH:-$ROOT/usr/lib/dzatunnel/panel-fetch.sh}
  [ -x "$FETCH" ] && ( "$FETCH" >/dev/null 2>&1 </dev/null & )
fi
chmod -R a+rX "$BASE/run/ui" 2>/dev/null
chmod 600 "$BASE/proxy.yaml" "$BASE"/providers/proxy/*.yaml 2>/dev/null
chmod 644 "$BASE"/profiles/*.yaml 2>/dev/null
chmod 755 "$BASE" "$BASE/profiles" 2>/dev/null
exit 0
