class_name Assinatura
extends RefCounted
## Golpe de assinatura: tras + forte, um por lutador, cada um com a sua mecanica. Uma instancia por lutador.
## O golpe se chama "back" e usa um desenho que ja existe (clip); o alcance sai dele, como nos outros.
## Mecanicas que se combinam nos dados do golpe (tempos em segundos desde o comeco):
## passos [[de, ate, velocidade]]: anda para a frente (+) ou para tras (-); esquiva [de, ate]: nada o acerta;
## para [de, ate]: apara o golpe de frente e devolve; rebate [de, ate]: devolve projeteis; couraca: golpes que aguenta no preparo;
## carga [espera, maximo, dano]: segurar tras carrega, e cheia quebra a defesa; finta: segurando tras neste instante, desiste e recua;
## salto: velocidade para cima; atravessa [de, ate]: passa para as costas do rival; troca: joga o rival para o outro lado;
## rouba: mana; solta [quando, o que]; volta: forte de novo emenda no golpe longo; partes: continuacoes com forte; chao: nao pega no ar;
## longe: defendido, nao da para punir com o fraco.

const DADOS := {
	"seo": {"nome": "Corta e Some", "frase": "Corta e salta para trás. Forte de novo: volta.", "tipo": "volta", "cpu": [0.0, 1.9],
		"golpe": [0.16, 0.07, 0.36, {"clip": "light1", "dmg": 46, "kb": 1.6, "stun": 0.42, "hitstop": 0.07, "cancel": "CH", "volta": true, "longe": true,
			"passos": [[0.0, 0.18, 3.4], [0.25, 0.42, -9.0]]}]},
	"yoon": {"nome": "Roda d'Água", "frase": "Gira o cajado: devolve projéteis e empurra.", "tipo": "rebate", "cpu": [0.0, 1.9],
		"golpe": [0.15, 0.20, 0.30, {"clip": "light3", "dmg": 62, "kb": 8.0, "stun": 0.45, "hitstop": 0.1, "cancel": "CH", "sfx": "hit_heavy", "rebate": [0.04, 0.42], "longe": true}]},
	"do": {"nome": "Contra-Hora", "frase": "Espera o golpe do rival e devolve na hora.", "tipo": "para", "cpu": [0.0, 2.3],
		"golpe": [0.42, 0.08, 0.34, {"clip": "special", "dmg": 66, "kb": 3.0, "stun": 0.55, "hitstop": 0.12, "cancel": "CH", "sfx": "slash_hit", "para": [0.05, 0.38],
			"passos": [[0.42, 0.50, 7.0]]}]},
	"park": {"nome": "Pêndulo", "frase": "Desvia para trás e volta com um cruzado.", "tipo": "esquiva", "cpu": [0.0, 2.2],
		"golpe": [0.33, 0.08, 0.30, {"clip": "light3", "dmg": 66, "kb": 4.0, "stun": 0.5, "hitstop": 0.11, "cancel": "CH", "sfx": "hit_heavy", "esquiva": [0.03, 0.25],
			"passos": [[0.0, 0.14, -5.0], [0.23, 0.38, 11.5]]}]},
	"sori": {"nome": "Badalada Pesada", "frase": "Segure trás para carregar. Cheia, quebra a defesa.", "tipo": "carga", "cpu": [0.0, 2.6],
		"golpe": [0.27, 0.09, 0.36, {"clip": "heavy", "dmg": 70, "kb": 4.0, "stun": 0.5, "hitstop": 0.11, "cancel": "CH", "sfx": "hit_heavy", "lunge": 0.6, "carga": [0.21, 0.65, 125.0]}]},
	"cheol": {"nome": "Aço Quente", "frase": "Aguenta um golpe no preparo e bate mais forte.", "tipo": "couraca", "cpu": [0.0, 2.0],
		"golpe": [0.32, 0.10, 0.36, {"clip": "light3", "dmg": 78, "kb": 4.0, "stun": 0.55, "hitstop": 0.13, "cancel": "CH", "sfx": "hit_heavy", "armor": true, "couraca": 1, "lunge": 1.3}]},
	"elia": {"nome": "Chão de Gelo", "frase": "Recua e deixa gelo no chão, que prende quem pisa.", "tipo": "gelo", "cpu": [0.6, 3.2],
		"golpe": [0.18, 0.10, 0.40, {"clip": "low", "dmg": 28, "kb": 2.4, "stun": 0.42, "hitstop": 0.07, "cancel": "CH", "sfx": "slash_hit", "solta": [0.24, "gelo"], "longe": true,
			"passos": [[0.28, 0.46, -7.5]]}]},
	"theo": {"nome": "Pazada", "frase": "Joga o rival longe. Na parede, ele quica.", "tipo": "parede", "cpu": [0.0, 2.1],
		"golpe": [0.21, 0.09, 0.32, {"clip": "light2", "dmg": 86, "kb": 19.0, "launch": 4.6, "hitstop": 0.13, "cancel": "CH", "sfx": "hit_heavy", "wall": true, "lunge": 0.5, "longe": true}]},
	"nara": {"nome": "Ceifa Trocada", "frase": "Engancha o rival e o joga para trás dela.", "tipo": "troca", "cpu": [0.0, 1.9],
		"golpe": [0.21, 0.08, 0.34, {"clip": "special", "dmg": 90, "kb": 2.0, "launch": 6.5, "hitstop": 0.11, "cancel": "CH", "sfx": "slash_hit", "troca": true, "lunge": 0.4}]},
	"gato": {"nome": "Bote Fingido", "frase": "Salta de barriga. Segurando trás, era só finta.", "tipo": "finta", "cpu": [1.2, 3.4],
		"golpe": [0.24, 0.30, 0.30, {"clip": "airh", "dmg": 60, "kb": 4.0, "launch": 4.4, "hitstop": 0.11, "cancel": "CH", "sfx": "choque", "finta": 0.19, "salto": 5.0,
			"passos": [[0.24, 0.56, 7.0]]}]},
	"mae": {"nome": "Tropeço Calculado", "frase": "Passa pelo rival e corta pelas costas.", "tipo": "costas", "cpu": [0.6, 2.3],
		"golpe": [0.42, 0.10, 0.30, {"clip": "light3", "dmg": 74, "kb": 2.6, "stun": 0.54, "hitstop": 0.09, "cancel": "CH", "sfx": "slash_hit", "atravessa": [0.16, 0.32], "esquiva": [0.16, 0.34]}]},
	"nano": {"nome": "Mão Ímã", "frase": "O punho de metal puxa o rival para perto.", "tipo": "ima", "cpu": [1.0, 2.2],
		"golpe": [0.22, 0.12, 0.30, {"clip": "light3", "dmg": 48, "kb": 1.0, "stun": 0.47, "hitstop": 0.09, "cancel": "CH", "sfx": "nano_metal", "pull": true, "lunge": 0.3}]},
	"rosa": {"nome": "Saída Elegante", "frase": "Salta para trás e atira uma seta curta.", "tipo": "seta", "cpu": [0.0, 3.0],
		"golpe": [0.25, 0.08, 0.34, {"clip": "special", "cancel": "CH", "solta": [0.25, "seta"], "longe": true, "passos": [[0.0, 0.22, -8.0]]}]},
	"ryu": {"nome": "Vídeo em Partes", "frase": "Aperte forte até três vezes. A parte final derruba.", "tipo": "partes", "cpu": [0.0, 1.9],
		"golpe": [0.13, 0.08, 0.30, {"clip": "light3", "dmg": 34, "kb": 1.2, "stun": 0.42, "cancel": "CH", "sfx": "slash_hit", "lunge": 0.4, "partes": [
			[0.13, 0.08, 0.30, {"clip": "light2", "dmg": 36, "kb": 1.4, "stun": 0.44, "cancel": "CH", "sfx": "hit_heavy", "lunge": 0.7}],
			[0.19, 0.14, 0.40, {"clip": "fwd", "dmg": 62, "kb": 5.0, "launch": 5.0, "hitstop": 0.12, "cancel": "CH", "sfx": "hit_heavy", "lunge": 1.4}]]}]},
	"casulo": {"nome": "Abraço de Vizinho", "frase": "Lento, mas passa pela defesa. No ar, não pega.", "tipo": "agarra", "cpu": [0.0, 2.4],
		"golpe": [0.37, 0.10, 0.32, {"clip": "throw", "dmg": 92, "kb": 2.0, "launch": 5.5, "hitstop": 0.13, "cancel": "CH", "sfx": "hit_heavy", "unblockable": true, "chao": true, "lunge": 0.9}]},
	"dami": {"nome": "Mão Leve", "frase": "O chicote rouba mana do rival, e ela recua.", "tipo": "rouba", "cpu": [0.9, 2.1],
		"golpe": [0.17, 0.10, 0.36, {"clip": "light3", "dmg": 44, "kb": 1.6, "stun": 0.42, "hitstop": 0.08, "cancel": "CH", "sfx": "slash_hit", "rouba": 14.0, "longe": true,
			"passos": [[0.32, 0.50, -7.0]]}]},
}
const FORTE := ["heavy", "fwd", "back"]

