'use strict';
'require view';
'require rpc';
'require ui';

var callStatus = rpc.declare({ object: 'dzatunnel', method: 'status' });
var callConfig = rpc.declare({ object: 'dzatunnel', method: 'get_config' });
var callProfiles = rpc.declare({ object: 'dzatunnel', method: 'list_profiles' });
var callGetProfile = rpc.declare({ object: 'dzatunnel', method: 'get_profile', params: [ 'id' ] });
var callGetProxy = rpc.declare({ object: 'dzatunnel', method: 'get_proxy' });
var callAccounts = rpc.declare({ object: 'dzatunnel', method: 'list_accounts' });
var callGetAccount = rpc.declare({ object: 'dzatunnel', method: 'get_account', params: [ 'id' ] });
var callCreateAccount = rpc.declare({ object: 'dzatunnel', method: 'create_account', params: [ 'name' ] });
var callDeleteAccount = rpc.declare({ object: 'dzatunnel', method: 'delete_account', params: [ 'id' ] });
var callRenameAccount = rpc.declare({ object: 'dzatunnel', method: 'rename_account', params: [ 'id', 'name' ] });
var callSetAccount = rpc.declare({ object: 'dzatunnel', method: 'set_account', params: [ 'id', 'content' ] });
var callLog = rpc.declare({ object: 'dzatunnel', method: 'log', params: [ 'offset', 'limit', 'kind' ] });
var callClearLog = rpc.declare({ object: 'dzatunnel', method: 'clear_log', params: [ 'kind' ] });
var callSetControl = rpc.declare({ object: 'dzatunnel', method: 'set_control', params: [ 'anti_iklan', 'web_porn', 'whitelist', 'blocklist', 'apply_now' ] });
var callApplyProfile = rpc.declare({ object: 'dzatunnel', method: 'apply_profile', params: [ 'profile', 'start_delay', 'test_profile' ] });
var callSaveSelection = rpc.declare({ object: 'dzatunnel', method: 'save_profile_selection', params: [ 'profile', 'start_delay', 'test_profile' ] });
var callStop = rpc.declare({ object: 'dzatunnel', method: 'stop_service' });
var callRestart = rpc.declare({ object: 'dzatunnel', method: 'restart_service' });
var callReload = rpc.declare({ object: 'dzatunnel', method: 'reload_service' });
var callCheckUpdate = rpc.declare({ object: 'dzatunnel', method: 'check_update' });
var callUpdateMihomo = rpc.declare({ object: 'dzatunnel', method: 'update_mihomo' });
var callCheckSelfUpdate = rpc.declare({ object: 'dzatunnel', method: 'check_self_update', params: [ 'force' ] });
var callUpdateDzatunnel = rpc.declare({ object: 'dzatunnel', method: 'update_dzatunnel' });
var callSelfUpdateStatus = rpc.declare({ object: 'dzatunnel', method: 'self_update_status' });
var callUpdateYacd = rpc.declare({ object: 'dzatunnel', method: 'update_yacd' });
var callUpdateRules = rpc.declare({ object: 'dzatunnel', method: 'update_rules' });
var callUpdateRulesStatus = rpc.declare({ object: 'dzatunnel', method: 'update_rules_status' });
function callUpdateRulesAsync() {
	return callUpdateRules().then(function(r) {
		if (r && r.error) return r;
		return new Promise(function(resolve) {
			var tries = 0;
			var step = function() {
				callUpdateRulesStatus().then(function(st) {
					if (st && st.state === 'done') { resolve({ message: st.message || 'Rules updated.' }); return; }
					if (st && st.state === 'failed') { resolve({ error: st.message || 'Rule update failed.' }); return; }
					if (++tries >= 150) { resolve({ error: 'Rule update is still running in the background. Check the Service Log later.' }); return; }
					window.setTimeout(step, 2000);
				}).catch(function() {
					if (++tries >= 150) { resolve({ error: 'Rule update status unknown. Check the Service Log.' }); return; }
					window.setTimeout(step, 2000);
				});
			};
			window.setTimeout(step, 1000);
		});
	});
}
var callSetPanel = rpc.declare({ object: 'dzatunnel', method: 'set_panel', params: [ 'panel' ] });
var callResetDefaults = rpc.declare({ object: 'dzatunnel', method: 'reset_defaults' });
var callSetEnabled = rpc.declare({ object: 'dzatunnel', method: 'set_enabled', params: [ 'enabled', 'profile' ] });
var callSetDevices = rpc.declare({ object: 'dzatunnel', method: 'set_devices', params: [ 'devices' ] });
var callDetectClients = rpc.declare({ object: 'dzatunnel', method: 'detect_clients' });
var callClientTraffic = rpc.declare({ object: 'dzatunnel', method: 'client_traffic' });
var callDeleteClient = rpc.declare({ object: 'dzatunnel', method: 'delete_client', params: [ 'ip', 'mac' ] });
var callSetProfile = rpc.declare({ object: 'dzatunnel', method: 'set_profile', params: [ 'id', 'content' ] });
var callCreateProfile = rpc.declare({ object: 'dzatunnel', method: 'create_profile', params: [ 'name' ] });
var callDeleteProfile = rpc.declare({ object: 'dzatunnel', method: 'delete_profile', params: [ 'id' ] });
var callRenameProfile = rpc.declare({ object: 'dzatunnel', method: 'rename_profile', params: [ 'id', 'name' ] });
var callSetProxy = rpc.declare({ object: 'dzatunnel', method: 'set_proxy', params: [ 'content' ] });
var callSettings = rpc.declare({ object: 'dzatunnel', method: 'get_settings' });
var callSetSettings = rpc.declare({ object: 'dzatunnel', method: 'set_settings', params: [ 'settings', 'mixin_content' ] });
var callGetBannerImage = rpc.declare({ object: 'dzatunnel', method: 'get_banner_image' });
var callSetBannerImage = rpc.declare({ object: 'dzatunnel', method: 'set_banner_image', params: [ 'data' ] });

var CATEGORIES = [ 'youtube', 'tiktok', 'games', 'sosmed', 'streaming', 'whatsapp', 'meta', 'ewallet' ];
var CAT_LABEL = { youtube: '▶️ YouTube', tiktok: '🎵 TikTok', games: '🎮 Games', sosmed: '📱 Social Media', streaming: '🍿 Streaming', whatsapp: '💬 WhatsApp', meta: '♾️ Meta AI', ewallet: '💳 E-Wallet' };
var SUBS = [ 'mlbb', 'freefire', 'pubg', 'codm', 'roblox', 'hoyoverse', 'supercell', 'steam', 'epic', 'pcgame', 'konsol', 'valorant', 'apex', 'cs2', 'dota', 'lol', 'honkai', 'zenless', 'wuthering', 'deltaforce', 'bloodstrike', 'efootball', 'minecraft', 'gta', 'warzone', 'stumble', 'squadbusters' ];
var TABS = [ [ '📊 Dashboard', '#2563eb' ], [ '🛡️ Control', '#f59e0b' ], [ '🎮 Game Performance', '#22c55e' ], [ '🌐 Proxy', '#0891b2' ], [ '📂 Profiles', '#8b5cf6' ], [ '⚙️ Setting', '#0ea5e9' ], [ '📋 Log', '#ec4899' ] ];
var PROFILE_COLORS = [ '#22c55e', '#2563eb', '#f97316', '#8b5cf6', '#ec4899', '#0891b2', '#eab308', '#14b8a6' ];
var MODE_LABEL = { direct: '🛡️ Direct only', proxy: '🌐 VPN account (Proxy tab)', modem: '📶 Proxy via modem, Wi-Fi direct' };
var FALLBACK_PROFILES = [
	{ id: 'contoh', name: 'Example', mode: 'proxy', builtin: true },
];

/* Language: English by default. Indonesian only when selected
   in Settings (language=id); LuCI language does not override it. */
var DZ_LANG = 'en';
var DZ_ID = {
	'Control':'Kontrol','Game Performance':'Performa Game','Profiles':'Profil','Social Media':'Sosial Media',
	'Parental control with built-in Mihomo rules. Version 1.60.0-r1. Select a profile, then Save & Apply.':
		'Kontrol orang tua dengan rule Mihomo bawaan. Versi 1.60.0-r1. Pilih profil, lalu Save & Apply.',
	'RUNNING':'BERJALAN','APPLIED, NOT RUNNING':'TER-APPLY, TIDAK JALAN','STOPPED':'BERHENTI','NOT APPLIED':'BELUM DI-APPLY',
	'Profile:':'Profil:','not selected':'belum dipilih','stopped':'berhenti','Running':'Berjalan','Stopped':'Berhenti',
	'applied, not running':'ter-apply, tidak jalan','Not applied':'Belum di-apply','Not selected':'Belum dipilih',
	'Ports mixed/DNS/API':'Port mixed/DNS/API','Group → selected proxy':'Grup → proxy terpilih',
	'Active connections':'Koneksi aktif','Traffic down / up':'Trafik turun / naik','Tunnel public IP':'IP publik tunnel',
	'checking…':'mengecek…','Log / blocked':'Log / terblokir','latest':'terakhir',
	'Filtered / free devices':'Perangkat filter / bebas','Active categories':'Kategori aktif','none':'tidak ada',
	'ad block':'anti iklan','adult block':'blokir web porn','Game performance':'Performa game',
	'Package / Mihomo version':'Versi paket / Mihomo','Mihomo not detected':'Mihomo belum terdeteksi',
	'App Version':'Versi Aplikasi','Core Version':'Versi Core','Core Status':'Status Core',
	'RELOAD SERVICE':'RELOAD SERVICE','RESTART SERVICE':'RESTART SERVICE',
	'UPDATE DASHBOARD':'UPDATE DASHBOARD','OPEN DASHBOARD':'BUKA DASHBOARD',
	'Refreshes every 5 seconds.':'Refresh tiap 5 detik.','Updated':'Diperbarui',
	'Settings changed. Save & Apply, Reload, or Restart to use them.':'Pengaturan berubah. Save & Apply, Reload, atau Restart untuk memakainya.',
	'Mihomo binary:':'Binary Mihomo:','Service status':'Status service','ACTIVE':'AKTIF','INACTIVE':'TIDAK AKTIF',
	'Status only. Use SAVE & APPLY to start, Stop to stop.':'Status saja. SAVE & APPLY untuk mulai, Stop untuk berhenti.',
	'Select a profile, then SAVE & APPLY. Stop turns everything off. SAVE only stores the selection.':
		'Pilih profil, lalu SAVE & APPLY. Stop mematikan semuanya. SAVE hanya menyimpan pilihan.',
	'Start delay after reboot (seconds)':'Delay start sesudah reboot (detik)',
	'Test profile before starting':'Tes Profil sebelum service jalan','Saving…':'Menyimpan…','Open YACD':'Buka YACD',
	'Installed:':'Terpasang:','up to date':'sudah terbaru','update available:':'update tersedia:',
	'Check for updates':'Cek Update','Checking for updates…':'Mengecek update…',
	'Update DzaTunnel':'Update DzaTunnel','New version available':'Versi baru tersedia',
	'Nothing updates without your click. Accounts, profiles and rules are preserved.':'Tidak ada update tanpa klikmu. Akun, profil dan aturan dipertahankan.',
	'Ad Block':'Anti Iklan','Adult Block':'Blokir Web Porn','Global rules':'Aturan global',
	'Whitelist (one domain per line)':'Whitelist (satu domain per baris)',
	'Blocklist (one domain per line)':'Blocklist (satu domain per baris)',
	'Device name':'Nama perangkat','Filtered':'Terfilter','Free':'Bebas','Device':'Perangkat','Name':'Nama',
	'Fixed IP (static DHCP lease)':'IP tetap (lease DHCP statis)','Blocked categories':'Kategori diblokir',
	'Remove device':'Hapus perangkat','Added':'Sudah ditambahkan','Add':'Tambah','no name':'tanpa nama',
	'Detected LAN clients':'Client LAN terdeteksi','Detect again':'Deteksi ulang','Add manually':'Tambah manual','Delete':'Hapus',
	'Client deleted. It will reappear if it becomes active again.':'Client dihapus. Muncul lagi kalau aktif kembali.',
	'Save control & devices':'Simpan kontrol & perangkat','Save game performance':'Simpan performa game',
	'New account':'Akun baru','Create account':'Buat akun','VPN Account Editor':'Editor Akun VPN',
	'Save Account':'Simpan Akun','Delete account':'Hapus akun','Proxy Groups':'Grup Proxy',
	'Save Proxy Groups':'Simpan Grup Proxy','Profile name':'Nama profil','New profile':'Profil baru',
	'Create profile':'Buat profil','Profile Editor':'Editor Profil','Save Profile':'Simpan Profil',
	'Rename':'Ganti nama','Delete profile':'Hapus profil','Unmodified':'Tidak diubah','Outbound Interface':'Interface Keluar',
	'wired':'kabel','Parental Rules':'Rule Parental','hours':'jam','Saving settings…':'Menyimpan Setting…',
	'Settings saved.':'Setting tersimpan.','Settings applied.':'Setting ter-apply.',
	'Total lines':'Total baris','Blocked (REJECT)':'Terblokir (REJECT)','Search loaded log…':'Cari di log…',
	'All':'Semua','Blocked':'Terblokir','Allowed':'Diizinkan','No matching lines.':'Tidak ada baris yang cocok.',
	'Log is empty.':'Log masih kosong.','Service log is empty.':'Log Service masih kosong.',
	'Live log is empty.':'Log Berjalan masih kosong.','Load older':'Muat lebih lama','Clear log':'Bersihkan log',
	'Service Log':'Log Service','Live Log':'Log Berjalan','Profile Log':'Log Profil','Profile log is empty.':'Log Profil masih kosong.','Save, Apply and Test Profile history.':'Riwayat Save, Apply dan Tes Profil.','Actions and results.':'Perintah dan hasilnya.',
	'Queries and blocked requests.':'Query dan request terblokir.','Saved':'Tersimpan','Done.':'Berhasil.',
	'Tunnel is running.':'Tunnel berjalan.','Tunnel not running. See Service Log.':'Tunnel tidak jalan. Lihat Log Service.',
	'Direct only':'DIRECT saja','VPN account (Proxy tab)':'Akun VPN (tab Proxy)',
	'Proxy via modem, Wi-Fi direct':'Proxy lewat modem, Wi-Fi direct','Example':'Contoh',
	'Language':'Bahasa','Setting':'Pengaturan','Theme':'Tema','Color Theme':'Tema Warna','Appearance':'Tampilan','Banner Background':'Background Banner','Your own image':'Gambar sendiri','No banner':'Tanpa banner','Preview':'Pratinjau','Only changes the look of this page.':'Hanya mengubah tampilan halaman ini.','Remove own image':'Hapus gambar sendiri',
	'Choose Profile':'Pilih Profil','Enable starts the selected profile. Disable stops it.':'Enable menjalankan profil terpilih. Disable menghentikannya.',
	'Enabling profile…':'Mengaktifkan profil…','Disabling profile…':'Menonaktifkan profil…',
	'Backend not responding. Refresh the page, or run /etc/init.d/rpcd restart in the terminal.':'Backend tidak merespons. Refresh halaman, atau jalankan /etc/init.d/rpcd restart di terminal.',
	'Example device':'Contoh perangkat','Profile test failed:':'Tes Profil gagal:',
	'Control saved.':'Kontrol tersimpan.','Devices saved.':'Perangkat tersimpan.',
	'Live log cleared.':'Log Berjalan dibersihkan.','General':'Umum',
	'Controller':'Kontroler','Inbound':'Inbound',
	'Details':'Detail',
};
var DZ_ID_KEYS = Object.keys(DZ_ID).sort(function(a,b){ return b.length - a.length; });
function dzTr(s) {
	if (DZ_LANG !== 'id' || typeof s !== 'string') return s;
	var out = s;
	for (var i = 0; i < DZ_ID_KEYS.length; i++)
		out = out.split(DZ_ID_KEYS[i]).join(DZ_ID[DZ_ID_KEYS[i]]);
	return out;
}
function dzTranslate(root) {
	if (DZ_LANG !== 'id' || !root) return;
	var walk = function(node) {
		if (!node) return;
		if (node.nodeType === 3) { var v = dzTr(node.nodeValue); if (v !== node.nodeValue) node.nodeValue = v; return; }
		if (node.nodeType !== 1) return;
		[ 'placeholder', 'title' ].forEach(function(a) {
			var v = node.getAttribute && node.getAttribute(a);
			if (v) node.setAttribute(a, dzTr(v));
		});
		for (var c = node.firstChild; c; c = c.nextSibling) walk(c);
	};
	walk(root);
}

/* Color themes (1.56.0-r1): DzaTunnel carries its own colors.
   The OpenWrt/LuCI theme cannot recolor this page: every surface,
   text and input color below comes from these variables. */
var DZ_THEMES = [ 'ocean', 'emerald', 'sunset', 'violet', 'rose', 'amber', 'teal', 'midnight', 'light' ];
function dzApplyTheme(root, name) {
	if (!root) return;
	if (DZ_THEMES.indexOf(name) < 0) name = 'ocean';
	root.setAttribute('data-dz-theme', name);
}

/* Pictured banner backgrounds (1.56.0-r1): many built-in scenes
   drawn with CSS gradients (no heavy assets), plus the user's own
   uploaded image. Applied as the page + header background, always
   with DzaTunnel's own colors on top, so the OpenWrt/LuCI theme
   cannot change it. Appearance only; no rule reads these values. */
