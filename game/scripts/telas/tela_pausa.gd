class_name TelaPausa
extends Tela
## Pausa da luta. m.pausa_quem = jogador que pausou (0 ou 1).

const OPTS := ["Continuar", "Reiniciar luta", "Configurações", "Golpes e controles", "Sair para a seleção", "Menu principal"]
static var lembra := -1  # item a retomar quando volta de Configuracoes ou Golpes
var idx := 0
var opts: Array = OPTS  # no treino entra mais uma, a segunda
var bts: Array = []
var clique := -1
var perg: MenuPecas.Pergunta
var solta := -1  # quadro de fisica em que a luta volta


func abrir() -> void:
	limpa()
	bts.clear()
	if m.treino:
		opts = OPTS.duplicate()
		opts.insert(1, "Opções do treino")
	var passo := 48 if m.treino else 56
	if lembra >= 0:
		idx = lembra
	lembra = -1
	# o placar vem para dentro da janela: esconde o HUD e os avisos, que ficariam por baixo e por cima dela
	m.hud.visible = false
	m.overlay.visible = false
	m.shade_in(raiz, 0.6)
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	MenuPecas.painel(palco, Rect2(400, 84, 800, 660), m.CYAN, 0.88)
	m.lbl(palco, "PAUSA", 44, Vector2(432, 96), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var quem: int = clampi(m.pausa_quem, 0, 1)
	m.lbl(palco, "Jogador %d pausou" % (quem + 1), 26, Vector2(664, 110), m.fighters[quem].data.color.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 504, true)
	MenuPecas.retangulo(palco, Rect2(432, 158, 736, 2), Color(m.CYAN, 0.45))
	for p in 2:
		_lutador(palco, p)
	_placar(palco)
	if m.contrato:
		_contrato(palco)
	for i in opts.size():
		var b := MenuPecas.botao(palco, m, "Recomeçar a Torre" if i == 1 and m.game_mode == Modo.TORRE else "Recomeçar a fenda" if i == 1 and m.fenda else "Recomeçar o confronto" if i == 1 and m.equipe else "Recomeçar o contrato" if i == 1 and m.contrato else "Sair para os contratos" if i == 4 and m.contrato else "Sair para a chave" if i == 4 and m.game_mode == Modo.TORNEIO else opts[i], Rect2(450, 386 + i * passo, 700, passo - 4), 30)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == idx
		if b.escolhido:
			b.t = 1.0
		bts.append(b)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "continua"]], 838)


func fechar() -> void:
	m.hud.visible = not m.paused
	m.overlay.visible = not m.paused


## Retrato, nome e vida de um lado.
func _lutador(palco: Control, p: int) -> void:
	var f: Fighter = m.fighters[p]
	var dir := p == 1
	var cor: Color = f.data.color
	var al := HORIZONTAL_ALIGNMENT_RIGHT if dir else HORIZONTAL_ALIGNMENT_LEFT
	var rx := 1042.0 if dir else 432.0
	MenuPecas.painel(palco, Rect2(rx, 210, 126, 126), cor, 0.9, false)
	m._face(palco, f.data.id, Vector2(rx + 3, 213), 120.0, dir, f.cor)
	m.lbl(palco, f.data.name, 28, Vector2(808 if dir else 432, 166), Color.WHITE, al, 360, true)
	var tx := 874.0 if dir else 576.0
	var quem := "Jogador %d" % (p + 1) if f.controller == null and not f.dummy else "Boneco" if f.dummy else "CPU"
	m.lbl(palco, quem, 24, Vector2(tx, 214), cor.lerp(Color.WHITE, 0.35), al, 150, true)
	var frac := clampf(f.hp / f.max_hp, 0.0, 1.0)
	m.lbl(palco, "Vida %d%%" % ceili(frac * 100.0), 22, Vector2(tx, 258), MenuPecas.TEXTO, al, 150)
	MenuPecas.barra(palco, Rect2(tx, 298, 150, 12), frac, cor)


## As metas, ao lado da janela.
func _contrato(palco: Control) -> void:
	var c: Contratos = m.contrato
	MenuPecas.painel(palco, Rect2(1216, 84, 368, 470), ContratosLista.RANKS[c.c.rank][2], 0.9)
	m.lbl(palco, c.c.nome, 27, Vector2(1238, 98), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 326, true)
	TelaContratos.metas(palco, m, c.c, Rect2(1236, 180, 330, 306), 0)
	m.lbl(palco, c.progresso(), 20, Vector2(1238, 492), Contratos.OURO, HORIZONTAL_ALIGNMENT_LEFT, 326)


