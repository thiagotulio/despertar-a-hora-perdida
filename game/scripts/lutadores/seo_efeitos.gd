extends EfeitosBase
## Habilidades: Seo.


## Some na fumaca e reaparece nas costas do rival.
func ev_vanish(f: Fighter, g: Jogo) -> void:
	g.fx.smoke(f.position + Vector3(0, 0.9, 0), f.data.color)
	g.sfx("shadow", -4.0, 0.1)
	f.model.visible = false
	f.invuln = 0.3


func ev_teleport(f: Fighter, g: Jogo) -> void:
	var gap := f.opp.position.x - f.position.x
	if absf(gap) < 6.0:
		f.position.x = clampf(f.opp.position.x + signf(gap) * 0.95, -Fighter.ARENA, Fighter.ARENA)
	else:
		f.position.x = clampf(f.position.x + f.facing * 4.0, -Fighter.ARENA, Fighter.ARENA)
	f.position.y = 0.0
	f.face_opp()
	f.model.visible = true
	g.fx.smoke(f.position + Vector3(0, 0.9, 0), f.data.color)


func ev_army(f: Fighter, g: Jogo) -> void:
	g.sfx("shadow", 0.0, 0.0, 0.7)
	g.sfx("boom", -8.0)
	g.flash(0.3, f.data.color * 0.6)
	var target: Fighter = f.opp
	var offs := [-1.3, 1.3, -1.0, 1.0, 0.0]
	for i in offs.size():
		var x: float = clampf(target.position.x + offs[i], -g.STAGE_HALF, g.STAGE_HALF)
		var big := i == offs.size() - 1
		var face := 1 if target.position.x > x else -1
		if big:
			face = f.facing
			x = clampf(target.position.x - f.facing * 1.1, -g.STAGE_HALF, g.STAGE_HALF)
		var delay := 0.1 + i * 0.28
		_soldado(f, g, x, face, delay, big)
		var h := {"owner": f, "node": null, "pos": Vector3(x + face * 0.7, 1.0, 0), "half": Vector2(0.8, 0.9),
			"dmg": 45.0, "kb": 1.5, "stun": 0.6, "delay": delay + 0.42, "life": 0.18, "dir": face, "hitstop": 0.06,
			"cost": 100.0, "sfx": "slash_hit"}
		if big:
			h.dmg = 95.0
			h.launch = 9.0
			h.hitstop = 0.15
			h.half = Vector2(1.15, 1.2)
		g.add_hazard(h)


func ev_letters(f: Fighter, g: Jogo) -> void:
	g.sfx("slash", -4.0, 0.1, 1.5)
	for i in 3:
		var v := Vector3(f.facing * 12.0, [0.0, 2.6, 5.4][i], 0)
		var n := g.fx.prop("carta", 1.1, false)
		n.flip_h = f.facing < 0
		n.rotation.z = atan2(v.y, absf(v.x)) * f.facing
		g.add_hazard({"owner": f, "node": n, "pos": mao(f) + Vector3(0, i * 0.12, 0), "vel": v, "half": Vector2(0.28, 0.16),
			"dmg": 26.0, "kb": 1.8, "stun": 0.42, "life": 0.9, "projectile": true, "hitstop": 0.05, "sfx": "slash_hit"})


func _soldado(f: Fighter, g: Jogo, x: float, face: int, delay: float, big: bool) -> void:
	var holder := Node3D.new()
	g.world.add_child(holder)
	holder.add_to_group("relogio")
	var sc := 1.45 if big else 1.0
	holder.position = Vector3(x - face * 4.5, 0, 0.08)
	holder.scale = Vector3.ONE * sc
	holder.visible = false
	var body := SpriteBody.new()
	holder.add_child(body)
	body.setup("seo", f.data.color, true)
	body.place(face, g.cam)
	var clip := "heavy" if big else "light3"
	var step := func(phase: int, k: float):
		body.show_frame(clip, phase, int(k * body.count(clip, phase)))
		body.place(face, g.cam)
	var tw := holder.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		holder.visible = true
		g.fx.spark(Vector3(x - face * 4.5, 1.0, 0), f.data.color, face))
	tw.tween_property(holder, "position:x", x, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(k): body.show_frame("walk", 0, int(k * 7.9)), 0.0, 1.0, 0.3)
	tw.tween_method(func(k): step.call(0, k), 0.0, 0.99, 0.1)
	tw.tween_method(func(k): step.call(1, k), 0.0, 0.99, 0.2)
	tw.tween_method(func(k): step.call(2, k), 0.0, 0.99, 0.12)
	tw.tween_property(holder, "position:x", x + face * 5.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "scale", Vector3(sc, sc, sc) * 0.05, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(holder.queue_free)
