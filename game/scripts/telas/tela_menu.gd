class_name TelaMenu
extends Tela
## Menu principal: lista a esquerda, lutador e explicacao do modo a direita.

# texto, codigo (0 ou mais = modo de jogo, negativo = tela), lutadores do painel, arena do fundo, explicacao
const ITENS := [
	["HISTÓRIA", Modo.HISTORIA, ["seo"], "rooftop", "Toda noite um sino toca e Seul perde uma hora. Suba até o campanário e descubra quem o toca."],
	["1 JOGADOR VS CPU", Modo.CPU, ["park"], "market", "Escolha seu lutador, o rival e a arena. Melhor de três rounds contra a máquina."],
	["2 JOGADORES", Modo.DOIS, ["do", "dami"], "workshop", "Dois jogadores na mesma tela, um contra o outro."],
	["A TORRE", Modo.TORRE, ["nara"], "sombras", "Suba andar por andar com a mesma vida. A cada vitória, escolha uma bênção. Até onde você chega?"],
	["FENDA DO DIA", Modo.FENDA, ["elia"], "dungeon", "Três lutas com uma regra que muda todo dia, igual para todo mundo. Feche a fenda, some pontos e volte amanhã."],
	["TORNEIO", Modo.TORNEIO, ["yoon"], "belfry", "Oito lutadores numa chave: quartas, semifinal e final. Um ou dois jogadores atrás da mesma taça."],
	["EQUIPE 3 CONTRA 3", Modo.EQUIPE, ["park", "nara"], "forja", "Três lutadores de cada lado, um round por luta. Quem vence fica em pé e enfrenta o próximo."],
	["DESAFIOS", Modo.DESAFIOS, ["mae"], "ameixeiras", "Combos com cada lutador, do mais fácil ao mais longo, e contratos da guilda: lutas curtas com condição e estrelas."],
	["TREINO", Modo.TREINO, ["cheol"], "forja", "Sem relógio. O boneco defende, luta ou repete o que você grava, com os dados de cada golpe."],
	["CPU VS CPU", Modo.CPU_CPU, ["ryu"], "estudio", "Sente e assista: a máquina controla os dois, sorteados na hora."],
	["REGISTRO", -4, ["dami"], "tumba", "Conquistas, seus números e o dossiê de cada lutador. O SISTEMA anota tudo, até as derrotas."],
	["TUTORIAL", Modo.TUTORIAL, ["seo"], "rooftop", "Lições curtas, uma regra de cada vez: o básico e o avançado. O jogo mostra o botão e espera você acertar."],
	["CONFIGURAÇÕES", -2, ["theo"], "obra", "Deixe tela, som e controles do seu jeito."],
	["COMO JOGAR", -1, ["elia"], "coroas", "Os botões, a defesa, a mana e os golpes de cada lutador."],
	["SAIR", -3, ["gato"], "telhado", "Bolota fica cuidando do campanário. Seu progresso é salvo ao sair."],
]
const MODOS := 10  # os primeiros sao modos de jogo; o resto e utilidade
static var idx := 0

var bts: Array = []
var fundo: MenuPecas.Fundo
var artes: Control
var info: Control
var artes_x := 0.0
var clique := -1
var perg: MenuPecas.Pergunta
var pads := 0


func abrir() -> void:
	limpa()
	bts.clear()
	var it: Array = ITENS[idx]
	fundo = MenuPecas.fundo(raiz, it[3], _cor(it))
	MenuPecas.rodape(raiz, m.CYAN)
	var palco := MenuPecas.palco(raiz)
	artes = Control.new()
	artes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(artes)
	info = Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(info)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/capa_logo.png")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(62, 34)
	palco.add_child(logo)
	var y := 164.0
	for i in ITENS.size():
		if i == MODOS:
			MenuPecas.retangulo(palco, Rect2(78, y + 5, 440, 2), Color(m.CYAN, 0.35))
			y += 14.0
		var grande := i < MODOS
		# a lista acompanha a borda inclinada do fundo
		var b := MenuPecas.botao(palco, m, ITENS[i][0], Rect2(70, y, 540 - (y - 164.0) * 0.16 if grande else 400.0, 42 if grande else 37), 29 if grande else 24)
		if not grande:
			b.apagado = MenuPecas.FRACO
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == idx
		if b.escolhido:
			b.t = 1.0
		bts.append(b)
		y += 45.0 if grande else 40.0
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]], 838)
	_mostra()


