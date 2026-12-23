# Optimasi Starlink — paket OpenWrt resmi (feed), dibuat oleh DzaWrt
include $(TOPDIR)/rules.mk

PKG_NAME:=optimasi-starlink
PKG_VERSION:=1.0
PKG_RELEASE:=8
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
  (dilewati bila AdGuard Home aktif), rute dish siap bypass
  mode, MTU aman + MSS clamp, pantau dish. Master switch terpisah,
  semua perubahan bisa dibalik ke nilai lama. GUI di
  luci-app-optimasi-starlink. Postinst dan boot ringan: tidak ada
  restart layanan sinkron, tidak ada panggilan ubus, apply boot
  dijadwalkan di latar berbatas waktu dan idempotent.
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
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	echo "/etc/optimasi-starlink/" > $(1)/lib/upgrade/keep.d/optimasi-starlink
endef

# Postinst ringan pola resmi OpenWrt: hanya enable init (symlink),
# tanpa start/restart layanan, tanpa ubus, tanpa menunggu apa pun.
# Master bawaan OFF: tidak mengubah apa pun sampai pengguna
# menyalakan. Di image/rootfs offline (IPKG_INSTROOT) symlink rc.d
# dibuat langsung di rootfs agar init aktif sejak boot pertama.
define Package/optimasi-starlink/postinst
#!/bin/sh
if [ -n "$$IPKG_INSTROOT" ]; then
	mkdir -p "$$IPKG_INSTROOT/etc/rc.d" 2>/dev/null
	ln -sf ../init.d/optimasi-starlink "$$IPKG_INSTROOT/etc/rc.d/S95optimasi-starlink" 2>/dev/null
	ln -sf ../init.d/optimasi-starlink "$$IPKG_INSTROOT/etc/rc.d/K10optimasi-starlink" 2>/dev/null
else
	/etc/init.d/optimasi-starlink enable 2>/dev/null
fi
echo "Optimasi Starlink 1.0-r8 - dibuat oleh DzaWrt"
echo "Web UI : LuCI > Services > Optimasi Starlink"
echo "Link   : http://192.168.1.1/cgi-bin/luci/admin/services/optimasi-starlink (port 80, sesuaikan IP router)"
echo "Enable : nyalakan Saklar Utama di Web UI (bawaan OFF)"
echo "Disable: matikan Saklar Utama di Web UI (semua optimasi dibalikkan ke nilai lama)"
echo "Terminal: optimasi-starlink status | /etc/init.d/optimasi-starlink enable|disable"
exit 0
endef

define Package/optimasi-starlink/prerm
#!/bin/sh
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || {
			# Balikkan semua optimasi sebelum dicopot, berbatas
			# waktu keras agar remove tidak pernah menggantung.
			uci set optimasi-starlink.main.enabled=0 2>/dev/null
			uci commit optimasi-starlink 2>/dev/null
			/usr/bin/optimasi-starlink apply >/dev/null 2>&1 &
			p=$$!; i=0
			while kill -0 "$$p" 2>/dev/null && [ "$$i" -lt 45 ]; do
				sleep 1; i=$$((i + 1))
			done
			kill -TERM "$$p" 2>/dev/null; sleep 1
			kill -KILL "$$p" 2>/dev/null
			wait "$$p" 2>/dev/null
			/etc/init.d/optimasi-starlink disable 2>/dev/null
		}
		;;
esac
exit 0
endef

$(eval $(call BuildPackage,optimasi-starlink))
