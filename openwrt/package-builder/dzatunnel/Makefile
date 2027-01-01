# dzatunnel — DzaTunnel by DzaWrt, parental control with built-in Mihomo rules
include $(TOPDIR)/rules.mk

PKG_NAME:=dzatunnel
PKG_VERSION:=1.60.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0-or-later
PKG_MAINTAINER:=Farid

include $(INCLUDE_DIR)/package.mk

define Package/dzatunnel
  SECTION:=net
  CATEGORY:=Network
  TITLE:=DzaTunnel by DzaWrt — parental control with Mihomo rules
  # Dependencies match the proven DzaTunnel test package. The virtual
  # mihomo package is provided by mihomo-meta from the DzaWrt feed
  # added by scripts/build-packages.sh when dzatunnel is selected.
  DEPENDS:=+ca-bundle +curl +yq +firewall4 +ip-full \
	+kmod-inet-diag +kmod-nft-socket +kmod-nft-tproxy +kmod-tun \
	+kmod-dummy +mihomo +luci-base
  PKGARCH:=all
endef

define Package/dzatunnel/description
  Parental control combined with Mihomo in one LuCI menu
  (Services > DzaTunnel): profile and proxy editors, per-device
  categories, Game Performance, dashboard and query log. Nothing
  runs partially: choose a profile, Save & Apply, then tunnel,
  blocking, dashboard and log run together. Example profile and
  example accounts only; add your own VPN account in the Proxy tab.
  Ports: mixed 6890, DNS 6453, controller 127.0.0.1:7090.
endef

define Package/dzatunnel/conffiles
/etc/config/dzatunnel
endef

define Build/Compile
endef

