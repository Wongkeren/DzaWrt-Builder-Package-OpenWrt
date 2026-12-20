# DzaWrt Builder Package OpenWrt

Repo khusus **Muse × Farid** untuk membangun package OpenWrt resmi-style langsung di GitHub Actions milik Farid (Wongkeren).

## Tujuan
Package selalu dibangun per versi OpenWrt yang benar, format tidak dicampur, hasil tinggal download dari Release terbaru per versi.

## Isi package
- **dzaparental 5.2-r3 + luci-app-dzaparental** — parental control DzaWrt, selalu sepasang, per-device menang atas global, whitelist menang di semua lapisan, menu Game performa.
- **jarviswrt 2.9-r2** — engine-only remote OpenWrt lokal/jauh, Remote manual bawaan OFF, sengaja tanpa menu LuCI/ACL/rpcd/init supaya boot STB aman.
- **dzawrt 1.2.9-r1** — panel DzaWrt.

## Versi dan format
| OpenWrt | Format | Release |
|---|---|---|
| 23.05.6 | .ipk | latest-package-23.05.6 |
| 24.10.8 | .ipk | latest-package-24.10.8 |
| 25.12.6 | .apk | latest-package-25.12.6 |

Build memakai SDK resmi OpenWrt armsr/armv8 per versi. Pilihan paket: semua / dzaparental / jarviswrt / dzawrt.

## Cara pakai
Tab **Actions** → **Builder Package OpenWrt** → **Run workflow** → pilih paket → download dari **Releases** sesuai versi router. Pasang pasangan dzaparental bersamaan; versi router harus sama dengan versi package.

## Catatan jujur
- Package belum ditandatangani feed sendiri; `.apk` manual mungkin perlu `--allow-untrusted`.
- Sukses build bukan bukti hardware; uji tetap di router Farid, utamanya 24.10.8.
- Build sukses mengganti release lama per versi; sisakan terbaru saja.
