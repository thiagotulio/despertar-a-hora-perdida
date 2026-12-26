class_name Fighter
extends Node3D
## Um lutador: estados, golpes e escolha do quadro desenhado (SpriteBody) de cada momento.

const GRAV := 30.0
const ARENA := 12.0
const JUMP_V := 11.0

var game
var data: Dictionary
var pid := 0
var opp: Fighter
var model: SpriteBody
var moves := {}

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
var walk_phase := 0.0
var flash_t := 0.0
var aura: CPUParticles3D
var controller = null
var rounds_won := 0
var dummy := false
var guard_t := 9.0        # ha quanto tempo a defesa foi apertada (Hora Perdida)
var guard_gap := 9.0      # intervalo desde a ultima vez que apertou, contra apertar sem parar
var was_guarding := false
var throw_done := false
var ghost_t := 0.0
const PERFECT := 0.13
const BURST := 50.0       # mana da Ruptura
var wall_ok := false      # o proximo encontro com a parede quica
var hurt_by_ult := false


func setup(g, d: Dictionary, p: int) -> void:
	game = g
	data = d
	pid = p
	max_hp = d.hp
	hp = max_hp
	moves = Poses.moves_for(d.style, d.id)
	moves["throw"] = Poses._mv({}, {}, 0.1, 0.07, 0.36, {"dmg": 95.0, "reach": 0.85, "kb": 5.0, "launch": 6.5, "hitstop": 0.12,
		"throw": true, "back": d.id in ["do", "park"], "unblockable": true, "sfx": "hit_heavy"})
	# no ar: fraco, fraco, forte. O forte joga longe e quica na parede
	moves["air2"] = moves.air.duplicate()
	moves["air2"].merge({"clip": "air", "startup": 0.06, "active": 0.22, "hy": Vector2(-1.0, 1.7)}, true)
	moves["air3"] = moves.air.duplicate()
	moves["air3"].merge({"clip": "air", "startup": 0.12, "active": 0.22, "dmg": roundf(moves.air.dmg * 1.25), "kb": 13.0, "launch": 4.5,
		"hitstop": 0.12, "wall": true, "sfx": "hit_heavy", "hy": Vector2(-1.0, 1.7)}, true)
	model = SpriteBody.new()
	add_child(model)
	model.setup(d.id, d.color)
	var lt: Array = game.sprite_light
	model.set_light(lt[0], lt[1], lt[2], lt[3])
	aura = game.fx.make_aura(d.color)
	add_child(aura)
	animate(0.016)


func reset_round(x: float, f: int) -> void:
	position = Vector3(x, 0, 0)
	vel = Vector3.ZERO
	facing = f
	hp = max_hp
	combo_taken = 0
	invuln = 0.0
	guard_t = 9.0
	wall_ok = false
	air_attack_used = false
	buffer = ""
	model.visible = true
	set_state("intro")


func set_state(s: String) -> void:
	if s in ["idle", "walk", "block", "jump"] and state in ["hitstun", "getup", "blockstun", "launched", "down"]:
		combo_taken = 0
	state = s
	st_time = 0.0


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
	throw_done = false
	events_done = {}
	set_state("attack")
	model.visible = true
	if n == "ult":
		if opp and opp.combo_taken > 0:  # emendada num combo: o rival fica preso ate a suprema chegar
			if opp.state == "hitstun":
				opp.stun = opp.st_time + 1.5
			elif opp.state == "launched":
				opp.vel = Vector3(opp.vel.x * 0.3, 11.0, 0)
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
		"throw": n = "throw"
	if n != "" and start_move(n):
		buffer = ""
		return true
	if b in ["special", "ult"]:
		buffer = ""  # sem mana: descarta
		game.no_mana(self)
	return false


## Guarda o ultimo botao apertado por um instante; vale tambem durante o congelamento do impacto.
func feed() -> void:
	for b in ["ult", "special", "throw", "heavy", "light"]:
		if inp.get(b, false):
			buffer = b
			buffer_t = 0.2
			return
	if inp.get("jump", false) and state == "attack" and move_name == "heavy":
		buffer = "jump"
		buffer_t = 0.2


func start_dash(dir: int) -> void:
	var fwd := dir == facing
	set_state("dash" if fwd else "back")
	vel.x = dir * (data.speed * 1.3 + 6.0 if fwd else 9.5)
	if not fwd:
		invuln = maxf(invuln, 0.12)
	ghost_t = 0.0
	game.sfx("jump", -9.0, 0.1, 1.5)
	game.fx.dust(position, 0.6)


