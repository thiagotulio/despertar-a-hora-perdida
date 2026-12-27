extends RefCounted
## HABILIDADES do Ryu-jin. Uma instancia por lutador. f = Fighter, g = main.gd (Node). Os dois ficam SEM tipo.

const ROSA := Color(1.0, 0.3, 0.9)
## Presentes: dano, tempo tonto, empurrao, lancamento, metade da caixa, velocidade da queda, escala.
const PRESENTES := {
	"coracao": {"dmg": 26.0, "stun": 0.6, "kb": 0.4, "launch": 0.0, "half": Vector2(0.45, 0.4), "vy": -10.5, "sc": 1.0},
	"foguete": {"dmg": 33.0, "stun": 0.5, "kb": 2.0, "launch": 5.0, "half": Vector2(0.36, 0.45), "vy": -15.0, "sc": 1.0},
	"pato": {"dmg": 28.0, "stun": 0.5, "kb": 2.6, "launch": 0.0, "half": Vector2(0.62, 0.6), "vy": -11.5, "sc": 1.25},
}

var publico: Label3D      # contador de espectadores
var gente := 0.0          # espectadores mostrados
var alvo := 0             # espectadores de verdade
var vida_rival := 0.0


func reset(f: Fighter, _g: Jogo) -> void:
	alvo = randi_range(30, 60)
	gente = alvo
	vida_rival = f.opp.hp if f.opp else 0.0
	if is_instance_valid(publico):
		publico.visible = false


## A audiencia sobe com os golpes que ele acerta; a suprema viraliza de verdade.
func tick(f: Fighter, g: Jogo, dt: float) -> void:
	if f.opp == null:
		return
	if f.opp.hp < vida_rival - 0.5:
		alvo += int((vida_rival - f.opp.hp) * (40.0 if f.opp.hurt_by_ult else 6.0) * randf_range(0.8, 1.2))
	vida_rival = f.opp.hp
	gente = move_toward(gente, alvo, maxf(30.0, absf(alvo - gente) * 5.0) * dt)
	if not is_instance_valid(publico):
		publico = Label3D.new()
		publico.font = g.font_bold
		publico.font_size = 40
		publico.outline_size = 12
		publico.pixel_size = 0.0042
		publico.no_depth_test = true
		publico.modulate = ROSA.lerp(Color.WHITE, 0.55)
		publico.outline_modulate = Color(0.12, 0.0, 0.14)
		f.add_child(publico)
	publico.visible = g.round_state == "fight" and not f.state in [Estado.DOWN, Estado.KO, Estado.LAUNCHED]
	publico.position = Vector3(-0.1 * f.facing, 2.05, 0.1)
	publico.text = "AO VIVO  %s" % _milhar(int(gente))


func _milhar(n: int) -> String:
	return "%d.%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


# ------------------------------------------------------------ Drone na Cara

## O drone vai em zigue-zague; se bate no rival (ou na defesa dele), para ali e tira a foto.
func ev_drone(f: Fighter, g: Jogo) -> void:
	g.sfx("magic", -8.0, 0.0, 1.7)
	g.sfx("jump", -4.0, 0.0, 1.8)
	var n: Sprite3D = g.fx.prop("ryu_drone", 0.8, false)
	n.flip_h = f.facing < 0
	var from: Vector3 = f.position + Vector3(f.facing * 0.8, 1.35, 0.15)
	var lado: int = f.facing
	var voo := func(t: float) -> Vector3:
		var z := absf(fposmod(t * 3.6 + 0.5, 2.0) - 1.0) * 2.0 - 1.0  # dente de serra: -1..1
		n.rotation.z = -lado * (0.22 + 0.2 * sin(t * 24.0))
		return Vector3(from.x + lado * 9.5 * t, maxf(0.55, from.y - 0.1 + z * 0.55), 0.15)
	g.add_hazard({"owner": f, "node": n, "pos": from, "path": voo, "half": Vector2(0.34, 0.3), "dmg": 30.0, "kb": 0.4, "stun": 0.5,
		"life": 0.95, "dir": lado, "projectile": true, "hitstop": 0.06, "src": "special", "on_end": _foto})


