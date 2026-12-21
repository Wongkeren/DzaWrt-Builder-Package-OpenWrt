# dzawrt — paket OpenWrt resmi (feed) untuk skrip DzaWrt v1.2.9
#
# Isi skrip dipertahankan UTUH byte-per-byte sebagai /usr/bin/dzawrt
# (SHA256 sama dengan dzawrt.sh sumber). Peringatan analisis Package
# Builder (opkg/apk update+install, 50 URL unduhan, read/pause,
# rm -rf/dd/mkfs/sysupgrade, reboot) semuanya ada di fungsi menu yang
# dijalankan pengguna secara sadar (Install aplikasi, Firmware, Paket,
# dll) — fungsi sah programnya, bukan yang dijalankan postinst.
#
# Yang diperbaiki adalah kemasan paketnya:
# - postinst TIDAK menjalankan opkg/apk update/install, TIDAK mengunduh,
#   TIDAK interaktif, TIDAK reboot. Ia hanya memasang Web UI lewat jalur
#   resmi skrip (--install, mode DZ_AUTO tanpa pertanyaan) secara
#   non-interaktif: stdin /dev/null, timeout, log, exit 0 selalu.
# - Jalur --install hanya mengunduh bila base64/mkfifo belum ada; karena
#   itu coreutils-base64 + coreutils-mkfifo dinyatakan sebagai Depends,
#   sehingga cabang unduhan itu tidak pernah terpicu dari paket ini.
# - --install menghapus berkas sumbernya sendiri setelah sukses (desain
#   skrip: berkas di /tmp dibersihkan). Karena itu postinst menjalankan
#   SALINAN di /tmp, bukan /usr/bin/dzawrt, agar berkas paket tidak ikut
#   terhapus.
# - Saat image build / rootfs offline (IPKG_INSTROOT terisi) postinst
#   tidak melakukan apa-apa; Web UI dipasang pengguna dengan satu
#   perintah: dzawrt --install
# - Remove (bukan upgrade) menjalankan remove.sh resmi skrip untuk
#   mencopot panel Web UI. Data pengguna /root/.dzawrt-files (backup +
#   salinan darurat) dan pembuka /root/dzawrt.sh TIDAK dihapus.
# - Berkas hasil menu Install opsional (sysinfo, banner, dza-temp,
#   crontabs, dll) bukan milik paket ini dan tidak disentuh saat remove;
#   mencopotnya lewat menu Uninstall di dalam program.
include $(TOPDIR)/rules.mk

PKG_NAME:=dzawrt
PKG_VERSION:=1.2.9
PKG_RELEASE:=4
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/dzawrt
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=DzaWrt — menu & panel Web UI LuCI (skrip v1.2.9 utuh)
  # Dependensi dari audit jalur --install + panel web:
  #   base64/mkfifo (wui_install; tanpa ini skrip mencoba apk/opkg add)
  #   -> coreutils-base64, coreutils-mkfifo; jsonfilter (wui_install +
  #   backend rpcd); LuCI (panel dipasang ke /usr/share/luci + /www)
  #   -> luci-base; curl (backend rpcd: IP publik, gagal anggun bila
  #   tidak ada, tapi fitur panel memakainya) -> curl; timeout dipakai
  #   postinst untuk membatasi --install -> coreutils-timeout.
  #   gzip/ubus/uci/logger = base system. Aplikasi opsional menu Install
  #   (Nikki, dll) TIDAK dinyatakan — itu pilihan pengguna di menu.
  DEPENDS:=+luci-base +coreutils-base64 +coreutils-mkfifo +coreutils-timeout +jsonfilter +curl
  PKGARCH:=all
endef

define Package/dzawrt/description
  Dibuat oleh DzaWrt. Skrip DzaWrt v1.2.9 tema gelap konsisten sebagai /usr/bin/dzawrt: panel Web UI di
  LuCI > Status > DzaWrt, menu terminal Backup & Restore, Install,
  Uninstall, Firmware, LuCI + Web UI, Paket. Postinst memasang Web UI
  secara non-interaktif tanpa unduhan (dependensi dinyatakan di paket).
  Remove mencopot panel Web UI; backup pengguna di
  /root/.dzawrt-files dipertahankan.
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
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/dzawrt.keep $(1)/lib/upgrade/keep.d/dzawrt
endef

define Package/dzawrt/postinst
#!/bin/sh
# Pasang Web UI non-interaktif. Tidak ada opkg/apk, unduhan, pertanyaan,
# atau reboot di sini: dependensi sudah dipenuhi Depends paket, stdin
# ditutup, dibatasi timeout, dan kegagalan tidak menggagalkan install
# paket (pengguna bisa menjalankan: dzawrt --install). Jalur
# --install hanya me-reload rpcd (SIGHUP, rpcd_reload di skrip),
# TIDAK pernah me-restart rpcd: restart rpcd dari postinst terbukti
# di hardware 24.10.8 (21-12-2026) mematikan ubus total sesudah
# install sampai router di-reboot.
[ -n "$$IPKG_INSTROOT" ] && exit 0
[ -x /usr/bin/dzawrt ] || exit 0
cp /usr/bin/dzawrt /tmp/.dzawrt-pkg-install.sh 2>/dev/null || exit 0
chmod 700 /tmp/.dzawrt-pkg-install.sh
# Salinan di /tmp yang dijalankan: --install menghapus berkas sumbernya
# setelah sukses, dan yang terhapus harus salinan ini, bukan /usr/bin/dzawrt.
DZ_NOFX=1 timeout 120 sh /tmp/.dzawrt-pkg-install.sh --install </dev/null >/tmp/dzawrt-install.log 2>&1
rm -f /tmp/.dzawrt-pkg-install.sh
exit 0
endef

define Package/dzawrt/prerm
#!/bin/sh
# Hanya remove sungguhan yang mencopot panel Web UI (remove.sh resmi
# skrip). Upgrade tidak menyentuh apa pun; postinst versi baru memasang
# ulang panel. opkg memberi argumen remove/upgrade; apk pre-deinstall
# tanpa argumen = remove. Data /root/.dzawrt-files tidak dihapus.
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || {
			[ -f /usr/lib/.dzwui/remove.sh ] && \
				timeout 60 sh /usr/lib/.dzwui/remove.sh now </dev/null >/dev/null 2>&1
			rm -rf /tmp/.dzwui
		}
		;;
	upgrade)
		;;
esac
exit 0
endef

$(eval $(call BuildPackage,dzawrt))
