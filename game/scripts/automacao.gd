class_name Automacao
extends RefCounted
## Testes automaticos e capturas pela linha de comando (--autofight, --historia, --torre, --video...).

var m: Jogo
var auto_t := 0.0
var auto_idx := 0
## Video de demonstracao: titulo, selecao e tres trechos de luta entre CPUs. Gravar com --write-movie.
var montage := false  # --novos semente
var duel_seed := -1  # --duelo a b arena semente: grava uma luta inteira entre dois lutadores
var VIDEO := [[0.0, "titulo"], [2.5, "selecao"], [6.0, 4, 15, 6], [20.0, 7, 0, 9], [34.0, 6, 3, 8], [48.0, 5, 7, 7], [62.0, 8, 6, 10]]
var tour: Array = []
var tour_log := {}
var am_t := 0.0
var am_mode := ""
var am_shot := false


const MODOS := ["--autofight", "--posetest", "--menus", "--showcase", "--historia", "--torre", "--fenda", "--equipe", "--torneio", "--treino", "--filme", "--video", "--desafios", "--contratos", "--alinhar"]


func _init(jogo: Jogo) -> void:
	m = jogo


# ------------------------------------------------------------------ linha de comando

## Texto depois de uma opcao (k: qual deles). Sem ela, ou com a linha cortada, vale o padrao.
static func texto(args: PackedStringArray, nome: String, padrao := "", k := 1) -> String:
	var i := args.find(nome)
	if i < 0:
		return padrao
	if i + k >= args.size() or args[i + k].begins_with("--"):
		push_warning("Falta um valor depois de %s" % nome)
		return padrao
	return args[i + k]


## Numero de 0 a total - 1 depois de uma opcao. Fora disso avisa e usa o mais proximo.
static func indice(args: PackedStringArray, nome: String, padrao: int, total: int, k := 1) -> int:
	var t := texto(args, nome, str(padrao), k)
	if not t.is_valid_int():
		push_warning("%s espera um numero, e veio '%s'" % [nome, t])
		return padrao
	var n := int(t)
	if n < 0 or n >= total:
		if n != padrao:
			push_warning("%s aceita de 0 a %d, e veio %d" % [nome, total - 1, n])
			return clampi(n, 0, total - 1)
	return n


## Le as opcoes que valem antes de o jogo montar as telas.
func le_opcoes(args: PackedStringArray) -> void:
	for a in args:
		if a in MODOS:
			m.auto_mode = a
	m.auto_shots = texto(args, "--shots")
	if "--speed" in args:
		var v := float(texto(args, "--speed", "1"))
		m.base_speed = clampf(v, 0.1, 32.0) if v > 0.0 else 1.0
		Engine.max_physics_steps_per_frame = 64
		Engine.physics_ticks_per_second = maxi(1, int(60 * m.base_speed))  # mantem o passo de 1/60 s: a luta acelerada e identica
	var n := Roster.LIST.size()
	if "--duelo" in args:
		m.auto_mode = "--video"
		duel_seed = maxi(0, int(texto(args, "--duelo", "0", 4)))
		VIDEO = [[0.0, "selecao"], [3.0, indice(args, "--duelo", 0, n), indice(args, "--duelo", 3, n, 2), indice(args, "--duelo", 0, Roster.STAGES.size(), 3)]]
	if "--novos" in args:  # montagem: selecao e luta de cada dupla nova
		m.auto_mode = "--video"
		duel_seed = maxi(0, int(texto(args, "--novos", "0")))
		montage = true
		VIDEO = [[0.0, "titulo"]]
		var at := 2.0
		for d in [[9, 13, 15], [11, 10, 13], [14, 12, 14]]:
			VIDEO.append([at, "selecao", d[0], d[1]])
			VIDEO.append([at + 2.4, d[0], d[1], d[2]])
			at += 27.0


## Comeca o que a linha de comando pediu; sem pedido, abre o titulo.
func comeca(args: PackedStringArray) -> void:
	match m.auto_mode:
		"--posetest": _pose_test()
		"--showcase": _showcase()
		"--autofight":
			m.game_mode = Modo.CPU_CPU
			var n := Roster.LIST.size()
			m.sel = [indice(args, "--sel", randi() % n, n), indice(args, "--sel", randi() % n, n, 2)]
			m.stage_idx = indice(args, "--stage", randi() % Roster.STAGES.size(), Roster.STAGES.size())
			m.start_match()
		"--historia", "--torre", "--fenda", "--equipe", "--torneio", "--treino", "--filme", "--desafios", "--contratos", "--alinhar": _auto_start(args)
		_: m.go_title()
	if "--roteiro" in args:
		var rt := Roteiro.new()
		rt.m = m
		m.add_child(rt)
		rt.roda(texto(args, "--roteiro"))


