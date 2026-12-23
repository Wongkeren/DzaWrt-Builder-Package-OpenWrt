#!/usr/bin/env python3
"""Uji sandbox boot-safety panel dzawrt 1.2.9-r6 + Optimasi 1.0-r8.

Simulasi rootfs OpenWrt: stub uci (state JSON), stub init.d yang
mencatat setiap panggilan layanan, stub ubus yang mencatat bila
dipanggil, dan server HTTP lokal sebagai LuCI. Yang diuji asli:
engine optimasi-starlink, init script, dan postinst/prerm yang
diekstrak dari Makefile ketiga package. Pemasangan panel memakai
stub dzawrt --install (skrip panel asli menulis path absolut
router); jalur hang skrip asli diperiksa statis di bawah.

Siklus: install, upgrade dari keadaan r7, master ON/OFF, layanan
menggantung, 10 reboot simulasi (LuCI harus menjawab tiap siklus,
reboot ON tanpa restart layanan, reboot OFF tanpa panggilan apa
pun), lalu uninstall bersih.
"""
import http.server
import json
import os
import pathlib
import re
import subprocess
import tempfile
import threading
import time
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
PB = ROOT / 'openwrt/package-builder'
fails = []
cycles = []


def check(name, ok, detail=''):
    print(('PASS ' if ok else 'FAIL ') + name +
          (f' [{detail}]' if detail else ''))
    if not ok:
        fails.append(name)


# ---------- pemeriksaan statis jalur hang ----------
dz_mk = (PB / 'dzawrt/Makefile').read_text()
eng_mk = (PB / 'optimasi-starlink/Makefile').read_text()
luci_mk = (PB / 'luci-app-optimasi-starlink/Makefile').read_text()
dz = (PB / 'dzawrt/files/dzawrt').read_text()
eng = (PB / 'optimasi-starlink/files/optimasi-starlink').read_text()
init = (PB / 'optimasi-starlink/files/optimasi-starlink.init').read_text()
ucidef = (PB / 'dzawrt/files/99-dzawrt-panel').read_text()

check('versi dzawrt 1.2.9-r6, optimasi+luci 1.0-r8',
      'PKG_RELEASE:=6' in dz_mk and 'PKG_RELEASE:=8' in eng_mk
      and 'PKG_RELEASE:=8' in luci_mk and 'VERSION="1.0-r8"' in eng)


def makefile_script(mk, pkg, kind):
    m = re.search(rf'define Package/{re.escape(pkg)}/{kind}\n(.*?)\nendef',
                  mk, re.S)
    assert m, (pkg, kind)
    return m.group(1).replace('$$', '$')


for name, mk, pkg in [('dzawrt', dz_mk, 'dzawrt'),
                      ('optimasi', eng_mk, 'optimasi-starlink'),
                      ('luci-optimasi', luci_mk,
                       'luci-app-optimasi-starlink')]:
    post = '\n'.join(l for l in
                      makefile_script(mk, pkg, 'postinst').splitlines()
                      if not l.lstrip().startswith('#'))
    check(f'postinst {name}: tanpa restart sinkron, tanpa ubus, '
          'info Web UI + kredit DzaWrt tercetak',
          'restart' not in post and 'ubus' not in post
          and 'DzaWrt' in post and 'http://192.168.1.1' in post
          and 'port 80' in post and 'Enable' in post
          and 'Disable' in post)
check('postinst dzawrt menjadwalkan install latar timeout 90',
      'timeout "${DZAWRT_INSTALL_TIMEOUT:-90}"' in
      makefile_script(dz_mk, 'dzawrt', 'postinst'))
check('uci-defaults panel: latar berbatas, keluar seketika',
      'timeout "${DZAWRT_INSTALL_TIMEOUT:-90}"' in ucidef
      and ucidef.rstrip().endswith('exit 0')
      and 'ubus ' not in ucidef
      and ' restart' not in '\n'.join(
          l for l in ucidef.splitlines()
          if not l.lstrip().startswith('#')))
