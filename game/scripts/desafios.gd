class_name Desafios
extends RefCounted
## Desafios de combo, conferidos golpe a golpe: oito comuns (LIST, indices 0 a 7) e quatro proprios de cada lutador
## (desafios_proprios.gd, 8 a 11). ENTER mostra como se faz.
## Alem de "seq", um desafio proprio pode ter: "boneco" (ataca, atira, defende, avanca), "req" (o que tem de acontecer
## para o primeiro passo valer) e "d" (distancia inicial).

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
const Proprios := preload("res://scripts/desafios_proprios.gd")
const TOTAL := 12       # 8 comuns + 4 proprios
const ICONE := {"back": "tras", "back2": "heavy", "back3": "heavy"}
const BUTTON := {"back": "heavy", "back2": "heavy", "back3": "heavy", "special2": "special", "light1": "light", "light2": "light", "light3": "light", "heavy": "heavy", "special": "special", "ult": "ult", "low": "heavy", "fwd": "heavy", "air": "light", "air2": "light", "air3": "heavy", "ex1": "special"}

static var pedido := -1  # a lista da tela de desafios pede para comecar neste

var game: Jogo
var lista: Array = []
var preso := ""         # passo que ja valeu sem acertar (quebrar a defesa): o combo comeca nele
var fez := {}           # o que o jogador ja conseguiu: desviou, fintou, quebrou
var quebras0 := 0
var relogio := 0.0      # ritmo do boneco
var tiro: Dictionary = {}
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


## Desenho do passo i. Depois da assinatura, "fwd" e so o forte de novo (seo).
static func icone(seq: Array, i: int) -> String:
	if seq[i] == "fwd" and i > 0 and seq[i - 1] == "back":
		return "heavy"
	return ICONE.get(seq[i], seq[i])


static func de(id: String) -> Array:
	return LIST + Proprios.LISTA.get(id, [])


## Quantos o lutador ja fez dos comuns (proprios = false) ou dos proprios.
static func feitos(l: Array, proprios := false) -> int:
	var n := 0
	for i in l:
		if (i >= LIST.size()) == proprios:
			n += 1
	return n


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
				if (i is int or i is float) and i >= 0 and i < TOTAL and not int(i) in l:
					l.append(int(i))
			if not l.is_empty():
				r[d.id] = l
	return r


func _init(g: Jogo) -> void:
	game = g
	lista = de(g.fighters[0].data.id)
	for i in lista.size():
		done.append(false)
	var got: Array = g.trials_done.get(g.fighters[0].data.id, [])
	for i in got:
		done[i] = true
	idx = maxi(0, done.find(false)) if pedido < 0 else pedido
	pedido = -1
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
	var d: float = lista[idx].get("d", 1.2)
	a.position = Vector3(-d * 0.5, 0, 0)
	b.position = Vector3(d * 0.5, 0, 0)
	preso = ""
	fez = {}
	relogio = 0.0
	tiro = {}
	quebras0 = game.quebras
	for f in [a, b]:
		f.vel = Vector3.ZERO
		f.hp = f.max_hp
		f.buffer = ""
		if f.mod and f.mod.has_method("reset"):  # holograma, enxame: cada tentativa comeca limpa
			f.mod.reset(f, game)
		if game.round_state == "fight":
			f.set_state(Estado.IDLE)
	a.facing = 1
	b.facing = -1
	seq = []
	best = 0


## Chamado a cada golpe que acerta o boneco. projetil: nao foi o corpo nem a arma na mao.
func on_hit(n: String, first: bool, projetil := false) -> void:
	if won_t >= 0.0:
		return
	var a: Fighter = game.fighters[0]
	var goal: Array = lista[idx].seq
	if n == "back":
		if a.assina.parte > 0:
			n = "back%d" % (a.assina.parte + 1)
		elif not _valeu(lista[idx].get("req", ""), projetil):
			n = "solto"  # o golpe saiu sem o que o desafio pede
	if "ex1" in goal and n.begins_with("special") and game.fighters[0].reforco.usou:
		n = "ex1"  # a reforcada mantem o nome "special": quem diz e o Reforco
	if first:
		seq = [preso] if preso != "" else []
	if seq.is_empty() or seq[-1] != n:
		seq.append(n)
	_confere()


func _confere() -> void:
	var goal: Array = lista[idx].seq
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


func _valeu(req: String, projetil: bool) -> bool:
	var a: Fighter = game.fighters[0]
	match req:
		"aparou": return a.move.dmg > a.moves.back.dmg + 0.5
		"aguentou": return a.move.get("couraca", 1) == 0
		"devolveu", "gelo": return projetil
		"desviou", "fintou": return fez.has(req)
	return true


## O que o boneco aperta em cada desafio.
func boneco(f: Fighter) -> Dictionary:
	var a: Fighter = game.fighters[0]
	if won_t >= 0.0:
		return {}
	var dist := absf(a.position.x - f.position.x)
	match lista[idx].get("boneco", ""):
		"ataca":
			if relogio > 1.5 and f.can_act() and a.can_act():
				if dist > 1.5:
					return {"x": float(f.facing)}
				relogio = 0.0
				return {"heavy": true}
		"defende":
			if preso == "":
				return {"block": true}
		"avanca":
			if not a.assina.gelo.is_empty() and f.can_act() and dist > 0.9:
				return {"x": float(f.facing)}
	return {}


