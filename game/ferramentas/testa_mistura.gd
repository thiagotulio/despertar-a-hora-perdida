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
		if b.data.id != Roster.LIST[hero].id or b.cor != Cores.REFLEXO or b.cor == m.fighters[0].cor or b.desperto_t <= 0.0 or b.max_hp <= m.fighters[0].data.hp or b.data.name != "REFLEXO" or Roster.LIST[hero].name == "REFLEXO":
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


## Luta empatada: os numeros entram no registro uma vez, sem vitoria nem derrota.
func t_equipe_empate_registro() -> void:
	var antes: Dictionary = m.conq.d
	for gente in [1, 2]:
		for ultima in [false, true]:  # no meio do confronto, e a que acaba com ele
			var e := _equipe(gente)
			m.conq.d = Conquistas.PADRAO.duplicate(true)
			m.conq.d.seq = 3
			if ultima:
				e.atual = [0, 2]
			m.fighters[0].controller = null
			if gente == 2:
				m.fighters[1].controller = null
			m.est[0].merge({"golpes": 7, "perfeitas": 2, "contras": 1, "supremas": 1, "quebras": 2, "agarroes": 3, "combo": 5}, true)
			var id: String = m.fighters[0].data.id
			m.round_state = "ko"
			m.round_t = 2.7
			for i in 150:  # passa pelo main: se contasse duas vezes, apareceria aqui
				passa()
			var d: Dictionary = m.conq.d
			var x := 1 if gente == 1 else 0  # entre amigos os golpes nao entram, como nas outras lutas
			confere("equipe: empate entra no registro (%d jogador, %s)" % [gente, "ultima" if ultima else "meio"], e.empates == 1 and d.lutas == 1 and d.duelos == 1 - x and d.lut[id] == {"l": 1, "v": 0} and d.combo == 5 \
				and [d.golpes, d.horas, d.contras, d.supremas, d.quebras, d.agarroes] == [7 * x, 2 * x, x, x, 2 * x, 3 * x], str(d))
			confere("equipe: empate nao e vitoria nem derrota (%d, %s)" % [gente, ultima], d.vitorias == 0 and d.derrotas == 0 and d.seq == 3 and d.seq_max == 0)
	m.conq.d = antes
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


func _nav_mem(t: TelaRegistro, x: int, y: int, ok := false) -> void:
	t.mem.nav({"dir": Vector2i(x, y), "ok": ok})


## Roupa Reflexo nas telas de escolha: presa nao aparece, liberada entra no ciclo so daquele lutador.
func t_reflexo() -> void:
	var vistos: Dictionary = m.historia.vistos
	var ruim := ""
	for liberada in [false, true]:
		m.historia.vistos = {"seo": true} if liberada else {}
		m.cor_pref = {"seo": Cores.REFLEXO}
		var quer := Cores.REFLEXO if liberada else 0
		for modo in [Modo.CPU, Modo.DOIS, Modo.TORNEIO, Modo.TORRE, Modo.HISTORIA]:
			m.sel = [0, 1]
			m.cor = [0, 0]
			m.cor_pref = {"seo": Cores.REFLEXO}
			m.go_mode()
			m.escolhe_modo(modo)
			if not m.tela is TelaSelecao:  # o torneio pergunta antes quantos jogam
				m.tela.clique = 0
				m.tela.tick(DT)
			var s: TelaSelecao = m.tela
			s._vai(0, 1)
			s._vai(0, 0)
			if m.cor[0] != quer:
				ruim += " %d entra com %d" % [modo, m.cor[0]]
			var visto := {}
			for i in 6:
				s._veste(0, 1)
				visto[m.cor[0]] = true
			s._vai(0, 1)
			for i in 6:
				s._veste(0, 1)
				visto[10 + m.cor[0]] = true
			if visto.has(Cores.REFLEXO) != liberada or visto.has(10 + Cores.REFLEXO):
				ruim += " %d selecao %s" % [modo, str(visto.keys())]
		m.cor_pref = {"seo": Cores.REFLEXO}
		m.go_mode()
		m.escolhe_modo(Modo.EQUIPE)
		m.tela.clique = 0
		m.tela.tick(DT)
		var t: TelaEquipeMonta = m.tela
		t._vai(0, 1)
		t._vai(0, 0)
		var equipe := {}
		for i in 6:
			t._veste(0, 1)
			equipe[m.cor[0]] = true
		if equipe.has(Cores.REFLEXO) != liberada:
			ruim += " equipe %s" % str(equipe.keys())
	m.go_mode()
	m.cor = [Cores.REFLEXO, 0]
	var l := luta(0, 0, 2.0)
	if l[0].cor != Cores.REFLEXO or l[1].cor == Cores.REFLEXO:
		ruim += " iguais %d e %d" % [l[0].cor, l[1].cor]
	confere("reflexo: so aparece em selecao e equipe para quem liberou", ruim == "", ruim)
	m.historia.vistos = vistos
	m.cor_pref = {}
	m.cor = [0, 0]


