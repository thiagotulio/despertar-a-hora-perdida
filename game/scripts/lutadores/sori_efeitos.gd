extends EfeitosBase
## Habilidades: Baek So-ri.


func ev_toll(f: Fighter, g: Jogo) -> void:
	badalada(f, g, f.position.x + f.facing * 1.1, 0.0, 60.0)


## Badalada: uma onda rente ao chao para cada lado. Pular passa por cima.
func badalada(f: Fighter, g: Jogo, x: float, delay: float, dmg: float) -> void:
	var speed := 9.0
	var life := 1.0
	g.fx.toll_ring(Vector3(x, 0, 0), f.data.color, speed, life, delay)
	if delay <= 0.0:
		g.sfx("gong", -2.0, 0.04, 1.3)
		g.fx.dust(Vector3(x, 0, 0), 1.4)
		g.shake(0.16)
	var par := {"pegou": false}  # as duas ondas nascem juntas: so uma acerta
	for d in [-1, 1]:
		g.add_hazard({"owner": f, "node": null, "par": par, "pos": Vector3(x, 0.2, 0), "vel": Vector3(d * speed, 0, 0), "half": Vector2(0.3, 0.1),
			"dmg": dmg, "kb": 2.5, "stun": 0.45, "launch": 5.0, "delay": delay, "life": life, "projectile": true, "hitstop": 0.07})


## O malho vai ate a ponta e volta para a mao de So-ri, acertando nas duas passagens.
func ev_hammer(f: Fighter, g: Jogo) -> void:
	g.sfx("slash", 0.0, 0.0, 0.6)
	var n := g.fx.prop("martelo", 1.0, false)
	n.position.z = 0.2
	var from := f.position + Vector3(f.facing * 0.9, 1.15, 0)
	var fly := func(t: float) -> Vector3:
		n.rotation.z = -f.facing * t * 26.0
		var k := sin(clampf(t / 0.62, 0.0, 1.0) * PI)
		return Vector3(clampf(lerpf(from.x, f.position.x + f.facing * 0.7, t / 0.62) + f.facing * k * 5.2, -g.STAGE_HALF - 1.0, g.STAGE_HALF + 1.0), from.y, 0.1)
	g.add_hazard({"owner": f, "node": n, "pos": from, "path": fly, "half": Vector2(0.62, 0.55), "dmg": 44.0, "kb": 1.6, "stun": 0.5,
		"hits": 2, "rehit": 0.26, "life": 0.62, "dir": f.facing, "hitstop": 0.09, "threat": true, "last_kb": 3.0})


func ev_bell(f: Fighter, g: Jogo) -> void:
	g.sfx("gong", 0.0, 0.0, 0.6)
	g.flash(0.35, f.data.color)
	var n := g.fx.big_bell(f.data.color)
	n.scale = Vector3.ONE * 1.25
	g.add_hazard({"owner": f, "node": n, "pos": Vector3(f.opp.position.x, 13.0, 0), "vel": Vector3(0, -27.0, 0), "half": Vector2(1.0, 0.8),
		"dmg": 200.0, "kb": 1.5, "stun": 0.6, "launch": 8.0, "delay": 0.35, "life": 0.44, "dir": f.facing, "hitstop": 0.15, "cost": 100.0,
		"on_end": _bell_land.bind(g)})


func _bell_land(h: Dictionary, g: Jogo) -> void:
	var x: float = h.pos.x
	g.fx.pillar(Vector3(x, 0, 0), h.owner.data.color)
	g.fx.spark(Vector3(x, 0.4, 0), h.owner.data.color, 0, true)
	g.sfx("gong", 0.0, 0.0, 0.8)
	g.sfx("boom", -2.0, 0.0, 0.7)
	g.shake(0.4)
	for i in 3:
		badalada(h.owner, g, x, 0.15 + i * 0.5, 45.0)
