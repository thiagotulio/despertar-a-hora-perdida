class_name AjustesPainel
extends Control
## Desenho das configuracoes: abas, lista com setas e barras, e a descricao do item escolhido.

const AZUL := Color(0.35, 0.85, 1.0)
const FUNDO := Color(0.02, 0.05, 0.12)
const CLARO := Color(0.9, 0.95, 1.0)
const FRACO := Color(0.62, 0.72, 0.84)
const AMARELO := Color(1.0, 0.85, 0.35)
const LISTA := Rect2(80, 188, 940, 616)   # area dos itens
const LINHA := 68.0
const CABEM := 9
const VALOR_X := 560.0    # onde comeca o valor, dentro da linha
const VALOR_W := 350.0

signal rato(que: String, i: int, v: float)  # "linha", "ok", "seta" (v = lado), "barra" (v = 0..1), "aba", "volta"

var m: Node
var abas: Array = []
var aba := 0
var linhas: Array = []    # {t, valor, barra (0..1 ou -1), menos, mais, desl, acao, novo}
var idx := 0
var titulo := ""
var texto := ""
var extra := ""           # linha viva no fim da descricao
var rolagem := 0.0
var alvo_y := 0.0         # destaque desliza ate o item
var toque := 0.0          # pisca a seta usada
var lado := 0
var corpo: TextParagraph
var lista: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	lista = Control.new()  # recorta os itens que rolam
	lista.clip_contents = true
	lista.position = LISTA.position + Vector2(0, 2)
	lista.size = LISTA.size - Vector2(0, 4)
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.draw.connect(_desenha_lista)
	add_child(lista)
	rolagem = _rolagem_certa()
	alvo_y = idx * LINHA


## Mouse: aponta para escolher, clica na linha, nas setas, na barra ou na aba; roda anda na lista; botao direito volta.
var puxa := -1  # barra sendo arrastada

func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouse):
		return
	var x: float = ev.position.x - lista.position.x
	var y: float = ev.position.y - lista.position.y
	var i := floori((y + rolagem) / LINHA)
	if x < 0.0 or x > lista.size.x or y < 0.0 or y > lista.size.y or i >= linhas.size():
		i = -1
	if ev is InputEventMouseMotion:
		if ev.relative == Vector2.ZERO:
			return
		if puxa >= 0 and puxa == idx and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			rato.emit("barra", puxa, clampf((x - VALOR_X - 34.0) / 208.0, 0.0, 1.0))
		elif i >= 0 and i != idx:
			rato.emit("linha", i, 0.0)
		return
	if not ev is InputEventMouseButton:
		return
	if not ev.pressed:
		puxa = -1
		return
	match ev.button_index:
		MOUSE_BUTTON_RIGHT: rato.emit("volta", 0, 0.0)
		MOUSE_BUTTON_WHEEL_UP: rato.emit("linha", maxi(idx - 1, 0), 0.0)
		MOUSE_BUTTON_WHEEL_DOWN: rato.emit("linha", mini(idx + 1, linhas.size() - 1), 0.0)
		MOUSE_BUTTON_LEFT:
			var a := floori((ev.position.x - LISTA.position.x - 60.0) / 164.0)
			if ev.position.y >= 116.0 and ev.position.y <= 168.0 and a >= 0 and a < abas.size():
				rato.emit("aba", a, 0.0)
			elif i >= 0:
				if i != idx:
					rato.emit("linha", i, 0.0)
				var d: Dictionary = linhas[i]
				if d.get("barra", -1.0) >= 0.0 and x > VALOR_X + 24.0 and x < VALOR_X + 252.0:
					puxa = i
					rato.emit("barra", i, clampf((x - VALOR_X - 34.0) / 208.0, 0.0, 1.0))
				elif not d.get("acao", false) and x >= VALOR_X - 8.0:
					rato.emit("seta", i, -1.0 if x < VALOR_X + VALOR_W * 0.5 else 1.0)
				else:
					rato.emit("ok", i, 0.0)


