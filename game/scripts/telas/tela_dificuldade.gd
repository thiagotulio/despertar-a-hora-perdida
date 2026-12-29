class_name TelaDificuldade
extends Tela
## Escolha da dificuldade (m.diff): quatro cartoes lado a lado.

const VISUAL := [["gato", Color(0.4, 0.95, 0.65)], ["park", Color(1.0, 0.78, 0.3)], ["nara", Color(1.0, 0.32, 0.36)], ["sori", Color(0.74, 0.42, 1.0)]]
const LARG := 350.0
const Y := 196.0
var cartas: Array = []
var fundo: MenuPecas.Fundo
var clique := -1


func abrir() -> void:
	limpa()
	cartas.clear()
	var heroi: Dictionary = Roster.LIST[m.sel[0]]
	fundo = MenuPecas.fundo(raiz, Roster.STAGES[Roster.HOME[m.sel[0]]].id, VISUAL[m.diff][1], false, 0.42)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "DIFICULDADE", 58, Vector2(0, 36), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.lbl(palco, "%s   •   %s" % ["Torneio" if m.torneio else "Equipe 3 contra 3" if m.equipe else "História" if m.game_mode == Modo.HISTORIA else "Sua Sombra" if m.game_mode == Modo.SOMBRA else "1 jogador vs CPU", heroi.name], 26, Vector2(0, 116), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	for i in Roster.DIFFS.size():
		cartas.append(_carta(palco, i))
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]], 838)
	_marca()
	for i in cartas.size():
		cartas[i].no.position.y = _alvo(i)


func _carta(palco: Control, i: int) -> Dictionary:
	var d: Dictionary = Roster.DIFFS[i]
	var cor: Color = VISUAL[i][1]
	var no := Control.new()
	no.position = Vector2(70 + i * (LARG + 20), Y)
	no.size = Vector2(LARG, 590)
	palco.add_child(no)
	no.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
			_vai(i)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clique = i)
	var pn := MenuPecas.painel(no, Rect2(0, 0, LARG, 590), cor, 0.94)
	var janela := Control.new()  # recorta o lutador
	janela.clip_contents = true
	janela.position = Vector2(4, 18)
	janela.size = Vector2(LARG - 8, 262)
	janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(janela)
	MenuPecas.retangulo(janela, Rect2(Vector2.ZERO, janela.size), Color(cor, 0.1))
	var a: TextureRect = m._art(janela, VISUAL[i][0], 3.0, false)
	a.position = Vector2(roundf(janela.size.x * 0.5 - a.size.x * 0.5), 14)
	MenuPecas.retangulo(no, Rect2(4, 280, LARG - 8, 3), cor)
	m.lbl(no, d.name, 46, Vector2(0, 292), cor.lerp(Color.WHITE, 0.25), HORIZONTAL_ALIGNMENT_CENTER, LARG, true)
	m.lbl(no, d.desc, 26, Vector2(26, 358), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, LARG - 52)
	m.lbl(no, "Habilidade da CPU", 22, Vector2(28, 458), MenuPecas.FRACO)
	m.lbl(no, "%d%%" % roundi(d.level * 100), 22, Vector2(28, 458), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, LARG - 56, true)
	MenuPecas.barra(no, Rect2(28, 494, LARG - 56, 10), d.level, cor)
	m.lbl(no, "Dano da CPU", 22, Vector2(28, 516), MenuPecas.FRACO)
	m.lbl(no, "%d%%" % roundi(d.dmg * 100), 22, Vector2(28, 516), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, LARG - 56, true)
	MenuPecas.barra(no, Rect2(28, 552, LARG - 56, 10), d.dmg / 1.15, cor)
	return {"no": no, "painel": pn}


func _alvo(i: int) -> float:
	return Y - 16.0 if i == m.diff else Y + 10.0


func _marca() -> void:
	for i in cartas.size():
		var on: bool = i == m.diff
		cartas[i].no.modulate = Color.WHITE if on else Color(0.6, 0.63, 0.7)
		cartas[i].painel.forte = on
		cartas[i].painel.queue_redraw()


func _vai(i: int) -> void:
	if i == m.diff:
		return
	m.diff = i
	m.sfx("menu_move", -6.0)
	fundo.cor_alvo = VISUAL[i][1]
	_marca()


func tick(delta: float) -> void:
	for i in cartas.size():
		var no: Control = cartas[i].no
		no.position.y = lerpf(no.position.y, _alvo(i), minf(1.0, MenuPecas.dt(delta) * 18.0))
	var n: Dictionary = m.ctl.nav()
	var passo: int = n.dir.x if n.dir.x != 0 else n.dir.y
	if clique >= 0:
		_vai(clique)
		m.sfx("menu_ok")
		m.dificuldade_ok()
	elif passo != 0:
		_vai(posmod(m.diff + passo, Roster.DIFFS.size()))
	elif n.ok:
		m.sfx("menu_ok")
		m.dificuldade_ok()
	elif n.back:
		m.go_select()
