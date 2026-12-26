// Partituras das músicas das arenas. Cada função devolve uma Musica pronta para gravar (veja gera_musicas.cjs).
// Níveis "g" são o volume percebido de cada pista; "poe(compasso, notas)" coloca um trecho no compasso.
const { Musica, mel, ac, em, tr, junta, corta, segunda, pad, comp, arp, grav, bat, sint, modal, sopro, BIGORNA } = require('./gera_musicas.cjs');
const P = module.exports = {};
const nota = (t, d, n, v = 95) => ({ t, d, n, v, m: '' }), solta = (fim, ...l) => Object.assign(l, { fim });

// Forja do Vulcão: mi menor pesado, bigorna no contratempo, taikos e metais graves
P.forja = () => {
	const m = new Musica('forja', { bpm: 104, comps: 28, escala: 'E F# G A B C D', sala: 2.1, brilho: 3800 }), T = 4;
	const A = ac('Em | Em | C | D | Em | Em | F | B7', T), B = ac('Am | Em | F | C | Am | Em | F | B7', T), I = ac('Em | Em | Em | D:2 B7:2', T);
	const ma = mel(`E4:4. B3:8 E4:4 F#4:4 | G4:2 F#4:4 E4:4 | C5:4. B4:8 G4:4 E4:4 | F#4:2. D4:4 | E4:4. B3:8 E4:4 G4:4 | B4:2 A4:4 G4:4 | A4:4. G4:8 F4:4 A4:4 | B4:2! D#4:4 F#4:4`, T);
	const mb = mel(`C5:4 E5:4. D5:8 C5:4 | B4:2. G4:4 | A4:4 C5:4. B4:8 A4:4 | G4:2. E4:4 | C5:4 E5:4. F#5:8 G5:4 | E5:2 D5:4 B4:4 | C5:4 A4:4 F4:4 A4:4 | B4:2 F#4:4 D#4:4`, T);
	[[0, I], [4, A], [12, B], [20, A]].forEach(([c, x]) => m.acordes(c, x));
	const trompa = m.pista('trompa', { prog: 60, g: -2, pan: -.15, rev: .35, expr: 1, hum: 9, eq: [[1800, 1, 3]] }), bone = m.pista('trombone', { prog: 57, g: -7, pan: .2, rev: .25, expr: .6, hum: 8 });
	trompa.poe(4, ma).poe(20, ma, 1.08); bone.poe(8, tr(corta(ma, 16, 32), -12)).poe(20, tr(ma, -12));
	const viol = m.pista('violinos', { prog: 48, g: -2.5, pan: -.2, rev: .35, expr: .8, hum: 10 }); viol.poe(12, mb).poe(12, segunda(mb, B), .8).poe(20, tr(segunda(ma, A, 1), 0), .7);
	const trmp = m.pista('trompete', { prog: 56, g: -6, pan: .3, rev: .35, expr: .7 }); trmp.poe(16, corta(mb, 16, 32)).poe(24, tr(corta(ma, 16, 32), 12), .85);
	const riff = cs => arp(cs, '0 0 2 0 0 3 0 2 0 0 2 0 3 2 1 2', .25, 40, .7, 84), celo = m.pista('celos', { ponta: 1, prog: 48, g: -9, pan: .25, rev: .15, liga: .7, hum: 5, eq: [[2500, 1, 4]] });
	celo.poe(0, riff(I)).poe(4, riff(A)).poe(12, arp(B, '0 2 3 2 4 3 2 3', .5, 45, .8)).poe(20, riff(A));
	const gt = m.pista('guitarra', { prog: 30, g: -12, pan: -.45, rev: .08, liga: .9, lp: 5200, hp: 90 }); const pw = (cs, p) => comp(quintas(cs), p, 4, 40, 55, 2, .75);
	gt.poe(2, pw(corta2(I, 8, 16), 'X..x..x.X..x..x.')).poe(12, pw(B, 'X.......x...x...')).poe(20, pw(A, 'X..x..x.X..x..x.')); const gt2 = m.pista('guitarra2', { prog: 29, g: -14, pan: .5, rev: .08, lp: 5000, hp: 90, hum: 11 }); gt2.poe(12, pw(B, 'X.......x...x...')).poe(20, pw(A, 'X..x..x.X..x..x.'));
	const bx = m.pista('baixo', { prog: 34, g: -8, rev: .03, sat: 1.2, liga: .85 }); bx.poe(0, grav(I, '1:8! 1:8 -:8 1:8 1:4 5:8 8:8', 28)).poe(4, grav(A, '1:8! 1:8 -:8 1:8 1:4 5:8 8:8 1:8! 1:8 -:8 1:8 1:8 8:8 5:8 a:8', 28)).poe(12, grav(B, '1:4! 1:8 5:8 8:4 5:4', 28)).poe(20, grav(A, '1:8! 1:8 -:8 1:8 1:4 5:8 a:8', 28));
	const coro = m.pista('coro', { prog: 52, g: -13, rev: .5, expr: .5, hum: 15 }); coro.poe(12, pad(B, 52, 71)).poe(20, pad(A, 52, 71));
	// bigorna: martelo principal agudo e resposta mais grave, como dois ferreiros
	const big = m.pista('bigorna', { syn: modal(BIGORNA, .16, .5), livre: 1, reto: 1, g: -8, pan: .28, rev: .4, hum: 4 }), b1 = solta(4, nota(1, .2, 83, 112), nota(2.5, .2, 83, 70), nota(3, .2, 83, 104)), b2 = solta(4, nota(1, .2, 83, 112), nota(1.75, .2, 78, 60), nota(3, .2, 83, 108), nota(3.5, .2, 78, 80), nota(3.75, .2, 83, 62));
	for (let c = 0; c < 28; c++) if (c < 12 || c >= 20) big.poe(c, c % 4 === 3 ? b2 : b1); else if (c % 2) big.poe(c, solta(4, nota(0, .2, 78, 100), nota(3, .2, 83, 75)));
	const taiko = m.pista('taiko', { prog: 116, g: -4, livre: 1, rev: .3, reto: 1, larg: 1.3 }), tk = s => solta(4, ...[...s.replace(/ /g, '')].map((c, i) => c === '.' ? 0 : nota(i / 4, .3, c === 'G' ? 36 : c === 'g' ? 38 : 50, { G: 118, g: 80, a: 74, A: 100 }[c])).filter(Boolean));
	taiko.poe(0, tk('G..g..g.G.g.AAgg'), .9, 4).poe(4, junta(tk('G.....g.G..g....'), tk('G.....g.G..g..aa')), 1, 4).poe(12, junta(tk('G...a.a.g...a.a.'), tk('G...a.a.g.a.aaAA')), 1, 4).poe(20, junta(tk('G..g..g.G.g...g.'), tk('G..g..g.G.g.AAaA')), 1, 4);
	const bb = m.pista('bumbo', { kit: 16, g: -6, rev: .06, hum: 3 }); bb.poe(4, bat({ bumbo: 'X.....x.X..x....' }, 8, T)).poe(12, bat({ bumbo: 'X.......X.x.....' }, 8, T)).poe(20, bat({ bumbo: 'X..x..x.X.x...x.' }, 8, T));
	const cx = m.pista('caixa', { kit: 16, g: -6, rev: .22, hum: 4, atras: 4 }); cx.poe(4, bat({ caixa: '....X.......X...|....X.......X..-|....X..-....X...|....X.......X.xx' }, 8, T)).poe(12, bat({ caixa: '........X.......|........X.......|........X.......|........X...xxXX' }, 8, T)).poe(20, bat({ caixa: '....X..-.-..X...|....X..-.-..X.-x' }, 8, T));
	const pr = m.pista('pratos', { kit: 16, g: -17, rev: .12, larg: 1.2 }); pr.poe(4, bat({ chi: 'x.o.x.o.x.o.x.o.' }, 8, T)).poe(12, bat({ conducao: 'x...o...x...o...' }, 8, T)).poe(20, bat({ aberto: 'x...x...x...x...' }, 8, T)); [4, 12, 16, 20, 24].forEach(c => pr.poe(c, bat({ ataque: 'X...............' }, 1, T)));
	m.pista('fole', { syn: sopro({ f0: 300, f1: 1400, q: .8, forma: 'meio' }), livre: 1, reto: 1, g: -21, rev: .3 }).poe(0, solta(8, nota(0, 3.6, 60), nota(4, 3.2, 60, 80)), 1, 14);
	m.pista('subida', { syn: sopro({ f0: 400, f1: 6000 }), livre: 1, reto: 1, g: -17, rev: .3 }).poe(3, solta(4, nota(0, 4, 60))).poe(19, solta(4, nota(0, 4, 60)));
	return m;
};
function corta2(cs, a, b) { return Object.assign(cs.filter(c => c.t >= a - 1e-6 && c.t < b - 1e-6).map(c => ({ ...c, t: c.t - a })), { fim: b - a }) }
const quintas = cs => Object.assign(cs.map(c => ({ ...c, pcs: [c.raiz, (c.raiz + c.q[2]) % 12], q: [0, 7] })), { fim: cs.fim });

