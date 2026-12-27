extends EfeitosBase
## Habilidades: Yoon.


func ev_orb(f: Fighter, g: Jogo) -> void:
	g.sfx("magic", -2.0)
	g.add_hazard({"owner": f, "node": g.fx.glow_ball(f.data.color, 0.32), "pos": mao(f), "vel": Vector3(f.facing * 9.0, 0, 0),
		"half": Vector2(0.35, 0.35), "dmg": 80.0, "kb": 3.0, "stun": 0.5, "life": 2.2, "projectile": true, "hitstop": 0.1})


## Avisa no chao e estoura onde o rival estava.
func ev_geyser(f: Fighter, g: Jogo) -> void:
	g.sfx("magic", -4.0, 0.0, 0.8)
	var x: float = f.opp.position.x
	g.fx.mark(Vector3(x, 0, 0), f.data.color, 0.6, 0.4)
	g.add_hazard({"owner": f, "node": null, "pos": Vector3(x, 1.15, 0), "half": Vector2(0.42, 1.15), "dmg": 78.0, "kb": 1.2, "launch": 10.0,
		"delay": 0.42, "life": 0.4, "dir": f.facing, "hitstop": 0.1, "start": func():
			g.fx.rise_prop("geiser", Vector3(x, -0.05, -0.05), 1.15, 0.1, 0.3)
			g.fx.spark(Vector3(x, 0.4, 0), f.data.color, 0, true)
			g.sfx("boom", -6.0, 0.0, 1.2)
			g.shake(0.15)})


func ev_beam(f: Fighter, g: Jogo) -> void:
	g.sfx("beam", 0.0, 0.0, 0.6)
	g.sfx("boom", -4.0)
	var length := 16.0
	var n := g.fx.beam(f.data.color, length)
	if f.facing < 0:
		n.scale.x = -1.0
	var start := mao(f) + Vector3(0, 0.1, 0)
	g.world.add_child(n)
	n.add_to_group("relogio")
	n.global_position = start
	n.scale = Vector3(f.facing, 0.1, 1)  # espelha sem girar, para continuar atras dos lutadores
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(f.facing, 1, 1), 0.08)
	tw.tween_interval(0.75)
	tw.tween_property(n, "scale", Vector3(f.facing, 0.01, 1), 0.15)
	tw.tween_callback(n.queue_free)
	g.shake(0.25)
	g.flash(0.35, f.data.color)
	g.add_hazard({"owner": f, "node": null, "pos": start + Vector3(f.facing * length / 2.0, 0, 0), "half": Vector2(length / 2.0, 0.6),
		"dmg": 42.0, "kb": 1.0, "stun": 0.5, "hits": 7, "rehit": 0.11, "life": 0.85, "last_launch": 8.0, "last_dmg": 70.0,
		"hitstop": 0.04, "dir": f.facing, "cost": 100.0, "sfx": "hit_light"})
