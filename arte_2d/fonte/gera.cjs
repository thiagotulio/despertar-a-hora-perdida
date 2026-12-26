// Gera a letra do jogo (Despertar Lamina): maiusculas de corte diagonal; as minusculas sao versaletes.
// Uso: node gera.cjs <saida.ttf>
const fs = require('fs');
const H = 700, glifos = [];
const mapa = new Map();
const rev = p => p.slice().reverse();
const area = p => p.reduce((a, q, i) => { const n = p[(i + 1) % p.length]; return a + q[0] * n[1] - n[0] * q[1]; }, 0);
const cheio = p => area(p) > 0 ? rev(p) : p;      // horario = preenchido
const furo = p => area(p) > 0 ? p : rev(p);
const mx = (p, w) => p.map(([x, y]) => [w - x, y]);
const giro = (p, w, h) => p.map(([x, y]) => [w - x, h - y]);

// cada letra: f(o) -> [largura, cheios, furos]; o = {h, s haste, t barra, c corte grande, e corte pequeno, k ponta, r escala de largura}
const L = {};
const anel = (o, w) => { const { h, s, t, c, e } = o, ci = c * .5;
  return [[[[c, h], [w - e, h], [w, h - e], [w, c], [w - c, 0], [e, 0], [0, e], [0, h - c]]],
    [[[s + ci, h - t], [w - s, h - t], [w - s, t + ci], [w - s - ci, t], [s, t], [s, h - t - ci]]]]; };
const haste = (o, x, y0 = 0, y1 = o.h) => [[x, y0], [x + o.s, y0], [x + o.s, y1], [x, y1 - o.k * .8]];
L.A = o => { const { h, s, t, r } = o, w = 470 * r, a = w / 2;
  return [w, [[[0, 0], [s * 1.02, 0], [a + s * .42, h], [a - s * .5, h]], [[w - s * 1.02, 0], [w, 0], [a + s * .5, h], [a - s * .42, h]], [[w * .13, h * .15], [w * .87, h * .15], [w * .8, h * .15 + t * .85], [w * .2, h * .15 + t * .85]]], []]; };
L.B = o => { const { h, s, t, c, r } = o, w = 425 * r, m = h * .52, d = w * .05;
  return [w, [[[0, 0], [0, h], [w - d - c * .6, h], [w - d, h - c * .6], [w - d, m + c * .3], [w - d - c * .3, m], [w, m - c * .45], [w, c], [w - c, 0]]],
    [[[s, m + t * .4], [w - d - s, m + t * .4], [w - d - s, h - t], [s, h - t]], [[s, t], [w - s, t], [w - s, m - t * .5], [s, m - t * .5]]]]; };
L.C = o => { const { h, s, t, c, e, k, r } = o, w = 400 * r, ci = c * .5;
  return [w, [[[c, h], [w, h], [w - k * 1.3, h - t], [s + ci, h - t], [s, h - t - ci], [s, t], [w, t], [w - k * 1.3, 0], [e, 0], [0, e], [0, h - c]]], []]; };
L.D = o => { const { h, s, t, c, r } = o, w = 435 * r, ci = c * .5;
  const b = s * .3, q = c * 1.25; return [w, [[[0, 0], [0, t * .8], [b, t * .8], [b, h - t * .8], [0, h - t * .8], [0, h], [w - q, h], [w, h - q], [w, q], [w - q, 0]]], [[[s + b, t], [w - s - ci, t], [w - s, t + ci], [w - s, h - t - ci], [w - s - ci, h - t], [s + b, h - t]]]]; };
L.E = o => { const { h, s, t, k, r } = o, w = 375 * r;
  return [w, [[[0, 0], [w - k * 1.2, 0], [w, t], [s, t], [s, h * .5 - t * .42], [w * .8 - k, h * .5 - t * .42], [w * .9, h * .5 + t * .42], [s, h * .5 + t * .42], [s, h - t], [w - k * 1.2, h - t], [w, h], [0, h]]], []]; };