func _foto(h: Dictionary) -> void:
	var f = h.owner
	var g = f.game
	if h.count < 1:  # passou reto ou foi derrubado: cai soltando fumaca
		g.fx.smoke(h.pos, ROSA, 12)
		return
	if f.state == Estado.FROZEN or f.opp == null or g.round_state != "fight":  # a Hora Perdida do rival estragou a foto
		return
	var pos := Vector3(f.opp.position.x, f.opp.position.y + 1.0, 0.0)
	_mira(g, pos)
	var foto := {"owner": f, "node": null, "pos": pos, "half": Vector2(0.9, 1.1), "dmg": 50.0, "kb": 0.5, "stun": 0.95, "delay": 0.16, "life": 0.1,
		"dir": h.dir, "hitstop": 0.12, "src": "special_foto", "track": 0.0}
	foto["start"] = func():
		g.sfx("ryu_flash", 2.0, 0.03)
		g.flash(0.5, Color(1.0, 0.95, 1.0))
		g.fx.glow_burst(foto.pos + Vector3(-h.dir * 0.7, 0.4, 0.2), Color(1.0, 0.85, 1.0), 0.8)
	foto["on_end"] = func(_h):
		if foto.count > 0 and f.opp.state in [Estado.HITSTUN, Estado.LAUNCHED]:
			_tontura(g, f.opp)
	g.add_hazard(foto)


## Cantos de visor fechando no rival, como na tela do celular.
func _mira(g: Jogo, pos: Vector3) -> void:
	var raiz := Node3D.new()
	g.fx.add_child(raiz)
	raiz.global_position = pos + Vector3(0, 0, 0.35)
	var m: StandardMaterial3D = g.fx.add_mat(Color.WHITE, 1.6, 0.95)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for deitado in [true, false]:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.36, 0.05, 0.02) if deitado else Vector3(0.05, 0.36, 0.02)
				mi.mesh = bm
				mi.material_override = m
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.position = Vector3(sx * (0.8 - (0.155 if deitado else 0.0)), sy * (1.05 - (0.0 if deitado else 0.155)), 0)
				raiz.add_child(mi)
	raiz.scale = Vector3.ONE * 1.7
	var tw := raiz.create_tween()
	tw.tween_property(raiz, "scale", Vector3.ONE, 0.14)
	tw.tween_interval(0.18)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(raiz.queue_free)


## Estrelinhas girando na cabeca enquanto o rival esta tonto.
func _tontura(g: Jogo, alvo_f) -> void:
	var raiz := Node3D.new()
	g.fx.add_child(raiz)
	for i in 3:
		raiz.add_child(g.fx.prop("ryu_estrela", 0.9, false))
	var dele: WeakRef = weakref(alvo_f)  # a luta pode ser trocada com as estrelas no ar
	var gira := func(t: float):
		var quem = dele.get_ref()
		if quem == null or t > 0.1 and not quem.state in [Estado.HITSTUN, Estado.LAUNCHED]:
			raiz.visible = false
			return
		raiz.global_position = quem.position + Vector3(0, 1.85, 0)
		for i in 3:
			var a := t * 9.0 + TAU * i / 3.0
			raiz.get_child(i).position = Vector3(cos(a) * 0.42, sin(a) * 0.09, 0.25 + sin(a) * -0.2)
	gira.call(0.0)
	var tw := raiz.create_tween()
	tw.tween_method(gira, 0.0, 0.95, 0.95)
	tw.tween_callback(raiz.queue_free)


# ------------------------------------------------------------ Chuva de Presentes

## Tres presentes sorteados caem perto do rival. Coracao devolve um pouco de vida, foguete explode e lanca, pato quica.
func ev_presentes(f: Fighter, g: Jogo) -> void:
	g.sfx("system", -4.0, 0.0, 1.5)
	for i in 6:
		_subir(g, ["ryu_coracao", "ryu_balao"][i % 2], f.position + Vector3(f.facing * 0.3 + randf_range(-0.5, 0.5), 1.7, 0.2), randf_range(0.7, 1.1), 0.04 * i, 1.6)
	var nomes: Array = PRESENTES.keys()
	for i in 3:
		_presente(f, g, nomes.pick_random(), 0.10 + i * 0.24, [0.15, 0.4, 0.15][i])