## Conquistas dos ganchos de luta: ajuda que derruba, confronto vencido e um so derrubando os tres.
func t_premios() -> void:
	var antes: Dictionary = m.conq.d
	m.conq.d = Conquistas.PADRAO.duplicate(true)
	var e := _equipe(1)
	m.fighters[0].meter = 30.0
	m.fighters[0].position.x = -1.0
	m.fighters[1].position.x = 1.0
	m.fighters[1].hp = 5.0
	var a := _pede(m.fighters[0])
	m.fighters[0].controller = null  # vale() so conta gente no comando
	for i in 40:
		passa()
	confere("premios: derrubar com a ajuda", m.fighters[1].hp <= 0.0 and m.conq.d.feitas.has("assist"), "%.0f %s" % [m.fighters[1].hp, a.fase])
	for caso in [[0, [3, 0, 0], true, true], [0, [2, 1, 0], true, false], [1, [3, 0, 0], false, false]]:
		m.conq.d = Conquistas.PADRAO.duplicate(true)
		e = _equipe(1)
		m.fighters[0].controller = null
		e.vencedor = caso[0]
		e.derrubou[0] = caso[1]
		m.conq.confronto(e)
		confere("premios: confronto %s" % str(caso), m.conq.d.feitas.has("equipe1") == caso[2] and m.conq.d.feitas.has("solo3") == caso[3])
	m.conq.d = Conquistas.PADRAO.duplicate(true)
	e = _equipe(2)
	m.fighters[0].controller = null
	e.vencedor = 0
	e.derrubou[0] = [3, 0, 0]
	m.conq.confronto(e)
	confere("premios: entre amigos nao conta", m.conq.d.equipes == 0 and m.conq.d.feitas.is_empty())
	e = _equipe(1)
	m.fighters[0].controller = null
	m.regras._quebra_defesa(m.fighters[0], m.fighters[1], Vector3.ZERO, 1)
	confere("premios: quebra de defesa vai para os numeros da luta", m.est[0].get("quebras", 0) == 1)
	m.conq.d = antes
	m.conq.fila.clear()
	m.go_mode()


