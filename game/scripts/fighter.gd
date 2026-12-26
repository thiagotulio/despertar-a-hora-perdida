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
var espera := {}          # pulo ou avanco apertado durante o congelamento
var inp := {}
var combo_taken := 0
var air_attack_used := false
var walk_phase := 0.0
var flash_t := 0.0
var aura: CPUParticles3D
var forma: DespertoVisual  # visual do Despertar
var controller = null
var mod = null            # habilidades dos lutadores em arquivo proprio (scripts/lutadores/<id>_efeitos.gd)
var reforco: Reforco      # habilidades reforcadas (scripts/reforco.gd)
var rounds_won := 0
var dummy := false
var guard_t := 9.0        # ha quanto tempo a defesa foi apertada (Hora Perdida)
var guard_gap := 9.0      # intervalo desde a ultima vez que apertou, contra apertar sem parar
var was_guarding := false
var throw_done := false
var finishing := false    # saraivada no ultimo golpe
var contact := Vector3.ZERO  # onde o ultimo golpe encostou
var boost := 0.0          # Tempera do ferreiro: tempo restante
var ghost_t := 0.0
const PERFECT := 0.13
const BURST := 50.0       # mana da Ruptura
var wall_ok := false      # o proximo encontro com a parede quica
var hurt_by_ult := false
const LIMIAR := 0.35      # vida abaixo da qual da para despertar
const DESPERTO := 10.0    # segundos que o Despertar dura
var despertou := false    # ja usou nesta luta
var desperto_t := 0.0     # tempo restante
var cor := 0              # cor da roupa (scripts/cores.gd)
var pose_t := 0.0
var rola := 0             # levantando com rolamento: para que lado


func setup(g, d: Dictionary, p: int) -> void:
	game = g
	data = d
	pid = p
	max_hp = d.hp
	hp = max_hp
	moves = Golpes.moves_for(d.id)
	reforco = Reforco.new(self)
	if Roster.MODS.has(d.id):
		mod = load("res://scripts/lutadores/%s_efeitos.gd" % d.id).new()
	model = SpriteBody.new()
	add_child(model)
	model.setup(d.id, d.color, false, cor)
	for n in moves:
		_fit(n, moves[n])
	var lt: Array = game.sprite_light
	model.set_light(lt[0], lt[1], lt[2], lt[3])
	aura = game.fx.make_aura(d.color)
	add_child(aura)
	forma = DespertoVisual.new()
	add_child(forma)
	forma.prepara(d.id, d.color, model.mat)
	animate(0.016)


## Acerta os tempos e o alcance do golpe pelo desenho: o golpe vale enquanto a arma aparece estendida.
func _fit(n: String, m: Dictionary) -> void:
	var clip: String = m.get("clip", n)
	var n1 := model.count(clip, 1)
	var n2 := model.count(clip, 2)
	m.clip = clip
	m.reach = 0.0
	for i in n1:
		m.reach = maxf(m.reach, model.extent(clip, 1, i))
	m.late = 0  # quadros da volta em que a arma continua la na frente
	if m.dmg > 0.0 and not m.get("alt", false):
		if n2 > 0:
			var hold := maxf(m.active, minf(m.active + m.recovery * 0.35, 0.05 * n1))
			m.recovery = m.active + m.recovery - hold
			m.active = hold
		while m.late < n2 - 1 and model.extent(clip, 2, m.late) >= maxf(0.75 * m.reach, 0.75):
			m.late += 1
	m.reach += 0.2  # meio corpo do rival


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
	espera.clear()
	model.visible = true
	boost = 0.0
	desperto_t = 0.0
	forma.apaga(model.mat)
	rola = 0
	reforco.reset()
	if mod and mod.has_method("reset"):
		mod.reset(self, game)
	set_state("intro")


