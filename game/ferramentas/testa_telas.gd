extends "res://ferramentas/testa_macaco.gd"
## Lista de desafios, Regras da casa e tutorial (basico e avancado) com mouse e controles, pelo caminho real de entrada.
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . -s res://ferramentas/testa_telas.gd -- --perfil teste_x


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if not "--perfil" in a or DisplayServer.get_name() != "headless":
		print("FALHA  so roda sem janela e com --perfil de teste")
		quit(1)
		return
	var nome: String = a[a.find("--perfil") + 1]
	for s in ["progresso.cfg", "ajustes.cfg", "treino.cfg"]:
		DirAccess.remove_absolute("user://teste_%s_%s" % [nome.validate_filename(), s])
	OS.add_logger(ouvido)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.base_speed = 4.0
	Engine.time_scale = 4.0
	root.size = Vector2i(1600, 900)  # sem janela ela nasce 64x64: os pontos "fora" precisam ser os do palco
	await quadros(20)
	m.ctl.perguntados[m.ctl.chave(0)] = true
	for t in [t_lista_mouse, t_lista_controle, t_lista_cabe, t_arena_mouse, t_regras_mouse, t_regras_controle, t_placar, t_escolha, t_licoes]:
		await t.call()
		m.sai_da_luta(true)
		await quadros(30)
	while not ouvido.erros.is_empty():
		var e: String = ouvido.erros.pop_front()
		falha("erro: " + e.left(160), e)
	OS.remove_logger(ouvido)
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


# ------------------------------------------------------------ utilitarios

## Liga o controle d como Xbox ou PlayStation.
func liga(d: int, nome: String) -> void:
	Input.emit_signal("joy_connection_changed", d, true)
	m.ctl.nomes[d] = nome
	m.ctl.perguntados[m.ctl.chave(d)] = true


func pad(d: int, b: int) -> void:
	m.ctl.trava = 0
	botao(d, b, true)
	await quadros(2)
	botao(d, b, false)
	await quadros(3)


func clica(p: Vector2, bt := MOUSE_BUTTON_LEFT) -> void:
	rato(p, bt)
	await quadros(4)


func meio(c: Control) -> Vector2:
	return c.get_global_transform() * (c.size * 0.5)


## Botao do menu com este texto (o ultimo, se uma tela foi redesenhada).
func bt(texto: String) -> Control:
	var r: Control = null
	for c in alvos(m.tela_ui, []) + alvos(m.menu_ui, []):
		if c is MenuPecas.Botao and c.texto == texto and not c.is_queued_for_deletion():
			r = c
	if r == null:
		falha("botao %s nao esta na tela" % texto, nome_tela())
		r = Control.new()
	return r


func menu_em(modo: int) -> void:
	m.go_mode()
	await quadros(3)
	for i in TelaMenu.ITENS.size():
		if TelaMenu.ITENS[i][1] == modo:
			m.tela._vai(i)
	await pad_ou_tecla(-1)
	await quadros(10)


## Confirma com o controle d, ou com o ENTER (d = -1).
func pad_ou_tecla(d: int) -> void:
	m.ctl.trava = 0
	if d < 0:
		await aperta_tecla(KEY_ENTER)
		await quadros(3)
	else:
		await pad(d, JOY_BUTTON_A)


func no_menu(modo: int) -> bool:
	return m.tela is TelaMenu and TelaMenu.ITENS[TelaMenu.idx][1] == modo


# ------------------------------------------------------------ lista de desafios