func tick(dt: float) -> void:
	st_time += dt
	invuln = maxf(0.0, invuln - dt)
	flash_t = maxf(0.0, flash_t - dt)
	if buffer_t > 0.0:
		buffer_t -= dt
		if buffer_t <= 0.0:
			buffer = ""
	feed()
	var guarding: bool = inp.get("block", false)
	guard_t += dt
	guard_gap += dt
	if guarding and not was_guarding:
		guard_t = 0.0 if guard_gap > 0.4 and not inp.get("late", false) else 9.0
		guard_gap = 0.0
	was_guarding = guarding
	var ix: float = inp.get("x", 0.0)
	if state in ["hitstun", "launched"] and buffer == "throw":
		buffer = ""
		if meter >= BURST and combo_taken >= 2 and hp > 0.0 and not hurt_by_ult:
			game.burst(self)
	match state:
		"idle", "walk":
			face_opp()
			if try_buffer():
				pass
			elif inp.get("dash", 0) != 0:
				start_dash(int(inp.dash))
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
			elif buffer in ["special", "ult", "throw"]:
				try_buffer()
		"dash", "back":
			var fwd := state == "dash"
			var total := 0.22 if fwd else 0.26
			ghost_t -= dt
			if ghost_t <= 0.0:
				ghost_t = 0.05
				game.fx.afterimage(self)
			vel.x = move_toward(vel.x, 0.0, (22.0 if fwd else 30.0) * dt)
			if fwd and opp and absf(opp.position.x - position.x) < 0.95 and position.y <= 0.0 and opp.position.y < 1.4:
				vel.x = 0.0
			if fwd and st_time > 0.07 and buffer != "" and try_buffer():
				pass
			elif st_time >= total:
				vel.x *= 0.4
				set_state("idle")
		"frozen":  # congelado pela Hora Perdida do rival
			vel = Vector3.ZERO
			if st_time >= stun:
				set_state("idle" if position.y <= 0.0 else "jump")
		"held":
			vel = Vector3.ZERO
			if inp.get("throw", false) and st_time < 0.18:
				game.throw_escape(opp, self)
			elif opp.state != "attack" or opp.move_name != "throw" or st_time > 0.8:
				set_state("idle")
		"blockstun":
			vel.x = move_toward(vel.x, 0.0, 12.0 * dt)
			if st_time >= stun:
				set_state("block" if inp.get("block", false) else "idle")
		"jump":
			vel.x = clampf(vel.x + ix * 10.0 * dt, -data.speed, data.speed)
			if not air_attack_used and buffer in ["light", "heavy"]:
				air_attack_used = true
				var n := "air" if buffer == "light" else "air3"
				buffer = ""
				start_move(n)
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
	if not floating and state != "frozen":
		vel.y -= GRAV * dt
	position += Vector3(vel.x, vel.y, 0.0) * dt
	if position.y <= 0.0:
		position.y = 0.0
		if vel.y < 0.0:
			vel.y = 0.0
			on_land()
	if wall_ok and state == "launched" and absf(vel.x) > 2.0 and (absf(position.x) >= ARENA - 0.05 or game.at_edge(self)):
		wall_ok = false
		game.wall_bounce(self)
	position.x = clampf(position.x, -ARENA, ARENA)
	position.z = 0.0


func on_land() -> void:
	air_attack_used = false
	match state:
		"jump":
			set_state("idle")
			game.fx.dust(position, 0.5)
		"attack":
			if move_name.begins_with("air"):
				set_state("idle")
		"launched":
			wall_ok = false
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
	if t >= s and not arc_done and m.dmg > 0:
		arc_done = true
		game.sfx("slash" if data.style != "fists" else "jump", -14.0, 0.25, 1.6 if data.style == "fists" else 1.0)
	if m.get("throw", false):
		tick_throw(t, s, a)
	elif m.dmg > 0 and t >= s and t <= s + a:
		var max_h: int = m.get("hits", 1)
		if hits_in_move < max_h and (hits_in_move == 0 or t - last_hit_t >= m.get("rehit", 99.0)) and in_reach(m):
			var res: String = game.apply_hit(self, opp, m, hits_in_move == max_h - 1, facing)
			if state != "attack":  # a Hora Perdida do rival interrompeu este golpe
				buffer = ""
				return
			if res != "":
				hits_in_move += 1
				last_hit_t = t
				move_connected = true
				if hits_in_move == max_h and m.get("alt", false) and state == "attack":
					st_time = s + a  # ultimo golpe da saraivada: vai direto para o desenho final
	if buffer == "jump" and move_connected and t >= s and move_name == "heavy" and opp.state == "launched":
		buffer = ""
		game.chase(self)
		return
	if move_name in ["air", "air2"] and move_connected and buffer in ["light", "heavy"] and position.y > 0.0:
		var nx := "air3" if buffer == "heavy" or move_name == "air2" else "air2"
		buffer = ""
		start_move(nx)
		return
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
		if move_name.begins_with("air") and position.y > 0.0:
			set_state("jump")
			air_attack_used = true
		else:
			set_state("idle")


