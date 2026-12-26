// Sons de soco: leves, fortes e vento. Uso: node socos.cjs <pasta de saída>
// WAV mono 44100 Hz 16 bits, sem dependências; cada arquivo tem semente própria e fixa.
const fs = require('fs'), path = require('path');
const OUT = process.argv[2];
if (!OUT) { console.error('uso: node socos.cjs <pasta de saída>'); process.exit(1); }
fs.mkdirSync(OUT, { recursive: true });
const SR = 44100, PI2 = Math.PI * 2, TETO = 0.88;

let sd = 1;
const rnd = () => { sd = (sd + 0x6D2B79F5) | 0; let t = Math.imul(sd ^ (sd >>> 15), 1 | sd); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 2147483648 - 1; };
const buf = s => new Float64Array(Math.round(s * SR));
const soma = (d, s, g, t = 0) => { const o = Math.round(t * SR); for (let i = 0; i < s.length && i + o < d.length; i++) d[i + o] += s[i] * g; };
const rms = (b, a = 0, n = b.length) => { let s = 0; for (let i = a; i < a + n; i++) s += b[i] * b[i]; return Math.sqrt(s / n); };
const forte = b => { const w = Math.min(b.length, Math.round(.05 * SR)); let m = 0; for (let i = 0; i + w <= b.length; i += 44) m = Math.max(m, rms(b, i, w)); return m; };

// Biquad com frequência fixa ou variável no tempo (fc em função dos segundos)
function filtro(b, tipo, fc, q = .75) {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, c; const f = typeof fc === 'function' ? fc : () => fc;
  return b.map((x, i) => {
    if (i % 16 === 0) {
      const w = PI2 * Math.min(19000, f(i / SR)) / SR, al = Math.sin(w) / (2 * q), k = Math.cos(w), a0 = 1 + al;
      const n = tipo === 'lp' ? [(1 - k) / 2, 1 - k, (1 - k) / 2] : tipo === 'hp' ? [(1 + k) / 2, -1 - k, (1 + k) / 2] : [al, 0, -al];
      c = [n[0] / a0, n[1] / a0, n[2] / a0, -2 * k / a0, (1 - al) / a0];
    }
    const y = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; return y;
  });
}
// Cada camada de ruído sai com pico 1, para os ganhos das receitas serem comparáveis
const norma = b => { let p = 0; for (const v of b) p = Math.max(p, Math.abs(v)); return b.map(v => v / (p || 1)); };
const ruido = s => { for (let i = 0; i < 50; i++) rnd(); return buf(s).map(rnd); };

// Estalo: ruído em faixa, ataque de fração de ms e queda em dois tempos
function estalo(lo, hi, queda, q = .75) {
  const n = filtro(filtro(ruido(queda * 7), 'hp', lo, q), 'lp', hi, q);
  return norma(n.map((v, i) => { const t = i / SR; return v * Math.min(1, t / .0004) * (.75 * Math.exp(-t / queda) + .25 * Math.exp(-t / (queda * 2.2))); }));
}
// Corpo: modos amortecidos não harmônicos, com a altura caindo juntos
function corpo(f0, f1, tauAltura, queda, modos) {
  const b = buf(queda * 7), fase = modos.map(() => 0);
  return b.map((_, i) => {
    const t = i / SR, f = f1 + (f0 - f1) * Math.exp(-t / tauAltura); let v = 0;
    modos.forEach(([m, g, k], j) => { fase[j] += PI2 * f * m / SR; v += Math.sin(fase[j]) * g * Math.exp(-t * k / queda); });
    return v;
  });
}
// Carne/pano: ruído com tremor irregular, para soar como matéria e não como chiado liso
function materia(lo, hi, ataque, queda, grao) {
  const n = filtro(filtro(ruido(queda * 6), 'hp', lo), 'lp', hi); let alvo = 1, a = 1;
  return norma(n.map((v, i) => { const t = i / SR; if (i % Math.round(grao * SR) === 0) alvo = .25 + .75 * Math.abs(rnd()); a += (alvo - a) * .03; return v * a * Math.min(1, t / ataque) * Math.exp(-t / queda); }));
}