// Academia das Coroas: valsa mágica em ré maior, celesta, harpa e orquestra
P.coroas = () => {
	const m = new Musica('coroas', { bpm: 152, tempos: 3, comps: 56, escala: 'D E F# G A B C#', sala: 2.6, brilho: 6500, eco: 1.5 }), T = 3;
	const A = ac('D | Bm | G | A | D | F#m | G | Gm | D | Bm | Em | A | Bb | C | D | A', T), B = ac('G | A | F#m | Bm | G | A | D | D7 | G | Gm | D/F# | Bm | Em | G | A | A7', T), C = ac('G | A | F#m | Bm | Bb | C | D | A7', T);
	const ma = mel(`A4:4 D5:4 F#5:4 | F#5:4. E5:8 D5:4 | B4:4 D5:4 G5:4 | E5:2. | F#5:4 E5:8 D5:8 A4:4 | C#5:2 A4:4 | B4:4 D5:4 G5:4 | Bb4:4 D5:4 G5:4 | F#5:4 A5:4. F#5:8 | D5:2 F#5:4 | E5:4 G5:4. E5:8 | C#5:2 E5:4 | D5:4 F5:4 Bb5:4 | G5:4. E5:8 C5:4 | D5:2. | -:4 A4:4 C#5:4`, T);
	const mb = mel(`G5:2. | A5:4 G5:4 E5:4 | F#5:2 C#5:4 | D5:2. | B4:4 D5:4 G5:4 | A5:2 E5:4 | F#5:2. | F#5:4 E5:4 D5:4 | B5:2. | Bb5:4 A5:4 G5:4 | A5:2 F#5:4 | D5:2. | E5:4 F#5:4 G5:4 | B5:2 G5:4 | A5:2. | G5:4 E5:4 C#5:4`, T), mc = mel(`B4:4 D5:4 G5:4 | A5:4. G5:8 E5:4 | F#5:2 A5:4 | D5:2. | F5:4 D5:4 Bb4:4 | E5:4 G5:4 C6:4 | A5:2. | -:4 E5:4 C#5:4`, T);
	[[0, A], [16, B], [32, A], [48, C]].forEach(([c, x]) => m.acordes(c, x));
	m.pista('celesta', { prog: 8, g: -4, pan: .15, rev: .35, ec: .15, hum: 6 }).poe(0, tr(ma, 12)).poe(32, tr(ma, 12)).poe(48, tr(mc, 12));
	m.pista('flauta', { prog: 73, g: -5, pan: -.2, rev: .35, expr: .8, vib: 50, hum: 9 }).poe(8, corta(ma, 24, 48)).poe(32, ma).poe(48, mc).poe(24, corta(segunda(mb, B, 1), 24, 48), .8);
	const vi = m.pista('violinos', { prog: 48, g: -4, pan: -.3, rev: .4, expr: 1, hum: 10, larg: 1.3 }); vi.poe(16, mb).poe(16, tr(mb, -12), .8).poe(32, segunda(ma, A), .75).poe(48, mc).poe(48, segunda(mc, C), .8);
	m.pista('trompas', { prog: 60, g: -10, pan: .25, rev: .4, expr: .7 }).poe(16, segunda(tr(mb, -12), B)).poe(32, pad(A, 50, 67), .9).poe(48, pad(C, 50, 67));
	const h = m.pista('harpa', { prog: 46, g: -9, pan: .35, rev: .35, hum: 5, larg: 1.3 }); h.poe(0, arp(A, '0 2 3 4 5 4', .5, 50, 1.8)).poe(16, arp(B, '0 2 4 5 4 2', .5, 43, 1.8)).poe(32, arp(A, '0 1 2 3 4 5 6 7 6 5 4 3', .25, 50, 1.8), .85).poe(48, arp(C, '0 2 3 4 5 4', .5, 50, 1.8));
	m.pista('pizz', { prog: 45, g: -9, pan: -.35, rev: .25, hum: 5 }).poe(0, comp(A, '.xx', 3, 57, 74, 3, .5)).poe(32, comp(A, '.xx', 3, 57, 74, 3, .5)).poe(48, comp(C, '.xx.xo', 3, 57, 74, 3, .5));
	m.pista('cama', { prog: 49, g: -14, rev: .4, expr: .4, hum: 20 }).poe(0, pad(A, 52, 72)).poe(16, pad(B, 52, 72)).poe(32, pad(A, 52, 72)).poe(48, pad(C, 52, 72));
	m.pista('coro', { prog: 52, g: -13, rev: .5, expr: .6, hum: 18 }).poe(24, pad(corta2(B, 24, 48), 60, 77)).poe(48, pad(C, 60, 77)).poe(40, pad(corta2(A, 24, 48), 60, 77), .8);
	const bx = m.pista('contrabaixo', { prog: 43, g: -9, rev: .15, hum: 7, eq: [[900, 1, 4]] }); bx.poe(0, grav(A, '1:2. 5:2.', 31)).poe(16, grav(B, '1:2 5:4 1:4 8:4 a:4', 31)).poe(32, grav(A, '1:2 5:4 1:2 a:4', 31)).poe(48, grav(C, '1:2 5:4 1:4 8:4 a:4', 31));
	m.pista('baixopizz', { prog: 32, g: -11, rev: .1 }).poe(0, grav(A, '1:4 -:2 1:4 -:4 a:4', 31)).poe(32, grav(A, '1:4 5:4 8:4', 31));
	const tm = m.pista('timpanos', { prog: 47, g: -9, rev: .3, hum: 5 }); [0, 8, 32, 40, 48].forEach(c => tm.poe(c, solta(3, nota(0, 1, 38, 105)))); tm.poe(15, mel('A2:8 A2:8 A2:8 A2:8 A2:8 A2:8')).poe(31, mel('A2:16 A2:16 A2:16 A2:16 A2:16 A2:16 A2:16 A2:16 A2:16! A2:16! A2:16! A2:16!')).poe(47, mel('A2:8 A2:8 A2:8 A2:8 A2:8! A2:8!')).poe(55, mel('A2:8 A2:8 A2:8! A2:8 A2:8! A2:8!'));
	const kt = m.pista('tambores', { kit: 48, g: -8.5, rev: .2, hum: 4 }); kt.poe(0, bat({ 36: 'X.....|x.....', 38: '..o.o.|..o.oo' }, 16, T), .8).poe(16, bat({ 36: 'X.....', 38: '..x.x.|..x.xx' }, 16, T)).poe(32, bat({ 36: 'X....x|x.....', 38: '..x.x.|..x-xx' }, 16, T)).poe(48, bat({ 36: 'X..x..', 38: '..X.X.|..X-xx' }, 8, T));
	const pr = m.pista('pratos', { kit: 48, g: -16, rev: .3 }); [0, 16, 24, 32, 40, 48].forEach(c => pr.poe(c, bat({ ataque: 'X.....' }, 1, T))); m.pista('guizo', { kit: 48, g: -20, pan: .3, rev: .2 }).poe(16, bat({ pandeiro: 'x-o-o-' }, 40, T));
	m.pista('brilho', { prog: 9, g: -15, pan: -.4, rev: .5, ec: .3 }).poe(6, arp(corta2(A, 18, 24), '0 1 2 3 4 5', .5, 74)).poe(14, arp(corta2(A, 42, 48), '5 4 3 2 1 0', .5, 74)).poe(30, arp(corta2(B, 42, 48), '0 1 2 3 4 5', .5, 74)).poe(38, arp(corta2(A, 18, 24), '0 1 2 3 4 5', .5, 74)).poe(52, arp(corta2(C, 12, 24), '0 1 2 3 4 5', .5, 74));
	return m;
};

