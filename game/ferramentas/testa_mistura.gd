extends "res://ferramentas/testa_luta.gd"
## Misturas: torneio, roupas, Pesadelo e reforcadas, com saida e recomeco no meio. Sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_mistura.gd -- --perfil teste_x [--so nome]


func _quadros(n: int) -> void:
	for i in n:
		passa()
		if i % 4 == 0:
			await process_frame


func _limpo() -> String:
	var r := ""
	if not m.hazards.is_empty():
		r += " golpes soltos %d" % m.hazards.size()
	if Engine.time_scale != 1.0:
		r += " tempo %.2f" % Engine.time_scale
	if m.dim_rect.color.a > 0.0 or is_instance_valid(m.cutin):
		r += " tela escura"
	for f in m.fighters:
		var x: Reforco = f.reforco
		if not x.passos.is_empty() or x.onda != 0 or x.doses != 0 or x.pede_t > 0.0:
			r += " reforco sujo em %s" % f.data.id
	return r


func t_reforcada_e_sair() -> void:
	var ruim := ""
	for id in 16:
		for n in ["special", "special2"]:
			for quando in [4, 30, 75]:
				var como: int = (id + quando) % 4
				var l := luta(id, (id + 3) % 16, 1.6, 0)
				l[0].controller.l[1] = {"special": true, "heavy": true, "block": n == "special2"}
				await _quadros(quando)
				m.go_pause()
				await process_frame
				match como:
					0:
						m.reinicia_luta()
					1:
						m.sai_da_luta(false)
						m.go_mode()
						m.escolhe_modo(4)
						luta(id, 1, 2.0, 4)
					2:
						m.sai_da_luta(true)
						luta(1, id, 2.0, 5)
					3:
						m.sai_da_luta(true)
						luta(id, id, 2.0, 1)
				m.round_state = "intro"
				var s := _limpo()
				if s != "":
					ruim += "\n  %d %s passo %d saida %d:%s" % [id, n, quando, como, s]
				await _quadros(3)
	confere("pausar e sair no meio de cada reforcada nao deixa resto", ruim == "", ruim)


func t_torneio() -> void:
	for gente in [1, 2]:
		m.diff = 3
		m.go_mode()
		m.torneio = Torneio.new(m, gente)
		m.sel = [15, 15]
		m.cor = [2, 3]
		m.torneio.comeca()
		var t: Torneio = m.torneio
		var voltas := 0
		var ruim := ""
		while t.fase < 3 and voltas < 30:
			voltas += 1
			var tem_gente := not t.gente(t.fase, t.luta).is_empty()
			if not tem_gente:
				t.resolve()
				continue
			t.lutar()
			m.round_state = "fight"
			for f in m.fighters:
				f.set_state(Estado.IDLE)
				f.meter = 100.0
				if f.controller == null:
					f.controller = Mao.new()
					f.controller.l[2] = {"special": true, "heavy": true}
			await _quadros(20 + voltas * 7)
			if voltas % 3 == 1:  # reinicia no meio
				m.go_pause()
				await process_frame
				m.reinicia_luta()
				ruim += _limpo()
			elif voltas % 3 == 2:  # sai para a chave e volta
				m.go_pause()
				await process_frame
				m.sai_da_luta(false)
				await _quadros(3)
				if m.mode != "chave":
					ruim += " saiu para %s" % m.mode
				continue
			var roupas: Array = m.fighters.map(func(f): return f.cor)
			var l := t.lados(t.fase, t.luta)
			if roupas != [t.roupa[l[0]], t.roupa[l[1]]]:
				ruim += " roupa %s" % str(roupas)
			# o jogador da esquerda (ou o unico) vence
			var vence: int = 0 if t.dono[l[0]] >= 0 else 1
			m.match_winner = m.fighters[vence]
			m.match_winner.rounds_won = 2
			m.go_results()
			await _quadros(3)
		confere("torneio de %d do comeco ao fim com pausa, recomeco e saida" % gente, t.fase == 3 and ruim == "", "fase %d, %d voltas%s" % [t.fase, voltas, ruim])
		m.go_mode()
		confere("sair do torneio apaga a chave", m.torneio == null)
	m.escolhe_modo(2)
	confere("CPU x CPU depois do torneio usa a roupa original", m.cor == [0, 0], str(m.cor))
	m.diff = 1