func t_memorias() -> void:
	var finais: Array = m.conq.d.finais
	var vistos: Dictionary = m.historia.vistos
	var chefe: bool = m.boss_unlocked
	for caso in ["vazio", "alguns", "tudo"]:
		m.conq.d.finais = []
		m.historia.vistos = {}
		m.boss_unlocked = caso == "tudo"
		for i in (0 if caso == "vazio" else 5 if caso == "alguns" else 16):
			m.conq.d.finais.append(Roster.LIST[i].id)
			if caso == "tudo" or i == 1:
				m.historia.vistos[Roster.LIST[i].id] = true
		TelaRegistro.aba = 3
		AbaMemorias.lado = 0
		AbaMemorias.quem = 0
		AbaMemorias.faixa = 0
		m.go_mode()
		m.abre(TelaRegistro.new(), "options")
		var t: TelaRegistro = m.tela
		var abertos := 0
		for i in 16:
			abertos += int(t.mem.abriu(AbaMemorias.quem))
			if i % 8 < 7:
				_nav_mem(t, 1, 0)
			elif i < 15:
				_nav_mem(t, 0, 1)
				for k in 7:
					_nav_mem(t, -1, 0)
		confere("memorias %s: passa pelos 16 finais" % caso, abertos == {"vazio": 0, "alguns": 5, "tudo": 16}[caso] and AbaMemorias.quem == 15, str(abertos))
		_nav_mem(t, 1, 0)
		var ruim := ""
		for i in AbaMemorias.MUSICAS.size():
			var n: String = AbaMemorias.MUSICAS[i][0]
			_nav_mem(t, 0, 0, true)
			if m.music_name != n or m.music.stream == null or t.mem.origem(n) == "":
				ruim += " toca " + n
			_nav_mem(t, 0, 0, true)
			if m.music_name != "menu":
				ruim += " para " + n
			_nav_mem(t, 0, 1)
		confere("memorias %s: cada musica toca e para" % caso, ruim == "" and AbaMemorias.lado == 1 and AbaMemorias.faixa == 0, ruim)
		_nav_mem(t, 0, 1)
		_nav_mem(t, 0, 0, true)
		t._vai_aba(0)
		var fora: String = m.music_name
		t._vai_aba(3)
		_nav_mem(t, 0, 0, true)
		m.go_mode()
		confere("memorias %s: trocar de aba ou sair volta a musica do menu" % caso, fora == "menu" and m.music_name == "menu", fora + " " + m.music_name)
		await _quadros(3)
	m.conq.d.finais = finais
	m.historia.vistos = vistos
	m.boss_unlocked = chefe
	TelaRegistro.aba = 0


## O jogador 1 pede ajuda agora. Devolve o companheiro (ou null).
func _pede(f: Fighter) -> Ajuda:
	f.controller.l[f.controller.n + 1] = {"ajuda": true, "block": true, "dash": 1}
	passa()
	return m.equipe.ajuda[f.pid]


func t_ajuda() -> void:
	var e := _equipe(1)
	var f: Array = m.fighters
	var a := _pede(f[0])
	confere("ajuda: sem mana nao vem", a.fase == "" and e.ajudas == [0, 0] and f[0].meter == 0.0 and f[0].state != Estado.DASH)
	for p in 2:
		f[p].meter = 60.0
	f[0].position.x = -1.2
	f[1].position.x = 1.2
	a = _pede(f[0])
	confere("ajuda: custa uma barra e traz o seguinte", a.fase == "entra" and a.visible and is_equal_approx(f[0].meter, 35.0) and a.data.id == Roster.LIST[1].id and e.ajudas == [1, 0] and m.fighters.size() == 2 and f[0].state != Estado.DASH)
	var veio := a.recarga
	await _quadros(100)
	confere("ajuda: acerta com 60% da forca e sai", f[1].hp < f[1].max_hp and f[1].max_hp - f[1].hp < 82 * 0.6 * 1.3 and a.fase == "" and not a.visible, "%.1f" % (f[1].max_hp - f[1].hp))
	_pede(f[0])
	confere("ajuda: recarrega em 8 segundos", a.fase == "" and e.ajudas == [1, 0] and is_equal_approx(veio, 8.0) and a.recarga > 5.0)
	a.recarga = 0.02
	await _quadros(4)
	f[0].set_state(Estado.HITSTUN)
	f[0].stun = 1.0
	_pede(f[0])
	await _quadros(20)
	confere("ajuda: apanhando nao vale", a.fase == "" and e.ajudas == [1, 0])
	f[0].set_state(Estado.IDLE)
	f[0].start_move("light1")
	_pede(f[0])
	confere("ajuda: atacando nao vale", a.fase == "")
	await _quadros(60)
	# dos dois lados, e defendida
	f[0].position.x = -1.2
	f[1].position.x = 1.2
	f[0].hp = f[0].max_hp
	f[0].controller.sempre = {"block": true}
	await _quadros(30)
	a = _pede(f[1])
	confere("ajuda: o lado direito tambem chama", a.fase == "entra" and a.facing == -1 and a.data.id == Roster.LIST[4].id and e.ajudas == [1, 1])
	await _quadros(100)
	confere("ajuda: da para defender", f[0].hp < f[0].max_hp and f[0].hp > f[0].max_hp * 0.98, "%.1f" % (f[0].max_hp - f[0].hp))
	m.go_mode()


