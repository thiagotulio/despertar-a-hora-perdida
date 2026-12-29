extends "res://ferramentas/testa_luta.gd"
## Desafios proprios (quatro por lutador), save antigo e conquistas, sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_provas.gd -- --perfil teste_x [--parte k n]

const Proprios := preload("res://scripts/desafios_proprios.gd")


## So as provas daqui (as herdadas de testa_luta ja rodam la).
func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	var a := OS.get_cmdline_user_args()
	for nome in ["t_demo_0", "t_demo_1", "t_demo_2", "t_demo_3", "t_comuns_continuam", "t_dados", "t_so_apertar_nao_vale", "t_lista", "t_save_antigo_e_conquistas"]:
		if not "--so" in a or nome == "t_" + a[a.find("--so") + 1]:
			await call(nome)
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


## A demonstracao (ENTER) tem de completar sozinha os desafios de cada lutador de "de" ate "ate".
func demonstra(de: int, ate: int, faixa := range(8, 12)) -> void:
	var ruim := ""
	for i in range(de, ate):
		m.game_mode = Modo.DESAFIOS
		m.sel = [i, 3 if i != 3 else 1]
		m.stage_idx = Roster.HOME[i]
		m.start_match()
		m.round_state = "fight"
		for f in m.fighters:
			f.set_state(Estado.IDLE)
		m.fighters[0].controller = null
		var t: Desafios = m.trial
		for k in faixa:
			t.idx = k
			t.won_t = -1.0
			t.place()
			t.start_demo()
			await process_frame  # como no jogo: o que place() apagou some antes do primeiro golpe
			var fez := false
			for q in 900:
				passa()
				if t.won_t >= 0.0:
					fez = true
					break
				if not t.demo:
					break
			if not fez:
				ruim += " %s:%s %s" % [m.fighters[0].data.id, t.lista[k].name, t.seq]
			t.demo = false
			passa(200)
		await process_frame
	confere("demonstracao completa os desafios dos lutadores %d a %d" % [de, ate - 1], ruim == "", ruim)


func t_demo_0() -> void:
	await demonstra(0, 4)


func t_demo_1() -> void:
	await demonstra(4, 8)


func t_demo_2() -> void:
	await demonstra(8, 12)


func t_demo_3() -> void:
	await demonstra(12, 16)


func t_comuns_continuam() -> void:
	await demonstra(0, 1, range(0, 8))


func t_dados() -> void:
	var nomes := {}
	var ruim := ""
	for d in Desafios.LIST:
		nomes[d.name] = true
	for x in Roster.LIST:
		if Proprios.LISTA.get(x.id, []).size() != 4:
			ruim += " %s sem quatro" % x.id
			continue
		for d in Proprios.LISTA[x.id]:
			if nomes.has(d.name) or "—" in d.name + d.tip or "–" in d.name + d.tip:
				ruim += " " + d.name
			nomes[d.name] = true
		var s: Array = Proprios.LISTA[x.id][0].seq
		if not "back" in s:
			ruim += " %s sem assinatura" % x.id
	confere("quatro proprios por lutador, nomes unicos, o primeiro com a assinatura", ruim == "", ruim)


## Quem so aperta, sem o que o desafio pede, nao leva.
func t_so_apertar_nao_vale() -> void:
	var ruim := ""
	for id in ["do", "park", "cheol", "gato"]:
		var i := 0
		while Roster.LIST[i].id != id:
			i += 1
		var l := luta(i, 1 if i != 1 else 3, 1.2, Modo.DESAFIOS)
		var t: Desafios = m.trial
		t.idx = 8
		t.place()
		l[0].controller.l[1] = {"heavy": true, "x": -1.0}
		t.relogio = -99.0  # boneco quieto
		for q in 90:
			passa()
		if t.won_t >= 0.0:
			ruim += " " + id
		await process_frame
	confere("assinatura no boneco parado nao conclui aparar, desviar, aguentar nem fintar", ruim == "", ruim)


func t_save_antigo_e_conquistas() -> void:
	var velho := Desafios.le({"seo": [0, 1, 2, 3, 4, 5, 6, 7]})
	confere("save com os oito comuns abre igual", velho == {"seo": [0, 1, 2, 3, 4, 5, 6, 7]}, str(velho))
	confere("os proprios sao gravados de 8 a 11", Desafios.le({"seo": [8, 11, 12]}) == {"seo": [8, 11]})
	var antes: Dictionary = m.trials_done
	m.trials_done = {"seo": [0, 1, 2, 3, 4, 5, 8, 9, 10, 11]}
	confere("proprios nao contam na conquista dos sete comuns", m.conq.medida("desafios") == 6)
	confere("os quatro proprios contam na conquista nova", m.conq.medida("proprios") == 4)
	m.trials_done = velho
	var l := luta(0, 3, 1.2, Modo.DESAFIOS)
	confere("quem ja tem os oito comeca no primeiro proprio", m.trial.idx == 8 and l.size() == 2)
	m.trials_done = antes


func t_lista() -> void:
	var tela := TelaListaDesafios.new()
	TelaListaDesafios.quem = 2
	TelaListaDesafios.pagina = 1
	m.abre(tela, "desafios")
	confere("lista: a pagina dos proprios tem os quatro", tela.fundos.size() == 4)
	tela.linha = 2
	tela._luta()
	confere("lista: confirma e a luta comeca naquele desafio", m.mode == "fight" and m.trial.idx == 10 and m.fighters[0].data.id == "do", "%s %d" % [m.mode, m.trial.idx])
	await process_frame
