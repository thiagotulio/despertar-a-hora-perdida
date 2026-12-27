extends EfeitosBase
## Habilidades: Bolota.


func ev_yawn(_f: Fighter, g: Jogo) -> void:
	g.sfx("miau", -2.0, 0.06, 0.8)


func ev_nap(f: Fighter, g: Jogo) -> void:
	g.fx.nap_dome(f)


## Bola de pelo: quica pelo chao e, onde estoura, cai um raio.
func ev_hairball(f: Fighter, g: Jogo) -> void:
	g.sfx("miau", -5.0, 0.05, 0.6)
	g.sfx("choque", -8.0, 0.1, 1.4)
	var n := g.fx.prop("pelo", 0.85, false)
	var from := f.position + Vector3(f.facing * 0.85, 1.15, 0)
	var hop := func(t: float) -> Vector3:
		n.rotation.z = -f.facing * t * 9.0
		var y := 1.15 - 5.5 * t * t if t < 0.4 else 0.3 + 0.75 * absf(sin((t - 0.4) * 7.5))
		return Vector3(from.x + f.facing * 8.0 * t, maxf(0.3, y), 0.1)
	g.add_hazard({"owner": f, "node": n, "pos": from, "path": hop, "half": Vector2(0.3, 0.3), "dmg": 34.0, "kb": 0.6, "stun": 0.55,
		"life": 1.05, "dir": f.facing, "projectile": true, "hitstop": 0.05, "sfx": "choque", "src": "special", "on_end": _hairball_bolt.bind(g)})


func _hairball_bolt(h: Dictionary, g: Jogo) -> void:
	var x: float = clampf(h.pos.x, -g.STAGE_HALF, g.STAGE_HALF)
	g.fx.mark(Vector3(x, 0, 0), h.owner.data.color, 0.55, 0.12)
	g.add_hazard({"owner": h.owner, "node": null, "pos": Vector3(x, 1.5, 0), "half": Vector2(0.5, 1.5), "dmg": 48.0, "kb": 2.4, "launch": 6.5,
		"delay": 0.14, "life": 0.12, "dir": h.dir, "hitstop": 0.1, "sfx": "choque", "src": "special_raio", "start": func():
			g.fx.bolt(Vector3(x, 0, 0), 1.5, "raio_azul")
			g.fx.spark(Vector3(x, 0.3, 0), h.owner.data.color, 0, true)
			g.sfx("boom", -8.0, 0.1, 1.4)
			g.shake(0.18)})


## Suprema do gato: ele volta a ser homem, golpeia dos dois lados na velocidade do raio e derruba a tempestade.
## A folha "forma" tem uma linha por gesto: 0 desperta, 1 soco, 2 chute, 3 comanda o raio.
func ev_forma(f: Fighter, g: Jogo) -> void:
	g.auto.usou(f, "FORMA")
	g.sfx("rugido", 0.0, 0.0)
	g.sfx("boom", -2.0, 0.0, 1.2)
	g.flash(0.6, Color(0.88, 0.95, 1.0))
	g.shake(0.35)
	for d in [-0.5, 0.0, 0.5]:
		g.fx.bolt(Vector3(f.position.x + d, 0, 0), 1.8, "raio_azul")
	g.fx.pillar(f.position, f.data.color)
	f.model.visible = false
	f.invuln = 2.1
	var foe: Fighter = f.opp
	var n := g.fx.prop("forma", 1.0, false)
	n.hframes = 8
	n.vframes = 4
	var st := {"step": -1, "x": f.position.x, "y": 0.0, "face": f.facing}
	var act := func(t: float) -> Vector3:
		var step := 0 if t < 0.42 else 1 + int((t - 0.42) / 0.2) if t < 1.22 else 5
		if step != st.step:
			st.step = step
			if step > 0:
				st.face = f.facing if step % 2 == 1 else -f.facing
				var off := 1.3 if step < 5 else 2.2
				st.x = clampf(foe.position.x - st.face * off, -g.STAGE_HALF - 0.5, g.STAGE_HALF + 0.5)
				st.y = foe.position.y if step < 5 and foe.position.y > 0.4 else 0.0
				g.fx.bolt(Vector3(st.x, st.y, 0), 1.2, "raio_azul")
				g.fx.spark(Vector3(st.x, st.y + 1.0, 0.1), f.data.color, 0)
				g.sfx("choque", -4.0, 0.1, 1.2)
		var row := 0
		var col := 0
		if step == 0:
			col = mini(int(t / 0.42 * 8.0), 7)
		elif step < 5:
			var k := (t - 0.42 - (step - 1) * 0.2) / 0.2
			row = 1 if step % 2 == 1 else 2
			col = int(k * 4.0) % 4 + (0 if row == 1 else 4)
		else:
			row = 3
			col = mini(int((t - 1.22) / 0.38 * 4.0), 3) if t < 1.6 else mini(4 + int((t - 1.6) / 0.1), 7)
		n.frame = row * 8 + col
		n.flip_h = st.face < 0
		n.offset = Vector2(12.0 * st.face, 102.0)
		return Vector3(st.x, st.y, 0.22)
	g.add_hazard({"owner": f, "node": n, "pos": f.position, "path": act, "hits": 0, "life": 2.05, "on_end": _forma_out.bind(g)})
	for k in 4:
		var side: int = f.facing if k % 2 == 0 else -f.facing
		g.add_hazard({"owner": f, "node": null, "pos": Vector3(0, 1.3, 0), "half": Vector2(0.6, 1.3), "dmg": 50.0, "kb": 0.4, "stun": 0.8,
			"delay": 0.47 + k * 0.2, "life": 0.1, "dir": side, "hitstop": 0.06, "cost": 100.0, "track": 0.0, "sfx": "choque"})
	var b := {"owner": f, "node": null, "pos": Vector3(0, 3.0, 0), "half": Vector2(0.95, 3.0), "dmg": 150.0, "kb": 3.0, "stun": 0.6, "launch": 10.0,
		"delay": 1.6, "life": 0.14, "dir": f.facing, "cost": 100.0, "track": 0.0, "hitstop": 0.18, "sfx": "choque"}
	b["start"] = func():
		for k in 5:
			g.fx.bolt(Vector3(b.pos.x + (k - 2) * 0.4, 0, 0), 2.1 if k == 2 else 1.6, "raio_azul")
		g.fx.pillar(Vector3(b.pos.x, 0, 0), f.data.color)
		g.flash(0.6, Color(0.88, 0.95, 1.0))
		g.sfx("boom", 2.0, 0.0, 0.9)
		g.shake(0.5)
	g.add_hazard(b)


## O efeito passa: um estalo, fumaca, e o gato esta de volta.
func _forma_out(h: Dictionary, g: Jogo) -> void:
	var f: Fighter = h.owner
	f.model.visible = true
	h.node.visible = false
	g.fx.smoke(h.pos + Vector3(0, 1.0, 0), Color(0.8, 0.9, 1.0))
	g.fx.smoke(f.position + Vector3(0, 0.9, 0), Color(0.8, 0.9, 1.0))
	g.sfx("miau", -4.0, 0.05, 0.9)
