# Optimasi Starlink — dibuat oleh DzaWrt

Package OpenWrt untuk koneksi Starlink. Menu LuCI: **Services → Optimasi Starlink**.
Bahasa Indonesia, singkat padat, warna cerah, enak di HP. Di halaman yang sama
ada **📖 README — kegunaan tiap fitur** yang bisa dibuka-tutup.

## Kegunaan tiap fitur

- **Saklar Utama** — gerbang semua fitur. Mati = semua optimasi dibalikkan
  ke nilai lama persis. Bawaan OFF, tidak mengubah apa pun sebelum dinyalakan.
- **🍰 SQM Cake** — mengatur antrean internet agar adil. Tanpa SQM, satu HP
  download besar membuat ping game/meeting melonjak. Isi kecepatan
  download/upload (kbit/s) sesuai paket Starlink, sedikit di bawah hasil
  speedtest; contoh 100 Mbps = 100000.
- **🌐 DNS Cepat** — DNS menerjemahkan nama situs jadi alamat. Google
  (8.8.8.8, 8.8.4.4) + Quad9 (9.9.9.9, 149.112.112.112) ditanya paralel,
  jawaban tercepat dipakai; buka situs lebih sigap dan tidak macet bila satu
  DNS lambat.
- **🛰️ Bypass Siap** — bypass mode = router bawaan Starlink dimatikan, dish
  langsung ke OpenWrt dan OpenWrt pegang semua. Fitur ini menyiapkan rute
  statis ke dish 192.168.100.1 supaya halaman dish tetap bisa dibuka
  sesudah bypass. Nyalakan sebelum/sesudah mengaktifkan bypass di aplikasi
  Starlink.
- **📏 MTU Aman** — MTU adalah ukuran paket data. Nilai WAN 1500 + MSS clamp
  mencegah paket terlalu besar pecah/nyangkut di jalur Starlink, yang
  gejalanya situs tertentu lambat atau gagal dibuka.
- **📡 Pantau Dish** — mengecek dish 192.168.100.1 terjangkau dari router,
  statusnya tampil di halaman. Cek jangkauan sederhana, bukan telemetri
  resmi (sinyal/halangan tetap lihat aplikasi Starlink).

Setiap saklar tersimpan dan diterapkan sendiri dengan animasi loading,
lalu notifikasi berhasil/gagal beserta sebab. Nilai lama disimpan sebelum
diubah, jadi OFF benar-benar mengembalikan.

## Kalau sudah pakai AdGuard Home / dzaparental

DNS Cepat **dilewati otomatis** bila AdGuard Home atau dzaparental aktif,
alasannya tampil di halaman, fitur lain tetap jalan. Di AdGuard Home cukup
atur upstream-nya: Settings → DNS → Upstream DNS servers isi Google +
Quad9 (mis. `https://dns.google/dns-query` dan `https://dns.quad9.net/dns-query`),
aktifkan **Parallel requests**. Aturan dzaparental tidak diubah package ini.

## Langkah pakai

1. Pasang sepasang package sesuai versi OpenWrt (lihat di bawah).
2. Buka LuCI → Services → Optimasi Starlink.
3. Nyalakan **Saklar Utama**.
4. Nyalakan fitur yang dibutuhkan satu-satu.
5. Sesuaikan kecepatan SQM dengan paket Starlink-mu.
6. Mau kembali seperti semula: Saklar Utama OFF.

## Pasang

Pasang sepasang sesuai versi OpenWrt, jangan campur format
(23.05.6/24.10.8 `.ipk`, 25.12.6 `.apk`):

```
opkg install /tmp/optimasi-starlink_*.ipk /tmp/luci-app-optimasi-starlink_*.ipk
```

```
apk add --allow-untrusted /tmp/optimasi-starlink-*.apk /tmp/luci-app-optimasi-starlink-*.apk
```

Syarat: OpenWrt resmi 23.05.6 / 24.10.8 / 25.12.6, dependensi resmi
(sqm-scripts, luci-base) tersedia dari feed. Package `all`/`noarch`,
bisa di hardware apa pun yang menjalankan OpenWrt versi itu.

## Kelemahan jujur

- Kecepatan SQM wajib disesuaikan; terlalu tinggi = efek kecil.
- Pantau dish hanya cek jangkauan 192.168.100.1, bukan telemetri resmi.
- DNS Cepat tidak jalan bersama AdGuard Home/dzaparental (sengaja, anti bentrok).
- Belum terbukti di hardware Starlink asli; baru uji sandbox.
