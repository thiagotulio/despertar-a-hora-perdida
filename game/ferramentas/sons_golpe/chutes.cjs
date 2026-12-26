// Sons de chute (leve, forte e vento). Uso: node chutes.cjs <pasta de saída>
// Sem dependências; semente fixa por arquivo, então o resultado é sempre o mesmo.
const fs=require('fs'),path=require('path');
const OUT=process.argv[2];if(!OUT){console.error('uso: node chutes.cjs <pasta de saída>');process.exit(1)}
fs.mkdirSync(OUT,{recursive:true});
const SR=44100,PI2=Math.PI*2;
let sd=1;const semente=n=>{sd=n>>>0};
const rnd=()=>{sd=(sd+0x6D2B79F5)>>>0;let t=sd;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/2147483648-1};
const buf=s=>new Float64Array(Math.round(s*SR));
const add=(d,s,g=1,t=0)=>{const o=Math.round(t*SR);for(let i=0;i<s.length&&i+o<d.length;i++)d[i+o]+=s[i]*g;return d};
const ruido=s=>buf(s).map(rnd);
// ataque linear (a) e queda exponencial com constante de tempo tau, em segundos
const env=(b,a,tau)=>b.map((v,i)=>{const t=i/SR;return v*Math.min(1,(t+1/SR)/a)*Math.exp(-t/tau)});
// filtro biquad; fc pode ser função da posição 0..1
function filtro(b,tipo,fc,q=.7){let x1=0,x2=0,y1=0,y2=0,c;const f=typeof fc==='function'?fc:()=>fc;
 return b.map((x,i)=>{if(i%16===0){const w=PI2*Math.min(19000,f(i/b.length))/SR,al=Math.sin(w)/(2*q),co=Math.cos(w),a0=1+al;
  const n=tipo==='lp'?[(1-co)/2,1-co,(1-co)/2]:tipo==='hp'?[(1+co)/2,-1-co,(1+co)/2]:[al,0,-al];c=[...n.map(v=>v/a0),-2*co/a0,(1-al)/a0]}
  const y=c[0]*x+c[1]*x1+c[2]*x2-c[3]*y1-c[4]*y2;x2=x1;x1=x;y2=y1;y1=y;return y})}
const norma=b=>{let p=1e-9;for(const v of b)p=Math.max(p,Math.abs(v));return b.map(v=>v/p)};
const sat=(b,g)=>b.map(v=>Math.tanh(v*g)/Math.tanh(g));

// ---- camadas
// tapa: superfície da perna batendo; miolo de ruído médio + ponta curta de agudo
function tapa(fc,q,tau,ponta,corte){const s=tau*7;let m=norma(filtro(filtro(ruido(s),'bp',x=>fc*(1.25-.5*x),q),'lp',corte));
 m=env(m,.0004,tau);return add(m,env(norma(filtro(filtro(ruido(.012),'hp',1800),'lp',7500)),.0002,.0016),ponta)}
// corpo: modos amortecidos com altura caindo depressa (não chega a virar nota) + massa de ruído grave
function corpo(s,modos,massa,fMassa,tauMassa){const b=buf(s);
 for(const [f0,f1,desce,tau,g] of modos){let p=.08;for(let i=0;i<b.length;i++){const t=i/SR;p+=(f1+(f0-f1)*Math.exp(-t/desce))/SR;b[i]+=Math.sin(PI2*p)*g*Math.min(1,t/.0008)*Math.exp(-t/tau)}}
 return add(b,env(norma(filtro(filtro(ruido(s),'lp',x=>fMassa*(1-.6*x)),'hp',45)),.001,tauMassa),massa)}
// pano: rajadas irregulares de ruído, cada dobra da calça com sua cor
function pano(s,ini,passo,grao,fc,queda){const b=buf(s);let t=ini;
 while(t<s-.01){const d=grao*(1+.4*rnd()),r=norma(filtro(filtro(ruido(d*4),'bp',fc*(1+.35*rnd()),.6),'lp',5500));
  add(b,env(r,.0025,d),(.7+.3*rnd())*Math.exp(-(t-ini)/queda),t);t+=passo*(1+.45*rnd())}return b}

