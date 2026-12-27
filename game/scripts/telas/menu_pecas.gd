class_name MenuPecas
extends RefCounted
## Pecas comuns dos menus, no estilo das janelas do SISTEMA. Uso:
##   var palco := MenuPecas.palco(raiz)                    # 1600x900 sempre no centro da tela
##   var fundo := MenuPecas.fundo(raiz, "rooftop", m.CYAN)  # antes do palco, para ficar atras
##   MenuPecas.painel(palco, Rect2(...), m.CYAN)
##   var b := MenuPecas.botao(palco, m, "TREINO", Rect2(...))
##   b.escolhido = true;  b.apontou.connect(...)  b.clicou.connect(...)
##   MenuPecas.secao(palco, m, "VÍDEO", Rect2(...))

const TINTA := Color(0.012, 0.03, 0.075)
const TEXTO := Color(0.9, 0.95, 1.0)
const FRACO := Color(0.66, 0.77, 0.88)


## Area de 1600x900 centralizada: serve de base para 16:9, 16:10 e ultrawide.
static func palco(raiz: Control) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -800
	c.offset_right = 800
	c.offset_top = -450
	c.offset_bottom = 450
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(c)
	return c


## Pintura de arena em tela cheia. faixa = lado esquerdo escuro para uma lista.
static func fundo(raiz: Control, arena: String, cor: Color, faixa := true, luz := 0.8) -> Fundo:
	var f := Fundo.new()
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(f)
	f.prepara(arena, cor, faixa, luz)
	return f


## Faixa escura de ponta a ponta para a linha de dicas (texto em y = 838 no palco).
static func rodape(raiz: Control, cor: Color) -> void:
	var c := ColorRect.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.anchor_top = 0.5
	c.offset_top = 380
	c.color = Color(TINTA, 0.9)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(c)
	var l := ColorRect.new()
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_bottom = 2
	l.color = Color(cor, 0.35)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)


## Janela do SISTEMA: cantos cortados e cantoneiras acesas.
static func painel(pai: Control, r: Rect2, cor: Color, alfa := 0.9, forte := true) -> Painel:
	var p := Painel.new()
	p.position = r.position
	p.size = r.size
	p.cor = cor
	p.alfa = alfa
	p.forte = forte
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(p)
	return p


static func botao(pai: Control, m: Node, texto: String, r: Rect2, tam := 34, meio := false) -> Botao:
	var b := Botao.new()
	b.position = r.position
	b.size = r.size
	b.texto = texto
	b.tam = tam
	b.meio = meio
	b.fonte = m.font_bold
	b.cor = m.CYAN
	pai.add_child(b)
	return b


