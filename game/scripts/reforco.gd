class_name Reforco
extends RefCounted
## Habilidades reforcadas: habilidade + golpe forte juntos, por 50 de mana. Uma instancia por lutador.
## O golpe continua com o nome "special" ou "special2" (som, voz, estatisticas e desafios nao mudam); so ganha a marca "ex".
## Cada evento ev_x do golpe vira <id>_x aqui, se existir; senao, roda o normal.

const CUSTO := 50.0
const JUNTOS := 4         # quadros de folga entre os dois botoes

## O que muda no proprio golpe. O resto do reforco mora nos eventos la embaixo.
const MUDA := {
	"seo": {"special": {"dmg": 80}},
	"park": {
		"special": {"last_kb": 12.0, "last_launch": 6.5, "wall": true, "last_dmg": 34},
	},
	"gato": {"special2": {"events": [[0.0, "ev_yawn"], [0.24, "ev_nap"], [0.26, "ev_sonho"]]}},
	"dami": {"special2": {"events": [[0.14, "ev_hook"], [0.36, "ev_solta"]]}},
	"rosa": {"special2": {"events": [[0.0, "ev_abre"], [0.56, "ev_leque"]]}},
}
## O que cada reforco faz, para o Como Jogar: [primeira, segunda].
const TEXTOS := {
	"seo": ["Um eco corta pelo outro lado logo depois.", "Cinco cartas, que perseguem um pouco."],
	"yoon": ["A orbe vai longe e volta para a mão.", "Três gêiseres seguidos, atrás do rival."],
	"do": ["A lâmina para no ar e dispara de novo.", "Quando o tempo volta, a hora explode."],
	"park": ["O último soco joga o rival na parede.", "Ao cair, treme o chão para os dois lados."],
	"cheol": ["Sete colunas, que atravessam a tela.", "O fogo também explode em volta dele."],
	"elia": ["Uma segunda lança cai pelas costas.", "Deixa três raios caindo pelo caminho."],
	"theo": ["O muro anda e empurra o rival.", "Três dinamites: perto, no meio e longe."],
	"nara": ["Rouba vida e mana de quem puxar.", "Duas sombras, uma de cada lado."],
	"gato": ["Três raios caem no fim.", "Sonha com tempestade: raios no rival."],
	"mae": ["As pétalas dão meia-volta e cortam outra vez.", "Escapa sozinha de três golpes."],
	"nano": ["Dois enxames, um de cada lado.", "O holograma explode ao sumir."],
	"rosa": ["A seta bate três vezes nas bordas.", "Termina atirando três setas em leque."],
	"ryu": ["Dois drones, duas fotos.", "O último presente é um pato gigante."],
	"casulo": ["No fim, arremessa o rival na parede.", "Os espinhos correm até longe."],
	"dami": ["As três relíquias de uma vez.", "Solta uma ânfora de areia no caminho."],
	"sori": ["O sino bate duas vezes.", "Longe, o malho bate no chão e badala."],
}

var f: Fighter
var forte := 99            # quadros desde que cada botao foi apertado
var hab := 99
var qual := "special"
var pede_t := 0.0          # o que esta guardado no buffer e o reforcado
var rastro := 0.0
var onda := 0              # Gancho do Park: 1 armado, 2 no ar
var doses := 0             # Gole da Mae: quantas esquivas ainda faltam
var passos: Array = []     # [golpe solto, o que ele faz a cada quadro]
var usou := false          # a ultima habilidade saiu reforcada (os desafios conferem)


func _init(dono) -> void:
	f = dono


func reset() -> void:
	forte = 99
	hab = 99
	pede_t = 0.0
	onda = 0
	doses = 0
	usou = false
	passos.clear()


# ================================================================== comando

