class_name TelaEquipeMonta
extends Tela
## Escolha das equipes: a grade no meio e as tres vagas de cada lado. Em dois jogadores, os dois escolhem ao mesmo tempo.

const X := [40.0, 1080.0]
const W := 480.0
const Y := 112.0
const ALT := 226.0
var e: Equipe
var palco: Control
var lados: Array = [null, null]
var cartas: Array = []
var cur := [0, 0]
var n := 0
var cols := 4
var clique := -1
var veste := []             # [lado, cor] clicada


func abrir() -> void:
	e = m.equipe
	n = m.n_play()
	cols = 4 if n <= 16 else 6
	MenuPecas.fundo(raiz, "forja", TelaEquipe.AZUL, false, 0.34)
	MenuPecas.rodape(raiz, m.CYAN)
	palco = MenuPecas.palco(raiz)
	m.lbl(palco, "MONTE SUA EQUIPE" if e.n == 1 else "MONTEM AS EQUIPES", 42, Vector2(0, 16), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	for p in 2:
		lados[p] = Control.new()
		lados[p].mouse_filter = Control.MOUSE_FILTER_IGNORE
		palco.add_child(lados[p])
		if p < e.n:
			while e.times[p].size() >= Equipe.TAM:  # voltou da tela seguinte: refaz so o ultimo
				m.sel[p] = e.times[p].pop_back()
				m.cor[p] = e.roupas[p].pop_back()
			cur[p] = m.sel[p]
	_grade()
	for p in 2:
		_lado(p)
	_marca()
	m.ctl.dicas(palco, [["dir", "cada um escolhe a sua" if e.n == 2 else "escolhe"], ["ok", "põe na equipe"], ["aba", "cor da roupa"], ["back", "tira o último"]], 838)


func _grade() -> void:
	var tam := 112.0 if cols == 4 else 80.0
	var gap := tam + 8.0
	for i in n:
		var na_fila := mini(cols, n - i / cols * cols)
		var c := Carta.new()
		c.position = Vector2(804 - na_fila * gap * 0.5 + i % cols * gap, 124 + i / cols * gap)
		c.size = Vector2(tam, tam)
		c.fonte = m.font_bold
		c.cor = Roster.LIST[i].color
		c.tex = SpriteBody.portrait(Roster.LIST[i].id)
		palco.add_child(c)
		c.gui_input.connect(func(ev: InputEvent) -> void:  # o mouse e do primeiro jogador que ainda escolhe
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
				_vai(_mouse(), i)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				clique = i)
		cartas.append(c)


func _mouse() -> int:
	return 1 if e.n == 2 and cheia(0) else 0


func cheia(p: int) -> bool:
	return e.times[p].size() >= Equipe.TAM


func _marca() -> void:
	for i in cartas.size():
		var q := []
		var v := [0, 0]
		for p in e.n:
			if cur[p] == i and not cheia(p):
				q.append("P%d" % (p + 1))
			v[p] = e.times[p].find(i) + 1
		cartas[i].quem = q
		cartas[i].vez = v
		cartas[i].queue_redraw()


## As tres vagas de um lado. A vaga aberta mostra quem esta no cursor.
func _lado(p: int) -> void:
	var no: Control = lados[p]
	for c in no.get_children():
		c.queue_free()
	var tom: Color = [TelaEquipe.AZUL, TelaEquipe.VERMELHO][p]
	var cpu: bool = p >= e.n
	var papel := "EQUIPE DA CPU" if cpu else "SUA EQUIPE" if e.n == 1 else "JOGADOR %d" % (p + 1)
	if not cpu and cheia(p):
		papel += "  •  PRONTO"
	m.lbl(no, papel, 27, Vector2(X[p], 72), tom.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_LEFT if p == 0 else HORIZONTAL_ALIGNMENT_RIGHT, W, true)
	for k in Equipe.TAM:
		var r := Rect2(X[p], Y + k * (ALT + 12), W, ALT)
		var posto: bool = not cpu and k < e.times[p].size()
		var vez: bool = not cpu and k == e.times[p].size()
		if not posto and not vez:
			MenuPecas.painel(no, r, tom if cpu else Color(0.45, 0.55, 0.68), 0.8, false)
			m.lbl(no, "?" if cpu else str(k + 1), 110, r.position + Vector2(0, 28), Color(tom, 0.75) if cpu else Color(1, 1, 1, 0.2), HORIZONTAL_ALIGNMENT_CENTER, W, true)
			if cpu and k == 0:
				m.lbl(no, "Sorteada quando a sua ficar pronta", 22, r.position + Vector2(0, 178), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, W)
			continue
		var i: int = e.times[p][k] if posto else cur[p]
		var c: int = e.roupas[p][k] if posto else m.cor[p]
		var d: Dictionary = Roster.LIST[i]
		var ja: bool = vez and i in e.times[p]
		MenuPecas.painel(no, r, d.color if posto else tom, 0.92, vez)
		var o := r.position
		MenuPecas.retangulo(no, Rect2(o + Vector2(20, 20), Vector2(156, 156)), Color(d.color, 0.3))
		var rosto := m._face(no, d.id, o + Vector2(23, 23), 150.0, p == 1, c)
		rosto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ja:
			rosto.modulate = Color(0.4, 0.42, 0.5)
		m.lbl(no, ["ABRE A LUTA", "ENTRA EM SEGUNDO", "FECHA A EQUIPE"][k], 19, o + Vector2(196, 16), tom.lerp(Color.WHITE, 0.25), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, d.name, 34, o + Vector2(196, 40), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, "Já está na equipe" if ja else d.title, 21, o + Vector2(196, 86), Color(1.0, 0.6, 0.45) if ja else d.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, W - 206)
		for s in 3:
			var y := o.y + 118 + s * 20
			m.lbl(no, ["força", "velocidade", "alcance"][s], 15, Vector2(o.x + 196, y - 4), MenuPecas.FRACO)
			for q in 5:
				MenuPecas.retangulo(no, Rect2(o.x + 296 + q * 19, y + 3, 15, 9), d.color if q < d.stats[s] else Color(1, 1, 1, 0.14))
		if vez:
			_amostras(no, p, d.id, o + Vector2(196, 188))
		else:
			m.lbl(no, Cores.nome(d.id, c), 18, o + Vector2(196, 186), MenuPecas.FRACO)


func _amostras(no: Control, p: int, id: String, o: Vector2) -> void:
	var total := Cores.total(m, id)
	for k in total:
		var q := Rect2(o + Vector2(k * 26 + 3, 0), Vector2(20, 20))
		MenuPecas.retangulo(no, q.grow(3), Color.WHITE if k == m.cor[p] else Color(0, 0, 0, 0.7))
		var c := MenuPecas.retangulo(no, q, Cores.amostra(id, k))
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				veste = [p, k])
	m.lbl(no, Cores.nome(id, m.cor[p]), 18, o + Vector2(total * 26 + 8, -3), MenuPecas.TEXTO)