func _presente(f: Fighter, g: Jogo, qual: String, espera: float, folga: float) -> void:
	var d: Dictionary = PRESENTES[qual]
	var n: Sprite3D = g.fx.prop("ryu_" + qual, d.sc, false)
	n.flip_h = qual == "pato" and f.facing < 0
	var h := {"owner": f, "node": n, "pos": Vector3(f.opp.position.x, 6.2, 0.15), "vel": Vector3(0, d.vy, 0), "half": d.half, "dmg": d.dmg, "kb": d.kb,
		"stun": d.stun, "launch": d.launch, "delay": espera, "life": 1.1, "dir": f.facing, "hitstop": 0.06, "threat": true, "src": "special2", "track": folga}
	h["start"] = func():
		g.fx.mark(Vector3(h.pos.x, 0, 0), ROSA, 0.55, -6.0 / d.vy)
		if qual == "foguete":
			g.sfx("slash", -8.0, 0.0, 0.5)
		var t0: float = h.t
		var x0: float = h.pos.x
		h["path"] = func(t: float) -> Vector3:
			var k: float = t + espera - t0
			var y: float = 6.2 + d.vy * k
			if qual == "coracao":  # cai balancando
				n.rotation.z = sin(k * 14.0) * 0.25
			elif qual == "pato":
				var chao: float = (6.2 - 0.62) / -d.vy
				if k > chao:  # quica uma vez para a frente
					if not h.has("quicou"):
						h["quicou"] = true
						h.life = 0.42
						g.sfx("ryu_pato", 0.0, 0.08)
						g.fx.dust(Vector3(x0, 0, 0), 1.2)
						g.shake(0.08)
					var u: float = (k - chao) / 0.42
					n.rotation.z = -f.facing * u * 1.2
					n.scale = Vector3(1.0 + 0.25 * maxf(0.0, 1.0 - u * 5.0), 1.0 - 0.3 * maxf(0.0, 1.0 - u * 5.0), 1.0)
					return Vector3(x0 + f.facing * 1.5 * u, 0.62 + 2.6 * u * (1.0 - u), 0.15)
				return Vector3(x0, y, 0.15)
			if y <= 0.45 or h.count > 0:  # abre no chao ou na cabeca do rival
				h.life = 0.0
			return Vector3(x0, maxf(0.45, y), 0.15)
	h["on_end"] = func(_h): _abrir(f, g, qual, h)
	g.add_hazard(h)


func _abrir(f: Fighter, g: Jogo, qual: String, h: Dictionary) -> void:
	var p := Vector3(h.pos.x, maxf(0.4, h.pos.y), 0.2)
	match qual:
		"coracao":
			g.sfx("magic", -9.0, 0.05, 1.8)
			g.fx.spark(p, ROSA, 0, true)
			for i in 4:
				_subir(g, "ryu_coracao", p + Vector3(randf_range(-0.4, 0.4), 0, 0), 0.45, 0.02 * i, 0.9)
			if h.count > 0 and f.hp > 0.0 and f.opp.state in [Estado.HITSTUN, Estado.LAUNCHED]:
				f.hp = minf(f.max_hp, f.hp + 16.0)
				_subir(g, "ryu_coracao", f.position + Vector3(0, 1.4, 0.2), 0.8, 0.0, 0.9)
		"foguete":
			g.sfx("boom", -8.0, 0.08, 1.4)
			g.shake(0.14)
			g.fx.spark(p, Color(1.0, 0.7, 0.25), 0, true)
			g.fx.smoke(p, Color(1.0, 0.6, 0.8), 16)
			g.fx.glow_burst(p, Color(1.0, 0.6, 0.3), 0.6)
		_:
			g.fx.spark(p, Color(1.0, 0.9, 0.3), 0)
			g.fx.dust(Vector3(p.x, 0, 0), 0.8)


## Desenho pequeno que sobe balancando e some (coracoes e comentarios).
func _subir(g: Jogo, arte: String, pos: Vector3, sc: float, espera: float, sobe: float) -> void:
	var s: Sprite3D = g.fx.prop(arte, sc, false)
	g.fx.add_child(s)
	s.global_position = pos
	s.scale = Vector3.ONE * 0.01
	var tw := s.create_tween()
	tw.tween_interval(espera + 0.001)
	tw.tween_property(s, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "position", pos + Vector3(randf_range(-0.35, 0.35), sobe, 0), 0.75)
	tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.1)
	tw.tween_callback(s.queue_free)


# ------------------------------------------------------------ Viralizou

