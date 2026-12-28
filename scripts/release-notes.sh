#!/usr/bin/env bash
# Release notes DzaWrt: judul, What's new, Pembaruan, daftar package,
# SHA256SUMS. Hanya update package; tanpa link download di badan catatan
# (asset tersedia di antarmuka Release GitHub).
# Cara pakai: release-notes.sh <versi-openwrt> <apk|ipk> <pilihan> <dist-dir>
set -euo pipefail
VERSION="${1:?versi wajib}"; EXT="${2:?ekstensi wajib}"
SELECT="${3:?pilihan wajib}"; DIST="${4:?dist wajib}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

pkgver() {
  local mk="$ROOT/openwrt/package-builder/$1/Makefile" v r
  v="$(sed -n 's/^PKG_VERSION:=//p' "$mk" | head -1)"
  r="$(sed -n 's/^PKG_RELEASE:=//p' "$mk" | head -1)"
  test -n "$v" && test -n "$r"
  printf '%s-r%s' "$v" "$r"
}
has() { [ "$SELECT" = semua ] || [ "$SELECT" = "$1" ]; }

{
  echo "# DzaWrt Packages for OpenWrt $VERSION (.$EXT)"
  echo
  echo "## What's new"
  echo
  if has dzawrt; then
    echo "- **dzawrt $(pkgver dzawrt) — boot-safety update:** Web UI setup now runs as a time-bounded background task instead of during package installation and first boot, with no synchronous uhttpd/rpcd restart and no ubus calls on that path, so LuCI startup is not held back. The panel remains under Status > DzaWrt with the dark Navy theme and LED Auto. Tomato Tunnel is now excluded from the theme's generic banner/card rules, so its Dashboard and Settings banners keep their own styling instead of being covered in white, while other apps keep the existing themed look; an installed theme is rewritten from its backup during the bounded background panel setup."
  fi
  if has optimasi-starlink; then
    echo "- **optimasi-starlink $(pkgver optimasi-starlink) — boot-safety update:** Boot-time apply now runs as a time-bounded, idempotent background task with no synchronous service restarts and no ubus calls during installation or early boot, so rebooting with the master switch ON does not restart sqm/dnsmasq/network/firewall when the configuration already matches. Turning the master switch OFF fully reverts the optimizations without touching user-owned SQM and route configuration. Fast DNS (Google + Quad9 in parallel) is still skipped while AdGuard Home is active."
  fi
  if has jarviswrt; then
    echo "- **jarviswrt $(pkgver jarviswrt):** The engine-only design is retained — no LuCI menu, ACL, rpcd plugin, or init script — keeping device boot unaffected by the remote agent. The Remote switch remains manual and OFF by default, and service control for OpenClash, Tomato, Nikki, AdGuard Home, firewall, rpcd, and uhttpd is unchanged."
  fi
  if has dzaparental; then
    echo "- **dzaparental $(pkgver dzaparental):** Parental control joins the package builder: per-group dnsmasq, nftables and SNI filtering, Games/Social/Streaming categories, whitelist, blocklist, anti-ads, Web Porn, bedtime schedule and DoH, with the master switch OFF by default and the GUI in LuCI > Services > Parental Control."
  fi
  echo
  echo "## Pembaruan"
  echo
  if has dzawrt; then
    echo "- **dzawrt $(pkgver dzawrt) — pembaruan keamanan boot:** Pemasangan Web UI kini berjalan sebagai tugas latar berbatas waktu, bukan saat instalasi package dan boot pertama, tanpa restart uhttpd/rpcd sinkron dan tanpa panggilan ubus pada jalur tersebut, sehingga LuCI tidak tertahan saat perangkat menyala. Panel tetap berada di Status > DzaWrt dengan tema gelap Navy dan LED Auto. Tomato Tunnel kini dikecualikan dari aturan banner/kartu generik tema, sehingga banner Dashboard dan Settings mempertahankan gaya aslinya dan tidak tertutup putih, sedangkan aplikasi lain tetap memakai tampilan tema yang sudah ada; tema yang sudah terpasang ditulis ulang dari cadangannya saat pemasangan panel latar berbatas waktu."
  fi
  if has optimasi-starlink; then
    echo "- **optimasi-starlink $(pkgver optimasi-starlink) — pembaruan keamanan boot:** Penerapan saat boot kini berjalan sebagai tugas latar berbatas waktu dan idempotent, tanpa restart layanan sinkron dan tanpa panggilan ubus saat instalasi maupun boot awal, sehingga reboot dengan Saklar Utama ON tidak me-restart sqm/dnsmasq/network/firewall bila konfigurasi sudah persis. Saklar Utama OFF membalikkan seluruh optimasi tanpa menyentuh konfigurasi SQM dan rute milik pengguna. DNS Cepat (Google + Quad9 paralel) tetap dilewati selama AdGuard Home aktif."
  fi
  if has jarviswrt; then
    echo "- **jarviswrt $(pkgver jarviswrt):** Desain mesin saja dipertahankan — tanpa menu LuCI, ACL, plugin rpcd, dan init script — sehingga boot perangkat tidak terpengaruh agen remote. Saklar Remote tetap manual dan bawaan OFF, dan kontrol layanan OpenClash, Tomato, Nikki, AdGuard Home, firewall, rpcd, dan uhttpd tidak berubah."
  fi
  if has dzaparental; then
    echo "- **dzaparental $(pkgver dzaparental):** Parental control masuk package builder: dnsmasq per grup, filter nftables dan SNI, kategori Games/Sosmed/Streaming, whitelist, blocklist, anti-iklan, Web Porn, jam malam dan DoH, dengan Saklar Utama bawaan OFF dan GUI di LuCI > Services > Parental Control."
  fi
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
