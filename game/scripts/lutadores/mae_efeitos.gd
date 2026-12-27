extends RefCounted
## HABILIDADES. Uma instancia por lutador. f = Fighter, g = main.gd (Node). Deixe os dois SEM tipo e declare tipos nas variaveis locais.
## Opcionais: reset(f, g) no comeco de cada round; tick(f, g, dt) a cada quadro.

const BEBADA := 6.0          # segundos de efeito do gole
const DISPARO := 0.62        # quando as petalas param de flutuar e partem

var esquiva := false         # ainda vai escapar sozinha de um golpe
var cabaca: Sprite3D = null  # gira sobre a cabeca enquanto ela esta bebada


func reset(_f: Fighter, _g: Jogo) -> void:
	esquiva = false
	_guarda_cabaca()


func tick(f: Fighter, g: Jogo, dt: float) -> void:
	if f.boost <= 0.0 or f.hp <= 0.0:
		esquiva = false
		_guarda_cabaca()
		return
	var t: float = g.clock
	if is_instance_valid(cabaca):
		cabaca.position = Vector3(sin(t * 4.0) * 0.32, 2.05 + sin(t * 8.0) * 0.05, 0.12)
		cabaca.rotation.z = sin(t * 4.0 + 1.2) * 0.7
		cabaca.visible = f.boost > 1.2 or fmod(t, 0.2) < 0.12  # pisca quando esta passando
	if f.state == Estado.IDLE:  # nao para quieta
		f.position.x = clampf(f.position.x + sin(t * 3.2) * 0.45 * dt, -g.STAGE_HALF, g.STAGE_HALF)
	if esquiva and f.position.y <= 0.0 and f.invuln <= 0.0 and f.state in [Estado.IDLE, Estado.WALK, Estado.ATTACK] and _perigo(f, g, dt):
		_escapa(f, g)


func _guarda_cabaca() -> void:
	if is_instance_valid(cabaca):
		cabaca.queue_free()
	cabaca = null


## Um golpe do rival encostaria nela neste quadro ou nos dois seguintes? Agarrao e suprema nao contam.
func _perigo(f: Fighter, g: Jogo, dt: float) -> bool:
	var foe: Fighter = f.opp
	if foe == null or g.round_state != "fight":
		return false
	var corpo: Rect2 = f.body_rect().grow(0.08)
	if foe.state == Estado.ATTACK and foe.move.dmg > 0.0 and not foe.move.get("throw", false) and foe.move.get("cost", 0.0) < 100.0 \
			and foe.hits_in_move < int(foe.move.get("hits", 1)):
		for k in 3:
			var quando: float = foe.st_time + dt * k
			if quando < foe.move.startup or quando > foe.move.startup + foe.move.active + foe.move.recovery or not foe.live(quando):
				continue
			var fr: Array = foe.move_frame(quando)
			foe.model.show_frame(foe.move.clip, fr[0], fr[1])
			for r in foe.model.strike(foe.facing):
				r.position += Vector2(foe.position.x + foe.vel.x * dt * k, foe.position.y)
				if r.intersects(corpo):
					return true
	for h in g.hazards:
		if h.owner == foe and h.dmg > 0.0 and h.cost < 100.0 and h.count < h.hits and h.t + dt * 2.0 >= h.delay and h.t - h.last + dt * 2.0 >= h.rehit \
				and h.t - h.delay <= h.get("until", 99.0) and not h.has("track"):
			var c := Rect2(Vector2(h.pos.x, h.pos.y + h.get("mid", 0.0)) - h.half, h.half * 2.0)
			c = c.merge(Rect2(c.position + Vector2(h.vel.x, h.vel.y) * dt * 2.0, c.size))
			if c.intersects(corpo):
				return true
	return false


## Tropeca para tras bem na hora: o golpe passa no vazio.
func _escapa(f: Fighter, g: Jogo) -> void:
	esquiva = f.reforco.doses > 0  # o gole reforcado vale por tres
	f.reforco.doses = maxi(0, f.reforco.doses - 1)
	f.invuln = 0.4
	g.fx.afterimage(f)
	var longe: int = -1 if f.opp.position.x > f.position.x else 1
	f.vel.x = longe * 5.0
	g.sfx("jump", -2.0, 0.05, 0.8)
	g.sfx("mae_gole", -8.0, 0.05, 1.7)
	_petalas_soltas(g, f.position + Vector3(0, 1.0, 0.1), f.data.color, 14)
	g._tag(f.pid, "HIC!")


# ------------------------------------------------------------ Passo da Petala

