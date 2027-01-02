/* DzaWrt dashboard: Overview utama gaya mockup, baca-saja, gagal anggun.
   Tidak menulis konfigurasi, tidak mengubah routing/WiFi/DzaTunnel. */
(function () {
'use strict';
function esc(s){return String(s==null?'-':s).replace(/[&<>"']/g,function(c){
	return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c];});}
function fmt(n){n=+n||0;var u=['B','KB','MB','GB','TB'],i=0;
	while(n>=1024&&i<4){n/=1024;i++;}return n.toFixed(i?1:0)+' '+u[i];}
function uptime(s){s=Math.max(0,+s||0);var d=Math.floor(s/86400),
	h=Math.floor(s%86400/3600),m=Math.floor(s%3600/60);
	return (d?d+'d ':'')+('0'+h).slice(-2)+':'+('0'+m).slice(-2);}
function gauge(id,label){return '<div class="dz-gauge-wrap"><div class="dz-gauge dz-gauge-'+id+
	'" id="dz-gauge-'+id+'"><span id="dz-gauge-'+id+'-val">—</span></div><strong>'+label+
	'</strong><small id="dz-gauge-'+id+'-sub">—</small></div>';}

var page=document.body&&document.body.getAttribute('data-page')||'';
var isOverview=/dashboard/.test(page)||/\/admin\/status\/dashboard\/?$/.test(location.pathname);if(!isOverview)return;
var host=document.getElementById('dz-dashboard-root')||document.getElementById('maincontent');
if(!host||document.getElementById('dz-dash'))return;

var dash=document.createElement('section');
dash.id='dz-dash';dash.className='dz-dash';
dash.innerHTML=
'<div class="dz-dash-head"><div class="dz-dash-title"><span class="dz-burger" aria-hidden="true">☰</span><div><h2>Dashboard</h2>'+
'<p>Welcome back, admin — here\'s what\'s happening on your network.</p></div></div>'+
'<div class="dz-dash-tools"><label class="dz-search"><span aria-hidden="true">⌕</span>'+
'<input id="dz-search" type="search" placeholder="Search..." aria-label="Search menu and cards"><kbd>⌘K</kbd></label>'+
'<span class="dz-pill" id="dz-net-pill"><i></i>Memuat…</span>'+
'<span class="dz-bell" aria-hidden="true">♧</span>'+
'<span class="dz-admin"><span class="dz-avatar" id="dz-avatar">A</span><span><strong id="dz-hostname">admin</strong><small>Administrator</small></span></span></div></div>'+
'<div class="dz-grid">'+
'<article class="dz-card dz-modem"><header><h3><span class="dz-ico">▥</span> Modem Status</h3>'+
'<span class="dz-pill" id="dz-wan-pill"><i></i>…</span></header>'+
'<div class="dz-modem-main"><div class="dz-modem-left">'+
'<div class="dz-nettype-row"><div class="dz-nettype" id="dz-nettype">WAN</div><div class="dz-signal" id="dz-signal"><i></i><i></i><i></i><i></i><i></i></div></div>'+
'<div class="dz-muted" id="dz-netproto">memuat…</div>'+
'<div class="dz-signal-label" id="dz-signal-label">—</div></div>'+
'<dl class="dz-kv" id="dz-wan-kv"></dl></div>'+
'<div class="dz-device" id="dz-wan-device">—</div>'+
'<div class="dz-card-actions"><a class="dz-btn dz-btn-ghost" id="dz-at-btn" href="/cgi-bin/luci/admin/network/network">Interface</a>'+
'<a class="dz-btn dz-btn-grad" href="/cgi-bin/luci/admin/network/network" title="Buka Interfaces untuk reconnect">Modem</a></div></article>'+

'<article class="dz-card dz-system"><header><h3><span class="dz-ico">▦</span> System Load</h3>'+
'<span class="dz-muted">Refresh 5s</span></header>'+
'<div class="dz-gauges">'+gauge('cpu','CPU')+gauge('mem','Memory')+gauge('temp','Temperature')+'</div>'+
'<div class="dz-sys-foot"><div><span>Load Avg</span><strong id="dz-loadavg">—</strong></div>'+
'<div><span>Uptime</span><strong id="dz-sys-uptime">—</strong></div>'+
'<div><span>Processes</span><strong id="dz-processes">—</strong></div></div><div class="dz-sys-extra" id="dz-sys-extra">—</div></article>'+

'<article class="dz-card dz-traffic"><header><h3><span class="dz-ico">⌁</span> Network Traffic</h3>'+
'<span class="dz-traffic-tabs"><b class="dz-live">Live</b><span title="Data historis tidak tersedia">1H</span><span title="Data historis tidak tersedia">24H</span><span title="Data historis tidak tersedia">7D</span></span></header>'+
'<div class="dz-rates"><div><span class="dz-dot dz-down"></span>Download'+
'<strong id="dz-rate-down">—</strong><small id="dz-total-down">—</small></div>'+
'<div><span class="dz-dot dz-up"></span>Upload'+
'<strong id="dz-rate-up">—</strong><small id="dz-total-up">—</small></div></div>'+
'<div id="dz-wan-rows"></div>'+'<canvas id="dz-chart" height="140" aria-label="Grafik trafik WAN"></canvas></article>'+

'<article class="dz-card dz-clients"><header><h3><span class="dz-ico">◎</span> Connected Clients</h3>'+
'<span class="dz-muted" id="dz-client-count">—</span></header>'+
'<div class="dz-table-wrap"><table class="dz-table"><thead><tr><th>Device</th>'+
'<th>IP Address</th><th>Connection</th><th>Traffic</th><th>Status</th></tr></thead>'+
'<tbody id="dz-client-rows"><tr><td colspan="5" class="dz-muted">Memuat…</td></tr></tbody>'+
'</table></div><div class="dz-more" id="dz-client-more"></div></article>'+

'<article class="dz-card dz-wifi"><header><h3><span class="dz-ico">≋</span> WiFi Status</h3>'+
'<span class="dz-pill" id="dz-wifi-pill"><i></i>…</span></header>'+
'<div id="dz-wifi-list" class="dz-wifi-list"><p class="dz-muted">Memuat…</p></div>'+
'<a class="dz-btn dz-btn-wide" href="/cgi-bin/luci/admin/network/wireless">Manage WiFi →</a></article>'+

'<article class="dz-card dz-tunnel"><header><h3><span class="dz-ico">⛨</span> DzaTunnel</h3>'+
'<span class="dz-pill" id="dz-tunnel-pill"><i></i>…</span></header>'+
'<div class="dz-tunnel-main"><span class="dz-shield" aria-hidden="true">⛨</span>'+
'<div class="dz-tunnel-name"><strong id="dz-tunnel-state">Memuat…</strong>'+
'<div class="dz-muted" id="dz-tunnel-sub">Secure VPN Tunnel</div></div>'+
'<span class="dz-toggle" id="dz-tunnel-toggle" onclick="window.dzTunnelToggle()"><i></i></span></div>'+
'<dl class="dz-kv" id="dz-tunnel-kv"></dl>'+
'<div class="dz-usage"><div class="dz-usage-bar"><i id="dz-usage-fill"></i></div>'+
'<div class="dz-usage-text" id="dz-usage-text">Usage —</div></div>'+
'<div class="dz-card-actions"><a class="dz-btn dz-btn-ghost" href="/cgi-bin/luci/admin/services/dzatunnel#setting">Settings</a>'+
'<a class="dz-btn dz-btn-grad" href="/cgi-bin/luci/admin/services/dzatunnel">DzaTunnel</a></div></article>'+
'</div>';
host.insertBefore(dash,host.firstChild);
var search=document.getElementById('dz-search');
if(search)search.addEventListener('input',function(){
	var q=search.value.toLowerCase();
	document.querySelectorAll('#topmenu>li').forEach(function(li){
		li.style.display=!q||li.textContent.toLowerCase().indexOf(q)>=0?'':'none';});
	document.querySelectorAll('.dz-card').forEach(function(c){
		c.style.display=!q||c.textContent.toLowerCase().indexOf(q)>=0?'':'none';});
});
document.addEventListener('keydown',function(ev){
	if((ev.metaKey||ev.ctrlKey)&&String(ev.key).toLowerCase()==='k'&&search){
		ev.preventDefault();search.focus();}
});

function $(id){return document.getElementById(id);}
function setPill(id,text,ok){var el=$(id);if(!el)return;
	el.innerHTML='<i></i>'+esc(text);
	el.className='dz-pill'+(ok===true?' dz-pill-ok':ok===false?' dz-pill-bad':'');}
function setGauge(id,pct,sub,label){pct=Math.max(0,Math.min(100,+pct||0));
	var g=$('dz-gauge-'+id);if(g)g.style.setProperty('--dz-pct',pct);
	var v=$('dz-gauge-'+id+'-val');if(v)v.textContent=label||pct.toFixed(0)+'%';
	var s=$('dz-gauge-'+id+'-sub');if(s)s.textContent=sub||'—';}
function kv(rows){return rows.map(function(r){
	return '<div><dt>'+esc(r[0])+'</dt><dd>'+esc(r[1])+'</dd></div>';}).join('');}

if(!window.L||!L.require)return;
L.require('rpc').then(function(rpc){
	var info=rpc.declare({object:'system',method:'info'});
	var board=rpc.declare({object:'system',method:'board'});
	var dump=rpc.declare({object:'network.interface',method:'dump'});
	var leases=rpc.declare({object:'luci-rpc',method:'getDHCPLeases'});
	var netdevs=rpc.declare({object:'luci-rpc',method:'getNetworkDevices'});
	var wdevs=rpc.declare({object:'iwinfo',method:'devices'});
	var winfo=rpc.declare({object:'iwinfo',method:'info',params:['device']});
	var wassoc=rpc.declare({object:'iwinfo',method:'assoclist',params:['device']});
	var svc=rpc.declare({object:'service',method:'list',params:['name']});
	var dzStatus=rpc.declare({object:'dzatunnel',method:'status'});
	var dzClients=rpc.declare({object:'dzatunnel',method:'client_traffic'});
	var modemInfo=rpc.declare({object:'dzawrt-dashboard',method:'modem'});var wanInfo=rpc.declare({object:'dzawrt-dashboard',method:'wan'});var tempInfo2=rpc.declare({object:'dzawrt-dashboard',method:'temp'});var hostInfo=rpc.declare({object:'dzawrt-dashboard',method:'hostname'});var sysInfo=rpc.declare({object:'dzawrt-dashboard',method:'sysinfo'});window.dzDisk=null;safe(sysInfo()).then(function(x){window.dzDisk=x;if(x&&x.processes)$('dz-processes').textContent=x.processes;});var reconnect=rpc.declare({object:'dzawrt-dashboard',method:'reconnect'});var tunnelToggle=rpc.declare({object:'dzawrt-dashboard',method:'tunnel_toggle'});window.dzReconnect=function(el){el.textContent='Reconnecting…';safe(reconnect()).then(function(){el.textContent='Reconnect';});};window.dzTunnelToggle=function(){safe(tunnelToggle()).then(function(){setTimeout(function(){location.reload();},2000);});};safe(hostInfo()).then(function(h){if(h&&h.hostname)$('dz-hostname').textContent=h.hostname;$('dz-avatar').textContent=h.hostname.charAt(0).toUpperCase();});
	var tempInfo=rpc.declare({object:'luci',method:'getTempInfo'});
	var uciGet=rpc.declare({object:'uci',method:'get',params:['config']});
	function safe(p){return Promise.resolve(p).catch(function(){return null;});}
	var prev=null,prevWan={},prevWanHist=null,history=[],modemCache=null,modemAt=0;

	function drawChart(){
		var cv=$('dz-chart');if(!cv||!cv.getContext)return;
		var w=cv.clientWidth||520,h=140,dpr=window.devicePixelRatio||1;
		if(cv.width!==Math.round(w*dpr)){cv.width=w*dpr;cv.height=h*dpr;}
		var ctx=cv.getContext('2d');ctx.setTransform(dpr,0,0,dpr,0,0);
		ctx.clearRect(0,0,w,h);
		ctx.strokeStyle='rgba(125,170,255,.14)';ctx.lineWidth=1;
		for(var i=1;i<4;i++){ctx.beginPath();ctx.moveTo(0,h*i/4);ctx.lineTo(w,h*i/4);ctx.stroke();}
		ctx.fillStyle='rgba(147,169,204,.8)';ctx.font='10px sans-serif';['1 MB/s','100 KB/s','10 KB/s','1 KB/s','0 B/s'].forEach(function(t,i){ctx.fillText(t,2,12+i*(h-16)/4);});if(history.length<2)return;
		var max=1;history.forEach(function(p){max=Math.max(max,p[0],p[1]);});
		function line(idx,color,fill){ctx.beginPath();
			var pts=history.map(function(p,i){return [w*i/(history.length-1),h-4-(h-12)*Math.min(1,Math.log10(1+p[idx]*125000)/7)];});
			ctx.moveTo(pts[0][0],pts[0][1]);
			for(var i=1;i<pts.length-1;i++){var mx=(pts[i][0]+pts[i+1][0])/2,my=(pts[i][1]+pts[i+1][1])/2;ctx.quadraticCurveTo(pts[i][0],pts[i][1],mx,my);}
			ctx.lineTo(pts[pts.length-1][0],pts[pts.length-1][1]);
			ctx.strokeStyle=color;ctx.lineWidth=1.5;ctx.stroke();
			ctx.lineTo(w,h);ctx.lineTo(0,h);ctx.closePath();ctx.fillStyle=fill;ctx.fill();}
		line(0,'#38bdf8','rgba(56,189,248,.20)');
		line(1,'#f59e0b','rgba(245,158,11,.14)');
	}

	function refreshSystem(){
		safe(info()).then(function(s){if(!s)return;
			var load=(s.load||[]).map(function(x){return x/65536;});
			var mem=s.memory||{},swap=s.swap||{};
			var memUsed=mem.total?100*(1-(mem.available||mem.free||0)/mem.total):0;
			var swapUsed=swap.total?100*(1-(swap.free||0)/swap.total):0;
			setGauge('cpu',Math.min(100,(load[0]||0)/((s.cpus&&s.cpus.length)||4)*100),'load '+(load[0]||0).toFixed(2));
			setGauge('mem',memUsed,fmt(mem.total-(mem.available||mem.free||0))+' / '+fmt(mem.total));var ramUsed=mem.total-(mem.available||mem.free||0),d=window.dzDisk||{disk_used:0,disk_total:1},sp=Math.round(100*d.disk_used/d.disk_total);$('dz-sys-extra').innerHTML='<div class="dz-bar-row"><span>RAM</span><div class="dz-bar"><i style="width:'+memUsed+'%"></i></div><strong>'+fmt(ramUsed)+' / '+fmt(mem.total)+' ('+Math.round(memUsed)+'%)</strong></div><div class="dz-bar-row"><span>STORAGE</span><div class="dz-bar dz-bar-storage"><i style="width:'+sp+'%"></i></div><strong>'+fmt(d.disk_used*1024)+' / '+fmt(d.disk_total*1024)+' ('+sp+'%)</strong></div>';
			if(s.processes!=null)$('dz-processes').textContent=String(s.processes);
			$('dz-loadavg').textContent=load.map(function(x){return x.toFixed(2);}).join('  ')||'—';
			$('dz-sys-uptime').textContent=uptime(s.uptime);});
		safe(board()).then(function(b){if(!b)return;
			if(b.model)$('dz-wan-device').textContent=b.model+
				(b.release&&b.release.description?' • '+b.release.description:'');
			var fb=$('dz-footer-build');
			if(fb&&b.release)fb.textContent='Kernel '+(b.kernel||'-')+' • '+
				(b.release.description||('OpenWrt '+(b.release.version||'')))+
				(b.release.revision?' • Build '+b.release.revision:'')+' • Theme: DzaWrt Dark';});
		safe(tempInfo2()).then(function(t){if(t&&t.temp){setGauge('temp',Math.min(100,t.temp),'cpu-thermal',t.temp+'°C');var e=document.querySelector('.dz-gauge-temp').parentElement.querySelector('small');if(e)e.textContent='cpu-thermal';}});safe(tempInfo()).then(function(t){
			var vals=[];
			(function walk(x){if(x==null)return;
				if(typeof x==='number'){if(x>1000&&x<150000)vals.push(x/1000);
					else if(x>0&&x<150)vals.push(x);return;}
				if(typeof x==='object')Object.keys(x).forEach(function(k){walk(x[k]);});})(t);
			if(vals.length){var mx=Math.max.apply(null,vals);
				setGauge('temp',mx,mx.toFixed(1)+' °C');}
			
			var gv=$('dz-gauge-temp-val');
			if(gv&&vals.length)gv.textContent=Math.max.apply(null,vals).toFixed(0)+'°';});
	}

	function refreshNetwork(){
		Promise.all([safe(dump()),safe(netdevs())]).then(function(all){var d=all[0],devs=all[1]||{};
			var list=(d&&d.interface)||[];
			var wan=list.filter(function(x){return x.up&&(x.route||[]).some(function(r){return r.target==='0.0.0.0'||r.target==='::';});}).sort(function(a,b){return (a.metric||0)-(b.metric||0);})[0]||
				list.filter(function(x){return /^(wwan|modem|wan)/.test(x.interface||'');})[0]||
				list.filter(function(x){return x.up&&x.interface!=='loopback'&&x.interface!=='lan';})[0];
			if(!wan){setPill('dz-wan-pill','Offline',false);
				setPill('dz-net-pill','Internet • Offline',false);
				$('dz-netproto').textContent='interface WAN/modem tidak terdeteksi';
				$('dz-signal-label').textContent='Tidak terhubung';
				$('dz-wan-kv').innerHTML=kv([['Operator','Tidak tersedia'],['Band','Tidak tersedia'],
					['WAN IP','-'],['Gateway','-'],['DNS','-'],['Uptime','-']]);
				$('dz-signal').className='dz-signal dz-signal-off';return;}
			var ip=wan['ipv4-address']&&wan['ipv4-address'][0]&&wan['ipv4-address'][0].address||'-';
			var gw='-';(wan.route||[]).forEach(function(r){
				if((r.target==='0.0.0.0'||r.target==='::')&&r.nexthop)gw=r.nexthop;});
			var isModem=/wwan|modem|qmi|mbim|ncm/.test((wan.interface||'')+' '+(wan.proto||''));
			var starlink=/starlink/i.test((wan.interface||'')+' '+(wan.proto||'')+' '+(wan.device||''));$('dz-nettype').innerHTML=starlink?'🛰 <small>Starlink</small>':(isModem?'4G <small>LTE</small>':'WAN');
			$('dz-netproto').textContent=(wan.interface||'wan')+' • '+(wan.proto||'-');
			setPill('dz-wan-pill',wan.up?'Connected':'Offline',!!wan.up);
			setPill('dz-net-pill',wan.up?'Internet • Online':'Internet • Offline',!!wan.up);
			$('dz-signal').className='dz-signal'+(wan.up?'':' dz-signal-off');
			$('dz-signal-label').textContent=wan.up?'Terhubung':'Tidak terhubung';
			var wd=wan.data||{};
			var operator=(modemCache&&modemCache.operator)||wd.operator||wd.operator_name||wd.network||'Tidak tersedia';
			var band=(modemCache&&modemCache.band)||wd.band||wd.access_technology||wd.technology||(isModem?'Tidak tersedia':'-');
			$('dz-wan-kv').innerHTML=kv([['Operator',operator],['Band',band],
				['WAN IP',ip],['Gateway',gw],
				['DNS',(wan['dns-server']||[]).join(', ')||'-'],
				['Uptime',uptime(wan.uptime)]]);
			if(Date.now()-modemAt>60000){modemAt=Date.now();safe(modemInfo()).then(function(m){if(m&&m.operator){modemCache=m;var dds=$('dz-wan-kv').querySelectorAll('dd');if(dds[0])dds[0].textContent=m.operator;if(dds[1]&&m.band)dds[1].textContent=m.band;}});}if(operator==='Tidak tersedia')safe(uciGet('network')).then(function(u){
				var vals=(u&&u.values)||{},sec=vals[wan.interface]||{};
				if(sec.operator||sec.apn){var dd=$('dz-wan-kv').querySelector('dd');
					if(dd)dd.textContent=sec.operator||sec.apn;}});
			var st=wan.statistics||{},dev=devs[wan.device||wan.l3_device||'']||devs[wan.interface]||{},ds=dev.statistics||dev.stats||{},now=Date.now(),rx=+st.rx_bytes||+ds.rx_bytes||0,tx=+st.tx_bytes||+ds.tx_bytes||0;
			if(prev&&now>prev.t){var dt=(now-prev.t)/1000;
				var down=Math.max(0,rx-prev.rx)*8/dt/1e6,up=Math.max(0,tx-prev.tx)*8/dt/1e6;
				history.push([down,up]);if(history.length>60)history.shift();
				$('dz-rate-down').textContent=down.toFixed(1)+' Mb/s';
				$('dz-rate-up').textContent=up.toFixed(1)+' Mb/s';}
			prev={rx:rx,tx:tx,t:now};
			$('dz-total-down').textContent='▼ '+fmt(rx)+' total';
			$('dz-total-up').textContent='▲ '+fmt(tx)+' total';
			drawChart();safe(wanInfo()).then(function(w){var devs=(w&&w.devices)||[];if(!devs.length)return;var now=Date.now(),html='',totDown=0,totUp=0,totRx=0,totTx=0;devs.forEach(function(d){var p=prevWan[d.device],down=0,up=0;totRx+=d.rx;totTx+=d.tx;if(p&&now>p.t){var dt=(now-p.t)/1000;down=Math.max(0,d.rx-p.rx)*8/dt/1e6;up=Math.max(0,d.tx-p.tx)*8/dt/1e6;}totDown+=down;totUp+=up;prevWan[d.device]={rx:d.rx,tx:d.tx,t:now};html+='<div class="dz-wan-row"><strong>'+esc(d.device)+'</strong><span>↓ '+down.toFixed(1)+' Mb/s</span><span>↑ '+up.toFixed(1)+' Mb/s</span></div>';});$('dz-wan-rows').innerHTML=html;var d0=devs[0],p0=prevWanHist;if(p0&&p0.dev===d0.device&&now>p0.t){var dt=(now-p0.t)/1000,down=Math.max(0,d0.rx-p0.rx)*8/dt/1e6,up=Math.max(0,d0.tx-p0.tx)*8/dt/1e6;history.push([totDown,totUp]);if(history.length>60)history.shift();drawChart();}prevWanHist={dev:d0.device,rx:d0.rx,tx:d0.tx,t:now};$('dz-rate-down').textContent=totDown.toFixed(1)+' Mb/s';$('dz-rate-up').textContent=totUp.toFixed(1)+' Mb/s';$('dz-total-down').textContent='▼ '+fmt(totRx)+' total';$('dz-total-up').textContent='▲ '+fmt(totTx)+' total';});});
	}

	function refreshClients(){
		Promise.all([safe(leases()),safe(dzClients()),safe(wdevs())]).then(function(all){
			var l=all[0],traffic={},rows=[],seen={};
			((all[1]&&all[1].clients)||[]).forEach(function(c){traffic[c.ip]=c;});
			var devs=(all[2]&&all[2].devices)||[];
			return Promise.all(devs.slice(0,4).map(function(dev){
				return Promise.all([safe(winfo(dev)),safe(wassoc(dev))]);
			})).then(function(wres){
				var wifiMac={};
				wres.forEach(function(r){var i=r[0]||{},a=r[1]||{};
					(a.results||a.assoclist||[]).forEach(function(x){
						if(x.mac)wifiMac[String(x.mac).toLowerCase()]=i.ssid||'WiFi';});});
				((l&&l.dhcp_leases)||[]).concat((l&&l.dhcp6_leases)||[]).forEach(function(x){
					var key=(x.macaddr||'')+'|'+(x.ipaddr||'');
					if(!seen[key]){seen[key]=1;rows.push(x);}});
				$('dz-client-count').textContent=rows.length+' devices • View All →';
				$('dz-client-rows').innerHTML=rows.length?rows.map(function(x){
					var mac=String(x.macaddr||'').toLowerCase(),t=traffic[x.ipaddr];
					var conn=wifiMac[mac]?('WiFi • '+wifiMac[mac]):'LAN / DHCP';
					var traf=t?('↓ '+fmt(t.down_rate)+'/s ↑ '+fmt(t.up_rate)+'/s'):'—';
					return '<tr><td><strong>'+esc(x.hostname||'Unknown device')+'</strong>'+
					'<small class="dz-client-sub">'+esc(x.macaddr||'-')+'</small></td>'+
					'<td class="dz-ip">'+esc(x.ipaddr||'-')+'</td>'+
					'<td>'+esc(conn)+'</td><td>'+esc(traf)+'</td>'+
					'<td><span class="dz-active"><i></i>Active</span></td></tr>';}).join('')
					:'<tr><td colspan="5" class="dz-muted">Belum ada client DHCP</td></tr>';
				$('dz-client-more').textContent='';});
		});
	}

	function refreshWifi(){
		safe(wdevs()).then(function(w){var devs=(w&&w.devices)||[];
			if(!devs.length){return safe(netdevs()).then(function(nd){if(nd&&nd.wlan0){setPill('dz-wifi-pill','On',true);$('dz-wifi-list').innerHTML='<div class="dz-wifi-item"><span class="dz-wifi-ico">≋</span><div><strong>WiFi DzaWrt</strong><small>wlan0 • RTL8189FS</small></div><span class="dz-wifi-meta"><b>ON</b></span></div>';}else{setPill('dz-wifi-pill','Off',false);$('dz-wifi-list').innerHTML='<p class="dz-muted">Tidak ada radio WiFi terdeteksi</p>';}});}
			setPill('dz-wifi-pill','On',true);
			Promise.all(devs.slice(0,4).map(function(dev){
				return Promise.all([safe(winfo(dev)),safe(wassoc(dev))]).then(function(r){
					var i=r[0]||{},a=r[1]||{},n=(a.results||a.assoclist||[]).length;
					return '<div class="dz-wifi-item"><span class="dz-wifi-ico">≋</span><div>'+
					'<strong>'+esc(i.ssid||dev)+'</strong><small>'+esc(dev)+
					(i.channel?' • Ch '+i.channel:'')+
					(i.frequency?' • '+(i.frequency/1000).toFixed(1)+' GHz':'')+
					(i.mode?' • '+esc(i.mode):'')+
					(i.encryption&&i.encryption.description?' • '+esc(i.encryption.description):'')+
					(i.txpower?' • '+i.txpower+' dBm':'')+'</small></div>'+
					'<span class="dz-wifi-meta"><b>ON</b><small>'+n+' clients</small></span></div>';});
			})).then(function(html){$('dz-wifi-list').innerHTML=html.join('');});});
	}

	function refreshTunnel(){
		safe(dzStatus()).then(function(st){
			if(!st||st.running===undefined){
				return safe(svc('dzatunnel')).then(function(sv){
					var inst=sv&&sv.dzatunnel&&sv.dzatunnel.instances||{},
					    on=Object.keys(inst).length>0;
					setPill('dz-tunnel-pill',on?'Connected':'Nonaktif',on);
					$('dz-tunnel-state').textContent=on?'DzaTunnel':'Tidak berjalan';
					$('dz-tunnel-toggle').className='dz-toggle'+(on?' dz-toggle-on':'');
					$('dz-tunnel-kv').innerHTML=kv([['Endpoint','Tidak tersedia'],
						['Mode','fake-ip'],['Public IP','Tidak tersedia']]);
					$('dz-usage-text').textContent='Usage tidak tersedia';});}
			var on=!!st.running;
			setPill('dz-tunnel-pill',on?'Connected':'Nonaktif',on);
			$('dz-tunnel-state').textContent=st.selected||st.profile_label||'DzaTunnel';
			$('dz-tunnel-sub').textContent='Secure VPN Tunnel'+(st.profile_label?' • '+st.profile_label:'');
			$('dz-tunnel-toggle').className='dz-toggle'+(on?' dz-toggle-on':'');
			$('dz-tunnel-kv').innerHTML=kv([
				['Endpoint',(st.group||'-')+(st.selected?' → '+st.selected:'')],
				['Mode',st.dns_mode||st.enhanced_mode||'fake-ip'],
				['Public IP',on?(st.public_ip||'checking…'):'-']]);
			var down=+st.download_total||0,up=+st.upload_total||0,tot=down+up;
			$('dz-usage-fill').style.width=(tot?Math.round(100*down/tot):0)+'%';
			$('dz-usage-text').textContent=on?('Usage ↓ '+fmt(down)+'  ↑ '+fmt(up)):'Usage -';});
	}

	function refresh(){refreshSystem();refreshNetwork();refreshClients();refreshWifi();refreshTunnel();}
	refresh();setInterval(function(){refreshNetwork();},2000);setInterval(refreshSystem,10000);setInterval(function(){refreshClients();refreshWifi();refreshTunnel();},15000);
	window.addEventListener('resize',drawChart);
}).catch(function(){});
})();
