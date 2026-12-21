# dzaparental — paket OpenWrt resmi (feed)
# Rombak terbaik di atas skrip satu-file v3.58: UCI /etc/config/parental,
# tanpa PIN/GUI HTTPS terpisah (GUI = luci-app-dzaparental, login LuCI).
include $(TOPDIR)/rules.mk

PKG_NAME:=dzaparental
PKG_VERSION:=6.4
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later
PKG_MAINTAINER:=DzaWrt
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/dzaparental
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=Parental control DzaWrt — mesin filter (rombak resmi)
  # Dependensi dibuktikan dari perintah yang benar-benar dipakai files/*:
  #   nft (engine/sni/prerm) -> nftables; iptables/ip6tables + -m string
  #   -> iptables-nft, ip6tables-nft, iptables-mod-filter; ip neigh ->
  #   ip (virtual: dipenuhi ip-tiny maupun ip-full, jadi tidak bentrok
  #   saat Nikki/Tomato membawa ip-full — perbaikan 4.1, tanpa shim);
  #   conntrack -D/-F -> conntrack; sha256sum -> coreutils-sha256sum;
  #   flock (update.sh) -> flock; wget https daftar online -> BusyBox wget +
  #   libustream-mbedtls + ca-bundle; dnsmasq per grup -> dnsmasq-full
  #   (Provides: dnsmasq, menggantikan varian dnsmasq biasa);
  #   socat+curl untuk proxy DoH internal dzaparental sendiri (5.4,
  #   tanpa paket https-dns-proxy). base64/timeout TIDAK dipakai mesin 4.0,
  #   jadi tidak dinyatakan. uci/ubus/jshn/logger = base system.
  DEPENDS:=+dnsmasq-full +socat +nftables +iptables-nft +ip6tables-nft +iptables-mod-filter +conntrack +coreutils-sha256sum +ca-bundle +libustream-mbedtls +curl +ip +flock +coreutils-timeout
  PKGARCH:=all
endef

define Package/dzaparental/description
  Dibuat oleh DzaWrt. Rombak resmi dari skrip satu file v3.58: dnsmasq per grup, nft inet
  parental, SNI iptables-nft, kategori/sub Games-Sosmed-Streaming,
  whitelist menang DNS+SNI, blocklist, anti-iklan, Web Porn, log query
  persisten dengan rotasi umur, jam malam, DoH. Konfigurasi UCI
  /etc/config/parental, tanpa init boot/rc.d (layanan manual procd sesudah LAN siap), hook prerm/postinst benar, migrasi
  /etc/parental lama ke UCI sekali jalan. Tanpa PIN default, tanpa GUI
  HTTPS 18099 (GUI ada di luci-app-dzaparental).
endef

define Package/dzaparental/conffiles
/etc/config/parental
/etc/parental/white
/etc/parental/black
endef

# Paket shell murni: tidak ada kompilasi biner.
define Build/Compile
endef

