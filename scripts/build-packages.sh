#!/usr/bin/env bash
# Build package DzaWrt dengan SDK resmi OpenWrt.
# Cara pakai: build-packages.sh <versi> <semua|jarviswrt|dzawrt|optimasi-starlink|dzaparental|dzatunnel|mihomo-meta>
# Dependensi feed wajib feeds-install + dipilih di .config sebelum compile.
set -euo pipefail
VERSION="${1:?versi wajib}"; SELECT="${2:?pilihan paket wajib, tidak boleh kosong}"
# Pilihan divalidasi di awal, sebelum unduh SDK: pilihan kosong/salah
# tidak boleh diam-diam berubah jadi "semua" (run #36 terasa begitu).
case "$SELECT" in
  semua|jarviswrt|dzawrt|optimasi-starlink|dzaparental|dzatunnel|dzawrt-dashboard|mihomo-meta) ;;
  *) echo "Pilihan paket tidak dikenal: $SELECT"; exit 1;;
esac
echo "Pilihan paket yang dibangun: $SELECT (OpenWrt $VERSION)"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# Matrix workflow statis menyebut patch persis terbaru saat ini
# (25.12.7 / 24.10.8). Nilai itu minimum, bukan terpaku: saat Run
# resolver mendeteksi patch stabil terbaru resmi OpenWrt (sama seperti
# firmware-selector.openwrt.org) yang SDK-nya benar tersedia, mis.
# 25.12.8 bila sudah rilis. Deteksi gagal = berhenti jelas, tidak
# diam-diam memakai versi lama. Cabang polos tetap diterima.
case "$VERSION" in
  25.12) VERSION="$(python3 scripts/resolve-openwrt-version.py 25.12 25.12.7 sdk armsr-armv8)" ;;
  25.12.*) VERSION="$(python3 scripts/resolve-openwrt-version.py 25.12 "$VERSION" sdk armsr-armv8)" ;;
  24.10) VERSION="$(python3 scripts/resolve-openwrt-version.py 24.10 24.10.8 sdk armsr-armv8)" ;;
  24.10.*) VERSION="$(python3 scripts/resolve-openwrt-version.py 24.10 "$VERSION" sdk armsr-armv8)" ;;
  *) echo "Versi tidak didukung: $VERSION (25.12.7 .apk / 24.10.8 .ipk, patch terbaru terdeteksi otomatis saat Run)"; exit 1;;
esac
echo "Versi OpenWrt persis hasil deteksi otomatis: $VERSION"
if [ "${DZAWRT_DRY_RUN:-}" = 1 ]; then
  echo "Dry-run selesai: tanpa jaringan/build, versi persis $VERSION."
  exit 0
fi
umask 022

# Update mihomo otomatis (pola update-apps.py builder STB): sebelum
# build pilihan yang menyertakan mihomo-meta, cek rilis stable
# terbaru MetaCubeX; bila lebih baru, versi + hash Makefile naik
# untuk run ini. Gagal cek = versi tersimpan, run tidak berhenti.
case "$SELECT" in
  semua|dzatunnel|mihomo-meta)
    echo "=== cek update mihomo stable terbaru ==="
    python3 scripts/update-mihomo.py || true
    ;;
esac

# Ulangi tahap jaringan yang gagal sesaat.
retry() {
  local n=1
  until "$@"; do
    if [ "$n" -ge 3 ]; then echo "GAGAL sesudah 3x coba: $*"; return 1; fi
    echo "Coba lagi ($n): $*"; n=$((n+1)); sleep 10
  done
}

if command -v sudo >/dev/null && command -v apt-get >/dev/null; then
  echo "=== prasyarat host ==="
  retry sudo apt-get update -qq
  retry sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    build-essential clang flex bison g++ gawk gettext git \
    libncurses-dev libssl-dev libelf-dev python3 python3-setuptools \
    rsync swig unzip zlib1g-dev file wget curl zstd xz-utils