## Ve se habilidade e forte chegaram juntos, em qualquer ordem. true: ja resolveu os botoes deste quadro.
func ouve() -> bool:
	forte += 1
	hab += 1
	var k: bool = f.inp.get("heavy", false)
	var l: bool = f.inp.get("special", false)
	if not k and not l:
		return false
	pede_t = 0.0
	if k:
		forte = 0
	if l:
		hab = 0
		qual = "special2" if f.inp.get("block", false) else "special"
	if maxi(forte, hab) > JUNTOS or f.position.y > 0.0:
		return false
	forte = 99
	hab = 99
	if f.state == Estado.ATTACK and f.st_time <= 0.09 and f.hits_in_move == 0:
		if f.move_name in ["special", "special2"]:  # a habilidade saiu um instante antes: vira a reforcada
			if not f.move.has("ex"):
				_vira()
			return true
		if f.move_name in ["heavy", "fwd", "low", "back"] and f.meter >= f.moves[qual].cost:  # o forte saiu antes: da lugar a ela
			pede_t = 0.1
			f.buffer = ""
			return f.start_move(qual)
	f.buffer = qual
	f.buffer_t = 0.2
	pede_t = 0.21
	return true


func _pode(n: String) -> bool:
	return not (n == "special2" and f.data.id == "nano" and not f.mod.copia.is_empty())  # voltar ao holograma e de graca


## Chamado ao comecar um golpe: devolve a versao reforcada se foi ela que pediram e ha mana.
func golpe(n: String, m: Dictionary) -> Dictionary:
	onda = 0
	if n in ["special", "special2"]:
		usou = false
	if not n in ["special", "special2"] or pede_t <= 0.0 or f.meter < CUSTO or not _pode(n):
		return m
	pede_t = 0.0
	return _faz(n, m)


func _faz(n: String, m: Dictionary) -> Dictionary:
	var x := m.duplicate()
	x.merge(MUDA.get(f.data.id, {}).get(n, {}), true)
	x.cost = CUSTO
	x.ex = true
	usou = true
	if f.data.id == "park" and n == "special2":
		onda = 1
	_clarao()
	return x


func _vira() -> void:
	var paga: float = f.move.cost
	if f.meter + paga < CUSTO or not _pode(f.move_name):
		return
	f.move = _faz(f.move_name, f.move)
	f.meter += paga - CUSTO
	f.events_done = {}
	f.game.announce_skill(f, f.data[f.move_name] + "+")


func _clarao() -> void:
	var g = f.game
	var c: Color = f.data.color
	g.flash(0.22, c)
	g.fx.glow_burst(f.position + Vector3(0, 1.1, 0.15), c, 1.0)
	g.fx.spark(f.position + Vector3(0, 1.1, 0.2), c.lerp(Color.WHITE, 0.5), 0, true)
	g.fx.mark(f.position, c, 1.1, 0.25)
	g.sfx("burst", -9.0, 0.03, 1.7)
	rastro = 0.0


## Quando a CPU pede uma habilidade, as vezes junta o forte.
func cpu(out: Dictionary, nivel: float) -> void:
	if out.special and f.meter >= CUSTO and randf() < nivel * (0.25 if f.meter >= 100.0 else 0.6):
		out.heavy = true


# ================================================================== a cada quadro

func tick(dt: float) -> void:
	pede_t = maxf(0.0, pede_t - dt)
	if f.state == Estado.ATTACK and f.move.has("ex") and f.model.visible:
		rastro -= dt
		if rastro <= 0.0:
			rastro = 0.08
			f.game.fx.afterimage(f)
	for p in passos.duplicate():
		if p[0].life <= 0.0 or p[0].owner != f:
			passos.erase(p)
		elif p[0].t >= p[0].delay:
			p[1].call(p[0], dt)
	if onda > 0:
		if not f.state in [Estado.ATTACK, Estado.IDLE, Estado.WALK, Estado.BLOCK, Estado.JUMP]:
			onda = 0
		elif f.position.y > 0.4:
			onda = 2
		elif onda == 2 and f.position.y <= 0.0:
			onda = 0
			_tremor()


## Evento de um golpe reforcado. false: roda o normal.
func evento(ev: String) -> bool:
	var n: String = f.data.id + ev.substr(2)
	if not has_method(n):
		return false
	call(n)
	return true


