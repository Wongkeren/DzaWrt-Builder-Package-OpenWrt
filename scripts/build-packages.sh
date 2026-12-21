#!/usr/bin/env bash
# Build package DzaWrt dengan SDK resmi OpenWrt.
# Usage: build-packages.sh <versi> <paket: semua|dzaparental|jarviswrt|dzawrt|optimasi-starlink>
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

cp -a openwrt/package-builder/dzaparental sdk/package/
cp -a openwrt/package-builder/luci-app-dzaparental sdk/package/
cp -a openwrt/package-builder/jarviswrt sdk/package/
cp -a openwrt/package-builder/dzawrt sdk/package/
cp -a openwrt/package-builder/optimasi-starlink sdk/package/
cp -a openwrt/package-builder/luci-app-optimasi-starlink sdk/package/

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
  dnsmasq-full nftables iptables-nft ip6tables-nft iptables-mod-filter \
  ca-bundle libustream-mbedtls ip jsonfilter

case "$SELECT" in
  semua) pkgs='dzaparental luci-app-dzaparental jarviswrt dzawrt optimasi-starlink luci-app-optimasi-starlink';;
  dzaparental) pkgs='dzaparental luci-app-dzaparental';;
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
  -name "dzaparental*.$ext" -o -name "luci-app-dzaparental*.$ext" -o \
  -name "jarviswrt*.$ext" -o -name "dzawrt*.$ext" -o \
  -name "optimasi-starlink*.$ext" -o -name "luci-app-optimasi-starlink*.$ext" \) -exec cp -v {} dist/ \;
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
  echo "- dzaparental 6.4 + LuCI, panel DzaWrt 1.2.9-r4, JarvisWrt 2.9-r3 engine-only (semua berkredit pembuat DzaWrt; aturan blocking sama seperti 5.2-r3, tidak diubah)."
  echo "- dzaparental 6.4: isolasi vs 5.2-r3 terbukti boot. Bukti hardware Farid 21-12-2026: fresh install 6.3 saklar OFF lalu reboot tetap gagal boot. Banding total ipk 6.3 vs 5.2-r3: konfigurasi bawaan identik, ACL/menu LuCI identik, 6.3 justru tanpa init/rc.d/uci-defaults/trigger; delta jalur boot tersisa hanya hotplug iface, plugin rpcd, dependensi socat/coreutils-timeout, dan sisa persisten pengarahan DNS utama 127.0.0.1#55353+noresolv era 5.5-6.2 di /etc/config/dhcp yang hidup melewati uninstall/fresh install. Perbaikan: hotplug lepas total dari netifd (badan detached, skrip keluar seketika, baca UCI berbatas waktu, netifd/boot tidak bisa digantung), dan postinst membersihkan sisa DNS persisten itu bila Saklar Utama mati (server 55353/538x dibuang, noresolv dihapus, kosong dikembalikan Google 8.8.8.8/8.8.4.4, hanya edit UCI tanpa restart dnsmasq/layanan lain). Aturan blokir tidak diubah. Uji sandbox 5 siklus reboot simulasi aman; uji hardware reboot menyusul."
  echo "- dzaparental 6.3: TANPA init boot sama sekali seperti JarvisWrt engine-only. Bukti hardware Farid 21-12-2026: fresh install 6.2 saklar OFF lalu reboot tetap stuck sesudah penanda procd ubus (Ethernet link down, ping/LuCI mati), padahal boot inert 6.0-6.2 sudah menunda semua pekerjaan. Audit init/postinst/uci-defaults: postinst lama menjalankan enable sehingga ada symlink rc.d S99 dan procd menjalankan start_service dzaparental di jalur boot (source common.sh + dz_sync_config sebelum cek inert + spawn boot-waiter), uci-defaults 99-dzaparental-migrate jalan di boot, dan trigger reload procd parental terdaftar sejak boot. Perbaikan: skrip layanan dipasang di /usr/lib/dzaparental/dzaparental (bukan /etc/init.d), tidak pernah di-enable, tidak ada rc.d, tidak ada uci-defaults (migrasi hanya postinst), tidak ada service_triggers/reload trigger procd, cek inert sebelum dz_sync_config, dan postinst membersihkan sisa boot versi lama (symlink rc.d, init lama, uci-defaults lama). Layanan hanya dijalankan sesudah sistem hidup: toggle LuCI/CLI, atau hotplug LAN ifup + boot-wait bila Saklar Utama nyala (filter resume hanya sesudah IP LAN/DHCP siap, DNS utama diarahkan 127.0.0.1#55353 sesudah itu); saklar mati hotplug LAN hanya satu baca UCI lalu keluar, boot benar-benar tanpa dzaparental. Aturan blokir tidak diubah (engine.sh dan sni.sh byte-identik). Uji sandbox 5 siklus reboot simulasi aman; uji hardware reboot menyusul."
  echo "- dzaparental 6.2: plugin rpcd ringan + migrasi boot diam + boot-wait inert. Foto HDMI Farid menunjukkan boot berhenti sesudah penanda procd ubus dengan Ethernet link down SEBELUM ubus (ping/LuCI mati), dzaparental START=99 jalan paling akhir. Perbaikan: jalur list plugin rpcd tidak lagi men-source common.sh (hanya jshn + JSON metode, common.sh di-source malas di jalur call), lock konfigurasi berbatas 10 detik, panggilan CLI status/log/apply berbatas waktu; migrasi keluar seketika tanpa source/tulis/commit bila sudah migrated dan konfigurasi lengkap; boot-wait tidak lagi memaksa menerapkan filter sesudah 300 detik bila LAN tidak naik, melainkan inert menunggu sampai IP LAN/DHCP benar-benar siap (filter langsung diterapkan begitu LAN naik), dan sinkron konfigurasi hanya sekali sebelum menunggu. Boot inert 6.0, set DNS sesudah LAN naik, dan mati normal 6.1 dipertahankan. Aturan blokir tidak diubah (engine.sh dan sni.sh byte-identik). Uji sandbox 5 siklus reboot simulasi aman; uji hardware reboot menyusul."
  echo "- dzaparental 6.1: off-paksa dihapus total (perintah Farid). Jalur mati (Saklar Utama mati/stop/reset/deteksi DNS loop/verifikasi) kini mati normal: hanya melepas tabel nft + SNI milik dzaparental sendiri dan mengembalikan DNS utama pengguna; instance proxy DoH internal/dnsmasq grup dihentikan procd secara normal, tidak ada pembunuhan proses yatim, dan https-dns-proxy/layanan lain tidak disentuh sama sekali. Boot inert 6.0 dan set DNS utama sesudah IP LAN/DHCP naik dipertahankan. Aturan blokir tidak diubah (sni.sh byte-identik; engine.sh hanya ganti nama pemanggilan jalur mati). Uji sandbox 5 siklus reboot simulasi aman; uji hardware reboot menyusul."
  echo "- dzaparental 6.0: boot inert total. Bukti hardware: install 5.9 belum aktif lalu reboot tetap gagal boot/ping mati. Audit postinst/init: init START=99 tetap menjalankan off-paksa saat boot walau Saklar Utama mati (nft delete, SNI clear iptables raw, kill proses, restore DNS utama commit dhcp + restart dnsmasq), dan konfigurasi aktif langsung memuat engine/nft/SNI/flush sebelum LAN/DHCP menetap. Sekarang start pertama sesudah boot tidak menyentuh nft/iptables/uci/dnsmasq/proses apa pun; pekerjaan ditunda boot-wait sampai IP LAN naik + DHCP/DNS utama siap (baru filter diterapkan atau sisa DNS lama dibersihkan, batas tunggu 300 detik). Install saat Saklar Utama mati tidak lagi memulai layanan sama sekali. Migrasi tidak me-restart uhttpd/cron/firewall selama masa boot. DNS utama router diarahkan ke 127.0.0.1#55353 hanya sesudah IP LAN/DHCP naik dan filter jalan (server pengguna disimpan dan dikembalikan saat saklar mati); klien terfilter lewat dnsmasq grup upstream DoH internal 55353+. Aturan blokir tidak diubah (engine.sh dan sni.sh byte-identik). Uji sandbox 5 siklus reboot simulasi aman; uji hardware reboot menyusul."
  echo "- dzaparental 5.9: DNS utama router TIDAK lagi diarahkan ke 127.0.0.1#55353. Bukti hardware: pasang aman tanpa set DNS, sesudah DNS utama diganti 127.0.0.1#55353 + noresolv (5.5-5.8) reboot gagal boot berulang (ping mati). Pengarahan itu dihapus total dari kode; klien LAN tetap terfilter penuh karena nft mengarahkan DNS klien ke dnsmasq grup dzaparental yang upstream-nya proxy DoH internal 55353+. DNS utama router (tab Forwards) tetap pilihan pengguna dan tidak disentuh saat start/stop/restart, jadi tidak ada commit dhcp/restart dnsmasq berantai saat boot. Sisa pengarahan versi lama dibersihkan sekali saat start (cadangan pengguna dikembalikan, noresolv buatan dzaparental dihapus; sudah bersih = tidak commit/restart). Aturan blokir tidak diubah (engine.sh dan sni.sh byte-identik). Uji sandbox 5 siklus reboot simulasi aman; uji hardware reboot menyusul."
  echo "- dzaparental 5.8: audit total loop boot. Di 5.6 STB kembali seperti gagal boot sesudah reboot (ping mati) padahal trigger network/firewall dan sentuhan https-dns-proxy sudah dibuang di 5.4. Jalur restart berantai yang tersisa diputus semua: (1) restart dnsmasq utama tidak lagi sinkron di dalam start/stop dzaparental — dulu tiap restart dzaparental mengembalikan lalu memasang lagi DNS utama dengan dua commit dhcp + dua restart dnsmasq di dalam start_service; kini dijadwalkan tertunda dan digabung jadi satu restart sesudah keadaan menetap, dan cadangan DNS pengguna tidak lagi dihapus di tengah restart. (2) Reload trigger procd diabaikan selama masa tenang boot 180 detik, bila hash konfigurasi sama dengan yang sudah diterapkan, bila worker apply yang me-restart (satu toggle LuCI tidak lagi dua restart beradu), dan 60 detik sesudah start terakhir; edit UCI manual + commit sesudah boot tetap me-restart. (3) Deteksi loop DNS runtime kini berlatch dan menghentikan layanan betulan sekali, bukan membunuh instance procd tiap menit lalu di-respawn procd tanpa henti; watchdog DoH hanya membunuh instance port yang hilang. (4) Masa tenang boot 180 detik untuk hotplug ifup, unduh daftar otomatis, restart sesudah unduh daftar, dan flush conntrack global. (5) Engine berbatas waktu keras 120 detik di dalam start_service (dependensi coreutils-timeout) dan respawn instance procd diberi jeda 10 detik. (6) Migrasi satu commit parental saja dan restart uhttpd/cron/firewall warisan ditunda di latar. Aturan blokir tidak diubah (engine.sh dan sni.sh byte-identik)."
  echo "- dzaparental 5.7: install tidak lagi mematikan ubus. Postinst luci-app-dzaparental sebelumnya me-restart rpcd dan sesudah tiap install ubus mati total (LuCI Unable to establish ubus connection) sampai reboot; kini rpcd cukup di-reload (SIGHUP) agar plugin dzaparental terdaftar tanpa memutus ubus/sesi LuCI, jadi sesudah install cukup segarkan LuCI, tanpa reboot. Aturan blokir tidak diubah."
  echo "- dzaparental 5.6: perbaikan guard DNS — rentang port DoH internal dzaparental sendiri 55353-55379 kini dikenali dari rentangnya, tidak bergantung doh.list. Di 5.4 guard runtime salah menganggap upstream sendiri 55353-55355 sebagai DNS lokal lain (rawan loop) lalu membatalkan aman (off paksa) sehingga nft/SNI tidak aktif. Proses proxy sendiri dikenali dari pola socat UDP4-LISTEN (proxy exec menjadi socat, pola lama tidak pernah cocok) di guard, watchdog, dan status. Port internal yang direbut layanan lain tetap dibatalkan; DNS utama tetap diarahkan ke 127.0.0.1#55353 saat nyala. Aturan blokir tidak diubah."
  echo "- dzaparental 5.5: saat Saklar Utama nyala dan proxy DoH internal jalan, DNS utama router (dnsmasq utama, tab Forwards LuCI) diarahkan ke dzaparental 127.0.0.1#55353 dengan noresolv; server DNS utama pilihan pengguna sebelumnya disimpan sekali dan dikembalikan persis saat saklar mati, tanpa noresolv tersisa. Pemasangan idempoten (sudah persis = tidak commit/restart) agar tidak memicu loop boot. Mode plain/default tanpa DoH tidak diarahkan ke port mati. Aturan blokir tidak diubah."
  echo "- dzaparental 5.4: proxy DoH internal milik dzaparental sendiri (socat+curl, port 55353+, POST application/dns-message, bootstrap tanpa DNS router) menggantikan paket https-dns-proxy. dzaparental tidak lagi menyentuh layanan https-dns-proxy sama sekali (tidak stop/disable/delete/commit/membunuh prosesnya) dan trigger reload procd hanya parental (bukan network/firewall), memutus loop boot r8-r9/5.3 yang membuat STB seperti gagal boot. Saat saklar dimatikan opsi noresolv dihapus total dan DNS utama kembali bawaan WAN/router; saat nyala upstream grup 127.0.0.1#55353. Paket https-dns-proxy boleh dicopot sesudah 5.4 terpasang. Deteksi loop/bentrok DNS r9 dan off-paksa r8 dipertahankan. Aturan blokir tidak diubah."
  echo "- dzaparental 5.3: perbaikan loop boot procd (digantikan 5.4)."
  echo "- dzaparental 5.2-r9: deteksi loop/bentrok DNS — upstream yang menunjuk DNS lokal lain (Nikki 1053/OpenClash 7874/proxy asing), dnsmasq grup parental sendiri (5401+), port DoH/grup yang direbut layanan lain, atau DNS utama yang rantainya menunjuk balik langsung dibatalkan dulu agar query tidak muter sampai hang; bila upstream aman masih ada filter lanjut, bila tidak ada penerapan dibatalkan aman (off paksa, internet tetap hidup, alasan tampil di dashboard/log). Cek yang sama berjalan tiap menit untuk perubahan sesudah parental jalan. Aturan blokir tidak diubah."
  echo "- dzaparental 5.2-r8: Saklar Utama mati = off paksa seketika (service berhenti tanpa instance, tabel nft parental + jeda dihapus, SNI dibersihkan, https-dns-proxy dan dnsmasq grup dimatikan, DNS utama router yang menunjuk 127.0.0.1#538x dikembalikan ke bawaan WAN); DNS anti-nyangkut (upstream DoH kini punya cadangan IP plain penyedia yang sama dengan strict-order, DoH dicoba dulu dan plain hanya bila DoH gagal; watchdog tiap menit memulai ulang instance proxy yang portnya tidak mendengar; layanan https-dns-proxy bawaan tidak lagi merebut port 5380/menulis DNS utama); log dashboard di-cache selama berkas log tidak berubah dan antre parse dibatasi 30 detik. Aturan blokir tidak diubah."
  echo "- dzaparental 5.2-r7: parser log dashboard diperbaiki (semua varian baris dnsmasq terbaca, agregasi streaming, baris terkirim dibatasi 4000 gabungan terbaru, total/diblokir/top dari seluruh log) dan anti-hang — hasil parse log di-cache 30 detik, parse hanya satu yang jalan dengan prioritas CPU rendah, log query dibatasi 16 MB per berkas, aturan nft dimuat terakhir saat restart agar DNS tidak diarahkan ke dnsmasq grup yang belum jalan, resolve statis berbatas waktu keras, dan engine gagal kembali ke DNS bawaan router."
  echo "- Panel DzaWrt 1.2.9-r4 + Optimasi Starlink 1.0-r3: install tanpa reboot. Postinst luci-app-optimasi-starlink sebelumnya me-restart rpcd dan jalur panel dzawrt punya cadangan restart rpcd bila reload gagal; restart rpcd dari postinst terbukti di hardware 24.10.8 mematikan ubus total sesudah install (LuCI Unable to establish ubus connection) sampai reboot. Kini keduanya hanya me-reload rpcd (SIGHUP, plus SIGHUP langsung bila objek optimasi-starlink belum terdaftar) agar plugin/ACL terdaftar tanpa memutus ubus/sesi LuCI; sesudah install cukup segarkan LuCI. Tema panel tetap gelap Navy + LED Auto dan kartu/banner aplikasi LuCI lain mengikuti background tema."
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
  echo "Sesudah dzaparental 6.4 terpasang, paket https-dns-proxy lama boleh dicopot: opkg remove https-dns-proxy (24.10.8) atau apk del https-dns-proxy (25.12.6). Jangan copot sebelum 6.4 terpasang bila versi lama masih dipakai."
  echo "dzaparental: pasang selalu sepasang dengan luci-app-dzaparental. Dependensi wajib: dnsmasq-full (ganti dnsmasq biasa), socat, nftables, iptables-nft, ip6tables-nft, iptables-mod-filter, conntrack, coreutils-sha256sum, coreutils-timeout, ca-bundle, libustream-mbedtls, curl, ip, flock, luci-base; semua terpasang otomatis bila internet jalan. Lalu LuCI > Services > dzaparental > nyalakan saklar utama > tunggu daftar blokir terunduh > atur per perangkat."
  echo
  echo "JarvisWrt lokal: HP/PC satu jaringan dengan STB, alamat 192.168.1.1, tanpa Tailscale. JarvisWrt jauh: WAJIB Tailscale di STB dan HP/PC, login akun yang sama, STB online di daftar Tailscale; jangan buka port router ke internet. Langkah: pasang package (switch Remote bawaan OFF) > di terminal STB ketik jarviswrt > nyalakan Remote > untuk jauh pasang Tailscale di STB, jalankan tailscale up, setujui link login, pasang Tailscale di HP/PC akun sama > catat alamat 100.x.x.x STB (tailscale ip -4) > isi alamat Lokal dan Jauh plus login SSH root di aplikasi JarvisWrt > uji lokal dulu, baru jauh."
  echo
  echo "Panel DzaWrt: dependensi luci-base, coreutils-base64, coreutils-mkfifo, coreutils-timeout, jsonfilter, curl terpasang otomatis; sesudah pasang, panel ada di menu Status LuCI."
  echo
  echo "## Kelemahan / belum teruji"
  echo
  echo "- Package belum ditandatangani feed resmi; format .apk perlu --allow-untrusted."
  echo "- dzaparental 6.4 tanpa init boot/rc.d/uci-defaults/trigger reload procd (layanan manual /usr/lib/dzaparental/dzaparental, resume hanya hotplug LAN ifup + boot-wait bila saklar nyala dan LAN/DHCP siap, postinst bersihkan sisa boot lama; fresh install 6.2 saklar OFF terbukti gagal boot di hardware) di atas 6.2 plugin rpcd ringan (list tanpa common.sh, lock/CLI berbatas waktu), migrasi boot diam total, boot-wait inert tanpa batas paksa sampai LAN siap; 6.1 menghapus off-paksa (mati normal tanpa membunuh proses, https-dns-proxy tidak disentuh) di atas 6.0 boot inert (start pertama sesudah boot tanpa sentuhan nft/iptables/uci/dnsmasq, filter sesudah IP LAN/DHCP siap, install saklar mati tanpa start layanan; install 5.9 belum aktif terbukti gagal boot di hardware) di atas 5.9 menghapus pengarahan DNS utama ke 127.0.0.1#55353 (terbukti di hardware membuat reboot gagal boot; klien tetap terfilter lewat dnsmasq grup) di atas 5.8 audit total loop boot (restart dnsmasq tertunda tergabung, guard reload trigger masa tenang boot/hash/worker apply, latch deteksi loop runtime, masa tenang hotplug/unduh/flush, engine berbatas waktu) di atas 5.7 memperbaiki install tanpa reboot (rpcd reload, bukan restart) di atas 5.6 yang memperbaiki guard port DoH internal sendiri dan 5.5 mengarahkan DNS utama ke 127.0.0.1#55353 saat nyala dan mengembalikannya saat mati; 5.4 mengganti https-dns-proxy dengan proxy DoH internal dan memutus loop boot procd di atas 5.2-r9 (deteksi loop/bentrok DNS) dan r8 (off-paksa Saklar Utama, ketahanan DNS/DoH, cache log dashboard) dan r7 (parser log + anti-hang) dari 5.2-r3 yang terbukti di 24.10.8; aturan blokir tidak diubah; 6.4 teruji sandbox 5 siklus reboot simulasi, uji hardware reboot menyusul (5.5-5.8 terbukti gagal boot sesudah DNS utama diarahkan ke 127.0.0.1#55353 dan 5.9 install belum aktif terbukti gagal boot di hardware); 25.12.6 belum uji hardware. Log query dibatasi 16 MB per berkas (baris terakhir dipertahankan) agar dashboard tidak membebani CPU."
  echo "- Batasan dzaparental: aplikasi VPN, DoH tidak dikenal, dan ECH dapat melewati sebagian lapisan blokir."
  echo "- JarvisWrt terpasang dengan switch Remote OFF; nyalakan manual dari menu jarviswrt."
  echo
  echo "## SHA256"
  echo
  echo '```'
  cat SHA256SUMS.txt
  echo '```'
} > notes.md
echo "Selesai: dist berisi package $VERSION"
