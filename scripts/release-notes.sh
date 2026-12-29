#!/usr/bin/env bash
# Release notes DzaWrt: judul, What's new, Pembaruan, daftar package,
# SHA256SUMS. Pembaruan terakhir dicantumkan PER PAKET, bukan global:
# tiap paket punya changelog.txt sendiri (en:/id:) di folder paketnya,
# diperbarui bersamaan dengan patch + kenaikan versi paket itu.
# Hanya paket yang benar-benar dibangun pada run ini yang dicantumkan:
# pilihan inputs.package DAN file paketnya ada di dist.
# Cara pakai: release-notes.sh <versi-openwrt> <apk|ipk> <pilihan> <dist-dir>
set -euo pipefail
VERSION="${1:?versi wajib}"; EXT="${2:?ekstensi wajib}"
SELECT="${3:?pilihan wajib}"; DIST="${4:?dist wajib}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PACKAGES="dzawrt jarviswrt optimasi-starlink dzaparental mihomo-meta dzatunnel"

pkgver() {
  local mk="$ROOT/openwrt/package-builder/$1/Makefile" v r
  v="$(sed -n 's/^PKG_VERSION:=//p' "$mk" | head -1)"
  r="$(sed -n 's/^PKG_RELEASE:=//p' "$mk" | head -1)"
  test -n "$v" && test -n "$r"
  printf '%s-r%s' "$v" "$r"
}
# changelog <paket> <en|id>: teks pembaruan terakhir paket itu.
changelog() {
  local f="$ROOT/openwrt/package-builder/$1/changelog.txt" line
  line="$(sed -n "s/^$2: //p" "$f" | head -1)"
  if [ -z "$line" ]; then
    echo "changelog $2 untuk $1 kosong: $f" >&2; exit 1
  fi
  printf '%s' "$line"
}
selected() {
  [ "$SELECT" = semua ] || [ "$SELECT" = "$1" ] && return 0
  # Pilihan dzatunnel ikut membangun mihomo-meta (penyedia virtual
  # mihomo dari feed DzaWrt sendiri), jadi catatannya ikut tampil.
  [ "$SELECT" = dzatunnel ] && [ "$1" = mihomo-meta ]
}
# built <paket>: file paket mesinnya ada di dist (bukan luci-app-nya).
built() {
  local f
  for f in "$DIST/$1"-*."$EXT" "$DIST/$1"_*."$EXT"; do
    [ -f "$f" ] && return 0
  done
  return 1
}
included() { selected "$1" && built "$1"; }

# Pilihan satu paket wajib benar-benar terbangun; kalau tidak, gagal
# keras supaya catatan tidak mencantumkan pembaruan paket lain/global.
if [ "$SELECT" != semua ] && ! included "$SELECT"; then
  echo "paket pilihan '$SELECT' tidak ada di $DIST" >&2; exit 1
fi

{
  echo "# DzaWrt Packages for OpenWrt $VERSION (.$EXT)"
  echo
  echo "## What's new"
  echo
  for p in $PACKAGES; do
    if included "$p"; then
      echo "- **$p $(pkgver "$p"):** $(changelog "$p" en)"
    fi
  done
  echo
  echo "## Pembaruan"
  echo
  for p in $PACKAGES; do
    if included "$p"; then
      echo "- **$p $(pkgver "$p"):** $(changelog "$p" id)"
    fi
  done
  echo
  echo "## Packages"
  echo
  for f in "$DIST"/*."$EXT"; do
    test -f "$f"
    echo "- \`$(basename "$f")\`"
  done
  echo
  echo "## SHA256SUMS"
  echo
  sed 's/^/    /' "$DIST/SHA256SUMS.txt"
} > "$DIST/notes.md"
echo "Catatan Release ditulis: $DIST/notes.md"
