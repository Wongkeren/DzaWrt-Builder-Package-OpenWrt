# control-manager - Control Manager, dibuat oleh DzaWrt
# Penyaring DNS ringan model baru: dashboard, query log, filters,
# blokir per perangkat, pengaturan DNS. Tanpa daemon DNS baru:
# dnsmasq grup per profil + nft redirect + DoH instance sendiri.
#
# KEAMANAN BOOT: TIDAK ada init script, rc.d, uci-defaults, procd
# trigger, atau reload trigger. Saklar bawaan OFF = install dan
# reboot diam total. Resume hanya hotplug LAN ifup sesudah IP LAN
# siap, dan hotplug keluar seketika bila saklar mati. Forwards DNS
# utama hanya difokuskan ke 127.0.0.1#55401 sesudah ON + apply
# berhasil + LAN siap (cadangan persis /etc/controlmanager/
# main-dns.bak, pulih persis saat OFF/stop/fail-open/watchdog).
include $(TOPDIR)/rules.mk

PKG_NAME:=control-manager
PKG_VERSION:=1.1
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt

include $(INCLUDE_DIR)/package.mk

define Package/control-manager
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Control Manager (dibuat oleh DzaWrt) - penyaring DNS ringan, blokir per perangkat
  DEPENDS:=+dnsmasq-full +nftables +https-dns-proxy +curl +ca-bundle +jsonfilter +coreutils-timeout
  PKGARCH:=all
endef

define Package/control-manager/description
  Dibuat oleh DzaWrt. Control Manager 1.1: penyaring DNS ringan untuk
  OpenWrt dengan dashboard (total query, diblokir, persen, rata-rata
  proses, top domain/perangkat, grafik jam), Query Log detail,
  Filters satu tempat (blocklist GitHub AdGuard DNS filter/HaGeZi
  Light/StevenBlack, whitelist, custom rules, DNS rewrites, interval
  update), daftar Web Porn tertanam, blokir per perangkat per
  kategori (Anti Iklan, Web Porn, Sosmed, Streaming, YouTube,
  TikTok, WhatsApp, Games, E-Wallet) plus jadwal, dan pengaturan
  DNS (upstream DoH/plain, bootstrap, fallback, cache, parallel,
  mode blokir, safe search). Web Porn global (parental) berdiri
  sendiri dari filtering dan melindungi perangkat filter-sendiri
  kecuali dimatikan eksplisit per perangkat. Model ringan tanpa
  daemon DNS baru dan tanpa init boot: saklar OFF berarti diam
  total dan reboot aman; layanan hanya jalan manual dari LuCI/CLI,
  resume sesudah reboot lewat hotplug LAN sesudah IP LAN siap.
  Sesudah apply berhasil, Forwards DNS utama fokus hanya
  127.0.0.1#55401 + noresolv agar query ke IP router ikut terfilter;
  Forwards+noresolv lama dicadangkan persis sekali di
  /etc/controlmanager/main-dns.bak dan dipulihkan persis saat
  OFF/stop/fail-open/watchdog grup mati. Boot-safety
  berlapis: watchdog fail-open, deteksi bentrok/loop DNS lokal lain
  batal aman, apply atomik rollback. Anti-bypass DoH/DoT/ECH
  canary, SNI filter opsional, statistik per perangkat,
  ekspor/impor + backup otomatis, update anti-anjlok. GUI di
  luci-app-control-manager (Services > Control Manager).
endef

define Package/control-manager/conffiles
/etc/config/controlmanager
endef

define Build/Compile
endef

define Package/control-manager/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/controlmanager $(1)/usr/bin/controlmanager
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/controlmanager.config $(1)/etc/config/controlmanager
	$(INSTALL_DIR) $(1)/etc/controlmanager/lists
	$(INSTALL_DATA) ./files/lists/*.list $(1)/etc/controlmanager/lists/
	$(INSTALL_DIR) $(1)/etc/controlmanager/cache
	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_BIN) ./files/99-controlmanager $(1)/etc/hotplug.d/iface/99-controlmanager
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/controlmanager.keep $(1)/lib/upgrade/keep.d/controlmanager
endef

define Package/control-manager/postinst
#!/bin/sh
# Install diam total: tidak start layanan, tidak enable apa pun,
# tidak restart/reload layanan lain. Saklar bawaan OFF.
[ -n "$$IPKG_INSTROOT" ] && exit 0
echo ""
echo "============================================================"
echo " Control Manager 1.1 terpasang (dibuat oleh DzaWrt)"
echo " Saklar utama bawaan OFF: reboot aman, belum memfilter."
echo " Forwards DNS utama belum disentuh saat install/boot."
echo " Langkah: 1) reboot dulu saklar OFF, pastikan LuCI normal."
echo "          2) LuCI > Services > Control Manager > nyalakan."
echo "          3) Matikan kapan saja: internet langsung normal."
echo " CLI: controlmanager status|start|stop|apply|update|log"
echo "============================================================"
exit 0
endef

define Package/control-manager/prerm
#!/bin/sh
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || {
			# Lepas filter bersih sebelum dicopot.
			timeout 30 /usr/bin/controlmanager stop >/dev/null 2>&1
		}
		;;
esac
exit 0
endef

$(eval $(call BuildPackage,control-manager))