func t_ajuda_todos() -> void:
	var ruim := ""
	for i in 16:
		var d := (i + 1) % 16
		var e := _equipe(1, [d, i, (i + 2) % 16], [3 if d != 3 and i != 3 else 5, 6, 7])
		m.fighters[0].meter = 100.0
		m.fighters[0].position.x = -1.0
		m.fighters[1].position.x = 1.0
		_pede(m.fighters[0])
		await _quadros(130)
		var tirou: float = m.fighters[1].max_hp - m.fighters[1].hp
		if e.ajudas[0] != 1 or tirou < 20.0 or tirou > 85.0 or e.ajuda[0].fase != "":
			ruim += " %s %.0f" % [Roster.LIST[i].id, tirou]
	confere("ajuda: os 16 acertam, com dano moderado", ruim == "", ruim)
	m.go_mode()


func t_ajuda_ko() -> void:
	var e := _equipe(1)
	var f: Array = m.fighters
	f[0].meter = 30.0
	f[0].hp = 5.0
	f[1].hp = 3.0
	f[0].position.x = -1.0
	f[1].position.x = 1.0
	var a := _pede(f[0])
	await _quadros(60)
	confere("ajuda: o nocaute vale para quem esta em campo", m.round_state == "ko" and f[1].hp <= 0.0 and f[0].hp > 0.0 and f[0].rounds_won == 1 and f[1].rounds_won == 0)
	for i in 900:
		passa()
		if i % 4 == 0:
			await process_frame
		if e.lutas == 1:
			break
	await process_frame
	await process_frame
	confere("ajuda: a proxima luta comeca limpa", e.lutas == 1 and e.empates == 0 and e.derrubou[0] == [1, 0, 0] and not is_instance_valid(a) and e.ajuda[0].pronta() and e.ajuda[1].data.id == Roster.LIST[5].id)
	e.atual = [2, 1]
	e._escala()
	m.start_match()
	_maos()
	m.fighters[0].meter = 100.0
	_pede(m.fighters[0])
	confere("ajuda: o ultimo da equipe nao tem ajuda", e.ajuda[0] == null and m.fighters[0].meter == 100.0 and e.ajuda[1] != null)
	e.recomeca()
	confere("ajuda: a revanche zera a contagem", e.ajudas == [0, 0] and e.ajuda[0].pronta() and e.ajuda[0].data.id == Roster.LIST[1].id)
	m.go_mode()


func t_ajuda_pausa() -> void:
	var ruim := ""
	for quando in [5, 28, 50]:
		for como in 3:
			var e := _equipe(1)
			m.fighters[0].meter = 60.0
			var a := _pede(m.fighters[0])
			await _quadros(quando)
			m.go_pause()
			var antes := [a.position, a.st_time, a.fase]
			await _quadros(10)
			if antes != [a.position, a.st_time, a.fase] or a.fase == "":
				ruim += " andou na pausa %d" % quando
			if como == 0:
				e.recomeca()
			else:
				m.sai_da_luta(como == 2)
			await process_frame
			await process_frame
			if is_instance_valid(a):
				ruim += " sobrou %d/%d" % [quando, como]
			await _quadros(3)
	confere("ajuda: para na pausa e some ao recomecar ou sair", ruim == "", ruim)


