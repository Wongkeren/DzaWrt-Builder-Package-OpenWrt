'use strict';
'require view';
'require rpc';
'require uci';
'require ui';

/* Control Manager 1.1 — dibuat oleh DzaWrt
   Penyaring DNS ringan: Dashboard | Query Log | Filters |
   Perangkat | DNS | Pengaturan. Satu tekan = tersimpan + diterapkan. */

var callStatus = rpc.declare({ object: 'controlmanager', method: 'status' });
var callDashboard = rpc.declare({ object: 'controlmanager', method: 'dashboard' });
var callClients = rpc.declare({ object: 'controlmanager', method: 'clients' });
var callQuerylog = rpc.declare({
	object: 'controlmanager', method: 'querylog',
	params: [ 'text', 'status', 'client', 'sort', 'limit' ]
});
var callAction = rpc.declare({
	object: 'controlmanager', method: 'action', params: [ 'action' ]
});

var CATS = [
	[ 'cat_antiiklan', 'Anti Iklan' ],
	[ 'cat_webporn', 'Web Porn' ],
	[ 'cat_sosmed', 'Sosmed' ],
	[ 'cat_streaming', 'Streaming' ],
	[ 'cat_youtube', 'YouTube' ],
	[ 'cat_tiktok', 'TikTok' ],
	[ 'cat_whatsapp', 'WhatsApp' ],
	[ 'cat_games', 'Games' ],
	[ 'cat_ewallet', 'E-Wallet' ]
];

/* Katalog blocklist siap pilih (raw GitHub, format hosts/adblock).
   Klik kartu = langsung ditambah + enabled. Ukuran hanya perkiraan kasar. */
var BLOCKLIST_CATALOG = [
	[ 'AdGuard DNS Filter', 'https://raw.githubusercontent.com/AdguardTeam/AdGuardSDNSFilter/master/Filters/filter.txt', 'Iklan + pelacak, seimbang & ringan', '#2563eb' ],
	[ 'HaGeZi Light', 'https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/light.txt', 'Paling ringan, minim salah blokir', '#059669' ],
	[ 'HaGeZi Multi', 'https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/multi.txt', 'Iklan + pelacak + malware, rekomendasi', '#0f766e' ],
	[ 'HaGeZi Pro', 'https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/pro.txt', 'Lebih agresif dari Multi', '#7c3aed' ],
	[ 'HaGeZi Ultimate', 'https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/ultimate.txt', 'Paling agresif, risiko salah blokir', '#dc2626' ],
	[ 'HaGeZi TIF (Threat Intel)', 'https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/tif.txt', 'Malware, phishing, C2, scam', '#b91c1c' ],
	[ 'HaGeZi DoH/VPN/Proxy bypass', 'https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/doh.txt', 'Cegah bypass lewat DoH/VPN dikenal', '#9333ea' ],
	[ 'StevenBlack Unified', 'https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts', 'Klasik: iklan + malware', '#334155' ],
	[ 'StevenBlack + Fakenews', 'https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/fakenews/hosts', 'Unified + situs berita palsu', '#475569' ],
	[ 'StevenBlack + Gambling', 'https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/gambling/hosts', 'Unified + judi', '#b45309' ],
	[ 'StevenBlack + Porn', 'https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/porn/hosts', 'Unified + web porno', '#db2777' ],
	[ 'StevenBlack + Social', 'https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/social/hosts', 'Unified + sosmed', '#0891b2' ],
	[ 'StevenBlack Lengkap', 'https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/fakenews-gambling-porn-social/hosts', 'Semua varian StevenBlack', '#1e293b' ],
	[ 'OISD Big', 'https://raw.githubusercontent.com/sjhgvr/oisd/main/domainswild_big.txt', 'Besar & rapi, minim salah blokir', '#0284c7' ],
	[ 'OISD Small', 'https://raw.githubusercontent.com/sjhgvr/oisd/main/domainswild_small.txt', 'Versi kecil OISD, ringan', '#38bdf8' ],
	[ '1Hosts Lite', 'https://raw.githubusercontent.com/badmojr/1Hosts/master/Lite/domains.txt', 'Ringan untuk STB/router kecil', '#16a34a' ],
	[ '1Hosts Pro', 'https://raw.githubusercontent.com/badmojr/1Hosts/master/Pro/domains.txt', 'Lebih lengkap dari Lite', '#15803d' ],
	[ '1Hosts Xtra', 'https://raw.githubusercontent.com/badmojr/1Hosts/master/Xtra/domains.txt', 'Paling lengkap 1Hosts', '#166534' ],
	[ 'URLhaus Malware', 'https://raw.githubusercontent.com/curbengh/urlhaus-filter/master/urlhaus-filter-hosts.txt', 'Domain malware aktif (abuse.ch)', '#991b1b' ],
	[ 'Phishing Army', 'https://raw.githubusercontent.com/PhishingArmy/phishing_army_blocklist/master/phishing_army_blocklist.txt', 'Situs phishing', '#ea580c' ],
	[ 'Energized Basic', 'https://raw.githubusercontent.com/EnergizedProtection/block/master/basic/formats/hosts.txt', 'Iklan + pelacak seimbang', '#4f46e5' ],
	[ 'Energized Unified', 'https://raw.githubusercontent.com/EnergizedProtection/block/master/unified/formats/hosts.txt', 'Energized paling lengkap (besar)', '#4338ca' ],
	[ 'GoodbyeAds', 'https://raw.githubusercontent.com/jerryn70/GoodbyeAds/master/Hosts/GoodbyeAds.txt', 'Iklan HP/aplikasi + pelacak', '#c026d3' ],
	[ 'AdAway', 'https://raw.githubusercontent.com/AdAway/adaway.github.io/master/hosts.txt', 'Klasik ringan Android', '#65a30d' ],
	[ 'NoCoin (mining)', 'https://raw.githubusercontent.com/hoshsadiq/adblock-nocoin-list/master/hosts.txt', 'Blokir crypto-mining di browser', '#ca8a04' ],
	[ 'Spam404', 'https://raw.githubusercontent.com/Spam404/lists/master/main-blacklist.txt', 'Scam, phishing, spam', '#e11d48' ],
	[ 'Badd-Boyz-Hosts', 'https://raw.githubusercontent.com/mitchellkrogza/Badd-Boyz-Hosts/master/hosts', 'Domain jahat terkurasi', '#57534e' ],
	[ 'KADhosts', 'https://raw.githubusercontent.com/azet12/KADhosts/master/KADhosts.txt', 'Iklan + pelacak, rapi', '#0d9488' ]
];

/* Preset DNS: [ nama, upstream, bootstrap, fallback ] — sekali pilih
   mengisi tiga textarea sekaligus. Bootstrap/fallback selalu plain. */
