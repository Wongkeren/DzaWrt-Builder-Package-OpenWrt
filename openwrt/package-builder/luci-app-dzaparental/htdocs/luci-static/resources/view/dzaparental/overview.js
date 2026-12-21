'use strict';
'require view';
'require rpc';
'require ui';

/* dzaparental 4.1 — halaman LuCI asli (login LuCI, tanpa PIN/GUI terpisah).
   Dashboard gaya AdGuard + kontrol kategori/sub per perangkat, whitelist
   (menang DNS+SNI), blocklist, jam malam, DNS/DoH, log query persisten,
   indikator kesehatan SNI + DNS yang dipakai. Tema LuCI apa pun, termasuk
   Material: warna netral mengikuti tema, aksen saja yang berwarna. */

const AUTHOR = { name: 'DzaWrt', url: 'https://t.me/IstanaSusu' };
function creditEl(cls, txt) {
	const a = el('a', cls);
	a.href = AUTHOR.url; a.target = '_blank'; a.rel = 'noopener noreferrer';
	a.textContent = txt + AUTHOR.name + ' ↗';
	return a;
}
const callStatus = rpc.declare({ object: 'dzaparental', method: 'status' });
const callApplyStatus = rpc.declare({ object: 'dzaparental', method: 'apply_status' });
const callLog = rpc.declare({ object: 'dzaparental', method: 'log' });
const callClearLog = rpc.declare({ object: 'dzaparental', method: 'clear_log' });
const callSetMain = rpc.declare({ object: 'dzaparental', method: 'set_main',
	params: [ 'enabled', 'ads', 'porn', 'sni', 'quic', 'qlog', 'metaai_exempt', 'log_retention_days', 'game_enabled', 'game_apps' ] });
const callSetDefault = rpc.declare({ object: 'dzaparental', method: 'set_default', params: [ 'cats' ] });
const callSetDevice = rpc.declare({ object: 'dzaparental', method: 'set_device',
	params: [ 'mac', 'mode', 'cats', 'name', 'sched', 'porn', 'ads', 'game' ] });
const callDeleteDevice = rpc.declare({ object: 'dzaparental', method: 'delete_device', params: [ 'mac' ] });
const callSetList = rpc.declare({ object: 'dzaparental', method: 'set_list', params: [ 'kind', 'domains' ] });
const callSetDns = rpc.declare({ object: 'dzaparental', method: 'set_dns',
	params: [ 'mode', 'plain', 'doh', 'boot', 'presets',
		'manual_plain', 'manual_doh', 'manual_boot' ] });
const callUpdate = rpc.declare({ object: 'dzaparental', method: 'update_lists' });
const callReset = rpc.declare({ object: 'dzaparental', method: 'reset_config' });
const callBackup = rpc.declare({ object: 'dzaparental', method: 'backup_config' });
const callRestore = rpc.declare({ object: 'dzaparental', method: 'restore_config' });

const PARENTS = [
	[ 'games', 'Games' ], [ 'sosmed', 'Sosial Media' ], [ 'streaming', 'Streaming' ],
	[ 'tiktok', 'TikTok' ], [ 'youtube', 'YouTube' ], [ 'whatsapp', 'WhatsApp' ],
	[ 'ewallet', 'E-Wallet & Belanja' ]
];
const SUBS = {
	mlbb: [ 'Mobile Legends', 'games' ], freefire: [ 'Free Fire / Garena', 'games' ],
	pubg: [ 'PUBG Mobile / Tencent', 'games' ], codm: [ 'Call of Duty', 'games' ],
	roblox: [ 'Roblox', 'games' ], hoyoverse: [ 'Genshin / HoYoverse', 'games' ],
	supercell: [ 'Clash of Clans / Supercell', 'games' ], steam: [ 'Steam', 'games' ],
	epic: [ 'Epic / Fortnite', 'games' ], pcgame: [ 'Riot, Blizzard, EA, Ubisoft', 'games' ],
	konsol: [ 'PlayStation, Xbox, Nintendo', 'games' ],
	facebook: [ 'Facebook & Messenger', 'sosmed' ], instagram: [ 'Instagram & Threads', 'sosmed' ],
	telegram: [ 'Telegram', 'sosmed' ], line: [ 'LINE', 'sosmed' ],
	twitter: [ 'X / Twitter', 'sosmed' ], discord: [ 'Discord', 'sosmed' ],
	snapchat: [ 'Snapchat', 'sosmed' ], pinterest: [ 'Pinterest', 'sosmed' ],
	reddit: [ 'Reddit', 'sosmed' ],
	netflix: [ 'Netflix', 'streaming' ], disney: [ 'Disney+ Hotstar', 'streaming' ],
	prime: [ 'Prime Video', 'streaming' ], hbo: [ 'HBO Max', 'streaming' ],
	vidio: [ 'Vidio', 'streaming' ], wetv: [ 'WeTV & iflix', 'streaming' ],
	vision: [ 'Vision+ & RCTI+', 'streaming' ], asia: [ 'Viu, Bstation, iQIYI', 'streaming' ],
	spotify: [ 'Spotify', 'streaming' ], musik: [ 'Deezer, JOOX, SoundCloud', 'streaming' ],
	twitch: [ 'Twitch & Kick', 'streaming' ], meeting: [ 'Zoom, Meet, Teams', 'streaming' ],
	remote: [ 'TeamViewer & AnyDesk', 'streaming' ]
};
/* Performa Game 5.2: game yang bisa dipilih untuk pengecualian +
   prioritas trafik. Id sama dengan subs/dz_game_apps di mesin.
   Mobile Legends pilihan utama/bawaan. */
const GAME_APPS = [
	[ 'mlbb', 'Mobile Legends', 'Pilihan utama · server TCP 30000-30999 diprioritaskan', '#f59e0b' ],
	[ 'freefire', 'Free Fire / Garena', 'Domain Garena/Free Fire', '#f97316' ],
	[ 'pubg', 'PUBG Mobile', 'Domain PUBG/Tencent', '#eab308' ],
	[ 'hoyoverse', 'Genshin / HoYoverse', 'Domain HoYoverse/miHoYo', '#38bdf8' ],
	[ 'codm', 'Call of Duty Mobile', 'Domain Call of Duty', '#a3e635' ],
	[ 'roblox', 'Roblox', 'Domain Roblox', '#f43f5e' ],
	[ 'supercell', 'Clash of Clans / Supercell', 'Domain Supercell', '#22d3ee' ],
	[ 'steam', 'Steam', 'Domain Steam', '#60a5fa' ],
	[ 'epic', 'Epic / Fortnite', 'Domain Epic/Fortnite', '#a78bfa' ],
	[ 'pcgame', 'Riot, Blizzard, EA, Ubisoft', 'Domain game PC', '#34d399' ],
	[ 'konsol', 'PlayStation, Xbox, Nintendo', 'Domain konsol', '#818cf8' ]
];
function gameAppsSet() { return catSet((S.game_apps || '').split(',').join(' ')); }
/* Mode Game GLOBAL saja (5.2-r2, saran Farid): satu saklar global +
   pilihan game berlaku untuk semua perangkat Filter. Bebas/Blokir
   total tidak berubah; Saklar Utama mati = Game ikut mati. */
function gameEffective(d) {
	return !!(S.parental && S.game_enabled && (S.game_apps || '').trim() &&
		(!d || d.mode === 'filter'));
}
/* Preset DNS pilihan cepat 4.1 — boleh dicentang lebih dari satu dan
   langsung tertulis ke UCI begitu dicentang (tanpa mengetik, tanpa
   tombol simpan). Id + alamat harus sama dengan dz_dns_preset() di
   common.sh; DoH dilayani proxy internal dzaparental. */
const DNS_PRESETS = [
	[ 'adguard-family', 'Keluarga & anak', 'AdGuard Family', 'Blokir dewasa + iklan', '94.140.14.15 94.140.15.16', 'https://family.adguard-dns.com/dns-query', '#16a34a' ],
	[ 'cloudflare-family', 'Keluarga & anak', 'Cloudflare Family', 'Blokir malware + dewasa', '1.1.1.3 1.0.0.3', 'https://family.cloudflare-dns.com/dns-query', '#f97316' ],
	[ 'opendns-family', 'Keluarga & anak', 'OpenDNS FamilyShield', 'Blokir dewasa siap pakai', '208.67.222.123 208.67.220.123', 'https://doh.familyshield.opendns.com/dns-query', '#0284c7' ],
	[ 'cleanbrowsing-family', 'Keluarga & anak', 'CleanBrowsing Family', 'Dewasa + proxy/VPN + SafeSearch', '185.228.168.168 185.228.169.168', 'https://doh.cleanbrowsing.org/doh/family-filter/', '#db2777' ],
	[ 'controld-family', 'Keluarga & anak', 'Control D Family', 'Malware + iklan + dewasa', '76.76.2.4 76.76.10.4', 'https://freedns.controld.com/family', '#7c3aed' ],
	[ 'dns4eu-child', 'Keluarga & anak', 'DNS4EU Anak', 'Perlindungan anak Eropa', '86.54.11.12 86.54.11.212', 'https://child.joindns4.eu/dns-query', '#0891b2' ],
	[ 'dns4eu-child-noads', 'Keluarga & anak', 'DNS4EU Anak + Anti Iklan', 'Anak + iklan diblokir', '86.54.11.11 86.54.11.211', 'https://child-noads.joindns4.eu/dns-query', '#0d9488' ],
	[ 'yandex-family', 'Keluarga & anak', 'Yandex Family', 'Blokir dewasa (DNS biasa)', '77.88.8.7 77.88.8.3', '', '#dc2626' ],
	[ 'adguard', 'Anti iklan', 'AdGuard DNS', 'Blokir iklan + pelacak', '94.140.14.14 94.140.15.15', 'https://dns.adguard-dns.com/dns-query', '#22c55e' ],
	[ 'controld-ads', 'Anti iklan', 'Control D Anti Iklan', 'Malware + iklan + pelacak', '76.76.2.2 76.76.10.2', 'https://freedns.controld.com/p2', '#8b5cf6' ],
	[ 'dns4eu-noads', 'Anti iklan', 'DNS4EU Anti Iklan', 'Keamanan + iklan diblokir', '86.54.11.13 86.54.11.213', 'https://noads.joindns4.eu/dns-query', '#06b6d4' ],
	[ 'quad9', 'Keamanan', 'Quad9', 'Blokir malware + phishing', '9.9.9.9 149.112.112.112', 'https://dns.quad9.net/dns-query', '#2563eb' ],
	[ 'cloudflare-malware', 'Keamanan', 'Cloudflare Malware', 'Blokir malware', '1.1.1.2 1.0.0.2', 'https://security.cloudflare-dns.com/dns-query', '#ea580c' ],
	[ 'cleanbrowsing-security', 'Keamanan', 'CleanBrowsing Security', 'Phishing + malware', '185.228.168.9 185.228.169.9', 'https://doh.cleanbrowsing.org/doh/security-filter/', '#e11d48' ],
	[ 'controld-malware', 'Keamanan', 'Control D Malware', 'Blokir situs berbahaya', '76.76.2.1 76.76.10.1', 'https://freedns.controld.com/p1', '#9333ea' ],
	[ 'dns4eu-protective', 'Keamanan', 'DNS4EU Protective', 'Malware + penipuan', '86.54.11.1 86.54.11.201', 'https://protective.joindns4.eu/dns-query', '#0369a1' ],
	[ 'comodo', 'Keamanan', 'Comodo Secure', 'DNS aman (biasa)', '8.26.56.26 8.20.247.20', '', '#b91c1c' ],
	[ 'cloudflare', 'Umum & cepat', 'Cloudflare 1.1.1.1', 'Cepat, tanpa filter', '1.1.1.1 1.0.0.1', 'https://cloudflare-dns.com/dns-query', '#f59e0b' ],
	[ 'google', 'Umum & cepat', 'Google DNS', '8.8.8.8, tanpa filter', '8.8.8.8 8.8.4.4', 'https://dns.google/dns-query', '#3b82f6' ],
	[ 'opendns', 'Umum & cepat', 'OpenDNS', 'Cisco, tanpa filter keluarga', '208.67.222.222 208.67.220.220', 'https://doh.opendns.com/dns-query', '#0ea5e9' ],
	[ 'quad9-open', 'Umum & cepat', 'Quad9 Terbuka', 'Tanpa blokir', '9.9.9.10 149.112.112.10', 'https://dns10.quad9.net/dns-query', '#1d4ed8' ],
	[ 'alibaba', 'Umum & cepat', 'Alibaba AliDNS', 'Cepat dari Asia', '223.5.5.5 223.6.6.6', 'https://dns.alidns.com/dns-query', '#f97316' ],
	[ 'dnspod', 'Umum & cepat', 'DNSPod (Tencent)', 'Cepat dari Asia', '119.29.29.29', 'https://doh.pub/dns-query', '#14b8a6' ],
	[ 'telkom', 'Umum & cepat', 'Telkom / IndiHome', 'DNS ISP lokal (biasa)', '202.134.0.155 202.134.1.10', '', '#e11d48' ],
	[ 'verisign', 'Umum & cepat', 'Verisign', 'Stabil, tanpa filter', '64.6.64.6 64.6.65.6', '', '#475569' ]
];
const ST = { b: [ 'Diblokir', '#e11d48' ], u: [ 'Diblokir', '#e11d48' ],
	n: [ 'Tidak ada', '#f59e0b' ], o: [ 'Diizinkan', '#16a34a' ] };

