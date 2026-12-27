extends RefCounted
## HABILIDADES de Oh Da-mi. Uma instancia por lutador. f = Fighter, g = main.gd (sem tipo de proposito).

const OURO := Color(1.0, 0.8, 0.35)
const AREIA := Color(0.9, 0.72, 0.42)
const SWING := 0.52      # duracao do balanco do Gancho
const ELO := 0.17        # tamanho de cada elo do chicote esticado

var turn := 0            # qual reliquia sai agora: 0 idolo, 1 mascara, 2 anfora
var sands: Array = []    # areias no chao (hazards vivos)
var rope: Node3D         # chicote esticado ate o teto
var hook := {}           # balanco em andamento
var tomb := {}           # suprema em andamento


func reset(f: Fighter, _g: Jogo) -> void:
	turn = 0
	sands.clear()
	_drop_rope()
	hook = {}
	_free_foe(f)
	tomb = {}


func tick(f: Fighter, g: Jogo, dt: float) -> void:
	_tick_sand(f, g, dt)
	_tick_hook(f, g, dt)
	_tick_tomb(f, g, dt)


# ------------------------------------------------------------ Reliquia Surpresa

func ev_a(f: Fighter, g: Jogo) -> void:
	var k := turn
	turn = (turn + 1) % 3
	_icon(f, g, ["dami_idolo", "dami_mascara", "dami_anfora"][k])
	match k:
		0: _idol(f, g)
		1: _mask(f, g)
		2: _jar(f, g)


## Mostra acima da cabeca o que saiu da bolsa.
func _icon(f: Fighter, g: Jogo, art: String) -> void:
	var s: Sprite3D = g.fx.prop(art, 0.62, false)
	g.fx.add_child(s)
	s.global_position = f.position + Vector3(0, 2.0, 0.3)
	s.scale = Vector3.ONE * 0.2
	g.fx.spark(f.position + Vector3(0, 2.05, 0.2), OURO, 0)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "global_position:y", s.global_position.y + 0.22, 0.5)
	tw.tween_property(s, "scale", Vector3.ONE * 0.05, 0.1)
	tw.tween_callback(s.queue_free)


## Idolo de pedra: pesado, rola rente ao chao e derruba. Pular passa por cima.
func _idol(f: Fighter, g: Jogo) -> void:
	g.sfx("wall", -3.0, 0.0, 1.1)
	var n: Sprite3D = g.fx.prop("dami_idolo", 1.0, false)
	g.add_hazard({"owner": f, "node": n, "pos": f.position + Vector3(f.facing * 0.9, 0.42, 0.1), "vel": Vector3(f.facing * 7.6, 0, 0),
		"spin": -f.facing * 15.0, "half": Vector2(0.4, 0.4), "dmg": 80.0, "kb": 2.6, "stun": 0.5, "launch": 5.5, "life": 1.35,
		"projectile": true, "hitstop": 0.1, "src": "special", "on_end": _idol_end})


func _idol_end(h: Dictionary) -> void:
	var g = h.owner.game
	g.fx.dust(Vector3(h.pos.x, 0, 0), 1.3)
	g.sfx("wall", -8.0, 0.1, 1.4)


## Mascara: vai na altura da cabeca e volta na altura dos joelhos.
func _mask(f: Fighter, g: Jogo) -> void:
	g.sfx("magic", -3.0, 0.0, 1.2)
	var n: Sprite3D = g.fx.prop("dami_mascara", 0.95, false)
	var x0: float = f.position.x + f.facing * 0.8
	var dir: int = f.facing
	var half: float = g.STAGE_HALF
	var fly := func(t: float) -> Vector3:
		var a := clampf(t / 0.95, 0.0, 1.0) * PI
		n.rotation.z = sin(t * 14.0) * 0.35
		return Vector3(clampf(x0 + dir * 5.4 * sin(a), -half - 1.0, half + 1.0), 1.05 + 0.55 * cos(a), 0.15)
	g.add_hazard({"owner": f, "node": n, "pos": Vector3(x0, 1.6, 0.15), "path": fly, "half": Vector2(0.36, 0.36), "dmg": 44.0, "kb": 1.3,
		"stun": 0.52, "hits": 2, "rehit": 0.3, "life": 0.95, "dir": dir, "threat": true, "hitstop": 0.08, "sfx": "slash_hit", "src": "special"})


