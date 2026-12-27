class_name TelaContratos
extends Tela
## O mural de contratos: ranks em abas, seis cartoes e, ao lado, as metas do contrato marcado.

var rank := 0
var idx := 0            # cartao, de 0 a 5
var abas: Array = []
var cartas: Array = []  # [no, painel]
var palco: Control
var lista: Control
var lado: Control
var fundo: MenuPecas.Fundo
var clique := -1
var clique_aba := -1


func abrir() -> void:
	rank = Contratos.aberto / Contratos.POR_RANK
	idx = Contratos.aberto % Contratos.POR_RANK
	fundo = MenuPecas.fundo(raiz, "tumba", _cor(), false, 0.34)
	MenuPecas.rodape(raiz, m.CYAN)
	palco = MenuPecas.palco(raiz)
	m.lbl(palco, "CONTRATOS", 56, Vector2(70, 22), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "%d de %d estrelas" % [Contratos.total(m.contratos_rec), ContratosLista.LISTA.size() * 3], 32, Vector2(1130, 40), Contratos.OURO, HORIZONTAL_ALIGNMENT_RIGHT, 400, true)
	for i in ContratosLista.RANKS.size():
		var b := MenuPecas.botao(palco, m, "Rank " + ContratosLista.RANKS[i][0], Rect2(70 + i * 236, 112, 226, 46), 28)
		b.cor = ContratosLista.RANKS[i][2]
		b.detalhe = "%d/%d" % [Contratos.estrelas_do_rank(m.contratos_rec, i), Contratos.POR_RANK * 3] if Contratos.rank_aberto(m.contratos_rec, i) else "fechado"
		b.clicou.connect(func() -> void: clique_aba = i)
		abas.append(b)
	lista = _camada()
	lado = _camada()
	m.ctl.dicas(palco, [["dir", "escolhe"], ["aba", "troca o rank"], ["ok", "aceita"], ["back", "volta"]], 838)
	_cartoes()


func _camada() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(c)
	return c


func _cor() -> Color:
	return ContratosLista.RANKS[rank][2]


func _aberto() -> bool:
	return Contratos.rank_aberto(m.contratos_rec, rank)