## Seis petalas saem devagar em leque e, no mesmo instante, miram o rival e partem.
func ev_petalas(f: Fighter, g: Jogo) -> void:
	g.sfx("mae_petalas", -2.0)
	var disse := {"foi": false}
	for i in 6:
		var n: Sprite3D = g.fx.prop("mae_petala", 1.0, false)
		var de: Vector3 = f.position + Vector3(f.facing * 0.7, 1.15, 0.15)
		var a := deg_to_rad(-20.0 + i * 32.0)
		var ate: Vector3 = de + Vector3(f.facing * (0.55 + cos(a) * 0.95), 0.25 + sin(a) * 0.95, 0)
		ate.y = maxf(ate.y, 0.45)
		ate.x = clampf(ate.x, -g.STAGE_HALF, g.STAGE_HALF)
		var alvo: Fighter = f.opp
		var lado: int = f.facing
		var mira := {"v": Vector3.ZERO, "p": ate}
		var parte := DISPARO + i * 0.035
		var voa := func(t: float) -> Vector3:
			if t < parte:
				n.rotation.z = lado * (t * 5.0 + i)
				var k := 1.0 - pow(1.0 - t / parte, 2.5)
				mira.p = de.lerp(ate, k) + Vector3(sin(t * 7.0 + i) * 0.06, sin(t * 5.0 + i * 1.7) * 0.07, 0)
				return mira.p
			if mira.v == Vector3.ZERO:
				var meio := Vector3(alvo.position.x, clampf(alvo.position.y + 0.55 + i * 0.16, 0.5, 4.0), mira.p.z)
				var d: Vector3 = meio - mira.p
				mira.v = (d.normalized() if d.length() > 0.2 else Vector3(lado, 0, 0)) * 15.0
				n.rotation.z = atan2(mira.v.y, mira.v.x)
				n.scale = Vector3(1.5, 0.9, 1.0)
				if not disse.foi:
					disse.foi = true
					g.sfx("slash", -2.0, 0.05, 1.5)
			var p: Vector3 = mira.p + mira.v * (t - parte)
			p.y = maxf(p.y, 0.15)  # raspa no chao em vez de sumir nele
			return p
		# "last" em 0 com "rehit" = so corta depois que dispara
		g.add_hazard({"owner": f, "node": n, "pos": de, "path": voa, "half": Vector2(0.26, 0.2), "dmg": 13.0, "kb": 0.9, "stun": 0.42, "last": 0.0, "rehit": parte,
			"life": 1.5, "dir": lado, "projectile": true, "hitstop": 0.03, "sfx": "slash_hit", "src": "special"})


# ------------------------------------------------------------ Gole

func ev_gole(_f: Fighter, g: Jogo) -> void:
	g.sfx("mae_gole", 0.0, 0.03)


func ev_bebada(f: Fighter, g: Jogo) -> void:
	f.reforco.doses = 0
	f.boost = BEBADA
	esquiva = true
	_guarda_cabaca()
	cabaca = g.fx.prop("mae_cabaca", 0.65, false)
	f.add_child(cabaca)
	cabaca.position = Vector3(0, 2.05, 0.12)
	g.flash(0.15, f.data.color)
	g.fx.spark(f.position + Vector3(f.facing * 0.2, 1.6, 0.2), f.data.color, 0, true)
	_petalas_soltas(g, f.position + Vector3(0, 1.4, 0.1), f.data.color, 18)
	g._tag(f.pid, "SAÚDE!")


# ------------------------------------------------------------ Mil Flores

## A ameixeira brota pelada atras do rival, floresce, e as petalas caem cortando. No fim, um corte so.
func ev_mil_flores(f: Fighter, g: Jogo) -> void:
	var rival: Fighter = f.opp
	var x: float = clampf(rival.position.x + f.facing * 0.5, -g.STAGE_HALF, g.STAGE_HALF)
	g.sfx("wall", -2.0, 0.0, 0.7)
	g.shake(0.25)
	g.fx.dust(Vector3(x, 0, 0), 2.0)
	_arvore(g, x)
	g.add_hazard({"owner": f, "node": null, "pos": f.position, "hits": 0, "delay": 0.3, "life": 0.02, "start": func():
		if g.round_state == "fight":
			g.sfx("mae_petalas", 2.0, 0.0, 0.8)
			g.flash(0.3, f.data.color)})
	for i in 6:
		var h := {"owner": f, "node": null, "pos": Vector3(0, 1.3, 0), "half": Vector2(1.1, 1.6), "dmg": 28.0, "kb": 0.2, "stun": 0.7, "delay": 0.5 + i * 0.16,
			"life": 0.09, "dir": f.facing, "hitstop": 0.03, "cost": 100.0, "track": 0.0, "sfx": "slash_hit"}
		h["start"] = func():
			var c := Vector3(rival.position.x, rival.position.y + 1.0, 0.25)
			for k in 3:
				_risco(g, c, f.data.color, randf_range(-1.1, -2.0) if (i + k) % 2 == 0 else randf_range(1.1, 2.0))
			g.sfx("slash", -9.0, 0.2, 1.6)
		g.add_hazard(h)
	var fim := {"owner": f, "node": null, "pos": Vector3(0, 1.5, 0), "half": Vector2(1.6, 1.9), "dmg": 145.0, "kb": 3.0, "stun": 0.6, "launch": 10.0,
		"delay": 1.68, "life": 0.14, "dir": f.facing, "hitstop": 0.18, "cost": 100.0, "track": 0.0, "sfx": "slash_hit"}
	fim["start"] = func():
		_corte_final(g, Vector3(rival.position.x, 1.35, 0.3), f.facing, f.data.color)
	g.add_hazard(fim)