## Anfora: voa em arco, quebra e deixa areia que segura os pes do rival.
func _jar(f: Fighter, g: Jogo) -> void:
	g.sfx("jump", -4.0, 0.0, 0.9)
	g.add_hazard({"owner": f, "node": g.fx.prop("dami_anfora", 0.9, false), "pos": f.position + Vector3(f.facing * 0.6, 1.5, 0.1),
		"vel": Vector3(f.facing * 5.0, 2.7, 0), "grav": 17.0, "spin": -f.facing * 8.0, "half": Vector2(0.24, 0.3), "hits": 0, "fuse": true,
		"life": 3.0, "threat": true, "on_end": _jar_break})


func _jar_break(h: Dictionary) -> void:
	var f = h.owner
	var g = f.game
	var x: float = clampf(h.pos.x, -g.STAGE_HALF, g.STAGE_HALF)
	g.sfx("wall", -3.0, 0.05, 1.8)
	g.fx.spark(Vector3(x, maxf(0.3, h.pos.y), 0.2), AREIA, 0, true)
	g.fx.dust(Vector3(x, 0, 0), 1.8)
	# o estouro acerta quem esta em cima
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 0.8, 0), "half": Vector2(0.7, 0.8), "dmg": 48.0, "kb": 0.4, "stun": 0.55,
		"life": 0.1, "hitstop": 0.08, "src": "special"})
	var s := {"owner": f, "node": g.fx.prop("dami_areia", 1.3), "pos": Vector3(x, -0.04, 0.22), "half": Vector2(0.95, 0.3), "dmg": 20.0,
		"kb": 0.0, "stun": 0.5, "hits": 2, "rehit": 0.9, "delay": 0.5, "life": 2.6, "hitstop": 0.03, "sfx": "hit_light", "src": "special"}
	g.add_hazard(s)
	s.node.visible = true  # aparece ja; so segura depois
	sands.append(s)


## Quem pisa na areia anda devagar.
func _tick_sand(f: Fighter, g: Jogo, dt: float) -> void:
	for i in range(sands.size() - 1, -1, -1):
		var s: Dictionary = sands[i]
		if s.life <= 0.0 or not g.hazards.has(s):
			sands.remove_at(i)
			continue
		var o = f.opp
		if o.position.y <= 0.01 and absf(o.position.x - s.pos.x) < 1.05 and o.state in [Estado.IDLE, Estado.WALK, Estado.DASH, Estado.BACK]:
			o.position.x -= o.vel.x * dt * 0.6


# ------------------------------------------------------------ Gancho

## Laca um ponto do alto: o chicote estica e ela sobe para o comeco do arco.
func ev_hook(f: Fighter, g: Jogo) -> void:
	g.sfx("dami_chicote", -2.0, 0.04)
	g.fx.dust(f.position, 0.8)
	var ax: float = clampf(f.position.x + f.facing * 4.6, -g.STAGE_HALF, g.STAGE_HALF)
	hook = {"t": 0.0, "x": f.position.x, "dir": f.facing, "ax": ax}
	_drop_rope()
	rope = Node3D.new()
	g.fx.add_child(rope)
	var n := 40
	for i in n:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05 if i % 2 == 0 else 0.085, ELO * 0.86, 0.03)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.93, 0.86, 0.68) if i % 2 == 0 else Color(0.98, 0.72, 0.2)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = (i + 0.5) * ELO
		rope.add_child(mi)


func _tick_hook(f: Fighter, _g: Jogo, dt: float) -> void:
	if hook.is_empty():
		return
	if f.state != Estado.ATTACK or f.move_name != "special2":  # apanhou no meio: solta o chicote e cai
		hook = {}
		_drop_rope()
		return
	if f.move_connected:  # o chute acertou: solta e quica para tras
		_let_go(f, Vector3(-hook.dir * 2.4, 4.0, 0))
		return
	hook.t += dt
	var up := 0.2
	var goal: Vector3
	if hook.t < up:
		var k: float = hook.t / up
		goal = Vector3(hook.x + hook.dir * 0.5 * k, 2.2 * sin(k * PI * 0.5), 0)
	else:  # pendulo: do alto ate raspar o chao, sempre dentro da arena
		var k: float = clampf((hook.t - up) / SWING, 0.0, 1.0)
		var a := (1.0 - k) * deg_to_rad(60.0)
		var w: float = absf(hook.ax - hook.x - hook.dir * 0.5)
		goal = Vector3(hook.ax - hook.dir * w * sin(a) / sin(deg_to_rad(60.0)), 4.4 * (1.0 - cos(a)), 0)
		if k >= 1.0:
			_let_go(f, Vector3(hook.dir * 2.0, 0, 0))
			return
	f.vel = (goal - f.position) / maxf(dt, 0.001)
	f.vel.z = 0.0
	if is_instance_valid(rope):  # da mao ate o alto
		var hand: Vector3 = goal + (Vector3(0, 2.2, 0.12) if hook.t < up else Vector3(hook.dir * 0.3, 1.64, 0.12))
		rope.global_position = hand
		rope.rotation.z = -atan2(hook.ax - hand.x, 7.4 - hand.y)


