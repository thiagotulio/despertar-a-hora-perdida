class_name GolpesSoltos
extends RefCounted
## Golpes que andam sozinhos (projeteis, colunas, muros): nascem em add_hazard e valem ate a vida acabar.

var m: Jogo


func _init(jogo: Jogo) -> void:
	m = jogo


func add_hazard(h: Dictionary) -> void:
	var defaults := {"vel": Vector3.ZERO, "half": Vector2(0.4, 0.4), "dmg": 50.0, "kb": 2.0, "stun": 0.4, "launch": 0.0,
		"life": 1.5, "delay": 0.0, "hits": 1, "rehit": 0.1, "last": -9.0, "count": 0, "projectile": false,
		"hitstop": 0.07, "sfx": "hit_heavy", "cost": 25.0, "t": 0.0, "on_end": null, "dir": 0}
	for k in defaults:
		if not h.has(k):
			h[k] = defaults[k]
	if not h.has("src"):
		h.src = h.owner.move_name if h.owner.state == Estado.ATTACK else "special"
	m.licao.marca(h)
	if h.node:
		m.world.add_child(h.node)
		h.node.global_position = h.pos
		h.node.visible = h.delay <= 0.0
	m.hazards.append(h)


func projectile_threat(me: Fighter) -> bool:
	for h in m.hazards:
		if h.owner != me and (h.projectile or h.get("threat", false)):
			var dx: float = me.position.x - h.pos.x
			if absf(dx) < 4.0 and (h.vel.x == 0.0 or signf(dx) == signf(h.vel.x)):
				return true
	return false


## Ha um muro do rival entre os dois?
func wall_ahead(me: Fighter) -> bool:
	for h in m.hazards:
		if h.owner != me and h.get("solid", false) and (h.pos.x - me.position.x) * me.facing > 0.0 and absf(h.pos.x - me.position.x) < 1.6:
			return true
	return false


func _haz_rect(h: Dictionary) -> Rect2:
	return Rect2(Vector2(h.pos.x, h.pos.y + h.get("mid", 0.0)) - h.half, h.half * 2.0)


func _update_hazards(dt: float) -> void:
	var dead := []
	for h in m.hazards:
		h.t += dt
		if h.t < h.delay:
			continue
		var owner: Fighter = h.owner
		var target: Fighter = owner.opp
		if h.has("track"):
			var j: float = h.track
			h.erase("track")
			h.pos.x = clampf(target.position.x + randf_range(-j, j), -m.STAGE_HALF, m.STAGE_HALF)
		if h.has("start"):
			var begin: Callable = h.start
			h.erase("start")
			begin.call()
		h.life -= dt
		if h.has("path"):
			h.pos = h.path.call(h.t - h.delay)
		else:
			h.vel.y -= h.get("grav", 0.0) * dt
			h.pos += h.vel * dt
		if is_instance_valid(h.node):
			h.node.visible = true
			h.node.global_position = h.pos
			if h.has("spin"):
				h.node.rotation.z += h.spin * dt
		var box := _haz_rect(h)
		if h.count < h.hits and h.t - h.last >= h.rehit and h.t - h.delay <= h.get("until", 99.0) and not h.get("par", {}).get("pegou", false):
			var c := box.intersection(target.body_rect())
			if c.size.x > 0.0 and c.size.y > 0.0:
				var d: int = h.dir if h.dir != 0 else (int(signf(h.vel.x)) if h.vel.x != 0.0 else int(signf(target.position.x - h.pos.x)))
				if h.has("par"):  # empurra para longe de quem bateu, e a defesa de frente vale
					d = int(signf(target.position.x - owner.position.x))
				if d == 0:
					d = owner.facing
				h.contact = Vector3(c.get_center().x, c.get_center().y, 0.3)
				var res := m.apply_hit(owner, target, h, h.count == h.hits - 1, d)
				if res != "":
					h.count += 1
					h.last = h.t
					if h.has("par"):
						h.par.pegou = true
					if h.count >= h.hits and h.projectile:
						h.life = 0.0
		if h.get("fuse", false) and (h.pos.y <= 0.2 or box.intersects(target.body_rect()) and target.invuln <= 0.0):
			h.life = 0.0
		if h.get("solid", false) and target.position.y < 1.3 and not target.state in [Estado.DOWN, Estado.KO, Estado.HELD]:  # o muro barra o rival
			var gap: float = target.position.x - h.pos.x
			if absf(gap) < 0.85:
				target.position.x = clampf(h.pos.x + (signf(gap) if gap != 0.0 else float(h.dir)) * 0.85, -m.STAGE_HALF, m.STAGE_HALF)
		# choque de projéteis
		if h.projectile or h.get("solid", false):
			for o in m.hazards:
				if h.life > 0.0 and o != h and o.owner != h.owner and o.projectile and o.life > 0.0 and o.t >= o.delay and box.grow(0.1).intersects(_haz_rect(o)):
					if h.projectile:
						h.life = 0.0
					o.life = 0.0
					m.fx.spark(o.pos, Color.WHITE, 0, true)
					m.sfx("boom", -6.0)
		if absf(h.pos.x) > m.STAGE_HALF + 4.0 and not h.has("path") or h.pos.y < -2.0:
			h.life = 0.0
		if h.life <= 0.0:
			dead.append(h)
	for h in dead:
		m.hazards.erase(h)
		if h.on_end is Callable:
			h.on_end.call(h)
		if is_instance_valid(h.node):
			var n: Node3D = h.node
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.12)
			tw.tween_callback(n.queue_free)