func t_ajuda_teclas() -> void:
	var e := _equipe(2)
	var c: Controle = m.ctl
	await process_frame
	await process_frame
	var ruim := ""
	for p in 2:
		var t: Dictionary = c.teclas[p]
		ruim += _aciona(p, Controle.TECLADO, t.down[0], [t.avanco[0]], "tecla")
		ruim += _aciona(p, Controle.TECLADO, t.down[0], [t[["right", "left"][p]][0], t[["right", "left"][p]][0]], "dois toques")
	for d in [0, 1]:
		c._registra(d)
		c._usou(d)
	for p in 2:
		ruim += _aciona(p, p, JOY_BUTTON_DPAD_DOWN, [c.botoes[p].avanco[0]], "controle")
	c._muda(Controle.TECLADO, c.teclas[0].avanco[0], true)
	if c.luta(0).ajuda:
		ruim += " sem baixo"
	c._muda(Controle.TECLADO, c.teclas[0].avanco[0], false)
	c.novos_l.clear()
	confere("ajuda: baixo + avanco, no teclado e no controle, cada jogador a sua", ruim == "" and e.n == 2, ruim)
	for d in [0, 1]:
		c._joy(d, false)
	m.go_mode()


## Segura baixo, da os toques e ve se so o jogador p pediu ajuda.
func _aciona(p: int, dev: int, baixo: int, toques: Array, nome: String) -> String:
	var c: Controle = m.ctl
	c._muda(dev, baixo, true)
	var meu := false
	var outro := false
	for k in toques:
		c._muda(dev, k, true)
		meu = c.luta(p).ajuda
		outro = outro or c.luta(1 - p).ajuda
		c._muda(dev, k, false)
		c.novos_l.clear()
	c._muda(dev, baixo, false)
	c.novos_l.clear()
	return "" if meu and not outro else " %s do jogador %d" % [nome, p + 1]


## Acaba a luta com estas vidas, passando pelo main, ate mudar de tela ou de luta. O lado 1 continua sendo gente.
func _decide(va: float, vb: float, dono_nulo := true) -> void:
	m.round_state = "fight"
	var f: Array = m.fighters.duplicate()
	f[1].controller = Mao.new()
	f[0].controller = null if dono_nulo else Mao.new()
	for x in f:
		x.set_state(Estado.IDLE)
	f[0].hp = f[0].max_hp * va
	f[1].hp = f[1].max_hp * vb
	for i in 60 * 14:
		passa()
		if i % 4 == 0:
			await process_frame
		if m.mode != "fight" or m.fighters.is_empty() or m.fighters[0] != f[0]:
			return


func _do_disco(k: String) -> Variant:
	var cf := ConfigFile.new()
	cf.load("user://%sprogresso.cfg" % m.perfil)
	return cf.get_value(Conquistas.SECAO, k, 0)


## Conquistas pelo caminho de verdade: o main acaba as lutas, conta uma vez so e grava.
func t_premios_no_main() -> void:
	var antes: Array = [m.conq.d, m.fenda_rec]
	m.conq.d = Conquistas.PADRAO.duplicate(true)
	m.fenda_rec = {}
	m.go_mode()
	m.sel = [0, 1]
	m.comeca_fenda()
	for k in 3:
		m.fenda.lutar()
		await _decide(1.0, 0.0)
	await _quadros(120)
	confere("main: fechar a fenda conta uma vez e da a conquista", m.fenda_rec.get("fechadas", 0) == 1 and m.conq.d.feitas.has("fenda1") and m.conq.d.vitorias == 3 and _do_disco("feitas").has("fenda1"), str(m.fenda_rec))
	m.comeca_fenda()  # outra vez no mesmo dia
	for k in 3:
		m.fenda.lutar()
		await _decide(1.0, 0.0)
	confere("main: a segunda fenda do dia nao conta de novo", m.fenda_rec.fechadas == 1 and m.fenda_rec.seq == 1)
	m.conq.d = Conquistas.PADRAO.duplicate(true)
	for vez in 2:
		var e := _equipe(1)
		for k in 3:
			m.round_state = "fight"
			m.regras._quebra_defesa(m.fighters[0], m.fighters[1], Vector3.ZERO, 1)
			await _decide(1.0, 0.0)
		confere("main: confronto %d vencido conta uma vez" % vez, m.mode == "results" and e.vencedor == 0 and m.conq.d.equipes == vez + 1 and m.conq.d.vitorias == 3 * vez + 3 and m.conq.d.feitas.has("equipe1") and m.conq.d.feitas.has("solo3"), str(m.conq.d.equipes))
		confere("main: e ja esta no disco", _do_disco("equipes") == vez + 1, str(_do_disco("equipes")))
		m.conq.na_luta = false  # com a pagina de manhwa no meio, ninguem mais grava depois
		m.equipe.vencedor = 0
		m.conq.confronto(e)
		confere("main: o confronto se grava sozinho", _do_disco("equipes") == m.conq.d.equipes, str(_do_disco("equipes")))
		m.conq.d.equipes -= 1
		await _quadros(200)
		confere("main: as quebras de cada luta somam", m.conq.d.quebras == 3 * vez + 3 and m.conq.d.equipes == vez + 1, str(m.conq.d.quebras))
	m.conq.d = antes[0]
	m.fenda_rec = antes[1]
	m.conq.fila.clear()
	m.go_mode()