define Package/dzatunnel/install
	$(INSTALL_DIR) $(1)
	$(CP) ./files/. $(1)/
	chmod 755 $(1)/etc/init.d/dzatunnel $(1)/usr/libexec/rpcd/dzatunnel
	chmod 755 $(1)/usr/lib/dzatunnel/*.sh
endef

define Package/dzatunnel/preinst
#!/bin/sh
# DzaTunnel 1.56.0-r1: back up old dzaparental-mihomo data before
# apk replaces files, so settings/profiles/accounts survive the
# rename to dzatunnel. Restored by post-install/post-upgrade.
ROOT=$${IPKG_INSTROOT:-}
OLD_BASE=$${DZ_OLD_BASE:-$$ROOT/etc/dzaparental-mihomo}
OLD_CONFIG=$${DZ_OLD_CONFIG:-$$ROOT/etc/config/dzaparental-mihomo}
MIG=$${DZ_MIGRATE_DIR:-/tmp/dzatunnel-migrate-1.26}
if [ -e "$$OLD_CONFIG" ] || [ -d "$$OLD_BASE" ]; then
  rm -rf "$$MIG" 2>/dev/null; mkdir -p "$$MIG" 2>/dev/null
  [ -f "$$OLD_CONFIG" ] && cp -a "$$OLD_CONFIG" "$$MIG/config" 2>/dev/null
  [ -d "$$OLD_BASE" ] && cp -a "$$OLD_BASE" "$$MIG/base" 2>/dev/null
fi
exit 0
endef

define Package/dzatunnel/postinst
#!/bin/sh
# 1.56.0-r1: hanya mihomo milik DzaTunnel (cmdline path
# dzatunnel/dzaparental-mihomo lama). Nikki/OpenClash tidak disentuh.
dz_mihomo_pids() {
  for _dzd in $${DZ_PROC:-/proc}/[0-9]*; do
    [ -r "$$_dzd/cmdline" ] || continue
    _dzcmd=$$(tr '\0' ' ' 2>/dev/null < "$$_dzd/cmdline") || continue
    case "$$_dzcmd" in
      *mihomo*"/etc/dzatunnel/"*|*mihomo*"/etc/dzaparental-mihomo/"*|*clash-meta*"/etc/dzatunnel/"*|*clash-meta*"/etc/dzaparental-mihomo/"*)
        echo "$${_dzd##*/}" ;;
    esac
  done
}
dz_mihomo_running() { [ -n "$$(dz_mihomo_pids)" ]; }
# Post-install/upgrade dzatunnel 1.56.0-r1.
# PENTING: apk menjalankan post-install saat pasang baru dan
# post-upgrade saat upgrade; keduanya wajib ada supaya seed
# profil/proxy dan restart rpcd jalan di dua jalur.
ROOT=$${IPKG_INSTROOT:-}
BASE=$${DZ_BASE:-$$ROOT/etc/dzatunnel}
SVC_LOG=$${DZ_SVC_LOG:-$$ROOT/var/log/dzatunnel-service.log}
mkdir -p "$$(dirname "$$SVC_LOG")" 2>/dev/null
SEED=$${DZ_SEED:-$$ROOT/usr/lib/dzatunnel/seed.sh}
# Install/update/upgrade menghentikan proses lama dulu
# (1.56.0-r1): mihomo/health/rc.common lama dibersihkan,
# lock basi dihapus, firewall/TUN diturunkan. Tunnel tidak
# dijalankan lagi otomatis; Save & Apply untuk menjalankan.
if [ -z "$$ROOT" ]; then
  for d in /proc/[0-9]*; do
    p=$${d##*/}; [ "$$p" = "$$$$" ] && continue
    [ -r "$$d/cmdline" ] || continue
    cmd=$$(tr '\0' ' ' 2>/dev/null < "$$d/cmdline") || continue
    case "$$cmd" in
      *dzatunnel/health.sh*|*dzatunnel/stop.sh*|*init.d/dzatunnel\ *|*dzaparental-mihomo/health.sh*|*dzaparental-mihomo/stop.sh*|*init.d/dzaparental-mihomo\ *)
        kill -9 "$$p" 2>/dev/null ;;
    esac
  done
  if dz_mihomo_running; then
    kill $$(dz_mihomo_pids) 2>/dev/null
    i=0; while dz_mihomo_running && [ "$$i" -lt 2 ]; do sleep 1; i=$$((i+1)); done
    dz_mihomo_running && kill -9 $$(dz_mihomo_pids) 2>/dev/null
    printf '%s post-install/upgrade 1.56.0-r1: proses mihomo lama dihentikan dulu\n' "$$(date '+%Y-%m-%d %H:%M:%S')" >> "$$SVC_LOG" 2>/dev/null
  fi
  [ -x "$$ROOT/usr/lib/dzatunnel/dnsmasq.sh" ] && "$$ROOT/usr/lib/dzatunnel/dnsmasq.sh" down >/dev/null 2>&1
  [ -x "$$ROOT/usr/lib/dzatunnel/firewall.sh" ] && "$$ROOT/usr/lib/dzatunnel/firewall.sh" down >/dev/null 2>&1
  rm -rf /tmp/dzatunnel-action.lock /tmp/dzatunnel-init.lock /tmp/dzatunnel-stop.lock /tmp/dzatunnel-health.lock /tmp/dzatunnel-delay.lock 2>/dev/null
  # Instance procd lama + lock rc.common dibersihkan (1.56.0-r1):
  # tertinggalnya membuat init start menggantung tanpa log.
  timeout -k 1 2 ubus call service delete '{"name":"dzatunnel"}' >/dev/null 2>&1
  timeout -k 1 2 ubus call service delete '{"name":"dzaparental-mihomo"}' >/dev/null 2>&1
  rm -f /var/lock/procd_dzatunnel.lock /var/lock/procd_dzaparental-mihomo.lock 2>/dev/null
fi


