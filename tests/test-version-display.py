#!/usr/bin/env python3
"""Tampilan versi patch persis + simulasi patch lebih baru (sandbox)."""
import os, pathlib, subprocess, tempfile
ROOT = pathlib.Path(__file__).resolve().parent.parent
wf = (ROOT / '.github/workflows/package-openwrt.yml').read_text()
# Pilihan versi: keduanya (default, perilaku lama) / 25 saja / 24 saja,
# matrix dinamis dari job setup.
assert "options: [keduanya, '25', '24']" in wf
assert 'default: keduanya' in wf
assert 'versions=["25.12.7"]' in wf
assert 'versions=["24.10.8"]' in wf
assert 'versions=["24.10.8","25.12.7"]' in wf
assert 'version: ${{ fromJSON(needs.setup.outputs.versions) }}' in wf
# Signing/feed hanya 25.x, publish release per versi: pilihan 24 saja
# tidak menerbitkan feed, pilihan 25 saja tetap menerbitkannya.
assert "if: startsWith(matrix.version, '25.')" in wf
assert 'dzawrt-feed-25.12' in wf
assert 'patch terbaru terdeteksi otomatis saat Run' in wf
assert 'dist/version.txt' in wf  # tag Release dari versi hasil deteksi
print('PASS workflow-matrix-patch-persis')
with tempfile.TemporaryDirectory() as td:
    listing = pathlib.Path(td) / 'listing.html'
    listing.write_text('<a href="25.12.7/">x</a><a href="25.12.8/">x</a>')
    env = {**os.environ, 'DZAWRT_VERSION_LISTING_FILE': str(listing),
           'DZAWRT_SKIP_VERIFY': '1', 'DZAWRT_DRY_RUN': '1'}
    r = subprocess.run(['bash', str(ROOT / 'scripts/build-packages.sh'),
                        '25.12.7', 'semua'],
                       capture_output=True, text=True, env=env, cwd=ROOT)
    assert r.returncode == 0, r.stdout + r.stderr
    assert 'Versi OpenWrt persis hasil deteksi otomatis: 25.12.8' in r.stdout, r.stdout
print('PASS simulasi-patch-25.12.8')
build = (ROOT / 'scripts/build-packages.sh').read_text()
assert 'Versi persis hasil deteksi otomatis saat Run: $VERSION' in build
print('PASS notes-versi-persis')
# Regresi run #14: cwd saat notes ditulis adalah dist/, menulis
# dist/version.txt relatif menghasilkan dist/dist/version.txt dan
# step Publish gagal membaca dist/version.txt.
assert '> "$ROOT/dist/version.txt"' in build
assert '> dist/version.txt' not in build
print('PASS version-txt-path-absolut')
print('ALL PASS')
