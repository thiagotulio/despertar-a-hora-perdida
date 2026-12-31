class_name Tutorial
extends RefCounted
## Tutorial jogavel (Modo.TUTORIAL): uma regra por licao. O boneco colabora; a licao passa quando o jogador faz.
## botoes: icones mostrados, com o texto entre eles. meta: quantas vezes. boneco: parado, defende, bate ou agarra.

const LIST := [
	{"id": "andar", "nome": "Andar e avançar", "texto": "Ande para os dois lados. Depois dê dois toques para a frente: isso é um avanço.", "botoes": ["left", "right", "dash"], "meta": 3, "boneco": "parado"},
	{"id": "combo", "nome": "Seu primeiro combo", "texto": "Três golpes fracos seguidos e um forte no fim. Aperte o próximo quando o golpe acertar.", "botoes": ["light", "light", "light", "heavy"], "meta": 1, "boneco": "parado"},
	{"id": "defesa", "nome": "Defender", "texto": "Segure a defesa quando o rival bater. O golpe sai quando a barra enche.", "botoes": ["down"], "meta": 2, "boneco": "bate"},
	{"id": "perfeita", "nome": "Hora Perdida", "texto": "Agora não segure: aperte a defesa bem no fim da barra. O rival fica parado no tempo.", "botoes": ["down"], "meta": 1, "boneco": "bate"},
	{"id": "agarra", "nome": "Agarrar", "texto": "Ele só defende. Chegue bem perto e agarre: o agarrão passa pela defesa.", "botoes": ["throw"], "meta": 1, "boneco": "defende"},
	{"id": "ar", "nome": "Combo no ar", "texto": "O forte joga para cima. Pule logo depois e bata no ar: fraco, fraco, forte.", "botoes": ["heavy", "up", "light", "light", "heavy"], "meta": 1, "boneco": "parado"},
	{"id": "rola", "nome": "Levantar rolando", "texto": "Desta vez, deixe o rival derrubar você. No chão, segure um dos lados para sair rolando.", "botoes": ["left", "right"], "meta": 1, "boneco": "agarra"},
	{"id": "desperta", "nome": "Despertar", "texto": "Com pouca vida, uma vez por luta, você pode virar o jogo: segure a defesa e aperte a suprema.", "botoes": ["desperta"], "meta": 1, "boneco": "parado"},
]
const TEMPO := 1.7   # segundos de aviso ate o golpe do boneco encostar

var game: Jogo
var lista: Array       # as licoes desta parte (TutorialAvancado troca)
var largura := 700.0   # da janela da licao
var idx := 0
var feito := 0
var partes := {}       # licao de andar: o que ja foi feito
var won_t := -1.0
var fim := false
var ritmo := 0.0
var antes := {}        # contadores do main no comeco da licao
var estado := ""       # estado do heroi no quadro anterior
var box: Control
var barra: ColorRect
var conta: Label


func _init(g) -> void:
	game = g
	lista = _licoes()
	comeca(0)
	game.ctl.mudou_aparelho.connect(_outro_aparelho)


func _licoes() -> Array:
	return LIST


## A defesa do boneco pode quebrar nesta licao? (regras._desgasta)
func quebravel() -> bool:
	return false


func _outro_aparelho() -> void:
	if is_instance_valid(box) and not box.is_queued_for_deletion():
		draw()


func comeca(i: int) -> void:
	idx = i
	feito = 0
	partes = {}
	won_t = -1.0
	ritmo = 0.0
	antes = {"p": game.perfects, "t": game.throws, "d": game.despertares}
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	for f in [a, b]:
		f.vel = Vector3.ZERO
		f.hp = f.max_hp
		f.buffer = ""
		f.desperto_t = 0.0
		if game.round_state == "fight":
			f.set_state(Estado.IDLE)
	var perto: bool = lista[idx].id != "andar"
	a.position = Vector3(-0.5 if perto else -2.0, 0, 0)
	b.position = Vector3(0.5 if perto else 2.0, 0, 0)
	a.facing = 1
	b.facing = -1
	draw()


## O que o boneco faz neste quadro.
func boneco(dt: float) -> Dictionary:
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	var modo: String = lista[idx].boneco
	if won_t >= 0.0 or fim:
		return {}
	if modo == "defende":
		return {"block": true, "late": true}
	if modo == "parado":
		return {}
	var dx := a.position.x - b.position.x
	if not b.can_act() or a.state in [Estado.DOWN, Estado.GETUP, Estado.LAUNCHED, Estado.HITSTUN, Estado.HELD]:
		ritmo = 0.0
		return {}
	if absf(dx) > 1.05:
		ritmo = minf(ritmo, TEMPO * 0.5)
		return {"x": signf(dx) * 0.6}
	var golpe := "heavy" if modo == "bate" else "throw"
	ritmo += dt
	if ritmo >= TEMPO - float(b.moves[golpe].startup):
		return {golpe: true}
	return {}


