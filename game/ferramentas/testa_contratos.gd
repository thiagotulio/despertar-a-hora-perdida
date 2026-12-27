extends "res://ferramentas/testa_luta.gd"
## Contratos: dados, cada tipo de condicao, estrelas, ranks, save, telas, pausa e saida. Sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_contratos.gd -- --perfil teste_x [--so nome]


func _quadros(n: int) -> void:
	for i in n:
		passa()
		if i % 4 == 0:
			await process_frame


## Abre um contrato (da lista, ou inventado) ja lutando, com maos roteirizadas.
func _abre(d: Dictionary, heroi := 0) -> Contratos:
	m.go_mode()
	m.contrato = Contratos.new(m)
	var k: Contratos = m.contrato
	k.c = d
	k.idx = maxi(0, ContratosLista.LISTA.find(d))
	m.sel[0] = Contratos.lutador(d.h) if d.h != "" else heroi
	k.lutar()
	_maos()
	return k


func _maos() -> void:
	m.round_state = "fight"
	for f in m.fighters:
		f.controller = Mao.new()
		f.set_state(Estado.IDLE)


func _faz(base: Array, mais := {}) -> Contratos:
	var d := {"id": "e1", "rank": 0, "nome": "Prova", "texto": "", "h": "seo", "r": ["park"], "arena": "rooftop", "nivel": 0.5, "base": base, "extra": ["vida", ">=", 50], "dificil": ["vida", ">=", 80]}
	d.merge(mais, true)
	return _abre(d)


func _dist(x: float) -> void:
	m.fighters[0].position.x = -x * 0.5
	m.fighters[1].position.x = x * 0.5


## Corre ate o resultado, ou ate a proxima luta da sequencia.
func _ate_o_fim(k: Contratos) -> void:
	var e: int = k.etapa
	for i in 60 * 12:
		passa()
		if i % 4 == 0:
			await process_frame
		if m.mode != "fight" or k.etapa != e:
			return


## O jogador vence agora, com esta fracao de vida.
func _vence(k: Contratos, vida := 1.0) -> void:
	m.fighters[0].hp = m.fighters[0].max_hp * vida
	m.fighters[1].hp = 0.0
	await _ate_o_fim(k)


func t_dados() -> void:
	var L: Array = ContratosLista.LISTA
	var ruim := ""
	var ids := {}
	var nomes := {}
	var quem := {}
	var por := [0, 0, 0, 0]
	for i in L.size():
		var d: Dictionary = L[i]
		ids[d.id] = true
		nomes[d.nome] = true
		por[d.rank] += 1
		if d.rank != i / 6 or Contratos.arena(d.arena) < 0 or d.texto.length() < 40 or d.nivel < 0.3 or d.nivel > 1.0:
			ruim += " %s:campos" % d.id
		for x in d.r + [d.h if d.h != "" else d.cpu]:
			if Contratos.lutador(x) < 0:
				ruim += " %s:%s" % [d.id, x]
			if x == "sori" and d.rank < 3:
				ruim += " %s:sori cedo" % d.id
		for x in d.r + ([d.h] if d.h != "" else []):
			quem[x] = true
		if d.has("regra") and Contratos._regra(d.regra).is_empty():
			ruim += " %s:regra" % d.id
		for q in d.base + [d.extra, d.dificil]:
			var t: Dictionary = Contratos.TETO if q[1] == "<=" else Contratos.TEXTO
			if not t.has(q[0]) or not q[1] in ["<=", ">="] or Contratos.texto_meta(q).length() < 6 or "%" in Contratos.texto_meta(q).replace("% da", ""):
				ruim += " %s:meta %s" % [d.id, q]
			if q[0] == "combo" and q[2] > 7 or q[0] == "vida" and q[2] > roundi(d.get("vida", 1.0) * 100.0) or q[0] == "tempo" and q[2] < 15:
				ruim += " %s:impossivel %s" % [d.id, q]
		if d.extra[0] == d.dificil[0] and (d.extra[2] >= d.dificil[2]) != (d.extra[1] == "<="):
			ruim += " %s:dificil mais facil" % d.id
	confere("contratos: 24, seis por rank, com dados completos", L.size() == 24 and ids.size() == 24 and nomes.size() == 24 and por == [6, 6, 6, 6] and ruim == "", ruim)
	confere("contratos: os 16 lutadores aparecem", quem.size() == 16, str(quem.size()))
	ruim = ""
	for d in L:
		var k := _abre(d)
		await _quadros(2)
		var a: Fighter = m.fighters[0]
		var b: Fighter = m.fighters[1]
		if m.mode != "fight" or b.data.id != d.r[0] or d.h != "" and a.data.id != d.h or absf(a.hp / a.max_hp - d.get("vida", 1.0)) > 0.02 or m.stage_idx != Contratos.arena(d.arena) or m.timer > k.limite() or m.timer < k.limite() - 1.0 or m.alvo() != 1 or k.progresso() == "" or k.estourou():
			ruim += " " + d.id
	confere("contratos: os 24 comecam como a lista diz", ruim == "", ruim)