## Roda o evento normal e devolve os golpes que ele soltou, para mexer neles.
func _normal(ev: String) -> Array:
	var antes: int = f.game.hazards.size()
	if f.mod and f.mod.has_method(ev):
		f.mod.call(ev, f, f.game)
	else:
		push_error("%s nao tem o evento %s" % [f.data.id, ev])
	var novos: Array = f.game.hazards.slice(antes)
	for h in novos:
		_brilha(h)
	return novos


## Rastro na cor do lutador atras do que ele soltou, sem cobrir o desenho.
func _brilha(h: Dictionary) -> void:
	if is_instance_valid(h.node) and not h.has("halo") and f.data.id != "nano":
		h["halo"] = true
		var b: Node3D = f.game.fx.glow_ball(f.data.color, 0.3, false)
		for c in b.get_children():
			if c is MeshInstance3D:
				c.visible = false
		h.node.add_child(b)
		b.position.z = -0.12


## Faz algo daqui a pouco, no relogio da luta.
func _depois(espera: float, faz: Callable) -> void:
	f.game.add_hazard({"owner": f, "node": null, "pos": f.position, "hits": 0, "delay": maxf(0.02, espera), "life": 0.02, "start": func():
		if f.game.round_state == "fight":
			faz.call()})


## Raio marcado no chao, onde o rival estiver (ou em x).
func _raio(espera: float, dmg: float, arte := "raio", x := INF) -> void:
	_depois(espera, func():
		var g = f.game
		var onde: float = clampf(f.opp.position.x if x == INF else x, -g.STAGE_HALF, g.STAGE_HALF)
		g.fx.mark(Vector3(onde, 0, 0), f.data.color, 0.55, 0.16)
		g.add_hazard({"owner": f, "node": null, "pos": Vector3(onde, 1.5, 0), "half": Vector2(0.45, 1.5), "dmg": dmg, "kb": 1.6, "stun": 0.45, "launch": 5.5,
			"delay": 0.18, "life": 0.12, "hitstop": 0.07, "sfx": "choque", "start": func():
				g.fx.bolt(Vector3(onde, 0, 0), 1.4, arte)
				g.fx.spark(Vector3(onde, 0.3, 0), f.data.color, 0, true)
				g.sfx("boom", -9.0, 0.1, 1.4)
				g.shake(0.12)}))


# ================================================================== Seo

func seo_teleport() -> void:
	f.mod.ev_teleport(f, f.game)
	_brota_eco(f.opp.position.x + f.facing * 1.15, -f.facing, "heavy", 0.0, 40.0)


## Sombra de um lutador que corta e some. Conta com meio segundo de aviso.
func _brota_eco(x: float, lado: int, clipe: String, espera: float, dmg: float) -> void:
	_depois(espera, func():
		var g = f.game
		var onde: float = clampf(x if x != INF else f.opp.position.x - lado * 1.15, -g.STAGE_HALF, g.STAGE_HALF)
		g.sfx("shadow", -4.0, 0.0, 0.9)
		f.mod.fantasma(g, f.data.id, clipe, f.data.color, onde, lado, 0.22, 1.05, 0.0)
		g.add_hazard({"owner": f, "node": null, "pos": Vector3(onde + lado * 0.8, 1.0, 0), "half": Vector2(0.8, 0.7), "dmg": dmg, "kb": 3.0, "stun": 0.5,
			"delay": 0.48, "life": 0.14, "dir": lado, "hitstop": 0.08, "sfx": "slash_hit"}))


func seo_letters() -> void:
	var g = f.game
	g.sfx("slash", -2.0, 0.1, 1.5)
	for i in 5:
		var n: Sprite3D = g.fx.prop("carta", 1.1, false)
		n.flip_h = f.facing < 0
		var h := {"owner": f, "node": n, "pos": f.mod.mao(f) + Vector3(0, i * 0.1, 0), "vel": Vector3(f.facing * 11.0, [-2.2, 0.0, 3.0, 6.0, 8.6][i], 0),
			"half": Vector2(0.28, 0.16), "dmg": 22.0, "kb": 1.8, "stun": 0.42, "life": 1.1, "projectile": true, "hitstop": 0.04, "sfx": "slash_hit"}
		_brilha(h)
		g.add_hazard(h)
		passos.append([h, _persegue])