func _let_go(f: Fighter, v: Vector3) -> void:
	hook = {}
	_drop_rope()
	f.vel = v
	f.move = f.move.duplicate()
	f.move["float"] = false
	f.st_time = maxf(f.st_time, f.move.startup + f.move.active)


func _drop_rope() -> void:
	if is_instance_valid(rope):
		rope.queue_free()
	rope = null


# ------------------------------------------------------------ Maldicao do Farao

func ev_tomb(f: Fighter, g: Jogo) -> void:
	var o = f.opp
	var side: int = 1 if o.position.x >= f.position.x else -1
	var x: float = clampf(o.position.x + side * 1.5, -g.STAGE_HALF - 0.6, g.STAGE_HALF + 0.6)
	g.flash(0.3, OURO)
	g.shake(0.3)
	g.sfx("dami_tampa", 0.0, 0.0, 0.8)
	g.sfx("boom", -6.0, 0.0, 0.7)
	g.fx.dust(Vector3(x, 0, 0), 2.2)
	var root := Node3D.new()
	var box: Sprite3D = g.fx.prop("dami_tumba", 1.25)
	var lid: Sprite3D = g.fx.prop("dami_tampa", 1.25)
	lid.position.z = 0.05
	root.add_child(box)
	root.add_child(lid)
	var t := {"x": x, "side": side, "t": 0.0, "lid": lid, "got": false, "seen": false, "hands": 0, "node": root}
	tomb = t
	var high: float = box.texture.get_height() * box.pixel_size
	var act := func(u: float) -> Vector3:
		# sobe, a tampa corre para o lado, fecha em 0.86 e treme com as pancadas
		var open := clampf((u - 0.22) / 0.14, 0.0, 1.0) * (1.0 - clampf((u - 0.78) / 0.09, 0.0, 1.0))
		lid.position.x = side * open * 1.15
		lid.position.z = 0.05 if open < 0.02 else -0.08
		var j := 0.05 * sin(u * 95.0) if u > 0.9 and t.got else 0.0
		box.position.y = -high * (1.0 - clampf(u / 0.2, 0.0, 1.0))  # o no fica no chao: hazard abaixo de -2 m some
		lid.position.y = box.position.y
		return Vector3(x + j, 0, 0.3 if u > 0.8 else -0.3)
	g.add_hazard({"owner": f, "node": root, "pos": Vector3(x, 0, -0.3), "path": act, "hits": 0, "life": 1.92, "side": side, "src": "ult", "on_end": _tomb_end})
	# a boca do sarcofago: quem estiver perto e puxado e entra
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(x - side * 0.6, 1.4, 0), "half": Vector2(1.1, 1.4), "dmg": 60.0, "kb": 0.0, "stun": 0.7,
		"freeze": 1.3, "delay": 0.6, "life": 0.2, "dir": side, "cost": 100.0, "hitstop": 0.08, "src": "ult"})


