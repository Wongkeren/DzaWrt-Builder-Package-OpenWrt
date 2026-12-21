#!/usr/bin/env bash
# Build package DzaWrt dengan SDK resmi OpenWrt.
# Usage: build-packages.sh <versi> <paket: semua|control-manager|jarviswrt|dzawrt|optimasi-starlink>
#
# Perbaikan kegagalan run pertama (2026-12-20):
# - Dependensi dari feed packages/luci (curl, conntrack, coreutils-*,
#   socat, luci-base, ...) wajib di-feeds-install dulu;
#   tanpa itu compile berhenti exit 2 karena dependensi tidak ada.
# - Paket wajib dipilih di .config (CONFIG_PACKAGE_*=m) sebelum compile.
# - Prasyarat host SDK dipasang via apt.
set -euo pipefail
VERSION="${1:?versi wajib}"; SELECT="${2:-semua}"
case "$VERSION" in
  24.10.8|25.12.6) ;;
  *) echo "Versi tidak didukung: $VERSION (hanya 24.10.8 .ipk dan 25.12.6 .apk)"; exit 1;;
esac
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
umask 022

# Ulangi tahap jaringan yang sesekali gagal sesaat (apt/unduhan/clone feed);
# kegagalan tahap awal jaringan bukan kegagalan compile package.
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
cp -a openwrt/package-builder/control-manager sdk/package/
cp -a openwrt/package-builder/luci-app-control-manager sdk/package/

cd sdk
# Feed base bawaan SDK dapat memakai src-git-full branch bergerak
# (clone penuh ratusan MB, lambat dan rawan putus). Pin ke tag rilis
# persis versi SDK dan clone dangkal: bahan sama, jauh lebih ringan.
if grep -q '^src-git-full base ' feeds.conf.default; then
  sed -i "s|^src-git-full base .*|src-git base https://git.openwrt.org/openwrt/openwrt.git;v${VERSION}|" feeds.conf.default
  echo "Feed base dipin ke tag v${VERSION} (clone dangkal)"
fi
grep '^src-git.* base ' feeds.conf.default || true
echo "=== feeds update ==="
retry ./scripts/feeds update base luci packages
# Semua dependensi feed yang dinyatakan Makefile DzaWrt.
# SDK segar hanya berisi kernel/toolchain: dependensi base
# (dnsmasq-full, nftables, iptables-*, ca-bundle, ip, jsonfilter, ...)
# ada di feed base, jadi feed base wajib ikut di-update dan di-install.
retry ./scripts/feeds install \
  luci-base socat curl conntrack sqm-scripts \
  coreutils-sha256sum coreutils-base64 coreutils-mkfifo \
  coreutils-timeout flock \
  dnsmasq-full nftables https-dns-proxy iptables-nft ip6tables-nft iptables-mod-filter \
  ca-bundle libustream-mbedtls ip jsonfilter

case "$SELECT" in
  semua) pkgs='control-manager luci-app-control-manager jarviswrt dzawrt optimasi-starlink luci-app-optimasi-starlink';;
  control-manager) pkgs='control-manager luci-app-control-manager';;
  jarviswrt) pkgs='jarviswrt';;
  dzawrt) pkgs='dzawrt';;
  optimasi-starlink) pkgs='optimasi-starlink luci-app-optimasi-starlink';;
  *) echo "Pilihan paket tidak dikenal: $SELECT"; exit 1;;
esac
for p in $pkgs; do echo "CONFIG_PACKAGE_${p}=m" >> .config; done
umask 022
make defconfig
for p in $pkgs; do grep -q "^CONFIG_PACKAGE_${p}=m" .config || { echo "Paket $p tidak terpilih di .config, dependensi belum lengkap"; exit 1; }; done
# Unduhan sumber dependensi dapat rapuh (sebagian mirror sudah 404,
# tinggal CDN OpenWrt), jadi unduh dulu paralel dengan pengulangan,
# lalu compile diulangi bila gagal sesaat.
# Compile tetap satu thread: compile paralel dapat menabrak race
# bzip2 (libbz2.so kehilangan objek huffman).
JOBS="$(nproc 2>/dev/null || echo 2)"
echo "=== unduh sumber dependensi (paralel $JOBS) ==="
retry make download -j"$JOBS" V=s
for p in $pkgs; do
  echo "=== compile $p ==="
  retry make "package/$p/compile" V=s
done
cd "$ROOT"

