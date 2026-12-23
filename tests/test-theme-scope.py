#!/usr/bin/env python3
"""Tema tetap untuk aplikasi lain, tetapi tidak menimpa Tomato Tunnel."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
panel = (ROOT / "openwrt/package-builder/dzawrt/files/dzawrt").read_text()
makefile = (ROOT / "openwrt/package-builder/dzawrt/Makefile").read_text()
theme = panel[panel.index("theme_extra()"):panel.index("# kredit footer")]
fails = []

def check(name, ok):
    print(("PASS " if ok else "FAIL ") + name)
    if not ok:
        fails.append(name)

check("halaman Tomato dikecualikan dari banner/kartu generik",
      theme.count(':not(:has([class*="tt-"],[class*="tomato"]))') >= 18)
check("tidak ada aturan yang memaksa isi Tomato",
      '[class*="tomato"] :' not in theme and '[class*="tt-"] :' not in theme)
check("aplikasi lain tetap bertema", '[class*="banner"]' in theme and ".oc " in theme)
check("shell LuCI tetap bertema", "header, header.fixed" in theme and ".main-left" in theme)
check("Navy LED Auto utuh", "--dz-bg:#0a1628" in panel and "animation:dzled 36s" in panel)
check("kurung CSS seimbang", theme.count("{") == theme.count("}"))
check("upgrade menulis ulang tema lama dari backup",
      "step_theme >/dev/null 2>&1" in panel and 'cp "$CSS.bak" "$CSS"' in panel)
check("versi panel 1.2.9-r6", "PKG_RELEASE:=6" in makefile and "1.2.9-r6" in makefile)
print(f"\n{len(fails)} gagal")
raise SystemExit(1 if fails else 0)
