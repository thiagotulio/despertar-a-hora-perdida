extends RefCounted
## HABILIDADES de Gu Bon-sik. Uma instancia por lutador. f = Fighter, g = main.gd (Node).

const LEN := 5.3          # ate onde o braco estica, a partir do ombro
const OUT := 0.25         # tempo de ida
const BIG := 1.32         # tamanho na suprema

var last_hp := 0.0
var shell_fx := 0.0
var ult_t := -1.0         # tempo de cena da suprema (-1: fora dela)
var step := 0
var from_x := 0.0
var grow := 1.0


func reset(f: Fighter, _g: Jogo) -> void:
	ult_t = -1.0
	last_hp = f.max_hp
	_size(f, 1.0)


func tick(f: Fighter, g: Jogo, dt: float) -> void:
	_shell(f, g, dt)
	_meeting(f, g, dt)


# ------------------------------------------------------------ Braco Comprido

## A mao sai do ombro, desce em diagonal e volta. Se pegar o rival, ele vem junto e leva um aperto no fim.
func ev_braco(f: Fighter, g: Jogo) -> void:
	g.sfx("slash", 0.0, 0.0, 0.5)
	g.sfx("casulo_casca", -5.0, 0.05, 1.3)
	var n: Sprite3D = g.fx.prop("casulo_braco", 1.2, false)
	var full := Vector2(n.texture.get_size())
	n.region_enabled = true
	n.flip_h = f.facing < 0
	var face: int = f.facing
	var tip := Vector3(f.position.x + face * 1.15, 1.6, 0.2)
	var h := {"owner": f, "node": n, "pos": tip, "half": Vector2(0.36, 0.4), "dmg": 54.0, "kb": 0.0, "stun": 0.75, "life": OUT * 2.0,
		"dir": face, "threat": true, "until": OUT + 0.03, "hitstop": 0.1, "sfx": "hit_heavy", "src": "special"}
	var st := {"back": -1.0, "top": 0.0, "carry": false}
	h["path"] = func(t: float) -> Vector3:
		var foe: Node3D = f.opp
		if st.back < 0.0 and (int(h.get("count", 0)) > 0 or t >= OUT):
			st.back = t
			if int(h.count) > 0:
				st.carry = foe.hp > 0.0 and foe.state in [Estado.HITSTUN, Estado.LAUNCHED]
				g.fx.dust(Vector3(foe.position.x, 0, 0), 1.0)
		var k := 0.0
		if st.back < 0.0:
			k = clampf(t / OUT, 0.0, 1.0)
			st.top = k
		else:
			k = maxf(0.0, st.top - (t - st.back) / OUT)
		if f.state != Estado.ATTACK or f.move_name != "special":  # apanhou no meio: o braco solta
			st.carry = false
			h.life = 0.0
		var x: float = f.position.x + face * (1.15 + k * LEN)
		if st.carry:
			if foe.hp <= 0.0 or not foe.state in [Estado.HITSTUN, Estado.LAUNCHED]:
				st.carry = false
			else:
				foe.vel = Vector3.ZERO
				foe.position.x = clampf(x + face * 0.1, -g.STAGE_HALF, g.STAGE_HALF)
				if k <= 0.0:
					st.carry = false
					_aperto(f, g)
		if st.back >= 0.0 and k <= 0.0:
			h.life = 0.0
		var px := maxf(24.0, minf((k * LEN + 0.15) / n.pixel_size, full.x))
		n.region_rect = Rect2(full.x - px, 0, px, full.y)
		n.offset = Vector2(-face * px * 0.5, 0)
		n.rotation.z = -face * 0.12
		return Vector3(x, 1.62 - k * 0.62, 0.2)
	g.add_hazard(h)


func _aperto(f: Fighter, g: Jogo) -> void:
	f.st_time = maxf(f.st_time, f.move.startup + f.move.active)  # mostra o braco recolhido
	g.shake(0.15)
	g.add_hazard(f.reforco.arremessa({"owner": f, "node": null, "pos": Vector3(f.opp.position.x, 1.0, 0), "half": Vector2(0.6, 1.4), "dmg": 32.0, "kb": 1.0, "stun": 0.55,
		"life": 0.08, "dir": f.facing, "hitstop": 0.1, "sfx": "hit_heavy", "src": "special"}))


