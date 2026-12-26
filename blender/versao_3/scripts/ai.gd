class_name FighterAI
extends RefCounted
## CPU: decide a cada poucos décimos de segundo entre aproximar, combar, bloquear e usar habilidades.

var level := 0.6  # 0..1
var think_t := 0.0
var block_t := 0.0
var queue: Array = []  # [[botao, espera], ...]
var wait_t := 0.0
var move_dir := 0.0
var move_t := 0.0
var want_jump := false


func _init(lv := 0.6) -> void:
	level = lv


func get_input(me: Fighter, game, dt: float) -> Dictionary:
	var out := {"x": 0.0, "jump": false, "block": false, "light": false, "heavy": false, "special": false, "ult": false}
	var opp: Fighter = me.opp
	if opp == null:
		return out
	var dx := opp.position.x - me.position.x
	var dist := absf(dx)
	var toward := signf(dx)
	think_t -= dt
	if block_t > 0.0:
		block_t -= dt
		out.block = true
		return out
	# reage a golpes e projéteis
	var threat: bool = (opp.state == "attack" and dist < 2.4) or game.projectile_threat(me)
	if threat and me.can_act() and randf() < level * level * 0.12:
		block_t = randf_range(0.25, 0.55)
		queue.clear()
		out.block = true
		return out
	if queue.size() > 0:
		wait_t -= dt
		if wait_t <= 0.0:
			var step: Array = queue.pop_front()
			out[step[0]] = true
			wait_t = step[1]
		return out
	if move_t > 0.0:
		move_t -= dt
		out.x = move_dir
		if want_jump:
			out.jump = true
			want_jump = false
		return out
	if think_t > 0.0 or not me.can_act():
		return out
	think_t = randf_range(0.08, 0.22) * (1.6 - level)
	var id: String = me.data.id
	var ranged: bool = id in ["yoon", "do", "sori"]
	var r := randf()
	if me.meter >= 100.0 and r < 0.35 and (dist < 4.0 or id != "park"):
		queue = [["ult", 0.1]]
	elif me.meter >= 25.0 and r < 0.18 and (ranged and dist > 2.0 or id == "seo" and dist < 6.0 or id == "park" and dist < 3.0):
		queue = [["special", 0.1]]
	elif dist > 1.6:
		move_dir = toward
		move_t = randf_range(0.15, 0.4)
		if randf() < 0.08 and dist < 4.5:
			want_jump = true
			queue = [["light", 0.35]]
			wait_t = 0.35
	else:
		var r2 := randf()
		if r2 < 0.55:
			queue = [["light", 0.2], ["light", 0.2], ["light", 0.24], ["heavy", 0.3]]
			if me.meter >= 25.0 and randf() < 0.3:
				queue.append(["special", 0.2])
			if randf() > level + 0.25:  # nas dificuldades baixas os combos saem pela metade
				queue.resize(randi_range(1, 2))
		elif r2 < 0.7:
			queue = [["heavy", 0.3]]
		elif r2 < 0.85:
			move_dir = -toward
			move_t = randf_range(0.2, 0.4)
		else:
			block_t = 0.4
	return out