## Cabecalho de secao: nome e uma linha que vai ate o fim do espaco.
static func secao(pai: Control, m: Node, texto: String, r: Rect2, cor := FRACO) -> void:
	var l: Label = m.lbl(pai, texto, 22, r.position, cor, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var w: float = l.get_minimum_size().x + 16.0
	retangulo(pai, Rect2(r.position + Vector2(w, 16), Vector2(maxf(0.0, r.size.x - w), 2)), Color(cor, 0.35))


static func retangulo(pai: Control, r: Rect2, cor: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = cor
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(c)
	return c


## Barra de medida, frac de 0 a 1.
static func barra(pai: Control, r: Rect2, frac: float, cor: Color) -> void:
	retangulo(pai, r, Color(cor.lerp(Color.WHITE, 0.3), 0.18))
	retangulo(pai, Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), cor)


## Pergunta de sim ou nao por cima da tela. Chame tick(nav) enquanto existir: -1 aberta, 0 nao, 1 sim.
static func pergunta(raiz: Control, m: Node, titulo: String, corpo: String, sim: String, nao: String) -> Pergunta:
	var q := Pergunta.new()
	q.abre(raiz, m, titulo, corpo, sim, nao)
	return q


## Tempo real: os menus nao ficam lentos se a luta pausou em camera lenta.
static func dt(delta: float) -> float:
	return delta / maxf(Engine.time_scale, 0.05)


# ------------------------------------------------------------------ classes

class Fundo extends ColorRect:
	var mat := ShaderMaterial.new()
	var atual := ""
	var prox := ""
	var espera := 0.0
	var mist := 1.0
	var cor_alvo := Color.WHITE
	var cor_agora := Color.WHITE

	func prepara(arena: String, c: Color, faixa: bool, luz: float) -> void:
		mat.shader = load("res://shaders/menu_fundo.gdshader")
		material = mat
		atual = arena
		cor_alvo = c
		cor_agora = c
		mat.set_shader_parameter("tex_a", _tex(arena))
		mat.set_shader_parameter("tex_b", _tex(arena))
		mat.set_shader_parameter("faixa", 1.0 if faixa else 0.0)
		mat.set_shader_parameter("luz", luz)
		mat.set_shader_parameter("mistura", 1.0)
		_cor()
		resized.connect(_tam)
		_tam()

	## A pintura so troca quando a escolha descansa um instante: passar rapido pela lista nao pisca.
	func troca(arena: String, c: Color) -> void:
		cor_alvo = c
		prox = arena
		espera = 0.12

	func _process(delta: float) -> void:
		var d := MenuPecas.dt(delta)
		if cor_agora != cor_alvo:
			cor_agora = cor_agora.lerp(cor_alvo, minf(1.0, d * 9.0))
			_cor()
		if mist < 1.0:
			mist = minf(1.0, mist + d * 2.6)
			mat.set_shader_parameter("mistura", mist)
		elif prox != "":
			espera -= d
			if espera <= 0.0:
				if prox != atual:
					mat.set_shader_parameter("tex_a", _tex(atual))
					mat.set_shader_parameter("tex_b", _tex(prox))
					atual = prox
					mist = 0.0
					mat.set_shader_parameter("mistura", 0.0)
				prox = ""

	func _tex(id: String) -> Texture2D:
		return load("res://assets/stages/%s.png" % id)

	func _cor() -> void:
		mat.set_shader_parameter("cor", Vector3(cor_agora.r, cor_agora.g, cor_agora.b))

	func _tam() -> void:
		mat.set_shader_parameter("tela", size)


class Painel extends Control:
	var cor := Color.CYAN:
		set(v):
			cor = v
			queue_redraw()
	var alfa := 0.9
	var forte := true
	const CORTE := 16.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([Vector2(CORTE, 0), Vector2(w, 0), Vector2(w, h - CORTE), Vector2(w - CORTE, h), Vector2(0, h), Vector2(0, CORTE)])
		draw_colored_polygon(pts, Color(MenuPecas.TINTA, alfa))
		pts.append(pts[0])
		if forte:
			draw_polyline(pts, Color(cor, 0.12), 12.0, true)
		draw_polyline(pts, Color(cor, 0.75 if forte else 0.35), 2.0, true)
		if forte:  # cantoneiras
			draw_polyline(PackedVector2Array([Vector2(w - 46, 0), Vector2(w, 0), Vector2(w, 46)]), cor, 5.0)
			draw_polyline(PackedVector2Array([Vector2(0, h - 46), Vector2(0, h), Vector2(46, h)]), cor, 5.0)


class Botao extends Control:
	signal apontou  # o mouse passou por cima
	signal clicou
	var texto := ""
	var detalhe := ""   # texto pequeno a direita
	var tam := 34
	var meio := false   # texto centralizado
	var fonte: Font
	var cor := Color.CYAN
	var apagado := Color(0.86, 0.92, 1.0)
	var t := 0.0        # quanto do realce ja entrou
	var escolhido := false:
		set(v):
			if v and not escolhido:
				t = maxf(t, 0.45)  # responde no mesmo quadro
			escolhido = v
			queue_redraw()

	func _process(delta: float) -> void:
		var alvo := 1.0 if escolhido else 0.0
		if t != alvo:
			t = move_toward(t, alvo, MenuPecas.dt(delta) * 9.0)
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var s := h * 0.28  # inclinacao
		var e := 1.0 - (1.0 - t) * (1.0 - t)
		if t > 0.0:
			var x := maxf(s + 1.0, w * e)
			var a := 1.0 if escolhido else t * 0.5
			draw_colored_polygon(PackedVector2Array([Vector2(s, 0), Vector2(x, 0), Vector2(x - s, h), Vector2(0, h)]), Color(cor, a))
			draw_colored_polygon(PackedVector2Array([Vector2(s - 14, 0), Vector2(s - 7, 0), Vector2(-7, h), Vector2(-14, h)]), Color(cor, a))
		var base := h * 0.5 + (fonte.get_ascent(tam) - fonte.get_descent(tam)) * 0.5
		var px := s + 18.0 + (10.0 * e if escolhido else 0.0)
		var lw := w - px - 14.0
		var al := HORIZONTAL_ALIGNMENT_LEFT
		if meio:
			px = 0.0
			lw = w
			al = HORIZONTAL_ALIGNMENT_CENTER
		var c := MenuPecas.TINTA if escolhido else apagado
		if not escolhido:
			draw_string_outline(fonte, Vector2(px, base), texto, al, lw, tam, 6, Color(0, 0, 0, 0.8))
		draw_string(fonte, Vector2(px, base), texto, al, lw, tam, c)
		if detalhe != "":
			draw_string(fonte, Vector2(0, h * 0.5 + (fonte.get_ascent(22) - fonte.get_descent(22)) * 0.5), detalhe, HORIZONTAL_ALIGNMENT_RIGHT, w - s - 18.0, 22, Color(c, 0.85))

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
			if not escolhido:
				apontou.emit()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			clicou.emit()


class Pergunta extends RefCounted:
	var m: Jogo
	var no: Control
	var bts: Array = []
	var idx := 0  # 0 = nao
	var clique := -1

	func abre(raiz: Control, jogo: Node, titulo: String, corpo: String, sim: String, nao: String) -> void:
		m = jogo
		no = Control.new()
		no.set_anchors_preset(Control.PRESET_FULL_RECT)
		no.mouse_filter = Control.MOUSE_FILTER_STOP  # segura o mouse: nada atras responde
		raiz.add_child(no)
		m.shade_in(no, 0.72)
		var p := MenuPecas.palco(no)
		MenuPecas.painel(p, Rect2(430, 290, 740, 300), m.CYAN, 0.97)
		m.lbl(p, titulo, 40, Vector2(430, 318), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 740, true)
		m.lbl(p, corpo, 26, Vector2(470, 392), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 660)
		for i in 2:
			var b := MenuPecas.botao(p, m, [nao, sim][i], Rect2(480 + i * 330, 496, 310, 60), 30, true)
			b.apontou.connect(_vai.bind(i))
			b.clicou.connect(func() -> void: clique = i)
			bts.append(b)
		bts[0].escolhido = true

	func _vai(i: int) -> void:
		if i != idx:
			idx = i
			m.sfx("menu_move", -6.0)
			for k in 2:
				bts[k].escolhido = k == i

	func tick(n: Dictionary) -> int:
		if clique >= 0:
			_vai(clique)
			m.sfx("menu_ok")
			return clique
		if n.dir != Vector2i.ZERO:
			_vai(1 - idx)
		elif n.ok:
			m.sfx("menu_ok")
			return idx
		elif n.back:
			m.sfx("menu_move", -6.0)
			return 0
		return -1

	func fecha() -> void:
		no.queue_free()