## Cada medida que vem da luta: o golpe de verdade conta, e so o do jogador.
func t_medidas() -> void:
	var k := _faz([["agarroes", ">=", 1]])
	_dist(0.9)
	m.fighters[1].controller.l[1] = {"throw": true}
	await _quadros(90)
	var antes := k.medida("agarroes")
	_dist(0.9)
	m.fighters[0].controller.l[m.fighters[0].controller.n + 30] = {"throw": true}
	await _quadros(120)
	confere("medida: agarrao, so do jogador", antes == 0 and k.medida("agarroes") == 1 and k.avisou and k.medida("sofridos") == 1 and k.ultimo == "throw", "%d %d" % [antes, k.medida("agarroes")])
	k = _faz([["pulos", "<=", 0]])
	m.fighters[1].controller.l[1] = {"jump": true}
	await _quadros(60)
	var segue: bool = m.round_state == "fight" and k.vale(["pulos", "<=", 0])
	m.fighters[0].controller.l[m.fighters[0].controller.n + 1] = {"jump": true}
	await _quadros(3)
	confere("medida: pular estoura na hora, o pulo do rival nao", segue and m.round_state == "over" and k.estourou())
	await _ate_o_fim(k)
	confere("contrato estourado falha sem estrela", m.tela is TelaContratoFim and k.ganhou == 0 and m.match_winner.pid == 1)
	for caso in [["light", {"light": true}, true, true], ["heavy", {"heavy": true}, false, true], ["special", {"special": true}, false, false], ["ult", {"ult": true}, false, false], ["throw", {"throw": true}, false, true]]:
		for tipo in [0, 1]:
			k = _faz([[["pesados", "magias"][tipo], "<=", 0]])
			_dist(0.9)
			m.fighters[0].meter = 100.0
			m.fighters[0].controller.l[1] = caso[1]
			await _quadros(150)
			confere("medida: %s com %s" % [["so fracos", "sem magia"][tipo], caso[0]], (m.round_state == "fight") == caso[2 + tipo] and m.fighters[1].hp < m.fighters[1].max_hp)
	k = _faz([["combo", ">=", 3]])
	_dist(0.9)
	for n in [1, 12, 26]:
		m.fighters[0].controller.l[n] = {"light": true}
	await _quadros(70)
	confere("medida: combo", k.medida("combo") == 3 and k.vale(["combo", ">=", 3]) and not k.vale(["combo", ">=", 4]), str(k.medida("combo")))
	k = _faz([["perfeitas", ">=", 1]])
	_dist(0.9)
	m.fighters[1].controller.l[2] = {"heavy": true}
	for n in range(8, 40):
		m.fighters[0].controller.l[n] = {"block": true}
	await _quadros(50)
	confere("medida: Hora Perdida", k.medida("perfeitas") == 1, str(k.medida("perfeitas")))
	k = _faz([["contras", ">=", 1]])
	_dist(0.9)
	m.fighters[1].controller.l[2] = {"heavy": true}
	m.fighters[0].controller.l[4] = {"light": true}
	await _quadros(40)
	confere("medida: contra-golpe", k.medida("contras") == 1)