let S = null, LOG = [], LOGSUM = null, TAB = 'Dashboard', root = null;
/* Respons log r6: {log:[...terbatas 4000 gabungan terbaru], total,
   blocked, rows, shown, clients, domains, blocked_domains} dihitung
   server dari seluruh log persisten. Backend lama mengembalikan
   array saja; keduanya diterima agar upgrade tidak blank. */
function setLog(res) {
	if (Array.isArray(res)) { LOG = res; LOGSUM = null; }
	else if (res && Array.isArray(res.log)) { LOG = res.log; LOGSUM = res; }
	else { LOG = []; LOGSUM = null; }
}
let listDraft = { white: null, black: null };
let listBase = { white: null, black: null };
/* Pilihan per-perangkat yang belum disimpan (mode+kategori). Tanpa ini,
   refresh dari aksi lain mengganti S dengan keadaan backend dan pilihan
   "kategori sendiri" tampak kembali ikut global sendiri. */
let devDraft = {};
/* Auto-save per-perangkat (4.1-r3): toggle langsung tersimpan sendiri
   (debounce 800 ms, serial per perangkat, state terakhir yang dikirim).
   devAuto[mac] = { timer, saving, pending, status, error }. */
let devAuto = {};
/* r6: simpan kembali seketika (UCI tertulis + apply diantre);
   UI menunggu revisi apply selesai via polling ringan. Apply lambat
   di STB tidak lagi menahan XHR sampai timeout dan membatalkan
   tulisan UCI (bukti hardware 15:56). */
function unwrapStatus(res) {
	return (res && res.status && res.status.dev) ? res.status : res;
}
function waitApply(res) {
	if (!res || res.rev == null) return Promise.resolve(unwrapStatus(res));
	const rev = res.rev, t0 = Date.now();
	function poll() {
		return callApplyStatus().then(function(st) {
			if (st && st.applied >= rev) {
				if (st.error) throw new Error(st.error);
				return callStatus();
			}
			if (Date.now() - t0 > 240000)
				throw new Error('Penerapan belum selesai sesudah 4 menit; cek logread -e parental');
			return new Promise(function(r) { setTimeout(r, 1000); }).then(poll);
		}, function() {
			/* Polling gagal sesaat (layanan restart): coba lagi,
			   jangan nyatakan gagal palsu. */
			if (Date.now() - t0 > 240000)
				throw new Error('Backend tidak menjawab saat menunggu penerapan');
			return new Promise(function(r) { setTimeout(r, 1500); }).then(poll);
		});
	}
	return poll();
}
function devState(d) {
	if (!devDraft[d.mac]) devDraft[d.mac] = { mode: d.mode,
		cats: d.cats || 'default', name: d.name || '', sched: d.sched || '',
		porn: d.porn || '', ads: d.ads || '' };
	/* Draft lama yang tidak lengkap tidak boleh menimpa nama deteksi/
	   tersimpan dengan kosong (bug r4: judul kartu jadi MAC mentah). */
	const st = devDraft[d.mac];
	if (st.name == null) st.name = d.name || '';
	if (st.sched == null) st.sched = d.sched || '';
	if (st.porn == null) st.porn = d.porn || '';
	if (st.ads == null) st.ads = d.ads || '';
	return st;
}
function scheduleDevSave(mac, delay) {
	const a = devAuto[mac] || (devAuto[mac] = {});
	a.status = 'Menyimpan…'; a.error = null;
	clearTimeout(a.timer);
	a.timer = setTimeout(function() { saveDev(mac); }, delay == null ? 800 : delay);
}
function saveDev(mac) {
	const a = devAuto[mac] || (devAuto[mac] = {});
	if (a.saving) { a.pending = true; return; }
	const st = devDraft[mac];
	if (!st) return;
	if (st.sched && !/^[0-9]{2}:[0-9]{2}-[0-9]{2}:[0-9]{2}$/.test(st.sched)) {
		a.status = 'Format jam malam harus HH:MM-HH:MM'; a.error = true; render(); return;
	}
	a.saving = true; a.pending = false; a.status = 'Menerapkan…';
	const snap = JSON.stringify(st);
	callSetDevice(mac, st.mode, st.cats || 'default', (st.name || '').trim(),
		st.sched || '', st.porn || '', st.ads || '', '').then(function(res) {
		if (res && res.error) throw new Error(res.error);
		a.status = 'Menerapkan…'; render();
		return waitApply(res);
	}).then(function(fresh) {
		a.saving = false;
		if (fresh && fresh.dev) S = fresh;
		if (!a.pending && JSON.stringify(devDraft[mac]) === snap) {
			delete devDraft[mac];
			a.status = 'Tersimpan ✓'; a.error = null;
		} else {
			/* Ada perubahan lebih baru selama menyimpan: kirim yang terakhir. */
			a.pending = false;
			scheduleDevSave(mac, 300);
		}
		render();
	}).catch(function(e) {
		/* XHR putus/timeout bukan bukti gagal: server mungkin sudah
		   menulis UCI + mengantre apply. Periksa keadaan backend;
		   bila perangkat sudah sesuai draft dan apply selesai,
		   nyatakan Tersimpan, bukan gagal palsu. */
		const msg = (e && e.message ? e.message : String(e));
		if (!/timed out|timeout|abort/i.test(msg)) {
			a.saving = false;
			a.status = 'Gagal menyimpan: ' + msg;
			a.error = true;
			render();
			return;
		}
		a.status = 'Menerapkan…';
		render();
		const t0 = Date.now();
		(function recover() {
			Promise.all([ callStatus(), callApplyStatus() ]).then(function(r) {
				const fresh = r[0], st2 = r[1];
				const dev = fresh && fresh.dev &&
					fresh.dev.filter(function(d) { return d.mac === mac; })[0];
				const want = (st.cats || 'default');
				const got = dev ? (dev.cats || 'default') : null;
				const catsOk = dev && dev.mode === st.mode &&
					(got === want || (want !== 'default' && want !== 'none' &&
						catSet(got) && Object.keys(catSet(want)).every(function(k) {
							return catSet(got)[k]; })));
				if (catsOk && st2 && !st2.busy && !st2.error) {
					a.saving = false;
					if (fresh.dev) S = fresh;
					if (!a.pending && JSON.stringify(devDraft[mac]) === snap) {
						delete devDraft[mac];
						a.status = 'Tersimpan ✓'; a.error = null;
					} else { a.pending = false; scheduleDevSave(mac, 300); }
					render();
					return;
				}
				if (Date.now() - t0 > 120000) {
					a.saving = false;
					a.status = 'Gagal menyimpan: ' + msg;
					a.error = true;
					render();
					return;
				}
				setTimeout(recover, 2000);
			}, function() {
				if (Date.now() - t0 > 120000) {
					a.saving = false;
					a.status = 'Gagal menyimpan: ' + msg;
					a.error = true;
					render();
					return;
				}
				setTimeout(recover, 2000);
			});
		})();
	});
}
let logFilter = 'all', logSearch = '';

function toast(msg, err) {
	ui.addNotification(null, E('p', {}, msg), err ? 'error' : 'info');
}
function refresh(promise) {
	return promise.then(function(res) {
		if (res && res.rev != null) return waitApply(res);
		return res;
	}).then(function(res) {
		res = unwrapStatus(res);
		if (res && res.error) {
			toast(res.error, true);
			/* Samakan lagi dengan backend, jangan tampilkan keadaan
			   optimistis yang ternyata tidak tertulis. */
			return loadAll().then(function() { return res; });
		}
		if (res && res.dev) S = res;
		render();
		return res;
	}).catch(function(e) {
		/* Gagal/timeout tidak boleh meninggalkan UI blank atau
		   keadaan optimistis palsu (bug 5.2-r1): tampilkan error
		   jujur lalu muat keadaan sebenarnya dari backend. */
		toast('Gagal: ' + (e && e.message ? e.message : e), true);
		return loadAll().then(function() { return null; },
			function() { render(); return null; });
	});
}
/* Saklar Kontrol/master: ambil keadaan terbaru dulu, baru kirim, supaya
   halaman yang sudah lama terbuka tidak menimpa perubahan dari terminal/
   tab lain (mis. default_cats yang baru diset lewat UCI). */
/* Simpan saklar utama/Game diserialkan: klik beruntun tidak boleh
   saling menimpa (simpan lama yang selesai belakangan menulis balik
   nilai lama, mis. game_enabled kembali 0). Status loading tampil
   di tab Game sampai apply selesai; error ditampilkan, bukan blank. */
let mainSave = { busy: false, status: '', error: false };
let mainChain = Promise.resolve();
function saveMain(patch) {
	/* Status loading tampil seketika saat klik, bukan menunggu
	   antrean async (probe UI r2 menangkap jeda ini). */
	mainSave = { busy: true, status: 'Menyimpan & menerapkan…', error: false };
	render();
	const run = function() {
		mainSave = { busy: true, status: 'Menyimpan & menerapkan…', error: false };
		render();
		return saveMainNow(patch).then(function(res) {
			if (res && res.error) throw new Error(res.error);
			if (res && res.rev != null) return waitApply(res).then(function(fresh) {
				mainSave = { busy: false, status: 'Tersimpan ✓', error: false };
				return fresh;
			});
			mainSave = { busy: false, status: 'Tersimpan ✓', error: false };
			return res;
		}, function(e) {
			mainSave = { busy: false,
				status: 'Gagal menyimpan: ' + (e && e.message ? e.message : e),
				error: true };
			render();
			throw e;
		});
	};
	const p = mainChain.then(run, run);
	mainChain = p.then(function() {}, function() {});
	return p;
}
function saveMainNow(patch) {
	return callStatus().then(function(fresh) {
		if (fresh && fresh.dev) S = fresh;
		const v = { enabled: !!S.parental, ads: !!S.ads, porn: !!S.porn,
			sni: !!S.sni_enabled, quic: S.quic !== 0, qlog: !!S.qlog,
			metaai_exempt: S.metaai_exempt !== 0,
			game_enabled: !!S.game_enabled,
			game_apps: (S.game_apps || '').trim() ? S.game_apps : '__none__' };
		Object.keys(patch).forEach(function(k) { v[k] = patch[k]; });
		return callSetMain(v.enabled, v.ads, v.porn, v.sni, v.quic, v.qlog, v.metaai_exempt,
			patch.retention != null ? patch.retention : S.log_retention_days,
			v.game_enabled, v.game_apps);
	});
}
let logBusy = false, logAt = 0;
function loadAll(force) {
	/* Status dulu, render langsung: badge/kartu Anti Iklan & Web Porn
	   dari config, tidak menunggu log query (apalagi query terblokir).
	   Log menyusul asinkron lalu render ulang statistiknya.
	   r7 anti-hang: parse log di router itu berat; jangan minta log
	   beruntun (refresh/error berulang) — satu permintaan berjalan
	   saja dan jeda minimal 30 detik, kecuali tombol Muat ulang. */
	return callStatus().then(function(st) {
		S = st;
		listDraft = { white: null, black: null };
		listBase = { white: null, black: null };
		render();
		const now = Date.now();
		if (logBusy || (!force && now - logAt < 30000)) return null;
		logBusy = true; logAt = now;
		return callLog().then(function(res) { logBusy = false; setLog(res); render(); },
			function() { logBusy = false; /* log gagal: status tetap tampil */ });
	});
}
function effLabel(eff) {
	const label = { ads: 'Anti Iklan', dewasa: 'Web Porn', kustom: 'Blokir manual',
		saklarmati: 'Saklar Utama mati', bebas: 'Bebas — tanpa filter',
		blokirtotal: 'Blokir total',
		games: 'Games', sosmed: 'Sosial Media', streaming: 'Streaming',
		tiktok: 'TikTok', youtube: 'YouTube', whatsapp: 'WhatsApp',
		ewallet: 'E-Wallet & Belanja' };
	PARENTS.forEach(function(p) { label[p[0]] = p[1]; });
	Object.keys(SUBS).forEach(function(k) { label[k] = SUBS[k][0]; });
	return (eff || '').split(/[\s,]+/).filter(Boolean)
		.map(function(c) { return label[c] || c; }).join(', ');
}
/* Kategori efektif dihitung dari config saat render pertama, tidak
   menunggu devmap/query terblokir: label grup langsung benar. */