## Meio da janela: rounds, ou o que vale no treino e nos desafios.
func _placar(palco: Control) -> void:
	var cima := "Round %d" % m.round_num
	var meio := "%d – %d" % [m.fighters[0].rounds_won, m.fighters[1].rounds_won]
	var baixo := "melhor de 3"
	if m.game_mode == Modo.TREINO:
		cima = "Treino"
		meio = "∞"
		baixo = "sem relógio"
	elif m.game_mode == Modo.DESAFIOS:
		cima = "Desafio"
		meio = "%d/%d" % [m.trial.idx + 1, Desafios.LIST.size()] if m.trial else "–"
		baixo = "combo"
	elif m.game_mode == Modo.TUTORIAL:
		cima = "Lição"
		meio = "%d/%d" % [m.aula.idx + 1, Tutorial.LIST.size()] if m.aula else "–"
		baixo = "tutorial"
	elif m.game_mode == Modo.TORRE:
		cima = "Andar"
		meio = str(m.torre.andar)
		baixo = "a Torre"
	elif m.fenda:
		cima = "Luta"
		meio = "%d/%d" % [m.fenda.etapa + 1, Fenda.LUTAS]
		baixo = "fenda do dia"
	elif m.contrato:
		cima = "Contrato"
		meio = m.contrato.codigo()
		baixo = "rival %d de %d" % [m.contrato.etapa + 1, m.contrato.c.r.size()] if m.contrato.c.r.size() > 1 else "um round"
	elif m.equipe:
		cima = "Restam"
		meio = "%d – %d" % [m.equipe.resta(0), m.equipe.resta(1)]
		baixo = "equipe 3 x 3"
	elif m.game_mode == Modo.TORNEIO:
		baixo = Torneio.FASES[m.torneio.fase].to_lower()
	elif m.game_mode == Modo.HISTORIA:
		baixo = "luta %d de %d" % [m.story_step + 1, m.story_foes.size()]
	m.lbl(palco, cima, 24, Vector2(715, 204), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 170, true)
	m.lbl(palco, meio, 50, Vector2(715, 230), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 170, true)
	m.lbl(palco, baixo, 22, Vector2(715, 304), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 170)
	MenuPecas.retangulo(palco, Rect2(432, 362, 736, 2), Color(m.CYAN, 0.45))


func _vai(i: int) -> void:
	if i == idx or perg:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(_delta: float) -> void:
	if solta >= 0:
		# espera um passo de fisica: o botao que fechou a pausa nao vira pulo nem golpe
		if Engine.get_physics_frames() > solta:
			m.despausa()
		return
	var n: Dictionary = m.ctl.nav()
	if perg:
		var r := perg.tick(n)
		clique = -1
		if r == 1:
			m.sai_da_luta(idx == opts.size() - 1)
		elif r == 0:
			perg.fecha()
			perg = null
		return
	if clique >= 0:
		_vai(clique)
		clique = -1
		_entra()
	elif n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, opts.size()))
	elif n.ok:
		_entra()
	elif n.back or m.ctl.pausa() >= 0:
		_continua()


func _continua() -> void:
	solta = Engine.get_physics_frames()
	raiz.visible = false


func _entra() -> void:
	m.sfx("menu_ok")
	if m.treino and idx == 1:
		lembra = idx
		m.abre(TelaTreino.new(m.go_pause))
		return
	match idx - (1 if m.treino and idx > 0 else 0):
		0: _continua()
		1:
			if m.game_mode == Modo.TORRE:
				m.paused = false
				m.comeca_torre()
			elif m.fenda:
				m.sai_da_luta(false)
				m.comeca_fenda()
			elif m.equipe:
				m.equipe.recomeca()
			else:
				m.reinicia_luta()
		2:
			lembra = idx
			m.go_options(m.go_pause)
		3:
			lembra = idx
			m.go_help(m.go_pause)
		4: perg = MenuPecas.pergunta(raiz, m, "SAIR DA LUTA?", "Esta luta não vale e você volta para a chave." if m.game_mode == Modo.TORNEIO else "O confronto termina aqui e você volta para a escolha das equipes." if m.equipe else "Esta tentativa não vale e você volta para a lista de contratos." if m.contrato else "Esta luta termina aqui e você volta para a seleção.", "Sair", "Não")
		5: perg = MenuPecas.pergunta(raiz, m, "SAIR DA LUTA?", "Esta luta termina aqui e você volta para o menu principal.", "Sair", "Não")