fi

base="https://downloads.openwrt.org/releases/${VERSION}/targets/armsr/armv8/"
file=$(retry curl -fsSL "$base" | grep -oE 'openwrt-sdk-[^" ]+\.tar\.(xz|zst|gz)' | head -1)
test -n "$file"
echo "SDK: $file"
retry curl -fL "$base$file" -o /tmp/sdk.tar
rm -rf sdk && mkdir sdk
tar --no-same-owner -xf /tmp/sdk.tar -C sdk --strip-components=1

cp -a openwrt/package-builder/jarviswrt sdk/package/
cp -a openwrt/package-builder/dzawrt sdk/package/
cp -a openwrt/package-builder/optimasi-starlink sdk/package/
cp -a openwrt/package-builder/luci-app-optimasi-starlink sdk/package/
cp -a openwrt/package-builder/dzaparental sdk/package/
cp -a openwrt/package-builder/luci-app-dzaparental sdk/package/
cp -a openwrt/package-builder/dzatunnel sdk/package/
cp -a openwrt/package-builder/dzawrt-dashboard sdk/package/
cp -a openwrt/package-builder/mihomo-meta sdk/package/
# Checkout Actions memberi 644; backend rpcd wajib executable agar
# objek ubus terdaftar (tanpa ini RPCError Object not found).
chmod 755 sdk/package/luci-app-optimasi-starlink/root/usr/libexec/rpcd/optimasi-starlink
chmod 755 sdk/package/luci-app-dzaparental/root/usr/libexec/rpcd/dzaparental
chmod 755 sdk/package/dzawrt-dashboard/files/usr/libexec/rpcd/dzawrt-dashboard
chmod 755 sdk/package/dzatunnel/files/usr/libexec/rpcd/dzatunnel sdk/package/dzatunnel/files/etc/init.d/dzatunnel sdk/package/dzatunnel/files/usr/lib/dzatunnel/*.sh

cd sdk
# Pin feed base ke tag rilis + clone dangkal (hindari clone penuh).
if grep -q '^src-git-full base ' feeds.conf.default; then
  sed -i "s|^src-git-full base .*|src-git base https://git.openwrt.org/openwrt/openwrt.git;v${VERSION}|" feeds.conf.default
  echo "Feed base dipin ke tag v${VERSION} (clone dangkal)"
fi
grep '^src-git.* base ' feeds.conf.default || true
# DzaTunnel bergantung pada paket virtual mihomo. Penyedianya,
# mihomo-meta, sekarang dibangun DzaWrt sendiri dari sumber resmi
# MetaCubeX (openwrt/package-builder/mihomo-meta) dan ditandatangani
# kunci DzaWrt saat publish. Tidak ada feed pihak ketiga lagi;
# yang dibutuhkan dari feed resmi hanya golang/host untuk compile.
echo "=== feeds update ==="
retry ./scripts/feeds update base luci packages
# Feed base wajib ikut: dependensi base ada di sana, bukan di SDK segar.
retry ./scripts/feeds install \
  luci-base socat curl conntrack sqm-scripts \
  coreutils-sha256sum coreutils-base64 coreutils-mkfifo \
  coreutils-timeout flock \
  dnsmasq-full nftables https-dns-proxy iptables-nft ip6tables-nft iptables-mod-filter \
  ca-bundle libustream-mbedtls ip jsonfilter yq firewall4 ip-full
case "$SELECT" in
  semua|dzatunnel|mihomo-meta)
    # golang/host untuk compile mihomo-meta dari sumber MetaCubeX.
    retry ./scripts/feeds install golang
    ;;
esac

case "$SELECT" in
  semua) pkgs='jarviswrt dzawrt optimasi-starlink luci-app-optimasi-starlink dzaparental luci-app-dzaparental mihomo-meta dzatunnel dzawrt-dashboard';;
  jarviswrt) pkgs='jarviswrt';;
  dzawrt) pkgs='dzawrt';;
  optimasi-starlink) pkgs='optimasi-starlink luci-app-optimasi-starlink';;
  dzaparental) pkgs='dzaparental luci-app-dzaparental';;
  dzatunnel) pkgs='mihomo-meta dzatunnel dzawrt-dashboard';;
  mihomo-meta) pkgs='mihomo-meta';;
  *) echo "Pilihan paket tidak dikenal: $SELECT"; exit 1;;
esac
for p in $pkgs; do echo "CONFIG_PACKAGE_${p}=m" >> .config; done
# Penyedia virtual mihomo dipilih eksplisit: mihomo-meta (stabil),
# bukan mihomo-alpha, supaya pilihan defconfig tidak ambigu.
case "$SELECT" in
  semua|dzatunnel|mihomo-meta) echo "CONFIG_PACKAGE_mihomo-meta=m" >> .config ;;
esac
umask 022
make defconfig
for p in $pkgs; do grep -q "^CONFIG_PACKAGE_${p}=m" .config || { echo "Paket $p tidak terpilih di .config, dependensi belum lengkap"; exit 1; }; done
# Unduh paralel + retry (mirror rapuh); compile satu thread (race bzip2).
JOBS="$(nproc 2>/dev/null || echo 2)"
echo "=== unduh sumber dependensi (paralel $JOBS) ==="
retry make download -j"$JOBS" V=s
for p in $pkgs; do
  echo "=== compile $p ==="
  retry make "package/$p/compile" V=s
done
# Gerbang: backend rpcd di staging package wajib executable.
if echo " $pkgs " | grep -q ' luci-app-optimasi-starlink '; then
  backend=$(find build_dir -path '*luci-app-optimasi-starlink*/usr/libexec/rpcd/optimasi-starlink' -type f | head -1)
  test -n "$backend" && test -x "$backend" || { echo "Backend rpcd optimasi-starlink tidak executable di staging: $backend"; exit 1; }
  echo "Backend rpcd executable: $backend"
