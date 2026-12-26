// Tema do menu: k-pop atual. Bateria e baixo próprios (sem timbre General MIDI), voz seca e picotada na frente, muito espaço entre os sons.
const fs = require('fs'), path = require('path');
const { Musica, mel, ac, tr, junta, corta, segunda, pad, comp, arp, grav, bat, sint, sopro } = require('./gera_musicas.cjs'), { le } = require('./mede_musicas.cjs');
const P = module.exports = {}, SR = 44100;
const nota = (t, d, n, v = 95, m = '') => ({ t, d, n, v, m }), solta = (fim, ...l) => Object.assign(l, { fim });
const recorta = (cs, a, b) => Object.assign(cs.filter(c => c.t >= a - 1e-6 && c.t < b - 1e-6).map(c => ({ ...c, t: c.t - a })), { fim: b - a });
const guarda = {}, som = f => guarda[f] = guarda[f] || (() => { const w = le(path.join(__dirname, 'vozes_kpop', f + '.wav')); return { x: w.L, sr: w.sr } })();

// sílabas cantadas: [arquivo, começo, início do trecho firme, fim do trecho firme, altura aproximada]
const SILABA = { na: ['nana_1', .53, .68, .86, 540], o: ['ooh_3', .1, .9, 2.4, 345], a: ['aah_2', .12, .45, 1.0, 355], e: ['eey_1', .05, .4, 1.2, 425] };
const marcas = {};
function pulsos(k) { // marca cada período da voz, para trocar a altura sem deixar com som de esquilo
	if (marcas[k]) return marcas[k]; const [f, a, , z, h] = SILABA[k], { x, sr } = som(f), r = []; let T = sr / h, p = Math.round(a * sr + T * 2), W = Math.round(T * 2);
	let mx = 0; for (let i = p; i < p + T; i++) if (Math.abs(x[i]) > mx) { mx = Math.abs(x[i]); r[0] = i } p = r[0];
	while (p < z * sr) { let b = -9, l = Math.round(T); for (let q = Math.round(T * .86); q <= T * 1.16; q++) { let s = 0, g = 1e-9, e = 1e-9; for (let i = -W >> 1; i < W >> 1; i++) { const u = x[p + i], v = x[p + i + q]; s += u * v; g += v * v; e += u * u } s /= Math.sqrt(g * e); if (s > b) { b = s; l = q } } if (b > .5) T = T * .6 + l * .4; p += b > .5 ? l : Math.round(T); r.push(p) }
	return marcas[k] = { m: r, x, sr }
}
function canto({ letra, cents = [0], larg = .6, Rl = .07, vib = 1, form = 1 }) {
	letra = letra.split(' '); return (notas, N, rnd) => {
		const L = new Float32Array(N), R = new Float32Array(N);
		[...notas].sort((a, b) => a.s - b.s).forEach((nt, j) => { const k = letra[j % letra.length], { m, x, sr } = pulsos(k), [, , ini, fim] = SILABA[k]; let i1 = m.findIndex(v => v > ini * sr), i2 = m.length - 2; const esc = sr / SR;
			let nivel = 0; for (let i = m[i1]; i < m[i2]; i++) nivel += x[i] ** 2; nivel = .16 / Math.sqrt(nivel / (m[i2] - m[i1])); const o0 = Math.max(0, Math.round((nt.s - .02) * SR)), nb = Math.round((nt.dur + Rl + .08) * SR), tl = new Float32Array(nb), tr_ = new Float32Array(nb);
			cents.forEach((c, vz) => { const f = 440 * Math.pow(2, (nt.n - 69 + c / 100) / 12), pn = cents.length > 1 ? (vz / (cents.length - 1) * 2 - 1) * larg : 0, at = vz ? .006 + rnd() * .012 : 0; let t = 0; const dur = nt.dur + Rl;
				while (t < dur) { // anda na fonte em tempo real; no trecho firme vai e volta
					let alvo = m[0] + t * sr, i; if (alvo < m[i1]) { i = 0; while (m[i + 1] < alvo) i++ } else { const vao = m[i2] - m[i1], u = (alvo - m[i1]) % (2 * vao), pos = m[i1] + (u < vao ? u : 2 * vao - u); i = i1; while (i < i2 && m[i + 1] < pos) i++ }
					const T = m[i + 1] - m[i], h = Math.min(T, sr / 180), e = Math.min(1, t / .006) * (t < nt.dur ? 1 : Math.max(0, 1 - (t - nt.dur) / Rl)) * nivel * Math.pow(nt.v / 100, 1.2), o = Math.round((nt.s + at + t) * SR), n = Math.floor(h / esc / form);
					for (let q = -n; q <= n; q++) { const d = o + q - o0; if (d < 0 || d >= nb) continue; const y = m[i] + q * esc * form, y0 = Math.floor(y), s = (x[y0] + (x[y0 + 1] - x[y0]) * (y - y0)) * (.5 + .5 * Math.cos(Math.PI * q / n)) * e; tl[d] += s * (1 - pn) * .7; tr_[d] += s * (1 + pn) * .7 }
					const vb = vib && t > .22 ? 1 + .006 * vib * Math.sin(6.283 * 5.6 * t) : 1, sobe = 1 - .035 * Math.exp(-t / .018); t += 1 / (f * vb * sobe) } });
			let e = 0; const q1 = Math.min(nb, Math.round((nt.dur + .02) * SR)); for (let i = 0; i < q1; i++) e += tl[i] ** 2 + tr_[i] ** 2; const g = .2 * Math.pow(nt.v / 100, 1.2) / Math.sqrt(e / q1 / 2 + 1e-9); // toda sílaba com a mesma força
			for (let i = 0; i < nb && o0 + i < N; i++) { L[o0 + i] += tl[i] * g; R[o0 + i] += tr_[i] * g } }); return [L, R] }
}
// coro gritado: todas as vozes juntas, cada uma num canto, alinhadas pelo ataque
function coro(quais, quanto) {
	return (notas, N, rnd) => { const L = new Float32Array(N), R = new Float32Array(N); quais.forEach((f, j) => { const { x, sr } = som(f); let pk = 0; for (const v of x) pk = Math.max(pk, Math.abs(v)); let a = 0; while (Math.abs(x[a]) < pk * .12) a++; a = Math.max(0, a - Math.round(sr * .008)); const pn = quais.length > 1 ? j / (quais.length - 1) * 2 - 1 : 0;
		for (const nt of notas) { const o = Math.round((nt.s + rnd() * .012) * SR), n = Math.round(quanto * SR), g = .5 / pk * nt.v / 100; for (let i = 0; i < n && o + i < N; i++) { const y = a + i * sr / SR, y0 = Math.floor(y); if (y0 + 1 >= x.length) break; const s = (x[y0] + (x[y0 + 1] - x[y0]) * (y - y0)) * g * Math.min(1, i / 60, (n - i) / 1800); L[o + i] += s * (1 - pn * .7); R[o + i] += s * (1 + pn * .7) } } }); return [L, R] }
}
const TURMA = ['yoon', 'elia', 'nara', 'dami', 'theo'];

