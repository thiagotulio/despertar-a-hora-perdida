class_name Fighter
extends Node3D
## Um lutador: estados, golpes e animacao procedural do esqueleto do modelo feito no Blender.

const GRAV := 30.0
const ARENA := 12.0
const JUMP_V := 11.0
const JOINTS := ["Hips", "Torso", "Head", "UpperArm_L", "LowerArm_L", "Hand_L", "UpperArm_R", "LowerArm_R", "Hand_R",
	"Thigh_L", "Shin_L", "Foot_L", "Thigh_R", "Shin_R", "Foot_R"]
const PROBES := [["Foot_L", 0.08], ["Foot_R", 0.08], ["Hips", 0.15], ["Head", 0.12], ["Torso", 0.12], ["Shin_L", 0.07], ["Shin_R", 0.07]]

var game
var data: Dictionary
var pid := 0
var opp: Fighter
var model: Node3D
var rig: Rig
var mats: Array = []
var moves := {}
var stance := {}
var shared := {}

var vel := Vector3.ZERO
var facing := 1
var hp := 1000.0
var max_hp := 1000.0
var meter := 0.0
var state := "intro"
var st_time := 0.0
var move := {}
var move_name := ""
var hits_in_move := 0
var last_hit_t := -10.0
var move_connected := false
var arc_done := false
var events_done := {}
var stun := 0.0
var invuln := 0.0
var buffer := ""
var buffer_t := 0.0
var inp := {}
var combo_taken := 0
var air_attack_used := false
var cur_pose := {}
var from_pose := {}
var blend := 1.0
var blend_len := 0.08
var walk_phase := 0.0
var ground_off := 0.0
var flash_t := 0.0
var aura: CPUParticles3D
var controller = null
var rounds_won := 0
var dummy := false
var display_facing := 1


func setup(g, d: Dictionary, p: int) -> void:
	game = g
	data = d
	pid = p
	max_hp = d.hp
	hp = max_hp
	moves = Poses.moves_for(d.style, d.id)
	stance = Poses.stance(d.style)
	shared = Poses.shared(d.style)
	model = game.fx.make_model(d.id, d.color, mats)
	add_child(model)
	rig = Rig.new(model)
	aura = game.fx.make_aura(d.color)
	add_child(aura)
	cur_pose = stance.duplicate()
	from_pose = cur_pose
	animate(0.016)


func reset_round(x: float, f: int) -> void:
	position = Vector3(x, 0, 0)
	vel = Vector3.ZERO
	facing = f
	hp = max_hp
	combo_taken = 0
	invuln = 0.0
	model.visible = true
	set_state("intro", true)
	cur_pose = stance.duplicate()


func set_state(s: String, instant := false) -> void:
	if s in ["idle", "walk", "block", "jump"] and state in ["hitstun", "getup", "blockstun", "launched", "down"]:
		combo_taken = 0
	state = s
	st_time = 0.0
	if instant:
		blend = 1.0
	else:
		from_pose = cur_pose.duplicate()
		blend = 0.0
		blend_len = 0.045 if s == "attack" else 0.1


func start_move(n: String) -> bool:
	if not moves.has(n):
		return false
	var m: Dictionary = moves[n]
	var cost: float = m.get("cost", 0.0)
	if meter < cost:
		return false
	meter -= cost
	move = m
	move_name = n
	hits_in_move = 0
	last_hit_t = -10.0
	move_connected = false
	arc_done = false
	events_done = {}
	set_state("attack")
	model.visible = true
	if n == "ult":
		game.on_ult(self)
	elif n == "special":
		game.announce_skill(self, data.special)
	return true


func can_act() -> bool:
	return state in ["idle", "walk", "block"]


func face_opp() -> void:
	if opp == null:
		return
	var f := signf(opp.position.x - position.x)
	if f != 0.0:
		facing = int(f)


func try_buffer() -> bool:
	if buffer == "":
		return false
	var b := buffer
	var n := ""
	match b:
		"light": n = "light1"
		"heavy": n = "heavy"
		"special": n = "special"
		"ult": n = "ult"
	if n != "" and start_move(n):
		buffer = ""
		return true
	if b in ["special", "ult"]:
		buffer = ""  # sem mana: descarta
		game.no_mana(self)
	return false


