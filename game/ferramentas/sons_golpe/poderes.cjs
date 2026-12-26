// Sons de poder: laminas, magia, raio, explosao, aura, sombra, choque, Sistema, gongo e K.O. Uso: node poderes.cjs <pasta de saída>
// WAV mono 44100 Hz 16 bits, sem dependências; cada arquivo tem semente própria e fixa. Confira com: node mede.cjs <pasta>
// O mesmo arquivo toca em tons de 0,4 a 1,8: por isso todos têm corpo entre 150 e 3000 Hz, nunca só grave ou só agudo.
const fs = require('fs'), path = require('path');
const OUT = process.argv[2];
if (!OUT) { console.error('uso: node poderes.cjs <pasta de saída>'); process.exit(1); }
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

const PUNHO = [[1, 1, 1], [1.63, .45, 1.6], [2.41, .22, 2.4]], PEITO = [[1, 1, 1], [1.47, .5, 1.5], [2.17, .3, 2.1], [3.3, .15, 3]];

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

// ---------- camadas dos poderes
const lim01 = v => Math.max(0, Math.min(1, v)), liga = (a, b, t) => a * Math.pow(b / a, lim01(t)); // varredura exponencial
const decai = (a, k) => t => Math.min(1, t / a) * Math.exp(-t / k);
const sat = (b, g) => b.map(v => Math.tanh(v * g) / Math.tanh(g));
// Ar: ruído em faixa que desliza, com curva própria
const ar = (dur, fc, q, curva) => norma(filtro(ruido(dur), 'bp', fc, q).map((v, i) => v * curva(i / SR)));
// Onda: dente de serra ou quase quadrada, com a altura tremida por ruído para não virar nota limpa
function onda(dur, f, treme, curva, tipo = 'serra', vozes = [1, 1.007, .992]) {
  const b = buf(dur), p = vozes.map(() => Math.abs(rnd())); let d = 0;
  return norma(b.map((_, i) => {
    const t = i / SR; d += (rnd() - d) * .012; let v = 0;
    vozes.forEach((k, j) => { p[j] = (p[j] + f(t) * k * (1 + treme * d * 8) / SR) % 1; v += tipo === 'serra' ? 2 * p[j] - 1 : Math.tanh(3 * Math.sin(p[j] * PI2)); });
    return v * curva(t);
  }));
}
// Tremor irregular (chama, plasma): multiplica por degraus sorteados e alisados
function tremor(b, porSegundo, fundo) { let a = 1, alvo = 1; const n = Math.round(SR / porSegundo), k = 6 / n;
  return b.map((v, i) => { if (i % n === 0) alvo = fundo + (1 - fundo) * Math.abs(rnd()); a += (alvo - a) * k; return v * a; }); }
// Grãos sorteados: detritos, estilhaços de vidro, faíscas. dens(t) = grãos por segundo
function graos(dur, dens, lo, hi, queda, curva) {
  const b = buf(dur); let t = 0;
  while (t < dur) {
    t += -Math.log(1 - Math.abs(rnd()) * .9999) / Math.max(1, dens(t)); if (t >= dur) break;
    const f = liga(lo, hi, Math.abs(rnd())), k = queda * (.4 + 1.2 * Math.abs(rnd()));
    soma(b, estalo(f * .75, f * 1.6, k, 1.1), (.25 + .75 * rnd() ** 2) * curva(t), t);
  }
  return norma(b);
}
// Vidro: lâminas curtas de faixa estreita, sem ressoar tempo bastante para virar sino
function vidro(dur, dens, lo, hi, queda, curva) {
  const b = buf(dur); let t = 0;
  while (t < dur) {
    const f = liga(lo, hi, Math.abs(rnd())), k = queda * (.5 + Math.abs(rnd())), n = filtro(ruido(k * 6), 'bp', f, 9), r = filtro(ruido(k * 6), 'bp', f * 1.73, 7);
    soma(b, norma(n.map((v, i) => (v + r[i] * .7) * Math.min(1, i / 12) * Math.exp(-i / SR / k))), (.3 + .7 * Math.abs(rnd())) * curva(t), t);
    t += -Math.log(1 - Math.abs(rnd()) * .9999) / Math.max(1, dens(t));
  }
  return norma(b);
}
// Sala: ecos difusos escuros, só para dar cauda
function sala(b, volta, abafa) {
  const o = buf(b.length / SR);
  for (const d of [1237, 1481, 1693, 1951, 2203, 2459, 2741, 3011]) {
    const l = new Float64Array(d); let p = 0, z = 0;
    for (let i = 0; i < b.length; i++) { const y = l[p]; z += (y - z) * abafa; l[p] = b[i] + z * volta; p = (p + 1) % d; o[i] += y; }
  }
  return norma(o);
}
// mistura: [ganho, camada, atraso]; frente entra depois da saturação, para o ataque não sumir no grave
function som(nome, semente, dur, alvo, fade, drive, camadas, frente = () => []) {
  sd = semente; const b = buf(dur); for (const [g, c, t] of camadas()) soma(b, c, g, t || 0);
  const s = drive ? sat(b, drive) : b; for (const [g, c, t] of frente()) soma(s, c, g, t || 0);
  salva(nome, s, alvo, fade);
}

