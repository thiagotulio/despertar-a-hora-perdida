class_name TelaTipo
extends Tela
## Xbox ou PlayStation? Muda os botoes mostrados no jogo todo e leva para ensinar um controle generico.

const TIPOS := ["xbox", "ps"]
const NOMES := ["XBOX", "PLAYSTATION"]
const DESC := ["Letras A B X Y, LB e RB.\nAnalógico esquerdo em cima.", "Xis, bolinha, quadrado e triângulo.\nOs dois analógicos embaixo."]
const ACOES := [["light", "Fraco"], ["heavy", "Forte"], ["special", "Habilidade"], ["up", "Pular"], ["down", "Defender"], ["ult", "Suprema"], ["special2", "2ª habilidade"], ["throw", "Agarrar"]]
const W := 620.0

var dev: int            # controle perguntado; -9 = o que estiver em uso
var primeira: bool
var recado: String
var idx := 0            # 0 xbox, 1 playstation, 2 ensinar, 3 esquecer
var lado := 0
var cartas: Array = []
var bts: Array = []
var clique := -1


func _init(v := Callable(), d := -9, nova := false, r := "") -> void:
	super(v)
	dev = d
	primeira = nova
	recado = r


func abrir() -> void:
	var c: Controle = m.ctl
	if not c.nomes.has(dev):
		dev = Controle.TECLADO
		for d in [c.ultimo, c.vaga[0], c.vaga[1]] + c.nomes.keys():
			if d != Controle.TECLADO and c.apertado.has(d):
				dev = d
				break
	idx = 1 if (c.familia(dev) if dev != Controle.TECLADO else c.icones) == "ps" else 0
	lado = idx
	desenha()


func desenha() -> void:
	limpa()
	cartas.clear()
	bts.clear()
	var c: Controle = m.ctl
	m.shade_in(raiz, 0.9)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "QUAL É O SEU CONTROLE?", 48, Vector2(0, 24), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var t := "Nenhum controle ligado. A escolha vale para o próximo que você ligar."
	if dev != Controle.TECLADO:
		t = "Escolha pelo formato e pelos símbolos dos botões, mesmo que a marca seja outra."
	m.lbl(palco, recado if recado != "" else t, 24, Vector2(0, 92), Color(0.55, 1.0, 0.75) if recado != "" else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 1600)
	for i in 2:
		cartas.append(_carta(palco, i))
	var l := ["Botões trocados ou sem resposta? Ensinar os botões"]
	if dev != Controle.TECLADO and c.mapas.has(c.chave(dev)):
		l.append("Esquecer os botões ensinados")
	for i in l.size():
		var b := MenuPecas.botao(palco, m, l[i], Rect2(400, 722 + i * 50, 800, 44), 25, true)
		b.apontou.connect(_vai.bind(2 + i))
		b.clicou.connect(func() -> void: clique = 2 + i)
		bts.append(b)
	c.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]], 842)
	_marca()


func _carta(palco: Control, i: int) -> Control:
	var no := Control.new()
	no.position = Vector2(160 + i * (W + 40), 142)
	no.size = Vector2(W, 560)
	palco.add_child(no)
	no.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
			_vai(i)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clique = i)
	no.set_meta("painel", MenuPecas.painel(no, Rect2(0, 0, W, 560), m.CYAN, 0.94))
	m.lbl(no, NOMES[i], 38, Vector2(0, 16), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, W, true)
	var d := ControleDesenho.new()
	d.ctl = m.ctl
	d.fam = TIPOS[i]
	d.legendas = false
	d.scale = Vector2(0.88, 0.88)
	d.position = Vector2(W * 0.5, 222)
	no.add_child(d)
	m.lbl(no, DESC[i], 20, Vector2(20, 354), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, W - 40)
	for k in ACOES.size():
		var o := Vector2(66 + k / 4 * 270, 418 + k % 4 * 34)
		var ic := ControleIcone.new()
		ic.ctl = m.ctl
		ic.fam = TIPOS[i]
		ic.acao = ACOES[k][0]
		ic.alt = 28.0
		no.add_child(ic)
		ic.refaz()
		ic.position = o + Vector2(24 - ic.size.x * 0.5, 0)
		m.lbl(no, ACOES[k][1], 21, o + Vector2(62, 0), MenuPecas.TEXTO)
	return no


func _marca() -> void:
	for i in 2:
		cartas[i].modulate = Color.WHITE if i == idx else Color(0.55, 0.58, 0.66)
		var p: MenuPecas.Painel = cartas[i].get_meta("painel")
		p.forte = i == idx
		p.queue_redraw()
	for i in bts.size():
		bts[i].escolhido = idx == 2 + i


func _vai(i: int) -> void:
	if i == idx:
		return
	idx = i
	if i < 2:
		lado = i
	m.sfx("menu_move", -6.0)
	_marca()


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if clique >= 0:
		_vai(clique)
		clique = -1
		_confirma()
	elif n.ok or not m.paused and m.ctl.pausa() >= 0 and not n.back:  # START tambem confirma: o A pode estar trocado
		_confirma()
	elif n.back:
		m.sfx("menu_ok")
		sai()
	elif n.dir.x != 0:
		if idx < 2:
			_vai(posmod(idx + n.dir.x, 2))
	elif n.dir.y != 0:
		var total := 1 + bts.size()
		var l := posmod((0 if idx < 2 else idx - 1) + n.dir.y, total)
		_vai(lado if l == 0 else l + 1)


func _confirma() -> void:
	m.sfx("menu_ok")
	var c: Controle = m.ctl
	match idx:
		2:
			m.abre(TelaEnsina.new(volta, dev))
		3:
			c.define_mapa(dev, {})
			m.aj.salva()
			recado = "Botões esquecidos. O controle voltou ao normal."
			idx = lado
			desenha()
		_:
			c.define_tipo(dev, TIPOS[idx])
			m.aj.salva()
			sai()
