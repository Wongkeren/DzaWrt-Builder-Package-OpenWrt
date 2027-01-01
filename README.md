# DzaWrt Builder Package OpenWrt

Builder package OpenWrt profesional, dikembangkan dan dikelola secara mandiri oleh **DzaWrt** — spesialis OpenWrt dan manajemen router rumahan.

Setiap package dibangun per versi OpenWrt yang benar dengan SDK resmi, format tidak dicampur, dan hasil siap unduh dari Release terbaru per versi.

## Keahlian

- Pengembangan package OpenWrt gaya resmi (engine + aplikasi LuCI)
- Remote manajemen router lokal dan jarak jauh
- Build multi-versi: OpenWrt 24.10.8 (.ipk) dan 25.12.7 (.apk) — patch terbaru terdeteksi otomatis saat Run (bila 25.12.8 rilis, otomatis memakai 25.12.8)
- Otomasi build dan rilis yang rapi dan dapat diulang

## Package yang dibangun

Semua package dibuat oleh **DzaWrt** — kredit pembuat tercantum di metadata, deskripsi, dan tampilan/menu tiap package.

- **dzatunnel 1.57.0-r1 + mihomo-meta** — mode mihomo gaya Nikki buatan DzaWrt dalam satu menu LuCI Services > DzaTunnel: editor Proxy/Profiles, Control parental, panel YACD/MetaCubeXD, feed bertanda tangan sendiri tanpa tergantung feed Nikki. mihomo-meta dibangun sendiri dari sumber resmi MetaCubeX.
- **jarviswrt 2.9-r6** — engine remote OpenWrt lokal/jauh. Remote manual dengan bawaan OFF, sengaja tanpa menu LuCI/ACL/rpcd/init agar boot perangkat tetap aman.
- **dzawrt 1.2.9-r7** — panel DzaWrt, postinst/boot ringan tanpa restart layanan sinkron.
- **optimasi-starlink + luci-app-optimasi-starlink 1.0-r8** — optimasi koneksi Starlink, tiap fitur ON/OFF sendiri, saklar utama bawaan OFF; DNS Cepat dilewati bila AdGuard Home aktif; apply boot di latar berbatas waktu dan idempotent.
- **dzaparental + luci-app-dzaparental 1.0-r3** — parental control: dnsmasq per grup, nftables, SNI, kategori Games/Sosmed/Streaming, whitelist, blocklist, anti-iklan, Web Porn, jam malam, DoH; saklar utama bawaan OFF.

## Versi dan format

| OpenWrt | Format | Release |
|---|---|---|
| 24.10.8 | .ipk | package-24.10.8-<tanggal>-run<id> |
| 25.12.7 | .apk | package-25.12.7-<tanggal>-run<id> |

Build memakai SDK resmi OpenWrt armsr/armv8 per versi. Pilihan paket: semua / jarviswrt / dzawrt / optimasi-starlink / dzaparental / dzatunnel / mihomo-meta. Pilihan OpenWrt: keduanya (bawaan), 25 saja (.apk + feed DzaWrt), atau 24 saja (.ipk).

Semua .apk OpenWrt 25.x ditandatangani kunci DzaWrt dan diterbitkan juga ke feed bertanda tangan di tag tetap `dzawrt-feed-25.12`, jadi DzaTunnel bisa dipasang/diperbarui dari feed sendiri seperti Nikki, tanpa tergantung feed Nikki.

## Kompatibilitas hardware

Package DzaWrt umumnya bersifat **noarch** (`PKGARCH:=all`): isinya script dan file konfigurasi, bukan binary khusus prosesor. Pengecualian: `mihomo-meta` adalah binary core mihomo yang mengikuti arsitektur SDK builder ini (armsr/armv8). Karena itu package yang sama dapat dipasang di **semua hardware/mesin yang didukung OpenWrt resmi** — router, STB, mini PC, maupun perangkat lain — selama versi OpenWrt-nya cocok dan dependensi resminya tersedia di perangkat tersebut.

Yang membedakan hanya **versi OpenWrt dan format package-nya**, bukan hardware-nya:

- OpenWrt **24.10.8** memakai format **.ipk**.
- OpenWrt **25.12.7** memakai format **.apk**.

Jadi pilih Release sesuai versi OpenWrt perangkat Anda, bukan sesuai merek atau tipe hardware-nya. Jangan memasang .ipk di OpenWrt 25, dan jangan memasang .apk di OpenWrt 24.

Release per versi ini terhubung ke **Builder STB HG680P**: saat firmware STB dibangun, package terbaru dari Release versi yang sama otomatis tertanam ke image dan terpasang saat boot pertama. Urutan yang benar: jalankan Builder Package dulu sampai Release terbit, baru jalankan Builder STB.

## Syarat dan langkah pasang (pemula)