func t_lista_mouse() -> void:
	m.escolhe_modo(Modo.DESAFIOS)
	await quadros(30)
	await clica(meio(bt("LISTA DE DESAFIOS")))
	prova("mouse: o botao abre a lista", m.tela is TelaListaDesafios)
	TelaListaDesafios.quem = 0
	m.tela._desenha()
	await quadros(3)
	await clica(meio(bt("▶")))
	prova("mouse: seta direita troca o lutador", TelaListaDesafios.quem == 1)
	await clica(meio(bt("◀")))
	await clica(meio(bt("◀")))
	prova("mouse: seta esquerda troca e da a volta", TelaListaDesafios.quem == Roster.LIST.size() - 1)
	await clica(meio(bt("PRÓPRIOS")))
	prova("mouse: pagina dos proprios", TelaListaDesafios.pagina == 1 and m.tela.fundos.size() == m.tela._lista().size())
	await clica(meio(bt("COMUNS")))
	prova("mouse: pagina dos comuns", TelaListaDesafios.pagina == 0 and m.tela.fundos.size() == Desafios.LIST.size())
	var t: TelaListaDesafios = m.tela
	clica(t.fundos[2].get_global_transform() * Vector2(700, 31), 0)
	await quadros(3)
	prova("mouse: apontar a linha destaca", t.linha == 2 and t.dica.text != "")
	var antes := [TelaListaDesafios.quem, TelaListaDesafios.pagina]
	for p in [Vector2(20, 450), Vector2(1570, 200), Vector2(800, 20), Vector2(800, 760)]:
		await clica(p)
		await clica(p, MOUSE_BUTTON_RIGHT)
	prova("mouse: clicar fora (e botao direito) nao faz nada", m.tela == t and antes == [TelaListaDesafios.quem, TelaListaDesafios.pagina] and m.mode == "desafios")
	await clica(meio(bt("PRÓPRIOS")))
	await clica(t.fundos[1].get_global_transform() * Vector2(700, 31))
	await quadros(30)
	prova("mouse: clicar a linha comeca aquele desafio", m.mode == "fight" and m.game_mode == Modo.DESAFIOS and m.sel[0] == TelaListaDesafios.quem and m.trial != null and m.trial.idx == Desafios.LIST.size() + 1, "%s %s" % [m.mode, m.trial.idx if m.trial else -1])


func t_lista_controle() -> void:
	for x in [["Xbox Series Controller", "xbox"], ["DualSense Wireless Controller", "ps"]]:
		liga(0, x[0])
		m.escolhe_modo(Modo.DESAFIOS)
		await quadros(10)
		TelaListaDesafios.quem = 0
		TelaListaDesafios.pagina = 0
		await pad(0, JOY_BUTTON_RIGHT_SHOULDER)
		prova("%s: RB na entrada abre a lista" % x[1], m.tela is TelaListaDesafios and m.ctl.aparelho == x[1], m.ctl.aparelho)
		var t: TelaListaDesafios = m.tela
		for pg in 2:
			t.linha = 0
			var vistos := {}
			for i in t.fundos.size() + 1:
				vistos[t.linha] = true
				await pad(0, JOY_BUTTON_DPAD_DOWN)
			prova("%s: percorre as %d linhas da pagina %d e da a volta" % [x[1], t.fundos.size(), pg], vistos.size() == t.fundos.size() and t.linha == 1)
			await pad(0, JOY_BUTTON_RIGHT_SHOULDER)
		prova("%s: RB duas vezes volta aos comuns" % x[1], TelaListaDesafios.pagina == 0)
		await pad(0, JOY_BUTTON_DPAD_RIGHT)
		prova("%s: direcional para o lado troca o lutador" % x[1], TelaListaDesafios.quem == 1)
		await pad(0, JOY_BUTTON_B)
		prova("%s: B volta aos desafios" % x[1], m.tela is TelaDesafios)
		await pad(0, JOY_BUTTON_RIGHT_SHOULDER)
		await pad(0, JOY_BUTTON_A)
		await quadros(30)
		prova("%s: A treina o desafio" % x[1], m.mode == "fight" and m.game_mode == Modo.DESAFIOS)
		m.sai_da_luta(true)
		await quadros(20)


## Todas as listas, de todos os lutadores: a sequencia de icones e a dica cabem, com Xbox, PlayStation e teclado.
func t_lista_cabe() -> void:
	var ruim := ""
	for fam in ["xbox", "ps", "teclado"]:
		liga(0, "Xbox Series Controller")
		m.aj.muda("ctl_icones", fam)
		if fam != "teclado":
			await pad(0, JOY_BUTTON_RIGHT_STICK)
		else:
			await aperta_tecla(KEY_Z)
		for q in Roster.LIST.size():
			for pg in 2:
				TelaListaDesafios.quem = q
				TelaListaDesafios.pagina = pg
				m.abre(TelaListaDesafios.new(), "desafios")
				await quadros(2)
				var t: TelaListaDesafios = m.tela
				for i in t.fundos.size():
					var no: Control = t.fundos[i].get_parent()
					for c in no.get_children():
						if c.position.x + c.size.x > no.size.x + 1.0:
							ruim += " %s %s p%d l%d (%d)" % [fam, Roster.LIST[q].id, pg, i, c.position.x + c.size.x]
					t.linha = i
					t._marca()
					if t.dica.get_line_count() > 1 or t.dica.get_minimum_size().x > 1400.0:
						ruim += " dica %s p%d l%d" % [Roster.LIST[q].id, pg, i]
	prova("lista: nomes, sequencias e dicas cabem", ruim == "", ruim.left(600))
	m.aj.muda("ctl_icones", "auto")
	TelaListaDesafios.quem = 0
	TelaListaDesafios.pagina = 0


