class_name TelaChave
extends Tela
## Chave do torneio entre as lutas: retratos, linhas que acendem, quem avancou e a proxima luta.

var tor: Torneio
var quadro: Quadro
var baixo: Control
var titulo: Label
var fundo: MenuPecas.Fundo
var bts: Array = []
var ops: Array = []
var idx := 0
var clique := -1
var perg: MenuPecas.Pergunta
var anda := 1.0        # quanto da ultima vitoria ja correu pela linha
var resolvendo := false
var fase_vista := 0
var trava := 0.45      # quem ainda esta batendo nao confirma sem querer


func abrir() -> void:
	tor = m.torneio
	m.hud.visible = false
	m.overlay.visible = false
	fundo = MenuPecas.fundo(raiz, "belfry", m.CYAN, false, 0.3)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	titulo = m.lbl(palco, "", 44, Vector2(0, 12), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	quadro = Quadro.new()
	quadro.size = Vector2(1600, 540)
	quadro.tor = tor
	quadro.fonte = m.font_bold
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	palco.add_child(quadro)
	quadro.taca = Trofeu.new()
	quadro.taca.position = Vector2(800, 300)
	quadro.taca.brilho = 0.0
	quadro.add_child(quadro.taca)
	baixo = Control.new()
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(baixo)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "abandona"]], 838)
	fase_vista = tor.fase
	if not tor.ultima.is_empty():
		_acende()
	else:
		_titulo()
		_proxima()


func fechar() -> void:
	m.hud.visible = true
	m.overlay.visible = true


func _titulo() -> void:
	titulo.text = "TORNEIO   •   " + Torneio.FASES[mini(tor.fase, 2)].to_upper()