## Rolagem que mantem o item escolhido na tela, com um vizinho a vista.
func _rolagem_certa() -> float:
	var topo := maxf(0.0, linhas.size() * LINHA - lista.size.y)
	var y := idx * LINHA
	return clampf(clampf(rolagem, y + LINHA * 2.0 - lista.size.y, y - LINHA), 0.0, topo)


func anda(delta: float) -> void:
	var k := 1.0 - exp(-delta * 22.0)
	rolagem = lerpf(rolagem, _rolagem_certa(), k)
	alvo_y = lerpf(alvo_y, idx * LINHA, k)
	toque = maxf(0.0, toque - delta * 5.0)
	queue_redraw()
	lista.queue_redraw()


func seta(d: int) -> void:
	lado = d
	toque = 1.0


func _txt(onde: Control, fo: Font, pos: Vector2, s: String, tam: int, col: Color, alin := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	onde.draw_string_outline(fo, pos, s, alin, w, tam, 6, Color(0, 0, 0, 0.85))
	onde.draw_string(fo, pos, s, alin, w, tam, col)


func _draw() -> void:
	var neg: Font = m.font_bold
	# abas
	var bt: PackedStringArray = m.ctl.texto("aba").split("/")
	var w := 164.0
	var x0 := LISTA.position.x + 60.0
	_txt(self, neg, Vector2(LISTA.position.x - 10, 152), bt[0], 24, AZUL, HORIZONTAL_ALIGNMENT_CENTER, 62)
	_txt(self, neg, Vector2(x0 + w * abas.size() + 4, 152), bt[bt.size() - 1], 24, AZUL, HORIZONTAL_ALIGNMENT_CENTER, 62)
	for i in abas.size():
		var r := Rect2(x0 + i * w + 3, 116, w - 6, 52)
		var on := i == aba
		draw_rect(r, Color(0.08, 0.28, 0.42, 0.95) if on else Color(FUNDO, 0.8))
		draw_rect(r, AZUL if on else Color(AZUL, 0.3), false, 2.0)
		if on:
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - 5), Vector2(r.size.x, 5)), AZUL)
		_txt(self, neg if on else m.font, r.position + Vector2(0, 35), abas[i], 24, Color.WHITE if on else FRACO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	# janela da lista
	draw_style_box(m.sys_style(AZUL, 0.9), LISTA)
	# barra de rolagem
	var total := linhas.size() * LINHA
	if total > lista.size.y + 1.0:
		var h := LISTA.size.y - 20.0
		var bx := LISTA.end.x - 12.0
		draw_rect(Rect2(bx, LISTA.position.y + 10, 5, h), Color(AZUL, 0.18))
		draw_rect(Rect2(bx, LISTA.position.y + 10 + h * rolagem / total, 5, h * lista.size.y / total), AZUL)
	# descricao
	if titulo != "":
		corpo = TextParagraph.new()
		corpo.width = 400.0
		corpo.add_string(texto, m.font, 24)
		var alt := corpo.get_size().y + (40.0 if extra != "" else 0.0) + 92.0
		var cx := Rect2(1048, LISTA.position.y, 448, alt)  # no alto: embaixo aparecem o lutador, a sombra e o reflexo
		draw_style_box(m.sys_style(AZUL, 0.88), cx)
		_txt(self, neg, cx.position + Vector2(24, 42), titulo, 26, AZUL, HORIZONTAL_ALIGNMENT_LEFT, 400)
		draw_rect(Rect2(cx.position + Vector2(24, 56), Vector2(400, 2)), Color(AZUL, 0.45))
		corpo.draw(get_canvas_item(), cx.position + Vector2(24, 68), CLARO)
		if extra != "":
			_txt(self, neg, Vector2(cx.position.x + 24, cx.end.y - 20), extra, 24, AMARELO, HORIZONTAL_ALIGNMENT_LEFT, 400)


func _desenha_lista() -> void:
	var L := lista
	var larg := LISTA.size.x - 24.0
	# destaque do item atual
	var hy := alvo_y - rolagem
	L.draw_rect(Rect2(8, hy + 4, larg - 8, LINHA - 8), Color(0.1, 0.36, 0.52, 0.85))
	L.draw_rect(Rect2(8, hy + 4, larg - 8, LINHA - 8), AZUL, false, 2.0)
	L.draw_rect(Rect2(8, hy + 4, 8, LINHA - 8), AZUL)
	for i in linhas.size():
		var y := i * LINHA - rolagem
		if y < -LINHA or y > L.size.y:
			continue
		var d: Dictionary = linhas[i]
		var on := i == idx
		var desl: bool = d.get("desl", false)
		var col := Color.WHITE if on else CLARO.darkened(0.12)
		if desl:
			col = Color(FRACO, 0.75)
		if i > 0 and not on and i - 1 != idx:
			L.draw_rect(Rect2(24, y, larg - 40, 1), Color(AZUL, 0.13))
		var by := y + LINHA * 0.5 + 9.0
		_txt(L, m.font_bold if on else m.font, Vector2(34, by), d.t, 26, col, HORIZONTAL_ALIGNMENT_LEFT, (larg if d.get("acao", false) else VALOR_X) - 50.0)
		if d.get("acao", false):
			_txt(L, m.font_bold, Vector2(VALOR_X, by), m.ctl.texto("ok"), 24, AZUL if on else Color(AZUL, 0.5), HORIZONTAL_ALIGNMENT_CENTER, VALOR_W)
			continue
		var cy := y + LINHA * 0.5
		if on and not desl:
			_seta(L, Vector2(VALOR_X + 10, cy), -1, d.get("menos", true))
			_seta(L, Vector2(VALOR_X + VALOR_W - 10, cy), 1, d.get("mais", true))
		var barra: float = d.get("barra", -1.0)
		var vc := AMARELO if d.get("novo", false) else (col if desl else (Color.WHITE if on else Color(0.72, 0.9, 1.0)))
		if barra >= 0.0:
			var r := Rect2(VALOR_X + 34, cy - 7, 208, 14)
			L.draw_rect(r, Color(0, 0, 0, 0.6))
			L.draw_rect(Rect2(r.position, Vector2(r.size.x * barra, r.size.y)), AZUL if on else Color(AZUL, 0.6))
			L.draw_rect(r, Color(AZUL, 0.7), false, 1.5)
			L.draw_rect(Rect2(r.position.x + r.size.x * barra - 3, cy - 13, 6, 26), Color.WHITE if on else CLARO.darkened(0.2))
			_txt(L, m.font_bold, Vector2(r.end.x + 4, by), d.valor, 24, vc, HORIZONTAL_ALIGNMENT_CENTER, 76)
		else:
			_txt(L, m.font_bold if on else m.font, Vector2(VALOR_X + 26, by), _cabe(d.valor, VALOR_W - 52.0, on), 24, vc, HORIZONTAL_ALIGNMENT_CENTER, VALOR_W - 52.0)


## Corta com reticencias o nome que nao cabe (aparelhos de som).
func _cabe(s: String, w: float, neg: bool) -> String:
	var fo: Font = m.font_bold if neg else m.font
	if fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x <= w:
		return s
	while s.length() > 1 and fo.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x > w:
		s = s.left(-1)
	return s.strip_edges() + "…"


func _seta(L: Control, c: Vector2, d: int, pode: bool) -> void:
	var f := 1.0 + (toque * 0.5 if lado == d else 0.0)
	var col := (AZUL.lerp(Color.WHITE, toque if lado == d else 0.0)) if pode else Color(AZUL, 0.22)
	L.draw_colored_polygon(PackedVector2Array([c + Vector2(9 * d, 0) * f, c + Vector2(-7 * d, -12) * f, c + Vector2(-7 * d, 12) * f]), col)
