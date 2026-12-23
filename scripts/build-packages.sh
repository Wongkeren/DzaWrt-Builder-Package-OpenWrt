#!/usr/bin/env bash
# Build package DzaWrt dengan SDK resmi OpenWrt.
# Cara pakai: build-packages.sh <versi> <semua|jarviswrt|dzawrt|optimasi-starlink>
# Dependensi feed wajib feeds-install + dipilih di .config sebelum compile.
set -euo pipefail
VERSION="${1:?versi wajib}"; SELECT="${2:-semua}"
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
# Checkout Actions memberi 644; backend rpcd wajib executable agar
# objek ubus terdaftar (tanpa ini RPCError Object not found).
chmod 755 sdk/package/luci-app-optimasi-starlink/root/usr/libexec/rpcd/optimasi-starlink

cd sdk
# Pin feed base ke tag rilis + clone dangkal (hindari clone penuh).
if grep -q '^src-git-full base ' feeds.conf.default; then
  sed -i "s|^src-git-full base .*|src-git base https://git.openwrt.org/openwrt/openwrt.git;v${VERSION}|" feeds.conf.default
  echo "Feed base dipin ke tag v${VERSION} (clone dangkal)"
fi
grep '^src-git.* base ' feeds.conf.default || true
echo "=== feeds update ==="
retry ./scripts/feeds update base luci packages
# Feed base wajib ikut: dependensi base ada di sana, bukan di SDK segar.
retry ./scripts/feeds install \
  luci-base socat curl conntrack sqm-scripts \
  coreutils-sha256sum coreutils-base64 coreutils-mkfifo \
  coreutils-timeout flock \
  dnsmasq-full nftables https-dns-proxy iptables-nft ip6tables-nft iptables-mod-filter \
  ca-bundle libustream-mbedtls ip jsonfilter

case "$SELECT" in
  semua) pkgs='jarviswrt dzawrt optimasi-starlink luci-app-optimasi-starlink';;
  jarviswrt) pkgs='jarviswrt';;
  dzawrt) pkgs='dzawrt';;
  optimasi-starlink) pkgs='optimasi-starlink luci-app-optimasi-starlink';;
  *) echo "Pilihan paket tidak dikenal: $SELECT"; exit 1;;
esac
for p in $pkgs; do echo "CONFIG_PACKAGE_${p}=m" >> .config; done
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
cd "$ROOT"

mkdir -p dist
case "$VERSION" in 25.*) ext=apk;; *) ext=ipk;; esac
find sdk/bin/packages -type f \( \
  -name "jarviswrt*.$ext" -o -name "dzawrt*.$ext" -o \
  -name "optimasi-starlink*.$ext" -o -name "luci-app-optimasi-starlink*.$ext" \) -exec cp -v {} dist/ \;
