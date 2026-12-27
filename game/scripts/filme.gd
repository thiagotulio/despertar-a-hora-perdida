class_name Filme
extends RefCounted
## Teste: --filme --sel <heroi> --shots <pasta>. Executa cada golpe com entradas exatas, confere o resultado
## e grava uma folha com o golpe em sequencia (uma linha por golpe).

class Ctl extends Comando:
	var out := {}
	func get_input(_f, _g, _dt) -> Dictionary:
		var o := out.duplicate()
		return o

const COLS := 10
# nome, distancia, duracao, eventos [inicio, jogador, botao, valor, duracao]
const STEPS := [
	["avanco", 5.0, 0.4, [[0.0, 0, "dash", 1, 0.01]]],
	["recuo", 2.0, 0.4, [[0.0, 0, "dash", -1, 0.01]]],
	["combo", 1.1, 1.2, [[0.0, 0, "light", true, 0.01], [0.14, 0, "light", true, 0.01], [0.3, 0, "light", true, 0.01], [0.48, 0, "heavy", true, 0.01]]],
	["no_ar", 2.6, 0.9, [[0.0, 0, "jump", true, 0.01], [0.0, 0, "x", 0.5, 0.4], [0.42, 0, "light", true, 0.01]]],
	["aereo", 1.0, 1.7, [[0.0, 0, "heavy", true, 0.01], [0.28, 0, "jump", true, 0.01], [0.55, 0, "light", true, 0.01], [0.75, 0, "light", true, 0.01], [0.98, 0, "heavy", true, 0.01]]],
	["parede", 1.0, 1.9, [[0.0, 0, "heavy", true, 0.01], [0.28, 0, "jump", true, 0.01], [0.55, 0, "heavy", true, 0.01]]],
	["ruptura", 1.1, 1.1, [[0.0, 0, "light", true, 0.01], [0.14, 0, "light", true, 0.01], [0.3, 0, "light", true, 0.01], [0.42, 1, "throw", true, 0.01]]],
	["especial", 2.2, 1.1, [[0.0, 0, "special", true, 0.01]]],
	["agarrao", 0.9, 1.1, [[0.0, 1, "block", true, 1.0], [0.2, 0, "throw", true, 0.01]]],
	["escape", 0.9, 0.8, [[0.0, 0, "throw", true, 0.01], [0.2, 1, "throw", true, 0.01]]],
	["perdida", 1.1, 0.9, [[0.0, 0, "light", true, 0.01], [0.05, 1, "block", true, 0.3]]],
	["defesa", 1.1, 0.8, [[0.0, 1, "block", true, 0.8], [0.3, 0, "light", true, 0.01]]],
	["longo", 2.0, 1.1, [[0.0, 0, "x", 1.0, 0.1], [0.03, 0, "heavy", true, 0.01]]],
	["rasteira", 1.2, 1.1, [[0.0, 0, "block", true, 0.1], [0.03, 0, "heavy", true, 0.01]]],
	["especial2", 2.2, 1.5, [[0.0, 0, "block", true, 0.1], [0.03, 0, "special", true, 0.01]]],
	["contra", 1.1, 0.8, [[0.0, 1, "heavy", true, 0.01], [0.03, 0, "light", true, 0.01]]],
	["levanta", 1.2, 1.35, [[0.0, 0, "block", true, 0.1], [0.03, 0, "heavy", true, 0.01], [0.3, 1, "block", true, 1.0]]],
	["rola", 1.2, 1.6, [[0.0, 0, "block", true, 0.1], [0.03, 0, "heavy", true, 0.01], [0.3, 1, "x", 1.0, 1.0]]],
	["desperta", 1.4, 1.0, [[0.0, 0, "block", true, 0.1], [0.03, 0, "ult", true, 0.01]]],
	["suprema", 2.2, 4.0, [[0.0, 0, "ult", true, 0.01]]],
]

var game: Jogo
var step := -1
var t := 0.0
var shot := 0
var hp0 := 0.0
var x0 := 0.0
var maxc := 0
var seen := {}
var fired := {}
var sheet: Image
var fails := 0
var chao := 0.0  # tempo do rival caido


func _init(g: Jogo) -> void:
	game = g
	for i in 2:
		g.fighters[i].controller = Ctl.new()
		g.fighters[i].dummy = false
	sheet = Image.create(320 * COLS, 180 * STEPS.size(), false, Image.FORMAT_RGB8)