fix = dz.split('fix_web_perms() {')[1].split('\n}')[0]
check('panel: tidak ada find/chmod massal di fix_web_perms',
      'find ' not in fix)
refresh = dz.split('refresh_services_raw() {')[1].split('\n}')[0]
check('panel: refresh tanpa uhttpd restart, reload tertunda',
      'uhttpd restart' not in refresh
      and 'dz_deferred_svc uhttpd reload' in refresh
      and 'rpcd_reload' in refresh)
remove_emit = dz.split('wui_emit_remove()')[1].split('__DZW_REMOVE__')[1]
check('panel remove.sh: tanpa restart sinkron',
      ' restart' not in '\n'.join(
          l for l in remove_emit.splitlines()
          if not l.lstrip().startswith('#'))
      and 'DZ_RELOAD_DELAY' in remove_emit)
wui = dz.split('\nwui_install() {')[1].split('\nwui_uninstall()')[0]
check('panel wui_install: tanpa panggilan ubus',
      'ubus call' not in wui and 'ubus list' not in wui)
check('init optimasi: apply latar berbatas, start kembali seketika',
      'apply-boot' in init and 'OS_APPLY_TIMEOUT' in init
      and init.rstrip().endswith('stop() { return 0; }'))
check('engine: svc berbatas waktu + penanda applied per fitur',
      'SVC_TIMEOUT' in eng and 'sqm.applied' in eng
      and 'bypass.applied' in eng and 'dns.applied' in eng
      and 'mtu.applied' in eng)

# ---------- rootfs simulasi ----------
UCI_STUB = r'''#!/usr/bin/env python3
import json, os, sys
state_path = os.environ['UCI_STATE']
try:
    st = json.load(open(state_path))
except Exception:
    st = {}
args = [a for a in sys.argv[1:] if a != '-q']
def save():
    json.dump(st, open(state_path, 'w'))
def parts(k):
    return k.split('.')
cmd = args[0] if args else ''
if cmd == 'get':
    c, s, o = parts(args[1])
    v = st.get(c, {}).get(s, {}).get('options', {}).get(o)
    if v is None:
        sys.exit(1)
    print(' '.join(v) if isinstance(v, list) else v)
elif cmd == 'set':
    k, _, v = args[1].partition('=')
    p = parts(k)
    if len(p) == 2:
        st.setdefault(p[0], {}).setdefault(p[1], {'type': v, 'options': {}})
        st[p[0]][p[1]]['type'] = v
    else:
        sec = st.setdefault(p[0], {}).setdefault(
            p[1], {'type': '', 'options': {}})
        sec['options'][p[2]] = v
    save()
elif cmd == 'add_list':
    k, _, v = args[1].partition('=')
    c, s, o = parts(k)
    sec = st.setdefault(c, {}).setdefault(s, {'type': '', 'options': {}})
    cur = sec['options'].get(o, [])
    if not isinstance(cur, list):
        cur = [cur]
    cur.append(v)
    sec['options'][o] = cur
    save()
elif cmd == 'delete':
    p = parts(args[1])
    if len(p) == 2:
        st.get(p[0], {}).pop(p[1], None)
    else:
        st.get(p[0], {}).get(p[1], {}).get('options', {}).pop(p[2], None)
    save()
elif cmd == 'show':
    for s, sec in st.get(args[1], {}).items():
        print(f"{args[1]}.{s}={sec.get('type','')}")
        for o, v in sec.get('options', {}).items():
            print(f"{args[1]}.{s}.{o}='{v}'")
elif cmd == 'commit':
    save()
'''