ls -lh dist
test "$(find dist -type f | wc -l)" -gt 0
for p in $pkgs; do ls dist/${p}*.$ext >/dev/null; done
cd dist && sha256sum * > SHA256SUMS.txt
{
  echo "## Download"
  echo
  echo "[Download Package OpenWrt $VERSION di Release ini](https://github.com/Wongkeren/DzaWrt-Builder-Package-OpenWrt/releases/tag/package-$VERSION)"
  echo
  echo "## Hasil build"
  echo
  echo "- Package OpenWrt $VERSION format .$ext, dibangun dengan SDK resmi OpenWrt $VERSION."
  echo "- Versi persis hasil deteksi otomatis saat Run: $VERSION (patch stabil terbaru resmi OpenWrt, sama seperti firmware-selector.openwrt.org; matrix workflow statis menyebut patch terbaru saat file workflow ditulis, 25.12.7/24.10.8, tetapi build ini memakai hasil deteksi $VERSION dan tag Release menyebut $VERSION). Minimum tidak pernah di bawah 25.12.7 / 24.10.8; deteksi gagal membuat build berhenti jelas."
  for f in *.$ext; do echo "- File: \`$f\` ($(du -h "$f" | cut -f1))"; done
  echo "- Tanggal build (UTC): $(date -u '+%Y-%m-%d %H:%M')"
  echo
  echo "## Update / isi"
  echo
  echo "- jarviswrt 2.9-r6, panel DzaWrt 1.2.9-r5, optimasi-starlink + luci-app-optimasi-starlink 1.0-r8 (semua berkredit pembuat DzaWrt)."
  echo "- jarviswrt 2.9-r6: pola mesin saja tanpa LuCI/ACL/rpcd/init dan saklar Remote manual bawaan OFF tidak berubah; kontrol layanan OpenClash/Tomato/Nikki/AdGuard Home/firewall/rpcd/uhttpd tetap."
  echo "- optimasi-starlink 1.0-r8: postinst/boot ringan pola resmi OpenWrt. Tidak ada restart layanan sinkron dan tidak ada panggilan ubus saat install/boot awal; apply saat boot dijadwalkan di latar berbatas waktu dan idempotent, jadi reboot dengan Saklar Utama ON tidak me-restart sqm/dnsmasq/network/firewall bila konfigurasi sudah persis. Saklar Utama OFF benar-benar membalikkan semua optimasi dan tidak menyentuh konfigurasi SQM/rute milik pengguna sendiri. DNS Cepat (Google + Quad9 paralel) tetap dilewati bila AdGuard Home aktif; fitur lain (SQM cake, rute dish siap bypass, MTU aman, pantau dish) tidak berubah, saklar utama bawaan OFF."
  echo "- Panel DzaWrt 1.2.9-r5: postinst/boot ringan pola resmi OpenWrt. Pemasangan Web UI dijadwalkan di latar berbatas waktu (image offline lewat uci-defaults boot pertama), tanpa find/chmod massal, tanpa restart/reload uhttpd/rpcd sinkron, dan tanpa panggilan ubus saat install/boot awal, jadi boot dan LuCI tidak tertahan. Sesudah pasang tunggu sekitar 10 detik lalu segarkan LuCI; panel di Status > DzaWrt. Tema panel tetap gelap Navy + LED Auto dan kartu/banner aplikasi LuCI lain mengikuti latar tema."
  echo "- Kompatibilitas: package noarch, isinya script dan konfigurasi, dapat dipasang di semua hardware/mesin yang didukung OpenWrt resmi selama versi OpenWrt cocok dan dependensi resmi tersedia. Yang membedakan hanya versi dan format: cabang 24.10 memakai .ipk, cabang 25.12 memakai .apk. Release ini khusus OpenWrt $VERSION persis; jangan dipasang di versi lain."
  echo "- Tiap run menerbitkan Release baru bertag unik; Release lama tetap tersimpan di GitHub; builder tidak pernah menghapus atau menimpa hasil apa pun, penghapusan hanya manual oleh pemilik repo."
  echo
  echo "## Syarat dan langkah pasang"
  echo
  echo "Syarat umum: OpenWrt $VERSION persis, router terhubung internet (dependensi resmi ikut terunduh), konfigurasi sudah dicadangkan."
  echo
  echo "1. Unggah file .$ext ke folder /tmp router (WinSCP atau LuCI System > Software > Upload Package)."
  if [ "$ext" = ipk ]; then
    echo "2. Di terminal SSH: opkg update && opkg install /tmp/*.ipk"
  else
    echo "2. Di terminal SSH: apk update && apk add --allow-untrusted /tmp/*.apk"
  fi
  echo "3. Segarkan LuCI."
  echo
  echo
  echo "JarvisWrt lokal: HP/PC satu jaringan dengan STB, alamat 192.168.1.1, tanpa Tailscale. JarvisWrt jauh: WAJIB Tailscale di STB dan HP/PC, login akun yang sama, STB online di daftar Tailscale; jangan buka port router ke internet. Langkah: pasang package (saklar Remote bawaan OFF) > di terminal STB ketik jarviswrt > nyalakan Remote > untuk jauh pasang Tailscale di STB, jalankan tailscale up, setujui link login, pasang Tailscale di HP/PC akun sama > catat alamat 100.x.x.x STB (tailscale ip -4) > isi alamat Lokal dan Jauh plus login SSH root di aplikasi JarvisWrt > uji lokal dulu, baru jauh."
  echo
  echo "Panel DzaWrt: dependensi luci-base, coreutils-base64, coreutils-mkfifo, coreutils-timeout, jsonfilter, curl terpasang otomatis; sesudah pasang, panel ada di menu Status LuCI."
  echo
  echo "Optimasi Starlink: pasang sepasang optimasi-starlink + luci-app-optimasi-starlink; dependensi sqm-scripts, kmod-sched-cake, ip, luci-base terpasang otomatis. Lalu LuCI > Services > Optimasi Starlink > nyalakan Saklar Utama > nyalakan fitur satu-satu dan sesuaikan kecepatan SQM dengan paket Starlink. DNS Cepat dilewati otomatis bila AdGuard Home aktif. Backend rpcd tetap dipaksa executable di dalam package (PKG_FILE_MODES + chmod postinst + gerbang staging), karena mode 644 dari checkout membuat rpcd melewati plugin dan LuCI menampilkan RPCError Object not found."
  echo
  echo "## Kelemahan / belum teruji"
  echo
  echo "- Package belum ditandatangani feed resmi; format .apk perlu --allow-untrusted."
  echo "- JarvisWrt terpasang dengan saklar Remote OFF; nyalakan manual dari menu jarviswrt."
  echo "- Optimasi Starlink belum terbukti di hardware Starlink asli (baru uji sandbox); kecepatan SQM wajib disesuaikan paket Starlink dan pantau dish hanya cek jangkauan 192.168.100.1, bukan telemetri resmi."
  echo "- Uji hardware package ini utamanya di cabang 24.10; cabang 25.12 belum uji hardware."
  echo
  echo "## SHA256"
  echo
  echo '```'
  cat SHA256SUMS.txt
  echo '```'
} > notes.md
# cwd masih dist/ (notes.md ditulis di sana), jadi version.txt wajib
# path absolut: workflow publish membaca dist/version.txt dari root repo.
printf '%s\n' "$VERSION" > "$ROOT/dist/version.txt"
echo "Selesai: dist berisi package $VERSION"