// Canteiro do Feudo: marcha operária em sol, martelos, serrote, clarinete e fanfarra
P.obra = () => {
	const m = new Musica('obra', { bpm: 126, comps: 32, escala: 'G A B C D E F#', sala: 1.4, brilho: 5000 }), T = 4;
	const A = ac('G | F | C | G | G | F | Am:2 D:2 | G', T), B = ac('Em | C | G | D | Em | C | Am | D7', T);
	const ma = mel(`G4:8 B4:8' D5:4 B4:8 D5:8' G5:4 | F5:4. E5:8 D5:8 C5:8 A4:4' | C5:8 E5:8' G5:4 E5:8 C5:8 E5:4 | D5:2 B4:4' D5:4' | G4:8 B4:8' D5:4 B4:8 D5:8' G5:4 | A5:4. G5:8 F5:8 E5:8 C5:4' | E5:8 D5:8 C5:8 A4:8 D5:4' F#5:4' | G5:2 -:4 D5:4'`, T);
	const mb = mel(`B4:4. G4:8 E4:4 G4:4 | C5:4. B4:8 G4:4 E4:4 | D5:4. B4:8 G4:4 B4:4 | A4:2. F#4:4 | G4:4. B4:8 E5:4 D5:4 | C5:4. D5:8 E5:4 G5:4 | E5:4 C5:4 A4:4 C5:4 | D5:2 F#5:4 A4:4`, T);
	[[0, A], [8, A], [16, B], [24, A]].forEach(([c, x]) => m.acordes(c, x));
	m.pista('clarinete', { prog: 71, g: -3, pan: -.2, rev: .18, expr: .4, hum: 8, vib: 20 }).poe(0, ma).poe(24, tr(ma, 0)); m.pista('fagote', { prog: 70, g: -7, pan: .25, rev: .18, expr: .3, hum: 9 }).poe(0, tr(ma, -12)).poe(20, tr(corta(mb, 16, 32), -12)).poe(8, segunda(tr(ma, -12), A));
	m.pista('trompete', { prog: 56, g: -3, pan: .12, rev: .28, expr: .6, hum: 7 }).poe(8, ma).poe(24, ma); m.pista('trompete2', { prog: 56, g: -8, pan: .4, rev: .28, expr: .6, hum: 10 }).poe(8, segunda(ma, A)).poe(24, segunda(ma, A)); m.pista('flautim', { prog: 72, g: -9, pan: -.4, rev: .3, hum: 6 }).poe(24, tr(ma, 12)).poe(12, tr(corta(ma, 16, 32), 12), .8);
	m.pista('trompas', { prog: 60, g: -2, pan: -.1, rev: .35, expr: 1, hum: 10 }).poe(16, mb).poe(16, segunda(mb, B), .8); m.pista('violinos', { prog: 48, g: -8, pan: -.35, rev: .3, expr: .8 }).poe(20, tr(corta(mb, 16, 32), 12)).poe(24, pad(A, 62, 79), .8);
	m.pista('contracanto', { ponta: 1, prog: 48, g: -11, pan: .35, rev: .25, liga: .6 }).poe(16, arp(B, '0 1 2 3 2 1 2 1', .5, 55, .6));
	const tb = m.pista('tuba', { prog: 58, g: -7, rev: .12, liga: .6, hum: 7 }); tb.poe(0, grav(A, '1:4! 5-:4', 29), 1).poe(8, grav(A, '1:4! 5-:4 1:4 5:8 a:8', 29)).poe(16, grav(B, '1:2 5-:4 1:4', 29)).poe(24, grav(A, '1:4! 5-:4 1:4 5:8 a:8', 29)); m.pista('baixo', { prog: 33, g: -10, rev: .03 }).poe(8, grav(A, '1:4 5-:4 1:4 5:8 a:8', 28)).poe(16, grav(B, '1:4 1:8 5:8 8:4 5:4', 28)).poe(24, grav(A, '1:8 1:8 5:8 8:8', 28));
	m.pista('bandolim', { banco: 16, prog: 25, g: -11, pan: .45, rev: .15, liga: .5 }).poe(0, comp(A, '.x', 1, 60, 77, 3, .5), .95).poe(8, comp(A, '.x.x.xox', 4, 60, 77, 3, .5)).poe(24, comp(A, '.x.x.xox', 4, 60, 77, 3, .5)); m.pista('acordeao', { prog: 21, g: -13, pan: -.45, rev: .15 }).poe(0, comp(A, '..x...x.', 4, 57, 74, 3, .7)).poe(24, comp(A, '..x...x.', 4, 57, 74, 3, .7)).poe(16, pad(B, 55, 72), .8);
	// obra: martelo na madeira, martelo no ferro, serrote
	const mt = m.pista('martelo', { kit: 0, g: -10, pan: .3, rev: .18, hum: 5 }); mt.poe(0, bat({ blocog: 'x...X...x...X...|x...X...x..xX.x.', bloco: '..o...o...o...o.' }, 16, T)).poe(24, bat({ blocog: 'x...X...x...X...|x...X...x..xX.x.', bloco: '..o...o...o...oo' }, 8, T)).poe(20, bat({ blocog: '....X.......X...' }, 4, T));
	const fr = m.pista('ferro', { syn: modal(BIGORNA, .09, .7), livre: 1, reto: 1, g: -13, pan: -.35, rev: .25, hum: 4 }); for (let c = 0; c < 32; c++) if (c < 16 || c > 23) fr.poe(c, c % 4 === 3 ? solta(4, nota(2, .1, 86, 95), nota(2.5, .1, 86, 80), nota(3, .1, 91, 110)) : solta(4, nota(3, .1, 86, 90)));
	const sr = m.pista('serrote', { syn: sopro({ f0: 1600, f1: 3400, q: 2.2, forma: 'meio', trem: 38 }), livre: 1, reto: 1, g: -20, pan: .5, rev: .15 }); sr.poe(16, solta(4, nota(0, .9, 60), nota(1, .8, 60, 80), nota(2, .9, 60), nota(3, .8, 60, 80)), 1, 4).poe(4, solta(8, nota(4, .9, 60), nota(5, .8, 60, 80), nota(6, .9, 60)), 1, 2);
	const bb = m.pista('bumbo', { kit: 0, g: -7, rev: .06, hum: 3 }); bb.poe(0, bat({ bumbo: 'X.......X.......' }, 8, T)).poe(8, bat({ bumbo: 'X.....x.X.......' }, 8, T)).poe(16, bat({ bumbo: 'X.......X.....x.' }, 8, T)).poe(24, bat({ bumbo: 'X...X...X...X...' }, 8, T));
	const cx = m.pista('caixa', { kit: 48, g: -7, pan: -.05, rev: .15, hum: 4 }); cx.poe(0, bat({ caixa: '....x.oo....x...|....x.oo..o.x.oo' }, 8, T), .85).poe(8, bat({ caixa: '..-.X.oo..-.X.o.|..-.X.oo.ooxX.xx' }, 8, T)).poe(16, bat({ caixa: 'x-ox-ox-x-ox-oxx' }, 8, T), .8).poe(24, bat({ caixa: '..-.X.oo..-.X.o.|..-.X.oo.ooxXxXX' }, 8, T));
	const pr = m.pista('pratos', { kit: 0, g: -17, rev: .15 }); pr.poe(8, bat({ chi: 'x.o.x.o.x.o.x.o.' }, 8, T)).poe(24, bat({ aberto: '..x...x...x...x.' }, 8, T)); [8, 16, 20, 24, 28].forEach(c => pr.poe(c, bat({ ataque: 'X...............' }, 1, T), 1.05));
	return m;
};

