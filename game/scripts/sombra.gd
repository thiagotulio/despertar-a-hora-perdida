class_name Sombra
extends RefCounted
## "SUA SOMBRA" (Modo.SOMBRA): um rival que luta como a pessoa luta.
## Nas lutas de uma pessoa contra a CPU, tique() conta os habitos dela por lutador; fim_luta() junta com as anteriores,
## com peso maior para as recentes; jeito() vira os numeros no formato de JeitoCPU, e frases() os conta em palavras.

const MINIMO := 3       # lutas com o lutador ate a sombra dele aparecer
const MEMORIA := 0.8    # quanto as lutas antigas ainda pesam depois de uma nova
const NOME := "SUA SOMBRA"
const COR := Color(0.55, 0.78, 1.0)
const LONGE := 2.6      # daqui em diante, habilidade e "de longe"
const MODOS := [Modo.CPU, Modo.HISTORIA, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.EQUIPE, Modo.SOMBRA]  # contrato fica fora: a condicao dele muda o jeito de jogar

## Tudo o que se conta. peso: quantas lutas valem na soma; t, livre, frente, tras, guarda, canto e colado em segundos; dist somada no tempo livre.
## a_*: com que golpe abriu o ataque; longe: habilidade de longe; bloq e leva: golpes defendidos e sofridos; chance e puniu: rival aberto.
const CAMPOS := ["peso", "t", "livre", "dist", "frente", "tras", "guarda", "avanco", "esquiva", "pulo", "bloq", "leva", "longe", "ult",
	"chance", "puniu", "canto", "colado", "queda", "graca", "a_light", "a_heavy", "a_low", "a_fwd", "a_throw", "a_ar", "a_back"]
const ABERTURAS := {"a_light": "o golpe fraco", "a_heavy": "o golpe forte", "a_low": "rasteira", "a_fwd": "o golpe longo", "a_throw": "agarrão", "a_ar": "golpe no ar", "a_back": "o golpe de assinatura"}
const GOLPES := {"light1": "a_light", "heavy": "a_heavy", "low": "a_low", "fwd": "a_fwd", "back": "a_back", "throw": "a_throw", "air": "a_ar", "air3": "a_ar"}
const APANHA := [Estado.HITSTUN, Estado.BLOCKSTUN, Estado.LAUNCHED, Estado.HELD, Estado.DOWN, Estado.GETUP, Estado.FROZEN, Estado.KO]

var m: Jogo
var rec := {}           # id do lutador -> {n: lutas, CAMPOS...}
var agora := {}         # a luta em andamento
var quem := ""          # lutador da pessoa nela
var antes := [["", 0.0], ["", 0.0]]  # estado e tempo de estado de cada um no passo anterior: [pessoa, rival]
var chance := 0         # o golpe do rival em curso: 0 nada, 1 deu para punir, 2 puniu
var graca := false
var rival_antes := -1   # o rival que estava na selecao antes de o espelho tomar o lugar


func _init(jogo: Jogo) -> void:
	m = jogo


# ================================================================== contagem

## Lado da pessoa nesta luta, ou -1 se ela nao conta: treino, tutorial, dois jogadores (tambem no torneio) e lutas automaticas ficam fora.
func pessoa() -> int:
	if m.auto_mode != "" or not m.game_mode in MODOS or m.fighters.size() != 2 or m.game_mode == Modo.TORNEIO and m.torneio.n == 2:
		return -1
	for p in 2:
		if m.fighters[p].controller == null and m.fighters[1 - p].controller is FighterAI:
			return p
	return -1


func zera() -> void:
	agora = {}
	quem = ""
	antes = [["", 0.0], ["", 0.0]]
	chance = 0
	graca = false


func _mais(k: String, v := 1.0) -> void:
	agora[k] = agora.get(k, 0.0) + v


