#!/usr/bin/env python3
"""dzatunnel 1.60.0-r1 + feed DzaWrt sendiri di package builder."""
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
check('versi dzatunnel 1.60.0-r1', 'PKG_VERSION:=1.60.0' in mk and 'PKG_RELEASE:=1' in mk)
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
# --- 1.59: sinkron akun/provider/secret/pending/watcher ---
sync = (PB / 'dzatunnel/files/usr/lib/dzatunnel/sync.sh').read_text()
watch = (PB / 'dzatunnel/files/usr/lib/dzatunnel/watch.sh').read_text()
check('akun case-sensitive apa adanya, tanpa akun hantu di UI',
      'valid_account_id()' in rpcd and 'valid_account_id "$id"' in rpcd
      and 'accountsData.accounts || []' in js
      and "builtin: true }, { id: 'account-2'" not in js)
check('Save akun/proxy/profil menandai pending, bukan pending=0',
      rpcd.count('mark_pending') >= 8
      and 'providers_drift()' in rpcd and '! providers_drift' in rpcd)
check('sync mirror + hapus sisa + secret profil, dipakai rpcd+init',
      'mirror_dir providers/proxy proxy' in sync
      and 'check_referenced' in sync and 'sync_secret' in sync
      and 'sync_run "$1"' in rpcd and 'sync.sh} all "$pf"' in init)
check('reload gagal tampil HTTP jelas, YACD /ui/',
      'Reload failed: controller HTTP' in init
      and "':7090/ui/'" in js and 'err_detail "Reload failed' in rpcd)
check('watcher TinyFM procd, uji config, anti-loop snapshot',
      'procd_open_instance watcher' in init and 'watch.sh' in init
      and 'snapshot()' in watch and '"$bin" -t -d "$RUN"' in watch
      and 'anti-loop' in watch)
