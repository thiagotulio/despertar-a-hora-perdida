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
var chased := false

## Distancias em que cada habilidade costuma acertar: [especial, segunda].
const RANGES := {
	"seo": [Vector2(0.0, 6.0), Vector2(1.5, 6.0)], "yoon": [Vector2(2.0, 9.0), Vector2(1.5, 8.0)], "do": [Vector2(2.0, 9.0), Vector2(0.6, 2.4)],
	"park": [Vector2(0.0, 3.0), Vector2(0.0, 1.5)], "sori": [Vector2(1.5, 7.0), Vector2(1.6, 5.4)], "cheol": [Vector2(1.7, 6.0), Vector2(3.0, 12.0)],
	"elia": [Vector2(1.5, 9.0), Vector2(2.0, 6.4)], "theo": [Vector2(0.6, 1.9), Vector2(3.4, 5.4)], "nara": [Vector2(1.5, 6.5), Vector2(1.5, 8.0)],
	"gato": [Vector2(1.6, 7.0), Vector2(1.2, 2.2)],
}


func _init(lv := 0.6) -> void:
	level = lv


func get_input(me: Fighter, game, dt: float) -> Dictionary:
	var out := {"late": true, "x": 0.0, "jump": false, "block": false, "light": false, "heavy": false, "special": false, "ult": false, "throw": false, "dash": 0}
	var opp: Fighter = me.opp
	if opp == null:
		return out
	var dx := opp.position.x - me.position.x
	var dist := absf(dx)
	var toward := signf(dx)
	think_t -= dt
	if me.state == "held":
		out.throw = randf() < level * 0.04  # tenta escapar do agarrao
		return out
	if me.state in ["hitstun", "launched"]:
		queue.clear()
		out.throw = me.combo_taken >= 4 and me.meter >= Fighter.BURST and randf() < level * 0.006  # Ruptura
		return out
	if me.state == "attack" and me.move_name == "heavy" and me.move_connected and not chased:
		chased = true
		if opp.state == "launched" and randf() < level * 0.65:  # persegue o rival no ar
			out.jump = true
			queue = [["light", 0.17], ["light", 0.2], ["heavy", 0.3]]
			wait_t = 0.2
			return out
	elif me.state != "attack":
		chased = false
	if opp.state == "frozen" and me.can_act() and queue.is_empty():  # aproveita o rival parado no tempo
		if dist > _near(me):
			out.dash = int(toward) if randf() < level else 0
			out.x = toward
		else:
			queue = [["light", 0.2], ["light", 0.2], ["light", 0.24], ["heavy", 0.3]]
		return out
	if block_t > 0.0:
		block_t -= dt
		out.block = true
		return out
	# reage a golpes e projéteis
	var threat: bool = (opp.state == "attack" and dist < opp.move.reach + 0.6) or game.projectile_threat(me)
	if threat and me.can_act() and randf() < level * level * 0.12:
		block_t = randf_range(0.25, 0.55)
		queue.clear()
		out.block = true
		out.late = randf() > level * 0.22  # so as vezes acerta o instante da Hora Perdida
		return out
	if queue.size() > 0:
		wait_t -= dt
		if wait_t <= 0.0:
			var step: Array = queue.pop_front()
			match step[0]:
				"fwd":
					out.heavy = true
					out.x = toward
				"low":
					out.heavy = true
					out.block = true
				"special2":
					out.special = true
					out.block = true
				_:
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
	var far: Array = RANGES[id]
	var near := _near(me)
	var long_hit: Dictionary = me.moves.fwd
	var r := randf()
	if me.meter >= 100.0 and r < 0.35 and (dist < 4.0 or id != "park"):
		queue = [["ult", 0.1]]
	elif me.meter >= 25.0 and r < 0.11 and dist > far[0].x and dist < far[0].y:
		queue = [["special", 0.1]]
	elif me.meter >= 25.0 and r < 0.2 and dist > far[1].x and dist < far[1].y and me.boost <= 0.0:
		queue = [["special2", 0.1]]
	elif dist > near and dist < long_hit.reach + long_hit.lunge * 0.8 and r < 0.3:
		queue = [["fwd", 0.4]]
	elif game.wall_ahead(me):
		out.jump = true
		out.x = toward
	elif dist > 3.0 and randf() < 0.1 + level * 0.2:
		out.dash = int(toward)
	elif opp.state in ["block", "blockstun"] and dist < 1.15 and randf() < 0.2 + level * 0.45:
		queue = [["throw", 0.5]]
	elif dist > near:
		move_dir = toward
		move_t = randf_range(0.15, 0.4)
		if randf() < 0.08 and dist < 4.5:
			want_jump = true
			queue = [["light", 0.35]]
			wait_t = 0.35
	else:
		var r2 := randf()
		if r2 < 0.55:
			var fim: String = ["heavy", "heavy", "fwd", "low"].pick_random()
			queue = [["light", 0.2], ["light", 0.2], ["light", 0.24], [fim, 0.3]]
			if me.meter >= 25.0 and randf() < 0.3:
				queue.append([["special", "special2"].pick_random(), 0.2])
			if randf() > level + 0.25:  # nas dificuldades baixas os combos saem pela metade
				queue.resize(randi_range(1, 2))
		elif r2 < 0.64:
			queue = [["heavy", 0.3]]
		elif r2 < 0.7:
			queue = [["low", 0.3]]
		elif r2 < 0.76:
			queue = [["throw", 0.4]]
		elif r2 < 0.8:
			out.dash = -int(toward)
		elif r2 < 0.87:
			move_dir = -toward
			move_t = randf_range(0.2, 0.4)
		else:
			block_t = 0.4
			out.block = true
			out.late = true
	return out


## Ate onde o primeiro golpe fraco alcanca, contando o passo a frente.
func _near(me: Fighter) -> float:
	return clampf(me.moves.light1.reach + me.moves.light1.lunge * 0.6, 1.1, 1.9)
