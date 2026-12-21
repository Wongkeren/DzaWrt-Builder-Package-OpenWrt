# luci-app-dzaparental — paket LuCI resmi (feed)
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-dzaparental
PKG_VERSION:=5.2
PKG_RELEASE:=10
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt

LUCI_TITLE:=LuCI app dzaparental — dashboard & kontrol (dibuat oleh DzaWrt)
LUCI_DEPENDS:=+luci-base +dzaparental
LUCI_PKGARCH:=all

# Struktur LuCI modern:
#   htdocs/luci-static/resources/view/dzaparental/overview.js (view JavaScript)
#   root/usr/share/luci/menu.d/luci-app-dzaparental.json      (menu Services)
#   root/usr/share/rpcd/acl.d/luci-app-dzaparental.json       (izin rpcd)
#   root/usr/libexec/rpcd/dzaparental                         (backend ubus)
# Konfigurasi UCI /etc/config/parental milik paket dzaparental (conffiles di sana).

# Postinst khusus (menggantikan bawaan luci.mk yang hanya rpcd reload):
# bukti lapangan 24.10.8, objek rpcd dzaparental tidak terdaftar sesudah
# install (RPCError Object not found) sampai reboot. Restart rpcd agar
# plugin /usr/libexec/rpcd/dzaparental terdaftar, bersihkan cache LuCI,
# reload uhttpd secukupnya. Guard IPKG_INSTROOT untuk rootfs/imagebuilder.
define Package/luci-app-dzaparental/postinst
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

# call BuildPackage - OpenWrt buildroot signature
$(eval $(call BuildPackage,luci-app-dzaparental))