var f: Fighter
var partes: Array = []     # as continuacoes, ja medidas pelo desenho
var parte := 0
var feito := {}            # o que ja aconteceu neste golpe
var carga_t := 0.0
var passa_t := 0.0         # os dois corpos podem se cruzar
var de := 0.0
var ate := 0.0
var vira := false
var gelo := {}             # a armadilha no chao (uma por vez)
var sorte := 0.0           # sorteio da CPU para este golpe


func _init(dono) -> void:
	f = dono


## Depois de Fighter._fit: mede as continuacoes.
func prepara() -> void:
	for linha in f.moves.back.get("partes", []):
		var m := Golpes.make(linha)
		m.cancel = Golpes.CH
		f._fit("back", m)
		partes.append(m)


func reset() -> void:
	feito = {}
	parte = 0
	carga_t = 0.0
	passa_t = 0.0
	vira = false
	gelo = {}


static func nome(id: String) -> String:
	return DADOS[id].nome


## Chamado ao comecar um golpe: devolve uma copia, porque a carga e a couraca mudam os numeros.
func golpe(n: String, m: Dictionary) -> Dictionary:
	feito = {}
	parte = 0
	carga_t = 0.0
	if n != "back":
		return m
	if f.controller is FighterAI:
		sorte = randf()
	return m.duplicate()