// ---------- lâminas
// Corte no ar: assobio largo do fio que sobe e cai, turbulência atrás e um fiapo de aço
function corte(nome, semente, dur, auge, f0, f1, aco) {
  const c = t => t < auge ? (.25 + .75 * t / auge) ** 1.5 * Math.min(1, t / .002) : Math.exp(-(t - auge) / (dur * .17));
  const f = t => t < auge ? liga(f0, f1, t / auge) : liga(f1, f0 * .55, (t - auge) / (dur - auge));
  som(nome, semente, dur, .278, dur * .35, 1.1, () => [
    [1, ar(dur, f, 2.2, c)], [.55, ar(dur, t => f(t) * .42, 1.2, c)], [.35, ar(dur, t => Math.min(12000, f(t) * 1.9), 1.5, c)],
    [aco, tremor(ar(dur, t => f(t) * 1.27, 14, c), 160, .2)]], () => [[.25, estalo(2500, 9000, .002)]]);
}
corte('slash', 1101, .32, .045, 1500, 4300, .35);
corte('slash_1', 1112, .28, .038, 1700, 4800, .3);
corte('slash_2', 1123, .33, .055, 1200, 3600, .35);
corte('slash_3', 1134, .25, .030, 2100, 5600, .25);

// Lâmina na carne: fio entrando, rasgo molhado granulado e pancada curta por baixo
function talho(nome, semente, dur, fio, rasgo, grave) {
  som(nome, semente, dur, .485, .12, 1.8, () => [
    [1, estalo(fio * .6, fio * 2.2, .011)], [.8, tremor(ar(dur, t => liga(fio, fio * .3, t / .12), 1.6, decai(.0008, .035)), 220, .25)],
    [.95, graos(dur, t => 420 * Math.exp(-t / .07) + 15, rasgo, rasgo * 3.6, .006, decai(.001, .075)), .006],
    [.6, materia(rasgo * .5, rasgo * 2, .002, .05, .004), .004], [.75, corpo(grave * 1.7, grave, .02, .04, PEITO), .001]],
    () => [[.7, estalo(fio, fio * 3, .003)]]);
}
talho('slash_hit', 1201, .40, 3000, 650, 105);
talho('slash_hit_1', 1212, .36, 3300, 720, 112);
talho('slash_hit_2', 1223, .42, 2500, 540, 96);
talho('slash_hit_3', 1234, .32, 3900, 850, 124);

// Pulo: empurrão do pé, pano e ar subindo
som('jump', 1301, .26, .209, .10, 1.1, () => [
  [1, ar(.26, t => liga(500, 2300, t / .13), 1, t => Math.min(1, .35 + t / .05) * Math.min(1, t / .001) * Math.exp(-Math.max(0, t - .05) / .055))],
  [.45, tremor(ar(.26, t => liga(1500, 4200, t / .15), .9, decai(.02, .07)), 90, .2)],
  [.55, corpo(210, 120, .015, .018, PUNHO)], [.35, estalo(500, 2200, .006)]]);

// ---------- energia
// Magia: disparo que abre para cima, com zumbido instável, brilho de vidro miúdo e sopro
som('magic', 1401, .50, .478, .22, 1.7, () => [
  [.9, filtro(onda(.5, t => liga(150, 330, t / .16) * (1 - .35 * lim01((t - .16) / .3)), .5, decai(.002, .14), 'serra', [1, 1.013, 2.51]), 'lp', t => liga(5000, 1000, t / .4), 1.1)],
  [1.1, tremor(ar(.5, t => liga(800, 2600, t / .18), 1.3, decai(.002, .13)), 70, .35)],
  [.45, vidro(.5, t => 70, 1900, 5200, .008, decai(.004, .16)), .02], [.35, corpo(260, 130, .03, .04, PUNHO)]],
  () => [[.4, estalo(1200, 6000, .005)]]);