func t_roupa_igual() -> void:
	m.cor = [0, 0]
	var l := luta(3, 3, 2.0)
	var a: int = l[1].cor
	l = luta(3, 5, 2.0)
	confere("roupa trocada por serem iguais vale so naquela luta", a == 1 and l[1].cor == 0, "%d, depois %d" % [a, l[1].cor])


func t_desafio_com_reforcada() -> void:
	luta(1, 3, 1.2, 5)
	m.trial.idx = 1  # Emenda pede a habilidade: a reforcada tambem vale
	for n in ["light1", "light2", "light3"]:
		m.trial.on_hit(n, n == "light1")
	m.fighters[0].reforco.usou = true
	m.trial.on_hit("special", false)
	confere("reforcada vale onde o desafio pede a habilidade", m.trial.best == 4, str(m.trial.seq))


## CPU contra CPU no nivel do Pesadelo: nada de lutador preso nem conta errada.
func t_pesadelo() -> void:
	var ruim := {}
	var usadas := 0
	for k in 16:
		seed(100 + k)
		m.game_mode = Modo.CPU_CPU
		m.sel = [k, (k * 5 + 7) % 16]
		m.stage_idx = k % Roster.STAGES.size()
		m.start_match()
		for f in m.fighters:
			f.controller = FighterAI.new(1.0)
		var p := 0
		while m.mode == "fight" and p < 60 * 400:
			passa()
			p += 1
			if p % 4 == 0:
				await process_frame
			if m.mode != "fight":
				break
			for f in m.fighters:
				usadas += int(f.state == Estado.ATTACK and f.move.has("ex") and f.st_time < DT)
				if m.round_state != "fight":
					continue
				if f.st_time > LIMITE.get(f.state, 9999.0):
					ruim["%d %s preso em %s %s" % [k, f.data.id, f.state, f.move_name]] = true
				if f.meter < 0.0 or f.meter > 100.0 or f.hp > f.max_hp + 0.01 or f.hp <= 0.0:
					ruim["%d %s conta errada" % [k, f.data.id]] = true
		if m.mode == "fight":
			ruim["%d luta sem fim" % k] = true
	confere("16 lutas CPU x CPU no Pesadelo terminam sem estado preso", ruim.is_empty(), "%s reforcadas %d" % [", ".join(ruim.keys()), usadas])


## Historia: entra na selecao e sobe ate acabar, vencendo tudo menos o que o teste mandar.
func _sobe(hero: int) -> void:
	m.go_mode()
	m.game_mode = Modo.HISTORIA
	m.sel = [hero, 0]
	m.cor = [0, 0]
	m.start_story()


func _fim_da_luta(vence: bool) -> void:
	m.match_winner = m.fighters[0 if vence else 1]
	m._story_continue()


## Vence ate chegar ao capitulo pedido (ou ao final).
func _ate(passo: int) -> void:
	while m.mode == "dialog" and m.story_step < passo:
		m.start_match()
		_fim_da_luta(true)


func t_historia_sem_cair() -> void:
	m.historia.vistos = {}
	var ruim := ""
	for hero in 16:
		_sobe(hero)
		var chefes: int = m.story_foes.size()
		_ate(chefes)
		if not (m.mode == "dialog" and m.historia.secreto() and m.sel == [hero, hero] and m.stage_idx == Roster.HOME[Roster.BOSS]):
			ruim += " %d nao chegou" % hero
			continue
		m.start_match()
		var b: Fighter = m.fighters[1]
		if b.data.id != Roster.LIST[hero].id or b.cor == m.fighters[0].cor or b.desperto_t <= 0.0 or b.max_hp <= m.fighters[0].data.hp or b.data.name != "REFLEXO" or Roster.LIST[hero].name == "REFLEXO":
			ruim += " %d reflexo errado" % hero
		_fim_da_luta(true)
		if not (m.mode == "ending" and m.historia.falta):
			ruim += " %d sem final verdadeiro" % hero
		m.historia.sai_do_final()
		if not (m.mode == "ending" and m.historia.vistos.has(Roster.LIST[hero].id)):
			ruim += " %d nao marcou" % hero
		m.historia.sai_do_final()
		if m.mode != "title":
			ruim += " %d saiu para %s" % [hero, m.mode]
	confere("sem cair, os 16 chegam ao reflexo e ao final verdadeiro", ruim == "", ruim)


