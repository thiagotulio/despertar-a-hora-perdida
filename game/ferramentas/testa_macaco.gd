extends SceneTree
## Teste do macaco: joga o jogo inteiro ao acaso (teclado, dois controles, mouse) pelo caminho real de entrada.
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . -s res://ferramentas/testa_macaco.gd -- --perfil teste_x [--semente n] [--gestos n] [--segundos n] [--rastro]
## A semente repete os gestos e os sorteios do jogo (o relogio real ainda pesa um pouco: travas e repeticao de menu).
## Empurroes: no menu o mouse clica no item menos visitado, e a luta acaba cedo (vida zerada) para o macaco sair dela.

const TECLAS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_BACKSPACE, KEY_Q, KEY_E,
	KEY_J, KEY_K, KEY_L, KEY_O, KEY_I, KEY_U, KEY_P, KEY_KP_0, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_8, KEY_COMMA, KEY_PERIOD, KEY_SLASH,
	KEY_F1, KEY_TAB, KEY_Z]
const ANDAM := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const BOTOES := [0, 0, 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 11, 12, 13, 14, 5, 15, 20]


## Erros de script e do motor, apanhados na hora em que acontecem.
class Ouvido extends Logger:
	var erros: Array = []
	func _log_error(funcao: String, arquivo: String, linha: int, codigo: String, razao: String, _n: bool, tipo: int, pilhas: Array) -> void:
		if tipo == ERROR_TYPE_WARNING:
			return
		var p := ""
		for b in pilhas:
			p += b.format()
		erros.append("%s %s (%s:%d %s) %s" % [codigo, razao, arquivo, linha, funcao, p.replace("\n", " | ")])
	func _log_message(_t: String, _e: bool) -> void:
		pass


var m
var r := RandomNumberGenerator.new()
var ouvido := Ouvido.new()
var falhas := 0
var visitas := {}
var gesto := 0
var semente := 1
var tela_ant := ""
var parada := 0          # gestos seguidos na mesma tela
var luta_q := 0          # quadros da luta atual
var fim_q := 300         # quando a luta atual leva o empurrao
var ruim := {}           # invariante -> quadros seguidos
var ja := {}             # falhas ja contadas
var no_titulo: Array = []  # [nos, orfaos, ligacoes de mudou_aparelho] a cada volta ao titulo
var nos_antes := {}
var rastro := false
var ultimos: Array = []  # ultimos gestos, para mostrar na falha


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var op := func(n: String, p: int) -> int: return int(a[a.find(n) + 1]) if n in a else p
	semente = op.call("--semente", 1)
	var total: int = op.call("--gestos", 1500)
	var segundos: int = op.call("--segundos", 45)
	rastro = "--rastro" in a
	if not "--perfil" in a or DisplayServer.get_name() != "headless":
		print("FALHA  o macaco so roda sem janela e com --perfil de teste")
		quit(1)
		return
	var nome: String = a[a.find("--perfil") + 1]
	for s in ["progresso.cfg", "ajustes.cfg", "treino.cfg"]:  # perfil limpo: a semente repete
		DirAccess.remove_absolute("user://teste_%s_%s" % [nome.validate_filename(), s])
	OS.add_logger(ouvido)
	print("MACACO semente=%d gestos=%d" % [semente, total])
	r.seed = semente
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	seed(semente)
	m.base_speed = 4.0
	Engine.time_scale = 4.0
	await quadros(20)
	await volta_ao_titulo()
	await provas()
	var t0 := Time.get_ticks_msec()
	while gesto < total and Time.get_ticks_msec() - t0 < segundos * 1000:
		gesto += 1
		await um_gesto()
		parada += 1
		if parada > 600 or gesto % 1500 == 0:
			await volta_ao_titulo()
	await volta_ao_titulo()
	recursos()
	saves()
	var l := visitas.keys()
	l.sort()
	print("VISITAS %s" % " ".join(l.map(func(k: String) -> String: return "%s=%d" % [k, visitas[k]])))
	print("GESTOS %d  %.1f s  nos no titulo %s" % [gesto, (Time.get_ticks_msec() - t0) / 1000.0, str(no_titulo.map(func(x: Array) -> int: return x[0]))])
	if falhas == 0:
		print("ok    sem erro de script, tela sem saida, estado torto, sobra de nos ou save estragado")
	OS.remove_logger(ouvido)
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


