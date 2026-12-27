extends EfeitosBase
## Habilidades: Nara.


func ev_harvest(f: Fighter, g: Jogo) -> void:
	g.sfx("slash", 0.0, 0.0, 0.6)
	g.sfx("shadow", -6.0)
	var n := g.fx.crescent(f.data.color, 1.05)
	if f.facing < 0:
		n.rotation.y = PI
	g.add_hazard({"owner": f, "node": n, "pos": f.position + Vector3(f.facing * 1.0, 0.95, 0), "vel": Vector3(f.facing * 11.0, 0, 0), "half": Vector2(0.4, 0.85),
		"dmg": 62.0, "kb": 2.0, "stun": 0.62, "pull": true, "life": 0.62, "projectile": true, "hitstop": 0.1, "sfx": "slash_hit"})


## Uma sombra brota atras do rival e corta na direcao de Nara: a defesa comum nao cobre as costas.
func ev_shade(f: Fighter, g: Jogo) -> void:
	g.sfx("shadow", -2.0, 0.0, 0.8)
	var face := -f.facing
	var x: float = clampf(f.opp.position.x - face * 1.15, -g.STAGE_HALF, g.STAGE_HALF)
	g.fx.mark(Vector3(x, 0, 0), f.data.color, 0.5, 0.35)
	fantasma(g, "nara", "light1", f.data.color, x, face, 0.22, 1.05, 0.0)
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(x + face * 0.8, 1.0, 0), "half": Vector2(0.75, 0.6), "dmg": 66.0, "kb": 4.0, "stun": 0.55,
		"delay": 0.5, "life": 0.14, "dir": face, "hitstop": 0.09, "sfx": "slash_hit"})


func ev_reaper(f: Fighter, g: Jogo) -> void:
	g.sfx("shadow", 0.0, 0.0, 0.5)
	g.flash(0.35, f.data.color)
	var clips := ["light1", "heavy"]
	for i in 2:
		var face: int = f.facing if i == 0 else -f.facing
		var h := {"owner": f, "node": null, "pos": Vector3(0, 1.4, 0), "half": Vector2(2.2, 1.4), "dmg": 120.0, "kb": 1.5, "stun": 0.9, "delay": 0.5 + i * 0.75,
			"life": 0.16, "dir": f.facing, "hitstop": 0.16, "cost": 100.0, "sfx": "slash_hit", "track": 0.0}
		if i == 1:
			h.launch = 10.0
			h.kb = 3.0
		h["start"] = func():
			g.sfx("slash", 2.0, 0.0, 0.45)
			g.shake(0.3)
		g.add_hazard(h)
		# a sombra nasce pelo relogio da luta, como o golpe dela
		g.add_hazard({"owner": f, "node": null, "pos": f.position, "hits": 0, "delay": maxf(0.02, i * 0.75), "life": 0.02, "start": func():
			if g.round_state == "fight":
				var x: float = f.opp.position.x - face * 1.9
				g.fx.smoke(Vector3(x, 1.4, -0.2), f.data.color, 50)
				fantasma(g, "nara", clips[i], f.data.color, x, face, 0.22, 2.5, 0.0)})
