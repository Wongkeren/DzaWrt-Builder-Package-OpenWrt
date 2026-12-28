# dzaparental — parental control DzaWrt, paket OpenWrt resmi (feed)
include $(TOPDIR)/rules.mk

PKG_NAME:=dzaparental
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=Farid

include $(INCLUDE_DIR)/package.mk

define Package/dzaparental
  SECTION:=net
  CATEGORY:=Network
  TITLE:=DzaParental — parental control (dibuat oleh DzaWrt) — mesin
  # libustream-mbedtls adalah nama virtual yang disediakan
  # libustream-mbedtls20201210 di 24.10 maupun 25.12, jadi
  # dependensi yang sama benar untuk .ipk dan .apk.
  DEPENDS:=+ca-bundle +conntrack +coreutils-sha256sum +curl \
	+dnsmasq-full +flock +https-dns-proxy +ip +ip6tables-nft \
	+iptables-mod-filter +iptables-nft +libustream-mbedtls +nftables
  PKGARCH:=all
endef

define Package/dzaparental/description
  Rombak resmi dari skrip satu file v3.58: dnsmasq per grup, nft
  inet parental, SNI iptables-nft, kategori/sub
  Games-Sosmed-Streaming, whitelist menang DNS+SNI, blocklist,
  anti-iklan, Web Porn, log query persisten dengan rotasi umur,
  jam malam, DoH. Konfigurasi UCI /etc/config/parental, init
  procd, hook prerm/postinst benar, migrasi /etc/parental lama ke
  UCI sekali jalan. Tanpa PIN default, tanpa GUI HTTPS 18099
  (GUI ada di luci-app-dzaparental). Saklar Utama bawaan OFF.
endef

define Package/dzaparental/conffiles
/etc/config/parental
/etc/parental/white
/etc/parental/black
endef

define Build/Compile
endef

define Package/dzaparental/install
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/etc/config/parental $(1)/etc/config/parental
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/etc/init.d/dzaparental $(1)/etc/init.d/dzaparental
	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_BIN) ./files/etc/hotplug.d/iface/99-dzaparental-autoupdate $(1)/etc/hotplug.d/iface/99-dzaparental-autoupdate
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/etc/uci-defaults/99-dzaparental-migrate $(1)/etc/uci-defaults/99-dzaparental-migrate
	$(INSTALL_DIR) $(1)/etc/parental/lists $(1)/etc/parental/log $(1)/etc/parental/remote
	$(INSTALL_CONF) ./files/etc/parental/black $(1)/etc/parental/black
	$(INSTALL_CONF) ./files/etc/parental/white $(1)/etc/parental/white
	$(INSTALL_DIR) $(1)/usr/lib/dzaparental
	$(INSTALL_BIN) ./files/usr/lib/dzaparental/*.sh $(1)/usr/lib/dzaparental/
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) ./files/usr/sbin/dzaparental $(1)/usr/sbin/dzaparental
	$(INSTALL_DIR) $(1)/usr/bin
	ln -sf ../sbin/dzaparental $(1)/usr/bin/dzaparental
	$(INSTALL_DIR) $(1)/usr/share/dzaparental/lists
	$(INSTALL_DATA) ./files/usr/share/dzaparental/subs $(1)/usr/share/dzaparental/subs
	$(INSTALL_DATA) ./files/usr/share/dzaparental/lists/*.yaml $(1)/usr/share/dzaparental/lists/
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/lib/upgrade/keep.d/dzaparental $(1)/lib/upgrade/keep.d/dzaparental
endef

define Package/dzaparental/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	mkdir -p /etc/parental/log /etc/parental/remote /etc/parental/lists
	/usr/lib/dzaparental/migrate.sh
	/etc/init.d/dzaparental enable
	# Fresh install: layanan belum terdaftar di procd, jadi restart
	# mencetak "Command failed: ubus call service delete ... (Not
	# found)" yang menakutkan walau paket terpasang beres (laporan
	# Farid 2026-12-18). Start saja bila belum terdaftar; upgrade
	# dengan layanan terdaftar tetap restart agar mesin baru dipakai.
	# Cek instance-nya, bukan namanya: procd bisa membalas nama
	# layanan walau belum ada instance terdaftar (fresh install
	# Farid tetap kena Command failed dengan cek nama saja).
	# stderr init juga dibuang: pesan procd bukan error install.
	if ubus call service list '{"name":"dzaparental"}' 2>/dev/null | grep -Eq '"instances":\{[^}]'; then
		/etc/init.d/dzaparental restart 2>/dev/null
	else
		/etc/init.d/dzaparental start 2>/dev/null
	fi
	# TIDAK mengunduh daftar saat install (keputusan Farid 15:03,
	# install harus terasa cepat). Unduhan otomatis jalan saat
	# Saklar Utama dinyalakan: backend UI memicu autoupdate force,
	# hotplug iface + sched tiap menit jadi jaring pengaman selama
	# master aktif dan internet terdeteksi.
}
echo "DzaParental 1.0-r1 - dibuat oleh DzaWrt"
echo "Web UI : LuCI > Services > Parental Control (luci-app-dzaparental)"
echo "Enable : nyalakan Saklar Utama di Web UI (bawaan OFF)"
exit 0
endef

define Package/dzaparental/prerm
#!/bin/sh
# Hanya remove yang menghentikan layanan; upgrade membiarkannya jalan
# (postinst versi baru yang me-restart).
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || {
			# Stop hanya bila terdaftar di procd, alasan sama
			# seperti postinst: jangan cetak "Command failed"
			# saat layanan memang sudah tidak jalan.
			if ubus call service list '{"name":"dzaparental"}' 2>/dev/null | grep -Eq '"instances":\{[^}]'; then
				/etc/init.d/dzaparental stop 2>/dev/null
			fi
			/etc/init.d/dzaparental disable
			# SNI dibersihkan eksplisit juga, jangan hanya mengandalkan stop
			# (init bisa gagal berhenti bila procd bermasalah).
			[ -x /usr/lib/dzaparental/sni.sh ] && /usr/lib/dzaparental/sni.sh clear
			nft delete table inet parental 2>/dev/null
			nft delete table inet parental_jeda 2>/dev/null
			# Kembalikan flow offloading yang dimatikan saat migrasi.
			if [ -f /etc/parental.offload ]; then
				uci set firewall.@defaults[0].flow_offloading=1
				grep -q hw /etc/parental.offload && uci set firewall.@defaults[0].flow_offloading_hw=1
				uci commit firewall
				/etc/init.d/firewall restart >/dev/null 2>&1
				rm -f /etc/parental.offload
			fi
		}
		;;
	upgrade)
		;;
esac
exit 0
endef

define Package/dzaparental/postrm
#!/bin/sh
# ipk: postrm dipanggil dengan remove|upgrade. apk: postrm menjadi
# post-deinstall, hanya saat hapus, tanpa argumen. Upgrade tidak
# membersihkan apa pun; remove hanya membuang berkas runtime /tmp,
# konfigurasi (conffiles) dan log /etc/parental/log dipertahankan.
case "$$1" in
	remove|deconfigure|"")
		[ -n "$$IPKG_INSTROOT" ] || rm -f /tmp/parental.autoupdate /tmp/parental.update.status /tmp/parental.sni.sig /tmp/parental.sni.reason /tmp/parental.sig /tmp/parental.jeda /tmp/parental.rev /tmp/parental.applied
		;;
	upgrade)
		;;
esac
exit 0
endef

$(eval $(call BuildPackage,dzaparental))