## Vira devagar na direcao do rival, sem nunca dar meia-volta.
func _persegue(h: Dictionary, dt: float) -> void:
	var quer: Vector3 = f.opp.position + Vector3(0, 1.0, 0) - h.pos
	if quer.x * h.vel.x > 0.0:
		h.vel.y = move_toward(h.vel.y, clampf(quer.y / maxf(0.15, absf(quer.x)) * absf(h.vel.x), -9.0, 9.0), 26.0 * dt)
	h.node.rotation.z = atan2(h.vel.y, absf(h.vel.x)) * signf(h.vel.x)


# ================================================================== Yoon

func yoon_orb() -> void:
	var h: Dictionary = _normal("ev_orb")[0]
	var de: Vector3 = h.pos
	var lado: int = f.facing
	h.merge({"dmg": 52.0, "hits": 2, "rehit": 0.4, "life": 1.35, "dir": lado}, true)
	h["path"] = func(t: float) -> Vector3: return de + Vector3(lado * 7.0 * sin(t / 1.35 * PI), 0, 0)


func yoon_geyser() -> void:
	for i in 3:
		_depois(i * 0.38, func():
			var h: Dictionary = _normal("ev_geyser")[0]
			h.dmg = [58.0, 40.0, 40.0][i])


# ================================================================== Do

func do_wave() -> void:
	var h: Dictionary = _normal("ev_wave")[0]
	h.merge({"dmg": 60.0, "hits": 2, "rehit": 0.3, "life": 2.2}, true)
	var para: float = h.t + 0.3
	var fase := {"n": 0}
	passos.append([h, func(o: Dictionary, _dt: float):
		var lado := signf(o.vel.x)
		if fase.n == 0 and o.t >= para:
			fase.n = 1
			o.vel.x = lado * 0.02
			f.game.fx.clock_face(o.pos, f.data.color)
			f.game.sfx("perfect", -8.0, 0.0, 1.4)
		elif fase.n == 1:
			o.node.position.x += sin(o.t * 90.0) * 0.03
			if o.t >= para + 0.42:
				fase.n = 2
				o.vel.x = lado * 21.0
				f.game.sfx("slash", 0.0, 0.0, 1.1)
				f.game.fx.spark(o.pos, f.data.color, int(lado), true)])


func do_clock() -> void:
	var h: Dictionary = _normal("ev_clock")[0]
	h["on_end"] = func(o: Dictionary):
		if o.count < 1 or f.opp.state != Estado.FROZEN:
			return
		_depois(0.8, func():
			var g = f.game
			var p: Vector3 = f.opp.position + Vector3(0, 1.0, 0)
			g.fx.clock_face(p, f.data.color)
			g.fx.glow_burst(p, f.data.color, 1.3)
			g.fx.spark(p, f.data.color, 0, true)
			g.sfx("boom", -4.0, 0.0, 1.2)
			g.shake(0.22)
			g.add_hazard({"owner": f, "node": null, "pos": p, "half": Vector2(0.8, 1.0), "dmg": 58.0, "kb": 3.0, "launch": 8.0, "life": 0.1,
				"dir": f.facing, "hitstop": 0.12, "src": "special2"}))


# ================================================================== Park

## Caiu do gancho: uma onda rasteira para cada lado.
func _tremor() -> void:
	var g = f.game
	var x: float = f.position.x
	g.fx.toll_ring(Vector3(x, 0, 0), f.data.color, 8.0, 0.45)
	g.fx.dust(f.position, 2.0)
	g.sfx("boom", -4.0, 0.0, 0.9)
	g.shake(0.25)
	var par := {"pegou": false}
	for d in [-1, 1]:
		g.add_hazard({"owner": f, "node": null, "par": par, "pos": Vector3(x, 0.25, 0), "vel": Vector3(d * 8.0, 0, 0), "half": Vector2(0.4, 0.2),
			"dmg": 34.0, "kb": 2.5, "stun": 0.45, "launch": 5.0, "life": 0.45, "hitstop": 0.07, "src": "special2"})