Syarat umum, urut dari awal:

1. Router/STB sudah menjalankan OpenWrt resmi 24.10.8 atau 25.12.7. Cek versi di LuCI halaman Status.
2. Unduh package dari Release yang versinya sama persis dengan OpenWrt Anda (.ipk untuk 24.10.8, .apk untuk 25.12.7).
3. Router terhubung internet saat pasang, supaya dependensi resmi ikut terunduh.
4. Cadangkan konfigurasi dulu: LuCI → System → Backup / Flash Firmware → Generate archive.
5. Unggah file package ke folder `/tmp` router (WinSCP, atau LuCI → System → Software → Upload Package).
6. Pasang lewat terminal SSH. OpenWrt 24.10.8: `opkg update && opkg install /tmp/*.ipk`. OpenWrt 25.12.7: `apk update && apk add --allow-untrusted /tmp/*.apk`.
7. Segarkan halaman LuCI. Selesai.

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
2. Pilih paket yang ingin dibangun dan versi OpenWrt-nya (keduanya, 25 saja, atau 24 saja). Dialog GitHub reset ke bawaan tiap Run, jadi pilih ulang sebelum menekan Run.
3. Unduh hasil dari **Releases** sesuai versi OpenWrt router Anda.
4. Pasang package sesuai format versi Anda, dan versi package harus sama dengan versi OpenWrt router.

## Catatan penting

- Package `.apk` 25.x ditandatangani kunci DzaWrt dan feed-nya ada di tag tetap `dzawrt-feed-25.12` (feed ini tidak pernah dihapus dan tidak mengambil status Latest). Perangkat yang sudah ditanami kunci publik DzaWrt menerima package dari feed tanpa `--allow-untrusted`; memasang file `.apk` manual di perangkat yang belum punya kunci itu mungkin memerlukan opsi `--allow-untrusted`.
- Build yang sukses bukan bukti fungsi di semua hardware. Uji di router Anda, utamanya versi 24.10.8, sebelum dipakai harian.
- Tiap run menerbitkan Release baru bertag unik per versi; Release lama tetap tersimpan di GitHub; builder tidak pernah menghapus atau menimpa hasil apa pun, penghapusan hanya manual oleh pemilik repo.
- Cadangkan konfigurasi router sebelum memasang package baru.

## Dukungan

Pertanyaan, laporan masalah, dan permintaan fitur silakan dibuka melalui tab **Issues** di repositori ini. Sertakan versi OpenWrt, nama package, dan log yang relevan agar dapat ditindaklanjuti dengan cepat.

---

**DzaWrt** — OpenWrt builder & developer mandiri untuk STB Amlogic dan jaringan rumahan.


## Optimasi Starlink (dibuat oleh DzaWrt)

Package `optimasi-starlink` + `luci-app-optimasi-starlink` 1.0-r8, pilihan bawaan mati, saklar utama OFF. Setiap optimasi bisa ON/OFF sendiri: SQM cake, DNS Google + Quad9 (dilewati bila AdGuard Home aktif), rute dish siap bypass, MTU aman, pantau dish. Menu LuCI Services → Optimasi Starlink, bahasa Indonesia. Kelemahan: kecepatan SQM wajib disesuaikan paket Starlink; pantau dish hanya cek jangkauan 192.168.100.1, bukan telemetri resmi; belum terbukti di hardware Starlink asli.
Deteksi versi otomatis: matrix workflow GitHub bersifat statis (tidak bisa berubah sendiri), jadi matrix menyebut patch persis terbaru saat ini — **25.12.7** (.apk) dan **24.10.8** (.ipk), dan kedua versi itu tampil pada nama job/step saat Run. Nilai itu minimum, bukan terpaku: saat Run, builder memeriksa rilis resmi OpenWrt (sama seperti yang tampil di firmware-selector.openwrt.org / downloads.openwrt.org) dan memakai patch stabil terbaru yang SDK-nya benar tersedia — bila 25.12.8 sudah rilis, build otomatis memakai 25.12.8 walaupun matrix masih tertulis 25.12.7, dan tag/judul Release serta catatan Release menyebut versi persis hasil deteksi itu (tag `package-25.12.8-<tanggal>-run<id>`). Minimum tidak pernah di bawah 25.12.7 / 24.10.8. Bila deteksi gagal, build berhenti dengan pesan error jelas menyebut sumber yang gagal — tidak diam-diam memakai versi lama. Perbaiki lewat cek sumber resmi atau sumber cadangan `DZAWRT_VERSION_SOURCES`.

## Lisensi

Kode DzaWrt di repositori ini dilisensikan di bawah GNU General Public License v3.0 (GPL-3.0), lihat file `LICENSE`. Komponen pihak ketiga yang dipakai atau dibundel tetap tunduk pada lisensi masing-masing.