var DNS_PRESETS = [
	[ 'Cloudflare DoH (bawaan, cepat)', 'https://cloudflare-dns.com/dns-query', '1.1.1.1\n1.0.0.1', '1.1.1.1\n1.0.0.1' ],
	[ 'Cloudflare plain', '1.1.1.1\n1.0.0.1', '1.1.1.1', '8.8.8.8\n9.9.9.9' ],
	[ 'Cloudflare Family DoH (malware+dewasa)', 'https://family.cloudflare-dns.com/dns-query', '1.1.1.3\n1.0.0.3', '1.1.1.3\n1.0.0.3' ],
	[ 'Cloudflare Family plain', '1.1.1.3\n1.0.0.3', '1.1.1.3', '9.9.9.9' ],
	[ 'Google DoH', 'https://dns.google/dns-query', '8.8.8.8\n8.8.4.4', '8.8.8.8\n8.8.4.4' ],
	[ 'Google plain', '8.8.8.8\n8.8.4.4', '8.8.8.8', '1.1.1.1\n9.9.9.9' ],
	[ 'Quad9 DoH (anti-malware)', 'https://dns.quad9.net/dns-query', '9.9.9.9\n149.112.112.112', '9.9.9.9\n149.112.112.112' ],
	[ 'Quad9 plain', '9.9.9.9\n149.112.112.112', '9.9.9.9', '1.1.1.1\n8.8.8.8' ],
	[ 'AdGuard DoH (anti-iklan)', 'https://dns.adguard-dns.com/dns-query', '94.140.14.14\n94.140.15.15', '94.140.14.14\n94.140.15.15' ],
	[ 'AdGuard plain', '94.140.14.14\n94.140.15.15', '94.140.14.14', '1.1.1.1\n9.9.9.9' ],
	[ 'AdGuard Family DoH', 'https://family.adguard-dns.com/dns-query', '94.140.14.15\n94.140.15.16', '94.140.14.15\n94.140.15.16' ],
	[ 'AdGuard Family plain', '94.140.14.15\n94.140.15.16', '94.140.14.15', '9.9.9.9' ],
	[ 'OpenDNS DoH', 'https://doh.opendns.com/dns-query', '208.67.222.222\n208.67.220.220', '208.67.222.222\n208.67.220.220' ],
	[ 'OpenDNS plain', '208.67.222.222\n208.67.220.220', '208.67.222.222', '1.1.1.1\n8.8.8.8' ],
	[ 'OpenDNS FamilyShield plain', '208.67.222.123\n208.67.220.123', '208.67.222.123', '9.9.9.9' ],
	[ 'CleanBrowsing Family DoH', 'https://doh.cleanbrowsing.org/doh/family-filter/', '185.228.168.168\n185.228.169.168', '185.228.168.168\n185.228.169.168' ],
	[ 'CleanBrowsing Family plain', '185.228.168.168\n185.228.169.168', '185.228.168.168', '9.9.9.9' ],
	[ 'CleanBrowsing Adult DoH', 'https://doh.cleanbrowsing.org/doh/adult-filter/', '185.228.168.10\n185.228.169.11', '185.228.168.10\n185.228.169.11' ],
	[ 'CleanBrowsing Security DoH', 'https://doh.cleanbrowsing.org/doh/security-filter/', '185.228.168.9\n185.228.169.9', '185.228.168.9\n185.228.169.9' ],
	[ 'Mullvad DoH (privasi)', 'https://dns.mullvad.net/dns-query', '194.242.2.2', '194.242.2.2\n9.9.9.9' ],
	[ 'Mullvad plain', '194.242.2.2', '194.242.2.2', '9.9.9.9\n1.1.1.1' ],
	[ 'ControlD Free DoH', 'https://freedns.controld.com/p0', '76.76.2.0\n76.76.10.0', '76.76.2.0\n76.76.10.0' ],
	[ 'ControlD plain', '76.76.2.0\n76.76.10.0', '76.76.2.0', '1.1.1.1\n9.9.9.9' ],
	[ 'DNS0.eu DoH (Eropa, anti-malware)', 'https://dns0.eu', '193.110.81.0\n185.253.5.0', '193.110.81.0\n185.253.5.0' ],
	[ 'DNS0.eu plain', '193.110.81.0\n185.253.5.0', '193.110.81.0', '9.9.9.9\n1.1.1.1' ],
	[ 'DNS0 Kids DoH', 'https://kids.dns0.eu', '193.110.81.1\n185.253.5.1', '193.110.81.1\n185.253.5.1' ],
	[ 'AliDNS DoH (Asia)', 'https://dns.alidns.com/dns-query', '223.5.5.5\n223.6.6.6', '223.5.5.5\n223.6.6.6' ],
	[ 'AliDNS plain', '223.5.5.5\n223.6.6.6', '223.5.5.5', '1.1.1.1\n8.8.8.8' ],
	[ 'Tencent DNSPod DoH (Asia)', 'https://doh.pub/dns-query', '119.29.29.29\n182.254.116.116', '119.29.29.29\n182.254.116.116' ],
	[ 'Tencent DNSPod plain', '119.29.29.29\n182.254.116.116', '119.29.29.29', '223.5.5.5\n1.1.1.1' ],
	[ 'Yandex DoH', 'https://common.dot.dns.yandex.net/dns-query', '77.88.8.8\n77.88.8.1', '77.88.8.8\n77.88.8.1' ],
	[ 'Yandex plain', '77.88.8.8\n77.88.8.1', '77.88.8.8', '1.1.1.1\n9.9.9.9' ],
	[ 'Yandex Family plain', '77.88.8.7\n77.88.8.3', '77.88.8.7', '9.9.9.9' ],
	[ 'Campuran tercepat (Cloudflare+Google+Quad9 plain)', '1.1.1.1\n8.8.8.8\n9.9.9.9', '1.1.1.1\n8.8.8.8', '1.0.0.1\n8.8.4.4\n149.112.112.112' ]
];

function fmtNum(v) {
	var n = Number(v) || 0;
	try { return n.toLocaleString('id-ID'); } catch (e) { return String(n); }
}