# ================================================================== Cheol

func cheol_forge() -> void:
	for h in _normal("ev_forge"):
		h.kb = 4.2  # leva o rival de uma coluna para a outra
	var g = f.game
	for i in range(4, 7):
		var x: float = f.position.x + f.facing * (2.0 + i * 1.25)
		g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 0.95, 0), "half": Vector2(0.36, 0.95), "dmg": 46.0, "kb": 4.2, "launch": 6.0,
			"delay": 0.08 + i * 0.13, "life": 0.22, "dir": f.facing, "hitstop": 0.06, "threat": true, "start": func():
				g.fx.rise_prop("chama", Vector3(x, -0.05, -0.05), 1.2, 0.07, 0.16)
				g.fx.spark(Vector3(x, 0.3, 0), f.data.color, 0, true)
				g.sfx("burst", -12.0, 0.1, 1.3)})


func cheol_temper() -> void:
	_normal("ev_temper")
	var g = f.game
	for d in [-1, 1]:
		g.fx.rise_prop("chama", f.position + Vector3(d * 1.0, -0.05, 0.1), 1.25, 0.07, 0.2)
	g.sfx("boom", -4.0, 0.0, 1.2)
	g.shake(0.2)
	g.add_hazard({"owner": f, "node": null, "pos": f.position + Vector3(0, 1.0, 0), "half": Vector2(1.45, 1.0), "dmg": 52.0, "kb": 3.5, "launch": 7.0,
		"life": 0.16, "hitstop": 0.1, "src": "special2"})


# ================================================================== Elia

func elia_ice() -> void:
	_normal("ev_ice")
	var lado: int = f.facing
	_depois(0.42, func():
		var h: Dictionary = _normal("ev_ice")[0]
		var g = f.game
		h.pos = Vector3(f.opp.position.x + lado * 3.4, 3.7, 0)
		h.vel = (f.opp.position + Vector3(0, 0.9, 0) - h.pos).normalized() * 13.0
		h.merge({"dmg": 40.0, "launch": 5.0, "dir": lado, "life": 0.5}, true)
		h.erase("freeze")
		h.node.global_position = h.pos
		h.node.flip_h = lado > 0
		h.node.rotation.z = atan2(h.vel.y, -h.vel.x * lado) * -lado
		g.fx.glow_burst(h.pos, f.data.color, 0.7))


func elia_bolt() -> void:
	_normal("ev_bolt")
	for i in 3:
		_raio(0.12 + i * 0.14, 27.0, "raio", f.position.x + f.facing * (1.0 + i * 1.25))


# ================================================================== Theo

func theo_wall() -> void:
	var h: Dictionary = _normal("ev_wall")[0]
	var x: float = h.pos.x
	var lado: int = f.facing
	var g = f.game
	h.merge({"hits": 2, "rehit": 0.8, "until": 2.6, "last_dmg": 34.0, "last_kb": 5.0, "half": Vector2(0.8, 0.78), "launch": 0.0, "stun": 0.6}, true)
	h["path"] = func(t: float) -> Vector3:
		return Vector3(clampf(x + lado * maxf(0.0, t - 0.35) * 2.7, -g.STAGE_HALF, g.STAGE_HALF), minf(0.0, -1.5 + t * 20.0), -0.05)
	var poeira := {"t": 0.0}
	passos.append([h, func(o: Dictionary, dt: float):
		poeira.t -= dt
		if poeira.t <= 0.0 and o.t > 0.35:
			poeira.t = 0.22
			g.fx.dust(Vector3(o.pos.x, 0, 0), 0.9)
			g.sfx("wall", -14.0, 0.1, 1.2)])


func theo_barrel() -> void:
	var g = f.game
	for i in 3:
		var h: Dictionary = _normal("ev_barrel")[0]
		h.vel.x = f.facing * [3.4, 6.4, 9.4][i]
		h["on_end"] = func(o: Dictionary):
			f.mod._barrel_boom(o, g)
			g.hazards.back().dmg = 48.0


# ================================================================== Nara