## A tela enche de comentarios, a horda de fas atravessa a arena e Ryu-jin fecha com um chute voador.
func ev_viral(f: Fighter, g: Jogo) -> void:
	g.sfx("ryu_plateia", 3.0, 0.0)
	g.sfx("system", 0.0, 0.0, 1.4)
	g.flash(0.35, ROSA)
	var meio: float = (f.position.x + f.opp.position.x) * 0.5
	for i in 64:
		var perto := i % 4 == 0
		var p := Vector3(meio + randf_range(-5.0, 5.0), randf_range(0.9, 3.3), randf_range(-1.6, -0.5))
		if perto:  # alguns passam na frente, mas longe do meio da tela
			p = Vector3(meio + [-1, 1].pick_random() * randf_range(2.6, 4.2), randf_range(0.4, 2.4), 0.9)
		_subir(g, ["ryu_balao", "ryu_coracao", "ryu_balao"][i % 3], p, randf_range(1.6, 2.8), 0.022 * i, randf_range(0.5, 1.1))
	var n := Node3D.new()
	for i in 3:
		var s: Sprite3D = g.fx.prop("ryu_fas", 1.0)
		s.hframes = 8
		s.offset = Vector2(0, s.texture.get_height() * 0.5)
		s.flip_h = f.facing < 0
		s.position = Vector3(-f.facing * i * 2.7, 0, 0.0 if i == 1 else -0.55)  # so a fileira do meio passa na frente
		n.add_child(s)
	var lado: int = f.facing
	var x0: float = f.opp.position.x - lado * 7.5
	var st := {"p": 0.0}
	var corre := func(t: float) -> Vector3:
		for i in 3:
			n.get_child(i).frame = (int(t * 16.0) + i * 3) % 8
		if t > st.p:
			st.p += 0.12
			g.shake(0.1)
			g.fx.dust(Vector3(x0 + lado * (12.0 * t - randf() * 6.0), 0, 0.2), 0.8)
		return Vector3(x0 + lado * 12.0 * t, 0, 0.25)
	# o golpe vale onde a horda pisa: a caixa cobre as tres fileiras
	g.add_hazard({"owner": f, "node": n, "pos": Vector3(x0, 0, 0), "path": corre, "half": Vector2(0.1, 0.1), "hits": 0, "life": 1.35, "dir": lado})
	var centro := func(t: float) -> Vector3: return Vector3(x0 + lado * (12.0 * t - 2.7), 0.8, 0)
	g.add_hazard({"owner": f, "node": null, "pos": centro.call(0.0), "path": centro, "half": Vector2(4.2, 0.8), "dmg": 30.0, "kb": 0.5, "stun": 0.75,
		"hits": 6, "rehit": 0.115, "life": 1.35, "dir": lado, "hitstop": 0.03, "cost": 100.0, "sfx": "hit_light"})
	_chute(f, g, lado)


## O proprio Ryu-jin entra voando: troca o desenho da suprema pelo do chute e e levado ate o rival.
func _chute(f: Fighter, g: Jogo, lado: int) -> void:
	var st := {"x": 0.0, "alvo": 0.0, "on": false}
	var golpe := {"owner": f, "node": null, "pos": Vector3(0, 1.2, 0), "half": Vector2(0.95, 1.2), "dmg": 135.0, "kb": 7.0, "stun": 0.6, "launch": 9.5,
		"delay": 1.6, "life": 0.14, "dir": lado, "cost": 100.0, "track": 0.0, "hitstop": 0.18, "wall": true}
	golpe["start"] = func():
		g.sfx("boom", 0.0, 0.0, 1.1)
		g.sfx("ryu_flash", 0.0, 0.0)
		g.flash(0.45, Color(1.0, 0.85, 1.0))
		g.shake(0.4)
		for i in 5:
			_subir(g, "ryu_coracao", Vector3(golpe.pos.x + randf_range(-0.9, 0.9), 1.0, 0.3), 1.3, 0.02 * i, 1.6)
	g.add_hazard(golpe)
	var voo := func(t: float) -> Vector3:
		if f.state != Estado.ATTACK or f.move_name != "ult":
			return f.position
		if not st.on:
			st.on = true
			st.x = f.position.x
			st.alvo = clampf(f.opp.position.x - lado * 1.05, -g.STAGE_HALF, g.STAGE_HALF)
			f.facing = lado
			f.invuln = 0.6
			f.move = f.move.duplicate()
			f.move.clip = "voadora"
			f.move.startup = f.st_time
			f.move.active = 0.42
			f.move.recovery = 0.3
			g.sfx("jump", 0.0, 0.0, 0.8)
		var k := clampf(t / 0.3, 0.0, 1.0)
		if k < 1.0:
			f.position.x = lerpf(st.x, st.alvo, k)
			f.position.y = sin(k * PI) * 1.1 + 0.02
			f.vel = Vector3.ZERO
			if int(t * 60.0) % 4 == 0:
				g.fx.afterimage(f)
		return f.position
	g.add_hazard({"owner": f, "node": null, "pos": f.position, "path": voo, "hits": 0, "delay": 1.36, "life": 0.4})
