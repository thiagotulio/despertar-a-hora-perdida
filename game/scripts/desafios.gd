class_name Desafios
extends RefCounted
## Desafios de combo: oito sequencias por lutador, conferidas golpe a golpe. ENTER mostra como se faz.

const LIST := [
	{"name": "Primeiros passos", "seq": ["light1", "light2", "light3", "heavy"], "tip": "Aperte o próximo botão assim que o golpe acertar."},
	{"name": "Emenda", "seq": ["light1", "light2", "light3", "special"], "tip": "A habilidade corta o fim do terceiro golpe."},
	{"name": "Subida", "seq": ["heavy", "air", "air2", "air3"], "tip": "Depois do forte, pule ({up}) e continue batendo no ar."},
	{"name": "Escada", "seq": ["light1", "light2", "light3", "heavy", "air", "air2", "air3"], "tip": "Tudo junto: chão, pulo e final no ar."},
	{"name": "Hora cheia", "seq": ["light1", "light2", "light3", "ult"], "tip": "Emende a suprema no terceiro golpe."},
	{"name": "Tapete puxado", "seq": ["light1", "light2", "low"], "tip": "Segure baixo ({down}) e aperte forte ({heavy}): a rasteira derruba."},
	{"name": "Braço longo", "seq": ["light1", "light2", "light3", "fwd"], "tip": "Segure para a frente e aperte forte no fim."},
	{"name": "Hora extra", "seq": ["light1", "light2", "light3", "ex1"], "tip": "No terceiro golpe, habilidade ({special}) + forte ({heavy}) juntos: a reforçada gasta 50 de mana."},
]
const BUTTON := {"light1": "light", "light2": "light", "light3": "light", "heavy": "heavy", "special": "special", "ult": "ult", "low": "heavy", "fwd": "heavy", "air": "light", "air2": "light", "air3": "heavy", "ex1": "special"}

var game: Jogo
var idx := 0
var best := 0          # quantos golpes certos no combo atual
var seq: Array = []
var done := []
var demo := false
var demo_t := 0.0
var sent := -1
var wait := 0.0
var won_t := -1.0
var box: Control
var fails := 0


## Le o que veio do save: so lutadores e numeros de desafio que existem, sem repetir.
static func le(x: Variant) -> Dictionary:
	var r := {}
	if x is Dictionary:
		for d in Roster.LIST:
			var feitos: Variant = x.get(d.id)
			if not feitos is Array:
				continue
			var l := []
			for i in feitos:
				if (i is int or i is float) and i >= 0 and i < LIST.size() and not int(i) in l:
					l.append(int(i))
			if not l.is_empty():
				r[d.id] = l
	return r


func _init(g: Jogo) -> void:
	game = g
	for i in LIST.size():
		done.append(false)
	var got: Array = g.trials_done.get(g.fighters[0].data.id, [])
	for i in got:
		done[i] = true
	idx = maxi(0, done.find(false))
	place()
	draw()
	game.ctl.mudou_aparelho.connect(_outro_aparelho)


## Trocou de aparelho no meio: mostra os botoes dele.
func _outro_aparelho() -> void:
	if is_instance_valid(box) and not box.is_queued_for_deletion():
		draw()


func place() -> void:
	game.limpa_golpes()  # um projetil de antes contaria no combo novo
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	a.position = Vector3(-0.6, 0, 0)
	b.position = Vector3(0.6, 0, 0)
	for f in [a, b]:
		f.vel = Vector3.ZERO
		f.hp = f.max_hp
		f.buffer = ""
		if game.round_state == "fight":
			f.set_state(Estado.IDLE)
	a.facing = 1
	b.facing = -1
	seq = []
	best = 0