func no_golpe() -> bool:
	return f.state == Estado.ATTACK and f.move_name == "back"


func _uma(k: String) -> bool:
	if feito.has(k):
		return false
	feito[k] = true
	return true


static func _dentro(m: Dictionary, k: String, t: float) -> bool:
	return m.has(k) and t >= m[k][0] and t < m[k][1]


func segura() -> bool:
	return f.inp.get("x", 0.0) * f.facing < -0.3


# ================================================================== a cada passo

## Todo passo da luta, em qualquer estado.
func tick(dt: float) -> void:
	passa_t = maxf(0.0, passa_t - dt)
	if not gelo.is_empty():
		if gelo.life <= 0.0:
			gelo = {}
		elif f.opp.combo_taken > 0:  # so prende quem esta solto: nada de prolongar combo
			gelo.last = gelo.t


## Dentro do golpe, antes das contas de sempre. true: o golpe mudou e este passo acabou.
func passo(dt: float) -> bool:
	if f.move_name != "back":
		return false
	var m := f.move
	var t := f.st_time
	var g := f.game
	if m.has("carga") and not feito.has("soltou") and t >= m.carga[0]:
		if segura() and carga_t < m.carga[1]:
			carga_t += dt
			f.st_time = m.carga[0]
			if fmod(carga_t, 0.16) < dt:
				g.fx.dust(f.position, 0.4)
			return false
		_solta_carga(m)
	if m.has("finta") and t >= m.finta and _uma("finta") and segura():
		f.start_dash(-f.facing)
		return true
	if m.has("salto") and t >= m.startup and _uma("salto"):
		f.vel.y = m.salto
		g.sfx("jump", -5.0, 0.1, 0.9)
	if _dentro(m, "esquiva", t):
		f.invuln = maxf(f.invuln, 0.03)
		if _uma("vulto"):
			g.fx.afterimage(f)
	if _dentro(m, "rebate", t):
		_rebate()
	if m.has("atravessa") and t >= m.atravessa[0] and not feito.has("chegou"):
		_atravessa(m, t)
	if m.get("chao", false) and _uma("aviso"):  # a defesa nao segura: avisa em vermelho
		g.fx.glow_burst(f.position + Vector3(f.facing * 0.5, 1.4, -0.2), Color(1.0, 0.2, 0.15), 0.8)
		g.sfx("burst", -8.0, 0.05, 0.7)
	if m.has("solta") and t >= m.solta[0] and _uma("solta"):
		call("_" + m.solta[1])
	if f.buffer in FORTE and (f.move_connected and t >= m.startup or t >= m.startup + m.active):
		if m.get("volta", false) and t >= 0.30 and f.opp.combo_taken < 4:  # so no comeco: senao o combo nao acabava
			f.buffer = ""
			f.start_move("fwd")
			return true
		if parte < partes.size():
			f.buffer = ""
			_proxima()
			return true
	return false