# ------------------------------------------------------------ regras da casa

func arena(modo: int, onde := 3) -> void:
	m.go_mode()
	m.game_mode = modo
	m.sel = [0, 3]
	m.go_select()
	m.stage_idx = onde
	m.go_stage()
	await quadros(10)


func t_arena_mouse() -> void:
	m.casa.le({})
	await arena(Modo.CPU)
	var ruim := ""
	for i in [16, 0, 9, 8]:
		await clica(miniatura(i))
		if m.stage_idx != i or m.mode != "stage":
			ruim += " %d>%d" % [i, m.stage_idx]
	prova("mouse: clicar na miniatura escolhe a arena", ruim == "", ruim)
	await clica(miniatura(2), MOUSE_BUTTON_RIGHT)
	prova("mouse: botao direito na miniatura nao faz nada", m.stage_idx == 8 and m.mode == "stage")
	await clica(miniatura(8))
	await quadros(5)
	prova("mouse: clicar na arena escolhida comeca a luta nela", m.mode == "fight" and m.stage_idx == 8, m.mode)


func miniatura(i: int) -> Vector2:
	var l: Array = m.menu_ui.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c is Control and c.gui_input.is_connected(m._clica_arena))
	return meio(l[i]) if l.size() == Roster.STAGES.size() else Vector2(-1, -1)


func t_regras_mouse() -> void:
	m.casa.le({})
	await arena(Modo.CPU)
	await clica(meio(bt("REGRAS")))
	prova("mouse: REGRAS abre o painel", m.tela is TelaRegras)
	var t: TelaRegras = m.tela
	var ruim := ""
	for i in 4:
		var chave: String = TelaRegras.CHAVES[i]
		for k in range(t.fichas[i].size() - 1, -1, -1):
			await clica(meio(t.fichas[i][k]))
			if m.casa.rec[chave] != RegrasCasa.OPCOES[chave][k] or not t.fichas[i][k].escolhido or t.lin != i:
				ruim += " %s=%d" % [chave, k]
	prova("mouse: cada ficha poe a sua opcao", ruim == "", ruim)
	await clica(meio(t.fichas[0][0]))
	var antes: Dictionary = m.casa.rec.duplicate()
	for p in [Vector2(20, 450), Vector2(280, 180), Vector2(400, 290), Vector2(800, 720)]:
		await clica(p)
		await clica(p, MOUSE_BUTTON_RIGHT)
	prova("mouse: clicar fora (e botao direito) nao faz nada", m.tela == t and m.casa.rec == antes)
	clica(meio(t.baixo[0]), 0)
	await quadros(3)
	prova("mouse: apontar Padrão destaca", t.lin == 4 and t.col == 0 and t.baixo[0].escolhido)
	clica(meio(t.baixo[1]), 0)
	await quadros(3)
	prova("mouse: apontar Pronto destaca so ele", t.baixo[1].escolhido and not t.baixo[0].escolhido)
	await clica(meio(t.baixo[0]))
	prova("mouse: Padrão volta tudo", m.casa.rec == RegrasCasa.PADRAO and m.tela == t)
	await clica(meio(t.baixo[1]))
	prova("mouse: Pronto volta a mesma arena", m.tela == null and m.mode == "stage" and m.stage_idx == 3, "%s %d" % [m.mode, m.stage_idx])


