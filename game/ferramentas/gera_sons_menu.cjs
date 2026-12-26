// Sons de menu com cara de janela do Sistema: cliques digitais curtos, sem sino. node gera_sons_menu.cjs <assets/audio>
const fs=require('fs'),path=require('path'),OUT=process.argv[2],SR=44100;let sd=7;const rnd=()=>{sd=(sd*1103515245+12345)&0x7fffffff;return sd/0x3fffffff-1};
const buf=s=>new Float64Array(Math.round(s*SR));
// bipe: onda redonda com um pouco de quadrada, sobe rapido de f0 a f1 e some sem ressoar
function bipe(b,t,f0,f1,d,g,cor=.35){let p=0;const o=Math.round(t*SR),n=Math.round(d*SR);for(let i=0;i<n&&o+i<b.length;i++){const u=i/n;p+=(f1+(f0-f1)*Math.exp(-u*9))/SR;const s=Math.sin(6.28318*p);b[o+i]+=g*((1-cor)*s+cor*Math.tanh(s*4)*.7)*Math.min(1,i/40)*Math.pow(1-u,1.6)}}
function ar(b,t,d,f0,f1,g){let l=0,h=0;const o=Math.round(t*SR),n=Math.round(d*SR);for(let i=0;i<n&&o+i<b.length;i++){const u=i/n,w=2*Math.sin(Math.PI*Math.min(.2,(f0+(f1-f0)*u)/SR));const x=rnd()-l-h*.9;h+=w*x;l+=w*h;b[o+i]+=h*g*Math.sin(Math.PI*Math.sqrt(u))}}
function toque(b,t,g){const o=Math.round(t*SR);for(let i=0;i<130;i++)b[o+i]+=rnd()*g*Math.exp(-i/22)}
function salva(n,b,pico){let p=0;for(const v of b)p=Math.max(p,Math.abs(v));const o=Buffer.alloc(44+b.length*2);o.write('RIFF');o.writeUInt32LE(36+b.length*2,4);o.write('WAVEfmt ',8);o.writeUInt32LE(16,16);o.writeUInt16LE(1,20);o.writeUInt16LE(1,22);o.writeUInt32LE(SR,24);o.writeUInt32LE(SR*2,28);o.writeUInt16LE(2,32);o.writeUInt16LE(16,34);o.write('data',36);o.writeUInt32LE(b.length*2,40);b.forEach((v,i)=>o.writeInt16LE(Math.round(v/p*pico*Math.min(1,(b.length-1-i)/200)*32767),44+i*2));fs.writeFileSync(path.join(OUT,n+'.wav'),o);console.log(n,(b.length/SR).toFixed(2)+'s')}
{const b=buf(.07);toque(b,0,.35);bipe(b,.001,1250,1760,.055,.8);salva('menu_move',b,.5)}
{const b=buf(.24);toque(b,0,.5);bipe(b,.002,500,1047,.07,.8,.5);bipe(b,.06,1200,2093,.12,.75,.3);bipe(b,.06,600,1047,.12,.4,.6);ar(b,.03,.2,1800,7500,.35);salva('menu_ok',b,.6)}
