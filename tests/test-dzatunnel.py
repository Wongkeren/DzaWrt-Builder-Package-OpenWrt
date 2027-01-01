#!/usr/bin/env python3
"""dzatunnel 1.58.0-r1 + feed DzaWrt sendiri di package builder."""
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
check('versi dzatunnel 1.58.0-r1', 'PKG_VERSION:=1.58.0' in mk and 'PKG_RELEASE:=1' in mk)
check('dependensi mihomo + luci-base', '+mihomo' in mk and '+luci-base' in mk and '+kmod-tun' in mk)
tpl = PB / 'dzatunnel/files/usr/share/dzatunnel/templates'
check('hanya profil contoh', [p.name for p in (tpl/'profiles').glob('*.yaml')] == ['contoh.yaml'])
import re as _re
check('akun bawaan contoh xxxxx saja, bukan akun asli', all(
    all(_re.search(rf'{k}: x+$', (tpl/f'accounts/account-{i}.yaml').read_text(), _re.M) for k in ('- name','server','uuid','servername','Host'))
    and not _re.search(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', (tpl/f'accounts/account-{i}.yaml').read_text())
    for i in (1,2)))
seed = (PB / 'dzatunnel/files/usr/lib/dzatunnel/seed.sh').read_text()
check('seed akun sekali, upgrade tidak menimpa', '.seeded-awal' in seed and '[ ! -f "$BASE/providers/proxy/$a.yaml" ]' in seed)
check('rule template, tanpa duplikat apk-new',
      len(list((tpl/'providers').glob('*.yaml'))) == 10
      and not (PB / 'dzatunnel/files/etc/dzatunnel/providers').exists()
      and 'providers/*.yaml' in seed and '.apk-new' in mk)
check('build: salin, pilihan dzatunnel, ikut semua, dist',
      'cp -a openwrt/package-builder/dzatunnel sdk/package/' in build
      and "dzatunnel) pkgs='mihomo-meta dzatunnel';;" in build
      and 'dzatunnel' in build.split('semua) pkgs=')[1].split(';;')[0]
      and 'dist/${p}*.$ext' in build)
check('tanpa feed pihak ketiga', 'nikkinikki' not in build and 'src-git nikki' not in build)
mmk = (PB / 'mihomo-meta/Makefile').read_text()
check('mihomo-meta dibangun sendiri dari MetaCubeX',
      'codeload.github.com/MetaCubeX/mihomo' in mmk
      and 'PROVIDES:=mihomo' in mmk and 'golang/host' in mmk
      and 'PKG_VERSION:=1.19.35' in mmk and 'PKG_RELEASE:=3' in mmk)
check('build: mihomo-meta disalin + golang + dist',
      'cp -a openwrt/package-builder/mihomo-meta sdk/package/' in build
      and 'feeds install golang' in build
      and 'dist/${p}*.$ext' in build
      and 'CONFIG_PACKAGE_mihomo-meta=m' in build)
check('workflow: pilihan + index feed + release feed tetap',
      'dzatunnel, mihomo-meta]' in workflow
      and 'mkndx --keys-dir "$PWD/keys" --sign-key' in workflow
      and 'dzawrt-feed-25.12' in workflow)
inst = (PB / 'dzatunnel/installer/dzatunnel-install').read_text()
rpcd = (PB / 'dzatunnel/files/usr/libexec/rpcd/dzatunnel').read_text()
check('installer + LuCI memakai feed/kunci DzaWrt',
      'dzawrt-feed-25.12' in inst and 'dzawrt-signing.pub' in inst
      and 'nikkinikki' not in inst
      and 'ensure_dzawrt_feed' in rpcd and 'dzawrt-feed-25.12' in rpcd)
init = (PB / 'dzatunnel/files/etc/init.d/dzatunnel').read_text()
gen = (PB / 'dzatunnel/files/usr/lib/dzatunnel/generate.sh').read_text()
check('profil final permanen tanpa generate ulang',
      '# dz-final: 1' in rpcd and 'load_profile_final' in init
      and 'dz-parental-mulai' in gen and 'cache_file' not in rpcd)
check('sebab Tes Profil gagal tampil LuCI + log',
      'test_reason()' in rpcd and 'log_test_failed()' in rpcd
      and 'Profile test failed: $(test_reason "$test_out")' in rpcd
      and 'log_test_failed()' in init
      and 'Reload rejected: profile test failed: $(test_reason' in init
      and '"$BIN" -t -d "$BASE/run" >/dev/null' not in init)
js = (PB / 'dzatunnel/files/www/luci-static/resources/view/dzatunnel/overview.js').read_text()
check('Log Profil khusus terpisah',
      'PROFILE_LOG' in rpcd and 'profile_log()' in rpcd
      and 'profile) LOGFILE=$PROFILE_LOG' in rpcd
      and 'Test Profile failed:' in rpcd
      and "makeLogSection('profile'" in js and 'Profile Log' in js)
cfg = (PB / 'dzatunnel/files/etc/config/dzatunnel').read_text()
check('Outbound Interface default Unmodified seperti Nikki',
      cfg.count("option modem_interface 'unmodified'") == 2
      and 'modem_interface|enum|unmodified|unmodified,usb0,wwan0,wlan0,eth0' in rpcd
      and "'Outbound Interface'" in js and "'Unmodified'" in js
      and 'Automatic (default route)' not in js
      and '.migrasi-1.40.0' in mk)
check('generator tidak timpa interface-name saat unmodified',
      'detect_default_iface' not in gen
      and 'unmodified|auto|' in gen
      and 'cp "$af" "$RUN/providers/proxy/$(basename "$af")"' in gen
      and '[ "$MODEM_IFACE" = "unmodified" ] || sed -i -E' in gen)
check('Bahasa English default + pilihan di Setting',
      "language|enum|en|en,id" in rpcd and "option language 'en'" in cfg
      and "enumSelect('language', 'en'" in js and "var DZ_LANG = 'en';" in js
      and 'Profile test failed:' in rpcd and 'Tes Profil gagal:' not in rpcd)
# Regresi 1.41: skrip paket wajib lolos sh -n (1.40 blok migrasi
# ditutup } bukan fi -> post-upgrade syntax error di perangkat).
import re, subprocess, tempfile, os
def _script(name):
    m = re.search(rf'define Package/dzatunnel/{name}\n(.*?)\nendef', mk, re.S)
    return m.group(1).replace('$$', '$') if m else ''
_ok = True
for _n in ('preinst', 'postinst', 'prerm'):
    with tempfile.NamedTemporaryFile('w', suffix='.sh', delete=False) as _f:
        _f.write(_script(_n)); _path = _f.name
    _r = subprocess.run(['sh', '-n', _path], capture_output=True, text=True)
    os.unlink(_path)
    if _r.returncode != 0:
        print(_n, _r.stderr.strip()); _ok = False
check('skrip preinst/postinst/prerm lolos sh -n', _ok)
check('grafik trafik realtime per client, riwayat /tmp',
      'client_traffic' in rpcd and '/tmp/dzatunnel-client-traffic.tsv' in rpcd
      and 'down_history' in rpcd and 'up_history' in rpcd
      and 'trafficWidget(c.ip, false)' in js and 'trafficWidget(d.ip, true)' in js
      and 'callClientTraffic' in js and 'setInterval(pollTraffic, 3000)' in js)
check('tombol Delete client terdeteksi di Control',
      'delete_client' in rpcd and 'deleted-clients' in rpcd
      and 'callDeleteClient' in js and '🗑️ Delete' in js)
check('auto-detect IP+MAC+trafik 1.56', 'traffic_ips' in rpcd and 'sourceIP' in rpcd and 'already added in Control' in rpcd)
check('nama Setting Inggris profesional',
      all(n in js for n in ['Core Options','Proxy Settings','General','Controller','Inbound','Geo Data','Custom Config','LAN Clients','Advanced'])
      and 'Mixin Option' not in js and 'Proxy Config' not in js and 'General Config' not in js)
check('tema warna LuCI mandiri, tema OpenWrt tidak mempengaruhinya',
      'theme|enum|ocean|ocean,emerald,sunset,violet,rose,amber,teal,midnight,light' in rpcd
      and "option theme 'ocean'" in cfg
      and "enumSelect('theme', 'ocean'" in js and 'dzApplyTheme(root' in js
      and all(f'data-dz-theme="{n}"' in js for n in
              ['emerald','sunset','violet','rose','amber','teal','midnight','light'])
      and '.dz-root{background:linear-gradient(160deg,var(--dz-bg1),var(--dz-bg2))!important;color:var(--dz-text)!important' in js
      and '.dz-root input,.dz-root select,.dz-root textarea{background:var(--dz-input)!important;color:var(--dz-text)!important' in js
      and 'theme' not in gen and 'banner' not in gen)
check('Appearance tema bergambar background pilihan banyak + upload + preview',
      'banner|enum|ocean|none,ocean,night-sky,forest,sunset,christmas,new-year,aurora,galaxy,sakura,desert,volcano,rainbow,beach,mountain,city,neon,coffee,custom' in rpcd
      and "option banner 'ocean'" in cfg
      and '🎨 Appearance' in js and 'Banner Background' in js and 'Your own image' in js
      and 'dzApplyBanner(root' in js and 'bannerPreview' in js
      and all(n in js for n in ['night-sky','christmas','new-year','aurora','galaxy','sakura','volcano','rainbow','beach','mountain','neon','coffee'])
      and 'get_banner_image' in rpcd and 'set_banner_image' in rpcd
      and 'banner-image' in rpcd and 'max 500 KB' in rpcd and '500 * 1024' in js
      and "uci set dzatunnel.setting.banner=ocean" in rpcd)
check('rombak UI glass + navigasi samping, aturan tidak berubah',
      'dz-shell' in js and 'dz-side' in js and 'dz-logo' in js
      and '.dz-shell{display:grid;grid-template-columns:196px' in js
      and '@media (max-width:860px){.dz-shell{grid-template-columns:1fr}' in js
      and 'dzMain.appendChild(settingPage)' in js)
check('UI HP rapi 1.56: logo SVG kiri, badge wrap, tanpa overflow',
      'dzLogo.innerHTML' in js and '<svg viewBox=' in js
      and 'max-width:min(1180px,100%)' in js and 'overflow-x:hidden' in js
      and '.dz-badges{flex:1 1 100%;order:3' in js
      and '.dz-headtext{flex:1 1 0;min-width:0}' in js
      and 'backdrop-filter:none' in js and 'scroll-snap-type:x proximity' in js)
acl = (ROOT / 'openwrt/package-builder/dzatunnel/files/usr/share/rpcd/acl.d/luci-app-dzatunnel.json').read_text()
check('ACL rpcd mengizinkan client_traffic/delete_client/banner (trafik tidak 0)',
      '"client_traffic"' in acl and '"delete_client"' in acl
      and '"get_banner_image"' in acl and '"set_banner_image"' in acl
      and 'Authorization: Bearer $api_secret' in rpcd)
check('trafik Dashboard satuan MB-GB-TB (tanpa KB/B)',
      'Dashboard units MB-GB-TB only' in js
      and "' TB'" in js and "' GB'" in js
      and "(n / 1048576).toFixed(2) + ' MB'" in js)
check('parsing client_traffic per objek koneksi (trafik Control tidak 0)',
      'RS = \"\\"id\\":\\"\"' in rpcd
      and 'sourceIP' in rpcd and 'jsonfilter -e' not in rpcd.split('client_traffic)')[1].split('set_control)')[0])
check('chip Game Performance aktif jelas (gradien+centang+ring, tidak tertimpa tema)',
      '.dz-chip.on{opacity:1;background:linear-gradient(120deg,transparent,rgba(0,0,0,.5)),var(--c,#2563eb)!important' in js
      and '.dz-chip.on::before{content:"✓ "}' in js
      and 'aria-pressed' in js and '.dz-chip{opacity:.68}' in js)
check('create/delete/rename tetap di tab Proxy/Profiles 1.57',
      'dzReloadStay(3' in js and 'dzReloadStay(4' in js
      and 'dzTakeReturn' in js and 'sessionStorage' in js
      and js.count('window.location.reload()') == 1
      and 'i === activeTab' in js)
check('fast Web UI 1.57: editor + game lazy, bukan beban awal',
      'dzEnsureAccount' in js and 'dzEnsureProfile' in js
      and 'if (activeTab === 3) dzEnsureAccount()' in js
      and 'if (activeTab === 4) dzEnsureProfile()' in js
      and 'game chips built on first Game tab open' in js
      and 'callGetProxy().then' in js and 'callGetProxy().catch' not in js.split('render: function')[0])
print(f"\n{fails} gagal")
raise SystemExit(1 if fails else 0)
