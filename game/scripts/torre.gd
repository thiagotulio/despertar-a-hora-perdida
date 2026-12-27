class_name Torre
extends RefCounted
## Modo A Torre: um round por andar, sem fim. A vida passa de um andar para o outro e cada vitoria da uma bencao.
## Os rivais tambem ganham bencaos conforme a subida: b[0] e do heroi, b[1] do rival.

## id, nome, descricao, niveis, chance de aparecer, cor
const LISTA := [
	["forca", "Punho Pesado", "Seus golpes causam 12% a mais de dano.", 5, 1.0, Color(1.0, 0.5, 0.35)],
	["vida", "Corpo de Aço", "Vida máxima 15% maior, e cura esse tanto agora.", 5, 1.0, Color(0.4, 1.0, 0.6)],
	["casca", "Pele de Pedra", "Você recebe 9% a menos de dano.", 5, 1.0, Color(0.75, 0.8, 0.9)],
	["sede", "Sede de Batalha", "Cura 5% do dano que você causa.", 4, 0.8, Color(1.0, 0.35, 0.5)],
	["pressa", "Passo do Vento", "Anda e avança 10% mais rápido.", 3, 0.7, Color(0.5, 0.95, 1.0)],
	["mana", "Poço de Mana", "Começa cada andar com mais uma barra de mana.", 4, 0.8, Color(0.4, 0.65, 1.0)],
	["sorte", "Olho Crítico", "8% de chance de um golpe causar o dobro.", 4, 0.8, Color(1.0, 0.85, 0.35)],
	["furia", "Última Hora", "Com menos de 35% da vida, bate 30% mais forte.", 3, 0.7, Color(1.0, 0.4, 0.25)],
	["espinho", "Guarda de Espinhos", "Quem bate na sua defesa perde 15 de vida.", 3, 0.6, Color(0.6, 0.9, 0.45)],
	["suprema", "Mana Densa", "Habilidades e suprema causam 20% a mais.", 4, 0.8, Color(0.8, 0.55, 1.0)],
	["fenix", "Hora Extra", "Uma vez, em vez de cair, volta com 40% da vida.", 1, 0.3, Color(1.0, 0.7, 0.2)],
	["cura", "Descanso", "Recupera metade da vida agora.", 1, 0.0, Color(0.55, 1.0, 0.8)],
]
## O que o rival de cada quinto andar pode trazer.
const AFIXOS := [["pressa", "VELOZ", 2], ["casca", "BLINDADO", 3], ["sede", "SEDENTO", 3], ["mana", "CARREGADO", 3], ["sorte", "CERTEIRO", 2], ["furia", "FURIOSO", 2]]
## Classificacao de cacador pelo numero de andares vencidos.
const RANKS := [[0, "E", Color(0.7, 0.75, 0.8)], [4, "D", Color(0.5, 0.9, 0.6)], [8, "C", Color(0.4, 0.75, 1.0)], [13, "B", Color(0.75, 0.55, 1.0)],
	[19, "A", Color(1.0, 0.6, 0.3)], [26, "S", Color(1.0, 0.82, 0.3)], [40, "SS", Color(1.0, 0.4, 0.55)]]
const CURA := 0.2  # da vida maxima, a cada andar vencido

var m: Jogo
var andar := 1
var b := [{}, {}]
var vida := 1.0        # fracao da vida do heroi ao entrar no andar
var mana := 0.0
var rival := 0
var afixo := ""
var ultimos: Array = []
var dano := 0.0        # somados da subida toda
var combo := 0
var recorde_antes := 0


func _init(jogo: Jogo) -> void:
	m = jogo
	recorde_antes = m.torre_rec.get(Roster.LIST[m.sel[0]].id, 0)
	sorteia()


static func dados(id: String) -> Array:
	for l in LISTA:
		if l[0] == id:
			return l
	return []


static func rank(venceu: int) -> Array:
	var r: Array = RANKS[0]
	for x in RANKS:
		if venceu >= x[0]:
			r = x
	return r


func n(p: int, id: String) -> int:
	return b[p].get(id, 0)


func guardiao() -> bool:
	return andar % 5 == 0


## Escolhe o rival do andar. A Sineira guarda os andares multiplos de dez.
func sorteia() -> void:
	afixo = ""
	b[1] = {}
	if andar % 10 == 0 and m.sel[0] != Roster.BOSS:
		rival = Roster.BOSS
	else:
		var l := range(Roster.BOSS).filter(func(i: int) -> bool: return i != m.sel[0] and not i in ultimos)
		rival = l.pick_random()
	ultimos.append(rival)
	if ultimos.size() > 6:
		ultimos.pop_front()
	if guardiao():
		var a: Array = AFIXOS.pick_random()
		afixo = a[1]
		b[1][a[0]] = a[2]


