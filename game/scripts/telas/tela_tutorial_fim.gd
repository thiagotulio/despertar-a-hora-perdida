class_name TelaTutorialFim
extends Tela
## Fim do tutorial: parabens e para onde ir.

var idx := 0
var bts: Array = []
var clique := -1
var ops: Array = []


func abrir() -> void:
	var d: Dictionary = m.fighters[0].data
	m.hud.visible = false
	m.overlay.visible = false
	m.shade_in(raiz, 0.7)
	MenuPecas.rodape(raiz, d.color)
	var palco := MenuPecas.palco(raiz)
	var arte: TextureRect = m._art(palco, d.id, m.zoom_ate(d.id, 700.0), false)
	arte.position = Vector2(340 - arte.size.x * 0.5, 812 - arte.size.y)
	var avancado := m.aula is TutorialAvancado
	m.lbl(palco, "AVANÇADO COMPLETO" if avancado else "TUTORIAL COMPLETO", 70 if avancado else 76, Vector2(690, 90), d.color.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "Agora você conhece as regras do meio da luta: escape, contragolpe, assinatura, defesa quebrada, Ruptura e parede. Os Desafios ensinam combos de cada lutador." if avancado else "Você já sabe o que importa: combo, defesa, agarrão, queda e Despertar. O resto está em Como Jogar, e a parte avançada ensina as regras do meio da luta.", 28, Vector2(694, 206), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 820)
	ops = ["Lutar contra a CPU", "Repetir o tutorial", "Menu principal"]
	if not avancado:
		ops.push_front("Tutorial avançado")
	for i in ops.size():
		var b := MenuPecas.botao(palco, m, ops[i], Rect2(694, 420 + i * 70, 620, 60), 33)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == 0
		bts.append(b)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "menu"]], 838)
	m.play_music("vitoria")


func fechar() -> void:
	m.hud.visible = true
	m.overlay.visible = true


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
		var i := idx
		var op: String = ops[i]
		if op in ["Tutorial avançado", "Repetir o tutorial"]:
			if op == "Tutorial avançado":
				TutorialAvancado.avancado = true
			m.start_match()
			return
		m.sai_da_luta(true)
		if op == "Lutar contra a CPU":
			m.escolhe_modo(Modo.CPU)
	elif n.back:
		m.sfx("menu_ok")
		m.sai_da_luta(true)