var DZ_BANNERS = [
	[ 'none', 'No banner', '🚫', '' ],
	[ 'ocean', 'Ocean', '🌊', 'linear-gradient(180deg,#38bdf8 0%,#0284c7 45%,#0c4a6e 100%)' ],
	[ 'night-sky', 'Night Sky', '🌙', 'radial-gradient(circle at 82% 22%,#fef9c3 0 6%,transparent 7%),linear-gradient(180deg,#0f172a,#1e3a8a 60%,#312e81)' ],
	[ 'forest', 'Forest', '🌲', 'linear-gradient(180deg,#bbf7d0 0%,#22c55e 35%,#14532d 100%)' ],
	[ 'sunset', 'Sunset', '🌇', 'radial-gradient(circle at 50% 72%,#fde68a 0 12%,transparent 13%),linear-gradient(180deg,#7c2d12,#ea580c 55%,#f59e0b)' ],
	[ 'christmas', 'Christmas', '🎄', 'radial-gradient(circle at 15% 30%,#fff 0 2%,transparent 3%),radial-gradient(circle at 70% 20%,#fff 0 2%,transparent 3%),linear-gradient(180deg,#052e16,#166534 60%,#052e16)' ],
	[ 'new-year', 'Happy New Year', '🎆', 'radial-gradient(circle at 25% 35%,#f0abfc 0 3%,transparent 8%),radial-gradient(circle at 75% 25%,#67e8f9 0 3%,transparent 8%),linear-gradient(180deg,#020617,#4c1d95)' ],
	[ 'aurora', 'Aurora', '🌌', 'linear-gradient(115deg,#022c22,#0f766e 35%,#22c55e 55%,#0ea5e9 80%,#1e1b4b)' ],
	[ 'galaxy', 'Galaxy', '🪐', 'radial-gradient(circle at 68% 40%,#c084fc 0 8%,transparent 20%),linear-gradient(160deg,#020617,#312e81 55%,#701a75)' ],
	[ 'sakura', 'Sakura', '🌸', 'radial-gradient(circle at 20% 30%,#fbcfe8 0 5%,transparent 10%),radial-gradient(circle at 80% 55%,#f9a8d4 0 5%,transparent 10%),linear-gradient(180deg,#fdf2f8,#f9a8d4 60%,#db2777)' ],
	[ 'desert', 'Desert', '🏜️', 'radial-gradient(circle at 80% 25%,#fef3c7 0 9%,transparent 10%),linear-gradient(180deg,#fde68a,#f59e0b 55%,#92400e)' ],
	[ 'volcano', 'Volcano', '🌋', 'linear-gradient(180deg,#1c1917 55%,#7f1d1d 80%,#ea580c)' ],
	[ 'rainbow', 'Rainbow', '🌈', 'linear-gradient(90deg,#ef4444,#f97316,#eab308,#22c55e,#0ea5e9,#7c3aed,#db2777)' ],
	[ 'beach', 'Beach', '🏖️', 'linear-gradient(180deg,#7dd3fc 0 55%,#fef3c7 56% 78%,#38bdf8 79%)' ],
	[ 'mountain', 'Mountain', '⛰️', 'linear-gradient(160deg,#e0f2fe 0%,#64748b 55%,#1e293b 100%)' ],
	[ 'city', 'City Night', '🌃', 'linear-gradient(180deg,#0f172a 55%,#334155 56%,#f59e0b 130%)' ],
	[ 'neon', 'Neon', '💜', 'linear-gradient(120deg,#111827,#7c3aed 45%,#db2777 75%,#06b6d4)' ],
	[ 'coffee', 'Coffee', '☕', 'linear-gradient(160deg,#fef3c7,#d97706 45%,#451a03)' ]
];
function dzBannerCss(name, customData) {
	if (name === 'custom')
		return /^data:image\/(png|jpeg|webp);base64,[A-Za-z0-9+/=]+$/.test(customData || '')
			? 'url("' + customData + '")' : '';
	for (var i = 0; i < DZ_BANNERS.length; i++)
		if (DZ_BANNERS[i][0] === name) return DZ_BANNERS[i][3];
	return DZ_BANNERS[1][3];
}
function dzApplyBanner(root, name, customData) {
	if (!root) return;
	var css = dzBannerCss(name, customData);
	var head = root.querySelector ? root.querySelector('.dz-head') : null;
	if (!css) {
		root.style.removeProperty('background-image');
		if (head) head.style.removeProperty('background-image');
		return;
	}
	root.style.setProperty('background-image',
		'linear-gradient(160deg,var(--dz-bg1),var(--dz-bg2)),' + css, 'important');
	root.style.setProperty('background-size', 'cover', 'important');
	root.style.setProperty('background-position', 'center', 'important');
	if (head) {
		head.style.setProperty('background-image',
			'linear-gradient(120deg,rgba(2,6,23,.25),rgba(2,6,23,.55)),' + css, 'important');
		head.style.setProperty('background-size', 'cover', 'important');
		head.style.setProperty('background-position', 'center', 'important');
	}
}

