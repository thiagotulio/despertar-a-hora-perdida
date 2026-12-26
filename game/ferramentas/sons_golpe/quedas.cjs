// Sons de queda, parede e aterrissagem, por síntese em camadas.
// Uso: node quedas.cjs <pasta de saída>   (sem dependências; a semente fixa repete sempre o mesmo resultado)
const fs = require('fs'), path = require('path');
const OUT = process.argv[2];
if (!OUT) { console.error('Uso: node quedas.cjs <pasta de saída>'); process.exit(1); }
fs.mkdirSync(OUT, { recursive: true });
const SR = 44100, PI2 = Math.PI * 2;

// ---------- base ----------
let sd = 1;
const semente = n => { sd = n >>> 0; };
const ale = () => { sd = (sd + 0x6D2B79F5) | 0; let t = Math.imul(sd ^ (sd >>> 15), 1 | sd); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const entre = (a, b) => a + (b - a) * ale();
const buf = s => new Float64Array(Math.round(s * SR));
const soma = (d, s, g = 1, t = 0) => { const o = Math.round(t * SR); for (let i = 0; i < s.length && i + o < d.length; i++) d[i + o] += s[i] * g; return d; };
const ruido = s => buf(s).map(() => ale() * 2 - 1);
function filtro(b, tipo, fc, q = 0.707) { // fc: número ou função do tempo em segundos
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, c; const f = typeof fc === 'function' ? fc : () => fc;
  return b.map((x, i) => {
    if (i % 32 === 0) {
      const w = PI2 * Math.min(18000, f(i / SR)) / SR, al = Math.sin(w) / (2 * q), co = Math.cos(w), a0 = 1 + al;
      const n = tipo === 'lp' ? [(1 - co) / 2, 1 - co, (1 - co) / 2] : tipo === 'hp' ? [(1 + co) / 2, -1 - co, (1 + co) / 2] : [al, 0, -al];
      c = [...n.map(v => v / a0), -2 * co / a0, (1 - al) / a0];
    }
    const y = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; return y;
  });
}
const cai = (b, tau, atq = 0.0008) => b.map((v, i) => { const t = i / SR; return v * Math.min(1, t / atq) * Math.exp(-t / tau); });
const norma = b => { let p = 1e-9; for (const v of b) p = Math.max(p, Math.abs(v)); return b.map(v => v / p); };

// ---------- camadas ----------
// modo amortecido: a altura cai de f0 a f1; um tremor aleatório lento tira o som de "tom"
function modo(f0, f1, queda, tau) {
  let p = 0, w = 0; const n = Math.min(1.2, tau * 7);
  return buf(n).map((_, i) => { const t = i / SR; w += ((ale() * 2 - 1) - w) * 0.012; p += (f1 + (f0 - f1) * Math.exp(-t / queda)) * (1 + w * 1.6) / SR; return Math.sin(p * PI2 + 0.35) * Math.min(1, t / 0.001) * Math.exp(-t / tau); });
}
// corpo: lista de [f0, f1, tau, ganho]
const corpo = l => { const b = buf(1.2); for (const [a, z, tau, g] of l) soma(b, modo(a, z, 0.028, tau), g); return b; };
// massa: ruído grave que escurece enquanto morre (carne e chão, não estalo)
const massa = (de, ate, tau, atq = 0.0028) => norma(cai(filtro(filtro(ruido(tau * 7), 'lp', t => ate + (de - ate) * Math.exp(-t / 0.018)), 'lp', t => 1.5 * (ate + (de - ate) * Math.exp(-t / 0.018))), tau, atq));
// pano: ruído médio com rajadas irregulares
function pano(s, fc, rajadas) {
  const r = filtro(filtro(ruido(s), 'bp', fc, 0.6), 'lp', 3800), e = buf(s);
  for (const [t, larg, g] of rajadas) for (let i = 0; i < e.length; i++) { const x = (i / SR - t) / larg; e[i] += g * (x < 0 ? Math.exp(-x * x * 9) : Math.exp(-x * 1.6)); }
  let w = 0; return norma(r).map((v, i) => { w += (ale() - w) * 0.01; return v * e[i] * (0.4 + 1.2 * w) * Math.min(1, i / 60); });
}
const poeira = (s, fc, sobe) => { const n = filtro(filtro(ruido(s), 'lp', fc), 'hp', 500); return norma(n).map((v, i) => { const t = i / SR; return v * (1 - Math.exp(-t / sobe)) * Math.exp(-t / (s * 0.28)); }); };
// detritos: grãos curtos de ruído, rareando com o tempo
function graos(n, s, fMin, fMax, tMin, tMax, curva = 1.8) {
  const b = buf(s + 0.05);
  for (let k = 0; k < n; k++) {
    const x = Math.pow(ale(), curva), fc = fMin * Math.pow(fMax / fMin, ale()), tau = entre(tMin, tMax);
    soma(b, norma(cai(filtro(ruido(tau * 7), 'bp', fc, 0.9), tau, 0.0003)), (0.25 + 0.75 * ale() ** 2) * (1 - 0.65 * x), x * s);
  }
  return b;
}
// rachadura: estalos de pedra em sequência irregular, cada um com miolo médio
function racha(tempos, fc) { const b = buf(0.45); for (const [t, g] of tempos) { soma(b, norma(cai(filtro(ruido(0.06), 'bp', fc * entre(0.7, 1.4), 0.7), entre(0.004, 0.011), 0.0003)), g, t); soma(b, norma(cai(filtro(ruido(0.03), 'hp', 2200), 0.0022, 0.0002)), g * 0.4, t); } return b; }
// chão ou parede devolvendo o som: poucas reflexões curtas e escuras
function reflexo(b, l, fc) { const m = filtro(b, 'lp', fc), o = b.slice(); for (const [t, g] of l) soma(o, m, g, t); return o; }

// ---------- saída ----------
const J = Math.round(0.05 * SR);
function forte(b) { let s = 0, m = 0; for (let i = 0; i < b.length; i++) { s += b[i] * b[i]; if (i >= J) s -= b[i - J] * b[i - J]; m = Math.max(m, s); } return Math.sqrt(m / J); }
// joelho proporcional ao volume: arredonda a ponta inicial, que soaria como estalo
const limitador = alvo => { const j = Math.min(0.55, alvo * 1.35), r = j * 0.6; return v => { const a = Math.abs(v); return a > j ? Math.sign(v) * (j + r * Math.tanh((a - j) / r)) : v; }; };
function salva(nome, b, alvo, fade = 0.06) {
  const limita = limitador(alvo); b = filtro(b, 'hp', 30);
  const nf = Math.round(fade * SR); for (let i = 0; i < nf; i++) b[b.length - 1 - i] *= 0.5 - 0.5 * Math.cos(Math.PI * i / nf);
  let g = alvo / forte(b); for (let k = 0; k < 40; k++) g *= alvo / forte(b.map(v => limita(v * g)));
  b = b.map(v => limita(v * g));
  // tira o resto de DC com uma janela, para as pontas continuarem em zero
  let m = 0, jn = 0; const jan = i => Math.sin(Math.PI * i / (b.length - 1)) ** 2; for (let i = 0; i < b.length; i++) { m += b[i]; jn += jan(i); } b = b.map((v, i) => v - m / jn * jan(i));
  const o = Buffer.alloc(44 + b.length * 2); o.write('RIFF'); o.writeUInt32LE(36 + b.length * 2, 4); o.write('WAVEfmt ', 8); o.writeUInt32LE(16, 16); o.writeUInt16LE(1, 20); o.writeUInt16LE(1, 22); o.writeUInt32LE(SR, 24); o.writeUInt32LE(SR * 2, 28); o.writeUInt16LE(2, 32); o.writeUInt16LE(16, 34); o.write('data', 36); o.writeUInt32LE(b.length * 2, 40);
  b.forEach((v, i) => o.writeInt16LE(Math.round(Math.max(-0.89, Math.min(0.89, v)) * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(OUT, nome + '.wav'), o); console.log(nome + '.wav', (b.length / SR).toFixed(3) + ' s');
}

// ---------- quedas ----------
// 1: costas chapadas no chão; o braço bate 95 ms depois
semente(101); { const b = buf(0.46);
  soma(b, corpo([[125, 62, 0.042, 1], [98, 84, 0.026, 0.4]]), 0.9); soma(b, massa(1100, 230, 0.030), 0.85);
  soma(b, massa(2200, 700, 0.007), 0.22);
  soma(b, corpo([[130, 96, 0.020, 1]]), 0.28, 0.095); soma(b, massa(1300, 420, 0.014), 0.36, 0.095);
  soma(b, pano(0.4, 1100, [[0.012, 0.03, 0.8], [0.10, 0.035, 0.6], [0.19, 0.06, 0.45]]), 0.40);
  soma(b, poeira(0.42, 2600, 0.03), 0.12); soma(b, graos(7, 0.28, 900, 3000, 0.001, 0.003), 0.06, 0.05);
  salva('queda_1', b, 0.29); }
// 2: cai de lado, ombro e quadril quase juntos (28 ms); a perna larga pesada 135 ms depois; mais grave e longa
semente(202); { const b = buf(0.57);
  soma(b, corpo([[118, 62, 0.045, 1]]), 0.75); soma(b, massa(900, 260, 0.028), 0.85);
  soma(b, corpo([[104, 58, 0.050, 1], [128, 88, 0.03, 0.5]]), 0.6, 0.028); soma(b, massa(1000, 270, 0.034), 0.8, 0.028);
  soma(b, corpo([[112, 70, 0.030, 1]]), 0.45, 0.135); soma(b, massa(900, 300, 0.022), 0.42, 0.135);
  soma(b, pano(0.52, 800, [[0.02, 0.05, 0.7], [0.14, 0.05, 0.6], [0.27, 0.09, 0.5]]), 0.36);
  soma(b, poeira(0.54, 1900, 0.05), 0.14);
  salva('queda_2', b, 0.29, 0.08); }
// 3: baque curto e seco de costas; mão a 65 ms, calcanhar a 125 ms; roupa mais presente
semente(303); { const b = buf(0.39);
  soma(b, corpo([[130, 76, 0.030, 1], [84, 58, 0.036, 0.5]]), 0.85); soma(b, massa(1500, 300, 0.022), 0.95);
  soma(b, massa(1600, 620, 0.009), 0.3, 0.065);
  soma(b, corpo([[128, 105, 0.016, 1]]), 0.25, 0.125); soma(b, massa(1000, 380, 0.013), 0.32, 0.125);
  soma(b, pano(0.34, 1500, [[0.008, 0.02, 1], [0.07, 0.025, 0.7], [0.15, 0.05, 0.6]]), 0.42);
  soma(b, graos(14, 0.24, 1100, 3600, 0.0008, 0.0025, 1.3), 0.07, 0.03);
  salva('queda_3', b, 0.29); }

// ---------- quedas fortes ----------
// 1: baque enorme, quiques a 210 e 345 ms, pedrinhas espalhando
semente(411); { let b = buf(0.92);
  soma(b, corpo([[118, 45, 0.105, 1], [82, 52, 0.07, 0.5]]), 1); soma(b, massa(1500, 170, 0.060), 0.85); soma(b, massa(3000, 800, 0.009, 0.001), 0.28);
  soma(b, corpo([[108, 58, 0.050, 1]]), 0.55, 0.21); soma(b, massa(1000, 230, 0.032), 0.5, 0.21);
  soma(b, corpo([[120, 78, 0.028, 1]]), 0.26, 0.345); soma(b, massa(1100, 330, 0.018), 0.3, 0.345);
  b = reflexo(b, [[0.019, 0.22], [0.037, 0.15], [0.061, 0.1]], 500);
  soma(b, pano(0.6, 900, [[0.02, 0.05, 0.6], [0.22, 0.05, 0.6], [0.36, 0.08, 0.4]]), 0.2);
  soma(b, poeira(0.9, 2200, 0.05), 0.12); soma(b, graos(34, 0.72, 1000, 4800, 0.001, 0.004, 1.5), 0.30, 0.05);
  salva('queda_forte_1', b, 0.44, 0.12); }
// 2: bate, arrasta e quica cedo (150 ms) e tarde (400 ms); chão cedendo, pedras maiores
semente(422); { let b = buf(0.98);
  soma(b, corpo([[96, 47, 0.085, 1], [130, 66, 0.05, 0.55]]), 1); soma(b, massa(1000, 200, 0.075), 1); soma(b, racha([[0.004, 0.6], [0.031, 0.4], [0.052, 0.25]], 700), 0.35);
  soma(b, corpo([[116, 66, 0.036, 1]]), 0.36, 0.15); soma(b, massa(1200, 280, 0.025), 0.42, 0.15);
  soma(b, corpo([[98, 54, 0.048, 1]]), 0.42, 0.40); soma(b, massa(800, 230, 0.034), 0.42, 0.40);
  b = reflexo(b, [[0.026, 0.25], [0.049, 0.16], [0.083, 0.1]], 380);
  soma(b, pano(0.8, 650, [[0.03, 0.06, 0.4], [0.24, 0.12, 0.8], [0.42, 0.07, 0.5]]), 0.26);
  soma(b, poeira(0.95, 1600, 0.08), 0.14); soma(b, graos(17, 0.8, 600, 2600, 0.002, 0.007, 1.2), 0.36, 0.07);
  salva('queda_forte_2', b, 0.44, 0.12); }

// ---------- parede ----------
// 1: pancada larga, rachadura rápida e farelo fino
semente(511); { let b = buf(0.64);
  soma(b, corpo([[130, 68, 0.050, 1], [90, 55, 0.055, 0.6]]), 0.95); soma(b, massa(2400, 330, 0.040, 0.0012), 1); soma(b, massa(5000, 1500, 0.007, 0.0005), 0.3);
  soma(b, racha([[0.003, 0.8], [0.022, 0.6], [0.035, 0.85], [0.058, 0.45], [0.071, 0.5], [0.112, 0.3]], 1300), 0.5);
  b = reflexo(b, [[0.011, 0.3], [0.023, 0.2], [0.041, 0.12]], 1100);
  soma(b, poeira(0.6, 3500, 0.04), 0.1); soma(b, graos(60, 0.5, 1500, 6500, 0.0006, 0.0025, 1.4), 0.24, 0.05);
  salva('parede_1', b, 0.44, 0.08); }
// 2: mais funda; a placa cede aos 85 ms e solta pedaços grandes que caem no fim
semente(522); { let b = buf(0.77);
  soma(b, corpo([[108, 56, 0.065, 1], [126, 80, 0.035, 0.5]]), 1); soma(b, massa(1700, 260, 0.046, 0.0012), 1);
  soma(b, racha([[0.005, 0.5], [0.048, 0.4], [0.085, 1], [0.094, 0.7], [0.131, 0.5], [0.19, 0.3]], 850), 0.55); soma(b, massa(1300, 350, 0.024), 0.35, 0.085);
  b = reflexo(b, [[0.016, 0.3], [0.034, 0.2], [0.058, 0.13]], 750);
  soma(b, poeira(0.74, 2500, 0.07), 0.12); soma(b, graos(24, 0.6, 700, 3200, 0.0015, 0.005, 1.0), 0.3, 0.09); soma(b, graos(22, 0.5, 2200, 5500, 0.0006, 0.002, 1.3), 0.12, 0.1);
  salva('parede_2', b, 0.44, 0.1); }

// ---------- aterrissagem ----------
// 1: dois pés quase juntos (16 ms)
semente(611); { const b = buf(0.14);
  soma(b, corpo([[125, 82, 0.018, 1]]), 0.7); soma(b, massa(1300, 380, 0.011), 0.8); soma(b, massa(1500, 480, 0.009), 0.5, 0.016);
  soma(b, pano(0.13, 1500, [[0.02, 0.03, 0.8]]), 0.16); salva('aterrissa_1', b, 0.11, 0.03); }
// 2: pé inteiro, mais fundo, com sola raspando
semente(622); { const b = buf(0.175);
  soma(b, corpo([[104, 66, 0.024, 1]]), 0.85); soma(b, massa(900, 280, 0.016), 0.8);
  soma(b, pano(0.17, 2200, [[0.045, 0.035, 1]]), 0.17); salva('aterrissa_2', b, 0.11, 0.04); }
// 3: ponta do pé e depois calcanhar (34 ms), curta e leve
semente(633); { const b = buf(0.115);
  soma(b, massa(1900, 600, 0.007), 0.65); soma(b, corpo([[130, 108, 0.012, 1]]), 0.45);
  soma(b, corpo([[118, 88, 0.014, 1]]), 0.6, 0.034); soma(b, massa(1000, 360, 0.010), 0.6, 0.034);
  salva('aterrissa_3', b, 0.11, 0.025); }