func _cor(it: Array) -> Color:
	return _lut(it[2][0]).color


func _lut(id: String) -> Dictionary:
	for d in Roster.LIST:
		if d.id == id:
			return d
	return Roster.LIST[0]


func _vai(i: int) -> void:
	if i == idx or perg:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)
	fundo.troca(ITENS[idx][3], _cor(ITENS[idx]))
	_mostra()


## Painel da direita do item escolhido.
func _mostra() -> void:
	for pai in [artes, info]:
		for c in pai.get_children():
			c.queue_free()
	var it: Array = ITENS[idx]
	var cor := _cor(it)
	pads = Input.get_connected_joypads().size()
	# chefe: so uma silhueta enquanto nao foi vencida
	if it[1] == 3:
		var s: TextureRect = m._art(artes, "sori", 3.0, true)
		s.position = Vector2(1335 - s.size.x * 0.5, 790 - s.size.y)
		s.modulate = Color(0.62, 0.66, 0.85) if m.boss_unlocked else Color(0.02, 0.02, 0.07, 0.92)
	var ids: Array = it[2]
	for k in range(ids.size() - 1, -1, -1):
		var a: TextureRect = m._art(artes, ids[k], 3.0, k == 1)
		var cx := 1120.0
		if ids.size() == 2:
			cx = [950.0, 1290.0][k]
		elif it[1] == 3:
			cx = 1000.0
		a.position = Vector2(cx - a.size.x * 0.5, 810 - a.size.y)
	artes_x = 46.0
	artes.position.x = artes_x
	artes.modulate.a = 0.35
	# janela
	var d := _lut(ids[0])
	var dados := _dados(it[1])
	var h := 232.0 if dados.texto != "" else 184.0
	var r := Rect2(716, 812 - h, 820, h)
	MenuPecas.painel(info, r, cor, 0.92)
	var claro := cor.lerp(Color.WHITE, 0.35)
	if ids.size() == 2:
		m.lbl(info, "%s  vs  %s" % [d.name, _lut(ids[1]).name], 30, r.position + Vector2(30, 14), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	else:
		m.lbl(info, d.name, 30, r.position + Vector2(30, 14), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(info, d.title, 24, r.position + Vector2(330, 20), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_RIGHT, 460)
	MenuPecas.retangulo(info, Rect2(r.position + Vector2(30, 62), Vector2(760, 2)), Color(cor, 0.45))
	m.lbl(info, it[4], 28, r.position + Vector2(30, 74), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 764)
	if dados.texto != "":
		var by := r.position.y + h - 50.0
		if dados.frac >= 0.0:
			MenuPecas.barra(info, Rect2(r.position.x + 30, by + 13, 330, 12), dados.frac, cor)
			m.lbl(info, dados.texto, 24, Vector2(r.position.x + 380, by), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		else:
			m.lbl(info, dados.texto, 24, Vector2(r.position.x + 30, by), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)


## Linha de dados reais do modo. frac >= 0 mostra uma barra.
func _dados(cod: int) -> Dictionary:
	var t := ""
	var frac := -1.0
	match cod:
		3:
			t = "%d lutas até o topo   •   %s" % [Roster.CHAPTERS + 1, "%s liberada" % Roster.LIST[Roster.BOSS].name if m.boss_unlocked else "Vença para liberar a chefe"]
		0:
			t = "%d lutadores   •   %d arenas   •   Dificuldade: %s" % [m.n_play(), Roster.STAGES.size(), Roster.DIFFS[m.diff].name.to_lower()]
		1:
			t = ["Nenhum controle ligado: os dois no teclado", "1 controle ligado"][pads] if pads < 2 else "%d controles ligados" % pads
		6:
			var melhor := 0
			var com := ""
			for id in m.torre_rec:
				if m.torre_rec[id] > melhor:
					melhor = m.torre_rec[id]
					com = _lut(id).name
			t = "Recorde: andar %d com %s   •   Rank %s" % [melhor, com, Torre.rank(melhor)[1]] if melhor > 0 else "Ninguém subiu ainda"
		Modo.FENDA:
			var hoje := Fenda.hoje()
			var pts := Fenda.pontos_de(m.fenda_rec, hoje)
			var seq := Fenda.sequencia(m.fenda_rec, hoje)
			t = "Hoje: %s   •   " % Fenda.REGRAS[Fenda.sorteio(hoje).regras[0]][1]
			t += "%s pontos, rank %s" % [Fenda.milhar(pts), Fenda.rank(pts)[1]] if pts > 0 else "ainda aberta"
			t += "   •   %d dias seguidos" % seq if seq > 1 else ""
		8:
			var tot := Torneio.total(m)
			var melhor := ""
			for id in m.torneio_rec:
				if Torneio.titulos(m, id) > Torneio.titulos(m, melhor):
					melhor = id
			t = "%s   •   Quem mais venceu: %s (%d)" % [Torneio.conta(tot), _lut(melhor).name, Torneio.titulos(m, melhor)] if tot > 0 else "A taça ainda não tem dono"
		Modo.EQUIPE:
			t = "1 ou 2 jogadores   •   Dificuldade: %s" % Roster.DIFFS[m.diff].name.to_lower()
		5:
			var feitos := 0
			for l in Roster.LIST:
				for i in m.trials_done.get(l.id, []):
					if i >= 0 and i < Desafios.TOTAL:
						feitos += 1
			var total := Desafios.TOTAL * Roster.LIST.size()
			frac = feitos / float(total)
			t = "%d de %d combos   •   %d de %d estrelas" % [feitos, total, Contratos.total(m.contratos_rec), ContratosLista.LISTA.size() * 3]
		-4:
			frac = m.conq.d.feitas.size() / float(Conquistas.LISTA.size())
			t = "%d de %d conquistas" % [m.conq.d.feitas.size(), Conquistas.LISTA.size()]
	return {"texto": t, "frac": frac}


func tick(delta: float) -> void:
	if artes_x > 0.0:
		var d := MenuPecas.dt(delta)
		artes_x = 0.0 if artes_x < 0.6 else lerpf(artes_x, 0.0, minf(1.0, d * 16.0))
		artes.position.x = roundf(artes_x)
		artes.modulate.a = 1.0 - artes_x / 46.0 * 0.65
	var novo: int = m.ctl.falta_tipo() if not perg else -1
	if novo >= 0:  # controle que o jogo ainda nao viu
		m.ctl.perguntados[m.ctl.chave(novo)] = true
		var g := m
		if g.ctl.estranhos.has(novo) and not g.ctl.mapas.has(g.ctl.chave(novo)):
			g.abre(TelaEnsina.new(Callable(), novo), "options")
		else:
			g.abre(TelaTipo.new(Callable(), novo, true), "options")
		return
	var n: Dictionary = m.ctl.nav()
	if perg:
		var r := perg.tick(n)
		if r == 1:
			m.sair()
		elif r == 0:
			perg.fecha()
			perg = null
		clique = -1
		return
	if clique >= 0:
		_vai(clique)
		clique = -1
		_entra()
	elif n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, ITENS.size()))
	elif n.ok:
		_entra()
	elif n.back:
		m.go_title()
	elif Input.get_connected_joypads().size() != pads:
		_mostra()


func _entra() -> void:
	m.sfx("menu_ok")
	match ITENS[idx][1]:
		-3: perg = MenuPecas.pergunta(raiz, m, "SAIR DO JOGO?", "Seu progresso e seus ajustes ficam salvos.", "Sair", "Não")
		-4: m.abre(TelaRegistro.new(), "options")
		-2: m.go_options()
		-1: m.go_help()
		Modo.TUTORIAL: m.abre(TelaTutorialEscolha.new(), "options")
		_: m.escolhe_modo(ITENS[idx][1])
