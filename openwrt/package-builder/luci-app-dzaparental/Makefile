# luci-app-dzaparental — GUI DzaParental, dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-dzaparental
PKG_VERSION:=5.1
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=Farid

LUCI_TITLE:=LuCI app dzaparental — dashboard & kontrol
LUCI_DEPENDS:=+luci-base +dzaparental
LUCI_PKGARCH:=all
# Backend rpcd wajib executable di dalam package, sama seperti
# luci-app-optimasi-starlink: checkout GitHub Actions memberi mode
# 644 dan rpcd melewati plugin non-executable. PKG_FILE_MODES
# memaksa 0755 saat packaging .ipk/.apk; postinst chmod cadangan.
PKG_FILE_MODES:=/usr/libexec/rpcd/dzaparental:root:root:0755

# Postinst pola repo ini: bersihkan cache LuCI, lalu jadwalkan
# reload rpcd/uhttpd di latar berbatas waktu. Tidak ada restart
# layanan sinkron dan postinst tidak pernah menunggu layanan.
# Di image/rootfs offline (IPKG_INSTROOT) rpcd memindai plugin
# saat start, jadi tidak perlu reload apa pun.
define Package/luci-app-dzaparental/postinst
#!/bin/sh
if [ -n "$$IPKG_INSTROOT" ]; then
	chmod 755 "$$IPKG_INSTROOT/usr/libexec/rpcd/dzaparental" 2>/dev/null
else
	chmod 755 /usr/libexec/rpcd/dzaparental 2>/dev/null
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
echo "DzaParental 5.1-r1 - dibuat oleh DzaWrt"
echo "Web UI : LuCI > Services > Parental Control"
echo "Enable : nyalakan Saklar Utama di Web UI (bawaan OFF), lalu segarkan LuCI"
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk
$(eval $(call BuildPackage,luci-app-dzaparental))
