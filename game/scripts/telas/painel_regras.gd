class_name TelaRegras
extends Tela
## Painel das regras da casa, aberto na escolha da arena (scripts/regras_casa.gd).

const CHAVES := ["rounds", "tempo", "vida1", "vida2"]
const Y0 := 262.0
const PASSO := 76.0

var lin := 0      # 0 a 3 = regras; 4 = os dois botoes de baixo
var col := 1      # nos botoes: 0 = padrao, 1 = pronto
var faixa: ColorRect
var fichas: Array = []   # por regra, um botao por opcao
var baixo: Array = []
var clique: Array = []   # [linha, coluna] clicada


func abrir() -> void:
	m.shade_in(raiz, 0.55)
	var p := MenuPecas.palco(raiz)
	MenuPecas.painel(p, Rect2(250, 140, 1100, 620), m.CYAN, 0.96)
	m.lbl(p, "REGRAS DA CASA", 44, Vector2(250, 164), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1100, true)
	faixa = MenuPecas.retangulo(p, Rect2(274, Y0, 1052, 62), Color(m.CYAN, 0.14))
	var nomes := ["Rounds para vencer", "Tempo do round", "Vida do Jogador 1", "Vida do Jogador 2"]
	if m.game_mode == Modo.CPU:
		nomes[3] = "Vida da CPU"
	elif m.game_mode == Modo.CPU_CPU:
		nomes[2] = "Vida da CPU 1"
		nomes[3] = "Vida da CPU 2"
	for i in CHAVES.size():
		var y := Y0 + i * PASSO
		m.lbl(p, nomes[i], 29, Vector2(300, y + 11), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		var ops: Array = RegrasCasa.OPCOES[CHAVES[i]]
		var w := 590.0 / ops.size()
		var l: Array = []
		for k in ops.size():
			var r := Rect2(720 + k * w, y + 8, w - 10, 46)
			MenuPecas.retangulo(p, r, Color(1, 1, 1, 0.07))
			var t := str(ops[k])
			if CHAVES[i] == "tempo":
				t = "Sem limite" if ops[k] == 0 else t + " s"
			elif i > 1:
				t += "%"
			l.append(_botao(p, t, r, 27, i, k))
		fichas.append(l)
	if m.game_mode != Modo.CPU_CPU:
		m.lbl(p, "Com 1 round, ou com menos vida no %s, a luta não conta para o Registro." % ("Jogador 2" if m.game_mode == Modo.DOIS else "rival"), 20, Vector2(290, 574), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 1020)
	baixo = [_botao(p, "Padrão", Rect2(470, 640, 310, 60), 30, 4, 0), _botao(p, "Pronto", Rect2(820, 640, 310, 60), 30, 4, 1)]
	for k in 2:  # apontar destaca, como nos outros menus
		baixo[k].apontou.connect(_aponta.bind(k))
	m.ctl.dicas(p, [["dir", "escolhe"], ["ok", "muda"], ["back", "volta"]], 838)
	_marca()


func _botao(p: Control, t: String, r: Rect2, tam: int, i: int, k: int) -> MenuPecas.Botao:
	var b := MenuPecas.botao(p, m, t, r, tam, true)
	b.clicou.connect(func() -> void: clique = [i, k])
	return b


func _marca() -> void:
	faixa.visible = lin < 4
	faixa.position.y = Y0 + lin * PASSO
	for i in fichas.size():
		for k in fichas[i].size():
			fichas[i][k].escolhido = m.casa.rec[CHAVES[i]] == RegrasCasa.OPCOES[CHAVES[i]][k]
	for k in 2:
		baixo[k].escolhido = lin == 4 and col == k


func _aponta(k: int) -> void:
	lin = 4
	col = k
	m.sfx("menu_move", -6.0)
	_marca()


## Poe a opcao k (ou o botao k) da linha i. Devolve falso se fechou o painel.
func _escolhe(i: int, k: int) -> bool:
	lin = i
	if i < 4:
		m.casa.rec[CHAVES[i]] = RegrasCasa.OPCOES[CHAVES[i]][k]
	else:
		col = k
		if k == 1:
			_fecha()
			return false
		m.casa.rec = RegrasCasa.PADRAO.duplicate()
	m.sfx("menu_ok")
	_marca()
	return true


func _fecha() -> void:
	m.sfx("menu_ok")
	m._save_progress()
	sai()


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if not clique.is_empty():
		var c := clique
		clique = []
		_escolhe(c[0], c[1])
	elif n.back:
		_fecha()
	elif n.dir.y != 0:
		lin = posmod(lin + n.dir.y, 5)
		m.sfx("menu_move", -6.0)
		_marca()
	elif n.dir.x != 0 or n.ok:
		if lin == 4:
			if n.ok:
				_escolhe(4, col)
			else:
				col = 1 - col
				m.sfx("menu_move", -6.0)
				_marca()
			return
		var ops: Array = RegrasCasa.OPCOES[CHAVES[lin]]
		var k := ops.find(m.casa.rec[CHAVES[lin]])
		_escolhe(lin, posmod(k + 1, ops.size()) if n.ok else clampi(k + n.dir.x, 0, ops.size() - 1))
