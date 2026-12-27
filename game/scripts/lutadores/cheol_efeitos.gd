extends EfeitosBase
## Habilidades: Cheol-min.


func ev_forge(f: Fighter, g: Jogo) -> void:
	g.sfx("boom", -5.0, 0.0, 1.1)
	g.shake(0.18)
	var x0 := f.position.x
	for i in 4:
		var x := x0 + f.facing * (2.0 + i * 1.25)
		g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 0.85, 0), "half": Vector2(0.32, 0.85), "dmg": 46.0, "kb": 1.6, "launch": 6.0,
			"delay": 0.08 + i * 0.13, "life": 0.22, "dir": f.facing, "hitstop": 0.06, "threat": true, "start": func():
				g.fx.rise_prop("chama", Vector3(x, -0.05, -0.05), 1.0, 0.07, 0.16)
				g.fx.spark(Vector3(x, 0.3, 0), f.data.color, 0)
				g.sfx("burst", -12.0, 0.1, 1.3)})


func ev_temper(f: Fighter, g: Jogo) -> void:
	f.boost = 7.0
	g.fx.spark(f.position + Vector3(0, 1.9, 0.2), f.data.color, 0, true)
	g.fx.pillar(f.position, f.data.color)
	g.flash(0.2, f.data.color)
	g.sfx("gong", -4.0, 0.0, 1.8)
	g.sfx("meter_full", -6.0, 0.0)
	g._tag(f.pid, "EM BRASA!")


func ev_masterpiece(f: Fighter, g: Jogo) -> void:
	g.sfx("gong", 0.0, 0.0, 0.9)
	g.flash(0.3, f.data.color)
	for i in 6:
		var big := i == 5
		var h := {"owner": f, "node": null, "pos": Vector3(f.opp.position.x, 1.4, 0), "half": Vector2(0.34, 1.4), "dmg": 44.0, "kb": 0.8,
			"stun": 0.55, "delay": 0.14 + i * 0.22, "life": 0.18, "dir": f.facing, "hitstop": 0.05, "cost": 100.0, "track": 0.2, "sfx": "slash_hit"}
		if big:
			h.merge({"dmg": 100.0, "launch": 10.0, "hitstop": 0.16, "half": Vector2(0.6, 2.4), "delay": 1.42, "track": 0.0, "sfx": "hit_heavy"}, true)
			h.pos.y = 2.4
		h["start"] = func():
			var at := Vector3(h.pos.x, -0.6, 0.12 if big else -0.12)
			g.fx.rise_prop("espada", at, 1.7 if big else 0.9, 0.07, 0.3 if big else 0.14)
			g.fx.spark(Vector3(h.pos.x, 0.3, 0), f.data.color, 0, big)
			g.fx.dust(Vector3(h.pos.x, 0, 0), 1.4)
			g.sfx("boom", -4.0 if big else -11.0, 0.15)
			g.shake(0.35 if big else 0.12)
		g.add_hazard(h)
