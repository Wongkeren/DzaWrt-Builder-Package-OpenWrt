# Optimasi Starlink — paket OpenWrt resmi (feed), dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=optimasi-starlink
PKG_VERSION:=1.0
PKG_RELEASE:=5
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt

include $(INCLUDE_DIR)/package.mk

define Package/optimasi-starlink
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=Optimasi Starlink (dibuat oleh DzaWrt) — mesin
  DEPENDS:=+sqm-scripts +kmod-sched-cake +ip
  PKGARCH:=all
endef

define Package/optimasi-starlink/description
  Dibuat oleh DzaWrt. Optimasi koneksi Starlink, setiap fitur bisa
  ON/OFF sendiri: SQM cake (ping stabil), DNS Google + Quad9 paralel
  (dilewati bila AdGuard Home/Control Manager aktif), rute dish siap bypass
  mode, MTU aman + MSS clamp, pantau dish. Master switch terpisah,
  semua perubahan bisa dibalik ke nilai lama. GUI di
  luci-app-optimasi-starlink.
endef

define Package/optimasi-starlink/conffiles
/etc/config/optimasi-starlink
endef

define Build/Compile
endef

define Package/optimasi-starlink/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/optimasi-starlink $(1)/usr/bin/optimasi-starlink
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/optimasi-starlink.config $(1)/etc/config/optimasi-starlink
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/optimasi-starlink.init $(1)/etc/init.d/optimasi-starlink
	$(INSTALL_DIR) $(1)/etc/optimasi-starlink
endef

define Package/optimasi-starlink/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	/etc/init.d/optimasi-starlink enable 2>/dev/null
	# Master bawaan OFF: tidak mengubah apa pun sampai pengguna menyalakan.
}
exit 0
endef

define Package/optimasi-starlink/prerm
#!/bin/sh
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || {
			# Balikkan semua optimasi sebelum dicopot.
			uci set optimasi-starlink.main.enabled=0 2>/dev/null
			uci commit optimasi-starlink 2>/dev/null
			/usr/bin/optimasi-starlink apply >/dev/null 2>&1
			/etc/init.d/optimasi-starlink disable 2>/dev/null
		}
		;;
esac
exit 0
endef

$(eval $(call BuildPackage,optimasi-starlink))
