# DzaWrt Builder Package OpenWrt

Builder package OpenWrt profesional, dikembangkan dan dikelola secara mandiri oleh **DzaWrt** — spesialis OpenWrt, parental control, dan manajemen router rumahan.

Setiap package dibangun per versi OpenWrt yang benar dengan SDK resmi, format tidak dicampur, dan hasil siap unduh dari Release terbaru per versi.

## Keahlian

- Pengembangan package OpenWrt gaya resmi (engine + aplikasi LuCI)
- Parental control per perangkat: pemblokiran DNS, SNI, dan QUIC
- Remote manajemen router lokal dan jarak jauh
- Build multi-versi: OpenWrt 24.10.8 (.ipk) dan 25.12.6 (.apk)
- Otomasi build dan rilis yang rapi dan dapat diulang

## Package yang dibangun

Semua package dibuat oleh **DzaWrt** — kredit pembuat tercantum di metadata, deskripsi, dan tampilan/menu tiap package.

- **dzaparental 6.4 + luci-app-dzaparental** — parental control DzaWrt. Selalu dipasang sepasang. Aturan per perangkat menang atas aturan global, whitelist menang di semua lapisan, dilengkapi menu Game untuk performa. DNS utama router diarahkan ke `127.0.0.1#55353` hanya sesudah IP LAN/DHCP naik dan filter jalan — pengarahan di tengah boot (5.5-5.8) terbukti membuat reboot gagal boot, jadi sejak 6.0 menunggu LAN siap dulu; server pengguna disimpan dan dikembalikan saat saklar mati. Klien LAN tetap terfilter lewat dnsmasq grup dzaparental yang upstream-nya proxy DoH internal `55353+`; sisa pengarahan versi lama dibersihkan sesudah LAN/DHCP siap. Off-paksa dihapus di 6.1: saklar mati/stop hanya melepas nft/SNI milik sendiri dan mengembalikan DNS utama, instance dihentikan procd normal, tanpa membunuh proses dan tanpa menyentuh https-dns-proxy. Boot inert: start pertama sesudah boot tidak menyentuh nft/iptables/uci/dnsmasq; filter diterapkan hanya sesudah IP LAN naik + DHCP siap, dan install saat saklar mati tidak memulai layanan. Sejak 6.3 TANPA init boot sama sekali seperti JarvisWrt engine-only (bukti hardware: fresh install 6.2 saklar OFF reboot tetap stuck sesudah procd ubus): skrip layanan di /usr/lib/dzaparental/dzaparental, bukan /etc/init.d, tidak di-enable, tidak ada rc.d/uci-defaults/trigger reload procd, postinst membersihkan sisa boot versi lama; filter resume sesudah reboot hanya lewat hotplug LAN ifup + boot-wait bila Saklar Utama nyala dan LAN/DHCP siap, saklar mati hotplug hanya satu baca UCI lalu keluar. Plugin rpcd ringan 6.2 (list tanpa common.sh, lock/CLI berbatas waktu) dipertahankan. Sejak 6.4 hotplug lepas total dari netifd (detached, keluar seketika) dan postinst membersihkan sisa persisten DNS utama 127.0.0.1#55353+noresolv era 5.5-6.2 bila saklar mati (fresh install 6.3 saklar OFF terbukti tetap gagal boot di hardware; banding total vs 5.2-r3 menyisakan delta itu).
- **jarviswrt 2.9-r3** — engine remote OpenWrt lokal/jauh. Remote manual dengan bawaan OFF, sengaja tanpa menu LuCI/ACL/rpcd/init agar boot perangkat tetap aman.
- **dzawrt 1.2.9-r4** — panel DzaWrt.

## Versi dan format

| OpenWrt | Format | Release |
|---|---|---|
| 24.10.8 | .ipk | latest-package-24.10.8 |
| 25.12.6 | .apk | latest-package-25.12.6 |

Build memakai SDK resmi OpenWrt armsr/armv8 per versi. Pilihan paket: semua / dzaparental / jarviswrt / dzawrt / optimasi-starlink.

## Kompatibilitas hardware

Package DzaWrt bersifat **noarch** (`PKGARCH:=all`): isinya script dan file konfigurasi, bukan binary khusus prosesor. Karena itu package yang sama dapat dipasang di **semua hardware/mesin yang didukung OpenWrt resmi** — router, STB, mini PC, maupun perangkat lain — selama versi OpenWrt-nya cocok dan dependensi resminya tersedia di perangkat tersebut.

Yang membedakan hanya **versi OpenWrt dan format package-nya**, bukan hardware-nya:

- OpenWrt **24.10.8** memakai format **.ipk**.
- OpenWrt **25.12.6** memakai format **.apk**.

Jadi pilih Release sesuai versi OpenWrt perangkat Anda, bukan sesuai merek atau tipe hardware-nya. Jangan memasang .ipk di OpenWrt 25, dan jangan memasang .apk di OpenWrt 24.

Release per versi ini terhubung ke **Builder STB HG680P**: saat firmware STB dibangun, package terbaru dari Release versi yang sama otomatis tertanam ke image dan terpasang saat boot pertama. Urutan yang benar: jalankan Builder Package dulu sampai Release terbit, baru jalankan Builder STB.

## Syarat dan langkah pasang (pemula)

Syarat umum, urut dari awal:

1. Router/STB sudah menjalankan OpenWrt resmi 24.10.8 atau 25.12.6. Cek versi di LuCI halaman Status.
2. Unduh package dari Release yang versinya sama persis dengan OpenWrt Anda (.ipk untuk 24.10.8, .apk untuk 25.12.6).
3. Router terhubung internet saat pasang, supaya dependensi resmi ikut terunduh.
4. Cadangkan konfigurasi dulu: LuCI → System → Backup / Flash Firmware → Generate archive.
5. Unggah file package ke folder `/tmp` router (WinSCP, atau LuCI → System → Software → Upload Package).
6. Pasang lewat terminal SSH. OpenWrt 24.10.8: `opkg update && opkg install /tmp/*.ipk`. OpenWrt 25.12.6: `apk update && apk add --allow-untrusted /tmp/*.apk`.
7. Segarkan halaman LuCI. Selesai.

### dzaparental (parental control)

Syarat: pasang selalu sepasang `dzaparental` + `luci-app-dzaparental`. Dependensi resmi yang wajib ikut terpasang otomatis: dnsmasq-full, socat, nftables, iptables-nft, ip6tables-nft, iptables-mod-filter, conntrack, coreutils-sha256sum, coreutils-timeout, ca-bundle, libustream-mbedtls, curl, ip, flock, luci-base. Bila dnsmasq biasa masih terpasang, ganti dengan dnsmasq-full (keduanya tidak bisa bersamaan). Sejak 5.4 DoH dilayani proxy internal dzaparental sendiri; paket https-dns-proxy tidak diperlukan lagi dan boleh dicopot sesudah 5.4 terpasang (`opkg remove https-dns-proxy` / `apk del https-dns-proxy`).

Langkah: pasang pasangan package seperti langkah umum di atas → buka LuCI → Services → dzaparental → nyalakan saklar utama → tunggu daftar blokir terunduh → atur aturan per perangkat. Saklar utama mati berarti dzaparental benar-benar mati.

### JarvisWrt (remote lokal dan jauh)

Syarat lokal (di rumah, tanpa Tailscale): HP/PC dan STB satu jaringan, alamat STB misalnya 192.168.1.1, login SSH root STB diketahui.

Syarat jauh (dari luar rumah): wajib pasang **Tailscale** di STB dan di HP/PC, login akun Tailscale yang sama di keduanya, dan STB terlihat online di daftar perangkat Tailscale. Tanpa Tailscale, mode jauh tidak bisa dipakai; jangan membuka port router ke internet sebagai pengganti.

Langkah berurutan:

1. Pasang package `jarviswrt` seperti langkah umum. Switch Remote bawaan OFF, ini normal dan aman untuk boot.
2. Di terminal STB ketik `jarviswrt`, pilih menu nyalakan Remote.
3. Untuk jauh: pasang Tailscale di STB (`opkg install tailscale` atau `apk add tailscale`), jalankan `tailscale up`, buka link login yang muncul, setujui. Pasang aplikasi Tailscale di HP/PC, login akun yang sama, nyalakan.
4. Catat alamat Tailscale STB (bentuknya 100.x.x.x) dari aplikasi Tailscale atau perintah `tailscale ip -4` di STB.
5. Di aplikasi JarvisWrt HP/PC isi alamat Lokal 192.168.1.1 dan alamat Jauh 100.x.x.x STB, user root, password SSH STB. Kunci agen tersinkron otomatis.
6. Uji lokal dulu di rumah, baru uji jauh dari jaringan lain. Reboot/poweroff selalu minta konfirmasi.

### Panel DzaWrt

Syarat: luci-base, coreutils-base64, coreutils-mkfifo, coreutils-timeout, jsonfilter, curl (terpasang otomatis sebagai dependensi).

Langkah: pasang package `dzawrt` seperti langkah umum → segarkan LuCI → panel muncul di menu Status.

## Cara pakai

1. Buka tab **Actions** → **Builder Package OpenWrt** → **Run workflow**.
2. Pilih paket yang ingin dibangun.
3. Unduh hasil dari **Releases** sesuai versi OpenWrt router Anda.
4. Pasang package sesuai format versi Anda. Pasangan dzaparental wajib dipasang bersamaan, dan versi package harus sama dengan versi OpenWrt router.

## Catatan penting

- Package belum ditandatangani feed sendiri; instalasi `.apk` manual mungkin memerlukan opsi `--allow-untrusted`.
- Build yang sukses bukan bukti fungsi di semua hardware. Uji di router Anda, utamanya versi 24.10.8, sebelum dipakai harian.
- Build sukses mengganti rilis lama per versi; hanya rilis terbaru yang dipertahankan.
- Cadangkan konfigurasi router sebelum memasang package baru.

## Dukungan

Pertanyaan, laporan masalah, dan permintaan fitur silakan dibuka melalui tab **Issues** di repositori ini. Sertakan versi OpenWrt, nama package, dan log yang relevan agar dapat ditindaklanjuti dengan cepat.

---

**DzaWrt** — OpenWrt builder & developer mandiri untuk STB Amlogic dan jaringan rumahan.


## Optimasi Starlink (dibuat oleh DzaWrt)

Package `optimasi-starlink` + `luci-app-optimasi-starlink` 1.0-r3, pilihan bawaan mati, master switch OFF. Setiap optimasi bisa ON/OFF sendiri: SQM cake, DNS Google + Quad9 (dilewati bila AdGuard Home/dzaparental aktif), rute dish siap bypass, MTU aman, pantau dish. Menu LuCI Services → Optimasi Starlink, bahasa Indonesia. Kelemahan: kecepatan SQM wajib disesuaikan paket Starlink; pantau dish hanya cek jangkauan 192.168.100.1, bukan telemetri resmi; belum terbukti di hardware Starlink asli.