// Trono Vazio: lento e enorme em dó menor, violoncelo só, coro, órgão e tambores que se ajoelham
P.sombras = () => {
	const m = new Musica('sombras', { bpm: 84, comps: 24, escala: 'C D Eb F G Ab Bb', sala: 3.6, brilho: 3200, eco: .75, volta: .4 }), T = 4;
	const A = ac('Cm | Ab | Fm | G | Cm | Ab | Db | G7', T), B = ac('Fm | Cm | Ab | Eb | Fm | Cm/Eb | Ddim | G', T);
	const ma = mel(`G3:2 Eb4:4. D4:8 | C4:2. Eb4:4 | F4:4. Eb4:8 C4:4 Ab3:4 | B3:2 G3:4 D4:4 | Eb4:2 G4:4. F4:8 | Eb4:2 C4:4 Eb4:4 | F4:4. Ab4:8 F4:4 Db4:4 | D4:2 B3:2`, T), mb = mel(`C5:2. Ab4:4 | G4:2 C5:4 Eb5:4 | C5:2 Ab4:4 C5:4 | Bb4:2. G4:4 | Ab4:4 C5:4 F5:4. Eb5:8 | G5:2 Eb5:4 C5:4 | D5:2 F5:4 Ab4:4 | G4:2 B4:4 D5:4`, T);
	[[0, A], [8, B], [16, A]].forEach(([c, x]) => m.acordes(c, x));
	m.pista('violoncelo', { prog: 42, g: -2, pan: -.1, rev: .4, expr: 1, vib: 55, hum: 14, liga: 1, eq: [[1500, .8, 3]] }).poe(0, ma).poe(16, ma, .95); m.pista('trompas', { prog: 60, g: -5, pan: .25, rev: .45, expr: .8 }).poe(16, ma).poe(12, tr(corta(mb, 16, 32), -12), .9);
	m.pista('corosolo', { prog: 52, g: -3, rev: .5, expr: .9, hum: 16, larg: 1.3 }).poe(8, mb).poe(8, segunda(mb, B), .8).poe(16, tr(ma, 12)); m.pista('coro', { prog: 53, g: -13, rev: .55, expr: .5, hum: 22 }).poe(0, pad(A, 48, 67)).poe(8, pad(B, 53, 70)).poe(16, pad(A, 53, 70));
	m.pista('orgao', { prog: 19, g: -9, pan: .1, rev: .45, hum: 6 }).poe(16, pad(A, 48, 72, 4)).poe(16, grav(A, '1:1', 36)).poe(12, pad(corta2(B, 16, 32), 48, 67), .8);
	m.pista('violinos', { prog: 48, g: -8, pan: -.35, rev: .4, expr: .9 }).poe(16, segunda(tr(ma, 12), A, 1)).poe(8, arp(B, '3 2 1 2', 1, 60, 1), .7);
	const ost = m.pista('ostinato', { ponta: 1, prog: 48, g: -10, pan: .35, rev: .2, liga: .6, hum: 6, eq: [[2200, 1, 4]] }); ost.poe(4, arp(corta2(A, 16, 32), '0 0 2 0 1 0 2 0', .25, 48, .6), .75).poe(8, arp(B, '0 2 3 2 4 2 3 2', .25, 48, .6), .9).poe(16, arp(A, '0 0 2 0 3 0 2 1', .25, 48, .6));
	m.pista('sub', { syn: sint({ onda: 'saw', vozes: 3, det: .12, larg: .3, corte: 160, abre: 500, cai: .6, res: 1, A: .02, D: .8, S: .7, Rl: .25, sub: .8 }), g: -10, rev: .05, cede: .6 }).poe(0, grav(A, '1:2. 1:4', 28)).poe(8, grav(B, '1:4. 1:8 1:4 5-:4', 28)).poe(16, grav(A, '1:4. 1:8 1:4 1:8 a:8', 28));
	m.pista('contrabaixo', { prog: 43, g: -11, rev: .2, expr: .4 }).poe(0, grav(A, '1:1', 28)).poe(8, grav(B, '1:1', 28)).poe(16, grav(A, '1:2 1:2', 28));
	m.pista('sinos', { prog: 14, g: -12, pan: .3, rev: .6, ec: .2 }).poe(0, solta(16, nota(0, 4, 60), nota(12, 4, 67, 70)), 1, 6);
	m.pista('vidro', { prog: 92, g: -17, pan: -.4, rev: .6, ec: .4, larg: 1.4 }).poe(0, arp(A, '. 3 . 4 . 5 . 4', 1, 60, 1.5)).poe(8, arp(B, '. 3 . 4 . 5 . 4', 1, 60, 1.5));
	const bb = m.pista('bumbo', { kit: 48, g: -5, rev: .35, hum: 4, puxa: 1 }); bb.poe(0, bat({ 36: 'X.....x.........|X.....x.....x...' }, 8, T)).poe(8, bat({ 36: 'X.....x...x.....|X.....x...x..xx.' }, 8, T)).poe(16, bat({ 36: 'X..x..x...x.....|X..x..x...x..xxx' }, 8, T));
	const tk = m.pista('taiko', { prog: 116, livre: 1, reto: 1, g: -6, rev: .4, larg: 1.3 }), g = (...l) => solta(4, ...l.map(([t, n, v]) => nota(t, .4, n, v))); tk.poe(3, g([2.5, 48, 70], [2.75, 48, 80], [3, 45, 95], [3.5, 41, 110])).poe(7, g([2, 50, 80], [2.25, 50, 85], [2.5, 48, 90], [2.75, 48, 95], [3, 45, 105], [3.25, 45, 105], [3.5, 41, 115], [3.75, 41, 115])).poe(8, junta(g([0, 36, 110], [1.5, 38, 80], [2, 41, 95], [3.5, 45, 75]), g([0, 36, 110], [1.5, 38, 80], [2, 41, 95], [3, 45, 85], [3.5, 48, 95])), 1, 4).poe(16, junta(g([0, 36, 118], [.75, 38, 85], [1.5, 38, 90], [2, 41, 105], [3, 41, 90], [3.5, 45, 85]), g([0, 36, 118], [.75, 38, 85], [1.5, 38, 90], [2, 41, 105], [3, 45, 95], [3.25, 45, 95], [3.5, 48, 105], [3.75, 48, 110])), 1, 4);
	m.pista('caixa', { kit: 16, g: -7, rev: .4, hum: 5, atras: 6 }).poe(4, bat({ caixa: '........X.......' }, 4, T), .85).poe(8, bat({ caixa: '........X.......|........X......-|........X.......|........X.....xx' }, 8, T)).poe(16, bat({ caixa: '........X.......|........X..-..xx' }, 8, T));
	m.pista('chimbal', { kit: 25, g: -20, pan: .2, rev: .15 }).poe(8, bat({ chi: 'x.o.x.oox.o.x-x-' }, 8, T)).poe(16, bat({ chi: 'x-o-x-ooxoo-x-xx' }, 8, T)); const pr = m.pista('pratos', { kit: 48, g: -15, rev: .4 }); [0, 8, 12, 16, 20].forEach(c => pr.poe(c, bat({ ataque: 'X...............' }, 1, T)));
	const sb = m.pista('subida', { syn: sopro({ f0: 200, f1: 5000 }), livre: 1, reto: 1, g: -17, rev: .4 }); sb.poe(7, solta(4, nota(0, 4, 60))).poe(15, solta(4, nota(0, 4, 60)));
	return m;
};