## Um passo de luta, depois que os dois se mexeram. So olha: nunca muda a luta nem sorteia nada.
func tique(dt: float) -> void:
	var p := pessoa()
	if p < 0:
		return
	var a: Fighter = m.fighters[p]
	var b: Fighter = m.fighters[1 - p]
	quem = a.data.id
	var ea: String = antes[0][0]
	var eb: String = antes[1][0]
	var novo: bool = a.state == Estado.ATTACK and (ea != Estado.ATTACK or a.st_time < antes[0][1])
	var golpe_b: bool = b.state == Estado.ATTACK and (eb != Estado.ATTACK or b.st_time < antes[1][1])
	var dist := absf(b.position.x - a.position.x)
	var lado := signf(b.position.x - a.position.x)
	_mais("t", dt)
	if a.can_act() and not b.state in APANHA:
		_mais("livre", dt)
		if a.state == Estado.BLOCK:  # defendendo, quem escolhe a distancia e o rival
			_mais("guarda", dt)
		else:
			_mais("dist", dist * dt)
		if a.state == Estado.WALK and a.vel.x != 0.0:
			_mais("frente" if signf(a.vel.x) == lado else "tras", dt)
	if a.state != ea:
		match a.state:
			Estado.JUMP when ea in [Estado.IDLE, Estado.WALK, Estado.BLOCK]:
				_mais("pulo")
				if b.state in [Estado.DOWN, Estado.GETUP] and not graca:
					graca = true
					_mais("graca")
			Estado.DASH: _mais("avanco")
			Estado.BACK: _mais("esquiva")
			Estado.BLOCKSTUN: _mais("bloq")
			Estado.HITSTUN, Estado.LAUNCHED when not ea in [Estado.HITSTUN, Estado.LAUNCHED]: _mais("leva")
	if novo:
		if a.move_name == "ult":
			_mais("ult")
		elif a.move_name in ["special", "special2"]:
			if dist >= LONGE:
				_mais("longe")
		elif ea != Estado.ATTACK and GOLPES.has(a.move_name) and not b.state in [Estado.HITSTUN, Estado.LAUNCHED, Estado.HELD]:
			_mais(GOLPES[a.move_name])
	# o rival errou ou foi defendido, e ainda volta do golpe
	if golpe_b or b.state != Estado.ATTACK:
		chance = 0
	if b.state == Estado.ATTACK and not b.move.is_empty() and chance < 2 and dist < 3.2 and b.position.y <= 0.1:
		var fim: float = b.move.startup + b.move.active
		if chance == 0 and b.st_time >= fim and fim + b.move.recovery - b.st_time > 0.12 and (a.can_act() or novo):
			chance = 1
			_mais("chance")
		if chance == 1 and novo:
			chance = 2
			_mais("puniu")
	if b.position.x * lado > Fighter.ARENA - 0.5:
		_mais("canto", dt)
		if dist < 2.2:
			_mais("colado", dt)
	if b.state == Estado.DOWN and eb != Estado.DOWN:
		_mais("queda")
		graca = false
	antes = [[a.state, a.st_time], [b.state, b.st_time]]


## A luta acabou (main.go_results, que pode passar por aqui duas vezes): junta com as anteriores e grava.
func fim_luta() -> void:
	if quem == "" or pessoa() < 0:
		zera()
		return
	var r: Dictionary = rec.get(quem, {})
	var novo := {"n": int(r.get("n", 0)) + 1}
	agora.peso = 1.0
	for k in CAMPOS:
		novo[k] = r.get(k, 0.0) * MEMORIA + agora.get(k, 0.0)
	rec[quem] = novo
	zera()
	m._save_progress()


## Le do save so o que presta. Uma ficha com qualquer numero estragado sai inteira: metade dela mentiria.
static func le(x: Variant) -> Dictionary:
	var r := {}
	if not x is Dictionary:
		return r
	for d in Roster.LIST:
		var f: Variant = x.get(d.id)
		if not f is Dictionary or not f.get("n") is int or f.n < 1:
			continue
		var l := {"n": mini(f.n, 1 << 30)}
		for k in CAMPOS:
			var v: Variant = f.get(k, 0.0)
			if (v is float or v is int) and is_finite(v) and v >= 0.0 and v < 1e6:
				l[k] = float(v)
		if l.size() == CAMPOS.size() + 1 and l.t > 0.0:
			r[d.id] = l
	return r


# ================================================================== numeros

func faltam(id: String) -> int:
	return maxi(0, MINIMO - int(rec.get(id, {}).get("n", 0)))


func pronta(id: String) -> bool:
	return faltam(id) == 0


## O lutador com que a pessoa mais lutou, ou "".
func favorito() -> String:
	var r := ""
	for d in Roster.LIST:
		if rec.has(d.id) and (r == "" or rec[d.id].n > rec[r].n):
			r = d.id
	return r


## Proporcao x de total, puxada para o comum enquanto ha poucos dados.
static func _parte(x: float, total: float, comum: float, peso := 3.0) -> float:
	return (x + comum * peso) / (total + peso)


