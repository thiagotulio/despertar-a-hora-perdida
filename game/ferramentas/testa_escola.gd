extends "res://ferramentas/testa_luta.gd"
## Tutorial avancado, sem janela. Tudo feito com teclas de verdade:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_escola.gd -- --perfil teste_x

var segura := {}   # tecla -> esta apertada


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	m.aj.muda("replay", false)
	for t in [t_escapa, t_contra, t_antiaereo, t_assina, t_quebra, t_ruptura, t_parede, t_parado, t_errado, t_basico, t_progresso, t_telas]:
		solta()
		await t.call()
		await process_frame
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


func aperta(k: int, on := true) -> void:
	if segura.get(k, false) == on:
		return
	segura[k] = on
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func solta() -> void:
	for k in segura.keys():
		aperta(k, false)


func tec(acao: String) -> int:
	return m.ctl.teclas[0][acao][0]


## Um toque: aperta, anda um passo e solta.
func toca(acao: String) -> void:
	aperta(tec(acao))
	passo()
	aperta(tec(acao), false)


func passo(n := 1) -> void:
	for i in n:
		passa()
		m.ctl.novos_l.clear()  # o que o _physics_process do controle faz a cada quadro
		m.ctl.novos_m.clear()


## Abre o tutorial na licao i e espera o "LUTE!".
func licao(i: int, adv := true) -> Tutorial:
	solta()
	TutorialAvancado.avancado = adv
	m.game_mode = Modo.TUTORIAL
	m.sel = [0, 3]
	m.stage_idx = 0
	m.start_match()
	for k in 200:
		if m.round_state == "fight":
			break
		passo()
	m.aula.comeca(i)
	passo(2)
	return m.aula


## Passa ate a condicao valer. Devolve se valeu dentro do prazo.
func ate(c: Callable, segundos := 6.0) -> bool:
	for i in int(segundos * 60):
		if c.call():
			return true
		passo()
	return false


func passou(a: Tutorial) -> bool:
	return a.won_t >= 0.0


func a_() -> Fighter:
	return m.fighters[0]


func b_() -> Fighter:
	return m.fighters[1]


func t_escapa() -> void:
	var a := licao(0)
	confere("escapa: o boneco agarra", ate(func() -> bool: return a_().state == Estado.HELD))
	passo(2)
	toca("throw")
	confere("escapa: Agarrar na hora certa passa", ate(func() -> bool: return passou(a), 1.0))


func t_contra() -> void:
	var a := licao(1)
	confere("contra: o boneco prepara o golpe", ate(func() -> bool: return b_().state == Estado.ATTACK))
	passo(8)
	toca("light")
	confere("contra: acertar no preparo passa", ate(func() -> bool: return passou(a), 1.0), "contras %d" % m.est[0].contras)


func t_antiaereo() -> void:
	var feito := false
	var a: Tutorial
	for atraso in [14, 10, 18, 22, 6]:
		a = licao(2)
		if not ate(func() -> bool: return b_().state == Estado.JUMP):
			break
		passo(atraso)
		toca("heavy")
		if ate(func() -> bool: return passou(a), 1.0):
			feito = true
			break
	confere("antiaereo: forte em quem pula passa", feito)


func t_assina() -> void:
	var a := licao(3)
	aperta(tec("left"))
	passo(1)
	aperta(tec("heavy"))
	passo(2)
	solta()
	confere("assinatura: trás + forte passa", ate(func() -> bool: return passou(a), 1.5), a_().move_name)


## Fraco, fraco, fraco, forte, um a cada golpe que encosta.
func combina() -> void:
	var f := a_()
	if f.can_act():
		toca("light")
	elif f.state == Estado.ATTACK and f.move_connected:
		toca("heavy" if f.move_name == "light3" else "light")
	else:
		passo()