function effectiveCats(d) {
	/* Label harus cerminan config efektif SEKARANG, sejak render
	   pertama: master mati dinyatakan jujur (bukan "tanpa kategori"
	   menyesatkan), dan cats=none hanya mematikan kategori aplikasi
	   — Anti Iklan/Web Porn global tetap jalan di mesin, jadi label
	   tidak boleh menyembunyikannya sampai toggle lain disentuh
	   (keluhan Farid 16:17: label "(tanpa kategori)" padahal
	   ads/dewasa nyala, baru tampil sesudah aktifkan lain). */
	if (!S.parental) return 'saklarmati';
	if (d.mode === 'bebas') return 'bebas';
	if (d.mode === 'blokir') return 'blokirtotal';
	const out = [];
	const adsOn = d.ads === '1' || (d.ads !== '0' && S.ads);
	const pornOn = d.porn === '1' || (d.porn !== '0' && S.porn);
	if (adsOn) out.push('ads');
	if (pornOn) out.push('dewasa');
	const cats = d.cats === 'default' ? (S.def || '') :
		d.cats === 'none' ? '' : (d.cats || '');
	cats.split(/[\s,]+/).filter(Boolean).forEach(function(c) {
		if (out.indexOf(c) < 0) out.push(c);
	});
	if ((S.black || []).length) out.push('kustom');
	return out.join(' ');
}
function catSet(str) {
	const s = {};
	(str || '').split(/[\s,]+/).forEach(function(c) { if (c) s[c] = 1; });
	return s;
}
function setCat(set, key, on) {
	const isParent = PARENTS.some(function(p) { return p[0] === key; });
	if (isParent) {
		if (on) {
			set[key] = 1;
			Object.keys(SUBS).forEach(function(k) { if (SUBS[k][1] === key) delete set[k]; });
		} else {
			/* Induk mati = semua sub ikut mati (perbaikan v3.56). */
			delete set[key];
			Object.keys(SUBS).forEach(function(k) { if (SUBS[k][1] === key) delete set[k]; });
		}
	} else if (on) set[key] = 1;
	else delete set[key];
	return Object.keys(set).join(' ');
}
function el(tag, cls, text, click) {
	const n = E(tag, cls ? { 'class': cls } : {});
	if (text != null) n.textContent = text;
	if (click) n.addEventListener('click', click);
	return n;
}
function card() {
	const c = el('div', 'dz-card');
	for (let i = 0; i < arguments.length; i++) if (arguments[i]) c.appendChild(arguments[i]);
	return c;
}
function toggle(label, on, color, click) {
	const b = el('button', 'dz-toggle' + (on ? ' on' : ''));
	b.style.setProperty('--c', color || '#2563eb');
	b.appendChild(el('span', 'dz-tlabel', label));
	b.appendChild(el('span', 'dz-pill', on ? 'AKTIF' : 'MATI'));
	b.addEventListener('click', function() { click(!on); });
	return b;
}
function catsEditor(catsStr, onchange) {
	const set = catSet(catsStr), wrap = el('div', 'dz-cats');
	PARENTS.forEach(function(p) {
		const subs = Object.keys(SUBS).filter(function(k) { return SUBS[k][1] === p[0]; });
		wrap.appendChild(toggle(p[1], !!set[p[0]], '#7c3aed', function(on) {
			onchange(setCat(catSet(catsStr), p[0], on), p[0], on);
		}));
		if (subs.length) {
			const det = E('details', { 'class': 'dz-subs' });
			const active = subs.filter(function(k) { return set[k]; }).length;
			det.appendChild(el('summary', null,
				'Sub ' + p[1] + (set[p[0]] ? ' (semua ikut induk)' :
					active ? ' (' + active + ' aktif)' : '')));
			subs.forEach(function(k) {
				const t = toggle(SUBS[k][0], !!(set[p[0]] || set[k]), '#0891b2', function(on) {
					if (set[p[0]]) return;
					onchange(setCat(catSet(catsStr), k, on), k, on);
				});
				if (set[p[0]]) t.disabled = true;
				det.appendChild(t);
			});
			wrap.appendChild(det);
		}
	});
	return wrap;
}
function who(client) {
	const d = (S.dev || []).filter(function(x) { return x.ip === client; })[0];
	return d && d.name ? d.name : client;
}
function stats() {
	let total = 0, blocked = 0;
	const clients = {}, domains = {}, blockedDomains = {};
	LOG.forEach(function(r) {
		const n = r[5] || 1;
		total += n;
		clients[r[3]] = (clients[r[3]] || 0) + n;
		domains[r[2]] = (domains[r[2]] || 0) + n;
		if (r[4] === 'b' || r[4] === 'u') {
			blocked += n;
			blockedDomains[r[2]] = (blockedDomains[r[2]] || 0) + n;
		}
	});
	function top(obj, fmt) {
		return Object.keys(obj).sort(function(a, b) { return obj[b] - obj[a]; })
			.slice(0, 10).map(function(k) { return [ fmt ? fmt(k) : k, obj[k] ]; });
	}
	if (LOGSUM) return { total: LOGSUM.total || 0, blocked: LOGSUM.blocked || 0,
		clients: (LOGSUM.clients || []).map(function(r) { return [ who(r[0]), r[1] ]; }),
		domains: LOGSUM.domains || [], blockedDomains: LOGSUM.blocked_domains || [] };
	return { total: total, blocked: blocked,
		clients: top(clients, who), domains: top(domains), blockedDomains: top(blockedDomains) };
}
function topList(title, rows, color) {
	const h = el('h3', 'dz-top-title', title);
	h.style.setProperty('--c', color);
	const c = card(h);
	c.classList.add('dz-top-card');
	c.style.setProperty('--c', color);
	const box = el('div', 'dz-scroll');
	if (!rows.length) box.appendChild(el('p', 'dz-muted', 'Belum ada data.'));
	rows.forEach(function(r) {
		const row = el('div', 'dz-row');
		const name = el('span', 'dz-ellipsis', r[0]); name.title = r[0];
		const val = el('b', null, String(r[1])); val.style.color = color;
		row.appendChild(name); row.appendChild(val);
		box.appendChild(row);
	});
	c.appendChild(box);
	return c;
}
function healthBadges() {
	const wrap = el('div', 'dz-badges');
	function badge(ok, warn, text, title) {
		const b = el('span', 'dz-badge ' + (ok ? 'ok' : warn ? 'warn' : 'bad'), text);
		if (title) b.title = title;
		wrap.appendChild(b);
	}
	badge(!!S.parental, false, S.parental ? 'Filter AKTIF' : 'Filter MATI');
	/* r3: saat apply berjalan, stop_service menghapus tabel nft
	   sebentar sebelum engine memasang lagi — itu transien, bukan
	   gagal. Tampilkan kuning "menerapkan", bukan merah TIDAK AKTIF.
	   Merah hanya bila apply selesai tapi tabel tetap tidak ada. */
	if (S.busy && S.parental && !S.nft)
		badge(false, true, 'nft parental: menerapkan…',
			'Tabel nft dipasang ulang selama penerapan; tunggu sampai selesai');
	else
		badge(!!S.nft, false, S.nft ? 'nft parental AKTIF' : 'nft parental TIDAK AKTIF',
			S.nft ? (S.groups + ' grup dnsmasq') :
				(S.apply_error || 'Jalankan /usr/lib/dzaparental/dzaparental restart'));
	if (!S.sni_enabled) badge(false, true, 'SNI dimatikan dari konfigurasi');
	else if (S.sni_state === 'idle')
		badge(false, true, 'SNI: tidak ada aturan aktif', S.sni_reason || '');
	else badge(S.sni_state === 'aktif' || !!S.sni, false,
		(S.sni_state === 'aktif' || S.sni) ? 'SNI AKTIF' + (S.sni_cats ?
			' (' + S.sni_cats.split(' ').map(function(c) {
				return { ads: 'Anti Iklan', dewasa: 'Web Porn' }[c] || c;
			}).join(', ') + ')' : '') : 'SNI TIDAK AKTIF',
		(S.sni_state === 'aktif' || S.sni) ? 'Lapisan SNI iptables-nft berjalan' :
			(S.sni_reason || 'jalankan /usr/lib/dzaparental/dzaparental restart lalu cek logread -e parental'));
	const eff = (S.dns && S.dns.eff) || 'default';
	badge(true, eff !== S.dns.mode,
		'DNS dipakai: ' + ({ default: 'bawaan router', plain: 'DNS biasa', doh: 'DoH', mix: 'DoH + biasa' }[eff] || eff),
		'Mode konfigurasi: ' + S.dns.mode +
			(S.dns.mode === 'doh' ? ' — ' + (S.dns.doh || '') +
				(S.dns.run ? ' (proxy DoH internal berjalan)' : ' (proxy DoH internal belum berjalan)') : ''));
	if (S.parental) badge(S.quic !== 0, S.quic === 0, S.quic !== 0 ? 'QUIC ditahan' : 'QUIC dibiarkan',
		'UDP/443 untuk perangkat terfilter');
	if (S.parental && S.game_enabled) {
		const ga = (S.game_apps || '').trim();
		badge(!!ga, !ga, ga ? 'Mode Game AKTIF (global)' :
			'Mode Game nyala, belum ada game terpilih',
			'Pengecualian + prioritas hanya trafik game terpilih untuk semua perangkat Filter; blokir lain tetap penuh');
	}
	if (S.busy) badge(false, true, 'Menerapkan perubahan…');
	else if (S.apply_error) badge(false, false, 'Penerapan gagal: ' + S.apply_error);
	return wrap;
}
function tabDashboard() {
	const st = stats(), wrap = el('div');
	if (!S.parental) {
		const off = card(el('h3', null, 'Parental Control MATI'));
		off.classList.add('dz-off-card');
		off.appendChild(el('p', null,
			'Filter tidak berjalan dan log query tidak dicatat selama ' +
			'saklar utama mati. Angka di bawah adalah data lama, bukan ' +
			'deteksi saat ini. Nyalakan saklar utama di atas untuk ' +
			'menghidupkan filter, dashboard, dan log kembali.'));
		wrap.appendChild(off);
	}
	const grid = el('div', 'dz-grid');
	function big(label, value, sub, color, tab) {
		const num = el('div', 'dz-big', value);
		const c = card(el('div', 'dz-biglabel', label), num, el('div', 'dz-muted', sub));
		c.classList.add('dz-stat');
		c.style.setProperty('--c', color);
		const target = S.parental ? parseInt(value, 10) : NaN;
		if (!isNaN(target) && String(target) === String(value).trim() &&
			!window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
			const t0 = performance.now(), dur = 650;
			num.textContent = '0';
			const step = function(t) {
				const k = Math.min(1, (t - t0) / dur);
				num.textContent = String(Math.round(target * (1 - Math.pow(1 - k, 3))));
				if (k < 1 && num.isConnected) requestAnimationFrame(step);
			};
			requestAnimationFrame(step);
		}
		if (tab) { c.style.cursor = 'pointer'; c.addEventListener('click', function() { TAB = tab; render(); }); }
		grid.appendChild(c);
	}
	big('Total query DNS', String(st.total), 'dari log persisten', '#2563eb', 'Log');
	big('Diblokir', String(st.blocked),
		st.total ? Math.round(st.blocked * 100 / st.total) + '% dari total' : '-', '#e11d48', 'Log');
	big('Anti Iklan', (S.parental && S.ads) ? 'AKTIF' : 'MATI', 'ketuk: Kontrol', '#16a34a', 'Kontrol');
	big('Web Porn', (S.parental && S.porn) ? 'Diblokir' : 'Diizinkan',
		S.adult ? 'daftar tersedia' : 'daftar belum terunduh', '#db2777', 'Kontrol');
	big('Mode Game', (S.parental && S.game_enabled) ? 'AKTIF' : 'MATI',
		'global · semua perangkat Filter · ketuk: Game', '#f59e0b', 'Game');
	big('Whitelist', (S.white || []).length + ' domain', 'menang DNS + SNI', '#0891b2', 'Whitelist');
	big('Blocklist manual', (S.black || []).length + ' domain', 'ketuk: daftar bawaan & online', '#7c3aed', 'Blokir');
	if (!S.parental) grid.classList.add('dz-dim');
	wrap.appendChild(grid);
	const grid2 = el('div', 'dz-grid');
	if (!S.parental) grid2.classList.add('dz-dim');
	grid2.appendChild(topList('Klien teratas', st.clients, '#2563eb'));
	grid2.appendChild(topList('Domain teratas', st.domains, '#0891b2'));
	grid2.appendChild(topList('Domain diblokir teratas', st.blockedDomains, '#e11d48'));
	wrap.appendChild(grid2);
	const c = card(el('h3', null, 'Data dashboard'));
	c.appendChild(el('p', 'dz-muted',
		'Data tersimpan permanen di /etc/parental/log (retensi ' + S.log_retention_days +
		' hari, rotasi otomatis), tidak hilang saat router restart.' +
		(LOGSUM && LOGSUM.rows > LOGSUM.shown
			? ' Tab Log menampilkan ' + LOGSUM.shown + ' gabungan terbaru dari ' +
			  LOGSUM.rows + '; total & diblokir dihitung dari seluruh log.'
			: '')));
	const del = el('button', 'btn cbi-button cbi-button-negative', 'Hapus data dashboard & log query');
	del.addEventListener('click', function() {
		if (!confirm('Hapus seluruh data dashboard dan log query? Tidak bisa dikembalikan.')) return;
		refresh(callClearLog().then(function() { LOG = []; LOGSUM = null; toast('Log dihapus.'); }));
	});
	c.appendChild(del);
	wrap.appendChild(c);
	return wrap;
}
function tabKontrol() {
	const wrap = el('div');
	const c = card(el('h3', null, 'Saklar filter'));
	c.appendChild(el('p', 'dz-muted',
		'Saklar utama ada di kolom khusus di atas. Saklar di sini hanya ' +
		'berlaku selama saklar utama menyala.'));
	c.appendChild(toggle('Anti Iklan', !!S.ads, '#16a34a', function(on) {
		S.ads = on ? 1 : 0; render();
		refresh(saveMain({ ads: on }));
	}));
	c.appendChild(toggle('Web Porn (blokir)', !!S.porn, '#db2777', function(on) {
		S.porn = on ? 1 : 0; render();
		refresh(saveMain({ porn: on }));
	}));
	if (!S.adult) c.appendChild(el('p', 'dz-muted',
		'Daftar Web Porn belum terunduh. Buka tab Sistem lalu tekan Perbarui daftar.'));
	c.appendChild(toggle('Lapisan SNI (aplikasi tanpa DNS router)', !!S.sni_enabled, '#7c3aed', function(on) {
		S.sni_enabled = on ? 1 : 0; render();
		refresh(saveMain({ sni: on }));
	}));
	c.appendChild(toggle('Tahan QUIC (UDP/443)', S.quic !== 0, '#ea580c', function(on) {
		S.quic = on ? 1 : 0; render();
		refresh(saveMain({ quic: on }));
	}));
	c.appendChild(el('p', 'dz-muted',
		'Penting, biarkan menyala: QUIC mengenkripsi nama situs sehingga ' +
		'filter SNI tidak bisa membacanya. Ditahan hanya untuk perangkat ' +
		'yang difilter; aplikasi otomatis jatuh ke HTTPS biasa yang ' +
		'bisa difilter. Perangkat Bebas tidak ditahan.'));
	if (S.sni_enabled && S.sni_state === 'idle')
		c.appendChild(el('p', 'dz-muted',
			'SNI tidak ada aturan aktif: ' + (S.sni_reason ||
			'semua kategori termasuk Anti Iklan/Web Porn mati') + '.'));
	else if (S.sni_enabled && S.sni_state !== 'aktif' && !S.sni)
		c.appendChild(el('p', 'dz-warn', 'SNI saat ini tidak aktif: ' +
			(S.sni_reason || 'layanan belum menerapkan aturan; jalankan /usr/lib/dzaparental/dzaparental restart lalu cek logread -e parental')));
	c.appendChild(toggle('Log query DNS', !!S.qlog, '#0891b2', function(on) {
		S.qlog = on ? 1 : 0; render();
		refresh(saveMain({ qlog: on }));
	}));
	c.appendChild(toggle('Pengecualian Muse/Meta AI', S.metaai_exempt !== 0, '#0ea5e9', function(on) {
		S.metaai_exempt = on ? 1 : 0; render();
		refresh(saveMain({ metaai_exempt: on }));
	}));
	c.appendChild(el('p', 'dz-muted',
		'Muse/Meta AI (muse.ai, meta.ai, metaaivm.com) selalu ' +
		'diizinkan walau Sosmed diblokir, tanpa perlu whitelist manual. ' +
		'Facebook dan Instagram tetap terblokir. Matikan saklar ini ' +
		'bila Muse/Meta AI harus ikut tunduk kategori.'));
	wrap.appendChild(c);
	const g = card(el('h3', null, 'Kategori global (perangkat tanpa pengaturan sendiri)'));
	g.appendChild(el('p', 'dz-muted',
		'Whitelist selalu menang atas semua blokir (DNS + SNI). Mematikan kategori induk ikut mematikan semua sub-nya.'));
	g.appendChild(catsEditor(S.def || '', function(cats, key, on) {
		/* Optimistis dulu: label grup efektif + toggle langsung
		   mencerminkan pilihan, tidak menunggu apply selesai.
		   Hitung backend tetap dari keadaan terbaru, bukan S.def
		   lama: toggle satu kategori tidak boleh mengosongkan
		   kategori global lain yang baru diset lewat UCI/tab lain. */
		S.def = setCat(catSet(S.def || ''), key, on);
		render();
		refresh(callStatus().then(function(fresh) {
			if (fresh && fresh.dev) S = fresh;
			const next = setCat(catSet(S.def || ''), key, on);
			S.def = next;
			return callSetDefault(next);
		}));
	}));
	wrap.appendChild(g);
	return wrap;
}
function tabPerangkat() {
	const wrap = el('div');
	wrap.appendChild(el('p', 'dz-muted',
		'Pengaturan per-perangkat menang atas kategori global. ' +
		'Bebas = tanpa filter sama sekali (global, Anti Iklan, Web Porn, ' +
		'blocklist, dan jam malam tidak berlaku). Filter = pilih ikut global ' +
		'atau kategori sendiri; kategori yang dimatikan di sini tetap mati ' +
		'walaupun globalnya aktif. Blokir total = internet diputus.'));
	if (!S.parental)
		wrap.appendChild(card(el('p', 'dz-warn',
			'Saklar Utama sedang MATI: pengaturan per-perangkat di bawah ' +
			'tersimpan, tetapi blokir TIDAK berjalan sampai Saklar Utama ' +
			'dinyalakan di kolom atas.')));
	(S.dev || []).forEach(function(d) {
		const draft = devDraft[d.mac];
		if (draft) { d.mode = draft.mode; d.cats = draft.cats;
			if (draft.name) d.name = draft.name;
			if (draft.sched != null) d.sched = draft.sched;
			if (draft.porn != null) d.porn = draft.porn;
			if (draft.ads != null) d.ads = draft.ads;
 }
		const c = card();
		const head = el('div', 'dz-row');
		head.appendChild(el('b', null, d.name || d.mac));
		const modeBadge = el('span', 'dz-badge ' +
			(d.mode === 'bebas' ? 'ok' : d.mode === 'blokir' ? 'bad' : 'warn'),
			d.mode === 'bebas' ? 'BEBAS — tanpa filter' :
			d.mode === 'blokir' ? 'BLOKIR TOTAL' :
			d.cats === 'default' ? 'FILTER — ikut global' :
			d.cats === 'none' ? 'FILTER — kategori aplikasi mati' : 'FILTER — kategori sendiri');
		head.appendChild(modeBadge);
		if (gameEffective(d))
			head.appendChild(el('span', 'dz-badge ok', 'GAME AKTIF'));
		const effTxt = effLabel(effectiveCats(d));
		const meta = el('span', 'dz-muted', (d.ip ? d.ip + ' · ' : '') + d.mac +
			(d.group ? ' · grup ' + d.group : '') + ' (');
		meta.appendChild(el('span', 'dz-eff', effTxt || 'tanpa kategori'));
		meta.appendChild(document.createTextNode(')'));
		head.appendChild(meta);
		c.appendChild(head);
		const nameIn = E('input', { 'class': 'cbi-input-text', value: d.name || '',
			placeholder: 'Nama perangkat', maxlength: 30 });
		/* Teks: auto-save debounce panjang + saat blur/Enter. */
		nameIn.addEventListener('input', function() {
			devState(d).name = nameIn.value; scheduleDevSave(d.mac, 1500); });
		nameIn.addEventListener('blur', function() {
			if (devDraft[d.mac]) scheduleDevSave(d.mac, 100); });
		nameIn.addEventListener('keydown', function(ev) {
			if (ev.key === 'Enter') scheduleDevSave(d.mac, 100); });
		c.appendChild(nameIn);
		/* Mode eksplisit tiga tombol, bukan dropdown tersembunyi. */
		const seg = el('div', 'dz-seg');
		[ [ 'filter', 'Filter', '#2563eb' ], [ 'bebas', 'Bebas / nonaktif', '#16a34a' ],
		  [ 'blokir', 'Blokir total', '#e11d48' ] ].forEach(function(m) {
			const b = el('button', 'dz-tab' + (d.mode === m[0] ? ' on' : ''), m[1]);
			b.style.setProperty('--c', m[2]);
			b.addEventListener('click', function() {
				d.mode = m[0];
				devState(d).mode = d.mode;
				scheduleDevSave(d.mac);
				render();
			});
			seg.appendChild(b);
		});
		c.appendChild(seg);
		let pornSel = null, adsSel = null, schedIn = null;
		if (d.mode === 'bebas') {
			c.appendChild(el('p', 'dz-warn',
				'Perangkat ini bebas: kategori global, Anti Iklan, Web Porn, ' +
				'blocklist, dan jam malam TIDAK berlaku untuknya.'));
		} else if (d.mode === 'blokir') {
			c.appendChild(el('p', 'dz-warn',
				'Internet perangkat ini diputus total selama filter utama aktif.'));
		} else {
			let cats = d.cats || 'default';
			const follow = toggle('Ikut kategori global', cats === 'default', '#2563eb', function(on) {
				/* Mati = kategori sendiri, mulai dari salinan global;
				   bila global kosong, mulai dari semua mati (none),
				   bukan kembali ke global. */
				cats = on ? 'default' : ((S.def || '').trim() ?
					(S.def || '').trim().split(/\s+/).join(',') : 'none');
				d.cats = cats;
				devState(d).cats = d.cats;
				scheduleDevSave(d.mac);
				render();
			});
			c.appendChild(follow);
			if (cats === 'default') {
				c.appendChild(el('p', 'dz-muted',
					'Kategori global saat ini: ' +
					((S.def || '').trim() ? S.def : '(semua mati)') +
					'. Matikan saklar di atas untuk memilih kategori sendiri.'));
			} else {
				c.appendChild(el('p', 'dz-muted',
					'Kategori sendiri: yang mati di sini tetap mati walaupun ' +
					'globalnya aktif. Semua mati = tidak ada kategori aplikasi; ' +
					'Anti Iklan/Web Porn tetap mengikuti global kecuali override di bawah dimatikan.'));
				c.appendChild(catsEditor(cats === 'none' ? '' : cats.split(',').join(' '),
					function(nc) {
						d.cats = nc.trim() ? nc.trim().split(/\s+/).join(',') : 'none';
						/* WAJIB lewat devState + jadwalkan auto-save:
						   mengganti draft utuh menghapus nama/jadwal/
						   override, dan tanpa scheduleDevSave toggle
						   kategori tidak pernah tertulis ke UCI
						   (UI AKTIF + Tersimpan lama, mesin tidak
						   memblokir — bug hardware r4). */
						devState(d).cats = d.cats;
						scheduleDevSave(d.mac);
						render();
					}));
			}
			function overrideSel(label, val, key) {
				const sel = E('select', { 'class': 'cbi-input-select' });
				[ [ '', label + ': ikut global' ], [ '1', label + ': aktif' ],
				  [ '0', label + ': mati (menang atas global)' ] ].forEach(function(m) {
					const o = E('option', { value: m[0] }, m[1]);
					if ((val || '') === m[0]) o.selected = true;
					sel.appendChild(o);
				});
				sel.addEventListener('change', function() {
					devState(d)[key] = sel.value;
					scheduleDevSave(d.mac);
					render();
				});
				c.appendChild(sel);
				return sel;
			}
			pornSel = overrideSel('Web Porn', d.porn, 'porn');
			adsSel = overrideSel('Anti Iklan', d.ads, 'ads');
			schedIn = E('input', { 'class': 'cbi-input-text', value: d.sched || '',
				placeholder: 'Jam malam, mis. 22:00-05:00 (kosong = mati)' });
			schedIn.addEventListener('input', function() {
				devState(d).sched = schedIn.value.trim();
				scheduleDevSave(d.mac, 1500); });
			schedIn.addEventListener('blur', function() {
				if (devDraft[d.mac]) scheduleDevSave(d.mac, 100); });
			schedIn.addEventListener('keydown', function(ev) {
				if (ev.key === 'Enter') scheduleDevSave(d.mac, 100); });
			c.appendChild(schedIn);
		}
		const row = el('div', 'dz-row');
		const auto = devAuto[d.mac];
		if (auto && auto.status)
			row.appendChild(el('span', auto.error ? 'dz-warn' : 'dz-muted',
				auto.status));
		if (auto && auto.error) {
			const retry = el('button', 'btn cbi-button', 'Coba lagi');
			retry.addEventListener('click', function() {
				scheduleDevSave(d.mac, 100); render(); });
			row.appendChild(retry);
		}
		/* Murni auto-save (keputusan Farid): tidak ada tombol simpan
		   di kartu perangkat; indikator + Coba lagi di atas cukup. */
		const del = el('button', 'btn cbi-button cbi-button-negative', 'Hapus pengaturan');
		del.addEventListener('click', function() {
			if (!confirm('Hapus pengaturan perangkat ini? Ia kembali ikut kategori global.')) return;
			if (devAuto[d.mac]) clearTimeout(devAuto[d.mac].timer);
			delete devDraft[d.mac];
			delete devAuto[d.mac];
			refresh(callDeleteDevice(d.mac));
		});
		row.appendChild(del);
		c.appendChild(row);
		wrap.appendChild(c);
	});
	if (!(S.dev || []).length)
		wrap.appendChild(card(el('p', 'dz-muted', 'Belum ada perangkat terlihat. Sambungkan perangkat ke LAN/WiFi lalu muat ulang.')));
	return wrap;
}