func t_medidas_2() -> void:
	var k := _faz([["quebras", ">=", 1]], {"regra": "vidro"})
	_dist(1.0)
	m.fighters[1].controller.sempre = {"block": true, "late": true}
	for n in range(5, 300, 40):
		m.fighters[0].controller.l[n] = {"heavy": true}
	for i in 60:
		await _quadros(5)
		if m.fighters[1].state != Estado.HITSTUN:
			_dist(1.0)
		if k.medida("quebras") > 0:
			break
	confere("medida: defesa quebrada, com a regra da fenda", k.medida("quebras") == 1 and k.desgaste() == 2.5 and m.fenda == null)
	k = _faz([["paredes", ">=", 1]])
	m.fighters[1].wall_ok = true
	m.fighters[1].position.x = Fighter.ARENA - 0.1
	m.fighters[1].position.y = 2.0
	m.fighters[1].set_state(Estado.LAUNCHED)
	m.fighters[1].vel = Vector3(9, 3, 0)
	await _quadros(4)
	confere("medida: parede", k.medida("paredes") == 1)
	k = _faz([], {"vida": 0.2, "extra": ["desperto", ">=", 1]})
	var p := k.parcial()
	m.fighters[0].controller.l[1] = {"ult": true, "block": true}
	await _quadros(3)
	confere("medida: Despertar", p == 1 and k.medida("desperto") == 1 and k.medida("vida") == 20, "%d vida %d" % [p, k.medida("vida")])
	k = _faz([["fim_agarrao", ">=", 1]])
	_dist(0.9)
	m.fighters[1].hp = 20.0
	m.fighters[0].controller.l[1] = {"throw": true}
	await _ate_o_fim(k)
	confere("medida: final com agarrao", k.ganhou == 3 and m.contratos_rec.get("e1") == 3)
	k = _faz([["fim_agarrao", ">=", 1]])
	_dist(0.9)
	m.fighters[1].hp = 5.0
	m.fighters[0].controller.l[1] = {"light": true}
	await _ate_o_fim(k)
	confere("vencer sem a condicao falha", k.ganhou == 0 and m.match_winner.pid == 0 and not k.cumpriu())
	k = _faz([["fim_suprema", ">=", 1]])
	_dist(2.0)
	m.fighters[1].hp = 5.0
	m.fighters[0].meter = 100.0
	m.fighters[0].controller.l[1] = {"ult": true}
	await _ate_o_fim(k)
	confere("medida: final com a suprema", k.ganhou >= 1, str(k.ganhou))
	k = _faz([["sofridos", "<=", 1], ["tempo", "<=", 30]])
	m.est[1].golpes = 1
	k.tempo = 29.5
	var ok := not k.estourou()
	m.est[1].golpes = 2
	var a := k.estourou()
	m.est[1].golpes = 0
	k.tempo = 30.5
	confere("medida: tetos de golpes levados e de tempo", ok and a and k.estourou())


func t_estrelas() -> void:
	m.contratos_rec = {}
	var ruim := ""
	for x in [[0.3, 1], [0.6, 2], [0.9, 3], [0.4, 1]]:
		var k := _faz([])
		await _vence(k, x[0])
		if k.ganhou != x[1] or not m.tela is TelaContratoFim:
			ruim += " %.1f deu %d" % [x[0], k.ganhou]
	confere("estrelas: uma, duas e tres, e a pior nao apaga a melhor", ruim == "" and m.contratos_rec == {"e1": 3}, ruim)
	var k := _faz([], {"extra": ["combo", ">=", 4]})
	await _vence(k, 1.0)
	confere("estrelas: a terceira pede a segunda", k.ganhou == 1)
	m.contratos_rec = {}
	k = _faz([])
	m.fighters[0].hp = 0.0
	await _ate_o_fim(k)
	confere("derrota nao da estrela", k.ganhou == 0 and m.contratos_rec.is_empty())
	k = _faz([])
	m.fighters[0].hp = 0.0
	m.fighters[1].hp = 0.0
	await _ate_o_fim(k)
	confere("os dois caindo juntos, o contrato falha", k.ganhou == 0 and m.tela is TelaContratoFim)
	k = _faz([])
	m.timer = 0.001
	await _ate_o_fim(k)
	confere("empate no tempo falha", k.ganhou == 0 and m.tela is TelaContratoFim)
	k = _faz([], {"sobrevive": 30})
	m.fighters[0].hp *= 0.6
	var t: float = m.timer
	m.timer = 0.001
	await _ate_o_fim(k)
	confere("sobreviver ate o fim cumpre, mesmo com menos vida", t <= 30.0 and k.ganhou == 2 and m.match_winner.pid == 0)
	k = _faz([], {"sobrevive": 30})
	m.fighters[0].hp = 0.0
	await _ate_o_fim(k)
	confere("cair antes do tempo falha", k.ganhou == 0)