func tick(dt: float) -> void:
	st_time += dt
	invuln = maxf(0.0, invuln - dt)
	flash_t = maxf(0.0, flash_t - dt)
	if buffer_t > 0.0:
		buffer_t -= dt
		if buffer_t <= 0.0:
			buffer = ""
	for b in ["ult", "special", "heavy", "light"]:
		if inp.get(b, false):
			buffer = b
			buffer_t = 0.2
			break
	var ix: float = inp.get("x", 0.0)
	match state:
		"idle", "walk":
			face_opp()
			if try_buffer():
				pass
			elif inp.get("jump", false):
				vel.y = JUMP_V
				vel.x = ix * data.speed * 0.85
				set_state("jump")
				game.sfx("jump", -10.0, 0.2)
			elif inp.get("block", false):
				set_state("block")
			elif absf(ix) > 0.3:
				var fwd := signf(ix) == float(facing)
				vel.x = ix * data.speed * (1.0 if fwd else 0.7)
				walk_phase += dt * data.speed * 2.2 * (1.0 if fwd else -1.0)
				if state != "walk":
					set_state("walk")
			else:
				vel.x = move_toward(vel.x, 0.0, 40.0 * dt)
				if state != "idle":
					set_state("idle")
		"block":
			vel.x = move_toward(vel.x, 0.0, 30.0 * dt)
			if not inp.get("block", false):
				set_state("idle")
			elif buffer in ["special", "ult"]:
				try_buffer()
		"blockstun":
			vel.x = move_toward(vel.x, 0.0, 12.0 * dt)
			if st_time >= stun:
				set_state("block" if inp.get("block", false) else "idle")
		"jump":
			vel.x = clampf(vel.x + ix * 10.0 * dt, -data.speed, data.speed)
			if not air_attack_used and buffer in ["light", "heavy"]:
				air_attack_used = true
				buffer = ""
				start_move("air")
		"attack":
			tick_move(dt)
		"hitstun":
			vel.x = move_toward(vel.x, 0.0, 10.0 * dt)
			if st_time >= stun:
				set_state("idle")
		"down":
			vel.x = move_toward(vel.x, 0.0, 15.0 * dt)
			if st_time >= 0.75 and hp > 0.0:
				set_state("getup")
				invuln = 0.45
		"getup":
			if st_time >= 0.4:
				set_state("idle")
				face_opp()
		"ko", "win", "intro":
			vel.x = move_toward(vel.x, 0.0, 15.0 * dt)
	var floating: bool = state == "attack" and move.get("float", false)
	if not floating:
		vel.y -= GRAV * dt
	position += Vector3(vel.x, vel.y, 0.0) * dt
	if position.y <= 0.0:
		position.y = 0.0
		if vel.y < 0.0:
			vel.y = 0.0
			on_land()
	position.x = clampf(position.x, -ARENA, ARENA)
	position.z = 0.0


func on_land() -> void:
	air_attack_used = false
	match state:
		"jump":
			set_state("idle")
			game.fx.dust(position, 0.5)
		"attack":
			if move_name == "air":
				set_state("idle")
		"launched":
			set_state("ko" if hp <= 0.0 else "down")
			game.fx.dust(position, 1.2)
			game.shake(0.12)
			game.sfx("hit_heavy", -12.0, 0.1, 0.6)