## Anota no registro do duelo gravado quem usou o que, e quando.
func usou(f: Fighter, o_que: String) -> void:
	if duel_seed >= 0:
		print("USOU %s %s %.1f" % [f.data.id, o_que, auto_t])


func _pose_test() -> void:
	m.mode = "posetest"
	m.load_stage(0)
	var states := ["idle", "light1", "light2", "light3", "heavy", "fwd", "low", "special", "block", "hit", "down", "win", "ult", "jump"]
	for fi in Roster.LIST.size():
		for si in states.size():
			var f := m.make_fighter(fi, 0)
			f.position = Vector3(-13.0 + si * 2.0, 0, -fi * 3.0)
			f.facing = 1
			f.dummy = true
			var s: String = states[si]
			f.set_meta("clip", s)
			m.title_fighters.append(f)
	m.cam.position = Vector3(0, 6, 11)
	m.cam.look_at(Vector3(0, 0.5, -4.5))
	m.cam.fov = 60


## Vitrine dos modelos: os quatro em guarda (angulo do jogo e de frente) e closes dos rostos.
func _showcase() -> void:
	m.mode = "showcase"
	m.load_stage(indice(OS.get_cmdline_user_args(), "--stage", 0, Roster.STAGES.size()))
	for fi in Roster.LIST.size():
		var f := m.make_fighter(fi, 0)
		f.position = Vector3(-6.4 + fi * 1.6, 0, 0)
		f.facing = 1
		f.dummy = true
		f.state = Estado.IDLE
		m.title_fighters.append(f)
	m.cam.fov = 36


func _showcase_step(delta: float) -> void:
	# 0: angulo do jogo  1: de frente  2..5: rosto de cada um
	var phase := clampi(int((auto_t - 1.0) / 0.6), 0, 7)
	for f in m.title_fighters:
		f.st_time += delta
		f.animate(delta)
	if phase == 0:
		m.cam.position = Vector3(0, 1.35, 8.6)
		m.cam.look_at(Vector3(0, 0.95, 0))
	elif phase == 1:
		m.cam.position = Vector3(0, 1.3, 8.4)
		m.cam.look_at(Vector3(0, 0.95, 0))
	elif phase <= 6:
		var f: Fighter = m.title_fighters[phase - 2]
		var head: Vector3 = f.model.head()
		m.cam.position = head + Vector3(0.1, 0, 1.6)
		m.cam.look_at(head)
	var shots := ["vitrine_jogo.png", "vitrine_frente.png", "rosto_0.png", "rosto_1.png", "rosto_2.png", "rosto_3.png", "rosto_4.png"]
	if auto_idx < shots.size() and auto_t >= 1.4 + auto_idx * 0.6:
		_save_shot(shots[auto_idx])
		auto_idx += 1
	elif auto_idx >= shots.size() and auto_t > 1.4 + shots.size() * 0.6 + 0.3:
		m.get_tree().quit()