## Folha de 9 quadros: 0 pelada ... 8 em flor. Desabrocha, espera a chuva e volta a perder as flores.
func _arvore(g: Jogo, x: float) -> void:
	var s: Sprite3D = g.fx.prop("mae_ameixeira", 1.15)
	s.hframes = 9
	s.frame = 0
	g.world.add_child(s)
	s.global_position = Vector3(x, -0.12, -0.9)
	s.scale = Vector3(0.35, 0.02, 1.0)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): s.frame = int(v), 0.0, 8.0, 0.3)
	tw.tween_interval(1.12)
	tw.tween_method(func(v: float): s.frame = int(v), 8.0, 0.0, 0.35)
	tw.tween_property(s, "scale", Vector3(0.6, 0.0, 1.0), 0.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)
	var chuva := _nuvem(g, Color(1.0, 0.6, 0.76), 70, 1.0)
	chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	chuva.emission_box_extents = Vector3(1.6, 0.6, 0.3)
	chuva.direction = Vector3(0, -1, 0)
	chuva.spread = 20.0
	chuva.initial_velocity_min = 2.0
	chuva.initial_velocity_max = 5.0
	chuva.gravity = Vector3(0, -3.0, 0)
	g.world.add_child(chuva)
	chuva.global_position = Vector3(x, 3.0, 0.1)
	var t2 := chuva.create_tween()
	t2.tween_interval(0.4)
	t2.tween_callback(func(): chuva.emitting = true)
	t2.tween_interval(1.4)
	t2.tween_callback(func(): chuva.emitting = false)
	t2.tween_interval(1.1)
	t2.tween_callback(chuva.queue_free)


## Um risco curto de lamina atravessando o rival, com uma petala na ponta.
func _risco(g: Jogo, c: Vector3, col: Color, ang: float) -> void:
	var de := c + Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.7), 0)
	var dir := Vector3(cos(ang), sin(ang), 0)
	var mi := _fio(g, col.lerp(Color.WHITE, 0.45), 1.7, 0.05)
	mi.global_position = de
	mi.rotation.z = ang
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 1.0), 0.05).from(Vector3(0.1, 1.6, 1.0))
	tw.tween_property(mi, "scale", Vector3(1.1, 0.02, 1.0), 0.13)
	tw.tween_callback(mi.queue_free)
	var s: Sprite3D = g.fx.prop("mae_petala", 1.1, false)
	g.world.add_child(s)
	s.global_position = de - dir * 1.4
	s.rotation.z = ang
	var t2 := s.create_tween()
	t2.tween_property(s, "global_position", de + dir * 1.2, 0.14)
	t2.tween_callback(s.queue_free)


## O corte unico: um fio branco cruza a tela inteira, fica um instante e abre.
func _corte_final(g: Jogo, c: Vector3, lado: int, col: Color) -> void:
	g.sfx("mae_corte", 3.0, 0.0)
	g.flash(0.5, Color(1.0, 0.85, 0.92))
	g.shake(0.45)
	for spec in [[col, 0.34, 0.32], [Color(1.0, 0.96, 0.98), 0.10, 0.24]]:
		var mi := _fio(g, spec[0], 13.0, spec[1])
		mi.global_position = c + Vector3(0, 0, 0.05 if spec[1] < 0.2 else 0.0)
		mi.rotation.z = lado * 0.32
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE, 0.05).from(Vector3(0.02, 1.0, 1.0))
		tw.tween_interval(0.12)
		tw.tween_property(mi, "scale", Vector3(1.05, 0.01, 1.0), spec[2])
		tw.tween_callback(mi.queue_free)
	_petalas_soltas(g, c, col, 46)


func _fio(g: Jogo, col: Color, comp: float, larg: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m: StandardMaterial3D = g.fx.add_mat(col, 2.4, 0.95)
	var b := QuadMesh.new()
	b.size = Vector2(comp, larg)
	mi.mesh = b
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world.add_child(mi)
	return mi


func _nuvem(_g: Jogo, col: Color, quantas: int, vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = quantas
	p.lifetime = vida
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.10, 0.055)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	q.material = m
	p.mesh = q
	return p


func _petalas_soltas(g: Jogo, onde: Vector3, col: Color, quantas: int) -> void:
	var p := _nuvem(g, col.lerp(Color.WHITE, 0.25), quantas, 0.8)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 110.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -4.0, 0)
	g.world.add_child(p)
	p.global_position = onde
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(p.queue_free)
