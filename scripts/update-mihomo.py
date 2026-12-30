#!/usr/bin/env python3
"""Cek rilis stable terbaru MetaCubeX/mihomo sebelum build dan
naikkan mihomo-meta otomatis bila lebih baru (pola update-apps.py
builder STB: hash dihitung dari unduhan asli, gagal cek = versi
tersimpan dipakai, build tidak berhenti).

Hanya rilis stable: endpoint releases/latest GitHub tidak pernah
mengembalikan prerelease/alpha. Sumber diambil sebagai tarball
resmi codeload.github.com per tag, jadi PKG_HASH di Makefile bisa
dihitung dan diverifikasi dari unduhan yang sama persis dengan
yang nanti diunduh SDK. Perubahan hanya untuk run ini (checkout
Actions); repo tetap menyimpan versi terakhir yang dipatch manual.
"""
import hashlib, io, json, os, pathlib, re, sys, tarfile, urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
API = os.environ.get('DZAWRT_MIHOMO_API', 'https://api.github.com')
CODELOAD = os.environ.get('DZAWRT_MIHOMO_CODELOAD',
                          'https://codeload.github.com')
UA = {'User-Agent': 'DzaWrt-Builder/1.0'}
if os.environ.get('GH_TOKEN'):
    UA['Authorization'] = 'Bearer ' + os.environ['GH_TOKEN']

def versi_tuple(v):
    return tuple(int(x) for x in v.split('.'))

def latest_stable():
    req = urllib.request.Request(
        f'{API}/repos/MetaCubeX/mihomo/releases/latest', headers=UA)
    with urllib.request.urlopen(req, timeout=30) as r:
        data = json.load(r)
    if data.get('prerelease') or data.get('draft'):
        raise ValueError('rilis terbaru bukan stable')
    tag = data['tag_name']
    m = re.fullmatch(r'v(\d+\.\d+\.\d+)', tag)
    if not m:
        raise ValueError(f'tag tidak dikenal: {tag}')
    return m.group(1)

def unduh_sumber(v):
    """Unduh tarball tag v, kembalikan sha256 sesudah memastikan
    isinya benar-benar pohon sumber mihomo versi itu."""
    url = f'{CODELOAD}/MetaCubeX/mihomo/tar.gz/refs/tags/v{v}'
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=300) as r:
        blob = r.read()
    with tarfile.open(fileobj=io.BytesIO(blob), mode='r:gz') as tf:
        nama = tf.getnames()
    if f'mihomo-{v}/go.mod' not in nama:
        raise ValueError(f'tarball v{v} tidak berisi mihomo-{v}/go.mod')
    return hashlib.sha256(blob).hexdigest()

def main(argv):
    mk_path = pathlib.Path(argv[1]) if len(argv) > 1 else \
        ROOT / 'openwrt/package-builder/mihomo-meta/Makefile'
    cl_path = pathlib.Path(argv[2]) if len(argv) > 2 else \
        ROOT / 'openwrt/package-builder/mihomo-meta/changelog.txt'
    mk = mk_path.read_text()
    m = re.search(r'^PKG_VERSION:=(\d+\.\d+\.\d+)$', mk, re.M)
    if not m:
        print('mihomo-meta: PKG_VERSION tidak ditemukan, lewati')
        return 0
    sekarang = m.group(1)
    try:
        terbaru = latest_stable()
        if versi_tuple(terbaru) <= versi_tuple(sekarang):
            print(f'mihomo-meta {sekarang} sudah stable terbaru')
            return 0
        h = unduh_sumber(terbaru)
    except Exception as e:
        print(f'mihomo-meta cek update gagal, pakai {sekarang}: {e}')
        return 0
    # Hash sudah terverifikasi dari unduhan asli; baru tulis file.
    mk = re.sub(r'^PKG_VERSION:=.*$', f'PKG_VERSION:={terbaru}', mk,
                count=1, flags=re.M)
    mk = re.sub(r'^PKG_RELEASE:=.*$', 'PKG_RELEASE:=1', mk,
                count=1, flags=re.M)
    mk, n = re.subn(r'^PKG_HASH:=[0-9a-f]{64}$', f'PKG_HASH:={h}', mk,
                    count=1, flags=re.M)
    if not n:
        print('mihomo-meta: PKG_HASH tidak ditemukan, lewati')
        return 0
    mk_path.write_text(mk)
    cl_path.write_text(
        '# Pembaruan terakhir mihomo-meta. Perbarui file ini setiap patch\n'
        '# mihomo-meta baru, bersamaan dengan menaikkan versi paket.\n'
        f'en: Mihomo core updated automatically to {terbaru}-r1, the '
        'latest stable MetaCubeX release, built by DzaWrt from the '
        'official source and signed with the DzaWrt key in the DzaWrt '
        'feed (release dzawrt-feed-25.12).\n'
        f'id: Core Mihomo diperbarui otomatis ke {terbaru}-r1, rilis '
        'stable terbaru MetaCubeX, dibangun DzaWrt dari sumber resmi '
        'dan ditandatangani kunci DzaWrt di feed DzaWrt (release '
        'dzawrt-feed-25.12).\n')
    print(f'mihomo-meta diperbarui otomatis {sekarang} -> {terbaru}-r1')
    return 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