func t_regras_controle() -> void:
	m.casa.le({})
	for x in [["Xbox Series Controller", "xbox", Modo.CPU], ["DualSense Wireless Controller", "ps", Modo.DOIS], ["Xbox Series Controller", "xbox", Modo.CPU_CPU]]:
		m.casa.le({})
		liga(0, x[0])
		await arena(x[2])
		var onde: int = m.stage_idx
		await pad(0, JOY_BUTTON_LEFT_SHOULDER)
		prova("%s modo %d: LB abre as regras" % [x[1], x[2]], m.tela is TelaRegras and m.ctl.aparelho == x[1], m.ctl.aparelho)
		var t: TelaRegras = m.tela
		for i in 4:  # cada linha: A anda pelas opcoes e da a volta, lados param nas pontas
			var chave: String = TelaRegras.CHAVES[i]
			var ops: Array = RegrasCasa.OPCOES[chave]
			var vistos := {}
			for k in ops.size():
				await pad(0, JOY_BUTTON_A)
				vistos[m.casa.rec[chave]] = true
			prova("%s: A passa por todas as opcoes de %s" % [x[1], chave], vistos.size() == ops.size() and m.casa.rec[chave] == RegrasCasa.PADRAO[chave] and t.lin == i)
			for k in ops.size():
				await pad(0, JOY_BUTTON_DPAD_LEFT)
			prova("%s: esquerda para na primeira de %s" % [x[1], chave], m.casa.rec[chave] == ops[0])
			await pad(0, JOY_BUTTON_DPAD_DOWN)
		prova("%s: depois das regras vem os botoes, em destaque" % x[1], t.lin == 4 and t.baixo[t.col].escolhido and not t.faixa.visible)
		await pad(0, JOY_BUTTON_DPAD_LEFT)
		prova("%s: lado escolhe Padrão" % x[1], t.col == 0 and t.baixo[0].escolhido)
		await pad(0, JOY_BUTTON_A)
		prova("%s: A em Padrão volta tudo" % x[1], m.casa.rec == RegrasCasa.PADRAO and m.tela == t)
		await pad(0, JOY_BUTTON_DPAD_RIGHT)
		await pad(0, JOY_BUTTON_A)
		prova("%s: A em Pronto volta a mesma arena" % x[1], m.tela == null and m.mode == "stage" and m.stage_idx == onde)
		await pad(0, JOY_BUTTON_RIGHT_SHOULDER)
		await pad(0, JOY_BUTTON_B)
		prova("%s: B volta a mesma arena" % x[1], m.tela == null and m.mode == "stage" and m.stage_idx == onde)
	# 2 jogadores: o segundo controle manda no painel como manda na escolha da arena
	liga(0, "Xbox Series Controller")
	liga(1, "DualSense Wireless Controller")
	await arena(Modo.DOIS)
	await pad(0, JOY_BUTTON_X)
	await pad(1, JOY_BUTTON_DPAD_RIGHT)
	var moveu: bool = m.stage_idx != 3
	await pad(1, JOY_BUTTON_LEFT_SHOULDER)
	var abriu: bool = m.tela is TelaRegras
	await pad(1, JOY_BUTTON_DPAD_RIGHT)
	await pad(1, JOY_BUTTON_B)
	prova("jogador 2 mexe na arena e nas regras do mesmo jeito", moveu and abriu and m.casa.rec.rounds == 3 and m.tela == null and m.mode == "stage", "%s %s %s" % [moveu, abriu, m.casa.rec])
	Input.emit_signal("joy_connection_changed", 1, false)
	m.casa.le({})


func t_placar() -> void:
	m.casa.le({"rounds": 3, "tempo": 0, "vida2": 50})
	await arena(Modo.DOIS)
	m.start_match()
	await quadros(20)
	prova("3 rounds, sem limite e vida 50% valem na luta", m.alvo() == 3 and m.casa.sem_limite() and m.fighters[1].max_hp < m.fighters[0].max_hp)
	m.match_winner = m.fighters[0]
	m.go_results()
	await quadros(20)
	prova("resultado mostra o placar", tem_texto("PLACAR DA SESSÃO") and tem_texto("J1   1 × 0   J2"), nome_tela())
	await aperta_tecla(KEY_ESCAPE)
	m.ctl.trava = 0
	await aperta_tecla(KEY_ESCAPE)
	await quadros(30)
	prova("selecao mostra o placar", m.tela is TelaSelecao and tem_texto("J1   1 × 0   J2"), nome_tela())
	m.casa.le({})


func tem_texto(s: String) -> bool:
	for l in m.tela_ui.find_children("*", "Label", true, false):
		if l.text == s and not l.is_queued_for_deletion():
			return true
	return false


# ------------------------------------------------------------ tutorial