// Telhado dos Gatos: jazz de telhado, clarinete na ponta das patas, pizzicato e trompete com surdina
P.telhado = () => {
	const m = new Musica('telhado', { bpm: 138, comps: 36, escala: 'F G A Bb C D E', balanco: .14, sala: 1.1, brilho: 5200 }), T = 4;
	const A = ac('F6 | D7 | Gm7 | C7 | F6 | D7 | Gm7:2 C7:2 | F6', T), B = ac('Bb6 | Bdim7 | F/C | D7 | G7 | G7 | C7 | C7', T), C = ac('F6:2 D7:2 | Gm7:2 C7:2 | F6:2 D7:2 | Gm7:2 C7:2', T);
	const ma = mel(`C5:4' B4:8 C5:8 A4:4' -:4 | F#4:8 A4:8 C5:4 D5:4' -:4 | Bb4:4' A4:8 Bb4:8 G4:4' D5:4 | E5:8 D5:8 C5:8 Bb4:8 G4:4' -:4 | C5:4' B4:8 C5:8 F5:4' -:4 | A5:8 F#5:8 D5:8 C5:8 A4:4' -:4 | Bb4:8 D5:8 G5:4 E5:8 D5:8 Bb4:4 | A4:4 F4:4' -:2`, T);
	const mb = mel(`D5:4.~ F5:8 G5:4 F5:4 | F5:4~ D5:4 B4:4 D5:4 | C5:2 A4:4 C5:4 | F#5:4.~ E5:8 D5:4 A4:4 | B4:4 D5:4 F5:4. D5:8 | G5:2~ F5:4 D5:4 | E5:4 C5:4 G4:4 Bb4:4 | C5:8' C5:8' C5:4' -:2`, T), mc = mel(`A5:8 F5:8 D5:8 C5:8 D5:8 F#5:8 A5:4' | G5:8 F5:8 D5:8 Bb4:8 C5:4' E5:4' | F5:4' C5:8 A4:8 F#4:8 A4:8 C5:4' | Bb4:8 D5:8 F5:4 E5:4' C5:4'`, T);
	for (const [c, x] of [[0, A], [8, A], [16, B], [24, A], [32, C]]) m.acordes(c, x);
	const cl = m.pista('clarinete', { prog: 71, g: -2, pan: -.15, rev: .18, expr: .35, vib: 25, hum: 10, atras: 6 }); cl.poe(0, ma).poe(8, ma).poe(24, ma).poe(32, mc); m.pista('xilofone', { prog: 13, g: -9, pan: .35, rev: .2, hum: 6 }).poe(8, tr(ma, 12)).poe(24, tr(ma, 12)).poe(32, corta(tr(mc, 12), 0, 16));
	m.pista('pizz', { prog: 45, g: -7, pan: -.35, rev: .2, hum: 7 }).poe(0, tr(ma, -12)).poe(8, segunda(ma, A)).poe(16, comp(B, 'x.x.x.x.', 4, 58, 74, 3, .4), .75).poe(24, segunda(ma, A)).poe(32, segunda(mc, C));
	m.pista('surdina', { prog: 59, g: 0, pan: .15, rev: .22, expr: .6, vib: 60, hum: 14, atras: 12 }).poe(16, mb).poe(28, tr(segunda(corta(ma, 16, 32), corta2(A, 16, 32), 1), 0), .7);
	m.pista('sax', { prog: 66, g: -10, pan: .3, rev: .2, expr: .5, hum: 12 }).poe(16, segunda(mb, B), .9).poe(24, tr(segunda(ma, A), 0), .8); m.pista('trombone', { prog: 57, g: -10, pan: .4, rev: .2, liga: .8 }).poe(16, tr(comp(B, '......xX........', 4, 50, 65, 3, .5), 0)).poe(32, comp(C, 'X..x....X..x....', 4, 50, 65, 3, .4));
	const an = m.pista('baixo', { prog: 32, g: -6, rev: .06, hum: 8, eq: [[800, 1, 3]] }); an.poe(0, grav(A, '1:4 -:4 5-:4 -:8 a:8', 29)).poe(8, grav(A, '1:4 3:4 5:4 a:4', 29)).poe(16, grav(corta2(B, 0, 28), '1:4 3:4 5:4 a:4', 29)).poe(23, grav(corta2(B, 28, 32), "1:8' 1:8' 1:4' -:2", 29)).poe(24, grav(A, '1:4 3:4 5:4 a:4', 29)).poe(32, grav(C, '1:4 a:4', 29));
	m.pista('piano', { prog: 0, g: -11, pan: .2, rev: .12, hum: 9 }).poe(8, comp(A, '.. .x .. o. .. .x x. ..', 4, 53, 70, 3, .35)).poe(16, comp(corta2(B, 0, 28), 'x....x..', 4, 53, 70, 4, .5)).poe(24, comp(A, '...x..o....xx...', 4, 53, 70, 3, .35)).poe(32, comp(C, 'x..x....x..x....', 4, 53, 70, 4, .4));
	const kt = m.pista('escovinha', { kit: 40, g: -8.5, rev: .1, hum: 6, larg: 1.1 }); kt.poe(0, bat({ pedal: '..x...x.', 37: '......x.|......xo' }, 8, T)).poe(8, bat({ conducao: 'x.xxx.xo', pedal: '..x...x.', caixa: '..x...x.|..x..-x-' }, 8, T)).poe(16, bat({ conducao: 'x.xxx.xx', pedal: '..x...x.', caixa: '..x..-x.' }, 7, T)).poe(23, bat({ caixa: 'XxX..xXX' }, 1, T)).poe(24, bat({ conducao: 'x.xxx.xo', pedal: '..x...x.', caixa: '..X..-X-|..X.-.Xx' }, 8, T)).poe(32, bat({ conducao: 'x.xxx.xx', caixa: '..X..xX.|.xX.xxXX' }, 4, T));
	m.pista('bumbo', { kit: 32, g: -10.5, rev: .05 }).poe(8, bat({ bumbo: 'x...x...|x...x..o' }, 15, T)).poe(24, bat({ bumbo: 'x...x...|x..xx..o' }, 12, T)); const pr = m.pista('pratos', { kit: 32, g: -16, rev: .2 }); [8, 16, 24, 32].forEach(c => pr.poe(c, bat({ ataque: 'X.......' }, 1, T)));
	m.pista('blocos', { kit: 0, g: -13, pan: -.45, rev: .15 }).poe(0, bat({ bloco: 'x..x....|x..x..o.', blocog: '....x.x.' }, 8, T)).poe(32, bat({ bloco: 'x.xx.xx.', }, 4, T));
	// a trovoada de estimação: rolo de tímpano e um trovão ao longe antes da volta do tema
	m.pista('timpano', { prog: 47, g: -12, rev: .3, reto: 1 }).poe(22, Object.assign(Array.from({ length: 16 }, (_, i) => nota(i / 4, .3, 36, 50 + i * 3.5)), { fim: 4 })); m.pista('trovao', { banco: 2, prog: 122, livre: 1, g: -15, rev: .3 }).poe(23, solta(4, nota(2, 3, 60, 100)));
	return m;
};