func set_state(s: String) -> void:
	if s in ["idle", "walk", "block", "jump"] and state in ["hitstun", "getup", "blockstun", "launched", "down", "frozen"]:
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
	m = reforco.golpe(n, m)
	meter -= m.get("cost", 0.0)
	move = m
	move_name = n
	hits_in_move = 0
	last_hit_t = -10.0
	move_connected = false
	arc_done = false
	throw_done = false
	finishing = false
	events_done = {}
	set_state("attack")
	model.visible = true
	game.vozes.golpe(self, n)
	if n == "ult":
		if opp and opp.combo_taken > 0:  # emendada num combo: o rival fica preso ate a suprema chegar
			if opp.state == "hitstun":
				opp.stun = opp.st_time + 1.5
			elif opp.state == "launched":
				opp.vel = Vector3(opp.vel.x * 0.3, 11.0, 0)
		game.on_ult(self)
	elif n in ["special", "special2"]:
		game.announce_skill(self, data[n] + ("+" if m.has("ex") else ""))
	return true


## Uma vez por luta, com pouca vida (no treino, sempre).
func pode_despertar() -> bool:
	if desperto_t > 0.0 or hp <= 0.0 or game.game_mode == 5:
		return false
	return game.training() or not despertou and hp <= max_hp * LIMIAR


func veloz() -> float:
	return data.speed * (1.2 if desperto_t > 0.0 else 1.0)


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
	if b == "desperta":
		buffer = ""
		if pode_despertar():
			game.desperta(self)
			return true
		return false
	n = "light1" if b == "light" else b
	if n != "" and start_move(n):
		buffer = ""
		return true
	if b in ["special", "special2", "ult"]:
		buffer = ""  # sem mana: descarta
		game.no_mana(self)
	return false


## Guarda o ultimo botao apertado por um instante; vale tambem durante o congelamento do impacto.
func feed() -> void:
	if reforco.ouve():
		return
	for b in ["ult", "special", "throw", "heavy", "light"]:
		if inp.get(b, false):
			buffer = b
			if b == "special" and inp.get("block", false):  # vale tambem no ar, quando sai logo depois de pousar
				buffer = "special2"
			elif position.y <= 0.0:  # frente ou baixo junto com o botao muda o golpe
				if b == "heavy" and inp.get("block", false):
					buffer = "low"
				elif b == "heavy" and inp.get("x", 0.0) * facing > 0.3:
					buffer = "fwd"
				elif b == "ult" and inp.get("block", false) and pode_despertar():
					buffer = "desperta"
			buffer_t = 0.2
			return
	if inp.get("jump", false) and state == "attack" and move_name == "heavy":
		buffer = "jump"
		buffer_t = 0.2


func start_dash(dir: int) -> void:
	var fwd := dir == facing
	set_state("dash" if fwd else "back")
	vel.x = dir * (veloz() * 1.3 + 6.0 if fwd else 9.5)
	if not fwd:
		invuln = maxf(invuln, 0.12)
	ghost_t = 0.0
	game.sfx("jump", -9.0, 0.1, 1.5)
	game.fx.dust(position, 0.6)