func t_sequencia() -> void:
	m.contratos_rec = {}
	var k := _faz([["agarroes", ">=", 2]], {"r": ["park", "yoon", "do"], "vida_r": 0.5})
	m.est[0]["agarroes"] = 1
	m.est[0].combo = 5
	m.fighters[0].meter = 40.0
	await _vence(k, 0.6)
	var a: Fighter = m.fighters[0]
	confere("sequencia: o segundo rival entra e a vida fica", m.mode == "fight" and k.etapa == 1 and m.fighters[1].data.id == "yoon" and absf(a.hp / a.max_hp - 0.6) < 0.01 and a.meter >= 40.0 and is_equal_approx(m.fighters[1].hp, m.fighters[1].data.hp * 0.5))
	confere("sequencia: as medidas somam", k.medida("agarroes") == 1 and k.medida("combo") == 5)
	_maos()
	m.est[0]["agarroes"] = 1
	await _vence(k, 0.55)
	_maos()
	await _vence(k, 0.5)
	confere("sequencia: tres vitorias cumprem", k.ganhou == 2 and k.medida("agarroes") == 2 and m.tela is TelaContratoFim, str(k.ganhou))
	k = _faz([], {"r": ["park", "yoon"]})
	await _vence(k, 0.6)
	_maos()
	m.fighters[0].hp = 0.0
	await _ate_o_fim(k)
	confere("sequencia: cair no segundo falha", k.ganhou == 0 and m.tela is TelaContratoFim)
	k.lutar()
	confere("sequencia: repetir volta ao primeiro, com a vida cheia", k.etapa == 0 and k.tempo == 0.0 and k.soma.is_empty() and m.fighters[0].hp == m.fighters[0].max_hp and m.fighters[1].data.id == "park")


func t_ranks() -> void:
	var rec := {"e1": 3, "e2": 3, "e3": 2}
	confere("ranks: com 8 estrelas o C segue fechado", Contratos.rank_aberto(rec, 0) and not Contratos.rank_aberto(rec, 1))
	rec["e4"] = 1
	confere("ranks: com 9 o C abre, e o A nao", Contratos.rank_aberto(rec, 1) and not Contratos.rank_aberto(rec, 2))
	confere("ranks: estrela de cima nao pula rank", not Contratos.rank_aberto({"a1": 3, "a2": 3, "a3": 3}, 3))
	m.contratos_rec = {"e2": 3, "e3": 3, "e4": 2}
	var k := _abre(ContratosLista.LISTA[5])
	confere("ranks: o proximo de um rank fechado nao aparece", k.proximo() == -1)
	k = _abre(ContratosLista.LISTA[0])
	await _vence(k, 0.3)
	confere("ranks: a nona estrela abre o C e avisa", k.ganhou == 1 and k.abriu == 1 and k.proximo() == 1)
	confere("save: estragado e lido sem erro", Contratos.le({"e1": 2, "e2": 9, "e3": -1, "e4": "3", "zz": 3, 5: 1, "c1": 1.0, "c2": NAN, "c3": 0, "a1": [], "a2": null}) == {"e1": 2, "e2": 3, "c1": 1} and Contratos.le("x") == {} and Contratos.le(null) == {} and Contratos.le([1]) == {})
	m.contratos_rec = {"e1": 2, "s6": 3}
	m._save_progress()
	m.contratos_rec = {}
	m._load_progress()
	confere("save: vai e volta pelo arquivo", m.contratos_rec == {"e1": 2, "s6": 3}, str(m.contratos_rec))
	var cf := ConfigFile.new()
	cf.load("user://%sprogresso.cfg" % m.perfil)
	cf.erase_section_key("jogo", "contratos")
	cf.save("user://%sprogresso.cfg" % m.perfil)
	m._load_progress()
	confere("save: arquivo antigo, sem contratos, abre vazio", m.contratos_rec == {})


func _tecla(x := 0, y := 0, ok := false, volta := false, aba := 0) -> void:
	m.ctl._calcula()
	m.ctl.nav_grupo = {"prova": {"dir": Vector2i(x, y), "ok": ok, "back": volta, "extra": false, "aba": aba, "pausa": false}}


