include $(TOPDIR)/rules.mk
PKG_NAME:=dzawrt-dashboard
PKG_VERSION:=6.5
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0-or-later
PKG_MAINTAINER:=Farid
include $(INCLUDE_DIR)/package.mk
define Package/dzawrt-dashboard
  SECTION:=luci
  CATEGORY:=LuCI
  TITLE:=DzaWrt Dashboard for LuCI Status
  DEPENDS:=+luci-base
  PKGARCH:=all
endef
define Package/dzawrt-dashboard/description
  Dashboard modern di Status > Dashboard: modem, system load,
  network traffic semua WAN, clients, WiFi, DzaTunnel.
endef
define Build/Compile
endef
define Package/dzawrt-dashboard/install
	$(INSTALL_DIR) $(1)/www/luci-static/dzawrt-dashboard
	$(INSTALL_DATA) ./files/www/luci-static/dzawrt-dashboard/* $(1)/www/luci-static/dzawrt-dashboard/
	$(INSTALL_DIR) $(1)/www/luci-static/resources/view/status
	$(INSTALL_DATA) ./files/www/luci-static/resources/view/status/dashboard.js $(1)/www/luci-static/resources/view/status/
	$(INSTALL_DIR) $(1)/usr/share/luci/menu.d
	$(INSTALL_DATA) ./files/usr/share/luci/menu.d/dzawrt-dashboard.json $(1)/usr/share/luci/menu.d/
	$(INSTALL_DIR) $(1)/usr/libexec/rpcd
	$(INSTALL_BIN) ./files/usr/libexec/rpcd/dzawrt-dashboard $(1)/usr/libexec/rpcd/
	$(INSTALL_DIR) $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DATA) ./files/usr/share/rpcd/acl.d/dzawrt-dashboard.json $(1)/usr/share/rpcd/acl.d/
endef
define Package/dzawrt-dashboard/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || { rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache; /etc/init.d/rpcd restart 2>/dev/null; }
echo "DzaWrt Dashboard 6.5-r1 installed. Open LuCI Status > Dashboard."
exit 0
endef
$(eval $(call BuildPackage,dzawrt-dashboard))