// Raio: corpo grosso de plasma que segura e desliga caindo
{ const c = t => Math.min(1, t / .001) * (1 - .25 * lim01(t / .2)) * (t > .28 ? Math.exp(-(t - .28) / .07) : 1);
  som('beam', 1501, .52, .478, .16, 2.0, () => [
    [1, tremor(filtro(onda(.52, t => liga(190, 118, t / .1) * (t > .28 ? liga(1, .6, (t - .28) / .24) : 1), .6, c, 'serra', [1, 1.011, 2.017, 3.49]), 'lp', t => liga(5000, 1700, t / .45), .9), 55, .55)],
    [1, tremor(ar(.52, t => liga(3200, 1500, t / .4), .9, c), 130, .3)], [.3, graos(.52, () => 60, 2200, 6500, .003, c)],
    [.45, corpo(300, 110, .02, .05, PEITO)]], () => [[.5, estalo(900, 7000, .008)]]); }
// Explosão: estouro, grave com harmônicos, fogo rolando e detritos caindo depois
som('boom', 1601, 1.40, .50, .45, 2.6, () => [
  [1.4, corpo(210, 68, .045, .18, PEITO)], [.8, estalo(300, 3000, .03)], [1, materia(140, 1100, .001, .17, .006)],
  [.5, tremor(ar(1.4, t => liga(1100, 220, t / .9), .6, decai(.01, .36)), 28, .3)],
  [.42, graos(1.4, t => t < .09 ? 1 : 110 * Math.exp(-(t - .09) / .45), 350, 3200, .012, t => Math.exp(-t / .26))]],
  () => [[1.2, estalo(700, 6500, .012)]]);
// Aura estourando: onda de pressão que abre na hora e chamas que tremulam até sumir
som('burst', 1701, 1.10, .665, .40, 2.2, () => [
  [1.0, corpo(270, 90, .05, .13, PEITO)], [1.5, tremor(ar(1.1, t => t < .06 ? liga(600, 2200, t / .06) : liga(2200, 320, (t - .06) / .7), .7, decai(.001, .25)), 34, .35)],
  [.55, filtro(onda(1.1, t => liga(210, 90, t / .5), .8, decai(.002, .24)), 'lp', t => liga(1800, 300, t / .7))],
  [.32, tremor(ar(1.1, t => liga(5200, 2400, t / .8), .8, decai(.01, .26)), 45, .1)]],
  () => [[1, estalo(500, 5000, .014)]]);
// Sombra: golpe surdo, ar descendo para dentro do chão e um gole no fim
{ const c = t => Math.min(1, t / .0015) * (t < .2 ? Math.exp(-t / .13) + .05 : (.265 + .75 * lim01((t - .2) / .10) ** 2) * (t > .3 ? Math.exp(-(t - .3) / .018) : 1));
  som('shadow', 1801, .38, .427, .05, 1.9, () => [
    [.85, ar(.38, t => t < .2 ? liga(1050, 240, t / .2) : liga(260, 900, (t - .2) / .1), 1.6, c)],
    [.85, filtro(onda(.38, t => t < .2 ? liga(170, 78, t / .2) : liga(78, 150, (t - .2) / .1), 1.2, c, 'serra', [1, 1.06, 1.41]), 'lp', 900)],
    [.28, tremor(ar(.38, t => liga(2600, 700, t / .3), 1.2, c), 60, .2)], [.8, corpo(170, 80, .03, .04, PUNHO)]],
    () => [[.25, estalo(500, 2500, .006)]]); }
// Choque: descarga grossa na frente, depois estalos fora de compasso sobre um zumbido que falha
{ const c = decai(.0008, .13);
  som('choque', 1901, .45, .60, .10, 3.0, () => [
    [1.1, tremor(filtro(onda(.45, () => 118, 1.6, c, 'serra', [1, 1.49]), 'hp', 160), 85, 0)], [1, tremor(ar(.45, t => liga(2600, 1500, t / .3), .5, decai(.0008, .09)), 190, .05)],
    [1.5, graos(.45, t => 260 * Math.exp(-t / .06) + 38, 1100, 7500, .0035, t => .35 + .65 * Math.exp(-t / .1))],
    [1.5, corpo(260, 95, .015, .045, PEITO)]], () => [[1, estalo(1500, 9000, .006)], [.5, graos(.45, () => 45, 2500, 9000, .0018, t => Math.exp(-t / .25)), .03]]); }

