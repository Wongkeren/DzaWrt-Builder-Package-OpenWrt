# jarviswrt 2.9 — agen OpenWrt untuk aplikasi JarvisWrt (feed)
# 2.8: remot lokal (alamat LAN, tanpa Tailscale) + jauh
# (Tailscale); status menampilkan dua alamat, diag memeriksa
# kesiapan lokal (SSH/dropbear + LAN) dan jauh (tailscale0).
# Pola mesin saja 2.7-r3 terbukti reboot aman TIDAK berubah.
# TANPA proses menetap: tidak ada init service/daemon/monitor/
# instance uhttpd tambahan, nol port baru, nol aktivasi di boot.
# Boot bersih dulu sampai LuCI/jaringan nyala; sesudah sistem siap
# saklar manual dihormati (ON = izin perintah SSH whitelist,
# OFF = semua perintah remote ditolak). Perintah sekali jalan via
# SSH yang sudah ada (/usr/bin/jarviswrt-cmd, JSON di stdin).
# 2.2: preinst hapus file lama r5-r8 sampai bersih dulu +
# cleanup-old total + diag BERSIH/KOTOR + luci_paths/WAN active.
# Web UI = LuCI utama port 80 (rfc1918_filter diatur saat toggle,
# restart uhttpd utama hanya bila berubah).
include $(TOPDIR)/rules.mk

PKG_NAME:=jarviswrt
PKG_VERSION:=2.9
PKG_RELEASE:=5
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/jarviswrt
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=JarvisWrt 2.9 (dibuat oleh DzaWrt) mesin saja tanpa menu LuCI, remot lokal+jauh — kontrol OpenWrt + layanan via SSH whitelist, tanpa daemon
  # jsonfilter parse JSON perintah/status; ip (virtual: ip-tiny/
  # ip-full) untuk IP tailscale0 & WAN. uci/ubus/logger = base.
  # uhttpd TIDAK lagi dependensi (tidak ada instance khusus);
  # LuCI utama yang sudah ada dipakai apa adanya. Tailscale tidak
  # dinyatakan dep: status jujur bila tailscale0 belum ada.
  DEPENDS:=+jsonfilter +ip
  PKGARCH:=all
endef

