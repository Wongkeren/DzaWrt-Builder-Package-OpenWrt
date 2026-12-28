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
    assert "boot-safety update" in notes or "jarviswrt" in notes
    assert "pembaruan keamanan boot" in notes or "Desain mesin saja" in notes


def main():
    apk = ["dzawrt-1.2.9-r7.apk", "jarviswrt-2.9-r6.apk",
           "luci-app-optimasi-starlink-1.0-r8.apk", "optimasi-starlink-1.0-r8.apk",
           "dzaparental-1.0-r1.apk", "luci-app-dzaparental-1.0-r1.apk"]
    notes = render("25.12.7", "apk", "semua", apk)
    check(notes, "25.12.7", "apk", apk)
    for token in ("dzawrt 1.2.9-r7", "optimasi-starlink 1.0-r8", "jarviswrt 2.9-r6", "dzaparental 1.0-r1"):
        assert notes.count(token) == 2, f"{token} harus muncul di dua bahasa"

    ipk = ["dzawrt_1.2.9-r7_all.ipk"]
    notes = render("24.10.8", "ipk", "dzawrt", ipk)
    check(notes, "24.10.8", "ipk", ipk)
    assert "optimasi-starlink" not in notes and "jarviswrt" not in notes
    assert "dzaparental" not in notes

    print("test-release-notes: OK")
    print("----- contoh catatan (semua, apk) -----")
    print(render("25.12.7", "apk", "semua", apk))
    return 0


if __name__ == "__main__":
    sys.exit(main())
