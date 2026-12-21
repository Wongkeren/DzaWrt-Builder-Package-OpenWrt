# luci-app-control-manager - GUI Control Manager, dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-control-manager
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt

LUCI_TITLE:=LuCI app Control Manager (dibuat oleh DzaWrt)
LUCI_DEPENDS:=+luci-base +control-manager
LUCI_PKGARCH:=all

# Postinst hanya reload rpcd (SIGHUP), TIDAK pernah restart rpcd:
# restart rpcd dari postinst terbukti di hardware 24.10.8 mematikan
# ubus total sesudah install sampai reboot. Tidak start layanan
# filter di sini; saklar tetap OFF sampai dinyalakan manual.
define Package/luci-app-control-manager/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload 2>/dev/null
	if command -v ubus >/dev/null 2>&1 && \
	   ! ubus list controlmanager >/dev/null 2>&1; then
		for p in $$(pidof rpcd 2>/dev/null); do
			kill -HUP "$$p" 2>/dev/null
		done
	fi
}
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk
$(eval $(call BuildPackage,luci-app-control-manager))
