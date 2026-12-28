#!/usr/bin/env python3
"""dzaparental + luci-app-dzaparental 1.0-r1 masuk package builder:
versi, dependensi dua branch, payload lengkap, pilihan workflow."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PB = ROOT / 'openwrt/package-builder'
fails = []


def check(name, ok):
    print(('PASS ' if ok else 'FAIL ') + name)
    if not ok:
        fails.append(name)


eng_mk = (PB / 'dzaparental/Makefile').read_text()
luci_mk = (PB / 'luci-app-dzaparental/Makefile').read_text()
build = (ROOT / 'scripts/build-packages.sh').read_text()
workflow = (ROOT / '.github/workflows/package-openwrt.yml').read_text()

check('versi dzaparental 1.0-r1 di kedua Makefile',
      eng_mk.count('PKG_VERSION:=1.0') == 1
      and eng_mk.count('PKG_RELEASE:=1') == 1
      and luci_mk.count('PKG_VERSION:=1.0') == 1
      and luci_mk.count('PKG_RELEASE:=1') == 1)
check('dependensi mesin lengkap, libustream virtual dua branch',
      all(d in eng_mk for d in (
          '+ca-bundle', '+conntrack', '+coreutils-sha256sum', '+curl',
          '+dnsmasq-full', '+flock', '+https-dns-proxy', '+ip',
          '+ip6tables-nft', '+iptables-mod-filter', '+iptables-nft',
          '+libustream-mbedtls', '+nftables'))
      and 'libustream-mbedtls20201210' not in
      eng_mk.split('DEPENDS:=')[1].split('PKGARCH')[0])
check('luci depend dzaparental + luci-base, backend 0755',
      'LUCI_DEPENDS:=+luci-base +dzaparental' in luci_mk
      and 'PKG_FILE_MODES:=/usr/libexec/rpcd/dzaparental:root:root:0755'
      in luci_mk)
check('conffiles parental + white/black',
      all(c in eng_mk for c in ('/etc/config/parental',
                                '/etc/parental/white',
                                '/etc/parental/black')))
payload = [
    'dzaparental/files/etc/config/parental',
    'dzaparental/files/etc/init.d/dzaparental',
    'dzaparental/files/etc/hotplug.d/iface/99-dzaparental-autoupdate',
    'dzaparental/files/etc/uci-defaults/99-dzaparental-migrate',
    'dzaparental/files/etc/parental/black',
    'dzaparental/files/etc/parental/white',
    'dzaparental/files/lib/upgrade/keep.d/dzaparental',
    'dzaparental/files/usr/sbin/dzaparental',
    'dzaparental/files/usr/share/dzaparental/subs',
    'luci-app-dzaparental/root/usr/libexec/rpcd/dzaparental',
    'luci-app-dzaparental/root/usr/share/luci/menu.d/luci-app-dzaparental.json',
    'luci-app-dzaparental/root/usr/share/rpcd/acl.d/luci-app-dzaparental.json',
    'luci-app-dzaparental/htdocs/luci-static/resources/view/dzaparental/overview.js',
]
check('payload lengkap', all((PB / p).is_file() for p in payload))
check('daftar kategori yaml lengkap',
      len(list((PB / 'dzaparental/files/usr/share/dzaparental/lists')
               .glob('*.yaml'))) == 10)
check('saklar utama bawaan OFF',
      "option enabled '0'" in
      (PB / 'dzaparental/files/etc/config/parental').read_text())
menu = json.loads((PB / payload[10]).read_text())
acl = json.loads((PB / payload[11]).read_text())
check('menu + ACL LuCI valid',
      'admin/services/dzaparental' in menu
      and 'luci-app-dzaparental' in acl)
check('build script: salin, pilihan dzaparental, ikut semua, dist',
      'cp -a openwrt/package-builder/dzaparental sdk/package/' in build
      and 'cp -a openwrt/package-builder/luci-app-dzaparental sdk/package/'
      in build
      and "dzaparental) pkgs='dzaparental luci-app-dzaparental';;" in build
      and 'dzaparental luci-app-dzaparental' in
      build.split('semua) pkgs=')[1].split(';;')[0]
      and 'dzaparental*.$ext' in build
      and 'luci-app-dzaparental*.$ext' in build)
check('workflow pilihan dzaparental',
      'options: [semua, jarviswrt, dzawrt, optimasi-starlink, dzaparental]'
      in workflow)

print(f"\n{len(fails)} gagal")
raise SystemExit(1 if fails else 0)
