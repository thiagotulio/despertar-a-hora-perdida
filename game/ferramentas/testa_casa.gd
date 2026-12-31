extends "res://ferramentas/testa_luta.gd"
## Regras da casa e placar da sessao, sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_casa.gd -- --perfil teste_x

const OUTROS := [Modo.HISTORIA, Modo.TREINO, Modo.DESAFIOS, Modo.TORRE, Modo.TUTORIAL, Modo.TORNEIO, Modo.FENDA, Modo.EQUIPE, Modo.CONTRATO, Modo.SOMBRA]
const FACIL := {"rounds": 1, "tempo": 60, "vida1": 50, "vida2": 70}


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	m.aj.muda("replay", false)
	for t in [t_save, t_opcoes, t_outros_modos, t_tres_rounds, t_sem_limite, t_registro, t_placar, t_painel]:
		m.casa.le({})
		m.casa.zera_placar()
		await t.call()
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


func regra(d: Dictionary) -> void:
	var r: Dictionary = RegrasCasa.PADRAO.duplicate()
	r.merge(d, true)
	m.casa.le(r)


## Derruba o lado p em cada round ate a luta acabar. Devolve quantos rounds foram.
func ate_vencer(p := 1) -> int:
	var rounds := 0
	for i in 5000:
		if m.match_winner or m.mode != "fight":
			break
		if m.round_state == "fight":
			rounds += 1
			m.fighters[p].hp = 0.0
		passa()
	return rounds


## Passa a comemoracao e chega ao resultado.
func ate_o_resultado() -> void:
	for i in 600:
		if m.mode != "fight":
			break
		passa()


func t_save() -> void:
	for lixo in [null, "x", 3, [], {}, {"rounds": 9, "tempo": "60", "vida1": null, "vida2": -1}, {"rounds": "3", "tempo": NAN}]:
		m.casa.le(lixo)
		confere("save estragado volta ao padrao", m.casa.rec == RegrasCasa.PADRAO, str(lixo))
	m.casa.le({"rounds": 3.0, "tempo": 0, "vida1": 85, "vida2": 12, "outra": 1})
	confere("o que presta fica, o resto nao", m.casa.rec == {"rounds": 3, "tempo": 0, "vida1": 85, "vida2": 100}, str(m.casa.rec))
	regra(FACIL)
	m._save_progress()
	m.casa.le({})
	m._load_progress()
	confere("as escolhas voltam do arquivo", m.casa.rec == FACIL, str(m.casa.rec))
	var cf := ConfigFile.new()
	cf.load("user://%sprogresso.cfg" % m.perfil)
	cf.set_value("jogo", "regras", "estragado")
	cf.save("user://%sprogresso.cfg" % m.perfil)
	m._load_progress()
	confere("arquivo com texto no lugar das regras", m.casa.rec == RegrasCasa.PADRAO)
	await process_frame


func t_opcoes() -> void:
	for g in [Modo.CPU, Modo.DOIS, Modo.CPU_CPU]:
		luta(0, 3, 3.0, g)
		var base: float = m.fighters[0].max_hp
		var base2: float = m.fighters[1].max_hp
		for n in [1, 2, 3]:
			regra({"rounds": n})
			confere("modo %d: %d rounds" % [g, n], m.alvo() == n)
		for s in [60, 99]:
			regra({"tempo": s})
			m.start_match()
			confere("modo %d: relogio %d" % [g, s], m.timer == float(s), str(m.timer))
		for pct in [100, 85, 70, 50]:
			for p in 2:
				regra({"vida%d" % (p + 1): pct})
				m.start_match()
				var f: Fighter = m.fighters[p]
				var o: Fighter = m.fighters[1 - p]
				var cheia: float = [base, base2][p]
				confere("modo %d: lado %d com %d%%" % [g, p + 1, pct], f.max_hp == roundf(cheia * pct / 100.0) and f.hp == f.max_hp and o.max_hp == [base, base2][1 - p], "%s %s" % [f.hp, o.max_hp])
		m.casa.le({})
		await process_frame


func t_outros_modos() -> void:
	for g in OUTROS:
		m.game_mode = g
		regra(FACIL.merged({"tempo": 0}, true))
		var c: RegrasCasa = m.casa
		confere("modo %d nao muda" % g, c.alvo() == 2 and c.tempo() == m.ROUND_TIME and not c.sem_limite() and c.vida(0) == 100 and c.vida(1) == 100 and not c.facilita() and c.dica().is_empty())
	for g in [Modo.TREINO, Modo.SOMBRA, Modo.HISTORIA]:
		var antes := []
		var depois := []
		for i in 2:
			regra({} if i == 0 else FACIL)
			m.story_foes = [3, 1]
			m.story_step = 0
			seed(7)
			luta(0, 3, 3.0, g)
			var l := [m.alvo(), m.fighters[0].max_hp, m.fighters[1].max_hp]
			if i == 0:
				antes = l
			else:
				depois = l
		confere("luta no modo %d igual com regras mexidas" % g, antes == depois, "%s %s" % [antes, depois])
		await process_frame


