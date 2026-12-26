class_name TelaEnsina
extends Tela
## Ensina os botoes de um controle generico: a tela mostra um lugar, a pessoa aperta, o jogo anota.
## Enquanto dura, o controle nao comanda nada; ESC cancela e ficar parado pula o botao que nao existe.

const EX := 200  # analogico para a direita
const EY := 201  # analogico para baixo
const PASSOS := [
	[0, "Aperte o botão de BAIXO", "A no Xbox, xis no PlayStation"],
	[1, "Aperte o botão da DIREITA", "B no Xbox, bolinha no PlayStation"],
	[2, "Aperte o botão da ESQUERDA", "X no Xbox, quadrado no PlayStation"],
	[3, "Aperte o botão de CIMA", "Y no Xbox, triângulo no PlayStation"],
	[11, "Direcional para CIMA", "A cruz da esquerda, não o analógico"],
	[12, "Direcional para BAIXO", "A cruz da esquerda, não o analógico"],
	[13, "Direcional para a ESQUERDA", "A cruz da esquerda, não o analógico"],
	[14, "Direcional para a DIREITA", "A cruz da esquerda, não o analógico"],
	[9, "Botão de cima, lado ESQUERDO", "LB no Xbox, L1 no PlayStation"],
	[10, "Botão de cima, lado DIREITO", "RB no Xbox, R1 no PlayStation"],
	[104, "Gatilho ESQUERDO, até o fim", "LT no Xbox, L2 no PlayStation"],
	[105, "Gatilho DIREITO, até o fim", "RT no Xbox, R2 no PlayStation"],
	[4, "Botão pequeno da ESQUERDA", "VIEW, SELECT ou SHARE"],
	[6, "Botão pequeno da DIREITA", "MENU, START ou OPTIONS"],
	[EX, "Analógico esquerdo para a DIREITA", "Empurre até o fim e solte"],
	[EY, "Analógico esquerdo para BAIXO", "Empurre até o fim e solte"],
	[8, "Clique no analógico DIREITO", "Aperte o analógico para dentro, como um botão"],
]
const TEMPO := 8.0
const ESPERA_1 := 20.0   # o primeiro botao: a pessoa ainda esta lendo

var dev: int
var trocou := false
var passo := 0
var fase := "solta"      # solta: espera largar tudo; aperta: espera um botao; segura: eixo ainda se mexendo
var resta := ESPERA_1
var t := 0.0             # tempo na fase
var parado := 0.0        # tempo sem mudanca nos eixos
var ligados := {}        # botoes apertados agora
var presos := {}         # botoes que nunca soltam: ignorados
var val := {}            # eixo -> valor
var ref := {}            # eixo -> ultimo valor que contou como mudanca
var solto := {}          # eixo -> valor em repouso
var pego: Array = []     # [eixo, valor apertado] esperando soltar para medir o repouso
var mapa := {"b": {}, "a": []}
var aviso := ""
var desenho: ControleDesenho
var l_passo: Label
var l_sub: Label
var l_conta: Label
var l_aviso: Label


func _init(v := Callable(), d := Controle.TECLADO) -> void:
	super(v)
	dev = d