func t_quebra() -> void:
	var a := licao(4)
	for i in 1200:
		if passou(a):
			break
		if a_().can_act() and absf(a_().position.x - b_().position.x) > 1.1:
			aperta(tec("right"))
			passo()
			aperta(tec("right"), false)
		else:
			combina()
	confere("quebra: bater na defesa ate acabar passa", passou(a), "guarda %.0f quebras %d" % [b_().guarda, m.quebras])


func t_ruptura() -> void:
	var a := licao(5)
	confere("ruptura: o boneco emenda o combo", ate(func() -> bool: return a_().combo_taken >= 2), str(a_().combo_taken))
	a_().meter = 100.0
	toca("throw")
	confere("ruptura: Agarrar no meio do combo passa", ate(func() -> bool: return passou(a), 1.0), "meter %.0f" % a_().meter)


## O combo da parede pelas teclas, ate o quique; depois um fraco no rival que volta.
func combo_parede(a: Tutorial, atraso: int, segue: bool) -> void:
	var antes: int = m.walls
	toca("heavy")
	ate(func() -> bool: return a_().move_connected, 1.0)
	toca("up")
	ate(func() -> bool: return a_().state == Estado.JUMP, 1.0)
	passo(3)
	toca("light")
	ate(func() -> bool: return a_().move_connected, 1.0)
	toca("light")
	ate(func() -> bool: return a_().move_name == "air2" and a_().move_connected, 1.0)
	toca("heavy")
	var quicou := ate(func() -> bool: return m.walls > antes, 1.5)
	if not quicou or not segue:
		return
	passo(atraso)
	toca("light")
	ate(func() -> bool: return passou(a), 1.0)


func t_parede() -> void:
	var a := licao(6)
	combo_parede(a, 0, false)
	confere("parede: o combo no ar faz o rival quicar", m.walls > a.antes.w or b_().state in [Estado.DOWN, Estado.GETUP])
	confere("parede: so o quique nao passa", not passou(a))
	var feito := false
	for atraso in [36, 34, 40, 38, 32]:
		a = licao(6)
		combo_parede(a, atraso, true)
		if passou(a):
			feito = true
			break
	confere("parede: acertar depois do quique passa", feito)


## 20 s sem tocar em nada: nada trava, ninguem morre, vida e mana voltam.
func t_parado() -> void:
	for i in TutorialAvancado.AVANCADAS.size():
		var a := licao(i)
		a_().meter = 0.0
		var minimo := 1.0
		for q in 1200:
			passo()
			minimo = minf(minimo, a_().hp / a_().max_hp)
		var id: String = a.lista[a.idx].id
		confere("parado 20 s na licao %s" % id, a.idx == i and not passou(a) and m.round_state == "fight" and m.mode == "fight" and a_().hp > 0.0 and b_().hp > 0.0 and a_().meter == 100.0, "vida min %.2f hp %.0f" % [minimo, a_().hp])
		# e ainda da para agir
		confere("  e o heroi volta a agir", ate(func() -> bool: return a_().can_act(), 4.0), a_().state)
		if id == "parede":
			confere("  e continua junto da parede", b_().position.x > 6.0, str(b_().position.x))
		a_().hp = 1.0
		confere("  vida no fim volta", ate(func() -> bool: return a_().hp > a_().max_hp * 0.3, 10.0) or id in ["ruptura", "antiaereo", "escapa", "contra"], str(a_().hp))