func tick_move(dt: float) -> void:
	var m := move
	var s: float = m.startup
	var a: float = m.active
	var r: float = m.recovery
	var t := st_time
	var grounded := position.y <= 0.0
	var dash: float = m.get("dash", 0.0)
	if dash > 0.0:
		if t >= s and not move_connected:
			vel.x = facing * dash
			if t > s + 0.38:
				st_time = s + a
				vel.x = 0.0
		elif move_connected:
			var gap: float = (opp.position.x - position.x) * facing
			vel.x = facing * clampf((gap - 0.9) * 10.0, -4.0, 6.0)
		else:
			vel.x = 0.0
	elif m.has("lunge") and t < s + a * 0.5:
		vel.x = facing * float(m.lunge) / (s + a * 0.5)
	elif grounded:
		vel.x = move_toward(vel.x, 0.0, 25.0 * dt)
	for ev in m.get("events", []):
		if t >= ev[0] and not events_done.has(ev[1]):
			events_done[ev[1]] = true
			call(ev[1])
	if m.has("arc") and not arc_done and t >= s:
		arc_done = true
		game.fx.slash_arc(self, m.arc)
	if t >= s and not m.has("arc") and not arc_done and m.dmg > 0:
		arc_done = true
		game.sfx("slash" if data.style != "fists" else "jump", -14.0, 0.25, 1.6 if data.style == "fists" else 1.0)
	if m.dmg > 0 and t >= s and t <= s + a:
		var max_h: int = m.get("hits", 1)
		if hits_in_move < max_h and (hits_in_move == 0 or t - last_hit_t >= m.get("rehit", 99.0)) and in_reach(m):
			var res: String = game.apply_hit(self, opp, m, hits_in_move == max_h - 1, facing)
			if res != "":
				hits_in_move += 1
				last_hit_t = t
				move_connected = true
	if buffer != "" and t >= s and (move_connected or t >= s + a):
		var cmap := {"light": "", "heavy": "heavy", "special": "special", "ult": "ult"}
		var next: String = cmap.get(buffer, "")
		if buffer == "light":
			next = {"light1": "light2", "light2": "light3"}.get(move_name, "")
		if next != "" and next in m.get("cancel", []) and moves.has(next):
			buffer = ""
			if start_move(next):
				return
	if st_time >= s + a + r:
		if move_name == "air" and position.y > 0.0:
			set_state("jump")
			air_attack_used = true
		else:
			set_state("idle")


func in_reach(m: Dictionary) -> bool:
	if opp == null:
		return false
	var dx := (opp.position.x - position.x) * facing
	var reach: float = m.get("reach", 1.2)
	if dx < -0.3 or dx > reach + 0.35:
		return false
	var hy: Vector2 = m.get("hy", Vector2(0.4, 1.9))
	var a0 := position.y + hy.x
	var a1 := position.y + hy.y
	var b0 := opp.position.y
	var b1 := opp.position.y + 1.8
	return a0 < b1 and b0 < a1


# ------------------------------------------------------------ eventos dos especiais

func ev_vanish() -> void:
	game.fx.smoke(position + Vector3(0, 0.9, 0), data.color)
	game.sfx("shadow", -4.0, 0.1)
	model.visible = false
	invuln = 0.3


func ev_teleport() -> void:
	var dist := absf(opp.position.x - position.x)
	if dist < 6.0:
		var side := signf(opp.position.x - position.x)
		position.x = clampf(opp.position.x + side * 0.95, -ARENA, ARENA)
	else:
		position.x = clampf(position.x + facing * 4.0, -ARENA, ARENA)
	position.y = 0.0
	face_opp()
	model.visible = true
	game.fx.smoke(position + Vector3(0, 0.9, 0), data.color)


func ev_orb() -> void:
	game.spawn_orb(self)


func ev_wave() -> void:
	game.spawn_wave(self)


func ev_beam() -> void:
	game.spawn_beam(self)


func ev_stars() -> void:
	game.spawn_stars(self)


func ev_toll() -> void:
	game.spawn_toll(self, position.x + facing * 1.1, 0.0, 60.0)


func ev_bell() -> void:
	game.spawn_bell(self)


func ev_army() -> void:
	game.spawn_army(self)


# ------------------------------------------------------------ animacao