## Entra num modo pelo caminho dele, com So-ri fora e o heroi 0, e devolve o retrato da luta.
func _entra_em(modo: int, cor := 0) -> String:
	m.go_mode()
	m.escolhe_modo({-1: Modo.HISTORIA, Modo.CONTRATO: Modo.DESAFIOS}.get(modo, modo))
	m.sel = [0, 1]
	m.cor = [cor, 0]
	m.stage_idx = 0
	match modo:
		Modo.EQUIPE:
			m.equipe = Equipe.new(m, 2)
			m.equipe.times = [[0, 1, 2], [0, 1, 2]]
			m.equipe.roupas = [[cor, 0, 0], [cor, 0, 0]]
			m.equipe.recomeca()
		Modo.CONTRATO:
			m.contrato = Contratos.new(m)
			m.contrato.idx = 11
			m.contrato.c = ContratosLista.LISTA[11]
			m.contrato.lutar()
		Modo.FENDA:
			m.fenda = Fenda.new(m, "2026-01-05")
			m.fenda.lutar()
		Modo.TORNEIO:
			m.torneio = Torneio.new(m, 1)
			seed(5)
			m.torneio.comeca()
			m.torneio.luta = m.torneio.vagas.find(0) / 2
			m.torneio.lutar()
		Modo.TORRE:
			seed(5)
			m.comeca_torre()
		Modo.HISTORIA:
			m.start_story()
			m.start_match()
		-1:  # o capitulo secreto
			m.game_mode = Modo.HISTORIA
			m.start_story()
			m.story_foes = [0]
			m.start_match()
		_:
			m.start_match()
	var r := "%d alvo%d t%.0f" % [m.game_mode, m.alvo(), m.timer]
	for x in [m.torre, m.fenda, m.equipe, m.contrato, m.torneio, m.trial]:
		r += " 1" if x else " 0"
	for f in m.fighters:
		r += " [%s cor%d vida%.0f/%.0f mana%.0f vel%.1f grav%.1f desp%.0f %s filhos%d]" % [f.data.name, f.cor, f.hp, f.max_hp, f.meter, f.data.speed, f.grav, f.desperto_t, "cpu%.2f" % f.controller.level if f.controller is FighterAI else "gente", f.get_child_count()]
	return r


const ORDEM := [Modo.CPU, Modo.DOIS, Modo.HISTORIA, Modo.TREINO, Modo.DESAFIOS, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.EQUIPE, Modo.CONTRATO, -1]