## Agarrao: pega quem esta de pe ao alcance, defendendo ou nao, segura um instante e arremessa.
func tick_throw(t: float, s: float, a: float) -> void:
	if not move_connected:
		if t >= s and t <= s + a and position.y <= 0.0 and opp.position.y <= 0.0 and in_reach(move) \
				and opp.invuln <= 0.0 and opp.state in ["idle", "walk", "block", "attack", "dash"] and game.round_state == "fight":
			move_connected = true
			move = move.duplicate()
			move.active = t - s + 0.3
			opp.position.x = clampf(position.x + facing * 0.8, -ARENA, ARENA)
			opp.set_state("held")
			game.sfx("block", -4.0, 0.05, 0.7)
	elif not throw_done and t >= s + a:
		throw_done = true
		if opp.state == "held":
			game.throw_release(self, opp, move)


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

## Mostra um quadro pelo tempo: a fps quadros por segundo, em laco ou parando no ultimo.
func play(clip: String, t: float, fps: float, loop := false, phase := 0) -> void:
	var n := model.count(clip, phase)
	var i := int(t * fps)
	model.show_frame(clip, phase, i % n if loop else mini(i, n - 1))


## Preparo, impacto e volta do desenho acompanham os tempos do golpe.
func play_move() -> void:
	var s: float = move.startup
	var a: float = move.active
	var r: float = move.recovery
	var t := st_time
	var clip: String = move.get("clip", move_name)
	if t < s:
		play(clip, t, model.count(clip) / s)
		return
	var n := model.count(clip, 1)
	if model.count(clip, 2) == 0:  # pose sustentada (supremas)
		play(clip, t - s, 11.0, t - s > n / 11.0, 1)
	elif move.get("alt", false) and t < s + a:
		play(clip, t - s, 20.0, true, 1)
	else:
		# o impacto fica um pouco alem da janela de acerto, para o golpe ser lido
		var hold := maxf(a, minf(a + r * 0.35, 0.05 * n))
		if t < s + hold:
			play(clip, t - s, n / hold, false, 1)
		else:
			play(clip, t - s - hold, model.count(clip, 2) / maxf(0.01, a + r - hold), false, 2)


func animate(_dt: float) -> void:
	var clock: float = game.clock
	var sway := 0.0
	match state:
		"walk":
			play("walk", fposmod(walk_phase / TAU, 1.0) * 8.0, 1.0, true)
		"block", "blockstun":
			play("block", st_time, 30.0)
			sway = -0.06 * clampf(1.0 - st_time * 8.0, 0.0, 1.0) if state == "blockstun" else 0.0
		"dash":
			play("dash", st_time, 20.0)
		"back":
			play("back", st_time, 10.0)
		"frozen":
			sway = 0.015 * sin(clock * 90.0)
		"jump":
			play("jump", st_time, 14.0)
		"held":
			play("hit", 0.2, 16.0)
		"hitstun":
			play("hit", st_time, 16.0)
			sway = -0.1 * clampf(1.0 - st_time * 7.0, 0.0, 1.0)
		"launched":
			play("fall", st_time, 9.0)
		"down", "ko":
			play("down", 0.0, 1.0)
		"getup":
			play("getup", st_time, model.count("getup") / 0.36)
		"win":
			play("win", st_time, 9.0)
		"attack":
			play_move()
		_:
			play("idle", clock + pid * 0.4, 9.0, true)
	model.position = Vector3(sway * facing, 0, 0.06 if state == "attack" else 0.01 * pid)
	model.place(facing, game.cam)
	model.mat.set_shader_parameter("flash", 0.2 if flash_t > 0.0 else 0.0)
	model.mat.set_shader_parameter("frozen", 1.0 if state == "frozen" else 0.0)
	var full := meter >= 100.0 or (state == "attack" and move_name == "ult")
	model.mat.set_shader_parameter("aura", 0.6 + 0.4 * sin(clock * 9.0) if full else 0.0)
	if aura:
		aura.emitting = full