func tick(dt: float) -> void:
	st_time += dt
	invuln = maxf(0.0, invuln - dt)
	flash_t = maxf(0.0, flash_t - dt)
	boost = maxf(0.0, boost - dt)
	if desperto_t > 0.0 and hp > 0.0:
		desperto_t = maxf(0.0, desperto_t - dt)
		if desperto_t <= 0.0:
			game.sfx("desperta_fim", 0.0, 0.0)
		meter = minf(100.0, meter + 5.0 * dt)
		if state in ["walk", "jump", "attack"]:
			ghost_t -= dt
			if ghost_t <= 0.0:
				ghost_t = 0.09
				game.fx.afterimage(self)
	reforco.tick(dt)
	if mod and mod.has_method("tick"):
		mod.tick(self, game, dt)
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
				vel.x = ix * veloz() * 0.85
				set_state("jump")
				game.sfx("jump", -10.0, 0.2)
			elif inp.get("block", false):
				set_state("block")
			elif absf(ix) > 0.3:
				var fwd := signf(ix) == float(facing)
				vel.x = ix * veloz() * (1.0 if fwd else 0.7)
				walk_phase += dt * veloz() * 2.2 * (1.0 if fwd else -1.0)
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
			elif buffer in ["special", "special2", "ult", "throw", "low", "desperta"]:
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
			vel.x = clampf(vel.x + ix * 10.0 * dt, -veloz(), veloz())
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
			if hp > 0.0 and st_time >= 0.2 and (absf(ix) > 0.3 or guarding or st_time >= 0.75):
				rola = int(signf(ix)) if absf(ix) > 0.3 else 0  # direcao: levanta rolando; defesa: levanta na hora
				set_state("getup")
				invuln = 0.45
				if rola != 0:
					game.sfx("rola", 1.0, 0.1)
					game.fx.dust(position, 0.7)
		"getup":
			if rola != 0:
				vel.x = rola * 7.5 * clampf(1.35 - st_time * 2.6, 0.2, 1.0)
				ghost_t -= dt
				if ghost_t <= 0.0:
					ghost_t = 0.06
					game.fx.afterimage(self)
			if st_time >= 0.4:
				if rola != 0:
					vel.x = 0.0
					rola = 0
				set_state("idle")
				face_opp()
		"desperta":
			vel.x = 0.0
			if st_time >= 0.3:
				set_state("idle")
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
			game.golpe_som.toca("aterrissa", -2.0)
		"attack":
			if move_name.begins_with("air") or move.has("rise") and st_time > move.startup + 0.1:
				set_state("idle")
				game.golpe_som.toca("aterrissa", -2.0)
		"launched":
			wall_ok = false
			set_state("ko" if hp <= 0.0 else "down")
			game.fx.dust(position, 1.2)
			game.shake(0.12)
			game.golpe_som.toca("queda_forte" if hp <= 0.0 else "queda", 1.5 if hp <= 0.0 else -1.0)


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
		# chega junto sem atravessar o rival
		vel.x = facing * float(m.lunge) / (s + a * 0.5)
		if absf(opp.position.x - position.x) < 0.8 and opp.position.y < 1.2 and signf(opp.position.x - position.x) == facing:
			vel.x = 0.0
	elif grounded:
		vel.x = move_toward(vel.x, 0.0, 25.0 * dt)
	for ev in m.get("events", []):
		if t >= ev[0] and not events_done.has(ev[1]):
			events_done[ev[1]] = true
			if m.has("ex") and reforco.evento(ev[1]):
				pass
			elif mod and mod.has_method(ev[1]):
				mod.call(ev[1], self, game)
			else:
				call(ev[1])
	if t >= s and not arc_done and m.dmg > 0:
		arc_done = true
		game.golpe_som.vento(self)
	if napping():
		hp = minf(max_hp, hp + 45.0 * dt)
	if m.has("rise") and t >= s and not events_done.has("rise"):
		events_done["rise"] = true
		vel.y = m.rise
	if m.get("throw", false):
		tick_throw(t, s, a)
	elif m.dmg > 0 and t >= s:
		var max_h: int = m.get("hits", 1)
		var ready: bool = hits_in_move < max_h and (hits_in_move == 0 or t - last_hit_t >= m.get("rehit", 99.0))
		if ready and m.get("fin", false) and hits_in_move == max_h - 1 and not finishing:
			finishing = true  # ultimo golpe da saraivada: mostra o desenho final e e ele que acerta
			st_time = s + a
			t = st_time
			last_hit_t = -10.0
		if ready and live(t) and strike_hit():
			var troca := pid == 0 and opp.acerta_junto(dt)
			var res: String = game.apply_hit(self, opp, m, hits_in_move == max_h - 1, facing)
			if troca and opp.state != "attack":
				game.apply_hit(opp, self, opp.move, opp.hits_in_move == opp.move.get("hits", 1) - 1, opp.facing)
			if state != "attack":  # a Hora Perdida do rival interrompeu este golpe
				buffer = ""
				return
			if res != "":
				hits_in_move += 1
				last_hit_t = t
				move_connected = true
				if opp.hp <= 0.0:  # acabou o round: o que estava guardado nao gasta mana a toa
					buffer = ""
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
		var next := buffer
		if buffer == "light":
			next = {"light1": "light2", "light2": "light3"}.get(move_name, "")
		if next != "" and next in m.get("cancel", []) and moves.has(next):
			buffer = ""
			if start_move(next):
				return
	if st_time >= s + a + r:
		if position.y > 0.0:
			set_state("jump")
			air_attack_used = true
		else:
			set_state("idle")