## Comeca a mostrar a ultima luta decidida.
func _acende() -> void:
	anda = 0.0
	quadro.nova = tor.ultima
	quadro.anda = 0.0
	tor.ultima = []
	titulo.text = "TORNEIO   •   " + Torneio.FASES[quadro.nova[0]].to_upper()
	var v: int = tor.venc[quadro.nova[0]][quadro.nova[1]]
	fundo.cor_alvo = tor.dados(v).color
	m.sfx("choque", -10.0)
	for c in baixo.get_children():
		c.queue_free()
	bts.clear()
	ops = []
	MenuPecas.painel(baixo, Rect2(56, 566, 1488, 250), tor.dados(v).color, 0.9, false)
	m._face(baixo, tor.dados(v).id, Vector2(440, 616), 150.0, false, tor.roupa[v])
	m.lbl(baixo, tor.dados(v).name, 46, Vector2(620, 632), tor.dados(v).color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(baixo, ["avança para a semifinal", "avança para a final", "vence o torneio"][quadro.nova[0]], 30, Vector2(622, 700), MenuPecas.TEXTO)


func _acendeu() -> void:
	quadro.nova = []
	m.sfx("menu_ok", -4.0)
	if tor.fase >= 3:
		tor.cerimonia()
		return
	if tor.fase != fase_vista:
		fase_vista = tor.fase
		m.sfx("gong", -8.0, 0.0)
		titulo.pivot_offset = titulo.size * 0.5
		titulo.scale = Vector2(1.5, 1.5)
		resolvendo = false
	if resolvendo and tor.gente(tor.fase, tor.luta).is_empty():
		tor.resolve()
		_acende()
		return
	resolvendo = false
	_titulo()
	_proxima()


## Janela de baixo: quem luta agora e o que fazer.
func _proxima() -> void:
	for c in baixo.get_children():
		c.queue_free()
	bts.clear()
	quadro.queue_redraw()
	var f := tor.fase
	var l := tor.lados(f, tor.luta)
	var g := tor.gente(f, tor.luta)
	var a := tor.dados(l[0])
	var b := tor.dados(l[1])
	var minha: Color = m.CYAN if g.is_empty() else tor.dados(l[0 if tor.dono[l[0]] >= 0 else 1]).color
	fundo.cor_alvo = minha
	MenuPecas.painel(baixo, Rect2(56, 566, 1488, 250), minha, 0.93, not g.is_empty())
	for p in 2:
		_busto(p, [a, b][p], tor.roupa[l[p]])
	var cx := 420.0
	var cw := 760.0
	m.lbl(baixo, "PRÓXIMA LUTA" if f == 2 else "PRÓXIMA LUTA   •   %d de %d" % [tor.luta + 1, tor.venc[f].size()], 21, Vector2(cx, 576), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, cw, true)
	for p in 2:
		var x := cx if p == 0 else 836.0
		var d: Dictionary = [a, b][p]
		var tam := 36
		while m.font_bold.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 338.0:
			tam -= 1
		m.lbl(baixo, d.name, tam, Vector2(x, 606 + (36 - tam) * 0.7), d.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_RIGHT if p == 0 else HORIZONTAL_ALIGNMENT_LEFT, 344, true)
		var w: int = tor.dono[l[p]]
		m.lbl(baixo, "CPU" if w < 0 else "Jogador %d" % (w + 1), 22, Vector2(x, 654), MenuPecas.FRACO if w < 0 else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT if p == 0 else HORIZONTAL_ALIGNMENT_LEFT, 344, true)
	m.lbl(baixo, "VS", 32, Vector2(760, 610), Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 80, true)
	var linha := ""
	if g.is_empty():
		var ch := tor.chance(f, tor.luta)
		var cima: int = tor.par(f, tor.luta)[0]
		var fav: int = cima if ch >= 0.5 else tor.par(f, tor.luta)[1]
		linha = "Favoritismo: %s, %d%%" % [tor.dados(fav).name, roundi(maxf(ch, 1.0 - ch) * 100.0)]
		ops = ["Resolver", "Assistir"] if tor.luta == tor.venc[f].size() - 1 or not tor.gente(f, tor.luta + 1).is_empty() else ["Resolver lutas da CPU", "Assistir a esta"]
	else:
		var ar: String = Roster.STAGES[tor.arena()].name
		linha = "%s   •   Habilidade da CPU: %d%%" % [ar, roundi(tor.nivel() * 100.0)] if g.size() == 1 else "%s   •   Um contra o outro!" % ar
		ops = ["Lutar" if tor.n == 1 or g.size() == 2 else "Lutar: jogador %d" % (g[0] + 1)]
	m.lbl(baixo, linha, 24, Vector2(cx, 694), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, cw)
	idx = 0
	clique = -1
	var bw := 370.0
	for i in ops.size():
		var bt := MenuPecas.botao(baixo, m, ops[i], Rect2(800 - (ops.size() * (bw + 10) - 10) * 0.5 + i * (bw + 10), 744, bw, 54), 28, true)
		bt.apontou.connect(_vai.bind(i))
		bt.clicou.connect(func() -> void: clique = i)
		bt.escolhido = i == 0
		bts.append(bt)


func _busto(p: int, d: Dictionary, roupa: int) -> void:
	var j := Control.new()
	j.clip_contents = true
	j.position = Vector2(62 if p == 0 else 1198, 570)
	j.size = Vector2(340, 236)
	j.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baixo.add_child(j)
	var r: TextureRect = m._art(j, d.id, 2.0, p == 1, roupa)
	r.position = Vector2(roundf(170 - r.size.x * 0.5), 8)


func _vai(i: int) -> void:
	if i == idx or perg:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(delta: float) -> void:
	var d := MenuPecas.dt(delta)
	trava -= d
	titulo.scale = titulo.scale.lerp(Vector2.ONE, minf(1.0, d * 9.0))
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
	if anda < 1.0:  # confirmar apressa
		anda = minf(1.0, anda + d * (1.5 if quadro.nova[0] < 2 else 0.8) * (4.0 if n.ok and trava <= 0.0 else 1.0))
		quadro.anda = anda
		quadro.taca.brilho = clampf(anda * 2.0 - 1.0, 0.0, 1.0) if quadro.nova[0] == 2 else 0.0
		if anda >= 1.0:
			_acendeu()
		return
	if n.back:
		perg = MenuPecas.pergunta(raiz, m, "ABANDONAR O TORNEIO?", "A chave se perde e você volta para a seleção.", "Abandonar", "Não")
	elif trava > 0.0:
		clique = -1
	elif n.dir.x != 0 and ops.size() > 1:
		_vai(1 - idx)
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		clique = -1
		if tor.gente(tor.fase, tor.luta).is_empty() and idx == 0:
			m.sfx("menu_ok")
			resolvendo = true
			tor.resolve()
			_acende()
		else:
			m.sfx("system")
			tor.lutar()


## A chave em si: linhas e cartoes num desenho so.
class Quadro extends Control:
	const Y0 := [92.0, 184.0, 326.0, 418.0]
	const L0 := 272.0
	const H0 := 82.0
	const APAGADA := Color(0.35, 0.5, 0.66, 0.55)
	const AZUL := Color(0.35, 0.85, 1.0)
	const VERM := Color(1.0, 0.42, 0.42)
	var tor: Torneio
	var fonte: Font
	var taca: Trofeu
	var nova: Array = []  # [fase, luta] que esta acendendo
	var anda := 1.0
	var rostos := {}
	var t := 0.0

	func _process(delta: float) -> void:
		t += MenuPecas.dt(delta)
		queue_redraw()

	## Cartao do lugar i da fase f, no lado esquerdo; o direito e espelhado.
	func _r(f: int, i: int) -> Rect2:
		var metade := 4 >> f
		var k := i % metade
		var r: Rect2
		match f:
			0: r = Rect2(56, Y0[k], L0, H0)
			1: r = Rect2(400, [133.0, 367.0][k], 92, 92)
			_: r = Rect2(562, 235, 122, 122)
		if i >= metade:
			r.position.x = 1600.0 - r.end.x
		return r

	## Caminho do cartao i da fase f ate o da fase seguinte (ou ate a taca).
	func _fio(f: int, i: int) -> PackedVector2Array:
		var r := _r(f, i)
		var esq := i < 4 >> f
		var a := Vector2(r.end.x if esq else r.position.x, r.get_center().y)
		if f == 2:
			return PackedVector2Array([a, Vector2(722 if esq else 878, a.y)])
		var q := _r(f + 1, i / 2)
		var b := Vector2(q.position.x if esq else q.end.x, q.get_center().y)
		var mx := (a.x + b.x) * 0.5
		return PackedVector2Array([a, Vector2(mx, a.y), Vector2(mx, b.y), b])

	func _parte(p: PackedVector2Array, k: float) -> PackedVector2Array:
		var tot := 0.0
		for i in p.size() - 1:
			tot += p[i].distance_to(p[i + 1])
		var falta := tot * k
		var r := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			var d := p[i].distance_to(p[i + 1])
			if falta <= d:
				r.append(p[i].lerp(p[i + 1], falta / maxf(d, 0.01)))
				break
			r.append(p[i + 1])
			falta -= d
		return r

	func _texto(s: String, r: Rect2, tam: int, c: Color, al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
		while tam > 13 and fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > r.size.x:
			tam -= 1
		var p := r.position + Vector2(0, r.size.y * 0.5 + (fonte.get_ascent(tam) - fonte.get_descent(tam)) * 0.5)
		draw_string_outline(fonte, p, s, al, r.size.x, tam, 6, Color(0, 0, 0, 0.9))
		draw_string(fonte, p, s, al, r.size.x, tam, c)

	func _draw() -> void:
		for f in 3:  # fios apagados embaixo de todos
			for i in 8 >> f:
				draw_polyline(_fio(f, i), Color(0, 0, 0, 0.6), 9.0)
				draw_polyline(_fio(f, i), APAGADA, 3.0)
		for f in 3:
			for i in tor.venc[f].size():
				var v: int = tor.venc[f][i]
				if v < 0:
					continue
				var k := anda if nova == [f, i] else 1.0
				var c: Color = tor.dados(v).color
				var fio := _parte(_fio(f, i * 2 + tor.par(f, i).find(v)), k)
				draw_polyline(fio, Color(c, 0.22), 18.0)
				draw_polyline(fio, c, 7.0)
				draw_polyline(fio, c.lerp(Color.WHITE, 0.75), 2.5)
				if k < 1.0:
					var p := fio[-1]
					draw_circle(p, 17.0, Color(c, 0.35), true, -1.0, true)
					draw_circle(p, 8.0, Color.WHITE, true, -1.0, true)
				var y := (_r(f, i * 2).get_center().y + _r(f, i * 2 + 1).get_center().y) * 0.5
				if f < 2:  # placar no encontro das linhas
					var x := _fio(f, i * 2)[1].x
					var pl: Array = tor.placares[f][i]
					for q in 2:
						var yy := y + (-37.0 if q == 0 else 9.0)
						_texto(str(pl[q]), Rect2(x + (-30.0 if x < 800 else 6.0), yy, 24, 28), 20, Color(1.0, 0.86, 0.4) if pl[q] == 2 else MenuPecas.FRACO)
		for f in 3:
			for i in 8 >> f:
				_cartao(f, i)
		_texto("O VENCEDOR ACORDA A CIDADE", Rect2(670, 410, 260, 32), 19, MenuPecas.FRACO)

	func _cartao(f: int, i: int) -> void:
		var r := _r(f, i)
		var v := tor.quem(f, i)
		if f > 0 and nova == [f - 1, i]:
			v = -1  # ainda vem pela linha
		var atual := nova.is_empty() and tor.fase == f and tor.luta == i / 2
		var pulso := 0.5 + 0.5 * sin(t * 5.0)
		if v < 0:
			draw_rect(r, Color(MenuPecas.TINTA, 0.9))
			draw_rect(r, APAGADA, false, 2.0)
			_texto("?", r, int(r.size.y * 0.5), Color(APAGADA, 0.9))
			return
		var d := tor.dados(v)
		var c: Color = d.color
		var perdeu: bool = tor.venc[f][i / 2] >= 0 and tor.venc[f][i / 2] != v and not nova == [f, i / 2]
		var tom := Color(0.34, 0.37, 0.46) if perdeu else Color.WHITE
		draw_rect(r, Color(c.r * 0.16, c.g * 0.16, c.b * 0.2, 0.96) if not perdeu else Color(0.03, 0.04, 0.08, 0.95))
		if not rostos.has(v):
			rostos[v] = SpriteBody.portrait(d.id, tor.roupa[v])
		var esq := i < 4 >> f
		var lado := r.size.y - 8.0
		var q := Rect2(r.position + Vector2(4, 4), Vector2(lado, lado))
		if not esq:
			q.position.x = r.end.x - 4.0 - lado
		var alvo := q
		if not esq:  # espelha: os dois lados olham para a taca
			alvo = Rect2(q.position, Vector2(-q.size.x, q.size.y))
		draw_texture_rect(rostos[v], alvo, false, tom)
		var borda := Color(c, 0.35) if perdeu else c
		if atual:
			borda = c.lerp(Color.WHITE, pulso)
			draw_rect(r.grow(5), Color(c, 0.2 + 0.25 * pulso), false, 6.0)
		draw_rect(r, borda, false, 4.0 if atual else 2.5)
		var w: int = tor.dono[v]
		var etiqueta := AZUL if w == 0 else VERM
		if f == 0:
			var al := HORIZONTAL_ALIGNMENT_LEFT if esq else HORIZONTAL_ALIGNMENT_RIGHT
			var x := q.end.x + 12.0 if esq else r.position.x + 12.0
			var lw := r.size.x - lado - 28.0
			_texto(d.name, Rect2(x, r.position.y + 10, lw, 34), 24, MenuPecas.FRACO.darkened(0.35) if perdeu else Color.WHITE, al)
			if w >= 0:
				_selo("JOGADOR %d" % (w + 1), Vector2(x if esq else x + lw - 104, r.position.y + 47), 104, etiqueta)
			else:
				_texto("CPU", Rect2(x, r.position.y + 46, lw, 26), 17, MenuPecas.FRACO.darkened(0.45 if perdeu else 0.1), al)
		else:
			_texto(d.name, Rect2(r.get_center().x - 85, r.end.y + 4, 170, 28), 19 if f == 1 else 23, MenuPecas.FRACO.darkened(0.35) if perdeu else Color.WHITE)
			if w >= 0:
				_selo("P%d" % (w + 1), r.position + Vector2(0, -2) if esq else Vector2(r.end.x - 34, r.position.y - 2), 34, etiqueta)

	func _selo(s: String, p: Vector2, w: float, c: Color) -> void:
		draw_rect(Rect2(p, Vector2(w, 24)), c)
		var x := p.x + (w - fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) * 0.5
		draw_string(fonte, Vector2(x, p.y + 18), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.02, 0.03, 0.08))
