#!/usr/bin/env python3
"""dzaparental + luci-app-dzaparental 1.0-r4 di package builder:
versi, dependensi dua branch, payload lengkap, pilihan workflow."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PB = ROOT / 'openwrt/package-builder'
fails = []


def check(name, ok):
    print(('PASS ' if ok else 'FAIL ') + name)
    if not ok:
        fails.append(name)


eng_mk = (PB / 'dzaparental/Makefile').read_text()
luci_mk = (PB / 'luci-app-dzaparental/Makefile').read_text()
build = (ROOT / 'scripts/build-packages.sh').read_text()
workflow = (ROOT / '.github/workflows/package-openwrt.yml').read_text()

check('versi dzaparental 1.0-r4 di kedua Makefile',
      eng_mk.count('PKG_VERSION:=1.0') == 1
      and eng_mk.count('PKG_RELEASE:=4') == 1
      and luci_mk.count('PKG_VERSION:=1.0') == 1
      and luci_mk.count('PKG_RELEASE:=4') == 1)
check('dependensi mesin lengkap, libustream virtual dua branch',
      all(d in eng_mk for d in (
          '+ca-bundle', '+conntrack', '+coreutils-sha256sum', '+curl',
          '+dnsmasq-full', '+flock', '+https-dns-proxy', '+ip',
          '+ip6tables-nft', '+iptables-mod-filter', '+iptables-nft',
          '+libustream-mbedtls', '+nftables'))
      and 'libustream-mbedtls20201210' not in
      eng_mk.split('DEPENDS:=')[1].split('PKGARCH')[0])
check('luci depend dzaparental + luci-base, backend 0755',
      'LUCI_DEPENDS:=+luci-base +dzaparental' in luci_mk
      and 'PKG_FILE_MODES:=/usr/libexec/rpcd/dzaparental:root:root:0755'
      in luci_mk)
check('conffiles parental + white/black',
      all(c in eng_mk for c in ('/etc/config/parental',
                                '/etc/parental/white',
                                '/etc/parental/black')))
payload = [
    'dzaparental/files/etc/config/parental',
    'dzaparental/files/etc/init.d/dzaparental',
    'dzaparental/files/etc/hotplug.d/iface/99-dzaparental-autoupdate',
    'dzaparental/files/etc/uci-defaults/99-dzaparental-migrate',
    'dzaparental/files/etc/parental/black',
    'dzaparental/files/etc/parental/white',
    'dzaparental/files/lib/upgrade/keep.d/dzaparental',
    'dzaparental/files/usr/sbin/dzaparental',
    'dzaparental/files/usr/share/dzaparental/subs',
    'luci-app-dzaparental/root/usr/libexec/rpcd/dzaparental',
    'luci-app-dzaparental/root/usr/share/luci/menu.d/luci-app-dzaparental.json',
    'luci-app-dzaparental/root/usr/share/rpcd/acl.d/luci-app-dzaparental.json',
    'luci-app-dzaparental/htdocs/luci-static/resources/view/dzaparental/overview.js',
]
check('payload lengkap', all((PB / p).is_file() for p in payload))
check('daftar kategori yaml lengkap',
      len(list((PB / 'dzaparental/files/usr/share/dzaparental/lists')
               .glob('*.yaml'))) == 10)
check('saklar utama bawaan OFF',
      "option enabled '0'" in
      (PB / 'dzaparental/files/etc/config/parental').read_text())
menu = json.loads((PB / payload[10]).read_text())
acl = json.loads((PB / payload[11]).read_text())
check('menu + ACL LuCI valid',
      'admin/services/dzaparental' in menu
      and 'luci-app-dzaparental' in acl)
check('build script: salin, pilihan dzaparental, ikut semua, dist',
      'cp -a openwrt/package-builder/dzaparental sdk/package/' in build
      and 'cp -a openwrt/package-builder/luci-app-dzaparental sdk/package/'
      in build
      and "dzaparental) pkgs='dzaparental luci-app-dzaparental';;" in build
      and 'dzaparental luci-app-dzaparental' in
      build.split('semua) pkgs=')[1].split(';;')[0]
      and 'dzaparental*.$ext' in build
      and 'luci-app-dzaparental*.$ext' in build)
check('workflow pilihan dzaparental',
      'options: [semua, jarviswrt, dzawrt, optimasi-starlink, dzaparental, dzatunnel, mihomo-meta]'
      in workflow)


# --- perbaikan transisi 1.0-r2 ---
lib = PB / 'dzaparental/files/usr/lib/dzaparental'
common = (lib / 'common.sh').read_text()
sched = (lib / 'sched.sh').read_text()
flush = (lib / 'flush.sh').read_text()
engine = (lib / 'engine.sh').read_text()
rpcd = (PB / 'luci-app-dzaparental/root/usr/libexec/rpcd/dzaparental').read_text()
overview = (PB / 'luci-app-dzaparental/htdocs/luci-static/resources/view/'
            'dzaparental/overview.js').read_text()
check('jam malam divalidasi rentang 00:00-23:59 (common+rpcd+sched+UI)',
      'dz_sched_valid()' in common
      and '([01][0-9]|2[0-3]):[0-5][0-9]' in common
      and 'dz_sched_valid "$sched"' in common
      and 'dz_sched_valid "$sched"' in rpcd
      and '([01][0-9]|2[0-3]):[0-5][0-9]' in sched
      and '([01][0-9]|2[0-3]):[0-5][0-9]' in overview)
check('jam malam selesai: yang lepas ikut di-flush arah membuka',
      'diff_macs "$old" "$M"' in sched
      and 'flush.sh --open $lepas' in sched
      and 'flush.sh $masuk' in sched)
check('flush --open tanpa jeda reset, menutup tetap jeda 3 detik',
      '--open) open=1' in flush
      and 'nft delete table inet parental_jeda' in flush
      and '[ $open = 0 ] && ( sleep 3' in flush)
check('flush global cadangan hanya tanpa target spesifik',
      'if [ -n "$targets" ]; then' in flush
      and 'flush dilewati' in flush)
check('engine membedakan penanda flush buka/tutup',
      'parental.flush-open-macs' in engine
      and 'flush.sh --open $open_macs' in engine
      and 'flush.sh --open' in engine)
check('rpcd menandai arah membuka per perangkat + global',
      'flush_mark "$mac" open' in rpcd
      and 'flush_global open' in rpcd)
check('UI petunjuk muat ulang tab sesudah membuka blokir',
      'OPEN_HINT' in overview and 'muat ulang tab' in overview
      and "toast('Blokir dibuka.'+OPEN_HINT)" in overview)
check('changelog dzaparental menjelaskan performa game r3',
      'Performa Game' in (PB / 'dzaparental/changelog.txt').read_text()
      and 'jam malam' in (PB / 'dzaparental/changelog.txt').read_text())

# --- log query unlimited ringan 1.0-r2 ---
sbin = (PB / 'dzaparental/files/usr/sbin/dzaparental').read_text()
check('log backend: halaman ekor file + kursor offset, maks 500',
      'log_page_awk()' in sbin and 'tail -c +' in sbin
      and '"more":%s' in sbin and '[ "$limit" -gt 500 ]' in sbin)
check('log backend: filter + pencarian domain/perangkat di router',
      'filter == "b"' in sbin and 'hname[c]' in sbin
      and '/tmp/dhcp.leases' in sbin)
check('dashboard: ringkasan backend ter-cache, bukan semua baris',
      'log_stats_json()' in sbin and 'parental-qlog-stats' in sbin
      and 'callLogStats' in overview and 'STATS.total' in overview)
check('rpcd log berparameter + log_stats di ACL',
      'json_add_int limit 200' in rpcd and 'log_stats)' in rpcd
      and 'log_stats' in acl['luci-app-dzaparental']['read']['ubus']['dzaparental'])
check('UI log: muat per halaman, tombol muat lagi, jendela DOM terbatas',
      'loadLogPage' in overview and 'Muat 200 lagi' in overview
      and 'LOG.length>1000' in overview
      and 'Tanpa batas tampilan' in overview)
check('pengaman ukuran log dicek sebelum penanda harian',
      sbin.index('log_page_awk') > 0
      and common.index('52428800') < common.index('parental.logrotate.stamp'))
check('changelog dzaparental menjelaskan ringan tanpa ubah aturan',
      'tanpa mengubah aturan' in (PB / 'dzaparental/changelog.txt').read_text())

check('refresh log/dashboard di tempat + polling hanya tab aktif terlihat',
      'ensurePoll' in overview and 'document.hidden' in overview
      and "TAB==='Log'" in overview and "TAB==='Dashboard'" in overview
      and 'loadLogPage(true,true)' in overview
      and 'Muat ulang statistik' in overview
      and 'callLogStats(true)' in overview)
check('statistik force hanya refresh manual, polling pakai cache',
      'json_add_boolean force 0' in rpcd
      and 'log-stats-json force' in rpcd
      and 'force" != force' in sbin)
check('cache sinkronisasi konfigurasi berbasis hash isi',
      'sync.key' in common and 'sha256sum' in common
      and 'Cache sinkronisasi' in common)
check('hitungan daftar tanpa sha256 per status',
      'count.${_dir##*/}' in sbin)

# --- performa game + ringan 1.0-r4 ---
sni = (lib / 'sni.sh').read_text()
check('menu Performa Game sebelah Kontrol, saklar per sub-game',
      "'Dashboard','Kontrol','Performa Game','Perangkat'" in overview
      and 'function tabGame()' in overview
      and 'gameSubs()' in overview and 'perfToggles' in overview)
check('rpcd+ACL set_game_perf, set_device game_perf',
      'set_game_perf)' in rpcd and 'game_perf' in rpcd
      and 'set_game_perf' in acl['luci-app-dzaparental']['write']['ubus']['dzaparental'])
check('common: dz_game_perf hanya sub-game dikenal, global+perangkat',
      'DZ_GAME_SUBS=' in common and 'dz_game_perf()' in common
      and 'GAME_PERF=' in common and 'game_perf' in common)
check('engine: performa di bawah blokir (perf_effective)',
      'perf_effective()' in engine
      and 'case " $1 " in *" games "*) return ;; esac' in engine
      and 'perf4_$G' in engine and 'nftset=/$_w/4#inet#parental#perf4_$G' in engine)
check('engine urutan chain: white < black < perf < QUIC',
      engine.index('@white4 accept') < engine.index('@black4 meta')
      < engine.index('@perf4_$G counter accept')
      < engine.index('udp dport 443 counter drop'))
check('sni: urutan white RETURN < black DROP < perf RETURN, tanpa drop QUIC dobel',
      '--string $w -j RETURN' in sni and 'kwords' in sni and 'pwords' in sni
      and sni.index('for w in $kwords') < sni.index('for w in $pwords')
      and '-p udp --dport 443 -j DROP' not in sni)
check('ringan: log dimuat malas, refresh tak berubah tanpa render ulang',
      "if(!LOG_LOADED&&!LOG_LOADING)" in overview
      and 'STATS_SIG' in overview and 'LOG_SIG' in overview
      and 'callLog().then' not in overview)
check('ringan: memo pola SNI + memo src engine',
      '_pola_raw()' in sni and '_pc_$1' in sni
      and '_src_raw()' in engine and '$T/src.$1' in engine)

print(f"\n{len(fails)} gagal")
raise SystemExit(1 if fails else 0)
