# DzaWrt Builder Package OpenWrt

Builder package OpenWrt profesional, dikembangkan dan dikelola secara mandiri oleh **DzaWrt** — spesialis OpenWrt, parental control, dan manajemen router rumahan.

Setiap package dibangun per versi OpenWrt yang benar dengan SDK resmi, format tidak dicampur, dan hasil siap unduh dari Release terbaru per versi.

## Keahlian

- Pengembangan package OpenWrt gaya resmi (engine + aplikasi LuCI)
- Parental control per perangkat: pemblokiran DNS, SNI, dan QUIC
- Remote manajemen router lokal dan jarak jauh
- Build multi-versi: OpenWrt 23.05.6, 24.10.8, dan 25.12.6
- Otomasi build dan rilis yang rapi dan dapat diulang

## Package yang dibangun

- **dzaparental 5.2-r3 + luci-app-dzaparental** — parental control DzaWrt. Selalu dipasang sepasang. Aturan per perangkat menang atas aturan global, whitelist menang di semua lapisan, dilengkapi menu Game untuk performa.
- **jarviswrt 2.9-r2** — engine remote OpenWrt lokal/jauh. Remote manual dengan bawaan OFF, sengaja tanpa menu LuCI/ACL/rpcd/init agar boot perangkat tetap aman.
- **dzawrt 1.2.9-r1** — panel DzaWrt.

## Versi dan format

| OpenWrt | Format | Release |
|---|---|---|
| 23.05.6 | .ipk | latest-package-23.05.6 |
| 24.10.8 | .ipk | latest-package-24.10.8 |
| 25.12.6 | .apk | latest-package-25.12.6 |

Build memakai SDK resmi OpenWrt armsr/armv8 per versi. Pilihan paket: semua / dzaparental / jarviswrt / dzawrt.

## Kompatibilitas hardware

Package DzaWrt bersifat **noarch** (`PKGARCH:=all`): isinya script dan file konfigurasi, bukan binary khusus prosesor. Karena itu package yang sama dapat dipasang di **semua hardware/mesin yang didukung OpenWrt resmi** — router, STB, mini PC, maupun perangkat lain — selama versi OpenWrt-nya cocok dan dependensi resminya tersedia di perangkat tersebut.

Yang membedakan hanya **versi OpenWrt dan format package-nya**, bukan hardware-nya:

- OpenWrt **23.05.6** dan **24.10.8** memakai format **.ipk**.
- OpenWrt **25.12.6** memakai format **.apk**.

Jadi pilih Release sesuai versi OpenWrt perangkat Anda, bukan sesuai merek atau tipe hardware-nya. Jangan memasang .ipk di OpenWrt 25, dan jangan memasang .apk di OpenWrt 23/24.

Release per versi ini terhubung ke **Builder STB HG680P**: saat firmware STB dibangun, package terbaru dari Release versi yang sama otomatis tertanam ke image dan terpasang saat boot pertama. Urutan yang benar: jalankan Builder Package dulu sampai Release terbit, baru jalankan Builder STB.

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