L.F = o => { const { h, s, t, k, r } = o, w = 365 * r;
  return [w, [[[0, 0], [s, k], [s, h * .48 - t * .42], [w * .8 - k, h * .48 - t * .42], [w * .9, h * .48 + t * .42], [s, h * .48 + t * .42], [s, h - t], [w - k * 1.2, h - t], [w, h], [0, h]]], []]; };
L.G = o => { const { h, s, t, c, e, k, r } = o, w = 430 * r, ci = c * .5;
  return [w, [[[c, h], [w - k * .3, h], [w - k * 1.6, h - t], [s + ci, h - t], [s, h - t - ci], [s, t], [w - s, t], [w - s, h * .54 - t], [w * .5 + k, h * .54 - t], [w * .5, h * .54], [w, h * .54], [w, c * .6], [w - c * .6, 0], [e, 0], [0, e], [0, h - c]]], []]; };
L.H = o => { const { h, s, t, r } = o, w = 445 * r; return [w, [haste(o, 0), haste(o, w - s), [[s * .5, h * .5 - t * .48], [w - s * .5, h * .5 - t * .48], [w - s * .5, h * .5 + t * .48], [s * .5, h * .5 + t * .48]]], []]; };
L.I = o => [o.s, [haste(o, 0)], []];
L.J = o => { const { h, s, t, c, e, r } = o, w = 350 * r; return [w, [[[w - s, h - o.k * .8], [w, h], [w, c], [w - c, 0], [e, 0], [0, e], [0, h * .3], [s * .9, h * .34], [s * .9, t], [w - s, t]]], []]; };
L.K = o => { const { h, s, r } = o, w = 440 * r; return [w, [haste(o, 0), [[s * .6, h * .3], [s * .6, h * .3 + s * 1.05], [w - s * 1.25, h], [w - s * .02, h]], [[w * .33, h * .44], [w * .56, h * .66], [w * 1.02, 0], [w * 1.02 - s * 1.22, 0]]], []]; };
L.L = o => { const { h, s, t, k, r } = o, w = 355 * r; return [w, [[[0, 0], [w - k * 1.2, 0], [w, t], [s, t], [s, h], [0, h - k * .8]]], []]; };
L.M = o => { const { h, s, r } = o, w = 575 * r, a = w / 2; return [w, [[[0, 0], [s, 0], [s, h], [0, h]], [[w - s, 0], [w, 0], [w, h], [w - s, h]], [[0, h], [s * 1.08, h], [a + s * .38, h * .2], [a - s * .38, h * .2]], [[w, h], [w - s * 1.08, h], [a - s * .38, h * .2], [a + s * .38, h * .2]]], []]; };
L.N = o => { const { h, s, r } = o, w = 460 * r; return [w, [[[0, 0], [s, 0], [s, h], [0, h]], [[w - s, 0], [w, 0], [w, h], [w - s, h - o.k * .8]], [[0, h], [s * 1.1, h], [w, 0], [w - s * 1.1, 0]]], []]; };
L.O = o => { const w = 455 * o.r, z = { ...o, c: o.c * 1.5, e: o.c * 1.05 }; return [w, ...anel(z, w)]; };  // quatro cantos cortados: nao confunde com o D
L.P = o => { const { h, s, t, c, k, r } = o, w = 415 * r, m = h * .34; return [w, [[[0, 0], [s, k], [s, m], [w - c * .9, m], [w, m + c * .9], [w, h - c * .5], [w - c * .5, h], [0, h]]], [[[s, m + t * .95], [w - s, m + t * .95], [w - s, h - t], [s, h - t]]]]; };
L.Q = o => { const w = 455 * o.r, a = anel({ ...o, c: o.c * 1.5, e: o.c * 1.05 }, w), h = o.h; return [w, [...a[0], [[w * .5, h * .26], [w * .74, h * .32], [w * 1.08, -h * .1], [w * .8, -h * .07]]], a[1]]; };
L.R = o => { const { h, s, r } = o, p = L.P(o), w = p[0]; return [w * 1.03, [...p[1], [[w * .34, h * .4], [w * .66, h * .4], [w * 1.05, 0], [w * 1.05 - s * 1.18, 0]]], p[2]]; };
const esse = (o, w) => { const { h, s, t, c, e, k } = o, m = h * .5;
  return [[c, h], [w, h], [w - k * 1.3, h - t], [s, h - t], [s, m + t * .5], [w - e, m + t * .5], [w, m + t * .5 - e], [w, c], [w - c, 0], [0, 0], [k * 1.3, t], [w - s, t], [w - s, m - t * .5], [e, m - t * .5], [0, m - t * .5 + e], [0, h - c]]; };
