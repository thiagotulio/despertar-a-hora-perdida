class_name Contratos
extends RefCounted
## Modo Contratos (Modo.CONTRATO): lutas curtas feitas a mão, de um round, com uma condicao e tres estrelas.
## Os dados ficam em contratos_lista.gd. Cada estrela pede a anterior: 1 = cumpriu, 2 = com a meta extra, 3 = com a dificil tambem.
## O que se mede sai de m.est, somado entre os rivais de uma sequencia. O modo nao entra nas conquistas nem no registro.

const ABRE := 9              # estrelas do rank anterior que abrem o seguinte
const POR_RANK := 6
const FRACOS := ["light1", "light2", "light3", "air", "air2"]
const MAGIAS := ["special", "special2", "ult"]
const VERDE := Color(0.55, 1.0, 0.6)
const FALHOU := Color(1.0, 0.45, 0.4)
const OURO := Color(1.0, 0.82, 0.3)

## medida -> [uma vez, varias vezes, nome curto do placar]
const TEXTO := {
	"vida": ["", "Termine com %d%% da vida ou mais", "Vida"],
	"combo": ["", "Faça um combo de %d golpes", "Combo"],
	"agarroes": ["Acerte um agarrão", "Acerte %d agarrões", "Agarrões"],
	"perfeitas": ["Faça uma Hora Perdida", "Faça %d Horas Perdidas", "Horas Perdidas"],
	"contras": ["Acerte um contra-golpe", "Acerte %d contra-golpes", "Contra-golpes"],
	"paredes": ["Jogue o rival na parede", "Jogue o rival na parede %d vezes", "Paredes"],
	"quebras": ["Quebre a defesa do rival", "Quebre a defesa do rival %d vezes", "Defesas quebradas"],
	"desperto": ["Use o Despertar", "", "Despertar"],
	"fim_suprema": ["Derrube o rival com a suprema", "", "Final com a suprema"],
	"fim_agarrao": ["Derrube o rival com um agarrão", "", "Final com agarrão"],
}
## Metas de teto: [quando o teto e zero, quando nao e, nome curto]. Passou, perdeu.
const TETO := {
	"tempo": ["", "Vença em até %d segundos", "Tempo"],
	"sofridos": ["Não leve nenhum golpe", "Leve no máximo %d golpes", "Golpes levados"],
	"pulos": ["Não pule", "Pule no máximo %d vezes", "Sem pular"],
	"pesados": ["Acerte só golpes fracos", "", "Só golpes fracos"],
	"magias": ["Não acerte habilidades nem a suprema", "", "Sem magia"],
}

static var aberto := 0       # contrato marcado na lista

var m: Jogo
var c := {}                  # contrato escolhido
var idx := 0
var etapa := 0
var soma := {}               # medidas dos rivais que ja cairam
var tempo := 0.0
var fio := {}                # vida (fracao) e mana que passam para o proximo rival
var regra: Fenda = null
var ultimo := ""             # golpe que tirou vida do rival por ultimo
var ganhou := 0              # estrelas desta tentativa
var antes := 0               # estrelas que ja tinha
var abriu := -1              # rank que esta tentativa abriu
var avisou := false


## A CPU que se fecha: segura a defesa dois segundos em cada tres, sem buscar a Hora Perdida.
class Trancado extends FighterAI:
	var rel := 0.0

	func get_input(f: Fighter, g: Jogo, dt: float) -> Dictionary:
		var d := super(f, g, dt)
		rel += dt
		if fmod(rel, 3.0) < 2.0 and absf(f.opp.position.x - f.position.x) < 3.5 and (f.can_act() or f.state == Estado.BLOCKSTUN):
			return {"block": true, "late": true}
		return d


