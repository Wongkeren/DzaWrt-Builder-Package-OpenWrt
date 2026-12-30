#!/usr/bin/env python3
"""Test update-mihomo.py dengan server lokal: naik versi+hash bila
stable lebih baru, diam bila sama, gagal cek = file tidak berubah."""
import hashlib, io, json, os, pathlib, subprocess, sys, tarfile, tempfile, threading
from http.server import BaseHTTPRequestHandler, HTTPServer

ROOT = pathlib.Path(__file__).resolve().parents[1]
gagal = []
def check(nama, ok):
    print(('PASS' if ok else 'FAIL'), nama)
    if not ok: gagal.append(nama)

def tarball(v):
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode='w:gz') as tf:
        data = b'module github.com/metacubex/mihomo\n'
        info = tarfile.TarInfo(f'mihomo-{v}/go.mod')
        info.size = len(data)
        tf.addfile(info, io.BytesIO(data))
    return buf.getvalue()

MODE = {'tag': 'v1.19.36', 'prerelease': False}
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        if self.path.endswith('/releases/latest'):
            body = json.dumps({'tag_name': MODE['tag'],
                               'prerelease': MODE['prerelease']}).encode()
            self.send_response(200); self.end_headers(); self.wfile.write(body)
        elif '/tar.gz/refs/tags/v' in self.path:
            v = self.path.rsplit('/v', 1)[1]
            body = tarball(v)
            self.send_response(200); self.end_headers(); self.wfile.write(body)
        else:
            self.send_response(404); self.end_headers()

srv = HTTPServer(('127.0.0.1', 0), H)
threading.Thread(target=srv.serve_forever, daemon=True).start()
base = f'http://127.0.0.1:{srv.server_port}'

def jalan(mk_teks):
    d = pathlib.Path(tempfile.mkdtemp())
    mk, cl = d / 'Makefile', d / 'changelog.txt'
    mk.write_text(mk_teks); cl.write_text('en: lama\nid: lama\n')
    env = dict(os.environ, DZAWRT_MIHOMO_API=base, DZAWRT_MIHOMO_CODELOAD=base)
    env.pop('GH_TOKEN', None)
    r = subprocess.run([sys.executable, str(ROOT / 'scripts/update-mihomo.py'),
                        str(mk), str(cl)], capture_output=True, text=True, env=env)
    return r, mk.read_text(), cl.read_text()

MK = ('PKG_VERSION:=1.19.35\nPKG_RELEASE:=3\n'
      'PKG_HASH:=' + 'a' * 64 + '\n')

# 1. Stable lebih baru: versi naik, release reset 1, hash = tarball asli.
r, mk, cl = jalan(MK)
h = hashlib.sha256(tarball('1.19.36')).hexdigest()
check('naik ke 1.19.36-r1', 'PKG_VERSION:=1.19.36' in mk and 'PKG_RELEASE:=1' in mk)
check('hash terverifikasi dari unduhan', f'PKG_HASH:={h}' in mk)
check('changelog mencatat update otomatis', '1.19.36-r1' in cl and 'otomatis' in cl)

# 2. Sudah terbaru: tidak berubah.
MODE['tag'] = 'v1.19.35'
r, mk, cl = jalan(MK)
check('sudah terbaru tidak berubah', mk == MK and 'lama' in cl)

# 3. Prerelease/alpha ditolak, file tidak berubah.
MODE['tag'] = 'v1.19.99'; MODE['prerelease'] = True
r, mk, cl = jalan(MK)
check('prerelease ditolak', mk == MK)

# 4. Gagal jaringan: exit 0, file tidak berubah.
MODE['prerelease'] = False
d = pathlib.Path(tempfile.mkdtemp())
mkp, clp = d / 'Makefile', d / 'changelog.txt'
mkp.write_text(MK); clp.write_text('en: lama\nid: lama\n')
env = dict(os.environ, DZAWRT_MIHOMO_API='http://127.0.0.1:1',
           DZAWRT_MIHOMO_CODELOAD='http://127.0.0.1:1')
env.pop('GH_TOKEN', None)
r = subprocess.run([sys.executable, str(ROOT / 'scripts/update-mihomo.py'),
                    str(mkp), str(clp)], capture_output=True, text=True, env=env)
check('gagal cek exit 0 + versi tersimpan', r.returncode == 0 and mkp.read_text() == MK)

# 5. Terpasang di builder + workflow token.
build = (ROOT / 'scripts/build-packages.sh').read_text()
check('build cek update sebelum SDK',
      'update-mihomo.py' in build
      and build.index('update-mihomo.py') < build.index('cp -a openwrt/package-builder/mihomo-meta'))
check('hanya pilihan mihomo', 'semua|dzatunnel|mihomo-meta)' in build)
wf = (ROOT / '.github/workflows/package-openwrt.yml').read_text()
check('workflow GH_TOKEN untuk cek', 'GH_TOKEN' in wf)
mmk = (ROOT / 'openwrt/package-builder/mihomo-meta/Makefile').read_text()
check('sumber codeload + PKG_HASH', 'codeload.github.com/MetaCubeX/mihomo' in mmk
      and 'PKG_HASH:=' in mmk and 'PKG_BUILD_DIR:=$(BUILD_DIR)/mihomo-$(PKG_VERSION)' in mmk)

print('GAGAL:', gagal if gagal else 'tidak ada')
sys.exit(1 if gagal else 0)
