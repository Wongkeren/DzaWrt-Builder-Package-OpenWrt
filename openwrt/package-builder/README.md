# Builder Package OpenWrt

Semua package dibuat oleh DzaWrt; kredit pembuat ada di metadata, deskripsi, dan tampilan/menu tiap package.

- `control-manager` + `luci-app-control-manager` 1.0-r1 — Control Manager, penyaring DNS ringan model baru tanpa init boot (dashboard, Query Log, Filters, blokir per perangkat, DNS DoH/plain), saklar bawaan OFF.
- `jarviswrt` 2.9-r5 engine-only, Remote manual OFF, tanpa LuCI/ACL/rpcd/init; deteksi/kontrol Control Manager.
- `dzawrt` 1.2.9-r4 panel.
- `optimasi-starlink` + `luci-app-optimasi-starlink` 1.0-r5, master bawaan OFF; DNS dilewati bila AdGuard Home/Control Manager aktif.

24.10.8 menghasilkan `.ipk`; 25.12.6 menghasilkan `.apk`. Format tidak dicampur antarversi.
Pilihan paket workflow: semua / control-manager / jarviswrt / dzawrt / optimasi-starlink.