func t_tres_rounds() -> void:
	regra({"rounds": 3})
	luta(0, 3, 3.0, Modo.DOIS)
	var n := ate_vencer()
	confere("3 rounds: so acaba na terceira vitoria", n == 3 and m.fighters[0].rounds_won == 3 and m.match_winner == m.fighters[0], "%d" % n)
	ate_o_resultado()
	confere("chega ao resultado", m.mode == "results" or m.mode == "pagina", m.mode)
	luta(0, 3, 3.0, Modo.DOIS)
	for i in 4:
		for k in 600:
			if m.round_state == "fight":
				break
			passa()
		m.fighters[i % 2].hp = 0.0
		passa(2)
	for k in 600:
		if m.round_state == "fight":
			break
		passa()
	confere("2 a 2 vira o round final", m.round_final() and m.round_num == 5)
	regra({"rounds": 1})
	luta(0, 3, 3.0, Modo.CPU)
	confere("1 round acaba na primeira", ate_vencer() == 1 and m.match_winner != null)
	await process_frame


func t_sem_limite() -> void:
	regra({"tempo": 0})
	luta(0, 3, 6.0, Modo.DOIS)
	passa(7000)
	await process_frame
	confere("sem limite: o relogio nao anda", m.round_state == "fight" and m.round_num == 1 and m.timer == m.ROUND_TIME, "%s %s" % [m.round_state, m.timer])
	regra({"tempo": 60})
	luta(0, 3, 6.0, Modo.DOIS)
	passa(3400)
	confere("60 segundos: ainda lutando aos 56", m.round_state == "fight" and m.round_num == 1, str(m.timer))
	passa(260)
	confere("60 segundos: o tempo acaba", m.round_state == "ko" or m.round_num > 1, str(m.timer))
	await process_frame


func t_registro() -> void:
	var casos := [[{}, true], [{"rounds": 3}, true], [{"rounds": 1}, false], [{"vida2": 85}, false], [{"vida1": 50}, true], [{"tempo": 0}, true]]
	for c in casos:
		regra(c[0])
		luta(0, 3, 3.0, Modo.CPU)
		for f in m.fighters:
			f.controller = null
		var lutas: int = m.conq.d.lutas
		confere("registro com %s" % str(c[0]), m.conq.vale() == c[1])
		ate_vencer()
		ate_o_resultado()
		confere("  e a conta de lutas", m.conq.d.lutas == lutas + int(c[1]), "%d %d" % [lutas, m.conq.d.lutas])
		await process_frame


func dupla(venceu: int) -> void:
	luta(0, 3, 3.0, Modo.DOIS)
	ate_vencer(1 - venceu)
	ate_o_resultado()


func t_placar() -> void:
	var c: RegrasCasa = m.casa
	dupla(0)
	confere("conta a vitoria", c.placar == [1, 0] and c.seq == 1, str(c.placar))
	m.start_match()  # revanche
	ate_vencer()
	ate_o_resultado()
	confere("a revanche conta", c.placar == [2, 0] and c.seq == 2 and c.seq_de == 0, str(c.placar))
	dupla(1)
	confere("o outro lado zera a sequencia", c.placar == [2, 1] and c.seq == 1 and c.seq_de == 1, str(c.placar))
	luta(0, 3, 3.0, Modo.DOIS)
	m.fighters[1].hp = 0.0
	passa(2)
	m.sai_da_luta(false)
	confere("sair no meio nao conta", c.placar == [2, 1], str(c.placar))
	m.go_select()
	confere("na selecao o placar aparece", _tem("PLACAR DA SESSÃO"))
	luta(0, 3, 3.0, Modo.CPU)
	ate_vencer()
	ate_o_resultado()
	confere("contra a CPU nao conta", c.placar == [2, 1], str(c.placar))
	m.go_mode()
	confere("menu principal zera", c.placar == [0, 0] and c.seq == 0, str(c.placar))
	await process_frame


func _tem(t: String) -> bool:
	return m.tela_ui.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == t and not l.is_queued_for_deletion())


func tecla(k: int) -> void:
	for on in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = on
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		for i in 3:
			await process_frame


func t_painel() -> void:
	m.game_mode = Modo.CPU
	m.sel = [0, 3]
	m.go_stage()
	for i in 40:
		await process_frame
	await tecla(KEY_E)
	confere("E abre o painel na escolha da arena", m.tela is TelaRegras)
	for i in 40:
		await process_frame
	await tecla(KEY_D)
	confere("direita troca os rounds", m.casa.rec.rounds == 3)
	await tecla(KEY_S)
	await tecla(KEY_D)
	confere("sem limite pelo teclado", m.casa.rec.tempo == 0)
	await tecla(KEY_ESCAPE)
	confere("ESC volta para a arena", m.tela == null and m.mode == "stage", m.mode)
	m.casa.le({})
	m._load_progress()
	confere("e o que foi escolhido ficou salvo", m.casa.rec.rounds == 3 and m.casa.rec.tempo == 0)
	m.casa.abre()
	m.tela._escolhe(4, 0)
	confere("botao Padrão desfaz", m.casa.rec == RegrasCasa.PADRAO)
	m.tela._escolhe(4, 1)
	confere("botao Pronto fecha", m.tela == null and m.mode == "stage")
	m.game_mode = Modo.HISTORIA
	m.go_stage()
	for i in 40:
		await process_frame
	await tecla(KEY_E)
	confere("nos outros modos nao ha painel", m.tela == null)
