# dzawrt — paket OpenWrt resmi (feed) untuk skrip DzaWrt v1.2.9,
# dibuat oleh DzaWrt.
#
# Isi skrip adalah /usr/bin/dzawrt. Peringatan analisis Package
# Builder (opkg/apk update+install, 50 URL unduhan, read/pause,
# rm -rf/dd/mkfs/sysupgrade, reboot) semuanya ada di fungsi menu yang
# dijalankan pengguna secara sadar (Install aplikasi, Firmware, Paket,
# dll) — fungsi sah programnya, bukan yang dijalankan postinst.
#
# Kemasan paket boot-safe (1.2.9-r5):
# - Postinst ringan pola resmi OpenWrt: tidak memasang Web UI secara
#   sinkron, tidak me-restart/reload uhttpd/rpcd secara sinkron,
#   tidak memanggil ubus, dan tidak menunggu apa pun. Ia hanya
#   menjadwalkan pemasangan Web UI di latar dengan batas waktu keras
#   (timeout 90 detik, terkunci agar tidak dobel, log di
#   /tmp/dzawrt-install.log), lalu mencetak info Web UI dan selesai.
#   Boot dan LuCI tidak pernah tertahan postinst paket ini.
# - Jalur --install sendiri juga ringan: tidak ada find/chmod massal
#   ke seluruh pohon LuCI (hanya berkas DzaWrt), reload rpcd/uhttpd
#   selalu ditunda di latar berbatas waktu (tidak pernah restart),
#   tidak ada panggilan ubus, dan pause tidak menunggu input saat
#   non-interaktif. Ia hanya mengunduh bila base64/mkfifo belum ada;
#   coreutils-base64 + coreutils-mkfifo dinyatakan sebagai Depends,
#   sehingga cabang unduhan itu tidak pernah terpicu dari paket ini.
# - --install menghapus berkas sumbernya sendiri setelah sukses
#   (desain skrip: berkas di /tmp dibersihkan). Karena itu yang
#   dijalankan adalah SALINAN di /tmp, bukan /usr/bin/dzawrt, agar
#   berkas paket tidak ikut terhapus.
# - Saat image build / rootfs offline (IPKG_INSTROOT terisi) postinst
#   tidak melakukan apa-apa; /etc/uci-defaults/99-dzawrt-panel
#   menjadwalkan pemasangan yang sama di latar pada boot pertama
#   lalu menghapus dirinya (pola resmi OpenWrt), tanpa menahan boot.
#   Postinst live menghapus berkas uci-defaults itu agar panel yang
#   dicopot pengguna tidak terpasang lagi sesudah reboot.
# - Remove (bukan upgrade) menjalankan remove.sh resmi skrip untuk
#   mencopot panel Web UI, berbatas waktu. Data pengguna
#   /root/.dzawrt-files (backup + salinan darurat) dan pembuka
#   /root/dzawrt.sh TIDAK dihapus.
# - Berkas hasil menu Install opsional (sysinfo, banner, dza-temp,
#   crontabs, dll) bukan milik paket ini dan tidak disentuh saat remove;
#   mencopotnya lewat menu Uninstall di dalam program.
include $(TOPDIR)/rules.mk

PKG_NAME:=dzawrt
PKG_VERSION:=1.2.9
PKG_RELEASE:=5
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/dzawrt
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=DzaWrt — menu & panel Web UI LuCI (skrip v1.2.9)
  # Dependensi dari audit jalur --install + panel web:
  #   base64/mkfifo (wui_install; tanpa ini skrip mencoba apk/opkg add)
  #   -> coreutils-base64, coreutils-mkfifo; jsonfilter (backend rpcd);
  #   LuCI (panel dipasang ke /usr/share/luci + /www) -> luci-base;
  #   curl (backend rpcd: IP publik, gagal anggun bila tidak ada, tapi
  #   fitur panel memakainya) -> curl; timeout membatasi pemasangan
  #   latar di postinst/uci-defaults -> coreutils-timeout.
  #   gzip/uci/logger = base system. Aplikasi opsional menu Install
  #   (Nikki, dll) TIDAK dinyatakan — itu pilihan pengguna di menu.
  DEPENDS:=+luci-base +coreutils-base64 +coreutils-mkfifo +coreutils-timeout +jsonfilter +curl
  PKGARCH:=all
