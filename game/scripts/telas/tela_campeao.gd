class_name TelaCampeao
extends Tela
## Fim do torneio: a cerimonia de quem venceu, ou a queda do ultimo jogador (tor.pendente) com nova chance.

const OURO := Color(1.0, 0.85, 0.35)
var tor: Torneio
var idx := 0
var ops: Array = []
var bts: Array = []
var clique := -1
var trava := 0.8
var sobe: Array = []  # [no, y final, atraso]: o podio entra de baixo
var t := 0.0


func abrir() -> void:
	tor = m.torneio
	m.hud.visible = false
	m.overlay.visible = false
	var caiu := not tor.pendente.is_empty()
	var v: int = tor.pendente[2] if caiu else tor.campeao()
	var d := tor.dados(v)
	MenuPecas.fundo(raiz, "belfry", d.color, false, 0.3 if caiu else 0.55)
	if not caiu:
		var c := Confete.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.cor = d.color
		raiz.add_child(c)
	MenuPecas.rodape(raiz, d.color)
	var palco := MenuPecas.palco(raiz)
	if caiu:
		_queda(palco, v, d)
	else:
		_vitoria(palco, v, d)
	for i in ops.size():
		var bt := MenuPecas.botao(palco, m, ops[i][0], Rect2(880, 812 - ops.size() * 58 + i * 58, 620, 53), 30)
		bt.apontou.connect(_vai.bind(i))
		bt.clicou.connect(func() -> void: clique = i)
		bt.escolhido = i == 0
		bts.append(bt)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "seleção"]], 838)


func fechar() -> void:
	m.hud.visible = true
	m.overlay.visible = true


func _nome(palco: Control, s: String, tam: int, pos: Vector2, cor: Color, larg: float) -> void:
	while m.font_bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
		tam -= 1
	m.lbl(palco, s, tam, pos, cor, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)


