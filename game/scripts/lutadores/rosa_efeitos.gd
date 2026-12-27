extends RefCounted
## HABILIDADES da Rosalind. Uma instancia por lutador.

const OURO := Color(1.0, 0.8, 0.35)
var setas := []        # setas que ainda podem ricochetear
var girou := false     # o Convite Recusado so responde uma vez


func reset(_f: Fighter, _g: Jogo) -> void:
	setas.clear()
	girou = false


func tick(f: Fighter, g: Jogo, _dt: float) -> void:
	for h in setas.duplicate():
		if h.life <= 0.0:
			setas.erase(h)
		elif absf(h.pos.x) >= g.STAGE_HALF and h.pos.x * h.vel.x > 0.0:
			_ricochete(h, g)
			h["quica"] = h.get("quica", 0) - 1
			if h.quica < 0:
				setas.erase(h)
	if f.state == Estado.ATTACK and f.move_name == "special2" and f.st_time >= f.move.startup and f.st_time < f.move.startup + f.move.active:
		_guarda(f, g)


func _seta(f: Fighter, g: Jogo, at: Vector3, face: int, dmg: float) -> Dictionary:
	var n: Sprite3D = g.fx.prop("rosa_seta", 1.15, false)
	n.flip_h = face < 0
	var h := {"owner": f, "node": n, "pos": at, "vel": Vector3(face * 14.0, 0, 0), "half": Vector2(0.4, 0.14), "dmg": dmg, "kb": 2.0,
		"stun": 0.5, "life": 2.4, "hits": 1, "projectile": true, "hitstop": 0.08, "sfx": "slash_hit"}
	g.sfx("rosa_seta", 0.0, 0.05)
	g.fx.spark(at, f.data.color, face)
	g.add_hazard(h)
	return h


# ------------------------------------------------------------ Flecha de Cortesia

## Acerta uma vez na ida e outra na volta, que chega pelas costas.
func ev_seta(f: Fighter, g: Jogo) -> void:
	var h := _seta(f, g, f.position + Vector3(f.facing * 1.3, 1.2, 0.1), f.facing, 50.0)
	h.hits = 2
	h.rehit = 9.0  # o segundo acerto so vale depois do ricochete
	setas.append(h)


func _ricochete(h: Dictionary, g: Jogo) -> void:
	h.vel.x = -h.vel.x
	h.pos.x = clampf(h.pos.x, -g.STAGE_HALF, g.STAGE_HALF)
	h.life = 1.8
	h.last = -99.0
	h.dmg = 27.0 if h.has("quica") else 36.0  # a reforcada bate mais vezes
	h.hits = h.count + 1 + mini(1, h.get("quica", 0))
	if is_instance_valid(h.node):
		h.node.flip_h = h.vel.x < 0.0
	g.fx.spark(h.pos, OURO, int(signf(h.vel.x)), true)
	g.sfx("block", -3.0, 0.05, 1.5)


# ------------------------------------------------------------ Convite Recusado

func ev_abre(f: Fighter, g: Jogo) -> void:
	girou = false
	g.sfx("rosa_abre", 0.0, 0.04)


## Pela frente nada passa, menos agarrao e suprema. Projetil volta ao dono; quem encosta leva o giro.
func _guarda(f: Fighter, g: Jogo) -> void:
	var foe: Fighter = f.opp
	var gap: float = (foe.position.x - f.position.x) * f.facing
	var suprema: bool = foe.state == Estado.ATTACK and foe.move_name == "ult"
	var tela := Rect2(f.position.x + (0.3 if f.facing > 0 else -1.75), f.position.y, 1.45, 1.9)
	for h in g.hazards.duplicate():
		if h.owner == f or h.t < h.delay or h.life <= 0.0:
			continue
		if h.cost >= 100.0:
			suprema = true
		elif (h.projectile or h.get("fuse", false)) and tela.intersects(g._haz_rect(h)):
			_devolve(h, f, g)
	if gap <= 0.0 or suprema or foe.state == Estado.ATTACK and foe.move_name == "throw":
		return
	f.invuln = maxf(f.invuln, 0.05)
	if girou or foe.state in [Estado.DOWN, Estado.KO, Estado.GETUP, Estado.HELD] or foe.invuln > 0.0:
		return
	var golpe: bool = foe.state == Estado.ATTACK and foe.move.dmg > 0.0 and foe.live(foe.st_time) and gap < foe.move.reach + 0.3 and foe.position.y < 1.6
	if golpe or tela.intersects(foe.body_rect()):
		_giro(f, g, maxf(gap, 0.9))