func t_telas() -> void:
	m.contratos_rec = {}
	Contratos.aberto = 0
	m.go_mode()
	m.escolhe_modo(Modo.DESAFIOS)
	confere("telas: o menu abre a escolha", m.tela is TelaDesafios)
	m.tela.clique = 1
	m.tela.tick(DT)
	var t: TelaContratos = m.tela
	confere("telas: contratos abre a lista", m.mode == "contratos" and t.cartas.size() == 6 and t.rank == 0 and m.contrato != null)
	for r in 4:
		t._vai_rank(r)
		for i in 6:
			t._vai(i)
	t.clique = 0
	t.tick(DT)
	confere("telas: contrato fechado nao comeca", m.tela == t and m.mode == "contratos" and t.rank == 3)
	t._vai_rank(0)
	t.clique = 4  # lutador livre
	t.tick(DT)
	confere("telas: lutador livre passa pela selecao", m.tela is TelaSelecao and m.contrato.idx == 4 and m.sel_locked == [false, true])
	m.sel[0] = 7
	m.selecao_ok()
	confere("telas: e luta com quem foi escolhido", m.mode == "fight" and m.fighters[0].data.id == "nara" and m.fighters[1].data.id == "mae" and m.fighters[0].controller == null and m.fighters[1].controller is FighterAI)
	_maos()
	await _vence(m.contrato)
	var f: TelaContratoFim = m.tela
	confere("telas: falhou, oferece repetir, o proximo e a lista", f.ops.size() == 3 and m.contrato.ganhou == 0)
	f.trava = 0.0
	f.clique = 2
	f.tick(DT)
	t = m.tela
	confere("telas: voltar cai no mesmo cartao, sem lutadores", t.idx == 4 and t.rank == 0 and m.fighters.is_empty() and not is_instance_valid(m.placar))
	m.contrato.escolhe(1)
	_maos()
	await _vence(m.contrato)
	f = m.tela
	f.trava = 0.0
	f.clique = 0
	f.tick(DT)
	confere("telas: proximo contrato entra direto", m.mode == "fight" and m.contrato.idx == 2 and m.fighters[0].data.id == "cheol" and m.contratos_rec.has("e2"))
	m.contrato.abre_lista()
	await process_frame
	_tecla(0, 0, false, true)
	m.tela.tick(DT)
	var um: bool = m.tela is TelaDesafios and m.contrato == null
	_tecla(0, 0, false, true)
	m.tela.tick(DT)
	confere("telas: voltar funciona nos dois niveis", um and m.tela is TelaMenu)
	TelaDesafios.idx = 0
	m.escolhe_modo(Modo.DESAFIOS)
	m.tela.clique = 0
	m.tela.tick(DT)
	um = m.tela is TelaSelecao and m.game_mode == Modo.DESAFIOS
	_tecla(0, 0, false, true)
	m.tela.tick(DT)
	confere("telas: os combos continuam la, e voltar cai na escolha", um and m.tela is TelaDesafios)
	m.ctl.nav_grupo = {}
	m.go_mode()


func t_pausa() -> void:
	m.contratos_rec = {}
	var ruim := ""
	for i in [0, 5, 9, 11, 16, 23]:
		var k := _abre(ContratosLista.LISTA[i], 2)
		await _quadros(25)
		m.go_pause()
		await process_frame
		var t0 := k.tempo
		await _quadros(10)
		if k.tempo != t0 or not m.tela is TelaPausa:
			ruim += " %d andou" % i
		k.soma = {"agarroes": 3}
		m.tela._vai(1)
		m.tela._entra()
		if m.paused or m.mode != "fight" or k.tempo != 0.0 or not k.soma.is_empty() or m.contrato != k:
			ruim += " %d recomeco" % i
		_maos()
		await _quadros(10)
		m.go_pause()
		await process_frame
		m.sai_da_luta(false)
		await _quadros(3)
		if not m.tela is TelaContratos or not m.fighters.is_empty() or Engine.time_scale != 1.0:
			ruim += " %d saiu para %s" % [i, m.mode]
	confere("pausa: para o contrato, recomeca do zero e sai para a lista", ruim == "" and m.contratos_rec.is_empty(), ruim)
	_abre(ContratosLista.LISTA[0])
	m.go_pause()
	await process_frame
	m.sai_da_luta(true)
	confere("pausa: menu principal apaga o contrato", m.contrato == null and m.mode == "mode")


func t_nao_vaza() -> void:
	var ruim := ""
	var antes: Dictionary = m.conq.d.duplicate(true)
	for d in ContratosLista.LISTA:
		_abre(d)
		await _quadros(3)
		var l := luta(0, 3, 2.0)
		for f in l:
			if f.hp != f.data.hp or f.max_hp != f.data.hp or f.grav != Fighter.GRAV or f.desperto_t != 0.0 or f.data != Roster.LIST[0 if f.pid == 0 else 3]:
				ruim += " %s" % d.id
		if m.contrato != null or m.alvo() != 2 or m.timer != m.ROUND_TIME or m.regras._desgasta(l[1], 40.0) or not is_equal_approx(l[1].guarda, 10.0):
			ruim += " %s:regra" % d.id
	confere("nada do contrato vaza para a luta seguinte", ruim == "", ruim)
	antes.erase("tempo")
	var depois: Dictionary = m.conq.d.duplicate(true)
	depois.erase("tempo")
	confere("contratos nao mexem no registro", antes == depois)
	m.go_mode()