mkdir -p dist
if [ "$VERSION" = '25.12.6' ]; then ext=apk; else ext=ipk; fi
find sdk/bin/packages -type f \( \
  -name "jarviswrt*.$ext" -o -name "dzawrt*.$ext" -o \
  -name "optimasi-starlink*.$ext" -o -name "luci-app-optimasi-starlink*.$ext" -o \
  -name "control-manager*.$ext" -o -name "luci-app-control-manager*.$ext" \) -exec cp -v {} dist/ \;
ls -lh dist
test "$(find dist -type f | wc -l)" -gt 0
for p in $pkgs; do ls dist/${p}*.$ext >/dev/null; done
cd dist && sha256sum * > SHA256SUMS.txt
{
  echo "## Download"
  echo
  echo "[Download Package OpenWrt $VERSION di Release ini](https://github.com/Wongkeren/DzaWrt-Builder-Package-OpenWrt/releases/tag/latest-package-$VERSION)"
  echo
  echo "## Hasil build"
  echo
  echo "- Package OpenWrt $VERSION format .$ext, dibangun dengan SDK resmi OpenWrt $VERSION."
  for f in *.$ext; do echo "- File: \`$f\` ($(du -h "$f" | cut -f1))"; done
  echo "- Tanggal build (UTC): $(date -u '+%Y-%m-%d %H:%M')"
  echo
  echo "## Update / isi"
  echo
  echo "- Control Manager (control-manager + luci-app-control-manager) 1.0-r1 BARU, jarviswrt 2.9-r5, panel DzaWrt 1.2.9-r4, optimasi-starlink + luci-app-optimasi-starlink 1.0-r5 (semua berkredit pembuat DzaWrt)."
  echo "- Control Manager 1.0-r1: penyaring DNS ringan model baru tanpa init boot. Dashboard (total query, diblokir, persen, rata-rata proses, top domain/perangkat, grafik jam), Query Log detail dengan filter/sort, Filters satu tempat (blocklist GitHub AdGuard DNS filter/HaGeZi Light/StevenBlack, whitelist selalu menang, custom rules ||domain^ dan @@||domain^, DNS rewrites, interval update), daftar Web Porn tertanam, blokir per perangkat per kategori (Anti Iklan, Web Porn, Sosmed, Streaming, YouTube, TikTok, WhatsApp, Games, E-Wallet) + jadwal blokir + whitelist/upstream per perangkat, pengaturan DNS (upstream DoH/plain preset Cloudflare/Google/Quad9, bootstrap, fallback, cache, parallel, mode blokir 0.0.0.0/NXDOMAIN, safe search). Tanpa daemon DNS baru: dnsmasq grup per profil + nft redirect + DoH instance sendiri. Saklar bawaan OFF = install dan reboot diam total; layanan hanya jalan manual dari LuCI/CLI, resume sesudah reboot lewat hotplug LAN sesudah IP LAN siap; DNS utama router tidak disentuh; master OFF melepas filter dan internet langsung normal. Boot-safety berlapis: watchdog fail-open, deteksi bentrok/loop DNS lokal lain batal aman, apply atomik dengan rollback. Anti-bypass DoH/DoT/ECH canary, SNI filter opsional, statistik per perangkat, ekspor/impor + backup otomatis, verifikasi update anti-anjlok."
  echo "- jarviswrt 2.9-r5: deteksi dan kontrol Control Manager (svc_controlmanager restart/enable/disable via CLI start/stop/apply, status services + path menu LuCI); pola engine-only tanpa LuCI/ACL/rpcd/init dan saklar Remote manual bawaan OFF tidak berubah. Sebelumnya 2.9-r4: status agen disederhanakan; pola engine-only tanpa LuCI/ACL/rpcd/init dan saklar Remote manual bawaan OFF tidak berubah."
  echo "- optimasi-starlink 1.0-r5: DNS Cepat (Google + Quad9 paralel) dilewati bila AdGuard Home atau Control Manager aktif; fitur lain (SQM cake, rute dish siap bypass, MTU aman, pantau dish) tidak berubah, master bawaan OFF."
  echo "- Panel DzaWrt 1.2.9-r4: install tanpa reboot. Postinst luci-app-optimasi-starlink sebelumnya me-restart rpcd dan jalur panel dzawrt punya cadangan restart rpcd bila reload gagal; restart rpcd dari postinst terbukti di hardware 24.10.8 mematikan ubus total sesudah install (LuCI Unable to establish ubus connection) sampai reboot. Kini keduanya hanya me-reload rpcd (SIGHUP, plus SIGHUP langsung bila objek optimasi-starlink belum terdaftar) agar plugin/ACL terdaftar tanpa memutus ubus/sesi LuCI; sesudah install cukup segarkan LuCI. Tema panel tetap gelap Navy + LED Auto dan kartu/banner aplikasi LuCI lain mengikuti background tema."
  echo "- Kompatibilitas: package noarch, isinya script dan konfigurasi, dapat dipasang di semua hardware/mesin yang didukung OpenWrt resmi selama versi OpenWrt cocok dan dependensi resmi tersedia. Yang membedakan hanya versi dan format: 24.10.8 memakai .ipk, 25.12.6 memakai .apk. Release ini khusus OpenWrt $VERSION; jangan dipasang di versi lain."
  echo "- Release ini menggantikan package sebelumnya pada tag yang sama."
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
  echo "JarvisWrt lokal: HP/PC satu jaringan dengan STB, alamat 192.168.1.1, tanpa Tailscale. JarvisWrt jauh: WAJIB Tailscale di STB dan HP/PC, login akun yang sama, STB online di daftar Tailscale; jangan buka port router ke internet. Langkah: pasang package (switch Remote bawaan OFF) > di terminal STB ketik jarviswrt > nyalakan Remote > untuk jauh pasang Tailscale di STB, jalankan tailscale up, setujui link login, pasang Tailscale di HP/PC akun sama > catat alamat 100.x.x.x STB (tailscale ip -4) > isi alamat Lokal dan Jauh plus login SSH root di aplikasi JarvisWrt > uji lokal dulu, baru jauh."
  echo
  echo "Panel DzaWrt: dependensi luci-base, coreutils-base64, coreutils-mkfifo, coreutils-timeout, jsonfilter, curl terpasang otomatis; sesudah pasang, panel ada di menu Status LuCI."
  echo
  echo "Control Manager: pasang sepasang control-manager + luci-app-control-manager; dependensi dnsmasq-full, nftables, https-dns-proxy, curl, ca-bundle, jsonfilter terpasang otomatis. Langkah aman berurutan: 1) pasang package dengan saklar tetap OFF, 2) reboot, pastikan router boot normal dan LuCI bisa dibuka, 3) LuCI > Services > Control Manager > nyalakan saklar utama, cek dashboard dan Query Log, 4) atur Perangkat/Filters/DNS sesuai kebutuhan, 5) matikan saklar kapan saja untuk kembali normal. CLI: controlmanager status|start|stop|apply|update|log|healthcheck|export|import|backup."
  echo
  echo "Optimasi Starlink: pasang sepasang optimasi-starlink + luci-app-optimasi-starlink; dependensi sqm-scripts, kmod-sched-cake, ip, luci-base terpasang otomatis. Lalu LuCI > Services > Optimasi Starlink > nyalakan Saklar Utama > nyalakan fitur satu-satu dan sesuaikan kecepatan SQM dengan paket Starlink. DNS Cepat dilewati otomatis bila AdGuard Home/Control Manager aktif."
  echo
  echo "## Kelemahan / belum teruji"
  echo
  echo "- Package belum ditandatangani feed resmi; format .apk perlu --allow-untrusted."
  echo "- JarvisWrt terpasang dengan switch Remote OFF; nyalakan manual dari menu jarviswrt."
  echo "- Control Manager 1.0 model baru: baru uji sandbox (parser daftar, whitelist menang, profil per perangkat, jadwal, master OFF bersih, 5 siklus reboot simulasi, log 1 juta baris), BELUM terbukti di hardware. Uji bertahap: install OFF lalu reboot; nyalakan lalu reboot dan cek filter aktif; matikan dan cek internet jalan. Batas: aplikasi VPN/DoH pribadi di perangkat bisa melewati filter DNS; mode blokir REFUSED tidak didukung mesin dnsmasq grup; rata-rata proses adalah perkiraan dari resolusi log detik."
  echo "- Optimasi Starlink belum terbukti di hardware Starlink asli (baru uji sandbox); kecepatan SQM wajib disesuaikan paket Starlink dan pantau dish hanya cek jangkauan 192.168.100.1, bukan telemetri resmi."
  echo "- Uji hardware package ini utamanya di 24.10.8; 25.12.6 belum uji hardware."
  echo
  echo "## SHA256"
  echo
  echo '```'
  cat SHA256SUMS.txt
  echo '```'
} > notes.md
echo "Selesai: dist berisi package $VERSION"