fi
if echo " $pkgs " | grep -q ' dzatunnel '; then
  backend=$(find build_dir -path '*dzatunnel*/usr/libexec/rpcd/dzatunnel' -type f | head -1)
  test -n "$backend" && test -x "$backend" || { echo "Backend rpcd dzatunnel tidak executable di staging: $backend"; exit 1; }
  echo "Backend rpcd executable: $backend"
fi
if echo " $pkgs " | grep -q ' luci-app-dzaparental '; then
  backend=$(find build_dir -path '*luci-app-dzaparental*/usr/libexec/rpcd/dzaparental' -type f | head -1)
  test -n "$backend" && test -x "$backend" || { echo "Backend rpcd dzaparental tidak executable di staging: $backend"; exit 1; }
  echo "Backend rpcd executable: $backend"
fi
cd "$ROOT"

mkdir -p dist
case "$VERSION" in 25.*) ext=apk;; *) ext=ipk;; esac
# Hanya paket terpilih yang masuk dist/release: paket lain yang
# kebetulan ada di sdk/bin/packages (dependensi/sisa) tidak ikut.
for p in $pkgs; do
  find sdk/bin/packages -type f \( -name "${p}-*.$ext" -o -name "${p}_*.$ext" \) \
    -exec cp -v {} dist/ \;
done
ls -lh dist
test "$(find dist -type f | wc -l)" -gt 0
for p in $pkgs; do ls dist/${p}*.$ext >/dev/null; done
cd dist && sha256sum * > SHA256SUMS.txt
bash "$ROOT/scripts/release-notes.sh" "$VERSION" "$ext" "$SELECT" "$ROOT/dist"
# cwd masih dist/ (notes.md ditulis di sana), jadi version.txt wajib
# path absolut: workflow publish membaca dist/version.txt dari root repo.
printf '%s\n' "$VERSION" > "$ROOT/dist/version.txt"
echo "Selesai: dist berisi package $VERSION"