// Condomínio das Raízes: bossa de elevador que aos poucos cria raiz
P.condominio = () => {
	const m = new Musica('condominio', { bpm: 126, comps: 32, escala: 'A B C D E F G', sala: 1.5, brilho: 4800, eco: .75 }), T = 4;
	const A = ac('Am7 | Am7 | D9 | D9 | Dm7 | G7 | Cmaj7 | E7', T), B = ac('Fmaj7 | E7 | Am7 | Gm7:2 C7:2 | Fmaj7 | Bm7b5 | E7 | E7', T);
	const ma = mel(`E5:4. C5:8 A4:4 B4:8 C5:8 | E5:4. D5:8 C5:4 G4:4 | F#4:4. A4:8 C5:4 D5:8 E5:8 | D5:2. -:4 | F5:4. D5:8 A4:4 C5:4 | B4:4. D5:8 F5:4 E5:8 D5:8 | E5:2 G5:4 E5:4 | G#4:4 B4:4 D5:4 E5:4`, T), mb = mel(`A4:4 C5:4 E5:4. C5:8 | D5:4. B4:8 G#4:4 B4:4 | C5:2 E5:4 A5:4 | G5:4 F5:4 E5:4 Bb4:4 | A4:4 C5:4 E5:4. G5:8 | F5:4. D5:8 B4:4 A4:4 | G#4:4 B4:4 E5:4 D5:4 | E5:2. -:4`, T);
	[[0, A], [8, A], [16, B], [24, A]].forEach(([c, x]) => m.acordes(c, x));
	m.pista('vibrafone', { prog: 11, g: -3, pan: .15, rev: .25, ec: .12, hum: 9, atras: 8 }).poe(0, ma).poe(24, ma).poe(16, segunda(mb, B), .75); m.pista('flauta', { prog: 73, g: -4, pan: -.2, rev: .28, expr: .7, vib: 45, hum: 12, atras: 6 }).poe(8, ma).poe(24, tr(ma, 0), .9).poe(12, segunda(corta(ma, 16, 32), corta2(A, 16, 32), 1), .7);
	m.pista('clarinetebaixo', { prog: 71, g: -2.5, pan: -.05, rev: .3, expr: .8, vib: 30, hum: 12 }).poe(16, mb).poe(16, tr(mb, -12), .7);
	m.pista('violao', { prog: 24, g: -8, pan: -.4, rev: .14, hum: 7 }).poe(0, comp(A, 'x..x..x...x..x..', 4, 52, 69, 4, .6)).poe(8, comp(A, 'x..x..x...x..x..', 4, 52, 69, 4, .6)).poe(16, comp(B, 'x..x..x...x..x..', 4, 52, 69, 4, .6)).poe(24, comp(A, 'x..x..x...x..x..', 4, 52, 69, 4, .6));
	m.pista('piano', { prog: 4, banco: 8, g: -11, pan: .4, rev: .2, hum: 9 }).poe(8, comp(A, '..x...x....x....', 4, 57, 74, 4, .8)).poe(16, pad(B, 55, 72, 4), .9).poe(24, comp(A, '..x...x....x..x.', 4, 57, 74, 4, .8));
	m.pista('baixo', { prog: 32, g: -6, rev: .05, hum: 7, eq: [[800, 1, 3]] }).poe(0, grav(A, '1:4. 5:8 5:4. 1:8', 28)).poe(8, grav(A, '1:4. 5:8 5:4. 1:8 1:4. 5:8 8:4 a:4', 28)).poe(16, grav(B, '1:4. 5:8 5:4. a:8', 28)).poe(24, grav(A, '1:4. 5:8 8:4 5:8 a:8', 28));
	// raízes: marimba grave subindo por baixo, tremolo de cordas e madeira rangendo
	m.pista('raizes', { prog: 12, g: -10, pan: .3, rev: .25, hum: 5 }).poe(8, arp(A, '0 2 3 . 1 2 . 4', .5, 45, .9), .7).poe(16, arp(B, '0 1 2 3 4 3 2 1', .25, 45, .9)).poe(24, arp(A, '0 2 3 1 . 2 4 2', .5, 45, .9), .9);
	m.pista('tremolo', { prog: 44, g: -13, pan: -.3, rev: .4, expr: .9 }).poe(16, pad(B, 57, 76)); m.pista('cordas', { prog: 49, g: -13, rev: .4, expr: .7, larg: 1.3 }).poe(24, pad(A, 57, 76)).poe(12, pad(corta2(A, 16, 32), 57, 76), .8);
	m.pista('range', { syn: modal([[1, .6, .5], [1.31, .5, .4], [1.87, .4, .3], [2.6, .25, .2]], .05, .9), livre: 1, reto: 1, g: -17, pan: -.5, rev: .35, hum: 12 }).poe(16, solta(16, ...[0, .11, .2, .28, .35, .41, .46, .5, .54].map((t, i) => nota(6 + t * 1.5, .1, 50 + i, 60 + i * 5)), ...[0, .09, .17, .24, .3, .35].map((t, i) => nota(14 + t * 1.6, .1, 56 - i, 80 - i * 6))), 1, 2);
	m.pista('ding', { prog: 98, banco: 11, g: -13, pan: .3, rev: .4, ec: .25 }).poe(0, mel('E6:4 C6:2.')).poe(8, mel('E6:4 C6:2.')).poe(24, mel('E6:4 C6:2.')).poe(15, mel('-:2 G#5:4 E5:4')).poe(31, mel('-:2 G#5:4 E5:4'));
	const kt = m.pista('bateria', { kit: 32, g: -8, rev: .08, hum: 5 }); kt.poe(0, bat({ bumbo: 'x..xx..xx..xx..x', aro: 'x..x..x...x..x..' }, 8, T), .9).poe(8, bat({ bumbo: 'X..xx..xX..xx..x', aro: 'X..x..x...X..x..' }, 8, T)).poe(16, bat({ bumbo: 'X..x..x.X..x..x.', caixa: '....x..-.-..x...|....x..-.-..x.xx' }, 8, T)).poe(24, bat({ bumbo: 'X..xx..xX..xx..x', aro: 'X..x..x...X..x..', caixa: '............-...|............x.ox' }, 8, T));
	m.pista('pratos', { kit: 32, g: -17, pan: .1, rev: .08 }).poe(0, bat({ chi: 'x-o-x-o-x-o-x-o-' }, 16, T)).poe(16, bat({ conducao: 'x.o.x.oox.o.x.oo' }, 8, T)).poe(24, bat({ conducao: 'x.o.x.oox.o.x.oo' }, 8, T)); m.pista('percussao', { kit: 0, g: -13, pan: -.3, rev: .15, larg: 1.3 }).poe(8, bat({ congaa: '..x...........xx', congam: '......o...o.....', shaker: 'x-ox-ox-x-ox-ox-' }, 24, T));
	const pr = m.pista('ataques', { kit: 0, g: -17, rev: .25 }); [8, 16, 24].forEach(c => pr.poe(c, bat({ ataque: 'x...............' }, 1, T)));
	return m;
};
Object.assign(P, require('./partituras2.cjs'));
Object.assign(P, require('./partituras5.cjs')); // tema do menu (usa os instrumentos de partituras3 e 4)