## Chamado a cada golpe do jogador que acerta.
func on_hit(n: String, combo: int) -> void:
	if won_t >= 0.0 or fim:
		return
	match lista[idx].id:
		"combo":
			if n == "heavy" and combo >= 4:
				_mais()
		"ar":
			if n == "air3" and combo >= 3:
				_mais()


func _mais() -> void:
	feito += 1
	game.sfx("meter_full", -6.0, 0.0)
	if feito >= int(lista[idx].meta):
		won_t = 0.0
		game.announce("MUITO BEM!", game.fighters[0].data.color.lerp(Color.WHITE, 0.3), 668.0, 0.8)
	draw()


func pula() -> void:
	if fim or won_t >= 0.0:
		return
	game.sfx("menu_move", -6.0)
	_proxima()


func _proxima() -> void:
	if idx + 1 < lista.size():
		comeca(idx + 1)
		return
	fim = true
	if is_instance_valid(box):
		box.queue_free()
	_concluiu()
	game.round_state = "over"  # a ultima licao pode acabar no meio de um K.O.: a camera lenta nao segue para o menu
	Engine.time_scale = game.base_speed
	game.abre(TelaTutorialFim.new(), "results")


func _concluiu() -> void:
	TutorialAvancado.anota(game, "basico")
	game.conq.marca("tutorial")


func tick(dt: float) -> void:
	if fim:
		return
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	if won_t >= 0.0:
		won_t += dt
		if won_t > 1.6 and a.can_act() and b.can_act() or won_t > 4.0:
			_proxima()
		return
	var id: String = lista[idx].id
	if b.state == Estado.ATTACK and b.move_name in ["heavy", "throw"]:
		ritmo += dt
	if is_instance_valid(barra):
		var p := clampf(ritmo / TEMPO, 0.0, 1.0)
		barra.size.x = 396.0 * p
		barra.color = Color(1.0, 0.82, 0.3) if p > 0.9 else Color(1.0, 0.35, 0.3)
	match id:
		"andar":
			if a.state == Estado.WALK:
				var k := "f" if a.vel.x * a.facing > 0.0 else "t"
				partes[k] = partes.get(k, 0.0) + dt
				if partes[k] >= 0.35 and not partes.has(k + "ok"):
					partes[k + "ok"] = true
					_mais()
			elif a.state == Estado.DASH and not partes.has("dash"):
				partes["dash"] = true
				_mais()
		"defesa":
			if a.state == Estado.BLOCKSTUN and estado != Estado.BLOCKSTUN or game.perfects > antes.p:
				antes.p = game.perfects
				_mais()
		"perfeita":
			if game.perfects > antes.p:
				_mais()
		"agarra":
			if game.throws > antes.t:
				_mais()
		"rola":
			if a.state == Estado.GETUP and a.rola != 0:
				_mais()
		"desperta":
			a.hp = minf(a.hp, a.max_hp * 0.3)
			if game.despertares > antes.d:
				_mais()
	estado = a.state
	if a.can_act() and b.can_act():
		_recentra(a, b)


## Ninguem fica preso no canto.
func _recentra(a: Fighter, b: Fighter) -> void:
	if absf(a.position.x) > 8.0 or absf(b.position.x) > 8.0:
		a.position.x = -0.9
		b.position.x = 0.9
		a.face_opp()
		b.face_opp()


func draw() -> void:
	if is_instance_valid(box):
		box.queue_free()
	box = Control.new()
	game.hud.add_child(box)
	var d: Dictionary = lista[idx]
	var col: Color = game.fighters[0].data.color
	game.sys_window(box, "[ LIÇÃO %d/%d ]  %s" % [idx + 1, lista.size(), d.nome], d.texto, Vector2(800.0 - largura * 0.5, 122), largura, col)
	var ok := won_t >= 0.0
	var x := 0.0
	var linha := Control.new()
	box.add_child(linha)
	for i in d.botoes.size():
		var ic: ControleIcone = game.ctl.icone(linha, d.botoes[i], Vector2(x, 0), 42.0)
		x += ic.size.x + 22.0
	if d.meta > 1 or ok:
		conta = game.lbl(linha, "FEITO!" if ok else "%d de %d" % [feito, d.meta], 26, Vector2(x + 6, 6), HudLuta.OURO if ok else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		x += 112.0
	x -= 22.0
	MenuPecas.retangulo(linha, Rect2(-20, -8, x + 40, 58), Color(HudLuta.TINTA, 0.8)).show_behind_parent = true
	linha.move_child(linha.get_child(-1), 0)
	linha.position = Vector2(800.0 - x * 0.5, 268)
	barra = null
	if (d.boneco in ["bate", "agarra"] or d.get("barra", false)) and not ok:
		MenuPecas.retangulo(box, Rect2(598, 326, 404, 18), Color(HudLuta.TINTA, 0.9))
		barra = ColorRect.new()
		barra.position = Vector2(602, 330)
		barra.size = Vector2(0, 10)
		box.add_child(barra)
	game.ctl.dicas(box, [["extra", "pula a lição"], ["pausa", "pausa"]], 790)
