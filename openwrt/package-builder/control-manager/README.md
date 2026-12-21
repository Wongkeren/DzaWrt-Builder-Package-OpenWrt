# Control Manager 1.1 — dibuat oleh DzaWrt

Penyaring DNS ringan untuk OpenWrt: Dashboard, Query Log, Filters,
blokir per perangkat, dan pengaturan DNS dalam satu Web UI LuCI
(Services → Control Manager), bahasa Indonesia, ramah HP.

## Fitur

- Dashboard: total query, diblokir, persen diblokir, rata-rata
  proses (perkiraan log), top domain, top perangkat, grafik per jam.
  Parser streaming + cache (ring buffer 4000 entri, pending/top unik
  dibatasi, kunci parse, nice/timeout) tahan log jutaan query.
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
  per perangkat. **Parental (Web Porn) global bawaan ON dan berdiri
  sendiri dari saklar Filtering**: parental ON = domain daftar
  webporn + subdomainnya diblokir (0.0.0.0/::), termasuk untuk
  perangkat mode filter-sendiri, kecuali `cat_webporn` perangkat
  itu dimatikan eksplisit. Perangkat mode tanpa filter tetap bebas.
- DNS: upstream DoH/plain (preset Cloudflare/Google/Quad9 di Web UI
  mengisi upstream+bootstrap+fallback sekaligus; bawaan Cloudflare
  DoH, bootstrap 1.1.1.1/1.0.0.1, fallback 8.8.8.8/8.8.4.4),
  cache, parallel requests, mode blokir 0.0.0.0/NXDOMAIN,
  safe search, parental control, query log on/off.

## Model ringan, Forwards 1 port & keamanan boot

Tanpa daemon DNS baru: dnsmasq grup per profil unik (port 55401+),
nft redirect DNS klien LAN ke profil perangkatnya, upstream DoH
instance sendiri (55353+) atau plain. **Tidak ada init script,
rc.d, uci-defaults, atau procd trigger.** Saklar OFF = diam total,
install + reboot aman. Layanan hanya jalan manual dari LuCI/CLI;
resume sesudah reboot lewat hotplug LAN sesudah IP LAN siap.

**Forwards DNS utama fokus 1 port:** klien yang query DNS ke IP
router dulu lolos filter (nft mengecualikan tujuan IP router, DNS
utama menjawab bebas — penyebab Web Porn tidak terblokir di
hardware). Sekarang, **hanya sesudah master ON, apply grup
berhasil, dan LAN siap**, DHCP/DNS Forwards dnsmasq utama menjadi
hanya `127.0.0.1#55401` + `noresolv`, sehingga query ke IP router
masuk grup global dan ikut terfilter. Aturannya:

- Forwards + noresolv lama dicadangkan **persis, sekali** di
  `/etc/controlmanager/main-dns.bak`; backup yang sudah ada tidak
  pernah ditimpa (resume reboot mempertahankan aslinya).
- **Dipulihkan persis** saat master OFF, `stop`, fail-open,
  watchdog grup mati, dan batal aman karena loop/bentrok.
- Sudah tepat = idempoten: tanpa commit UCI, tanpa restart dnsmasq.
- Install, boot, dan hotplug sebelum LAN siap **tidak menyentuh**
  Forwards; LAN belum siap saat apply = dipasang watcher sesudah
  LAN siap.
- Upstream/fallback grup tidak boleh menunjuk DNS utama/grup
  sendiri (`127.0.0.1` port 53/55401, IP LAN port 53, bootstrap
  lokal): terdeteksi = batal aman + Forwards dipulihkan. Upstream
  DoH/plain luar dan rantai lokal lain (mis. `127.0.0.1#1053`)
  tetap boleh; pastikan rantai itu tidak balik ke DNS utama.

Master OFF melepas filter, memulihkan Forwards, dan internet
langsung normal.

## Pakai

1. Pasang `control-manager` + `luci-app-control-manager` (saklar OFF).
2. Reboot, pastikan LuCI normal.
3. LuCI → Services → Control Manager → nyalakan saklar utama.
4. CLI: `controlmanager status|start|stop|apply|update|log`.
   `status` juga melaporkan `main_dns_focus`/`main_dns_backup`.

Boot-safety berlapis: watchdog kesehatan fail-open (grup mati =
redirect dilepas + Forwards dipulihkan, internet tidak hang,
pulih otomatis), deteksi bentrok/loop DNS lokal lain batal aman
dengan alasan di dashboard, apply atomik (validasi conf baru dulu,
gagal rollback conf lama), grup harus sehat sebelum Forwards
diarahkan ke 55401. Anti-bypass DoH dikenal/DoT/ECH canary,
SNI filter opsional (Web Porn prioritas pertama, maks 1000 aturan
kategori), statistik per perangkat, ekspor/impor
(`controlmanager export|import`) + backup otomatis, update
terjadwal dengan verifikasi jumlah aturan anti-anjlok.

Batas jujur: aplikasi VPN/DoH pribadi di perangkat dapat melewati
filter DNS; DNS IPv6 ke resolver luar tidak dialihkan nft IPv4
(query ke IP router tetap terfilter lewat Forwards); mode REFUSED
tidak didukung mesin dnsmasq grup; kategori hanya sekuat daftar
domainnya.