func t_escolha() -> void:
	TutorialAvancado.feitas = {}
	await menu_em(Modo.TUTORIAL)
	prova("menu TUTORIAL abre a escolha", m.tela is TelaTutorialEscolha)
	var t: TelaTutorialEscolha = m.tela
	clica(meio(t.bts[1]), 0)
	await quadros(3)
	prova("mouse: apontar Avançado destaca so ele", t.idx == 1 and t.bts[1].escolhido and not t.bts[0].escolhido)
	for p in [Vector2(20, 450), Vector2(1100, 330), Vector2(800, 700)]:
		await clica(p)
		await clica(p, MOUSE_BUTTON_RIGHT)
	prova("mouse: clicar fora (e botao direito) nao faz nada", m.tela == t)
	await aperta_tecla(KEY_ESCAPE)
	await quadros(20)
	prova("ESC volta ao menu no item TUTORIAL", no_menu(Modo.TUTORIAL))
	for i in 2:
		await menu_em(Modo.TUTORIAL)
		await clica(meio(m.tela.bts[i]))
		await quadros(30)
		prova("mouse: clicar %s comeca essa parte" % ["Básico", "Avançado"][i], m.mode == "fight" and m.game_mode == Modo.TUTORIAL and (m.aula is TutorialAvancado) == (i == 1))
		m.sai_da_luta(true)
		await quadros(20)
	for x in [["Xbox Series Controller", "xbox"], ["DualSense Wireless Controller", "ps"]]:
		liga(0, x[0])
		await menu_em(Modo.TUTORIAL)
		t = m.tela
		var a := t.idx
		await pad(0, JOY_BUTTON_DPAD_DOWN)
		var b := t.idx
		await pad(0, JOY_BUTTON_DPAD_DOWN)
		prova("%s: percorre as duas partes" % x[1], a != b and t.idx == a and t.bts[a].escolhido and not t.bts[b].escolhido)
		await pad(0, JOY_BUTTON_B)
		await quadros(20)
		prova("%s: B volta ao menu no item TUTORIAL" % x[1], no_menu(Modo.TUTORIAL))
		await pad(0, JOY_BUTTON_A)
		await quadros(10)
		await pad(0, JOY_BUTTON_A)
		await quadros(30)
		prova("%s: A comeca o tutorial" % x[1], m.mode == "fight" and m.game_mode == Modo.TUTORIAL)
		m.sai_da_luta(true)
		await quadros(20)


## Pula as licoes com o VIEW/SHARE do controle ate a tela de fim.
func ate_o_fim(avancado: bool, d := 0) -> void:
	TutorialAvancado.avancado = avancado
	m.escolhe_modo(Modo.TUTORIAL)
	await quadros(100)
	var n: int = m.aula.lista.size()
	var vistas := 0
	for i in 60:
		if m.tela is TelaTutorialFim or m.tela != null:
			break
		if m.round_state == "fight":
			vistas += 1
			await pad(d, JOY_BUTTON_BACK)
		await quadros(10)
	prova("controle pula as %d licoes e chega ao fim" % n, m.tela is TelaTutorialFim and vistas == n, "%s %d" % [nome_tela(), vistas])
	await quadros(30)


func t_licoes() -> void:
	liga(0, "DualSense Wireless Controller")
	for avancado in [false, true]:
		await ate_o_fim(avancado)
		var t: TelaTutorialFim = m.tela
		var vistos := {}
		for i in t.ops.size() + 1:
			vistos[t.idx] = true
			await pad(0, JOY_BUTTON_DPAD_DOWN)
		prova("fim: o controle percorre os %d botoes" % t.ops.size(), vistos.size() == t.ops.size() and t.bts.filter(func(b): return b.escolhido).size() == 1)
		for i in t.ops.size():
			clica(meio(t.bts[i]), 0)
			await quadros(3)
			if t.idx != i or not t.bts[i].escolhido:
				falha("fim: apontar %s nao destaca" % t.ops[i])
		for p in [Vector2(20, 450), Vector2(1500, 450)]:
			await clica(p)
			await clica(p, MOUSE_BUTTON_RIGHT)
		prova("fim: clicar fora nao faz nada", m.tela == t)
		await pad(0, JOY_BUTTON_B)
		await quadros(30)
		prova("fim: B volta ao menu no item TUTORIAL", no_menu(Modo.TUTORIAL), nome_tela())
	for x in [[false, "Tutorial avançado"], [false, "Repetir o tutorial"], [true, "Repetir o tutorial"], [true, "Lutar contra a CPU"], [true, "Menu principal"]]:
		await ate_o_fim(x[0])
		await clica(meio(bt(x[1])))
		await quadros(60)
		var ok: bool
		match x[1]:
			"Tutorial avançado": ok = m.mode == "fight" and m.aula is TutorialAvancado and m.aula.idx == 0
			"Repetir o tutorial": ok = m.mode == "fight" and (m.aula is TutorialAvancado) == x[0] and m.aula.idx == 0
			"Lutar contra a CPU": ok = m.tela is TelaSelecao and m.game_mode == Modo.CPU
			_: ok = no_menu(Modo.TUTORIAL)
		prova("fim: clicar %s" % x[1], ok, nome_tela())
		m.sai_da_luta(true)
		await quadros(20)
	TutorialAvancado.avancado = false


func prova(nome: String, ok: bool, info := "") -> void:
	confere(nome + ("" if ok or info == "" else "  -> " + info), ok)