L.S = o => { const w = 400 * o.r; return [w, [esse(o, w)], []]; };
L.T = o => { const { h, s, t, k, r } = o, w = 405 * r, a = w / 2; return [w, [[[0, h - t], [k * 1.2, h], [w, h], [w - k * 1.2, h - t], [a + s / 2, h - t], [a + s / 2, k], [a - s / 2, 0], [a - s / 2, h - t]]], []]; };
L.U = o => { const { h, s, t, c, e, k, r } = o, w = 440 * r; return [w, [[[0, h - k * .8], [s, h], [s, t], [w - s, t], [w - s, h - k * .8], [w, h], [w, c], [w - c, 0], [e, 0], [0, e]]], []]; };
L.V = o => { const { h, s, r } = o, w = 455 * r, a = w / 2; return [w, [[[0, h], [s * 1.06, h], [a + s * .46, 0], [a - s * .4, 0]], [[w, h], [w - s * 1.06, h], [a - s * .46, 0], [a + s * .4, 0]]], []]; };
L.W = o => { const { h, s, r } = o, w = 650 * r, a = w * .29, b = w * .71, q = w / 2; return [w, [[[0, h], [s * 1.02, h], [a + s * .4, 0], [a - s * .45, 0]], [[a - s * .45, 0], [a + s * .4, 0], [q + s * .42, h * .86], [q - s * .42, h * .86]], [[b + s * .45, 0], [b - s * .4, 0], [q - s * .42, h * .86], [q + s * .42, h * .86]], [[w, h], [w - s * 1.02, h], [b - s * .4, 0], [b + s * .45, 0]]], []]; };
L.X = o => { const { h, s, r } = o, w = 450 * r; return [w, [[[0, h], [s * 1.18, h], [w, 0], [w - s * 1.18, 0]], [[w, h], [w - s * 1.18, h], [0, 0], [s * 1.18, 0]]], []]; };
L.Y = o => { const { h, s, k, r } = o, w = 440 * r, a = w / 2; return [w, [[[0, h], [s * 1.12, h], [a + s * .5, h * .4], [a - s * .5, h * .3]], [[w, h], [w - s * 1.12, h], [a - s * .5, h * .4], [a + s * .5, h * .3]], [[a - s / 2, 0], [a + s / 2, k], [a + s / 2, h * .46], [a - s / 2, h * .46]]], []]; };
L.Z = o => { const { h, s, t, k, r } = o, w = 405 * r; return [w, [[[0, 0], [w - k * 1.2, 0], [w, t], [s * 1.35, t], [w, h - t * .8], [w, h], [k * 1.2, h], [0, h - t], [w - s * 1.35, h - t], [0, t * .8]]], []]; };
// algarismos: todos com a mesma largura, para o relogio e o dano nao tremerem
const N = 415;
const seis = (o, w) => { const { h, s, t, c, e, k } = o, ci = c * .5, m = h * .6;
  return [[[c, h], [w - k * .4, h], [w - k * 1.7, h - t], [s + ci, h - t], [s, h - t - ci], [s, m], [w - c * .6, m], [w, m - c * .6], [w, c], [w - c, 0], [e, 0], [0, e], [0, h - c]], [[s, t], [w - s, t], [w - s, m - t * .92], [s, m - t * .92]]]; };