func t_historia_caindo() -> void:
	m.historia.vistos = {}
	for como in ["derrota", "recomeco"]:
		_sobe(0)
		_ate(1)
		m.start_match()
		if como == "derrota":
			_fim_da_luta(false)
		else:
			m.go_pause()
			m.reinicia_luta()
		_fim_da_luta(true)
		_ate(99)
		confere("com %s nao ha capitulo secreto" % como, m.mode == "ending" and not m.historia.falta and m.historia.tombou and m.historia.vistos.is_empty())
	_sobe(3)
	confere("subir de novo zera as quedas", not m.historia.tombou)
	var n: int = m.story_foes.size()
	_ate(n)
	m.start_match()
	for i in 3:
		_fim_da_luta(false)
	confere("perder o secreto repete a mesma luta", m.mode == "fight" and m.historia.secreto() and m.fighters[1].data.name == "REFLEXO" and m.boss_unlocked)
	m.go_pause()
	m.reinicia_luta()
	_fim_da_luta(true)
	confere("repetir o secreto ainda da o final verdadeiro", m.mode == "ending" and m.historia.falta and not m.historia.tombou)


func t_historia_fenda() -> void:
	var ruim := ""
	for hero in 16:
		_sobe(hero)
		_ate(Historia.CAP_REGRA)
		var id: String = Historia.REGRA[Roster.LIST[hero].id]
		if not (m.historia.regra and m.historia.regra.regra[0] == id and m.fenda == null):
			ruim += " %d sem a regra" % hero
			continue
		m.start_match()
		await _quadros(2)
		var a: Fighter = m.fighters[0]
		var base: Dictionary = Roster.LIST[hero]
		var ok: bool = {"vento": a.data.speed > base.speed, "leve": a.grav < Fighter.GRAV, "relogio": m.timer <= 30.0, "desperta": a.desperto_t > 0.0, "mare": true}[id]
		m.round_state = "fight"
		var mana: float = a.meter
		await _quadros(30)
		if not ok or id == "mare" and a.meter <= mana or m.fighters[1].max_hp != m.fighters[1].data.hp:
			ruim += " %d %s nao valeu" % [hero, id]
		_fim_da_luta(true)
		if m.historia.regra != null:
			ruim += " %d regra sobrou" % hero
	confere("o terceiro capitulo usa a regra fixa do heroi, e so ele", ruim == "", ruim)
	confere("a regra de cada heroi existe na fenda", Historia.REGRA.values().all(func(id): return Fenda.REGRAS.any(func(r): return r[0] == id)))


func t_historia_sair_no_meio() -> void:
	for passo in [Historia.CAP_REGRA, 5]:
		_sobe(1)
		_ate(passo)
		m.start_match()
		await _quadros(20)
		m.go_pause()
		await process_frame
		m.sai_da_luta(true)
		luta(1, 1, 2.0)
		var limpo: bool = m.fighters[1].data.name != "REFLEXO" and m.fighters[0].grav == Fighter.GRAV and m.fighters[0].desperto_t == 0.0 and m.fighters[1].desperto_t == 0.0 and _limpo() == ""
		_sobe(1)
		confere("sair no capitulo %d nao deixa resto" % (passo + 1), limpo and m.historia.regra == null and m.story_step == 0 and m.story_foes.size() == 5 and not m.historia.falta, _limpo())
		m.go_title()


## Monta duas equipes e entra na primeira luta, com maos roteirizadas.
func _equipe(gente: int, um := [0, 1, 2], dois := [3, 4, 5]) -> Equipe:
	m.go_mode()
	m.game_mode = Modo.EQUIPE
	m.equipe = Equipe.new(m, gente)
	m.equipe.times = [um.duplicate(), dois.duplicate()]
	m.equipe.roupas = [[0, 0, 0], [0, 0, 0]]
	m.stage_idx = 0
	m.equipe.recomeca()
	_maos()
	return m.equipe


func _maos() -> void:
	m.round_state = "fight"
	for f in m.fighters:
		f.controller = Mao.new()
		f.set_state(Estado.IDLE)


