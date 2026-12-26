// Sons de defesa, agarrão e escape. Uso: node defesas.cjs <pasta de saída>
// Sem dependências; cada som tem semente própria, então mexer em um não altera os outros.
const fs = require('fs'), path = require('path');
const OUT = process.argv[2];
if (!OUT) { console.error('uso: node defesas.cjs <pasta de saída>'); process.exit(1); }
fs.mkdirSync(OUT, { recursive: true });
const SR = 44100, PI2 = Math.PI * 2;

// ---------- síntese
let sd = 1;
const rnd01 = () => { sd = (sd + 0x6D2B79F5) | 0; let t = Math.imul(sd ^ (sd >>> 15), 1 | sd); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rnd = () => rnd01() * 2 - 1;
const buf = s => new Float64Array(Math.round(s * SR));
const add = (d, s, g = 1, t = 0) => { const o = Math.round(t * SR); for (let i = 0; i < s.length && i + o < d.length; i++) d[i + o] += s[i] * g; return d; };
const env = (b, a, k) => b.map((v, i) => { const t = i / SR; return v * Math.min(1, t / a) * Math.exp(-t * k); });
const forma = (b, f) => b.map((v, i) => v * f(i / b.length));
const ruido = s => buf(s).map(rnd);
const sat = (b, g) => b.map(v => Math.tanh(v * g) / Math.tanh(g));
function filtro(b, tipo, fc, q = 0.7) { // fc: número ou função de 0..1
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, c; const f = typeof fc === 'function' ? fc : () => fc;
  return b.map((x, i) => {
    if (i % 32 === 0) {
      const w = PI2 * Math.min(20000, f(i / b.length)) / SR, al = Math.sin(w) / (2 * q), co = Math.cos(w), a0 = 1 + al;
      const n = tipo === 'lp' ? [(1 - co) / 2, 1 - co, (1 - co) / 2] : tipo === 'hp' ? [(1 + co) / 2, -1 - co, (1 + co) / 2] : [al, 0, -al];
      c = [...n.map(v => v / a0), -2 * co / a0, (1 - al) / a0];
    }
    const y = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; return y;
  });
}
const rmsDe = b => Math.sqrt(b.reduce((a, v) => a + v * v, 0) / (b.length || 1));
const nivela = b => { const w = Math.round(.012 * SR); let m = 1e-9; for (let i = 0; i + w <= b.length; i += w >> 1) m = Math.max(m, rmsDe(b.subarray(i, i + w))); return b.map(v => v / m); };

// ---------- camadas (todas niveladas: o ganho na receita é a proporção real)
// contato: estalo curto e opaco da pele/manga
const contato = (fc, k = 420) => nivela(env(filtro(filtro(ruido(.03), 'lp', fc), 'hp', 250), .0004, k));
// carne: faixa média de ruído, o "tapa" do antebraço
const carne = (f0, f1, k, q = .8) => nivela(env(filtro(filtro(ruido(.2), 'bp', x => f1 + (f0 - f1) * Math.exp(-x * 9), q), 'lp', 1900), .0005, k));
// corpo: seno que despenca + ruído grave, curto demais para virar nota
const corpo = (f0, f1, k) => { let p = rnd01() * .15; const s = buf(.22).map((_, i) => { p += (f1 + (f0 - f1) * Math.exp(-i / SR * 45)) / SR; return Math.sin(p * PI2); });
  return nivela(add(env(s, .0015, k), nivela(env(filtro(ruido(.22), 'bp', (f0 + f1) / 2, .9), .001, k)), .45)); };
// pano: fiapos de ruído com granulado irregular
function pano(s, f0, f1, dens, curva) {
  const r = filtro(ruido(s), 'bp', x => f0 + (f1 - f0) * x, .75); let g = 0, alvo = 0;
  return nivela(forma(r.map(v => { if (rnd01() < dens / SR) alvo = .25 + rnd01() * .9; g += (alvo - g) * .012; alvo *= .9993; return v * g; }), curva));
}
// arrasto: sola raspando, com trancos irregulares (gruda e solta)
function arrasto(s, fc, trancos, curva) {
  const r = add(filtro(ruido(s), 'bp', fc, .7), filtro(ruido(s), 'bp', 260, .8), .9); let g = 0, alvo = .4;
  return nivela(forma(r.map(v => { if (rnd01() < trancos / SR) alvo = .15 + rnd01(); g += (alvo - g) * .006; return v * g; }), curva));
}
// metal: parciais inarmônicos sorteados, cada um tremido por ruído e morrendo rápido
function metal(n, fmin, fmax, k, treme) {
  const b = buf(.16);
  for (let j = 0; j < n; j++) {
    const f = fmin * Math.pow(fmax / fmin, (j + .15 + .7 * rnd01()) / n), kk = k * (.8 + .7 * rnd01()), a = .5 + rnd01() * .5, at = rnd01() * .004; let p = rnd01(), d = 0;
    for (let i = 0; i < b.length; i++) { const t = i / SR; d += (rnd() - d) * .03; p += f * (1 + treme * d) / SR; if (t > at) b[i] += Math.sin(p * PI2) * a * Math.min(1, (t - at) / .0006) * Math.exp(-(t - at) * kk); }
  }
  return nivela(b);
}
// raspão: ruído metálico que desliza, com serrilhado irregular do fio
function raspao(s, f0, f1, serra, curva) {
  const r = ruido(s), b = add(filtro(r, 'bp', x => f0 + (f1 - f0) * x, 1.6), filtro(r, 'bp', x => (f0 + (f1 - f0) * x) * 1.73, 2), .7); let g = 1;
  return nivela(forma(b.map(v => { if (rnd01() < serra / SR) g = 1; g *= .9965; return v * (.3 + g); }), curva));
}
const cai = k => x => Math.min(1, x * 12) * Math.pow(1 - x, k);
const morro = (a, k = 1.5) => x => x < a ? Math.pow(x / a, 1.3) : Math.pow(1 - (x - a) / (1 - a), k);

// ---------- acabamento
function forte50(b) { const w = Math.round(.05 * SR); let s = 0, m = 0; for (let i = 0; i < b.length; i++) { s += b[i] * b[i]; if (i >= w) s -= b[i - w] * b[i - w]; if (i >= w - 1) m = Math.max(m, s); } return Math.sqrt(m / w); }
const teto = v => Math.abs(v) > .68 ? Math.sign(v) * (.68 + .2 * Math.tanh((Math.abs(v) - .68) / .2)) : v;
function salva(nome, dur, alvo, brilho, drive, monta) {
  let h = 7; for (const c of nome) h = Math.imul(h, 31) + c.charCodeAt(0) | 0; sd = h;
  let b = buf(dur); monta(b);
  b = sat(b.map(v => v * .4), drive); b = filtro(filtro(b, 'lp', brilho, .6), 'hp', 45, .7);
  const fd = Math.round(dur * .3 * SR), fim = x => { for (let i = 0; i < fd; i++) x[x.length - 1 - i] *= .5 - .5 * Math.cos(Math.PI * i / fd); return x; };
  fim(b); let g = alvo / forte50(b), y;
  for (let n = 0; n < 40; n++) { y = b.map(v => teto(v * g)); g *= alvo / forte50(y); }
  // tira o resto de DC com uma janela suave, sem criar degrau nas pontas
  const N = y.length, dc = y.reduce((a, v) => a + v, 0) / N; y = y.map((v, i) => v - dc * (1 - Math.cos(PI2 * i / (N - 1))));
  const o = Buffer.alloc(44 + N * 2); o.write('RIFF'); o.writeUInt32LE(36 + N * 2, 4); o.write('WAVEfmt ', 8); o.writeUInt32LE(16, 16); o.writeUInt16LE(1, 20); o.writeUInt16LE(1, 22); o.writeUInt32LE(SR, 24); o.writeUInt32LE(SR * 2, 28); o.writeUInt16LE(2, 32); o.writeUInt16LE(16, 34); o.write('data', 36); o.writeUInt32LE(N * 2, 40);
  y.forEach((v, i) => o.writeInt16LE(Math.round(v * 32767), 44 + i * 2)); fs.writeFileSync(path.join(OUT, nome + '.wav'), o); console.log(nome);
}

// ---------- defesa comum
// 1: antebraço cheio, os dois braços encostam quase juntos
salva('defesa_1', .17, .205, 4200, 1.6, b => { add(b, contato(2400), 1.1); add(b, carne(1200, 550, 48), 1.3); add(b, carne(900, 500, 60), .5, .009); add(b, corpo(210, 140, 42), .7); add(b, pano(.13, 1500, 1000, 160, cai(1.5)), .22, .03); });
// 2: seco e curto, tapa de mão aparada no pulso
salva('defesa_2', .125, .205, 5000, 1.8, b => { add(b, contato(3300, 350), 1.2); add(b, carne(1500, 800, 68), 1.3); add(b, corpo(220, 170, 60), .45); add(b, pano(.08, 1900, 1300, 220, cai(2)), .16, .03); });
// 3: manga larga, mais fofo e escuro, com o pano balançando depois
salva('defesa_3', .215, .205, 3000, 1.5, b => { add(b, contato(1700), .9); add(b, carne(800, 400, 38), 1.1); add(b, corpo(180, 122, 32), .85); add(b, pano(.17, 900, 1300, 90, morro(.35)), .3, .04); });
// 4: bate no primeiro braço, empurra o segundo e escorrega
salva('defesa_4', .19, .205, 4000, 1.7, b => { add(b, contato(2500), 1.2); add(b, carne(1400, 700, 80), 1.2); add(b, contato(1800), .5, .024); add(b, carne(900, 450, 50), .9, .024); add(b, corpo(195, 135, 45), .6, .022); add(b, pano(.13, 1700, 800, 300, morro(.2)), .34, .045); });

// ---------- defesa forte
// 1: pancada funda na guarda e os dois pés deslizando de uma vez
salva('defesa_forte_1', .33, .29, 4200, 2.2, b => { add(b, contato(2600, 300), 1.4); add(b, carne(1100, 450, 36), 1.4); add(b, corpo(220, 120, 25), 1.2); add(b, pano(.15, 1400, 900, 140, cai(1.3)), .25, .03); add(b, arrasto(.23, x => 1300 - 600 * x, 70, morro(.3, 1.2)), .3, .085); });
// 2: o corpo cede em dois tempos; os pés prendem e soltam no chão
salva('defesa_forte_2', .37, .29, 3600, 2.4, b => { add(b, contato(2100, 300), .8); add(b, carne(900, 420, 40), 1.05); add(b, corpo(190, 125, 30), 1.1); add(b, carne(700, 400, 34), .8, .042); add(b, corpo(160, 120, 28), .8, .042); add(b, arrasto(.11, 1000, 120, morro(.2)), .3, .1); add(b, arrasto(.16, x => 1500 - 700 * x, 110, morro(.25, 1.3)), .27, .19); });

// ---------- lâmina na guarda
// 1: choque seco e raspão descendo
salva('defesa_arma_1', .24, .225, 9000, 1.7, b => { add(b, contato(6000, 300), .9); add(b, metal(26, 1500, 8200, 75, .5), .8); add(b, raspao(.095, 4200, 2600, 260, cai(1.8)), .45, .006); add(b, carne(1300, 600, 50), .75); add(b, corpo(200, 140, 42), .5); add(b, pano(.14, 1500, 900, 120, cai(1.4)), .16, .07); });
// 2: quase só raspão, a lâmina corre pela guarda subindo
salva('defesa_arma_2', .31, .225, 9500, 1.6, b => { add(b, contato(5000, 350), .8); add(b, metal(20, 2100, 9000, 80, .6), .5); add(b, raspao(.125, 2300, 4600, 420, morro(.22, 1.8)), .7, .003); add(b, carne(1100, 600, 55), .75); add(b, corpo(185, 135, 45), .5); add(b, arrasto(.23, 1000, 90, morro(.4)), .16, .07); });
// 3: tranco curto e pesado, a lâmina quica uma vez
salva('defesa_arma_3', .19, .225, 7500, 2, b => { add(b, contato(4500, 280), 1); add(b, metal(24, 1100, 6200, 85, .5), .75); add(b, metal(20, 1600, 7000, 95, .6), .5, .031); add(b, contato(5000), .5, .031); add(b, carne(1000, 520, 45), .9); add(b, corpo(210, 125, 38), .7); add(b, pano(.09, 1600, 1000, 160, cai(1.5)), .15, .07); });

// ---------- agarrão
// 1: mão fecha na gola e o pano estica, subindo
salva('agarra_1', .19, .18, 4800, 1.5, b => { add(b, contato(2000), 1); add(b, carne(850, 480, 55), 1.2); add(b, corpo(170, 125, 55), .45); add(b, pano(.17, 650, 1900, 420, morro(.45, 1.1)), .72, .015); });
// 2: duas mãos, uma depois da outra, puxão curto
salva('agarra_2', .15, .18, 4000, 1.6, b => { add(b, contato(1800), .7); add(b, carne(750, 480, 75), .95); add(b, carne(1200, 700, 70), .9, .036); add(b, contato(2600), .6, .036); add(b, corpo(160, 122, 60), .5, .036); add(b, pano(.105, 1900, 1000, 260, cai(1.2)), .6, .042); });

// ---------- escape
// 1: braço abre o agarrão num tranco e o pano chicoteia
salva('escapa_1', .25, .25, 5200, 1.9, b => { add(b, contato(3200, 300), .9); add(b, carne(1400, 600, 40), 1.1); add(b, corpo(215, 125, 32), .9); add(b, pano(.17, 2300, 800, 200, morro(.15, 1.5)), .5, .025); add(b, arrasto(.13, 900, 90, morro(.3)), .28, .11); });
// 2: pano escapa da mão primeiro, empurrão logo depois, os dois recuam
salva('escapa_2', .285, .25, 4600, 2, b => { add(b, contato(2600), .5); add(b, pano(.06, 1200, 2600, 500, morro(.6, 1)), .75); add(b, contato(2800, 300), .8, .045); add(b, carne(1100, 480, 38), 1.15, .045); add(b, corpo(190, 120, 30), 1, .045); add(b, arrasto(.08, 1200, 120, morro(.25)), .35, .125); add(b, arrasto(.09, 800, 120, morro(.25)), .3, .19); });
