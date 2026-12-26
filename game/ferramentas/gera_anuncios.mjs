// Anuncios rapidos do narrador (round, lute, nocaute, vitorias) com o VoxCPM2 na porta 8123.
// node gera_anuncios.mjs <pasta crua com narrador_ref_11.wav> <assets/audio> [leituras por grupo]
// Cada grupo e lido em sequencia, na mesma gravacao, e cortado nas pausas: palavra gerada sozinha muda de tom.
import fs from 'fs';import path from 'path';import{fileURLToPath}from'url';
const AQ=path.dirname(fileURLToPath(import.meta.url)),[,,CRU,OUT]=process.argv,N=+process.argv[4]||6;
const C=JSON.parse(fs.readFileSync(AQ+'/vozes_ia.json')).narrador;
async function tts(input,seed,ref){const b={input,seed};if(ref)b.speaker_ref_b64=ref.toString('base64');const r=await fetch('http://127.0.0.1:8123/tts',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(b)});if(!r.ok)throw new Error(r.status+' '+await r.text());return Buffer.from(await r.arrayBuffer())}
function le(w){let o=12,sr,bits;while(w.toString('latin1',o,o+4)!=='data'){if(w.toString('latin1',o,o+4)==='fmt '){sr=w.readUInt32LE(o+12);bits=w.readUInt16LE(o+22)}o+=8+w.readUInt32LE(o+4)}
 const B=bits/8,n=Math.floor((w.length-o-8)/B),s=new Float64Array(n);for(let i=0;i<n;i++)s[i]=bits===16?w.readInt16LE(o+8+i*2)/32768:w.readFloatLE(o+8+i*4);return[s,sr]}
const pico=s=>{let p=0;for(const v of s)p=Math.max(p,Math.abs(v));return p};
// trechos com som, separados por pausas maiores que "pausa"
function trechos(s,sr,pausa){const H=sr*.01|0,p=pico(s),q=[];for(let i=0;i+H<=s.length;i+=H){let m=0;for(let k=0;k<H;k++)m=Math.max(m,Math.abs(s[i+k]));q.push(m>p*.05)}
 const r=[];let a=-1,u=0;q.forEach((v,i)=>{if(v){if(a<0)a=i;u=i}else if(a>=0&&i-u>pausa*100){r.push([a*H,(u+1)*H]);a=-1}});if(a>=0)r.push([a*H,(u+1)*H]);return r}
function altura(s,sr){const D=4,x=[];for(let i=0;i+D<=s.length;i+=D)x.push((s[i]+s[i+1]+s[i+2]+s[i+3])/4);const S=sr/D,W=S*.04|0,p=pico(s),f=[];
 for(let c=0;c+W*2<x.length;c+=S*.03|0){let e=0;for(let i=0;i<W;i++)e+=x[c+i]**2;if(e/W<p*p*.004)continue;let m=0,l=0;for(let L=S/550|0;L<S/60;L++){let q=0,g=0;for(let i=0;i<W;i++){q+=x[c+i]*x[c+i+L];g+=x[c+i+L]**2}const k=q/Math.sqrt(e*g+1e-12)-L*1e-4;if(k>m+.03){m=k;l=L}}if(m>.6)f.push(S/l)}
 f.sort((a,b)=>a-b);return f.length?f[f.length>>1]:0}
function salva(n,s,sr,alvo){let m=0;const W=sr*.08|0;for(let i=0;i<Math.max(1,s.length-W);i+=W>>1){let e=0,c=0;for(let k=i;k<i+W&&k<s.length;k++){e+=s[k]**2;c++}m=Math.max(m,Math.sqrt(e/c))}
 const g=Math.min(alvo/m,.85/pico(s)),fi=sr*.004|0,fo=sr*.025|0,N=s.length,o=Buffer.alloc(44+N*2);o.write('RIFF');o.writeUInt32LE(36+N*2,4);o.write('WAVEfmt ',8);o.writeUInt32LE(16,16);o.writeUInt16LE(1,20);o.writeUInt16LE(1,22);o.writeUInt32LE(sr,24);o.writeUInt32LE(sr*2,28);o.writeUInt16LE(2,32);o.writeUInt16LE(16,34);o.write('data',36);o.writeUInt32LE(N*2,40);
 for(let i=0;i<N;i++)o.writeInt16LE(Math.round(s[i]*g*Math.min(1,i/fi,(N-1-i)/fo)*32767),44+i*2);fs.writeFileSync(`${OUT}/vozes/${n}.wav`,o)}