func _auto_step(delta: float) -> void:
	auto_t += delta
	if m.auto_mode == "--showcase":
		_showcase_step(delta)
		return
	if m.auto_mode == "--posetest":
		for f in m.title_fighters:
			var c: String = f.get_meta("clip")
			f.model.show_frame(c, 1 if f.model.count(c, 1) > 0 else 0, 0)
			f.model.place(1, m.cam)
		m.cam.position = Vector3(0, 7, 12)
		m.cam.look_at(Vector3(0, 0.3, -4.5))
		if auto_t > 1.5 and auto_idx == 0:
			auto_idx = 1
			_save_shot("poses.png")
			m.cam.position = Vector3(-5, 1.6, 4.5)
			m.cam.look_at(Vector3(-5, 1.0, 0))
		elif auto_t > 2.0 and auto_idx == 1:
			auto_idx = 2
			m.get_tree().quit()
		return
	if m.auto_mode in ["--historia", "--torneio", "--treino", "--desafios", "--torre", "--fenda", "--equipe", "--contratos"]:
		_auto_modes(delta)
		return
	if m.auto_mode == "--video":
		_video_step()
		return
	if m.auto_mode == "--menus":
		var acts := ["s:m_titulo", "go_mode", "s:m_modo", "go_options", "s:m_opcoes", "go_help", "s:m_ajuda", "go_select", "s:m_selecao", "go_diff", "s:m_dificuldade", "sel_hist", "s:m_historia", "go_stage", "s:m_arena", "quit"]
		if auto_idx < acts.size() and auto_t >= 1.5 + auto_idx * 0.8:
			var act: String = acts[auto_idx]
			auto_idx += 1
			if act.begins_with("s:"):
				_save_shot(act.substr(2) + ".png")
			elif act == "go_select":
				m.game_mode = Modo.CPU
				var ar := OS.get_cmdline_user_args()
				var n := Roster.LIST.size()
				m.sel = [indice(ar, "--sel", 8, n), indice(ar, "--sel", 5, n, 2)]
				m.go_select()
			elif act == "sel_hist":
				m.game_mode = Modo.HISTORIA
				m.sel = [7, 0]
				m.go_select()
			elif act == "quit":
				m.get_tree().quit()
			else:
				m.call(act)
		return
	if m.auto_mode == "--autofight":
		var marks := [3.0, 7.0, 12.0, 18.0, 25.0, 33.0, 42.0]
		if auto_idx < marks.size() and auto_t >= marks[auto_idx]:
			_save_shot("luta_%d.png" % auto_idx)
			auto_idx += 1
		if m.fighters.size() == 2 and auto_idx >= 2:
			for f in m.fighters:
				if f.meter < 100.0 and auto_t > 15.0:
					f.meter = minf(100.0, f.meter + delta * 20.0)
		if auto_t > 50.0 or m.mode == "results" and auto_t > 5.0:
			_save_shot("fim.png")
			print("AUTOFIGHT FIM hp=", m.fighters[0].hp, " ", m.fighters[1].hp, " rounds=", m.fighters[0].rounds_won, "-", m.fighters[1].rounds_won)
			m.get_tree().quit()


func _video_step() -> void:
	if auto_idx < VIDEO.size() and auto_t >= VIDEO[auto_idx][0]:
		var v: Array = VIDEO[auto_idx]
		auto_idx += 1
		seed(40 + auto_idx if duel_seed < 0 else duel_seed)
		if v[1] is String:
			if v[1] == "selecao":
				m.game_mode = Modo.DOIS
				m.sel = [v[2], v[3]] if v.size() > 3 else [15, 7] if duel_seed < 0 else [VIDEO[1][1], VIDEO[1][2]]
				m.go_select()
			return
		m.game_mode = Modo.CPU_CPU
		m.sel = [v[1], v[2]]
		m.stage_idx = v[3]
		m.start_match()
		m.cam_target = Vector3.ZERO
		for f in m.fighters:
			f.meter = 60.0 if duel_seed < 0 else 90.0
	if montage:
		var seg := fmod(auto_t - 2.0, 27.0)
		if m.fighters.size() == 2 and m.mode == "fight" and seg > 14.0 and seg < 14.02:  # a segunda metade tambem merece supremas
			for f in m.fighters:
				f.meter = 100.0
		if auto_t >= 83.0:
			print("MONTAGEM semente=%d" % duel_seed)
			m.get_tree().quit()
	elif duel_seed >= 0:
		am_t = am_t + 1.0 / 60.0 if m.mode == "results" else 0.0
		if am_t > 3.5 or auto_t > 110.0:
			print("DUELO semente=%d tempo=%.0f vencedor=%s rounds=%d-%d" % [duel_seed, auto_t, m.match_winner.data.id if m.match_winner else "-", m.fighters[0].rounds_won if m.fighters.size() > 1 else 0, m.fighters[1].rounds_won if m.fighters.size() > 1 else 0])
			m.get_tree().quit()
	elif auto_t >= 76.0:
		m.get_tree().quit()


func _save_shot(n: String) -> void:
	if m.auto_shots == "":
		return
	await RenderingServer.frame_post_draw
	var img := m.get_viewport().get_texture().get_image()
	img.save_png(m.auto_shots.path_join(n))
	print("SHOT ", n)