func compute_pose() -> Dictionary:
	var t := st_time
	var clock: float = game.clock
	match state:
		"idle", "intro":
			var p := stance.duplicate()
			var b := sin(clock * 3.0 + pid)
			p["Torso"] = p.get("Torso", Vector3.ZERO) + Vector3(b * 2.5, 0, 0)
			p["Head"] = p.get("Head", Vector3.ZERO) + Vector3(-b * 1.5, 0, 0)
			p["UpperArm_L"] = p.get("UpperArm_L", Vector3.ZERO) + Vector3(b * 3.0, 0, 0)
			p["UpperArm_R"] = p.get("UpperArm_R", Vector3.ZERO) + Vector3(-b * 3.0, 0, 0)
			p["Shin_L"] = p.get("Shin_L", Vector3.ZERO) + Vector3(b * 3.0, 0, 0)
			p["Shin_R"] = p.get("Shin_R", Vector3.ZERO) + Vector3(b * 3.0, 0, 0)
			return p
		"walk":
			var p := stance.duplicate()
			var sw := sin(walk_phase)
			p["Thigh_L"] = p.get("Thigh_L", Vector3.ZERO) + Vector3(-sw * 22.0, 0, 0)
			p["Thigh_R"] = p.get("Thigh_R", Vector3.ZERO) + Vector3(sw * 22.0, 0, 0)
			p["Shin_L"] = p.get("Shin_L", Vector3.ZERO) + Vector3(maxf(0.0, sw) * 35.0, 0, 0)
			p["Shin_R"] = p.get("Shin_R", Vector3.ZERO) + Vector3(maxf(0.0, -sw) * 35.0, 0, 0)
			p["Torso"] = p.get("Torso", Vector3.ZERO) + Vector3(4, sw * 4.0, 0)
			return p
		"block", "blockstun":
			return shared.block
		"jump":
			return shared.jump
		"hitstun":
			return shared.hit
		"launched":
			return shared.fall
		"down", "ko":
			return shared.down
		"getup":
			return shared.getup
		"win":
			var p: Dictionary = shared.win.duplicate()
			return p
		"attack":
			return move_pose(t)
	return stance


func move_pose(t: float) -> Dictionary:
	var m := move
	var s: float = m.startup
	var a: float = m.active
	var r: float = m.recovery
	var w: Dictionary = m.get("wind", stance)
	var stk: Dictionary = m.strike
	var rest: Dictionary = shared.jump if move_name == "air" else stance
	if m.get("alt", false) and t >= s and t <= s + a:
		var rh: float = m.rehit
		var idx := int((t - s) / rh) % 2
		var k := clampf(fmod(t - s, rh) / rh * 2.5, 0.0, 1.0)
		var to: Dictionary = stk if idx == 0 else m.strike2
		var fr: Dictionary = m.strike2 if idx == 0 else stk
		return Poses.lerp_pose(Poses.lerp_pose(fr, stance, 0.5), to, k)
	if t < s:
		if m.get("hold_wind", false):
			return w
		var k := t / s
		if k < 0.65:
			return Poses.lerp_pose(rest, w, ease(k / 0.65, 0.5))
		return Poses.lerp_pose(w, stk, (k - 0.65) / 0.35)
	if t < s + a:
		return stk
	var k2 := clampf((t - s - a) / r, 0.0, 1.0)
	return Poses.lerp_pose(stk, rest, k2 * k2 * (3.0 - 2.0 * k2))


func animate(dt: float) -> void:
	var target := compute_pose()
	blend = minf(1.0, blend + dt / blend_len)
	if blend < 1.0:
		cur_pose = Poses.lerp_pose(from_pose, target, blend * blend * (3.0 - 2.0 * blend))
	else:
		cur_pose = target
	rig.apply(cur_pose)
	display_facing = facing
	model.rotation = Vector3(0, deg_to_rad(65.0 * facing), 0)
	model.scale = Vector3(facing, 1, 1)
	model.position.y = 0.0
	var lo := 99.0
	for pr in PROBES:
		var y: float = to_local(rig.joint_global(pr[0])).y - pr[1]
		lo = minf(lo, y)
	ground_off = lerpf(ground_off, -lo, minf(1.0, dt * 20.0)) if dt > 0.0 else -lo
	model.position.y = ground_off
	var f := 1.0 if flash_t > 0.0 else 0.0
	for mt in mats:
		mt.set_shader_parameter("flash", f)
	if aura:
		aura.emitting = meter >= 100.0 or (state == "attack" and move_name == "ult")
