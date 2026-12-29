#!/usr/bin/env python3
"""dzatunnel 1.30.0-r1 di package builder: versi contoh saja."""
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
PB = ROOT / 'openwrt/package-builder'
fails = 0
def check(name, ok):
    global fails
    print(('PASS ' if ok else 'FAIL ') + name)
    if not ok: fails += 1
mk = (PB / 'dzatunnel/Makefile').read_text()
build = (ROOT / 'scripts/build-packages.sh').read_text()
workflow = (ROOT / '.github/workflows/package-openwrt.yml').read_text()
check('versi dzatunnel 1.30.0-r1', 'PKG_VERSION:=1.30.0' in mk and 'PKG_RELEASE:=1' in mk)
check('dependensi mihomo + luci-base', '+mihomo' in mk and '+luci-base' in mk and '+kmod-tun' in mk)
tpl = PB / 'dzatunnel/files/usr/share/dzatunnel/templates'
check('hanya profil contoh', [p.name for p in (tpl/'profiles').glob('*.yaml')] == ['contoh.yaml'])
check('akun contoh placeholder', all('contoh.invalid' in (tpl/f'accounts/account-{i}.yaml').read_text() for i in (1,2)))
check('build: salin, pilihan dzatunnel, ikut semua, dist',
      'cp -a openwrt/package-builder/dzatunnel sdk/package/' in build
      and "dzatunnel) pkgs='dzatunnel';;" in build
      and 'dzatunnel' in build.split('semua) pkgs=')[1].split(';;')[0]
      and 'dzatunnel*.$ext' in build)
check('feed mihomo untuk dependensi', 'src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main' in build
      and 'feeds install mihomo-meta' in build
      and 'CONFIG_PACKAGE_mihomo-meta=m' in build)
check('workflow pilihan dzatunnel', 'dzaparental, dzatunnel]' in workflow)
print(f"\n{fails} gagal")
raise SystemExit(1 if fails else 0)