# Sandbox transisi nyata: rename huruf besar, hapus sumber,
# secret UCI kosong, watcher edit akun.
import tempfile, os, subprocess, stat
with tempfile.TemporaryDirectory() as td:
    td = Path(td); base = td/'etc/dzatunnel'; run = base/'run'
    (base/'providers/proxy').mkdir(parents=True); (base/'profiles').mkdir(parents=True)
    (run/'providers/proxy').mkdir(parents=True)
    (base/'providers/proxy/Akun-1.yaml').write_text('proxies:\n  - name: Baru\n')
    (run/'providers/proxy/account-1.yaml').write_text('proxies:\n  - name: xxxxxxxxxxxx\n')
    (run/'providers/proxy/account-2.yaml').write_text('proxies:\n  - name: xxxxxxxxxxxx\n')
    prof = base/'profiles/wifi.yaml'
    prof.write_text("# dz-final: 1\nsecret: 'rahasia-uji'\nproxy-providers:\n  account-1:\n    type: file\n    path: ./providers/proxy/Akun-1.yaml\n")
    fakebin = td/'bin'; fakebin.mkdir()
    store = td/'uci.txt'; store.write_text('')
    (fakebin/'uci').write_text('#!/bin/sh\ncase "$*" in\n *get*api_secret*) cat "%s";;\n *set*api_secret=*) printf %%s "${2#*=}" > "%s";;\n *get*main.profile*) echo wifi;;\n *get*main.applied*) echo 1;;\n *get*main.enabled*) echo 1;;\n *get*main.binary*) echo "%s/mihomo";;\nesac\nexit 0\n' % (store, store, fakebin))
    (fakebin/'mihomo').write_text('#!/bin/sh\nexit 0\n')
    (fakebin/'init').write_text('#!/bin/sh\necho reloaded >> "%s"\nexit 0\n' % (td/'init.log'))
    for f in fakebin.iterdir(): f.chmod(0o755)
    env = dict(os.environ, PATH=f"{fakebin}:{os.environ['PATH']}", DZ_BASE=str(base),
               DZ_RUN=str(run), DZ_SVC_LOG=str(td/'svc.log'))
    r = subprocess.run(['sh', str(PB/'dzatunnel/files/usr/lib/dzatunnel/sync.sh'), 'all', str(prof)],
                       env=env, capture_output=True, text=True)
    check('sandbox sync: Akun-1 masuk run, contoh terhapus bersih, secret UCI terisi',
          r.returncode == 0
          and 'Baru' in (run/'providers/proxy/Akun-1.yaml').read_text()
          and not (run/'providers/proxy/account-1.yaml').exists()
          and not (run/'providers/proxy/account-2.yaml').exists()
          and store.read_text() == 'rahasia-uji')
    # Watcher: ubah akun sumber, satu siklus harus reload.
    (base/'proxy.yaml').write_text('proxies: []\nproxy-groups: []\n')
    wenv = dict(env, DZ_WATCH_ONCE='1', DZ_WATCH_INTERVAL='0', DZ_WATCH_DEBOUNCE='0',
                DZ_INIT=str(fakebin/'init'),
                DZ_SYNC=str(PB/'dzatunnel/files/usr/lib/dzatunnel/sync.sh'),
                DZ_GENERATE=str(PB/'dzatunnel/files/usr/lib/dzatunnel/generate.sh'), DZ_ACTION_LOCK=str(td/'action.lock'))
    # Snapshot awal watcher diambil saat start; edit harus terjadi
    # sesudahnya, jadi jalankan watcher latar lalu ubah file.
    proc = subprocess.Popen(['sh', str(PB/'dzatunnel/files/usr/lib/dzatunnel/watch.sh')],
                            env=dict(wenv, DZ_WATCH_ONCE='', DZ_WATCH_INTERVAL='1'),
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        import time; time.sleep(1.5)
        (base/'providers/proxy/Akun-1.yaml').write_text('proxies:\n  - name: EditTinyFM\n')
        for _ in range(20):
            time.sleep(0.5)
            if (td/'init.log').exists() and 'reloaded' in (td/'init.log').read_text(): break
    finally:
        proc.terminate()
    check('sandbox watcher: edit TinyFM akun ter-reload, run ikut baru',
          (td/'init.log').exists() and 'reloaded' in (td/'init.log').read_text()
          and 'EditTinyFM' in (run/'providers/proxy/Akun-1.yaml').read_text())

check('nama bebas huruf besar/spasi/simbol, tolak jelas tanpa rename diam-diam',
      'valid_name()' in rpcd and 'id=$name' in rpcd
      and 'already exists. Choose another name; nothing was renamed' in rpcd
      and 'yaml_sq()' in rpcd and 'rename_account' in rpcd
      and 'callRenameAccount' in js and 'dzSlug(newAccountName' not in js)
# Sandbox simbol: akun+profil spasi/simbol/emoji, path quoted.
with tempfile.TemporaryDirectory() as td:
    td = Path(td); base = td/'etc/dzatunnel'; run = base/'run'
    (base/'providers/proxy').mkdir(parents=True); (base/'profiles').mkdir(parents=True)
    (run/'providers/proxy').mkdir(parents=True)
    acc = 'Akun Saya #1 🚀'
    (base/f'providers/proxy/{acc}.yaml').write_text("proxies:\n  - name: 'Proxy Saya #1 🚀'\n")
    prof = base/'profiles/Profil Saya #1.yaml'
    prof.write_text("# dz-final: 1\nsecret: 'rahasia-uji'\nproxy-providers:\n  'Akun Saya #1 🚀':\n    type: file\n    path: './providers/proxy/Akun Saya #1 🚀.yaml'\n")
    fakebin = td/'bin'; fakebin.mkdir(); store = td/'uci.txt'; store.write_text('')
    (fakebin/'uci').write_text('#!/bin/sh\ncase "$*" in\n *get*api_secret*) cat "%s";;\n *set*api_secret=*) printf %%s "${2#*=}" > "%s";;\nesac\nexit 0\n' % (store, store))
    (fakebin/'uci').chmod(0o755)
    env = dict(os.environ, PATH=f"{fakebin}:{os.environ['PATH']}", DZ_BASE=str(base),
               DZ_RUN=str(run), DZ_SVC_LOG=str(td/'svc.log'))
    r = subprocess.run(['sh', str(PB/'dzatunnel/files/usr/lib/dzatunnel/sync.sh'), 'all', str(prof)],
                       env=env, capture_output=True, text=True)
    check('sandbox simbol: file spasi/simbol/emoji tersinkron apa adanya',
          r.returncode == 0 and (run/f'providers/proxy/{acc}.yaml').exists()
          and 'Proxy Saya #1' in (run/f'providers/proxy/{acc}.yaml').read_text())

# --- 1.60: tombol Update + deteksi versi baru ---
upd = (PB / 'dzatunnel/files/usr/lib/dzatunnel/update.sh').read_text()
selfupd = (PB / 'dzatunnel/files/usr/lib/dzatunnel/self-update.sh').read_text()
acl = (PB / 'dzatunnel/files/usr/share/rpcd/acl.d/luci-app-dzatunnel.json').read_text()
check('update: metode rpcd + ACL + badge + tombol, tanpa auto-update',
      all(m in rpcd for m in ['check_self_update','update_dzatunnel','self_update_status'])
      and all(m in acl for m in ['check_self_update','update_dzatunnel','self_update_status'])
      and 'updateBadge' in js and 'callUpdateDzatunnel' in js
      and 'Nothing updates without your click' in js
      and '--check-only' in mk and 'self-update.sh --check-only' in mk
      and 'add --upgrade dzatunnel' not in upd)
check('update: 25 feed bertanda tangan, 24 release ipk, progress/log, restart ditawarkan',
      'dzawrt-feed-25.12' in upd and 'package-24' in upd and 'opkg' in upd
      and 'log_tail' in rpcd and 'selfRestartBtn' in js and 'pollSelfUpdate' in js
      and 'Accounts, profiles and rules preserved' in selfupd)
# Sandbox deteksi: newer/same/older/offline/gagal, apk + opkg.
with tempfile.TemporaryDirectory() as td:
    td = Path(td); fakebin = td/'bin'; fakebin.mkdir()
    def stub(name, body):
        f = fakebin/name; f.write_text('#!/bin/sh\n' + body); f.chmod(0o755); return str(f)
    def run_check(env_extra):
        env = dict(os.environ, DZ_SELF_CACHE=str(td/'cache'), **env_extra)
        r = subprocess.run(['sh','-c',
            '. "$1"; dz_check_self_update 1; echo "STATE=$DZ_UP_STATE LATEST=$DZ_UP_LATEST"',
            'sh', str(PB/'dzatunnel/files/usr/lib/dzatunnel/update.sh')],
            env=env, capture_output=True, text=True)
        return r.stdout + r.stderr
    # apk: terpasang 1.60, feed 1.61 -> newer; feed sama -> same;
    # feed lebih lama -> older; apk update gagal -> offline.
    for latest, want in [('1.61.0-r1','newer'), ('1.60.0-r1','same'), ('1.59.0-r1','older')]:
        apk = stub('apk', 'case "$1" in update) exit 0;; list) case "$2" in -I) echo "dzatunnel-1.60.0-r1 noarch";; *) echo "dzatunnel-%s noarch";; esac;; esac\n' % latest)
        wget = stub('wget', 'echo "en: DzaTunnel %s catatan uji"\n' % latest)
        out = run_check(dict(DZ_PM='apk', DZ_APK=apk, DZ_WGET=wget,
                             CUSTOMFEEDS_LIST=str(td/'feeds'), DZAWRT_KEY_FILE=str(td/'key')))
        check(f'sandbox update apk {want}', f'STATE={want}' in out)
    apk = stub('apk', 'case "$1" in update) exit 1;; list) echo "dzatunnel-1.60.0-r1 noarch";; esac\n')
    out = run_check(dict(DZ_PM='apk', DZ_APK=apk, DZ_WGET=stub('wget','exit 1\n'),
                         CUSTOMFEEDS_LIST=str(td/'feeds'), DZAWRT_KEY_FILE=str(td/'key')))
    check('sandbox update offline', 'STATE=offline' in out)
    # opkg 24.x: release ipk lebih baru; JSON rusak -> failed.
    opkg = stub('opkg', 'echo "dzatunnel - 1.60.0-r1"\n')
    wget = stub('wget', "printf '%s' '{\"browser_download_url\": \"https://github.com/Wongkeren/DzaWrt-Builder-Package-OpenWrt/releases/download/package-24.10.8-x/dzatunnel_1.61.0-r1_all.ipk\"}'\n")
    out = run_check(dict(DZ_PM='opkg', DZ_OPKG=opkg, DZ_WGET=wget))
    check('sandbox update opkg newer dari release 24', 'STATE=newer' in out and 'LATEST=1.61.0-r1' in out)
    out = run_check(dict(DZ_PM='opkg', DZ_OPKG=opkg, DZ_WGET=stub('wget','echo rusak\n')))
    check('sandbox update gagal parse', 'STATE=failed' in out)


print(f"\n{fails} gagal")
raise SystemExit(1 if fails else 0)