// ---- saída: tira DC, acha o ganho que dá o RMS pedido sob limitador suave, fecha em zero
function forte(b,w=2205){let s=0,m=0;for(let i=0;i<b.length;i++){s+=b[i]*b[i];if(i>=w)s-=b[i-w]*b[i-w];m=Math.max(m,s)}return Math.sqrt(m/w)}
function fecha(b,g,fade){const T=.86,J=.5;let o=b.map(v=>{v*=g;const a=Math.abs(v);return a>J?Math.sign(v)*(J+(T-J)*Math.tanh((a-J)/(T-J))):v});
 const n=o.length,F=Math.round(fade*SR),jan=i=>Math.min(1,i/60)*(i>=n-F?.5-.5*Math.cos(Math.PI*(n-1-i)/F):1);
 let s=0,w=0;for(let i=0;i<n;i++){if(i>=n-F)o[i]*=jan(i);s+=o[i];w+=jan(i)}
 return o.map((v,i)=>v-s/w*jan(i))}
function salva(nome,b,alvo,fade){b=norma(filtro(b,'hp',30));let a=.01,z=60;for(let k=0;k<40;k++){const m=Math.sqrt(a*z);forte(fecha(b,m,fade))<alvo?a=m:z=m}
 const o=fecha(b,a,fade),n=o.length,B=Buffer.alloc(44+n*2);B.write('RIFF');B.writeUInt32LE(36+n*2,4);B.write('WAVEfmt ',8);B.writeUInt32LE(16,16);B.writeUInt16LE(1,20);B.writeUInt16LE(1,22);
 B.writeUInt32LE(SR,24);B.writeUInt32LE(SR*2,28);B.writeUInt16LE(2,32);B.writeUInt16LE(16,34);B.write('data',36);B.writeUInt32LE(n*2,40);
 o.forEach((v,i)=>B.writeInt16LE(Math.round(Math.max(-.89,Math.min(.89,v))*32767),44+i*2));fs.writeFileSync(path.join(OUT,nome+'.wav'),B)}

// tapa e corpo saturam em separado, senão o grave engole o estalo
function impacto(nome,c){semente(c.sem);const est=buf(c.dur),b=buf(c.dur);
 for(const [t,g,fc,q,tau,ponta,corte] of c.tapas)add(est,tapa(fc,q,tau,ponta,corte),g,t);
 add(b,sat(est,c.sat),c.gTapa);
 add(b,sat(corpo(c.dur,...c.corpo),1.3),c.gCorpo,.0015);
 const [fc,tau,g]=c.carne;add(b,sat(env(norma(filtro(ruido(c.dur),'bp',x=>fc*(1.2-.6*x),.7)),.0008,tau),1.6),g,c.tapas[1][0]);
 add(b,pano(c.dur,...c.pano),c.gPano);
 salva(nome,sat(b,.8),c.alvo,c.fade)}
// tapas: [tempo, ganho, centro Hz, q, tau, ponta aguda, corte]
// corpo: [[f inicial, f final, tempo da queda, tau, ganho]...], massa, corte da massa, tau da massa
// carne: [centro Hz, tau, ganho], a massa de 300 a 700 Hz que alarga a batida
// pano: [início, passo, duração do grão, centro Hz, queda]
// 1: canela seca; 2: peito do pé, mais aberto e agudo; 3: canela baixa e surda, tapas afastados
impacto('chute_leve_1',{sem:101,dur:.19,alvo:.31,fade:.04,sat:1.5,
 tapas:[[0,.75,1150,.6,0.004,.4,4200],[.006,.9,850,.6,.015,.25,3500]],
 corpo:[[[165,72,.022,.034,.9],[240,125,.015,.018,.4]],.5,420,.024],carne:[480,0.019,0.75],gTapa:1.15,gCorpo:0.42,pano:[.024,.021,.009,2300,.07],gPano:.2});
impacto('chute_leve_2',{sem:202,dur:.155,alvo:.31,fade:.035,sat:1.6,
 tapas:[[0,.9,1300,.55,0.0032,.5,4500],[.0055,1.05,900,.55,.013,.35,3600]],
 corpo:[[[190,88,.016,.025,.85],[290,150,.012,.014,.4]],.45,520,.018],carne:[600,0.014,0.75],gTapa:1.1,gCorpo:0.36,pano:[.018,.015,.007,2900,.05],gPano:.25});
