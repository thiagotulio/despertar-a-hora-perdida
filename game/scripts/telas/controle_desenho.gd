class_name ControleDesenho
extends Control
## Desenho grande do controle, com as legendas das acoes ligadas aos botoes. Centro do controle em (0, 0).

var ctl: Controle
var fam := "xbox"
var jogador := 0
var legendas := true
var realce := -99     # codigo realcado, no lugar da acao
var foco := ""        # acao realcada; vazio = tudo aceso

const CIANO := Color(0.35, 0.85, 1.0)
const CONTORNO := [[0, -92], [62, -93], [112, -108], [158, -98], [190, -52], [212, 20], [226, 98], [206, 142], [168, 140], [132, 98], [98, 66], [48, 60], [0, 60]]
const FACES := [Vector2(118, -10), Vector2(146, -38), Vector2(90, -38), Vector2(118, -66)]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func onde(c: int) -> Vector2:
	var ps := fam == "ps"
	match c:
		JOY_BUTTON_LEFT_STICK: return Vector2(-58, 22) if ps else Vector2(-118, -38)
		JOY_BUTTON_RIGHT_STICK: return Vector2(58, 22)
		JOY_BUTTON_LEFT_SHOULDER: return Vector2(-120, -117)
		JOY_BUTTON_RIGHT_SHOULDER: return Vector2(120, -117)
		Controle.LT: return Vector2(-122, -150)
		Controle.RT: return Vector2(122, -150)
		JOY_BUTTON_BACK: return Vector2(-32, -48)
		JOY_BUTTON_START: return Vector2(32, -48)
		JOY_BUTTON_DPAD_LEFT: return Vector2(-118, -38) if ps else Vector2(-58, 22)
	return FACES[c] if c >= 0 and c <= 3 else Vector2.ZERO


func acao_de(c: int) -> String:
	for a in ctl.botoes[jogador]:
		if c in ctl.botoes[jogador][a]:
			return a
	return ""


func _draw() -> void:
	var aceso := -99
	if foco != "" and ctl.botoes[jogador].has(foco):
		aceso = ctl.botoes[jogador][foco][0]
	if realce >= 0:
		aceso = realce
	# corpo
	var cur := Curve2D.new()
	var pts: Array = []
	for p in CONTORNO:
		pts.append(Vector2(p[0], p[1]))
	for i in range(CONTORNO.size() - 2, 0, -1):
		pts.append(Vector2(-CONTORNO[i][0], CONTORNO[i][1]))
	for i in pts.size() + 1:
		var t: Vector2 = (pts[(i + 1) % pts.size()] - pts[(i - 1 + pts.size()) % pts.size()]) / 6.0
		cur.add_point(pts[i % pts.size()], -t, t)
	var forma := cur.get_baked_points()
	# gatilhos e ombros atras do corpo
	for c in [Controle.LT, Controle.RT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var tam := Vector2(62, 40) if c >= Controle.LT else Vector2(96, 30)
		var s := ControleIcone.caixa(Color(0.1, 0.42, 0.62) if c == aceso else Color(0.14, 0.18, 0.27), CIANO if c == aceso else Color(0.6, 0.7, 0.82), 9)
		if c >= Controle.LT:
			s.corner_radius_top_left = 20
			s.corner_radius_top_right = 20
		var r := Rect2(onde(c) - tam * 0.5, tam)
		draw_style_box(s, r)
		ControleIcone.escreve(self, ctl, ctl.nome_botao(c, fam), Rect2(r.position, r.size - Vector2(0, 4)), 15, Color.WHITE)
	if forma.size() > 1 and forma[0].is_equal_approx(forma[-1]):
		forma.remove_at(forma.size() - 1)
	draw_colored_polygon(forma, Color(0.09, 0.115, 0.18))
	forma.append(forma[0])
	draw_polyline(forma, Color(CIANO.r, CIANO.g, CIANO.b, 0.16), 9.0, true)
	draw_polyline(forma, Color(0.62, 0.78, 0.92), 2.5, true)
	if legendas:  # linhas por cima do corpo e por baixo dos botoes
		_legendas()
	# analogicos e direcional
	for c in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]:
		var o := onde(c)
		draw_circle(o, 32, Color(0.03, 0.045, 0.08), true, -1.0, true)
		draw_circle(o, 32, Color(0.4, 0.5, 0.62), false, 2.0, true)
		draw_circle(o, 21, Color(0.1, 0.42, 0.62) if c == aceso else Color(0.19, 0.24, 0.34), true, -1.0, true)
		draw_circle(o, 21, CIANO if c == aceso else Color(0.62, 0.72, 0.84), false, 2.0, true)
	ControleIcone.cruz(self, onde(JOY_BUTTON_DPAD_LEFT), 32, [2, 3, 0, 1][realce - 11] if realce in Controle.DPAD else -1 if realce < 0 and foco in ["", "left", "right"] else 9)
	# menu
	for c in [JOY_BUTTON_BACK, JOY_BUTTON_START]:
		draw_style_box(ControleIcone.caixa(CIANO if c == aceso else Color(0.2, 0.25, 0.35), Color.WHITE if c == aceso else Color(0.62, 0.72, 0.84), 6), Rect2(onde(c) - Vector2(11, 6), Vector2(22, 12)))
	draw_circle(Vector2(0, -68), 11, Color(0.2, 0.25, 0.35), true, -1.0, true)
	draw_circle(Vector2(0, -68), 11, Color(0.62, 0.72, 0.84), false, 2.0, true)
	# A B X Y
	for c in 4:
		if c == aceso:
			draw_circle(FACES[c], 24, Color(CIANO.r, CIANO.g, CIANO.b, 0.45), true, -1.0, true)
		ControleIcone.face(self, ctl, c, FACES[c], 17, fam, (foco != "" or realce >= 0) and c != aceso)


