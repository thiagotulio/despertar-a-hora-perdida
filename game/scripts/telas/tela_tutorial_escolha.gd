class_name TelaTutorialEscolha
extends Tela
## TUTORIAL no menu: basico ou avancado, com o que ja foi concluido.

var idx := 0
var bts: Array = []
var clique := -1


func abrir() -> void:
	var cor: Color = Roster.LIST[0].color
	MenuPecas.fundo(raiz, "rooftop", cor)
	MenuPecas.rodape(raiz, cor)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "TUTORIAL", 72, Vector2(0, 130), cor.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var partes := [["Básico", "basico", "%d lições: andar, combo, defesa, agarrão e Despertar." % Tutorial.LIST.size()],
		["Avançado", "avancado", "%d lições: escape, contragolpe, Ruptura, parede e mais." % TutorialAvancado.AVANCADAS.size()]]
	idx = 1 if TutorialAvancado.feito_em(m, "basico") and not TutorialAvancado.feito_em(m, "avancado") else 0
	for i in partes.size():
		var y := 290.0 + i * 170.0
		MenuPecas.painel(palco, Rect2(380, y - 14, 840, 150), cor, 0.92)
		var b := MenuPecas.botao(palco, m, partes[i][0], Rect2(400, y, 500, 60), 36)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == idx
		bts.append(b)
		var ok := TutorialAvancado.feito_em(m, partes[i][1])
		m.lbl(palco, "CONCLUÍDO" if ok else "A FAZER", 26, Vector2(920, y + 14), HudLuta.OURO if ok else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_RIGHT, 280, true)
		m.lbl(palco, partes[i][2], 25, Vector2(410, y + 78), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 790)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]], 838)


func _vai(i: int) -> void:
	if i == idx:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, bts.size()))
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		m.sfx("menu_ok")
		TutorialAvancado.avancado = idx == 1
		m.escolhe_modo(Modo.TUTORIAL)
	elif n.back:
		m.sfx("menu_ok")
		sai()