// bateria eletrônica seca, sintetizada aqui
function maquina({ punch = 1 } = {}) {
	const feitos = {}, faz = (n, rnd) => {
		const seg = { 36: .34, 38: .16, 39: .2, 37: .05, 42: .05, 46: .2 }[n], b = new Float32Array(Math.round(seg * SR)); let p = 0, l1 = 0, l2 = 0, h = 0;
		for (let i = 0; i < b.length; i++) {
			const t = i / SR, r = rnd() * 2 - 1; l1 += (r - l1) * .75; l2 += (r - l2) * .18; const agudo = r - l1, meio = l1 - l2;
			if (n === 36) { p += (46 + 170 * Math.exp(-t / .016) + 50 * Math.exp(-t / .06)) / SR; b[i] = Math.tanh((Math.sin(6.283 * p) * Math.exp(-t / .13) * 2.2 + meio * Math.exp(-t / .003) * .8) * punch) * Math.min(1, (seg - t) / .04) }
			if (n === 38) { p += (185 + 120 * Math.exp(-t / .01)) / SR; b[i] = Math.tanh(Math.sin(6.283 * p) * Math.exp(-t / .045) * 1.1 + meio * Math.exp(-t / .05) * 1.2 + agudo * Math.exp(-t / .03)) }
			if (n === 39) { const e = t < .024 ? Math.exp(-(t % .009) / .003) : Math.exp(-(t - .024) / .045); b[i] = Math.tanh(meio * e * 1.8) }
			if (n === 37) { p += 1750 / SR; b[i] = (Math.sin(6.283 * p) * .7 + meio * .8) * Math.exp(-t / .007) }
			if (n === 42 || n === 46) { h += (agudo - h) * .5; b[i] = (agudo - h * .6) * Math.exp(-t / (n === 42 ? .012 : .07)) }
		} return b };
	return (notas, N, rnd) => { const L = new Float32Array(N), R = new Float32Array(N); for (const x of notas) { const b = feitos[x.n] = feitos[x.n] || faz(x.n, rnd), o = Math.round(x.s * SR), g = Math.pow(x.v / 100, 1.5); for (let i = 0; i < b.length && o + i < N; i++) { L[o + i] += b[i] * g; R[o + i] += b[i] * g } } return [L, R] };
}
// baixo rosnado: serras desafinadas num filtro que abre a cada nota, distorcidas por cima de um grave limpo
function rosnado({ drive = 3, abre = 1800, cai = .11, fala = 0, sub = .9, desliza = .025 }) {
	return (notas, N) => { const L = new Float32Array(N), R = new Float32Array(N); let ant = 0;
		for (const x of [...notas].sort((a, b) => a.s - b.s)) { const f1 = 440 * Math.pow(2, (x.n - 69) / 12), f0 = ant || f1; ant = f1; const o = Math.round(x.s * SR), len = Math.round((x.dur + .03) * SR); let a = .1, b = .4, c = .7, ps = 0, l = 0, h = 0, l2 = 0, h2 = 0;
			for (let i = 0; i < len && o + i < N; i++) { const t = i / SR, f = f1 + (f0 - f1) * Math.exp(-t / desliza); a = (a + f * 2.012 / SR) % 1; b = (b + f * 1.99 / SR) % 1; c = (c + f * 4.01 / SR) % 1; ps += f / SR * (f1 < 38 ? 2 : 1);
				const e = Math.min(1, t / .003) * Math.min(1, (len - i) / (.03 * SR)) * x.v / 100, fc = 160 + abre * (x.v / 100) * (Math.exp(-t / cai) + fala * Math.pow(Math.sin(Math.PI * t * 4.6), 2)), w = 2 * Math.sin(Math.PI * Math.min(.15, fc / SR)), s = (a + b - 1) * .7 + (c - .5) * .5;
				h = s - l - .55 * (h2 = h2 + w * (s - l - .55 * h2)); l += w * h2; const d = Math.tanh((l * .8 + h2 * .9) * drive) * .6, g = Math.sin(6.283 * ps) * sub; L[o + i] += (d + g) * e; R[o + i] += (d + g) * e } } return [L, R] };
}
const varios = (m, id, comps, ns, v = 1) => comps.forEach(c => m.poe(c, ns, v));

