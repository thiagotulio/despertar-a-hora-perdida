// Tema do menu: música tradicional coreana. Compasso 12/8 no toque jajinmori, modo gyemyeonjo (lá dó ré mi sol, com o dó que "quebra" para si).
// Todos os instrumentos são modelados aqui: gayageum, geomungo, haegeum, ajaeng, daegeum e a percussão do samul nori.
const { Musica, mel, ac, tr, corta, grav } = require('./gera_musicas.cjs'), { coro } = require('./partituras3.cjs').menu;
const P = module.exports = {}, SR = 44100, W = Math.PI * 2, hz = n => 440 * Math.pow(2, (n - 69) / 12);
const nota = (t, d, n, v = 95, m = '') => ({ t, d, n, v, m }), solta = (fim, ...l) => Object.assign(l, { fim });
// ornamentos: ~ sobe escorregando  ^ quebra de cima para a nota (kkeokneun)  _ tremor largo (nonghyeon). Devolve o desvio em semitons
const jeito = (x, t, fundo, vel) => { const m = x.m || ''; let d = 0; if (m.includes('~')) d -= 2 * Math.exp(-t / .045); if (m.includes('^')) d += 1.3 * (t < .06 ? 1 : Math.exp(-(t - .06) / .035)); const larga = m.includes('_'); if (larga || x.dur > .5) d += (larga ? fundo * 2 : fundo) * Math.min(1, Math.max(0, t - .16) / .25) * Math.sin(W * vel * (t - .16)); return d };