# Migration 1.56.0-r1: restore old dzaparental-mihomo data
# (backed up by pre-install/pre-upgrade, or still present) into
# the new dzatunnel paths, then remove the old folders.
OLD_BASE=$${DZ_OLD_BASE:-$$ROOT/etc/dzaparental-mihomo}
OLD_CONFIG=$${DZ_OLD_CONFIG:-$$ROOT/etc/config/dzaparental-mihomo}
MIG=$${DZ_MIGRATE_DIR:-/tmp/dzatunnel-migrate-1.26}
if [ -f "$$MIG/config" ] || [ -d "$$MIG/base" ] || [ -f "$$OLD_CONFIG" ] || [ -d "$$OLD_BASE" ]; then
  mkdir -p "$$BASE" "$$(dirname "$$ROOT/etc/config/dzatunnel")" 2>/dev/null
  if [ -f "$$MIG/config" ]; then cp -a "$$MIG/config" "$$ROOT/etc/config/dzatunnel" 2>/dev/null
  elif [ -f "$$OLD_CONFIG" ]; then cp -a "$$OLD_CONFIG" "$$ROOT/etc/config/dzatunnel" 2>/dev/null; fi
  if [ -d "$$MIG/base" ]; then cp -a "$$MIG/base/." "$$BASE/" 2>/dev/null
  elif [ -d "$$OLD_BASE" ]; then cp -a "$$OLD_BASE/." "$$BASE/" 2>/dev/null; fi
  for oldlog in dzaparental-mihomo-service.log dzaparental-mihomo.log; do
    newlog=$$(echo "$$oldlog" | sed 's/dzaparental-mihomo/dzatunnel/')
    [ -f "$$ROOT/var/log/$$oldlog" ] && [ ! -f "$$ROOT/var/log/$$newlog" ] && cp -a "$$ROOT/var/log/$$oldlog" "$$ROOT/var/log/$$newlog" 2>/dev/null
  done
  rm -rf "$$MIG" "$$OLD_BASE" "$$ROOT/etc/dzaparental-mihomo-installer" 2>/dev/null
  rm -f "$$OLD_CONFIG" "$$ROOT/var/log/dzaparental-mihomo-service.log" "$$ROOT/var/log/dzaparental-mihomo.log" 2>/dev/null
fi

