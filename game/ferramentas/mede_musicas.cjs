// Mede as músicas (sem precisar ouvir): pico, RMS, LUFS, espectro por faixa, emenda do laço, estéreo, densidade e notas fora do tom.
// node ferramentas/mede_musicas.cjs assets/audio/mus_*.wav        (também usado por gera_musicas.cjs)
const fs = require('fs'), path = require('path');
const dB = v => 20 * Math.log10(Math.max(v, 1e-9));
function le(f) {
	const d = fs.readFileSync(f); let o = 12, sr = 44100, ch = 2, bits = 16, fmt = 1;
	while (d.toString('latin1', o, o + 4) !== 'data') {
		if (d.toString('latin1', o, o + 4) === 'fmt ') { fmt = d.readUInt16LE(o + 8); ch = d.readUInt16LE(o + 10); sr = d.readUInt32LE(o + 12); bits = d.readUInt16LE(o + 22) }
		o += 8 + d.readUInt32LE(o + 4)
	}
	const by = bits / 8, n = Math.floor(Math.min(d.readUInt32LE(o + 4), d.length - o - 8) / by / ch), c = [new Float32Array(n), new Float32Array(n)]; o += 8;
	const flut = bits === 32 && (fmt === 3 || fmt === 65534);
	for (let i = 0; i < n; i++) for (let k = 0; k < 2; k++) { const p = o + (i * ch + Math.min(k, ch - 1)) * by; c[k][i] = flut ? d.readFloatLE(p) : bits === 16 ? d.readInt16LE(p) / 32768 : d.readInt32LE(p) / 2147483648 }
	return { sr, L: c[0], R: c[1], n };
}
function biq(b, c) { let x1 = 0, x2 = 0, y1 = 0, y2 = 0; const o = new Float32Array(b.length); for (let i = 0; i < b.length; i++) { const x = b[i], y = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; o[i] = y } return o }
// volume percebido (BS.1770, coeficientes em 48k aplicados em 44,1k: serve para comparar faixas entre si)
function lufs(L, R, sr) {
	const K = b => biq(biq(b, [1.53512486, -2.69169619, 1.19839281, -1.69065929, 0.73248077]), [1, -2, 1, -1.99004745, 0.99007225]);
	const a = K(L), b = K(R), w = Math.round(sr * .4), h = w >> 2, z = [];
	for (let i = 0; i + w <= a.length; i += h) { let s = 0; for (let j = i; j < i + w; j++) s += a[j] * a[j] + b[j] * b[j]; z.push(s / w) }
	const m = q => q.reduce((x, y) => x + y, 0) / Math.max(1, q.length), l = v => -0.691 + 10 * Math.log10(v + 1e-12);
	let g = z.filter(v => l(v) > -70); const r = l(m(g)) - 10; g = g.filter(v => l(v) > r); return l(m(g));
}
function fft(re, im) {
	const n = re.length; for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1)j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]];[im[i], im[j]] = [im[j], im[i]] } }
	for (let s = 2; s <= n; s <<= 1) { const a = -2 * Math.PI / s, h = s >> 1; for (let k = 0; k < h; k++) { const c = Math.cos(a * k), d = Math.sin(a * k); for (let i = k; i < n; i += s) { const p = i + h, x = re[p] * c - im[p] * d, y = re[p] * d + im[p] * c; re[p] = re[i] - x; im[p] = im[i] - y; re[i] += x; im[i] += y } } }
}
const FAIXAS = [['sub', 20, 60], ['grave', 60, 250], ['medgr', 250, 800], ['medio', 800, 2500], ['pres', 2500, 6000], ['agudo', 6000, 16000]];
function mede(L, R, sr) {
	const n = L.length; let p = 0, s = 0, sl = 0, sr2 = 0, lr = 0, dc = 0;
	for (let i = 0; i < n; i++) { const l = L[i], r = R[i]; p = Math.max(p, Math.abs(l), Math.abs(r)); s += l * l + r * r; sl += l * l; sr2 += r * r; lr += l * r; dc += l + r }
	const N = 16384, pot = new Float64Array(N / 2), croma = new Float64Array(12), hop = Math.max(N, Math.floor(n / 160)); let q = 0;
	for (let i = 0; i + N < n; i += hop) { const re = new Float64Array(N), im = new Float64Array(N); for (let j = 0; j < N; j++)re[j] = (L[i + j] + R[i + j]) * .5 * (.5 - .5 * Math.cos(2 * Math.PI * j / N)); fft(re, im); for (let j = 0; j < N / 2; j++)pot[j] += re[j] * re[j] + im[j] * im[j]; q++ }
	const hz = sr / N; let tot = 0, cen = 0; const fx = FAIXAS.map(() => 0);
	for (let j = 2; j < N / 2; j++) { const f = j * hz; tot += pot[j]; cen += pot[j] * f; FAIXAS.forEach((b, k) => { if (f >= b[1] && f < b[2]) fx[k] += pot[j] }); if (f > 100 && f < 2000 && pot[j] > pot[j - 1] && pot[j] > pot[j + 1]) croma[((Math.round(69 + 12 * Math.log2(f / 440)) % 12) + 12) % 12] += pot[j] }
	// emenda: salto na volta comparado com os saltos normais; e nível dos 50 ms antes/depois
	const d = []; for (let i = 1; i < n; i += 7)d.push(Math.abs(L[i] - L[i - 1])); d.sort((a, b) => a - b);
	const pul = Math.max(Math.abs(L[0] - L[n - 1]), Math.abs(R[0] - R[n - 1])), W = Math.round(sr * .05); let a1 = 0, a2 = 0; for (let i = 0; i < W; i++) { a1 += L[n - 1 - i] ** 2 + R[n - 1 - i] ** 2; a2 += L[i] ** 2 + R[i] ** 2 }
	// ataques por segundo: subidas de energia em janelas de 10 ms
	const w = Math.round(sr * .01), e = []; for (let i = 0; i + w <= n; i += w) { let t = 0; for (let j = 1; j < w; j++)t += Math.abs(L[i + j] - L[i + j - 1]) + Math.abs(R[i + j] - R[i + j - 1]); e.push(Math.log(t + 1e-3)) }
	let at = 0, ult = -9; for (let i = 3; i < e.length; i++) if (e[i] - (e[i - 1] + e[i - 2] + e[i - 3]) / 3 > .35 && i - ult > 6) { at++; ult = i }
	let mudo = 0; for (let i = 0; i + sr / 2 <= n; i += sr >> 1) { let t = 0; for (let j = 0; j < sr / 2; j++)t += L[i + j] ** 2; mudo = Math.max(mudo, -dB(Math.sqrt(t / sr * 2))) }
	return { seg: n / sr, pico: p, rms: dB(Math.sqrt(s / 2 / n)), lufs: lufs(L, R, sr), cen: cen / tot, fx: fx.map(v => 10 * Math.log10(v / tot + 1e-9)), corr: lr / Math.sqrt(sl * sr2), dc: dc / 2 / n, salto: pul, p99: d[Math.floor(d.length * .99)], salmax: d[d.length - 1], borda: 10 * Math.log10((a2 + 1e-9) / (a1 + 1e-9)), at: at / (n / sr), croma: Array.from(croma).map((v, _, a) => v / Math.max(...a)), menor: -mudo };
}
const NOTAS = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const linha = (nome, m) => `${nome.padEnd(13)} ${m.seg.toFixed(1)}s pico ${m.pico.toFixed(2)} rms ${m.rms.toFixed(1)} lufs ${m.lufs.toFixed(1)} centr ${m.cen.toFixed(0)}Hz [${m.fx.map(v => v.toFixed(0)).join(' ')}] corr ${m.corr.toFixed(2)} salto ${m.salto.toFixed(3)}/p99 ${m.p99.toFixed(3)} borda ${m.borda.toFixed(1)}dB atq/s ${m.at.toFixed(1)} trecho+baixo ${m.menor.toFixed(0)}dB croma ${m.croma.map((v, i) => [v, NOTAS[i]]).sort((a, b) => b[0] - a[0]).slice(0, 8).map(x => x[1] + (x[0] * 100).toFixed(0)).join(' ')}`;
module.exports = { le, mede, linha, lufs, fft, dB, NOTAS };
if (require.main === module) for (const f of process.argv.slice(2)) { const w = le(f); console.log(linha(path.basename(f, '.wav').replace('mus_', ''), mede(w.L, w.R, w.sr))) }
