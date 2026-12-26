// Gera os sons do Despertar, contra-golpe, quadro de impacto e rolagem, e trata a voz do narrador.
// node gera_sons.cjs <pasta com as falas cruas> <assets/audio>
const fs=require('fs'),path=require('path');const [,,VOZ,OUT]=process.argv;const SR=44100,PI2=Math.PI*2;
let sd=12345;const rnd=()=>{sd=(sd*1103515245+12345)&0x7fffffff;return sd/0x3fffffff-1};
const buf=s=>new Float64Array(Math.round(s*SR));
const add=(d,s,g=1,t=0)=>{const o=Math.round(t*SR);for(let i=0;i<s.length&&i+o<d.length;i++)d[i+o]+=s[i]*g;return d};
const env=(b,a,k)=>b.map((v,i)=>{const t=i/SR;return v*Math.min(1,t/a)*Math.exp(-t*k)});
const ruido=s=>buf(s).map(rnd);
const varre=(s,f0,f1,k=1)=>{let p=0;const b=buf(s);return b.map((_,i)=>{const x=1-Math.exp(-i/b.length*k*4);p+=(f0+(f1-f0)*x)/SR;return Math.sin(p*PI2)})};
function filtro(b,tipo,fc,q=0.8){let x1=0,x2=0,y1=0,y2=0;const f=typeof fc==='function'?fc:()=>fc;let c;return b.map((x,i)=>{if(i%32===0){const w=PI2*Math.min(20000,f(i/b.length))/SR,al=Math.sin(w)/(2*q),co=Math.cos(w),a0=1+al;const n=tipo==='lp'?[(1-co)/2,1-co,(1-co)/2]:tipo==='hp'?[(1+co)/2,-1-co,(1+co)/2]:[al,0,-al];c=[...n.map(v=>v/a0),-2*co/a0,(1-al)/a0]}const y=c[0]*x+c[1]*x1+c[2]*x2-c[3]*y1-c[4]*y2;x2=x1;x1=x;y2=y1;y1=y;return y})}
function sala(b,cauda,molhado){const n=buf(b.length/SR+cauda),o=add(new Float64Array(n.length),b);const w=new Float64Array(n.length);for(const [d,g] of [[.0297,.78],[.0371,.76],[.0411,.74],[.0437,.72]]){const L=Math.round(d*SR),q=new Float64Array(n.length);let lp=0;for(let i=0;i<q.length;i++){const f=i>=L?q[i-L]:0;lp+=(f-lp)*.45;q[i]=(o[i]||0)+lp*g}add(w,q,.25)}for(const L of [221,75]){const c=w.slice(),y=new Float64Array(w.length);for(let i=0;i<w.length;i++){y[i]=-.6*c[i]+(i>=L?c[i-L]+.6*y[i-L]:0)}w.set(y)}return add(o,w,molhado)}
const sat=(b,g)=>b.map(v=>Math.tanh(v*g));
const sino=(s,f,k)=>{const b=buf(s);for(const [m,g] of [[1,1],[2.01,.6],[2.76,.5],[4.07,.3],[5.4,.22],[6.8,.12]]){const p=rnd()*3;for(let i=0;i<b.length;i++){const t=i/SR;b[i]+=Math.sin(PI2*f*m*t+p)*g*Math.exp(-t*k*(.6+m*.4))}}return b};
const rms=b=>Math.sqrt(b.reduce((a,v)=>a+v*v,0)/b.length);
function rmsForte(b){let m=0;const w=Math.round(.1*SR);for(let i=0;i<Math.max(1,b.length-w);i+=w>>1)m=Math.max(m,rms(b.slice(i,i+w)));return m}
function salva(n,b,alvo){ // alvo: rms do trecho mais forte; pico no maximo 0.89
 let g=alvo/rmsForte(b),p=0;b=b.map(v=>{v*=g;return Math.abs(v)>.6?Math.sign(v)*(.6+.29*Math.tanh((Math.abs(v)-.6)/.29)):v});
 let f=b.length;while(f>1&&Math.abs(b[f-1])<.002)f--;b=b.slice(0,f);const fd=Math.min(b.length,1300);for(let i=0;i<fd;i++)b[b.length-1-i]*=i/fd;
 for(const v of b)p=Math.max(p,Math.abs(v));const o=Buffer.alloc(44+b.length*2);o.write('RIFF');o.writeUInt32LE(36+b.length*2,4);o.write('WAVEfmt ',8);o.writeUInt32LE(16,16);o.writeUInt16LE(1,20);o.writeUInt16LE(1,22);o.writeUInt32LE(SR,24);o.writeUInt32LE(SR*2,28);o.writeUInt16LE(2,32);o.writeUInt16LE(16,34);o.write('data',36);o.writeUInt32LE(b.length*2,40);b.forEach((v,i)=>o.writeInt16LE(Math.round(v*32767),44+i*2));fs.writeFileSync(path.join(OUT,n+'.wav'),o);
 console.log(n.padEnd(15),(b.length/SR).toFixed(2)+'s','pico',p.toFixed(2),'rms',rms(b).toFixed(3),'forte',rmsForte(b).toFixed(3))}