func falha(chave: String, info := "") -> void:
	if ja.has(chave):
		return
	ja[chave] = true
	falhas += 1
	print("FALHA  %s  [semente=%d gesto=%d tela=%s] %s\n       ultimos: %s" % [chave, semente, gesto, tela_ant, info, " ".join(ultimos)])


func nome_tela() -> String:
	var t = m.tela
	if t == null:
		return "luta.%d" % m.game_mode if m.mode == "fight" else m.mode
	var n := str(t.get_script().get_global_name())
	if n == "":
		n = "PaginaFinal"
	if (t is TelaMenu or t is TelaPausa) and t.perg:
		n += ".pergunta"
	return n


func quadros(n: int) -> void:
	for i in n:
		await process_frame
		confere_quadro()


## Vale em todo quadro.
func confere_quadro() -> void:
	# "SAIR DO JOGO?" fecharia o teste: o macaco ve a pergunta e ela some antes da resposta
	if m.tela is TelaMenu and m.tela.perg:
		visitas["TelaMenu.pergunta"] = visitas.get("TelaMenu.pergunta", 0) + 1
		m.tela.perg.fecha()
		m.tela.perg = null
	var n := nome_tela()
	if n != tela_ant:
		tela_ant = n
		parada = 0
		visitas[n] = visitas.get(n, 0) + 1
		if rastro:
			print("  g%d %s modo=%s" % [gesto, n, m.mode])
	while not ouvido.erros.is_empty():
		var e: String = ouvido.erros.pop_front()
		falha("erro: " + e.left(160), e)
	var fora: bool = m.mode != "fight"
	sinal("Engine.time_scale %.2f fora da luta" % Engine.time_scale, "tempo", fora and not is_equal_approx(Engine.time_scale, m.base_speed))
	sinal("golpes soltos fora da luta", "soltos", fora and m.mode in ["title", "select"] and (not m.hazards.is_empty() or not get_nodes_in_group("relogio").is_empty()))
	sinal("pausa presa sem tela", "presa", m.paused and m.tela == null)
	sinal("pausa fora da luta (%s)" % m.mode, "pausa_fora", m.paused and fora)
	sinal("modo %s sem tela visivel" % m.mode, "sem_tela",
		m.tela == null and not m.mode in ["fight", "stage", "dialog", "ending"] or m.tela == null and m.mode != "fight" and m.menu_ui.get_child_count() == 0
		or m.tela != null and (not is_instance_valid(m.tela.raiz) or m.tela.raiz.get_child_count() == 0))
	sinal("hud escondido na luta sem pausa", "hud", m.mode == "fight" and m.tela == null and not m.paused and m.fighters.size() == 2 and not m.replay.tocando and not m.hud.visible)


func sinal(texto: String, chave: String, torto: bool) -> void:
	ruim[chave] = ruim.get(chave, 0) + 1 if torto else 0
	if ruim[chave] == 8:
		falha(texto)


# ------------------------------------------------------------ entradas, sempre por Input

