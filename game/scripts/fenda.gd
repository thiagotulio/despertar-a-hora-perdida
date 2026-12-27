class_name Fenda
extends RefCounted
## Modo Fenda do Dia: tres lutas de um round e uma regra diferente. A data sorteia tudo, entao no mesmo dia a fenda
## e igual para todo mundo e da para comparar pontos. O guardiao, na terceira luta, traz uma segunda regra.

## id, nome, descricao, icone (TelaTorre.BencaoIcone), cor
const REGRAS := [
	["leve", "Gravidade Rasa", "Quem sobe demora a cair: pulos e combos no ar ficam mais longos.", "pressa", Color(0.65, 0.75, 1.0)],
	["mare", "Maré de Mana", "A mana dos dois enche sozinha. Use habilidades sem dó.", "mana", Color(0.4, 0.65, 1.0)],
	["vidro", "Defesa de Vidro", "A defesa quebra muito mais rápido. Não dá para se trancar.", "casca", Color(0.6, 0.9, 1.0)],
	["sangue", "Sangue Quente", "Todo golpe causa 40% a mais de dano, dos dois lados.", "forca", Color(1.0, 0.45, 0.35)],
	["vento", "Passo do Vento", "Os dois andam e avançam 30% mais rápido.", "pressa", Color(0.5, 0.95, 0.8)],
	["veneno", "Névoa Venenosa", "A vida cai aos poucos. Acertar golpes devolve uma parte.", "sede", Color(0.6, 0.95, 0.4)],
	["desperta", "Hora Desperta", "Os dois começam a luta já despertos.", "suprema", Color(1.0, 0.82, 0.3)],
	["relogio", "Relógio Curto", "Só 30 segundos. Quem tiver mais vida no fim vence.", "furia", Color(1.0, 0.6, 0.3)],
]
const LUTAS := 3
const NIVEL := [0.45, 0.65, 0.85]
const VIDA := [0.85, 0.95, 1.15]
## Pontos de cada classificacao. Uma luta perfeita vale perto de 3.000.
const RANKS := [[0, "E", Color(0.7, 0.75, 0.8)], [1500, "D", Color(0.5, 0.9, 0.6)], [3000, "C", Color(0.4, 0.75, 1.0)], [4500, "B", Color(0.75, 0.55, 1.0)],
	[5700, "A", Color(1.0, 0.6, 0.3)], [6800, "S", Color(1.0, 0.82, 0.3)]]

var m: Jogo
var dia := ""
var regra: Array
var extra: Array            # a segunda regra, so na luta do guardiao
var rivais: Array = []
var arenas: Array = []
var etapa := 0
var placar: Array = []      # por luta: {venceu, vitoria, vida, tempo, estilo}
var total := 0
var melhor_antes := 0       # o melhor de hoje quando a tentativa comecou
var fechou := false         # venceu as tres
var primeira := false       # fechou pela primeira vez hoje


func _init(jogo: Jogo, data := "") -> void:
	m = jogo
	dia = data if data != "" else hoje()
	var s := sorteio(dia)
	regra = REGRAS[s.regras[0]]
	extra = REGRAS[s.regras[1]]
	var l: Array = s.rivais.filter(func(i: int) -> bool: return i != m.sel[0])
	rivais = l.slice(0, LUTAS)
	arenas = s.arenas
	melhor_antes = pontos_de(m.fenda_rec, dia)


static func hoje() -> String:
	return Time.get_date_string_from_system()


static func vespera(d: String) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(d) - 86400)