// corda de seda dedilhada: laço de atraso com perda; a altura entorta com a corda soando
function corda({ dura = 1.6, brilho = .5, palheta = .3, corpo = 0, fundo = .22 }) {
	return (notas, N, rnd) => { const L = new Float32Array(N), R = new Float32Array(N);
		for (const x of notas) { const f0 = hz(x.n), T = SR / f0, tam = Math.ceil(T * 1.35) + 8, b = new Float32Array(tam), len = Math.min(N, Math.round((x.dur + .5) * SR)), o = Math.round(x.s * SR), v = x.v / 100, s = .5 - brilho * .35, g0 = Math.pow(10, -3 / (f0 * dura * Math.pow(220 / f0, .35)));
			const ex = new Float32Array(Math.ceil(T)); let l = 0, med = 0; for (let i = 0; i < ex.length; i++) { l += (rnd() * 2 - 1 - l) * (.18 + .5 * brilho * v); ex[i] = l; med += l } med /= ex.length; const pos = Math.round(T * .13); const e2 = ex.map((q, i) => q - med - (ex[(i - pos + ex.length) % ex.length] - med) * .8);
			let en = 0; for (const q of e2) en += q * q; en = .3 / Math.sqrt(en / e2.length); let p = 0, ant = 0, w1 = 0, fb = 0, kb = 1, D = T; const pn = Math.max(-.35, Math.min(.35, (x.n - 64) / 40));
			for (let i = 0; i < len; i++) { const t = i / SR; if (i % 32 === 0) D = SR / (f0 * Math.pow(2, jeito(x, t, fundo, 5.2) / 12)) - s;
				let y = p - D; while (y < 0) y += tam; const i0 = Math.floor(y), u = y - i0, a = b[(i0 + tam - 1) % tam], c = b[i0 % tam], d = b[(i0 + 1) % tam], e = b[(i0 + 2) % tam], q = c + .5 * u * (d - a + u * (2 * a - 5 * c + 4 * d - e + u * (3 * (c - d) + e - a)));
				const lp = q * (1 - s) + ant * s; ant = q; const g = t > x.dur ? g0 * .985 : g0, y1 = (i < e2.length ? e2[i] * en : 0) + lp * g; b[p] = y1; p = (p + 1) % tam;
				let z = y1; if (t < .03) { w1 += (rnd() * 2 - 1 - w1) * .3; z += w1 * palheta * Math.exp(-t / .004) } if (corpo && t < .25) z += Math.sin(W * 110 * t) * Math.exp(-t / .035) * corpo * .5;
				z *= Math.pow(v, 1.4) * Math.min(1, (len - i) / 600); if (o + i < N) { L[o + i] += z * (1 - pn); R[o + i] += z * (1 + pn) } } } return [L, R] };
}
// arco sobre corda de seda: serra com ressonâncias nasais, chiado do arco e passagem escorregada entre as notas
function arco({ formas = [[480, 3, 1], [1150, 4, 1.3], [2400, 4, .8], [3600, 4, .35]], fundo = .3, chiado = .1, A = .035, passa = .035, aspero = 0 }) {
	return (notas, N, rnd) => { const L = new Float32Array(N), R = new Float32Array(N); let fim = -9, nAnt = 0;
		for (const x of [...notas].sort((a, b) => a.s - b.s)) { const liga = x.s - fim < .08 && nAnt, de = liga ? Math.max(-4, Math.min(4, nAnt - x.n)) : -.7; fim = x.s + x.dur; nAnt = x.n; const Rl = .07, len = Math.round((x.dur + Rl) * SR), o = Math.round(x.s * SR), v = x.v / 100; let ph = rnd(), inc = 0, r1 = 0, gr = 0; const st = formas.map(() => [0, 0]), co = formas.map(([f, q]) => { const g = Math.tan(Math.PI * f / SR), k = 1 / q, a = 1 / (1 + g * (g + k)); return [g, k, a] });
			for (let i = 0; i < len && o + i < N; i++) { const t = i / SR; if (i % 16 === 0) { gr += ((rnd() * 2 - 1) - gr) * .3; inc = hz(x.n + de * Math.exp(-t / passa) + jeito(x, t, fundo, 5.6) + gr * .05) / SR }
				ph += inc; if (ph >= 1) ph -= 1; let w = 2 * ph - 1; if (ph < inc) { const q = ph / inc; w -= q + q - q * q - 1 } else if (ph > 1 - inc) { const q = (ph - 1) / inc; w -= q * q + q + q + 1 } r1 = rnd() * 2 - 1; w = w * (1 + aspero * r1) + r1 * chiado * (1 + 2 * Math.exp(-t / .03));
				let y = w * .12; for (let k = 0; k < st.length; k++) { const c = st[k], [g, kk, a] = co[k], v1 = a * (c[0] + g * (w - c[1])), v2 = c[1] + g * v1; c[0] = 2 * v1 - c[0]; c[1] = 2 * v2 - c[1]; y += v1 * kk * formas[k][2] }
				const e = Math.min(1, t / A) * (t > x.dur ? Math.max(0, 1 - (t - x.dur) / Rl) : 1) * (.82 + .18 * Math.sin(Math.PI * Math.min(1, t / x.dur))) * v; L[o + i] += y * e; R[o + i] += y * e } } return [L, R] };
}
// flauta de bambu grande: sopro, tremor largo e a membrana de junco que zune quando o som cresce
function bambu({ fundo = .32, ar = .22, zune = .5 }) {
	return (notas, N, rnd) => { const L = new Float32Array(N), R = new Float32Array(N); let fim = -9, nAnt = 0;
		for (const x of [...notas].sort((a, b) => a.s - b.s)) { const liga = x.s - fim < .08 && nAnt, de = liga ? Math.max(-3, Math.min(3, nAnt - x.n)) : -.9; fim = x.s + x.dur; nAnt = x.n; const Rl = .12, len = Math.round((x.dur + Rl) * SR), o = Math.round(x.s * SR), v = x.v / 100; let ph = 0, f = hz(x.n), s1 = 0, s2 = 0, h = 0; const g = Math.tan(Math.PI * Math.min(9000, f * 2) / SR), k = .5, a = 1 / (1 + g * (g + k));
			for (let i = 0; i < len && o + i < N; i++) { const t = i / SR, tre = Math.min(1, Math.max(0, t - .16) / .25) * Math.sin(W * 5.6 * (t - .16)); if (i % 16 === 0) f = hz(x.n + de * Math.exp(-t / .04) + jeito(x, t, fundo, 5.6)); ph = (ph + f / SR) % 1; const w = W * ph, forca = Math.min(1, t / .05) * (t > x.dur ? Math.max(0, 1 - (t - x.dur) / Rl) : 1) * v * (1 + .12 * tre);
				let y = Math.sin(w) + .42 * Math.sin(2 * w + .4) + .2 * Math.sin(3 * w + 1) + .07 * Math.sin(4 * w); const z = Math.tanh(y * 6 * forca) ; h += (z - h) * .25; y += (z - h) * zune * forca * forca * 1.6;
				const r = rnd() * 2 - 1, v1 = a * (s1 + g * (r - s2)), v2 = s2 + g * v1; s1 = 2 * v1 - s1; s2 = 2 * v2 - s2; y += v1 * k * ar * 3 * (1 + 3 * Math.exp(-t / .035)); L[o + i] += y * forca; R[o + i] += y * forca } } return [L, R] };
}
// percussão: D tambor gigante, B buk, G couro grave do janggu, K couro agudo do janggu, a aro, k kkwaenggwari abafado, q aberto, J jing, P bak (leque de madeira)
const NUM = { D: 30, B: 38, a: 39, G: 41, K: 45, k: 50, q: 51, J: 55, P: 60 };
function couros() {
	const feito = {}, faz = (n, rnd) => { const seg = { 30: 1.6, 38: .7, 39: .08, 41: .55, 45: .16, 50: .09, 51: .4, 55: 5, 60: .3 }[n], b = new Float32Array(Math.round(seg * SR)); let l1 = 0, l2 = 0, p = 0;
		const modos = (l, t) => { let s = 0; for (const [f, a, d] of l) s += Math.sin(W * f * t + a * 9) * a * Math.exp(-t / d); return s };
		for (let i = 0; i < b.length; i++) { const t = i / SR, r = rnd() * 2 - 1; l1 += (r - l1) * .12; l2 += (r - l2) * .5; let y = 0; const alto = r - l2, meio = l2 - l1;
			if (n === 30) { p += (55 + 38 * Math.exp(-t / .03)) / SR; y = Math.tanh(1.8 * (Math.sin(W * p) * Math.exp(-t / .42) + .4 * modos([[81, 1, .22], [118, .7, .14], [163, .5, .09]], t) + l1 * 1.6 * Math.exp(-t / .02))) }
			if (n === 38) { p += (82.4 + 50 * Math.exp(-t / .018)) / SR; y = Math.tanh(1.7 * (Math.sin(W * p) * Math.exp(-t / .16) + .45 * modos([[141, 1, .1], [198, .6, .07], [262, .5, .045]], t) + l1 * 2 * Math.exp(-t / .012) + meio * .5 * Math.exp(-t / .006))) }
			if (n === 39) y = modos([[1180, .7, .012], [1900, .5, .008], [820, .4, .014]], t) + meio * Math.exp(-t / .004);
			if (n === 41) { p += (108 + 34 * Math.exp(-t / .025)) / SR; y = Math.sin(W * p) * Math.exp(-t / .15) + .3 * modos([[172, 1, .08], [231, .6, .05]], t) + l1 * 1.1 * Math.exp(-t / .01) }
			if (n === 45) y = Math.tanh(1.6 * (modos([[410, .7, .028], [655, .6, .02], [905, .5, .014], [1310, .35, .01]], t) + meio * 1.3 * Math.exp(-t / .012) + alto * .7 * Math.exp(-t / .005)));
			if (n === 50 || n === 51) { const d = n === 50 ? .18 : 1; y = modos([[742 * (1 + .012 * Math.exp(-t / .03)), .8, .13 * d], [1163, .5, .1 * d], [1587, .55, .09 * d], [2291, .4, .06 * d], [3127, .3, .04 * d]], t) + alto * .5 * Math.exp(-t / .004) }
			if (n === 55) y = Math.min(1, t / .02) * modos([[110, 1, 1.9], [111.2, .8, 1.7], [165, .5, 1.1], [220, .45, .9], [330, .3, .6], [441, .2, .35]], t) + l1 * .5 * Math.exp(-t / .03);
			if (n === 60) for (const q of [0, .011, .019, .026]) if (t >= q) y += (meio * 1.4 + Math.sin(W * 960 * (t - q)) * .5 + Math.sin(W * 1510 * (t - q)) * .4) * Math.exp(-(t - q) / .016);
			b[i] = y * Math.min(1, (b.length - i) / 400) } return b };
	return (notas, N, rnd) => { const L = new Float32Array(N), R = new Float32Array(N), pan = { 41: -.35, 45: .4, 39: .25, 50: -.2, 51: -.2 };
		for (const x of notas) { const vs = feito[x.n] = feito[x.n] || [0, 1, 2].map(() => faz(x.n, rnd)), b = vs[rnd() * 3 | 0], o = Math.round(x.s * SR), g = Math.pow(x.v / 100, 1.5), pn = pan[x.n] || 0, passo = .985 + rnd() * .03; for (let i = 0; o + i < N; i++) { const y = i * passo, i0 = y | 0; if (i0 + 1 >= b.length) break; const s = (b[i0] + (b[i0 + 1] - b[i0]) * (y - i0)) * g; L[o + i] += s * (1 - pn); R[o + i] += s * (1 + pn) } } return [L, R] };
}
// toque: uma letra de força por colcheia (X forte, x normal, o leve, - fantasma); "|" separa compassos; 24 letras no compasso = semicolcheias
const F = { X: 112, x: 90, o: 68, '-': 46 };
const toque = (pecas, comps) => { const r = []; for (const [k, txt] of Object.entries(pecas)) { const cs = txt.split('|').map(s => s.replace(/ /g, '')); for (let c = 0; c < comps; c++) { const s = cs[c % cs.length]; if (s.length !== 12 && s.length !== 24) throw Error('toque ' + k + ': ' + s); [...s].forEach((q, i) => { if (F[q]) r.push(nota(c * 6 + i * 6 / s.length, .2, NUM[k], F[q])) }) } } r.fim = comps * 6; return r };