// A: pesada. Grave rosnado de uma nota só, quase sem acorde, bateria seca, gancho falado
P.menu_a = () => {
	const m = new Musica('menu_a', { bpm: 134, comps: 32, escala: 'E F G A B C D', sala: .9, brilho: 6000, eco: .75, volta: .3, arFinal: 2.5 }), T = 4;
	const E8 = ac('Em | Em | Em | F | Em | Em | Em | F', T), B = ac('Cmaj7 | Cmaj7 | Am7 | F', T), I = recorta(E8, 0, 16);
	[[0, I], [4, E8], [12, B], [16, E8], [24, E8]].forEach(([c, x]) => m.acordes(c, x));
	const g1 = mel(`E4:16 E4:16 E5:8' -:8 E4:8 G4:8 E4:8' -:4 | E4:16 E4:16 E5:8' -:8 E4:8 B4:8 A4:8 G4:8' -:8 | E4:16 E4:16 E5:8' -:8 E4:8 G4:8 E4:8' D5:8 B4:8 | C5:8 C5:16 A4:16 F4:8' -:8 -:2`, T);
	const riff = mel(`E1:8.! E1:16 -:8 E1:16 E1:16 -:8 G1:8! E1:8 -:8 | E1:8.! E1:16 -:8 E1:16 E1:16 -:8 D2:16! B1:16 G1:8 E1:8 | E1:8.! E1:16 -:8 E1:16 E1:16 -:8 G1:8! E1:8 -:8 | F1:8.! F1:16 -:8 F1:16 F1:16 C2:8! F1:8 A1:16 G1:16 F1:8`, T);
	const LET = 'na na a o na e na na a o e na';
	const gan = m.pista('gancho', { syn: canto({ letra: LET, cents: [0, 7], larg: .15, form: 1.12, vib: 0, Rl: .03 }), g: 0, rev: .06, ec: .1, hum: 0, hp: 180, eq: [[3500, .8, 4]] }); gan.poe(0, g1, .9).poe(16, g1).poe(20, g1).poe(24, g1).poe(28, g1);
	m.pista('fino', { syn: canto({ letra: LET, cents: [-10, 10], larg: 1, form: 1.45, vib: 0, Rl: .03 }), g: -11, rev: .18, ec: .15, hum: 2, hp: 500 }).poe(20, tr(g1, 12)).poe(24, tr(g1, 12)).poe(28, tr(g1, 12));
	const ar = mel(`G5:2. E5:4 | D5:2 E5:2 | E5:2. C5:4 | A4:2 -:2`, T); m.pista('ar', { syn: canto({ letra: 'o a o o a', cents: [-7, 0, 8], larg: .8, vib: 1.2, Rl: .15 }), g: -2, rev: .45, ec: .2, hum: 4, hp: 250 }).poe(12, ar); m.pista('ar2', { syn: canto({ letra: 'o a', cents: [-9, 9], larg: 1, vib: 1.2, Rl: .2 }), g: -7, rev: .5, ec: .2, hum: 6, hp: 300 }).poe(24, mel(`B5:1 | A5:2 G5:2 | B5:2. D6:4 | C6:2 A5:2`, T), 1, 2);
	// falas e gritos, sempre nos buracos do gancho
	const fala = m.pista('fala', { syn: coro(['fala_yoon'], 2.1), livre: 1, reto: 1, g: -1, rev: .06, ec: .08, hum: 0, hp: 140 }); varios(fala, 0, [4, 8], solta(8, nota(0, 1, 60)));
	m.pista('fala2', { syn: coro(['fala_nara'], 2.1), livre: 1, reto: 1, g: -3, pan: .15, rev: .08, hum: 0, hp: 160 }).poe(6, solta(8, nota(0, 1, 60))).poe(10, solta(8, nota(0, 1, 60)));
	m.pista('sussurro', { syn: coro(['hora_yoon'], 1.9), livre: 1, reto: 1, g: -4, rev: .2, ec: .25, hum: 0, hp: 200 }).poe(14, solta(4, nota(0, 1, 60))).poe(5, solta(8, nota(1.5, 1, 60, 60)));
	const des = m.pista('desperta', { syn: coro(TURMA.map(x => 'desp_' + x + '_1'), 1), livre: 1, reto: 1, g: -3, rev: .12, hum: 0, hp: 160 }); varios(des, 0, [3, 15, 19, 27], solta(4, nota(2, 1, 60)));
	const hey = m.pista('hey', { syn: coro(TURMA.map(x => 'hey_' + x + '_1'), .22), livre: 1, reto: 1, g: -9, rev: .08, hum: 0, hp: 250 }); varios(hey, 0, [16, 18, 20, 22, 24, 26, 28, 30], solta(8, nota(3, .2, 60, 90), nota(7.5, .2, 60, 80))); m.pista('uh', { syn: coro(['uh_yoon'], .32), livre: 1, reto: 1, g: -9, pan: -.3, rev: .1, ec: .2, hum: 0, hp: 250 }).poe(4, solta(8, nota(7, .3, 60)), 1, 2).poe(23, solta(4, nota(3, .3, 60)));
	// grave e bateria
	const bx = m.pista('baixo', { syn: rosnado({ drive: 3.5, abre: 1500, cai: .09 }), g: -3, rev: 0, hum: 0, reto: 1, cede: .8 }); bx.poe(4, riff, .85).poe(8, riff, .9); m.pista('baixo2', { syn: rosnado({ drive: 5, abre: 2600, cai: .12, fala: .35 }), g: -1.5, rev: .02, hum: 0, reto: 1, cede: .9 }).poe(16, riff, 1, 4);
	m.pista('grave', { syn: rosnado({ drive: 1.2, abre: 200, cai: .3, sub: 1.2 }), g: -7, rev: 0, hum: 0, reto: 1 }).poe(12, solta(12, nota(0, 7.5, 36), nota(8, 3.5, 33)));
	const mq = () => maquina({ punch: 1.5 }); m.pista('bumbo', { syn: mq(), livre: 1, reto: 1, g: -3, hum: 0, rev: 0, puxa: 1 }).poe(4, bat({ bumbo: 'X.....x...X.....|X.....x...X..x..' }, 8, T)).poe(16, bat({ bumbo: 'X...X...X...X...|X...X...X...X..x|X...X...X...X...|X...X..x..x.....' }, 8, T)).poe(24, bat({ bumbo: 'X...X...X...X...|X...X...X...X..x|X...X...X...X...|X...X..x..x.x.x.' }, 8, T));
	m.pista('palma', { syn: mq(), livre: 1, reto: 1, g: -7, hum: 0, rev: .06 }).poe(0, bat({ palma: '........X.......' }, 3, T)).poe(4, bat({ palma: '........X.......|........X.....x.' }, 8, T)).poe(16, bat({ palma: '....X.......X...|....X.......X...|....X.......X...|....X.....X.XX..' }, 16, T));
	m.pista('chimbal', { syn: mq(), livre: 1, reto: 1, g: -13, pan: .1, hum: 0, rev: .02 }).poe(4, bat({ chi: 'x.x.x.x.x.xxx.x.|x.x.x.xxx.x.xxxx' }, 8, T)).poe(16, bat({ chi: 'x-oxx-oxx-oxx-ox', aberto: '..X...X...X...X.' }, 16, T)); m.pista('aro', { syn: mq(), livre: 1, reto: 1, g: -13, pan: -.35, hum: 0, rev: .1, ec: .15 }).poe(0, bat({ aro: '...x..x....x..x.' }, 12, T)).poe(24, bat({ aro: '...x..x....x..x.' }, 8, T));
	m.pista('rufo', { syn: mq(), livre: 1, reto: 1, g: -11, hum: 0, rev: .1 }).poe(14, bat({ caixa: 'x...x...x...x...|x.x.x.x.........' }, 2, T));
	// tempero coreano: gayageum cortado e escuro respondendo no último refrão
	m.pista('gayageum', { prog: 107, g: -7, pan: .3, rev: .12, ec: .2, liga: .5, lp: 4200, hum: 2, sat: 1.5 }).poe(24, mel(`-:2 -:8 B4:16 D5:16 E5:8 B4:8 | -:2 -:8 G4:16 A4:16 B4:4 | -:2 -:8 B4:16 D5:16 E5:8 G5:8 | -:2 F5:16 E5:16 C5:16 A4:16 F4:4`, T), 1, 2);
	m.pista('subida', { syn: sopro({ f0: 300, f1: 10000 }), livre: 1, reto: 1, g: -13, rev: .1 }).poe(12, solta(16, nota(4, 9.5, 60))).poe(23, solta(4, nota(0, 4, 60, 70))); m.pista('queda', { syn: sopro({ f0: 6000, f1: 200, forma: 'cai' }), livre: 1, reto: 1, g: -15, rev: .2 }).poe(16, solta(8, nota(0, 4, 60))).poe(24, solta(8, nota(0, 4, 60)));
	return m;
};