func _cartoes() -> void:
	for c in lista.get_children():
		c.queue_free()
	cartas.clear()
	for i in abas.size():
		abas[i].escolhido = i == rank
	var livre := _aberto()
	for i in Contratos.POR_RANK:
		var d: Dictionary = ContratosLista.LISTA[rank * Contratos.POR_RANK + i]
		var no := Control.new()
		no.position = Vector2(70 + i % 3 * 314, 178 + i / 3 * 318)
		no.size = Vector2(300, 304)
		lista.add_child(no)
		no.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
				_vai(i)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				clique = i)
		var pn := MenuPecas.painel(no, Rect2(0, 0, 300, 304), _cor(), 0.93)
		m.lbl(no, "%s-%d" % [ContratosLista.RANKS[rank][0], i + 1], 24, Vector2(24, 12), _cor().lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		Estrelas.poe(no, Vector2(196, 14), m.contratos_rec.get(d.id, 0), 12.0)
		if d.h != "":
			m._face(no, d.h, Vector2(22, 56), 112.0, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			MenuPecas.retangulo(no, Rect2(22, 56, 112, 112), Color(_cor(), 0.16))
			m.lbl(no, "?", 72, Vector2(22, 62), _cor().lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 112, true)
		m.lbl(no, "x", 26, Vector2(134, 98), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 32, true)
		var t: float = [112.0, 66.0, 56.0][d.r.size() - 1]
		for k in d.r.size():  # em sequencia: rostos menores, em escada
			var x: float = 166.0 + (0.0 if d.r.size() == 1 else k * (112.0 - t) / (d.r.size() - 1))
			var y: float = 56.0 + (0.0 if d.r.size() == 1 else k * (112.0 - t) / (d.r.size() - 1))
			var r: TextureRect = m._face(no, d.r[k], Vector2(x, y), t, true)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _oculta(d.r[k]):
				r.modulate = Color(0.02, 0.02, 0.07)
		m.lbl(no, d.nome, 26, Vector2(16, 184), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 268, true)
		m.lbl(no, "Fechado" if not livre else "Lutador livre" if d.h == "" else Roster.LIST[Contratos.lutador(d.h)].name, 21, Vector2(16, 262), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 268)
		cartas.append([no, pn])
	_marca()


## A chefe fica em segredo ate ser liberada, como no Registro.
func _oculta(id: String) -> bool:
	return not m.boss_unlocked and Contratos.lutador(id) == Roster.BOSS


func _marca() -> void:
	Contratos.aberto = rank * Contratos.POR_RANK + idx
	for i in cartas.size():
		cartas[i][0].modulate = Color.WHITE if i == idx else Color(0.56, 0.6, 0.68)
		cartas[i][1].forte = i == idx
		cartas[i][1].queue_redraw()
	for c in lado.get_children():
		c.queue_free()
	var d: Dictionary = ContratosLista.LISTA[Contratos.aberto]
	fundo.troca(d.arena, _cor())
	MenuPecas.painel(lado, Rect2(1026, 178, 504, 622), _cor(), 0.94)
	m.lbl(lado, d.nome, 32, Vector2(1052, 194), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 456, true)
	var y := 284.0
	m.lbl(lado, d.texto, 23, Vector2(1052, y), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 456)
	y = 428.0
	var quem := []
	for id in d.r:
		quem.append("???" if _oculta(id) else Roster.LIST[Contratos.lutador(id)].name)
	m.lbl(lado, "Contra " + ", ".join(quem), 21, Vector2(1052, y), _cor().lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 456)
	var av := Contratos.avisos(d)
	if av != "":
		m.lbl(lado, av, 21, Vector2(1052, y + 58), Contratos.OURO, HORIZONTAL_ALIGNMENT_LEFT, 456)
	MenuPecas.retangulo(lado, Rect2(1052, 546, 452, 2), Color(_cor(), 0.45))
	if _aberto():
		metas(lado, m, d, Rect2(1052, 556, 452, 236), m.contratos_rec.get(d.id, 0))
	else:
		var falta := 0
		var de := 0
		for i in rank:
			if falta == 0:
				falta = Contratos.ABRE - Contratos.estrelas_do_rank(m.contratos_rec, i)
				falta = maxi(falta, 0)
				de = i
		m.lbl(lado, "CONTRATO FECHADO", 28, Vector2(1052, 574), Contratos.FALHOU, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(lado, "%s no rank %s para a guilda confiar em você." % ["Falta 1 estrela" if falta == 1 else "Faltam %d estrelas" % falta, ContratosLista.RANKS[de][0]], 24, Vector2(1052, 622), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 456)


## As tres metas, cada uma com as suas estrelas. A lista, a pausa e o resultado usam.
static func metas(pai: Control, m: Jogo, d: Dictionary, r: Rect2, feitas: int, tam := 22) -> void:
	var l := Contratos.metas(d)
	var alto := r.size.y / 3.0
	for i in 3:
		var y := r.position.y + i * alto
		var tem := i < feitas
		var e := Control.new()
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		e.position = Vector2(r.position.x, y)
		e.draw.connect(func() -> void: Estrelas.estrela(e, Vector2(18, alto * 0.5 - 2.0), 15.0, tem))
		pai.add_child(e)
		var w := r.size.x - 46.0
		var h := m.font.get_multiline_string_size(l[i], HORIZONTAL_ALIGNMENT_LEFT, w, tam).y
		m.lbl(pai, l[i], tam, Vector2(r.position.x + 46, y + (alto - h) * 0.5 - 2.0), Contratos.OURO.lerp(Color.WHITE, 0.4) if tem else MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, w)


func _vai(i: int) -> void:
	if i != idx:
		idx = i
		m.sfx("menu_move", -6.0)
		_marca()


func _vai_rank(r: int) -> void:
	if r != rank:
		rank = r
		m.sfx("menu_move", -6.0)
		_cartoes()


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if clique_aba >= 0 or n.aba != 0:
		_vai_rank(clique_aba if clique_aba >= 0 else posmod(rank + n.aba, abas.size()))
		clique_aba = -1
		clique = -1
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		clique = -1
		if not _aberto():
			m.sfx("menu_move", -2.0, 0.0, 0.6)
			return
		m.sfx("system")
		m.contrato.escolhe(Contratos.aberto)
	elif n.dir.x != 0:  # passar da borda troca de rank
		var c: int = idx % 3 + n.dir.x
		if c < 0 or c > 2:
			idx = idx / 3 * 3 + (2 if c < 0 else 0)
			_vai_rank(posmod(rank + n.dir.x, abas.size()))
		else:
			_vai(idx + n.dir.x)
	elif n.dir.y != 0:
		_vai((idx + 3) % 6)
	elif n.back:
		m.sfx("menu_ok")
		m.contrato = null
		m.escolhe_modo(Modo.DESAFIOS)
