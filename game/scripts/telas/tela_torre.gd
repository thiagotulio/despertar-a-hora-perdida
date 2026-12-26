class_name TelaTorre
extends Tela
## Entre os andares da Torre: escolher uma bencao depois de vencer, ou ver ate onde chegou depois de cair.

const AMARELO := Color(1.0, 0.85, 0.35)
var ganhou: bool
var curou: float
var ofertas: Array = []
var idx := 0
var cartas: Array = []
var bts: Array = []
var clique := -1
var perg: MenuPecas.Pergunta
var trava := 0.6   # quem ainda esta batendo nao escolhe sem querer


func _init(g := true, c := 0.0) -> void:
	super()
	ganhou = g
	curou = c


func abrir() -> void:
	var t: Torre = m.torre
	var h: Dictionary = Roster.LIST[m.sel[0]]
	var venc: int = t.andar if ganhou else t.andar - 1
	var rk := Torre.rank(venc)
	MenuPecas.fundo(raiz, Roster.STAGES[m.stage_idx].id, h.color, false, 0.34)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	if ganhou:
		_vitoria(palco, t, h, rk)
	else:
		_queda(palco, t, h, rk, venc)


func _selo(palco: Control, rk: Array, pos: Vector2, tam: float) -> void:
	var p := MenuPecas.painel(palco, Rect2(pos, Vector2(tam, tam)), rk[2], 0.95)
	m.lbl(p, "RANK", int(tam * 0.15), Vector2(0, tam * 0.06), rk[2], HORIZONTAL_ALIGNMENT_CENTER, tam, true)
	m.lbl(p, rk[1], int(tam * (0.55 if rk[1].length() == 1 else 0.45)), Vector2(0, tam * 0.2), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, tam, true)


func _vitoria(palco: Control, t: Torre, h: Dictionary, rk: Array) -> void:
	_selo(palco, rk, Vector2(70, 34), 130)
	m.lbl(palco, "ANDAR %d VENCIDO" % t.andar, 56, Vector2(228, 34), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var novo: bool = t.andar > t.recorde_antes
	m.lbl(palco, "Novo recorde de %s!" % h.name if novo else "Recorde de %s: andar %d" % [h.name, t.recorde_antes], 26, Vector2(230, 116), AMARELO if novo else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	# vida
	m.lbl(palco, "Vida %d%%" % roundi(t.vida * 100.0) + ("   (+%d%% de descanso)" % roundi(curou * 100.0) if curou > 0.005 else ""), 24, Vector2(1020, 52), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 510, true)
	MenuPecas.barra(palco, Rect2(1090, 94, 440, 18), t.vida, Color(0.4, 1.0, 0.6))
	m.lbl(palco, "ESCOLHA UMA BÊNÇÃO", 34, Vector2(0, 186), m.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	ofertas = t.ofertas()
	var w := 440.0
	for i in ofertas.size():
		cartas.append(_carta(palco, i, Vector2(800 - (ofertas.size() * (w + 30) - 30) * 0.5 + i * (w + 30), 246), w))
	_bencaos(palco, t, 596)
	var prox := t.andar + 1
	var aviso := "Próximo: andar %d" % prox
	if prox % 5 == 0:
		aviso += "  •  UM GUARDIÃO ESPERA"
	else:
		aviso += "  •  guardião no andar %d" % (ceili(prox / 5.0) * 5)
	m.lbl(palco, aviso, 28, Vector2(0, 776), Color(1.0, 0.5, 0.4) if prox % 5 == 0 else MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "pega e sobe"], ["back", "desiste"]], 838)
	_marca()


func _carta(palco: Control, i: int, pos: Vector2, w: float) -> Control:
	var d := Torre.dados(ofertas[i])
	var cor: Color = d[5]
	var nv: int = m.torre.n(0, d[0])
	var no := Control.new()
	no.position = pos
	no.size = Vector2(w, 320)
	palco.add_child(no)
	no.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
			_vai(i)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clique = i)
	no.set_meta("painel", MenuPecas.painel(no, Rect2(0, 0, w, 320), cor, 0.95))
	var ic := BencaoIcone.new()
	ic.id = d[0]
	ic.cor = cor
	ic.position = Vector2(w * 0.5, 76)
	no.add_child(ic)
	m.lbl(no, d[1], 34, Vector2(0, 138), cor.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, w, true)
	m.lbl(no, d[2], 25, Vector2(30, 190), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, w - 60)
	if d[3] > 1:  # niveis: cheios os que ja tem, piscando o que ganha
		var x0: float = w * 0.5 - d[3] * 30 * 0.5
		for k in d[3]:
			MenuPecas.retangulo(no, Rect2(x0 + k * 30 + 3, 286, 24, 8), cor if k < nv else cor.lerp(Color.WHITE, 0.7) if k == nv else Color(1, 1, 1, 0.15))
	return no