func nara_harvest() -> void:
	var h: Dictionary = _normal("ev_harvest")[0]
	h.life = 0.78
	h["on_end"] = func(o: Dictionary):
		var r = f.opp
		if o.owner != f or o.count < 1 or r.state != Estado.HITSTUN or f.hp <= 0.0:
			return
		var g = f.game
		f.hp = minf(f.max_hp, f.hp + 50.0)
		var leva := minf(12.0, r.meter)
		r.meter -= leva
		g._ganha(f, leva)
		g._tag(f.pid, "COLHEU!")
		g.sfx("magic", -4.0, 0.0, 0.7)
		for i in 3:
			var alma: Node3D = g.fx.glow_ball(f.data.color, 0.16, false)
			g.fx.add_child(alma)
			alma.global_position = r.position + Vector3(0, 0.7 + i * 0.35, 0.3)
			var tw := alma.create_tween()
			tw.tween_interval(0.05 + i * 0.06)
			tw.tween_property(alma, "global_position", f.position + Vector3(0, 1.1, 0.3), 0.28).set_ease(Tween.EASE_IN)
			tw.tween_callback(alma.queue_free)


func nara_shade() -> void:
	_normal("ev_shade")[0].dmg = 62.0
	_brota_eco(INF, f.facing, "heavy", 0.34, 50.0)


# ================================================================== Bolota

func gato_hairball() -> void:
	var h: Dictionary = _normal("ev_hairball")[0]
	h["on_end"] = func(o: Dictionary):
		f.mod._hairball_bolt(o, f.game)
		for d in [-1, 1]:
			_raio(0.1, 32.0, "raio_azul", o.pos.x + d * 1.3)


func gato_sonho() -> void:
	for i in 3:
		_depois(0.12 + i * 0.3, func():
			if f.napping():
				_raio(0.0, 26.0, "raio_azul"))


# ================================================================== Mae Yeon-hwa

func mae_petalas() -> void:
	for h in _normal("ev_petalas"):
		var ida: Callable = h.path
		var g = f.game
		var volta := {"p": Vector3.ZERO, "v": Vector3.ZERO}
		h.merge({"dmg": 12.0, "hits": 2, "life": 2.1}, true)
		h["path"] = func(t: float) -> Vector3:
			if t < 1.12:
				volta.p = ida.call(t)
				return volta.p
			if volta.v == Vector3.ZERO:
				volta.p.x = clampf(volta.p.x, -g.STAGE_HALF - 1.0, g.STAGE_HALF + 1.0)
				var quer: Vector3 = f.opp.position + Vector3(0, 1.0, 0) - volta.p
				quer.z = 0.0
				volta.v = quer.normalized() * 15.0 if quer.length() > 0.2 else Vector3(f.facing * 15.0, 0, 0)
				h.dir = int(signf(volta.v.x)) if absf(volta.v.x) > 0.1 else f.facing
				h.node.rotation.z = atan2(volta.v.y, volta.v.x)
			var p: Vector3 = volta.p + volta.v * (t - 1.12)
			p.y = maxf(p.y, 0.15)
			return p


func mae_bebada() -> void:
	_normal("ev_bebada")
	doses = 2


# ================================================================== Nano

func nano_enxame() -> void:
	var a: Dictionary = _normal("ev_enxame")[0]
	var b: Dictionary = _normal("ev_enxame")[0]
	a.dmg = 14.0
	b.dmg = 14.0
	b.pos.x = clampf(f.opp.position.x + f.facing * 2.6, -f.game.STAGE_HALF - 0.8, f.game.STAGE_HALF + 0.8)
	b.vel.x = -b.vel.x
	f.game.fx.glow_burst(b.pos, f.data.color, 0.7)


