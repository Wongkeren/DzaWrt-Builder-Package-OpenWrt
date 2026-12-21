# luci-app-dzaparental — paket LuCI resmi (feed)
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-dzaparental
PKG_VERSION:=6.3
PKG_RELEASE:=1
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

# Postinst khusus: bersihkan cache LuCI dan daftarkan plugin rpcd
# TANPA me-restart rpcd. Bukti hardware 24.10.8 (21-12-2026): postinst
# lama menjalankan "/etc/init.d/rpcd restart" dan sesudah tiap install
# ubus mati total (LuCI "Unable to establish ubus connection", init
# script "Failed to connect to ubus") sampai STB di-reboot. rpcd cukup
# di-reload (SIGHUP): rpcd memindai ulang /usr/libexec/rpcd + ACL dan
# mendaftarkan objek dzaparental, koneksi ubus dan sesi LuCI tetap
# hidup, tidak perlu reboot. Bila objek belum terdaftar sesudah
# reload, kirim SIGHUP langsung ke proses rpcd sekali lagi; JANGAN
# pernah restart rpcd dari postinst. Guard IPKG_INSTROOT untuk
# rootfs/imagebuilder (di first boot rpcd memindai plugin saat start).
define Package/luci-app-dzaparental/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload 2>/dev/null
	if command -v ubus >/dev/null 2>&1 && \
	   ! ubus list dzaparental >/dev/null 2>&1; then
		for p in $$(pidof rpcd 2>/dev/null); do
			kill -HUP "$$p" 2>/dev/null
		done
	fi
	/etc/init.d/uhttpd reload 2>/dev/null
}
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
$(eval $(call BuildPackage,luci-app-dzaparental))