/* Tab Game 5.2 — tema arena MOBA biru tua + emas/cyan, kristal/
   tower/jalur digambar sendiri dengan SVG ringan (bukan aset resmi
   game mana pun). Background khusus hanya di tab ini; kartu saklar
   menyala saat aktif. Animasi CSS ringan, hormati reduced-motion. */
function gameArenaSvg() {
	const svg = E('div', { 'class': 'dz-game-art', 'aria-hidden': 'true' });
	svg.innerHTML =
		'<svg viewBox="0 0 640 180" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg">' +
		'<defs><linearGradient id="dzg-sky" x1="0" y1="0" x2="1" y2="1">' +
		'<stop offset="0" stop-color="#0b1026"/><stop offset=".55" stop-color="#132a5e"/>' +
		'<stop offset="1" stop-color="#0e3a4a"/></linearGradient>' +
		'<linearGradient id="dzg-gold" x1="0" y1="0" x2="0" y2="1">' +
		'<stop offset="0" stop-color="#fde68a"/><stop offset="1" stop-color="#d97706"/></linearGradient>' +
		'<linearGradient id="dzg-cyan" x1="0" y1="0" x2="0" y2="1">' +
		'<stop offset="0" stop-color="#a5f3fc"/><stop offset="1" stop-color="#0891b2"/></linearGradient></defs>' +
		'<rect width="640" height="180" fill="url(#dzg-sky)"/>' +
		/* jalur arena diagonal */
		'<path d="M-20 170 L240 40 L660 -30" stroke="#f59e0b" stroke-width="3" fill="none" opacity=".55"/>' +
		'<path d="M-20 190 L300 70 L660 10" stroke="#22d3ee" stroke-width="2" fill="none" opacity=".5"/>' +
		'<path d="M60 190 L340 60 L600 -20" stroke="#818cf8" stroke-width="2" fill="none" opacity=".4"/>' +
		/* sungai tengah */
		'<path d="M0 128 Q160 108 320 124 T640 112 L640 180 L0 180 Z" fill="#0ea5e9" opacity=".16"/>' +
		/* kristal utama kiri (emas) */
		'<g class="dz-crystal"><polygon points="96,38 122,86 96,140 70,86" fill="url(#dzg-gold)" opacity=".95"/>' +
		'<polygon points="96,38 122,86 96,86" fill="#fff7ed" opacity=".55"/>' +
		'<polygon points="58,86 74,112 58,142 42,112" fill="url(#dzg-cyan)" opacity=".8"/>' +
		'<polygon points="134,86 150,112 134,142 118,112" fill="url(#dzg-cyan)" opacity=".8"/></g>' +
		/* tower kanan */
		'<g><rect x="528" y="74" width="34" height="76" rx="5" fill="#1e3a8a" stroke="#38bdf8" stroke-width="2"/>' +
		'<polygon points="520,76 545,42 570,76" fill="url(#dzg-gold)"/>' +
		'<circle cx="545" cy="96" r="8" fill="#22d3ee"><animate attributeName="opacity" values="1;.35;1" dur="2.2s" repeatCount="indefinite"/></circle>' +
		'<rect x="538" y="122" width="14" height="28" rx="6" fill="#0b1026"/></g>' +
		/* tower kecil tengah */
		'<g opacity=".9"><rect x="332" y="92" width="24" height="54" rx="4" fill="#172554" stroke="#f59e0b" stroke-width="2"/>' +
		'<polygon points="326,94 344,66 362,94" fill="url(#dzg-cyan)"/>' +
		'<circle cx="344" cy="110" r="6" fill="#fbbf24"><animate attributeName="opacity" values=".4;1;.4" dur="2.8s" repeatCount="indefinite"/></circle></g>' +
		/* bintang/percik kecepatan */
		'<g fill="#e0f2fe"><circle cx="200" cy="34" r="2"/><circle cx="268" cy="58" r="1.6"/>' +
		'<circle cx="430" cy="30" r="2"/><circle cx="492" cy="62" r="1.5"/><circle cx="160" cy="80" r="1.4"/></g>' +
		'<g stroke="#fde68a" stroke-width="2" opacity=".7"><path d="M196 118 l34 -10"/><path d="M226 134 l40 -12"/><path d="M408 140 l36 -10"/></g>' +
		'</svg>';
	return svg;
}
function tabGame() {
	const wrap = el('div', 'dz-game-wrap');
	const hero = el('div', 'dz-game-hero');
	hero.appendChild(gameArenaSvg());
	const heroText = el('div', 'dz-game-hero-text');
	heroText.appendChild(el('h3', null, '⚔ Performa Game'));
	heroText.appendChild(el('p', null,
		'Ping lebih kecil, trafik game lebih lancar — tanpa mengubah aturan blokir. ' +
		'Satu saklar global untuk semua perangkat Filter: hanya trafik game terpilih ' +
		'yang dikecualikan dan diprioritaskan; kategori per perangkat, Anti Iklan, ' +
		'Web Porn, blokir manual, dan anti-bypass DNS tetap berlaku penuh untuk trafik lain.'));
	hero.appendChild(heroText);
	wrap.appendChild(hero);
	if (!S.parental)
		wrap.appendChild(card(el('p', 'dz-warn',
			'Saklar Utama sedang MATI: Mode Game tersimpan, tetapi tidak berjalan ' +
			'sampai Saklar Utama dinyalakan di kolom atas.')));
	/* Status simpan selalu terlihat (bug 5.2-r1: klik saklar ->
	   blank, refresh belum aktif). Saklar terkunci selama
	   menyimpan/menerapkan; selesai = Tersimpan, gagal = pesan
	   jujur dan tampilan kembali ke keadaan backend. */
	if (mainSave.status) {
		const st = card();
		st.classList.add('dz-game-card');
		const row = el('div', 'dz-modal-status');
		if (mainSave.busy) row.appendChild(el('span', 'dz-spinner'));
		row.appendChild(el('span', mainSave.error ? 'dz-warn' : null, mainSave.status));
		st.appendChild(row);
		wrap.appendChild(st);
	}
	const c = card(el('h3', null, 'Saklar Mode Game (global)'));
	c.classList.add('dz-game-card');
	if (S.game_enabled) c.classList.add('on'); /* r3: classList.add satu token; 'dz-game-card on' melempar DOMTokenList error saat Game AKTIF */
	const gt = toggle('Mode Game', !!S.game_enabled, '#f59e0b', function(on) {
		S.game_enabled = on ? 1 : 0; render();
		refresh(saveMain({ game_enabled: on }));
	});
	gt.disabled = mainSave.busy;
	c.appendChild(gt);
	c.appendChild(el('p', 'dz-muted',
		'Bawaan mati. Sekali nyala berlaku untuk semua perangkat Filter ' +
		'(termasuk perangkat tanpa pengaturan sendiri); Bebas dan Blokir ' +
		'total tidak berubah. Pilih game-nya di bawah.'));
	wrap.appendChild(c);
	const g = card(el('h3', null, 'Game yang diprioritaskan'));
	g.classList.add('dz-game-card');
	g.appendChild(el('p', 'dz-muted',
		'Mobile Legends pilihan utama. Domain game terpilih diteruskan (DNS + SNI + IP) ' +
		'dan ditandai prioritas DSCP untuk semua perangkat Filter. ' +
		'Blokir manual tetap menang atas game.'));
	const set = gameAppsSet();
	GAME_APPS.forEach(function(a) {
		const t = toggle(a[1] + ' — ' + a[2], !!set[a[0]], a[3], function(on) {
			const next = gameAppsSet();
			if (on) next[a[0]] = 1; else delete next[a[0]];
			const apps = GAME_APPS.map(function(x) { return x[0]; })
				.filter(function(id) { return next[id]; }).join(',');
			S.game_apps = apps; render();
			refresh(saveMain({ game_apps: apps || '__none__' }));
		});
		t.disabled = mainSave.busy;
		if (a[0] === 'mlbb') t.classList.add('dz-game-main');
		g.appendChild(t);
	});
	if (!(S.game_apps || '').trim())
		g.appendChild(el('p', 'dz-warn',
			'Belum ada game terpilih: Mode Game tidak mengecualikan trafik apa pun.'));
	wrap.appendChild(g);
	const q = card(el('h3', null, 'Prioritas bandwidth (SQM) — panduan jujur'));
	q.classList.add('dz-game-card');
	q.appendChild(el('p', 'dz-muted',
		S.sqm ? 'SQM terdeteksi terpasang di router ini. Atur di Network > SQM QoS: ' +
			'pilih interface WAN, unduh/unggah 85-90% kecepatan asli, queue discipline cake, ' +
			'queue setup script piece_of_cake. Tanda DSCP game dari dzaparental membantu ' +
			'antrean mengenali trafik game.'
		: 'SQM belum terpasang, jadi prioritas antrean bandwidth belum aktif — ' +
			'dzaparental hanya mengecualikan + menandai DSCP trafik game. Untuk ping ' +
			'paling stabil saat bandwidth penuh, pasang luci-app-sqm lalu atur di ' +
			'Network > SQM QoS: interface WAN, unduh/unggah 85-90% kecepatan asli, ' +
			'cake + piece_of_cake.'));
	q.appendChild(el('p', 'dz-muted',
		'Batas jujur: QUIC (UDP/443) hanya lolos ke IP game yang dikenal saat ' +
		'penerapan; QUIC lain tetap ditahan agar filter tidak bocor. Server game ' +
		'yang dihubungi langsung lewat IP/port khusus (Mobile Legends TCP ' +
		'30000-30999) diprioritaskan selama Mode Game global menyala.'));
	wrap.appendChild(q);
	return wrap;
}