## Velocidade de lado neste instante, para os golpes com "passos".
func anda(m: Dictionary, t: float) -> float:
	for p in m.passos:
		if t >= p[0] and t < p[1]:
			if p[2] < 0.0 and _uma("recuo"):
				f.game.fx.dust(f.position, 0.6)
				f.game.fx.afterimage(f)
				f.game.sfx("jump", -9.0, 0.1, 1.5)
			if p[2] > 0.0 and encostado():
				return 0.0
			return f.facing * p[2]
	return move_toward(f.vel.x, 0.0, 0.6) if f.position.y <= 0.0 else f.vel.x


func encostado() -> bool:
	var d: float = (f.opp.position.x - f.position.x) * f.facing
	return d > 0.0 and d < 0.8 and f.opp.position.y < 1.2


func _solta_carga(m: Dictionary) -> void:
	feito.soltou = true
	var k := clampf(carga_t / m.carga[1], 0.0, 1.0)
	m.dmg = lerpf(m.dmg, m.carga[2], k)
	if k >= 0.98:
		m.quebra = true
		m.launch = 6.0
		m.hitstop = 0.16
		f.game.fx.spark(f.position + Vector3(-f.facing * 0.6, 1.4, 0.2), f.data.color, 0, true)
		f.game.fx.glow_burst(f.position + Vector3(-f.facing * 0.6, 1.4, -0.2), f.data.color, 0.9)
		f.game.sfx("perfect", -5.0, 0.0, 0.7)


## Corre ate as costas do rival. Sem espaco atras dele (parede) ou longe demais, para na frente.
func _atravessa(m: Dictionary, t: float) -> void:
	var o := f.opp
	if _uma("corre"):
		var vao: float = (o.position.x - f.position.x) * f.facing
		var alem: float = o.position.x + f.facing * 1.05
		de = f.position.x
		vira = vao > 0.0 and vao < 2.5 and absf(alem) <= Fighter.ARENA - 0.1 and o.position.y < 1.6 and not o.state in [Estado.DOWN, Estado.GETUP]
		ate = alem if vira else clampf(de + f.facing * (clampf(vao - 0.95, 0.0, 1.8) if vao > 0.0 else 1.8), -Fighter.ARENA, Fighter.ARENA)
		f.game.fx.afterimage(f)
		f.game.fx.dust(f.position, 0.7)
		f.game.sfx("jump", -7.0, 0.1, 1.4)
	if vira:
		passa_t = 0.05
	var k := clampf((t - m.atravessa[0]) / (m.atravessa[1] - m.atravessa[0]), 0.0, 1.0)
	f.position.x = lerpf(de, ate, k)
	if k >= 1.0:
		feito.chegou = true
		f.face_opp()
		f.game.fx.afterimage(f)


func _proxima() -> void:
	f.move = partes[parte].duplicate()
	parte += 1
	f.face_opp()
	f.hits_in_move = 0
	f.last_hit_t = -10.0
	f.move_connected = false
	f.arc_done = false
	f.events_done = {}
	f.st_time = 0.0
	f.game.vozes.golpe(f, "back")