## Seta de treino: sai do boneco, para quem precisa devolver projetil.
func _atira() -> void:
	var b: Fighter = game.fighters[1]
	var n: Sprite3D = game.fx.prop("rosa_seta", 0.9, false)
	n.flip_h = b.facing < 0
	tiro = {"owner": b, "node": n, "pos": b.position + Vector3(b.facing * 0.7, 1.2, 0.1), "vel": Vector3(b.facing * 7.0, 0, 0), "half": Vector2(0.32, 0.14),
		"dmg": 40.0, "kb": 2.0, "life": 1.2, "projectile": true, "cost": 0.0, "src": "special", "sfx": "slash_hit"}
	game.add_hazard(tiro)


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
	a.hp = a.max_hp  # o boneco que ataca nao derruba ninguem
	relogio += dt
	if won_t < 0.0:
		var x: Dictionary = lista[idx]
		if x.get("boneco", "") == "atira" and relogio > 1.6 and a.can_act() and b.can_act():
			relogio = 0.0
			_atira()
		if a.assina.no_golpe():
			if a.st_time >= a.move.get("esquiva", [9.0])[0] and b.state == Estado.ATTACK and a.move.has("esquiva"):
				fez.desviou = true
		else:
			fez.erase("desviou")
		if a.state == Estado.BACK and a.assina.feito.has("finta"):
			fez.fintou = true
		if x.get("req", "") == "quebrou" and preso == "" and game.quebras > quebras0:
			preso = "back"
			seq = [preso]
			_confere()
	if won_t >= 0.0:
		won_t += dt
		if won_t > 2.2 and a.can_act() and b.can_act():
			won_t = -1.0
			if demo:
				demo = false
			else:
				var nxt := done.find(false)
				idx = nxt if nxt >= 0 else (idx + 1) % lista.size()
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
		preso = ""
		fez = {}
		quebras0 = game.quebras
		draw()
	if a.can_act() and b.can_act() and (absf(a.position.x) > 7.0 or absf(b.position.x) > 7.0):
		place()


## Entradas da demonstracao: cada botao sai quando o golpe anterior acerta.
func demo_input() -> Dictionary:
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	var x: Dictionary = lista[idx]
	var goal: Array = x.seq
	var o := {}
	if won_t >= 0.0 or demo_t < 0.5:
		return o
	if best >= goal.size():
		return o
	var nxt: String = goal[best]
	if a.assina.no_golpe():  # segura tras para carregar ou fintar
		if x.get("req", "") == "fintou" and not fez.has("fintou") or x.get("req", "") == "quebrou" and not a.assina.feito.has("soltou"):
			o["x"] = -float(a.facing)
	if nxt == "air" and a.position.y <= 0.0:
		if a.state == Estado.ATTACK and a.move_name == "heavy" and a.move_connected:
			o["jump"] = true
		elif best > 0 and a.can_act() and goal[best - 1] != "heavy":
			o["jump"] = true
		return o
	if x.get("req", "") == "fintou" and fez.has("fintou") and sent == 0 and best == 0 and a.can_act() and b.can_act():
		sent = -1  # fintou: agora vale
	if sent == best:
		return o
	if best == 0:
		if not a.can_act():
			return o
		match x.get("req", ""):
			"aparou", "desviou", "aguentou":
				if b.state != Estado.ATTACK:
					return o
			"devolveu":
				if tiro.is_empty() or tiro.life <= 0.0 or tiro.owner != b or absf(tiro.pos.x - a.position.x) > 2.3:
					return o
	elif a.state == Estado.ATTACK and not nxt in ["air", "air2", "air3", "back2", "back3"]:
		if not a.move_connected:
			return o
		if not ("special" if nxt == "ex1" else nxt) in a.move.get("cancel", []) and not (nxt == "fwd" and a.move_name == "back"):
			return o  # nao emenda cortando: espera o golpe acabar
	elif nxt in ["back2", "back3"] and not (a.assina.no_golpe() and a.move_connected):
		return o
	elif not a.can_act() and a.state != Estado.ATTACK and a.state != Estado.JUMP:
		return o
	if nxt == "air" and a.st_time < 0.1:
		return o
	sent = best
	o[BUTTON[nxt]] = true
	if nxt == "low" or nxt == "special2":
		o["block"] = true
	elif nxt == "ex1":
		o["heavy"] = true
	elif nxt == "fwd":
		o["x"] = float(a.facing)
	elif nxt == "back":
		o["x"] = -float(a.facing)
	return o


func draw() -> void:
	if is_instance_valid(box):
		box.queue_free()
	box = Control.new()
	game.hud.add_child(box)
	var d: Dictionary = lista[idx]
	var col: Color = game.fighters[0].data.color
	var w: PanelContainer = game.sys_window(box, "[ %s %d/%d ]  %s%s" % ["DESAFIO" if idx < LIST.size() else "PRÓPRIO", idx + 1 if idx < LIST.size() else idx + 1 - LIST.size(), LIST.size() if idx < LIST.size() else lista.size() - LIST.size(), d.name, "   ✔" if done[idx] else ""], d.tip.format({"up": game.ctl.texto("up"), "down": game.ctl.texto("down"), "heavy": game.ctl.texto("heavy"), "special": game.ctl.texto("special")}), Vector2(500, 122), 600, col)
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
		var ic: ControleIcone = game.ctl.icone(box, icone(d.seq, i), p.position, 38.0)
		if ic.size.x > sz - 8.0:  # dois botoes: encolhe para caber
			ic.alt = 38.0 * (sz - 8.0) / ic.size.x
			ic.refaz()
		ic.position += (p.size - ic.size) * 0.5
	if demo:
		game.lbl(box, "DEMONSTRAÇÃO", 18, Vector2(0, 326), Color(0.92, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 1600)
	else:
		game.ctl.dicas(box, [["extra", "ver como se faz"], ["pausa", "pausa  (%d de %d concluídos)" % [done.count(true), lista.size()]]], 330).fundo = true