var CSS = [
	/* Kartu selalu putih + teks gelap tegas: terbaca di tema LuCI gelap/terang. */
	'.dzg{font-family:inherit;max-width:980px;margin:0 auto;color:#0f172a}',
	'.dzg *{box-sizing:border-box}',
	'.dzg-hero{border-radius:16px;padding:16px;color:#fff;background:linear-gradient(120deg,#0f766e,#2563eb 55%,#7c3aed);box-shadow:0 6px 20px rgba(37,99,235,.35);margin-bottom:12px}',
	'.dzg-hero h2{margin:0 0 4px;font-size:22px;color:#fff}',
	'.dzg-hero p{margin:0;color:#eff6ff;font-size:13px;line-height:1.5}',
	'.dzg-tabs{display:flex;gap:6px;flex-wrap:wrap;margin-bottom:12px}',
	'.dzg-tab{border:2px solid #cbd5e1;border-radius:999px;padding:8px 14px;font-weight:700;cursor:pointer;background:#fff;color:#0f172a;transition:transform .15s,box-shadow .15s,background .15s,color .15s}',
	'.dzg-tab:hover{transform:translateY(-2px) scale(1.04);box-shadow:0 6px 14px rgba(37,99,235,.35);border-color:#2563eb;color:#1d4ed8}',
	'.dzg-tab:active{transform:scale(.94);box-shadow:0 2px 6px rgba(37,99,235,.35)}',
	'.dzg-tab.on{background:linear-gradient(120deg,#0f766e,#2563eb);color:#fff;border-color:transparent;transform:translateY(-1px);box-shadow:0 6px 16px rgba(37,99,235,.45)}',
	'.dzg-card{background:#fff;color:#0f172a;border:1px solid #cbd5e1;border-top:4px solid #2563eb;border-radius:14px;padding:14px;margin-bottom:12px;box-shadow:0 4px 14px rgba(15,23,42,.14)}',
	'.dzg-card h3{margin:0 0 10px;font-size:16px;color:#0f172a}',
	'.dzg-card label{color:#0f172a;font-weight:700;font-size:12px}',
	'.dzg-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px}',
	'.dzg-stat{border-radius:14px;padding:14px;color:#fff;text-align:center;box-shadow:0 4px 12px rgba(15,23,42,.25);transition:transform .15s}',
	'.dzg-stat:hover{transform:translateY(-2px) scale(1.02)}',
	'.dzg-stat b{display:block;font-size:26px;line-height:1.1;color:#fff;word-break:break-all}',
	'.dzg-stat span{font-size:12px;color:#fff;font-weight:600}',
	'.dzg-s1{background:linear-gradient(135deg,#2563eb,#06b6d4)}.dzg-s2{background:linear-gradient(135deg,#dc2626,#f97316)}',
	'.dzg-s3{background:linear-gradient(135deg,#7c3aed,#db2777)}.dzg-s4{background:linear-gradient(135deg,#059669,#65a30d)}',
	'.dzg-row{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:9px 0;border-bottom:1px dashed #cbd5e1;color:#0f172a}',
	'.dzg-row:last-child{border-bottom:0}',
	'.dzg-row b{color:#0f172a}.dzg-row span{color:#0f172a}',
	'.dzg-row small{display:block;color:#334155;font-size:12px;line-height:1.45;word-break:break-all}',
	'.dzg-sw{position:relative;width:52px;height:28px;flex:0 0 auto;border:0;border-radius:999px;background:#64748b;cursor:pointer;transition:background .2s,transform .15s,box-shadow .15s}',
	'.dzg-sw:after{content:"";position:absolute;top:3px;left:3px;width:22px;height:22px;border-radius:50%;background:#fff;transition:left .2s,transform .15s;box-shadow:0 1px 4px rgba(0,0,0,.4)}',
	'.dzg-sw:hover{transform:scale(1.08);box-shadow:0 4px 12px rgba(22,163,74,.45)}',
	'.dzg-sw:active{transform:scale(.92)}.dzg-sw:active:after{transform:scale(1.15)}',
	'.dzg-sw.on{background:#16a34a}.dzg-sw.on:after{left:27px}',
	'.dzg-sw.big{width:76px;height:40px}.dzg-sw.big:after{width:32px;height:32px;top:4px;left:4px}.dzg-sw.big.on:after{left:40px}',
	'.dzg-sw:disabled{opacity:.55;cursor:wait;transform:none}',
	'.dzg-btn{border:0;border-radius:10px;padding:8px 14px;font-weight:700;cursor:pointer;background:linear-gradient(120deg,#0f766e,#2563eb);color:#fff;box-shadow:0 3px 10px rgba(37,99,235,.35);transition:transform .15s,box-shadow .15s,filter .15s}',
	'.dzg-btn:hover{transform:translateY(-2px) scale(1.04);box-shadow:0 8px 18px rgba(37,99,235,.45);filter:brightness(1.12)}',
	'.dzg-btn:active{transform:scale(.94);box-shadow:0 2px 6px rgba(37,99,235,.4)}',
	'.dzg-btn.alt{background:#e2e8f0;color:#0f172a;border:1px solid #94a3b8;box-shadow:0 3px 8px rgba(15,23,42,.15)}',
	'.dzg-btn.danger{background:linear-gradient(120deg,#dc2626,#f97316);box-shadow:0 3px 10px rgba(220,38,38,.35)}',
	'.dzg-btn:disabled{opacity:.55;cursor:wait;transform:none}',
	'.dzg-tab:focus-visible,.dzg-btn:focus-visible,.dzg-sw:focus-visible,.dzg-in:focus-visible{outline:3px solid #f59e0b;outline-offset:2px}',
	'.dzg-in{width:100%;padding:8px 10px;border:1.5px solid #94a3b8;border-radius:10px;background:#f8fafc;color:#0f172a;font-size:13px}',
	'.dzg-in::placeholder{color:#64748b;opacity:1}',
	'select.dzg-in option{background:#fff;color:#0f172a}',
	'textarea.dzg-in{min-height:84px;font-family:monospace;font-size:12px;line-height:1.5}',
	'.dzg-f{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:10px;margin-bottom:10px}',
	'.dzg-f label{font-size:12px;font-weight:700;display:block;margin-bottom:4px;color:#0f172a}',
	'.dzg-table{width:100%;border-collapse:collapse;font-size:12px;background:#fff;color:#0f172a}',
	'.dzg-table th{padding:7px 8px;text-align:left;background:linear-gradient(120deg,#1e40af,#0f766e);color:#fff;font-weight:700}',
	'.dzg-table td{padding:6px 8px;border-bottom:1px solid #e2e8f0;text-align:left;word-break:break-all;color:#0f172a;background:#fff}',
	'.dzg-table tr:nth-child(even) td{background:#f1f5f9}',
	'.dzg-table tr:hover td{background:#dbeafe}',
	'.dzg-pill{display:inline-block;border-radius:999px;padding:2px 9px;font-weight:700;font-size:11px;color:#fff}',
	'.dzg-pill.ok{background:#15803d}.dzg-pill.no{background:#dc2626}',
	'.dzg-bars{display:flex;align-items:flex-end;gap:2px;height:74px;margin-top:8px}',
	'.dzg-bar{flex:1;background:linear-gradient(180deg,#06b6d4,#2563eb);border-radius:3px 3px 0 0;min-height:2px;transition:transform .15s}',
	'.dzg-bar:hover{transform:scaleY(1.05);background:linear-gradient(180deg,#f59e0b,#dc2626)}',
	'.dzg-note{font-size:12px;color:#1e293b;line-height:1.55}',
	'.dzg-scroll{overflow-x:auto;max-height:460px;overflow-y:auto}',
	'.dzg-cat{display:grid;grid-template-columns:repeat(auto-fill,minmax(205px,1fr));gap:8px;margin:10px 0}',
	'.dzg-catitem{text-align:left;border:1.5px solid #cbd5e1;border-left:6px solid #2563eb;border-radius:12px;background:#f8fafc;color:#0f172a;padding:9px 11px;cursor:pointer;transition:transform .15s,box-shadow .15s,background .15s}',
	'.dzg-catitem:hover{transform:translateY(-2px) scale(1.02);box-shadow:0 8px 16px rgba(15,23,42,.2);background:#eff6ff}',
	'.dzg-catitem:active{transform:scale(.96)}',
	'.dzg-catitem b{display:block;font-size:13px;color:#0f172a}',
	'.dzg-catitem small{display:block;color:#334155;font-size:11px;line-height:1.4;margin-top:2px}',
	'.dzg-catitem .dzg-add{display:inline-block;margin-top:6px;font-size:11px;font-weight:800;color:#fff;background:#16a34a;border-radius:999px;padding:2px 9px}',
	'.dzg-catitem.used{opacity:.65;cursor:default}.dzg-catitem.used .dzg-add{background:#64748b}',
	'@media(max-width:560px){.dzg-hero h2{font-size:19px}.dzg-stat b{font-size:21px}.dzg-tab{padding:7px 11px;font-size:13px}.dzg-cat{grid-template-columns:1fr 1fr}}'
].join('\n');

function toast(msg, ok) {
	ui.addNotification(null, E('p', {}, msg), ok === false ? 'danger' : 'info');
}
function lines(v) {
	if (!v) return '';
	return (Array.isArray(v) ? v : [ v ]).join('\n');
}
function toList(s) {
	return String(s || '').split('\n').map(function(x) { return x.trim(); })
		.filter(function(x) { return x.length; });
}