## Tudo o que a data decide: duas regras, quatro rivais (um a mais, se o jogador for um deles) e as arenas.
static func sorteio(d: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("fenda " + d).hash()
	return {"regras": _tira(rng, REGRAS.size(), 2), "rivais": _tira(rng, Roster.BOSS, LUTAS + 1), "arenas": _tira(rng, Roster.STAGES.size(), LUTAS)}


static func _tira(rng: RandomNumberGenerator, de: int, q: int) -> Array:
	var l := range(de)
	var r := []
	for i in q:
		r.append(l.pop_at(rng.randi() % l.size()))
	return r


static func rank(p: int) -> Array:
	var r: Array = RANKS[0]
	for x in RANKS:
		if p >= x[0]:
			r = x
	return r


## 26/12, a partir de 2026-12-26.
static func curta(d: String) -> String:
	var l := d.split("-")
	return "%s/%s" % [l[2], l[1]] if l.size() == 3 else d


static func milhar(p: int) -> String:
	return "%d.%03d" % [p / 1000, p % 1000] if p >= 1000 else str(p)


## Dias seguidos fechando a fenda. Pular um dia zera.
static func sequencia(rec: Dictionary, d: String) -> int:
	return rec.get("seq", 0) if rec.get("ultimo", "") in [d, vespera(d)] else 0


static func pontos_de(rec: Dictionary, d: String) -> int:
	return rec.get("pontos", 0) if rec.get("dia", "") == d else 0


## Le do arquivo so o que presta.
static func le(x: Variant) -> Dictionary:
	var r := {}
	if x is Dictionary:
		for k in ["dia", "ultimo"]:
			var v: Variant = x.get(k)
			if v is String and v.length() == 10 and v.count("-") == 2 and Time.get_unix_time_from_datetime_string(v) > 0:
				r[k] = v
		for k in ["pontos", "seq", "fechadas", "recorde"]:
			var v: Variant = x.get(k)
			if v is int or v is float and is_finite(v):
				r[k] = clampi(int(v), 0, 99999)
	return r


# ------------------------------------------------------------------ na luta

func guardiao() -> bool:
	return etapa == LUTAS - 1


func vale(id: String) -> bool:
	return regra[0] == id or guardiao() and extra[0] == id


func nomes() -> String:
	return regra[1] + (" + " + extra[1] if guardiao() else "")


func nivel() -> float:
	return NIVEL[etapa]


func limite() -> float:
	return 30.0 if vale("relogio") else m.ROUND_TIME


func arma(h: Fighter, r: Fighter) -> void:
	r.max_hp *= VIDA[etapa]
	arma_regra(h, r)


## So o que a regra muda nos lutadores (a Historia tambem usa).
func arma_regra(h: Fighter, r: Fighter) -> void:
	for f: Fighter in [h, r]:
		f.data = f.data.duplicate()
		if vale("vento"):
			f.data.speed *= 1.3
		if vale("leve"):
			f.grav = Fighter.GRAV * 0.65


## Comeco do round, depois de encher a vida.
func entra() -> void:
	m.timer = limite()
	if vale("desperta"):
		for f in m.fighters:
			f.desperto_t = Fighter.DESPERTO + 2.0  # dois segundos passam na apresentacao


func tick(dt: float) -> void:
	for f in m.fighters:
		if f.hp <= 0.0:
			continue
		if vale("mare"):
			m._ganha(f, 9.0 * dt)
		if vale("veneno"):
			f.hp = maxf(1.0, f.hp - f.max_hp * 0.014 * dt)


## Dano final de um golpe que entrou.
func ajusta(att: Fighter, def: Fighter, dmg: float) -> float:
	if vale("sangue"):
		dmg *= 1.4
	if vale("veneno") and att.hp > 0.0:
		att.hp = minf(att.max_hp, att.hp + minf(dmg, def.hp) * 0.25)
	return dmg


func desgaste() -> float:
	return 2.5 if vale("vidro") else 1.0


# ------------------------------------------------------------------ pontos

func lutar() -> void:
	m.sel[1] = rivais[etapa]
	m.stage_idx = arenas[etapa]
	m.start_match()


## Soma os pontos da luta que acabou. Perder encerra a fenda, mas o dano causado conta.
func terminou() -> void:
	var h: Fighter = m.fighters[0]
	var r: Fighter = m.fighters[1]
	var e: Dictionary = m.est[0]
	var l := {"venceu": m.match_winner == h, "vitoria": 0, "vida": 0, "tempo": 0, "estilo": 0}
	if l.venceu:
		l.vitoria = 1000
		l.vida = roundi(clampf(h.hp / h.max_hp, 0.0, 1.0) * 800.0)
		l.tempo = roundi(clampf(m.timer / limite(), 0.0, 1.0) * 600.0)
	else:
		l.vitoria = roundi(clampf(1.0 - r.hp / r.max_hp, 0.0, 1.0) * 500.0)
	l.estilo = mini(600, e.perfeitas * 80 + e.contras * 30 + e.combo * 20)
	placar.append(l)
	total += l.vitoria + l.vida + l.tempo + l.estilo
	etapa += 1
	fechou = l.venceu and etapa >= LUTAS
	if fechou or not l.venceu:
		_guarda()


func acabou() -> bool:
	return not placar.is_empty() and (fechou or not placar[-1].venceu)


func _guarda() -> void:
	var c: Dictionary = m.fenda_rec
	if total > pontos_de(c, dia) or c.get("dia", "") != dia:
		c.dia = dia
		c.pontos = total
	c.recorde = maxi(c.get("recorde", 0), total)
	if fechou and c.get("ultimo", "") != dia:
		primeira = true
		c.seq = sequencia(c, dia) + 1
		c.fechadas = c.get("fechadas", 0) + 1
		c.ultimo = dia
	m._save_progress()
	m.conq.avalia()