define Package/jarviswrt/description
  Dibuat oleh DzaWrt. Agen kontrol router untuk aplikasi JarvisWrt. 2.9 File Manager
  ala Tiny File Manager (perms/owner/target symlink, rename,
  jalan di kedua mode akses) + 2.8 remot lokal
  + jauh: SSH/dropbear yang sudah ada mendengar semua antarmuka,
  aplikasi konek lokal via alamat LAN (mis. 192.168.1.1, tanpa
  Tailscale, HP/PC di WiFi/LAN yang sama) atau jauh via alamat
  Tailscale. Status menyertakan lan_ip, tailscale_ip,
  tailscale_present, ssh_port, ssh_listening, remote_addresses
  {lan,tailscale} dan webui_url_lan agar aplikasi deteksi/simpan
  dua alamat; menu/status/diag menyebut dua cara koneksi, diag
  memeriksa kesiapan lokal (SSH jalan + alamat LAN) dan jauh
  (tailscale0 ada/tidak, jujur bila belum terpasang). Pola mesin
  saja 2.7-r3 yang terbukti reboot aman saklar OFF dan ON di
  reyrey-wrt tidak berubah: nol LuCI/ACL/plugin/init/rc.d,
  install minimal, saklar manual bawaan OFF.
  2.6 di atas rombak
  2.0/2.1 tanpa
  proses menetap. 2.6 hasil isolasi hardware di reyrey-wrt:
  varian minimaltest (mesin saja, tanpa LuCI app/plugin rpcd,
  install tidak menyentuh uhttpd/rpcd) BISA BOOT sesudah install +
  reboot, sedangkan 2.4 penuh install saklar OFF stuck sebelum
  jaringan. Maka 2.6 menghapus seluruh kelas itu: TIDAK ada plugin
  /usr/libexec/rpcd/jarviswrt (rpcd mengeksekusi plugin saat start
  S12 sebelum network S20; halaman LuCI memanggil CLI luci-*
  sekali jalan lewat ubus file exec bawaan), preinst/prerm kosong,
  postinst HANYA ensure-key, install TIDAK restart rpcd/uhttpd,
  TIDAK menulis config uhttpd, TIDAK cleanup/migrate saat install
  (cleanup-old hanya manual). webui_enabled bawaan 0: saklar ON
  saja tidak menyentuh uhttpd; filter rfc1918 hanya diterapkan
  saat toggle Web UI/mode/remote eksplisit pengguna. Sisa lama
  r5-r8/plugin rpcd <=2.4 terdeteksi jarviswrt diag dan dibersihkan
  manual jarviswrt cleanup-old (tanpa menulis config uhttpd /
  restart layanan); section uhttpd lama dilaporkan untuk manual.
  proses menetap: tidak ada layanan init, daemon, supervisor,
  monitor, atau instance uhttpd tambahan; nol proses saat idle,
  nol port baru, tidak ada aktivasi di jalur boot, reboot persis
  seperti tanpa JarvisWrt. STB boot bersih dulu sampai LuCI dan
  jaringan nyala; sesudah sistem siap saklar manual dihormati:
  ON berarti izin perintah berlaku begitu pengguna menekan perintah
  (tidak ada proses yang perlu dinyalakan saat boot), OFF berarti
  tetap mati dan semua perintah remote ditolak. Perintah
  whitelist (status, devices, restart_nikki, wifi_on, wifi_off,
  reboot, poweroff, webui_on, webui_off, mode_termfile, mode_webui,
  file_list, file_download, file_upload, file_mkdir, file_delete, file_rename, svc_openclash/tomato/nikki/
  adguard/controlmanager restart/enable/disable (Control Manager tanpa init: start/stop/apply via CLI, deteksi tabel nft + menu LuCI admin/services/control-manager), restart_firewall, restart_rpcd,
  restart_uhttpd — pemetaan init script tetap, layanan absen =
  not_installed) dijalankan sekali oleh
  /usr/bin/jarviswrt-cmd lewat SSH yang sudah ada (JSON
  {key,cmd,confirm,path,offset,data} maks 131072 byte di stdin,
  satu JSON di stdout), lalu keluar
  bersih. Saklar Remote manual bawaan OFF adalah izin config
  saja: OFF menolak semua perintah remote (remote_off); nyalakan
  sesudah LuCI bisa dibuka, dari aplikasi HP atau jarviswrt on. Web UI memakai LuCI utama port 80: efektif bila saklar ON
  dan webui_enabled=1, saat toggle uhttpd.main.rfc1918_filter
  diterapkan (0 efektif, 1 tidak) dan uhttpd utama direstart
  hanya bila berubah. Risiko jujur: saat efektif LuCI bisa
  diakses via Tailscale (login tetap berlaku, firewall WAN tetap
  blokir), perangkat lain di tailnet bisa melihat halaman login.
  Mode akses access_mode webui|termfile (bawaan webui,
  perilaku lama utuh): termfile = Hanya Terminal+File, Web UI
  tidak efektif apa pun webui_enabled dan rfc1918_filter dipaksa
  1 (LuCI tertutup dari Tailscale; TinyFM menempel di LuCI jadi
  tidak dipakai), File Manager native via perintah whitelist
  file_list/file_download/file_upload/file_mkdir/file_delete/file_rename
  (chunk base64 terbatas, path tervalidasi, path sistem kritis
  ditolak hapus/timpa/rename) di kedua mode; webui_on di
  termfile ditolak mode_termfile. Ganti mode: mode_termfile/
  mode_webui, jarviswrt mode, atau aplikasi HP.
  jarviswrt diag membuktikan BERSIH/KOTOR satu perintah.
  Kunci rahasia acak dibuat saat install pertama (mode 600),
  reboot/poweroff dua langkah token sekali pakai 60 detik, log
  perintah terbatas tanpa kunci. Tanpa shell bebas.
  Status menyertakan services (openclash/tomato/nikki/adguard/controlmanager/
  firewall/rpcd/uhttpd: installed/running/enabled), tinyfm
  (installed/port/path + luci_path dari menu.d asli mis.
  admin/system/tinyfm, luci_detected, behind_luci_login, auth),
  luci_paths (path menu LuCI asli dari menu.d terpasang per
  layanan + detected; standar terbaik ditandai detected=false,
  tomato null bila tidak terdeteksi), wans[].active (up+ber-IP;
  wan_iface/wan_ip hanya dari yang aktif), dan boot
  {clean,leftovers} bukti sisa lama. Tanpa GUI LuCI sejak 2.7 (menu LuCI terbukti pemicu stuck boot di reyrey-wrt); saklar via aplikasi HP/CLI.
endef

define Package/jarviswrt/conffiles
/etc/config/jarviswrt
endef