func t_ordem_dos_modos() -> void:
	var vistos: Dictionary = m.historia.vistos
	m.historia.vistos = {"seo": true}
	var so := {}
	for x in ORDEM:
		so[x] = _entra_em(x)
	var ruim := ""
	var k := 0
	for a in ORDEM.filter(func(x): return not x in [Modo.CPU, Modo.DOIS, Modo.TREINO]):
		for b in ORDEM:
			k += 1
			_entra_em(a, Cores.REFLEXO)
			await _quadros(130 if k % 7 == 0 else 6)
			m.go_pause()
			match k % 4:
				0: m.sai_da_luta(true)
				1: m.sai_da_luta(false)
				2:
					m.reinicia_luta()
					m.sai_da_luta(true)
				3: m.reinicia_luta()
			await process_frame
			var r := _entra_em(b)
			if r != so[b]:
				ruim += "\n  %d -> %d\n    %s\n    %s" % [a, b, so[b], r]
	confere("trocar de modo em qualquer ordem nao deixa resto", ruim == "", ruim.left(1500))
	# a roupa Reflexo contra si mesmo, em cada modo
	ruim = ""
	for x in ORDEM:
		_entra_em(x, Cores.REFLEXO)
		var f: Array = m.fighters
		if f[0].cor != (0 if x == -1 else Cores.REFLEXO) or f[0].data.id == f[1].data.id and f[0].cor == f[1].cor:
			ruim += " %d: %d e %d" % [x, f[0].cor, f[1].cor]
	confere("a roupa Reflexo chega a cada modo, e iguais nunca se vestem igual", ruim == "", ruim)
	# abandonar o capitulo secreto
	_entra_em(-1)
	m.go_title()
	confere("sair do capitulo secreto nao veste o titulo de reflexo", m.title_fighters.all(func(f): return f.cor == 0), str(m.title_fighters.map(func(f): return f.cor)))
	# o relogio do placar enche com o limite da regra do capitulo
	ruim = ""
	for h in [2, 0]:
		m.go_mode()
		m.escolhe_modo(Modo.HISTORIA)
		m.sel = [h, 0]
		m.start_story()
		m.story_step = Historia.CAP_REGRA
		m.go_dialog()
		m.start_match()
		if m.historia.limite() != m.timer or m.timer != (30.0 if h == 2 else m.ROUND_TIME):
			ruim += " %d: %.0f de %.0f" % [h, m.timer, m.historia.limite()]
	confere("o relogio do capitulo com regra comeca cheio", ruim == "", ruim)
	m.historia.vistos = vistos
	m.go_mode()


## Empate (relogio e nocaute duplo) nos modos de um round: ninguem fica preso.
func t_empates() -> void:
	var ruim := ""
	for x in [Modo.TORRE, Modo.FENDA, Modo.EQUIPE, Modo.CONTRATO]:
		for duplo in [false, true]:
			_entra_em(x)
			var f0: Fighter = m.fighters[0]
			if not duplo:
				m.timer = 0.01
			await _decide(0.0 if duplo else 0.5, 0.0 if duplo else 0.5, false)
			var ok: bool = m.match_winner == null and m.round_state == "intro" and m.fighters[0].hp > 0.0 if x != Modo.CONTRATO else m.mode == "results" and m.contrato.ganhou == 0
			if x == Modo.EQUIPE:
				ok = ok and m.equipe.atual == [1, 1]
			elif x != Modo.CONTRATO:
				ok = m.fighters[0] == f0 and m.mode == "fight" and m.round_num > 1
			if not ok:
				ruim += " %d%s: %s %s round %d" % [x, " duplo" if duplo else "", m.mode, m.round_state, m.round_num]
	confere("empate no tempo e nocaute duplo nos modos de um round", ruim == "", ruim)
	m.go_mode()


func t_segredos() -> void:
	var solta: bool = m.boss_unlocked
	m.contratos_rec = {}
	for d in ContratosLista.LISTA:
		if d.rank < 3:
			m.contratos_rec[d.id] = 3
	for livre in [false, true]:
		m.boss_unlocked = livre
		m.contrato = Contratos.new(m)
		Contratos.aberto = 18
		m.contrato.abre_lista()
		var nome := false
		for l in m.tela.raiz.find_children("*", "Label", true, false):
			nome = nome or "SO-RI" in l.text.to_upper()
		var pretos: int = m.tela.raiz.find_children("*", "TextureRect", true, false).filter(func(x): return x.modulate.r < 0.1).size()
		confere("contratos: So-ri %s" % ("aparece depois de liberada" if livre else "fica em segredo"), nome == livre and pretos == (0 if livre else 3), "%s %d" % [nome, pretos])
	m.boss_unlocked = solta
	m.contratos_rec = {}
	Contratos.aberto = 0
	m.go_mode()