## A CPU que faz o papel do jogador em --contratos: respeita as proibicoes e tenta as metas mais especificas.
class Obediente extends FighterAI:
	var k: Contratos
	var tenta := 0.0

	func _quer(nome: String) -> bool:
		return (k.c.base + [k.c.extra, k.c.dificil]).any(func(q: Array) -> bool: return q[0] == nome and not k.vale(q))

	func get_input(f: Fighter, g: Jogo, dt: float) -> Dictionary:
		var d := super(f, g, dt)
		var o: Fighter = f.opp
		var fora := []
		tenta -= dt
		for q in k.c.base:
			fora += {"pulos": ["jump"], "pesados": ["heavy", "special", "ult", "throw"], "magias": ["special", "ult"]}.get(q[0], [])
		var fim: bool = _quer("fim_agarrao") and o.hp < 110.0
		if fim:
			fora += ["light", "heavy", "special", "ult"]
		for b in fora:
			d.erase(b)
		var perto: bool = absf(o.position.x - f.position.x) < 1.3 and o.position.y < 0.1
		if (fim or _quer("agarroes")) and perto and f.can_act() and tenta <= 0.0 and not o.state in [Estado.HITSTUN, Estado.DOWN, Estado.GETUP]:
			tenta = 0.8
			return {"throw": true, "x": float(f.facing)}
		if _quer("perfeitas") and f.can_act() and o.state == Estado.ATTACK and o.move.get("dmg", 0.0) > 0.0:
			return {"block": o.st_time > o.move.startup - 0.07}
		return d


func _init(jogo: Jogo) -> void:
	m = jogo


# ------------------------------------------------------------------ dados

static func lutador(id: String) -> int:
	for i in Roster.LIST.size():
		if Roster.LIST[i].id == id:
			return i
	return -1


static func arena(id: String) -> int:
	for i in Roster.STAGES.size():
		if Roster.STAGES[i].id == id:
			return i
	return -1


## Le do save so contratos que existem, com 1 a 3 estrelas.
static func le(x: Variant) -> Dictionary:
	var r := {}
	if x is Dictionary:
		for d in ContratosLista.LISTA:
			var v: Variant = x.get(d.id)
			if v is int or v is float and is_finite(v):
				if int(v) >= 1:
					r[d.id] = mini(int(v), 3)
	return r


static func estrelas_do_rank(rec: Dictionary, r: int) -> int:
	var n := 0
	for d in ContratosLista.LISTA:
		if d.rank == r:
			n += rec.get(d.id, 0)
	return n


## Um rank so abre se todos os de baixo tambem estiverem abertos.
static func rank_aberto(rec: Dictionary, r: int) -> bool:
	for i in r:
		if estrelas_do_rank(rec, i) < ABRE:
			return false
	return true


static func total(rec: Dictionary) -> int:
	var n := 0
	for id in rec:
		n += rec[id]
	return n


static func texto_meta(q: Array) -> String:
	var teto: bool = q[1] == "<="
	var t: Array = TETO[q[0]] if teto else TEXTO[q[0]]
	var s: String = t[0] if q[2] == (0 if teto else 1) and t[0] != "" else t[1]
	return s % q[2] if "%d" in s else s


## As tres metas por extenso.
static func metas(d: Dictionary) -> Array:
	var s := "Sobreviva %d segundos" % d.sobrevive if d.has("sobrevive") else "Vença a luta" if d.r.size() == 1 else "Vença %d rivais seguidos, com a mesma vida" % d.r.size()
	for q in d.base:
		s += ". " + texto_meta(q)
	return [s, texto_meta(d.extra), texto_meta(d.dificil)]


## Tres linhas curtas sobre as condicoes da luta, para a lista.
static func avisos(d: Dictionary) -> String:
	var l := []
	if d.has("vida"):
		l.append("Você começa com %d%% da vida" % roundi(d.vida * 100.0))
	if d.has("mana"):
		l.append("Você começa com %d de mana" % d.mana)
	if d.has("limite"):
		l.append("Relógio de %d segundos" % d.limite)
	if d.has("regra"):
		l.append("Regra da Fenda: " + _regra(d.regra)[1])
	if d.has("tranca"):
		l.append("O rival quase não sai da defesa")
	if d.has("canto"):
		l.append("A luta começa perto da parede")
	return "  •  ".join(l)


static func _regra(id: String) -> Array:
	for r in Fenda.REGRAS:
		if r[0] == id:
			return r
	return []


# ------------------------------------------------------------------ entrar e sair

func abre_lista() -> void:
	m.game_mode = Modo.CONTRATO
	m.torre = null
	m.fenda = null
	m.clear_fighters()
	m.clear_hud()
	m.play_music("menu")
	m.abre(TelaContratos.new(), "contratos")