# Paket shell murni: tidak ada kompilasi biner.
define Build/Compile
endef

define Package/jarviswrt/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/jarviswrt $(1)/usr/bin/jarviswrt
	$(INSTALL_BIN) ./files/jarviswrt-cmd $(1)/usr/bin/jarviswrt-cmd
	$(INSTALL_DIR) $(1)/usr/lib/jarviswrt
	$(INSTALL_BIN) ./files/core.sh $(1)/usr/lib/jarviswrt/core.sh
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/jarviswrt.config $(1)/etc/config/jarviswrt
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/99-jarviswrt-key $(1)/etc/uci-defaults/99-jarviswrt-key
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/jarviswrt.keep $(1)/lib/upgrade/keep.d/jarviswrt
endef

# 2.6 INSTALL MINIMAL (pola minimaltest yang terbukti bisa boot di
# hardware Farid): preinst/prerm kosong, postinst hanya ensure-key.
# Install TIDAK restart rpcd/uhttpd, TIDAK menulis config uhttpd,
# TIDAK cleanup/migrate. Pembersihan sisa lama hanya manual:
# jarviswrt cleanup-old (diag membuktikan BERSIH/KOTOR).
define Package/jarviswrt/preinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] && exit 0
exit 0
endef

define Package/jarviswrt/prerm
#!/bin/sh
exit 0
endef

define Package/jarviswrt/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] && exit 0
[ -x /usr/bin/jarviswrt ] && /usr/bin/jarviswrt ensure-key >/dev/null 2>&1
# 2.9-r1: File Manager ala TinyFM (perms/owner/rename, kedua mode). 2.8-r1: keterangan dua cara koneksi (lokal LAN + jauh
# Tailscale). 2.7-r3: menu pilihan bernomor (ketik "jarviswrt") +
# keterangan sesudah install (echo saja, permintaan Farid).
# Pola install minimal TIDAK berubah: tanpa memuat ulang layanan,
# tanpa menulis config sistem, tanpa proses menetap.
echo ""
echo "============================================================"
echo " JarvisWrt 2.9-r5 terpasang (mesin saja, tanpa menu LuCI)"
echo "============================================================"
echo " Saklar Remote bawaan OFF (manual, tidak menyala sendiri)."
echo " STB boot bersih dulu; Jarvis hanya aktif bila dinyalakan."
echo ""
echo " Langkah berikutnya:"
echo "  1. Reboot dulu dengan saklar tetap OFF, pastikan STB"
echo "     boot normal dan LuCI bisa dibuka."
echo "  2. Lihat kunci untuk aplikasi HP:  jarviswrt key"
echo "  3. Nyalakan Remote:                jarviswrt on"
echo "  4. Matikan Remote:                 jarviswrt off"
echo "  5. Cek status:                     jarviswrt status"
echo "  6. Mode akses dari HP:             jarviswrt mode webui"
echo "     atau Hanya Terminal+File:       jarviswrt mode termfile"
echo ""
echo " Dua cara konek dari aplikasi HP/PC:"
echo "  LOKAL: alamat LAN STB (mis. 192.168.1.1), HP/PC di"
echo "         WiFi/LAN yang sama, TANPA Tailscale."
echo "  JAUH : alamat Tailscale STB, dari mana saja."
echo " Alamat persisnya tampil di:  jarviswrt status"
echo " (Remot lokal + Remot jauh) dan di menu jarviswrt."
echo ""
echo " Atau cukup ketik:  jarviswrt"
echo " (huruf kecil semua) untuk menu pilihan bernomor 1-7."
echo ""
echo " Fitur lengkap ada di aplikasi JarvisWrt di HP/PC."
echo "============================================================"
echo ""
exit 0
endef

define Package/jarviswrt/postrm
#!/bin/sh
# Remove: berkas runtime /tmp dibuang. Kunci /etc/jarviswrt/key dan
# config conffiles dipertahankan pola OpenWrt — pasang lagi =
# kunci yang sama (saklar tetap OFF sampai dinyalakan manual).
# TIDAK menulis config uhttpd / restart layanan apa pun.
case "$$1" in
remove|deconfigure|"")
	[ -n "$$IPKG_INSTROOT" ] || rm -rf /tmp/jarviswrt /tmp/jarviswrt.state /tmp/jarviswrt.webui.state
	;;
upgrade)
	;;
esac
exit 0
endef

$(eval $(call BuildPackage,jarviswrt))
