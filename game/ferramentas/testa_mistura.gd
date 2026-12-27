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