// Ajusta o ganho até o trecho forte bater o alvo, com limite suave; tira DC e fecha com fade
function salva(nome, b, alvo, fade) {
  b = filtro(b, 'hp', 32, .7);
  const n = b.length, nf = Math.round(fade * SR);
  const jan = b.map((_, i) => Math.min(1, i / 8) * (i > n - nf ? .5 - .5 * Math.cos(Math.PI * (n - 1 - i) / nf) : 1));
  const faz = g => {
    const r = b.map((v, i) => TETO * Math.tanh(v * g / TETO) * jan[i]);
    let m = 0, s = 0; for (let i = 0; i < n; i++) { m += r[i]; s += jan[i]; }
    return r.map((v, i) => Math.max(-.89, Math.min(.89, v - m / s * jan[i])));
  };
  let lo = 0, hi = 100; for (let k = 0; k < 28; k++) { const g = (lo + hi) / 2; if (forte(faz(g)) < alvo) lo = g; else hi = g; }
  const r = faz(lo), o = Buffer.alloc(44 + n * 2);
  o.write('RIFF'); o.writeUInt32LE(36 + n * 2, 4); o.write('WAVEfmt ', 8); o.writeUInt32LE(16, 16); o.writeUInt16LE(1, 20); o.writeUInt16LE(1, 22);
  o.writeUInt32LE(SR, 24); o.writeUInt32LE(SR * 2, 28); o.writeUInt16LE(2, 32); o.writeUInt16LE(16, 34); o.write('data', 36); o.writeUInt32LE(n * 2, 40);
  r.forEach((v, i) => o.writeInt16LE(Math.round(v * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(OUT, nome + '.wav'), o);
}

// Receita de impacto. Camadas: [ganho, atraso, ...parâmetros]
function impacto(nome, r) {
  sd = r.semente; const b = buf(r.dur);
  for (const [g, t, ...p] of r.estalos) soma(b, estalo(...p), g, t);
  for (const [g, t, ...p] of r.corpos) soma(b, corpo(...p), g, t);
  for (const [g, t, ...p] of r.materias) soma(b, materia(...p), g, t);
  const s = b.map(v => Math.tanh(v * r.sat) / Math.tanh(r.sat));
  // Segunda dose de estalo depois da saturação: a frente do golpe não é engolida pelo grave
  sd = r.semente + 7; for (const [g, t, ...p] of r.estalos) soma(s, estalo(...p), g * r.frente, t);
  salva(nome, s, r.alvo, r.fade);
}
const PUNHO = [[1, 1, 1], [1.63, .45, 1.6], [2.41, .22, 2.4]], PEITO = [[1, 1, 1], [1.47, .5, 1.5], [2.17, .3, 2.1], [3.3, .15, 3]];

// 1: jab seco e centrado
impacto('soco_leve_1', { semente: 101, dur: .14, fade: .04, alvo: .31, frente: 0.35, sat: 1.3,
  estalos: [[.6, 0, 2500, 9000, .0015], [1.1, .0004, 900, 3200, .010]],
  corpos: [[.5, 0, 210, 125, .012, .020, PUNHO]], materias: [[.4, .002, 250, 900, .002, .018, .003], [.08, .012, 2500, 6500, .006, .022, .004]] });
// 2: tapa mais agudo e curto, quase sem corpo
impacto('soco_leve_2', { semente: 202, dur: .11, fade: .03, alvo: .30, frente: 0.35, sat: 1.6,
  estalos: [[.8, 0, 3200, 11000, .0012], [1.2, .0003, 1400, 4200, .0075]],
  corpos: [[.32, 0, 250, 160, .008, .013, PUNHO]], materias: [[.3, .001, 400, 1300, .001, .013, .002]] });
// 3: punho fechado na barriga, mais abafado
impacto('soco_leve_3', { semente: 303, dur: .17, fade: .05, alvo: .32, frente: 0.35, sat: 1.4,
  estalos: [[.45, 0, 1800, 6000, .002], [.9, .0004, 650, 2100, .012]],
  corpos: [[.65, 0, 175, 100, .016, .026, PUNHO]], materias: [[.6, .003, 180, 700, .003, .024, .004], [.06, .018, 1800, 4500, .008, .03, .005]] });
// 4: contato duplo, nós dos dedos e depois a mão, com raspão de pano
impacto('soco_leve_4', { semente: 404, dur: .16, fade: .05, alvo: .31, frente: 0.35, sat: 1.4,
  estalos: [[.6, 0, 2800, 8000, .0013], [1.3, .0003, 1200, 3500, .005], [.75, .011, 800, 2700, .0095]],
  corpos: [[.5, .001, 190, 115, .012, .019, PUNHO]], materias: [[.35, .010, 300, 1000, .002, .018, .003], [.16, .02, 2200, 6000, .006, .028, .004]] });

// 1: direto pesado, estalo claro e pancada firme
impacto('soco_forte_1', { semente: 511, dur: .32, fade: .10, alvo: .42, frente: 0.7, sat: 1.8,
  estalos: [[.8, 0, 2500, 9000, .002], [1.4, .0005, 850, 3300, .017]],
  corpos: [[1, .001, 175, 72, .022, .052, PEITO]], materias: [[1, .003, 260, 1000, .003, .035, .004], [.1, .03, 1500, 4500, .012, .04, .005]] });
// 2: gancho no corpo, grave e carnudo
impacto('soco_forte_2', { semente: 622, dur: .40, fade: .13, alvo: .43, frente: 0.8, sat: 1.7,
  estalos: [[.6, 0, 1800, 6500, .0025], [1.35, .0005, 700, 2500, .021]],
  corpos: [[1.1, .002, 150, 68, .028, .062, PEITO]], materias: [[1.3, .004, 220, 800, .004, .046, .006], [.09, .04, 1100, 3500, .015, .05, .007]] });
// 3: cruzado no queixo, estalo duplo e corpo mais curto
impacto('soco_forte_3', { semente: 733, dur: .28, fade: .09, alvo: .42, frente: 0.7, sat: 2.1,
  estalos: [[1, 0, 3000, 11000, .0018], [1.4, .0004, 1300, 4200, .009], [1, .013, 900, 3000, .015]],
  corpos: [[.95, .003, 200, 88, .018, .040, PEITO]], materias: [[.9, .006, 300, 1200, .003, .030, .003], [.13, .03, 2000, 6000, .010, .035, .004]] });

// Vento: ruído em faixa larga que sobe e desce; ponto = posição do auge (0 a 1)
function vento(nome, r) {
  sd = r.semente; const x = t => t / r.dur, sino = t => { const u = x(t); return u < r.ponto ? Math.sin(Math.PI / 2 * u / r.ponto) ** r.sobe : Math.cos(Math.PI / 2 * (u - r.ponto) / (1 - r.ponto)) ** r.desce; };
  const n = ruido(r.dur), fc = t => r.f0 + (r.f1 - r.f0) * sino(t);
  const a = filtro(filtro(n, 'bp', fc, r.q), 'lp', t => fc(t) * 2.5), c = filtro(ruido(r.dur), 'bp', t => fc(t) * 2.3, .7);
  salva(nome, a.map((v, i) => (v + c[i] * r.ar) * sino(i / SR)), r.alvo, .03);
}
vento('vento_soco_1', { semente: 811, dur: .14, ponto: .42, sobe: 1.6, desce: 2.0, f0: 450, f1: 1500, q: .9, ar: .25, alvo: .12 });
vento('vento_soco_2', { semente: 822, dur: .11, ponto: .33, sobe: 1.3, desce: 2.2, f0: 700, f1: 2300, q: .9, ar: .3, alvo: .12 });
vento('vento_soco_3', { semente: 833, dur: .175, ponto: .42, sobe: 2.0, desce: 1.6, f0: 280, f1: 950, q: .8, ar: .2, alvo: .125 });