## Projetil em linha reta troca de dono e volta; o que segue um caminho proprio e destruido e respondido com uma seta.
func _devolve(h: Dictionary, f: Fighter, g: Jogo) -> void:
	g.fx.spark(h.pos, f.data.color, f.facing, true)
	g.sfx("block", 0.0, 0.04, 1.3)
	g.shake(0.1)
	if h.has("path") or h.get("fuse", false) or absf(h.vel.x) < 1.0:
		h.on_end = null
		h.hits = 0
		h.projectile = false  # ja destruido: nao pode anular a seta de resposta
		h.life = 0.0
		_seta(f, g, f.position + Vector3(f.facing * 1.5, 1.2, 0.1), f.facing, 60.0)
		return
	h.owner = f
	h.vel.x = f.facing * absf(h.vel.x) * 1.15
	h.dir = f.facing
	h.life = maxf(h.life, 1.4)
	h.count = 0
	h.hits = 1
	h.last = -99.0
	h.src = "special2"
	h.erase("pull")  # o puxao traria o rival para dentro da sombrinha
	if is_instance_valid(h.node):
		if h.node is Sprite3D:
			h.node.flip_h = not h.node.flip_h
		else:
			h.node.rotation.y += PI


func _giro(f: Fighter, g: Jogo, gap: float) -> void:
	girou = true
	g.sfx("slash", 0.0, 0.05, 0.8)
	g.fx.slash_arc(f, 8.0, f.data.color, 1.25)
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(f.position.x + f.facing * gap * 0.6, 0.95, 0), "half": Vector2(gap * 0.6 + 0.3, 1.0),
		"dmg": 78.0, "kb": 4.5, "stun": 0.55, "launch": 5.5, "life": 0.1, "dir": f.facing, "hitstop": 0.12, "sfx": "hit_heavy", "src": "special2"})


# ------------------------------------------------------------ Final Ruim

func ev_final(f: Fighter, g: Jogo) -> void:
	var foe: Fighter = f.opp
	var de: Vector3 = f.position + Vector3(f.facing * 0.2, 2.6, 0.1)
	g.flash(0.3, f.data.color)
	g.sfx("gong", 0.0, 0.0, 0.8)
	g.fx.clock_face(f.position + Vector3(0, 3.0, -0.4), OURO)
	for i in 6:
		_seta_teleguiada(f, g, foe, de, 0.1 + i * 0.13, i)
	# o lustre: avisa no chao, despenca e se parte
	var n := Node3D.new()
	n.add_child(g.fx.prop("rosa_lustre", 1.7))
	n.add_child(_corrente())
	g.add_hazard({"owner": f, "node": n, "pos": Vector3(foe.position.x, 10.5, 0.2), "vel": Vector3(0, -20.0, 0), "grav": 22.0, "half": Vector2(1.35, 0.8),
		"mid": 0.8, "dmg": 170.0, "kb": 2.0, "stun": 0.7, "launch": 9.0, "delay": 1.05, "life": 0.43, "dir": f.facing, "hitstop": 0.18, "cost": 100.0,
		"track": 0.0, "sfx": "rosa_cristal", "on_end": _queda.bind(g), "start": func():
			g.sfx("gong", 0.0, 0.0, 0.6)
			g.sfx("wall", -6.0, 0.0, 1.5)
			g.fx.mark(Vector3(foe.position.x, 0, 0), OURO, 1.4, 0.38)})


func _seta_teleguiada(f: Fighter, g: Jogo, foe: Fighter, de: Vector3, delay: float, i: int) -> void:
	var n: Sprite3D = g.fx.prop("rosa_seta", 1.15, false)
	var voo := func(t: float) -> Vector3:
		var ate := foe.position + Vector3(0, 0.75 + 0.12 * (i % 4), 0.1)
		n.rotation.z = atan2(ate.y - de.y, ate.x - de.x)
		return de.lerp(ate, minf(t / 0.16, 1.0))
	g.add_hazard({"owner": f, "node": n, "pos": de, "path": voo, "half": Vector2(0.3, 0.2), "dmg": 25.0, "kb": 0.3, "stun": 0.85, "delay": delay,
		"life": 0.24, "dir": f.facing, "projectile": true, "hitstop": 0.03, "cost": 100.0, "sfx": "slash_hit",
		"start": func(): g.sfx("rosa_seta", -3.0, 0.1, 1.1)})


func _corrente() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 9.0, 0.04)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.45, 0.32, 0.12)
	mi.material_override = m
	mi.position = Vector3(0, 7.3, -0.05)
	return mi


func _queda(h: Dictionary, g: Jogo) -> void:
	var x: float = h.pos.x
	if is_instance_valid(h.node):
		h.node.visible = false
	var resto: Sprite3D = g.fx.prop("rosa_lustre", 1.7)
	g.fx.add_child(resto)
	resto.global_position = Vector3(x, -0.12, 0.2)
	var tw := resto.create_tween()
	tw.tween_property(resto, "rotation:z", 0.1, 0.12)
	tw.tween_interval(0.45)
	tw.tween_property(resto, "modulate:a", 0.0, 0.25)
	tw.tween_callback(resto.queue_free)
	resto.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	g.fx.pillar(Vector3(x, 0, 0), OURO)
	for d in [-0.9, 0.0, 0.9]:
		g.fx.spark(Vector3(x + d, 0.6, 0.3), OURO, int(signf(d)), true)
	g.fx.dust(Vector3(x, 0, 0), 1.8)
	g.sfx("rosa_cristal", 1.0, 0.0)
	g.sfx("boom", -2.0, 0.0, 0.8)
	g.shake(0.45)