function bundledListsCard() {
	/* Daftar bawaan paket + daftar online: tab Blokir tidak boleh
	   terlihat kosong padahal daftarnya ada (keluhan hardware 4.1-r1).
	   Yang di bawahnya (textarea) hanya daftar manual pengguna. */
	const c = card(el('h3', null, 'Daftar bawaan & online'));
	c.appendChild(el('p', 'dz-muted',
		'Daftar ini sudah terpasang bersama paket (bawaan) dan dilengkapi ' +
		'daftar online terbaru. Kategori dihidupkan/dimatikan di tab Kontrol' +
		(S.upd ? ' · daftar online terakhir diperbarui: ' + S.upd : '') + '.'));
	const lists = S.lists || [];
	if (!lists.length) {
		c.appendChild(el('p', 'dz-warn',
			'Backend belum melaporkan daftar bawaan; muat ulang halaman.'));
	}
	lists.forEach(function(l) {
		const row = el('div', 'dz-row');
		const left = el('span', null);
		left.appendChild(el('b', null, l.label));
		left.appendChild(el('span', 'dz-muted',
			' — bawaan ' + (l.bundled || 0) + ' domain' +
			(l.online ? ' · online ' + l.online + ' domain' : ' · online belum ada')));
		row.appendChild(left);
		row.appendChild(el('span', 'dz-badge ' + (l.on ? 'ok' : 'warn'),
			l.on ? 'AKTIF' : 'MATI'));
		c.appendChild(row);
	});
	return c;
}
function tabList(kind) {
	const isWhite = kind === 'white';
	if (listDraft[kind] == null) {
		listDraft[kind] = (S[kind] || []).join('\n');
		listBase[kind] = (S[kind] || []).slice();
	}
	const c = card(el('h3', null, isWhite ? 'Whitelist (selalu diizinkan)' : 'Blocklist (blokir kustom)'));
	c.appendChild(el('p', 'dz-muted', isWhite
		? 'Dibuka untuk semua perangkat dan mengalahkan semua daftar blokir, di lapisan DNS maupun SNI. ' +
		  'Menulis contoh.com sudah mencakup semua subdomainnya. Satu domain per baris.'
		: 'Diblokir untuk semua perangkat yang filternya aktif (kecuali Bebas). Satu domain per baris. ' +
		  'Jika domain yang sama ada di Whitelist, Whitelist yang menang.'));
	const ta = E('textarea', { 'class': 'cbi-input-textarea', rows: 12,
		placeholder: 'contoh.com' });
	ta.value = listDraft[kind];
	ta.addEventListener('input', function() { listDraft[kind] = ta.value; });
	c.appendChild(ta);
	if (!isWhite) {
		const conflict = listDraft.black.split(/\s+/).filter(function(d) {
			return d && (S.white || []).indexOf(d) >= 0;
		});
		if (conflict.length) c.appendChild(el('p', 'dz-warn',
			conflict.join(', ') + ' ada di Whitelist, jadi blokir tidak akan berlaku.'));
	}
	const save = el('button', 'btn cbi-button cbi-button-action', 'Simpan ' + (isWhite ? 'Whitelist' : 'Blocklist'));
	save.addEventListener('click', function() {
		/* Gabung dengan keadaan backend terbaru: entri yang ditambah
		   lewat terminal/tab lain (mis. whitelist muse.ai) tidak boleh
		   hilang karena halaman ini memegang salinan lama. Yang dihapus
		   pengguna di sini tetap terhapus (selisih terhadap basis). */
		const draft = listDraft[kind].split(/\s+/).filter(Boolean);
		const base = listBase[kind] || [];
		listDraft[kind] = null; listBase[kind] = null;
		refresh(callStatus().then(function(fresh) {
			if (fresh && fresh.dev) S = fresh;
			const cur = (S[kind] || []).slice();
			base.forEach(function(d) {
				if (draft.indexOf(d) < 0) {
					const i = cur.indexOf(d);
					if (i >= 0) cur.splice(i, 1);
				}
			});
			draft.forEach(function(d) {
				if (cur.indexOf(d) < 0) cur.push(d);
			});
			/* Optimistis: label grup efektif langsung memuat/
			   melepas Blokir manual, tanpa menunggu apply. */
			S[kind] = cur.slice();
			render();
			return callSetList(kind, cur.join(','));
		})).then(function(res) {
			if (res && !res.error) toast('Daftar disimpan.');
		});
	});
	c.appendChild(save);
	if (isWhite) return c;
	const wrap = el('div');
	wrap.appendChild(bundledListsCard());
	wrap.appendChild(c);
	return wrap;
}
function dnsState() {
	/* Keadaan DNS dari status backend. Pengaturan lama 4.0 yang belum
	   punya preset/manual ditampilkan sebagai entri manual aktif agar
	   tidak tertimpa diam-diam. */
	const d = S.dns || {};
	const presets = (d.presets || '').split(/[\s,]+/).filter(Boolean);
	let mp = d.manual_plain || '', md = d.manual_doh || '', mb = d.manual_boot || '';
	if (!presets.length && !mp && !md) {
		if (d.mode === 'plain') mp = d.plain || '';
		if (d.mode === 'doh') { md = d.doh || ''; mb = d.boot || ''; }
	}
	return { presets: presets, manual_plain: mp, manual_doh: md, manual_boot: mb };
}
let dnsSaving = false;
/* Konfirmasi pilihan cepat DNS (permintaan Farid): centang berubah ->
   dialog menampilkan penyedia terpilih; hanya sesudah Terapkan DNS
   ditulis+diterapkan. Batal = centang kembali ke keadaan aktif (S
   tidak diubah sebelum konfirmasi, render mengembalikannya). */