## Entra num contrato da lista. Lutador livre passa pela selecao.
func escolhe(i: int) -> void:
	idx = i
	aberto = i
	c = ContratosLista.LISTA[i]
	m.game_mode = Modo.CONTRATO
	if c.h == "":
		m.go_select()
		return
	m.sel[0] = lutador(c.h)
	m.cor = [m.cor_de(0), 0]
	lutar()


## Do comeco, com o lutador que ja esta em m.sel[0].
func lutar() -> void:
	m.game_mode = Modo.CONTRATO
	zera()
	m.start_match()


func zera() -> void:
	etapa = 0
	soma = {}
	tempo = 0.0
	fio = {}
	ganhou = 0
	abriu = -1
	avisou = false
	antes = m.contratos_rec.get(c.id, 0)
	regra = null
	if c.has("regra"):
		regra = Fenda.new(m)
		regra.regra = _regra(c.regra)
		regra.extra = regra.regra
	_escala()


func _escala() -> void:
	ultimo = ""
	m.sel[1] = lutador(c.r[etapa])
	m.stage_idx = arena(c.arena)


## O contrato seguinte, se ja estiver aberto; senao -1.
func proximo() -> int:
	var i := idx + 1
	return i if i < ContratosLista.LISTA.size() and rank_aberto(m.contratos_rec, ContratosLista.LISTA[i].rank) else -1


# ------------------------------------------------------------------ na luta

func limite() -> float:
	return float(c.get("sobrevive", c.get("limite", regra.limite() if regra else m.ROUND_TIME)))


func arma(h: Fighter, r: Fighter) -> void:
	r.controller = Trancado.new(c.nivel) if c.has("tranca") else FighterAI.new(c.nivel)
	r.max_hp *= c.get("vida_r", 1.0)
	if m.auto_mode == "--contratos":
		h.controller = Obediente.new(1.0)
		h.controller.k = self
	if regra:
		regra.arma_regra(h, r)


## Comeco do round, depois de encher a vida.
func entra() -> void:
	var h: Fighter = m.fighters[0]
	if regra:
		regra.entra()
	m.timer = limite()
	h.hp = h.max_hp * fio.get("vida", c.get("vida", 1.0))
	h.meter = fio.get("mana", float(c.get("mana", 0)))
	if c.has("canto"):
		h.position.x = 4.2
		m.fighters[1].position.x = 9.0


func aviso() -> void:
	var mt := metas(c)
	m.show_system("[ CONTRATO ]  %s" % c.nome, mt[0] + "." if etapa == 0 else "Rival %d de %d: %s." % [etapa + 1, c.r.size(), m.fighters[1].data.name], 2.0, ContratosLista.RANKS[c.rank][2])


func titulo() -> String:
	return "RIVAL %d DE %d" % [etapa + 1, c.r.size()] if c.r.size() > 1 else "CONTRATO " + codigo()


func codigo() -> String:
	return "%s-%d" % [ContratosLista.RANKS[c.rank][0], idx % POR_RANK + 1]


func tick(dt: float) -> void:
	tempo += dt
	if regra:
		regra.tick(dt)
	if estourou():
		encerra(false)
	elif not avisou and not c.base.is_empty() and c.base.all(func(q: Array) -> bool: return q[1] == ">=" and vale(q)):
		avisou = true
		m.sfx("meter_full", 0.0, 0.0)
		m._tag(0, "META CUMPRIDA!")


## Um golpe entrou (Regras.apply_hit). Devolve o dano final.
func ajusta(att: Fighter, def: Fighter, dmg: float, mv: Dictionary) -> float:
	if att.pid == 0:
		var n: String = att.move_name if mv.has("startup") else mv.get("src", "")
		ultimo = n
		if not n in FRACOS:
			m.conq.conta("pesados", att)
		if MAGIAS.any(func(x: String) -> bool: return n.begins_with(x)):
			m.conq.conta("magias", att)
	return regra.ajusta(att, def, dmg) if regra else dmg


func desgaste() -> float:
	return regra.desgaste() if regra else 1.0


## Uma meta de teto da base estourou: o contrato acaba ali.
func estourou() -> bool:
	return c.base.any(func(q: Array) -> bool: return q[1] == "<=" and not vale(q))


## O relogio zerou. Em quem so precisa sobreviver, e vitoria.
func tempo_acabou() -> bool:
	if c.has("sobrevive"):
		encerra(true)
		return true
	return false


