// Compõe e grava as músicas das arenas: node ferramentas/gera_musicas.cjs [nomes...] [--saida assets/audio] [--so-confere]
// As partituras ficam em partituras.cjs. Cada instrumento vira uma pista própria: os acústicos tocam pelo FluidSynth com a GeneralUser GS
// (kit local do usuário em ferramentas-som, licença livre inclusive comercial) e os eletrônicos, a bigorna e os ruídos são sintetizados aqui.
// Mixagem toda aqui: nível por volume percebido, filtro, saturação, estéreo, eco, reverb, compressor e limitador. A cauda do fim é somada
// ao começo e a master roda em círculo, então o laço não tem emenda.
const fs = require('fs'), path = require('path'), os = require('os'), { execFile } = require('child_process');
const { le, mede, linha, lufs } = require('./mede_musicas.cjs');
const KIT = process.env.FERRAMENTAS_SOM || path.join(os.homedir(), 'ferramentas-som');
const FLUID = path.join(KIT, 'bin/fluidsynth/fluidsynth-v2.6.3-win10-x64-cpp11/bin/fluidsynth.exe'), SF2 = path.join(KIT, 'soundfonts/GeneralUser-GS.sf2');
const SR = 44100, PI2 = Math.PI * 2, PRE = .3, CAUDA = 6, ALVO = -15.1, PICO = .8;
const lin = db => Math.pow(10, db / 20);
function sorte(seed) { let s = seed >>> 0; const r = () => { s = (s + 0x6D2B79F5) >>> 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296 }; r.g = () => (r() + r() + r() + r() - 2) * .87; return r }
const semente = s => [...s].reduce((a, c) => Math.imul(a ^ c.charCodeAt(0), 16777619) >>> 0, 2166136261);