P.menu_o = () => {
	const m = new Musica('menu_o', { bpm: 171, tempos: 6, comps: 32, escala: 'A C D E G B', sala: 1.9, brilho: 5200, eco: 1.5, volta: .25, arFinal: 3 }), T = 6;
	const I = ac('Am | Am | Am | Em', T), A = ac('Am | Am | F | Em:2. Am:2. | Am | F | G | Am', T), B = ac('Dm | Am | C | F | Dm | C | G | Em', T), Z = ac('Am | G | F | Em', T);
	[[0, I], [4, A], [12, B], [20, A], [28, Z]].forEach(([c, x]) => m.acordes(c, x));
	const tema = mel(`A4:4. E5:4._ D5:4 C5:8 A4:4. | G4:4 A4:8 C5:4 D5:8 E5:2._ | E5:4 G5:8 E5:4 D5:8 C5:4 B4:8^ A4:4. | G4:4 E4:8 G4:4 B4:8 A4:2._ | A4:4. E5:4._ G5:4 E5:8 D5:4. | C5:4 D5:8 E5:4 G5:8 A5:2._ | A5:4 G5:8 E5:4 D5:8 B4:4^ A4:8 G4:4. | A4:2._ A4:4. -:4.`, T);
	// o gayageum toca o mesmo tema bordado
	const borda = mel(`A4:8! A4:8 C5:8 E5:4._ D5:8 E5:8 C5:8 A4:8 G4:8 E4:8 | G4:8 G4:8 A4:8 C5:8 C5:8 D5:8 E5:4._ D5:8 E5:8 G5:8 | E5:8 E5:8 G5:8 E5:8 E5:8 D5:8 C5:4 B4:8^ A4:8 C5:8 A4:8 | G4:8 G4:8 E4:8 G4:8 A4:8 B4:8 A4:4._ E4:8 G4:8 A4:8 | A4:8! A4:8 C5:8 E5:4._ G5:8 A5:8 E5:8 D5:8 E5:8 D5:8 | C5:8 C5:8 D5:8 E5:8 E5:8 G5:8 A5:4._ G5:8 A5:8 C6:8 | A5:8 A5:8 G5:8 E5:8 E5:8 D5:8 B4:4^ A4:8 G4:8 A4:8 B4:8 | A4:8! E4:8 A4:8 C5:8 A4:8 C5:8 E5:8 C5:8 E5:8 A5:4.`, T);
	const canto = mel(`D5:2._ E5:4 D5:8 C5:4. | A4:4 C5:8 D5:4. E5:2._ | G5:2._ A5:4 G5:8 E5:4. | D5:4 E5:8 D5:4 C5:8 A4:2._ | D5:2._ E5:4 D5:8 C5:4. | A4:4 C5:8 E5:4. G5:2._ | A5:4. G5:4 E5:8 D5:4.~ D5:4 G5:8 | E5:1._`, T);
	const chama = mel(`-:4. E5:2._ D5:8 E5:8 G5:8 | A5:2._ G5:4 E5:8 D5:4. | E5:4. D5:4 C5:8 A4:2._ | B4:4.^ G4:4. E4:2._`, T);

	const gy = { syn: corda({ dura: 3.4, brilho: .8, palheta: .25 }), eq: [[260, 1, 2], [2600, .8, 3]], hum: 4, liga: 1.25 };
	m.pista('gayageum', { ...gy, g: -1, pan: -.12, rev: .16, ec: .06 }).poe(4, borda).poe(20, borda, 1.05).poe(28, mel(`A5:8! E5:8 C5:8 A4:8 C5:8 E5:8 A5:8 E5:8 C5:8 A4:8 C5:8 E5:8 | G5:8! D5:8 B4:8 G4:8 B4:8 D5:8 G5:8 D5:8 B4:8 G4:8 B4:8 D5:8 | A5:8! E5:8 C5:8 A4:8 C5:8 E5:8 G5:8 E5:8 C5:8 A4:8 C5:8 D5:8 | E5:4._ B4:4.^ E4:2._`, T));
	// acompanhamento agudo no trecho da flauta
	const roda = cs => { const r = []; for (let i = 0; i * .5 < cs.fim - 1e-6; i++) { const k = [0, 2, 3, 4, 3, 2, 1, 3, 4, 5, 4, 3][i % 12], t = i * .5, c = cs.find(c => t >= c.t - 1e-6 && t < c.t + c.d - 1e-6), e = []; for (let n = 52; e.length < 7; n++) if (c.pcs.includes(n % 12)) e.push(n); r.push(nota(t, .5, e[k], i % 3 ? 70 : 88)) } r.fim = cs.fim; return r };
	m.pista('gayageum2', { ...gy, liga: 2, g: -7, pan: -.4, rev: .25, ec: .1 }).poe(12, roda(B));
	// geomungo: a cítara grave, tocada com palheta de bambu, faz o chão
	const gm = m.pista('geomungo', { syn: corda({ dura: 2.6, brilho: .5, palheta: .9, corpo: .9, fundo: .15 }), g: -2.5, pan: .12, rev: .08, hum: 3, sat: 1.2, eq: [[120, 1, 2], [1600, 1, 3]] }), chao = '1:4! 1:8 5-:4 1:8 8:4! 5:8 1:4 1:8';
	gm.poe(0, mel(`A2:1._! | A2:2._! E2:4. G2:4. | A2:4! A2:8 E2:4 A2:8 C3:4! D3:8 A2:4 A2:8 | B2:4! B2:8 E2:4 G2:8 E2:4! E2:8 E2:8 G2:8 B2:8`, T)).poe(4, grav(A, chao, 40)).poe(12, grav(B, '1:2._! 5-:4. 1:4 1:8', 40)).poe(20, grav(A, chao, 40)).poe(28, grav(Z, '1:4! 1:8 1:4 1:8 1:4! 5:8 8:4 5:8', 40));
	m.pista('daegeum', { syn: bambu({}), g: 0, pan: .08, rev: .4, ec: .12, hum: 8, liga: 1 }).poe(0, chama, .95).poe(12, canto); m.pista('daegeum2', { syn: bambu({ zune: .8 }), g: -8, pan: .35, rev: .4, hum: 9, liga: 1 }).poe(20, tr(tema, 12));
	const hg = m.pista('haegeum', { syn: arco({}), g: -1, pan: .16, rev: .28, ec: .06, hum: 7, liga: 1, hp: 200, eq: [[3200, 1, -2]] }); hg.poe(20, tema).poe(28, mel(`E5:2._ C5:4 D5:8 E5:4. | D5:2._ B4:4 A4:8 G4:4. | A4:4 C5:8 D5:4. E5:2._ | E5:4 G5:8 E5:4. B4:2._`, T)); hg.poe(12, mel(`A4:1._ | C5:2._ A4:2. | E4:2. G4:2._ | A4:1._ | A4:2._ F4:2. | G4:2._ C5:2. | B4:2._ D5:2. | B4:2._ G4:4 A4:8 B4:4.`, T), .55);
	const aj = { syn: arco({ formas: [[190, 2, 1.2], [420, 3, 1], [900, 3, .6], [1900, 3, .25]], fundo: .12, chiado: .16, A: .09, aspero: .5 }), rev: .2, hum: 6, liga: 1, hp: 45 };
	const longo = (cs, q, v) => Object.assign(cs.map(c => { let n = 36; while (n % 12 !== c.raiz) n++; return nota(c.t, c.d, n + q, v) }), { fim: cs.fim });
	m.pista('ajaeng', { ...aj, g: -7, pan: -.2 }).poe(0, longo(I, 0, 70)).poe(12, longo(B, 0, 80)).poe(20, longo(A, 0, 100)).poe(28, longo(Z, 0, 100)); m.pista('ajaeng5', { ...aj, g: -11, pan: .25 }).poe(12, longo(B, 7, 80)).poe(20, longo(A, 7, 100)).poe(28, longo(Z, 7, 100));
	// samul nori
	const pe = (id, g, rev, o = {}) => m.pista(id, { syn: couros(), livre: 1, reto: 1, g, rev, hum: 4, ...o });
	const jg = pe('janggu', -3, .1); jg.poe(2, toque({ G: 'X..x..x..x..', K: 'X.......x..o' }, 2)); const jaj = { G: 'X..x..x..x..|X..x..x..x..|X..x..x..x..|X..x..xx.x.x', K: 'X.o..ox.x..o|X.o..ox.xo.o|X.o..ox.x..o|X.xo.xx.xoxx' }; jg.poe(4, toque(jaj, 8)).poe(12, toque({ G: 'X.....x..x..', K: 'X..o.ox.o..o' }, 7)).poe(19, toque({ G: 'x..x..x.xx.x', K: 'x.xx.xxxxxxx' }, 1)).poe(20, toque(jaj, 8)).poe(28, toque({ G: 'X..X..X..X..', K: 'X.xX.xX.xXox' }, 3)).poe(31, toque({ G: 'X..X..X.....', K: 'X.xX.xX.....' }, 1));
	const bk = pe('buk', -5, .16); bk.poe(4, toque({ B: 'X.....x.....|X.....x..x..' }, 8)).poe(12, toque({ B: 'X...........|......x..x..' }, 7)).poe(19, toque({ B: 'x..x..x.xx.x', a: 'x.xx.xx.xxxx' }, 1)).poe(20, toque({ B: 'X..x..X..x..|X..x..X.xx..' }, 8)).poe(28, toque({ B: 'X..X..X..X..|X..X..X..X..|X..X..X.xX.x|X..X..X.....', a: '.x..x..x..x.|.x..x..x..x.|.x..x..x..x.|............' }, 4));
	pe('tambor', -2.5, .25).poe(0, toque({ D: 'X...........|X.....x.....|X.....x.....|X.....x..x.x' }, 4)).poe(4, toque({ D: 'X...........|............' }, 8)).poe(12, toque({ D: 'X...........|............' }, 8)).poe(20, toque({ D: 'X.....x.....|X.....x..x..' }, 8)).poe(28, toque({ D: 'X.....X.....|X.....X.....|X.....X.....|X..X..X.....' }, 4));
	pe('kkwaeng', -14, .12, { lp: 7000 }).poe(20, toque({ q: 'X.....x.....', k: '..xx.x..xx.x' }, 8)).poe(28, toque({ q: 'X..x..X..x..', k: '.xx.xx.xx.xx' }, 3)); pe('jing', -12, .3).poe(0, toque({ J: 'x...........' }, 1)).poe(12, toque({ J: 'o...........' }, 1)).poe(20, toque({ J: 'X...........|............|............|............' }, 8)).poe(28, toque({ J: 'X...........' }, 1)); pe('bak', -11, .3).poe(0, toque({ P: 'X...........' }, 1)).poe(20, toque({ P: 'X...........' }, 1)).poe(31, toque({ P: '......X.....' }, 1));
	// gritos de incentivo do grupo, como numa roda de samul nori
	m.pista('grito', { syn: coro(['hey_theo_1', 'hey_yoon_1', 'hey_elia_1', 'hey_nara_1'], .25), livre: 1, reto: 1, g: -12, rev: .25, hum: 0, hp: 200 }).poe(19, solta(6, nota(4.5, .2, 60))).poe(23, solta(6, nota(4.5, .2, 60, 85))).poe(27, solta(6, nota(4.5, .2, 60))).poe(31, solta(6, nota(3, .2, 60)));
	return m;
};
P.menu_o.sons = { corda, arco, bambu, couros };
