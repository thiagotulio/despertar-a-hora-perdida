class_name TelaTorneio
extends Tela
## Entrada do torneio: um ou dois jogadores, e o mural de quem ja venceu.

static var idx := 0
var cartas: Array = []
var clique := -1


func abrir() -> void:
	MenuPecas.fundo(raiz, "belfry", Color(1.0, 0.8, 0.35), false, 0.42)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "TORNEIO", 64, Vector2(80, 30), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "Oito lutadores, três fases, uma taça. A CPU fica mais forte a cada fase, e as outras vagas são sorteadas.", 27, Vector2(82, 122), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 880)
	var txt := [["1 JOGADOR", "Você contra sete rivais. Três vitórias e a taça é sua."], ["2 JOGADORES", "Cada um numa ponta da chave, com o próprio controle. Só se encontram na final."]]
	for i in 2:
		var no := Control.new()
		no.position = Vector2(80, 232 + i * 290)
		no.size = Vector2(880, 270)
		palco.add_child(no)
		no.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
				_vai(i)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				clique = i)
		var cor: Color = [Roster.LIST[m.sel[0]].color, Color(1.0, 0.8, 0.35)][i]
		var pn := MenuPecas.painel(no, Rect2(0, 0, 880, 270), cor, 0.92)
		var j := Control.new()
		j.clip_contents = true
		j.position = Vector2(6, 18)
		j.size = Vector2(380, 246)
		j.mouse_filter = Control.MOUSE_FILTER_IGNORE
		no.add_child(j)
		for k in range(i, -1, -1):
			var a: TextureRect = m._art(j, Roster.LIST[m.sel[k]].id, 2.0, k == 1)
			a.position = Vector2(roundf((190.0 if i == 0 else [120.0, 270.0][k]) - a.size.x * 0.5), 6)
		m.lbl(no, txt[i][0], 48, Vector2(410, 40), cor.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, txt[i][1], 28, Vector2(412, 116), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 440)
		cartas.append([no, pn])
	_mural(palco)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]], 838)
	_marca()


func _mural(palco: Control) -> void:
	var ouro := Color(1.0, 0.82, 0.35)
	var r := Rect2(1000, 60, 520, 742)
	MenuPecas.painel(palco, r, ouro, 0.9)
	var tot := Torneio.total(m)
	var t := Trofeu.new()
	t.position = Vector2(1260, 210)
	t.brilho = 1.0 if tot > 0 else 0.0
	palco.add_child(t)
	m.lbl(palco, "MURAL DE CAMPEÕES", 30, Vector2(1000, 318), ouro.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 520, true)
	var l := Roster.LIST.filter(func(d: Dictionary) -> bool: return Torneio.titulos(m, d.id) > 0)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Torneio.titulos(m, a.id) > Torneio.titulos(m, b.id))
	if l.is_empty():
		m.lbl(palco, "Ainda sem nomes. O primeiro pode ser o seu.", 26, Vector2(1040, 400), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 440)
	for i in mini(5, l.size()):
		var y := 376.0 + i * 72.0
		m._face(palco, l[i].id, Vector2(1036, y), 62.0, false)
		m.lbl(palco, l[i].name, 26, Vector2(1114, y + 14), l[i].color.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(palco, Torneio.conta(Torneio.titulos(m, l[i].id)), 24, Vector2(1300, y + 15), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 184, true)
	if tot > 0:
		m.lbl(palco, "%s ao todo, com %d de %d lutadores" % [Torneio.conta(tot), l.size(), Roster.LIST.size()], 22, Vector2(1000, 750), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 520)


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
		m.torneio = Torneio.new(m, idx + 1)
		m.go_select()
	elif n.dir != Vector2i.ZERO:
		_vai(1 - idx)
	elif n.back:
		m.go_mode()