## Fileira das bencaos ja pegas.
func _bencaos(palco: Control, t: Torre, y: float) -> void:
	var ids: Array = t.b[0].keys()
	m.lbl(palco, "Suas bênçãos" if not ids.is_empty() else "Você ainda não tem bênçãos.", 22, Vector2(0, y), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var g := minf(130.0, 1400.0 / maxf(1.0, ids.size()))
	for i in ids.size():
		var d := Torre.dados(ids[i])
		var x := 800.0 + (i - (ids.size() - 1) * 0.5) * g
		var ic := BencaoIcone.new()
		ic.id = ids[i]
		ic.cor = d[5]
		ic.scale = Vector2(0.6, 0.6)
		ic.position = Vector2(x, y + 66)
		palco.add_child(ic)
		m.lbl(palco, "nível %d" % t.b[0][ids[i]] if d[3] > 1 else "pronta", 19, Vector2(x - 60, y + 98), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120, true)


func _queda(palco: Control, t: Torre, h: Dictionary, rk: Array, venc: int) -> void:
	var a: TextureRect = m._art(palco, h.id, m.zoom_ate(h.id, 720.0), false, m.cor[0])
	a.position = Vector2(330 - a.size.x * 0.5, 808 - a.size.y)
	a.modulate = Color(0.45, 0.48, 0.62)
	m.lbl(palco, "A TORRE VENCEU", 60, Vector2(680, 40), Color(1.0, 0.45, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var riv: Dictionary = Roster.LIST[m.sel[1]]
	m.lbl(palco, "%s parou você no andar %d." % [riv.name, t.andar], 28, Vector2(682, 126), MenuPecas.TEXTO)
	_selo(palco, rk, Vector2(680, 190), 210)
	var novo := venc > t.recorde_antes
	var linhas := [["Andares vencidos", str(venc)], ["Recorde com %s" % h.name, str(maxi(venc, t.recorde_antes)) + ("  NOVO!" if novo else "")],
		["Dano causado", str(roundi(t.dano))], ["Maior combo", "%d golpes" % t.combo]]
	for i in linhas.size():
		m.lbl(palco, linhas[i][0], 26, Vector2(930, 196 + i * 50), MenuPecas.FRACO)
		m.lbl(palco, linhas[i][1], 28, Vector2(930, 194 + i * 50), AMARELO if i == 1 and novo else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 600, true)
	var c := Control.new()  # as bencaos ficam centradas em 800: encolhe para a metade direita
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(c)
	c.scale = Vector2(0.62, 0.62)
	c.position = Vector2(609, 60)
	_bencaos(c, t, 610)
	for i in 3:
		var bt := MenuPecas.botao(palco, m, ["Subir de novo", "Trocar lutador", "Menu principal"][i], Rect2(680, 590 + i * 62, 620, 56), 32)
		bt.apontou.connect(_vai.bind(i))
		bt.clicou.connect(func() -> void: clique = i)
		bts.append(bt)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"]], 838)
	_marca()


func _marca() -> void:
	for i in cartas.size():
		var on := i == idx
		cartas[i].modulate = Color.WHITE if on else Color(0.56, 0.6, 0.68)
		var p: MenuPecas.Painel = cartas[i].get_meta("painel")
		p.forte = on
		p.queue_redraw()
	for i in bts.size():
		bts[i].escolhido = i == idx


func _vai(i: int) -> void:
	if i == idx or perg:
		return
	idx = i
	m.sfx("menu_move", -6.0)
	_marca()


func tick(delta: float) -> void:
	trava -= MenuPecas.dt(delta)
	var n: Dictionary = m.ctl.nav()
	if perg:
		var r := perg.tick(n)
		clique = -1
		if r == 1:
			m.go_select()
		elif r == 0:
			perg.fecha()
			perg = null
		return
	for i in cartas.size():
		cartas[i].position.y = lerpf(cartas[i].position.y, 238.0 if i == idx else 254.0, minf(1.0, MenuPecas.dt(delta) * 16.0))
	var total := cartas.size() if ganhou else bts.size()
	var d: int = n.dir.x if ganhou else n.dir.y
	if d != 0:
		_vai(posmod(idx + d, total))
	elif trava > 0.0:
		clique = -1
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		clique = -1
		_entra()
	elif n.back:
		if ganhou:
			perg = MenuPecas.pergunta(raiz, m, "DESCER DA TORRE?", "A subida termina aqui. O recorde fica guardado.", "Descer", "Não")
		else:
			m.go_select()


func _entra() -> void:
	m.sfx("system")
	if ganhou:
		m.torre.pega(ofertas[idx])
		m.sobe_torre()
	elif idx == 0:
		m.comeca_torre()
	elif idx == 1:
		m.go_select()
	else:
		m.go_mode()


## Simbolo de cada bencao, desenhado por codigo. Centro em (0, 0), raio 46.
class BencaoIcone extends Control:
	var id := ""
	var cor := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _pol(pts: Array, c := Color.WHITE) -> void:
		var l := PackedVector2Array()
		for p in pts:
			l.append(Vector2(p[0], p[1]))
		draw_colored_polygon(l, c)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 50, Color(cor, 0.16), true, -1.0, true)
		draw_circle(Vector2.ZERO, 46, Color(0.03, 0.05, 0.1), true, -1.0, true)
		draw_circle(Vector2.ZERO, 46, cor, false, 3.5, true)
		var c := cor.lerp(Color.WHITE, 0.35)
		match id:
			"forca":  # espada
				_pol([[-4, 10], [-4, -26], [0, -34], [4, -26], [4, 10]], c)
				_pol([[-15, 10], [15, 10], [15, 16], [-15, 16]], c)
				_pol([[-3, 16], [3, 16], [3, 30], [-3, 30]], c)
			"vida", "cura":  # coracao ou cruz
				if id == "cura":
					_pol([[-8, -26], [8, -26], [8, 26], [-8, 26]], c)
					_pol([[-26, -8], [26, -8], [26, 8], [-26, 8]], c)
				else:
					draw_circle(Vector2(-11, -8), 13, c, true, -1.0, true)
					draw_circle(Vector2(11, -8), 13, c, true, -1.0, true)
					_pol([[-23, -3], [23, -3], [0, 28]], c)
			"casca", "espinho":  # escudo
				_pol([[-22, -24], [22, -24], [22, 2], [0, 28], [-22, 2]], c)
				if id == "espinho":
					for x in [-14, 0, 14]:
						_pol([[x - 6, -12], [x + 6, -12], [x, 8]], Color(0.03, 0.05, 0.1))
			"sede":  # gota
				_pol([[0, -30], [15, 2], [-15, 2]], c)
				draw_circle(Vector2(0, 9), 17, c, true, -1.0, true)
			"pressa":  # setas
				for x in [-20, -2, 16]:
					_pol([[x - 8, -18], [x - 1, -18], [x + 11, 0], [x - 1, 18], [x - 8, 18], [x + 3, 0]], c)
			"mana":  # cristal
				_pol([[0, -31], [17, -8], [0, 31], [-17, -8]], c)
				_pol([[0, -31], [6, -8], [0, 31], [-6, -8]], cor.darkened(0.35))
			"sorte":  # olho
				var l := PackedVector2Array()
				for i in 25:
					l.append(Vector2(-30 + i * 2.5, -sin(i / 24.0 * PI) * 19.0))
				for i in range(23, 0, -1):
					l.append(Vector2(-30 + i * 2.5, sin(i / 24.0 * PI) * 19.0))
				draw_colored_polygon(l, c)
				draw_circle(Vector2.ZERO, 11, Color(0.03, 0.05, 0.1), true, -1.0, true)
				draw_circle(Vector2.ZERO, 4, c, true, -1.0, true)
			"furia":  # relogio no fim
				draw_circle(Vector2.ZERO, 27, c, false, 6.0, true)
				draw_line(Vector2.ZERO, Vector2(0, -20), c, 5.0, true)
				draw_line(Vector2.ZERO, Vector2(-11, -10), c, 5.0, true)
			"suprema", "fenix":  # estrela, ou chama
				if id == "suprema":
					var l := PackedVector2Array()
					for i in 10:
						l.append(Vector2.from_angle(-PI / 2 + i * PI / 5) * (31.0 if i % 2 == 0 else 13.0))
					draw_colored_polygon(l, c)
				else:
					_pol([[0, -33], [10, -12], [18, -16], [21, 8], [12, 26], [-12, 26], [-21, 8], [-14, -10], [-6, -4]], c)
					_pol([[1, -4], [9, 12], [5, 22], [-6, 22], [-9, 12]], cor.darkened(0.45))
