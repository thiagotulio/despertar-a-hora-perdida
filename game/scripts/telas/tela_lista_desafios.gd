class_name TelaListaDesafios
extends Tela
## Lista dos desafios de um lutador, em duas paginas (comuns e proprios). Confirmar comeca a luta naquele.

static var quem := 0     # lutador mostrado
static var pagina := 0   # 0 comuns, 1 proprios
var linha := 0
var corpo: Control
var fundos: Array = []
var dica: Label


func abrir() -> void:
	MenuPecas.fundo(raiz, "ameixeiras", Contratos.OURO, false, 0.42)
	MenuPecas.rodape(raiz, m.CYAN)
	corpo = MenuPecas.palco(raiz)
	linha = maxi(0, _feitos_de_pagina().find(false))
	_desenha()


func _lista() -> Array:
	var l := Desafios.de(Roster.LIST[quem].id)
	return l.slice(0, Desafios.LIST.size()) if pagina == 0 else l.slice(Desafios.LIST.size())


func _primeiro() -> int:
	return 0 if pagina == 0 else Desafios.LIST.size()


func _feitos_de_pagina() -> Array:
	var got: Array = m.trials_done.get(Roster.LIST[quem].id, [])
	return range(_lista().size()).map(func(i): return _primeiro() + i in got)


func _desenha() -> void:
	for c in corpo.get_children():
		c.queue_free()
	fundos = []
	var d: Dictionary = Roster.LIST[quem]
	var cor: Color = d.color
	var claro := cor.lerp(Color.WHITE, 0.45)
	var lista := _lista()
	var feito := _feitos_de_pagina()
	linha = clampi(linha, 0, lista.size() - 1)
	m._face(corpo, d.id, Vector2(80, 30), 112.0, false)
	m.lbl(corpo, d.name, 44, Vector2(216, 36), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var total: int = m.trials_done.get(d.id, []).size()
	m.lbl(corpo, "%d de %d desafios concluídos" % [total, Desafios.TOTAL], 24, Vector2(218, 100), MenuPecas.TEXTO)
	_botao("◀", Rect2(760, 50, 70, 64), func(): _troca(-1))
	_botao("▶", Rect2(840, 50, 70, 64), func(): _troca(1))
	for k in 2:
		var b := _botao(["COMUNS", "PRÓPRIOS"][k], Rect2(1000 + k * 262, 50, 250, 64), func(): _pagina(k))
		b.escolhido = k == pagina
	for i in lista.size():
		var x: Dictionary = lista[i]
		var y := 166.0 + i * 68.0
		var no := Control.new()
		no.position = Vector2(80, y)
		no.size = Vector2(1440, 62)
		corpo.add_child(no)
		no.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO and i != linha:
				linha = i
				_marca()
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				linha = i
				_luta.call_deferred())
		fundos.append(MenuPecas.retangulo(no, Rect2(0, 0, 1440, 62), Color.BLACK))
		m.lbl(no, "✔" if feito[i] else str(i + 1), 28, Vector2(20, 12), claro if feito[i] else MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, x.name, 28, Vector2(76, 12), Color.WHITE)
		var px := 540.0
		for k in x.seq.size():
			var ic: ControleIcone = m.ctl.icone(no, Desafios.icone(x.seq, k), Vector2(px, 15), 32.0)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			px += ic.size.x + 16.0
		if px > 1430.0:
			push_warning("sequência não cabe: " + x.name)
	dica = m.lbl(corpo, "", 24, Vector2(100, 722), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 1400)
	m.ctl.dicas(corpo, [["dir", "desafio e lutador"], ["aba", "comuns e próprios"], ["ok", "treinar"], ["back", "volta"]], 838)
	_marca()


func _botao(texto: String, r: Rect2, faz: Callable) -> Control:
	var b := MenuPecas.botao(corpo, m, texto, r, 28, true)
	b.clicou.connect(func(): faz.call_deferred())
	return b


func _marca() -> void:
	var cor: Color = Roster.LIST[quem].color
	for i in fundos.size():
		fundos[i].color = Color(cor.darkened(0.45), 0.92) if i == linha else Color(0.03, 0.05, 0.1, 0.82)
	dica.text = _lista()[linha].tip.format({"up": m.ctl.texto("up"), "down": m.ctl.texto("down"), "heavy": m.ctl.texto("heavy"), "special": m.ctl.texto("special")})


func _troca(d: int) -> void:
	quem = posmod(quem + d, Roster.LIST.size())
	m.sfx("menu_move", -6.0)
	_desenha()


func _pagina(k: int) -> void:
	if k != pagina:
		pagina = k
		linha = 0
		m.sfx("menu_move", -6.0)
		_desenha()


func _luta() -> void:
	m.sfx("menu_ok")
	Desafios.pedido = _primeiro() + linha
	m.escolhe_modo(Modo.DESAFIOS)
	m.sel = [quem, 3 if quem != 3 else 1]
	m.cor = [0, 0]
	m.stage_idx = Roster.HOME[quem]
	m.start_match()


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if n.back:
		m.abre(TelaDesafios.new(), "desafios")
	elif n.ok:
		_luta()
	elif n.aba != 0:
		_pagina(posmod(pagina + n.aba, 2))
	elif n.dir.x != 0:
		_troca(n.dir.x)
	elif n.dir.y != 0:
		linha = posmod(linha + n.dir.y, fundos.size())
		m.sfx("menu_move", -6.0)
		_marca()