## Distancia media de quem esta solto, sem contar a guarda. Sem dados, a do jeito comum.
static func _dist(r: Dictionary) -> float:
	return r.dist / (r.livre - r.guarda) if r.livre - r.guarda >= 1.0 else 2.4


static func _ataques(r: Dictionary) -> float:
	var s := 0.0
	for k in ABERTURAS:
		s += r[k]
	return s


## Os habitos no formato de JeitoCPU.TABELA. Os limites garantem que ate a sombra de quem ficou parado anda, ataca e larga a guarda.
static func jeito(r: Dictionary) -> Dictionary:
	var livre := maxf(r.livre, 1.0)
	var ataques := _ataques(r)
	var frente := _parte(r.frente, r.frente + r.tras, 0.6)
	var recua := 0.6 - frente  # acima de zero: anda mais para tras que o comum. Quer mais distancia do que o rival deixa
	var ritmo := ataques / livre
	var guarda := _parte(r.guarda, livre, 0.1)
	var defende := _parte(r.bloq, r.bloq + r.leva, 0.35)
	var pune := _parte(r.puniu, r.chance, 0.35)
	var ataque := clampf(ritmo * 0.45 + (frente - 0.4) * 0.7, 0.3, 0.9)
	var chao: float = r.a_light + r.a_heavy + r.a_low + r.a_throw
	var agarra := _parte(r.a_throw, chao, 0.08)
	var foge := _parte(r.esquiva, ataques + r.esquiva, 0.12)
	return {
		"est": [ataque, clampf(_parte(r.longe, r.longe + ataques, 0.12) * 2.4 + maxf(0.0, recua) * 0.7, 0.05, 0.9), clampf(defende + guarda * 0.6, 0.1, 0.85), clampf(agarra * 1.5 + foge * 1.5, 0.1, 0.9)],
		"gosta": clampf(_dist(r) + recua * 3.0, 1.0, 4.6),
		"pulo": clampf(r.pulo / livre * 0.3, 0.0, 0.2),
		"parede": clampf(_parte(r.colado, r.canto, 0.3), 0.1, 1.0),
		"provoca": clampf(_parte(r.graca, r.queda, 0.0), 0.0, 0.5),
		"espera": clampf(pune * (1.0 - ataque) + maxf(0.0, recua) * 0.7, 0.0, 0.5),
		"abre": {
			"light": clampf(_parte(r.a_light, chao, 0.7) / 0.7, 0.35, 1.4),
			"heavy": clampf(_parte(r.a_heavy, chao, 0.14) / 0.14, 0.3, 5.0),
			"low": clampf(_parte(r.a_low, chao, 0.08) / 0.08, 0.3, 6.0),
			"throw": clampf(agarra / 0.08, 0.3, 5.0),
			"fwd": clampf(_parte(r.a_fwd, ataques, 0.3) / 0.3, 0.3, 2.0),
			"back": clampf(_parte(r.a_back, ataques, 0.1) / 0.1, 0.3, 3.0),
			"dash": clampf(_parte(r.avanco, r.avanco + ataques, 0.2) / 0.2, 0.4, 2.0),
			"finta": clampf(foge / 0.12, 0.3, 3.0),
			"sai": clampf((1.0 - frente) / 0.4, 0.3, 2.0),
			"guarda": clampf(guarda / 0.1, 0.3, 2.5),
		},
	}


