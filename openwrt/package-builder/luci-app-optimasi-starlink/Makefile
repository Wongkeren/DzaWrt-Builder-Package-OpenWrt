# luci-app-optimasi-starlink — GUI Optimasi Starlink, dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-optimasi-starlink
PKG_VERSION:=1.0
PKG_RELEASE:=8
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

# Postinst ringan pola resmi OpenWrt: bersihkan cache LuCI, lalu
# jadwalkan reload rpcd/uhttpd di latar berbatas waktu. Tidak ada
# restart layanan sinkron (restart rpcd dari postinst terbukti di
# hardware 24.10.8 mematikan ubus total sampai reboot), tidak ada
# panggilan ubus saat install/boot awal, dan postinst tidak pernah
# menunggu layanan. Di image/rootfs offline (IPKG_INSTROOT) rpcd
# memindai plugin saat start, jadi tidak perlu reload apa pun.
define Package/luci-app-optimasi-starlink/postinst
#!/bin/sh
if [ -n "$$IPKG_INSTROOT" ]; then
	chmod 755 "$$IPKG_INSTROOT/usr/libexec/rpcd/optimasi-starlink" 2>/dev/null
else
	chmod 755 /usr/libexec/rpcd/optimasi-starlink 2>/dev/null
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	(
		sleep "$${DZAWRT_RELOAD_DELAY:-2}"
		for s in rpcd uhttpd; do
			[ -x "/etc/init.d/$$s" ] || continue
			"/etc/init.d/$$s" reload >/dev/null 2>&1 &
			p=$$!; i=0
			while kill -0 "$$p" 2>/dev/null && [ "$$i" -lt 10 ]; do
				sleep 1; i=$$((i + 1))
			done
			kill -TERM "$$p" 2>/dev/null; sleep 1
			kill -KILL "$$p" 2>/dev/null
			wait "$$p" 2>/dev/null
		done
	) </dev/null >/dev/null 2>&1 &
fi
echo "Optimasi Starlink 1.0-r8 - dibuat oleh DzaWrt"
echo "Web UI : LuCI > Services > Optimasi Starlink"
echo "Link   : http://192.168.1.1/cgi-bin/luci/admin/services/optimasi-starlink (port 80, sesuaikan IP router)"
echo "Enable : nyalakan Saklar Utama di Web UI (bawaan OFF), lalu segarkan LuCI"
echo "Disable: matikan Saklar Utama di Web UI (semua optimasi dibalikkan ke nilai lama)"
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk
$(eval $(call BuildPackage,luci-app-optimasi-starlink))
