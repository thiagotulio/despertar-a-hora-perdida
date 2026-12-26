// Vozes dos lutadores com o VoxCPM2 (Apache 2.0), rodando neste PC pelo llama-server na porta 8123.
// node gera_vozes_ia.mjs <pasta crua> <assets/audio> [ids separados por virgula]
// So corta silencio e iguala o volume: nada de distorcer nem esticar. Troque a semente apagando o arquivo cru.
import fs from 'fs';import path from 'path';import{fileURLToPath}from'url';
const AQ=path.dirname(fileURLToPath(import.meta.url)),[,,CRU,OUT,SO]=process.argv;
const C=JSON.parse(fs.readFileSync(AQ+'/vozes_ia.json')),F=JSON.parse(fs.readFileSync(AQ+'/falas_lutadores.json'));fs.mkdirSync(CRU,{recursive:true});
// SO=conversas: so as falas da historia (encontros.json, lido de scripts/encontros.gd) e a leitura do narrador (narrador_historia.json)
const CONV=process.env.SO==='conversas',E=CONV?JSON.parse(fs.readFileSync(AQ+'/encontros.json')):{},NH=CONV?JSON.parse(fs.readFileSync(AQ+'/narrador_historia.json')):{};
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
for(const id in C){if(SO&&!SO.split(',').includes(id))continue;const c=C[id],t=F[id]||{},T0=Date.now(),ruins=[];
 const espera=x=>.25+x.length/14;
 const nota=(w,texto,lo,hi)=>{const[s,sr]=le(w),r=trechos(s,sr,.7);if(!r.length)return{n:99};const a=Math.max(0,r[0][0]-sr*.02|0),z=Math.min(s.length,r[r.length-1][1]+sr*.06|0),b=s.slice(a,z),d=b.length/sr,e=espera(texto),f=altura(b,sr);let k=0;for(const v of b)if(Math.abs(v)>.99)k++;
  let n=Math.abs(Math.log(d/e))*2+(d>e*1.9||d<e*.5?5:0)+(k>20?2:0);if(f&&(f<lo||f>hi))n+=2+Math.abs(Math.log(f/((lo+hi)/2)));if(!f)n+=1;return{n,b,sr,d,f}};
 // o narrador: uma frase longa fixa a voz; cada chamada fica com a melhor de varias leituras. Vai para assets/audio/voz_*.wav
 if(id==='narrador'){let ref,mv;for(const s of c.semente?[c.semente]:[11,12,13,14,15,16,17,18]){const w=await cru('narrador_ref',`(${c.desc})${c.ref}`,s),q=nota(w,c.ref,...c.f0);console.log('ref',s,q.n.toFixed(2),q.d?.toFixed(2),Math.round(q.f));if(!mv||q.n<mv.n){mv=q;ref=w}}
  if(CONV){for(const k in NH){let m;for(const s of [21,22,23,24]){const q=nota(await cru('narrador_'+k,`(${c.calmo})${NH[k]}`,s,ref),NH[k],mv.f*.7,mv.f*1.6);if(!m||q.n<m.n)m=q;if(m.n<.9)break}if(m.n<3)salva(k,m.b,m.sr,.17);else ruins.push(k)}console.log('narrador historia faltou:',ruins.join(' ')||'nada');continue}
  console.log('anuncios do narrador: use gera_anuncios.mjs');continue}
 // 1. a voz: a melhor de tres leituras da frase de vitoria vira a referencia de todas as outras
 let ref,mv;const sem=['park','elia','cheol'].includes(id)?[11]:[11,12,13,14,15,16,17,18];for(const s of sem){const w=await cru(id+'_vit',`(${c.desc})${t.vit}`,s),q=nota(w,t.vit,...c.f0);if(!mv||q.n<mv.n){mv=q;ref=w}if(s>=13&&mv.n<1.2)break}
 if(!CONV)salva(id+'_vit',mv.b,mv.sr,.17);const rf=mv.f||150;
 if(CONV){for(const[k,texto]of E[id]||[]){let m;for(const s of [21,22,23,24,25]){const q=nota(await cru(id+'_'+k,`(${c.jeito})${texto}`,s,ref),texto,rf*.65,rf*1.5);if(!m||q.n<m.n)m=q;if(m.n<.9)break}if(m.n<3)salva(id+'_'+k,m.b,m.sr,.17);else ruins.push(k)}console.log(id,'conversas',(E[id]||[]).length,'faltou:',ruins.join(' ')||'nada',((Date.now()-T0)/1000).toFixed(0)+'s');continue}
 // 2. falas
 const grito='shouting with full strength, epic battle cry';
 for(const[k,jeito,texto,vol]of[['escolha',...c.escolha,.17],['prov',c.jeito,t.prov,.17],['resp',c.jeito,t.resp,.17],['sp1','shouting a battle cry, fierce',t.sp1+'!',.21],['sp2','shouting a battle cry, fierce',t.sp2+'!',.21],['ult',grito,t.ult+'!',.25],['forte2','shouting, fierce, short',c.forte2,.21]]){
  const alto=['sp1','sp2','ult','forte2'].includes(k);let m;for(const s of [21,22,23,24]){const q=nota(await cru(id+'_'+k,`(${jeito})${texto}`,s,ref),texto,rf*.65,rf*(alto?2.4:1.5));if(!m||q.n<m.n)m=q;if(m.n<1.2)break}
  if(m.n<5)salva(id+'_'+k,m.b,m.sr,vol);else{ruins.push(k);fs.rmSync(`${OUT}/vozes/${id}_${k}.wav`,{force:true})}}
 // 3. gritos: pede varios de uma vez e recorta cada um
 if(id==='gato'){const[m,sr]=le(fs.readFileSync(OUT+'/miau.wav'));for(const[n,v,d]of[['a1',1.45,.3],['a2',1.6,.28],['a3',1.3,.32],['f1',1.15,.45],['d1',1.75,.25],['d2',1.9,.3],['d3',1.35,.5],['ko',.85,1.3],['desp',.75,1.2]]){const N=Math.min(d*sr|0,(m.length-2)/v|0),b=new Float64Array(N);for(let i=0;i<N;i++){const x=i*v,j=x|0;b[i]=(m[j]+(m[j+1]-m[j])*(x-j))*Math.min(1,(N-i)/(N*.4))}salva('gato_'+n,b,sr,n==='ko'||n==='desp'?.2:.15)}}
 else for(const[ns,jeito,texto,lo,hi,vol]of[[['a1','a2','a3'],'short sharp fighting shouts, martial arts','Ha! Hya! Hah! Ha!',.1,.6,.17],[['f1'],'one explosive fighting shout, fierce','Haaa!',.25,1.0,.21],[['d1','d2','d3'],'grunting in pain, being hit','Ugh! Ah! Argh! Ai!',.1,.75,.17],[['ko'],'long scream of defeat, falling','Aaaaah!',.55,2.2,.22],[['desp'],'powering up, long furious roar','Haaaaaah!',.6,2.4,.24]]){
  const p=[];for(const s of [31,32,33,34,35,36,37,38,39,40]){const[b,sr]=le(await cru(id+'_'+ns[0],`(${jeito})${texto}`,s,ref)),P=pico(b);for(const[a,z]of trechos(b,sr,.06)){const d=(z-a)/sr,x=b.slice(Math.max(0,a-sr*.01|0),Math.min(b.length,z+sr*.03|0));if(d>=lo&&d<=hi&&pico(x)>P*.35){const f=altura(x,sr);if(f&&f>rf*.6&&f<rf*3.2)p.push({x,sr,d})}}if(p.length>=ns.length)break}
  if(ns.length>1)p.sort((a,b)=>a.d-b.d);ns.forEach((n,i)=>{const q=p[ns.length>1&&p.length>ns.length?Math.round(i*(p.length-1)/(ns.length-1)):i];if(q)salva(id+'_'+n,q.x,q.sr,vol);else{ruins.push(n);fs.rmSync(`${OUT}/vozes/${id}_${n}.wav`,{force:true})}})}
 console.log(id,'altura',Math.round(rf),'nota da voz',mv.n.toFixed(2),'faltou:',ruins.join(' ')||'nada',((Date.now()-T0)/1000).toFixed(0)+'s')}