function confirmDns(next, label) {
	const chosen = DNS_PRESETS.filter(function(p) {
		return next.presets.indexOf(p[0]) >= 0; });
	const names = chosen.map(function(p) { return p[2]; });
	if (next.manual_plain || next.manual_doh) names.push('Manual');
	const filtered = chosen.some(function(p) { return p[1] !== 'Umum & cepat'; });
	const unfiltered = chosen.some(function(p) { return p[1] === 'Umum & cepat'; });
	const lines = [ el('p', null, names.length ?
		'DNS yang akan dipakai: ' + names.join(' + ') + '.' :
		'Kembali ke DNS bawaan router (semua pilihan cepat dihapus).') ];
	if (filtered && unfiltered)
		lines.push(el('p', 'dz-warn',
			'Peringatan: pilihan ini mencampur DNS berfilter dengan ' +
			'DNS tanpa filter. dnsmasq memakai jawaban tercepat, jadi ' +
			'filternya melemah — pilih yang sejenis bila ingin blokirnya kuat.'));
	lines.push(el('p', 'dz-muted',
		'Tekan Terapkan untuk menulis dan menerapkan sekarang, ' +
		'atau Batal untuk kembali ke pilihan aktif sebelumnya.'));
	/* Status di dalam dialog (permintaan Farid 16:17): sesudah
	   Terapkan dialog TIDAK langsung hilang — spinner + teks
	   Menerapkan DNS… selama tulis+apply revision berjalan,
	   baru tutup sesudah applied; gagal dialog tetap tampil
	   dengan error + Coba lagi/Batal. */
	const statusLine = el('div', 'dz-modal-status');
	statusLine.style.display = 'none';
	const spinner = el('span', 'dz-spinner');
	const statusText = el('span', 'dz-modal-status-text', '');
	statusLine.appendChild(spinner);
	statusLine.appendChild(statusText);
	lines.push(statusLine);
	const apply = el('button', 'btn cbi-button cbi-button-positive', 'Terapkan');
	const cancel = el('button', 'btn cbi-button', 'Batal');
	let applying = false;
	function setApplying(on, text, isError) {
		applying = on;
		apply.disabled = on;
		cancel.disabled = on;
		apply.textContent = on ? 'Menerapkan…' :
			(isError ? 'Coba lagi' : 'Terapkan');
		statusLine.style.display = (on || isError) ? 'flex' : 'none';
		spinner.style.display = on ? '' : 'none';
		statusText.textContent = text || '';
		statusText.className = 'dz-modal-status-text' +
			(isError ? ' dz-warn' : '');
	}
	apply.addEventListener('click', function() {
		if (applying) return;
		setApplying(true, 'Menerapkan DNS…');
		saveDns(next, label).then(function(ok) {
			if (ok) {
				setApplying(false, '');
				if (ui.hideModal) ui.hideModal();
			} else {
				setApplying(false,
					'Gagal menerapkan DNS. Periksa koneksi/backend, ' +
					'lalu Coba lagi atau Batal.', true);
			}
		});
	});
	cancel.addEventListener('click', function() {
		if (applying) return;
		if (ui.hideModal) ui.hideModal();
		render();
	});
	const row = el('div', 'dz-row');
	row.appendChild(apply); row.appendChild(cancel);
	lines.push(row);
	if (ui.showModal) ui.showModal('Konfirmasi DNS pilihan cepat', lines);
	else if (confirm(lines[0].textContent)) saveDns(next, label);
	else render();
}
function saveDns(state, label) {
	/* Tertulis ke UCI + diterapkan (polling revision di refresh);
	   kembalikan Promise<boolean> supaya dialog konfirmasi tahu
	   kapan boleh tutup dan kapan harus tetap tampil. */
	if (dnsSaving) return Promise.resolve(false);
	dnsSaving = true;
	const st = el('span', 'dz-dns-status', 'Menyimpan…');
	const box = document.getElementById('dz-dns-status');
	if (box) { box.innerHTML = ''; box.appendChild(st); }
	return refresh(callSetDns('', '', '', '', state.presets.join(' '),
		state.manual_plain, state.manual_doh, state.manual_boot))
		.then(function(res) {
			dnsSaving = false;
			if (!res || res.error) return false;
			toast(label || 'DNS tersimpan & diterapkan.');
			return true;
		})
		.catch(function() { dnsSaving = false; return false; });
}
function tabDns() {
	const wrap = el('div');
	const state = dnsState();
	const active = {};
	state.presets.forEach(function(id) { active[id] = 1; });
	const dnsEffLabel = { default: 'DNS bawaan router', plain: 'DNS biasa',
		doh: 'DoH terenkripsi', mix: 'campuran DoH + DNS biasa' }[S.dns.eff] || S.dns.eff;

	const head = card(el('h3', null, 'DNS upstream — pilihan cepat'));
	head.appendChild(el('p', 'dz-muted',
		'Centang satu atau lebih penyedia, lalu konfirmasi untuk ' +
		'menyimpan dan menerapkan ' +
		'tanpa mengetik. Semua DNS perangkat difilter dzaparental lebih dulu, ' +
		'lalu diteruskan ke pilihan Anda. Penyedia ber-DoH dipakai terenkripsi ' +
		'lewat proxy DoH internal dzaparental' + (S.dns.bin ? '' : ' (belum siap, IP biasanya dipakai)') +
		'. Sedang dipakai: ' + dnsEffLabel + '.'));
	const statusBox = el('div', 'dz-dns-statusbox');
	statusBox.id = 'dz-dns-status';
	const names = DNS_PRESETS.filter(function(p) { return active[p[0]]; })
		.map(function(p) { return p[2]; });
	if (state.manual_plain || state.manual_doh) names.push('Manual');
	statusBox.appendChild(el('span', 'dz-dns-status ' + (names.length ? 'on' : ''),
		names.length ? 'Aktif: ' + names.join(' + ') :
			'Aktif: DNS bawaan router (belum ada pilihan dicentang)'));
	head.appendChild(statusBox);
	head.appendChild(el('p', 'dz-warn',
		'Catatan: dnsmasq memakai jawaban tercepat dari semua upstream. ' +
		'Mencampur DNS berfilter (keluarga/iklan) dengan yang tanpa filter ' +
		'melemahkan filternya — pilih yang sejenis bila ingin blokirnya kuat.'));
	const clearBtn = el('button', 'btn cbi-button', 'Pakai DNS bawaan router (hapus semua pilihan)');
	clearBtn.addEventListener('click', function() {
		confirmDns({ presets: [], manual_plain: '', manual_doh: '', manual_boot: '' },
			'Kembali ke DNS bawaan router.');
	});
	head.appendChild(clearBtn);
	wrap.appendChild(head);

	let group = null, grid = null;
	DNS_PRESETS.forEach(function(p) {
		if (p[1] !== group) {
			group = p[1];
			const gc = card(el('h3', null, group));
			grid = el('div', 'dz-dns-grid');
			gc.appendChild(grid);
			wrap.appendChild(gc);
		}
		const on = !!active[p[0]];
		const b = el('button', 'dz-dns-card' + (on ? ' on' : ''));
		b.style.setProperty('--c', p[6]);
		b.setAttribute('aria-pressed', on ? 'true' : 'false');
		const top = el('div', 'dz-dns-top');
		top.appendChild(el('span', 'dz-dns-check', on ? '✓' : ''));
		top.appendChild(el('b', null, p[2]));
		top.appendChild(el('span', 'dz-dns-tag', p[5] ? 'DoH' : 'Biasa'));
		b.appendChild(top);
		b.appendChild(el('div', 'dz-muted', p[3]));
		b.appendChild(el('div', 'dz-dns-addr', p[4]));
		b.addEventListener('click', function() {
			const next = dnsState();
			const i = next.presets.indexOf(p[0]);
			if (i >= 0) next.presets.splice(i, 1);
			else next.presets.push(p[0]);
			/* urutan mengikuti daftar preset agar stabil */
			next.presets.sort(function(a, c) {
				return DNS_PRESETS.findIndex(function(x) { return x[0] === a; }) -
					DNS_PRESETS.findIndex(function(x) { return x[0] === c; });
			});
			confirmDns(next, p[2] + (i >= 0 ? ' dimatikan.' : ' diaktifkan.'));
		});
		grid.appendChild(b);
	});

	const man = card(el('h3', null, 'DNS manual (opsional)'));
	man.appendChild(el('p', 'dz-muted',
		'Untuk penyedia di luar daftar, misalnya DNS ISP atau NextDNS dengan ' +
		'ID pribadi. Isi lalu pindah kolom — langsung tersimpan. Kosongkan ' +
		'untuk menghapus. Pengaturan manual dari versi lama tetap dipertahankan di sini.'));
	function mfield(label, key, placeholder) {
		man.appendChild(el('label', 'dz-label', label));
		const inp = E('input', { 'class': 'cbi-input-text', value: state[key],
			placeholder: placeholder });
		inp.addEventListener('change', function() {
			const next = dnsState();
			next[key] = inp.value.trim();
			if (key === 'manual_doh' && next.manual_doh &&
				!/^https:\/\/[A-Za-z0-9._:\/-]+$/.test(next.manual_doh)) {
				toast('URL DoH harus diawali https://', true); render(); return;
			}
			saveDns(next, 'DNS manual tersimpan.');
		});
		man.appendChild(inp);
	}
	mfield('IP DNS manual (pisahkan spasi)', 'manual_plain', 'mis. 45.90.28.0 45.90.30.0');
	mfield('URL DoH manual', 'manual_doh', 'https://dns.nextdns.io/ID-ANDA');
	mfield('IP bootstrap DoH manual (pisahkan koma)', 'manual_boot', 'mis. 45.90.28.0,45.90.30.0');
	if (S.dns.bin)
		man.appendChild(el('p', 'dz-muted', S.dns.run
			? 'Proxy DoH internal berjalan untuk DoH terpilih.'
			: 'Proxy DoH internal siap; berjalan setelah pilihan DoH diterapkan.'));
	wrap.appendChild(man);
	return wrap;
}
function tabLog() {
	const wrap = el('div');
	const c = card(el('h3', null, 'Log query DNS'));
	if (!S.parental)
		c.appendChild(el('p', 'dz-warn',
			'Parental Control mati: log query tidak dicatat. Isi di bawah data lama.'));
	const seg = el('div', 'dz-seg');
	[ [ 'all', 'Semua' ], [ 'b', 'Diblokir' ], [ 'o', 'Diizinkan' ] ].forEach(function(f) {
		const b = el('button', 'btn cbi-button' + (logFilter === f[0] ? ' cbi-button-action' : ''), f[1]);
		b.addEventListener('click', function() { logFilter = f[0]; render(); });
		seg.appendChild(b);
	});
	c.appendChild(seg);
	const search = E('input', { 'class': 'cbi-input-text', value: logSearch,
		placeholder: 'Cari domain / perangkat…' });
	search.addEventListener('input', function() { logSearch = search.value; renderLogRows(); });
	c.appendChild(search);
	const box = el('div', 'dz-scroll dz-logbox');
	box.id = 'dz-logrows';
	c.appendChild(box);
	const row = el('div', 'dz-row');
	const reload = el('button', 'btn cbi-button', 'Muat ulang log');
	reload.addEventListener('click', function() { loadAll(true); });
	row.appendChild(reload);
	const csv = el('button', 'btn cbi-button', 'Ekspor CSV');
	csv.addEventListener('click', function() {
		const lines = [ 'tanggal,jam,domain,perangkat,status,jumlah' ].concat(LOG.map(function(r) {
			return [ r[0], r[1], r[2], who(r[3]), (ST[r[4]] || ST.o)[0], r[5] ].join(',');
		}));
		const a = document.createElement('a');
		a.href = URL.createObjectURL(new Blob([ lines.join('\n') ], { type: 'text/csv' }));
		a.download = 'log-query-dns.csv'; a.click();
	});
	row.appendChild(csv);
	const del = el('button', 'btn cbi-button cbi-button-negative', 'Hapus log');
	del.addEventListener('click', function() {
		if (!confirm('Hapus seluruh log query?')) return;
		refresh(callClearLog().then(function() { LOG = []; LOGSUM = null; }));
	});
	row.appendChild(del);
	c.appendChild(row);
	wrap.appendChild(c);
	setTimeout(renderLogRows, 0);
	return wrap;
}
function renderLogRows() {
	const box = document.getElementById('dz-logrows');
	if (!box) return;
	box.innerHTML = '';
	const q = logSearch.toLowerCase();
	let shown = 0;
	LOG.forEach(function(r) {
		if (shown >= 400) return;
		const blocked = r[4] === 'b' || r[4] === 'u';
		if (logFilter === 'b' && !blocked) return;
		if (logFilter === 'o' && blocked) return;
		if (q && (r[2] + ' ' + who(r[3])).toLowerCase().indexOf(q) < 0) return;
		shown++;
		const st = ST[r[4]] || ST.o;
		const row = el('div', 'dz-logrow');
		const dot = el('span', 'dz-dot'); dot.style.background = st[1];
		row.appendChild(dot);
		const main = el('div', 'dz-logmain');
		main.appendChild(el('div', 'dz-ellipsis', r[2]));
		main.appendChild(el('div', 'dz-muted',
			r[0] + ' ' + r[1] + ' · ' + who(r[3]) + ' · ' + st[0] +
			(r[5] > 1 ? ' · ×' + r[5] : '') +
			((S.white || []).indexOf(r[2]) >= 0 ? ' · whitelist' : '') +
			((S.black || []).indexOf(r[2]) >= 0 ? ' · blocklist' : '')));
		row.appendChild(main);
		const act = el('button', 'btn cbi-button dz-small',
			blocked ? 'Whitelist' : 'Blokir');
		act.addEventListener('click', function() {
			const kind = blocked ? 'white' : 'black';
			refresh(callStatus().then(function(fresh) {
				if (fresh && fresh.dev) S = fresh;
				const cur = (S[kind] || []).slice();
				if (cur.indexOf(r[2]) < 0) cur.push(r[2]);
				return callSetList(kind, cur.join(','));
			})).then(function(res) {
				if (res && !res.error) toast(r[2] + ' masuk ' + kind + '.');
			});
		});
		row.appendChild(act);
		box.appendChild(row);
	});
	if (!shown) box.appendChild(el('p', 'dz-muted', 'Tidak ada log yang cocok.'));
}
function tabSistem() {
	const wrap = el('div');
	const c = card(el('h3', null, 'Sistem'));
	c.appendChild(el('p', null, 'dzaparental versi ' + S.version +
		' — paket resmi OpenWrt (mesin + LuCI). Konfigurasi UCI /etc/config/parental.'));
	c.appendChild(creditEl('dz-by-sys', 'Dibuat oleh '));
	c.appendChild(el('p', 'dz-muted',
		'Halaman ini dilindungi login LuCI; tidak ada PIN atau GUI HTTPS terpisah. ' +
		'Daftar online terakhir diperbarui: ' + (S.upd || 'belum pernah') + '. ' +
		'Daftar diunduh otomatis saat Saklar Utama dinyalakan dan internet terdeteksi, lalu diperbarui bila sudah basi; tombol di bawah hanya untuk memaksa sekarang.'));
	if (S.upd_status)
		c.appendChild(el('p', S.upd_status.indexOf('sukses') === 0 ? 'dz-muted' : 'dz-warn',
			'Status pembaruan terakhir: ' + S.upd_status + '.'));
	if (S.upd_errors)
		c.appendChild(el('p', 'dz-warn', 'Sebab gagal: ' +
			S.upd_errors.split(';').filter(Boolean).join(' · ')));
	const upd = el('button', 'btn cbi-button cbi-button-action', 'Perbarui daftar blokir sekarang');
	upd.addEventListener('click', function() {
		upd.disabled = true;
		toast('Mengunduh daftar blokir… status akhir tampil di sini.');
		callUpdate().then(function() {
			let tries = 0;
			const poll = function() {
				callStatus().then(function(res) {
					S = res; tries++;
					if (S.busy && tries < 60) { render(); setTimeout(poll, 5000); }
					else {
						render();
						toast(S.upd_status && S.upd_status.indexOf('sukses') === 0 ?
							'Daftar blokir diperbarui & diterapkan.' :
							'Pembaruan selesai: ' + (S.upd_status || 'cek status di tab Sistem'),
							!(S.upd_status && S.upd_status.indexOf('sukses') === 0));
					}
				}).catch(function() { if (tries < 60) setTimeout(poll, 5000); });
			};
			setTimeout(poll, 3000);
		}).catch(function(e) { upd.disabled = false; toast('Gagal memulai: ' + e, true); });
	});
	c.appendChild(upd);
	c.appendChild(el('label', 'dz-label', 'Retensi log query (hari, 0 = tanpa batas umur)'));
	const ret = E('input', { 'class': 'cbi-input-text', type: 'number',
		min: 0, max: 3650, value: S.log_retention_days });
	c.appendChild(ret);
	const saveRet = el('button', 'btn cbi-button', 'Simpan retensi');
	saveRet.addEventListener('click', function() {
		refresh(saveMain({ retention: parseInt(ret.value, 10) || 0 }));
	});
	c.appendChild(saveRet);
	const bk = el('button', 'btn cbi-button', 'Buat cadangan pengaturan');
	bk.addEventListener('click', function() {
		callBackup().then(function(res) {
			if (res && res.result) toast('Cadangan tersimpan di ' + res.path +
				' (UCI + whitelist/blocklist + daftar; ambil lewat SCP/SFTP).');
			else toast((res && res.error) || 'Cadangan gagal dibuat.', true);
		}).catch(function(e) { toast('Gagal: ' + e, true); });
	});
	c.appendChild(bk);
	const rs = el('button', 'btn cbi-button', 'Pulihkan cadangan pengaturan');
	rs.addEventListener('click', function() {
		if (!confirm('Pulihkan pengaturan dari /root/dzaparental-backup.tgz? Pengaturan sekarang ditimpa.')) return;
		refresh(callRestore()).then(function(res) {
			if (res && !res.error) toast('Cadangan dipulihkan.');
		});
	});
	c.appendChild(rs);
	c.appendChild(el('p', 'dz-muted',
		'Cadangan berisi konfigurasi UCI, whitelist/blocklist, dan daftar blokir ' +
		'(tanpa log query). Pengaturan lama v3.x juga dicadangkan otomatis ke ' +
		'/etc/parental-previous.tgz saat migrasi pertama.'));
	wrap.appendChild(c);
	const danger = card(el('h3', null, 'Reset & copot'));
	danger.appendChild(el('p', 'dz-muted',
		'Reset mengembalikan semua pengaturan ke bawaan (perangkat, whitelist, blocklist, ' +
		'jadwal, DNS, kategori kosong). Program, daftar blokir, dan log tetap ada.'));
	const reset = el('button', 'btn cbi-button cbi-button-negative', 'Reset pengaturan');
	reset.addEventListener('click', function() {
		if (!confirm('Reset semua pengaturan ke bawaan?')) return;
		listDraft = { white: null, black: null };
		refresh(callReset()).then(function() { toast('Pengaturan direset.'); });
	});
	danger.appendChild(reset);
	danger.appendChild(el('p', 'dz-muted',
		'Mencopot paket: lewat System > Software, atau SSH: opkg remove luci-app-dzaparental dzaparental ' +
		'(OpenWrt 25.x: apk del luci-app-dzaparental dzaparental).'));
	wrap.appendChild(danger);
	return wrap;
}
const TABS = [ 'Dashboard', 'Kontrol', 'Perangkat', 'Game', 'Whitelist', 'Blokir', 'DNS', 'Log', 'Sistem' ];
const TAB_COLORS = { Dashboard: '#2563eb', Kontrol: '#16a34a', Perangkat: '#0891b2',
	Game: '#f59e0b', Whitelist: '#0d9488', Blokir: '#e11d48', DNS: '#7c3aed', Log: '#d97706',
	Sistem: '#475569' };