## Acaba a luta sem nocaute.
func encerra(ok: bool) -> void:
	m.match_winner = m.fighters[0 if ok else 1]
	m.round_state = "over"
	m.round_t = 0.0
	for f in m.fighters:
		f.buffer = ""
	m.announce(frase(), VERDE if cumpriu() else FALHOU, 668.0)
	m.sfx("system")


## O aviso do fim da luta.
func frase() -> String:
	return "PRÓXIMO RIVAL!" if segue() else "CONTRATO CUMPRIDO!" if cumpriu() else "CONTRATO FALHOU!"


## Venceu este, e ainda ha outro na fila.
func segue() -> bool:
	return m.match_winner == m.fighters[0] and etapa < c.r.size() - 1 and not estourou()


# ------------------------------------------------------------------ medidas

func medida(k: String) -> int:
	var h: Fighter = m.fighters[0]
	var r: Fighter = m.fighters[1]
	match k:
		"vida": return ceili(clampf(h.hp / h.max_hp, 0.0, 1.0) * 100.0 - 0.001)
		"tempo": return ceili(tempo - 0.001)
		"desperto": return maxi(int(h.despertou), soma.get(k, 0))
		"combo": return maxi(m.est[0].combo, soma.get(k, 0))
		"sofridos": return m.est[1].golpes + soma.get(k, 0)
		"fim_suprema": return int(r.hp <= 0.0 and r.hurt_by_ult)
		"fim_agarrao": return int(r.hp <= 0.0 and ultimo == "throw")
	return m.est[0].get(k, 0) + soma.get(k, 0)


func vale(q: Array) -> bool:
	return medida(q[0]) <= q[2] if q[1] == "<=" else medida(q[0]) >= q[2]


func cumpriu() -> bool:
	return m.match_winner == m.fighters[0] and c.base.all(vale)


## Estrelas se a luta acabasse agora com vitoria.
func parcial() -> int:
	if not c.base.all(vale):
		return 0
	return 1 if not vale(c.extra) else 2 if not vale(c.dificil) else 3


## Progresso curto de uma meta.
func curto(q: Array) -> String:
	var v := medida(q[0])
	if q[1] == "<=":
		return TETO[q[0]][2] if q[2] == 0 else "%s %d/%d" % [TETO[q[0]][2], v, q[2]]
	if q[0] == "vida":
		return "Vida %d%% (meta %d%%)" % [v, q[2]]
	return TEXTO[q[0]][2] if TEXTO[q[0]][1] == "" else "%s %d/%d" % [TEXTO[q[0]][2], mini(v, q[2]), q[2]]


## Linha do placar: a condicao e a proxima estrela.
func progresso() -> String:
	var l := []
	if c.has("sobrevive"):
		l.append("Sobreviva")
	for q in c.base:
		if q[1] == "<=" or not vale(q):
			l.append(curto(q))
	if l.is_empty() or not c.base.any(func(q: Array) -> bool: return q[1] == ">=" and not vale(q)):
		var p := parcial()
		if p == 1 or p == 2:
			l.append(curto(c.extra if p == 1 else c.dificil))
		elif l.is_empty():
			l.append("Vença")
	return "   •   ".join(l)


# ------------------------------------------------------------------ fim

func terminou() -> void:
	if segue():
		var h: Fighter = m.fighters[0]
		for k in ["combo", "desperto", "sofridos"]:
			soma[k] = medida(k)
		for k in m.est[0]:
			if not k in ["combo", "dano", "neste"]:
				soma[k] = soma.get(k, 0) + m.est[0][k]
		fio = {"vida": clampf(h.hp / h.max_hp, 0.01, 1.0), "mana": h.meter}
		etapa += 1
		_escala()
		m.start_match()
		return
	ganhou = parcial() if cumpriu() else 0
	var rec: Dictionary = m.contratos_rec
	var tinha: int = 0 if c.rank == 3 or rank_aberto(rec, c.rank + 1) else 1
	if ganhou > rec.get(c.id, 0):
		rec[c.id] = ganhou
		if tinha == 1 and rank_aberto(rec, c.rank + 1):
			abriu = c.rank + 1
		m._save_progress()
	m.play_music("vitoria" if ganhou > 0 else "menu")
	m.abre(TelaContratoFim.new(), "results")