## Lutas de quem esta em destaque: fase, retrato do rival e placar.
func _caminho(palco: Control, l: Array, y: float) -> void:
	MenuPecas.painel(palco, Rect2(880, y, 640, l.size() * 62.0 + 20.0), m.CYAN, 0.9, false)
	for i in l.size():
		var q: Array = l[i]
		var r := tor.dados(q[1])
		var yy := y + 12.0 + i * 62.0
		m.lbl(palco, Torneio.FASES[q[0]], 24, Vector2(904, yy + 13), MenuPecas.FRACO)
		m._face(palco, r.id, Vector2(1112, yy + 1), 56.0, true, tor.roupa[q[1]])
		m.lbl(palco, r.name, 25, Vector2(1182, yy + 12), r.color.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(palco, "%d – %d" % [q[2], q[3]], 28, Vector2(1396, yy + 9), OURO if q[2] > q[3] else Color(1.0, 0.45, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, 100, true)


func _vitoria(palco: Control, v: int, d: Dictionary) -> void:
	var w: int = tor.dono[v]
	# podio: segundo a esquerda, terceiro (quem caiu na semifinal para o campeao) a direita
	var c := tor.caminho(v)
	var ordem := [[c[2][1], 2, 158.0, 662.0, 300.0], [c[1][1], 3, 702.0, 706.0, 300.0], [v, 1, 430.0, 598.0, 480.0]]
	for o in ordem:
		var x: Dictionary = tor.dados(o[0])
		var tom: Color = [OURO, Color(0.78, 0.86, 0.95), Color(0.9, 0.58, 0.36)][o[1] - 1]
		var no := Control.new()
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
		palco.add_child(no)
		var a: TextureRect = m._art(no, x.id, m.zoom_ate(x.id, o[4]), o[1] == 3, tor.roupa[o[0]])
		a.position = Vector2(roundf(o[2] - a.size.x * 0.5), o[3] + 10 - a.size.y)
		if o[1] > 1:
			a.modulate = Color(0.72, 0.75, 0.86)
		var dg := Degrau.new()
		dg.position = Vector2(o[2] - 135, o[3])
		dg.size = Vector2(270, 828 - o[3])
		dg.cor = tom
		dg.lugar = o[1]
		dg.fonte = m.font_bold
		dg.nome = x.name
		no.add_child(dg)
		no.position.y = 700.0
		sobe.append([no, 0.0, {2: 0.25, 3: 0.0, 1: 0.55}[o[1]]])
	var tr := Trofeu.new()
	tr.position = Vector2(1420, 142)
	tr.cor = d.color
	palco.add_child(tr)
	m.lbl(palco, "TORNEIO VENCIDO" if w >= 0 else "FIM DO TORNEIO", 32, Vector2(880, 26), OURO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	_nome(palco, d.name, 60, Vector2(880, 66), Color.WHITE, 420)
	var quem: String = "CPU" if w < 0 else "Jogador %d" % (w + 1) if tor.n == 2 else d.title
	m.lbl(palco, quem, 27, Vector2(882, 146), d.color.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "“%s”" % Roster.VITORIA[d.id], 28, Vector2(880, 252), d.color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 640)
	_caminho(palco, c, 372)
	if w >= 0:
		m.lbl(palco, "%s com %s   •   %s ao todo" % [Torneio.conta(Torneio.titulos(m, d.id)), d.name, Torneio.total(m)], 26, Vector2(882, 592), OURO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	ops = [["Novo torneio", m.go_select], ["Menu principal", m.go_mode]]


func _queda(palco: Control, v: int, d: Dictionary) -> void:
	var riv := tor.dados(tor.pendente[0])
	var a: TextureRect = m._art(palco, d.id, m.zoom_ate(d.id, 720.0), false, tor.roupa[v])
	a.position = Vector2(roundf(430 - a.size.x * 0.5), 812 - a.size.y)
	a.modulate = Color(0.45, 0.48, 0.62)
	m.lbl(palco, "FORA DO TORNEIO", 54, Vector2(880, 34), Color(1.0, 0.45, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "%s%s parou você %s." % ["Jogador %d: " % (tor.dono[v] + 1) if tor.n == 2 else "", riv.name, Torneio.NA[tor.fase]], 28, Vector2(882, 112), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 640)
	m.lbl(palco, "“%s”" % Roster.VITORIA[riv.id], 26, Vector2(880, 192), riv.color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 640)
	var r: Array = tor.pendente[1]
	var c := tor.caminho(v)
	c.append([tor.fase, tor.pendente[0], r.min(), r.max()])
	_caminho(palco, c, 306)
	ops = [["Tentar a luta de novo", tor.lutar], ["Novo torneio", m.go_select], ["Ver quem leva a taça", tor.segue_sem_gente], ["Menu principal", m.go_mode]]


func _vai(i: int) -> void:
	if i == idx:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(delta: float) -> void:
	var d := MenuPecas.dt(delta)
	trava -= d
	t += d
	for s in sobe:
		s[0].position.y = roundf(700.0 * pow(1.0 - clampf((t - s[2]) / 0.55, 0.0, 1.0), 3.0))
	var n: Dictionary = m.ctl.nav()
	if n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, ops.size()))
	elif trava > 0.0:
		clique = -1
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		m.sfx("menu_ok")
		ops[idx][1].call()
	elif n.back:
		m.sfx("menu_ok")
		m.go_select()


## Degrau do podio.
class Degrau extends Control:
	var cor := Color.WHITE
	var lugar := 1
	var nome := ""
	var fonte: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([cor.darkened(0.62), cor.darkened(0.75), Color(0.02, 0.03, 0.07), Color(0.03, 0.05, 0.1)]))
		draw_colored_polygon(PackedVector2Array([Vector2(14, -14), Vector2(w - 14, -14), Vector2(w, 0), Vector2(0, 0)]), cor.darkened(0.3))
		draw_rect(Rect2(0, 0, w, 5), cor)
		draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(0, h)]), Color(cor, 0.5), 2.0)
		draw_polyline(PackedVector2Array([Vector2(w, 0), Vector2(w, h)]), Color(cor, 0.5), 2.0)
		var tam := 24
		while fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > w - 24:
			tam -= 1
		draw_string(fonte, Vector2(0, 38), nome, HORIZONTAL_ALIGNMENT_CENTER, w, tam, Color.WHITE)
		var alt := int(minf(h - 52.0, 110.0))
		draw_string(fonte, Vector2(0, 46 + alt * 0.82), "%dº" % lugar, HORIZONTAL_ALIGNMENT_CENTER, w, alt, cor)


## Papel picado, sempre igual a si mesmo: a posicao sai do tempo.
class Confete extends Control:
	var cor := Color.WHITE
	var t := 0.0

	func _process(delta: float) -> void:
		t += MenuPecas.dt(delta)
		queue_redraw()

	func _draw() -> void:
		for i in 90:
			var a := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
			var b := fposmod(sin(i * 78.233) * 12543.123, 1.0)
			var y := fposmod(b * 1.2 + t * (0.07 + a * 0.09), 1.2) - 0.1
			var p := Vector2(fposmod(a * 7.0 + sin(t * 0.8 + i) * 0.015, 1.0) * size.x, y * size.y)
			var g := t * (1.5 + b * 3.0) + i
			var e := Vector2(5.0 + a * 5.0, (4.0 + b * 4.0) * cos(g))
			var u := Vector2.from_angle(g * 0.4)
			var c: Color = [cor, Color(1.0, 0.85, 0.35), Color.WHITE, cor.lerp(Color.WHITE, 0.5)][i % 4]
			if absf(e.y) > 0.6:
				draw_colored_polygon(PackedVector2Array([p + u * e.x + u.orthogonal() * e.y, p + u * e.x - u.orthogonal() * e.y, p - u * e.x - u.orthogonal() * e.y, p - u * e.x + u.orthogonal() * e.y]), Color(c, 0.85))
