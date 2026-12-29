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
	m.escolhe_modo({-1: Modo.HISTORIA, Modo.CONTRATO: Modo.DESAFIOS, Modo.SOMBRA: Modo.DESAFIOS}.get(modo, modo))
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
		Modo.SOMBRA:
			m.game_mode = modo
			m.selecao_ok()
			m.start_match()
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


const ORDEM := [Modo.CPU, Modo.DOIS, Modo.HISTORIA, Modo.TREINO, Modo.DESAFIOS, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.EQUIPE, Modo.CONTRATO, Modo.SOMBRA, -1]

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
		if f[0].cor != (0 if x in [-1, Modo.SOMBRA] else Cores.REFLEXO) or f[0].data.id == f[1].data.id and f[0].cor == f[1].cor:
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


# ------------------------------------------------------------ o que te derrubou (scripts/licao.gd)

## Quem treina a resposta: segura a defesa, ou faz o que a dica manda.
class Aluno extends Comando:
	var modo := "parado"
	var q := -1
	func get_input(f, g, _dt) -> Dictionary:
		var o: Fighter = f.opp
		if o.state == Estado.ATTACK and o.move_name == g.licao.golpe and q < 0:
			q = 0
		if q >= 0:
			q += 1
		var def := {"block": true, "late": true}
		match modo:
			"defende":
				return def
			"devolve":  # defende, e assim que solta bate
				return {"light": true} if f.guarda > 0.0 and f.state != Estado.BLOCKSTUN else def
			"solta":
				return {"throw": f.state == Estado.HELD}
			"agarra":  # chega perto do gato dormindo e agarra
				return {} if not o.napping() else {"throw": true} if absf(o.position.x - f.position.x) < 1.0 else {"x": f.facing}
			"depois":  # a defesa sai quando ele some
				return def if q >= 17 else {}
			"pula_frente":
				return {"jump": true, "x": f.facing} if q in [20, 21] else {}
			"pula_tras":
				return {"jump": true, "x": -f.facing} if q in [15, 16] else {}
			"seta":  # defende a ida e pula a volta
				return def if q < 66 else {"jump": true, "x": -f.facing} if q in [67, 68] else {}
			"sarcofago":
				return def if q < 110 else {"dash": f.facing} if q in [111, 112] else {}
			"interrompe":
				return {"heavy": true, "x": f.facing} if q == 1 else {}
		return {}


## Um treino contra o golpe: deixa ele sair n vezes. Devolve [vezes que saiu, acertos levados, acertos dados, ele ainda no golpe ao apanhar].
func _licao(p: int, q: int, golpe: String, modo: String, n := 1, combo := false) -> Array:
	m.sel = [p, q]
	m.stage_idx = 0
	m.game_mode = Modo.TREINO
	m.start_match()
	m.licao.treina({"id": golpe, "vezes": 2, "dano": 9.0, "combo": combo})
	m.round_state = "fight"
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	for f in m.fighters:
		f.set_state(Estado.IDLE)
	a.controller = Aluno.new()
	a.controller.modo = modo
	if modo == "interrompe":
		b.position.x = a.position.x + 1.6
		m.licao.t = 9.0
		m.licao.tenta = 0.0
	var punido := false
	var livre := 0
	for i in 60 * 7 * n:
		var batendo := b.state == Estado.ATTACK and b.move_name == golpe
		var dados: int = m.est[0].golpes
		passa()
		punido = punido or m.est[0].golpes > dados and batendo
		if i % 8 == 0:
			await process_frame
		var saiu: int = m.licao.usos[1].get(golpe, 0)
		livre = livre + 1 if saiu >= n and b.can_act() and a.can_act() and m.hazards.is_empty() else 0
		if livre > 20 or modo in ["defende", "devolve"] and combo and i > 240:
			break
	return [m.licao.usos[1].get(golpe, 0), m.est[1].golpes, m.est[0].golpes, punido]


const GOLPES := ["light1", "light2", "light3", "heavy", "fwd", "low", "back", "air", "air2", "air3", "throw", "special", "special2", "ult"]
const NAO_BATEM := ["cheol special2", "mae special2", "gato special2"]  # tempera, gole e soneca


func t_licao_boneco() -> void:
	var ruim := ""
	for i in 16:
		var id: String = Roster.LIST[i].id
		for g in GOLPES:
			var r := await _licao(3 if i != 3 else 0, i, g, "parado")
			if r[0] < 1 or r[1] < 1 and not id + " " + g in NAO_BATEM:
				ruim += "\n  %s %s %s" % [id, g, r]
	confere("licao: o boneco solta e acerta cada golpe de cada lutador", ruim == "", ruim)
	for c in [[0, "low", false], [6, "special2", false], [2, "throw", false], [5, "air3", false], [9, "ult", false], [1, "air2", true], [4, "heavy", true], [0, "special", true]]:
		var r := await _licao(3, c[0], c[1], "parado", 3, c[2])
		confere("licao: repete %s de %s" % [c[1], Roster.LIST[c[0]].id], r[0] == 3 and r[1] >= 3, str(r))
	for c in [[1, "air2"], [4, "heavy"], [0, "special"], [6, "ult"], [2, "air3"]]:
		var r := await _licao(3, c[0], c[1], "defende", 1, true)
		confere("licao: defender o comeco corta o combo de %s" % c[1], r[0] == 0 and r[1] == 0, str(r))


