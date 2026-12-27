// Torneio inteiro sem janela e sem a chefe: vitorias por lutador, com margem de 95%, e os numeros que explicam.
// node ferramentas/equilibrio.mjs <godot> <voltas> <processos> <perfil> [saida.jsonl] [opcoes do medidor.gd]
// Cada volta tem 210 lutas (todos contra todos, dos dois lados; 240 com --com_chefe). O sorteio muda a cada rodada.
// So um lutador, com mais lutas: --so i --vezes 6
import { spawn } from 'node:child_process'
import { appendFileSync } from 'node:fs'
const [godot, voltas, procs, perfil, saida, ...resto] = process.argv.slice(2)
const PARTES = 6, fila = [], lutas = []
let erros = 0
for (let v = 0; v < +voltas; v++) for (let k = 0; k < PARTES; k++) fila.push(k)
const roda = async w => {
	while (fila.length) {
		const k = fila.shift()
		const txt = await new Promise(ok => {
			let t = ''
			const p = spawn(godot, ['--headless', '--fixed-fps', '60', '--path', '.', '-s', 'res://ferramentas/medidor.gd', '--', '--speed', '32',
				'--perfil', perfil + w, ...(resto.includes('--com_chefe') ? [] : ['--sem_chefe']), '--vezes', '1', '--parte', String(k), String(PARTES), ...resto])
			const fim = setTimeout(() => p.kill(), 100000)
			p.stdout.on('data', d => t += d); p.stderr.on('data', d => t += d)
			p.on('close', () => { clearTimeout(fim); ok(t) })
		})
		erros += (txt.match(/SCRIPT ERROR|Parse Error/g) || []).length
		for (const l of txt.split('\n')) if (l.startsWith('MEDE ')) {
			lutas.push(JSON.parse(l.slice(5)))
			if (saida) appendFileSync(saida, l.slice(5).trim() + '\n')
		}
	}
}
await Promise.all(Array.from({ length: +procs }, (_, w) => roda(w)))
const r = {}
for (const L of lutas) L.l.forEach((x, p) => {
	const a = r[x.id] ??= { n: 0, v: 0, rd: 0, rt: 0, feito: 0, levado: 0, q: 0, chance: 0, pune: 0, dano: {}, golpes: {} }, o = L.l[1 - p]
	a.n++; a.v += L.v === p; a.rd += x.rounds; a.rt += x.rounds + o.rounds; a.q += L.q; a.chance += x.chance; a.pune += x.pune
	for (const g in x.dano) { a.dano[g] = (a.dano[g] || 0) + x.dano[g]; a.feito += x.dano[g] }
	for (const g in o.dano) a.levado += o.dano[g]
	for (const g in x.golpes) a.golpes[g] = (a.golpes[g] || 0) + x.golpes[g]
})
console.log(`${lutas.length} lutas, ${erros} erros, ${(lutas.reduce((s, l) => s + l.q, 0) / lutas.length / 60).toFixed(0)} s por luta`)
console.log(`defesas quebradas por luta: ${(lutas.reduce((s, l) => s + (l.qb || 0), 0) / lutas.length).toFixed(2)}`)
console.log('lutador  n  vit%  margem  round%  dano feito/levado por min | dano por min (e por uso) de cada golpe')
for (const [id, a] of Object.entries(r).sort((x, y) => y[1].v / y[1].n - x[1].v / x[1].n)) {
	const t = a.v / a.n, min = a.q / 3600
	const g = [...new Set([...Object.keys(a.golpes), ...Object.keys(a.dano)])].sort().map(k => `${k} ${((a.dano[k] || 0) / min).toFixed(0)}(${((a.dano[k] || 0) / (a.golpes[k] || 1e9)).toFixed(0)})`)
	console.log(`${id.padEnd(7)} ${a.n} ${(t * 100).toFixed(1)} ±${(196 * Math.sqrt(t * (1 - t) / a.n)).toFixed(1)} ${(100 * a.rd / a.rt).toFixed(1)} ${(a.feito / min).toFixed(0)}/${(a.levado / min).toFixed(0)} | ${g.join(' ')}`)
}