## Deixa a luta com estas vidas, acaba o tempo e espera a proxima (ou o resultado). Passa pelo main inteiro.
func _tempo_acaba(va: float, vb: float, resta := 0.0) -> void:
	m.fighters[0].hp = m.fighters[0].max_hp * va
	m.fighters[1].hp = m.fighters[1].max_hp * vb
	if resta > 0.0:  # nocaute, com relogio sobrando
		m.timer = resta
	else:
		m.timer = 0.001
	var antes: int = m.equipe.lutas
	for i in 60 * 14:
		passa()
		if i % 4 == 0:
			await process_frame
		if m.equipe == null or m.equipe.lutas > antes:
			break
	if m.mode == "fight":
		_maos()


func t_equipe() -> void:
	var e := _equipe(1)
	var f: Array = m.fighters
	confere("equipe: a primeira luta comeca cheia e sem mana", f[0].hp == f[0].max_hp and f[1].hp == f[1].max_hp and f[0].meter == 0.0 and f[1].meter == 0.0 and m.alvo() == 1)
	f[0].meter = 60.0
	await _tempo_acaba(0.5, 0.3)
	f = m.fighters
	confere("equipe: quem fica guarda vida mais 15% e a mana", is_equal_approx(f[0].hp, f[0].max_hp * 0.65) and f[0].meter >= 60.0 and f[0].meter < 62.0, "%.2f, mana %.0f" % [f[0].hp / f[0].max_hp, f[0].meter])
	confere("equipe: entra o seguinte, cheio e com uma barra", m.mode == "fight" and f[0].data.id == Roster.LIST[0].id and f[1].data.id == Roster.LIST[4].id and f[1].hp == f[1].max_hp and f[1].meter == Equipe.BARRA and e.atual == [0, 1] and e.derrubou[0] == [1, 0, 0])
	await _tempo_acaba(0.4, 0.0, m.ROUND_TIME)
	f = m.fighters
	confere("equipe: vencer rapido cura mais", e.vida[0] > 0.64 and e.vida[0] <= 0.65 and e.derrubou[0] == [2, 0, 0], "%.3f" % e.vida[0])
	confere("equipe: so a luta que pode acabar vale replay e pagina", e.decide())
	await _tempo_acaba(0.95, 0.96)
	f = m.fighters
	confere("equipe: a recuperacao nao passa da vida cheia", f[1].hp == f[1].max_hp and f[0].data.id == Roster.LIST[1].id and f[0].meter == Equipe.BARRA and e.derrubou[1] == [0, 0, 1])
	await _tempo_acaba(0.0, 0.0, 50.0)  # nocaute duplo: a CPU so tinha esse
	confere("equipe: nocaute duplo tira os dois e quem tem gente sobrando vence", e.vencedor == 0 and e.empates == 1 and e.atual == [2, 3] and e.derrubou[0] == [2, 1, 0] and m.mode == "results" and m.tela is TelaEquipeFim)
	await _quadros(200)
	confere("equipe: o resultado fica parado na tela", m.mode == "results" and e.lutas == 4)
	m.tela.clique = 0
	m.tela.tick(DT)
	f = m.fighters
	confere("equipe: revanche com as mesmas equipes, do zero", m.mode == "fight" and m.equipe == e and e.times == [[0, 1, 2], [3, 4, 5]] and e.atual == [0, 0] and e.lutas == 0 and e.vencedor == -1 and f[0].hp == f[0].max_hp and f[0].meter == 0.0 and e.derrubou == [[0, 0, 0], [0, 0, 0]])


func t_equipe_empate() -> void:
	var e := _equipe(1)
	await _tempo_acaba(0.5, 0.5)
	confere("equipe: mesma vida no fim do tempo tira os dois", e.atual == [1, 1] and e.empates == 1 and m.fighters[0].meter == Equipe.BARRA and m.fighters[1].meter == Equipe.BARRA and e.derrubou == [[0, 0, 0], [0, 0, 0]])
	confere("equipe: no meio do confronto nao ha replay nem pagina", not e.decide() and not m.replay.vale() and not m.pagina.vale())
	await _tempo_acaba(0.5, 0.5)
	await _tempo_acaba(0.0, 0.0, 40.0)
	var f: Array = m.fighters
	confere("equipe: empate entre os ultimos vira desempate", e.desempate and e.vencedor == -1 and m.mode == "fight" and e.atual == [2, 2] and is_equal_approx(f[0].hp, f[0].max_hp * 0.3) and is_equal_approx(f[1].hp, f[1].max_hp * 0.3) and e.titulo() == "DESEMPATE")
	await _tempo_acaba(0.1, 0.2)
	confere("equipe: o desempate decide", e.vencedor == 1 and m.mode == "results" and e.derrubou[1] == [0, 0, 1])
	m.go_mode()


