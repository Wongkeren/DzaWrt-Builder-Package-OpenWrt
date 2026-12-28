# Builder Package OpenWrt

Semua package dibuat oleh DzaWrt; kredit pembuat ada di metadata, deskripsi, dan tampilan/menu tiap package.

- `jarviswrt` 2.9-r6 engine-only, Remote manual OFF, tanpa LuCI/ACL/rpcd/init.
- `dzawrt` 1.2.9-r7 panel, postinst/boot ringan.
- `optimasi-starlink` + `luci-app-optimasi-starlink` 1.0-r8, saklar utama bawaan OFF; DNS dilewati bila AdGuard Home aktif.
- `dzaparental` + `luci-app-dzaparental` 5.1-r1, parental control dnsmasq/nft/SNI, saklar utama bawaan OFF.

24.10.8 menghasilkan `.ipk`; 25.12.7 menghasilkan `.apk`. Format tidak dicampur antarversi.
Pilihan paket workflow: semua / jarviswrt / dzawrt / optimasi-starlink / dzaparental.
