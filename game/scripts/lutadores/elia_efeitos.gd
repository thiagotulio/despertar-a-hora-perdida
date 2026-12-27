extends EfeitosBase
## Habilidades: Elia.


func ev_ice(f: Fighter, g: Jogo) -> void:
	g.sfx("magic", -2.0, 0.05, 1.4)
	var n := g.fx.prop("gelo", 0.95, false)
	n.flip_h = f.facing < 0
	g.add_hazard({"owner": f, "node": n, "pos": mao(f) + Vector3(f.facing * 0.5, -0.05, 0), "vel": Vector3(f.facing * 13.0, 0, 0), "half": Vector2(0.6, 0.2),
		"dmg": 52.0, "kb": 2.0, "stun": 0.5, "freeze": 0.6, "life": 1.3, "projectile": true, "hitstop": 0.09})


func ev_bolt(f: Fighter, g: Jogo) -> void:
	var gap := (f.opp.position.x - f.position.x) * f.facing
	g.fx.afterimage(f)
	g.fx.bolt(Vector3(f.position.x, 0, 0), 1.2)
	f.position.x = clampf(f.position.x + f.facing * (gap - 1.15 if gap > 1.15 and gap < 6.6 else 0.0 if gap <= 1.15 else 5.0), -g.STAGE_HALF, g.STAGE_HALF)
	f.invuln = 0.12
	g.fx.afterimage(f)
	g.fx.spark(f.position + Vector3(0, 1.0, 0.2), f.data.color, 0, true)
	g.sfx("burst", -6.0, 0.05, 1.5)


## Fogo, gelo, vento e raio, um de cada vez, onde o rival estiver.
func ev_crowns(f: Fighter, g: Jogo) -> void:
	g.sfx("magic", 0.0, 0.0, 0.7)
	g.flash(0.3, f.data.color)
	var fire := {"owner": f, "node": null, "pos": Vector3(0, 0.9, 0), "half": Vector2(0.4, 0.9), "dmg": 52.0, "kb": 0.5, "stun": 0.6,
		"delay": 0.12, "life": 0.2, "dir": f.facing, "cost": 100.0, "track": 0.0}
	fire["start"] = func():
		g.fx.rise_prop("chama", Vector3(fire.pos.x, -0.05, 0.1), 1.2, 0.07, 0.25)
		g.fx.spark(Vector3(fire.pos.x, 0.5, 0), Color(1, 0.5, 0.1), 0, true)
		g.sfx("burst", -5.0)
	g.add_hazard(fire)
	var ice := {"owner": f, "node": null, "pos": Vector3(0, 1.05, 0), "half": Vector2(0.9, 0.3), "dmg": 52.0, "kb": 0.0, "stun": 0.6, "freeze": 0.5,
		"delay": 0.52, "life": 0.18, "dir": f.facing, "cost": 100.0, "track": 0.0}
	ice["start"] = func():
		for d in [-1, 1]:
			var s := g.fx.prop("gelo", 1.0, false)
			s.flip_h = d > 0
			g.fx.add_child(s)
			s.global_position = Vector3(ice.pos.x + d * 2.4, 1.05, 0.2)
			var tw := s.create_tween()
			tw.tween_property(s, "global_position:x", ice.pos.x + d * 0.3, 0.08)
			tw.tween_interval(0.25)
			tw.tween_callback(s.queue_free)
		g.sfx("magic", -2.0, 0.0, 1.6)
	g.add_hazard(ice)
	var wind := {"owner": f, "node": null, "pos": Vector3(0, 1.0, 0), "half": Vector2(0.9, 1.0), "dmg": 52.0, "kb": 0.4, "stun": 0.7, "launch": 7.5,
		"delay": 0.95, "life": 0.18, "dir": f.facing, "cost": 100.0, "track": 0.0, "sfx": "slash_hit"}
	wind["start"] = func():
		for i in 3:
			var c := g.fx.crescent(Color(0.4, 1.0, 0.5), 1.0)
			g.fx.add_child(c)
			c.global_position = Vector3(wind.pos.x, 0.6 + i * 0.5, 0.2)
			c.rotation.y = PI * (i % 2)
			var tw := c.create_tween()
			tw.tween_property(c, "scale", Vector3.ONE * 1.6, 0.22)
			tw.tween_callback(c.queue_free)
		g.sfx("slash", 0.0, 0.0, 0.8)
	g.add_hazard(wind)
	var bolt := {"owner": f, "node": null, "pos": Vector3(0, 2.6, 0), "half": Vector2(0.75, 2.6), "dmg": 110.0, "kb": 2.0, "stun": 0.6, "launch": 9.5,
		"delay": 1.38, "life": 0.14, "dir": f.facing, "cost": 100.0, "track": 0.0, "hitstop": 0.16}
	bolt["start"] = func():
		for i in 3:
			g.fx.bolt(Vector3(bolt.pos.x + (i - 1) * 0.45, 0, 0), 1.9)
		g.fx.pillar(Vector3(bolt.pos.x, 0, 0), Color(1.0, 0.95, 0.5))
		g.flash(0.5, Color(1.0, 0.97, 0.75))
		g.sfx("boom", 0.0, 0.0, 1.1)
		g.shake(0.4)
	g.add_hazard(bolt)
