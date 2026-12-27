extends EfeitosBase
## Habilidades: Theo.


## Muro: bate ao subir, depois fica de pe segurando projeteis e a passagem do rival.
func ev_wall(f: Fighter, g: Jogo) -> void:
	for h in g.hazards:
		if h.owner == f and h.get("solid", false):
			h.life = 0.0
	var x := clampf(f.position.x + f.facing * 1.5, -g.STAGE_HALF, g.STAGE_HALF)
	var n := g.fx.prop("muro", 1.0)
	g.sfx("wall", -2.0, 0.0, 0.8)
	g.shake(0.2)
	g.fx.dust(Vector3(x, 0, 0), 1.6)
	var h := {"owner": f, "node": n, "pos": Vector3(x, -1.5, -0.05), "half": Vector2(0.55, 0.78), "mid": 0.78, "dmg": 72.0, "kb": 4.5,
		"stun": 0.5, "launch": 5.0, "until": 0.2, "life": 2.6, "dir": f.facing, "solid": true, "hitstop": 0.1, "sfx": "hit_heavy"}
	h["path"] = func(t: float) -> Vector3: return Vector3(x, minf(0.0, -1.5 + t * 20.0), -0.05)
	g.add_hazard(h)


func ev_barrel(f: Fighter, g: Jogo) -> void:
	g.sfx("jump", -4.0, 0.0, 0.8)
	g.add_hazard({"owner": f, "node": g.fx.prop("dinamite", 1.0, false), "pos": f.position + Vector3(f.facing * 0.7, 1.5, 0),
		"vel": Vector3(f.facing * 6.4, 5.4, 0), "grav": 17.0, "spin": -f.facing * 9.0, "half": Vector2(0.2, 0.25), "hits": 0, "fuse": true,
		"life": 3.0, "threat": true, "on_end": _barrel_boom.bind(g)})


func _barrel_boom(h: Dictionary, g: Jogo) -> void:
	var p := Vector3(h.pos.x, maxf(0.5, h.pos.y), 0)
	g.fx.spark(p, Color(1.0, 0.7, 0.2), 0, true)
	g.fx.smoke(p, Color(0.6, 0.5, 0.4), 24)
	g.fx.glow_burst(p, Color(1.0, 0.6, 0.2), 1.0)
	g.fx.dust(Vector3(p.x, 0, 0), 1.6)
	g.sfx("boom", -3.0, 0.1)
	g.shake(0.25)
	g.add_hazard({"owner": h.owner, "node": null, "pos": p, "half": Vector2(0.95, 0.9), "dmg": 78.0, "kb": 3.0, "launch": 8.0,
		"life": 0.1, "hitstop": 0.1, "src": "special2"})


## Bola de demolicao: pendulo que varre a arena, ida e volta, acompanhando o rival.
func ev_wrecking(f: Fighter, g: Jogo) -> void:
	g.sfx("wall", 0.0, 0.0, 0.6)
	var n := Node3D.new()
	var ball := g.fx.prop("bola", 1.1, false)
	n.add_child(ball)
	var chain := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 9.0, 0.05)
	chain.mesh = bm
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color(0.16, 0.16, 0.2)
	chain.material_override = cm
	chain.position = Vector3(0, 5.4, -0.05)
	n.add_child(chain)
	var state := {"x": f.opp.position.x, "side": 0}
	var swing := func(t: float) -> Vector3:
		state.x = lerpf(state.x, f.opp.position.x, 0.05)
		var a := -f.facing * cos(minf(t / 0.85, 2.0) * PI) * 1.15
		var s := int(signf(a))
		if s != state.side:
			state.side = s
			g.sfx("slash", 0.0, 0.05, 0.5)
			g.shake(0.12)
		n.rotation.z = a
		return Vector3(state.x + sin(a) * 9.0, 10.1 - cos(a) * 9.0, 0.15)
	g.add_hazard({"owner": f, "node": n, "pos": Vector3(state.x, 12.0, 0), "path": swing, "half": Vector2(0.95, 0.95), "dmg": 130.0, "kb": 3.0,
		"stun": 0.9, "hits": 2, "rehit": 0.5, "last_launch": 8.5, "last_kb": 11.0, "wall": true, "life": 1.7, "hitstop": 0.16, "cost": 100.0, "early": true})
