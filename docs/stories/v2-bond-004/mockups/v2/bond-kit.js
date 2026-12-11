/* V2-BOND-004 mockup v2: shared helpers. All text drawn by scenes is a WORKING LABEL, AGENT-WRITTEN, not approved. */
(function(){
const Kit=window.Kit={};
const P=new URLSearchParams(location.hash.slice(1));
const ctl=Kit.ctl={size:P.get('size')==='1920'?1920:1280,cb:P.get('cb')||'none',rm:P.get('rm')==='1'||(window.matchMedia&&matchMedia('(prefers-reduced-motion: reduce)').matches)};
Kit.WL='WORKING LABEL, AGENT-WRITTEN, not approved';
const clamp=Kit.clamp=(x,a,b)=>Math.min(b,Math.max(a,x));
const el=Kit.el=(tag,cls,parent,html)=>{const e=document.createElement(tag);if(cls)e.className=cls;if(html!==undefined)e.innerHTML=html;if(parent)parent.appendChild(e);return e;};
Kit.dims=()=>ctl.size===1920?{W:1536,H:864}:{W:1280,H:720};
Kit.speed=+P.get('speed')||1;
Kit.sleep=s=>ctl.rm?Promise.resolve():new Promise(r=>setTimeout(r,s*1000*Kit.speed));
Kit.anim=(e,kf,o)=>e.animate(kf,Object.assign({fill:'forwards',easing:'ease-out'},o,{duration:ctl.rm?0:(o.duration!==undefined?o.duration:.3)*1000*Kit.speed}));
window.addEventListener('error',e=>{let d=document.getElementById('errs');if(!d){d=el('div','',document.body);d.id='errs';d.style.cssText='position:fixed;left:0;bottom:0;background:#900;color:#fff;font:12px monospace;padding:6px;z-index:99'}d.textContent+=(e.message||'error')+' @'+(e.lineno||'')+' '});

/* ---------- icons: plain ink shapes, no hue meaning ---------- */
const INK='#3D2817';
Kit.ico={
 coin:(s=16)=>`<svg width="${s}" height="${s}" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="8" fill="#D4AF37" stroke="${INK}" stroke-width="2"/><circle cx="10" cy="10" r="3.6" fill="none" stroke="${INK}" stroke-width="1.6"/></svg>`,
 pause:(s=16,c=INK)=>`<svg width="${s}" height="${s}" viewBox="0 0 20 20" aria-hidden="true"><rect x="4.5" y="3.5" width="4" height="13" rx="1.2" fill="${c}"/><rect x="11.5" y="3.5" width="4" height="13" rx="1.2" fill="${c}"/></svg>`,
 spark:(s=16)=>`<svg width="${s}" height="${s}" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="4.5" fill="none" stroke="${INK}" stroke-width="2"/><path d="M10 1.5V4.5M10 15.5V18.5M1.5 10H4.5M15.5 10H18.5M4 4L6 6M14 14L16 16M16 4L14 6M6 14L4 16" stroke="${INK}" stroke-width="1.6" stroke-linecap="round"/></svg>`,
 seat:(s=16,c=INK)=>`<svg width="${s}" height="${s}" viewBox="0 0 20 20" aria-hidden="true"><rect x="2" y="7" width="16" height="4" rx="1.2" fill="${c}"/><rect x="4" y="11" width="2.6" height="6" fill="${c}"/><rect x="13.4" y="11" width="2.6" height="6" fill="${c}"/></svg>`,
 thin:(s=16)=>`<svg width="${s}" height="${s}" viewBox="0 0 20 20" aria-hidden="true"><path d="M2 8.5H18" stroke="${INK}" stroke-width="3.2" stroke-linecap="round"/><path d="M2 14.5H18" stroke="${INK}" stroke-width="1.4" stroke-linecap="round"/></svg>`,
 hand:(s=20)=>`<svg width="${s}" height="${s}" viewBox="0 0 24 24" aria-hidden="true"><g fill="#F5F1E7" stroke="${INK}" stroke-width="1.5" stroke-linejoin="round"><rect x="5" y="3.5" width="3.2" height="10" rx="1.6"/><rect x="8.6" y="1.8" width="3.2" height="11.6" rx="1.6"/><rect x="12.2" y="2.6" width="3.2" height="10.8" rx="1.6"/><rect x="15.8" y="4.6" width="3.2" height="9" rx="1.6"/><path d="M5 12.5 C5 17 7.5 21 12 21 C16.5 21 19 17 19 13 L19 12 Z"/><path d="M5.2 12.6 L2.8 9.6" stroke-linecap="round" fill="none"/></g></svg>`,
 chev:(dir,n,s=22)=>{const one=x=>`<path d="M${x} 4L${x+7} 11L${x} 18" fill="none" stroke="${INK}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>`;return `<svg class="chev" width="${n===2?s+8:s}" height="${s}" viewBox="0 0 ${n===2?30:22} 22" style="${dir<0?'transform:scaleX(-1)':''}" aria-hidden="true">${n===2?one(4)+one(15):one(8)}</svg>`;},
 arrow:(dir)=>`<svg width="18" height="14" viewBox="0 0 18 14" aria-hidden="true" style="flex:none"><path d="${dir<0?'M17 7H2M8 1L2 7L8 13':'M1 7H16M10 1L16 7L10 13'}" fill="none" stroke="${INK}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
 wave:(s=20)=>`<svg width="${s*1.3}" height="${s}" viewBox="0 0 26 20" aria-hidden="true"><path d="M2 7Q6.5 2 11 7T20 7T24 7M2 13Q6.5 8 11 13T20 13T24 13" fill="none" stroke="${INK}" stroke-width="2" stroke-linecap="round"/></svg>`,
 flatbar:(over,s=18)=>`<svg width="${s*1.4}" height="${s}" viewBox="0 0 28 18" aria-hidden="true"><path d="M3 ${over?15:3}H25" stroke="${INK}" stroke-width="3" stroke-linecap="round"/><path d="M6 ${over?9:9}H22" stroke="${INK}" stroke-width="2" stroke-linecap="round" opacity=".7"/></svg>`
};

/* ---------- bond line: five weights, one per friend tier (D-53). Ticks and the tier name are extra cues. ---------- */
Kit.WT=[0,2,3.5,5,6.5,8];
Kit.TIER=['','Familiar','Friendly','Trusted','Bonded','Kindred'];
Kit.NEG={1:'Wary',2:'Tense',3:'Resentful',4:'Rival',5:'Nemesis'};
Kit.bond=function(o){
 const w=o.w,t=o.tier||0,st=o.state||'rest',sw=Kit.WT[t]||3.5,col=o.color||'#C8A96E',bg=o.bg||'#1A271E',h=22,cy=11,cx=w/2;
 const dash=st==='dashed'?' stroke-dasharray="6 4"':'';
 let g='';
 const full=`M3 1L12 ${cy}H${w-12}L${w-3} 1`;
 if(st==='gap'||st==='gapwide'){
  const half=(st==='gapwide'?26:14);
  g+=`<path d="M3 1L12 ${cy}H${cx-half}" fill="none" stroke="${col}" stroke-width="3.5" stroke-linecap="butt" stroke-linejoin="round"/><path d="M${w-3} 1L${w-12} ${cy}H${cx+half}" fill="none" stroke="${col}" stroke-width="3.5" stroke-linecap="butt" stroke-linejoin="round"/>`;
 }else if(st==='cut'){
  const half=12;
  g+=`<path d="M3 1L12 ${cy}H${cx-half}L${cx-half-5} ${cy-sw/2-2}M${cx-half} ${cy}L${cx-half-5} ${cy+sw/2+2}" fill="none" stroke="${col}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round"/><path d="M${w-3} 1L${w-12} ${cy}H${cx+half}L${cx+half+5} ${cy-sw/2-2}M${cx+half} ${cy}L${cx+half+5} ${cy+sw/2+2}" fill="none" stroke="${col}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round"/>`;
 }else{
  g+=`<path d="${full}" fill="none" stroke="${col}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round"${dash}/>`;
  const n=t-1;
  for(let i=0;i<n;i++){const x=cx+(i-(n-1)/2)*7;g+=`<path d="M${x} ${cy+sw/2-.5}V${cy+sw/2+6}" stroke="${col}" stroke-width="2" stroke-linecap="round"/>`;}
  if(st==='nick'||o.nick){const d=sw*.85+1,nx=w*.3;g+=`<path d="M${nx-7} ${cy-sw/2-2}L${nx} ${cy-sw/2+d}L${nx+7} ${cy-sw/2-2}Z" fill="${bg}"/>`;}
 }
 return `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="display:block;overflow:visible" aria-hidden="true">${g}</svg>`;
};

/* ---------- geometry (same as the stage mockup v3) ---------- */
const cellXY=Kit.cellXY=(c,r)=>[64*(c+r)+64,32*(r-c)+32];
const key=(c,r)=>c+','+r;
const cheb=(a,b)=>Math.max(Math.abs(a[0]-b[0]),Math.abs(a[1]-b[1]));
Kit.floorVar=(c,r)=>{let h=(Math.imul(c|0,374761393)+Math.imul(r|0,668265263))|0;h=Math.imul(h^(h>>>13),1274126177);h^=h>>>16;return (h>>>0)&3;};
Kit.MAP={"walk":[[17,5],[18,5],[19,5],[20,5],[22,5],[23,5],[24,5],[25,5],[26,5],[27,5],[28,5],[29,5],[30,5],[17,6],[18,6],[19,6],[20,6],[21,6],[22,6],[23,6],[24,6],[25,6],[26,6],[27,6],[28,6],[29,6],[30,6],[18,7],[19,7],[20,7],[21,7],[22,7],[23,7],[24,7],[25,7],[26,7],[27,7],[28,7],[29,7],[30,7],[9,8],[10,8],[12,8],[17,8],[18,8],[19,8],[20,8],[21,8],[22,8],[23,8],[24,8],[25,8],[26,8],[27,8],[28,8],[29,8],[30,8],[9,9],[10,9],[11,9],[12,9],[13,9],[14,9],[15,9],[16,9],[17,9],[18,9],[19,9],[20,9],[21,9],[22,9],[23,9],[24,9],[25,9],[26,9],[27,9],[28,9],[29,9],[8,10],[9,10],[10,10],[11,10],[12,10],[13,10],[14,10],[15,10],[16,10],[17,10],[18,10],[19,10],[20,10],[21,10],[22,10],[23,10],[24,10],[25,10],[26,10],[27,10],[28,10],[29,10],[30,10],[9,11],[10,11],[11,11],[12,11],[13,11],[14,11],[15,11],[16,11],[17,11],[18,11],[19,11],[20,11],[21,11],[22,11],[23,11],[24,11],[25,11],[26,11],[27,11],[28,11],[29,11],[30,11],[8,12],[9,12],[10,12],[11,12],[12,12],[13,12],[14,12],[15,12],[16,12],[17,12],[18,12],[19,12],[20,12],[21,12],[22,12],[23,12],[25,12],[26,12],[28,12],[30,12],[40,12],[41,12],[8,13],[9,13],[10,13],[11,13],[12,13],[13,13],[14,13],[15,13],[16,13],[17,13],[18,13],[19,13],[20,13],[21,13],[22,13],[23,13],[40,13],[41,13],[9,14],[10,14],[11,14],[12,14],[13,14],[14,14],[15,14],[16,14],[17,14],[18,14],[19,14],[20,14],[21,14],[22,14],[23,14],[9,15],[11,15],[12,15],[14,15],[15,15],[17,15],[18,15],[19,15],[21,15],[16,30],[17,30],[16,31],[17,31]],"bridge":[],"start":[8,13]};

Kit.board=function(frame,o){
 const W=o.W,H=o.H,Z=o.zoom||1.3,cam=cellXY(o.cam[0],o.cam[1]),ax=W/2,ay=H/2-26;
 const scr=(c,r)=>{const w=cellXY(c,r);return[ax+Z*(w[0]-cam[0]),ay+Z*(w[1]-cam[1])];};
 const world=el('div','',frame);world.style.cssText='position:absolute;left:0;top:0;transform-origin:0 0;transform:translate('+(ax-Z*cam[0])+'px,'+(ay-Z*cam[1])+'px) scale('+Z+')';
 const L1=el('div','',world),L3=el('div','',world),L5=el('div','',world);
 const vis=(c,r)=>{const s=scr(c,r);return s[0]>-120*Z&&s[0]<W+120*Z&&s[1]>-100*Z&&s[1]<H+100*Z;};
 const cells=Kit.MAP.walk.filter(p=>vis(p[0],p[1])).sort((a,b)=>(a[1]-a[0])-(b[1]-b[0])||(a[0]+a[1])-(b[0]+b[1]));
 const hz=o.hazards||[],seen=o.seen||[];
 const out={scr,world,cueEls:{}};
 cells.forEach(p=>{
  const c=p[0],r=p[1],w=cellXY(c,r),place=e=>{e.style.left=(w[0]-64)+'px';e.style.top=(w[1]-34)+'px';};
  const h=hz.find(q=>q.c===c&&q.r===r);
  if(!h){const fl=el('div','t v'+Kit.floorVar(c,r),L1);place(fl);}
  else{const d=el('div','hz',L1,'<div class="hb '+h.type+'"></div>');place(d);if(h.type==='burning'&&o.cue){const cu=el('div','cu burning gouache',L5);cu.style.left=(w[0]-64)+'px';cu.style.top=(w[1]-34)+'px';out.cueEls[key(c,r)]=cu;}}
  const near=seen.some(q=>cheb([c,r],q)<=(o.fogR||3));
  if(!near){const f=el('div','t fg v'+Kit.floorVar(c,r),L3);place(f);f.style.opacity=.65;}
 });
 const tw=el('div','abs',frame);tw.style.cssText='position:absolute;width:0;height:0;z-index:5';
 tw.innerHTML='<div class="abs" style="left:-20px;top:12px;width:40px;height:16px;border-radius:50%;background:rgba(0,0,0,.38)"></div><div class="tok abs" style="left:-25px;top:-25px">P</div><div class="tokring abs"></div>';
 out.ring=tw.querySelector('.tokring');
 out.setParty=(c,r,dur)=>{const s=scr(c,r);tw.style.transition=(dur&&!ctl.rm)?`left ${dur}s linear,top ${dur}s linear`:'none';tw.style.left=s[0]+'px';tw.style.top=(s[1]-10)+'px';};
 out.setParty(o.party[0],o.party[1],0);
 return out;
};

Kit.hud=function(frame,W,o){
 const h=el('div','hud abs',frame,'<b>Turn '+(o.turn||1)+'</b><span>Objectives: 0 / 1</span><span>Exploring</span>');h.style.cssText+=';left:16px;top:16px;width:'+(W>1300?720:620)+'px';
 const b=el('div','badge abs',frame,'<i class="bar"></i><i class="dia"></i><span>Seek Signs</span>');b.style.left=(W-16-204)+'px';b.style.top='26px';
 const pk=el('div','packhud abs',frame);pk.style.left='16px';pk.style.top='80px';
 pk.innerHTML=Kit.ico.coin(24)+'<div><div class="pt">Pack</div><div class="pc"></div></div>';
 const pc=pk.querySelector('.pc');
 return {hud:h,pack:pk,setPack:(a,e)=>{pc.textContent='Ase '+a+'  ·  Ekwan '+e;}};
};
Kit.steps=function(frame,W,H,spent){
 const sr=el('div','stepsrow abs',frame,'<span>Steps</span><span class="ds"></span>');sr.style.left='0';sr.style.top=(H-212)+'px';
 const ds=sr.querySelector('.ds');
 const dia=(f,s)=>'<svg width="20" height="20" viewBox="0 0 20 20" style="display:block"><path d="M10 1L19 10L10 19L1 10Z" fill="'+f+'" stroke="'+s+'" stroke-width="2" stroke-linejoin="round"/></svg>';
 const dd=[];for(let i=0;i<5;i++){const d=el('div','',ds,dia('#C8A96E','#C8A96E'));dd.push(d);}
 const set=n=>dd.forEach((d,i)=>{d.innerHTML=i<n?dia('rgba(26,39,30,.9)','rgba(200,169,110,.55)'):dia('#C8A96E','#C8A96E');});
 set(spent||0);return {set,row:sr};
};
Kit.band=function(frame,W,H){const b=el('div','band abs',frame);b.style.cssText+=';left:0;top:'+(H-88)+'px;width:'+W+'px;height:88px;z-index:4';return b;};

/* Echo card. o: {i (slot), name, init, sts, stsCls, bench, lean:{dir,n}, distress, tilt, party, glyph} */
Kit.card=function(frame,H,o){
 const top=H-88+(o.bench?11.5:8);
 const c=el('div','card'+(o.bench?' bench':''),frame);c.style.left=(16+296*o.i)+'px';c.style.top=top+'px';c.style.zIndex=5;
 if(o.party){c.innerHTML='<div class="sq" style="background:transparent"><div class="tok" style="width:40px;height:40px;font-size:17px">P</div></div><div><div class="nm">The party</div></div><div class="gl"></div>';}
 else{
  c.innerHTML='<div class="sq" style="transform:rotate('+(o.tilt||0)+'deg)">'+o.init+'</div><div><div class="nm">'+o.name+'</div><div class="sts '+(o.stsCls||'')+'">'+o.sts+'</div></div><div class="mk"></div>';
  Kit.cardMarks(c,o);
 }
 
 return c;
};
Kit.cardMarks=function(c,o){
 const mk=c.querySelector('.mk');if(!mk)return;let h='';
 if(o.bench)h='<span class="seatpill" title="'+Kit.WL+'">'+Kit.ico.seat(16,'#F5F1E7')+'Sitting out</span>';
 else if(o.distress)h='<span class="hand" title="needs help">'+Kit.ico.hand(22)+'</span>';
 else if(o.lean&&o.lean.n)h=Kit.ico.chev(o.lean.dir,o.lean.n);
 mk.innerHTML=h;
 const sq=c.querySelector('.sq');if(sq)sq.style.transform='rotate('+(o.tilt||0)+'deg)';
};

Kit.glyphImg=(k)=>'art/'+(k==='held_up'?'glyph_held_up_arch':'stop_'+k)+'.png';



/* ---------- the path screen (stage mockup v3 layout) with the bond rail in the Echo bar. Shared by scenes 1, 2 and 3. ---------- */
Kit.path=function(frame,W,H,o){
 const X={W,H},seen=[];for(let c=8;c<=16;c++)seen.push([c,12]);
 X.B=Kit.board(frame,{W,H,zoom:1.3,cam:[13,12],party:o.party||[14,12],hazards:[{c:14,r:12,type:'burning'},{c:10,r:9,type:'binding'}],cue:true,seen});
 X.HU=Kit.hud(frame,W,{turn:o.turn||1});X.HU.setPack(o.pack.a,o.pack.e);
 X.ST=Kit.steps(frame,W,H,o.steps||0);
 Kit.band(frame,W,H);
 X.cParty=Kit.card(frame,H,{i:0,party:true});
 X.c=o.cards.map((c,i)=>Kit.card(frame,H,Object.assign({i:i+1},c)));
 const px=i=>16+296*i+30,rt=H-88+66;
 const mk=(a,b)=>{const e=el('div','abs',frame);const ox=(a===2?9:0),w=px(b)-px(a)-ox-(b===2?9:0);e.style.cssText+=';left:'+(px(a)+ox)+'px;top:'+rt+'px;z-index:4;pointer-events:none';e.dataset.w=w;return e;};
 X.bSA=mk(1,2);X.bAK=mk(2,3);
 X.tier=Object.assign({sa:3,ak:2,saS:'rest',akS:'rest',nickSA:false,nickAK:false},o.bonds||{});
 X.drawBonds=()=>{const t=X.tier,f=X.flash||[];
  const one=(e,tier,state,nick)=>{e.innerHTML=Kit.bond({w:+e.dataset.w,tier,state,nick,color:f.includes(e)?'#F5F1E7':'#C8A96E',bg:'#1A271E'});};
  one(X.bSA,t.sa,t.saS,t.nickSA);one(X.bAK,t.ak,t.akS,t.nickAK);
  X.bSA.title=t.sa?Kit.TIER[t.sa]:'';X.bAK.title=t.ak?Kit.TIER[t.ak]:'Wary';};
 X.drawBonds();
 const rowTop=H-168,gap=12,aw=170,bw=644,sw=150,x0=Math.round((W-(aw+bw+sw+2*gap))/2);
 X.row={x0,aw,bw,sw,gap,top:rowTop};
 X.adv=el('div','btn pri abs',frame);X.adv.style.cssText+=';left:'+x0+'px;top:'+rowTop+'px;width:'+aw+'px;height:56px';X.adv.setAttribute('role','button');
 X.ret=el('div','btn gh abs',frame,'To the Sanctum');X.ret.style.cssText+=';left:'+(x0+aw+bw+2*gap)+'px;top:'+rowTop+'px;width:'+sw+'px;height:56px';
 X.setAdv=mode=>{const a=X.adv;a.classList.toggle('dis',mode==='wait');a.tabIndex=mode==='wait'?-1:0;a.setAttribute('aria-disabled',mode==='wait');
  if(mode==='wait')a.innerHTML=Kit.ico.pause(20)+'<span title="'+Kit.WL+'">Waiting</span>';
  else if(mode==='rest')a.innerHTML=Kit.ico.pause(20)+'<span title="'+Kit.WL+'">Rest here</span>';
  else a.innerHTML='Advance &rarr;';};
 X.setAdv(o.adv||'adv');
 X.barBox=()=>{const h=clamp(Math.round(H*.10),72,112);return {left:x0+aw+gap,top:rowTop+28-h/2,width:bw,height:h,btn:clamp(Math.round(H*.078),56,72)};};
 return X;
};


/* ---------- choice bar: a parchment note in the Advance row. Equal buttons, plain arrows, 0.30 s guard, no focus during the guard, then focus on Go back (D-51, D-52, D-53). ---------- */
Kit.choiceBar=function(frame,X,o){
 const b=X.barBox(),bar=el('div','cbar',frame);bar.style.cssText+=';left:'+b.left+'px;top:'+b.top+'px;width:'+b.width+'px;height:'+b.height+'px';
 const coin=o.ase>0?`<span title="coin">${Kit.ico.coin(15)}-${o.ase}</span>`:'';
 bar.innerHTML=`<div class="who"><div class="sq">${o.init}</div><div><div class="nm">${o.name}</div><div class="ln"><span title="${Kit.WL}">${o.line}</span></div></div></div>
 <div class="opts">
  <button class="opt" data-k="back" type="button" aria-label="Go back. Costs ${o.ase} Ase, one rest, one damage."><div class="l1">${Kit.ico.arrow(-1)}<span title="${Kit.WL}">Go back</span></div><div class="l2">${coin}<span>${Kit.ico.pause(14)}Rest</span><span>${Kit.ico.spark(14)}-${o.dmg}</span></div><i class="g"></i></button>
  <button class="opt" data-k="keep" type="button" aria-label="Keep going. ${o.name} sits out of fights. Bonds get thinner."><div class="l1"><span title="${Kit.WL}">Keep going</span>${Kit.ico.arrow(1)}</div><div class="l2"><span>${Kit.ico.seat(15)}Sits out</span><span>${Kit.ico.thin(15)}Thinner</span></div><i class="g"></i></button>
 </div>`;
 const back=bar.querySelector('[data-k=back]'),keep=bar.querySelector('[data-k=keep]');back.style.height=keep.style.height=b.btn+'px';
 let guarding=false,timer=null;
 const C={bar,back,keep,show(instant){
  back.disabled=false;keep.disabled=false;guarding=true;
  Kit.anim(bar,[{opacity:0,transform:'translateY(29px)'},{opacity:1,transform:'translateY(0)'}],{duration:instant?0:.22});
  [back,keep].forEach(x=>{const g=x.querySelector('.g');Kit.anim(g,[{width:'0%'},{width:'100%'}],{duration:.30,easing:'linear'});});
  clearTimeout(timer);timer=setTimeout(()=>{guarding=false;back.focus({preventScroll:true});},300);
 },hide(){back.disabled=true;keep.disabled=true;return Kit.anim(bar,[{opacity:1},{opacity:0}],{duration:.18});}};
 [back,keep].forEach(x=>{
  x.onclick=ev=>{if(guarding){ev.preventDefault();return;}o.pick(x.dataset.k);};
  x.onkeydown=e=>{
   if(guarding){if(['Enter',' ','ArrowLeft','ArrowRight'].includes(e.key))e.preventDefault();return;}
   if(e.key==='ArrowRight'&&x===back){keep.focus();e.preventDefault();}
   if(e.key==='ArrowLeft'&&x===keep){back.focus();e.preventDefault();}
  };
 });
 C.isGuarding=()=>guarding;
 return C;
};

/* ---------- Resolve card (shared by the forced-leave scene, the bond reasons and the glow option) ---------- */
Kit.EMO={Steady:'steady',Shaken:'shaken',Hesitant:'hesitant',Strained:'strained'};
Kit.echoRow=(e)=>`<div class="ecrow${e.bench?' bench':''}"><div class="sq">${e.init}</div><div class="nm">${e.name}</div><span class="emo ${Kit.EMO[e.sts]||'steady'}">${e.sts}</span>${e.bench?'<span class="seatpill" title="'+Kit.WL+'" style="margin-left:auto">'+Kit.ico.seat(16,'#F5F1E7')+'Sitting out</span>':''}</div>`;
Kit.resolve=function(frame,W,H,o){
 el('div','scrim',frame).style.cssText+=';background:rgba(10,8,6,.62);z-index:30';
 const cw=Math.min(800,W-64),card=el('div','panel abs',frame);card.style.cssText+=';z-index:31;left:'+(W-cw)/2+'px;top:20px;width:'+cw+'px;height:'+(H-40)+'px;display:flex;flex-direction:column;overflow:hidden';
 let h='<div style="padding:16px 22px 0"><div class="rs-bn">'+(o.bannerIcon||'')+'<span title="'+Kit.WL+'">'+o.banner+'</span></div><div class="rs-sm"><span title="'+Kit.WL+'">'+o.summary+'</span></div>';
 if(o.strip)h+='<div class="sds" style="height:'+Math.max(72,Math.round(H*.10))+'px">'+Kit.ico.wave(26)+'<div style="flex:1;font-size:16px"><span title="'+Kit.WL+'">'+o.strip+'</span></div>'+(o.stripRight||'')+'</div>';
 h+='<div class="hr" style="margin-top:12px"></div></div><div class="rs-body" style="flex:1">'+(o.body||'')+'</div><div class="rs-foot">'+(o.foot||'<button class="pbtn" type="button">To Sanctum</button>')+'</div>';
 card.innerHTML=h;return card;
};

/* ---------- control strip helper ---------- */
Kit.seg=function(parent,label,opts,cur,pick){
 const g=el('div','grp',parent,'<span class="lbl">'+label+'</span>');
 opts.forEach(([id,txt])=>{const b=el('button',id===cur?'on':'',g,txt);b.type='button';b.setAttribute('aria-pressed',id===cur);b.onclick=()=>{pick(id);};});
 return g;
};

/* ---------- mount: build a frame of the right logical size, fit it to the window ---------- */
Kit.start=function(render){
 const holder=document.getElementById('holder');
 let frame=null,W=0,H=0;
 const fit=()=>{if(!frame)return;const vw=document.documentElement.clientWidth-32;const top=holder.getBoundingClientRect().top+scrollY;const vh=innerHeight-top-64;const s=clamp(Math.min(vw/W,vh/H),.4,1.25);frame.style.transform='scale('+s+')';holder.style.width=W*s+'px';holder.style.height=H*s+'px';};
 const mount=()=>{
  document.body.classList.toggle('rm',!!ctl.rm);
  ['grey','deut','prot'].forEach(k=>document.body.classList.remove('cb-'+k));
  if(ctl.cb!=='none')document.body.classList.add('cb-'+ctl.cb);
  holder.innerHTML='';const d=Kit.dims();W=d.W;H=d.H;
  const wrap=el('div','',holder);wrap.id='cbwrap';
  frame=el('div','',wrap);frame.id='frame';frame.style.cssText='width:'+W+'px;height:'+H+'px';
  Kit.frame=frame;
  render(frame,W,H);fit();
 };
 Kit.remount=mount;
 addEventListener('resize',fit);
 addEventListener('message',e=>{const d=e.data;if(d&&d.type==='bond-ctl'){const ps=ctl.size,pr=ctl.rm;Object.assign(ctl,d.ctl);if(ctl.size!==ps||ctl.rm!==pr)mount();else{['grey','deut','prot'].forEach(k=>document.body.classList.remove('cb-'+k));if(ctl.cb!=='none')document.body.classList.add('cb-'+ctl.cb);}}});
 mount();
};
})();
