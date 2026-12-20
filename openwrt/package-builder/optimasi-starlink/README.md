# Optimasi Starlink — dibuat oleh DzaWrt

Package OpenWrt untuk koneksi Starlink. Menu LuCI: **Services → Optimasi Starlink**.
Bahasa Indonesia, singkat padat, warna cerah, enak di HP.

## Saklar

- **Saklar Utama** — mati = semua optimasi dibalikkan ke nilai lama.
- **SQM Cake** — ping stabil saat download. Isi kecepatan download/upload
  (kbit/s) sesuai paket Starlink; contoh 100 Mbps = 100000.
- **DNS Cepat** — Google (8.8.8.8, 8.8.4.4) + Quad9 (9.9.9.9,
  149.112.112.112) paralel. Dilewati otomatis bila AdGuard Home atau
  dzaparental aktif, alasannya tampil di halaman.
- **Bypass Siap** — rute statis ke dish 192.168.100.1, siap bypass mode.
- **MTU Aman** — MTU WAN 1500 + MSS clamp.
- **Pantau Dish** — status dish terhubung/tidak di halaman.

Setiap saklar tersimpan dan diterapkan sendiri dengan animasi loading.
Nilai lama disimpan sebelum diubah, jadi OFF benar-benar mengembalikan.

## Pasang

Pasang sepasang sesuai versi OpenWrt (23.05.6/24.10.8 `.ipk`,
25.12.6 `.apk`), jangan campur format:

```
opkg install /tmp/optimasi-starlink_*.ipk /tmp/luci-app-optimasi-starlink_*.ipk
```

Master bawaan OFF, tidak mengubah apa pun sampai dinyalakan.

## Kelemahan jujur

- Kecepatan SQM wajib disesuaikan; terlalu tinggi = efek kecil.
- Pantau dish hanya cek jangkauan 192.168.100.1, bukan telemetri resmi.
- Belum terbukti di hardware Starlink asli; sandbox saja.