## A resposta escrita na tela funciona na luta: defesa para quem se defende, e a saida de cada teimoso.
func t_licao_respostas() -> void:
	var saida := {"seo special": "depois", "nara special2": "pula_frente", "rosa special": "seta", "seo ult": "pula_tras", "dami ult": "sarcofago",
		"theo ult": "interrompe", "gato ult": "interrompe", "nano ult": "interrompe", "gato special2": "agarra",
		"casulo back": "pula_tras", "mae back": "depois", "sori back": "interrompe"}
	confere("licao: cada teimoso tem prova", Licao.TEIMOSOS.keys().all(func(k): return saida.has(k)))
	var ruim := ""
	var punidos := 0
	for i in 16:
		var id: String = Roster.LIST[i].id
		for g in GOLPES:
			var k: String = id + " " + g
			if g == "air2" or k in ["cheol special2", "mae special2"]:
				continue
			var modo: String = "solta" if g == "throw" else saida.get(k, "defende")
			var p := 3 if i != 3 else 0
			var r := await _licao(p, i, g, modo)
			var texto: String = m.licao.dica
			if "devolva" in texto:
				for quem in [p, 0, 6, 9]:
					var c := await _licao(quem, i, g, "devolve")
					if "devolva" in m.licao.dica:
						punidos += 1
						if not c[3]:
							ruim += "\n  %s nao da para punir com %d %s" % [k, quem, c]
			if r[0] < 1 or r[1] > 0 or modo in ["agarra", "interrompe"] and r[2] < 1:
				ruim += "\n  %s %s %s" % [k, modo, r]
			if (modo == "defende") != (not Licao.TEIMOSOS.has(k) and not "Agarrar" in texto and not "agarre" in texto):
				ruim += "\n  %s texto: %s" % [k, texto]
	confere("licao: a resposta escrita da certo contra cada golpe", ruim == "" and punidos > 15, "%d com castigo%s" % [punidos, ruim])


## Cada golpe da CPU leva a propria culpa, e uma rajada vale uma vez.
func t_licao_conta() -> void:
	var ruim := ""
	for i in 16:
		for g in ["special", "special2", "ult"]:
			var l := luta(3, i, {"special": 2.2, "special2": 1.9, "ult": 2.6}[g])
			l[1].controller.l[2] = {"special": g != "ult", "ult": g == "ult", "block": g == "special2"}
			await _quadros(260)
			for k in m.licao.levados:
				if k != g or m.licao.levados[k].vistos.size() != 1:
					ruim += "\n  %s %s: %s" % [Roster.LIST[i].id, g, m.licao.levados]
			if absf(m.est[1].dano - m.licao.levados.get(g, {"dano": 0.0}).dano) > 0.1:
				ruim += "\n  %s %s: dano %.1f de %.1f" % [Roster.LIST[i].id, g, m.licao.levados.get(g, {"dano": 0.0}).dano, m.est[1].dano]
	confere("licao: a habilidade certa leva a culpa, uma vez por uso", ruim == "", ruim)
	var l := luta(3, 0, 1.2)
	l[1].controller.l[2] = {"heavy": true, "block": true}
	await _quadros(120)
	confere("licao: um acerto so nao vira licao", m.licao.levados.low.vistos.size() == 1 and m.licao.pior().is_empty(), str(m.licao.levados))
	for f in l:
		f.set_state(Estado.IDLE)
		f.position.x = -0.6 if f.pid == 0 else 0.6
	l[1].controller.n = 0
	await _quadros(120)
	var r: Dictionary = m.licao.pior()
	confere("licao: rasteira duas vezes", r.get("id") == "low" and r.vezes == 2 and absf(r.dano - m.est[1].dano) < 0.1 and Treino.nome(l[1], "low") == "Rasteira", str(r))
	l[0].controller.sempre = {"block": true, "late": true}
	for f in l:
		f.set_state(Estado.IDLE)
		f.position.x = -0.6 if f.pid == 0 else 0.6
	l[1].controller.n = 0
	await _quadros(120)
	confere("licao: defendido nao conta", m.licao.pior().vezes == 2, str(m.licao.pior()))
	m.start_match()
	confere("licao: a revanche nao herda nada", m.licao.levados.is_empty() and m.licao.usos == [{}, {}] and m.licao.pior().is_empty())