## Ate tres habitos, do mais marcante ao menos. Cada frase sai de uma conta; sem dados para ela, a frase nao aparece.
static func frases(r: Dictionary) -> Array:
	var l := []
	var ataques := _ataques(r)
	var minutos := maxf(r.t / 60.0, 0.01)
	if ataques >= 3.0:
		var k: String = ABERTURAS.keys().reduce(func(a, b): return b if r[b] > r[a] else a)
		l.append([0.45 + r[k] / ataques * 0.6, "Você abre com %s: %d%% das vezes." % [ABERTURAS[k], roundi(100.0 * r[k] / ataques)]])
		if k != "a_throw" and r.a_throw / ataques >= 0.2:
			l.append([0.4 + r.a_throw / ataques, "Você agarra bastante: %d%% dos ataques." % roundi(100.0 * r.a_throw / ataques)])
	else:
		l.append([0.9, "Você quase não ataca."])
	if r.bloq + r.leva >= 5.0:
		var q: float = r.bloq / (r.bloq + r.leva)
		if q < 0.2:
			l.append([1.0 - q, "Você quase não defende: %d%% dos golpes." % roundi(q * 100.0)])
		elif q > 0.45:
			l.append([0.3 + q, "Você defende %d%% dos golpes." % roundi(q * 100.0)])
	if r.pulo / minutos >= 8.0:
		l.append([minf(1.0, r.pulo / minutos / 16.0), "Você pula %d vezes por minuto." % roundi(r.pulo / minutos)])
	if r.livre >= 5.0:
		var d := _dist(r)
		if d > 3.6:
			l.append([minf(0.95, d / 5.5), "Você prefere lutar de longe."])
		elif d < 2.0 and r.frente > r.tras:
			l.append([0.7, "Você luta colado no rival."])
		elif d >= 2.0:
			l.append([0.1, "Você fica a meia distância."])
	if r.frente + r.tras >= 3.0 and r.tras > r.frente:
		l.append([0.75, "Você recua mais do que avança."])
	if r.longe >= 3.0 and r.longe > ataques * 0.35:
		l.append([0.8, "Você usa habilidades de longe."])
	if r.chance >= 4.0:
		var q: float = r.puniu / r.chance
		if q > 0.5:
			l.append([0.2 + q * 0.6, "Você pune %d%% dos erros do rival." % roundi(q * 100.0)])
		elif q < 0.15:
			l.append([0.6, "Você deixa passar os erros do rival."])
	if r.peso >= 1.0 and r.ult / r.peso >= 1.5:
		l.append([0.55, "Você solta a suprema sempre que pode." if r.ult / r.peso >= 3.0 else "Você gosta de soltar a suprema."])
	l.sort_custom(func(a, b): return a[0] > b[0])
	return l.slice(0, 3).map(func(x): return x[1])


# ================================================================== a luta

## A luta e contra o proprio lutador: guarda o rival que havia na selecao.
func espelha() -> void:
	if m.sel[1] != m.sel[0]:
		rival_antes = m.sel[1]
	m.sel[1] = m.sel[0]


## De volta a selecao: o cursor do rival volta para onde estava.
func devolve() -> void:
	if rival_antes >= 0:
		m.sel[1] = rival_antes
		rival_antes = -1


## Chamado por start_match: o rival vira a pessoa.
func arma(b: Fighter) -> void:
	b.data = b.data.duplicate()
	b.data.name = NOME
	if pronta(b.data.id):
		b.controller.proprio = jeito(rec[b.data.id])


## Janela do comeco do round: no primeiro, o que ela aprendeu.
func aviso() -> void:
	var id: String = m.fighters[1].data.id
	if m.round_num == 1 and pronta(id):
		m.show_system("[ SOMBRA ]  Ela aprendeu com você", "\n".join(frases(rec[id])), 1.5, COR)  # some antes de a luta valer (2 s)
		m.sys_panel.offset_top += 272.0  # mais linhas que as outras: desce para nao tapar o letreiro do round
		m.sys_panel.offset_bottom += 272.0
	else:
		m.show_system("[ SOMBRA ]  Round %d" % m.round_num, "Derrote a sua sombra.", 2.2, COR)


func _lutas(n: int) -> String:
	return "Falta 1 luta" if n == 1 else "Faltam %d lutas" % n


## Texto da selecao: os habitos com este lutador, ou quantas lutas faltam.
func ficha(id: String) -> String:
	if pronta(id):
		return "Ela luta como você:\n\n" + "\n\n".join(frases(rec[id]))
	return "Ela luta como você, mas ainda não conhece o seu jeito com este lutador.\n\n%s contra a CPU." % _lutas(faltam(id))


## Cartao da tela Desafios: [texto, retratos, contagem, quanto da barra].
func cartao() -> Array:
	var id := favorito()
	var prontas: int = Roster.LIST.filter(func(d): return pronta(d.id)).size()
	if prontas > 0:
		var f := frases(rec[id]).slice(0, 2)
		return ["Um rival que luta como você. " + " ".join(f), [id, id, id], "1 sombra pronta" if prontas == 1 else "%d sombras prontas" % prontas, prontas / float(Roster.LIST.size())]
	var texto := "Um rival que luta como você. Ele aprende nas suas lutas contra a CPU, três com o mesmo lutador."
	if id == "":
		return [texto, ["seo", "seo", "seo"], _lutas(MINIMO), 0.0]
	var nome: String = Roster.LIST.filter(func(d): return d.id == id)[0].name
	return [texto, [id, id, id], "%s com %s" % [_lutas(faltam(id)), nome], rec[id].n / float(MINIMO)]