func manda(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func tecla(k: int, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	manda(ev)


func botao(d: int, b: int, on: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = d
	ev.button_index = b
	ev.pressed = on
	ev.pressure = 1.0 if on else 0.0
	manda(ev)


func eixo(d: int, a: int, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = d
	ev.axis = a
	ev.axis_value = v
	manda(ev)


func rato(pos: Vector2, bt: int) -> void:
	var q: Vector2 = root.get_final_transform() * pos
	var mv := InputEventMouseMotion.new()
	mv.position = q
	mv.global_position = q
	mv.relative = Vector2(3, 0)
	manda(mv)
	if bt > 0:
		for on in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.position = q
			ev.global_position = q
			ev.button_index = bt
			ev.pressed = on
			manda(ev)


func um(l: Array) -> Variant:
	return l[r.randi() % l.size()]


func anota(t: String) -> void:
	ultimos.append(t)
	if ultimos.size() > 12:
		ultimos.pop_front()


func aperta_tecla(k: int, n := 2) -> void:
	anota(OS.get_keycode_string(k))
	tecla(k, true)
	await quadros(n)
	tecla(k, false)
	await quadros(1)


## Controles que o mouse alcanca na tela atual.
func alvos(no: Node, l: Array) -> Array:
	if no is Control and no.visible:
		if no.mouse_filter == Control.MOUSE_FILTER_STOP and no.size.x > 1.0:
			l.append(no)
		for c in no.get_children():
			alvos(c, l)
	return l


# ------------------------------------------------------------ o macaco

func empurra_luta() -> void:
	if m.mode != "fight" or m.paused or m.tela != null or m.fighters.size() < 2 or m.round_state != "fight":
		return
	luta_q += 1
	if luta_q > fim_q:
		luta_q = 0
		fim_q = r.randi_range(8, 60)
		var x := r.randf()
		if x < 0.08:
			m.timer = 0.01
		elif x < 0.14:
			for f in m.fighters:
				f.hp = 0.0
		else:  # quase sempre cai o rival: e assim que se chega as telas de fim
			m.fighters[1 if x < 0.85 or m.game_mode == Modo.HISTORIA else 0].hp = 0.0


## No menu principal, clica no item menos visitado (o mouse primeiro aponta, depois clica).
func empurra_menu() -> void:
	var menor := 0
	var peso := 1 << 30
	for i in TelaMenu.ITENS.size() - 1:  # sem o SAIR
		var v: int = visitas.get("menu.%d" % i, 0) * 4 + r.randi() % 4
		if v < peso:
			peso = v
			menor = i
	visitas["menu.%d" % menor] = visitas.get("menu.%d" % menor, 0) + 1
	anota("menu:%d" % menor)
	var b: Control = m.tela.bts[menor]
	rato(b.get_global_transform() * (b.size * 0.4), MOUSE_BUTTON_LEFT)
	await quadros(3)


func um_gesto() -> void:
	empurra_luta()
	var lutando: bool = m.mode == "fight" and m.tela == null and not m.paused
	var x := r.randf()
	if m.tela is TelaMenu and m.tela.perg == null and x < 0.25:
		await empurra_menu()
		return
	if m.mode == "dialog" and x > 0.9:  # pula capitulos: assim se chega ao final da historia
		m.story_step = m.story_foes.size() - 1
	if lutando and m.game_mode == Modo.TUTORIAL and x < 0.1:  # ENTER pula a licao: assim se chega ao fim
		await aperta_tecla(KEY_ENTER)
	elif x < 0.012:  # liga e desliga um controle
		var d := r.randi() % 3
		var on := r.randf() < 0.6
		if on and r.randf() < 0.1:
			m.ctl.estranhos[d] = true
		anota("joy%d:%s" % [d, on])
		Input.emit_signal("joy_connection_changed", d, on)
		await quadros(2)
	elif x < 0.016:
		anota("perde_foco")
		m.ctl.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await quadros(1)
	elif lutando and x < 0.022:  # pausa
		if r.randf() < 0.5:
			await aperta_tecla(KEY_ESCAPE)
		else:
			var d := r.randi() % 2
			anota("pad%d:START" % d)
			botao(d, JOY_BUTTON_START, true)
			await quadros(2)
			botao(d, JOY_BUTTON_START, false)
	elif x < 0.40:  # teclado, as vezes duas juntas ou segurando
		var k: int = um(TECLAS)
		if not lutando and r.randf() < 0.6:
			k = um(ANDAM + [KEY_ENTER, KEY_ENTER, KEY_ENTER, KEY_J, KEY_ESCAPE, KEY_ENTER, KEY_Q, KEY_E])
		if lutando and k == KEY_ESCAPE and r.randf() < 0.9:
			k = KEY_J
		var k2: int = um(TECLAS) if r.randf() < 0.1 else 0
		if k2:
			tecla(k2, true)
		await aperta_tecla(k, 40 if r.randf() < 0.02 else r.randi_range(1, 4))
		if k2:
			tecla(k2, false)
	elif x < 0.62:  # botao do controle
		var d := r.randi() % 2
		var b: int = um(BOTOES)
		if lutando and b == JOY_BUTTON_START and r.randf() < 0.9:
			b = JOY_BUTTON_X
		anota("pad%d:%d" % [d, b])
		botao(d, b, true)
		await quadros(30 if r.randf() < 0.02 else r.randi_range(1, 4))
		botao(d, b, false)
		await quadros(1)
	elif x < 0.74:  # analogico e gatilhos
		var d := r.randi() % 2
		var e: int = um([0, 0, 1, 1, 2, 3, 4, 5])
		var v: float = um([-1.0, 1.0, 1.0, -0.6, 0.6, 0.2])
		if e >= 4:
			v = absf(v)
		anota("pad%d:eixo%d=%.1f" % [d, e, v])
		eixo(d, e, v)
		if r.randf() < 0.3:
			eixo(d, 1 - e if e < 2 else 0, um([-1.0, 1.0]))
		await quadros(r.randi_range(2, 8))
		if r.randf() < 0.97:  # as vezes fica torto ate o proximo gesto no mesmo eixo
			for k in 6:
				eixo(d, k, 0.0)
		await quadros(1)
	else:  # mouse
		var l := alvos(m.tela_ui, []) if m.tela else []
		var p := Vector2(r.randf() * 1600.0, r.randf() * 900.0)
		if not l.is_empty() and r.randf() < 0.75:
			var c: Control = um(l)
			p = c.get_global_transform() * (c.size * Vector2(r.randf_range(0.1, 0.9), r.randf_range(0.2, 0.8)))
		var bt: int = um([0, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN])
		anota("rato%d(%d,%d)" % [bt, p.x, p.y])
		rato(p, bt)
		await quadros(r.randi_range(1, 3))


## Sai de onde estiver so com o teclado. Se nao chega ao titulo, a tela nao tem saida.
func volta_ao_titulo() -> void:
	for d in 3:
		for k in 6:
			eixo(d, k, 0.0)
		for b in 21:
			botao(d, b, false)
	for k in TECLAS:
		tecla(k, false)
	var t0 := Time.get_ticks_msec()
	var n := 0
	var passos: Array = []
	while not m.tela is TelaTitulo:
		n += 1
		if n > 120 and Time.get_ticks_msec() - t0 > 4000 or Time.get_ticks_msec() - t0 > 9000:
			falha("tela sem saida: %s (modo %s, round %s)" % [nome_tela(), m.mode, m.round_state], "n=%d %d ms %s" % [n, Time.get_ticks_msec() - t0, " ".join(passos)])
			m.go_title()
			break
		var t = m.tela
		passos.append("%s/%s/%s/q%d" % [nome_tela(), t.get("idx") if t else "-", m.round_state, Engine.get_process_frames()])
		if passos.size() > 14:
			passos.pop_front()
		if n == 60:  # o teclado sozinho nao tira o P1 da equipe: como na vida, desliga os controles
			for d in 3:
				Input.emit_signal("joy_connection_changed", d, false)
		var k := KEY_ESCAPE
		if t is TelaPausa:
			if t.perg:
				k = KEY_ENTER if t.perg.idx == 1 else KEY_RIGHT
			else:
				k = KEY_ENTER if t.idx == t.opts.size() - 1 else KEY_UP
		elif n % 5 == 4:
			k = um([KEY_ENTER, KEY_ENTER, KEY_DOWN, KEY_UP])
		if t is TelaMenu and k == KEY_ENTER:
			k = KEY_ESCAPE
		await aperta_tecla(k)
		await quadros(3)
	await quadros(30)
	parada = 0
	recursos()


## Provas curtas dos defeitos que o macaco ja achou.
func provas() -> void:
	m.go_mode()
	await quadros(40)
	await aperta_tecla(KEY_ESCAPE)
	await quadros(3)
	confere("ESC no menu principal volta a capa", m.tela is TelaTitulo)
	m.escolhe_modo(Modo.TUTORIAL)
	await quadros(200)
	m.fighters[1].hp = 0.0
	await quadros(6)
	m.aula.idx = Tutorial.LIST.size() - 1
	m.aula.won_t = -1.0
	m.aula.pula()
	await quadros(240)
	confere("tutorial que acaba num K.O. nao deixa o menu em camera lenta", m.tela is TelaTutorialFim and is_equal_approx(Engine.time_scale, m.base_speed))
	await volta_ao_titulo()

	m.escolhe_modo(Modo.EQUIPE)
	m.equipe = Equipe.new(m, 2)
	m.go_select()
	await quadros(3)
	await aperta_tecla(KEY_COMMA)  # o P2 poe um na equipe, e so o teclado esta ligado
	await quadros(3)
	for i in 2:
		await aperta_tecla(KEY_ESCAPE)
		await quadros(40)
	confere("dois no teclado: ESC sai da montagem mesmo com o P2 ja com alguem", m.tela is TelaEquipe)
	await volta_ao_titulo()

	# CPU: golpe novo no mesmo instante do anterior ainda nao tem contagem de vicio
	m.game_mode = Modo.CPU
	m.sel = [0, 3]
	m.start_match()
	var rival: Fighter = m.fighters[0]
	rival.state = Estado.ATTACK
	rival.move_name = "special"
	rival.move = rival.moves.special
	var cpu := FighterAI.new(1.0)
	cpu.vicio_visto = cpu.relogio - rival.st_time
	confere("CPU aguenta golpe sem contagem de vicio", cpu._antecipa(rival, 1.0) == false)
	await volta_ao_titulo()


func confere(nome: String, ok: bool) -> void:
	if not ok:
		falhas += 1
	print("%s  %s" % ["ok   " if ok else "FALHA", nome])


func recursos() -> void:
	if not m.tela is TelaTitulo:
		return
	var x := [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		m.ctl.mudou_aparelho.get_connections().size()]
	no_titulo.append(x)
	var p: Array = no_titulo[0]
	if no_titulo.size() == 1:
		nos_antes = contagem()
	if x[0] > p[0] + 40:
		falha("nos sobrando no titulo", "no comeco %s, agora %s: %s" % [p, x, sobras()])
	if x[1] > p[1] + 40:
		falha("nos orfaos crescendo", "no comeco %s, agora %s" % [p, x])
	if x[2] > p[2] + 4:
		falha("ligacoes de mudou_aparelho acumulando", "no comeco %s, agora %s" % [p, x])


## Quantos nos de cada tipo, pela cadeia de pais: a diferenca diz o que sobrou.
func contagem() -> Dictionary:
	var t := {}
	for no in root.find_children("*", "", true, false):
		var pai: Node = no.get_parent()
		var k := "%s>%s" % [_tipo(pai), _tipo(no)]
		t[k] = t.get(k, 0) + 1
	return t


func _tipo(no: Node) -> String:
	var s: Script = no.get_script()
	return s.resource_path.get_file() if s else no.get_class()


func sobras() -> String:
	var t := ""
	var agora := contagem()
	for k in agora:
		if agora[k] > nos_antes.get(k, 0) + 2:
			t += "%s +%d, " % [k, agora[k] - nos_antes.get(k, 0)]
	for no in root.find_children("*", "MeshInstance3D", true, false):
		if no.get_parent().get_script() == null and t.length() < 3000:
			t += "%s(%s) " % [no.get_path(), no.mesh.get_class() if no.mesh else "-"]
	return t


func saves() -> void:
	m._save_progress()
	m.aj.salva()
	for s in ["progresso.cfg", "ajustes.cfg", "treino.cfg"]:
		var c := "user://%s%s" % [m.perfil, s]
		if FileAccess.file_exists(c) and ConfigFile.new().load(c) != OK or FileAccess.file_exists(c + ".estragado"):
			falha("save que nao abre: " + s)
	m._load_progress()
	m.aj.carrega()
	while not ouvido.erros.is_empty():
		var e: String = ouvido.erros.pop_front()
		falha("erro ao reabrir o save: " + e.left(160), e)
