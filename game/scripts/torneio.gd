class_name Torneio
extends RefCounted
## Modo Torneio (Modo.TORNEIO): chave de oito, com quartas, semifinal e final. Nao confundir com a variavel tour do main (--torneio).
## Quem controla quem: o jogador 1 fica sempre na metade esquerda da chave e luta do lado esquerdo (pid 0); o jogador 2, na
## direita (pid 1). Assim cada um usa os proprios botoes em qualquer luta, e so podem se encontrar na final.

const FASES := ["Quartas de final", "Semifinal", "Final"]
const NA := ["nas quartas de final", "na semifinal", "na final"]

var m: Jogo
var n := 1                 # jogadores de verdade
var vagas: Array = []      # oito lutadores (indice no Roster), na ordem da chave
var dono: Array = []       # por vaga: 0 ou 1 = jogador, -1 = CPU
var roupa: Array = []      # cor da roupa por vaga (scripts/cores.gd); CPU usa a normal
var forma: Array = []      # dia bom ou ruim de cada um: pesa no sorteio das lutas entre CPUs
var venc: Array = []       # [fase][luta] = vaga de quem venceu, ou -1
var placares: Array = []   # [fase][luta] = [rounds de quem esta em cima, de quem esta embaixo]
var fase := 0              # 3 = acabou
var luta := 0
var ultima: Array = []     # [fase, luta] decidida agora, para a tela animar
var pendente: Array = []   # derrota do ultimo jogador, ainda nao marcada: ele pode tentar de novo
var perdidos := [0, 0]     # rounds perdidos por jogador
var limpo := [true, true]  # nunca tentou de novo nem reiniciou uma luta
var em_luta := false
var so_ver := false        # os jogadores ja cairam e quiseram ver o resto
var premiado := false


func _init(jogo: Jogo, jogadores: int) -> void:
	m = jogo
	n = jogadores


## A selecao de dois jogadores e a mesma do modo 1; a de um, a dos modos de um lutador so.
func na_selecao() -> void:
	m.game_mode = Modo.DOIS if n == 2 else Modo.TORNEIO
	for v in vagas.size():
		if dono[v] >= 0:
			m.sel[dono[v]] = vagas[v]


## Lutadores e dificuldade escolhidos: sorteia a chave.
func comeca() -> void:
	m.game_mode = Modo.TORNEIO
	m._save_progress()
	var eu := [m.sel[0], m.sel[1]]
	var resto := range(m.n_play()).filter(func(i: int) -> bool: return i != eu[0] and (n == 1 or i != eu[1]))
	resto.shuffle()
	vagas = []
	dono = []
	forma = []
	roupa = [0, 0, 0, 0, 0, 0, 0, 0]
	for v in 8:
		vagas.append(resto.pop_back())
		dono.append(-1)
		forma.append(randf_range(-1.5, 1.5))
	for p in n:
		var v := randi() % 4 + p * 4
		vagas[v] = eu[p]
		dono[v] = p
		roupa[v] = m.cor[p]
	venc = [[-1, -1, -1, -1], [-1, -1], [-1]]
	placares = [[[], [], [], []], [[], []], [[]]]
	fase = 0
	luta = 0
	ultima = []
	pendente = []
	perdidos = [0, 0]
	limpo = [true, true]
	em_luta = false
	so_ver = false
	premiado = false
	abre_chave()


func abre_chave() -> void:
	m.play_music("menu")
	m.abre(TelaChave.new(), "chave")


# ------------------------------------------------------------------ chave

## Vaga que ocupa o lugar i da fase f; -1 se ainda nao se sabe.
func quem(f: int, i: int) -> int:
	return i if f == 0 else venc[f - 1][i]


## As duas vagas de uma luta, de cima para baixo.
func par(f: int, i: int) -> Array:
	return [quem(f, i * 2), quem(f, i * 2 + 1)]


## O mesmo par na ordem dos lados da luta: jogador 1 a esquerda, jogador 2 a direita.
func lados(f: int, i: int) -> Array:
	var p := par(f, i)
	if dono[p[0]] == 1 or dono[p[1]] == 0:
		p.reverse()
	return p


## Jogadores nesta luta, em ordem.
func gente(f: int, i: int) -> Array:
	var r := par(f, i).map(func(v: int) -> int: return dono[v]).filter(func(d: int) -> bool: return d >= 0)
	r.sort()
	return r


func dados(v: int) -> Dictionary:
	return Roster.LIST[vagas[v]]


func campeao() -> int:
	return venc[2][0]


func caiu(v: int) -> bool:
	for f in 3:
		for i in venc[f].size():
			if venc[f][i] >= 0 and venc[f][i] != v and v in par(f, i):
				return true
	return false


## Chance de quem esta em cima numa luta entre CPUs: atributos e o dia de cada um.
func chance(f: int, i: int) -> float:
	var x := []
	for v in par(f, i):
		var s: Array = dados(v).stats
		x.append(s[0] + s[1] + s[2] + forma[v])
	return clampf(0.5 + (x[0] - x[1]) * 0.07, 0.15, 0.85)