func _tick_tomb(f: Fighter, g: Jogo, dt: float) -> void:
	if tomb.is_empty():
		return
	var o = f.opp
	tomb.t += dt
	var t: float = tomb.t
	if t > 0.24 and t < 0.8 and not tomb.got:
		if int(t / 0.09) > tomb.hands and tomb.hands < 9:
			tomb.hands = int(t / 0.09)
			_hand(g, tomb.x, o.position, tomb.side)
		if g.round_state == "fight" and not o.state in [Estado.DOWN, Estado.KO, Estado.GETUP] and o.invuln <= 0.0:
			var gap: float = tomb.x - tomb.side * 0.4 - o.position.x
			if absf(gap) < 5.0:  # correr para longe vence o puxao; ficar parado nao
				o.position.x = clampf(o.position.x + clampf(gap, -1.0, 1.0) * 4.2 * dt, -g.STAGE_HALF, g.STAGE_HALF)
	if t > 0.58 and t < 0.86 and not tomb.got and o.hurt_by_ult and o.combo_taken > 0 and o.state in [Estado.FROZEN, Estado.LAUNCHED, Estado.HITSTUN]:
		_shut_in(f, g)
	if tomb.got:
		if o.state == Estado.FROZEN:
			o.position = Vector3(clampf(tomb.x, -g.STAGE_HALF, g.STAGE_HALF), 0, 0)
			o.model.visible = false
			tomb.seen = true
		elif tomb.seen:  # saiu (explosao, nocaute): volta a aparecer
			_free_foe(f)


func _shut_in(f: Fighter, g: Jogo) -> void:
	var o = f.opp
	tomb.got = true
	o.vel = Vector3.ZERO
	o.position.y = 0.0
	o.stun = 1.7
	o.set_state(Estado.FROZEN)
	g.sfx("dami_tampa", 0.0, 0.0, 1.1)
	g.shake(0.2)
	for i in 4:
		var x: float = tomb.x
		g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 1.0, 0), "half": Vector2(1.2, 1.2), "dmg": 32.0, "kb": 0.0, "stun": 0.7, "freeze": 1.7,
			"delay": 0.22 + i * 0.2, "life": 0.1, "dir": tomb.side, "cost": 100.0, "hitstop": 0.05, "src": "ult", "sfx": "hit_heavy" if i % 2 else "slash_hit",
			"start": func():
				g.shake(0.16)
				g.fx.spark(Vector3(x + randf_range(-0.5, 0.5), randf_range(0.6, 2.4), 0.5), OURO, 0)})


## Mao de areia: brota da boca do sarcofago, estica ate o rival e recolhe.
func _hand(g: Jogo, x: float, to: Vector3, side: int) -> void:
	var s: Sprite3D = g.fx.prop("dami_mao", randf_range(0.8, 1.1), false)
	g.fx.add_child(s)
	s.flip_h = side < 0  # o desenho aponta para a esquerda
	var from := Vector3(x, randf_range(0.6, 1.9), 0.25)
	s.global_position = from
	s.scale = Vector3.ONE * 0.3
	var goal := Vector3(to.x + side * 0.55, clampf(to.y + from.y * 0.8, 0.4, 2.4), 0.25)
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", goal, 0.11)
	tw.parallel().tween_property(s, "scale", Vector3.ONE, 0.11)
	tw.tween_property(s, "global_position", from, 0.17)
	tw.tween_callback(s.queue_free)
	g.sfx("shadow", -12.0, 0.2, 1.5)


## A tampa voa em pedacos de ouro.
func _tomb_end(h: Dictionary) -> void:
	var f = h.owner
	var g = f.game
	if is_instance_valid(h.node):
		h.node.visible = false
	var x: float = h.pos.x
	var px: float = clampf(x, -g.STAGE_HALF, g.STAGE_HALF)
	g.flash(0.5, OURO)
	g.shake(0.45)
	g.sfx("dami_ouro", 0.0, 0.0)
	g.sfx("boom", 0.0, 0.0, 0.9)
	g.fx.pillar(Vector3(px, 0, 0), OURO)
	g.fx.glow_burst(Vector3(px, 1.4, 0), OURO, 1.4)
	for i in 3:
		g.fx.spark(Vector3(px + (i - 1) * 0.5, 0.8 + i * 0.6, 0.3), OURO, 0, true)
	_coins(g, Vector3(px, 1.4, 0.3))
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(px, 1.4, 0), "half": Vector2(1.5, 1.5), "dmg": 125.0, "kb": 3.0, "stun": 0.6, "launch": 10.0,
		"life": 0.12, "dir": -h.side, "cost": 100.0, "hitstop": 0.18, "src": "ult"})


func _coins(g: Jogo, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 46
	p.lifetime = 1.1
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector3(0, -17, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.78, 0.22)
	q.material = m
	p.mesh = q
	g.fx.add_child(p)
	p.global_position = at
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(p.queue_free)


func _free_foe(f: Fighter) -> void:
	if tomb.get("got", false) and f.opp != null:
		f.opp.model.visible = true
	tomb = {}