func nivel() -> float:
	return minf(1.0, 0.18 + andar * 0.045)


## Prepara os dois lutadores do andar.
func arma(h: Fighter, r: Fighter) -> void:
	h.data = h.data.duplicate()
	r.data = r.data.duplicate()
	h.data.speed *= 1.0 + 0.1 * n(0, "pressa")
	r.data.speed *= 1.0 + 0.1 * n(1, "pressa")
	h.max_hp *= 1.0 + 0.15 * n(0, "vida")
	r.max_hp *= (0.55 + 0.045 * andar) * (1.3 if guardiao() else 1.0)
	r.data.power *= 0.62 + 0.035 * andar


## Vida e mana do comeco do round (reset_round enche a vida).
func entra(h: Fighter, r: Fighter) -> void:
	h.hp = maxf(1.0, h.max_hp * vida)
	h.meter = minf(100.0, maxf(mana, 0.0) + 25.0 * n(0, "mana"))
	r.meter = minf(100.0, 25.0 * n(1, "mana"))


## Dano final de um golpe que entrou.
func ajusta(att: Fighter, def: Fighter, dmg: float, caro: bool) -> float:
	var a := att.pid
	dmg *= (1.0 + 0.12 * n(a, "forca")) * pow(0.91, n(def.pid, "casca"))
	if caro:
		dmg *= 1.0 + 0.2 * n(a, "suprema")
	if att.hp < att.max_hp * 0.35:
		dmg *= 1.0 + 0.3 * n(a, "furia")
	if n(a, "sorte") > 0 and randf() < 0.08 * n(a, "sorte"):
		dmg *= 2.0
		m.fx.spark(def.position + Vector3(0, 1.5, 0.3), Color(1.0, 0.85, 0.3), 0, true)
	if n(a, "sede") > 0 and att.hp > 0.0:
		att.hp = minf(att.max_hp, att.hp + minf(dmg, def.hp) * 0.05 * n(a, "sede"))
	return dmg


func defendeu(att: Fighter, def: Fighter) -> void:
	if n(def.pid, "espinho") > 0:
		att.hp = maxf(1.0, att.hp - 15.0 * n(def.pid, "espinho"))


## Hora Extra: gasta a bencao e devolve verdadeiro se o lutador nao cai.
func levanta(def: Fighter) -> bool:
	if n(def.pid, "fenix") <= 0:
		return false
	b[def.pid].erase("fenix")
	def.hp = def.max_hp * 0.4
	return true


## Fim do andar vencido: guarda vida e mana e devolve quanto curou (fracao).
func venceu(h: Fighter, est: Dictionary) -> float:
	var antes := clampf(h.hp / h.max_hp, 0.0, 1.0)
	vida = minf(1.0, antes + CURA)
	mana = h.meter * 0.5
	soma(est)
	var id: String = h.data.id
	if andar > m.torre_rec.get(id, 0):
		m.torre_rec[id] = andar
		m._save_progress()
	return vida - antes


func soma(est: Dictionary) -> void:
	dano += est.dano
	combo = maxi(combo, est.combo)


## Tres bencaos diferentes; ferido, uma delas pode ser o Descanso.
func ofertas() -> Array:
	var livres := LISTA.filter(func(l: Array) -> bool: return l[0] != "cura" and n(0, l[0]) < l[3])
	var r := []
	if vida < 0.6 and randf() < 0.75:
		r.append("cura")
	while r.size() < 3 and not livres.is_empty():
		var total := 0.0
		for l in livres:
			total += l[4]
		var x := randf() * total
		for l in livres:
			x -= l[4]
			if x <= 0.0 or l == livres[-1]:
				r.append(l[0])
				livres.erase(l)
				break
	if r.is_empty():
		r.append("cura")
	return r


## Aplica a escolha e sobe um andar.
func pega(id: String) -> void:
	match id:
		"cura": vida = minf(1.0, vida + 0.5)
		"vida":
			var antes := 1.0 + 0.15 * n(0, "vida")
			b[0]["vida"] = n(0, "vida") + 1
			vida = minf(1.0, (vida * antes + 0.15) / (antes + 0.15))
		_: b[0][id] = n(0, id) + 1
	andar += 1
	sorteia()