// ---------------------------------------------------------------- teoria
const NOME = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 }, ACID = { '#': 1, b: -1, '': 0 };
const pc = s => (NOME[s[0]] + ACID[s[1] || ''] + 12) % 12;
const midi = s => { const m = s.match(/^([A-G])([#b]?)(-?\d)$/); if (!m) throw Error('nota ' + s); return 12 * (+m[3] + 1) + NOME[m[1]] + ACID[m[2]] };
const QUAL = { '': [0, 4, 7], m: [0, 3, 7], 7: [0, 4, 7, 10], maj7: [0, 4, 7, 11], m7: [0, 3, 7, 10], 6: [0, 4, 7, 9], m6: [0, 3, 7, 9], sus4: [0, 5, 7], sus2: [0, 2, 7], dim: [0, 3, 6], dim7: [0, 3, 6, 9], m7b5: [0, 3, 6, 10], 9: [0, 4, 10, 14], add9: [0, 4, 7, 14], 5: [0, 7] };
const dur = s => { const m = s.match(/^(\d+)(\.?)(t?)$/); if (!m) throw Error('duração ' + s); return 4 / m[1] * (m[2] ? 1.5 : 1) * (m[3] ? 2 / 3 : 1) };
// melodia: "D5:4. E5:8' | F5:2!"  marcas depois da duração: ' curta  ! forte  _ ligada  ~ escorrega para a nota  ^ apojatura
function mel(txt, compasso = 0) {
	const r = []; let t = 0, b = 0;
	for (const c of txt.split('|')) {
		const t0 = t;
		for (const k of c.trim().split(/\s+/)) { if (!k) continue; const m = k.match(/^([^:]+):([\d.t]+)([!'_~^]*)$/); if (!m) throw Error('melodia "' + k + '"'); const d = dur(m[2]); if (m[1] !== '-') for (const n of m[1].split('+')) r.push({ t, d, n: midi(n), v: m[3].includes('!') ? 108 : 92, m: m[3] }); t += d }
		b++; if (compasso && Math.abs(t - t0 - compasso) > 1e-6) throw Error(`compasso ${b} soma ${t - t0}: ${c}`)
	}
	r.fim = t; return r;
}
// acordes: "Dm:1 | Bb:2 C/E:2"; sem duração vale o compasso inteiro
function ac(txt, compasso) {
	const r = []; let t = 0;
	for (const k of txt.replace(/\|/g, ' ').trim().split(/\s+/)) { const [c, q] = k.split(':'), m = c.match(/^([A-G][#b]?)([^/]*)(?:\/([A-G][#b]?))?$/), d = q ? dur(q) : compasso; if (!m || !QUAL[m[2]]) throw Error('acorde ' + c); const raiz = pc(m[1]); r.push({ t, d, raiz, baixo: m[3] ? pc(m[3]) : raiz, q: QUAL[m[2]], pcs: QUAL[m[2]].map(i => (raiz + i) % 12), nome: c }); t += d }
	r.fim = t; return r;
}
const em = (cs, t) => cs.find(c => t >= c.t - 1e-6 && t < c.t + c.d - 1e-6) || cs[cs.length - 1];
const tr = (ns, s, v = 1) => Object.assign(ns.map(x => ({ ...x, n: x.n + s, v: x.v * v })), { fim: ns.fim });
const junta = (...ls) => { const r = []; let t = 0; for (const l of ls) { for (const x of l) r.push({ ...x, t: x.t + t }); t += l.fim } r.fim = t; return r };
const corta = (ns, a, b) => Object.assign(ns.filter(x => x.t >= a - 1e-6 && x.t < b - 1e-6).map(x => ({ ...x, t: x.t - a, d: Math.min(x.d, b - x.t) })), { fim: b - a });
// segunda voz: nota do acorde entre uma terça e uma sexta abaixo (ou acima)
const segunda = (ns, cs, lado = -1, v = .8) => Object.assign(ns.map(x => { const p = em(cs, x.t).pcs; for (const i of [3, 4, 5, 6, 7, 8, 9]) if (p.includes(((x.n + lado * i) % 12 + 12) % 12)) return { ...x, n: x.n + lado * i, v: x.v * v }; return { ...x, n: x.n + lado * 12, v: x.v * v } }), { fim: ns.fim });
// condução de vozes: cada acorde na posição que menos anda
function voz(cs, lo, hi, nv = 3) {
	let ant = null; return cs.map(c => {
		const pcs = c.pcs.length > nv ? c.pcs.filter((_, i) => i !== 2 || c.q[2] !== 7).slice(0, nv) : c.pcs, op = [];
		const busca = (i, l) => { if (i === nv) { if (new Set(l.map(x => x % 12)).size >= Math.min(nv, pcs.length)) op.push(l); return } for (let n = i ? l[i - 1] + 1 : lo; n <= hi && (!i || n - l[i - 1] <= 10); n++) if (pcs.includes(n % 12)) busca(i + 1, [...l, n]) };
		busca(0, []); const mei = (lo + hi) / 2; const custo = l => (ant ? l.reduce((a, n, i) => a + Math.abs(n - ant[i]), 0) : 0) + Math.abs(l.reduce((a, n) => a + n, 0) / nv - mei) * .7 + l.reduce((a, n, i) => a + (i && n - l[i - 1] < 2 ? 6 : 0), 0);
		if (!op.length) throw Error('sem posição para ' + c.nome); ant = op.reduce((a, b) => custo(b) < custo(a) ? b : a); return ant
	});
}
const pad = (cs, lo, hi, nv = 3, v = 78) => Object.assign(voz(cs, lo, hi, nv).flatMap((l, i) => l.map(n => ({ t: cs[i].t, d: cs[i].d, n, v, m: '' }))), { fim: cs.fim });
const passos = (pat, i) => { const c = pat[i % pat.length]; return { x: 88, X: 112, o: 66, '-': 42 }[c] || 0 };
// acordes ritmados: um caractere por passo (x X o -), o padrão ocupa "comp" tempos
function comp(cs, pat, tempos, lo, hi, nv = 3, gate = .8) {
	pat = pat.replace(/ /g, ''); const p = tempos / pat.length, vs = voz(cs, lo, hi, nv), r = [];
	for (let i = 0; i * p < cs.fim - 1e-6; i++) { const v = passos(pat, i); if (!v) continue; let k = 1; while (k < pat.length && !passos(pat, i + k)) k++; const t = i * p, c = em(cs, t), l = vs[cs.indexOf(c)]; for (const n of l) r.push({ t, d: Math.min(k * p, c.t + c.d - t) * gate, n, v, m: '' }) }
	r.fim = cs.fim; return r;
}
// arpejo: índices na escada de notas do acorde a partir de "lo"; "." é pausa
function arp(cs, idx, passo, lo, gate = 1, v = 80) {
	idx = idx.trim().split(/\s+/); const r = [];
	for (let i = 0; i * passo < cs.fim - 1e-6; i++) { const k = idx[i % idx.length]; if (k === '.') continue; const t = i * passo, c = em(cs, t), esc = []; for (let n = lo; esc.length < 14; n++) if (c.pcs.includes(n % 12)) esc.push(n); r.push({ t, d: passo * gate, n: esc[+k], v: v * (i % 4 === 0 ? 1.12 : i % 2 ? .88 : 1), m: '' }) }
	r.fim = cs.fim; return r;
}
// baixo por graus: "1:8 1:8 5:4 8:8 a:8" (a = aproximação cromática do próximo acorde, b = baixo do acorde, 5- = quinta abaixo)
function grav(cs, pat, lo) {
	const l = pat.replace(/\|/g, ' ').trim().split(/\s+/).map(k => { const m = k.match(/^([^:]+):([\d.t]+)([!'_~]*)$/); return [m[1], dur(m[2]), m[3]] }), r = []; let t = 0, i = 0;
	const perto = p => { let n = lo; while (n % 12 !== p) n++; return n };
	while (t < cs.fim - 1e-6) {
		const [g, d, m] = l[i++ % l.length], c = em(cs, t), b = perto(c.baixo), rz = perto(c.raiz), px = em(cs, (t + d) % cs.fim), prox = perto(px.baixo);
		let n = null; if (g === '1') n = b; else if (g === '8') n = b + 12; else if (g === '5') n = rz + c.q[c.q[2] ? 2 : 1]; else if (g === '5-') n = rz + c.q[2] - 12 >= 28 ? rz + c.q[2] - 12 : rz + c.q[2]; else if (g === '3') n = rz + c.q[1]; else if (g === '7') n = rz + (c.q[3] || 10); else if (g === 'a') n = prox + (prox <= b ? 1 : -1); else if (g === '6') n = rz + 9;
		if (n !== null) r.push({ t, d: Math.min(d, cs.fim - t), n, v: m.includes('!') ? 108 : 92, m, passa: g === 'a' || g === '7' || g === '6' }); t += d
	}
	r.fim = cs.fim; return r;
}
const BAT = { bumbo: 36, bumbo2: 35, caixa: 38, aro: 37, palma: 39, caixa2: 40, surdo: 41, tomg: 43, tomm: 45, tom: 47, toma: 50, chi: 42, pedal: 44, aberto: 46, ataque: 49, ataque2: 57, china: 52, splash: 55, conducao: 51, sino: 53, pandeiro: 54, cowbell: 56, bongoa: 60, bongog: 61, congam: 62, congaa: 63, congag: 64, timbalea: 65, timbaleg: 66, agogo: 67, cabasa: 69, maracas: 70, guiro: 73, guirol: 74, clave: 75, bloco: 76, blocog: 77, cuica: 79, triangulo: 81, trianguloc: 80, shaker: 82, guizo: 83, castanhola: 85 };
// bateria: {bumbo:"X...x..."} cada texto é um compasso (ou vários, separados por |)
function bat(pecas, comps, tempos) {
	const r = [];
	for (const [p, txt] of Object.entries(pecas)) { const cs = txt.split('|').map(s => s.replace(/ /g, '')); for (let b = 0; b < comps; b++) { const s = cs[b % cs.length]; for (let i = 0; i < s.length; i++) { const v = passos(s, i); if (v) r.push({ t: b * tempos + i * tempos / s.length, d: .2, n: BAT[p] || +p, v, m: '' }) } } }
	r.fim = comps * tempos; return r;
}

// ---------------------------------------------------------------- sons
function filtro(b, tipo, fc, q = .707) {
	const w = PI2 * Math.min(SR * .45, fc) / SR, al = Math.sin(w) / (2 * q), co = Math.cos(w), a0 = 1 + al, n = tipo === 'lp' ? [(1 - co) / 2, 1 - co, (1 - co) / 2] : tipo === 'hp' ? [(1 + co) / 2, -1 - co, (1 + co) / 2] : [al, 0, -al];
	const [c0, c1, c2] = n.map(v => v / a0), c3 = -2 * co / a0, c4 = (1 - al) / a0; let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	for (let i = 0; i < b.length; i++) { const x = b[i], y = c0 * x + c1 * x1 + c2 * x2 - c3 * y1 - c4 * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; b[i] = y } return b;
}
function sino(b, fc, q, ganho) { // realce em sino (peaking)
	const A = Math.pow(10, ganho / 40), w = PI2 * fc / SR, al = Math.sin(w) / (2 * q), co = Math.cos(w), a0 = 1 + al / A, c0 = (1 + al * A) / a0, c1 = -2 * co / a0, c2 = (1 - al * A) / a0, c4 = (1 - al / A) / a0; let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	for (let i = 0; i < b.length; i++) { const x = b[i], y = c0 * x + c1 * x1 + c2 * x2 - c1 * y1 - c4 * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; b[i] = y } return b;
}
const blep = (p, dt) => p < dt ? (p /= dt, p + p - p * p - 1) : p > 1 - dt ? (p = (p - 1) / dt, p * p + p + p + 1) : 0;
const hz = n => 440 * Math.pow(2, (n - 69) / 12);
// sintetizador subtrativo estéreo: ondas sem serrilhado, vozes desafinadas, filtro ressonante com envelope, vibrato e deslize
function sint(o) {
	return (notas, N, rnd) => {
		const L = new Float32Array(N), R = new Float32Array(N), { onda = 'saw', vozes = 1, det = .1, larg = .7, corte = 1200, abre = 2500, cai = .25, res = 1.1, A = .005, D = .3, S = .6, Rl = .15, vib = 0, desliza = 0, sub = 0, segue = .4 } = o; let antes = null;
		for (const x of notas) {
			const n0 = Math.round(x.s * SR), len = Math.round((x.dur + Rl * 4) * SR), f = hz(x.n), gv = Math.pow(x.v / 100, 1.4) / Math.sqrt(vozes), f0 = desliza && antes ? hz(antes) : f; antes = x.n;
			const fase = Array.from({ length: vozes }, () => rnd()), pan = fase.map((_, i) => vozes > 1 ? (i / (vozes - 1) * 2 - 1) * larg : 0), dt = fase.map((_, i) => Math.pow(2, (vozes > 1 ? (i / (vozes - 1) * 2 - 1) * det + rnd.g() * .02 : 0) / 12));
			let s1l = 0, s2l = 0, s1r = 0, s2r = 0, g = 0, k = 1 / res, a1 = 0, a2 = 0, a3 = 0, fsub = 0, amp = 0, mult = 1;
			for (let i = 0; i < len && n0 + i < N; i++) {
				const t = i / SR;
				if (i % 16 === 0) { const fc = Math.min(16000, (corte + abre * (x.v / 100) * Math.exp(-t / cai)) * Math.pow(f / 220, segue)); g = Math.tan(Math.PI * fc / SR); a1 = 1 / (1 + g * (g + k)); a2 = g * a1; a3 = g * a2; mult = (1 + (f0 / f - 1) * Math.exp(-t / Math.max(.001, desliza))) * (1 + vib * .006 * Math.sin(PI2 * 5.3 * t) * Math.min(1, Math.max(0, t - .18) * 5)) }
				const alvo = t < A ? t / A : S + (1 - S) * Math.exp(-(t - A) / D); amp = t < x.dur ? alvo : amp * (1 - 1 / (Rl * SR)); if (t > x.dur && amp < 1e-4) break;
				let l = 0, r = 0;
				for (let v = 0; v < vozes; v++) { const inc = f * mult * dt[v] / SR; let p = fase[v] + inc; if (p >= 1) p -= 1; fase[v] = p; let w = onda === 'sin' ? Math.sin(PI2 * p) : onda === 'tri' ? 4 * Math.abs(p - .5) - 1 : 2 * p - 1 - blep(p, inc); if (onda === 'quad') { const q = (p + .5) % 1; w -= 2 * q - 1 - blep(q, inc) } l += w * (1 - pan[v]) * .5; r += w * (1 + pan[v]) * .5 }
				if (sub) { fsub += f * mult / 2 / SR; const w = Math.sin(PI2 * fsub) * sub; l += w; r += w }
				let v3 = l - s2l, v1 = a1 * s1l + a2 * v3, v2 = s2l + a2 * s1l + a3 * v3; s1l = 2 * v1 - s1l; s2l = 2 * v2 - s2l; l = v2; v3 = r - s2r; v1 = a1 * s1r + a2 * v3; v2 = s2r + a2 * s1r + a3 * v3; s1r = 2 * v1 - s1r; s2r = 2 * v2 - s2r; r = v2;
				L[n0 + i] += l * amp * gv; R[n0 + i] += r * amp * gv
			}
		} return [L, R];
	};
}
// corpo batido: soma de modos inarmônicos (bigorna, cano, sino rachado)
function modal(modos, decai, estalo = .4) {
	return (notas, N, rnd) => {
		const L = new Float32Array(N), R = new Float32Array(N);
		for (const x of notas) {
			const n0 = Math.round(x.s * SR), f = hz(x.n), g = Math.pow(x.v / 100, 1.6), len = Math.min(N - n0, Math.round(SR * decai * 6));
			modos.forEach(([m, a, k], j) => { const fr = f * m * (1 + rnd.g() * .002); if (fr > 15000) return; const w = PI2 * fr / SR, ph = rnd() * 6, dc = Math.exp(-1 / (SR * decai * k)), p = .5 + .35 * Math.sin(j * 2.4); let e = a * g * (.85 + .3 * rnd()); for (let i = 0; i < len; i++) { const s = Math.sin(w * i + ph) * e * Math.min(1, i / 20); L[n0 + i] += s * (1 - p); R[n0 + i] += s * p; e *= dc } });
			let lp = 0; for (let i = 0; i < 900 && n0 + i < N; i++) { lp += (rnd() * 2 - 1 - lp) * .6; const s = lp * estalo * g * Math.exp(-i / 160); L[n0 + i] += s; R[n0 + i] += s }
		} return [L, R];
	};
}
// ruído varrido: subida, rajada, chiado de vapor, serrote. d = duração; f0 a f1 o caminho do filtro
function sopro({ f0, f1, q = 1.2, forma = 'sobe', trem = 0 }) {
	return (notas, N, rnd) => {
		const L = new Float32Array(N), R = new Float32Array(N);
		for (const x of notas) { const n0 = Math.round(x.s * SR), len = Math.round(x.dur * SR), g = x.v / 100, st = [0, 0, 0, 0]; for (let i = 0; i < len && n0 + i < N; i++) { const u = i / len, fc = f0 * Math.pow(f1 / f0, u), w = Math.tan(Math.PI * Math.min(.4, fc / SR)), k = 1 / q, a1 = 1 / (1 + w * (w + k)); let e = forma === 'sobe' ? u * u * u * Math.min(1, (1 - u) * 40) : forma === 'cai' ? Math.min(1, u * 60) * Math.pow(1 - u, 2.5) : Math.sin(Math.PI * u); if (trem) e *= .5 + .5 * Math.sin(PI2 * trem * i / SR); for (let c = 0; c < 2; c++) { const v3 = rnd() * 2 - 1 - st[c * 2 + 1], v1 = a1 * st[c * 2] + w * a1 * v3, v2 = st[c * 2 + 1] + w * v1; st[c * 2] = 2 * v1 - st[c * 2]; st[c * 2 + 1] = 2 * v2 - st[c * 2 + 1]; (c ? R : L)[n0 + i] += v1 * e * g } } } return [L, R];
	};
}
const BIGORNA = [[1, .5, 1], [1.483, .35, .8], [2.31, .8, 1.1], [2.76, .5, .7], [3.89, .55, .6], [4.61, .3, .45], [5.94, .25, .3], [7.12, .16, .2]];

// ---------------------------------------------------------------- MIDI de uma pista
function midiPista(p, notas, fim) {
	const ch = p.kit !== undefined ? 9 : 0, ev = [], T = s => Math.max(0, Math.round(s * 1920)), cc = (s, c, v) => ev.push([T(s), 1, 0xB0 | ch, c, Math.max(0, Math.min(127, Math.round(v)))]);
	if (ch === 0) cc(0, 0, p.banco || 0); ev.push([0, 2, 0xC0 | ch, p.kit !== undefined ? p.kit : p.prog]); cc(0, 91, 0); cc(0, 93, 0); cc(0, 10, 64); cc(0, 7, 110); cc(0, 11, 115);
	const dobra = (s, v) => { const q = Math.max(0, Math.min(16383, Math.round(8192 + v * 4096))); ev.push([T(s), 1, 0xE0 | ch, q & 127, q >> 7]) };
	const ord = [...notas].sort((a, b) => a.s - b.s); const fimAnt = {};
	for (const x of ord) {
		const v = Math.max(8, Math.min(127, Math.round(x.v))); let on = T(x.s), off = Math.max(on + 60, T(x.s + x.dur));
		const q = fimAnt[x.n]; if (q && q.e[0] > on) q.e[0] = Math.max(q.on + 10, on - 4); // mesma nota de novo: solta antes
		const e = [off, 0, 0x80 | ch, x.n, 0]; ev.push([on, 3, 0x90 | ch, x.n, v]); ev.push(e); fimAnt[x.n] = { e, on };
		if (x.m && x.m.includes('~')) { for (let i = 0; i <= 8; i++) dobra(x.s - .004 + i * .014, -1.8 * Math.pow(1 - i / 8, 1.6)) }
		if (p.expr && x.dur > .45) { for (let i = 0; i <= 10; i++) { const u = i / 10; cc(x.s + u * x.dur * .95, 11, 88 + 34 * Math.sin(Math.PI * Math.min(1, u * 1.15)) * p.expr - 8 * u) } }
		if (p.vib && x.dur > .35) { cc(x.s, 1, 0); for (let i = 1; i <= 5; i++) cc(x.s + x.dur * (.25 + i * .12), 1, p.vib * i / 5) } 
	}
	ev.push([T(fim), 9, 0xFF, 0x2F, 0]); ev.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
	const by = [0, 0xFF, 0x51, 3, 0x07, 0xA1, 0x20]; let ult = 0; // 120 bpm, 960 por semínima
	for (const [t, , ...m] of ev) { let d = t - ult; ult = t; const q = [d & 127]; while (d >>= 7) q.unshift(d & 127 | 128); by.push(...q, ...m) }
	const h = Buffer.alloc(22); h.write('MThd'); h.writeUInt32BE(6, 4); h.writeUInt16BE(0, 8); h.writeUInt16BE(1, 10); h.writeUInt16BE(960, 12); h.write('MTrk', 14); h.writeUInt32BE(by.length, 18); return Buffer.concat([h, Buffer.from(by)]);
}
const fluid = (mid, wav) => new Promise((ok, no) => execFile(FLUID, ['-ni', '-q', '-R', '0', '-C', '0', '-g', '0.5', '-r', String(SR), '-O', 'float', '-o', 'synth.polyphony=512', '-F', wav, SF2, mid], { windowsHide: true }, e => e ? no(e) : ok()));

// ---------------------------------------------------------------- ambiente
function reverb(L, R, seg, brilho) { // rede de 8 atrasos com realimentação cruzada, entrada difusa e leve modulação
	const N = L.length, oL = new Float32Array(N), oR = new Float32Array(N), tam = [1187, 1361, 1559, 1753, 1987, 2213, 2437, 2683].map(v => Math.round(v * (.75 + seg * .12))), lin_ = tam.map(v => new Float32Array(v + 64)), g = tam.map(v => Math.pow(10, -3 * v / SR / seg)), lp = new Float64Array(8), pos = new Int32Array(8), dp = Math.round(.018 * SR), dif = [[142, 107, 379, 277], [149, 113, 367, 283]].map(l => l.map(v => ({ b: new Float32Array(v), p: 0 })));
	const y = new Float64Array(8), a = Math.exp(-PI2 * brilho / SR); const ent = [filtro(filtro(L.slice(), 'hp', 190), 'lp', 9000), filtro(filtro(R.slice(), 'hp', 190), 'lp', 9000)];
	for (let i = 0; i < N; i++) {
		const e = [0, 0]; for (let c = 0; c < 2; c++) { let s = i >= dp ? ent[c][i - dp] : 0; for (const d of dif[c]) { const z = d.b[d.p], w = s + .62 * z; d.b[d.p] = w; s = z - .62 * w; d.p = (d.p + 1) % d.b.length } e[c] = s }
		let som = 0; for (let k = 0; k < 8; k++) { const b = lin_[k], m = b.length, at = tam[k] - 12 - 9 * (1 + Math.sin(i * (k + 3) * .000021 + k)), ip = pos[k] - at + m * 2, i0 = Math.floor(ip), fr = ip - i0, s = b[i0 % m] * (1 - fr) + b[(i0 + 1) % m] * fr; lp[k] = s + (lp[k] - s) * a; y[k] = lp[k] * g[k]; som += y[k] }
		som *= .25; for (let k = 0; k < 8; k++) { lin_[k][pos[k]] = e[k & 1] * .5 + y[k] - som; pos[k] = (pos[k] + 1) % lin_[k].length }
		oL[i] = y[0] - y[2] + y[4] - y[6]; oR[i] = y[1] - y[3] + y[5] - y[7]
	} return [oL, oR];
}
function eco(L, R, seg, volta) { const N = L.length, a = new Float32Array(N), b = new Float32Array(N), d = Math.round(seg * SR); let l1 = 0, l2 = 0; for (let i = d; i < N; i++) { l1 += ((L[i - d] + R[i - d]) * .5 + b[i - d] * volta - l1) * .35; l2 += (a[i - d] * volta - l2) * .35; a[i] = l1; b[i] = l2 } return [filtro(a, 'hp', 250), filtro(b, 'hp', 250)] }
// compressor suave + limitador com antecipação, rodando em círculo (duas voltas, vale a segunda)
function master(L, R, db) {
	const N = L.length, G = lin(db), g = new Float32Array(N); let e = 0;
	for (let v = 0; v < 2; v++) for (let i = 0; i < N; i++) { const p = (L[i] * L[i] + R[i] * R[i]) * .5 * G * G; e += (p - e) * (p > e ? .0012 : .00012); const d = 10 * Math.log10(e + 1e-9) + 15; g[i] = G * lin(d > 0 ? -d * .33 : 0) }
	const A = 220, ped = new Float32Array(N); for (let i = 0; i < N; i++) ped[i] = Math.min(1, PICO * .985 / Math.max(1e-6, Math.abs(L[i] * g[i]), Math.abs(R[i] * g[i])));
	const mn = new Float32Array(N); for (let i = 0; i < N; i++) { let m = 1; for (let j = 0; j <= A; j++) { const q = ped[(i + j) % N]; if (q < m) m = q } mn[i] = m }
	let r = 1; const s = new Float32Array(N); for (let v = 0; v < 2; v++) for (let i = 0; i < N; i++) { r = mn[i] < r ? mn[i] : r + (1 - r) * .00035; s[i] = r }
	let ac_ = 0; for (let j = 0; j < A; j++) ac_ += s[(N - A + j) % N]; const oL = new Float32Array(N), oR = new Float32Array(N); let red = 0;
	for (let i = 0; i < N; i++) { ac_ += s[i] - s[(i - A + N) % N]; const k = ac_ / A; red = Math.max(red, -20 * Math.log10(k)); oL[i] = Math.max(-PICO, Math.min(PICO, L[i] * g[i] * k)); oR[i] = Math.max(-PICO, Math.min(PICO, R[i] * g[i] * k)) } oL.red = red; return [oL, oR];
}
function salva(f, L, R, rnd) { const n = L.length, b = Buffer.alloc(44 + n * 4); b.write('RIFF'); b.writeUInt32LE(36 + n * 4, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22); b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 4, 28); b.writeUInt16LE(4, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 4, 40); for (let i = 0; i < n; i++) { b.writeInt16LE(Math.round(L[i] * 32767 + (rnd() - rnd()) * .5), 44 + i * 4); b.writeInt16LE(Math.round(R[i] * 32767 + (rnd() - rnd()) * .5), 46 + i * 4) } fs.writeFileSync(f, b) }

// ataque lento dos sons amostrados (medido): estas pistas entram um pouco antes para soar no tempo (ms)
const ADIANTA = { 19: 40, 40: 45, 42: 85, 43: 65, 44: 60, 48: 42, 49: 75, 52: 95, 57: 8, 58: 25, 60: 48, 66: 18, 72: 20, 73: 24, 77: 15, 92: 80, 110: 45 };

// ---------------------------------------------------------------- a música
class Musica {
	constructor(nome, o) { Object.assign(this, { nome, bpm: 120, tempos: 4, balanco: 0, sala: 1.8, brilho: 5000, eco: .75, volta: .35, cola: 0 }, o); this.pistas = []; this.rnd = sorte(semente(nome)); this.cifra = []; this.avisos = [] }
	// g: volume percebido da pista em dB; pan -1 a 1; rev/ec: envio; hum: desvio em ms; atras: toca atrás do tempo (ms)
	pista(id, o) { const p = { id, g: -10, pan: 0, rev: .2, ec: 0, hum: 6, atras: 0, liga: .94, ns: [], ...o }; this.pistas.push(p); p.poe = (comp, ns, v = 1, rep = 1) => { const t0 = comp * this.tempos; for (let k = 0; k < rep; k++) for (const x of ns) p.ns.push({ ...x, t: x.t + t0 + k * ns.fim, v: x.v * v }); return p }; return p }
	acordes(comp, cs) { for (const c of cs) this.cifra.push({ ...c, t: c.t + comp * this.tempos }) }
	seg(t) { if (this.balanco) { const b = Math.floor(t), f = t - b, m = .5 + this.balanco; t = b + (f < .5 ? f / .5 * m : m + (f - .5) / .5 * (1 - m)) } return t * 60 / this.bpm }
	confere() { // nota fora da escala e do acorde, e choque de semitom sustentado contra o acorde
		const esc = new Set((this.escala || '').split(' ').filter(Boolean).map(pc)), cs = [...this.cifra].sort((a, b) => a.t - b.t); let n = 0, fora = 0, choque = 0, alem = 0; const tot = this.comps * this.tempos;
		for (const p of this.pistas) { if (p.kit !== undefined || p.livre) continue; const vz = new Map(p.ns.map(x => [x.t.toFixed(3), x.n])); for (const x of p.ns) { n++; if (x.d <= .5 && Math.abs((vz.get((x.t + x.d).toFixed(3)) || 0) - x.n) === 1) continue; // bordadura cromática
			 if (x.t >= tot - 1e-6 || x.t + x.d > tot + 1e-3) alem++; const c = em(cs, x.t), k = x.n % 12, f = !esc.has(k) && !c.pcs.includes(k) && k !== c.baixo; if (f && !x.passa) { fora++; this.avisos.push(`${p.id} comp ${(x.t / this.tempos + 1).toFixed(2)} nota ${x.n} fora em ${c.nome}`) } if (!c.pcs.includes(k) && x.d >= 1 && !x.passa && x.t % 1 < 1e-6 && c.pcs.some(q => (k - q + 12) % 12 === 1) && !(c.q[3] === 11)) { choque++; this.avisos.push(`${p.id} comp ${(x.t / this.tempos + 1).toFixed(2)} nota ${x.n} choca com ${c.nome}`) } } }
		const cob = cs.reduce((a, c) => a + c.d, 0); if (Math.abs(cob - tot) > .01) this.avisos.push(`cifra cobre ${cob} de ${tot} tempos`); return { n, fora, choque, alem };
	}
	async grava(saida, tmp) {
		const conf = this.confere(), N = Math.round(this.seg(this.comps * this.tempos) * SR), M = N + Math.round((PRE + CAUDA) * SR), secL = [new Float32Array(M), new Float32Array(M)], revb = [new Float32Array(M), new Float32Array(M)], ecb = [new Float32Array(M), new Float32Array(M)], rel = [], frente = [new Float32Array(M), new Float32Array(M)], fundo = [new Float32Array(M), new Float32Array(M)];
		for (const p of [...this.pistas]) if (p.ponta) this.pistas.push({ ...p, id: p.id + '_ponta', prog: 45, g: p.g - 4, eq: null, expr: 0, ponta: 0 }); // pizzicato junto dá ponta às notas curtas
		for (const p of this.pistas) { const rn = sorte(semente(this.nome + p.id)); p.ev = []; for (const x of p.ns) { const s = this.seg(x.t), f = this.seg(x.t + x.d), curta = x.m.includes("'"), des = (rn.g() * p.hum + p.atras - (p.kit === undefined && !p.syn && ADIANTA[p.prog] || 0)) / 1000, forte = x.t % this.tempos < 1e-6 ? 1.05 : x.t % 1 < 1e-6 ? 1 : .95; const e = { s: Math.max(.01, PRE + s + des), dur: Math.max(.04, (f - s) * (curta ? .42 : x.m.includes('_') ? 1.03 : p.liga)), n: x.n, v: Math.min(127, x.v * forte * (p.kit !== undefined || p.reto ? 1 : 1 + (x.n - 66) * .003) * (1 + rn.g() * .07)), m: x.m }; if (x.m.includes('^')) p.ev.push({ ...e, s: Math.max(.005, e.s - .06), dur: .07, n: x.n - (em(this.cifra, x.t).pcs.includes((x.n + 10) % 12) || (this.escala || '').split(' ').filter(Boolean).map(pc).includes((x.n + 10) % 12) ? 2 : 1), v: e.v * .7, m: '' }); p.ev.push(e) } }
		const fila = this.pistas.filter(p => p.ev.length); let k = 0; const audio = new Map();
		await Promise.all([0, 1, 2, 3].map(async () => { while (k < fila.length) { const p = fila[k++]; if (p.syn) continue; const b = path.join(tmp, `${this.nome}_${p.id}`); fs.writeFileSync(b + '.mid', midiPista(p, p.ev, M / SR + .2)); await fluid(b + '.mid', b + '.wav'); const w = le(b + '.wav'); const c = q => { const r = new Float32Array(M); r.set(q.subarray(0, M)); return r }; audio.set(p.id, [c(w.L), c(w.R)]); fs.unlinkSync(b + '.wav'); fs.unlinkSync(b + '.mid') } }));
		const pulos = this.pistas.filter(p => p.puxa).flatMap(p => p.ev.map(e => e.s)); let duck = null; if (pulos.length) { duck = new Float32Array(M).fill(1); for (const s of pulos) { const o = Math.round(s * SR); for (let i = 0; i < SR * .32 && o + i < M; i++) { const u = i / (SR * .32); duck[o + i] = Math.min(duck[o + i], 1 - .55 * Math.pow(1 - u, 1.6) * Math.min(1, i / 60 + .3)) } } }
		for (const p of fila) {
			const rn = sorte(semente(p.id + this.nome) + 7); let [L, R] = p.syn ? p.syn(p.ev, M, rn) : audio.get(p.id);
			for (const b of [L, R]) { if (p.hp) filtro(b, 'hp', p.hp); if (p.lp) filtro(b, 'lp', p.lp); if (p.eq) for (const [f, q, d] of p.eq) sino(b, f, q, d) }
			let l0 = lufs(L, R, SR); if (!isFinite(l0)) throw Error('pista muda: ' + p.id); 
			if (p.sat) { const g = lin(-14 - l0) * p.sat; for (const b of [L, R]) for (let i = 0; i < M; i++) b[i] = Math.tanh(b[i] * g) / g; l0 = lufs(L, R, SR) }
			const G = lin(p.g - 14 - l0), th = (p.pan + 1) * Math.PI / 4, gl = Math.cos(th) * Math.SQRT2, gr = Math.sin(th) * Math.SQRT2, lg = p.larg === undefined ? 1 : p.larg, d = duck && p.cede ? duck : null, c = p.cede === true ? 1 : p.cede || 0; let mx = 0; const lado = p.g >= -5 && p.kit === undefined ? frente : fundo;
			for (let i = 0; i < M; i++) { const m = (L[i] + R[i]) * .5, s = (L[i] - R[i]) * .5 * lg, k = G * (d ? 1 - (1 - d[i]) * c : 1), l = (m + s) * gl * k, r = (m - s) * gr * k; secL[0][i] += l; secL[1][i] += r; lado[0][i] += l; lado[1][i] += r; if (p.rev) { revb[0][i] += l * p.rev; revb[1][i] += r * p.rev } if (p.ec) { ecb[0][i] += l * p.ec; ecb[1][i] += r * p.ec } if (l > mx) mx = l }
			rel.push(`${p.id}(${p.ev.length})`)
		}
		const e = eco(ecb[0], ecb[1], this.eco * 60 / this.bpm, this.volta); for (let c = 0; c < 2; c++) for (let i = 0; i < M; i++) { secL[c][i] += e[c][i]; revb[c][i] += e[c][i] * .3 }
		const rv = reverb(revb[0], revb[1], this.sala, this.brilho), o = [new Float32Array(N), new Float32Array(N)], pre = Math.round(PRE * SR);
		for (let c = 0; c < 2; c++) { filtro(secL[c], 'hp', 28); filtro(rv[c], 'lp', 8500); for (let i = 0; i < M; i++) o[c][((i - pre) % N + N) % N] += secL[c][i] + rv[c][i] * 1.1; if (this.arFinal) sino(o[c], 9000, .7, this.arFinal) }
		let db = ALVO - lufs(o[0], o[1], SR), f = null; for (let v = 0; v < 4; v++) { f = master(o[0], o[1], db); const er = ALVO - lufs(f[0], f[1], SR); if (Math.abs(er) < .1) break; db += er * 1.15 }
		salva(path.join(saida, `mus_${this.nome}.wav`), f[0], f[1], this.rnd);
		const m = mede(f[0], f[1], SR), sec = []; for (let c = 0; c < this.comps; c += 4) { const a = Math.round(this.seg(c * this.tempos) * SR), b = Math.min(N, Math.round(this.seg(Math.min(this.comps, c + 4) * this.tempos) * SR)), q = pre + a, z = pre + b; sec.push(lufs(f[0].subarray(a, b), f[1].subarray(a, b), SR).toFixed(0) + '/' + (lufs(frente[0].subarray(q, z), frente[1].subarray(q, z), SR) - lufs(fundo[0].subarray(q, z), fundo[1].subarray(q, z), SR)).toFixed(0)) } console.log(linha(this.nome, m) + `\n   ${this.comps} comp ${this.bpm}bpm limitador ${f[0].red.toFixed(1)}dB | notas ${conf.n} fora ${conf.fora} choques ${conf.choque} além ${conf.alem} \n   a cada 4 comp, lufs/melodia menos acompanhamento: ${sec.join(' ')}` + (this.avisos.length ? '\n   ' + this.avisos.slice(0, 12).join('\n   ') : '')); return m;
	}
}
module.exports = { midiPista, fluid, Musica, mel, ac, em, tr, junta, corta, segunda, pad, comp, arp, grav, bat, sint, modal, sopro, BIGORNA, midi };
if (require.main === module) (async () => {
	const a = process.argv.slice(2), i = a.indexOf('--saida'), saida = i >= 0 ? a.splice(i, 2)[1] : path.join(__dirname, '../assets/audio'), so = a.includes('--so-confere'), P = require('./partituras.cjs'), nomes = a.filter(x => !x.startsWith('--')), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mus_'));
	for (const n of nomes.length ? nomes : Object.keys(P)) { const m = P[n](); if (so) console.log(n, m.confere(), (m.seg(m.comps * m.tempos)).toFixed(1) + 's', m.avisos.join('\n  ')); else await m.grava(saida, tmp) } fs.rmSync(tmp, { recursive: true, force: true });
})().catch(e => { console.error(e); process.exit(1) });
