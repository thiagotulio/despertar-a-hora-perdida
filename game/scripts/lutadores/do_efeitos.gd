extends EfeitosBase
## Habilidades: Do.


func ev_wave(f: Fighter, g: Jogo) -> void:
	g.sfx("slash", 0.0, 0.0, 0.7)
	var n := g.fx.crescent(f.data.color, 1.1)
	if f.facing < 0:
		n.rotation.y = PI
	g.add_hazard({"owner": f, "node": n, "pos": f.position + Vector3(f.facing * 0.9, 0.9, 0), "vel": Vector3(f.facing * 12.0, 0, 0),
		"half": Vector2(0.4, 0.9), "dmg": 85.0, "kb": 3.5, "stun": 0.5, "launch": 0.0, "life": 1.6, "projectile": true, "hitstop": 0.1})


func ev_clock(f: Fighter, g: Jogo) -> void:
	var p := f.position + Vector3(f.facing * 1.5, 1.15, 0)
	g.fx.clock_face(p, f.data.color)
	g.sfx("perfect", -2.0, 0.0, 0.8)
	g.add_hazard({"owner": f, "node": null, "pos": p, "half": Vector2(1.0, 1.1), "dmg": 24.0, "kb": 0.0, "stun": 0.5, "freeze": 0.85,
		"life": 0.16, "dir": f.facing, "hitstop": 0.08})


func ev_stars(f: Fighter, g: Jogo) -> void:
	g.sfx("system", 0.0)
	g.flash(0.3, f.data.color)
	var target: Fighter = f.opp
	for i in 7:
		var x := target.position.x
		var h := {"owner": f, "node": g.fx.sky_sword(f.data.color), "pos": Vector3(x, 13.0 + i * 0.5, randf_range(-0.3, 0.3)),
			"vel": Vector3(0, -30.0, 0), "half": Vector2(0.32, 0.9), "dmg": 40.0, "kb": 1.0, "stun": 0.55, "delay": 0.12 + i * 0.17,
			"life": 0.8, "dir": f.facing, "hitstop": 0.05, "cost": 100.0, "on_end": _star_land.bind(g), "track": 0.0 if i == 6 else 0.28}
		if i == 6:
			h.dmg = 80.0
			h.launch = 9.0
			h.hitstop = 0.14
		g.add_hazard(h)


func _star_land(h: Dictionary, g: Jogo) -> void:
	var p: Vector3 = h.pos
	p.y = 0.2
	g.fx.spark(p, h.owner.data.color, 0, true)
	g.fx.pillar(Vector3(p.x, 0, 0), h.owner.data.color)
	g.fx.dust(Vector3(p.x, 0, 0), 1.3)
	g.sfx("boom", -10.0, 0.15)
	g.shake(0.12)