impacto('chute_leve_3',{sem:303,dur:.23,alvo:.31,fade:.05,sat:1.5,
 tapas:[[0,.9,850,.6,0.0045,.35,3500],[.0095,.9,640,.6,.020,.2,3000]],
 corpo:[[[140,60,.028,.044,1],[205,105,.02,.022,.4]],.6,340,.03],carne:[390,0.026,0.7],gTapa:1.15,gCorpo:0.5,pano:[.034,.028,.012,1900,.09],gPano:.17});
// 1: giratório em cheio; 2: chicote mais estalado; 3: machado pesado, mais longo e grave
impacto('chute_forte_1',{sem:411,dur:.40,alvo:.44,fade:.10,sat:2,
 tapas:[[0,.85,1250,.5,0.0063,.5,5000],[.007,1,820,.5,.028,.2,4200]],
 corpo:[[[170,56,.035,.085,1],[250,98,.025,.04,.45]],.6,380,.055],carne:[460,0.036,0.8],gTapa:1.15,gCorpo:0.5,pano:[.045,.03,.014,2000,.12],gPano:.2});
impacto('chute_forte_2',{sem:522,dur:.33,alvo:.44,fade:.08,sat:2.1,
 tapas:[[0,1,1300,.5,0.0049,.65,4500],[.005,1.1,900,.5,.024,.3,3600]],
 corpo:[[[195,68,.028,.065,1],[290,120,.02,.03,.45]],.55,480,.042],carne:[580,0.028,0.8],gTapa:1.15,gCorpo:0.42,pano:[.034,.022,.010,2600,.09],gPano:.25});
impacto('chute_forte_3',{sem:633,dur:.48,alvo:.44,fade:.13,sat:2,
 tapas:[[0,.75,950,.5,0.0072,.45,4200],[.011,1.15,640,.5,.036,.3,3500]],
 corpo:[[[150,48,.045,.115,1.05],[215,84,.03,.055,.45]],.7,310,.075],carne:[380,0.048,0.8],gTapa:1.2,gCorpo:0.55,pano:[.06,.04,.018,1700,.16],gPano:.18});

// vento: ar largo cuja altura sobe e desce com a perna + redemoinho grave + pano batendo no ritmo dela
function vento(nome,c){semente(c.sem);const b=buf(c.dur),n=b.length,k=Math.log(.5)/Math.log(c.pico);
 const sino=(x,p)=>Math.pow(Math.max(0,Math.sin(Math.PI*Math.pow(x,k))),p);
 const ar=norma(filtro(filtro(ruido(c.dur),'bp',x=>c.f0+(c.f1-c.f0)*sino(x,1.2),c.q),'lp',c.corte)),gr=norma(filtro(filtro(ruido(c.dur),'lp',c.grave),'hp',70));
 for(let i=0;i<n;i++){const x=i/n;b[i]=(ar[i]*sino(x,1.7)+gr[i]*c.gGrave*sino(x,1.4))}
 // dobras: rajadas irregulares que também cavam o ar
 let t=c.dur*.12;while(t<c.dur*.85){const x=t/c.dur,d=c.grao*(1+.3*rnd()),r=norma(filtro(ruido(d*4),'bp',c.fPano*(1+.3*rnd()),.6));add(b,env(r,.004,d),c.gPano*sino(x,1.2)*(.75+.25*rnd()),t);t+=c.passo*(1+.35*rnd())}
 salva(nome,sat(b,1.1),c.alvo,.03)}
// 1: giratório médio; 2: rápido e mais claro; 3: longo e grave, com o pico no fim
vento('vento_chute_1',{sem:711,dur:.24,pico:.5,f0:220,f1:700,q:.8,corte:2600,grave:260,gGrave:.5,grao:.010,fPano:1300,passo:.030,gPano:.4,alvo:.13});
vento('vento_chute_2',{sem:822,dur:.19,pico:.4,f0:280,f1:780,q:.8,corte:2800,grave:320,gGrave:.4,grao:.007,fPano:1500,passo:.021,gPano:.45,alvo:.13});
vento('vento_chute_3',{sem:933,dur:.29,pico:.6,f0:170,f1:520,q:.75,corte:2000,grave:210,gGrave:.6,grao:.014,fPano:1000,passo:.040,gPano:.4,alvo:.13});
