# luci-app-optimasi-starlink — GUI Optimasi Starlink, dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-optimasi-starlink
PKG_VERSION:=1.0
PKG_RELEASE:=2
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt

LUCI_TITLE:=LuCI app Optimasi Starlink (dibuat oleh DzaWrt)
LUCI_DEPENDS:=+luci-base +optimasi-starlink
LUCI_PKGARCH:=all

define Package/luci-app-optimasi-starlink/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd restart 2>/dev/null
	/etc/init.d/uhttpd reload 2>/dev/null
}
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk
$(eval $(call BuildPackage,luci-app-optimasi-starlink))