func nano_copia() -> void:
	var l := _normal("ev_copia")
	if l.is_empty():
		return
	l[0]["on_end"] = func(o: Dictionary):
		var g = f.game
		var p := Vector3(o.pos.x, 1.0, 0.1)
		g.fx.glow_burst(p, f.data.color, 1.4)
		g.fx.spark(p, f.data.color, 0, true)
		g.fx.smoke(p, f.data.color, 24)
		g.sfx("boom", -3.0, 0.0, 1.3)
		g.shake(0.22)
		g.add_hazard({"owner": f, "node": null, "pos": p, "half": Vector2(1.7, 1.1), "dmg": 52.0, "kb": 3.0, "launch": 7.5, "life": 0.12,
			"hitstop": 0.1, "src": "special2"})


# ================================================================== Rosalind

func rosa_seta() -> void:
	_normal("ev_seta")[0]["quica"] = 2


func rosa_leque() -> void:
	for i in 3:
		var h: Dictionary = f.mod._seta(f, f.game, f.position + Vector3(f.facing * 1.2, 1.15, 0.1), f.facing, 20.0)
		h.vel.y = [-1.6, 1.6, 4.8][i]
		h.node.rotation.z = atan2(h.vel.y, 14.0) * f.facing
		_brilha(h)


# ================================================================== Ryu-jin

func ryu_drone() -> void:
	var a: Dictionary = _normal("ev_drone")[0]
	var b: Dictionary = _normal("ev_drone")[0]
	var voo: Callable = b.path
	b["path"] = func(t: float) -> Vector3:
		var p: Vector3 = voo.call(t)
		return Vector3(p.x, 2.5 - p.y, p.z)
	b.delay = 0.14
	for h in [a, b]:
		h.dmg = 24.0
		h["on_end"] = func(o: Dictionary):
			var antes: int = f.game.hazards.size()
			f.mod._foto(o)
			for foto in f.game.hazards.slice(antes):
				foto.dmg = 34.0


func ryu_presentes() -> void:
	_normal("ev_presentes")
	var g = f.game
	var antes: int = g.hazards.size()
	f.mod._presente(f, g, "pato", 0.84, 0.1)
	var h: Dictionary = g.hazards[antes]
	h.node.pixel_size *= 1.5
	h.node.offset.y = h.node.texture.get_height() * 0.12
	h.half *= 1.4
	h.merge({"dmg": 46.0, "launch": 6.0, "hitstop": 0.12}, true)


# ================================================================== Bonsik

func casulo_casca() -> void:
	_normal("ev_casca")
	for i in range(2, 6):
		for d in [-1, 1]:
			f.mod._espinho(f, f.game, f.position.x + d * (1.35 + i * 0.85), 0.24 + i * 0.11, 36.0, d)


## O aperto do Braco Comprido, na versao reforcada: joga longe e quica na parede.
func arremessa(h: Dictionary) -> Dictionary:
	if f.move.has("ex"):
		h.merge({"dmg": 48.0, "kb": 13.0, "launch": 6.5, "wall": true, "hitstop": 0.14}, true)
	return h


# ================================================================== Da-mi

func dami_a() -> void:
	var g = f.game
	var antes: int = g.hazards.size()
	f.mod._idol(f, g)
	f.mod._mask(f, g)
	f.mod._jar(f, g)
	for h in g.hazards.slice(antes):
		h.dmg *= 0.5
		_brilha(h)


func dami_solta() -> void:
	var g = f.game
	f.mod._jar(f, g)
	var h: Dictionary = g.hazards.back()
	h.vel = Vector3(f.facing * 2.0, 0.0, 0)
	h["on_end"] = func(o: Dictionary):
		var antes: int = g.hazards.size()
		f.mod._jar_break(o)
		g.hazards[antes].dmg = 34.0
	_brilha(h)


# ================================================================== So-ri

func sori_toll() -> void:
	f.mod.badalada(f, f.game, f.position.x + f.facing * 1.1, 0.0, 60.0)
	f.mod.badalada(f, f.game, f.position.x + f.facing * 1.1, 0.26, 48.0)


func sori_hammer() -> void:
	var h: Dictionary = _normal("ev_hammer")[0]
	_depois(0.31, func():
		if h.life > 0.0 and h.owner == f:
			f.mod.badalada(f, f.game, clampf(h.pos.x, -f.game.STAGE_HALF, f.game.STAGE_HALF), 0.0, 38.0))