## Fazer outra coisa nao passa.
func t_errado() -> void:
	for i in TutorialAvancado.AVANCADAS.size():
		var a := licao(i)
		var id: String = a.lista[a.idx].id
		for q in 900:
			if passou(a):
				break
			match id:
				"escapa":  # agarrar a toda hora, mas nunca logo depois de ser pego
					if a_().state != Estado.HELD and b_().state != Estado.ATTACK and q % 120 == 0 and absf(a_().position.x - b_().position.x) > 2.0:
						toca("throw")
					else:
						passo()
				"contra":  # bate so quando ele nao esta atacando
					if b_().state != Estado.ATTACK and a.ritmo < 0.6 and q % 20 == 0:
						toca("light")
					else:
						passo()
				"antiaereo":  # fraco em vez do forte
					if b_().state == Estado.JUMP and q % 10 == 0:
						toca("light")
					else:
						passo()
				"assina":  # forte sem segurar para tras
					if q % 60 == 0:
						toca("heavy")
					else:
						passo()
				"quebra":  # um toque solto de vez em quando: a defesa se recupera
					if q % 180 == 0:
						toca("light")
					else:
						passo()
				"ruptura":  # defende em vez de romper
					aperta(tec("down"))
					passo()
				"parede":  # so bate no chao
					if q % 30 == 0:
						toca("light")
					else:
						passo()
		solta()
		confere("fazer outra coisa nao passa: %s" % id, not passou(a) and a.idx == i)


func t_basico() -> void:
	var a := licao(0, false)
	confere("o basico continua com 8 licoes", not a is TutorialAvancado and a.lista.size() == 8 and a.lista == Tutorial.LIST)
	confere("na licao basica a defesa nao quebra", not a.quebravel() and not m.regras._desgasta(b_(), 10000.0))
	for i in 8:
		a.pula()
	confere("pular tudo termina o basico", a.fim and m.tela is TelaTutorialFim and TutorialAvancado.feitas.has("basico") and m.tela.ops[0] == "Tutorial avançado", str(TutorialAvancado.feitas))
	m.tela.clique = 0
	m.tela.tick(DT)
	confere("do fim do basico da para ir ao avancado", m.aula is TutorialAvancado and m.tela == null)
	for i in 7:
		m.aula.pula()
	confere("pular tudo termina o avancado", m.tela is TelaTutorialFim and TutorialAvancado.feitas.has("avancado") and m.tela.ops.size() == 3)
	m.sai_da_luta(true)


func t_progresso() -> void:
	for lixo in [null, 3, "x", [], {"basico": 1, "avancado": "sim"}]:
		confere("save estragado nao marca nada", TutorialAvancado.le(lixo).is_empty(), str(lixo))
	TutorialAvancado.feitas = {"avancado": true}
	m.boss_unlocked = true
	m._save_progress()
	TutorialAvancado.feitas = {}
	m.boss_unlocked = false
	m._load_progress()
	confere("a marca volta do arquivo sem perder o resto", TutorialAvancado.feitas == {"avancado": true} and m.boss_unlocked, str(TutorialAvancado.feitas))


func t_telas() -> void:
	TutorialAvancado.feitas = {}
	m.conq.d.feitas.erase("tutorial")
	var largo := 0.85 * (860.0 - 52.0)  # 15% de folga: a fonte do Linux e mais larga
	for l in TutorialAvancado.AVANCADAS:
		var h: float = m.font.get_multiline_string_size(l.texto, HORIZONTAL_ALIGNMENT_CENTER, largo, 22).y
		confere("texto cabe em 2 linhas: %s" % l.id, h <= m.font.get_height(22) * 2.0 + 1.0, "%.0f" % h)
	m.go_mode()
	TelaMenu.idx = TelaMenu.ITENS.map(func(x: Array) -> String: return x[0]).find("TUTORIAL")
	m.go_mode()
	m.tela._entra()
	confere("TUTORIAL no menu abre a escolha", m.tela is TelaTutorialEscolha and m.tela.idx == 0)
	m.tela.clique = 1
	m.tela.tick(DT)
	confere("Avancado comeca o avancado", m.aula is TutorialAvancado and m.mode == "fight")
	m.go_pause()
	confere("a pausa conta as 7", m.tela.raiz.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "1/7"))
	m.despausa()
	m.abre(TelaTutorialEscolha.new(), "options")
	m.tela.clique = 0
	m.tela.tick(DT)
	confere("Basico comeca o basico", not m.aula is TutorialAvancado)
