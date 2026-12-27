class_name TelaDesafios
extends Tela
## Entrada dos desafios: os combos de cada lutador ou os contratos da guilda.

static var idx := 0
var cartas: Array = []
var clique := -1


func abrir() -> void:
	MenuPecas.fundo(raiz, "ameixeiras", Contratos.OURO, false, 0.42)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "DESAFIOS", 64, Vector2(80, 30), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "Treine a mão com os combos, ou aceite um serviço da guilda.", 27, Vector2(82, 122), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 1200)
	var feitos := 0
	for d in Roster.LIST:
		feitos += m.trials_done.get(d.id, []).size()
	var txt := [
		["COMBOS", "Oito combos com cada lutador, do mais fácil ao mais longo. O jogo mostra como se faz.", ["mae", "park", "seo"], "%d de %d concluídos" % [feitos, Desafios.LIST.size() * Roster.LIST.size()], feitos / float(Desafios.LIST.size() * Roster.LIST.size())],
		["CONTRATOS", "Vinte e quatro serviços da guilda, em quatro ranks. Cada um tem uma condição e três estrelas.", ["nara", "cheol", "gato"], "%d de %d estrelas" % [Contratos.total(m.contratos_rec), ContratosLista.LISTA.size() * 3], Contratos.total(m.contratos_rec) / float(ContratosLista.LISTA.size() * 3)],
	]
	for i in 2:
		var no := Control.new()
		no.position = Vector2(80, 214 + i * 300)
		no.size = Vector2(1440, 280)
		palco.add_child(no)
		no.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
				_vai(i)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				clique = i)
		var cor: Color = [m.CYAN, Contratos.OURO][i]
		var pn := MenuPecas.painel(no, Rect2(0, 0, 1440, 280), cor, 0.92)
		for k in 3:
			var q := Vector2(34 + k * 152, 68)
			MenuPecas.retangulo(no, Rect2(q, Vector2(144, 144)), Color(cor, 0.22))
			m._face(no, txt[i][2][k], q + Vector2(6, 6), 132.0, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.lbl(no, txt[i][0], 52, Vector2(530, 34), cor.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, txt[i][1], 28, Vector2(532, 112), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 860)
		MenuPecas.barra(no, Rect2(534, 226, 420, 12), txt[i][4], cor)
		m.lbl(no, txt[i][3], 25, Vector2(976, 212), cor.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		cartas.append([no, pn])
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]], 838)
	_marca()


func _marca() -> void:
	for i in 2:
		cartas[i][0].modulate = Color.WHITE if i == idx else Color(0.5, 0.54, 0.62)
		cartas[i][1].forte = i == idx
		cartas[i][1].queue_redraw()


func _vai(i: int) -> void:
	if i != idx:
		idx = i
		m.sfx("menu_move", -6.0)
		_marca()


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		m.sfx("menu_ok")
		if idx == 0:
			m.go_select()
		else:
			m.contrato = Contratos.new(m)
			m.contrato.abre_lista()
	elif n.dir != Vector2i.ZERO:
		_vai(1 - idx)
	elif n.back:
		m.go_mode()
