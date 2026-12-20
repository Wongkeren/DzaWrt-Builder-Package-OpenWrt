#!/usr/bin/env bash
# Build package DzaWrt dengan SDK resmi OpenWrt.
# Usage: build-packages.sh <versi> <paket: semua|dzaparental|jarviswrt|dzawrt>
#
# Perbaikan kegagalan run pertama (2026-12-20):
# - Dependensi dari feed packages/luci (curl, conntrack, coreutils-*,
#   https-dns-proxy, luci-base, ...) wajib di-feeds-install dulu;
#   tanpa itu compile berhenti exit 2 karena dependensi tidak ada.
# - Paket wajib dipilih di .config (CONFIG_PACKAGE_*=m) sebelum compile.
# - Prasyarat host SDK (terutama 23.05 di Ubuntu baru) dipasang via apt.
set -euo pipefail
VERSION="${1:?versi wajib}"; SELECT="${2:-semua}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if command -v sudo >/dev/null && command -v apt-get >/dev/null; then
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    build-essential clang flex bison g++ gawk gettext git \
    libncurses-dev libssl-dev libelf-dev python3 python3-setuptools \
    rsync swig unzip zlib1g-dev file wget curl zstd xz-utils \
    >/dev/null
fi

base="https://downloads.openwrt.org/releases/${VERSION}/targets/armsr/armv8/"
file=$(curl -fsSL "$base" | grep -oE 'openwrt-sdk-[^" ]+\.tar\.(xz|zst|gz)' | head -1)
test -n "$file"
echo "SDK: $file"
curl -fL "$base$file" -o /tmp/sdk.tar
rm -rf sdk && mkdir sdk
tar --no-same-owner -xf /tmp/sdk.tar -C sdk --strip-components=1

cp -a openwrt/package-builder/dzaparental sdk/package/
cp -a openwrt/package-builder/luci-app-dzaparental sdk/package/
cp -a openwrt/package-builder/jarviswrt sdk/package/
cp -a openwrt/package-builder/dzawrt sdk/package/

cd sdk
./scripts/feeds update base luci packages
# Semua dependensi feed yang dinyatakan Makefile DzaWrt.
# SDK segar hanya berisi kernel/toolchain: dependensi base
# (dnsmasq-full, nftables, iptables-*, ca-bundle, ip, jsonfilter, ...)
# ada di feed base, jadi feed base wajib ikut di-update dan di-install.
./scripts/feeds install \
  luci-base https-dns-proxy curl conntrack \
  coreutils-sha256sum coreutils-base64 coreutils-mkfifo \
  coreutils-timeout flock \
  dnsmasq-full nftables iptables-nft ip6tables-nft iptables-mod-filter \
  ca-bundle libustream-mbedtls ip jsonfilter

case "$SELECT" in
  semua) pkgs='dzaparental luci-app-dzaparental jarviswrt dzawrt';;
  dzaparental) pkgs='dzaparental luci-app-dzaparental';;
  jarviswrt) pkgs='jarviswrt';;
  dzawrt) pkgs='dzawrt';;
  *) echo "Pilihan paket tidak dikenal: $SELECT"; exit 1;;
esac
for p in $pkgs; do echo "CONFIG_PACKAGE_${p}=m" >> .config; done
umask 022
make defconfig
for p in $pkgs; do grep -q "^CONFIG_PACKAGE_${p}=m" .config || { echo "Paket $p tidak terpilih di .config, dependensi belum lengkap"; exit 1; }; done
for p in $pkgs; do
  echo "=== compile $p ==="
  make "package/$p/compile" V=s
done
cd "$ROOT"

mkdir -p dist
if [ "$VERSION" = '25.12.6' ]; then ext=apk; else ext=ipk; fi
find sdk/bin/packages -type f \( \
  -name "dzaparental*.$ext" -o -name "luci-app-dzaparental*.$ext" -o \
  -name "jarviswrt*.$ext" -o -name "dzawrt*.$ext" \) -exec cp -v {} dist/ \;
ls -lh dist
test "$(find dist -type f | wc -l)" -gt 0
for p in $pkgs; do ls dist/${p}*.$ext >/dev/null; done
cd dist && sha256sum * > SHA256SUMS.txt
{
  printf 'Package OpenWrt %s (.%s), DzaWrt.\n\n' "$VERSION" "$ext"
  printf 'Kompatibilitas: package ini noarch (PKGARCH:=all), isinya script dan konfigurasi, '
  printf 'sehingga dapat dipasang di semua hardware/mesin yang didukung OpenWrt resmi '
  printf '(router, STB, mini PC, dan perangkat lain) selama versi OpenWrt-nya cocok '
  printf 'dan dependensi resminya tersedia.\n\n'
  printf 'Yang membedakan hanya versi OpenWrt dan format package-nya, bukan hardware-nya: '
  printf 'OpenWrt 23.05.6 dan 24.10.8 memakai .ipk, OpenWrt 25.12.6 memakai .apk. '
  printf 'Release ini khusus OpenWrt %s format .%s; jangan dipasang di versi OpenWrt lain.\n' "$VERSION" "$ext"
} > notes.md
echo "Selesai: dist berisi package $VERSION"