func _auto_start(args: PackedStringArray) -> void:
	var n := Roster.LIST.size()
	var hero := indice(args, "--sel", 0, n)
	var foe := indice(args, "--rival", -1, n)
	var part := Vector2i(int(texto(args, "--parte", "0")), maxi(1, int(texto(args, "--parte", "1", 2))))
	match m.auto_mode:
		"--historia":
			m.game_mode = Modo.HISTORIA
			m.diff = 0
			m.sel = [hero, 0]
			m.start_story()
		"--torre":
			m.sel = [hero, 0]
			m.comeca_torre()
		"--fenda":  # oito fendas, uma data para cada
			m.sel = [hero, 0]
			m.comeca_fenda()
		"--equipe":  # um confronto inteiro: --sel e os dois seguintes contra tres sorteados
			m.game_mode = Modo.EQUIPE
			m.equipe = Equipe.new(m)
			m.equipe.times[0] = [hero, (hero + 1) % n, (hero + 2) % n]
			m.equipe.roupas[0] = [0, 0, 0]
			m.equipe.sorteia()
			m.stage_idx = Roster.HOME[hero]
			m.equipe.recomeca()
		"--contratos":  # os 24, com a CPU no lugar do jogador; --parte k n divide
			m.contrato = Contratos.new(m)
			for i in ContratosLista.LISTA.size():
				if i % part.y == part.x:
					tour.append(i)
			_contrato()
		"--treino":
			m.game_mode = Modo.TREINO
			m.sel = [hero, 1]
			m.start_match()
		"--desafios":
			m.game_mode = Modo.DESAFIOS
			m.sel = [hero, 3 if hero != 3 else 1]
			m.stage_idx = Roster.HOME[hero]
			m.start_match()
		"--filme":
			m.game_mode = Modo.CPU_CPU
			m.sel = [hero, 1 if hero != 1 else 2]
			m.stage_idx = Roster.HOME[hero]
			m.start_match()
			m.filme = Filme.new(m)
		"--alinhar":
			m.game_mode = Modo.CPU_CPU
			m.sel = [hero, foe if foe >= 0 else 1 if hero != 1 else 2]
			m.start_match()
			m.filme = Alinhar.new(m)
		"--torneio":
			m.game_mode = Modo.CPU_CPU
			var k := 0
			for i in Roster.LIST.size():
				for j in range(i + 1, Roster.LIST.size()):
					if k % part.y == part.x:
						for _r in 2:
							tour.append([i, j])
							tour.append([j, i])
					k += 1
			m.sel = tour[0]
			m.start_match()


func _contrato() -> void:
	if tour.is_empty():
		m.get_tree().quit()
		return
	var i: int = tour.pop_front()
	m.contrato.idx = i
	m.contrato.c = ContratosLista.LISTA[i]
	var c: Dictionary = m.contrato.c
	m.sel[0] = Contratos.lutador(c.h if c.h != "" else c.cpu)
	m.contrato.lutar()