var CSS = [
'@keyframes dz-in{from{opacity:0;transform:translateY(10px) scale(.99)}to{opacity:1;transform:none}}',
'@keyframes dz-pulse{0%,100%{box-shadow:0 0 0 0 rgba(22,163,74,.45)}50%{box-shadow:0 0 0 6px rgba(22,163,74,0)}}',
'@keyframes dz-pop{0%{transform:scale(.6)}60%{transform:scale(1.25)}100%{transform:scale(1)}}',
'@keyframes dz-shine{from{background-position:0% 50%}to{background-position:200% 50%}}',
'.dz-root{font-size:13px;line-height:1.4}.dz-root h2{font-size:15px;font-weight:700}.dz-root h3{font-size:13px;font-weight:700;margin:0 0 6px}.dz-root h4{font-size:13px;margin:8px 0 4px}.dz-head{background:linear-gradient(120deg,#1e3a8a,#2563eb,#7c3aed,#db2777);background-size:200% 200%;animation:dz-shine 9s ease-in-out infinite alternate;color:#fff;border-radius:12px;padding:10px 12px;margin-bottom:8px;box-shadow:0 8px 24px rgba(37,99,235,.35)}',
'.dz-head h2{margin:0;color:#fff;overflow-wrap:anywhere}.dz-headsub{opacity:.9;overflow-wrap:anywhere}',
'.dz-badges{display:flex;flex-wrap:wrap;gap:4px;margin:6px 0 0}',
'.dz-badge{border-radius:999px;padding:3px 9px;font-size:11px;font-weight:800;color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.45);background:linear-gradient(120deg,#64748b,#475569)}',
'.dz-badge.ok{background:linear-gradient(120deg,#4ade80,#16a34a);box-shadow:0 2px 10px rgba(34,197,94,.55);animation:dz-pulse 2.4s infinite}',
'.dz-badge.warn{background:linear-gradient(120deg,#f59e0b,#d97706)}',
'.dz-badge.bad{background:linear-gradient(120deg,#f43f5e,#be123c)}',
'.dz-tabs{display:flex;flex-wrap:wrap;gap:4px;margin:6px 0}',
'.dz-tab{border:2px solid var(--c,#2563eb);background:rgba(128,128,128,.06);border-radius:999px;padding:4px 10px;cursor:pointer;color:inherit;font-weight:600;font-size:12px;transition:all .2s;white-space:normal}',
'.dz-tab:hover{transform:translateY(-2px);box-shadow:0 6px 14px rgba(0,0,0,.18)}',
'.dz-tab.on{background:var(--c,#2563eb);color:#fff;font-weight:800;box-shadow:0 6px 16px rgba(0,0,0,.25)}',
'.dz-card{border:1px solid rgba(128,128,128,.35);background:rgba(128,128,128,.06);border-radius:8px;padding:6px 8px;margin:7px 0;animation:dz-in .35s ease both;box-sizing:border-box;overflow-wrap:anywhere}',
'.dz-card h3{margin-top:0;overflow-wrap:anywhere}',
'.dz-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:5px}',
'.dz-grid .dz-card{margin:0}',
'.dz-stat{border-top:3px solid var(--c);background:linear-gradient(160deg,rgba(128,128,128,.05),transparent 55%);transition:transform .2s,box-shadow .2s;position:relative;overflow:hidden}',
'.dz-stat:hover{box-shadow:0 6px 16px rgba(0,0,0,.15)}',
'.dz-big{font-size:12px;font-weight:600;line-height:1.3;color:var(--c);overflow-wrap:anywhere}',
'.dz-biglabel{font-size:10px;opacity:.7;font-weight:600;text-transform:uppercase;letter-spacing:.03em;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;overflow-wrap:anywhere}',
'.dz-muted{opacity:.78;font-size:12px;margin:4px 0;overflow-wrap:anywhere}',
'.dz-btn{border:0;border-radius:999px;padding:6px 12px;margin:4px 6px 4px 0;font-size:12px;cursor:pointer;font-weight:800;color:#fff;background:linear-gradient(120deg,var(--c,#2563eb),var(--c2,#7c3aed));box-shadow:0 6px 16px rgba(0,0,0,.22);transition:all .2s;white-space:normal}',
'.dz-btn:hover{transform:translateY(-2px) scale(1.02)}.dz-btn:active{transform:scale(.96)}',
'.dz-btn.ghost{background:rgba(128,128,128,.14);color:inherit;border:2px solid var(--c,#64748b);box-shadow:none}',
'.dz-toggle{display:flex;justify-content:space-between;align-items:center;gap:10px;border:2px solid rgba(128,128,128,.35);border-radius:10px;padding:7px 9px;margin:5px 0;cursor:pointer;background:rgba(128,128,128,.05);transition:all .2s;box-sizing:border-box;width:100%;text-align:left;color:inherit;font-size:13px}',
'.dz-toggle.on{border-color:var(--c);box-shadow:inset 5px 0 0 var(--c),0 4px 14px rgba(0,0,0,.15)}',
'.dz-pill{border-radius:999px;padding:2px 9px;font-size:11px;font-weight:800;color:rgba(148,163,184,.95);background:rgba(100,116,139,.22);flex:none}',
'.dz-toggle.on .dz-pill{background:linear-gradient(120deg,var(--c),#22c55e);color:#fff;animation:dz-pop .3s ease}',
'.dz-chip{border:1px solid rgba(128,128,128,.4);border-radius:999px;padding:3px 8px;margin:2px 4px 2px 0;font-size:12px;cursor:pointer;background:transparent;color:inherit;font-weight:600;transition:all .18s;white-space:normal}',
'.dz-chip.on{background:linear-gradient(120deg,var(--c,#2563eb),#22c55e);color:#fff;border-color:transparent;box-shadow:0 4px 12px rgba(0,0,0,.2)}',
'.dz-profiles{display:block;max-height:240px;overflow-y:auto;border:1px solid rgba(128,128,128,.35);border-radius:10px;padding:4px;background:rgba(128,128,128,.04)}',
'.dz-profile{display:flex;align-items:center;gap:8px;width:100%;text-align:left;border:0;border-left:4px solid var(--c);border-bottom:1px solid rgba(128,128,128,.18);border-radius:6px;padding:7px 9px;font-size:13px;cursor:pointer;background:transparent;color:inherit;transition:background .15s;box-sizing:border-box}',
'.dz-profile:hover{background:rgba(128,128,128,.12)}',
'.dz-profile.on{background:linear-gradient(90deg,var(--c),rgba(128,128,128,.08));color:#fff;font-weight:800}.dz-profile.on .dz-muted{color:#fff;opacity:.92}.dz-profile .dz-check{flex:none;font-weight:900}',
'.dz-card input,.dz-card select,.dz-card textarea{width:100%;margin:2px 0 5px;box-sizing:border-box;border-radius:7px;padding:5px 7px;min-width:0;font-size:13px}.dz-card label{font-size:11px;font-weight:700;opacity:.8}.dz-client{display:flex;align-items:center;gap:8px;padding:5px 2px;border-bottom:1px solid rgba(128,128,128,.18);flex-wrap:wrap}.dz-clientinfo{flex:1;min-width:170px;overflow-wrap:anywhere}.dz-clientinfo b{font-size:13px}.dz-clientinfo span{display:block;font-size:11px;opacity:.75;font-family:monospace}',
'.dz-traffic{display:flex;align-items:center;gap:7px;flex:none}.dz-traffic canvas{width:96px;height:28px;border:1px solid rgba(128,128,128,.3);border-radius:6px;background:rgba(128,128,128,.06)}.dz-traffic.big canvas{width:220px;max-width:70vw;height:48px}.dz-rates{font-size:11px;font-weight:800;white-space:nowrap}.dz-rates .dn{color:#2563eb}.dz-rates .up{color:#db2777}.dz-tdetail{font-size:11px;opacity:.85;margin-top:3px;overflow-wrap:anywhere}',
'.dz-row{display:grid;grid-template-columns:minmax(150px,38%) minmax(0,1fr);align-items:center;column-gap:14px;margin:0;padding:5px 2px;border-bottom:1px solid rgba(128,128,128,.14);box-sizing:border-box}',
'.dz-row:last-child{border-bottom:0}.dz-row>label{text-align:right;font-size:13px;font-weight:600;opacity:.92;overflow-wrap:anywhere;line-height:1.3}',
'.dz-row input,.dz-row select,.dz-row textarea{width:100%;min-width:0;margin:0;min-height:32px;box-sizing:border-box}',
'.dz-row input[type=checkbox]{width:18px;height:18px;min-height:0;justify-self:start;margin:0}',
'.dz-passrow{display:flex;gap:6px;align-items:stretch;min-width:0}.dz-passrow input{flex:1;min-width:0}.dz-passrow button{flex:none;margin:0;min-height:32px;padding:4px 10px}',
'.dz-fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:8px 14px;margin:6px 0}.dz-fields>div{min-width:0}.dz-fields label{display:block;margin-bottom:3px}.dz-fields input,.dz-fields select{width:100%;margin:0;min-height:32px}',
'.dz-savebar{display:flex;justify-content:flex-end;gap:0;margin:10px 0;flex-wrap:wrap}.dz-savebar button{border:1px solid #1d4ed8;background:#2563eb;color:#fff;padding:7px 16px;font-size:13px;font-weight:700;cursor:pointer;border-radius:4px;margin-left:8px}.dz-savebar button:hover{background:#1d4ed8}.dz-savebar .dz-apply{border-radius:4px 0 0 4px;margin-left:0}.dz-savebar .dz-applydrop{border-radius:0 4px 4px 0;margin-left:0;padding:7px 8px;border-left:1px solid rgba(255,255,255,.45)}.dz-savebar .dz-savebtn,.dz-savebar .dz-resetbtn{background:#f8fafc;color:#334155;border-color:#cbd5e1}.dz-savebar .dz-savebtn:hover,.dz-savebar .dz-resetbtn:hover{background:#e2e8f0}',
'.dz-editor{font-family:monospace;white-space:pre;overflow:auto;min-height:55vh}',
'.dz-logrow{display:flex;align-items:center;gap:7px;padding:4px 2px;border-bottom:1px solid rgba(128,128,128,.2);flex-wrap:wrap}',
'.dz-logrow:hover{background:rgba(128,128,128,.08)}',
'.dz-logbadge{border-radius:999px;padding:3px 11px;font-size:12px;font-weight:800;color:#fff;flex:none}',
'.dz-logbadge.block{background:linear-gradient(120deg,#f43f5e,#be123c)}',
'.dz-logbadge.allow{background:linear-gradient(120deg,#4ade80,#16a34a)}',
'.dz-logbadge.other{background:linear-gradient(120deg,#64748b,#475569)}',
'.dz-logtext{font-family:monospace;font-size:11px;overflow-wrap:anywhere;min-width:0;flex:1}',
'.dz-logbox{max-height:60vh;overflow-y:auto}',
'.dz-term{background:#0b1220;color:#a7f3d0;border:1px solid #1e293b;border-radius:10px;padding:8px 10px;margin:10px 0 4px;font-family:monospace;font-size:11px;line-height:1.55;max-height:150px;overflow-y:auto;white-space:pre-wrap;overflow-wrap:anywhere}',
'.dz-term .dz-termhead{color:#7dd3fc;font-weight:800}',
'.dz-term .err{color:#fda4af}.dz-term .ok{color:#86efac}.dz-term .run{color:#fde68a}',
'.dz-btn.busy,.dz-savebar button.busy{opacity:.75;pointer-events:none}',
'.dz-btn.busy::before,.dz-savebar button.busy::before{content:"";display:inline-block;width:11px;height:11px;margin-right:7px;vertical-align:-2px;border-radius:50%;border:3px solid rgba(255,255,255,.35);border-top-color:#fff;animation:dz-spin .7s linear infinite}',
'.dz-btn.done,.dz-savebar button.done{outline:3px solid rgba(34,197,94,.65);outline-offset:1px}',
'.dz-error{border:1px solid #e11d48;background:rgba(225,29,72,.1);border-radius:10px;padding:8px;margin:7px 0;font-size:12px;font-weight:700;overflow-wrap:anywhere}',
'@keyframes dz-spin{to{transform:rotate(360deg)}}',
'@keyframes dz-loadbar{0%{left:-40%;width:40%}50%{left:30%;width:55%}100%{left:100%;width:40%}}',
'@keyframes dz-rainbow{0%{background-position:0% 50%}50%{background-position:100% 50%}100%{background-position:0% 50%}}',
'.dz-applying{position:fixed;inset:0;z-index:9999;background:rgba(2,6,23,.45);display:flex;align-items:center;justify-content:center}.dz-applyingbox{background:#1e293b;color:#f8fafc;border-radius:10px;padding:18px 26px;font-size:15px;font-weight:600;box-shadow:0 12px 40px rgba(0,0,0,.45);display:flex;align-items:center;gap:12px}.dz-applyingbox::before{content:"";width:20px;height:20px;border-radius:50%;border:3px solid rgba(248,250,252,.25);border-top-color:#38bdf8;animation:dz-spin .8s linear infinite}',
'.dz-loading{position:relative;overflow:hidden;border:2px solid transparent;background:linear-gradient(rgba(37,99,235,.12),rgba(124,58,237,.12)) padding-box,linear-gradient(120deg,#2563eb,#7c3aed,#db2777,#f59e0b,#22c55e) border-box;background-size:100% 100%,300% 300%;animation:dz-rainbow 2.2s ease infinite}',
'.dz-loading::before{content:"";display:inline-block;width:13px;height:13px;margin-right:8px;vertical-align:-2px;border-radius:50%;border:3px solid rgba(37,99,235,.25);border-top-color:#db2777;border-right-color:#f59e0b;animation:dz-spin .7s linear infinite}',
'.dz-loading::after{content:"";position:absolute;bottom:0;height:4px;border-radius:4px;background:linear-gradient(90deg,#2563eb,#7c3aed,#db2777,#f59e0b,#22c55e);animation:dz-loadbar 1.3s ease-in-out infinite}',
'.dz-card{transition:transform .25s ease,box-shadow .25s ease}.dz-card:hover{box-shadow:0 10px 26px rgba(37,99,235,.18)}',
'.dz-tab.on{background:linear-gradient(120deg,var(--c,#2563eb),#7c3aed);background-size:180% 180%;animation:dz-rainbow 5s ease infinite}',
'.dz-btn{background-size:180% 180%}.dz-btn:hover{background-position:90% 50%}',
'.dz-savebar button{transition:all .2s ease}.dz-savebar button:hover{transform:translateY(-2px);box-shadow:0 8px 18px rgba(37,99,235,.35)}.dz-savebar button:active{transform:scale(.96)}',
'.dz-toggle:hover{transform:translateX(3px)}.dz-chip:hover{transform:translateY(-2px) scale(1.04)}.dz-profile{transition:all .2s ease}.dz-profile:hover{transform:translateX(4px)}',
'.dz-root{max-width:1100px;margin:0 auto;padding:2px}',
'.dz-head{border-radius:16px;padding:14px}',
'.dz-tabs{position:static;flex-wrap:nowrap;overflow-x:auto;padding:6px 2px;scrollbar-width:none;-webkit-overflow-scrolling:touch}',
'.dz-tabs::-webkit-scrollbar{display:none}',
'.dz-tab{flex:none;min-height:40px;padding:7px 14px;border-radius:999px}',
'.dz-card{border-radius:14px;padding:10px 12px;border-top:4px solid var(--c,#2563eb);contain:layout style}',
'.dz-btn{min-height:42px;padding:8px 16px;border-radius:999px;touch-action:manipulation}',
'.dz-chip{min-height:38px;padding:7px 12px;touch-action:manipulation}',
'.dz-toggle{min-height:48px;border-radius:14px;touch-action:manipulation}',
'.dz-card input,.dz-card select,.dz-card textarea{min-height:40px;border-radius:10px;padding:7px 9px}',
'.dz-row input,.dz-row select{min-height:40px}',
'.dz-savebar button{min-height:44px;border-radius:10px;touch-action:manipulation}',
'.dz-savebar .dz-apply{border-radius:10px 0 0 10px}.dz-savebar .dz-applydrop{border-radius:0 10px 10px 0}',
'.dz-stat{border-radius:14px}',
'.dz-term{border-radius:14px}',
'.dz-core{display:grid;grid-template-columns:minmax(90px,1fr) minmax(90px,1fr) minmax(120px,1.3fr) minmax(340px,2.6fr);gap:8px;align-items:end;border:1px solid rgba(128,128,128,.4);border-radius:10px;padding:8px;margin:7px 0;background:rgba(128,128,128,.05);box-sizing:border-box}',
'.dz-corecell{min-width:0}.dz-corelabel{font-size:12px;font-weight:700;text-align:center;margin-bottom:5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
'.dz-coreval{background:rgba(0,0,0,.28);border:1px solid rgba(128,128,128,.35);border-radius:4px;padding:7px 9px;min-height:36px;box-sizing:border-box;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
'.dz-coreval.status{font-style:italic}.dz-coreval.running{color:#4ade80}.dz-coreval.stopped{color:#fda4af}',
'.dz-corebtns{display:flex;flex-wrap:wrap;gap:6px;align-items:center}.dz-corebtns .dz-btn{flex:1 1 auto;margin:0;min-height:36px;padding:7px 10px;border-radius:4px;font-size:11px;letter-spacing:.02em;white-space:nowrap}',
'@media (max-width:900px){.dz-core{grid-template-columns:repeat(3,minmax(0,1fr))}.dz-corebtns{grid-column:1/-1}.dz-corebtns .dz-btn{flex:1 1 40%}}',
'@media (max-width:700px){.dz-root{font-size:13px;padding:0}.dz-head{border-radius:14px;padding:12px}.dz-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:6px}.dz-big{font-size:12px}.dz-biglabel{white-space:normal}.dz-fields{grid-template-columns:1fr}.dz-row{grid-template-columns:1fr;row-gap:3px;padding:6px 2px}.dz-row>label{text-align:left}.dz-row input[type=checkbox]{justify-self:start;width:22px;height:22px}.dz-profiles{max-height:200px}.dz-editor{min-height:42vh;font-size:12px}.dz-savebar{position:sticky;bottom:0;z-index:20;background:rgba(15,23,42,.08);backdrop-filter:blur(6px);padding:6px;border-radius:14px;justify-content:stretch}.dz-savebar button{flex:1;margin-left:6px;padding:9px 6px}.dz-savebar .dz-apply{flex:2;margin-left:0}.dz-savebar .dz-applydrop{flex:0 0 40px;margin-left:0}.dz-btn{margin:4px 4px 4px 0}.dz-clientinfo{min-width:0}}',
'@media (max-width:380px){.dz-grid{grid-template-columns:1fr 1fr}.dz-tab{padding:6px 10px;font-size:11px}}',
'.dz-root{--dz-bg1:#0b1e3a;--dz-bg2:#10294d;--dz-surface:#12294d;--dz-surface2:#0e2140;--dz-input:#0a1a33;--dz-text:#e8f1ff;--dz-muted:#a9bede;--dz-border:#2b4a7a;--dz-a1:#1e3a8a;--dz-a2:#2563eb;--dz-a3:#db2777;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="emerald"]{--dz-bg1:#06231a;--dz-bg2:#0a3524;--dz-surface:#0d3b29;--dz-surface2:#092e20;--dz-input:#06231a;--dz-text:#e6fff3;--dz-muted:#9fd8bb;--dz-border:#1d6a4a;--dz-a1:#065f46;--dz-a2:#059669;--dz-a3:#84cc16;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="sunset"]{--dz-bg1:#2b1005;--dz-bg2:#451a03;--dz-surface:#4a2408;--dz-surface2:#3a1c06;--dz-input:#2b1005;--dz-text:#fff3e6;--dz-muted:#f2c49b;--dz-border:#8a4b16;--dz-a1:#9a3412;--dz-a2:#ea580c;--dz-a3:#db2777;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="violet"]{--dz-bg1:#1e1033;--dz-bg2:#2e1065;--dz-surface:#2a1a4d;--dz-surface2:#21123f;--dz-input:#180b30;--dz-text:#f1eaff;--dz-muted:#c4b5fd;--dz-border:#5b3a9e;--dz-a1:#4c1d95;--dz-a2:#7c3aed;--dz-a3:#db2777;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="rose"]{--dz-bg1:#2b0a18;--dz-bg2:#4c0519;--dz-surface:#451228;--dz-surface2:#380d20;--dz-input:#2b0a18;--dz-text:#ffeef5;--dz-muted:#f9a8c9;--dz-border:#8a2b52;--dz-a1:#881337;--dz-a2:#e11d48;--dz-a3:#f97316;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="amber"]{--dz-bg1:#241a02;--dz-bg2:#3a2a05;--dz-surface:#3d2f0a;--dz-surface2:#2f2407;--dz-input:#241a02;--dz-text:#fff8e1;--dz-muted:#ecd28a;--dz-border:#8a6d1d;--dz-a1:#92400e;--dz-a2:#d97706;--dz-a3:#eab308;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="teal"]{--dz-bg1:#04202b;--dz-bg2:#083344;--dz-surface:#0a3648;--dz-surface2:#072b3a;--dz-input:#04202b;--dz-text:#e6fbff;--dz-muted:#9fd8e8;--dz-border:#166a85;--dz-a1:#155e75;--dz-a2:#0891b2;--dz-a3:#22c55e;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="midnight"]{--dz-bg1:#05070d;--dz-bg2:#0b0f1a;--dz-surface:#111827;--dz-surface2:#0b1220;--dz-input:#05070d;--dz-text:#e5e7eb;--dz-muted:#9ca3af;--dz-border:#374151;--dz-a1:#111827;--dz-a2:#334155;--dz-a3:#0ea5e9;--dz-ok:#4ade80;--dz-bad:#fda4af;color-scheme:dark}',
'.dz-root[data-dz-theme="light"]{--dz-bg1:#eef4ff;--dz-bg2:#e0ecff;--dz-surface:#ffffff;--dz-surface2:#f1f6ff;--dz-input:#ffffff;--dz-text:#17233b;--dz-muted:#52627d;--dz-border:#b9cbe8;--dz-a1:#2563eb;--dz-a2:#2563eb;--dz-a3:#db2777;--dz-ok:#15803d;--dz-bad:#be123c;color-scheme:light}',
'.dz-root{background:linear-gradient(160deg,var(--dz-bg1),var(--dz-bg2))!important;color:var(--dz-text)!important;border-radius:16px;padding:10px;box-sizing:border-box}',
'.dz-root h2,.dz-root h3,.dz-root h4,.dz-root label{color:var(--dz-text)!important}',
'.dz-head{background:linear-gradient(120deg,var(--dz-a1),var(--dz-a2),var(--dz-a3))!important;color:#fff!important}',
'.dz-head h2{color:#fff!important}',
'.dz-card{background:var(--dz-surface)!important;color:var(--dz-text)!important;border-color:var(--dz-border)!important}',
'.dz-muted{color:var(--dz-muted)!important;opacity:1!important}',
'.dz-root input,.dz-root select,.dz-root textarea{background:var(--dz-input)!important;color:var(--dz-text)!important;border:1px solid var(--dz-border)!important}',
'.dz-root input::placeholder,.dz-root textarea::placeholder{color:var(--dz-muted)!important;opacity:1}',
'.dz-tab{background:var(--dz-surface2)!important;color:var(--dz-text)!important}',
'.dz-tab.on{background:linear-gradient(120deg,var(--dz-a2),var(--dz-a3))!important;color:#fff!important;border-color:transparent!important}',
'.dz-toggle,.dz-chip,.dz-profile{color:var(--dz-text)!important;background:var(--dz-surface2)!important}',
'.dz-toggle.on{background:var(--dz-surface)!important}',
'.dz-chip{opacity:.68}',
'.dz-chip.on{opacity:1;background:linear-gradient(120deg,transparent,rgba(0,0,0,.5)),var(--c,#2563eb)!important;color:#fff!important;border:2px solid #fff!important;box-shadow:0 0 0 2px var(--c,#2563eb),0 8px 20px rgba(0,0,0,.45)!important;font-weight:900;text-shadow:0 1px 3px rgba(0,0,0,.55)}',
'.dz-chip.on::before{content:"✓ "}',
'.dz-profile.on{background:linear-gradient(90deg,var(--c),rgba(0,0,0,.45))!important;color:#fff!important;font-weight:900}',
'.dz-btn.ghost{color:var(--dz-text)!important;background:var(--dz-surface2)!important}',
'.dz-core{background:var(--dz-surface2)!important;border-color:var(--dz-border)!important;color:var(--dz-text)!important}',
'.dz-coreval{background:var(--dz-input)!important;border-color:var(--dz-border)!important;color:var(--dz-text)!important}',
'.dz-coreval.running{color:var(--dz-ok)!important}.dz-coreval.stopped{color:var(--dz-bad)!important}',
'.dz-profiles{background:var(--dz-surface2)!important;border-color:var(--dz-border)!important}',
'.dz-savebar button{background:var(--dz-a2)!important;color:#fff!important;border-color:var(--dz-a2)!important}',
'.dz-savebar .dz-savebtn,.dz-savebar .dz-resetbtn{background:var(--dz-surface2)!important;color:var(--dz-text)!important;border-color:var(--dz-border)!important}',
'.dz-error{color:var(--dz-text)!important}',
'.dz-client,.dz-logrow,.dz-row{border-color:var(--dz-border)!important}',
'.dz-traffic canvas{background:var(--dz-input)!important;border-color:var(--dz-border)!important}',
'.dz-root a{color:var(--dz-a2)!important}',
'@media (max-width:700px){.dz-root{padding:6px}}',
'.dz-banners{display:grid;grid-template-columns:repeat(auto-fill,minmax(128px,1fr));gap:8px;margin:6px 0}',
'.dz-banner{border:2px solid var(--dz-border)!important;background:var(--dz-surface2)!important;color:var(--dz-text)!important;border-radius:12px;padding:5px;cursor:pointer;text-align:left;box-sizing:border-box;transition:all .2s}',
'.dz-banner:hover{transform:translateY(-2px)}',
'.dz-banner.on{border-color:var(--dz-a2)!important;box-shadow:0 0 0 3px var(--dz-a2)}',
'.dz-bannerthumb{height:54px;border-radius:8px;background-size:cover!important;background-position:center!important;display:flex;align-items:center;justify-content:center;font-size:22px;color:#fff;text-shadow:0 1px 4px rgba(0,0,0,.6)}',
'.dz-bannerlabel{font-size:12px;font-weight:700;margin-top:4px;overflow-wrap:anywhere}',
'.dz-preview{height:110px;border-radius:14px;background-size:cover!important;background-position:center!important;display:flex;flex-direction:column;justify-content:center;padding:12px;color:#fff;text-shadow:0 1px 5px rgba(0,0,0,.65);margin:8px 0;box-sizing:border-box}',
'.dz-preview b{font-size:20px}.dz-preview span{font-size:12px;opacity:.92}',
'/* 1.49.0-r1 UI overhaul: glass panels + side nav, look only */',
'.dz-root{max-width:1180px;border-radius:20px;padding:14px;box-shadow:0 24px 60px rgba(0,0,0,.35)}',
'.dz-head{display:flex;align-items:center;gap:14px;flex-wrap:wrap;border-radius:18px;padding:18px 20px;border:1px solid rgba(255,255,255,.22);box-shadow:0 18px 44px rgba(0,0,0,.35);min-height:96px;box-sizing:border-box}',
'.dz-logo{flex:none;width:58px;height:58px;border-radius:16px;display:flex;align-items:center;justify-content:center;font-size:34px;color:#fff;background:linear-gradient(145deg,rgba(255,255,255,.28),rgba(255,255,255,.06));border:1px solid rgba(255,255,255,.4);backdrop-filter:blur(6px)}',
'.dz-headtext{flex:1;min-width:200px}.dz-headtext h2{font-size:26px;letter-spacing:.01em;margin:0}',
'.dz-headsub{font-size:12px;margin-top:2px}',
'.dz-badges{flex:none;margin:0;justify-content:flex-end}',
'.dz-badge{background:rgba(2,6,23,.55)!important;border:1px solid rgba(255,255,255,.35);backdrop-filter:blur(6px);padding:5px 12px}',
'.dz-shell{display:grid;grid-template-columns:196px minmax(0,1fr);gap:14px;align-items:start;margin-top:12px}',
'.dz-main{min-width:0}',
'.dz-side{flex-direction:column;flex-wrap:nowrap;overflow:visible;gap:6px;padding:10px;border-radius:16px;background:var(--dz-surface2)!important;border:1px solid var(--dz-border);position:sticky;top:10px}',
'.dz-side .dz-tab{width:100%;text-align:left;border:0!important;border-radius:11px;padding:11px 13px;font-size:13px;background:transparent!important}',
'.dz-side .dz-tab:hover{transform:translateX(3px);background:var(--dz-surface)!important}',
'.dz-side .dz-tab.on{background:linear-gradient(120deg,var(--dz-a2),var(--dz-a3))!important;box-shadow:0 10px 24px rgba(0,0,0,.35)}',
'.dz-card{border-radius:16px;padding:14px 16px;border-top:0!important;border:1px solid var(--dz-border)!important;box-shadow:0 12px 30px rgba(0,0,0,.22);margin:0 0 12px}',
'.dz-card h3{font-size:14px;margin-bottom:8px}',
'.dz-grid{gap:10px}.dz-stat{border-radius:16px;padding:12px}',
'.dz-core{border-radius:16px;padding:12px;gap:10px}',
'.dz-coreval{border-radius:10px;padding:9px 11px}',
'.dz-toggle,.dz-chip,.dz-profile{border-radius:12px}',
'.dz-root input,.dz-root select,.dz-root textarea{border-radius:10px!important;padding:8px 10px}',
'.dz-root input:focus,.dz-root select:focus,.dz-root textarea:focus{outline:2px solid var(--dz-a2);outline-offset:1px}',
'.dz-savebar{position:sticky;bottom:10px;z-index:30;margin-top:14px;padding:10px;border-radius:16px;background:var(--dz-surface2)!important;border:1px solid var(--dz-border);box-shadow:0 16px 40px rgba(0,0,0,.35)}',
'.dz-term{border-radius:16px;padding:12px 14px}',
'.dz-banner{border-radius:14px;padding:6px}.dz-bannerthumb{height:64px;border-radius:10px}',
'.dz-preview{height:140px;border-radius:16px;padding:18px}.dz-preview b{font-size:24px}',
'@media (max-width:860px){.dz-shell{grid-template-columns:1fr}.dz-side{flex-direction:row;overflow-x:auto;position:static;padding:8px}.dz-side .dz-tab{width:auto;flex:none;text-align:center}.dz-head{min-height:0;padding:14px}.dz-logo{width:46px;height:46px;font-size:26px}.dz-headtext h2{font-size:21px}.dz-badges{justify-content:flex-start}}',
'@media (prefers-reduced-motion:reduce){.dz-card,.dz-badge.ok,.dz-head,.dz-loading,.dz-loading::before,.dz-loading::after,.dz-tab.on{animation:none}}',
'/* 1.56.0-r1 mobile tidy + lighter UI, look only, rules unchanged */',
'.dz-root{width:100%;max-width:min(1180px,100%);overflow-x:hidden}',
'.dz-root *{box-sizing:border-box}',
'.dz-shell,.dz-main,.dz-card,.dz-head,.dz-headtext{min-width:0;max-width:100%}',
'.dz-root canvas,.dz-root img,.dz-root svg{max-width:100%}',
'.dz-logo{background:radial-gradient(circle at 32% 28%,rgba(255,255,255,.5),rgba(255,255,255,.08) 55%),linear-gradient(145deg,var(--dz-a2),var(--dz-a3));box-shadow:inset 0 1px 0 rgba(255,255,255,.55),0 10px 24px rgba(0,0,0,.35);padding:7px}',
'.dz-logo svg{width:100%;height:100%;display:block;filter:drop-shadow(0 2px 5px rgba(0,0,0,.45))}',
'.dz-tab,.dz-btn,.dz-chip,.dz-banner{transition:transform .16s ease,opacity .16s ease,background-color .16s ease}',
'.dz-side{scrollbar-width:none;-webkit-overflow-scrolling:touch;overscroll-behavior-x:contain;scroll-behavior:smooth}',
'.dz-side::-webkit-scrollbar{display:none}',
'@media (max-width:700px){.dz-root{padding:6px;border-radius:14px}.dz-head{flex-wrap:wrap;gap:10px;padding:12px;border-radius:14px}.dz-logo{width:48px;height:48px;border-radius:14px;padding:6px}.dz-headtext{flex:1 1 0;min-width:0}.dz-headtext h2{font-size:20px;line-height:1.15;overflow-wrap:anywhere}.dz-headsub{font-size:11px;line-height:1.45;overflow-wrap:anywhere}.dz-badges{flex:1 1 100%;order:3;flex-wrap:wrap;justify-content:flex-start;gap:5px}.dz-badge{flex:1 1 auto;text-align:center;white-space:normal;overflow-wrap:anywhere;font-size:10px;padding:4px 7px;backdrop-filter:none}.dz-logo{backdrop-filter:none}.dz-card{padding:11px 12px;border-radius:14px;box-shadow:0 6px 18px rgba(0,0,0,.18)}.dz-head{box-shadow:0 8px 22px rgba(0,0,0,.25)}.dz-side{gap:5px;padding:6px;border-radius:13px;scroll-snap-type:x proximity}.dz-side .dz-tab{flex:none;width:auto;padding:8px 12px;font-size:12px;scroll-snap-align:start}.dz-side .dz-tab:hover{transform:none}.dz-banner:hover{transform:none}.dz-grid{gap:7px}.dz-core{gap:7px;padding:9px}.dz-savebar{flex-wrap:wrap;gap:6px;bottom:6px;padding:7px}.dz-savebar button{margin-left:0}}',
'@media (max-width:380px){.dz-logo{width:42px;height:42px}.dz-headtext h2{font-size:18px}.dz-badge{font-size:9.5px}}'
].join('\n');