async function cru(nome,texto,seed,ref){const f=`${CRU}/${nome}_${seed}.wav`;if(!fs.existsSync(f))fs.writeFileSync(f,await tts(texto,seed,ref));return fs.readFileSync(f)}
const ref=fs.readFileSync(CRU+'/narrador_ref_11.wav');
// espectro medio em 24 faixas (dB, sem o volume)
function esp(s,sr){const n=2048,B=24,ac=new Float64Array(B),p=pico(s);let q=0;const lim=[...Array(B+1)].map((_,i)=>150*Math.pow(8000/150,i/B)/sr*n);
 for(let c=0;c+n<=s.length;c+=n/2){let e=0;for(let i=0;i<n;i++)e+=s[c+i]**2;if(e/n<p*p*.004)continue;const re=new Float64Array(n),im=new Float64Array(n);for(let i=0,j=0;i<n;i++){re[j]=s[c+i]*(.5-.5*Math.cos(2*Math.PI*i/n));let b=n>>1;while(j&b){j^=b;b>>=1}j|=b}
  for(let L=2;L<=n;L*=2)for(let i=0;i<n;i+=L)for(let k=0;k<L/2;k++){const a=-2*Math.PI*k/L,cr=Math.cos(a),ci=Math.sin(a),u=i+k,v=u+L/2,xr=re[v]*cr-im[v]*ci,xi=re[v]*ci+im[v]*cr;re[v]=re[u]-xr;im[v]=im[u]-xi;re[u]+=xr;im[u]+=xi}
  for(let b=0;b<B;b++){let t=0;for(let k=Math.max(1,Math.floor(lim[b]));k<=lim[b+1];k++)t+=re[k]**2+im[k]**2;ac[b]+=t}q++}
 const d=[...ac].map(x=>10*Math.log10(x/(q||1)+1e-9)),m=d.reduce((a,b)=>a+b)/B;return d.map(x=>x-m)}
const dist=(a,b)=>Math.sqrt(a.reduce((t,x,i)=>t+(x-b[i])**2,0)/a.length);
const [rs,rsr]=le(ref),RE=esp(rs,rsr),RF=altura(rs,rsr);console.log('base',Math.round(RF));
const f=C.falas,ids=Object.keys(f),nomes=ids.filter(k=>k.startsWith('vence_'));
const G=[['round1','round2','round3','final'],['ko','perfeito','tempo','despertar','lute']];for(let i=0;i<nomes.length;i+=4)G.push(nomes.slice(i,i+4));
const med=(b,sr,t)=>{const d=b.length/sr,h=altura(b,sr),e=.25+t.length/14,x=dist(esp(b,sr),RE);return{b,sr,d,h,x,n:Math.abs(Math.log(d/e))+(d<e*.55||d>e*2?4:0)+Math.abs(Math.log2((h||60)/RF))*4+x/6}};
const best={};
for(const g of G){const t=g.map(k=>f[k][0].replace('!','.')).join(' ');for(let s=41;s<41+N;s++){
  let w;try{w=await cru('seq_'+g[0],`(${C.jeito})${t}`,s,ref)}catch(e){console.log(g[0],s,'sem gravacao:',e.message);continue}
  const[x,sr]=le(w);let r=trechos(x,sr,.09);
  while(r.length>g.length){let m=1;for(let i=2;i<r.length;i++)if(r[i][0]-r[i-1][1]<r[m][0]-r[m-1][1])m=i;r[m-1][1]=r[m][1];r.splice(m,1)}
  if(r.length<g.length){console.log(g[0],s,'pausas',r.length);continue}
  g.forEach((k,i)=>{const a=Math.max(i?(r[i-1][1]+r[i][0])/2|0:0,r[i][0]-sr*.04|0),z=Math.min(i<g.length-1?(r[i][1]+r[i+1][0])/2|0:x.length,r[i][1]+sr*.14|0),m=med(x.slice(a,z),sr,f[k][0]);m.s=s;if(!best[k]||m.n<best[k].n)best[k]=m})}}
for(const k of ids){const m=best[k];if(!m){console.log('FALTOU',k);continue}console.log('agora',k,m.s,m.d.toFixed(2),Math.round(m.h),m.x.toFixed(1),m.n.toFixed(2));salva(k.startsWith('vence_')?k.slice(6)+'_vence':'../voz_'+k,m.b,m.sr,.27)}