const D = {
  0: o => [N, ...anel(o, N)],
  1: o => { const { h, s, t } = o, x = 55, w = 330; return [N, [[[x, h * .68], [w - s, h], [w, h], [w, t * .9], [w + 45, t * .9], [w + 20, 0], [x + 25, 0], [x + 45, t * .9], [w - s, t * .9], [w - s, h * .76], [x, h * .68 - t * .55]]], []]; },
  2: o => [N, [mx(esse(o, N), N)], []],
  3: o => { const { h, s, t, c, k } = o, w = N, m = h * .5; return [N, [[[0, h], [w - c * .6, h], [w, h - c * .6], [w, m + c * .3], [w - c * .32, m], [w, m - c * .3], [w, c], [w - c, 0], [0, 0], [k * 1.3, t], [w - s, t], [w - s, m - t * .46], [w * .3, m - t * .46], [w * .24, m + t * .46], [w - s, m + t * .46], [w - s, h - t], [k * 1.3, h - t]]], []]; },
  4: o => { const { h, s, t, k } = o, w = N, m = h * .2; return [N, [[[w * .3, h], [w * .3 + s * 1.1, h], [s * 1.02, m + t], [w - s - 38, m + t], [w - s - 38, h * .56], [w - 38, h * .64], [w - 38, m + t], [w + 12, m + t], [w - k * .6, m], [w - 38, m], [w - 38, 0], [w - s - 38, 0], [w - s - 38, m], [0, m], [0, m + t]]], []]; },
  5: o => { const { h, s, t, c, k } = o, w = N, m = h * .5; return [N, [[[0, h], [w, h], [w - k * 1.3, h - t], [s, h - t], [s, m + t * .55], [w - c * .6, m + t * .55], [w, m + t * .55 - c * .6], [w, c], [w - c, 0], [0, 0], [k * 1.3, t], [w - s, t], [w - s, m - t * .4], [0, m - t * .4]]], []]; },
  6: o => { const a = seis(o, N); return [N, [a[0]], [a[1]]]; },
  7: o => { const { h, s, t, k } = o, w = N; return [N, [[[0, h], [w, h], [w, h - t * 1.1], [w * .42 + s * .45, 0], [w * .42 - s * .75, 0], [w - s * 1.25, h - t], [k * 1.3, h - t]]], []]; },
  8: o => { const { h, s, t, c, e } = o, w = N, m = h * .52, d = 16; return [N, [[[c * .8, h], [w - d - e, h], [w - d, h - e], [w - d, m + c * .35], [w - d - c * .28, m], [w, m - c * .4], [w, c], [w - c, 0], [e, 0], [0, e], [0, m - c * .4], [d + c * .28, m], [d, m + c * .35], [d, h - c * .8]]],
    [[[s + d, m + t * .4], [w - d - s, m + t * .4], [w - d - s, h - t], [s + d, h - t]], [[s, t], [w - s, t], [w - s, m - t * .48], [s, m - t * .48]]]]; },
  9: o => { const a = seis(o, N); return [N, [giro(a[0], N, o.h)], [giro(a[1], N, o.h)]]; },
};
// sinais
const q = (x, y, w, h, k = 0) => [[x, y], [x + w, y + k], [x + w, y + h], [x, y + h - k]];
const G = o => { const { s, t, k } = o; return {
  '.': [s, [q(0, 0, s, s, 18)], []], ',': [s, [[[0, s], [s, s], [s, 20], [s * .25, -s * .75], [s * .1, 0], [0, 0]]], []],
  ':': [s, [q(0, 0, s, s, 18), q(0, 330, s, s, 18)], []], ';': [s, [[[0, s], [s, s], [s, 20], [s * .25, -s * .75], [s * .1, 0], [0, 0]], q(0, 330, s, s, 18)], []],
  '!': [s * 1.2, [q(s * .1, 0, s, s, 18), [[0, H], [s * 1.2, H], [s * .85, 210], [s * .3, 180]]], []],
  '?': [380, [q(120, 0, s, s, 18), [[0, H], [320, H], [380, H - 60], [380, 420], [120 + s, 290], [120 + s, 190], [120, 175], [120, 350], [380 - s, 470], [380 - s, H - t], [45, H - t]]], []],
  "'": [s * .8, [[[0, H], [s * .8, H], [s * .55, 440], [s * .2, 440]]], []], '"': [s * 1.9, [[[0, H], [s * .75, H], [s * .55, 440], [s * .2, 440]], [[s * 1.1, H], [s * 1.85, H], [s * 1.65, 440], [s * 1.3, 440]]], []],
  '“': [s * 2, [0, 1].map(i => [[i * s * 1.1, 430], [i * s * 1.1 + s * .85, 430], [i * s * 1.1 + s * .85, 520], [i * s * 1.1 + s * .7, H], [i * s * 1.1, 580]]), []],
  '”': [s * 2, [0, 1].map(i => [[i * s * 1.1, H], [i * s * 1.1 + s * .85, H], [i * s * 1.1 + s * .85, 560], [i * s * 1.1 + s * .15, 430], [i * s * 1.1, 610]]), []],
  '-': [250, [q(0, 285, 250, t, 0).map(([x, y], i) => [x + (i > 1 ? 14 : 0), y])], []], '–': [360, [q(0, 285, 360, t)], []], '—': [560, [q(0, 285, 560, t)], []], '_': [420, [q(0, -120, 420, 80)], []],
  '+': [380, [q(0, 300, 380, t), q(190 - t / 2, 300 + t / 2 - 190, t, 380)], []], '=': [380, [q(0, 205, 380, t * .85), q(0, 395, 380, t * .85)], []],
  '×': [360, [[[0, 480], [85, 550], [360, 220], [275, 150]], [[360, 480], [275, 550], [0, 220], [85, 150]]], []], '*': [300, [q(100, 380, 100, 320), [[0, 600], [40, 680], [300, 480], [260, 400]], [[300, 600], [260, 680], [0, 480], [40, 400]]], []],
  '/': [360, [[[0, -60], [s, -60], [360, H + 40], [360 - s, H + 40]]], []], '\\': [360, [[[360, -60], [360 - s, -60], [0, H + 40], [s, H + 40]]], []], '|': [90, [q(0, -80, 90, 860)], []],
  '(': [230, [[[230, H + 50], [130, H + 50], [0, H - 90], [0, 90], [130, -50], [230, -50], [s, 120], [s, H - 120]]], []], ')': [230, [[[0, H + 50], [100, H + 50], [230, H - 90], [230, 90], [100, -50], [0, -50], [230 - s, 120], [230 - s, H - 120]]], []],
  '[': [230, [[[0, -50], [230, -50], [200, 50], [s, 50], [s, H - 50], [200, H - 50], [230, H + 50], [0, H + 50]]], []], ']': [230, [[[230, -50], [0, -50], [30, 50], [230 - s, 50], [230 - s, H - 50], [30, H - 50], [0, H + 50], [230, H + 50]]], []],
  '%': [620, [[[40, H], [230, H], [270, H - 40], [270, 420], [230, 380], [40, 380], [0, 420], [0, H - 40]], [[390, 320], [580, 320], [620, 280], [620, 40], [580, 0], [390, 0], [350, 40], [350, 280]], [[90, 0], [200, 0], [530, H], [420, H]]], [[[92, 470], [178, 470], [178, H - 90], [92, H - 90]], [[442, 90], [528, 90], [528, 230], [442, 230]]]],
  '•': [200, [[[100, 460], [200, 360], [100, 260], [0, 360]]], []], '·': [200, [[[100, 460], [200, 360], [100, 260], [0, 360]]], []],
  '…': [s * 3 + 120, [0, 1, 2].map(i => q(i * (s + 60), 0, s, s, 18)), []],
  '<': [360, [[[0, 350], [360, 610], [360, 460], [170, 350], [360, 240], [360, 90]]], []], '>': [360, [[[360, 350], [0, 610], [0, 460], [190, 350], [0, 240], [0, 90]]], []],
  '&': [500, [[[90, H], [310, H], [370, H - 60], [370, 480], [250, 390], [380, 200], [420, 330], [500, 330], [450, 120], [500, 0], [355, 0], [330, 50], [280, 0], [60, 0], [0, 60], [0, 260], [100, 370], [40, 470], [40, H - 50]]], [[[155, 490], [185, 450], [255, 510], [255, H - 100], [155, H - 100]], [[125, 110], [235, 110], [265, 135], [165, 290], [125, 250]]]],
  '#': [480, [q(0, 190, 460, 95), q(20, 420, 460, 95), [[80, 0], [180, 0], [230, H], [130, H]], [[270, 0], [370, 0], [420, H], [320, H]]], []],
  '★': [640, [Array.from({ length: 10 }, (_, i) => { const a = Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? 140 : 340; return [320 + Math.cos(a) * r, 330 + Math.sin(a) * r]; })], []],
  'ª': [280, [], []], 'º': [250, [[[60, H], [250, H], [250, 440], [190, 380], [0, 380], [0, 640]]], [[[85, 465], [165, 465], [165, H - 85], [85, H - 85]]]],
}; };
const ac = (nome, cx, y, s) => ({
  agudo: [[[cx - 70, y], [cx + 20, y], [cx + 130, y + 165], [cx - 10, y + 165]]],
  grave: [[[cx + 70, y], [cx - 20, y], [cx - 130, y + 165], [cx + 10, y + 165]]],
  circ: [[[cx - 165, y], [cx - 55, y], [cx, y + 70], [cx + 55, y], [cx + 165, y], [cx + 60, y + 165], [cx - 60, y + 165]]],
  til: [[[cx - 170, y + 20], [cx - 95, y + 150], [cx - 20, y + 150], [cx + 50, y + 95], [cx + 95, y + 150], [cx + 180, y + 150], [cx + 95, y + 10], [cx + 20, y + 10], [cx - 50, y + 65], [cx - 90, y + 20]]],
  trema: [q(cx - 140, y, 105, 115, 12), q(cx + 35, y, 105, 115, 12)],
}[nome]);

