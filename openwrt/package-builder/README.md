# Builder Package OpenWrt

Semua package dibuat oleh DzaWrt; kredit pembuat ada di metadata, deskripsi, dan tampilan/menu tiap package.

- `jarviswrt` 2.9-r6 engine-only, Remote manual OFF, tanpa LuCI/ACL/rpcd/init.
- `dzawrt` 1.2.9-r4 panel.
- `optimasi-starlink` + `luci-app-optimasi-starlink` 1.0-r6, saklar utama bawaan OFF; DNS dilewati bila AdGuard Home aktif.

24.10.8 menghasilkan `.ipk`; 25.12.6 menghasilkan `.apk`. Format tidak dicampur antarversi.
Pilihan paket workflow: semua / jarviswrt / dzawrt / optimasi-starlink.