# 1.56.0-r1: bersihkan duplikat *.apk-new sisa upgrade lama.
# Berkas asli (rule terupdate/config user) dipertahankan, duplikat
# dihapus; bila asli hilang, .apk-new dipindah jadi asli. Paket
# tidak lagi memasang rule ke /etc, jadi tidak muncul lagi.
for f in "$$BASE"/providers/*.apk-new "$$BASE"/*.apk-new "$$ROOT"/etc/config/dzatunnel.apk-new; do
  [ -f "$$f" ] || continue
  orig=$${f%.apk-new}
  if [ -f "$$orig" ]; then rm -f "$$f" 2>/dev/null; else mv "$$f" "$$orig" 2>/dev/null; fi
done
[ -x "$$SEED" ] && DZ_BASE="$$BASE" "$$SEED"
if [ -z "$$ROOT" ] && command -v uci >/dev/null 2>&1; then
  # Menu Setting 1.2.0: pastikan section setting ada (upgrade dari
  # config lama); nilai yang sudah ada tidak ditimpa, default dari
  # backend/generator bila option belum ada.
  uci -q get dzatunnel.setting >/dev/null || {
    uci set dzatunnel.setting=setting
    uci commit dzatunnel
  }
  # Migrasi 1.2.0 sekali: setting lama yang membuat internet
  # client mati sesudah Save & Apply (fake-ip tanpa route TUN,
  # strict-route mati, geodata tanpa database, log warning yang
  # menyembunyikan trafik) diarahkan ke nilai aman.
  if [ ! -f "$$BASE/.migrasi-1.2.0" ]; then
    uci set dzatunnel.setting.tun_strict_route=0
    [ "$$(uci -q get dzatunnel.setting.log_level)" = "warning" ] && uci set dzatunnel.setting.log_level=info
    if [ ! -f "$$BASE/run/GeoSite.dat" ]; then
      uci set dzatunnel.setting.geodata_mode=0
      uci set dzatunnel.setting.geo_auto_update=0
    fi
    uci commit dzatunnel
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.2.0" 2>/dev/null
  fi
  # 1.42.0: Outbound Interface default Unmodified seperti Nikki,
  # generator tidak menimpa interface-name profil/akun. Pilihan
  # eksplisit pengguna (usb0/wwan0/wlan0/eth0) dipertahankan.
  [ -n "$$(uci -q get dzatunnel.setting.modem_interface)" ] || {
    uci set dzatunnel.setting.modem_interface=unmodified
    uci commit dzatunnel
  }
  # Migrasi 1.40.0 sekali: auto lama (mengambil default route
  # pertama, bisa wlan0, lalu menimpa wwan0 akun) -> unmodified.
  if [ ! -f "$$BASE/.migrasi-1.40.0" ]; then
    case "$$(uci -q get dzatunnel.setting.modem_interface)" in
      auto|'') uci set dzatunnel.setting.modem_interface=unmodified ;;
    esac
    uci commit dzatunnel
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.40.0" 2>/dev/null
  fi
  # Migrasi 1.7.0 : TCP Redirect + UDP TUN, TUN
  # tanpa auto-route/strict-route (policy routing firewall.sh).
  if [ ! -f "$$BASE/.migrasi-1.7.0" ]; then
    [ "$$(uci -q get dzatunnel.setting.tcp_mode)" = "tun" ] && uci set dzatunnel.setting.tcp_mode=redir
    uci set dzatunnel.setting.tun_auto_route=0
    uci set dzatunnel.setting.tun_strict_route=0
    [ "$$(uci -q get dzatunnel.setting.tun_stack)" = "system" ] && uci set dzatunnel.setting.tun_stack=mixed
    uci commit dzatunnel
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.7.0" 2>/dev/null
  fi
  # Migrasi 1.23.0 sekali: Mixin default fake-ip (bukan redir-host).
  if [ ! -f "$$BASE/.migrasi-1.23.0" ]; then
    uci set dzatunnel.setting.dns_mode=fake-ip
    uci commit dzatunnel
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.23.0" 2>/dev/null
  fi

  # Migrasi 1.28.0: Respect Rules mati (DNS awal cepat, bukti
  # hardware Farid), stack TUN system seperti Nikki; fw4 include.
  if [ ! -f "$$BASE/.migrasi-1.28.0" ]; then
    uci set dzatunnel.setting.respect_rules=0
    uci set dzatunnel.setting.tun_stack=system
    uci commit dzatunnel
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.28.0" 2>/dev/null
  fi
  # Migrasi 1.35.0: Respect Rules hidup seperti Nikki (keputusan
  # Farid, jalur tunnel sama Nikki); sekali saja, sesudah itu
  # pilihan pengguna di Setting tidak ditimpa lagi.
  if [ ! -f "$$BASE/.migrasi-1.35.0" ]; then
    uci set dzatunnel.setting.respect_rules=1
    uci commit dzatunnel
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.35.0" 2>/dev/null
  fi
  uci -q get firewall.dzatunnel >/dev/null 2>&1 || {
    uci set firewall.dzatunnel=include
    uci set firewall.dzatunnel.type=script
    uci set firewall.dzatunnel.path=/usr/lib/dzatunnel/fw4-include.sh
    uci set firewall.dzatunnel.enabled=1
    uci commit firewall
  }
  # Migrasi 1.32.0 sekali: perangkat kosong (bug Save lama)
  # diisi tepat 1 contoh perangkat tanpa kategori diblokir,
  # supaya tab Game/dashboard tidak kosong. Marker mencegah
  # contoh hidup lagi bila pengguna menghapusnya sesudah ini.
  if [ ! -f "$$BASE/.migrasi-1.32.0" ]; then
    if ! uci -q get dzatunnel.@device[0] >/dev/null 2>&1; then
      _s=$$(uci add dzatunnel device)
      uci set dzatunnel.$$_s.name='Contoh perangkat'
      uci set dzatunnel.$$_s.ip='192.168.1.50'
      uci set dzatunnel.$$_s.mode='filter'
      uci commit dzatunnel
    fi
    mkdir -p "$$BASE" 2>/dev/null; : > "$$BASE/.migrasi-1.32.0" 2>/dev/null
  fi
  # Update rule otomatis sehari sekali (cron), tanpa duplikat.
  CRON_FILE=$${DZ_CRON_FILE:-/etc/crontabs/root}
  mkdir -p "$$(dirname "$$CRON_FILE")" 2>/dev/null; touch "$$CRON_FILE" 2>/dev/null
  sed -i '/dzaparental-mihomo/d' "$$CRON_FILE" 2>/dev/null
  grep -q 'dzatunnel/panel-fetch.sh' "$$CRON_FILE" 2>/dev/null || echo '23 3 * * * /usr/lib/dzatunnel/panel-fetch.sh >/dev/null 2>&1 # dzatunnel panel daily' >> "$$CRON_FILE"
  grep -q 'dzatunnel/rules-update.sh' "$$CRON_FILE" 2>/dev/null || echo '17 3 * * * /usr/lib/dzatunnel/rules-update.sh >/dev/null 2>&1 # dzatunnel rules daily' >> "$$CRON_FILE"
  # Cek update DzaTunnel sehari sekali, deteksi saja (1.60.0-r1):
  # tidak pernah memasang update tanpa klik pengguna di LuCI.
  grep -q 'dzatunnel/self-update.sh' "$$CRON_FILE" 2>/dev/null || echo '41 3 * * * /usr/lib/dzatunnel/self-update.sh --check-only >/dev/null 2>&1 # dzatunnel update check daily' >> "$$CRON_FILE"
  [ -x /etc/init.d/cron ] && /etc/init.d/cron restart >/dev/null 2>&1
  # 1.18.0: delay start reboot + Tes Profil, default aman.
  [ -n "$$(uci -q get dzatunnel.main.start_delay)" ] || uci set dzatunnel.main.start_delay=0
  [ -n "$$(uci -q get dzatunnel.main.test_profile)" ] || uci set dzatunnel.main.test_profile=1
  uci commit dzatunnel
  case "$$(uci -q get dzatunnel.main.profile)" in
    parental|proxy|modem|user|editor)
      uci set dzatunnel.main.profile=contoh
      uci set dzatunnel.main.pending=1
      uci commit dzatunnel ;;
  esac
fi
if [ -z "$$ROOT" ]; then
  chmod 644 /www/luci-static/resources/view/dzatunnel/overview.js 2>/dev/null
  chmod 644 /usr/share/luci/menu.d/luci-app-dzatunnel.json 2>/dev/null
  chmod 644 /usr/share/rpcd/acl.d/luci-app-dzatunnel.json 2>/dev/null
  chmod 755 /usr/libexec/rpcd/dzatunnel /usr/lib/dzatunnel/generate.sh /usr/lib/dzatunnel/seed.sh /usr/lib/dzatunnel/health.sh /usr/lib/dzatunnel/firewall.sh /usr/lib/dzatunnel/stop.sh /usr/lib/dzatunnel/rules-update.sh /usr/lib/dzatunnel/panel-fetch.sh /usr/lib/dzatunnel/fw4-include.sh /usr/lib/dzatunnel/dnsmasq.sh /etc/init.d/dzatunnel 2>/dev/null
  rm -rf /tmp/luci-* 2>/dev/null
  RPCD_INIT=$${DZ_RPCD_INIT:-/etc/init.d/rpcd}
  if [ -x "$$RPCD_INIT" ]; then
    "$$RPCD_INIT" restart >/dev/null 2>&1
    i=0
    while [ "$$i" -lt 5 ]; do pidof rpcd >/dev/null 2>&1 && break; sleep 1; i=$$((i+1)); done
    pidof rpcd >/dev/null 2>&1 || { "$$RPCD_INIT" start >/dev/null 2>&1; sleep 1; }
    if pidof rpcd >/dev/null 2>&1; then
      printf '%s post-install/upgrade 1.56.0-r1: seed profil/proxy + rpcd di-restart\n' "$$(date '+%Y-%m-%d %H:%M:%S')" >> "$$SVC_LOG" 2>/dev/null
    else
      echo 'WARNING: rpcd is not running. Run /etc/init.d/rpcd restart, then refresh LuCI.'
    fi
  fi
  rm -rf /tmp/dzatunnel-action.lock /tmp/dzatunnel-init.lock /tmp/dzatunnel-stop.lock /tmp/dzatunnel-health.lock /tmp/dzatunnel-delay.lock 2>/dev/null
  echo 'DzaTunnel 1.60.0-r1 installed. Open LuCI Services > DzaTunnel, select a profile, then Save & Apply.'
fi
exit 0
endef

define Package/dzatunnel/prerm
#!/bin/sh
# Copot: hentikan proses terverifikasi dulu, berbatas waktu.
if [ -z "$$IPKG_INSTROOT" ]; then
  if [ -x /usr/lib/dzatunnel/stop.sh ]; then
    timeout -k 1 8 /usr/lib/dzatunnel/stop.sh >/dev/null 2>&1
  else
    timeout -k 1 3 /etc/init.d/dzatunnel stop >/dev/null 2>&1
    timeout -k 1 3 /etc/init.d/dzatunnel disable >/dev/null 2>&1
  fi
  uci -q delete firewall.dzatunnel 2>/dev/null && uci commit firewall 2>/dev/null
fi
exit 0
endef

$(eval $(call BuildPackage,dzatunnel))