## Pelo main: derrota, replay, resultado, botao, treino, reinicio e saida.
func t_licao_no_main() -> void:
	m.cor = [1, 2]
	var l := luta(2, 0, 1.2)
	m.stage_idx = 4
	for k in 2:
		m.licao.saiu(l[1], "low")
		m.licao.levou(l[1], l[0], {"startup": 0.1}, 40.0) if l[1].move_name == "low" else m.licao.levou(l[1], l[0], {"src": "low"}, 40.0)
	m.licao.levou(l[0], l[1], {"src": "heavy"}, 400.0)  # o que o jogador acerta nao entra
	l[1].rounds_won = 1
	await _decide(0.0, 1.0)
	confere("licao: a derrota mostra o golpe e o botao, sem contar o replay", m.mode == "results" and m.tela is TelaResultado and m.tela.licao.get("vezes") == 2 and m.tela.licao.dano == 80.0 and m.tela.ops.size() == 4 and m.tela.treina, str(m.tela.licao) if m.tela is TelaResultado else m.mode)
	m.tela._vai(1)
	m.tela.clique = 1
	m.tela.tick(0.016)
	confere("licao: o botao abre o treino com a mesma dupla, roupas e arena", m.game_mode == Modo.TREINO and m.mode == "fight" and m.treino != null and m.dummy_mode == Treino.LICAO and m.licao.golpe == "low" and m.sel == [2, 0] and m.stage_idx == 4 and m.fighters[0].cor == 1 and m.fighters[1].cor == 2 and m.licao.levados.is_empty())
	m.go_pause()
	await process_frame
	m.reinicia_luta()
	confere("licao: reiniciar o treino continua a licao", m.dummy_mode == Treino.LICAO and m.licao.golpe == "low")
	m.treino.proximo_boneco()
	confere("licao: da para trocar o boneco", m.dummy_mode == 0 and m.treino.salvo == 0)
	m.sai_da_luta(false)
	confere("licao: sair do treino volta para a selecao do treino e esquece", m.mode == "select" and m.game_mode == Modo.TREINO and m.licao.golpe == "")
	m.start_match()
	confere("licao: o treino comum nao tem a licao", m.dummy_mode != Treino.LICAO and not m.treino.tem(Treino.LICAO))
	for c in [[Modo.HISTORIA, 1, 3], [Modo.CPU, 0, 3], [Modo.DOIS, 1, 3], [Modo.CPU, 1, 4]]:
		l = luta(2, 0, 1.2)
		m.game_mode = c[0]
		if c[0] == Modo.HISTORIA:
			m.story_foes = [0, 1]
			m.story_step = 0
		for k in 2:
			m.licao.saiu(l[1], "heavy")
			m.licao.levou(l[1], l[0], {"src": "heavy"}, 40.0)
		m.match_winner = l[c[1]]
		m.abre(TelaResultado.new(), "results")
		confere("licao: resultado do modo %d, vence o lado %d" % [c[0], c[1]], m.tela.ops.size() == c[2] and m.tela.licao.is_empty() == (c[0] == Modo.DOIS or c[1] == 0), str(m.tela.ops))
	m.cor = [0, 0]


# ------------------------------------------------------------ so com controle

var _analogico := false  # anda pelo analogico em vez do direcional