func _legendas() -> void:
	var esq := [[Controle.LT, ""], [JOY_BUTTON_LEFT_SHOULDER, ""], [JOY_BUTTON_BACK, "Treino: boneco e atalhos"]]
	var pad := [JOY_BUTTON_DPAD_LEFT, "Andar  (↑ pula, ↓ defende)"]
	var ana := [JOY_BUTTON_LEFT_STICK, "Andar  (↓ defende%s)" % (", ↑ pula" if ctl.pulo_analogico else "")]
	esq.append_array([pad, ana] if fam == "ps" else [ana, pad])
	if acao_de(JOY_BUTTON_LEFT_STICK) != "":
		esq.append([JOY_BUTTON_LEFT_STICK, "Clique: " + Controle.NOMES[acao_de(JOY_BUTTON_LEFT_STICK)]])
	_coluna(esq, -1)
	_coluna([[Controle.RT, ""], [JOY_BUTTON_RIGHT_SHOULDER, ""], [3, ""], [1, ""], [2, ""], [0, ""], [JOY_BUTTON_RIGHT_STICK, "Clique: "], [JOY_BUTTON_START, "Pausa"]], 1)


func _coluna(l: Array, lado: int) -> void:
	var passo := 46.0
	var y0 := -168.0
	for i in l.size():
		var c: int = l[i][0]
		var a := acao_de(c)
		var t: String = l[i][1]
		if t == "" or t == "Clique: ":
			t += Controle.NOMES[a] if a != "" else "—"
		var o := onde(c)
		var y := y0 + i * passo
		var fim := Vector2(lado * 272, y)
		draw_polyline(PackedVector2Array([o if c < 100 and c not in [9, 10] else o + Vector2(lado * (31 if c >= 100 else 48), 0), Vector2(lado * 236, y), fim]), Color(0.45, 0.8, 1.0, 0.6), 1.6, true)
		draw_circle(fim, 3.5, CIANO, true, -1.0, true)
		var f: Font = ctl.m.font
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var x := fim.x + 58.0 if lado > 0 else fim.x - 58.0 - w
		var pc: Dictionary = ctl.peca(c, fam) if c != JOY_BUTTON_DPAD_LEFT else {"k": "dir", "v": -1}
		var lp := ControleIcone.largura(ctl, pc, 32.0)
		if lp > 46.0:
			x += (lp - 42.0) * lado
		ControleIcone.desenha(self, ctl, pc, Vector2(fim.x + 9.0 if lado > 0 else fim.x - 9.0 - lp, y - 16.0), 32.0, fam)
		draw_string_outline(f, Vector2(x, y + 8.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, Color(0, 0, 0, 0.9))
		draw_string(f, Vector2(x, y + 8.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