## Projetil que encosta no cajado volta para quem atirou; o que segue um caminho proprio se desfaz.
func _rebate() -> void:
	var g := f.game
	var tela := Rect2(f.position.x + (-0.4 if f.facing > 0 else -1.7), f.position.y, 2.1, 2.2)
	for h in g.hazards:
		if h.owner == f or h.t < h.delay or h.life <= 0.0 or h.cost >= 100.0 or not (h.projectile or h.get("fuse", false)) or not tela.intersects(g._haz_rect(h)):
			continue
		g.fx.spark(h.pos, f.data.color, f.facing, true)
		g.sfx("block", 0.0, 0.04, 1.3)
		g.shake(0.1)
		if h.has("path") or h.get("fuse", false) or absf(h.vel.x) < 1.0:
			h.on_end = null
			h.hits = 0
			h.projectile = false
			h.fuse = false
			h.life = 0.0
			continue
		h.owner = f
		h.vel.x = f.facing * absf(h.vel.x) * 1.1
		h.dir = f.facing
		h.life = maxf(h.life, 1.4)
		h.count = 0
		h.hits = 1
		h.last = -99.0
		h.src = "back"
		h.erase("pull")
		if is_instance_valid(h.node):
			if h.node is Sprite3D:
				h.node.flip_h = not h.node.flip_h
			else:
				h.node.rotation.y += PI


func _gelo() -> void:
	if not gelo.is_empty():
		gelo.life = 0.0
	var g := f.game
	var x := clampf(f.position.x + f.facing * 1.3, -g.STAGE_HALF, g.STAGE_HALF)
	var n := Node3D.new()
	for i in 3:
		var s: Sprite3D = g.fx.prop("gelo", 0.42, false)
		s.position = Vector3((i - 1) * 0.36, 0.2 + 0.07 * (i % 2), 0.12)
		s.rotation.z = PI * 0.5 + (i - 1) * -0.35
		n.add_child(s)
	g.sfx("magic", -5.0, 0.05, 1.6)
	gelo = {"owner": f, "node": n, "pos": Vector3(x, 0.0, 0.1), "half": Vector2(0.5, 0.3), "dmg": 18.0, "kb": 0.0, "stun": 0.3, "freeze": 0.32,
		"delay": 0.05, "life": 2.0, "dir": f.facing, "hitstop": 0.08, "cost": 0.0, "src": "back", "sfx": "slash_hit"}
	gelo.on_end = func(h: Dictionary) -> void: g.fx.spark(h.pos + Vector3(0, 0.3, 0.1), Color(0.6, 0.9, 1.0), 0)
	g.add_hazard(gelo)


func _seta() -> void:
	var g := f.game
	var n: Sprite3D = g.fx.prop("rosa_seta", 0.9, false)
	n.flip_h = f.facing < 0
	var p := f.position + Vector3(f.facing * 1.3, 1.2, 0.1)
	g.sfx("rosa_seta", -2.0, 0.05, 1.15)
	g.fx.spark(p, f.data.color, f.facing)
	g.add_hazard({"owner": f, "node": n, "pos": p, "vel": Vector3(f.facing * 14.0, 0, 0), "half": Vector2(0.32, 0.12), "dmg": 38.0, "kb": 2.0, "stun": 0.42,
		"life": 0.32, "projectile": true, "hitstop": 0.07, "cost": 0.0, "src": "back", "sfx": "slash_hit"})


# ================================================================== contato

## O golpe entrou (ou foi defendido).
func acertou(res: String) -> void:
	if f.move_name != "back" or res != "hit":
		return
	var o := f.opp
	if f.move.get("troca", false) and o.state == Estado.LAUNCHED and o.hp > 0.0 and o.invuln <= 0.0:
		var voo := 2.0 * 7.6 / o.grav
		var x := clampf(f.position.x - f.facing * 1.5, -Fighter.ARENA, Fighter.ARENA)
		o.vel = Vector3((x - o.position.x) / voo, 7.6, 0)
		passa_t = voo
	if f.move.has("rouba") and o.meter > 0.0:
		var v := minf(f.move.rouba, o.meter)
		o.meter -= v
		f.game.regras._ganha(f, v)
		f.game._tag(f.pid, "MANA ROUBADA!")