func _auto_modes(delta: float) -> void:
	am_t += delta
	if m.mode != am_mode:
		am_mode = m.mode
		am_t = 0.0
		am_shot = false
	if m.auto_mode == "--desafios":
		if m.round_state != "fight":
			return
		if not m.trial.demo and m.trial.won_t < 0.0:
			if am_shot:
				print("DESAFIO %s %d %s: %s" % [m.fighters[0].data.id, m.trial.idx + 1, m.trial.lista[m.trial.idx].name, "ok" if m.trial.fails == 0 else "FALHA"])
				m.trial.fails = 0
				m.trial.idx += 1
				if m.trial.idx >= m.trial.lista.size():
					m.get_tree().quit()
					return
			am_shot = true
			m.trial.start_demo()
		if m.trial.idx == 3 and m.trial.best == 5 and auto_idx == 0:
			auto_idx = 1
			_save_shot("desafio_%s.png" % m.fighters[0].data.id)
		return
	if m.auto_mode == "--treino":
		var f: Fighter = m.fighters[0]
		if m.round_state != "fight":
			return
		m.dummy_mode = int(auto_t / 5.0) % 4
		if f.can_act():
			f.buffer = ["light", "heavy", "special", "ult"][int(auto_t) % 4]
			f.buffer_t = 0.2
		if not am_shot and auto_t > 7.0:
			am_shot = true
			_save_shot("treino.png")
		if auto_t > 24.0:
			print("TREINO OK hp=%d/%d combo=%d" % [f.opp.hp, f.opp.max_hp, m.train_hits])
			m.get_tree().quit()
		return
	match m.mode:
		"torre":
			if m.match_winner.pid != 0:
				print("TORRE %s parou no andar %d contra %s %s bencaos=%s dano=%d combo=%d" % [m.fighters[0].data.id, m.torre.andar, m.fighters[1].data.id, m.torre.afixo, m.torre.b[0], roundi(m.torre.dano), m.torre.combo])
				auto_idx += 1
				if auto_idx >= 3:
					m.get_tree().quit()
				else:
					m.comeca_torre()
			elif am_t > 0.1:
				m.torre.pega(m.torre.ofertas().pick_random())
				m.sobe_torre()
		"fenda":
			if m.fenda.acabou():
				print("FENDA %s %s pontos=%d rank=%s fechou=%s placar=%s" % [m.fighters[0].data.id, m.fenda.nomes() if m.fenda.etapa < Fenda.LUTAS else m.fenda.regra[1], m.fenda.total, Fenda.rank(m.fenda.total)[1], m.fenda.fechou, m.fenda.placar])
				auto_idx += 1
				if auto_idx >= 8:
					m.get_tree().quit()
				else:
					m.comeca_fenda()
					m.fenda = Fenda.new(m, "2027-01-%02d" % (auto_idx + 1))
			elif am_t > 0.1:
				m.fenda.lutar()
		"dialog":
			if am_t > 1.2 * m.base_speed and not am_shot:
				am_shot = true
				_save_shot("hist_%d_%d.png" % [m.sel[0], m.story_step])
			if am_t > 1.8 * m.base_speed:
				m.start_match()
		"results":
			if m.contrato:
				var k: Contratos = m.contrato
				var l: Array = (k.c.base + [k.c.extra, k.c.dificil]).map(func(q: Array) -> String: return "%s=%d(%s%d)" % [q[0], k.medida(q[0]), q[1], q[2]])
				print("CONTRATO %s %s %s x %s: %s estrelas=%d vida=%d tempo=%d combo=%d  %s" % [k.c.id, k.c.nome, m.fighters[0].data.id, "+".join(k.c.r), "cumpriu" if k.ganhou > 0 else "FALHOU", k.ganhou, k.medida("vida"), k.medida("tempo"), k.medida("combo"), " ".join(l)])
				_contrato()
			elif m.equipe:
				var e: Equipe = m.equipe
				print("EQUIPE %s x %s -> venceu %d, restaram %d, lutas=%d empates=%d derrubou=%s ajudas=%s" % [e.nomes(0), e.nomes(1), e.vencedor + 1, e.resta(e.vencedor), e.lutas, e.empates, e.derrubou, e.ajudas])
				m.get_tree().quit()
			elif m.auto_mode == "--torneio":
				print("LUTA %s x %s -> %s (%d-%d)" % [m.fighters[0].data.id, m.fighters[1].data.id, m.match_winner.data.id, m.fighters[0].rounds_won, m.fighters[1].rounds_won])
				print("REGRAS perdidas=%d agarroes=%d rupturas=%d subidas=%d paredes=%d contras=%d despertares=%d" % [m.perfects, m.throws, m.bursts, m.chases, m.walls, m.contras, m.despertares])
				m.contras = 0
				m.despertares = 0
				m.bursts = 0
				m.chases = 0
				m.walls = 0
				m.perfects = 0
				m.throws = 0
				tour.pop_front()
				if tour.is_empty():
					m.get_tree().quit()
				else:
					m.sel = tour[0]
					m.start_match()
			elif am_t > 0.5:
				print("CAPITULO %d contra %s: %s" % [m.story_step + 1, m.fighters[1].data.id, "venceu" if m.match_winner.pid == 0 else "perdeu"])
				m._story_continue()
		"ending":
			if am_t > 1.5 * m.base_speed and not am_shot:
				am_shot = true
				_save_shot("final_%d%s.png" % [m.sel[0], "_verdadeiro" if m.historia.vistos.has(Roster.LIST[m.sel[0]].id) else ""])
			if am_t > 2.2 * m.base_speed:
				if m.historia.falta:
					print("FINAL VERDADEIRO ", Roster.LIST[m.sel[0]].id)
					m.historia.sai_do_final()
					am_t = 0.0
					am_shot = false
					return
				print("HISTORIA COMPLETA ", Roster.LIST[m.sel[0]].id)
				m.get_tree().quit()