func tick(dt: float) -> void:
	if game.round_state != "fight":
		return
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	if step < 0 or t >= STEPS[step][2] + 0.05:
		if step >= 0:
			_check(a, b)
		step += 1
		if step >= STEPS.size():
			if game.auto_shots != "":
				sheet.save_png(game.auto_shots.path_join("filme_%s.png" % a.data.id))
			print("FILME %s falhas=%d" % [a.data.id, fails])
			step = 0
			game.get_tree().quit()
			return
		for h in game.hazards:  # apaga tambem os desenhos
			if is_instance_valid(h.node):
				h.node.queue_free()
		game.hazards.clear()
		for f in [a, b]:
			f.reset_round(0.0, 1)
			f.set_state(Estado.IDLE)
			f.meter = 100.0 if f == a or STEPS[step][0] == "ruptura" else 0.0
			(f.controller as Ctl).out = {}
			f.guard_gap = 9.0
		a.position.x = -STEPS[step][1] * 0.5
		b.position.x = STEPS[step][1] * 0.5
		if STEPS[step][0] == "especial2" and a.data.id in ["park", "theo"]:
			a.position.x = 0.0
			b.position.x = 1.1 if a.data.id == "park" else 4.3
		if STEPS[step][0] == "especial2" and a.data.id == "gato":  # o rival mexe com o gato dormindo
			a.position.x = 0.0
			b.position.x = 1.3
		if Roster.MODS.has(a.data.id) and Roster.MODS[a.data.id].TESTE.has(STEPS[step][0]):  # distancia propria do golpe
			a.position.x = 0.0
			b.position.x = Roster.MODS[a.data.id].TESTE[STEPS[step][0]]
			x0 = 0.0
		if STEPS[step][0] == "parede":
			a.position.x = 8.0
			b.position.x = 9.0
		b.facing = -1
		if STEPS[step][0] == "desperta":
			a.hp = a.max_hp * 0.3
			a.despertou = false
		chao = 0.0
		game.contras = 0
		game.despertares = 0
		game.perfects = 0
		game.walls = 0
		game.bursts = 0
		game.throws = 0
		x0 = a.position.x
		hp0 = b.hp
		t = 0.0
		shot = 0
		maxc = 0
		seen = {}
		fired = {}
	for i in 2:
		var o := {}
		var evs: Array = STEPS[step][3]
		if STEPS[step][0] == "especial2" and a.data.id == "gato":
			evs = evs + [[0.7, 1, "light", true, 0.01]]
		for e in evs:
			var once: bool = e[4] <= 0.01  # toque: exatamente um quadro
			var k := "%d%s%.2f" % [e[1], e[2], e[0]]
			if e[1] == i and t >= e[0] and (not fired.has(k) if once else t < e[0] + e[4]):
				fired[k] = true
				o[e[2]] = e[3]
		(game.fighters[i].controller as Ctl).out = o
	for f in [a, b]:
		seen["%d%s" % [f.pid, f.state]] = true
	maxc = maxi(maxc, b.combo_taken)
	chao += dt if b.state == Estado.DOWN else 0.0
	if game.auto_shots != "" and shot < COLS and t >= STEPS[step][2] * shot / COLS:
		_grab(step, shot)
		shot += 1
	t += dt


func _grab(r: int, c: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = game.get_viewport().get_texture().get_image()
	img = img.get_region(Rect2i(200, 200, 1200, 675))
	img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(0, 0, 320, 180), Vector2i(c * 320, r * 180))


func _check(a: Fighter, b: Fighter) -> void:
	var n: String = STEPS[step][0]
	var lost := hp0 - b.hp
	var ok := true
	match n:
		"avanco": ok = seen.has("0dash") and a.position.x - x0 > 1.2
		"recuo": ok = seen.has("0back") and a.position.x - x0 < -1.0
		"combo": ok = maxc == 4
		"no_ar", "especial", "suprema", "longo": ok = lost > 20.0
		"rasteira": ok = lost > 20.0 and seen.has("1launched")
		"especial2": ok = lost > 20.0 or a.boost > 0.0
		"aereo": ok = maxc >= 4
		"parede": ok = game.walls == 1 and maxc >= 2
		"ruptura": ok = game.bursts == 1 and b.meter <= 60.0 and a.position.x < b.position.x - 1.5
		"agarrao": ok = game.throws == 1 and lost > 60.0
		"escape": ok = game.throws == 0 and lost == 0.0 and seen.has("1back")
		"perdida": ok = game.perfects == 1 and lost == 0.0 and seen.has("0frozen")
		"contra": ok = game.contras == 1 and seen.has("1hitstun")
		"levanta": ok = seen.has("1getup") and chao < 0.3
		"rola": ok = seen.has("1getup") and chao < 0.3 and b.position.x > 3.0
		"desperta": ok = game.despertares == 1 and a.desperto_t > 5.0 and a.meter == 100.0 and not seen.has("0attack")
		"defesa": ok = game.perfects == 0 and lost > 0.0 and lost < 10.0 and seen.has("1blockstun")
	if not ok:
		fails += 1
	print("  %s %s: %s dano=%d combo=%d x=%.2f estados=%s" % ["ok   " if ok else "FALHA", a.data.id, n, lost, maxc, a.position.x - x0, " ".join(seen.keys())])