let kp = [];
function poe(ch, w, cheios, furos, lsb = 26) {
  mapa.set(ch.codePointAt(0), glifos.length);
  glifos.push({ ch, adv: Math.round(w + lsb * 2), cont: [...cheios.map(cheio), ...furos.map(furo)].map(p => p.map(([x, y]) => [Math.round(x + lsb), Math.round(y)])) });
}
glifos.push({ ch: '', adv: 400, cont: [cheio(q(40, 0, 320, 700)), furo(q(100, 60, 200, 580))] });
const MAI = { h: H, s: 134, t: 118, c: 96, e: 26, k: 42, r: 1 };
const MIN = { h: 560, s: 122, t: 104, c: 78, e: 22, k: 36, r: .86 };
for (const [o, min] of [[MAI, false], [MIN, true]]) {
  const nome = c => min ? c.toLowerCase() : c;
  for (const c in L) { const [w, a, b] = L[c](o); poe(nome(c), w, a, b); }
  const comp = { 'Á': ['A', 'agudo'], 'À': ['A', 'grave'], 'Â': ['A', 'circ'], 'Ã': ['A', 'til'], 'Ä': ['A', 'trema'], 'É': ['E', 'agudo'], 'È': ['E', 'grave'], 'Ê': ['E', 'circ'], 'Í': ['I', 'agudo'], 'Ó': ['O', 'agudo'], 'Ô': ['O', 'circ'], 'Õ': ['O', 'til'], 'Ö': ['O', 'trema'], 'Ú': ['U', 'agudo'], 'Ü': ['U', 'trema'], 'Ñ': ['N', 'til'] };
  for (const c in comp) { const [w, a, b] = L[comp[c][0]](o); poe(nome(c), w, [...a, ...ac(comp[c][1], w / 2, o.h + 34, o.s)], b); }
  const [w, a, b] = L.C(o); poe(nome('Ç'), w, [...a, [[w * .42, 12], [w * .72, 12], [w * .66, -60], [w * .3, -190], [w * .4, -70]]], b);
}
for (const d in D) poe(d, ...D[d](MAI));
const g = G(MAI);
g['ª'] = (() => { const a = L.A({ ...MAI, h: 330, s: 80, t: 62, r: .58 }); return [a[0], a[1].map(p => p.map(([x, y]) => [x, y + 370])), []]; })();
g['‘'] = [g["'"][0], g["'"][1], []]; g['’'] = g['‘'];
for (const c in g) poe(c, ...g[c]);
poe(' ', 170, [], []); poe('\u00a0', 170, [], []);

