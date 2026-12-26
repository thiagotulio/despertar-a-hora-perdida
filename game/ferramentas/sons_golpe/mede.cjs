// Mede sons: node mede.cjs <pasta> [nomes...]. Mostra duracao, pico, RMS dos 50 ms mais fortes, inicio, fim, faixas (%) e saliencia tonal.
const fs = require("fs"), path = require("path")
const PASTA = process.argv[2]
const NOMES = process.argv.slice(3).length ? process.argv.slice(3) : ["slash","slash_1","slash_2","slash_3","slash_hit","slash_hit_1","slash_hit_2","slash_hit_3","jump","magic","beam","boom","burst","shadow","meter_full","system","perfect","gong","ko","choque"]
function le(arq) {
	const b = fs.readFileSync(arq); let p = 12, f = {}, d = null
	while (p + 8 <= b.length) {
		const id = b.toString("ascii", p, p + 4), t = b.readUInt32LE(p + 4)
		if (id === "fmt ") f = { fmt: b.readUInt16LE(p + 8), ch: b.readUInt16LE(p + 10), sr: b.readUInt32LE(p + 12), bits: b.readUInt16LE(p + 22) }
		if (id === "data") d = b.subarray(p + 8, p + 8 + t)
		p += 8 + t + (t & 1)
	}
	const by = f.bits / 8, n = Math.floor(d.length / by / f.ch), x = new Float64Array(n)
	for (let i = 0; i < n; i++) for (let c = 0; c < f.ch; c++) x[i] += (by === 2 ? d.readInt16LE((i * f.ch + c) * by) / 32768 : (d[(i * f.ch + c)] - 128) / 128) / f.ch
	return { x, ...f }
}
function fft(re, im) {
	const n = re.length
	for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { let t = re[i]; re[i] = re[j]; re[j] = t } }
	for (let L = 2; L <= n; L <<= 1) for (let i = 0; i < n; i += L) for (let k = 0; k < L / 2; k++) {
		const a = -2 * Math.PI * k / L, c = Math.cos(a), s = Math.sin(a), u = i + k, v = u + L / 2
		const r = re[v] * c - im[v] * s, q = re[v] * s + im[v] * c
		re[v] = re[u] - r; im[v] = im[u] - q; re[u] += r; im[u] += q
	}
}
const db = v => (20 * Math.log10(v + 1e-9)).toFixed(1)
console.log("nome          taxa  dur   pico  rms50  t_forte ini50ms fim   | <120 120-400 400-1k 1-3k 3-7k >7k % | centroide | tons (Hz: dB acima da vizinhanca)")
for (const nome of NOMES) {
	const a = path.join(PASTA, nome + ".wav"); if (!fs.existsSync(a)) continue
	const { x, sr } = le(a), J = Math.round(sr * 0.05); let pico = 0, s = 0, m = 0, em = 0
	for (let i = 0; i < x.length; i++) { pico = Math.max(pico, Math.abs(x[i])); s += x[i] ** 2; if (i >= J) s -= x[i - J] ** 2; if (s > m) { m = s; em = i } }
	const i50 = Math.sqrt(x.slice(0, J).reduce((p, v) => p + v * v, 0) / J)
	// espectro medio
	const N = sr > 30000 ? 8192 : 4096, P = new Float64Array(N / 2)
	for (let o = 0; o < Math.max(1, x.length - N / 2); o += N / 4) {
		const re = new Float64Array(N), im = new Float64Array(N)
		for (let i = 0; i < N; i++) re[i] = (x[o + i] || 0) * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / N))
		fft(re, im); for (let k = 0; k < N / 2; k++) P[k] += re[k] ** 2 + im[k] ** 2
	}
	const lim = [0, 120, 400, 1000, 3000, 7000, 1e9], fx = [0, 0, 0, 0, 0, 0]; let tot = 0, ce = 0
	for (let k = 1; k < N / 2; k++) { const f = k * sr / N; tot += P[k]; ce += f * P[k]; fx[lim.findIndex((l, i) => f >= l && f < lim[i + 1])] += P[k] }
	// nivel com peso A (como o ouvido sente) do trecho forte, em tom 1 e nos extremos usados no jogo; e o envelope em 10 partes
	const re = new Float64Array(N), im = new Float64Array(N), ini = Math.max(0, em - J); for (let i = 0; i < J; i++) re[i] = x[ini + i] || 0
	fft(re, im)
	const pesoA = t => { let e = 0; for (let k = 1; k < N / 2; k++) { const g = (k * sr / N * t) ** 2, r = 12194 ** 2 * g * g / ((g + 20.6 ** 2) * Math.sqrt((g + 107.7 ** 2) * (g + 737.9 ** 2)) * (g + 12194 ** 2)) * 1.2589; if (g < 4e8) e += (re[k] ** 2 + im[k] ** 2) * r * r }; return db(Math.sqrt(2 * e / N / J)) }
	const env = Array.from({ length: 10 }, (_, p) => { const a = Math.floor(p * x.length / 10), b = Math.floor((p + 1) * x.length / 10); let e = 0; for (let i = a; i < b; i++) e += x[i] ** 2; return Math.max(-99, db(Math.sqrt(e / (b - a)))).toFixed(0) })
	const tons = [], q = Math.max(...P)
	for (let k = 8; k < N / 2 - 1; k++) {
		if (P[k] < q * 0.003 || P[k] < P[k - 1] || P[k] < P[k + 1]) continue
		const v = []; for (let j = Math.floor(k * 0.8); j < Math.min(N / 2, k * 1.25 + 2); j++) if (Math.abs(j - k) > 2) v.push(P[j])
		v.sort((a, b) => a - b); tons.push([k * sr / N, 10 * Math.log10(P[k] / (v[v.length >> 1] + 1e-12))])
	}
	tons.sort((a, b) => b[1] - a[1])
	console.log(nome.padEnd(13), sr, (x.length / sr).toFixed(2), pico.toFixed(2), db(Math.sqrt(m / J)).padStart(6), ((em - J) / sr).toFixed(2), db(i50).padStart(6), Math.abs(x[x.length - 1]).toFixed(3), "|", fx.map(v => (100 * v / tot).toFixed(0).padStart(3)).join(" "), "|", (ce / tot).toFixed(0).padStart(5), "|", tons.slice(0, 4).map(t => t[0].toFixed(0) + ":" + t[1].toFixed(0)).join(" "), "| A .5/1/1.8", pesoA(0.5), pesoA(1), pesoA(1.8), "|", env.join(" "))
}
