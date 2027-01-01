#!/usr/bin/env python3
"""Format catatan Release: hanya update package, dua bahasa, tanpa
link download, tanpa kata kelemahan/kelebihan, tanpa baris dobel."""
import hashlib
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN = ["kelemahan", "weakness", "kelebihan", "belum teruji",
             "peringatan", "http://", "https://"]


def render(version, ext, select, files):
    with tempfile.TemporaryDirectory() as td:
        dist = Path(td)
        sums = []
        for name in files:
            (dist / name).write_bytes(b"dummy-" + name.encode())
            sums.append(f"{hashlib.sha256((dist / name).read_bytes()).hexdigest()}  {name}")
        (dist / "SHA256SUMS.txt").write_text("\n".join(sums) + "\n")
        subprocess.run(
            ["bash", str(ROOT / "scripts/release-notes.sh"),
             version, ext, select, str(dist)],
            check=True, capture_output=True, text=True)
        return (dist / "notes.md").read_text()


def check(notes, version, ext, files):
    low = notes.lower()
    for word in FORBIDDEN:
        assert word not in low, f"kata terlarang muncul: {word}"
    lines = [ln for ln in notes.splitlines() if ln.strip()]
    dupes = [ln for ln, n in Counter(lines).items() if n > 1]
    assert not dupes, f"baris dobel: {dupes}"
    assert lines[0] == f"# DzaWrt Packages for OpenWrt {version} (.{ext})"
    for heading in ("## What's new", "## Pembaruan", "## Packages", "## SHA256SUMS"):
        assert heading in lines, f"judul hilang: {heading}"
    order = [lines.index(h) for h in
             ("## What's new", "## Pembaruan", "## Packages", "## SHA256SUMS")]
    assert order == sorted(order), "urutan bagian salah"
    for name in files:
        assert f"- `{name}`" in lines, f"package hilang: {name}"


def main():
    apk = ["dzawrt-1.2.9-r8.apk", "jarviswrt-2.9-r7.apk",
           "luci-app-optimasi-starlink-1.0-r9.apk", "optimasi-starlink-1.0-r9.apk",
           "dzaparental-1.0-r4.apk", "luci-app-dzaparental-1.0-r4.apk"]
    notes = render("25.12.7", "apk", "semua", apk)
    check(notes, "25.12.7", "apk", apk)
    for token in ("dzawrt 1.2.9-r8", "optimasi-starlink 1.0-r9", "jarviswrt 2.9-r7", "dzaparental 1.0-r4"):
        assert notes.count(token) == 2, f"{token} harus muncul di dua bahasa"

    ipk = ["dzawrt_1.2.9-r8_all.ipk"]
    notes = render("24.10.8", "ipk", "dzawrt", ipk)
    check(notes, "24.10.8", "ipk", ipk)
    assert "optimasi-starlink" not in notes and "jarviswrt" not in notes
    assert "dzaparental" not in notes
    assert notes.count("dzawrt 1.2.9-r8") == 2
    assert "layar HP" in notes  # pembaruan terakhir dzawrt sendiri

    # Pilihan dzaparental: hanya pembaruan dzaparental, bukan global.
    par = ["dzaparental-1.0-r4.apk", "luci-app-dzaparental-1.0-r4.apk"]
    notes = render("25.12.7", "apk", "dzaparental", par)
    check(notes, "25.12.7", "apk", par)
    assert notes.count("dzaparental 1.0-r4") == 2
    for other in ("dzawrt 1", "jarviswrt", "optimasi-starlink"):
        assert other not in notes, other

    # Semua: pembaruan terakhir masing-masing paket, teksnya beda-beda.
    notes = render("25.12.7", "apk", "semua", apk)
    for marker in ("layar HP", "Desain mesin saja", "Saklar Utama OFF",
                   "Performa Game"):
        assert marker in notes, marker

    # Pilihan yang tidak terbangun harus gagal, bukan catatan global.
    try:
        render("25.12.7", "apk", "jarviswrt", par)
        raise AssertionError("pilihan tidak terbangun harus gagal")
    except subprocess.CalledProcessError:
        pass

    # Judul Release mengikuti pilihan paket, tanpa tanggal/jam:
    # satu paket -> "<nama> <versi>", semua -> "Package OpenWrt <versi>".
    def title(select, version):
        out = subprocess.run(
            ["bash", str(ROOT / "scripts/release-title.sh"), select, version],
            check=True, capture_output=True, text=True)
        return out.stdout.strip()

    for version in ("24.10.8", "25.12.7"):
        assert title("semua", version) == f"Package OpenWrt {version}"
        assert title("dzawrt", version) == "dzawrt 1.2.9-r8"
        assert title("jarviswrt", version) == "jarviswrt 2.9-r7"
        assert title("optimasi-starlink", version) == "optimasi-starlink 1.0-r9"
        assert title("dzaparental", version) == "dzaparental 1.0-r4"
    publish = (ROOT / "scripts/publish-latest.sh").read_text()
    assert '--title "$TITLE"' in publish and "($stamp WIB)" not in publish
    # Release terbaru wajib ditandai Latest secara eksplisit, bukan
    # --latest=false seperti sebelumnya (badge Latest tidak pernah
    # menempel ke release baru). RELEASE_LATEST=false hanya untuk
    # job 24.x saat run keduanya, diatur workflow.
    assert '--latest="$LATEST"' in publish
    assert '--latest=false' not in publish
    assert 'LATEST="${RELEASE_LATEST:-true}"' in publish
    workflow = (ROOT / ".github/workflows/package-openwrt.yml").read_text()
    assert "export RELEASE_LATEST" in workflow
    # Feed bertag tetap tidak boleh merebut badge Latest.
    assert "gh release create dzawrt-feed-25.12 --latest=false" in workflow

    print("test-release-notes: OK")
    print("----- contoh catatan (semua, apk) -----")
    print(render("25.12.7", "apk", "semua", apk))
    return 0


if __name__ == "__main__":
    sys.exit(main())