# ------------------------------------------------------------ Casca Grossa

func ev_casca(f: Fighter, g: Jogo) -> void:
	last_hp = f.hp
	shell_fx = 0.0
	g.sfx("casulo_casca", 0.0, 0.03)
	g.sfx("wall", -6.0, 0.0, 1.2)
	g.shake(0.15)
	g.fx.spark(f.position + Vector3(0, 1.1, 0.2), f.data.color, 0, true)
	# a casca abre em volta do corpo inteiro
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(f.position.x, 1.1, 0), "half": Vector2(1.0, 1.1), "dmg": 38.0, "kb": 0.6, "stun": 0.5,
		"delay": 0.08, "life": 0.14, "hitstop": 0.08, "sfx": "slash_hit"})
	for i in 2:
		for d in [-1, 1]:
			_espinho(f, g, f.position.x + d * (1.35 + i * 0.8), 0.24 + i * 0.12, 48.0 if i == 0 else 40.0, d)


func _espinho(f: Fighter, g: Jogo, x: float, delay: float, dmg: float, d: int) -> void:
	if absf(x) > g.STAGE_HALF + 0.5:
		return
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 0.55, 0), "half": Vector2(0.42, 0.55), "dmg": dmg, "kb": 3.0, "launch": 5.5,
		"delay": delay, "life": 0.18, "dir": d, "hitstop": 0.09, "sfx": "slash_hit", "src": "special2", "start": func():
			g.fx.rise_prop("casulo_espinho", Vector3(x, -0.06, 0.1), 1.25, 0.07, 0.22)
			g.fx.dust(Vector3(x, 0, 0), 0.9)
			g.sfx("burst", -14.0, 0.1, 1.5)})


## Enquanto a casca esta fechada, cada golpe aguentado devolve parte do dano.
func _shell(f: Fighter, g: Jogo, dt: float) -> void:
	shell_fx = maxf(0.0, shell_fx - dt)
	if f.state == Estado.ATTACK and f.move_name == "special2" and f.st_time < f.move.startup + f.move.active:
		if f.hp > 0.0 and f.hp < last_hp:
			f.hp += (last_hp - f.hp) * 0.4
			if shell_fx <= 0.0:
				shell_fx = 0.15
				g.sfx("casulo_casca", -4.0, 0.1, 1.2)
				g.fx.dust(f.position, 0.8)
	last_hp = f.hp


# ------------------------------------------------------------ Reuniao de Condominio

func ev_reuniao(f: Fighter, g: Jogo) -> void:
	ult_t = 0.0
	step = 0
	f.invuln = maxf(f.invuln, 2.35)
	g.flash(0.4, f.data.color)
	g.sfx("rugido", 0.0, 0.0, 0.8)
	g.sfx("casulo_casca", 0.0, 0.0, 0.8)
	g.shake(0.35)
	g.fx.pillar(f.position, f.data.color)


func _meeting(f: Fighter, g: Jogo, dt: float) -> void:
	var on: bool = f.state == Estado.ATTACK and f.move_name == "ult" and ult_t >= 0.0
	if not on:
		ult_t = -1.0
		if grow > 1.0:
			_size(f, maxf(1.0, grow - dt * 2.5))
		return
	ult_t += dt
	_size(f, minf(BIG, 1.0 + ult_t * 1.6) if ult_t < 2.25 else maxf(1.0, grow - dt * 1.2))
	var foe: Node3D = f.opp
	if ult_t < 1.85 and foe.hurt_by_ult and foe.hp > 0.0 and foe.state == Estado.LAUNCHED:  # preso no ar ate a reuniao acabar
		foe.vel = Vector3(0, 0.5, 0)
	match step:
		0:
			if ult_t > 0.12:
				_cai(f, g, "casulo_porta", 1.3, 0.42, Vector2(0.55, 0.75), 38.0, 0.12)
				step = 1
		1:
			if ult_t > 0.42:
				_cai(f, g, "casulo_geladeira", 1.5, 0.42, Vector2(0.55, 0.7), 46.0, -0.1)
				step = 2
		2:
			if ult_t > 0.72:
				_cai(f, g, "casulo_porta", 1.3, 0.42, Vector2(0.55, 0.75), 38.0, -0.12)
				g.sfx("casulo_ding", 2.0, 0.0)
				step = 3
		3:
			if ult_t > 1.02:
				_cai(f, g, "casulo_elevador", 1.35, 0.46, Vector2(1.0, 1.3), 95.0, 0.0)
				step = 4
		4:
			if ult_t > 1.62:
				from_x = f.position.x
				g.sfx("jump", 0.0, 0.0, 0.6)
				step = 5
		5:  # salta ate o rival
			var k := clampf((ult_t - 1.62) / 0.28, 0.0, 1.0)
			f.face_opp()
			var goal: float = clampf(foe.position.x - f.facing * 1.45, -g.STAGE_HALF, g.STAGE_HALF)
			f.position.x = lerpf(from_x, goal, k)
			f.position.y = sin(k * PI) * 1.3
			f.vel = Vector3.ZERO
			if k >= 1.0:
				f.position.y = 0.0
				_pancada(f, g)
				step = 6