## Decide na hora a luta atual, entre CPUs.
func resolve() -> void:
	var p := par(fase, luta)
	var cima := randf() < chance(fase, luta)
	var perde := int(randf() < 0.5)
	_marca(p[0] if cima else p[1], [2, perde] if cima else [perde, 2])


func _marca(v: int, placar: Array) -> void:
	venc[fase][luta] = v
	placares[fase][luta] = placar
	ultima = [fase, luta]
	pendente = []
	em_luta = false
	luta += 1
	if luta >= venc[fase].size():
		luta = 0
		fase += 1


## Lutas que esta vaga ja fez: [fase, rival, rounds dela, rounds do rival].
func caminho(v: int) -> Array:
	var r := []
	for f in 3:
		for i in venc[f].size():
			if venc[f][i] >= 0 and v in par(f, i):
				var p := par(f, i)
				var c := p.find(v)
				r.append([f, p[1 - c], placares[f][i][c], placares[f][i][1 - c]])
	return r


# ------------------------------------------------------------------ luta

## Habilidade da CPU nesta fase: parte da dificuldade escolhida e sobe.
func nivel() -> float:
	return minf(1.0, Roster.DIFFS[m.diff].level + 0.13 * mini(fase, 2))


## Peso do dano de quem bate: so a CPU contra gente.
func dano(att: Fighter) -> float:
	return Roster.DIFFS[m.diff].dmg + 0.06 * fase if att.controller != null and att.opp.controller == null else 1.0


func arena() -> int:
	return Roster.HOME[Roster.BOSS] if fase == 2 else Roster.HOME[vagas[lados(fase, luta)[1 if n == 1 or gente(fase, luta) == [0] else 0]]]


## Entra na luta atual (com gente, ou para assistir).
func lutar() -> void:
	var l := lados(fase, luta)
	m.game_mode = Modo.TORNEIO
	m.sel = [vagas[l[0]], vagas[l[1]]]
	m.cor = [roupa[l[0]], roupa[l[1]]]
	m.stage_idx = arena()
	m.start_match()


## Chamado por start_match: quem comanda cada lado.
func arma(a: Fighter, b: Fighter) -> void:
	var l := lados(fase, luta)
	var g := gente(fase, luta)
	for p in 2:
		var f: Fighter = [a, b][p]
		f.controller = null if dono[l[p]] >= 0 else FighterAI.new(nivel() if not g.is_empty() else maxf(0.7, nivel()))
	if em_luta:  # reiniciou, saiu no meio ou tentou de novo
		for p in g:
			limpo[p] = false
	em_luta = true


## Fim da luta (match_winner decidido).
func terminou() -> void:
	var l := lados(fase, luta)
	var w: int = m.match_winner.pid
	var r := [m.fighters[0].rounds_won, m.fighters[1].rounds_won]
	for p in 2:
		if dono[l[p]] >= 0:
			perdidos[dono[l[p]]] += r[1 - p]
	if par(fase, luta)[0] != l[0]:
		r.reverse()
	var cai: int = l[1 - w]
	var sobra := range(8).any(func(v: int) -> bool: return v != cai and dono[v] >= 0 and not caiu(v))
	if dono[cai] >= 0 and not sobra:
		pendente = [l[w], r, cai]
		m.abre(TelaCampeao.new(), "campeao")
		return
	_marca(l[w], r)
	abre_chave()


## O ultimo jogador caiu e quer ver o resto: a derrota vale.
func segue_sem_gente() -> void:
	so_ver = true
	_marca(pendente[0], pendente[1])
	abre_chave()


## Chave completa: premia uma vez e abre a cerimonia.
func cerimonia() -> void:
	var c := campeao()
	if dono[c] >= 0 and not premiado:
		premiado = true
		var id: String = dados(c).id
		m.torneio_rec[id] = titulos(m, id) + 1
		if perdidos[dono[c]] == 0 and limpo[dono[c]]:
			m.conq.marca("taca_limpa")
		m._save_progress()
		m.conq.avalia()
	m.play_music("vitoria")
	m.abre(TelaCampeao.new(), "campeao")
	m.vozes.fala([[dados(c).id, "vit"]])


# ------------------------------------------------------------------ titulos

static func titulos(jogo: Node, id: String) -> int:
	return int(jogo.torneio_rec.get(id, 0))


static func total(jogo: Node) -> int:
	var t := 0
	for id in jogo.torneio_rec:
		t += int(jogo.torneio_rec[id])
	return t


## Le do arquivo so o que presta: id conhecido e numero positivo.
static func le(x: Variant) -> Dictionary:
	var r := {}
	if x is Dictionary:
		for d in Roster.LIST:
			var q: Variant = x.get(d.id, 0)
			if (q is int or q is float) and q > 0:
				r[d.id] = int(q)
	return r


## Dicionario do save em que cada lutador guarda um numero de zero a maximo.
static func le_numeros(x: Variant, maximo: int) -> Dictionary:
	var r := {}
	if x is Dictionary:
		for d in Roster.LIST:
			var q: Variant = x.get(d.id)
			if q is int or q is float:
				r[d.id] = clampi(int(q), 0, maximo)
	return r


static func conta(q: int) -> String:
	return "1 título" if q == 1 else "%d títulos" % q