## O golpe dele tambem encosta neste quadro? O lado 1 anda primeiro: sem isto, ele ganharia todo empate.
func acerta_junto(dt: float) -> bool:
	if state != "attack" or move.dmg <= 0.0 or move.get("throw", false) or move.get("armor", false):
		return false
	var t := st_time + dt
	if t < move.startup or hits_in_move >= move.get("hits", 1) or hits_in_move > 0 and t - last_hit_t < move.get("rehit", 99.0) or not live(t):
		return false
	st_time = t
	var ok := strike_hit()
	st_time = t - dt
	return ok


## Agarrao: pega quem esta de pe ao alcance, defendendo ou nao, segura um instante e arremessa.
func tick_throw(t: float, s: float, a: float) -> void:
	if not move_connected:
		if t >= s and t <= s + a and position.y <= 0.0 and opp.position.y <= 0.0 and in_grab() \
				and opp.invuln <= 0.0 and opp.state in ["idle", "walk", "block", "attack", "dash"] and game.round_state == "fight":
			if opp.state == "attack" and opp.move_name == "throw" and absf(opp.st_time + (1.0 / 60.0 if pid == 0 else 0.0) - t) < 0.01:  # os dois ao mesmo tempo
				game.throw_escape(self, opp)
				return
			move_connected = true
			move = move.duplicate()
			move.active = t - s + 0.3
			opp.position.x = clampf(position.x + facing * 0.8, -ARENA, ARENA)
			opp.set_state("held")
			game.golpe_som.toca("agarra", 2.0)
	elif not throw_done and t >= s + a:
		throw_done = true
		if opp.state == "held":
			game.throw_release(self, opp, move)


func in_grab() -> bool:
	var dx := (opp.position.x - position.x) * facing
	return dx > -0.3 and dx < move.grab + 0.35


## Cochilando dentro da redoma de estatica?
func napping() -> bool:
	return state == "attack" and move.get("nap", false) and st_time >= move.startup and st_time < move.startup + move.active


## Corpo no mundo (onde se apanha).
func body_rect() -> Rect2:
	if napping():  # a redoma inteira da choque
		return Rect2(position.x - 0.95, position.y, 1.9, 1.55)
	var r := model.body(facing)
	r.position += Vector2(position.x, position.y)
	return r


## O golpe vale neste instante? So nos quadros de impacto, ou enquanto a arma segue estendida.
func live(t: float) -> bool:
	var fr := move_frame(t)
	return fr[0] == 1 or fr[0] == 2 and (finishing or fr[1] < move.late)


## O desenho do golpe encosta no desenho do rival? Guarda o ponto de contato em contact.
func strike_hit() -> bool:
	if opp == null:
		return false
	var fr := move_frame(st_time)
	model.show_frame(move.clip, fr[0], fr[1])
	var b := opp.body_rect()
	var sum := Vector2.ZERO
	var w := 0.0
	for r in model.strike(facing):
		r.position += Vector2(position.x, position.y)
		var c: Rect2 = r.intersection(b)
		if c.size.x > 0.02 and c.size.y > 0.05:
			sum += c.get_center() * c.size.x
			w += c.size.x
	if w <= 0.0:
		return false
	contact = Vector3(sum.x / w, sum.y / w, 0.3)
	if game.filme and game.filme.has_method("on_contact"):
		game.filme.on_contact(self, opp)
	return true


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


func ev_letters() -> void:
	game.spawn_letters(self)


func ev_geyser() -> void:
	game.spawn_geyser(self)