## Alguem acertou quem esta com a espada em guarda: anula o golpe e devolve o corte. Agarrao, suprema e golpe pelas costas passam.
func aparou(att: Fighter, mv: Dictionary, at: Vector3, dir: int) -> bool:
	if not no_golpe() or not _dentro(f.move, "para", f.st_time) or dir != -f.facing or mv.get("throw", false) or mv.get("unblockable", false) or mv.get("cost", 0.0) >= 100.0:
		return false
	var g := f.game
	f.st_time = f.move.startup
	f.invuln = maxf(f.invuln, 0.15)
	f.move.dmg = f.move.dmg * 1.3
	if mv.has("startup") and att.state == Estado.ATTACK:
		att.stun = 0.45
		att.vel.x = 0.0
		att.set_state(Estado.HITSTUN)
		att.model.visible = true
	g.fx.clock_face(f.position + Vector3(0, 1.1, 0), f.data.color)
	g.fx.spark(at, f.data.color, 0, true)
	g.golpe_som.toca("defesa_arma", 2.0)
	g.hitstop = 0.14
	g._tag(f.pid, "CONTRA-HORA!")
	return true


## A couraca segurou um golpe: gasta, e a lamina esquenta.
func aguentou() -> void:
	if not no_golpe() or not f.move.has("couraca"):
		return
	f.move.couraca -= 1
	f.move.dmg = f.move.dmg * 1.3
	if f.move.couraca <= 0:
		f.move.armor = false
	f.game.fx.glow_burst(f.position + Vector3(0, 1.3, -0.2), Color(1.0, 0.5, 0.15), 0.9)


# ================================================================== CPU

## Chance de abrir com ele agora, pelo que ela enxerga do rival (0 = nem pensar).
func vontade(ia: FighterAI, dist: float) -> float:
	var d: Dictionary = DADOS[f.data.id]
	if dist < d.cpu[0] or dist > d.cpu[1]:
		return 0.0
	var o := f.opp
	var frente := signf(o.position.x - f.position.x)
	var v: String = ia.visto.s
	var vem: bool = v in [Estado.ATTACK, Estado.DASH] or v == Estado.WALK and ia.visto.vx * frente < 0.0
	var fecha: bool = v in [Estado.BLOCK, Estado.BLOCKSTUN]
	if v in [Estado.DOWN, Estado.GETUP, Estado.KO] and d.tipo != "carga" and d.tipo != "gelo":
		return 0.0
	match d.tipo:
		"para": return 0.3 if vem else 0.03
		"esquiva", "couraca": return 0.26 if vem else 0.08
		"carga": return 0.4 if fecha else 0.2 if v in [Estado.DOWN, Estado.GETUP] else 0.08
		"gelo": return 0.12 if gelo.is_empty() else 0.0
		"parede": return 0.3 if o.position.x * frente > Fighter.ARENA - 4.0 else 0.11
		"troca": return 0.45 if ia._encurralado(f, -frente) else 0.17
		"costas": return 0.07 + 0.3 * ia.defende + (0.15 if fecha else 0.0)
		"agarra": return 0.05 + 0.3 * ia.defende + (0.3 if fecha else 0.0)
		"rouba": return 0.22 if o.meter >= 14.0 else 0.08
		"seta", "volta": return 0.0 if ia._encurralado(f, -frente) and d.tipo == "seta" else 0.22 if vem else 0.13
		"rebate": return 0.16
	return 0.2


## O que ela segura ou aperta no meio do golpe: carga, finta e continuacoes.
func cpu(out: Dictionary, ia: FighterAI) -> void:
	if not no_golpe():
		return
	var o := f.opp
	var d := absf(o.position.x - f.position.x)
	match DADOS[f.data.id].tipo:
		"carga":
			var v: String = ia.visto.s
			if v != Estado.ATTACK and v != Estado.DASH and (v in [Estado.BLOCK, Estado.BLOCKSTUN, Estado.DOWN, Estado.GETUP] or d > 2.3 and sorte < 0.6):
				out.x = -float(f.facing)
		"finta":
			if sorte < 0.15 + 0.2 * ia.level:
				out.x = -float(f.facing)
		"partes", "volta":
			if f.st_time < f.move.startup + f.move.active or feito.has("cpu%d" % parte):
				return
			feito["cpu%d" % parte] = true
			var entrou: bool = f.move_connected and o.state == Estado.HITSTUN
			out.heavy = randf() < (0.3 + 0.7 * ia.level if entrou else 0.15 * ia.level)