define Package/dzaparental/install
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) ./files/dzaparental $(1)/usr/sbin/dzaparental
	# Nama pendek di PATH semua terminal (LuCI ttyd tidak selalu memuat
	# /usr/sbin): `dzaparental backup/apply/status` harus langsung jalan.
	$(INSTALL_DIR) $(1)/usr/bin
	$(LN) ../sbin/dzaparental $(1)/usr/bin/dzaparental
	$(INSTALL_DIR) $(1)/usr/lib/dzaparental
	$(INSTALL_BIN) ./files/common.sh $(1)/usr/lib/dzaparental/common.sh
	$(INSTALL_BIN) ./files/engine.sh $(1)/usr/lib/dzaparental/engine.sh
	$(INSTALL_BIN) ./files/sni.sh $(1)/usr/lib/dzaparental/sni.sh
	$(INSTALL_BIN) ./files/sched.sh $(1)/usr/lib/dzaparental/sched.sh
	$(INSTALL_BIN) ./files/doh-proxy.sh $(1)/usr/lib/dzaparental/doh-proxy.sh
	$(INSTALL_BIN) ./files/boot-wait.sh $(1)/usr/lib/dzaparental/boot-wait.sh
	$(INSTALL_BIN) ./files/flush.sh $(1)/usr/lib/dzaparental/flush.sh
	$(INSTALL_BIN) ./files/update.sh $(1)/usr/lib/dzaparental/update.sh
	$(INSTALL_BIN) ./files/autoupdate.sh $(1)/usr/lib/dzaparental/autoupdate.sh
	# Unduh daftar otomatis saat interface naik (4.1-r3); berkas
	# milik paket, copot paket = hook ikut hilang, tanpa cron.
	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_BIN) ./files/hotplug-iface $(1)/etc/hotplug.d/iface/99-dzaparental
	$(INSTALL_BIN) ./files/migrate.sh $(1)/usr/lib/dzaparental/migrate.sh
	$(INSTALL_DIR) $(1)/usr/share/dzaparental/lists
	$(INSTALL_DATA) ./files/lists/games.yaml $(1)/usr/share/dzaparental/lists/games.yaml
	$(INSTALL_DATA) ./files/lists/sosmed.yaml $(1)/usr/share/dzaparental/lists/sosmed.yaml
	$(INSTALL_DATA) ./files/lists/streaming.yaml $(1)/usr/share/dzaparental/lists/streaming.yaml
	$(INSTALL_DATA) ./files/lists/tiktok.yaml $(1)/usr/share/dzaparental/lists/tiktok.yaml
	$(INSTALL_DATA) ./files/lists/youtube.yaml $(1)/usr/share/dzaparental/lists/youtube.yaml
	$(INSTALL_DATA) ./files/lists/whatsapp.yaml $(1)/usr/share/dzaparental/lists/whatsapp.yaml
	$(INSTALL_DATA) ./files/lists/ewallet.yaml $(1)/usr/share/dzaparental/lists/ewallet.yaml
	$(INSTALL_DATA) ./files/lists/meta.yaml $(1)/usr/share/dzaparental/lists/meta.yaml
	# Daftar bawaan Anti Iklan + Web Porn (4.1-r2): engine src() sudah
	# menunjuk file ini, tetapi paket lama tidak membundelnya sehingga
	# fresh install offline tidak punya daftar ads/dewasa sama sekali.
	$(INSTALL_DATA) ./files/lists/antiiklan.yaml $(1)/usr/share/dzaparental/lists/antiiklan.yaml
	$(INSTALL_DATA) ./files/lists/adult.yaml $(1)/usr/share/dzaparental/lists/adult.yaml
	$(INSTALL_DATA) ./files/subs $(1)/usr/share/dzaparental/subs
	# 6.3 TANPA INIT BOOT (bukti hardware Farid 21-12-2026: fresh
	# install 6.2 saklar OFF lalu reboot tetap stuck sesudah procd
	# ubus, Ethernet link down, ping/LuCI mati — sama seperti
	# JarvisWrt dulu). Skrip layanan TIDAK dipasang ke /etc/init.d
	# dan TIDAK di-enable: tidak ada rc.d, procd tidak menjalankan
	# apa pun dari dzaparental saat boot, saklar nyala maupun mati.
	# Skrip tetap ada sebagai engine manual di /usr/lib/dzaparental
	# (nama berkas dzaparental agar nama layanan procd tetap
	# dzaparental) dan hanya dijalankan sesudah sistem hidup:
	# toggle LuCI/CLI, atau hotplug LAN ifup + boot-wait bila
	# Saklar Utama nyala (filter resume sesudah LAN/DHCP siap).
	$(INSTALL_BIN) ./files/dzaparental.init $(1)/usr/lib/dzaparental/dzaparental
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/dzaparental.config $(1)/etc/config/parental
	$(INSTALL_DIR) $(1)/etc/parental
	$(INSTALL_DIR) $(1)/etc/parental/log
	$(INSTALL_DIR) $(1)/etc/parental/remote
	$(INSTALL_DIR) $(1)/etc/parental/lists
	$(INSTALL_CONF) ./files/white $(1)/etc/parental/white
	$(INSTALL_CONF) ./files/black $(1)/etc/parental/black
	# 6.3: TIDAK ada uci-defaults. Migrasi hanya dari postinst
	# (konteks install manual, sistem sudah hidup); config UCI
	# bawaan paket sudah format terkini untuk image tertanam.
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/dzaparental.keep $(1)/lib/upgrade/keep.d/dzaparental
endef

