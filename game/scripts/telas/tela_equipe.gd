class_name TelaEquipe
extends Tela
## Entrada do modo Equipe 3 contra 3: um ou dois jogadores, e as regras ao lado.

const AZUL := Color(0.35, 0.85, 1.0)
const VERMELHO := Color(1.0, 0.42, 0.42)
const REGRAS := [
	["Três por equipe", "A ordem da escolha é a ordem de entrada."],
	["Um round por luta", "Quem perde sai, e o próximo entra na hora."],
	["Quem vence fica", "Com a vida e a mana que sobraram. Vencer rápido cura mais."],
	["Peça ajuda", "O próximo da equipe salta, bate e sai. Custa 1 barra e recarrega em 8 s."],
	["Quem entra depois", "Chega com uma barra de mana."],
	["Empatou?", "Os dois saem. Entre os dois últimos, há desempate."],
]
static var idx := 0
var cartas: Array = []
var clique := -1


func abrir() -> void:
	MenuPecas.fundo(raiz, "forja", AZUL, false, 0.42)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "EQUIPE 3 CONTRA 3", 64, Vector2(80, 30), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "Monte uma equipe de três. Vence quem derrubar os três do outro lado.", 27, Vector2(82, 122), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 880)
	var txt := [["1 JOGADOR", "Você contra uma equipe sorteada da CPU.", ["seo", "nara", "park"]], ["2 JOGADORES", "Cada um monta a sua equipe, com o próprio controle.", ["yoon", "do", "elia"]]]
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
		var cor: Color = [AZUL, VERMELHO][i]
		var pn := MenuPecas.painel(no, Rect2(0, 0, 880, 270), cor, 0.92)
		for k in 3:
			var q := Vector2(26 + k * 122, 76)
			MenuPecas.retangulo(no, Rect2(q, Vector2(114, 114)), Color(cor, 0.25))
			m._face(no, txt[i][2][k], q + Vector2(3, 3), 108.0, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.lbl(no, txt[i][0], 48, Vector2(410, 50), cor.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, txt[i][1], 28, Vector2(412, 126), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 440)
		cartas.append([no, pn])
	MenuPecas.painel(palco, Rect2(1000, 60, 520, 732), m.CYAN, 0.9)
	m.lbl(palco, "COMO FUNCIONA", 32, Vector2(1030, 80), m.CYAN.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	for i in REGRAS.size():
		var y := 142.0 + i * 107.0
		MenuPecas.retangulo(palco, Rect2(1030, y + 6, 5, 88), Color(m.CYAN, 0.6))
		m.lbl(palco, REGRAS[i][0], 27, Vector2(1052, y), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(palco, REGRAS[i][1], 23, Vector2(1052, y + 38), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 446)
	var ic: ControleIcone = m.ctl.icone(palco, "ajuda", Vector2(0, 142 + 3 * 107), 36.0)
	ic.position.x = 1500 - ic.size.x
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
		m.equipe = Equipe.new(m, idx + 1)
		m.go_select()
	elif n.dir != Vector2i.ZERO:
		_vai(1 - idx)
	elif n.back:
		m.go_mode()