// pares que ficariam com buraco
const val = { AV: -70, VA: -70, AT: -60, TA: -60, AY: -75, YA: -75, AW: -45, WA: -45, LT: -65, LV: -70, LY: -75, PA: -55, FA: -55, TO: -18, OT: -12, 'VO': -15, 'KO': -18, RT: -15, 'RV': -20, 'RY': -20, 'T.': -70, 'V.': -70, 'P.': -70, 'F.': -60, 'Y.': -70, 'T,': -70, 'V,': -70, LA: 0 };
const base = c => c.normalize('NFD')[0];
for (const a of glifos) for (const b of glifos) if (a.ch && b.ch) {
  const v = val[(base(a.ch) + base(b.ch)).toUpperCase()];
  if (v) kp.push([glifos.indexOf(a), glifos.indexOf(b), Math.round(v * (a.ch !== a.ch.toUpperCase() ? .8 : 1))]);
}
kp.sort((x, y) => x[0] - y[0] || x[1] - y[1]);

// ---------------------------------------------------------------- arquivo TTF
const B = () => { const a = []; const o = { a, u8: v => (a.push(v & 255), o), u16: v => (a.push(v >> 8 & 255, v & 255), o), u32: v => (a.push(v >>> 24, v >> 16 & 255, v >> 8 & 255, v & 255), o), raw: x => { for (const y of x) a.push(y); return o; } }; return o; };
let glyf = [], loca = [0], maxP = 0, maxC = 0, bb = [1e4, 1e4, -1e4, -1e4];
const lim = [];
for (const G of glifos) {
  const pts = G.cont.flat();
  if (!pts.length) { loca.push(glyf.length); lim.push([0, 0]); continue; }
  const xs = pts.map(p => p[0]), ys = pts.map(p => p[1]), b = [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)];
  lim.push([b[0], b[2]]);
  bb = [Math.min(bb[0], b[0]), Math.min(bb[1], b[1]), Math.max(bb[2], b[2]), Math.max(bb[3], b[3])];
  maxP = Math.max(maxP, pts.length); maxC = Math.max(maxC, G.cont.length);
  const w = B().u16(G.cont.length); b.forEach(v => w.u16(v));
  let n = -1; for (const c of G.cont) { n += c.length; w.u16(n); }
  w.u16(0); pts.forEach((_, i) => w.u8(i === 0 ? 0x41 : 1));  // 0x40: contornos se cruzam
  let p = 0; for (const x of xs) { w.u16(x - p); p = x; } p = 0; for (const y of ys) { w.u16(y - p); p = y; }
  while (w.a.length % 4) w.u8(0);
  glyf = glyf.concat(w.a); loca.push(glyf.length);
}
const n = glifos.length, ASC = 1079, DES = 251;
const cps = [...mapa.keys()].sort((a, b) => a - b), seg = cps.map(c => [c, mapa.get(c)]);
const sc = seg.length + 1, cm = B().u16(0).u16(1).u16(3).u16(1).u32(12), l2 = Math.floor(Math.log2(sc));
cm.u16(4).u16(16 + sc * 8).u16(0).u16(sc * 2).u16(2 ** (l2 + 1)).u16(l2).u16(sc * 2 - 2 ** (l2 + 1));
seg.forEach(s => cm.u16(s[0])); cm.u16(0xffff).u16(0); seg.forEach(s => cm.u16(s[0])); cm.u16(0xffff); seg.forEach(s => cm.u16(s[1] - s[0])); cm.u16(1); for (let i = 0; i < sc; i++) cm.u16(0);
const nomes = [[1, 'Despertar Lamina'], [2, 'Regular'], [3, 'DespertarLamina1'], [4, 'Despertar Lamina'], [5, 'Version 1.0'], [6, 'DespertarLamina-Regular']];
const nm = B().u16(0).u16(nomes.length).u16(6 + nomes.length * 12); let st = [];
for (const [id, t] of nomes) { const b = [...t].flatMap(c => [0, c.charCodeAt(0)]); nm.u16(3).u16(1).u16(0x409).u16(id).u16(b.length).u16(st.length); st = st.concat(b); } nm.raw(st);
const hm = B(); glifos.forEach((G, i) => hm.u16(G.adv).u16(lim[i][0]));
const kl = Math.floor(Math.log2(kp.length)), kn = B().u16(0).u16(1).u16(0).u16(14 + kp.length * 6).u16(1).u16(kp.length).u16(6 * 2 ** kl).u16(kl).u16(kp.length * 6 - 6 * 2 ** kl); kp.forEach(k => kn.u16(k[0]).u16(k[1]).u16(k[2]));
const os = B().u16(4).u16(420).u16(900).u16(5).u16(0); [650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0].forEach(v => os.u16(v)); os.raw(Array(10).fill(0)); os.u32(3).u32(0).u32(0).u32(0).raw([68, 83, 80, 84]).u16(0x20).u16(cps[0]).u16(cps[cps.length - 1]).u16(ASC).u16(-DES).u16(0).u16(ASC).u16(DES).u32(1).u32(0).u16(500).u16(700).u16(0).u16(32).u16(2);
const T = {
  'OS/2': os.a, cmap: cm.a, glyf, head: B().u32(0x10000).u32(0x10000).u32(0).u32(0x5F0F3CF5).u16(3).u16(1000).u32(0).u32(3e9).u32(0).u32(3e9).u16(bb[0]).u16(bb[1]).u16(bb[2]).u16(bb[3]).u16(0).u16(8).u16(2).u16(1).u16(0).a,
  hhea: B().u32(0x10000).u16(ASC).u16(-DES).u16(0).u16(Math.max(...glifos.map(G => G.adv))).u16(bb[0]).u16(0).u16(bb[2]).u16(1).u16(0).u16(0).u16(0).u16(0).u16(0).u16(0).u16(0).u16(n).a,
  hmtx: hm.a, kern: kn.a, loca: loca.reduce((b, v) => b.u32(v), B()).a, maxp: B().u32(0x10000).u16(n).u16(maxP).u16(maxC).u16(0).u16(0).u16(2).u16(0).u16(0).u16(0).u16(0).u16(0).u16(0).u16(0).u16(0).a, name: nm.a, post: B().u32(0x30000).u32(0).u16(-75).u16(50).u32(0).u32(0).u32(0).u32(0).u32(0).a };
const tags = Object.keys(T).sort(), soma = a => { let s = 0; for (let i = 0; i < a.length; i += 4) s = (s + ((a[i] << 24 | (a[i + 1] || 0) << 16 | (a[i + 2] || 0) << 8 | (a[i + 3] || 0)) >>> 0)) >>> 0; return s; };
const e2 = Math.floor(Math.log2(tags.length)), hd = B().u32(0x10000).u16(tags.length).u16(16 * 2 ** e2).u16(e2).u16(tags.length * 16 - 16 * 2 ** e2);
let off = 12 + tags.length * 16, corpo = [], ondeHead = 0;
for (const t of tags) { const a = T[t], len = a.length; hd.raw([...t].map(c => c.charCodeAt(0))).u32(soma(a)).u32(off).u32(len); if (t === 'head') ondeHead = off; const p = a.concat(Array((4 - len % 4) % 4).fill(0)); corpo = corpo.concat(p); off += p.length; }
const tudo = Buffer.from(hd.a.concat(corpo)); tudo.writeUInt32BE((0xB1B0AFBA - soma([...tudo])) >>> 0, ondeHead + 8);
fs.writeFileSync(process.argv[2], tudo); console.log(n, 'glifos', kp.length, 'pares', tudo.length, 'bytes');
