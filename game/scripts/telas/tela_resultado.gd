class_name TelaResultado
extends Tela
## Fim da luta: arte e frase de quem venceu, os numeros dos dois lados e o que fazer agora.

var idx := 0
var ops: Array = []
var bts: Array = []
var clique := -1
var arte: TextureRect
var arte_x := 0.0
var t := 0.0
var licao := {}  # o golpe que mais tirou vida de quem perdeu para a CPU (scripts/licao.gd)
var treina := false  # ha o botao de treinar contra ele, o segundo


func abrir() -> void:
	var w: Fighter = m.match_winner
	var cor: Color = w.data.color
	m.hud.visible = false
	m.overlay.visible = false
	m.shade_in(raiz, 0.62)
	MenuPecas.rodape(raiz, cor)
	var palco := MenuPecas.palco(raiz)
	arte = m._art(palco, w.data.id, m.zoom_ate(w.data.id, 720.0), false, w.cor)
	arte_x = 340 - arte.size.x * 0.5
	arte.position = Vector2(arte_x - 90.0, 812 - arte.size.y)
	var hist: bool = m.game_mode == Modo.HISTORIA
	var perdeu: bool = m.game_mode in [Modo.CPU, Modo.HISTORIA, Modo.SOMBRA] and w.pid == 1
	m.lbl(palco, "DERROTA" if perdeu else "VITÓRIA", 84, Vector2(690, 18), Color(1.0, 0.45, 0.4) if perdeu else cor.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var quem := "Jogador %d" % (w.pid + 1) if w.controller == null else "CPU"
	m.lbl(palco, "%s vence  (%s)" % [w.data.name, quem], 30, Vector2(694, 134), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "“%s”" % Roster.VITORIA[w.data.id], 27, Vector2(694, 180), cor.lerp(Color.WHITE, 0.55), HORIZONTAL_ALIGNMENT_LEFT, 836)
	_numeros(palco)
	m.casa.mostra_placar(palco, Vector2(1170, 22))
	ops = ["Revanche", "Trocar lutador", "Menu principal"]
	if hist:
		var fim: bool = m.story_step == m.story_foes.size() - 1
		ops[0] = "Tentar de novo" if perdeu else "Ver o final" if fim else "Continuar a história"
	elif m.game_mode == Modo.CPU_CPU:
		ops[1] = "Outra dupla"
	if m.licao.perdeu():
		licao = m.licao.pior()
	if not licao.is_empty():
		_derrubou(palco)
		treina = m.game_mode in [Modo.CPU, Modo.SOMBRA]
		if treina:
			ops.insert(1, "Treinar contra isso")
	var passo := 50 if treina else 60
	for i in ops.size():
		var b := MenuPecas.botao(palco, m, ops[i], Rect2(694, 626 + i * passo if treina else 632 + i * passo, 620 if licao.is_empty() else 390, passo - 6), 28 if treina else 31)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == 0
		bts.append(b)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "seleção"]], 838)


func fechar() -> void:
	m.hud.visible = true
	m.overlay.visible = true


## Ao lado dos botoes: o golpe, quantas vezes entrou e a resposta.
func _derrubou(palco: Control) -> void:
	var r := Rect2(1104, 626, 426, 194)
	var cor := Color(1.0, 0.55, 0.45)
	MenuPecas.painel(palco, r, cor, 0.9, false)
	var nome := Treino.nome(m.fighters[1], licao.id)
	var tam := 26
	while tam > 18 and m.font_bold.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > r.size.x - 36:
		tam -= 1
	m.lbl(palco, nome, tam, r.position + Vector2(18, 10), cor.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36, true)
	m.lbl(palco, "Entrou %d vezes e tirou %d de vida." % [licao.vezes, roundi(licao.dano)], 21, r.position + Vector2(18, 48), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)
	m.lbl(palco, m.licao.resposta(licao), 23, r.position + Vector2(18, 82), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)


func _numeros(palco: Control) -> void:
	var r := Rect2(694, 270, 836, 340)
	MenuPecas.painel(palco, r, m.CYAN, 0.9, false)
	for p in 2:
		var f: Fighter = m.fighters[p]
		var al := HORIZONTAL_ALIGNMENT_LEFT if p == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		m._face(palco, f.data.id, Vector2(710 if p == 0 else 1450, 280), 64.0, p == 1, f.cor)
		m.lbl(palco, f.data.name, 25, Vector2(788 if p == 0 else 1130, 294), f.data.color.lerp(Color.WHITE, 0.35), al, 306, true)
	m.lbl(palco, "%d – %d" % [m.fighters[0].rounds_won, m.fighters[1].rounds_won], 40, Vector2(r.position.x, 282), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	var e: Array = m.est
	var l := [["Dano causado", "dano"], ["Golpes certos", "golpes"], ["Maior combo", "combo"], ["Horas Perdidas", "perfeitas"], ["Contragolpes", "contras"], ["Supremas", "supremas"]]
	for i in l.size():
		var y := 352.0 + i * 42.0
		var a := float(e[0][l[i][1]])
		var b := float(e[1][l[i][1]])
		m.lbl(palco, l[i][0], 23, Vector2(r.position.x, y), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		var maior := maxf(maxf(a, b), 1.0)
		for p in 2:
			var v := a if p == 0 else b
			var cor: Color = m.fighters[p].data.color
			m.lbl(palco, str(roundi(v)), 26, Vector2(716, y - 2), Color.WHITE if v == maxf(a, b) and v > 0.0 else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT if p == 0 else HORIZONTAL_ALIGNMENT_RIGHT, 792, true)
			var c := 190.0 * v / maior
			MenuPecas.retangulo(palco, Rect2(800 if p == 0 else 1424 - c, y + 13, c, 8), Color(cor, 0.85))


func _vai(i: int) -> void:
	if i == idx:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(delta: float) -> void:
	t = minf(1.0, t + MenuPecas.dt(delta) * 3.2)
	arte.position.x = roundf(arte_x - 90.0 * pow(1.0 - t, 3.0))
	arte.modulate.a = t
	var n: Dictionary = m.ctl.nav()
	if n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, ops.size()))
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		m.sfx("menu_ok")
		if treina and idx == 1:
			m.licao.treina(licao)
			return
		match idx - int(treina and idx > 1):
			0:
				if m.game_mode == Modo.HISTORIA:
					m._story_continue()
				else:
					m.start_match()
			1: m.escolhe_modo(Modo.CPU_CPU) if m.game_mode == Modo.CPU_CPU else m._back_to_select()
			2: m.go_mode()
	elif n.back:
		m.sfx("menu_ok")
		m._back_to_select()