func _anda(i: int, d: Vector2i) -> int:
	if d.x != 0:
		return posmod(i + d.x, n)
	return mini(posmod(i / cols + d.y, ceili(n / float(cols))) * cols + i % cols, n - 1)


func _vai(p: int, i: int) -> void:
	if i == cur[p] or cheia(p):
		return
	cur[p] = i
	m.sel[p] = i
	m.cor[p] = m.cor_de(p)
	m.sfx("menu_move", -6.0)
	_lado(p)
	_marca()


func _veste(p: int, passo: int) -> void:
	if cheia(p):
		return
	m.cor[p] = posmod(m.cor[p] + passo, Cores.total(m, Roster.LIST[cur[p]].id))
	if p == 0:
		m.cor_pref[Roster.LIST[cur[0]].id] = m.cor[0]
	m.sfx("menu_move", -6.0)
	_lado(p)


## Poe quem esta no cursor na equipe. true = todas prontas, e a tela ja mudou.
func _poe(p: int) -> bool:
	if cheia(p):
		return false
	if cur[p] in e.times[p]:
		m.sfx("menu_move", -6.0, 0.0, 0.6)
		return false
	e.times[p].append(cur[p])
	e.roupas[p].append(m.cor[p])
	m.sfx("menu_ok")
	m.vozes.fala([[Roster.LIST[cur[p]].id, "escolha"]])
	if cheia(0) and (e.n == 1 or cheia(1)):
		if e.n == 1:
			e.sorteia()
		e.comeca()
		if e.n == 1:
			m.go_diff()
		else:
			m.go_stage()
		return true
	_lado(p)
	_marca()
	return false


func _tira(p: int) -> void:
	if e.times[p].is_empty():
		return
	cur[p] = e.times[p].pop_back()
	m.sel[p] = cur[p]
	m.cor[p] = e.roupas[p].pop_back()
	m.sfx("menu_move", -6.0)
	_lado(p)
	_marca()


func tick(_delta: float) -> void:
	var ns := [m.ctl.nav(0 if e.n == 2 else -1)]
	if e.n == 2:
		ns.append(m.ctl.nav(1))
	if not veste.is_empty():
		_veste(veste[0], veste[1] - m.cor[veste[0]])
		veste = []
	if clique >= 0:
		var c := clique
		clique = -1
		var p := _mouse()
		_vai(p, c)
		if _poe(p):
			return
	for p in ns.size():
		if ns[p].back:
			if e.times[0].is_empty() and (e.n == 1 or e.times[1].is_empty()):
				m.sfx("menu_ok")
				m.escolhe_modo(Modo.EQUIPE)
				return
			# o P2 no teclado nao tem botao de voltar: sem nada seu para tirar, o P1 tira o dele, senao ninguem sai
			_tira(1 if p == 0 and e.times[0].is_empty() and m.ctl.controle_de(1) == Controle.TECLADO else p)
		elif cheia(p):
			continue
		elif ns[p].aba != 0:
			_veste(p, ns[p].aba)
		elif ns[p].dir != Vector2i.ZERO:
			_vai(p, _anda(cur[p], ns[p].dir))
		elif ns[p].ok and _poe(p):
			return


## Retrato da grade com a ordem de entrada: o numero de P1 embaixo a esquerda, o de P2 a direita.
class Carta extends TelaSelecao.Carta:
	var vez := [0, 0]

	func _draw() -> void:
		super()
		for p in 2:
			if vez[p] > 0:
				var o := Vector2(5 if p == 0 else size.x - 33, size.y - 33)
				draw_rect(Rect2(o, Vector2(28, 28)), [TelaEquipe.AZUL, TelaEquipe.VERMELHO][p])
				draw_string(fonte, o + Vector2(0, 22), str(vez[p]), HORIZONTAL_ALIGNMENT_CENTER, 28, 22, Color(0.02, 0.03, 0.08))