# Hook resmi: bedakan install baru, upgrade, dan remove.
# opkg memanggil prerm dengan argumen remove/upgrade; apk memakai script
# pre-deinstall (tanpa argumen upgrade), jadi argumen kosong = remove.
define Package/dzaparental/postinst
#!/bin/sh
[ -n "$$IPKG_INSTROOT" ] || {
	mkdir -p /etc/parental/log /etc/parental/remote /etc/parental/lists
	/usr/lib/dzaparental/migrate.sh
	# 6.3: bersihkan kehadiran boot versi lama (<=6.2): symlink
	# rc.d hasil enable + init lama + uci-defaults lama. opkg/apk
	# tidak menghapus symlink rc.d buatan enable, jadi dibuang
	# eksplisit di sini agar reboot berikutnya benar-benar tanpa
	# dzaparental di jalur boot.
	rm -f /etc/rc.d/S*dzaparental /etc/rc.d/K*dzaparental
	rm -f /etc/init.d/dzaparental /etc/uci-defaults/99-dzaparental-migrate

	# 6.4: bersihkan sisa persisten pengarahan DNS utama era
	# 5.5-6.2 (127.0.0.1#55353/#538x + noresolv) BILA saklar mati.
	# Sisa ini hidup di /etc/config/dhcp melewati uninstall/fresh
	# install, jadi reboot berikutnya dnsmasq utama menunjuk port
	# mati. Hanya edit UCI (berlaku boot berikutnya), tanpa
	# restart dnsmasq saat install, tanpa menyentuh layanan lain.
	# Server pengguna lain dipertahankan; kosong = Google
	# 8.8.8.8/8.8.4.4 (bawaan Farid). Saklar nyala tidak disentuh:
	# engine yang mengelola DNS utama sesudah LAN siap.
	if [ "$$(uci -q get parental.main.enabled)" != 1 ]; then
		_dz_dirty=0
		for _s in $$(uci -q get dhcp.@dnsmasq[0].server); do
			case "$$_s" in
				127.0.0.1#553*|127.0.0.1#538*)
					uci del_list dhcp.@dnsmasq[0].server="$$_s" && _dz_dirty=1 ;;
			esac
		done
		if [ -z "$$(uci -q get dhcp.@dnsmasq[0].server)" ]; then
			uci add_list dhcp.@dnsmasq[0].server='8.8.8.8'
			uci add_list dhcp.@dnsmasq[0].server='8.8.4.4'
			_dz_dirty=1
		fi
		if [ -n "$$(uci -q get dhcp.@dnsmasq[0].noresolv)" ]; then
			uci -q delete dhcp.@dnsmasq[0].noresolv && _dz_dirty=1
		fi
		[ "$$_dz_dirty" = 1 ] && uci commit dhcp
	fi
	# Fresh install: layanan belum terdaftar di procd, jadi restart
	# mencetak "Command failed: ubus call service delete ... (Not
	# found)" yang menakutkan walau paket terpasang beres (laporan
	# Farid 2026-12-18). Start saja bila belum terdaftar; upgrade
	# dengan layanan terdaftar tetap restart agar mesin baru dipakai.
	# Cek instance-nya, bukan namanya: procd bisa membalas nama
	# layanan walau belum ada instance terdaftar (fresh install
	# Farid tetap kena Command failed dengan cek nama saja).
	# stderr init juga dibuang: pesan procd bukan error install.
	# 6.0: install TIDAK memulai layanan bila Saklar Utama mati
	# (fresh install belum aktif = nol sentuhan runtime).
	# 6.3: TIDAK ada enable sama sekali; saklar nyala = start
	# manual sekarang (sistem sudah hidup), resume sesudah reboot
	# lewat hotplug LAN ifup, bukan init boot. Saklar mati =
	# stop bila instance lama masih jalan, selain itu diam total.
	if [ "$$(uci -q get parental.main.enabled)" = 1 ]; then
		if ubus call service list '{"name":"dzaparental"}' 2>/dev/null | grep -Eq '"instances":\{[^}]'; then
			/usr/lib/dzaparental/dzaparental restart 2>/dev/null
		else
			/usr/lib/dzaparental/dzaparental start 2>/dev/null
		fi
	elif ubus call service list '{"name":"dzaparental"}' 2>/dev/null | grep -Eq '"instances":\{[^}]'; then
		/usr/lib/dzaparental/dzaparental stop 2>/dev/null
	fi
	# TIDAK mengunduh daftar saat install (keputusan Farid 15:03,
	# install harus terasa cepat). Unduhan otomatis jalan saat
	# Saklar Utama dinyalakan: backend UI memicu autoupdate force,
	# hotplug iface + sched tiap menit jadi jaring pengaman selama
	# master aktif dan internet terdeteksi.
}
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
				/usr/lib/dzaparental/dzaparental stop 2>/dev/null
			fi
			rm -f /etc/rc.d/S*dzaparental /etc/rc.d/K*dzaparental /etc/init.d/dzaparental
			# SNI dibersihkan eksplisit juga, jangan hanya mengandalkan stop
			# (init bisa gagal berhenti bila procd bermasalah).
			[ -x /usr/lib/dzaparental/sni.sh ] && /usr/lib/dzaparental/sni.sh clear
			nft delete table inet parental 2>/dev/null
			nft delete table inet parental_jeda 2>/dev/null
			# Kembalikan flow offloading yang dimatikan saat migrasi.
			if [ -f /etc/parental.offload ]; then
				uci set firewall.@defaults[0].flow_offloading=1
				grep -q hw /etc/parental.offload && \
					uci set firewall.@defaults[0].flow_offloading_hw=1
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
