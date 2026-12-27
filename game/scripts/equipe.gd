class_name Equipe
extends RefCounted
## Modo Equipe 3 contra 3 (Modo.EQUIPE): tres lutadores por lado, na ordem escolhida, e um round por luta.
## Quem perde sai e entra o proximo. Quem vence fica, com a vida que sobrou, um pouco de recuperacao e a mana que tinha.
## Empate (nocaute duplo ou mesma vida no fim do tempo): os dois saem. Se um lado so tinha esse lutador, o outro vence.
## Se os dois eram os ultimos, ha desempate: os mesmos dois voltam com VIDA_DESEMPATE e uma barra de mana, ate alguem vencer.

const TAM := 3
const CURA := 0.15           # da vida maxima, para quem fica
const CURA_TEMPO := 0.10     # a mais, na proporcao do tempo que sobrou
const BARRA := 25.0          # mana de quem entra no lugar de um companheiro
const VIDA_DESEMPATE := 0.3

var m: Jogo
var n := 1                   # jogadores de verdade
var times: Array = [[], []]  # indices no Roster, na ordem de entrada
var roupas: Array = [[], []]
var atual := [0, 0]          # quem luta agora; TAM = a equipe acabou
var vida := [1.0, 1.0]       # fracao da vida com que cada um entra na proxima luta
var mana := [0.0, 0.0]
var derrubou: Array = [[0, 0, 0], [0, 0, 0]]
var lutas := 0               # lutas terminadas
var empates := 0
var vencedor := -1
var desempate := false
var ajudas := [0, 0]         # quantas vezes cada lado chamou um companheiro (scripts/ajuda.gd)
var ajuda: Array = [null, null]
var novos: Array = []        # lados em que entrou alguem depois da ultima luta


func _init(jogo: Jogo, jogadores := 1) -> void:
	m = jogo
	n = jogadores


## Equipe da CPU: tres diferentes entre si.
func sorteia() -> void:
	var l := range(m.n_play())
	l.shuffle()
	times[1] = l.slice(0, TAM)
	roupas[1] = [0, 0, 0]


## Zera o confronto com as equipes que estao escolhidas. Serve tambem para a revanche e para o recomeco.
func comeca() -> void:
	for k in TAM:  # o mesmo lutador dos dois lados nunca fica com a mesma roupa
		var i: int = times[0].find(times[1][k])
		if i >= 0 and roupas[0][i] == roupas[1][k]:
			roupas[1][k] = (roupas[1][k] + 1) % Cores.TOTAL
	atual = [0, 0]
	vida = [1.0, 1.0]
	mana = [0.0, 0.0]
	derrubou = [[0, 0, 0], [0, 0, 0]]
	lutas = 0
	empates = 0
	ajudas = [0, 0]
	vencedor = -1
	desempate = false
	novos = []
	_escala()


func recomeca() -> void:
	m.paused = false
	comeca()
	m.start_match()


## Passa os dois da vez para o main.
func _escala() -> void:
	for p in 2:
		var i := mini(atual[p], TAM - 1)
		m.sel[p] = times[p][i]
		m.cor[p] = roupas[p][i]


# ------------------------------------------------------------------ na luta

## Chamado por start_match: quem comanda cada lado.
func arma(a: Fighter, b: Fighter) -> void:
	a.controller = FighterAI.new(0.7) if m.auto_mode == "--equipe" else null
	b.controller = null if n == 2 else FighterAI.new(0.7 if m.auto_mode == "--equipe" else Roster.DIFFS[m.diff].level)


## Comeco da luta, depois de encher a vida.
func entra() -> void:
	for p in 2:
		var f: Fighter = m.fighters[p]
		f.hp = maxf(1.0, f.max_hp * vida[p])
		f.meter = mana[p]
		if is_instance_valid(ajuda[p]):
			ajuda[p].queue_free()
		ajuda[p] = null
		if resta(p) > 1:  # o ultimo da equipe nao tem quem chamar
			ajuda[p] = Ajuda.new()
			ajuda[p].prepara(f, times[p][atual[p] + 1], roupas[p][atual[p] + 1])


