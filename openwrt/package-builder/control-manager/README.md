# Control Manager 1.0 — dibuat oleh DzaWrt

Penyaring DNS ringan untuk OpenWrt: Dashboard, Query Log, Filters,
blokir per perangkat, dan pengaturan DNS dalam satu Web UI LuCI
(Services → Control Manager), bahasa Indonesia, ramah HP.

## Fitur

- Dashboard: total query, diblokir, persen diblokir, rata-rata
  proses (perkiraan log), top domain, top perangkat, grafik per jam.
- Query Log: waktu, perangkat, domain, status, alasan daftar;
  filter teks/status/perangkat, urutan waktu/domain.
- Filters: blocklist GitHub (AdGuard DNS filter, HaGeZi Light,
  StevenBlack; tambah URL sendiri), whitelist selalu menang,
  custom rules `||domain^` / `@@||domain^`, DNS rewrites,
  interval update + update sekarang.
- Web Porn tertanam (6.519 domain) + kategori per perangkat:
  Anti Iklan, Web Porn, Sosmed, Streaming, YouTube, TikTok,
  WhatsApp, Games, E-Wallet; mode ikut global / filter sendiri /
  tanpa filter; jadwal blokir penuh; whitelist dan upstream
  per perangkat.
- DNS: upstream DoH/plain (preset Cloudflare/Google/Quad9,
  bawaan Cloudflare DoH), bootstrap, fallback, cache, parallel
  requests, mode blokir 0.0.0.0/NXDOMAIN, safe search,
  parental control, query log on/off.

## Model ringan & keamanan boot

Tanpa daemon DNS baru: dnsmasq grup per profil unik (port 55401+),
nft redirect DNS klien LAN ke profil perangkatnya, upstream DoH
instance sendiri (55353+) atau plain. **Tidak ada init script,
rc.d, uci-defaults, atau procd trigger.** Saklar OFF = diam total,
install + reboot aman. Layanan hanya jalan manual dari LuCI/CLI;
resume sesudah reboot lewat hotplug LAN sesudah IP LAN siap.
DNS utama router tidak pernah disentuh. Master OFF melepas filter
dan internet langsung normal.

## Pakai

1. Pasang `control-manager` + `luci-app-control-manager` (saklar OFF).
2. Reboot, pastikan LuCI normal.
3. LuCI → Services → Control Manager → nyalakan saklar utama.
4. CLI: `controlmanager status|start|stop|apply|update|log`.

Boot-safety berlapis: watchdog kesehatan fail-open (grup mati =
redirect dilepas, internet tidak hang, pulih otomatis), deteksi
bentrok/loop DNS lokal lain batal aman dengan alasan di dashboard,
apply atomik (validasi conf baru dulu, gagal rollback conf lama).
Anti-bypass DoH dikenal/DoT/ECH canary, SNI filter opsional
(maks 1000 aturan kategori), statistik per perangkat,
ekspor/impor (`controlmanager export|import`) + backup otomatis,
update terjadwal dengan verifikasi jumlah aturan anti-anjlok.

Batas jujur: aplikasi VPN/DoH pribadi di perangkat dapat melewati
filter DNS; mode REFUSED tidak didukung mesin dnsmasq grup.