class LuCI(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        body = b'LuCI OK'
        self.send_response(200)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


with tempfile.TemporaryDirectory() as td:
    R = pathlib.Path(td) / 'root'
    for d in ['usr/bin', 'etc/init.d', 'etc/rc.d', 'etc/config',
              'etc/optimasi-starlink', 'etc/uci-defaults', 'tmp',
              'usr/libexec/rpcd', 'usr/lib/.dzwui', 'root/.dzawrt-files']:
        (R / d).mkdir(parents=True, exist_ok=True)
    svc_log = R / 'tmp/svc.log'
    ubus_log = R / 'tmp/ubus.log'
    uci_state = R / 'tmp/uci.json'
    uci_state.write_text(json.dumps({
        'optimasi-starlink': {'main': {'type': 'optimasi-starlink',
            'options': {'enabled': '0', 'sqm': '1', 'dns': '1',
                        'bypass': '1', 'mtu': '1', 'dish': '1',
                        'sqm_download': '100000',
                        'sqm_upload': '20000'}}},
        'network': {'wan': {'type': 'interface',
                            'options': {'device': 'eth1'}},
                    'lan': {'type': 'interface',
                            'options': {'ipaddr': '192.168.1.1'}}},
        'dhcp': {'cfg01411c': {'type': 'dnsmasq', 'options': {}}},
        'firewall': {'wan': {'type': 'zone',
                             'options': {'name': 'wan'}}},
        'sqm': {},
    }))

    bindir = R / 'bin'
    bindir.mkdir()
    (bindir / 'uci').write_text(UCI_STUB)
    (bindir / 'ubus').write_text(
        f'#!/bin/sh\necho "ubus $@" >> {ubus_log}\nexit 1\n')
    for f in ['uci', 'ubus']:
        (bindir / f).chmod(0o755)

    def svc_stub(name):
        p = R / f'etc/init.d/{name}'
        p.write_text(f'''#!/bin/sh
echo "{name} $1" >> {svc_log}
case "$1" in
  enable) ln -sf ../init.d/{name} {R}/etc/rc.d/S95{name} ;;
  disable) rm -f {R}/etc/rc.d/S95{name} ;;
esac
eval "sleep \\${{SVC_SLEEP_{name.replace('-', '_')}:-0}}"
exit 0
''')
        p.chmod(0o755)

    for s in ['sqm', 'dnsmasq', 'network', 'firewall', 'rpcd',
              'uhttpd', 'optimasi-starlink']:
        svc_stub(s)

    engine = R / 'usr/bin/optimasi-starlink'
    engine.write_text(eng)
    engine.chmod(0o755)
    init_p = R / 'etc/init.d/optimasi-starlink.real'
    init_p.write_text(init)
    backend = R / 'usr/libexec/rpcd/optimasi-starlink'
    backend.write_text('#!/bin/sh\n')
    backend.chmod(0o644)

    # Stub panel: meniru --install (membuat berkas panel, menghapus
    # salinan sumbernya, lambat sesuai PANEL_SLEEP).
    panel = R / 'usr/bin/dzawrt'
    panel.write_text(f'''#!/bin/sh
sleep "${{PANEL_SLEEP:-0}}"
mkdir -p {R}/usr/lib/.dzwui
echo core > {R}/usr/lib/.dzwui/core.dat
cat > {R}/usr/lib/.dzwui/remove.sh <<'EOS'
#!/bin/sh
rm -rf {R}/usr/lib/.dzwui
EOS
chmod 755 {R}/usr/lib/.dzwui/remove.sh
rm -f "$0"
echo "panel terpasang"
''')
    panel.chmod(0o755)
    (R / 'root/.dzawrt-files/backup.txt').write_text('backup pengguna')
    (R / 'etc/uci-defaults/99-dzawrt-panel').write_text(
        ucidef.replace('/usr/bin/dzawrt', str(panel))
              .replace('/usr/lib/.dzwui/core.dat',
                       str(R / 'usr/lib/.dzwui/core.dat'))
              .replace('/tmp/.dzawrt-pkg-install',
                       str(R / 'tmp/.dzawrt-pkg-install'))
              .replace('/tmp/dzawrt-install.log',
                       str(R / 'tmp/dzawrt-install.log')))

    env = {**os.environ,
           'PATH': f'{bindir}:{os.environ["PATH"]}',
           'UCI_STATE': str(uci_state),
           'OS_UCI': str(bindir / 'uci'),
           'OS_INITD': str(R / 'etc/init.d'),
           'OS_STATE': str(R / 'etc/optimasi-starlink'),
           'OS_ENGINE': str(engine),
           'OS_BOOT_DELAY': '0',
           'OS_LOCK': str(R / 'tmp/optimasi-apply.lock'),
           'DZAWRT_RELOAD_DELAY': '0',
           'DZ_RELOAD_DELAY': '0'}

    server = http.server.HTTPServer(('127.0.0.1', 0), LuCI)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    luci_url = (f'http://127.0.0.1:{server.server_address[1]}'
                '/cgi-bin/luci/admin/status/overview')

    def luci_ok():
        try:
            with urllib.request.urlopen(luci_url, timeout=3) as r:
                return r.status == 200 and b'LuCI OK' in r.read()
        except Exception:
            return False

    def run(script, extra_env=None, timeout=30):
        t0 = time.time()
        r = subprocess.run(['sh', '-c', script], capture_output=True,
                           text=True, env={**env, **(extra_env or {})},
                           timeout=timeout)
        return r, time.time() - t0

    def adapt(script):
        reps = [
            ('/usr/bin/optimasi-starlink', str(engine)),
            ('/usr/bin/dzawrt', str(panel)),
            ('/etc/init.d/', str(R / 'etc/init.d') + '/'),
            ('/usr/libexec/rpcd/optimasi-starlink', str(backend)),
            ('/etc/uci-defaults/', str(R / 'etc/uci-defaults') + '/'),
            ('/usr/lib/.dzwui/remove.sh',
             str(R / 'usr/lib/.dzwui/remove.sh')),
            ('/tmp/luci-', str(R / 'tmp/luci-')),
            ('/tmp/.dzawrt', str(R / 'tmp/.dzawrt')),
            ('/tmp/.dzwui', str(R / 'tmp/.dzwui')),
            ('/tmp/dzawrt-install.log', str(R / 'tmp/dzawrt-install.log')),
        ]
        for a, b in reps:
            script = script.replace(a, b)
        return script

    def svc_calls():
        return svc_log.read_text().splitlines() if svc_log.exists() else []

    def clear_svc():
        svc_log.write_text('')

    def wait_for(cond, secs=15):
        t0 = time.time()
        while time.time() - t0 < secs:
            if cond():
                return True
            time.sleep(0.1)
        return cond()

    def uci_get(key):
        r = subprocess.run([str(bindir / 'uci'), '-q', 'get', key],
                           capture_output=True, text=True, env=env)
        return r.stdout.strip() if r.returncode == 0 else None

    def uci_set(key, val):
        subprocess.run([str(bindir / 'uci'), 'set', f'{key}={val}'],
                       env=env, check=True)

    # ---- install: postinst ketiga package, layanan lambat ----
    clear_svc()
    r, dt = run(adapt(makefile_script(eng_mk, 'optimasi-starlink',
                                      'postinst')))
    check('install optimasi postinst cepat + info tercetak',
          r.returncode == 0 and dt < 2 and 'DzaWrt' in r.stdout
          and (R / 'etc/rc.d/S95optimasi-starlink').exists(),
          f'{dt:.2f}s')
    r, dt = run(adapt(makefile_script(
        luci_mk, 'luci-app-optimasi-starlink', 'postinst')),
        {'SVC_SLEEP_rpcd': '3', 'SVC_SLEEP_uhttpd': '3'})
    check('install luci postinst tidak menunggu reload lambat',
          r.returncode == 0 and dt < 2 and 'DzaWrt' in r.stdout,
          f'{dt:.2f}s')
    check('backend rpcd jadi executable sesudah postinst',
          os.access(backend, os.X_OK))
    check('reload rpcd/uhttpd tertunda tetap jalan di latar',
          wait_for(lambda: 'rpcd reload' in svc_calls()
                   and 'uhttpd reload' in svc_calls(), 12),
          str(svc_calls()))
    r, dt = run(adapt(makefile_script(dz_mk, 'dzawrt', 'postinst')),
                {'PANEL_SLEEP': '3'})
    check('install panel postinst tidak menunggu install lambat',
          r.returncode == 0 and dt < 2 and 'DzaWrt' in r.stdout
          and not (R / 'etc/uci-defaults/99-dzawrt-panel').exists(),
          f'{dt:.2f}s')
    check('panel terpasang di latar + lock bersih',
          wait_for(lambda: (R / 'usr/lib/.dzwui/core.dat').exists()
                   and not (R / 'tmp/.dzawrt-pkg-install.lock').exists(),
                   12))
    check('tidak ada panggilan ubus selama install',
          not ubus_log.exists() or ubus_log.read_text() == '')
    check('LuCI menjawab sesudah install', luci_ok())

    # ---- postinst image offline (IPKG_INSTROOT) ----
    instroot = R / 'instroot'
    (instroot / 'usr/libexec/rpcd').mkdir(parents=True)
    (instroot / 'usr/libexec/rpcd/optimasi-starlink').write_text('x')
    clear_svc()
    r, dt = run(adapt(makefile_script(eng_mk, 'optimasi-starlink',
                                      'postinst')),
                {'IPKG_INSTROOT': str(instroot)})
    check('postinst optimasi INSTROOT: symlink rc.d di rootfs',
          (instroot / 'etc/rc.d/S95optimasi-starlink').is_symlink()
          and svc_calls() == [])
    r, dt = run(adapt(makefile_script(dz_mk, 'dzawrt', 'postinst')),
                {'IPKG_INSTROOT': str(instroot), 'PANEL_SLEEP': '3'})
    check('postinst panel INSTROOT: tidak menjadwalkan apa pun',
          r.returncode == 0 and dt < 2
          and not (R / 'tmp/.dzawrt-pkg-install.lock').exists())

    # ---- uci-defaults boot pertama image offline ----
    import shutil
    shutil.rmtree(R / 'usr/lib/.dzwui')
    (R / 'etc/uci-defaults/99-dzawrt-panel').write_text(
        ucidef.replace('/usr/bin/dzawrt', str(panel))
              .replace('/usr/lib/.dzwui/core.dat',
                       str(R / 'usr/lib/.dzwui/core.dat'))
              .replace('/tmp/.dzawrt-pkg-install',
                       str(R / 'tmp/.dzawrt-pkg-install'))
              .replace('/tmp/dzawrt-install.log',
                       str(R / 'tmp/dzawrt-install.log')))
    r, dt = run(f"sh {R}/etc/uci-defaults/99-dzawrt-panel",
                {'PANEL_SLEEP': '2', 'DZAWRT_BOOT_DELAY': '0'})
    check('uci-defaults boot pertama: keluar seketika, panel '
          'terpasang di latar',
          r.returncode == 0 and dt < 2
          and wait_for(lambda: (R / 'usr/lib/.dzwui/core.dat').exists(),
                       12), f'{dt:.2f}s')

    # ---- upgrade dari keadaan r7 (sudah terapan, penanda lama) ----
    state = R / 'etc/optimasi-starlink'
    uci_set('optimasi-starlink.main.enabled', '1')
    uci_set('sqm.starlink', 'queue')
    for k, v in [('enabled', '1'), ('interface', 'eth1'),
                 ('download', '100000'), ('upload', '20000'),
                 ('qdisc', 'cake'), ('script', 'piece_of_cake.qos'),
                 ('linklayer', 'none')]:
        uci_set(f'sqm.starlink.{k}', v)
    (state / 'sqm.created').write_text('starlink')
    uci_set('dhcp.cfg01411c.noresolv', '1')
    uci_set('dhcp.cfg01411c.allservers', '1')
    subprocess.run([str(bindir / 'uci'), 'add_list',
                    'dhcp.cfg01411c.server=8.8.8.8'], env=env)
    for s in ['8.8.4.4', '9.9.9.9', '149.112.112.112']:
        subprocess.run([str(bindir / 'uci'), 'add_list',
                        f'dhcp.cfg01411c.server={s}'], env=env)
    (state / 'dns.applied').write_text('1')
    uci_set('network.starlink_dish', 'route')
    uci_set('network.starlink_dish.interface', 'wan')
    uci_set('network.starlink_dish.target', '192.168.100.1/32')
    (state / 'bypass.applied').write_text('1')
    uci_set('network.wan.mtu', '1500')
    uci_set('firewall.wan.mtu_fix', '1')
    (state / 'mtu.applied').write_text('1')
    clear_svc()
    r, dt = run(f'{engine} apply')
    check('upgrade r7->r8 apply ON: tanpa restart layanan',
          r.returncode == 0 and svc_calls() == []
          and (state / 'sqm.applied').exists(), str(svc_calls()))

    # ---- 10 reboot simulasi ----
    def reboot(n, label):
        clear_svc()
        r, dt = run(f'. {init_p}; start')
        wait_for(lambda: not (R / 'tmp/optimasi-apply.lock').exists(),
                 20)
        time.sleep(0.3)
        calls = svc_calls()
        ok_luci = luci_ok()
        cycles.append((n, label, round(dt, 2), calls, ok_luci))
        print(f'REBOOT {n}/10 {label}: start {dt:.2f}s, '
              f'layanan={calls}, LuCI={"OK" if ok_luci else "GAGAL"}')
        return dt, calls, ok_luci

    # master masih ON dari upgrade: reboot 1-3 tanpa restart
    for n in (1, 2, 3):
        dt, calls, ok = reboot(n, 'master ON')
        check(f'reboot {n} ON: cepat, tanpa restart, LuCI OK',
              dt < 2 and calls == [] and ok)
    # matikan master lewat apply (seperti toggle LuCI)
    uci_set('optimasi-starlink.main.enabled', '0')
    clear_svc()
    r, dt = run(f'{engine} apply')
    check('toggle OFF membalikkan semua (sqm stop, dnsmasq restart, '
          'network+firewall reload)',
          set(svc_calls()) == {'sqm stop', 'dnsmasq restart',
                               'network reload', 'firewall reload'}
          and uci_get('sqm.starlink.enabled') is None
          and uci_get('dhcp.cfg01411c.server') is None
          and uci_get('network.starlink_dish.target') is None
          and uci_get('network.wan.mtu') is None
          and not list(state.glob('*.applied')), str(svc_calls()))
    for n in (4, 5):
        dt, calls, ok = reboot(n, 'master OFF')
        check(f'reboot {n} OFF: tanpa panggilan layanan, LuCI OK',
              dt < 2 and calls == [] and ok)
    # nyalakan lagi
    uci_set('optimasi-starlink.main.enabled', '1')
    clear_svc()
    r, dt = run(f'{engine} apply')
    check('toggle ON menerapkan semua fitur sekali',
          set(svc_calls()) == {'sqm restart', 'dnsmasq restart',
                               'network reload', 'firewall reload'}
          and uci_get('sqm.starlink.enabled') == '1'
          and uci_get('network.wan.mtu') == '1500', str(svc_calls()))
    clear_svc()
    r, dt = run(f'{engine} apply')
    check('apply ON kedua idempotent: tanpa restart',
          svc_calls() == [], str(svc_calls()))
    for n in (6, 7, 8):
        dt, calls, ok = reboot(n, 'master ON')
        check(f'reboot {n} ON: cepat, tanpa restart, LuCI OK',
              dt < 2 and calls == [] and ok)
    # master OFF ditulis langsung ke config (sisa terapan ada):
    # reboot harus membalikkan di latar, berikutnya bersih.
    uci_set('optimasi-starlink.main.enabled', '0')
    dt, calls, ok = reboot(9, 'master OFF sisa terapan')
    check('reboot 9 OFF sisa: dibalikkan di latar, LuCI OK',
          dt < 2 and ok and 'sqm stop' in calls
          and not list(state.glob('*.applied')), str(calls))
    dt, calls, ok = reboot(10, 'master OFF bersih')
    check('reboot 10 OFF bersih: tanpa panggilan, LuCI OK',
          dt < 2 and calls == [] and ok)
    check('10 siklus reboot tercatat, LuCI OK semua',
          len(cycles) == 10 and all(c[4] for c in cycles))

    # ---- OFF tidak menyentuh konfigurasi pengguna sendiri ----
    uci_set('sqm.punya_user', 'queue')
    uci_set('sqm.punya_user.enabled', '1')
    clear_svc()
    r, dt = run(f'{engine} apply')  # master OFF, tanpa penanda
    check('OFF tanpa penanda: SQM pengguna tidak disentuh',
          svc_calls() == []
          and uci_get('sqm.punya_user.enabled') == '1',
          str(svc_calls()))
    # ON memakai section pengguna, OFF mengembalikan enabled=1
    uci_set('optimasi-starlink.main.enabled', '1')
    run(f'{engine} apply')
    uci_set('optimasi-starlink.main.enabled', '0')
    clear_svc()
    run(f'{engine} apply')
    check('OFF mengembalikan SQM pengguna tetap aktif',
          uci_get('sqm.punya_user.enabled') == '1'
          and 'sqm stop' not in svc_calls(), str(svc_calls()))

    # ---- layanan menggantung dibatasi waktu ----
    uci_set('optimasi-starlink.main.enabled', '1')
    # paksa sqm berubah agar restart dipanggil
    uci_set('optimasi-starlink.main.sqm_download', '90000')
    r, dt = run(f'{engine} apply',
                {'SVC_SLEEP_sqm': '30', 'OS_SVC_TIMEOUT': '2'},
                timeout=30)
    check('layanan menggantung 30s dibatasi watchdog 2s',
          r.returncode == 0 and dt < 8, f'{dt:.2f}s')
    uci_set('optimasi-starlink.main.sqm_download', '100000')
    run(f'{engine} apply')
    uci_set('optimasi-starlink.main.enabled', '0')
    run(f'{engine} apply')

    # ---- uninstall bersih ----
    uci_set('optimasi-starlink.main.enabled', '1')
    run(f'{engine} apply')
    clear_svc()
    r, dt = run(adapt(makefile_script(eng_mk, 'optimasi-starlink',
                                      'prerm')) + '\n')
    # prerm tanpa argumen = remove (apk); script di atas tanpa $1
    check('prerm optimasi: terapan dibalikkan + init disable',
          uci_get('network.wan.mtu') is None
          and not list(state.glob('*.applied'))
          and 'optimasi-starlink disable' in svc_calls(),
          str(svc_calls()))
    r, dt = run(adapt(makefile_script(dz_mk, 'dzawrt', 'prerm')))
    check('prerm panel: panel copot, backup pengguna utuh',
          not (R / 'usr/lib/.dzwui').exists()
          and (R / 'root/.dzawrt-files/backup.txt').exists()
          and 'DzaWrt' in r.stdout)
    check('tidak ada panggilan ubus selama seluruh siklus',
          not ubus_log.exists() or ubus_log.read_text() == '')
    check('LuCI menjawab sesudah uninstall', luci_ok())
    server.shutdown()

print('ALL PASS' if not fails else f'GAGAL: {fails}')
raise SystemExit(1 if fails else 0)