## Cada passo da luta, antes dos lutadores.
func passo(dt: float) -> void:
	for p in 2:
		if is_instance_valid(ajuda[p]):
			ajuda[p].passo(dt)


## Peso do dano de quem bate: so a CPU contra gente.
func dano(att: Fighter) -> float:
	return Roster.DIFFS[m.diff].dmg if att.controller != null and att.opp.controller == null else 1.0


func titulo() -> String:
	return "DESEMPATE" if desempate else "LUTA FINAL" if atual == [TAM - 1, TAM - 1] else "LUTA %d" % (lutas + 1)


func aviso() -> void:
	var a: String = m.fighters[0].data.name
	var b: String = m.fighters[1].data.name
	var t := "%s  vs  %s" % [a, b]
	if desempate:
		t = "Empate no fim! Os dois voltam com %d%% da vida." % roundi(VIDA_DESEMPATE * 100.0)
	elif novos.size() == 2:
		t = "Os dois saem. Entram %s e %s." % [a, b]
	elif novos.size() == 1:
		var p: int = novos[0]
		t = "Entra %s!\n%s fica com %d%% da vida." % [[a, b][p], [a, b][1 - p], ceili(vida[1 - p] * 100.0)]
	m.show_system("[ EQUIPE ]  Restam %d e %d" % [resta(0), resta(1)], t, 1.9)


func resta(p: int) -> int:
	return TAM - atual[p]


## Esta luta pode acabar com o confronto (ou acabou, se ja ha vencedor)? So nela valem o replay e a pagina.
func decide() -> bool:
	if m.match_winner:
		return resta(1 - m.match_winner.pid) == 1
	return resta(0) == 1 or resta(1) == 1


# ------------------------------------------------------------------ entre as lutas

## Fim de uma luta com vencedor.
func terminou() -> void:
	var w: Fighter = m.match_winner
	m.conq.fim_luta()
	lutas += 1
	desempate = false
	derrubou[w.pid][atual[w.pid]] += 1
	vida[w.pid] = minf(1.0, w.hp / w.max_hp + CURA + CURA_TEMPO * clampf(m.timer / m.ROUND_TIME, 0.0, 1.0))
	mana[w.pid] = w.meter
	_sai([1 - w.pid])


## Fim de uma luta sem vencedor.
func empatou() -> void:
	m.conq.fim_luta()  # antes de a proxima luta zerar os numeros
	lutas += 1
	empates += 1
	if resta(0) == 1 and resta(1) == 1:
		desempate = true
		vida = [VIDA_DESEMPATE, VIDA_DESEMPATE]
		mana = [BARRA, BARRA]
		_sai([])
		return
	for p in 2:
		if m.fighters[1 - p].hp <= 0.0:  # nocaute duplo conta para os dois
			derrubou[p][atual[p]] += 1
	_sai([0, 1])


func _sai(lados: Array) -> void:
	novos = lados
	for p in lados:
		atual[p] += 1
		vida[p] = 1.0
		mana[p] = BARRA
	for p in 2:
		if resta(p) == 0:
			vencedor = 1 - p
	if vencedor < 0:
		_escala()
		m.start_match()
		return
	m.conq.confronto(self)
	m.round_state = "over"  # no empate o main ainda contaria o fim do round
	m.play_music("vitoria")
	m.abre(TelaEquipeFim.new(), "results")
	if not m.pagina.vista:  # senao ja falou na pagina
		m.vozes.fala([[Roster.LIST[times[vencedor][de_pe()]].id, "vit"]])


## Quem representa a equipe vencedora: o que ficou de pe.
func de_pe() -> int:
	return mini(atual[vencedor], TAM - 1)


func nomes(p: int) -> String:
	return "+".join(times[p].map(func(i: int) -> String: return Roster.LIST[i].id))
