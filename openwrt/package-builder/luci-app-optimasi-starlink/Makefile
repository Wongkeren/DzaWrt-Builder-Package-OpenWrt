# luci-app-optimasi-starlink — GUI Optimasi Starlink, dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-optimasi-starlink
PKG_VERSION:=1.0
PKG_RELEASE:=7
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt

LUCI_TITLE:=LuCI app Optimasi Starlink (dibuat oleh DzaWrt)
LUCI_DEPENDS:=+luci-base +optimasi-starlink
LUCI_PKGARCH:=all
# Backend rpcd wajib executable di dalam package. Checkout GitHub
# Actions memberi mode 644 pada berkas root/ (mode executable tidak
# ikut snapshot), dan rpcd melewati plugin non-executable sehingga
# objek ubus optimasi-starlink tidak terdaftar (RPCError -32000
# Object not found) walau menu LuCI tampil. PKG_FILE_MODES memaksa
# 0755 saat packaging .ipk/.apk; postinst chmod sebagai cadangan.
PKG_FILE_MODES:=/usr/libexec/rpcd/optimasi-starlink:root:root:0755

# Postinst: bersihkan cache LuCI dan daftarkan plugin rpcd TANPA
# me-restart rpcd. Bukti hardware 24.10.8 (21-12-2026):
# postinst yang menjalankan "/etc/init.d/rpcd restart" membuat ubus
# mati total sesudah install (LuCI "Unable to establish ubus
# connection") sampai router di-reboot. rpcd cukup di-reload
# (SIGHUP): plugin /usr/libexec/rpcd + ACL dipindai ulang dan objek
# optimasi-starlink terdaftar, koneksi ubus dan sesi LuCI tetap
# hidup, tidak perlu reboot. Bila objek belum terdaftar sesudah
# reload, kirim SIGHUP langsung ke proses rpcd sekali lagi; JANGAN
# pernah restart rpcd dari postinst. Guard IPKG_INSTROOT untuk
# rootfs/imagebuilder (di first boot rpcd memindai plugin saat start).
define Package/luci-app-optimasi-starlink/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	chmod 755 /usr/libexec/rpcd/optimasi-starlink 2>/dev/null
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload 2>/dev/null
	if command -v ubus >/dev/null 2>&1 && \
	   ! ubus list optimasi-starlink >/dev/null 2>&1; then
		for p in $$(pidof rpcd 2>/dev/null); do
			kill -HUP "$$p" 2>/dev/null
		done
	fi
	/etc/init.d/uhttpd reload 2>/dev/null
}
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk
$(eval $(call BuildPackage,luci-app-optimasi-starlink))
