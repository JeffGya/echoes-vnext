// Runs the preview page's own makeLut() (copied verbatim from thread-bead-assembly-preview.html) in node.
const fs = require('fs');
const OUT=[0x2B,0x16,0x08],STOPS=[0.12,0.52,0.90];
function lerp(a,b,t){return a+(b-a)*t}
function sstep(a,b,x){const t=Math.min(1,Math.max(0,(x-a)/(b-a)));return t*t*(3-2*t)}
function makeLut(ramp){
 const L=new Uint8ClampedArray(768);
 for(let v=0;v<256;v++){
  const x=v/255;let c;
  if(!ramp)c=[v,v,v];
  else if(x<=STOPS[0])c=ramp[0];
  else if(x<=STOPS[1]){const t=(x-STOPS[0])/(STOPS[1]-STOPS[0]);c=ramp[0].map((q,i)=>lerp(q,ramp[1][i],t))}
  else if(x<=STOPS[2]){const t=(x-STOPS[1])/(STOPS[2]-STOPS[1]);c=ramp[1].map((q,i)=>lerp(q,ramp[2][i],t))}
  else c=ramp[2];
  const w=sstep(0.09,0.15,x);
  for(let i=0;i<3;i++)L[v*3+i]=lerp(OUT[i],c[i],w);
 }
 return L;
}
const hex=h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16));
const pal=JSON.parse(fs.readFileSync(__dirname+'/round2_palette_from_preview.json')).new;
const res={};
for(const [v,t] of [['wisdom','clean'],['forgiveness','compromised'],['humility','broken']])
  res[v+'/'+t]=Array.from(makeLut(pal[v][t].map(hex)));
res['grey']=Array.from(makeLut(null));
fs.writeFileSync(process.argv[2],JSON.stringify(res));