## Um pedaco do predio despenca em cima do rival e fica um instante no chao.
func _cai(f: Fighter, g: Jogo, art: String, sc: float, fall: float, half: Vector2, dmg: float, lean: float) -> void:
	var n: Sprite3D = g.fx.prop(art, sc)
	var foe: Node3D = f.opp
	var st := {"x": foe.position.x, "hit": false}
	var big := dmg > 90.0
	g.fx.mark(Vector3(foe.position.x, 0, 0), Color(1.0, 0.7, 0.25), 1.1 if big else 0.6, fall)
	var h := {"owner": f, "node": n, "pos": Vector3(foe.position.x, 9.0, 0.15), "half": half, "mid": half.y, "dmg": dmg, "kb": 0.0, "stun": 1.1,
		"life": fall + (0.34 if big else 0.16), "until": fall + 0.05, "dir": f.facing, "hitstop": 0.14 if big else 0.08, "cost": 100.0, "sfx": "hit_heavy", "src": "ult"}
	h["path"] = func(t: float) -> Vector3:
		var k := clampf(t / fall, 0.0, 1.0)
		if k < 0.8:
			st.x = foe.position.x
		n.rotation.z = lean * (1.0 - k) * 6.0 + lean
		if k >= 1.0 and not st.hit:
			st.hit = true
			g.fx.dust(Vector3(st.x, 0, 0), 2.0 if big else 1.4)
			g.fx.spark(Vector3(st.x, 0.4, 0.2), Color(1.0, 0.75, 0.3), 0, big)
			g.sfx("boom" if big else "wall", 0.0 if big else -4.0, 0.08, 0.8 if big else 1.0)
			g.shake(0.4 if big else 0.18)
		return Vector3(st.x, 9.0 * (1.0 - k * k), 0.15)
	g.add_hazard(h)


func _pancada(f: Fighter, g: Jogo) -> void:
	var x: float = f.position.x + f.facing * 1.4
	g.flash(0.3, f.data.color)
	g.sfx("boom", 2.0, 0.0, 0.7)
	g.shake(0.5)
	g.fx.pillar(Vector3(x, 0, 0), f.data.color)
	for d in [-0.7, 0.0, 0.7]:
		g.fx.dust(Vector3(x + d, 0, 0), 1.8)
	g.fx.rise_prop("casulo_espinho", Vector3(x + f.facing * 0.9, -0.05, -0.1), 1.8, 0.07, 0.35)
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 1.7, 0), "half": Vector2(1.5, 1.7), "dmg": 100.0, "kb": 4.0, "stun": 0.6, "launch": 9.5,
		"life": 0.12, "dir": f.facing, "cost": 100.0, "hitstop": 0.18, "sfx": "hit_heavy", "src": "ult"})


## Cresce a partir dos pes. A malha e so deste lutador; place() repoe a posicao do plano a cada quadro.
func _size(f: Fighter, s: float) -> void:
	grow = s
	var q: QuadMesh = f.model.quad.mesh
	var c : Vector2 = Vector2(256, 224) * f.model.PX
	q.size = c * s
	q.center_offset = Vector3((128.0 - 116.0) * f.model.PX * f.facing, (214.0 - 112.0) * f.model.PX, 0) * (s - 1.0)