func ev_clock() -> void:
	game.spawn_clock(self)


func ev_hammer() -> void:
	game.spawn_hammer(self)


func ev_forge() -> void:
	game.spawn_forge(self)


func ev_temper() -> void:
	boost = 7.0
	game.temper(self)


func ev_masterpiece() -> void:
	game.spawn_masterpiece(self)


func ev_ice() -> void:
	game.spawn_ice(self)


func ev_bolt() -> void:
	game.bolt_dash(self)


func ev_crowns() -> void:
	game.spawn_crowns(self)


func ev_wall() -> void:
	game.spawn_wall(self)


func ev_barrel() -> void:
	game.spawn_barrel(self)


func ev_wrecking() -> void:
	game.spawn_wrecking(self)


func ev_harvest() -> void:
	game.spawn_harvest(self)


func ev_shade() -> void:
	game.spawn_shade(self)


func ev_hairball() -> void:
	game.spawn_hairball(self)


func ev_yawn() -> void:
	game.sfx("miau", -2.0, 0.06, 0.8)


func ev_nap() -> void:
	game.fx.nap_dome(self)


func ev_forma() -> void:
	game.spawn_forma(self)


func ev_reaper() -> void:
	game.spawn_reaper(self)


# ------------------------------------------------------------ animacao

## Mostra um quadro pelo tempo: a fps quadros por segundo, em laco ou parando no ultimo.
func play(clip: String, t: float, fps: float, loop := false, phase := 0) -> void:
	var n := model.count(clip, phase)
	var i := int(t * fps)
	model.show_frame(clip, phase, i % n if loop else mini(i, n - 1))


## Qual desenho o golpe mostra no instante t: [fase, quadro]. Fases: 0 preparo, 1 impacto, 2 volta.
func move_frame(t: float) -> Array:
	var s: float = move.startup
	var a: float = move.active
	var clip: String = move.clip
	if t < s:
		var n0 := model.count(clip)
		return [0, mini(int(t / s * n0), n0 - 1)]
	var n := model.count(clip, 1)
	var n2 := model.count(clip, 2)
	if n2 == 0:  # pose sustentada (supremas)
		var k := int((t - s) * 11.0)
		return [1, k % n]
	if t < s + a and move.get("alt", false):
		return [1, int((t - s) * 20.0) % n]
	if t < s + a:
		return [1, mini(int((t - s) / a * n), n - 1)]
	return [2, mini(int((t - s - a) / maxf(0.01, move.recovery) * n2), n2 - 1)]


func play_move() -> void:
	var fr := move_frame(st_time)
	model.show_frame(move.clip, fr[0], fr[1])


func animate(dt: float) -> void:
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
		"desperta":
			pose_t += dt
			play("win", pose_t, 9.0)
		"attack":
			play_move()
		_:
			play("idle", clock + pid * 0.4, 9.0, true)
	model.position = Vector3(sway * facing, 0, 0.06 if state == "attack" else 0.01 * pid)
	model.place(facing, game.cam)
	# pisca enquanto nao pode ser atingido, para o golpe que atravessa nao parecer erro
	var ghosted := state == "getup" or invuln > 0.0 and state in ["idle", "walk", "jump", "back"]
	model.mat.set_shader_parameter("flash", 0.2 if flash_t > 0.0 else 0.16 if ghosted and fmod(clock, 0.1) < 0.05 else 0.0)
	model.mat.set_shader_parameter("frozen", 1.0 if state == "frozen" else 0.0)
	var full := meter >= 100.0 or boost > 0.0 or desperto_t > 0.0 or (state == "attack" and move_name == "ult")
	model.mat.set_shader_parameter("aura", 0.6 + 0.4 * sin(clock * 9.0) if full else 0.0)
	forma.visible = aura.visible and model.visible
	forma.atualiza(desperto_t > 0.0 and hp > 0.0 and state != "ko", desperto_t, dt, model.mat)
	if aura:
		aura.emitting = full and desperto_t <= 0.0