// Despertar: ar sugado para dentro, pancada grave, sinos do relogio e um acorde que sobe
{let b=buf(1.9);const ar=filtro(ruido(.28),'bp',x=>300+x*x*5000,1.2).map((v,i,a)=>v*Math.pow(i/a.length,2.5));add(b,ar,2.2);
 add(b,env(varre(1.1,150,34,2),.002,4),1.5,.27);add(b,env(filtro(ruido(.8),'lp',x=>5000*Math.exp(-x*5)+150),.001,6),1.3,.27);
 [[220,.5],[329.6,.42],[440,.36],[659.3,.25]].forEach(([f,g],i)=>add(b,sino(1.5,f,2.6),g*.5,.3+i*.075));
 for(const f of [110,164.8,220,277.2]){let p=0;const c=buf(1.4).map((_,i)=>{p+=f*(1+.004*Math.sin(i/SR*31))/SR;return (p%1)*2-1});add(b,env(filtro(c,'lp',x=>300+3200*Math.sin(Math.PI*Math.min(1,x*1.3))),.18,1.8),.16,.3)}
 salva('desperta',sala(sat(b,1.1),.7,.35),.46)}
// Contra-golpe: tranco seco com lamina de metal
{let b=buf(.55);add(b,env(varre(.3,210,55,3),.001,13),1.3);add(b,env(filtro(ruido(.09),'hp',2200),.0005,45),1.1);add(b,sino(.5,1180,9),.3,.008);add(b,sino(.4,1763,12),.2,.03);salva('contra',sala(sat(b,1.5),.25,.2),.48)}
// Quadro de impacto: rasgo de papel, pancada e silencio que zune
{let b=buf(1.3);add(b,env(filtro(ruido(.2),'bp',x=>6500-4500*x,.7),.001,16),1.4);add(b,env(varre(1,120,28,3),.001,4.5),1.9);add(b,env(filtro(ruido(.35),'lp',900),.001,10),1.6);add(b,env(filtro(ruido(.05),'hp',3000),.0003,70),1.2);salva('impacto',sala(sat(b,1.9),.6,.3),.58)}
// Rolagem: pano girando e o pe no chao
{let b=buf(.42);const s=filtro(ruido(.34),'bp',x=>500+1500*Math.sin(Math.PI*x),1).map((v,i,a)=>v*Math.pow(Math.sin(Math.PI*i/a.length),1.5)*(.65+.35*Math.sin(i/a.length*19)));add(b,s,1.4);add(b,env(varre(.12,130,60,3),.002,30),.7,.26);salva('rola',b,.16)}
// fim do Despertar: a forca se esvai
{let b=buf(.9);add(b,env(varre(.8,520,130,1),.01,4),.5);add(b,env(filtro(ruido(.8),'bp',x=>2600*(1-x)+200,1.4),.02,4),.9);add(b,sino(.7,330,5),.25);salva('desperta_fim',sala(b,.4,.35),.16)}
// ---------------- narrador
function le(f){const d=fs.readFileSync(f);let o=12;while(d.toString('latin1',o,o+4)!=='data')o+=8+d.readUInt32LE(o+4);const n=Math.min(d.readUInt32LE(o+4),d.length-o-8)>>1,b=new Float64Array(n);for(let i=0;i<n;i++)b[i]=d.readInt16LE(o+8+i*2)/32768;let a=0,z=n;while(a<n&&Math.abs(b[a])<.012)a++;while(z>a&&Math.abs(b[z-1])<.012)z--;return b.slice(Math.max(0,a-150),z)}
const re=(b,v)=>new Float64Array(Math.floor(b.length/v)).map((_,i)=>{const x=i*v,k=x|0;return b[k]+((b[k+1]||0)-b[k])*(x-k)});
function grave(b,r){const L=2600,q=new Float64Array(b.length);const at=x=>{if(x<0)return 0;const k=x|0;return (b[k]||0)+((b[k+1]||0)-(b[k]||0))*(x-k)};for(let i=0;i<b.length;i++){for(const o of [0,.5]){const f=((i*(1-r))/L+o)%1;q[i]+=at(i-f*L)*Math.pow(Math.sin(Math.PI*f),2)}}return q}
function comprime(b){let e=0;return b.map(v=>{const a=Math.abs(v);e+=(a-e)*(a>e?.02:.0006);return v*Math.min(9,.3/Math.pow(Math.max(e,.02),.72))})}
for(const [n,v] of [['round1',.86],['round2',.86],['round3',.86],['lute',.8],['ko',.8],['perfeito',.82],['despertar',.8],['tempo',.82]]){
 let c=re(le(path.join(VOZ,n+'.wav')),v);c=filtro(c,'hp',75);let m=add(c.slice(),grave(c,.7),.75);add(m,grave(c,.5),.3);m=comprime(m);
 m=add(filtro(m,'lp',7500),filtro(m,'bp',2600,.9),.55);m=sat(m,1.5);
 const e=buf(m.length/SR+.45);add(e,m);add(e,filtro(m,'lp',2200),.22,.13);add(e,filtro(m,'lp',1500),.1,.27);
 if(!n.startsWith('round'))add(e,env(varre(.5,90,38,2),.004,7),.5);
 salva('voz_'+n,sala(e,.5,.2),.38)}
