'use strict';
'require view';
'require rpc';
'require ui';
/* Optimasi Starlink — dibuat oleh DzaWrt. Bahasa Indonesia, singkat padat. */
var callStatus = rpc.declare({object:'optimasi-starlink', method:'status'});
var callSet = rpc.declare({object:'optimasi-starlink', method:'set', params:['option','value']});
var FITUR = [
 ['sqm','🍰 SQM Cake','Antrean adil: ping tetap stabil walau ada yang download besar'],
 ['dns','🌐 DNS Cepat','Google + Quad9 ditanya paralel, jawaban tercepat dipakai'],
 ['bypass','🛰️ Bypass Siap','Halaman dish 192.168.100.1 tetap bisa dibuka saat bypass mode'],
 ['mtu','📏 MTU Aman','Ukuran paket 1500 + MSS clamp, cegah paket pecah/nyangkut'],
 ['dish','📡 Pantau Dish','Cek dish Starlink terjangkau atau tidak']
];
var BANTUAN = [
 ['🍰 SQM Cake','Mengatur antrean internet agar adil. Tanpa SQM, satu HP download besar membuat ping game/meeting melonjak. Isi kecepatan download/upload sesuai paket Starlink-mu (100 Mbps = 100000 kbit/s), sedikit di bawah hasil speedtest agar terasa.'],
 ['🌐 DNS Cepat','DNS menerjemahkan nama situs jadi alamat. Google + Quad9 ditanya bersamaan, yang tercepat menjawab dipakai, jadi buka situs lebih sigap dan tidak macet bila satu DNS lambat. Bila AdGuard Home atau Control Manager aktif, fitur ini dilewati otomatis agar tidak bentrok — atur upstream Google + Quad9 di penyaring DNS Anda (Control Manager: tab DNS, aktifkan Parallel requests).'],
 ['🛰️ Bypass Siap','Bypass mode = router bawaan Starlink dimatikan, dish langsung ke OpenWrt dan OpenWrt pegang semua. Fitur ini menyiapkan rute ke 192.168.100.1 supaya halaman dish tetap bisa dibuka sesudah bypass. Nyalakan sebelum/sesudah mengaktifkan bypass di aplikasi Starlink.'],
 ['📏 MTU Aman','MTU adalah ukuran paket data. Nilai 1500 + MSS clamp mencegah paket terlalu besar pecah atau nyangkut di jalur Starlink, yang gejalanya situs tertentu lambat/gagal dibuka.'],
 ['📡 Pantau Dish','Mengecek dish di 192.168.100.1 terjangkau dari router. Ini cek jangkauan sederhana, bukan telemetri resmi Starlink (sinyal/halangan tetap lihat aplikasi Starlink).'],
 ['Langkah pakai','1) Nyalakan Saklar Utama. 2) Nyalakan fitur yang dibutuhkan satu-satu, tiap saklar tersimpan & diterapkan sendiri. 3) Sesuaikan kecepatan SQM. 4) Saklar Utama OFF = semua dikembalikan ke nilai lama persis.'],
 ['Kelemahan','Kecepatan SQM wajib sesuai paket, terlalu tinggi efeknya kecil. Pantau dish bukan telemetri resmi. Belum terbukti di hardware Starlink asli, baru uji sandbox.']
];
return view.extend({
 load: function(){ return callStatus(); },
 render: function(st){
  var root = E('div',{class:'os-wrap'});
  var style = E('style',{},[
   '.os-wrap{max-width:640px;margin:0 auto;padding:8px;font-family:system-ui,sans-serif}',
   '.os-hero{background:linear-gradient(135deg,#2563eb,#7c3aed 55%,#db2777);color:#fff;border-radius:18px;padding:18px;text-align:center;box-shadow:0 8px 24px rgba(124,58,237,.35);animation:osIn .45s ease}',
   '.os-hero h2{margin:0;font-size:24px}.os-hero p{margin:4px 0 0;opacity:.92;font-size:13px}',
   '.os-dish{font-size:40px;display:inline-block;animation:osFloat 2.6s ease-in-out infinite}',
   '@keyframes osFloat{0%,100%{transform:translateY(0) rotate(-3deg)}50%{transform:translateY(-7px) rotate(3deg)}}',
   '@keyframes osIn{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}',
   '.os-master{margin:14px 0;padding:16px;border-radius:16px;text-align:center;transition:.25s}',
   '.os-master.on{background:linear-gradient(135deg,#16a34a,#22c55e);color:#fff;box-shadow:0 8px 22px rgba(34,197,94,.45)}',
   '.os-master.off{background:#1f2430;color:#8b93a7}',
   '.os-grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}',
   '@media(max-width:420px){.os-grid{grid-template-columns:1fr}}',
   '.os-card{border-radius:16px;padding:14px;transition:.25s;animation:osIn .45s ease}',
   '.os-card.on{background:linear-gradient(150deg,#0ea5e9,#6366f1);color:#fff;box-shadow:0 6px 18px rgba(99,102,241,.4)}',
   '.os-card.off{background:#232833;color:#7d8598}',
   '.os-card b{font-size:16px}.os-card p{margin:4px 0 10px;font-size:12px;opacity:.9}',
   '.os-tgl{border:0;border-radius:999px;padding:9px 20px;font-weight:800;font-size:14px;cursor:pointer;transition:.2s;min-width:96px}',
   '.os-tgl:active{transform:scale(.93)}',
   '.os-tgl.on{background:#fff;color:#15803d}.os-tgl.off{background:#39404f;color:#aeb6c6}',
   '.os-tgl[disabled]{opacity:.55;cursor:wait}',
   '.os-note{margin-top:12px;padding:12px;border-radius:14px;background:#fff7e6;color:#7a4d00;font-size:13px;display:none}',
   '.os-speed{margin-top:12px;padding:14px;border-radius:16px;background:#eef4ff;color:#1e3a8a;font-size:13px}',
   '.os-speed input{width:96px;padding:7px;border-radius:9px;border:1px solid #b9cdf5;font-size:14px}',
   '.os-help{margin-top:12px;padding:14px;border-radius:16px;background:#f3efff;color:#3b2a6b;font-size:13px}',
   '.os-help summary{font-weight:800;cursor:pointer;font-size:14px}',
   '.os-help b{display:block;margin-top:10px}.os-help p{margin:2px 0 0;line-height:1.45}',
   '.os-foot{text-align:center;margin:16px 0 4px;font-size:12px;opacity:.75}'
  ].join(''));
  root.appendChild(style);
  root.appendChild(E('div',{class:'os-hero'},[
    E('div',{class:'os-dish'},'🛰️'),
    E('h2',{},'Optimasi Starlink'),
    E('p',{},'Dibuat oleh DzaWrt · WAN: '+(st.wan||'-')+' · Dish: '+(st.dish_status||'-'))
  ]));
  var note = E('div',{class:'os-note'});
  function showNote(t){ note.textContent=t; note.style.display=t?'block':'none'; }
  if (st.dns_note) showNote('ℹ️ DNS '+st.dns_note+'. Fitur lain tetap jalan.');
  else if (st.dns_owner) showNote('ℹ️ DNS dipegang '+st.dns_owner+', tidak diubah.');
  function toggle(opt, val, btn, card){
    btn.disabled=true; var old=btn.textContent; btn.textContent='⏳ Sedang…';
    return callSet(opt, val?'1':'0').then(function(r){
      if (r && r.result){ ui.addNotification(null,E('p',{},'✅ Tersimpan & diterapkan')); location.reload(); }
      else { btn.disabled=false; btn.textContent=old; ui.addNotification(null,E('p',{},'❌ Gagal: '+((r&&r.error)||'tidak diketahui'))); }
    }).catch(function(e){ btn.disabled=false; btn.textContent=old; ui.addNotification(null,E('p',{},'❌ Gagal: '+e)); });
  }
  var mOn = !!st.enabled;
  var mBtn = E('button',{class:'os-tgl '+(mOn?'on':'off')}, mOn?'🟢 ON':'⚫ OFF');
  mBtn.addEventListener('click',function(){ toggle('enabled',!mOn,mBtn); });
  root.appendChild(E('div',{class:'os-master '+(mOn?'on':'off')},[
    E('b',{},'Saklar Utama'), E('div',{},[mBtn]),
    E('small',{}, mOn?'Semua fitur ON di bawah aktif':'Mati = semua optimasi dibalikkan')
  ]));
  var grid = E('div',{class:'os-grid'});
  FITUR.forEach(function(f){
    var on = !!st[f[0]];
    var btn = E('button',{class:'os-tgl '+(on?'on':'off')}, on?'🟢 ON':'⚫ OFF');
    btn.addEventListener('click',function(){ toggle(f[0],!on,btn); });
    grid.appendChild(E('div',{class:'os-card '+(on?'on':'off')},[
      E('b',{},f[1]), E('p',{},f[2]), btn
    ]));
  });
  root.appendChild(grid);
  var dl=E('input',{type:'number',value:st.sqm_download||100000,min:1000});
  var ul=E('input',{type:'number',value:st.sqm_upload||20000,min:1000});
  function speed(inp,opt){ inp.addEventListener('change',function(){
    inp.disabled=true;
    callSet(opt,inp.value).then(function(){ ui.addNotification(null,E('p',{},'✅ Kecepatan SQM tersimpan')); inp.disabled=false; })
    .catch(function(e){ ui.addNotification(null,E('p',{},'❌ Gagal: '+e)); inp.disabled=false; });
  });}
  speed(dl,'sqm_download'); speed(ul,'sqm_upload');
  root.appendChild(E('div',{class:'os-speed'},[
    E('b',{},'Kecepatan SQM (kbit/s) — sesuaikan paket Starlink-mu'),E('br'),
    'Download ',dl,' Upload ',ul,
    E('div',{},'Contoh 100 Mbps = 100000. Terlalu tinggi = SQM kurang terasa.')
  ]));
  root.appendChild(note);
  var help = E('details',{class:'os-help'},[E('summary',{},'📖 README — kegunaan tiap fitur')]);
  BANTUAN.forEach(function(b){ help.appendChild(E('b',{},b[0])); help.appendChild(E('p',{},b[1])); });
  root.appendChild(help);
  root.appendChild(E('div',{class:'os-foot'},'Optimasi Starlink v'+(st.version||'1.0')+' · Dibuat oleh DzaWrt'));
  return root;
 }
});