## Chamado a cada golpe que acerta o boneco.
func on_hit(n: String, first: bool) -> void:
	if won_t >= 0.0:
		return
	if "ex1" in LIST[idx].seq and n.begins_with("special") and game.fighters[0].reforco.usou:
		n = "ex1"  # a reforcada mantem o nome "special": quem diz e o Reforco
	if first:
		seq = []
	if seq.is_empty() or seq[-1] != n:
		seq.append(n)
	var goal: Array = LIST[idx].seq
	best = 0
	while best < mini(seq.size(), goal.size()) and seq[best] == goal[best]:
		best += 1
	if best < seq.size():
		best = 0
	if best == goal.size():
		won_t = 0.0
		if not demo:
			done[idx] = true
			game.trial_saved(idx)
		game.announce("CONCLUÍDO!" if not demo else "SUA VEZ!", game.fighters[0].data.color.lerp(Color.WHITE, 0.3))
		game.sfx("meter_full", 0.0, 0.0)
	draw()


func start_demo() -> void:
	demo = true
	demo_t = 0.0
	sent = -1
	wait = 0.0
	won_t = -1.0
	place()
	draw()


func tick(dt: float) -> void:
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	a.meter = 100.0
	if won_t >= 0.0:
		won_t += dt
		if won_t > 2.2 and a.can_act() and b.can_act():
			won_t = -1.0
			if demo:
				demo = false
			else:
				var nxt := done.find(false)
				idx = nxt if nxt >= 0 else (idx + 1) % LIST.size()
			place()
			draw()
		return
	if demo:
		demo_t += dt
		if demo_t > 6.0:
			demo = false
			fails += 1
			place()
			draw()
	elif a.can_act() and b.can_act() and best > 0:  # combo caiu: recomeca
		best = 0
		seq = []
		draw()
	if a.can_act() and b.can_act() and (absf(a.position.x) > 7.0 or absf(b.position.x) > 7.0):
		place()


## Entradas da demonstracao: cada botao sai quando o golpe anterior acerta.
func demo_input() -> Dictionary:
	var a: Fighter = game.fighters[0]
	var goal: Array = LIST[idx].seq
	var o := {}
	if won_t >= 0.0 or demo_t < 0.5:
		return o
	if best >= goal.size():
		return o
	var nxt: String = goal[best]
	if nxt == "air" and a.position.y <= 0.0:
		if a.state == Estado.ATTACK and a.move_name == "heavy" and a.move_connected:
			o["jump"] = true
		return o
	if sent == best:
		return o
	if best == 0 and not a.can_act():
		return o
	if nxt == "air" and a.st_time < 0.1:
		return o
	sent = best
	o[BUTTON[nxt]] = true
	if nxt == "low":
		o["block"] = true
	elif nxt == "ex1":
		o["heavy"] = true
	elif nxt == "fwd":
		o["x"] = float(a.facing)
	return o


func draw() -> void:
	if is_instance_valid(box):
		box.queue_free()
	box = Control.new()
	game.hud.add_child(box)
	var d: Dictionary = LIST[idx]
	var col: Color = game.fighters[0].data.color
	var w: PanelContainer = game.sys_window(box, "[ DESAFIO %d/%d ]  %s%s" % [idx + 1, LIST.size(), d.name, "   ✔" if done[idx] else ""], d.tip.format({"up": game.ctl.texto("up"), "down": game.ctl.texto("down"), "heavy": game.ctl.texto("heavy"), "special": game.ctl.texto("special")}), Vector2(500, 122), 600, col)
	w.modulate.a = 0.95
	var n: int = d.seq.size()
	var sz := 74.0
	var x0 := 800.0 - (n * (sz + 14.0) - 14.0) * 0.5
	for i in n:
		var ok := i < best
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", game.sys_style(col if ok else Color(0.5, 0.6, 0.7), 0.95))
		p.position = Vector2(x0 + i * (sz + 14.0), 262)
		p.size = Vector2(sz, 54)
		box.add_child(p)
		var ic: ControleIcone = game.ctl.icone(box, d.seq[i], p.position, 38.0)
		if ic.size.x > sz - 8.0:  # dois botoes: encolhe para caber
			ic.alt = 38.0 * (sz - 8.0) / ic.size.x
			ic.refaz()
		ic.position += (p.size - ic.size) * 0.5
	if demo:
		game.lbl(box, "DEMONSTRAÇÃO", 18, Vector2(0, 326), Color(0.92, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 1600)
	else:
		game.ctl.dicas(box, [["extra", "ver como se faz"], ["pausa", "pausa  (%d de %d concluídos)" % [done.count(true), LIST.size()]]], 330).fundo = true
