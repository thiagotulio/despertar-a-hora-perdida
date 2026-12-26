// Roteiro do promocional. node promo.cjs <pasta dos trechos> <raiz do projeto> <saida.json>
const path=require('path'),fs=require('fs');const [,,V,R,O]=process.argv;
const v=f=>path.win32.normalize(V+'/'+f),r=f=>path.win32.normalize(R+'/'+f),som=f=>r('game/assets/audio/'+f+'.wav');
const A=v('pA.mp4'),B=v('pB.mp4'),C=v('pC.mp4'),G=r('arte_2d/videos/flow_gato.mp4'),D=r('arte_2d/videos/flow_duelo.mp4');
const S=.75, cl=[[C,0,6,0],[G,.6,7.4,1],['#luta'],[C,6,10,0],
[B,10.1,11.2,S],[B,22.7,24.4,S],[B,29.6,30.6,S],[A,40,42.8,S],[B,65.6,66.6,S],[A,17.4,20.7,.6],
[C,10,12.5,0],[A,23.4,25.2,S],[B,55,56,S],[A,64,66.7,S],[B,46.3,47.3,S],[A,69.8,70.7,S],[A,74.3,77.1,S],['#duelo'],
[D,1.2,7.5,1],['#logo'],[C,12.5,18.5,0]];
let t=0;const m={},clipes=[];for(const c of cl){if(c.length===1){m[c[0]]=t;continue}clipes.push(c);t+=c[2]-c[1]}
const trilhas=[[som('wind'),.2,0,1e9,.6],[som('gong'),0,0,1e9,.7],[som('gong'),3,0,1e9,.7],
[som('mus_rooftop'),m['#luta'],0,m['#duelo']-m['#luta'],.8],[som('mus_vitoria'),m['#logo']+.3,0,5.6,.8]];
for(const x of trilhas){const b=fs.readFileSync(x[0]);const d=(b.length-44)/b.readUInt32LE(28);x[3]=Math.min(x[3],d-.02)}
fs.writeFileSync(O,JSON.stringify({clipes,trilhas}));console.log(t.toFixed(1)+'s',m);