// B: leve. Batida Jersey club, acordes macios e voz doce no contratempo
P.menu_b = () => {
	const m = new Musica('menu_b', { bpm: 138, comps: 36, escala: 'D E F# G A B C#', sala: 1.4, brilho: 6500, eco: .75, volta: .34, arFinal: 2.5 }), T = 4;
	const R = ac('Gmaj7 | F#m7 | Bm7 | Em7:2 A:2 | Gmaj7 | F#m7 | Bm7 | Em7:2 A:2', T), A = R, B = ac('Em7 | F#m7 | Gmaj7 | A', T), I = recorta(R, 0, 16);
	[[0, I], [4, A], [12, B], [16, R], [24, I], [28, R]].forEach(([c, x]) => m.acordes(c, x));
	const g1 = mel(`-:8 F#5:8 F#5:8 D5:8 E5:8 F#5:4 D5:8 | -:8 C#5:8 E5:8 C#5:8 B4:8 A4:4. | -:8 D5:8 D5:8 B4:8 D5:8 F#5:4 A5:8 | G5:8 F#5:8 E5:4 -:8 E5:8 D5:8 C#5:8 | -:8 F#5:8 F#5:8 D5:8 E5:8 F#5:4 D5:8 | -:8 C#5:8 E5:8 A5:8 F#5:8 E5:4. | -:8 D5:8 D5:8 B4:8 D5:8 F#5:4 B5:8 | A5:8 F#5:8 E5:4 -:4 C#5:4`, T);
	const v1 = mel(`B4:8 D5:8 B4:8 A4:8' -:8 F#4:8 A4:4 | -:8 A4:16 A4:16 C#5:8 A4:8 F#4:4 -:4 | B4:8 D5:8 B4:8 A4:8' -:8 F#4:8 B4:4 | -:8 B4:16 B4:16 D5:8 B4:8 C#5:4 A4:4`, T), p1 = mel(`E5:4. D5:8 B4:4 D5:4 | C#5:4. E5:8 A4:2 | D5:4. F#5:8 B4:4 D5:4 | E5:2 -:2`, T);
	const LET = 'o na na a o na e na a o na o a na e o';
	m.pista('gancho', { syn: canto({ letra: LET, cents: [0, 6], larg: .3, form: 1.06, vib: .6, Rl: .06 }), g: 0, rev: .16, ec: .12, hum: 3, hp: 190, eq: [[4000, .8, 3]] }).poe(0, corta(g1, 0, 16), .9).poe(16, g1).poe(28, g1); m.pista('estrofe', { syn: canto({ letra: 'na na a o na e na', cents: [0], form: 1.03, vib: .4, Rl: .05 }), g: -1.5, rev: .08, ec: .08, hum: 3, hp: 170, eq: [[3500, .8, 3]] }).poe(4, v1).poe(8, v1).poe(12, p1);
	m.pista('segunda', { syn: canto({ letra: LET, cents: [-10, 10], larg: 1, form: 1.15, Rl: .08 }), g: -8, rev: .25, hum: 6, hp: 250 }).poe(12, segunda(p1, B)).poe(20, segunda(corta(g1, 16, 32), recorta(R, 16, 32))).poe(28, segunda(g1, R));
	m.pista('ar', { syn: canto({ letra: 'o', cents: [-13, -4, 5, 12], larg: 1, Rl: .3, vib: .8 }), g: -12, rev: .5, hum: 10, cede: .9, hp: 280 }).poe(0, pad(I, 59, 76)).poe(12, pad(B, 59, 76)).poe(16, pad(R, 59, 76)).poe(24, pad(I, 59, 76)).poe(28, pad(R, 59, 76));
	const macio = { onda: 'tri', vozes: 4, det: .09, larg: .9, corte: 900, abre: 1300, cai: .25, res: .7, A: .008, D: .5, S: .45, Rl: .14 }; m.pista('teclas', { syn: sint(macio), g: -6.5, rev: .18, hum: 2, cede: .8 }).poe(0, pad(I, 54, 73, 4)).poe(4, comp(A, 'x..x..x...x.....', 4, 54, 73, 4, .8)).poe(12, pad(B, 54, 73, 4)).poe(16, comp(R, 'X..x..X...x..x..', 4, 54, 73, 4, .9)).poe(24, pad(I, 54, 73, 4)).poe(28, comp(R, 'X..x..X...x..x..', 4, 54, 73, 4, .9));
	const gota = { onda: 'sin', vozes: 2, det: .05, larg: .8, corte: 3000, abre: 3000, cai: .05, A: .002, D: .07, S: .02, Rl: .05 }; m.pista('gotas', { syn: sint(gota), g: -12, pan: .25, rev: .2, ec: .3, hum: 1 }).poe(8, arp(recorta(A, 16, 32), '. 4 . 2 . . 5 .', .25, 66)).poe(16, arp(R, '. 4 . 2 5 . 3 .', .25, 66)).poe(28, arp(R, '. 4 6 2 5 . 3 .', .25, 66));
	m.pista('baixo', { syn: rosnado({ drive: 1.3, abre: 420, cai: .12, sub: 1.1, desliza: .04 }), g: -4, rev: 0, hum: 1, reto: 1, cede: .6 }).poe(4, grav(A, '1:4. 1:16 -:16 -:8 5:8 8:8 a:8', 31)).poe(12, grav(recorta(B, 0, 12), '1:1', 31)).poe(16, grav(R, '1:4 -:8 1:8 -:8 1:16 1:16 8:8 5:8', 31)).poe(28, grav(R, '1:4 -:8 1:8 -:8 1:16 1:16 8:8 5:8', 31));
	const mq = () => maquina({ punch: 1 }); m.pista('bumbo', { syn: mq(), livre: 1, reto: 1, g: -4, hum: 0, rev: 0, puxa: 1 }).poe(4, bat({ bumbo: 'X.........x.....|X.....x...x.....' }, 8, T)).poe(16, bat({ bumbo: 'X...X...X..X..X.' }, 8, T)).poe(27, bat({ bumbo: 'X..X..X.........' }, 1, T)).poe(28, bat({ bumbo: 'X...X...X..X..X.|X...X...X..X..X.|X...X...X..X..X.|X...X...X..X..xx' }, 8, T));
	m.pista('palma', { syn: mq(), livre: 1, reto: 1, g: -9, hum: 1, rev: .1 }).poe(4, bat({ palma: '....X.......X...' }, 8, T)).poe(16, bat({ palma: '....X.......X...' }, 8, T)).poe(28, bat({ palma: '....X.......X...|....X.......X..x' }, 8, T)); m.pista('aro', { syn: mq(), livre: 1, reto: 1, g: -11, pan: -.3, hum: 0, rev: .12, ec: .12 }).poe(0, bat({ aro: '....x.......x..x' }, 4, T)).poe(8, bat({ aro: '..x....x..x....x' }, 4, T)).poe(16, bat({ aro: '..x....x..x..x..' }, 8, T)).poe(24, bat({ aro: '....x.......x..x' }, 4, T)).poe(28, bat({ aro: '..x....x..x..x..' }, 8, T));
	m.pista('chimbal', { syn: mq(), livre: 1, reto: 1, g: -14, pan: .15, hum: 2, rev: .04 }).poe(4, bat({ chi: 'x-.xx-.xx-.xx.-x' }, 8, T)).poe(16, bat({ chi: 'x-xxx-xxx-xxx-xx', aberto: '..x...x...x...x.' }, 8, T)).poe(28, bat({ chi: 'x-xxx-xxx-xxx-xx', aberto: '..x...x...x...x.' }, 8, T)); m.pista('rufo', { syn: mq(), livre: 1, reto: 1, g: -13, hum: 0, rev: .1 }).poe(14, bat({ caixa: 'x...x...x...x...|x.x.xxxx........' }, 2, T));
	m.pista('vem', { syn: coro(['vem_dami'], .42), livre: 1, reto: 1, g: -4, rev: .1, ec: .15, hum: 0, hp: 180 }).poe(15, solta(4, nota(3, .4, 60))).poe(27, solta(4, nota(3, .4, 60))); m.pista('sussurro', { syn: coro(['hora_yoon'], 1.9), livre: 1, reto: 1, g: -5, rev: .2, ec: .2, hum: 0, hp: 200 }).poe(3, solta(4, nota(0, 1, 60))).poe(26, solta(4, nota(0, 1, 60)));
	const hey = m.pista('hey', { syn: coro(['hey_yoon_1', 'hey_dami_1', 'hey_nara_1'], .2), livre: 1, reto: 1, g: -13, rev: .1, hum: 0, hp: 300 }); varios(hey, 0, [16, 18, 20, 22, 28, 30, 32, 34], solta(8, nota(7.5, .2, 60)));
	m.pista('gayageum', { prog: 107, g: -9, pan: .35, rev: .25, ec: .2, lp: 6000, hum: 4 }).poe(24, mel(`-:2 F#5:8 D5:8 B4:8 D5:8 | -:2 E5:8 C#5:8 A4:8 C#5:8 | -:2 D5:8 B4:8 F#4:8 B4:8 | E5:4 -:4 -:2`, T)); m.pista('subida', { syn: sopro({ f0: 500, f1: 9000 }), livre: 1, reto: 1, g: -17, rev: .15 }).poe(14, solta(8, nota(0, 7, 60))).poe(26, solta(8, nota(0, 7, 60)));
	return m;
};
P.menu = P.menu_a;
P.menu.maquina = maquina; P.menu.rosnado = rosnado; P.menu.coro = coro; P.menu.canto = canto; P.menu.SILABA = SILABA;