func abrir() -> void:
	var c: Controle = m.ctl
	m.shade_in(raiz, 0.92)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "ENSINAR OS BOTÕES", 48, Vector2(0, 24), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.lbl(palco, "Aperte no seu controle o que estiver aceso no desenho. Serve para qualquer marca.", 24, Vector2(0, 92), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 1600)
	desenho = ControleDesenho.new()
	desenho.ctl = c
	desenho.fam = "mudo"
	desenho.legendas = false
	desenho.scale = Vector2(1.4, 1.4)
	desenho.position = Vector2(800, 390)
	palco.add_child(desenho)
	l_passo = m.lbl(palco, "", 40, Vector2(0, 612), m.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	l_sub = m.lbl(palco, "", 26, Vector2(0, 668), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 1600)
	l_conta = m.lbl(palco, "", 22, Vector2(0, 716), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 1600)
	l_aviso = m.lbl(palco, "", 24, Vector2(0, 760), Color(1.0, 0.72, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1600)
	m.lbl(palco, "ESC no teclado cancela", 22, Vector2(0, 842), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 1600)
	if c.apertado.has(dev) and dev != Controle.TECLADO:
		_prende(dev)
	else:
		dev = Controle.TECLADO
	c.ensina_cb = _cru
	_mostra()


func fechar() -> void:
	m.ctl.ensina_cb = Callable()


func _prende(d: int) -> void:
	dev = d
	val = m.ctl.cru.get(d, {}).duplicate()
	ref = val.duplicate()
	solto = val.duplicate()


## Evento cru do controle.
func _cru(d: int, tipo: String, n: int, v: float) -> void:
	if dev == Controle.TECLADO and tipo == "b" and v > 0.5:  # o primeiro que apertar e o que aprende
		_prende(d)
		fase = "aperta"
	if d != dev:
		return
	if tipo == "a":
		val[n] = v
		if absf(v - ref.get(n, 0.0)) > 0.1:
			ref[n] = v
			parado = 0.0
		return
	if v < 0.5:
		ligados.erase(n)
		presos.erase(n)
		return
	ligados[n] = true
	if fase != "solta":
		_botao(n)


func _botao(n: int) -> void:
	var c: int = PASSOS[passo][0]
	pego = []
	if c >= EX:
		_repete_passo("Isso é um botão. Use o analógico da esquerda, ou espere para pular.")
	elif mapa.b.has(n):
		_repete_passo("Esse botão já foi ensinado. Aperte outro" + (", ou espere para pular." if passo > 3 else "."))
	else:
		mapa.b[n] = c
		_avanca()


func _repete_passo(msg: String) -> void:
	aviso = msg
	resta = TEMPO
	_fase("solta")
	_mostra()


func _fase(f: String) -> void:
	fase = f
	t = 0.0
	parado = 0.0


func _avanca() -> void:
	m.sfx("menu_ok")
	aviso = ""
	passo += 1
	resta = TEMPO
	_fase("solta")
	if passo < PASSOS.size():
		_mostra()


func _mostra() -> void:
	var p: Array = PASSOS[passo]
	desenho.realce = JOY_BUTTON_LEFT_STICK if p[0] >= EX else p[0]
	desenho.queue_redraw()
	l_passo.text = p[1]
	l_sub.text = p[2]
	l_aviso.text = aviso


func tick(delta: float) -> void:
	var d := MenuPecas.dt(delta)
	if m.ctl.nav().back:  # so o teclado chega aqui
		_fim("Nada mudou.")
		return
	t += d
	parado += d
	match fase:
		"solta": _solta()
		"aperta": _aperta(d)
		"segura":
			if t >= 0.25:
				_eixo()
	if passo >= PASSOS.size() and fase == "aperta":
		_guarda()


func _solta() -> void:
	if t > 4.0:  # botao preso ou eixo que nao volta: segue sem ele
		for b in ligados:
			presos[b] = true
		ligados.clear()
		pego = []
	elif not ligados.is_empty() or parado < 0.2:
		return
	elif not pego.is_empty():
		var agora: float = val.get(pego[0], 0.0)
		if absf(agora - pego[1]) < 0.5:
			return
		_anota(pego[0], agora, pego[1])
		pego = []
		return
	solto = val.duplicate()
	_fase("aperta")


## Um eixo foi e voltou: agora se sabe o repouso e o fim do curso.
func _anota(e: int, rep: float, fim: float) -> void:
	var c: int = PASSOS[passo][0]
	if c >= EX:
		var usado: bool = c == EY and mapa.has("x") and mapa.x[0] == e
		for x in mapa.a:
			usado = usado or x[0] == e and x[3] >= Controle.LT
		if usado:
			_repete_passo("Esse movimento já foi ensinado. Tente de novo.")
			return
		# controle que usa o mesmo eixo na cruz e no analogico: fica o analogico, que faz os dois
		mapa.a = mapa.a.filter(func(x: Array) -> bool: return x[0] != e)
		mapa["x" if c == EX else "y"] = [e, rep, fim]
	else:
		for x in mapa.a:
			if x[0] == e and signf(x[2] - x[1]) == signf(fim - rep):
				_repete_passo("Esse botão já foi ensinado. Aperte outro" + (", ou espere para pular." if passo > 3 else "."))
				return
		mapa.a.append([e, rep, fim, c])
	_avanca()


func _maior() -> Array:
	var r := [-1, 0.5]
	for e in val:
		var v := absf(val[e] - solto.get(e, 0.0))
		if v > r[1]:
			r = [e, v]
	return r


func _eixo() -> void:
	var e: int = _maior()[0]
	if e < 0:
		_fase("aperta")
		return
	pego = [e, val[e]]
	_fase("solta")


func _aperta(d: float) -> void:
	if passo >= PASSOS.size():
		return
	if dev != Controle.TECLADO and _maior()[0] >= 0:
		_fase("segura")
		return
	resta -= d
	l_conta.text = "Seu controle não tem este? Espere %d s para pular." % ceili(resta) if passo > 3 else "Esperando  %d" % ceili(resta)
	if resta > 0.0:
		return
	if passo <= 3:
		_fim("O tempo acabou. Nada mudou.")
	else:
		_avanca()


func _guarda() -> void:
	var dirs := {}
	for b in mapa.b:
		dirs[mapa.b[b]] = true
	for x in mapa.a:
		dirs[x[3]] = true
	var anda: bool = mapa.has("x") and mapa.has("y")
	if not anda and not dirs.has_all(Controle.DPAD):
		_fim("Faltou uma direção, então nada mudou. Tente de novo.")
		return
	m.ctl.define_mapa(dev, mapa)
	m.aj.salva()
	_fim("Pronto, o jogo aprendeu os seus botões! Agora escolha o desenho.")


func _fim(msg: String) -> void:
	var g := m
	var d := dev if dev != Controle.TECLADO else -9
	g.ctl.ensina_cb = Callable()
	if d >= 0:
		g.ctl.solta_tudo(d)
	g.abre(TelaTipo.new(volta, d, false, msg))