endef

define Package/dzawrt/description
  Dibuat oleh DzaWrt. Skrip DzaWrt v1.2.9 tema gelap konsisten sebagai /usr/bin/dzawrt: panel Web UI di
  LuCI > Status > DzaWrt, menu terminal Backup & Restore, Install,
  Uninstall, Firmware, LuCI + Web UI, Paket. Postinst menjadwalkan
  pemasangan Web UI di latar berbatas waktu tanpa unduhan, tanpa
  restart layanan sinkron, dan tanpa panggilan ubus. Remove
  mencopot panel Web UI; backup pengguna di /root/.dzawrt-files
  dipertahankan.
endef

# Paket shell murni: tidak ada kompilasi biner.
define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/dzawrt/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/dzawrt $(1)/usr/bin/dzawrt
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/99-dzawrt-panel $(1)/etc/uci-defaults/99-dzawrt-panel
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/dzawrt.keep $(1)/lib/upgrade/keep.d/dzawrt
endef

define Package/dzawrt/postinst
#!/bin/sh
# Ringan dan tidak pernah menahan install/boot: jadwalkan pemasangan
# Web UI di latar (terkunci, timeout 90 detik, stdin tertutup, log
# terpisah), cetak info, selesai. Tidak ada restart/reload layanan
# sinkron dan tidak ada panggilan ubus di sini.
if [ -z "$$IPKG_INSTROOT" ] && [ -x /usr/bin/dzawrt ]; then
	# Postinst live yang menangani pemasangan; uci-defaults hanya
	# untuk image offline, hapus agar tidak memasang ulang sesudah
	# reboot bila panel dicopot pengguna.
	rm -f /etc/uci-defaults/99-dzawrt-panel
	if mkdir /tmp/.dzawrt-pkg-install.lock 2>/dev/null; then
		(
			trap 'rmdir /tmp/.dzawrt-pkg-install.lock 2>/dev/null' EXIT
			cp /usr/bin/dzawrt /tmp/.dzawrt-pkg-install.sh 2>/dev/null || exit 0
			chmod 700 /tmp/.dzawrt-pkg-install.sh
			DZ_NOFX=1 DZ_AUTO=1 timeout "$${DZAWRT_INSTALL_TIMEOUT:-90}" sh /tmp/.dzawrt-pkg-install.sh --install </dev/null >/tmp/dzawrt-install.log 2>&1
			rm -f /tmp/.dzawrt-pkg-install.sh
		) </dev/null >/dev/null 2>&1 &
	fi
fi
echo "Panel DzaWrt 1.2.9-r5 - dibuat oleh DzaWrt"
echo "Web UI : LuCI > Status > DzaWrt (dipasang di latar, tunggu sekitar 10 detik lalu segarkan LuCI)"
echo "Link   : http://192.168.1.1/cgi-bin/luci/admin/status/dzawrt (port 80, sesuaikan IP router)"
echo "Enable : dzawrt --install"
echo "Disable: sh /usr/lib/.dzwui/remove.sh now"
echo "Log pemasangan latar: /tmp/dzawrt-install.log"
exit 0
endef

define Package/dzawrt/prerm
#!/bin/sh
# Hanya remove sungguhan yang mencopot panel Web UI (remove.sh resmi
# skrip, berbatas waktu). Upgrade tidak menyentuh apa pun; postinst
# versi baru menjadwalkan pemasangan ulang panel. opkg memberi
# argumen remove/upgrade; apk pre-deinstall tanpa argumen = remove.
# Data /root/.dzawrt-files tidak dihapus.
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || {
			rm -f /etc/uci-defaults/99-dzawrt-panel
			[ -f /usr/lib/.dzwui/remove.sh ] && \
				timeout 60 sh /usr/lib/.dzwui/remove.sh now </dev/null >/dev/null 2>&1
			rm -rf /tmp/.dzwui
			echo "Panel DzaWrt dicopot - dibuat oleh DzaWrt. Pasang lagi: dzawrt --install"
		}
		;;
	upgrade)
		;;
esac
exit 0
endef

$(eval $(call BuildPackage,dzawrt))
