#!/usr/bin/env python3
"""Uji sandbox Optimasi Starlink: backend rpcd list/call + mode package.

Regresi RPCError -32000 Object not found: checkout GitHub Actions
memberi mode 644 pada root/usr/libexec/rpcd/optimasi-starlink dan
rpcd melewati plugin non-executable. Makefile wajib memaksa 0755
(PKG_FILE_MODES), postinst chmod, dan build script chmod + gerbang
staging. Script rpcd sendiri diuji list/call status/set dengan stub
jshn/uci/engine.
"""
import json
import os
import pathlib
import stat
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
PB = ROOT / 'openwrt/package-builder'
fails = []


def check(name, ok):
    print(('PASS ' if ok else 'FAIL ') + name)
    if not ok:
        fails.append(name)


luci_mk = (PB / 'luci-app-optimasi-starlink/Makefile').read_text()
eng_mk = (PB / 'optimasi-starlink/Makefile').read_text()
build = (ROOT / 'scripts/build-packages.sh').read_text()
check('PKG_FILE_MODES backend rpcd 0755',
      'PKG_FILE_MODES:=/usr/libexec/rpcd/optimasi-starlink:root:root:0755'
      in luci_mk)
check('postinst chmod backend sebelum reload tertunda',
      'chmod 755 /usr/libexec/rpcd/optimasi-starlink' in luci_mk
      and '"/etc/init.d/$$s" reload' in luci_mk
      and luci_mk.index('chmod 755 /usr/libexec/rpcd/optimasi-starlink')
      < luci_mk.index('"/etc/init.d/$$s" reload'))
_post = '\n'.join(
    l for l in luci_mk.split(
        'define Package/luci-app-optimasi-starlink/postinst')[1]
    .split('endef')[0].splitlines()
    if not l.lstrip().startswith('#'))
check('postinst tanpa restart layanan dan tanpa ubus, reload '
      'tertunda di latar',
      'restart' not in _post and 'ubus' not in _post
      and 'DZAWRT_RELOAD_DELAY' in _post and '&' in _post)
check('build script chmod backend + gerbang staging executable',
      'chmod 755 sdk/package/luci-app-optimasi-starlink/root/usr/libexec/rpcd/optimasi-starlink' in build
      and 'test -x "$backend"' in build)
check('revisi package naik 1.0-r8',
      'PKG_RELEASE:=8' in luci_mk and 'PKG_RELEASE:=8' in eng_mk
      and 'VERSION="1.0-r8"' in
      (PB / 'optimasi-starlink/files/optimasi-starlink').read_text())
acl = json.loads((PB / 'luci-app-optimasi-starlink/root/usr/share/rpcd/acl.d'
                  '/luci-app-optimasi-starlink.json').read_text())
menu = json.loads((PB / 'luci-app-optimasi-starlink/root/usr/share/luci/menu.d'
                   '/luci-app-optimasi-starlink.json').read_text())
check('ACL status/set + menu depends acl/uci',
      acl['luci-app-optimasi-starlink']['read']['ubus']
      == {'optimasi-starlink': ['status']}
      and acl['luci-app-optimasi-starlink']['write']['ubus']
      == {'optimasi-starlink': ['set']}
      and menu['admin/services/optimasi-starlink']['depends']['acl']
      == ['luci-app-optimasi-starlink'])

# Simulasi staging mode 644 -> PKG_FILE_MODES/postinst harus menyelamatkan.
with tempfile.TemporaryDirectory() as td:
    backend = pathlib.Path(td) / 'usr/libexec/rpcd/optimasi-starlink'
    backend.parent.mkdir(parents=True)
    backend.write_text('#!/bin/sh\n')
    backend.chmod(0o644)
    check('staging 644 terdeteksi non-executable (akar RPCError)',
          not os.access(backend, os.X_OK))
    backend.chmod(0o755)  # yang dilakukan PKG_FILE_MODES/postinst
    check('sesudah 0755 backend executable',
          stat.S_IMODE(backend.stat().st_mode) == 0o755
          and os.access(backend, os.X_OK))

# Jalankan script rpcd asli dengan stub jshn + engine palsu.
with tempfile.TemporaryDirectory() as td:
    td = pathlib.Path(td)
    (td / 'jshn.sh').write_text(
        'json_init(){ _j=""; }\n'
        'json_add_object(){ _j="$_j\\"$1\\":{"; }\n'
        'json_close_object(){ _j="$_j},"; }\n'
        'json_add_string(){ _j="$_j\\"$1\\":\\"$2\\","; }\n'
        'json_dump(){ echo "{$_j}" | sed \'s/,}/}/g\'; }\n'
        'json_load(){ _in="$1"; }\n'
        'json_get_var(){ eval "$1=$(echo "$_in" | '
        'sed -n "s/.*\\"$2\\":\\"\\([^\\"]*\\)\\".*/\\1/p")"; }\n')
    (td / 'engine').write_text(
        '#!/bin/sh\n[ "$1" = status ] && '
        'echo \'{"version":"1.0-r8","enabled":false}\'\n')
    (td / 'engine').chmod(0o755)
    src = (PB / 'luci-app-optimasi-starlink/root/usr/libexec/rpcd'
           '/optimasi-starlink').read_text()
    script = td / 'optimasi-starlink'
    script.write_text(src.replace('/usr/share/libubox/jshn.sh',
                                  str(td / 'jshn.sh'))
                      .replace('/usr/bin/optimasi-starlink',
                               str(td / 'engine')))
    script.chmod(0o755)
    out = subprocess.run([str(script), 'list'], capture_output=True,
                         text=True)
    try:
        listed = json.loads(out.stdout)
    except ValueError:
        listed = {}
    check('rpcd list JSON valid status+set',
          out.returncode == 0 and set(listed) == {'status', 'set'}
          and set(listed.get('set', {})) == {'option', 'value'})
    out = subprocess.run([str(script), 'call', 'status'],
                         capture_output=True, text=True)
    try:
        status = json.loads(out.stdout)
    except ValueError:
        status = {}
    check('rpcd call status JSON valid',
          out.returncode == 0 and status.get('version') == '1.0-r8')

print('ALL PASS' if not fails else f'GAGAL: {fails}')
sys.exit(1 if fails else 0)