return view.extend({
	load: function() {
		return Promise.all([
			uci.load('controlmanager'),
			callStatus().catch(function() { return {}; }),
			callDashboard().catch(function() { return {}; }),
			callClients().catch(function() { return { clients: [], discovered: [] }; })
		]);
	},

	render: function(data) {
		var self = this;
		this.status = data[1] || {};
		this.dash = data[2] || {};
		this.clients = data[3] || { clients: [], discovered: [] };
		this.tab = 'dashboard';
		this.ql = { text: '', status: '', client: '', sort: 'time' };

		var root = E('div', { 'class': 'dzg' }, [
			E('style', {}, CSS),
			E('div', { 'class': 'dzg-hero' }, [
				E('h2', {}, '🛡️ Control Manager'),
				E('p', {}, 'Control Manager 1.1 · Penyaring DNS ringan buatan DzaWrt: blokir iklan & web porno, atur per perangkat, pantau query. Saklar OFF = internet normal dan reboot aman.')
			]),
			E('div', { 'class': 'dzg-tabs', 'id': 'dzg-tabs' }),
			E('div', { 'id': 'dzg-body' })
		]);
		this.root = root;
		setTimeout(function() { self.drawTabs(); self.draw(); }, 0);
		return root;
	},

	drawTabs: function() {
		var self = this;
		var tabs = [
			[ 'dashboard', '📊 Dashboard' ], [ 'querylog', '📜 Query Log' ],
			[ 'filters', '🧱 Filters' ], [ 'clients', '📱 Perangkat' ],
			[ 'dns', '🌐 DNS' ], [ 'settings', '⚙️ Pengaturan' ]
		];
		var box = this.root.querySelector('#dzg-tabs');
		box.innerHTML = '';
		tabs.forEach(function(t) {
			box.appendChild(E('button', {
				'class': 'dzg-tab' + (self.tab === t[0] ? ' on' : ''),
				'click': function() { self.tab = t[0]; self.drawTabs(); self.draw(); }
			}, t[1]));
		});
	},

	refresh: function() {
		var self = this;
		return Promise.all([
			uci.load('controlmanager'),
			callStatus().catch(function() { return {}; }),
			callDashboard().catch(function() { return {}; }),
			callClients().catch(function() { return { clients: [], discovered: [] }; })
		]).then(function(d) {
			self.status = d[1] || {}; self.dash = d[2] || {};
			self.clients = d[3] || { clients: [], discovered: [] };
			self.draw();
		});
	},

	/* Simpan UCI lalu terapkan ke mesin (satu tekan). */
	saveApply: function(msg) {
		var self = this;
		return uci.save().then(function() {
			return callAction('apply');
		}).then(function(r) {
			toast((r && r.message) || msg || 'Tersimpan dan diterapkan.');
			return self.refresh();
		}).catch(function(e) {
			toast('Gagal: ' + (e.message || e), false);
			return self.refresh();
		});
	},

	action: function(act) {
		var self = this;
		return callAction(act).then(function(r) {
			toast((r && r.message) || 'Selesai.');
			return self.refresh();
		}).catch(function(e) { toast('Gagal: ' + (e.message || e), false); });
	},

	/* Saklar auto-save: ubah UCI, simpan, terapkan, tampilkan hasil. */
	toggle: function(section, option, label, big) {
		var self = this;
		var cur = uci.get('controlmanager', section, option) === '1';
		var btn = E('button', {
			'class': 'dzg-sw' + (big ? ' big' : '') + (cur ? ' on' : ''),
			'title': label || option,
			'click': function(ev) {
				var b = ev.currentTarget;
				b.disabled = true;
				uci.set('controlmanager', section, option, cur ? '0' : '1');
				self.saveApply(label + (cur ? ' dimatikan.' : ' dinyalakan.'));
			}
		});
		return btn;
	},

	row: function(title, desc, control) {
		return E('div', { 'class': 'dzg-row' }, [
			E('div', {}, [ E('b', {}, title), desc ? E('small', {}, desc) : '' ]),
			control
		]);
	},

	draw: function() {
		var body = this.root.querySelector('#dzg-body');
		body.innerHTML = '';
		var fn = {
			dashboard: this.tabDashboard, querylog: this.tabQuerylog,
			filters: this.tabFilters, clients: this.tabClients,
			dns: this.tabDns, settings: this.tabSettings
		}[this.tab];
		body.appendChild(fn.call(this));
	},

	tabDashboard: function() {
		var self = this, d = this.dash, st = this.status;
		var on = uci.get('controlmanager', 'main', 'enabled') === '1';
		var max = Math.max.apply(null, (d.hourly || [ 0 ]).concat([ 1 ]));
		var bars = E('div', { 'class': 'dzg-bars' });
		(d.hourly || []).forEach(function(v, h) {
			bars.appendChild(E('div', {
				'class': 'dzg-bar', 'title': ('0' + h).slice(-2) + ':00 — ' + fmtNum(v) + ' query',
				'style': 'height:' + Math.max(3, Math.round(v * 100 / max)) + '%'
			}));
		});
		function topList(items, key) {
			if (!items || !items.length) return E('p', { 'class': 'dzg-note' }, 'Belum ada data. Nyalakan filter lalu buka situs dari HP/perangkat.');
			return E('div', {}, items.map(function(it) {
				return E('div', { 'class': 'dzg-row' }, [
					E('span', {}, it[key] || it.ip || '-'),
					E('b', {}, fmtNum(it.count))
				]);
			}));
		}
		var banner = '';
		if (d.conflict) banner = E('div', { 'class': 'dzg-card', 'style': 'border-color:#dc2626' },
			E('p', { 'class': 'dzg-note' }, '⛔ Dibatalkan aman: ' + d.conflict));
		else if (d.failopen) banner = E('div', { 'class': 'dzg-card', 'style': 'border-color:#f97316' },
			E('p', { 'class': 'dzg-note' }, '⚠️ Fail-open: ' + d.failopen + ' Internet tetap jalan, filter mencoba pulih otomatis.'));
		else if (d.note) banner = E('div', { 'class': 'dzg-card' },
			E('p', { 'class': 'dzg-note' }, 'ℹ️ ' + d.note));
		return E('div', {}, [
			banner,
			E('div', { 'class': 'dzg-card' }, [
				this.row(on ? '🟢 Filter AKTIF' : '⚪ Filter MATI',
					on ? ('Grup filter: ' + (d.groups || 0) + ' · IP LAN ' + (st.lan_ip || '-') +
						' · Web Porn tertanam ' + (st.webporn_rules || 0) + ' domain')
					   : 'Internet jalan normal tanpa filter. Nyalakan untuk mulai memblokir.',
					this.toggle('main', 'enabled', 'Saklar utama Control Manager', true)),
				E('p', { 'class': 'dzg-note' },
					'Cara pakai: nyalakan saklar, selesai — semua perangkat LAN otomatis terfilter. Matikan saklar, internet langsung normal lagi. Sesudah reboot filter menyala lagi sendiri hanya bila saklar ON.')
			]),
			E('div', { 'class': 'dzg-grid', 'style': 'margin-bottom:12px' }, [
				E('div', { 'class': 'dzg-stat dzg-s1' }, [ E('b', {}, fmtNum(d.total)), E('span', {}, 'Total query DNS') ]),
				E('div', { 'class': 'dzg-stat dzg-s2' }, [ E('b', {}, fmtNum(d.blocked)), E('span', {}, 'Diblokir') ]),
				E('div', { 'class': 'dzg-stat dzg-s3' }, [ E('b', {}, (d.blocked_pct || 0) + '%'), E('span', {}, 'Persen diblokir') ]),
				E('div', { 'class': 'dzg-stat dzg-s4' }, [ E('b', {}, (d.avg_ms || 0) + ' ms'), E('span', {}, 'Rata-rata proses (perkiraan log)') ])
			]),
			E('div', { 'class': 'dzg-card' }, [
				E('h3', {}, '📈 Query per jam'),
				bars,
				E('p', { 'class': 'dzg-note' }, '00.00 di kiri sampai 23.00 di kanan. Angka jutaan query tetap ringan: statistik dihitung dari cache query log tersimpan (dibatasi retensi di Pengaturan, tampilan Query Log maks 400 baris per muat) — bila log lama dipangkas, total mengikuti sisa log, bukan hilang diam-diam.')
			]),
			E('div', { 'class': 'dzg-grid' }, [
				E('div', { 'class': 'dzg-card' }, [ E('h3', {}, '🔝 Domain teratas'), topList(d.top_domains, 'domain') ]),
				E('div', { 'class': 'dzg-card' }, [ E('h3', {}, '📱 Perangkat teratas'),
					topList((d.top_clients || []).map(function(c) {
						return { domain: (c.name || c.ip) + ' (' + c.ip + ') · diblokir ' + (c.blocked || 0), count: c.count };
					}), 'domain') ])
			]),
			E('div', { 'class': 'dzg-card' }, [
				E('h3', {}, '⚡ Aksi cepat'),
				E('div', { 'style': 'display:flex;gap:8px;flex-wrap:wrap' }, [
					E('button', { 'class': 'dzg-btn', 'click': function() { self.action('update'); } }, '🔄 Update blocklist sekarang'),
					E('button', { 'class': 'dzg-btn alt', 'click': function() { self.refresh(); } }, '↻ Segarkan'),
					E('button', { 'class': 'dzg-btn danger', 'click': function() { self.action('clearlog'); } }, '🗑️ Bersihkan query log')
				])
			])
		]);
	},

	tabQuerylog: function() {
		var self = this;
		var wrap = E('div', { 'class': 'dzg-card' }, [ E('h3', {}, '📜 Query Log') ]);
		var fText = E('input', { 'class': 'dzg-in', 'placeholder': 'Cari domain…', 'value': this.ql.text });
		var fStatus = E('select', { 'class': 'dzg-in' }, [
			E('option', { 'value': '' }, 'Semua status'),
			E('option', { 'value': 'allowed' }, 'Diizinkan'),
			E('option', { 'value': 'blocked' }, 'Diblokir')
		]);
		fStatus.value = this.ql.status;
		var fClient = E('input', { 'class': 'dzg-in', 'placeholder': 'IP perangkat (mis. 192.168.1.5)', 'value': this.ql.client });
		var fSort = E('select', { 'class': 'dzg-in' }, [
			E('option', { 'value': 'time' }, 'Terbaru dulu'),
			E('option', { 'value': 'domain' }, 'Urut domain A–Z')
		]);
		fSort.value = this.ql.sort;
		var result = E('div', { 'class': 'dzg-scroll' }, E('p', { 'class': 'dzg-note' }, 'Memuat…'));
		function load() {
			self.ql = { text: fText.value, status: fStatus.value, client: fClient.value, sort: fSort.value };
			result.innerHTML = '<p class="dzg-note">Memuat…</p>';
			callQuerylog(self.ql.text, self.ql.status, self.ql.client, self.ql.sort, 400)
				.then(function(r) {
					var rows = (r.entries || []).map(function(e) {
						return E('tr', {}, [
							E('td', {}, e.time || '-'),
							E('td', {}, (e.client_name || e.client || '-') + (e.client_name ? ' (' + e.client + ')' : '')),
							E('td', {}, e.domain),
							E('td', {}, E('span', {
								'class': 'dzg-pill ' + (e.status === 'blocked' ? 'no' : 'ok')
							}, e.status === 'blocked' ? 'Diblokir' : 'Diizinkan')),
							E('td', {}, e.reason || '-')
						]);
					});
					result.innerHTML = '';
					if (!rows.length) {
						result.appendChild(E('p', { 'class': 'dzg-note' }, 'Tidak ada query cocok. Pastikan saklar ON dan Query Log menyala di Pengaturan.'));
						return;
					}
					result.appendChild(E('table', { 'class': 'dzg-table' }, [
						E('tr', {}, [ 'Waktu', 'Perangkat', 'Domain', 'Status', 'Alasan' ].map(function(h) { return E('th', {}, h); }))
					].concat(rows)));
				}).catch(function(e) {
					result.innerHTML = '';
					result.appendChild(E('p', { 'class': 'dzg-note' }, 'Gagal memuat: ' + (e.message || e)));
				});
		}
		wrap.appendChild(E('div', { 'class': 'dzg-f' }, [
			E('div', {}, [ E('label', {}, 'Cari domain'), fText ]),
			E('div', {}, [ E('label', {}, 'Status'), fStatus ]),
			E('div', {}, [ E('label', {}, 'Perangkat'), fClient ]),
			E('div', {}, [ E('label', {}, 'Urutan'), fSort ])
		]));
		wrap.appendChild(E('div', { 'style': 'display:flex;gap:8px;margin-bottom:10px' }, [
			E('button', { 'class': 'dzg-btn', 'click': load }, '🔍 Terapkan filter'),
			E('button', { 'class': 'dzg-btn alt', 'click': load }, '↻ Segarkan')
		]));
		wrap.appendChild(result);
		setTimeout(load, 0);
		return wrap;
	},

	tabFilters: function() {
		var self = this;
		var bls = uci.sections('controlmanager', 'blocklist') || [];
		var counts = {};
		(this.status.blocklists || []).forEach(function(b) { counts[b.section] = b.rules; });
		var cards = [];
		var blCard = E('div', { 'class': 'dzg-card' }, [
			E('h3', {}, '🧱 Blocklist'),
			E('p', { 'class': 'dzg-note' }, 'Daftar blokir dari GitHub (format hosts/adblock). Diunduh hanya saat filter dinyalakan pertama kali / interval update / tombol update. Gagal unduh = cache lama + daftar tertanam tetap dipakai, internet tidak macet.')
		]);
		bls.forEach(function(s) {
			var sid = s['.name'];
			blCard.appendChild(self.row(
				s.name || sid,
				(s.url || '') + ' · ' + (counts[sid] || 0) + ' aturan terunduh',
				E('span', { 'style': 'display:flex;gap:6px;align-items:center' }, [
					self.toggle(sid, 'enabled', 'Blocklist ' + (s.name || sid)),
					E('button', { 'class': 'dzg-btn danger', 'click': function() {
						uci.remove('controlmanager', sid); self.saveApply('Blocklist dihapus.');
					} }, 'Hapus')
				])));
		});
		/* Katalog: klik kartu = tambah + enabled langsung. */
		var usedUrls = {};
		bls.forEach(function(s) { if (s.url) usedUrls[s.url] = true; });
		blCard.appendChild(E('h3', { 'style': 'margin-top:16px' }, '📚 Katalog blocklist — klik untuk tambah'));
		blCard.appendChild(E('p', { 'class': 'dzg-note' },
			BLOCKLIST_CATALOG.length + ' pilihan siap pakai dari GitHub. Klik satu kartu, daftar langsung ditambah dan dinyalakan; sesudah itu tekan 🔄 Update sekarang untuk mengunduh. Jangan nyalakan semua sekaligus di STB kecil — 1–3 daftar seimbang biasanya cukup, daftar besar/agresif bisa memperlambat dan salah blokir.'));
		var catSearch = E('input', { 'class': 'dzg-in', 'placeholder': '🔍 Cari katalog… mis. hagezi, porn, phishing' });
		var catGrid = E('div', { 'class': 'dzg-cat' });
		function drawCatalog() {
			var q = catSearch.value.trim().toLowerCase();
			catGrid.innerHTML = '';
			var shown = 0;
			BLOCKLIST_CATALOG.forEach(function(it) {
				if (q && (it[0] + ' ' + it[2]).toLowerCase().indexOf(q) < 0) return;
				shown++;
				var used = !!usedUrls[it[1]];
				catGrid.appendChild(E('button', {
					'class': 'dzg-catitem' + (used ? ' used' : ''),
					'style': 'border-left-color:' + it[3],
					'title': it[1],
					'click': function() {
						if (used) { toast(it[0] + ' sudah ada di daftar kamu.', false); return; }
						var sid = uci.add('controlmanager', 'blocklist');
						uci.set('controlmanager', sid, 'name', it[0]);
						uci.set('controlmanager', sid, 'url', it[1]);
						uci.set('controlmanager', sid, 'enabled', '1');
						self.saveApply(it[0] + ' ditambah + dinyalakan. Tekan Update untuk mengunduh.');
					}
				}, [
					E('b', {}, it[0]),
					E('small', {}, it[2]),
					E('span', { 'class': 'dzg-add' }, used ? '✓ Sudah ditambah' : '➕ Tambah + nyalakan')
				]));
			});
			if (!shown) catGrid.appendChild(E('p', { 'class': 'dzg-note' }, 'Tidak ada katalog cocok dengan pencarian itu.'));
		}
		catSearch.addEventListener('input', drawCatalog);
		blCard.appendChild(catSearch);
		blCard.appendChild(catGrid);
		drawCatalog();
		blCard.appendChild(E('h3', { 'style': 'margin-top:14px' }, '✏️ Atau tambah manual'));
		var newName = E('input', { 'class': 'dzg-in', 'placeholder': 'Nama daftar' });
		var newUrl = E('input', { 'class': 'dzg-in', 'placeholder': 'URL raw GitHub (hosts/adblock)' });
		blCard.appendChild(E('div', { 'class': 'dzg-f', 'style': 'margin-top:10px' }, [
			E('div', {}, [ E('label', {}, 'Nama blocklist baru'), newName ]),
			E('div', {}, [ E('label', {}, 'URL'), newUrl ])
		]));
		blCard.appendChild(E('div', { 'style': 'display:flex;gap:8px;flex-wrap:wrap' }, [
			E('button', { 'class': 'dzg-btn', 'click': function() {
				if (!newUrl.value.trim()) { toast('Isi URL dulu.', false); return; }
				var sid = uci.add('controlmanager', 'blocklist');
				uci.set('controlmanager', sid, 'name', newName.value.trim() || 'Blocklist saya');
				uci.set('controlmanager', sid, 'url', newUrl.value.trim());
				uci.set('controlmanager', sid, 'enabled', '1');
				self.saveApply('Blocklist ditambah. Tekan Update untuk mengunduh.');
			} }, '➕ Tambah blocklist'),
			E('button', { 'class': 'dzg-btn alt', 'click': function() { self.action('update'); } }, '🔄 Update sekarang')
		]));
		cards.push(blCard);

		var wl = E('textarea', { 'class': 'dzg-in', 'placeholder': 'satu domain per baris, mis.\ncontoh.com' },
			lines(uci.get('controlmanager', 'main', 'whitelist')));
		var custom = E('textarea', { 'class': 'dzg-in', 'placeholder': '||iklan.contoh.com^\n@@||aman.contoh.com^' },
			lines(uci.get('controlmanager', 'main', 'custom_rules')));
		cards.push(E('div', { 'class': 'dzg-card' }, [
			E('h3', {}, '✅ Whitelist (selalu menang)'),
			E('p', { 'class': 'dzg-note' }, 'Domain di sini tidak pernah diblokir daftar mana pun, termasuk blocklist dan kategori. Satu domain per baris.'),
			wl,
			E('h3', { 'style': 'margin-top:14px' }, '✏️ Custom rules'),
			E('p', { 'class': 'dzg-note' }, '||domain^ = blokir, @@||domain^ = izinkan. Satu aturan per baris.'),
			custom,
			E('div', { 'style': 'margin-top:10px' },
				E('button', { 'class': 'dzg-btn', 'click': function() {
					uci.set('controlmanager', 'main', 'whitelist', toList(wl.value));
					uci.set('controlmanager', 'main', 'custom_rules', toList(custom.value));
					self.saveApply('Whitelist + custom rules diterapkan.');
				} }, '💾 Simpan & terapkan'))
		]));

		var rws = uci.sections('controlmanager', 'rewrite') || [];
		var rwCard = E('div', { 'class': 'dzg-card' }, [
			E('h3', {}, '🔀 DNS rewrites'),
			E('p', { 'class': 'dzg-note' }, 'Domain tertentu selalu diarahkan ke IP pilihan (mis. server lokal).')
		]);
		rws.forEach(function(s) {
			var sid = s['.name'];
			rwCard.appendChild(self.row(s.domain || sid, '→ ' + (s.ip || '-'),
				E('button', { 'class': 'dzg-btn danger', 'click': function() {
					uci.remove('controlmanager', sid); self.saveApply('Rewrite dihapus.');
				} }, 'Hapus')));
		});
		var rwDomain = E('input', { 'class': 'dzg-in', 'placeholder': 'domain, mis. nas.rumah' });
		var rwIp = E('input', { 'class': 'dzg-in', 'placeholder': 'IP, mis. 192.168.1.10' });
		rwCard.appendChild(E('div', { 'class': 'dzg-f', 'style': 'margin-top:10px' }, [
			E('div', {}, [ E('label', {}, 'Domain'), rwDomain ]),
			E('div', {}, [ E('label', {}, 'IP tujuan'), rwIp ])
		]));
		rwCard.appendChild(E('button', { 'class': 'dzg-btn', 'click': function() {
			var sid = uci.add('controlmanager', 'rewrite');
			uci.set('controlmanager', sid, 'domain', rwDomain.value.trim().toLowerCase());
			uci.set('controlmanager', sid, 'ip', rwIp.value.trim());
			self.saveApply('Rewrite ditambah.');
		} }, '➕ Tambah rewrite'));
		cards.push(rwCard);
		return E('div', {}, cards);
	},

	tabClients: function() {
		var self = this;
		var secs = uci.sections('controlmanager', 'client') || [];
		var cards = [ E('div', { 'class': 'dzg-card' }, [
			E('h3', {}, '📱 Blokir per perangkat'),
			E('p', { 'class': 'dzg-note' },
				'Perangkat dikenali dari MAC + IP/hostname DHCP. Mode: Ikut global, Filter sendiri (kategori pilihan sendiri — global tidak menimpa), atau Tanpa filter. Kategori OFF = benar-benar off. Whitelist perangkat + global selalu menang. Jadwal = jam blokir penuh (semua kategori), format 21:00-06:00.')
		]) ];
		secs.forEach(function(s) {
			var sid = s['.name'];
			var name = E('input', { 'class': 'dzg-in', 'value': s.name || '' });
			var mac = E('input', { 'class': 'dzg-in', 'value': s.mac || '', 'placeholder': 'aa:bb:cc:dd:ee:ff' });
			var ip = E('input', { 'class': 'dzg-in', 'value': s.ip || '', 'placeholder': 'kosong = dari DHCP' });
			var mode = E('select', { 'class': 'dzg-in' }, [
				E('option', { 'value': 'global' }, 'Ikut global'),
				E('option', { 'value': 'filter' }, 'Filter sendiri'),
				E('option', { 'value': 'none' }, 'Tanpa filter')
			]);
			mode.value = s.mode || 'global';
			var sched = E('input', { 'class': 'dzg-in', 'value': s.schedule || '', 'placeholder': '21:00-06:00 (kosong = tidak ada)' });
			var wl = E('textarea', { 'class': 'dzg-in', 'placeholder': 'whitelist perangkat ini, satu domain per baris' }, lines(s.whitelist));
			var ups = E('input', { 'class': 'dzg-in', 'value': lines(s.upstream).replace(/\n/g, ', '), 'placeholder': 'upstream khusus (kosong = global)' });
			var card = E('div', { 'class': 'dzg-card' }, [
				E('h3', {}, '📱 ' + (s.name || sid)),
				E('div', { 'class': 'dzg-f' }, [
					E('div', {}, [ E('label', {}, 'Nama'), name ]),
					E('div', {}, [ E('label', {}, 'MAC'), mac ]),
					E('div', {}, [ E('label', {}, 'IP tetap (opsional)'), ip ]),
					E('div', {}, [ E('label', {}, 'Mode'), mode ]),
					E('div', {}, [ E('label', {}, 'Jadwal blokir penuh'), sched ]),
					E('div', {}, [ E('label', {}, 'Upstream khusus'), ups ])
				])
			]);
			CATS.forEach(function(c) {
				card.appendChild(self.row(c[1], '', self.toggle(sid, c[0], c[1] + ' untuk ' + (s.name || sid))));
			});
			card.appendChild(self.row('Ikut blocklist global', 'Blocklist + custom rules global ikut berlaku di perangkat ini',
				self.toggle(sid, 'use_global_filters', 'Blocklist global perangkat')));
			card.appendChild(E('label', {}, 'Whitelist perangkat'));
			card.appendChild(wl);
			card.appendChild(E('div', { 'style': 'display:flex;gap:8px;margin-top:10px;flex-wrap:wrap' }, [
				E('button', { 'class': 'dzg-btn', 'click': function() {
					uci.set('controlmanager', sid, 'name', name.value.trim());
					uci.set('controlmanager', sid, 'mac', mac.value.trim().toLowerCase());
					uci.set('controlmanager', sid, 'ip', ip.value.trim());
					uci.set('controlmanager', sid, 'mode', mode.value);
					uci.set('controlmanager', sid, 'schedule', sched.value.trim());
					uci.set('controlmanager', sid, 'whitelist', toList(wl.value));
					uci.set('controlmanager', sid, 'upstream',
						ups.value.split(',').map(function(x) { return x.trim(); }).filter(Boolean));
					self.saveApply('Perangkat disimpan dan diterapkan.');
				} }, '💾 Simpan & terapkan'),
				E('button', { 'class': 'dzg-btn danger', 'click': function() {
					uci.remove('controlmanager', sid); self.saveApply('Perangkat dihapus.');
				} }, 'Hapus perangkat')
			]));
			cards.push(card);
		});
		var disc = (this.clients.discovered || []);
		var addCard = E('div', { 'class': 'dzg-card' }, [ E('h3', {}, '➕ Tambah perangkat') ]);
		if (disc.length) {
			addCard.appendChild(E('p', { 'class': 'dzg-note' }, 'Perangkat terdeteksi dari DHCP — tekan Tambah, lalu atur kategorinya:'));
			disc.forEach(function(dev) {
				addCard.appendChild(self.row(
					(dev.hostname && dev.hostname !== '*' ? dev.hostname : dev.ip),
					dev.mac + ' · ' + dev.ip,
					E('button', { 'class': 'dzg-btn', 'click': function() {
						var sid = uci.add('controlmanager', 'client');
						uci.set('controlmanager', sid, 'name',
							(dev.hostname && dev.hostname !== '*') ? dev.hostname : dev.ip);
						uci.set('controlmanager', sid, 'mac', dev.mac);
						uci.set('controlmanager', sid, 'hostname',
							(dev.hostname && dev.hostname !== '*') ? dev.hostname : '');
						uci.set('controlmanager', sid, 'mode', 'filter');
						uci.set('controlmanager', sid, 'use_global_filters', '1');
						self.saveApply('Perangkat ditambah. Atur kategori lalu simpan.');
					} }, 'Tambah')));
			});
		} else {
			addCard.appendChild(E('p', { 'class': 'dzg-note' }, 'Belum ada perangkat DHCP terdeteksi. Tambah manual:'));
		}
		var mName = E('input', { 'class': 'dzg-in', 'placeholder': 'Nama, mis. HP Anak' });
		var mMac = E('input', { 'class': 'dzg-in', 'placeholder': 'MAC aa:bb:cc:dd:ee:ff' });
		addCard.appendChild(E('div', { 'class': 'dzg-f', 'style': 'margin-top:10px' }, [
			E('div', {}, [ E('label', {}, 'Nama'), mName ]),
			E('div', {}, [ E('label', {}, 'MAC'), mMac ])
		]));
		addCard.appendChild(E('button', { 'class': 'dzg-btn', 'click': function() {
			var sid = uci.add('controlmanager', 'client');
			uci.set('controlmanager', sid, 'name', mName.value.trim() || 'Perangkat');
			uci.set('controlmanager', sid, 'mac', mMac.value.trim().toLowerCase());
			uci.set('controlmanager', sid, 'mode', 'filter');
			uci.set('controlmanager', sid, 'use_global_filters', '1');
			self.saveApply('Perangkat ditambah.');
		} }, '➕ Tambah manual'));
		cards.push(addCard);
		return E('div', {}, cards);
	},

	tabDns: function() {
		var self = this;
		var preset = E('select', { 'class': 'dzg-in' },
			[ E('option', { 'value': '' }, 'Preset cepat… (' + DNS_PRESETS.length + ' pilihan)') ]
			.concat(DNS_PRESETS.map(function(pr, i) {
				return E('option', { 'value': String(i) }, pr[0]);
			})));
		var upstream = E('textarea', { 'class': 'dzg-in' }, lines(uci.get('controlmanager', 'dns', 'upstream')));
		var bootstrap = E('textarea', { 'class': 'dzg-in' }, lines(uci.get('controlmanager', 'dns', 'bootstrap')));
		var fallback = E('textarea', { 'class': 'dzg-in' }, lines(uci.get('controlmanager', 'dns', 'fallback')));
		var presetNote = E('p', { 'class': 'dzg-note' },
			'Pilih preset: upstream + bootstrap + fallback langsung terisi sekaligus. Periksa isinya, lalu tekan 💾 Simpan & terapkan di bawah. DoH = terenkripsi; plain = IP biasa, biasanya paling cepat/stabil di modem.');
		preset.addEventListener('change', function() {
			if (preset.value === '') return;
			var pr = DNS_PRESETS[Number(preset.value)];
			if (!pr) return;
			upstream.value = pr[1]; bootstrap.value = pr[2]; fallback.value = pr[3];
			presetNote.textContent = '✅ Preset "' + pr[0] + '" mengisi upstream + bootstrap + fallback. Tekan 💾 Simpan & terapkan untuk memakai.';
			toast('Preset ' + pr[0] + ' terisi. Jangan lupa Simpan & terapkan.');
		});
		var cacheSize = E('input', { 'class': 'dzg-in', 'type': 'number',
			'value': uci.get('controlmanager', 'dns', 'cache_size') || '1000' });
		var blockMode = E('select', { 'class': 'dzg-in' }, [
			E('option', { 'value': 'zero' }, '0.0.0.0 (bawaan, paling kompatibel)'),
			E('option', { 'value': 'nxdomain' }, 'NXDOMAIN (domain dianggap tidak ada)')
		]);
		blockMode.value = uci.get('controlmanager', 'dns', 'block_mode') || 'zero';
		return E('div', { 'class': 'dzg-card' }, [
			E('h3', {}, '🌐 Pengaturan DNS'),
			E('p', { 'class': 'dzg-note' },
				'Upstream = DNS tujuan sesudah filter. DoH (https://…) terenkripsi lewat instance sendiri; plain = IP DNS biasa. Bootstrap dipakai mencari alamat server DoH. Fallback plain dipakai bila upstream utama gagal. Saat saklar ON dan LAN siap, Forwards utama difokuskan ke 1 port Control Manager 127.0.0.1#55401; saklar OFF mengembalikan Forwards lama persis.'),
			E('div', { 'class': 'dzg-f' }, [
				E('div', {}, [ E('label', {}, 'Preset DNS cepat (upstream+bootstrap+fallback)'), preset ]),
				E('div', {}, [ E('label', {}, 'Mode blokir'), blockMode ]),
				E('div', {}, [ E('label', {}, 'Ukuran cache (entri)'), cacheSize ])
			]),
			presetNote,
			E('label', {}, 'Upstream (satu per baris: URL DoH atau IP plain)'), upstream,
			E('label', {}, 'Bootstrap DNS (plain)'), bootstrap,
			E('label', {}, 'Fallback DNS (plain)'), fallback,
			this.row('Cache DNS', 'Jawaban disimpan sementara, buka situs berulang lebih cepat',
				this.toggle('dns', 'cache_enabled', 'Cache DNS')),
			this.row('Parallel requests', 'Semua upstream ditanya bersamaan, jawaban tercepat dipakai',
				this.toggle('dns', 'parallel', 'Parallel requests')),
			E('p', { 'class': 'dzg-note' }, 'Catatan jujur: mode blokir REFUSED tidak didukung mesin dnsmasq grup, jadi pilihan hanya 0.0.0.0 / NXDOMAIN.'),
			E('button', { 'class': 'dzg-btn', 'click': function() {
				uci.set('controlmanager', 'dns', 'upstream', toList(upstream.value));
				uci.set('controlmanager', 'dns', 'bootstrap', toList(bootstrap.value));
				uci.set('controlmanager', 'dns', 'fallback', toList(fallback.value));
				uci.set('controlmanager', 'dns', 'cache_size', cacheSize.value || '1000');
				uci.set('controlmanager', 'dns', 'block_mode', blockMode.value);
				self.saveApply('Pengaturan DNS diterapkan.');
			} }, '💾 Simpan & terapkan')
		]);
	},

	tabSettings: function() {
		var self = this;
		var retention = E('input', { 'class': 'dzg-in', 'type': 'number',
			'value': uci.get('controlmanager', 'main', 'log_retention_days') || '7' });
		var interval = E('input', { 'class': 'dzg-in', 'type': 'number',
			'value': uci.get('controlmanager', 'main', 'update_interval_hours') || '24' });
		var card = E('div', { 'class': 'dzg-card' }, [
			E('h3', {}, '⚙️ Pengaturan umum'),
			this.row('Saklar utama', 'OFF = filter dilepas total, internet normal, reboot aman',
				this.toggle('main', 'enabled', 'Saklar utama', true)),
			this.row('Filtering', 'Blocklist + custom rules + kategori global berlaku',
				this.toggle('main', 'filtering', 'Filtering')),
			this.row('Parental control (Web Porn)', 'Blokir web porno global dari daftar tertanam',
				this.toggle('main', 'parental', 'Parental control')),
			this.row('Safe search', 'Google/Bing/YouTube/DuckDuckGo diarahkan ke mode aman',
				this.toggle('main', 'safesearch', 'Safe search')),
			this.row('Query Log', 'Catat query untuk dashboard & tab Query Log',
				this.toggle('main', 'querylog', 'Query Log')),
			this.row('Anti-bypass DoH/ECH', 'Blokir hostname DoH dikenal + canary browser agar DNS tidak bypass filter (DoT 853 juga ditahan)',
				this.toggle('main', 'antibypass', 'Anti-bypass DoH/ECH')),
			this.row('SNI filter (opsional)', 'Blokir kategori walau DNS bypass, lewat pemeriksaan SNI TLS (maks 1000 aturan kategori, perlu iptables string). Lapisan DNS tetap memblokir daftar penuh.',
				this.toggle('main', 'sni_filter', 'SNI filter'))
		]);
		CATS.forEach(function(c) {
			if (c[0] === 'cat_webporn') return;
			card.appendChild(self.row('Kategori global: ' + c[1],
				'Berlaku untuk perangkat mode Ikut global',
				self.toggle('main', c[0], 'Kategori ' + c[1])));
		});
		card.appendChild(E('div', { 'class': 'dzg-f', 'style': 'margin-top:12px' }, [
			E('div', {}, [ E('label', {}, 'Retensi query log (hari)'), retention ]),
			E('div', {}, [ E('label', {}, 'Interval update blocklist (jam, 0 = manual)'), interval ])
		]));
		card.appendChild(E('div', { 'style': 'display:flex;gap:8px;flex-wrap:wrap;margin-bottom:10px' }, [
			E('button', { 'class': 'dzg-btn alt', 'click': function() { self.action('backup'); } },
				'💾 Backup + ekspor konfigurasi')
		]));
		card.appendChild(E('p', { 'class': 'dzg-note' },
			'Ekspor tersimpan di /etc/controlmanager/backup/ (config + whitelist + custom rules). Impor dari terminal: controlmanager import <berkas>. Backup config otomatis dibuat tiap konfigurasi berubah (5 terakhir).'));
		card.appendChild(E('button', { 'class': 'dzg-btn', 'click': function() {
			uci.set('controlmanager', 'main', 'log_retention_days', retention.value || '7');
			uci.set('controlmanager', 'main', 'update_interval_hours', interval.value || '24');
			self.saveApply('Pengaturan disimpan.');
		} }, '💾 Simpan & terapkan'));
		return E('div', {}, [
			card,
			E('div', { 'class': 'dzg-card' }, [
				E('h3', {}, 'ℹ️ Tentang & kegunaan'),
				E('p', { 'class': 'dzg-note' },
					'Control Manager 1.1 dibuat oleh DzaWrt. Kegunaan: menyaring DNS seluruh LAN (iklan, web porno, kategori per perangkat) tanpa daemon berat dan tanpa mengubah DNS utama router. Model baru ringan tanpa init boot: install saklar OFF diam total, layanan hanya jalan manual, resume sesudah reboot lewat hotplug LAN. Batas jujur: aplikasi VPN / DoH pribadi di HP bisa melewati filter DNS; kategori hanya sekuat daftar domainnya. CLI: controlmanager status|start|stop|apply|update|log.')
			])
		]);
	}
});