// ---------- Sistema: pulso digital grave, vidro e ar (nada de sino nem bipe)
som('system', 2001, .30, .473, .12, 1.8, () => [
  [1.1, filtro(onda(.3, t => liga(300, 150, t / .035), .5, t => Math.min(1, t / .001) * (Math.exp(-t / .035) + (t > .07 ? .6 * Math.exp(-(t - .07) / .04) : 0)), 'serra', [1, 1.018, 2.51, 4.07]), 'lp', t => liga(3600, 1300, t / .12), .9)],
  [.7, ar(.3, t => liga(1200, 3600, t / .12), .9, t => Math.min(1, t / .03) * Math.exp(-t / .07))],
  [.60, vidro(.3, () => 130, 1700, 4600, .005, decai(.003, .05)), .01]], () => [[.3, estalo(700, 4000, .003)]]);
// Barra cheia: o pulso carrega em degraus rápidos e solta num sopro
som('meter_full', 2101, .48, .473, .20, 1.8, () => [
  [1, filtro(onda(.48, t => liga(130, 280, t / .16), .6, t => Math.min(1, t / .001) * (t < .16 ? .55 + .45 * (t / .16) : Math.exp(-(t - .16) / .06)) * (t < .16 ? .45 + .55 * Math.exp(-(t % .04) / .016) : 1), 'serra', [1, 1.021, 2.03, 3.52]), 'lp', t => liga(1300, 4200, t / .16), .9)],
  [.85, ar(.48, t => t < .16 ? liga(500, 3200, t / .16) : liga(3200, 1100, (t - .16) / .3), 1, t => t < .16 ? .15 + .85 * (t / .16) ** 2 : Math.exp(-(t - .16) / .10))],
  [.45, vidro(.3, () => 110, 1800, 5200, .007, decai(.002, .07)), .16], [.45, corpo(260, 120, .02, .035, PUNHO), .16]], () => [[.25, estalo(600, 3000, .004)]]);
// Defesa perfeita: tranco grave, vidro trincando e o ar que fica suspenso
som('perfect', 2201, 1.30, .437, .60, 1.7, () => {
  const v = vidro(1.3, t => 190 * Math.exp(-t / .07) + 14, 1300, 5600, .010, t => Math.exp(-t / .16)), p = corpo(320, 130, .025, .06, PEITO);
  const eco = buf(1.3); soma(eco, v, .5); soma(eco, p, .4);
  return [[.55, p], [1.3, v, .002], [1.1, estalo(700, 4200, .022)], [.5, sala(eco, .85, .35)],
    [.50, ar(1.3, t => liga(2600, 700, t / .9), .8, t => Math.min(1, t / .05) * Math.exp(-t / .24))]]; },
  () => [[.6, estalo(1800, 7500, .004)]]);

// ---------- cerimônia
// Gongo de luta (jing): baqueta forrada, bronze grave que incha e bate, parciais altos morrendo logo
som('gong', 2301, 1.90, .298, .80, 1.6, () => {
  const b = buf(1.9), M = [[1, 1, .62], [1.006, .7, .7], [1.52, 1, .55], [1.98, 1.1, .48], [2.03, .9, .46], [2.71, 1.6, .38], [3.36, 1.6, .3], [4.18, 1.5, .24], [5.43, 1.2, .16], [6.8, .9, .1]];
  M.forEach(([m, g, k]) => { let p = Math.abs(rnd()); const at = .003 + .02 / m; for (let i = 0; i < b.length; i++) { const t = i / SR; p += 156 * m * (1 + .035 * (1 - Math.exp(-t / .18))) / SR; b[i] += Math.sin(p * PI2) * g * (1 - Math.exp(-t / at)) * Math.exp(-t / k); } });
  const br = norma(b); return [[1, br], [.8, estalo(250, 1800, .016)], [.4, corpo(190, 95, .02, .03, PUNHO)], [.35, tremor(ar(1.9, t => liga(1700, 400, t / .5), .7, decai(.004, .16)), 50, .3)], [.22, sala(br, .8, .25)]]; });
// K.O.: a pancada final, o chão tremendo e o estouro voltando de longe
som('ko', 2401, 2.20, .72, .90, 2.8, () => {
  const p = corpo(240, 70, .05, .20, PEITO), e = estalo(350, 4500, .035), eco = buf(2.2); soma(eco, p, .5); soma(eco, e, .8);
  return [[1.4, p], [1.1, e], [1.3, materia(140, 1200, .001, .17, .007)], [.55, corpo(120, 66, .1, .22, PEITO), .19], [.6, sala(eco, .88, .22)],
    [.7, tremor(ar(2.2, t => liga(1200, 230, t / 1.3), .6, decai(.03, .5)), 22, .3)],
    [.4, graos(2.2, t => t < .15 ? 1 : 45 * Math.exp(-(t - .15) / .5), 400, 2800, .014, t => Math.exp(-t / .42))]]; },
  () => [[1.3, estalo(800, 7000, .014)]]);
