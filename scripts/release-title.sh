#!/usr/bin/env bash
# Judul Release mengikuti pilihan paket (keputusan Farid 2026-12-28):
# satu paket -> "<nama> <versi>" langsung, contoh "dzawrt 1.2.9-r7";
# semua -> "Package OpenWrt <versi OpenWrt>". Tanpa tanggal/jam;
# tanggal tetap ada di tag Release.
# Cara pakai: release-title.sh <pilihan> <versi-openwrt>
set -euo pipefail
SELECT="${1:?pilihan wajib}"; VERSION="${2:?versi wajib}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

pkgver() {
  local mk="$ROOT/openwrt/package-builder/$1/Makefile" v r
  v="$(sed -n 's/^PKG_VERSION:=//p' "$mk" | head -1)"
  r="$(sed -n 's/^PKG_RELEASE:=//p' "$mk" | head -1)"
  test -n "$v" && test -n "$r"
  printf '%s-r%s' "$v" "$r"
}

case "$SELECT" in
  semua)
    echo "Package OpenWrt $VERSION" ;;
  dzawrt|jarviswrt|optimasi-starlink|dzaparental|dzatunnel|mihomo-meta)
    # dzaparental: LuCI-nya ikut terbangun, judul tetap nama mesinnya.
    echo "$SELECT $(pkgver "$SELECT")" ;;
  *)
    echo "Pilihan paket tidak dikenal: $SELECT" >&2
    exit 1 ;;
esac
