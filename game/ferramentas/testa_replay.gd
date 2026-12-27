extends SceneTree
## Provas do replay do nocaute final, com o jogo andando sozinho e sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_replay.gd -- --perfil teste_x [--lutas n]
var m
var falhas := 0


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	var a := OS.get_cmdline_user_args()
	var n := int(a[a.find("--lutas") + 1]) if "--lutas" in a else 4
	for s in n:
		await inteira(s)
	if not "--so_pausa" in a:
		await pulos()
	if not "--so_pausa" in a:
		await quando()
	await pausa()
	await torneio()
	m.aj.valores.replay = true
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


func confere(nome: String, ok: bool, info := "") -> void:
	if not ok:
		falhas += 1
	print("%s  %s  %s" % ["ok   " if ok else "FALHA", nome, info])


func quadros(n: int) -> void:
	for _i in n:
		await process_frame


## Luta inteira de CPU x CPU: os numeros na tela de resultado sao os do instante em que o replay comecou.
## (A mesma semente nao repete a luta neste modo nem sem replay, entao nao da para comparar duas lutas.)
func inteira(s: int) -> void:
	for liga in [true, false]:
		m.aj.valores.replay = liga
		m.game_mode = Modo.CPU_CPU
		m.sel = [(s * 5) % 16, (s * 7 + 3) % 16]
		m.stage_idx = s % Roster.STAGES.size()
		seed(s)
		m.clock = 0.0
		m.start_match()
		var tocou := 0
		var orfaos := 0
		var est := ""
		var teto := 60 * 420
		while m.mode == "fight" and teto > 0:
			teto -= 1
			await process_frame
			if m.replay.tocando:
				if tocou == 0:
					est = str(m.est, m.fighters[0].hp, m.fighters[1].hp, m.fighters[0].rounds_won, m.fighters[1].rounds_won)
				tocou += 1
			elif tocou > 0 and orfaos == 0:
				orfaos = 1
				confere("o replay nao mexe nos numeros", est == str(m.est, m.fighters[0].hp, m.fighters[1].hp, m.fighters[0].rounds_won, m.fighters[1].rounds_won))
				confere("tudo volta depois do replay", Engine.time_scale == m.base_speed and m.hud.visible and m.overlay.visible and m.fx.visible and m.fighters[0].visible and m.fighters[1].visible and m.replay.fichas.is_empty())
		if tocou > 0:
			confere("numeros iguais no resultado", est == str(m.est, m.fighters[0].hp, m.fighters[1].hp, m.fighters[0].rounds_won, m.fighters[1].rounds_won))
		var tempo: bool = m.timer <= 0.0
		if liga:
			confere("luta %d %s x %s: replay" % [s, m.fighters[0].data.id, m.fighters[1].data.id], tocou > 0 or tempo, "%.1f s" % (tocou / 60.0))
		else:
			confere("desligado nas configuracoes nao passa", tocou == 0)
	m.go_title()


## Um golpe da vitoria. Devolve se o replay comecou.
func nocaute(modo: int, prepara := Callable(), rounds := 1) -> bool:
	m.aj.valores.replay = true
	m.game_mode = modo
	m.sel = [0, 1]
	m.stage_idx = 0
	if modo == 6:
		m.torre = Torre.new(m)
		m.torre.andar = 5
	if modo == 6 and prepara.is_valid():
		prepara.call()
	m.start_match()
	while m.round_state != "fight":
		await process_frame
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	a.controller = Parado.new()
	b.controller = Parado.new()
	a.rounds_won = mini(rounds, m.alvo() - 1)
	a.position.x = -0.5
	b.position.x = 0.5
	b.hp = 1.0
	if modo != 6 and prepara.is_valid():
		prepara.call()
	await quadros(30)
	if m.round_state == "fight":
		a.start_move("heavy")
	for _i in 60 * 8:
		await process_frame
		if m.replay.tocando:
			return true
		if m.round_state in ["over", "intro"] or m.mode != "fight":
			return false
	return false


class Parado extends Comando:
	func get_input(_f, _g, _dt) -> Dictionary:
		return {}


func aperta(ev: InputEvent, solta := true) -> void:
	ev.pressed = true
	Input.parse_input_event(ev)
	await quadros(2)
	if solta:
		var e2 := ev.duplicate()
		e2.pressed = false
		Input.parse_input_event(e2)
		await quadros(2)