function render() {
	if (!root || !S) return;
	root.innerHTML = '';
	const head = el('div', 'dz-head');
	head.appendChild(el('h2', null, 'Parental Control'));
	head.appendChild(el('div', 'dz-headsub',
		'dzaparental ' + S.version + ' · dashboard & kontrol keluarga'));
	head.appendChild(creditEl('dz-by-head', 'Dibuat oleh '));
	root.appendChild(head);
	root.appendChild(healthBadges());
	const master = el('div', 'dz-master' + (S.parental ? ' on' : ' off'));
	const mText = el('div', 'dz-master-text');
	mText.appendChild(el('b', null, 'Saklar Utama Parental Control'));
	mText.appendChild(el('div', 'dz-master-sub', S.parental ?
		'Filter, dashboard, dan log query berjalan.' :
		'Mati: tidak memfilter, dashboard & log tidak mendeteksi.'));
	master.appendChild(mText);
	const mBtn = el('button', 'dz-master-btn', S.parental ? '● AKTIF' : '○ MATI');
	mBtn.setAttribute('aria-pressed', S.parental ? 'true' : 'false');
	mBtn.addEventListener('click', function() {
		const on = !S.parental;
		S.parental = on ? 1 : 0; render();
		refresh(saveMain({ enabled: on }))
			.then(function() {
				toast(on ? 'Parental Control dinyalakan.' :
					'Parental Control dimatikan.');
			});
	});
	master.appendChild(mBtn);
	root.appendChild(master);
	const nav = el('div', 'dz-tabs');
	TABS.forEach(function(t) {
		const b = el('button', 'dz-tab' + (TAB === t ? ' on' : ''), t);
		b.style.setProperty('--c', TAB_COLORS[t] || '#2563eb');
		b.addEventListener('click', function() { TAB = t; render(); });
		nav.appendChild(b);
	});
	const reload = el('button', 'dz-tab', 'Muat ulang');
	reload.addEventListener('click', function() { loadAll(true); });
	nav.appendChild(reload);
	root.appendChild(nav);
	/* Tab yang error tidak boleh membuat halaman blank (bug
	   5.2-r1): tampilkan pesan jujur + tombol muat ulang, tab
	   lain tetap bisa dibuka. */
	try {
		root.appendChild(
			TAB === 'Dashboard' ? tabDashboard() :
			TAB === 'Kontrol' ? tabKontrol() :
			TAB === 'Perangkat' ? tabPerangkat() :
			TAB === 'Game' ? tabGame() :
			TAB === 'Whitelist' ? tabList('white') :
			TAB === 'Blokir' ? tabList('black') :
			TAB === 'DNS' ? tabDns() :
			TAB === 'Log' ? tabLog() : tabSistem());
	} catch (e) {
		const err = card(el('h3', null, 'Tab ' + TAB + ' gagal ditampilkan'));
		err.appendChild(el('p', 'dz-warn',
			'Kesalahan tampilan: ' + (e && e.message ? e.message : e) +
			'. Pengaturan tersimpan tidak berubah; muat ulang halaman.'));
		const again = el('button', 'btn cbi-button cbi-button-action', 'Muat ulang');
		again.addEventListener('click', function() { loadAll(true); });
		err.appendChild(again);
		root.appendChild(err);
	}
	root.appendChild(creditEl('dz-by-foot', 'dzaparental · dibuat oleh '));
}
const CSS = [
	'@keyframes dz-in{from{opacity:0;transform:translateY(10px) scale(.99)}to{opacity:1;transform:none}}',
	'@keyframes dz-pulse{0%,100%{box-shadow:0 0 0 0 rgba(22,163,74,.45)}50%{box-shadow:0 0 0 6px rgba(22,163,74,0)}}',
	'@keyframes dz-pop{0%{transform:scale(.6)}60%{transform:scale(1.25)}100%{transform:scale(1)}}',
	'@keyframes dz-shine{from{background-position:0% 50%}to{background-position:200% 50%}}',
	'@keyframes dz-spin{to{transform:rotate(360deg)}}',
	'.dz-modal-status{display:flex;align-items:center;gap:10px;margin:10px 0;font-weight:700}',
	'.dz-spinner{width:22px;height:22px;flex:none;border-radius:50%;border:3px solid rgba(128,128,128,.35);border-top-color:#22c55e;animation:dz-spin .8s linear infinite}',
	'@media (prefers-reduced-motion: reduce){.dz-spinner{animation-duration:2.4s}}',
	'.dz-head{background:linear-gradient(120deg,#1e3a8a,#2563eb,#7c3aed,#db2777);background-size:200% 200%;animation:dz-shine 9s ease-in-out infinite alternate;color:#fff;border-radius:16px;padding:16px 18px;margin-bottom:10px;box-shadow:0 8px 24px rgba(37,99,235,.35)}',
	'.dz-head h2{margin:0;color:#fff}.dz-headsub{opacity:.88}',
	'.dz-by-head{display:inline-block;margin-top:6px;color:#fff;font-weight:800;text-decoration:none;background:rgba(255,255,255,.18);border:1px solid rgba(255,255,255,.45);border-radius:999px;padding:3px 12px}',
	'.dz-by-foot{display:block;text-align:center;margin:16px 0 6px;font-weight:800;text-decoration:none;opacity:.85}',
	'.dz-by-sys{display:inline-block;font-weight:800;text-decoration:none;margin:2px 0 8px}',
	'.dz-badges{display:flex;flex-wrap:wrap;gap:6px;margin:8px 0}',
	'.dz-badge{border-radius:999px;padding:5px 13px;font-size:13px;font-weight:800;letter-spacing:.04em;color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.45);background:linear-gradient(120deg,#64748b,#475569);transition:transform .18s}',
	'.dz-badge:hover{transform:translateY(-1px) scale(1.04)}',
	'.dz-badge.ok{background:linear-gradient(120deg,#4ade80,#16a34a);color:#fff;box-shadow:0 2px 10px rgba(34,197,94,.55);animation:dz-pulse 2.4s infinite}',
	'.dz-badge.warn{background:linear-gradient(120deg,#f59e0b,#d97706)}',
	'.dz-badge.bad{background:linear-gradient(120deg,#f43f5e,#be123c)}',
	'.dz-tabs{display:flex;flex-wrap:wrap;gap:6px;margin:10px 0}',
	'.dz-tab{border:2px solid var(--c,#2563eb);background:rgba(128,128,128,.06);border-radius:999px;padding:6px 14px;cursor:pointer;color:inherit;font-weight:600;transition:all .2s}',
	'.dz-tab:hover{transform:translateY(-2px);box-shadow:0 6px 14px rgba(0,0,0,.18)}',
	'.dz-tab:active{transform:scale(.96)}',
	'.dz-tab.on{background:linear-gradient(120deg,var(--c,#2563eb),var(--c,#2563eb));color:#fff;font-weight:800;box-shadow:0 6px 16px rgba(0,0,0,.25)}',
	'.dz-card{border:1px solid rgba(128,128,128,.35);background:rgba(128,128,128,.06);border-radius:16px;padding:14px;margin:10px 0;animation:dz-in .35s ease both}',
	'.dz-card h3{margin-top:0}',
	'.dz-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:10px}',
	'.dz-grid .dz-card{margin:0}',
	'.dz-grid .dz-card:nth-child(2){animation-delay:.05s}.dz-grid .dz-card:nth-child(3){animation-delay:.1s}',
	'.dz-grid .dz-card:nth-child(4){animation-delay:.15s}.dz-grid .dz-card:nth-child(5){animation-delay:.2s}',
	'.dz-grid .dz-card:nth-child(6){animation-delay:.25s}',
	'.dz-stat{border-top:5px solid var(--c);background:linear-gradient(160deg,rgba(128,128,128,.05),transparent 55%);transition:transform .2s,box-shadow .2s;overflow:hidden;position:relative}',
	'.dz-stat:before{content:"";position:absolute;inset:0 0 auto 0;height:5px;background:linear-gradient(90deg,var(--c),transparent)}',
	'.dz-stat:hover{transform:translateY(-3px);box-shadow:0 12px 24px rgba(0,0,0,.2)}',
	'.dz-big{font-size:32px;font-weight:800;line-height:1.15;color:var(--c)}',
	'.dz-biglabel{font-size:12px;text-transform:uppercase;letter-spacing:.05em;opacity:.75;font-weight:700}',
	'.dz-top-card{border-top:5px solid var(--c)}',
	'.dz-top-title{color:var(--c)}',
	'.dz-muted{opacity:.72;font-size:13px}.dz-warn{color:#d97706;font-weight:600}',
	'.dz-scroll{max-height:300px;overflow-y:auto}',
	'.dz-logbox{max-height:520px}',
	'.dz-row{display:flex;justify-content:space-between;align-items:center;gap:10px;padding:5px 0;flex-wrap:wrap}',
	'.dz-ellipsis{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}',
	'.dz-toggle{display:flex;justify-content:space-between;align-items:center;gap:10px;width:100%;min-height:48px;text-align:left;border:2px solid rgba(128,128,128,.35);background:rgba(128,128,128,.05);border-radius:14px;padding:10px 12px;margin:5px 0;cursor:pointer;color:inherit;font-size:15px;transition:all .2s}',
	'.dz-tlabel{font-weight:600}',
	'.dz-eff{font-weight:800;color:#4ade80}',
	'.dz-toggle.on .dz-tlabel{font-weight:800}',
	'.dz-toggle:hover{transform:translateX(3px);border-color:var(--c)}',
	'.dz-toggle:active{transform:scale(.99)}',
	'.dz-toggle.on{border-color:var(--c);box-shadow:inset 5px 0 0 var(--c),0 4px 14px rgba(0,0,0,.15);background:linear-gradient(90deg,rgba(128,128,128,.1),transparent)}',
	'.dz-toggle:disabled{opacity:.55;cursor:default}',
	'.dz-pill{border-radius:999px;padding:4px 14px;font-size:13px;font-weight:800;letter-spacing:.06em;color:rgba(148,163,184,.9);background:rgba(100,116,139,.22);transition:all .2s;flex:none}',
	'.dz-toggle.on .dz-pill{background:linear-gradient(120deg,var(--c),#22c55e);color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.5);box-shadow:0 2px 12px rgba(34,197,94,.6);animation:dz-pop .3s ease}',
	'.dz-subs{margin:2px 0 8px 14px}.dz-subs summary{cursor:pointer;padding:4px 0}',
	'.dz-seg{display:flex;flex-wrap:wrap;gap:6px;margin:8px 0}',
	'.dz-label{display:block;margin:10px 0 4px;font-weight:600}',
	'.dz-logrow{display:flex;align-items:center;gap:10px;padding:6px 0;border-bottom:1px solid rgba(128,128,128,.2);transition:background .15s}',
	'.dz-logrow:hover{background:rgba(128,128,128,.08)}',
	'.dz-logmain{flex:1;min-width:0}.dz-dot{width:10px;height:10px;border-radius:50%;flex:none}',
	'.dz-small{padding:2px 10px}',
	'.dz-card input,.dz-card select,.dz-card textarea{width:100%;margin:5px 0;box-sizing:border-box;border-radius:10px}',
	'.dz-dns-statusbox{margin:10px 0}',
	'.dz-dns-status{display:inline-block;border-radius:999px;padding:6px 14px;font-weight:700;background:rgba(128,128,128,.18);transition:all .25s}',
	'.dz-dns-status.on{background:linear-gradient(120deg,#7c3aed,#2563eb);color:#fff;box-shadow:0 6px 16px rgba(124,58,237,.4)}',
	'.dz-dns-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(215px,1fr));gap:10px}',
	'.dz-dns-card{text-align:left;border:2px solid rgba(128,128,128,.35);border-top:5px solid var(--c);background:rgba(128,128,128,.05);border-radius:14px;padding:11px 12px;cursor:pointer;color:inherit;transition:all .2s;animation:dz-in .35s ease both;min-width:0}',
	'.dz-dns-card:hover{transform:translateY(-3px);border-color:var(--c);box-shadow:0 10px 20px rgba(0,0,0,.18)}',
	'.dz-dns-card:active{transform:scale(.97)}',
	'.dz-dns-card.on{font-weight:700;border-color:var(--c);background:linear-gradient(155deg,rgba(128,128,128,.14),transparent 60%);box-shadow:inset 0 0 0 1px var(--c),0 8px 18px rgba(0,0,0,.18)}',
	'.dz-dns-top{display:flex;align-items:center;gap:8px;flex-wrap:wrap}',
	'.dz-dns-check{width:22px;height:22px;flex:none;border-radius:50%;border:2px solid var(--c);display:inline-flex;align-items:center;justify-content:center;font-weight:900;color:#fff;background:transparent;transition:all .2s}',
	'.dz-dns-card.on .dz-dns-check{background:var(--c);animation:dz-pop .3s ease}',
	'.dz-dns-tag{margin-left:auto;font-size:11px;font-weight:800;border-radius:999px;padding:2px 9px;background:var(--c);color:#fff}',
	'.dz-dns-addr{font-family:monospace;font-size:12px;opacity:.75;margin-top:4px;word-break:break-all}',
	'.dz-master{display:flex;justify-content:space-between;align-items:center;gap:12px;border-radius:16px;padding:14px 16px;margin:10px 0;animation:dz-in .35s ease both;flex-wrap:wrap}',
	'.dz-master.on{background:linear-gradient(120deg,#14532d,#16a34a,#0891b2);color:#fff;box-shadow:0 10px 24px rgba(22,163,74,.4)}',
	'.dz-master.off{background:linear-gradient(120deg,#334155,#64748b);color:#fff;box-shadow:0 8px 20px rgba(71,85,105,.35)}',
	'.dz-master-text b{font-size:17px}.dz-master-sub{opacity:.88;font-size:13px}',
	'.dz-master-btn{border:3px solid rgba(255,255,255,.85);background:rgba(255,255,255,.16);color:#fff;border-radius:999px;padding:12px 26px;font-size:17px;font-weight:900;cursor:pointer;transition:all .2s;min-width:150px}',
	'.dz-master-btn:hover{transform:scale(1.05);background:rgba(255,255,255,.28)}',
	'.dz-master-btn:active{transform:scale(.96)}',
	'.dz-master.on .dz-master-btn{animation:dz-pulse 2.4s infinite}',
	'.dz-dim{opacity:.45;filter:grayscale(.7)}',
	'.dz-off-card{border:2px dashed #64748b;text-align:center}',

	/* Tab Game: background khusus arena MOBA biru tua + emas/cyan.
	   Gradien + SVG ringan saja, tanpa gambar eksternal. */
	'.dz-game-wrap{border-radius:18px;padding:12px;background:linear-gradient(165deg,#0b1026 0%,#132a5e 52%,#0e3a4a 100%);box-shadow:inset 0 0 0 2px rgba(245,158,11,.45),0 12px 28px rgba(11,16,38,.45);color:#e2e8f0}',
	'.dz-game-hero{position:relative;border-radius:16px;overflow:hidden;margin-bottom:12px;border:2px solid rgba(245,158,11,.65);box-shadow:0 10px 24px rgba(0,0,0,.4)}',
	'.dz-game-art svg{display:block;width:100%;height:150px}',
	'.dz-crystal{transform-origin:96px 90px;animation:dz-float 3.6s ease-in-out infinite}',
	'@keyframes dz-float{0%,100%{transform:translateY(0)}50%{transform:translateY(-5px)}}',
	'.dz-game-hero-text{position:absolute;left:0;right:0;bottom:0;padding:26px 16px 12px;background:linear-gradient(transparent,rgba(5,8,24,.92) 45%);color:#f8fafc}',
	'.dz-game-hero-text h3{margin:0 0 4px;color:#fbbf24;font-size:22px;text-shadow:0 2px 10px rgba(0,0,0,.7)}',
	'.dz-game-hero-text p{margin:0;font-size:13px;line-height:1.45;text-shadow:0 1px 6px rgba(0,0,0,.8)}',
	'.dz-game-wrap .dz-card{background:rgba(10,16,40,.72);border:1px solid rgba(56,189,248,.4);color:#e2e8f0;backdrop-filter:none}',
	'.dz-game-wrap .dz-card h3{color:#7dd3fc}',
	'.dz-game-wrap .dz-muted{color:#cbd5e1;opacity:.92}',
	'.dz-game-card.on{border-color:#f59e0b;box-shadow:0 0 0 2px rgba(245,158,11,.55),0 0 22px rgba(245,158,11,.45)}',
	'.dz-game-wrap .dz-toggle{background:rgba(15,23,56,.75);border-color:rgba(125,211,252,.45);color:#f1f5f9}',
	'.dz-game-wrap .dz-toggle.on{border-color:var(--c);box-shadow:inset 5px 0 0 var(--c),0 0 16px rgba(34,211,238,.35)}',
	'.dz-game-main{border-width:2px}',
	'.dz-game-main.on{box-shadow:inset 5px 0 0 #f59e0b,0 0 20px rgba(245,158,11,.55)}',
	'.dz-game-dev{border:1px solid rgba(125,211,252,.35);border-radius:14px;padding:10px 12px;margin:8px 0;background:rgba(15,23,56,.55)}',
	'.dz-game-dev.on{border-color:#22d3ee;box-shadow:0 0 16px rgba(34,211,238,.4)}',
	'@media (max-width:560px){.dz-game-art svg{height:128px}.dz-game-hero-text h3{font-size:19px}.dz-game-wrap{padding:8px}}',
	'@media (prefers-reduced-motion:reduce){.dz-crystal{animation:none}}',
	'@media (max-width:560px){.dz-grid{grid-template-columns:repeat(auto-fit,minmax(150px,1fr))}.dz-dns-grid{grid-template-columns:1fr 1fr}.dz-big{font-size:26px}.dz-tab{padding:6px 10px}}',
	'@media (max-width:380px){.dz-dns-grid{grid-template-columns:1fr}}',
	'@media (prefers-reduced-motion:reduce){.dz-card,.dz-dns-card,.dz-badge.ok,.dz-head,.dz-toggle.on .dz-pill,.dz-dns-card.on .dz-dns-check{animation:none}.dz-tab,.dz-toggle,.dz-stat,.dz-dns-card,.dz-badge{transition:none}}'
].join('\n');

return view.extend({
	load: function() {
		return callStatus();
	},
	render: function(data) {
		S = data; LOG = []; LOGSUM = null;
		const wrap = E('div', {});
		const style = E('style', { type: 'text/css' }, CSS);
		root = E('div', {});
		wrap.appendChild(style);
		wrap.appendChild(root);
		if (!S || S.error) {
			root.appendChild(E('p', { 'class': 'alert-message error' },
				'Backend dzaparental tidak menjawab. Pastikan paket dzaparental terpasang dan rpcd berjalan.'));
			return wrap;
		}
		render();
		callLog().then(function(res) { setLog(res); render(); },
			function() { /* status sudah tampil tanpa log */ });
		return wrap;
	},
	handleSave: null,
	handleSaveApply: null,
	handleReset: null
});