func _manda(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	for i in 3:
		await process_frame


func _b(b: int, dev := 0) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = dev
		e.button_index = b
		e.pressed = on
		await _manda(e)


func _eixo_manda(eixo: int, v: float, dev := 0) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = dev
	e.axis = eixo
	e.axis_value = v
	await _manda(e)


## Um toque numa direcao (0 esquerda, 1 direita, 2 cima, 3 baixo), pelo direcional ou pelo analogico.
func _d(i: int, dev := 0) -> void:
	if not _analogico:
		await _b(Controle.DPAD[i], dev)
		return
	var eixo := JOY_AXIS_LEFT_X if i < 2 else JOY_AXIS_LEFT_Y
	await _eixo_manda(eixo, -1.0 if i in [0, 2] else 1.0, dev)
	await _eixo_manda(eixo, 0.0, dev)


func _a(dev := 0) -> void:
	await _b(JOY_BUTTON_A, dev)


func _volta_b(dev := 0) -> void:
	await _b(JOY_BUTTON_B, dev)


## Desce no menu principal ate o modo pedido e confirma.
func _menu_ate(codigo: int) -> void:
	for i in TelaMenu.ITENS.size():
		if TelaMenu.ITENS[TelaMenu.idx][1] == codigo:
			break
		await _d(3)
	await _a()


func _onde() -> String:
	return "%s/%s" % [m.mode, m.tela.get_script().get_global_name() if m.tela else "-"]


func _em(nome: String, ok: bool) -> void:
	confere("so controle (%s): %s" % ["analogico" if _analogico else "direcional", nome], ok, "" if ok else _onde())


## Os icones da barra de dicas trocam com o aparelho: teclado, Xbox e PlayStation.
func _dicas_trocam(tela: String) -> void:
	var visto := []
	# em dois jogadores com dois controles, o P1 continua vendo o controle mesmo se alguem tocar no teclado
	for fam in (["xbox", "ps"] if m.ctl.dupla() else ["teclado", "xbox", "ps"]):
		if fam == "teclado":
			for on in [true, false]:
				var e := InputEventKey.new()
				e.keycode = KEY_Z
				e.physical_keycode = KEY_Z
				e.pressed = on
				await _manda(e)
		else:
			m.ctl.define_tipo(0, fam)
			await _b(JOY_BUTTON_RIGHT_STICK)  # nao faz nada nos menus
		var linhas: Array = m.tela.raiz.find_children("*", "Control", true, false).filter(func(x): return x is Controle.LinhaDicas and not x.is_queued_for_deletion())
		var pecas := []
		for l in linhas:
			for ic in l.get_children():
				if ic is ControleIcone and not ic.is_queued_for_deletion():
					pecas.append_array(ic.pecas)
		var teclas := pecas.filter(func(p): return p.k == "tecla").size()
		var certo: bool = not pecas.is_empty() and m.ctl.aparelho_de(0) == fam and (teclas > 0 if fam == "teclado" else teclas == 0)
		visto.append([certo, str(pecas)])
	confere("dicas de %s trocam entre teclado, Xbox e PlayStation" % tela, visto.all(func(v): return v[0]) and visto[0][1] != visto[1][1], str(visto.map(func(v): return v[0])))
	m.ctl.define_tipo(0, "xbox")
	await _b(JOY_BUTTON_RIGHT_STICK)


## Pausa pelo START e sai pela opcao "Sair para..." (a quinta), confirmando a pergunta.
func _sai_pela_pausa(dev := 0) -> void:
	await _b(JOY_BUTTON_START, dev)
	if not m.tela is TelaPausa:
		_em("START abre a pausa", false)
		return
	for i in 8:
		if m.tela.idx == 4:
			break
		await _d(3, dev)
	await _a(dev)
	await _d(1, dev)
	await _a(dev)


## Espera vencer a trava dos menus depois da luta: a do Controle e em tempo real e a das telas e em quadros.
func _destrava() -> void:
	for i in 8:
		await process_frame
	OS.delay_msec(520)  # a trava e de 500 ms
	for i in 60:
		await process_frame


## Decide a luta no relogio, com o lado 1 na frente, e passa as que vierem ate aparecer uma tela.
func _acaba_luta() -> void:
	for n in 8:
		if m.mode != "fight":
			break
		m.round_state = "fight"
		m.fighters[1].hp = m.fighters[1].max_hp * 0.1
		m.timer = 0.001
		var antes: Array = m.fighters.duplicate()
		for i in 60 * 14:
			passa()
			if i % 4 == 0:
				await process_frame
			if m.mode != "fight" or m.round_state == "intro" and i > 200 or m.fighters != antes:
				break
	for i in 4:
		if m.mode != "pagina":
			break
		await _destrava()
		await _a()
	await _destrava()


func _combos_e_contratos() -> void:
	await _menu_ate(Modo.DESAFIOS)
	_em("menu entra em Desafios", m.tela is TelaDesafios)
	await _dicas_trocam("Desafios")
	TelaDesafios.idx = 0
	await _d(3)
	await _d(2)
	_em("Desafios troca de cartao", TelaDesafios.idx == 0)
	await _a()
	_em("Combos abre a selecao", m.mode == "select")
	await _a()
	_em("Combos entra na luta", m.mode == "fight" and m.game_mode == Modo.DESAFIOS)
	await _sai_pela_pausa()
	_em("Combos sai pela pausa para a selecao", m.mode == "select")
	await _volta_b()
	_em("selecao volta para Desafios", m.tela is TelaDesafios)
	await _d(3)
	await _a()
	_em("Desafios entra nos Contratos", m.tela is TelaContratos)
	await _dicas_trocam("Contratos")
	var rank: int = m.tela.rank
	await _b(JOY_BUTTON_RIGHT_SHOULDER)
	var outro: int = m.tela.rank
	await _b(JOY_BUTTON_LEFT_SHOULDER)
	_em("RB e LB trocam o rank", outro != rank and m.tela.rank == rank)
	for i in 3:
		await _d(1)
	_em("passar da borda troca o rank", m.tela.rank == rank + 1)
	for i in 3:
		await _d(0)
	_em("e volta pela outra borda", m.tela.rank == rank)
	for livre in [false, true]:  # um contrato com lutador fixo e um de lutador livre
		var alvo := -1
		for i in Contratos.POR_RANK:
			if (ContratosLista.LISTA[i].h == "") == livre and alvo < 0:
				alvo = i
		if alvo < 0:
			continue
		if alvo / 3 != m.tela.idx / 3:
			await _d(3)
		for i in 3:
			if m.tela.idx != alvo:
				await _d(1 if alvo % 3 > m.tela.idx % 3 else 0)
		_em("Contratos marca o %d" % (alvo + 1), m.tela.idx == alvo and m.tela.rank == 0)
		await _a()
		if livre:
			_em("lutador livre abre a selecao", m.mode == "select")
			await _volta_b()
			_em("selecao volta para a lista", m.tela is TelaContratos)
			await _a()
			await _a()
		_em("contrato %d entra na luta" % (alvo + 1), m.mode == "fight" and m.contrato != null)
		await _sai_pela_pausa()
		_em("contrato sai pela pausa para a lista", m.tela is TelaContratos)
		await _a()
		if livre:
			await _a()
		await _acaba_luta()
		_em("contrato termina na tela de fim", m.tela is TelaContratoFim)
		if not m.tela is TelaContratoFim:
			return
		await _dicas_trocam("Contrato fim")
		var n: int = m.tela.ops.size()
		for i in n - 1:
			await _d(3)
		_em("fim do contrato desce ate Voltar a lista", m.tela.idx == n - 1)
		await _d(2)
		await _d(3)
		await _a()
		_em("Voltar a lista", m.tela is TelaContratos)
		await _a()
		if livre:
			await _a()
		await _acaba_luta()
		await _volta_b()
		_em("B no fim do contrato volta a lista", m.tela is TelaContratos)
	await _volta_b()
	_em("Contratos volta para Desafios", m.tela is TelaDesafios)
	await _volta_b()
	_em("Desafios volta ao menu", m.mode == "mode")


## Monta as equipes so no controle e chega a luta.
func _monta_equipes(gente: int) -> void:
	for dev in gente:
		for k in Equipe.TAM:
			if k > 0:
				await _d(1, dev)
			await _a(dev)
	if gente == 1:
		await _a()  # dificuldade
	_em("equipe (%d): depois da montagem vem a arena" % gente, m.mode == "stage")
	await _d(1)
	await _a()


func _equipes() -> void:
	await _menu_ate(Modo.EQUIPE)
	_em("menu entra em Equipe", m.tela is TelaEquipe)
	await _dicas_trocam("Equipe")
	for gente in [1, 2]:
		if TelaEquipe.idx != gente - 1:
			await _d(3)
		_em("Equipe escolhe %d jogador" % gente, TelaEquipe.idx == gente - 1)
		await _a()
		_em("abre a montagem (%d)" % gente, m.tela is TelaEquipeMonta)
		if not m.tela is TelaEquipeMonta:
			return
		await _dicas_trocam("Montagem")
		var cor: int = m.cor[0]
		await _b(JOY_BUTTON_RIGHT_SHOULDER)
		_em("RB troca a roupa (%d)" % gente, m.cor[0] != cor)
		await _b(JOY_BUTTON_LEFT_SHOULDER)
		await _a()
		await _volta_b()
		_em("B tira o ultimo (%d)" % gente, m.equipe.times[0].is_empty())
		await _volta_b()
		_em("B com as equipes vazias volta a entrada (%d)" % gente, m.tela is TelaEquipe)
		await _a()
		await _monta_equipes(gente)
		_em("equipe (%d) entra na luta" % gente, m.mode == "fight" and m.equipe != null)
		await _sai_pela_pausa(gente - 1)
		_em("equipe (%d) sai pela pausa para a montagem" % gente, m.tela is TelaEquipeMonta)
		for i in 8:
			for dev in gente:
				if m.tela is TelaEquipeMonta:
					await _volta_b(dev)
		_em("montagem volta a entrada tirando um a um (%d)" % gente, m.tela is TelaEquipe)
		await _a()
		await _monta_equipes(gente)
		await _acaba_luta()
		_em("confronto de %d termina na tela de fim" % gente, m.tela is TelaEquipeFim)
		if not m.tela is TelaEquipeFim:
			return
		await _dicas_trocam("Equipe fim")
		await _d(3)
		await _d(3)
		_em("fim da equipe desce ate Menu principal (%d)" % gente, m.tela.idx == 2)
		await _d(2)
		await _d(2)
		await _a()
		_em("Revanche (%d)" % gente, m.mode == "fight")
		await _acaba_luta()
		await _d(3)
		await _a()
		_em("Trocar equipes (%d)" % gente, m.tela is TelaEquipeMonta)
		await _monta_equipes(gente)
		await _acaba_luta()
		await _volta_b()
		_em("B no fim troca as equipes (%d)" % gente, m.tela is TelaEquipeMonta)
		await _monta_equipes(gente)
		await _acaba_luta()
		await _d(3)
		await _d(3)
		await _a()
		_em("fim da equipe vai ao menu (%d)" % gente, m.mode == "mode")
		await _menu_ate(Modo.EQUIPE)
	await _volta_b()
	_em("Equipe volta ao menu", m.mode == "mode")


func _fenda_so_controle() -> void:
	await _menu_ate(Modo.FENDA)
	_em("menu leva a selecao da Fenda", m.mode == "select")
	await _a()
	_em("abre a Fenda do Dia", m.tela is TelaFenda)
	if not m.tela is TelaFenda:
		return
	await _dicas_trocam("Fenda")
	await _volta_b()
	_em("B antes da primeira luta volta a selecao", m.mode == "select")
	await _a()
	await _a()
	_em("Fenda entra na luta", m.mode == "fight" and m.fenda != null)
	await _sai_pela_pausa()
	_em("Fenda sai pela pausa para a selecao", m.mode == "select")
	await _a()
	await _a()
	await _acaba_luta()
	_em("volta a Fenda entre as lutas", m.tela is TelaFenda and m.fenda.etapa == 1)
	await _volta_b()
	_em("B no meio pergunta antes de sair", m.tela is TelaFenda and m.tela.perg != null)
	await _volta_b()
	_em("e B desiste de sair", m.tela is TelaFenda and m.tela.perg == null)
	await _volta_b()
	await _d(1)
	await _a()
	_em("Sair da Fenda leva a selecao", m.mode == "select")
	await _a()
	for i in Fenda.LUTAS:
		await _destrava()
		if not m.tela is TelaFenda or m.fenda.acabou():
			break
		await _a()
		await _acaba_luta()
	_em("Fenda chega ao resultado", m.tela is TelaFenda and m.fenda.acabou())
	if not m.tela is TelaFenda:
		return
	await _dicas_trocam("Fenda fim")
	await _d(1)
	await _d(1)
	_em("resultado da Fenda anda ate Menu principal", m.tela.idx == 2)
	await _d(0)
	await _d(1)
	await _a()
	_em("Fenda volta ao menu", m.mode == "mode")


func _memorias() -> void:
	await _menu_ate(-4)
	_em("menu abre o Registro", m.tela is TelaRegistro)
	for i in TelaRegistro.ABAS.size():
		if TelaRegistro.aba == 3:
			break
		await _b(JOY_BUTTON_RIGHT_SHOULDER)
	_em("RB chega as Memorias", TelaRegistro.aba == 3)
	await _b(JOY_BUTTON_LEFT_SHOULDER)
	await _b(JOY_BUTTON_RIGHT_SHOULDER)
	_em("LB e RB trocam a aba", TelaRegistro.aba == 3)
	await _dicas_trocam("Memorias")
	AbaMemorias.lado = 0
	AbaMemorias.quem = 0
	await _d(3)
	_em("Memorias anda nos finais", AbaMemorias.quem == 8)
	await _d(2)
	for i in 8:
		await _d(1)
	_em("Memorias passa dos finais para as musicas", AbaMemorias.lado == 1)
	var faixa: int = AbaMemorias.faixa
	await _d(3)
	await _a()
	_em("Memorias escolhe e toca uma musica", AbaMemorias.faixa == faixa + 1 and m.tela.mem.tocando != "")
	await _a()
	_em("Memorias para a musica", m.tela.mem.tocando == "")
	await _d(0)
	_em("Memorias volta aos finais", AbaMemorias.lado == 0)
	await _volta_b()
	_em("Registro volta ao menu", m.mode == "mode")
	TelaRegistro.aba = 0


func t_so_controle() -> void:
	await _destrava()  # a prova anterior pode ter deixado os menus travados por 500 ms
	var conq: Dictionary = m.conq.d.duplicate(true)
	var rec: Dictionary = m.contratos_rec.duplicate(true)
	await _eixo_manda(JOY_AXIS_LEFT_X, 0.0, 0)
	await _eixo_manda(JOY_AXIS_LEFT_X, 0.0, 1)
	for dev in 2:
		m.ctl.define_tipo(dev, "xbox")
		m.ctl.perguntados[m.ctl.chave(dev)] = true
	for analogico in [false, true]:
		_analogico = analogico
		m.go_mode()
		TelaMenu.idx = 0
		TelaEquipe.idx = 0
		Contratos.aberto = 0
		await _quadros(4)
		await _combos_e_contratos()
		await _equipes()
		await _fenda_so_controle()
		await _memorias()
	m.conq.d = conq
	m.contratos_rec = rec
	m.go_mode()


# ------------------------------------------------------------ sua sombra

## Conta um comando automatico como se fosse gente: so para medir estilos.
class SombraDeTeste extends Sombra:
	func pessoa() -> int:
		return 0


## Vai para cima, abre com rasteira, agarra e nunca defende.
class Bruto extends Comando:
	func get_input(f, _g, _dt) -> Dictionary:
		var d := absf(f.opp.position.x - f.position.x)
		var x := signf(f.opp.position.x - f.position.x)
		if d > 1.5:
			return {"x": x, "dash": int(x) if d > 3.0 and randf() < 0.05 else 0}
		if randf() < 0.12:
			return {"throw": true} if randf() < 0.25 else {"heavy": true, "block": true}
		return {}


## Fica longe, recua, defende quase tudo, pula e usa habilidade; de perto, so o fraco.
class Arisco extends Comando:
	func get_input(f, _g, _dt) -> Dictionary:
		var d := absf(f.opp.position.x - f.position.x)
		var x := signf(f.opp.position.x - f.position.x)
		if f.opp.state == Estado.ATTACK and d < 3.0 or f.state == Estado.BLOCKSTUN:
			return {"block": true, "late": true}
		if f.meter >= 25.0 and d > 3.0 and randf() < 0.05:
			return {"special": true}
		if randf() < 0.01:
			return {"jump": true, "x": -x}
		if d < 1.6 and randf() < 0.06:
			return {"light": true}
		return {"x": -x if d < 4.5 else x if d > 5.5 else 0.0}


## Joga n lutas do comando contra a CPU e devolve a ficha contada.
func _conta(cmd: Callable, quem: int, n: int, semente: int) -> Dictionary:
	m.sombra.rec = {}
	m.diff = 2
	for k in n:
		seed(semente + k)
		m.game_mode = Modo.CPU
		m.sel = [quem, [3, 6, 11][k % 3]]
		m.stage_idx = 0
		m.start_match()
		m.fighters[0].controller = cmd.call()
		var p := 0
		while m.mode == "fight" and p < 60 * 400:
			passa()
			p += 1
			if p % 60 == 0:
				await process_frame
		if m.mode == "fight":
			confere("sombra: luta sem fim", false, "semente %d" % (semente + k))
	return m.sombra.rec[Roster.LIST[quem].id]


func _espelho(j: Dictionary) -> FighterAI:
	var ia := FighterAI.new(0.85)
	ia.proprio = j
	return ia


func _medidas(r: Dictionary) -> Dictionary:
	var a := Sombra._ataques(r)
	return {"dist": Sombra._dist(r), "rasteira": r.a_low / a, "agarra": r.a_throw / a, "defende": r.bloq / maxf(1.0, r.bloq + r.leva),
		"recua": r.tras / maxf(0.1, r.frente + r.tras), "longe": r.longe / (r.longe + a), "ataques": a * 60.0 / r.t, "pulos": r.pulo * 60.0 / r.t}


func _linha(d: Dictionary) -> String:
	return ", ".join(d.keys().map(func(k): return "%s %.2f" % [k, d[k]]))


## Joga dezenas de lutas: a bateria (roda_testes.sh) a roda num processo so dela, com --so sombra_estilos.
func t_sombra_estilos() -> void:
	if not "--so" in OS.get_cmdline_user_args():
		print("  sombra_estilos fica de fora: rode com --so sombra_estilos")
		return
	var antiga: Sombra = m.sombra
	var antes_diff: int = m.diff
	m.sombra = SombraDeTeste.new(m)
	for quem in [0]:
		var b: Dictionary = await _conta(func(): return Bruto.new(), quem, 3, 900)
		var a: Dictionary = await _conta(func(): return Arisco.new(), quem, 3, 900)
		print("  bruto  ", _linha(_medidas(b)), "  ", Sombra.jeito(b), "  ", Sombra.frases(b))
		print("  arisco ", _linha(_medidas(a)), "  ", Sombra.jeito(a), "  ", Sombra.frases(a))
		confere("sombra %d: conta certo os dois estilos" % quem, b.a_low > b.a_light and a.a_light > a.a_low and b.bloq == 0.0 and a.bloq > 5.0 and Sombra._dist(b) < Sombra._dist(a) and b.pulo == 0.0 and a.pulo > 0.0)
		var sb := _medidas(await _conta(func(): return _espelho(Sombra.jeito(b)), quem, 12, 4000))
		var sa := _medidas(await _conta(func(): return _espelho(Sombra.jeito(a)), quem, 12, 4000))
		print("  sombra do bruto  ", _linha(sb))
		print("  sombra do arisco ", _linha(sa))
		confere("sombra %d: a do bruto chega perto, ataca, abre com rasteira e agarra mais" % quem, sb.dist < sa.dist - 0.1 and sb.ataques > sa.ataques and sb.rasteira > sa.rasteira * 2.0 and sb.agarra > sa.agarra)
		confere("sombra %d: a do arisco defende, recua e usa habilidade de longe mais" % quem, sa.defende > sb.defende and sa.recua > sb.recua and sa.longe > sb.longe)
	# quem largou o controle: a sombra dele ainda luta
	var nada: Dictionary = await _conta(func(): return Comando.new(), 0, 3, 50)
	var parada := _medidas(await _conta(func(): return _espelho(Sombra.jeito(nada)), 0, 2, 60))
	confere("sombra de quem ficou parado ainda ataca", parada.ataques > 10.0, "%s %s" % [_linha(parada), str(Sombra.frases(nada))])
	m.sombra = antiga
	m.diff = antes_diff
	m.go_mode()


func _ficha_falsa(n: int, extra := {}) -> Dictionary:
	var r := {"n": n}
	for k in Sombra.CAMPOS:
		r[k] = 1.0
	r.merge({"t": 60.0, "livre": 40.0, "dist": 100.0}, true)
	r.merge(extra, true)
	return r


func t_sombra_conta() -> void:
	var antes: Array = [m.sombra.rec, m.conq.d.duplicate(true)]
	m.sombra.rec = {}
	# so gente contra a CPU conta
	var ruim := ""
	for modo in [Modo.CPU, Modo.HISTORIA, Modo.TORRE, Modo.TREINO, Modo.DESAFIOS, Modo.TUTORIAL, Modo.DOIS, Modo.CPU_CPU, Modo.CONTRATO, Modo.SOMBRA]:
		_entra_em(modo)
		m.round_state = "fight"
		await _quadros(20)
		if m.sombra.agora.is_empty() == (modo in [Modo.CPU, Modo.HISTORIA, Modo.TORRE, Modo.SOMBRA]):
			ruim += " %d" % modo
	_entra_em(Modo.CPU)
	m.auto_mode = "--teste"
	m.round_state = "fight"
	await _quadros(5)
	if not m.sombra.agora.is_empty():
		ruim += " automatica"
	m.auto_mode = ""
	confere("sombra: so conta gente contra a CPU", ruim == "" and m.sombra.rec.is_empty(), ruim)
	# golpes contados um a um
	var l := luta(0, 3, 6.0)
	l[0].controller = null
	l[1].controller = FighterAI.new(0.0)
	l[1].dummy = true  # parado: _dummy_input devolve nada
	for n in ["low", "low", "heavy", "throw", "light1"]:
		l[0].set_state(Estado.IDLE)
		passa()
		l[0].start_move(n)
		passa(50)
	for n in ["light1", "light2"]:  # emenda: so o primeiro abre
		l[0].start_move(n)
		passa(4)
	var g: Dictionary = m.sombra.agora
	confere("sombra: cada abertura conta uma vez, e a emenda nao", g.get("a_low") == 2.0 and g.get("a_heavy") == 1.0 and g.get("a_throw") == 1.0 and g.get("a_light") == 2.0, str(g))
	# largar no meio nao guarda; terminar guarda uma vez, mesmo passando duas vezes pelo resultado
	m.reinicia_luta()
	confere("sombra: recomecar joga fora a luta pela metade", m.sombra.agora.is_empty() and m.sombra.rec.is_empty())
	for k in 3:
		_entra_em(Modo.CPU)
		m.round_state = "fight"
		await _quadros(30)
		m.match_winner = m.fighters[0]
		m.go_results()
		m.go_results()
	confere("sombra: tres lutas, tres contagens, e a terceira libera", m.sombra.rec.seo.n == 3 and m.sombra.pronta("seo") and not m.sombra.pronta("yoon") and m.sombra.faltam("yoon") == 3)
	confere("sombra: a luta recente pesa mais", is_equal_approx(m.sombra.rec.seo.peso, 1.0 + 0.8 + 0.64), str(m.sombra.rec.seo.peso))
	var cf := ConfigFile.new()
	cf.load("user://%sprogresso.cfg" % m.perfil)
	confere("sombra: vai para o disco e volta igual", Sombra.le(cf.get_value("jogo", "sombra", {})) == m.sombra.rec)
	# a luta contra ela nao mexe no registro nem nas conquistas
	m.conq.d.seq = 4
	var d: String = str(m.conq.d)
	_entra_em(Modo.SOMBRA)
	var ia: FighterAI = m.fighters[1].controller
	var certa: bool = m.fighters[1].data.name == Sombra.NOME and m.fighters[1].cor == Cores.REFLEXO and m.fighters[1].data.id == "seo" and not ia.proprio.is_empty() and Roster.LIST[0].name != Sombra.NOME
	m.round_state = "fight"
	await _quadros(30)
	m.regras._quebra_defesa(m.fighters[0], m.fighters[1], Vector3.ZERO, 1)
	m.fighters[1].hp = 0.0
	await _quadros(400)
	if m.pagina.vista:
		await _quadros(60)
	var fim: bool = m.match_winner == null  # um round so nao acaba a luta
	m.match_winner = m.fighters[0]
	m.go_results()
	confere("sombra: mesmo lutador, roupa Reflexo e nome, sem liberar a roupa", certa and not m.historia.vistos.has("seo") and Cores.total(m, "seo") == Cores.TOTAL)
	confere("sombra: vencer nao conta para sequencia nem conquista", str(m.conq.d) == d and fim, str(m.conq.d))
	if m.tela is TelaResultado:
		m.tela.clique = 0
		m.tela.tick(DT)
	confere("sombra: a revanche e contra ela de novo", m.mode == "fight" and m.game_mode == Modo.SOMBRA and m.fighters[1].data.name == Sombra.NOME and not m.fighters[1].controller.proprio.is_empty(), m.mode)
	_entra_em(Modo.CPU)
	confere("sombra: nos outros modos a CPU segue a tabela", m.fighters[1].controller.proprio.is_empty() and m.fighters[1].data.name == Roster.LIST[1].name)
	m.sombra.rec = antes[0]
	m.conq.d = antes[1]
	m.go_mode()


## O que a revisao da Sombra e da dica achou.
func t_sombra_revisao() -> void:
	var antes: Dictionary = m.sombra.rec
	m.sombra.rec = {"seo": _ficha_falsa(3)}
	var ruim := ""
	for gente in [1, 2]:  # no torneio de dois, o segundo jogador nao e a pessoa da ficha
		m.go_mode()
		m.torneio = Torneio.new(m, gente)
		m.sel = [0, 1]
		m.torneio.comeca()
		m.torneio.luta = m.torneio.vagas.find(gente - 1) / 2
		m.start_match()
		m.round_state = "fight"
		await _quadros(20)
		if m.sombra.agora.is_empty() != (gente == 2):
			ruim += " %d" % gente
	confere("sombra: torneio de dois jogadores nao conta, o de um conta", ruim == "", ruim)
	_entra_em(Modo.SOMBRA)
	var q := 0  # quadros da janela na tela: com 120 (2 s) a luta ja vale
	while is_instance_valid(m.sys_panel) and q < 300:
		await process_frame
		q += 1
	confere("sombra: o aviso some antes de a luta valer", q > 60 and q < 120, "%d quadros" % q)
	m.sombra.rec = antes
	m.go_mode()


func t_sombra_save() -> void:
	var antes: Dictionary = m.sombra.rec
	var ok := _ficha_falsa(5)
	var ruim := ""
	for x in [null, 3, "x", [], {}, {"seo": 1}, {"seo": {}}, {"seo": {"n": 3}}, {"seo": {"n": "3"}}, {"xx": ok}, {"seo": _ficha_falsa(-1)}, {"seo": _ficha_falsa(4, {"dist": NAN})},
			{"seo": _ficha_falsa(4, {"pulo": INF})}, {"seo": _ficha_falsa(4, {"a_low": -5.0})}, {"seo": _ficha_falsa(4, {"bloq": "oi"})}]:
		if not Sombra.le(x).is_empty():
			ruim += " %s" % str(x).left(60)
	confere("sombra: save vazio ou estragado vira nada", ruim == "", ruim)
	confere("sombra: a ficha boa sobrevive ao lado da ruim", Sombra.le({"seo": ok, "yoon": 7}).keys() == ["seo"])
	# qualquer ficha valida da um jeito dentro dos limites, e frases
	seed(3)
	for i in 400:
		var r := {"n": 3}
		for k in Sombra.CAMPOS:
			r[k] = [0.0, 1.0, randf() * 50.0, 9e5].pick_random()
		r.t = maxf(r.t, 0.1)
		var j := Sombra.jeito(r)
		var bom: bool = j.keys().all(func(k): return JeitoCPU.COMUM.has(k)) and j.size() == JeitoCPU.COMUM.size() and j.est[0] >= 0.3 and j.espera <= 0.5 and j.gosta >= 1.0 and j.gosta <= 4.6 and j.pulo <= 0.2
		for v in j.est + j.abre.values() + [j.gosta, j.pulo, j.parede, j.provoca, j.espera]:
			bom = bom and is_finite(v) and v >= 0.0 and v <= 6.0
		var f := Sombra.frases(r)
		if not bom or f.is_empty() or f.size() > 3:
			ruim += " %s %s" % [str(j), str(f)]
	confere("sombra: todo jeito fica dentro dos limites", ruim == "", ruim.left(600))
	# telas: sem dados, com um pouco e com bastante
	m.go_mode()
	for caso in [{}, {"seo": _ficha_falsa(2)}, {"seo": _ficha_falsa(3)}]:
		m.sombra.rec = caso
		m.go_mode()
		m.sel = [0, 1]
		m.escolhe_modo(Modo.DESAFIOS)
		m.tela.clique = 2
		m.tela.tick(DT)
		var t: TelaSelecao = m.tela
		if m.game_mode != Modo.SOMBRA:
			ruim += " nao entrou"
		t._vai(0, 1)
		t._trava(0)
		t._vai(0, t.n)
		t._trava(0)
		if m.tela != t or m.sel_locked[0]:
			ruim += " deixou entrar sem lutas"
		t._vai(0, 0)
		t._trava(0)
		if (m.mode == "diff") != (caso.get("seo", {}).get("n", 0) == 3):
			ruim += " %s em %s" % [str(caso.keys()), m.mode]
	confere("sombra: a selecao so deixa entrar com tres lutas", ruim == "", ruim)
	TelaDesafios.idx = 0
	m.sombra.rec = antes
	m.go_mode()