function el(tag, attrs, children) {
	if (attrs) { if (attrs.placeholder) attrs.placeholder = dzTr(attrs.placeholder); if (attrs.title) attrs.title = dzTr(attrs.title); }
	if (typeof children === 'string') children = dzTr(children);
	else if (Array.isArray(children)) children = children.map(function(c) { return typeof c === 'string' ? dzTr(c) : c; });
	var node = E(tag, attrs || {}, children || []);
	node.style.boxSizing = 'border-box';
	return node;
}
function card(title, body, color) {
	var c = el('div', { 'class': 'dz-card' });
	if (color) c.style.setProperty('--c', color);
	if (title) c.appendChild(el('h3', {}, title));
	if (body) c.appendChild(body);
	return c;
}
function note(text) { return el('p', { 'class': 'dz-muted' }, text); }
function dzBusy(b, work) {
	if (b.disabled) return;
	var old = b.textContent;
	b.disabled = true; b.classList.add('busy');
	dzTerm('⏳ ' + old.replace(/^[^A-Za-z]+/, '') + '…', 'run');
	var done = function(ok) {
		b.classList.remove('busy');
		if (ok) b.classList.add('done');
		window.setTimeout(function() { b.disabled = false; b.classList.remove('done'); }, ok ? 900 : 200);
	};
	var r;
	try { r = work(); } catch (e) { done(false); throw e; }
	if (r && typeof r.then === 'function') r.then(function() { done(true); }, function() { done(false); });
	else window.setTimeout(function() { done(true); }, 500);
}
function button(label, fn, color, ghost) {
	var b = el('button', { 'class': 'dz-btn' + (ghost ? ' ghost' : '') }, label);
	b.style.setProperty('--c', color || '#2563eb');
	b.addEventListener('click', function(ev) { ev.preventDefault(); dzBusy(b, fn); });
	return b;
}
function dzTerm(msg, cls) {
	var line = { t: new Date().toLocaleTimeString(), msg: dzTr(msg), cls: cls || '' };
	if (window.__dzTermAdd) window.__dzTermAdd(line);
	else (window.__dzTermQueue = window.__dzTermQueue || []).push(line);
}
function notify(result) {
	if (result && result.error)
		dzTerm('❌ ' + result.error + (result.detail ? ' — ' + result.detail : ''), 'err');
	else dzTerm('✅ ' + ((result && result.message) || 'Saved'), 'ok');
}
function lines(text) {
	return text.split(/\r?\n/).map(function(s) { return s.trim(); }).filter(Boolean);
}
function toggle(label, checked, color, onchange) {
	var state = !!checked;
	var pill = el('span', { 'class': 'dz-pill' }, state ? 'ON' : 'OFF');
	var b = el('button', { 'class': 'dz-toggle' + (state ? ' on' : '') }, [ el('span', {}, label), pill ]);
	b.style.setProperty('--c', color || '#22c55e');
	b.addEventListener('click', function(ev) {
		ev.preventDefault(); state = !state;
		b.className = 'dz-toggle' + (state ? ' on' : '');
		pill.textContent = state ? 'ON' : 'OFF';
		if (onchange) onchange(state);
	});
	return { wrap: b, get: function() { return state; },
		set: function(v) { state = !!v;
			b.className = 'dz-toggle' + (state ? ' on' : '');
			pill.textContent = state ? 'ON' : 'OFF'; } };
}
function chip(label, checked, color, onchange) {
	var state = !!checked;
	var b = el('button', { 'class': 'dz-chip' + (state ? ' on' : ''), 'aria-pressed': state ? 'true' : 'false' }, label);
	b.style.setProperty('--c', color || '#2563eb');
	b.addEventListener('click', function(ev) {
		ev.preventDefault(); state = !state;
		b.className = 'dz-chip' + (state ? ' on' : ''); b.setAttribute('aria-pressed', state ? 'true' : 'false');
		if (onchange) onchange(state);
	});
	return b;
}
function textInput(value, placeholder) {
	return el('input', { type: 'text', value: value || '', placeholder: placeholder || '' });
}
function area(value, rows, cls) {
	var t = el('textarea', { rows: rows || 6, 'class': cls || '' });
	t.value = value || '';
	return t;
}

/* 1.60.0-r1: create/delete/rename reloads the page to refresh
   lists, but must stay on the Proxy/Profiles tab with the new
   item open in its editor instead of bouncing to Dashboard. */
var DZ_RETURN_KEY = 'dzatunnel-return';
function dzSlug(name) {
	var id = String(name || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 60);
	return id || 'item';
}
function dzReloadStay(tab, id) {
	try { sessionStorage.setItem(DZ_RETURN_KEY, JSON.stringify({ tab: tab, id: id || '' })); } catch (e) {}
	window.location.reload();
}
function dzTakeReturn() {
	try {
		var v = sessionStorage.getItem(DZ_RETURN_KEY);
		sessionStorage.removeItem(DZ_RETURN_KEY);
		var o = v ? JSON.parse(v) : null;
		return (o && (o.tab === 3 || o.tab === 4)) ? o : null;
	} catch (e) { return null; }
}