func _tecla(k: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	return e


func _botao(b: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func pulos() -> void:
	var rato := InputEventMouseButton.new()
	rato.button_index = MOUSE_BUTTON_LEFT
	for c in [["teclado", _tecla(KEY_J)], ["ESC", _tecla(KEY_ESCAPE)], ["controle", _botao(JOY_BUTTON_A)], ["START", _botao(JOY_BUTTON_START)], ["rato", rato]]:
		var tocou: bool = await nocaute(1)
		await quadros(5)
		await aperta(c[1].duplicate())
		confere("aperto logo no comeco nao pula (%s)" % c[0], tocou and m.replay.tocando)
		await quadros(40)
		await aperta(c[1])
		confere("%s pula e nao abre a pausa" % c[0], not m.replay.tocando and m.round_state == "over" and not m.paused and m.tela == null and Engine.time_scale == m.base_speed)
	while m.mode == "fight":
		await process_frame
	if m.mode == "pagina":  # a pagina de manhwa abre antes do resultado; fechar leva a ele
		m.go_results()
		await quadros(2)
	confere("depois do pulo vem o resultado", m.mode == "results" and m.tela is TelaResultado)


func quando() -> void:
	for c in [[0, true], [1, true], [2, true], [3, true], [4, false], [5, false], [6, true]]:
		if c[0] == 3:
			m.story_foes = [1]
			m.story_step = 0
		var tocou: bool = await nocaute(c[0])
		confere("modo %d: %s" % [c[0], "com replay" if c[1] else "sem replay"], tocou == c[1])
		m.trial = null
		m.replay.acaba()
	confere("torre fora dos guardioes: sem replay", not await nocaute(6, func(): m.torre.andar = 4))
	confere("round que nao decide: sem replay", not await nocaute(1, Callable(), 0))
	confere("fim por tempo: sem replay", not await nocaute(1, func():
		m.fighters[1].hp = 500.0
		m.timer = 0.01))
	confere("KO duplo: sem replay", not await nocaute(1, func():
		for f in m.fighters:
			f.hp = 1.0
			m.add_hazard({"owner": f, "node": null, "pos": f.opp.position + Vector3(0, 1, 0), "projectile": true, "dir": f.facing})))


## No torneio, o replay passa e o resultado volta para a chave.
func torneio() -> void:
	m.aj.valores.replay = true
	m.go_mode()
	m.torneio = Torneio.new(m, 1)
	m.sel = [0, 1]
	m.torneio.comeca()
	m.torneio.lutar()
	while m.round_state != "fight":
		await process_frame
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	a.controller = Parado.new()
	b.controller = Parado.new()
	a.rounds_won = 1
	a.position.x = -0.5
	b.position.x = 0.5
	b.hp = 1.0
	await quadros(30)
	a.start_move("heavy")
	var tocou := false
	for _i in 60 * 20:
		await process_frame
		tocou = tocou or m.replay.tocando
		if m.mode != "fight":
			break
	if m.mode == "pagina":  # a pagina de manhwa abre antes do resultado; fechar leva a ele
		m.go_results()
		await quadros(2)
	confere("torneio: replay e volta para a chave", tocou and m.mode == "chave" and m.torneio.luta == 1, str([tocou, m.mode, m.torneio.luta]))
	m.go_mode()


func pausa() -> void:
	await nocaute(1)
	await quadros(30)
	m._pad_caiu(0)  # lado 0 esta com o controlador parado: nao pausa
	m.go_pause()
	await quadros(3)
	confere("pausa no meio do replay encerra o replay", m.paused and not m.replay.tocando and m.tela is TelaPausa and Engine.time_scale == m.base_speed)
	m.reinicia_luta()
	await quadros(3)
	confere("recomecar depois disso", m.mode == "fight" and m.round_state == "intro" and m.fighters[0].visible)
	await nocaute(1)
	await quadros(30)
	m.sai_da_luta(true)
	await quadros(3)
	# "options": o menu pergunta o tipo do controle novo, o que os pulos fingiram ligar
	confere("sair no meio do replay", m.mode in ["mode", "options"] and not m.replay.tocando and m.fx.visible and Engine.time_scale == m.base_speed, str([m.mode, m.replay.tocando, m.fx.visible, Engine.time_scale]))
	await nocaute(1)
	await aperta(_tecla(KEY_ESCAPE))
	m.replay.acaba()
	await quadros(5)
	await aperta(_tecla(KEY_ESCAPE))
	confere("pausa funciona depois do replay", m.paused)
	m.sai_da_luta(true)
	await quadros(3)
	confere("nenhum no perdido", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 5, str(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
