'use strict';
'require view';
return view.extend({
 render:function(){
  return E('div',{},[
   E('link',{rel:'stylesheet',href:'/luci-static/dzawrt-dashboard/dashboard.css?v=6.5-r1'}),
   E('div',{id:'dz-dashboard-root'}),
   E('script',{src:'/luci-static/dzawrt-dashboard/dashboard.js?v=6.5-r1'})
  ]);
 },
 handleSaveApply:null,handleSave:null,handleReset:null
});