return view.extend({
	load: function() {
		return Promise.all([
			callStatus().catch(function() { return { backend_error: true }; }),
			callConfig().catch(function() { return { devices: [] }; }),
			callProfiles().catch(function() { return { profiles: [] }; }),
			callAccounts().catch(function() { return { accounts: [] }; }),
			Promise.resolve({ clients: [] }), /* detect lazily on Control tab: lighter first load */
			callSettings().catch(function() { return { settings: {}, mixin_content: '' }; })
		]);
	},
	render: function(data) {
		var status = data[0] || {}, config = data[1] || {}, profilesData = data[2] || {}, accountsData = data[3] || {}, detected = (data[4] && data[4].clients) || [], settingsData = data[5] || {};
		DZ_LANG = ((settingsData.settings || {}).language === 'id') ? 'id' : 'en';
		var profiles = (profilesData.profiles && profilesData.profiles.length) ? profilesData.profiles : FALLBACK_PROFILES;
		var devices = (config.devices || []).map(function(d) {
			return { name: d.name || '', ip: d.ip || '', mac: d.mac || '', mode: d.mode || 'filter',
				kategori_diblokir: (d.kategori_diblokir || []).slice(),
				performa_game: (d.performa_game || []).slice() };
		});
		/* 1.56.0-r1: UCI kosong (bug Save lama menghapus perangkat)
		   tetap menampilkan tepat 1 contoh perangkat tanpa kategori
		   diblokir, supaya daftar game tidak hilang. Contoh ini
		   tersimpan saat Save / Save & Apply. */
		if (!devices.length)
			devices.push({ name: 'Example device', ip: '192.168.1.50', mac: '',
				mode: 'filter', kategori_diblokir: [], performa_game: [] });
		var devicesDirty = false;
		var dzReturn = dzTakeReturn();
		var activeTab = dzReturn ? dzReturn.tab : 0;
		var renderGame = function() {};
		var dzEnsureAccount = function() {};
		var dzEnsureProfile = function() {};
		var root = el('div', { 'class': 'dz-root' });
		dzApplyTheme(root, (settingsData.settings || {}).theme);
	var dzSavedBanner = (settingsData.settings || {}).banner || 'ocean';
	if (dzSavedBanner === 'custom') {
		callGetBannerImage().then(function(r) {
			window.__dzBannerCustom = (r && r.data) || '';
			dzApplyBanner(root, 'custom', window.__dzBannerCustom);
		}).catch(function() {});
	} else dzApplyBanner(root, dzSavedBanner, '');
		if (DZ_LANG === 'id' && window.MutationObserver) { var dzObs = new MutationObserver(function() { dzObs.disconnect(); dzTranslate(root); dzObs.observe(root, { childList: true, subtree: true, characterData: true }); }); dzObs.observe(root, { childList: true, subtree: true, characterData: true }); }
		root.appendChild(el('style', { type: 'text/css' }, CSS));
		var head = el('div', { 'class': 'dz-head' });
		var dzLogo = el('div', { 'class': 'dz-logo', 'aria-hidden': 'true' });
		dzLogo.innerHTML = '<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="dzlg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#bae6fd"/></linearGradient></defs><circle cx="32" cy="32" r="27" fill="none" stroke="url(#dzlg)" stroke-width="4" opacity=".45"/><circle cx="32" cy="32" r="19" fill="none" stroke="url(#dzlg)" stroke-width="4" opacity=".7"/><circle cx="32" cy="32" r="11" fill="none" stroke="#fff" stroke-width="4"/><path d="M25 39 L39 25 M31 24 h8 v8" fill="none" stroke="#fff" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/></svg>';
		head.appendChild(dzLogo);
		var dzHeadText = el('div', { 'class': 'dz-headtext' });
		dzHeadText.appendChild(el('h2', {}, 'DzaTunnel'));
		head.appendChild(dzHeadText);
		dzHeadText.appendChild(el('div', { 'class': 'dz-headsub' },
			'Parental control with built-in Mihomo rules. Version 1.60.0-r1. Select a profile, then Save & Apply.'));
		var badges = el('div', { 'class': 'dz-badges' });
		var stateBadge = el('span', { 'class': 'dz-badge' }, '');
		var profileBadge = el('span', { 'class': 'dz-badge' }, '');
		function syncBadges(st) {
			stateBadge.className = 'dz-badge ' + (st.running ? 'ok' : st.applied ? 'warn' : '');
			stateBadge.textContent = st.running ? '● RUNNING'
				: st.applied ? '● APPLIED, NOT RUNNING'
				: st.profile ? '○ STOPPED' : '○ NOT APPLIED';
			profileBadge.textContent = 'Profile: ' + (st.profile_label || 'not selected');
		}
		syncBadges(status);
		badges.appendChild(stateBadge);
		badges.appendChild(profileBadge);
		badges.appendChild(el('span', { 'class': 'dz-badge' }, 'Port 6890 / 6453 / 7090'));
		var updateBadge = el('span', { 'class': 'dz-badge warn' }, '');
		updateBadge.style.display = status.update_available ? '' : 'none';
		updateBadge.textContent = '⬆️ New version available' + (status.update_latest ? ': ' + status.update_latest : '');
		badges.appendChild(updateBadge);
		head.appendChild(badges);
		root.appendChild(head);
		if (status.backend_error || !status.version) {
			var errBox = el('div', { 'class': 'dz-error' },
				'Backend not responding. Refresh the page, or run /etc/init.d/rpcd restart in the terminal.');
			root.appendChild(errBox);
		}
		var actionError = el('div', { 'class': 'dz-error' });
		actionError.style.display = 'none';
		function showError(msg, detail) {
			dzTerm('❌ ' + msg + (detail ? ' — ' + detail : ''), 'err');
			actionError.style.whiteSpace = 'pre-wrap';
			actionError.textContent = '⚠️ ' + msg + (detail ? '\n\nDetails:\n' + detail : '');
			actionError.style.display = '';
			actionError.scrollIntoView({ behavior: 'smooth', block: 'center' });
		}

		var tabBar = el('div', { 'class': 'dz-tabs' });
		var pages = [], tabBtns = [];
		TABS.forEach(function(tab, i) {
			var b = el('button', { 'class': 'dz-tab' + (i === activeTab ? ' on' : '') }, tab[0]);
			b.style.setProperty('--c', tab[1]);
			b.addEventListener('click', function(ev) {
				ev.preventDefault();
				activeTab = i; pages.forEach(function(p, j) { p.style.display = i === j ? '' : 'none'; }); if (i === 2) renderGame(); if (i === 3) dzEnsureAccount(); if (i === 4) dzEnsureProfile(); if (i === 1 && window.__dzStartTraffic) window.__dzStartTraffic(); if (i === 1 && !window.__dzDetectedLoaded) { window.__dzDetectedLoaded = true; callDetectClients().then(function(r) { detected = (r && r.clients) || []; renderDetected(); }).catch(function() {}); }
				tabBtns.forEach(function(x, j) { x.className = 'dz-tab' + (i === j ? ' on' : ''); });
			});
			tabBtns.push(b); tabBar.appendChild(b);
		});
		var dzShell = el('div', { 'class': 'dz-shell' });
		var dzMain = el('div', { 'class': 'dz-main' });
		tabBar.className = 'dz-tabs dz-side';
		dzShell.appendChild(tabBar); dzShell.appendChild(dzMain);
		root.appendChild(dzShell);

		/* Dashboard */
		var dash = el('div', {});
		/* Status memanjang rapi: App Version | Core Version |
		   Core Status + tombol sebaris (1.56.0-r1). */
		var coreApp = el('div', { 'class': 'dz-coreval' }, '');
		var coreVer = el('div', { 'class': 'dz-coreval' }, '');
		var coreStatus = el('div', { 'class': 'dz-coreval status' }, '');
		var coreBtns = el('div', { 'class': 'dz-corebtns' });
		function coreCell(label, value) {
			return el('div', { 'class': 'dz-corecell' }, [
				el('div', { 'class': 'dz-corelabel' }, label), value ]);
		}
		function syncCore(st) {
			coreApp.textContent = st.version || '1.60.0-r1';
			coreVer.textContent = st.mihomo_version
				|| (st.mihomo_pkg_version ? 'v' + String(st.mihomo_pkg_version).replace(/^v/, '') : '')
				|| 'Mihomo not detected';
			coreStatus.textContent = st.running ? 'Running'
				: st.applied ? 'Applied, not running'
				: st.profile ? 'Stopped' : 'Not applied';
			coreStatus.className = 'dz-coreval status ' + (st.running ? 'running' : 'stopped');
		}
		syncCore(status);
		dash.appendChild(el('h3', {}, 'Status'));
		dash.appendChild(el('div', { 'class': 'dz-core' }, [
			coreCell('App Version', coreApp),
			coreCell('Core Version', coreVer),
			coreCell('Core Status', coreStatus),
			coreBtns
		]));
		var grid = el('div', { 'class': 'dz-grid' });
		var dashValues = {};
		function fmtBytes(v) {
			if (v === '' || v === null || v === undefined) return '— (stopped)';
			var n = Number(v);
			if (!isFinite(n)) return '—';
			if (n >= 1099511627776) return (n / 1099511627776).toFixed(2) + ' TB';
			if (n >= 1073741824) return (n / 1073741824).toFixed(2) + ' GB';
			if (n >= 1048576) return (n / 1048576).toFixed(1) + ' MB';
			/* Dashboard units MB-GB-TB only (no KB/B). */
			return (n / 1048576).toFixed(2) + ' MB';
		}
		function fmtUptime(v) {
			if (v === '' || v === null || v === undefined) return '— (stopped)';
			var n = Number(v), h = Math.floor(n / 3600), m = Math.floor(n % 3600 / 60), sec = n % 60;
			return (h ? h + 'j ' : '') + m + 'm ' + sec + 'd';
		}
		var prevTraffic = null;
		function dashFields(st) {
			var off = '— (stopped)';
			var rateText = '';
			if (st.running && st.download_total !== '' && st.download_total !== undefined) {
				var nowMs = Date.now();
				if (prevTraffic && nowMs > prevTraffic.at) {
					var dt = (nowMs - prevTraffic.at) / 1000;
					var dr = Math.max(0, (Number(st.download_total) - prevTraffic.down) / dt);
					var ur = Math.max(0, (Number(st.upload_total) - prevTraffic.up) / dt);
					rateText = ' (\u2193' + fmtBytes(dr) + '/s \u2191' + fmtBytes(ur) + '/s)';
				}
				prevTraffic = { at: nowMs, down: Number(st.download_total), up: Number(st.upload_total) };
			} else { prevTraffic = null; }
			return [
				[ 'profile', '📂 Profile', st.profile_label || 'Not selected', '#f59e0b' ],
				[ 'uptime', '⏱️ Uptime', st.running ? fmtUptime(st.uptime_s) : off, '#06b6d4' ],
				[ 'ports', '🔌 Ports mixed/DNS/API',
					(st.mixed_port || 6890) + ' / ' + (st.dns_port || 6453) + ' / 127.0.0.1:' + (st.controller_port || 7090), '#3b82f6' ],
				[ 'group', '🌐 Group → selected proxy', st.running
					? (st.group || 'Parental-Umum') + (st.selected ? ' → ' + st.selected : '')
					  + (st.delay_ms ? ' (' + st.delay_ms + ' ms)' : '')
					: off, '#14b8a6' ],
				[ 'connections', '🔗 Active connections', st.running
					? (st.connections === '' || st.connections === undefined ? '—' : String(st.connections))
					: off, '#f97316' ],
				[ 'traffic', '📈 Traffic down / up', st.running
					? fmtBytes(st.download_total) + ' / ' + fmtBytes(st.upload_total) + rateText : off, '#84cc16' ],
				[ 'publicip', '🌍 Tunnel public IP', st.running ? (st.public_ip || 'checking…') : off, '#0ea5e9' ],
				[ 'queries', '📋 Log / blocked', (st.log_total || 0) + ' / ' + (st.log_blocked || 0)
					+ (st.running ? '' : ' (latest)'), '#ec4899' ],
				[ 'devices', '📱 Filtered / free devices', (st.devices_filtered || 0) + ' / ' + (st.devices_free || 0), '#6366f1' ],
				[ 'categories', '🚫 Active categories', (st.categories_active || 'none')
					+ (st.anti_iklan ? ' + ad block' : '') + (st.web_porn ? ' + adult block' : ''), '#ef4444' ],
				[ 'gameperf', '🎮 Game performance', st.game_perf_active || 'none', '#22c55e' ]
			];
		}
		dashFields(status).forEach(function(item) {
			var value = el('div', { 'class': 'dz-big' }, item[2]);
			dashValues[item[0]] = value;
			var c = card(null, el('div', {}, [ el('div', { 'class': 'dz-biglabel' }, item[1]), value ]), item[3]);
			c.className += ' dz-stat';
			grid.appendChild(c);
		});
		dash.appendChild(grid);
		var dashUpdated = note('Refreshes every 5 seconds.');
		dash.appendChild(dashUpdated);
		window.setInterval(function() {
			if (dash.style.display === 'none' || document.hidden) return;
			callStatus().then(function(st) {
				if (!st || !st.version) return;
				status = st;
				syncBadges(st); syncCore(st);
				if (enableInfo) enableInfo.set(!!st.running);
				dashFields(st).forEach(function(item) {
					if (dashValues[item[0]]) dashValues[item[0]].textContent = item[2];
				});
				dashUpdated.textContent = 'Updated ' + new Date().toLocaleTimeString()
					+ ' — refreshes every 5 seconds.';
			}).catch(function() {});
		}, 5000);
		if (status.pending_changes)
			dash.appendChild(note('Settings changed. Save & Apply, Reload, or Restart to use them.'));
		dash.appendChild(note(status.binary ? 'Mihomo binary: ' + status.binary
			: 'Mihomo not detected. Install it first, then refresh.'));

		function refreshDashboard() {
			return callStatus().then(function(st) {
				if (!st || !st.version) return st;
				status = st; syncBadges(st); syncCore(st); syncEnableBtns(!!st.running);
				dashFields(st).forEach(function(item) {
					if (dashValues[item[0]]) dashValues[item[0]].textContent = item[2];
				});
				return st;
			}).catch(function() { return null; });
		}
		var enableInfo = null;
		var delayInput = null, testProfileInput = null, panelSelect = null;
		var startOptions = function() {
			var d = delayInput ? parseInt(delayInput.value, 10) : 0;
			if (isNaN(d) || d < 0) d = 0;
			if (d > 300) d = 300;
			return [ d, testProfileInput ? !!testProfileInput.checked : true ];
		};
		var chosenProfile = status.profile || (profiles[0] && profiles[0].id) || 'contoh';
		if (chosenProfile === 'user' || chosenProfile === 'editor') chosenProfile = 'contoh';
		if (!profiles.some(function(pr) { return pr.id === chosenProfile; }))
			chosenProfile = profiles[0] ? profiles[0].id : 'contoh';
		var profileSelect = el('select', {});
		profiles.forEach(function(pr) {
			var o = el('option', { value: pr.id }, 'File:' + pr.name + '.yaml');
			if (chosenProfile === pr.id) o.selected = true;
			profileSelect.appendChild(o);
		});
		profileSelect.addEventListener('change', function() { chosenProfile = profileSelect.value; });
		dash.appendChild(card('⚙️ App Config', el('div', {}, [
			note('Enable starts the selected profile. Disable stops it.'),
			(enableInfo = (function() {
				var pill = el('span', { 'class': 'dz-pill' }, status.running ? 'ACTIVE' : 'INACTIVE');
				var wrap = el('div', { 'class': 'dz-toggle' + (status.running ? ' on' : ''), title: 'Status only. Use SAVE & APPLY to start, Stop to stop.' },
					[ el('span', {}, 'Service status'), pill ]);
				wrap.style.cursor = 'default';
				return { wrap: wrap, set: function(v) {
					wrap.className = 'dz-toggle' + (v ? ' on' : '');
					pill.textContent = v ? 'ACTIVE' : 'INACTIVE';
				} };
			})()).wrap,
			el('div', { 'class': 'dz-row' }, [ el('label', {}, 'Choose Profile'), profileSelect ]),
			// Delay start sesudah reboot + Tes Profil (1.19.0-r1):
			// aktif lalu restart OpenWrt langsung jalan sendiri
			// sesudah delay ini; Tes Profil dicentang = profil
			// dicek dulu, salah = service tidak dijalankan.
			el('div', { 'class': 'dz-row' }, [ el('label', {}, 'Start delay after reboot (seconds)'),
				(delayInput = el('input', { type: 'number', min: '0', max: '300', value: String(status.start_delay || 0) })) ]),
			el('div', { 'class': 'dz-row' }, [ el('label', {}, 'Test profile before starting'),
				(testProfileInput = el('input', { type: 'checkbox' })) ]),
			el('div', { 'class': 'dz-row' }, [ el('label', {}, 'Dashboard panel'),
				(panelSelect = (function() {
					var sel = el('select', {});
					[ [ 'yacd', 'YACD' ], [ 'metacubexd', 'MetaCubeXD' ] ].forEach(function(p) {
						var o = el('option', { value: p[0] }, p[1]);
						if ((status.panel || 'yacd') === p[0]) o.selected = true;
						sel.appendChild(o);
					});
					sel.addEventListener('change', function() {
						serviceAction(callSetPanel, [ sel.value ], 'Switching dashboard panel…');
					});
					return sel;
				})()) ])
		]), '#f59e0b'));
		testProfileInput.checked = status.test_profile !== false;

		var applyingBox = null;
		function showApplying(text) {
			if (!applyingBox) { applyingBox = el('div', { 'class': 'dz-applying' }, el('div', { 'class': 'dz-applyingbox' }, '')); document.body.appendChild(applyingBox); }
			applyingBox.firstChild.textContent = text; applyingBox.style.display = 'flex';
		}
		function hideApplying() { if (applyingBox) applyingBox.style.display = 'none'; }
		function syncEnableBtns(running) {
			if (typeof enableBtn === 'undefined' || !enableBtn) return;
			enableBtn.style.background = running ? '#16a34a' : '#f8fafc';
			enableBtn.style.color = running ? '#fff' : '#16a34a';
			enableBtn.style.borderColor = '#16a34a';
			disableBtn.style.background = running ? '#f8fafc' : '#dc2626';
			disableBtn.style.color = running ? '#dc2626' : '#fff';
			disableBtn.style.borderColor = '#dc2626';
		}
		function serviceAction(call, args, busyText, mode) {
			var resolveAction; var actionPromise = new Promise(function(res) { resolveAction = res; });
			var isStop = (mode === true || mode === 'stop');
			var wantRunning = (mode === 'running');
			window.__dzActionBusy = true;
			actionError.style.display = 'none';
			var secs = 0, done = false;
			var label = busyText || 'Applying configuration changes…';
			var tick = function() {
				if (done) return;
				actionError.style.display = '';
				showApplying(label + ' ' + secs + 's'); actionError.classList.add('dz-loading'); actionError.textContent = label + ' ' + secs + 's';
				secs++;
			};
			tick();
			var timer = window.setInterval(tick, 1000);
			var finish = function(ok, msg) {
				if (done) return; resolveAction(ok);
				done = true; hideApplying(); window.__dzActionBusy = false; window.__dzPollRunning = false; window.clearInterval(timer); actionError.classList.remove('dz-loading');
				actionError.style.display = '';
				actionError.textContent = (ok ? '✅ Done in ' : '❌ Failed after ') + secs + 's — ' + msg;
			};
			// Stop: selesai hanya sesudah status benar-benar berhenti.
			// XHR Stop bisa timeout di LuCI padahal backend selesai
			// menghentikan (terbukti hardware 1.19.0-r1: BERHENTI tapi
			// muncul error backend), jadi timeout bukan langsung gagal:
			// verifikasi status dulu, error hanya bila masih berjalan
			// sesudah polling 30 detik.
			var pollStop = function(r) {
				var tries = 0;
				var step = function() {
					callStatus().then(function(st) {
						if (enableInfo) enableInfo.set(!!st.running);
						syncBadges(st);
						if (!st.running) {
							finish(true, (r && r.message) || 'Stopped.');
							if (r) notify(r);
							refreshDashboard();
							return;
						}
						if (++tries >= 60) {
							finish(false, 'Stop failed. DzaTunnel process is still running; try Stop again from LuCI.');
							showError('Stop failed. DzaTunnel process is still running; try Stop again, then refresh.');
							return;
						}
						window.setTimeout(step, 500);
					}).catch(function() {
						if (++tries >= 60) {
							finish(false, 'Stop not confirmed. Refresh the page.');
							showError('Stop not confirmed. Refresh the page.');
							return;
						}
						window.setTimeout(step, 500);
					});
				};
				step();
			};
			// Apply/Restart: selesai saat tunnel benar-benar jalan,
			// bukan menunggu XHR yang bisa lama/timeout padahal
			// Health/delay jalan di latar, tidak memblokir UI.
			var pollRunning = function(r) {
				if (window.__dzPollRunning) return;
				window.__dzPollRunning = true;
				var tries = 0;
				var step = function() {
					if (done) { window.__dzPollRunning = false; return; }
					callStatus().then(function(st) {
						if (done) return;
						if (enableInfo) enableInfo.set(!!st.running);
						syncBadges(st);
						if (st.running) {
							finish(true, (r && r.message) || 'Tunnel is running.');
							if (r) notify(r);
							refreshDashboard();
							return;
						}
						if (++tries >= 60) {
							finish(false, 'Tunnel not running. See Service Log.');
							showError('Tunnel not running. See Service Log.');
							return;
						}
						window.setTimeout(step, 500);
					}).catch(function() {
						if (++tries >= 60) {
							finish(false, 'Status unknown. Refresh the page.');
							showError('Status unknown. Refresh the page.');
							return;
						}
						window.setTimeout(step, 500);
					});
				};
				step();
			};
			// Polling jalan paralel dengan XHR (1.19.0-r1): UI
			// selesai begitu tunnel benar-benar jalan, tidak
			// menunggu XHR apply yang lama di hardware.
			if (wantRunning) pollRunning(null);
			call.apply(null, args || []).then(function(r) {
				if (r && r.error) { finish(false, r.error); showError(r.error, r.detail); notify(r); return; }
				if (isStop) {
					pollStop(r);
				} else if (wantRunning) {
					pollRunning(r);
				} else {
					finish(true, (r && r.message) || 'Done.');
					notify(r);
					refreshDashboard();
				}
			}).catch(function(e) {
				if (isStop) { pollStop(null); return; }
				if (wantRunning) { pollRunning(null); return; }
				var msg = 'Backend not responding (' + (e && e.message ? e.message : e)
					+ '). Nothing changed. Refresh, or run /etc/init.d/rpcd restart.';
				finish(false, msg); showError(msg);
			});
			return actionPromise;
		}
		var profileBtns = el('div', { 'class': 'dz-savebar' });
		var enableBtn = el('button', { 'class': 'dz-apply' }, '▶️ Enable');
		enableBtn.addEventListener('click', function(ev) { ev.preventDefault(); dzBusy(enableBtn, function() {
			var start = function() { return serviceAction(callApplyProfile, [ chosenProfile ].concat(startOptions()), 'Enabling profile…', 'running'); };
			if (!devicesDirty) return start();
			return saveControlDevices().then(function(r) {
				if (r && r.error) return r;
				return start();
			});
		}); });
		var disableBtn = el('button', { 'class': 'dz-resetbtn' }, '⏹️ Disable');
		disableBtn.addEventListener('click', function(ev) { ev.preventDefault(); dzBusy(disableBtn, function() { return serviceAction(callStop, [], 'Disabling profile…', true); }); });
		profileBtns.appendChild(enableBtn); profileBtns.appendChild(disableBtn); syncEnableBtns(!!status.running);
		dash.appendChild(profileBtns);
		coreBtns.appendChild(button('RELOAD SERVICE', function() { return serviceAction(callReload, [], 'Reloading service…', 'running'); }, '#0891b2'));
		coreBtns.appendChild(button('RESTART SERVICE', function() { return serviceAction(callRestart, [], 'Restarting service…', 'running'); }, '#e11d48'));
		coreBtns.appendChild(button('UPDATE DASHBOARD', function() { return serviceAction(callUpdateYacd, [], 'Updating dashboard…'); }, '#2563eb'));
		coreBtns.appendChild(button('OPEN DASHBOARD', function() {
			if (!status.running) { showError('Dashboard opens only while the service is running.'); return; }
			window.open('http://' + window.location.hostname + ':7090/ui/', '_blank');
		}, '#475569'));

		var updateInfo = note(status.mihomo_pkg
			? 'Installed: ' + status.mihomo_pkg + ' ' + (status.mihomo_pkg_version || '?')
			  + '. Updates use the Mihomo feed.'
			: 'Mihomo not detected. Install it first, then refresh.');
		var updateResult = note('');
		function updateAction(call, busyText) {
			updateResult.textContent = busyText;
			return call().then(function(r) {
				notify(r);
				if (r && r.error) { showError(r.error, r.detail); updateResult.textContent = r.error + (r.detail ? ' ' + r.detail : ''); return; }
				updateResult.textContent = (r && r.message) || '';
				if (r && r.installed_version)
					updateInfo.textContent = 'Installed: ' + r.installed_version
						+ ' · Feed latest: ' + (r.feed_version || r.available_version || '?')
						+ (r.github_version ? ' · GitHub latest: ' + r.github_version : '')
						+ (r.update_available ? ' — update available from the feed.' : ' — update stays via the feed.');
			}).catch(function(e) {
				var msg = 'Update backend not responding (' + (e && e.message ? e.message : e)
					+ '). Nothing changed. Refresh the page.';
				updateResult.textContent = msg; showError(msg);
			});
		}

		/* Update DzaTunnel sendiri (1.60.0-r1): deteksi berkala
		   (cache backend 6 jam + cron harian) dan manual, badge
		   versi baru, changelog ringkas. Memasang update hanya
		   sesudah klik pengguna, tidak pernah otomatis. */
		var selfInfo = note('Installed: ' + (status.version || '?'));
		var selfResult = note('');
		var selfLog = el('pre', { 'class': 'dz-logtext' }, '');
		selfLog.style.whiteSpace = 'pre-wrap';
		selfLog.style.display = 'none';
		var selfUpdateBtn = button('⬆️ Update DzaTunnel', function() {
			selfResult.textContent = 'Updating DzaTunnel… do not power off.';
			return callUpdateDzatunnel().then(function(r) {
				notify(r); pollSelfUpdate(0);
			}).catch(function() { pollSelfUpdate(0); });
		}, '#16a34a');
		selfUpdateBtn.disabled = true;
		var selfRestartBtn = button('RESTART SERVICE', function() {
			return serviceAction(callRestart, [], 'Restarting service…', 'running');
		}, '#e11d48');
		selfRestartBtn.style.display = 'none';
		function showSelfCheck(r) {
			if (!r) return;
			selfInfo.textContent = 'Installed: ' + (r.installed_version || '?')
				+ ' · Latest: ' + (r.latest_version || '?')
				+ (r.source ? ' (' + r.source + ')' : '');
			selfResult.textContent = r.message || '';
			if (r.changelog) selfResult.textContent += '\n' + r.changelog;
			selfUpdateBtn.disabled = !r.update_available;
			updateBadge.style.display = r.update_available ? '' : 'none';
			if (r.update_available)
				updateBadge.textContent = '⬆️ New version available: ' + r.latest_version;
		}
		function pollSelfUpdate(tries) {
			callSelfUpdateStatus().then(function(st) {
				if (st && st.message) selfResult.textContent = st.message;
				if (st && st.log_tail) { selfLog.style.display = ''; selfLog.textContent = st.log_tail; }
				if (st && st.state === 'done') {
					selfUpdateBtn.disabled = true;
					selfRestartBtn.style.display = '';
					refreshDashboard();
					return;
				}
				if (st && st.state === 'failed') { showError(st.message || 'DzaTunnel update failed.'); return; }
				if (tries < 300) window.setTimeout(function() { pollSelfUpdate(tries + 1); }, 2000);
			}).catch(function() {
				/* rpcd restart saat postinst: lanjut polling. */
				if (tries < 300) window.setTimeout(function() { pollSelfUpdate(tries + 1); }, 2000);
			});
		}
		dash.appendChild(card('⬆️ Update DzaTunnel', el('div', {}, [
			selfInfo, selfResult, selfLog,
			button('🔍 Check for updates', function() {
				selfResult.textContent = 'Checking for updates…';
				return callCheckSelfUpdate(true).then(showSelfCheck).catch(function(e) {
					selfResult.textContent = 'Update check failed (' + (e && e.message ? e.message : e) + '). Nothing was changed.';
				});
			}, '#06b6d4', true),
			selfUpdateBtn, selfRestartBtn,
			note('Nothing updates without your click. Accounts, profiles and rules are preserved.')
		]), '#16a34a'));
		callCheckSelfUpdate(false).then(showSelfCheck).catch(function() {});
		window.setInterval(function() {
			callCheckSelfUpdate(false).then(showSelfCheck).catch(function() {});
		}, 6 * 60 * 60 * 1000);

		dash.appendChild(card('⬆️ Update Mihomo', el('div', {}, [
			updateInfo, updateResult,
			button('🔍 Check for updates', function() {
				return updateAction(callCheckUpdate, 'Checking for updates…');
			}, '#06b6d4', true),
			button('⬆️ Update Mihomo', function() {
				return updateAction(callUpdateMihomo, 'Updating Mihomo… do not power off.');
			}, '#0891b2'),
			button('🔄 Update Rules', function() { return serviceAction(callUpdateRulesAsync, [], 'Updating rules…'); }, '#7c3aed', true),
			note('Rules update daily and on demand, without regenerate. Lists are kept, no duplicates.')
		]), '#06b6d4'));
		pages.push(dash); dzMain.appendChild(dash);

		/* Kontrol */
		var control = el('div', {});
		var anti = toggle('🚫 Ad Block', config.anti_iklan, '#ef4444', function() { devicesDirty = true; });
		var porn = toggle('🔞 Adult Block', config.web_porn, '#db2777', function() { devicesDirty = true; });
		var wl = area((config.whitelist || []).join('\n'), 4);
		wl.addEventListener('input', function() { devicesDirty = true; });
		var bl = area((config.blocklist || []).join('\n'), 4);
		bl.addEventListener('input', function() { devicesDirty = true; });
		control.appendChild(card('🛡️ Global rules', el('div', {}, [
			anti.wrap, porn.wrap,
			el('h4', {}, '✅ Whitelist (one domain per line)'), wl,
			el('h4', {}, '⛔ Blocklist (one domain per line)'), bl
		]), '#f59e0b'));
		var devBox = el('div', {});

		/* Realtime traffic per client (1.56.0-r1): small YACD-like
		   graph, history only in /tmp on the router, polled every
		   3 seconds only while the Control tab is open. */
		var trafficData = {}, trafficWidgets = [], trafficTimer = null;
		function fmtRate(v) {
			v = Number(v) || 0;
			if (v >= 1048576) return (v / 1048576).toFixed(1) + ' MB/s';
			if (v >= 1024) return (v / 1024).toFixed(1) + ' KB/s';
			return v + ' B/s';
		}
		function fmtBytes(v) {
			v = Number(v) || 0;
			if (v >= 1073741824) return (v / 1073741824).toFixed(2) + ' GB';
			if (v >= 1048576) return (v / 1048576).toFixed(1) + ' MB';
			if (v >= 1024) return (v / 1024).toFixed(1) + ' KB';
			return v + ' B';
		}
		function drawSpark(cv, down, up) {
			var ctx = cv.getContext && cv.getContext('2d'); if (!ctx) return;
			var W = cv.width, H = cv.height, max = 1, i;
			(down || []).concat(up || []).forEach(function(v) { if (v > max) max = v; });
			ctx.clearRect(0, 0, W, H);
			[ [ down, '#3b82f6' ], [ up, '#ec4899' ] ].forEach(function(s) {
				var data = s[0] || []; if (data.length < 2) data = [ 0, data[0] || 0 ];
				ctx.beginPath(); ctx.strokeStyle = s[1]; ctx.lineWidth = 1.6;
				data.forEach(function(v, j) {
					var x = j * (W - 2) / (data.length - 1) + 1;
					var y = H - 2 - (v / max) * (H - 5);
					if (j === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
				});
				ctx.stroke();
			});
		}
		function trafficWidget(ip, big) {
			var cv = el('canvas', { width: big ? 220 : 96, height: big ? 48 : 28 });
			var rates = el('span', { 'class': 'dz-rates' }, '↓ 0 B/s  ↑ 0 B/s');
			var detail = big ? el('div', { 'class': 'dz-tdetail' }, 'Download total 0 B · Upload total 0 B · 0 connections') : null;
			var box = el('div', {}, [ el('div', { 'class': 'dz-traffic' + (big ? ' big' : '') }, [ cv, rates ]) ]);
			if (detail) box.appendChild(detail);
			trafficWidgets.push({ ip: ip, cv: cv, rates: rates, detail: detail });
			return box;
		}
		function updateTrafficWidgets() {
			trafficWidgets = trafficWidgets.filter(function(w) { return document.contains(w.cv); });
			trafficWidgets.forEach(function(w) {
				var d = trafficData[w.ip] || {};
				drawSpark(w.cv, d.down_history || [], d.up_history || []);
				w.rates.innerHTML = '';
				w.rates.appendChild(el('span', { 'class': 'dn' }, '↓ ' + fmtRate(d.down_rate)));
				w.rates.appendChild(document.createTextNode('  '));
				w.rates.appendChild(el('span', { 'class': 'up' }, '↑ ' + fmtRate(d.up_rate)));
				if (w.detail) w.detail.textContent = 'Download total ' + fmtBytes(d.down_total)
					+ ' · Upload total ' + fmtBytes(d.up_total)
					+ ' · ' + (d.connections || 0) + ' connections';
			});
		}
		function pollTraffic() {
			if (activeTab !== 1) return;
			callClientTraffic().then(function(r) {
				trafficData = {};
				((r && r.clients) || []).forEach(function(c) { trafficData[c.ip] = c; });
				updateTrafficWidgets();
			}).catch(function() {});
		}
		function startTrafficPoll() {
			pollTraffic();
			if (!trafficTimer) trafficTimer = window.setInterval(pollTraffic, 3000);
		}
		function renderDevices() {
			devBox.innerHTML = '';
			devices.forEach(function(d, idx) {
				var name = textInput(d.name, 'Device name');
				var ip = textInput(d.ip, 'Fixed IP, e.g. 192.168.1.50');
				var mode = el('select', {});
				[ [ 'filter', '🛡️ Filtered' ], [ 'bebas', '🕊️ Free' ] ].forEach(function(m) {
					var o = el('option', { value: m[0] }, m[1]);
					if (d.mode === m[0]) o.selected = true;
					mode.appendChild(o);
				});
				var cats = el('div', {});
				CATEGORIES.forEach(function(cat) {
					cats.appendChild(chip(CAT_LABEL[cat] || cat, d.kategori_diblokir.indexOf(cat) >= 0, '#ef4444', function(on) {
						d.kategori_diblokir = d.kategori_diblokir.filter(function(x) { return x !== cat; });
						if (on) d.kategori_diblokir.push(cat);
						devicesDirty = true;
					}));
				});
				name.addEventListener('input', function() { d.name = name.value; devicesDirty = true; });
				ip.addEventListener('input', function() { d.ip = ip.value; devicesDirty = true; });
				name.addEventListener('change', function() { renderGame(); });
				ip.addEventListener('change', function() { renderGame(); });
				mode.addEventListener('change', function() { d.mode = mode.value; devicesDirty = true; renderGame(); });
				devBox.appendChild(card('📱 Device ' + (idx + 1) + (d.name ? ' — ' + d.name : '')
					+ (d.mac ? ' (' + d.mac + ')' : ''), el('div', {}, [
					el('div', { 'class': 'dz-fields' }, [
						el('div', {}, [ el('label', {}, 'Name'), name ]),
						el('div', {}, [ el('label', {}, 'Fixed IP (static DHCP lease)'), ip ]),
						el('div', {}, [ el('label', {}, 'Mode'), mode ])
					]),
					trafficWidget(d.ip, true),
					el('h4', {}, 'Blocked categories'), cats,
					button('🗑️ Remove device', function() { devices.splice(idx, 1); devicesDirty = true; renderDevices(); renderGame(); renderDetected(); }, '#e11d48', true)
				]), '#3b82f6'));
			});
		}
		renderDevices();
		var detectedBox = el('div', {});
		function isAdded(c) {
			return devices.some(function(d) {
				return d.ip === c.ip || (c.mac && d.mac && d.mac.toLowerCase() === c.mac.toLowerCase());
			});
		}
		function renderDetected() {
			detectedBox.innerHTML = '';
			if (!detected.length) {
				detectedBox.appendChild(note('No LAN clients detected. Connect a device, then detect again.'));
				return;
			}
			detected.forEach(function(c) {
				var added = isAdded(c) || c.added;
				var b = button(added ? '✅ Added' : '➕ Add', function() {
					if (isAdded(c)) { renderDetected(); return; }
					devices.push({ name: c.name || '', ip: c.ip || '', mac: c.mac || '',
						mode: 'filter', kategori_diblokir: [], performa_game: [] });
					devicesDirty = true;
					renderDevices(); renderGame(); renderDetected();
					dzTerm('✅ Client added. Select categories, then save.', 'ok'); pollTraffic();
				}, '#16a34a', added);
				if (added) b.disabled = true;
				var del = button('🗑️ Delete', function() {
					del.disabled = true;
					return callDeleteClient(c.ip || '', c.mac || '').then(function(r) {
						if (r && r.error) { del.disabled = false; showError(r.error); return; }
						detected = detected.filter(function(x) { return x.ip !== c.ip; });
						renderDetected();
						dzTerm('🗑️ Client deleted. It will reappear if it becomes active again.', 'ok');
					}).catch(function(e) { del.disabled = false; showError('Delete failed: ' + (e && e.message ? e.message : e)); });
				}, '#e11d48', true);
				detectedBox.appendChild(el('div', { 'class': 'dz-client' }, [
					el('div', { 'class': 'dz-clientinfo' }, [
						el('b', {}, c.name || '(no name)'),
						el('span', {}, c.ip + (c.mac ? ' · ' + c.mac : '') + (c.source ? ' · ' + c.source : ''))
					]), trafficWidget(c.ip, false), b, del
				]));
			});
		}
		renderDetected();
		window.__dzStartTraffic = startTrafficPoll;
		startTrafficPoll();
		control.appendChild(card('🔎 Detected LAN clients', el('div', {}, [
			note('LAN clients only. Device rules use a fixed IP; set a static DHCP lease.'),
			detectedBox,
			button('🔄 Detect again', function() {
				return callDetectClients().then(function(r) {
					detected = (r && r.clients) || [];
					renderDetected();
					if (r && r.error) showError(r.error);
				}).catch(function(e) { showError('Detection failed: ' + (e && e.message ? e.message : e)); });
			}, '#0891b2', true)
		]), '#0891b2'));
		control.appendChild(devBox);
		control.appendChild(button('➕ Add manually', function() {
			devices.push({ name: '', ip: '', mac: '', mode: 'filter', kategori_diblokir: [], performa_game: [] });
			devicesDirty = true;
			renderDevices(); renderGame();
		}, '#2563eb', true));
		function validateDevices() {
			for (var i = 0; i < devices.length; i++) {
				var d = devices[i];
				if (!String(d.name || '').trim())
					return 'Device ' + (i + 1) + ': name is required. Nothing was saved.';
				if (!/^([0-9]{1,3}\.){3}[0-9]{1,3}$/.test(String(d.ip || '').trim()))
					return 'Device ' + (i + 1) + ': fixed IP is invalid. Nothing was saved.';
				d.name = String(d.name).trim(); d.ip = String(d.ip).trim();
			}
			return '';
		}
		function saveDevicesOnly() {
			var bad = validateDevices();
			if (bad) { showError(bad); return Promise.resolve({ error: bad }); }
			return callSetDevices(devices).then(function(r) {
				notify(r);
				if (r && r.error) { showError(r.error, r.detail); return r; }
				devicesDirty = false;
				renderDevices(); renderGame(); renderDetected();
				return refreshDashboard().then(function() { return r; });
			});
		}
		function saveControlDevices() {
			var bad = validateDevices();
			if (bad) { showError(bad); return Promise.resolve({ error: bad }); }
			return callSetControl(anti.get(), porn.get(), lines(wl.value), lines(bl.value), false)
				.then(function(r) {
					if (r && r.error) { notify(r); showError(r.error, r.detail); return r; }
					return saveDevicesOnly();
				});
		}
		control.appendChild(button('💾 Save control & devices', function() {
			return saveControlDevices()
				.catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#16a34a'));
		pages.push(control); dzMain.appendChild(control);

		/* Performa Game */
		var game = el('div', {});
		game.appendChild(note('Allowed game traffic goes direct. Blocked games never bypass.'));
		var gameBox = el('div', {});
		renderGame = function() {
			gameBox.innerHTML = '';
			if (!devices.length) {
				gameBox.appendChild(card('📱 No device yet', el('div', {}, [
					note('Add a device in Control, or add the example device here. Game choices are saved per device.'),
					button('➕ Add example device', function() {
						devices.push({ name: 'Example device', ip: '192.168.1.50', mac: '',
							mode: 'filter', kategori_diblokir: [], performa_game: [] });
						devicesDirty = true;
						renderDevices(); renderGame(); renderDetected();
					}, '#16a34a', true)
				]), '#22c55e'));
				return;
			}
			devices.forEach(function(d) {
				var box = el('div', {});
				SUBS.forEach(function(sub) {
					box.appendChild(chip('🎮 ' + sub, d.performa_game.indexOf(sub) >= 0, '#22c55e', function(on) {
						d.performa_game = d.performa_game.filter(function(x) { return x !== sub; });
						if (on) d.performa_game.push(sub);
						devicesDirty = true;
					}));
				});
				gameBox.appendChild(card('📱 ' + (d.name || d.ip || 'Device')
					+ (d.ip ? ' — ' + d.ip : ''), box, '#22c55e'));
			});
		};
		/* Fast UI 1.57: game chips built on first Game tab open. */
		game.appendChild(gameBox);
		game.appendChild(button('💾 Save game performance', function() {
			return saveDevicesOnly()
				.catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#16a34a'));
		pages.push(game); dzMain.appendChild(game);

		/* Proxy accounts */
		var proxyPage = el('div', {});
		/* 1.60.0-r1: daftar akun hanya dari file sumber sebenarnya.
		   Akun yang sudah dihapus tidak dimunculkan lagi sebagai
		   contoh account-1/account-2 hantu. */
		var accounts = accountsData.accounts || [];
		var editAccountId = (dzReturn && dzReturn.tab === 3 && accounts.some(function(ac) { return ac.id === dzReturn.id; })) ? dzReturn.id : (accounts.length ? accounts[0].id : '');
		var accountSelect = el('select', {});
		accounts.forEach(function(ac) {
			var o = el('option', { value: ac.id }, 'File:' + ac.id + '.yaml');
			if (editAccountId === ac.id) o.selected = true;
			accountSelect.appendChild(o);
		});
		var accountInfo = note('Loading account…');
		var accountArea = area('', 26, 'dz-editor');
		function loadAccountEditor(id) {
			editAccountId = id;
			if (!id) { accountInfo.textContent = 'No account file yet. Create an account above.'; accountArea.value = ''; return; }
			accountInfo.textContent = 'Loading ' + id + '.yaml…';
			callGetAccount(id).then(function(r) {
				if (r && r.error) { showError(r.error, r.detail); accountInfo.textContent = r.error; return; }
				accountArea.value = (r && r.content) || '';
				accountInfo.textContent = 'Editing VPN account ' + id + '.yaml. Add trojan/vless/vmess/socks5 proxies, then save.';
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}
		accountSelect.addEventListener('change', function() { loadAccountEditor(accountSelect.value); });
		var newAccountName = textInput('', 'New account name, e.g. account-3');
		proxyPage.appendChild(card('🌐 Proxy — Choose Account', el('div', {}, [
			note('Each account has its own YAML file. New accounts join the Proxy group.'),
			el('div', { 'class': 'dz-row' }, [ el('label', {}, 'Choose Account'), accountSelect ]),
			el('div', { 'class': 'dz-fields' }, [
				el('div', {}, [ el('label', {}, 'New account'), newAccountName ])
			]),
			button('➕ Create account', function() {
				if (!newAccountName.value.trim()) { showError('Enter an account name first.'); return; }
				return callCreateAccount(newAccountName.value.trim()).then(function(r) {
					notify(r);
					if (r && r.error) showError(r.error, r.detail);
					else dzReloadStay(3, (r && r.id) || newAccountName.value.trim());
				}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
			}, '#16a34a')
		]), '#0891b2'));
		proxyPage.appendChild(card('📝 VPN Account Editor', el('div', {}, [
			accountInfo,
			accountArea
		]), '#0891b2'));
		proxyPage.appendChild(button('💾 Save Account', function() {
			return callSetAccount(editAccountId, accountArea.value).then(function(r) {
				notify(r); if (r && r.error) showError(r.error, r.detail);
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#0891b2'));
		proxyPage.appendChild(button('🗑️ Delete account', function() {
			return callDeleteAccount(editAccountId).then(function(r) {
				notify(r);
				if (r && r.error) showError(r.error, r.detail);
				else dzReloadStay(3, '');
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#e11d48', true));
		proxyPage.appendChild(button('✏️ Rename account to the name above', function() {
			if (!newAccountName.value.trim()) { showError('Type the new account name in the New account field first. It is used exactly as typed.'); return; }
			return callRenameAccount(editAccountId, newAccountName.value.trim()).then(function(r) {
				notify(r);
				if (r && r.error) showError(r.error, r.detail);
				else dzReloadStay(3, (r && r.id) || newAccountName.value.trim());
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#7c3aed', true));
		var proxyArea = area('Loading proxy groups…', 24, 'dz-editor');
		var dzProxyDirty = false;
		proxyArea.addEventListener('input', function() { dzProxyDirty = true; });
		proxyPage.appendChild(card('🧭 Proxy Groups', el('div', {}, [
			note('Direct routes and proxy groups. Parental-Umum is required.'),
			proxyArea
		]), '#0e7490'));
		proxyPage.appendChild(button('💾 Save Proxy Groups', function() {
			return callSetProxy(proxyArea.value).then(function(r) {
				notify(r); if (r && r.error) showError(r.error, r.detail);
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#0e7490'));
		pages.push(proxyPage); dzMain.appendChild(proxyPage);
		/* Fast UI 1.57: account YAML fetched on first Proxy tab open,
		   not during Dashboard first load. */
		var dzAccountLoaded = false;
		dzEnsureAccount = function() {
			if (dzAccountLoaded) return;
			dzAccountLoaded = true;
			loadAccountEditor(editAccountId);
			callGetProxy().then(function(r) {
				if (!dzProxyDirty) proxyArea.value = (r && r.content) || '';
			}).catch(function() { if (!dzProxyDirty) proxyArea.value = ''; });
		};
		if (activeTab === 3) dzEnsureAccount();

		/* Profil: yaml sendiri per profil, bisa banyak */
		var profilePage = el('div', {});
		var editId = (dzReturn && dzReturn.tab === 4 && profiles.some(function(pr) { return pr.id === dzReturn.id; })) ? dzReturn.id : chosenProfile;
		var profileList = el('div', { 'class': 'dz-profiles' });
		var profileNameInput = textInput('', 'Profile name');
		var profileArea = area('', 28, 'dz-editor');
		var profileInfo = note('Loading profile…');
		function loadProfileEditor(id) {
			editId = id;
			profileInfo.textContent = 'Loading ' + id + '.yaml…';
			callGetProfile(id).then(function(r) {
				if (r && r.error) { showError(r.error, r.detail); profileInfo.textContent = r.error; return; }
				profileNameInput.value = (r && r.name) || id;
				profileArea.value = (r && r.content) || '';
				profileInfo.textContent = 'Editing ' + id + '.yaml · ' + (MODE_LABEL[r.mode] || r.mode)
					+ '. Basic settings only; VPN accounts are in the Proxy tab.';
				Array.prototype.forEach.call(profileList.children, function(c) {
					c.className = 'dz-profile' + (c.getAttribute('data-id') === id ? ' on' : '');
				});
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}
		var editSelect = el('select', {});
		profiles.forEach(function(pr) {
			var o = el('option', { value: pr.id }, 'File:' + pr.name + '.yaml');
			if (editId === pr.id) o.selected = true;
			editSelect.appendChild(o);
		});
		editSelect.addEventListener('change', function() { loadProfileEditor(editSelect.value); });
		profileList.appendChild(el('div', { 'class': 'dz-row' }, [ el('label', {}, 'Choose Profile'), editSelect ]));
		var newProfileName = textInput('', 'New profile name, e.g. Modem 2');
		profilePage.appendChild(card('📂 Profiles — Choose Profile', el('div', {}, [
			note('Select a profile to edit. Choose the active profile on the Dashboard.'),
			profileList,
			el('div', { 'class': 'dz-fields' }, [
				el('div', {}, [ el('label', {}, 'New profile'), newProfileName ])
			]),
			button('➕ Create profile', function() {
				if (!newProfileName.value.trim()) { showError('Enter a profile name first.'); return; }
				return callCreateProfile(newProfileName.value.trim()).then(function(r) {
					notify(r);
					if (r && r.error) showError(r.error, r.detail);
					else dzReloadStay(4, (r && r.id) || newProfileName.value.trim());
				}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
			}, '#16a34a')
		]), '#8b5cf6'));
		profilePage.appendChild(card('📝 Profile Editor', el('div', {}, [
			profileInfo,
			el('div', { 'class': 'dz-fields' }, [
				el('div', {}, [ el('label', {}, 'Profile name'), profileNameInput ])
			]),
			profileArea
		]), '#8b5cf6'));
		profilePage.appendChild(button('💾 Save Profile', function() {
			return callSetProfile(editId, profileArea.value).then(function(r) {
				notify(r); if (r && r.error) showError(r.error, r.detail);
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#7c3aed'));
		profilePage.appendChild(button('✏️ Rename', function() {
			return callRenameProfile(editId, profileNameInput.value.trim()).then(function(r) {
				notify(r);
				if (r && r.error) showError(r.error, r.detail);
				else dzReloadStay(4, editId);
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#8b5cf6', true));
		profilePage.appendChild(button('🗑️ Delete profile', function() {
			return callDeleteProfile(editId).then(function(r) {
				notify(r);
				if (r && r.error) showError(r.error, r.detail);
				else dzReloadStay(4, '');
			}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
		}, '#e11d48', true));
		pages.push(profilePage); dzMain.appendChild(profilePage);
		/* Fast UI 1.57: profile YAML fetched on first Profiles tab
		   open, not during Dashboard first load. */
		var dzProfileLoaded = false;
		dzEnsureProfile = function() {
			if (dzProfileLoaded) return;
			dzProfileLoaded = true;
			loadProfileEditor(editId);
		};
		if (activeTab === 4) dzEnsureProfile();


		/* Settings: Core Options + Proxy Settings.
		   Nilai tersimpan UCI, diterapkan generator saat Save & Apply.
		   Port tetap dzatunnel 6890/6453/7090, rule ikut dzatunnel. */
		var settingPage = el('div', {});
		var settingVals = settingsData.settings || {};
		var settingInputs = {};
		function sVal(key, def) { return settingVals[key] !== undefined ? settingVals[key] : def; }
		function settingRow(label, input) {
			return el('div', { 'class': 'dz-row' }, [ el('label', {}, label), input ]);
		}
		function boolSelect(key, def) {
			var sel = el('select', {});
			[ [ '1', 'Enable' ], [ '0', 'Disable' ] ].forEach(function(o) {
				var opt = el('option', { value: o[0] }, o[1]);
				if (String(sVal(key, def) ? 1 : 0) === o[0]) opt.selected = true;
				sel.appendChild(opt);
			});
			settingInputs[key] = function() { return sel.value === '1'; };
			return sel;
		}
		function enumSelect(key, def, options) {
			var sel = el('select', {});
			options.forEach(function(o) {
				var opt = el('option', { value: o[0] }, o[1]);
				if (String(sVal(key, def)) === o[0]) opt.selected = true;
				sel.appendChild(opt);
			});
			settingInputs[key] = function() { return sel.value; };
			return sel;
		}
		function textField(key, def, type) {
			var inp = el('input', { type: type || 'text', value: String(sVal(key, def)) });
			settingInputs[key] = function() { return inp.value.trim(); };
			return inp;
		}
		function numberField(key, def) {
			var inp = el('input', { type: 'number', value: String(sVal(key, def)) });
			settingInputs[key] = function() { return parseInt(inp.value, 10) || 0; };
			return inp;
		}
		function passwordField(key, def) {
			var inp = el('input', { type: 'password', value: String(sVal(key, def)) });
			var show = el('button', { 'class': 'dz-btn ghost', type: 'button' }, '👁️');
			show.addEventListener('click', function(ev) {
				ev.preventDefault();
				inp.type = inp.type === 'password' ? 'text' : 'password';
			});
			settingInputs[key] = function() { return inp.value; };
			return el('span', { 'class': 'dz-passrow' }, [ inp, show ]);
		}
		function checkField(key, def) {
			var inp = el('input', { type: 'checkbox' });
			inp.checked = !!sVal(key, def);
			inp.style.width = 'auto';
			settingInputs[key] = function() { return inp.checked; };
			return inp;
		}
		function listField(key, def, rows) {
			var cur = sVal(key, def);
			var ta = area(Array.isArray(cur) ? cur.join('\n') : String(cur || ''), rows || 4);
			settingInputs[key] = function() { return lines(ta.value); };
			return ta;
		}
		/* Appearance (1.56.0-r1): khusus tema — warna + banner
		   bergambar background, pilihan banyak, upload sendiri,
		   preview. Hanya tampilan; aturan tidak berubah. */
		var selectedBanner = sVal('banner', 'ocean');
		settingInputs.banner = function() { return selectedBanner; };
		var bannerTiles = {};
		var bannerPreview = el('div', { 'class': 'dz-preview' }, [
			el('b', {}, 'DzaTunnel'), el('span', {}, 'Preview')
		]);
		function paintBannerPreview() {
			var css = dzBannerCss(selectedBanner, window.__dzBannerCustom || '');
			bannerPreview.style.setProperty('background-image',
				css ? 'linear-gradient(120deg,rgba(2,6,23,.25),rgba(2,6,23,.55)),' + css
				    : 'linear-gradient(120deg,var(--dz-a1),var(--dz-a2),var(--dz-a3))', 'important');
			Object.keys(bannerTiles).forEach(function(k) {
				bannerTiles[k].className = 'dz-banner' + (k === selectedBanner ? ' on' : '');
			});
		}
		function selectBanner(id) {
			selectedBanner = id;
			paintBannerPreview();
			dzApplyBanner(root, id, window.__dzBannerCustom || '');
		}
		function bannerTile(id, label, emoji, css, onclick) {
			var thumb = el('div', { 'class': 'dz-bannerthumb' }, emoji);
			if (css) thumb.style.setProperty('background-image', css, 'important');
			var tile = el('button', { 'class': 'dz-banner', type: 'button' }, [
				thumb, el('div', { 'class': 'dz-bannerlabel' }, label)
			]);
			tile.addEventListener('click', function(ev) { ev.preventDefault(); if (onclick) onclick(); else selectBanner(id); });
			bannerTiles[id] = tile;
			return tile;
		}
		var appearanceBody = el('div', {});
		appearanceBody.appendChild(note('Only changes the look of this page.'));
		appearanceBody.appendChild(el('h4', {}, 'Color Theme'));
		var themeSel = enumSelect('theme', 'ocean', [ [ 'ocean', '🌊 Ocean' ], [ 'emerald', '🌿 Emerald' ], [ 'sunset', '🌇 Sunset' ], [ 'violet', '🔮 Violet' ], [ 'rose', '🌹 Rose' ], [ 'amber', '🌕 Amber' ], [ 'teal', '🦚 Teal' ], [ 'midnight', '🌌 Midnight' ], [ 'light', '☀️ Light' ] ]);
		themeSel.addEventListener('change', function() { dzApplyTheme(root, themeSel.value); });
		appearanceBody.appendChild(themeSel);
		appearanceBody.appendChild(el('h4', {}, 'Banner Background'));
		var bannerGrid = el('div', { 'class': 'dz-banners' });
		DZ_BANNERS.forEach(function(b) { bannerGrid.appendChild(bannerTile(b[0], b[1], b[2], b[3])); });
		var customTile = bannerTile('custom', 'Your own image', '🖼️', '', function() {
			if (window.__dzBannerCustom) { selectBanner('custom'); return; }
			callGetBannerImage().then(function(r) {
				window.__dzBannerCustom = (r && r.data) || '';
				if (window.__dzBannerCustom) selectBanner('custom');
				else dzTerm('No own image yet. Upload one below.', 'err');
			}).catch(function() { dzTerm('No own image yet. Upload one below.', 'err'); });
		});
		bannerGrid.appendChild(customTile);
		appearanceBody.appendChild(bannerGrid);
		appearanceBody.appendChild(note('Dashboard banner. Own image: JPG/PNG/WebP, ~1200x200, max 500 KB.'));
		var bannerFile = el('input', { type: 'file', accept: 'image/jpeg,image/png,image/webp' });
		bannerFile.addEventListener('change', function() {
			var f = bannerFile.files && bannerFile.files[0];
			if (!f) return;
			if ([ 'image/jpeg', 'image/png', 'image/webp' ].indexOf(f.type) < 0) {
				dzTerm('Own image must be JPG, PNG or WebP.', 'err'); return;
			}
			if (f.size > 500 * 1024) {
				dzTerm('Own image is too large (max 500 KB).', 'err'); return;
			}
			var reader = new FileReader();
			reader.onload = function() {
				var data = String(reader.result || '');
				callSetBannerImage(data).then(function(r) {
					if (r && r.error) { notify(r); return; }
					window.__dzBannerCustom = data;
					selectBanner('custom');
					dzTerm('Own image uploaded. Press SAVE to keep it.', 'ok');
				}).catch(function() { dzTerm('Upload failed. Nothing changed.', 'err'); });
			};
			reader.readAsDataURL(f);
		});
		appearanceBody.appendChild(bannerFile);
		appearanceBody.appendChild(button('🗑️ Remove own image', function() {
			return callSetBannerImage('').then(function(r) {
				window.__dzBannerCustom = '';
				if (selectedBanner === 'custom') selectBanner('ocean');
				notify(r);
			});
		}, '#e11d48', true));
		appearanceBody.appendChild(el('h4', {}, 'Preview'));
		appearanceBody.appendChild(bannerPreview);
		paintBannerPreview();
		var SETTING_SECTIONS = [
			[ 'Mixin', [
				[ 'General', [
					[ 'Language', function() { return enumSelect('language', 'en', [ [ 'en', 'English' ], [ 'id', 'Bahasa Indonesia' ] ]); } ],
					[ 'Log Level', function() { return enumSelect('log_level', 'info', [ [ 'silent', 'silent' ], [ 'error', 'error' ], [ 'warning', 'warning' ], [ 'info', 'info' ], [ 'debug', 'debug' ] ]); } ],
					[ 'Mode', function() { return enumSelect('mode', 'rule', [ [ 'rule', 'Rule Mode' ], [ 'global', 'Global Mode' ], [ 'direct', 'Direct Mode' ] ]); } ],
					[ 'Match Process', function() { return enumSelect('match_process', 'off', [ [ 'off', 'off' ], [ 'strict', 'strict' ], [ 'always', 'always' ] ]); } ],
					[ 'Outbound Interface', function() { return enumSelect('modem_interface', 'unmodified', [ [ 'unmodified', 'Unmodified' ], [ 'usb0', 'usb0 (USB tethering/modem)' ], [ 'wwan0', 'wwan0 (modem)' ], [ 'wlan0', 'wlan0 (Wi-Fi client)' ], [ 'eth0', 'eth0 (wired)' ] ]); } ],
					[ 'IPv6', function() { return boolSelect('ipv6', true); } ],
					[ 'Unify Delay', function() { return boolSelect('unify_delay', true); } ],
					[ 'TCP Concurrent', function() { return boolSelect('tcp_concurrent', true); } ],
					[ 'Disable TCP Keep Alive', function() { return boolSelect('disable_tcp_keep_alive', true); } ],
					[ 'TCP Keep Alive Idle', function() { return numberField('tcp_keep_alive_idle', 600); } ],
					[ 'TCP Keep Alive Interval', function() { return numberField('tcp_keep_alive_interval', 15); } ]
				] ],
				[ 'Controller', [
					[ 'UI Path', function() { return textField('ui_path', 'ui'); } ],
					[ 'UI Name', function() { return textField('ui_name', 'yacd'); } ],
					[ 'UI Url', function() { return textField('ui_url', 'YACD'); } ],
					[ 'API Listen', function() { return textField('api_listen', '[::]:7090'); } ],
					[ 'API Secret', function() { return passwordField('api_secret', 'dzatunnel'); } ],
					[ 'Save Proxy Selection', function() { return boolSelect('save_proxy_selection', true); } ]
				], 'API port must be 7090. Do not expose it to the internet.' ],
				[ 'Inbound', [
					[ 'Allow Lan', function() { return boolSelect('allow_lan', true); } ],
					[ 'HTTP Port', function() { return numberField('http_port', 6893); } ],
					[ 'SOCKS Port', function() { return numberField('socks_port', 6894); } ],
					[ 'Mixed Port', function() { return textField('mixed_port', '6890'); } ],
					[ 'Redirect Port', function() { return numberField('redir_port', 6891); } ],
					[ 'TPROXY Port', function() { return numberField('tproxy_port', 6892); } ],
					[ 'Overwrite Authentication', function() { return checkField('overwrite_authentication', true); } ],
					[ 'Authentication Enable', function() { return boolSelect('auth_enable', true); } ],
					[ 'Username', function() { return textField('auth_username', 'dzatunnel'); } ],
					[ 'Password', function() { return passwordField('auth_password', 'dzatunnel'); } ],
					[ 'Bind Address', function() { return textField('bind_address', ''); } ],
					[ 'Skip Auth Prefixes', function() { return listField('skip_auth_prefixes', [], 2); } ]
				], 'Proxy username/password. Ports 6890–6894; 0 disables a port.' ],
				[ 'TUN', [
					[ 'Enable', function() { return boolSelect('tun_enable', true); } ],
					[ 'Device Name', function() { return textField('tun_device', 'dzatunnel'); } ],
					[ 'Stack', function() { return enumSelect('tun_stack', 'system', [ [ 'system', 'System' ], [ 'gvisor', 'gVisor' ], [ 'mixed', 'Mixed' ] ]); } ],
					[ 'MTU', function() { return textField('tun_mtu', ''); } ],
					[ 'GSO', function() { return boolSelect('tun_gso', false); } ],
					[ 'GSO Max Size', function() { return textField('tun_gso_max_size', ''); } ],
					[ 'Auto Route', function() { return boolSelect('tun_auto_route', true); } ],
					[ 'Auto Detect Interface', function() { return boolSelect('tun_auto_detect_interface', true); } ],
					[ 'Strict Route', function() { return boolSelect('tun_strict_route', true); } ],
					[ 'Overwrite DNS Hijack', function() { return checkField('overwrite_dns_hijack', true); } ],
					[ 'Edit DNS Hijacks', function() { return listField('dns_hijack', [ 'tcp://any:53', 'udp://any:53' ], 2); } ]
				] ],
				[ 'DNS', [
					[ 'Enable', function() { return boolSelect('dns_enable', true); } ],
					[ 'DNS Cache Algorithm', function() { return enumSelect('dns_cache_algorithm', 'arc', [ [ 'arc', 'Adaptive Replacement Cache (ARC)' ], [ 'lru', 'Least Recently Used (LRU)' ] ]); } ],
					[ 'DNS Listen', function() { return textField('dns_listen', '[::]:6453'); } ],
					[ 'IPv6', function() { return boolSelect('dns_ipv6', true); } ],
					[ 'DNS Mode', function() { return enumSelect('dns_mode', 'fake-ip', [ [ 'fake-ip', 'Fake-IP' ], [ 'redir-host', 'Redir-Host' ], [ 'normal', 'Normal' ] ]); } ],
					[ 'Fake-IP Range', function() { return textField('fake_ip_range', '198.18.0.1/16'); } ],
					[ 'Fake-IP TTL', function() { return textField('fake_ip_ttl', ''); } ],
					[ 'Overwrite Fake-IP Filter', function() { return checkField('fake_ip_cache', true); } ],
					[ 'Edit Fake-IP Filters', function() { return listField('fake_ip_filter', [ '+.lan', '+.local', '+.localhost', '+.home.arpa', '+.in-addr.arpa', '+.ip6.arpa' ], 6); } ],
					[ 'Fake-IP Filter Mode', function() { return enumSelect('fake_ip_filter_mode', 'blacklist', [ [ 'blacklist', 'Block Mode' ], [ 'whitelist', 'Allow Mode' ] ]); } ],
					[ 'Respect Rules', function() { return boolSelect('respect_rules', true); } ],
					[ 'DoH Prefer HTTP/3', function() { return boolSelect('doh_http3', true); } ],
					[ 'Use System Hosts', function() { return boolSelect('use_system_hosts', true); } ],
					[ 'Use Hosts', function() { return boolSelect('use_hosts', true); } ],
					[ 'Overwrite Hosts', function() { return checkField('overwrite_hosts', false); } ],
					[ 'Overwrite Nameserver', function() { return checkField('overwrite_nameserver', false); } ],
					[ 'Default Nameserver', function() { return listField('default_nameserver', [ '1.1.1.1', '8.8.8.8' ], 2); } ],
					[ 'Nameserver', function() { return listField('nameserver', [ 'https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query' ], 2); } ],
					[ 'Overwrite Proxy Server Nameserver Policy', function() { return checkField('overwrite_proxy_server_nameserver_policy', false); } ],
					[ 'Proxy Server Nameserver', function() { return listField('proxy_server_nameserver', [ 'https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query' ], 2); } ],
					[ 'Direct Nameserver Follow Policy', function() { return boolSelect('direct_nameserver_follow_policy', false); } ],
					[ 'Direct Nameserver', function() { return listField('direct_nameserver', [ 'https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query' ], 2); } ],
					[ 'Overwrite Nameserver Policy', function() { return checkField('overwrite_nameserver_policy', false); } ]
				], 'DNS port must be 6453.' ],
				[ 'Sniffer', [
					[ 'Enable', function() { return boolSelect('sniffer_enable', true); } ],
					[ 'Sniff Redir-Host', function() { return boolSelect('sniff_redir_host', true); } ],
					[ 'Sniff Pure IP', function() { return boolSelect('sniff_pure_ip', true); } ],
					[ 'Overwrite Force Sniff Domain Name', function() { return checkField('overwrite_force_sniff', false); } ],
					[ 'Overwrite Ignore Sniff Domain Name', function() { return checkField('overwrite_ignore_sniff', false); } ],
					[ 'Overwrite Sniff By Protocol', function() { return checkField('overwrite_sniff_by_protocol', true); } ],
					[ 'HTTP Ports', function() { return listField('sniff_http_ports', [ '80', '8080' ], 2); } ],
					[ 'TLS Ports', function() { return listField('sniff_tls_ports', [ '443', '8443' ], 2); } ],
					[ 'QUIC Ports', function() { return listField('sniff_quic_ports', [ '443', '8443' ], 2); } ],
					[ 'Overwrite Destination', function() { return boolSelect('sniffer_override_destination', true); } ]
				] ],
				[ 'Rules', [
					[ 'Parental Rules', function() { return boolSelect('parental_rules', true); } ],
					[ 'Final MATCH', function() { return enumSelect('final_match', 'Parental-Umum', [ [ 'Parental-Umum', 'Parental-Umum' ], [ 'DIRECT', 'DIRECT' ], [ 'GLOBAL', 'GLOBAL' ] ]); } ]
				], 'Whitelist, blocklist, categories, game performance, ad/adult block, then MATCH.' ],
				[ 'Geo Data', [
					[ 'Geodata Mode', function() { return boolSelect('geodata_mode', true); } ],
					[ 'Geo Auto Update', function() { return boolSelect('geo_auto_update', true); } ],
					[ 'Geo Update Interval (hours)', function() { return numberField('geo_update_interval', 24); } ],
					[ 'GeoIP URL', function() { return textField('geox_geoip', 'https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.dat'); } ],
					[ 'GeoSite URL', function() { return textField('geox_geosite', 'https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat'); } ],
					[ 'MMDB URL', function() { return textField('geox_mmdb', 'https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.metadb'); } ],
					[ 'ASN URL', function() { return textField('geox_asn', 'https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/GeoLite2-ASN.mmdb'); } ]
				] ],
				[ 'Custom Config', [], 'Extra YAML. Keys managed elsewhere are rejected.' ]
			] ],
			[ 'Proxy Settings', [
				[ 'Proxy Settings', [
					[ 'Enable', function() { return boolSelect('proxy_enable', true); } ],
					[ 'TCP Mode', function() { return enumSelect('tcp_mode', 'redir', [ [ 'tun', 'TUN Mode' ], [ 'redir', 'Redir Mode' ], [ 'tproxy', 'TProxy Mode' ] ]); } ],
					[ 'UDP Mode', function() { return enumSelect('udp_mode', 'tun', [ [ 'tun', 'TUN Mode' ], [ 'redir', 'Redir Mode' ], [ 'tproxy', 'TProxy Mode' ] ]); } ],
					[ 'IPv4 DNS Hijack', function() { return boolSelect('ipv4_dns_hijack', true); } ],
					[ 'IPv6 DNS Hijack', function() { return boolSelect('ipv6_dns_hijack', true); } ],
					[ 'IPv4 Proxy', function() { return boolSelect('ipv4_proxy', true); } ],
					[ 'IPv6 Proxy', function() { return boolSelect('ipv6_proxy', true); } ],
					[ 'Fake-IP Ping Hijack', function() { return boolSelect('fakeip_ping_hijack', true); } ]
				], 'TUN uses the TUN settings in Mixin.' ],
				[ 'Router', [
					[ 'Enable', function() { return boolSelect('router_proxy_enable', true); } ]
				], 'Route router traffic through the tunnel.' ],
				[ 'LAN Clients', [
					[ 'Enable', function() { return boolSelect('lan_proxy_enable', true); } ],
					[ 'LAN Interfaces', function() { return textField('lan_interfaces', 'br-lan'); } ]
				] ],
				[ 'Bypass', [
					[ 'Bypass Domain/CIDR', function() { return listField('bypass', [], 6); } ]
				], 'One domain or CIDR per line, direct. Parental blocks still win.' ],
				[ 'Advanced', [
					[ 'Routing Mark', function() { return textField('routing_mark', ''); } ]
				] ]
			] ],
			[ 'Appearance', [
				[ 'Appearance', [], 'Only changes the look of this page.' ]
			] ]
		];
		var mixinArea = area(settingsData.mixin_content || '', 16, 'dz-editor');
		var settingGroupBar = el('div', { 'class': 'dz-tabs' });
		var settingGroupPages = [];
		SETTING_SECTIONS.forEach(function(group, gi) {
			var gBtn = el('button', { 'class': 'dz-tab' + (gi === 0 ? ' on' : '') }, gi === 0 ? '🧩 Core Options' : (gi === 1 ? '🌐 Proxy Settings' : '🎨 Appearance'));
			gBtn.style.setProperty('--c', gi === 0 ? '#0ea5e9' : (gi === 1 ? '#0891b2' : '#db2777'));
			var gPage = el('div', {});
			var subBar = el('div', { 'class': 'dz-tabs' });
			var subPages = [];
			group[1].forEach(function(sub, si) {
				var sBtn = el('button', { 'class': 'dz-tab' + (si === 0 ? ' on' : '') }, sub[0]);
				sBtn.style.setProperty('--c', '#0ea5e9');
				var body = el('div', {});
				if (sub[2]) body.appendChild(note(sub[2]));
				sub[1].forEach(function(field) { body.appendChild(settingRow(field[0], field[1]())); });
				if (sub[0] === 'Custom Config') body.appendChild(mixinArea);
				if (sub[0] === 'Appearance') body.appendChild(appearanceBody);
				var sPage = card(sub[0], body, '#0ea5e9');
				sBtn.addEventListener('click', function(ev) {
					ev.preventDefault();
					subPages.forEach(function(pg, j) { pg.style.display = si === j ? '' : 'none'; });
					Array.prototype.forEach.call(subBar.children, function(x, j) {
						x.className = 'dz-tab' + (si === j ? ' on' : '');
					});
				});
				subBar.appendChild(sBtn);
				subPages.push(sPage);
				gPage.appendChild(sPage);
			});
			subPages.forEach(function(pg, j) { pg.style.display = j === 0 ? '' : 'none'; });
			gPage.insertBefore(subBar, gPage.firstChild);
			gBtn.addEventListener('click', function(ev) {
				ev.preventDefault();
				settingGroupPages.forEach(function(pg, j) { pg.style.display = gi === j ? '' : 'none'; });
				Array.prototype.forEach.call(settingGroupBar.children, function(x, j) {
					x.className = 'dz-tab' + (gi === j ? ' on' : '');
				});
			});
			settingGroupBar.appendChild(gBtn);
			settingGroupPages.push(gPage);
		});
		settingGroupPages.forEach(function(pg, j) { pg.style.display = j === 0 ? '' : 'none'; });
		settingPage.appendChild(note('Ports stay 6890/6453/7090. SAVE only stores settings.'));
		settingPage.appendChild(settingGroupBar);
		settingGroupPages.forEach(function(pg) { settingPage.appendChild(pg); });
		function collectSettings() {
			var out = {};
			Object.keys(settingInputs).forEach(function(k) { out[k] = settingInputs[k](); });
			return out;
		}
		function settingAction(apply) {
			var resolveAction; var actionPromise = new Promise(function(res) { resolveAction = res; });
			actionError.style.display = 'none';
			var secs = 0, done = false;
			var label = apply ? 'Applying configuration changes…' : 'Saving settings…';
			var tick = function() {
				if (done) return;
				actionError.style.display = '';
				showApplying(label + ' ' + secs + 's'); actionError.classList.add('dz-loading'); actionError.textContent = label + ' ' + secs + 's';
				secs++;
			};
			tick();
			var timer = window.setInterval(tick, 1000);
			var finish = function(ok, msg) {
				if (done) return; resolveAction(ok);
				done = true; hideApplying(); window.__dzActionBusy = false; window.clearInterval(timer); actionError.classList.remove('dz-loading');
				actionError.style.display = '';
				actionError.textContent = (ok ? '✅ Done in ' : '❌ Failed after ') + secs + 's — ' + msg;
			};
			callSetSettings(collectSettings(), mixinArea.value).then(function(r) {
				if (r && r.error) { finish(false, r.error); showError(r.error, r.detail); notify(r); return null; }
				if (!apply) {
					finish(true, (r && r.message) || 'Settings saved.');
					notify(r);
					refreshDashboard();
					return null;
				}
				return callApplyProfile(chosenProfile, startOptions()[0], startOptions()[1]);
			}).then(function(r) {
				if (!r) return;
				if (r.error) { finish(false, r.error); showError(r.error, r.detail); notify(r); return; }
				finish(true, (r && r.message) || 'Settings applied.');
				notify(r);
				refreshDashboard();
			}).catch(function(e) {
				var msg = 'Backend not responding (' + (e && e.message ? e.message : e) + '). Nothing changed.';
				finish(false, msg); showError(msg);
			});
			return actionPromise;
		}
		window.__dzSettingAction = settingAction;
		pages.push(settingPage); dzMain.appendChild(settingPage);


		/* Logs */
		var logPage = el('div', {});
		function makeLogSection(kind, title, desc, color, withFilter) {
			var section = el('div', {});
			var stats = el('div', { 'class': 'dz-grid' });
			var statTotal = el('div', { 'class': 'dz-big' }, '0');
			var statBlocked = el('div', { 'class': 'dz-big' }, '0');
			var statItems = [ [ '📋 Total lines', statTotal, color ] ];
			if (withFilter) statItems.push([ '⛔ Blocked (REJECT)', statBlocked, '#e11d48' ]);
			statItems.forEach(function(it) {
				var c = card(null, el('div', {}, [ el('div', { 'class': 'dz-biglabel' }, it[0]), it[1] ]), it[2]);
				c.className += ' dz-stat'; stats.appendChild(c);
			});
			section.appendChild(stats);
			var search = textInput('', '🔍 Search loaded log…');
			var filter = 'all';
			var filterBox = el('div', {});
			if (withFilter) {
				[ [ 'all', 'All' ], [ 'block', '⛔ Blocked' ], [ 'allow', '✅ Allowed' ] ].forEach(function(f) {
					filterBox.appendChild(chip(f[1], f[0] === 'all', color, function(on) {
						if (on) { filter = f[0]; renderRows(); }
					}));
				});
			}
			var box = el('div', { 'class': 'dz-logbox' }, 'Press Refresh to load the latest log.');
			var offset = 0, loaded = [];
			function kindOf(line) {
				if (/REJECT|GAGAL|error|failed/i.test(line)) return 'block';
				if (/DIRECT|ALLOW|selesai|berhasil|lolos/i.test(line)) return 'allow';
				return 'other';
			}
			function renderRows() {
				var q = (search.value || '').toLowerCase();
				var rows = loaded.filter(function(line) {
					if (withFilter && filter !== 'all' && kindOf(line) !== filter) return false;
					if (q && line.toLowerCase().indexOf(q) < 0) return false;
					return true;
				});
				box.innerHTML = '';
				if (!rows.length) {
					box.appendChild(note(loaded.length ? 'No matching lines.'
						: 'Log is empty.'));
					return;
				}
				rows.slice().reverse().forEach(function(line) {
					var k = kindOf(line);
					box.appendChild(el('div', { 'class': 'dz-logrow' }, [
						el('span', { 'class': 'dz-logbadge ' + k },
							k === 'block' ? '⛔' : k === 'allow' ? '✅' : '•'),
						el('span', { 'class': 'dz-logtext' }, line)
					]));
				});
			}
			search.addEventListener('input', renderRows);
			function load(reset) {
				if (reset) { offset = 0; loaded = []; }
				return callLog(offset, 200, kind).then(function(r) {
					var page = (r && r.lines) || [];
					loaded = page.concat(loaded);
					offset += page.length;
					statTotal.textContent = String((r && r.total) || loaded.length);
					statBlocked.textContent = String(loaded.filter(function(l) { return /REJECT/i.test(l); }).length);
					if (!loaded.length)
						box.textContent = kind === 'service'
							? 'Service log is empty.'
							: ((r && r.running)
								? 'Live log is empty.'
								: 'Service stopped. Select a profile, then Save & Apply.');
					else renderRows();
				}).catch(function(e) {
					box.textContent = 'Cannot read log: ' + (e && e.message ? e.message : e);
				});
			}
			section.appendChild(card(title, el('div', {}, [ note(desc), search, filterBox, box ]), color));
			section.appendChild(button('🔄 Refresh', function() { return load(true); }, color));
			section.appendChild(button('⬆️ Load older', function() { return load(false); }, color, true));
			section.appendChild(button('🗑️ Clear log', function() {
				return callClearLog(kind).then(function(r) {
					notify(r);
					if (r && r.error) showError(r.error); else load(true);
				}).catch(function(e) { showError('Backend not responding: ' + (e && e.message ? e.message : e)); });
			}, '#e11d48', true));
			return section;
		}
		var logTabs = el('div', { 'class': 'dz-tabs' });
		var svcSection = makeLogSection('service', '🧾 Service Log',
			'Actions and results.',
			'#2563eb', false);
		var runSection = makeLogSection('running', '📋 Live Log',
			'Queries and blocked requests.',
			'#ec4899', true);
		var profileSection = makeLogSection('profile', '🧪 Profile Log',
			'Save, Apply and Test Profile history.',
			'#059669', false);
		[ [ '🧾 Service Log', svcSection, '#2563eb' ], [ '📋 Live Log', runSection, '#ec4899' ], [ '🧪 Profile Log', profileSection, '#059669' ] ].forEach(function(t, i) {
			var b = el('button', { 'class': 'dz-tab' + (i === 0 ? ' on' : '') }, t[0]);
			b.style.setProperty('--c', t[2]);
			b.addEventListener('click', function(ev) {
				ev.preventDefault();
				svcSection.style.display = i === 0 ? '' : 'none';
				runSection.style.display = i === 1 ? '' : 'none';
				profileSection.style.display = i === 2 ? '' : 'none';
				Array.prototype.forEach.call(logTabs.children, function(x, j) {
					x.className = 'dz-tab' + (i === j ? ' on' : '');
				});
			});
			logTabs.appendChild(b);
		});
		runSection.style.display = 'none';
		profileSection.style.display = 'none';
		logPage.appendChild(logTabs);
		logPage.appendChild(svcSection);
		logPage.appendChild(runSection);
		logPage.appendChild(profileSection);
		pages.push(logPage); dzMain.appendChild(logPage);

		pages.forEach(function(p, i) { p.style.display = i === activeTab ? '' : 'none'; });
		/* Bar global semua tab: SAVE & APPLY menerapkan semua,
		   SAVE menyimpan sementara, RESET bawaan default. */
		var globalBar = el('div', { 'class': 'dz-savebar dz-globalbar' });
		var gApply = el('button', { 'class': 'dz-apply' }, 'SAVE & APPLY');
		gApply.addEventListener('click', function(ev) { ev.preventDefault(); dzBusy(gApply, function() {
			var settingVisible = settingPage.style.display !== 'none';
			if (settingVisible && window.__dzSettingAction) return window.__dzSettingAction(true);
			var apply = function() {
				return serviceAction(callApplyProfile, [ chosenProfile ].concat(startOptions()), 'Applying configuration changes…', 'running');
			};
			/* 1.56.0-r1: pilihan Control/Game disimpan dulu sebelum
			   apply+reload halaman, supaya tidak hilang. */
			if (!devicesDirty && activeTab !== 1 && activeTab !== 2) return apply();
			return saveControlDevices().then(function(r) {
				if (r && r.error) return r;
				return apply();
			});
		}); });
		var gSave = el('button', { 'class': 'dz-savebtn' }, 'SAVE');
		gSave.addEventListener('click', function(ev) { ev.preventDefault(); dzBusy(gSave, function() {
			var settingVisible = settingPage.style.display !== 'none';
			if (settingVisible && window.__dzSettingAction) return window.__dzSettingAction(false);
			var saveSel = function() {
				return serviceAction(callSaveSelection, [ chosenProfile ].concat(startOptions()), 'Saving…');
			};
			if (!devicesDirty && activeTab !== 1 && activeTab !== 2) return saveSel();
			return saveControlDevices().then(function(r) {
				if (r && r.error) return r;
				return saveSel();
			});
		}); });
		var gReset = el('button', { 'class': 'dz-resetbtn' }, 'RESET');
		gReset.addEventListener('click', function(ev) { ev.preventDefault(); dzBusy(gReset, function() { return serviceAction(callResetDefaults, [], 'Restoring defaults…'); }); });
		globalBar.appendChild(gApply); globalBar.appendChild(gSave); globalBar.appendChild(gReset);
		root.appendChild(globalBar);
		root.appendChild(actionError);
		var term = el('div', { 'class': 'dz-term' });
		root.appendChild(term);
		term.appendChild(el('div', { 'class': 'dz-termhead' }, '▸ Activity'));
		window.__dzTermAdd = function(line) {
			var d = el('div', { 'class': line.cls || '' }, '[' + line.t + '] ' + line.msg);
			term.appendChild(d);
			while (term.children.length > 51) term.removeChild(term.children[1]);
			term.scrollTop = term.scrollHeight;
		};
		(window.__dzTermQueue || []).forEach(window.__dzTermAdd);
		window.__dzTermQueue = [];
		dzTerm(status.running ? '✅ Service running.' : '○ Service stopped.', status.running ? 'ok' : '');
		root.appendChild(el('div', { 'style': 'text-align:center;padding:14px 0 4px;color:var(--dz-muted);font-size:12px' }, 'DzaTunnel by DzaWrt'));
		return root;
	},
	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