func t_equipe_pausa() -> void:
	var ruim := ""
	for quando in [5, 40, 90]:
		var e := _equipe(1, [0, 1, 2], [0, 7, 9])
		await _tempo_acaba(0.4, 0.2)
		m.fighters[0].meter = 100.0
		m.fighters[0].controller.l[1] = {"ult": true}
		await _quadros(quando)
		m.go_pause()
		await process_frame
		m.tela._vai(1)
		m.tela._entra()
		ruim += _limpo()
		if m.paused or m.mode != "fight" or e.atual != [0, 0] or m.fighters[1].data.id != Roster.LIST[0].id or m.fighters[0].cor == m.fighters[1].cor:
			ruim += " recomeco no passo %d" % quando
		_maos()
		await _quadros(quando)
		m.go_pause()
		await process_frame
		m.sai_da_luta(false)
		await _quadros(3)
		if not m.tela is TelaEquipeMonta or not m.fighters.is_empty():
			ruim += " saiu para %s" % m.mode
	confere("equipe: recomecar e sair pela pausa em qualquer hora", ruim == "", ruim)
	_equipe(1)
	m.go_pause()
	await process_frame
	m.sai_da_luta(true)
	confere("equipe: menu principal apaga o confronto", m.equipe == null and m.mode == "mode")
	_equipe(1)
	luta(0, 1)
	confere("equipe: nao vaza para outra luta", m.equipe == null and m.alvo() == 2 and m.fighters[0].hp == m.fighters[0].max_hp)


func t_equipe_escolha() -> void:
	m.escolhe_modo(Modo.EQUIPE)
	confere("equipe: a entrada pergunta quantos jogadores", m.tela is TelaEquipe)
	m.sel = [2, 2]
	m.tela.clique = 1
	m.tela.tick(DT)
	var t: TelaEquipeMonta = m.tela
	var e: Equipe = m.equipe
	confere("equipe: em dois jogadores cada um tem o seu comando", e.n == 2 and m.ctl.dupla())
	t._poe(0)
	t._poe(0)
	confere("equipe: nao aceita o mesmo lutador duas vezes", e.times[0] == [2])
	t._poe(1)
	for i in [5, 8]:
		t._vai(0, i)
		t._veste(0, 2)
		t._poe(0)
	t._vai(0, 11)
	confere("equipe: pronto espera o outro", m.tela == t and e.times[0] == [2, 5, 8] and t.cur[0] == 8)
	t._vai(1, 5)
	t._poe(1)
	t._tira(1)
	t._poe(1)
	t._vai(1, 9)
	t._poe(1)
	confere("equipe: dois jogadores vao para a arena", m.mode == "stage" and e.times[1] == [2, 5, 9], str(e.times))
	m.start_match()
	var f: Array = m.fighters
	confere("equipe: os dois lados sao de gente, e iguais trocam de roupa", f[0].controller == null and f[1].controller == null and f[0].cor != f[1].cor and m.ctl.dupla())
	e.atual = [1, 1]
	e._escala()
	m.start_match()
	f = m.fighters
	confere("equipe: a roupa escolhida vai para a luta", f[0].cor == e.roupas[0][1] and f[1].cor == e.roupas[1][1] and f[0].cor == m.cor_de(0))
	m.cor_pref.clear()
	m.escolhe_modo(Modo.EQUIPE)
	m.tela.clique = 0
	m.tela.tick(DT)
	t = m.tela
	for i in [3, 4, 6]:
		t._vai(0, i)
		t._poe(0)
	e = m.equipe
	var c: Array = e.times[1]
	confere("equipe: um jogador escolhe a dificuldade, e a CPU sorteia sem repetir", m.mode == "diff" and c.size() == 3 and c[0] != c[1] and c[1] != c[2] and c[0] != c[2] and not m.ctl.dupla(), str(c))
	m.dificuldade_ok()
	m.start_match()
	f = m.fighters
	confere("equipe: contra a CPU", m.equipe == e and f[0].controller == null and f[1].controller != null and f[0].data.id == Roster.LIST[3].id)
	m.go_mode()
