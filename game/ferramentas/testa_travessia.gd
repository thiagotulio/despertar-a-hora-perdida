extends "res://ferramentas/testa_mistura.gd"
## Travessia (scripts/travessia.gd): quando racha, o que sobra de cada lado e as saidas no meio. Sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_travessia.gd -- --perfil teste_x [--so nome]

const FASES := [0.2, 0.8, 1.15]  # rachando, caindo e logo depois do chao


## So as provas daqui (as herdadas ja rodam nos outros grupos).
func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	var a := OS.get_cmdline_user_args()
	for nome in ["t_caminho", "t_quando_nao", "t_modos", "t_dano", "t_mortes", "t_relogio", "t_pausa_e_saidas", "t_rounds_e_revanche",
			"t_replay", "t_equipe", "t_comandos", "t_efeitos", "t_acaso"]:
		if not "--so" in a or nome == "t_" + a[a.find("--so") + 1]:
			await call(nome)
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


## Luta comum com o lado 2 ferido e perto da parede.
func pronta(modo := 0, vida := 0.4, p := 3, q := 1) -> Array:
	var l := luta(p, q, 1.0, modo)
	arruma(vida)
	return l


func arruma(vida := 0.4) -> void:
	m.round_state = "fight"
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	for f in m.fighters:
		f.controller = Mao.new()
		f.set_state(Estado.IDLE)
	a.position.x = 9.6
	b.position.x = 10.6
	b.hp = b.max_hp * vida


## Um golpe de verdade, pelas regras, que lanca para a direita.
func bate(golpe := "air3") -> void:
	var a: Fighter = m.fighters[0]
	a.move_name = golpe
	var mv: Dictionary = a.moves[golpe].duplicate()
	mv.merge({"kb": 20.0, "launch": 5.0, "wall": true, "dmg": 1.0, "hits": 1}, true)
	for k in ["last_kb", "last_launch", "last_dmg"]:
		mv.erase(k)
	a.contact = m.fighters[1].position
	m.apply_hit(a, m.fighters[1], mv, true, 1)


## Anda ate rachar. Devolve se rachou.
func racha(golpe := "air3", passos := 60) -> bool:
	bate(golpe)
	for i in passos:
		passa()
		if m.travessia.ativa:
			return true
	return false


func ate(t: float) -> void:
	while m.travessia.ativa and m.travessia.t < t:
		passa()


func acaba() -> int:
	var n := 0
	while m.travessia.ativa and n < 600:
		passa()
		n += 1
	return n


func arenas() -> int:
	return m.world.get_children().filter(func(n): return n is Arena and not n.is_queued_for_deletion()).size()


# ------------------------------------------------------------ provas

func t_caminho() -> void:
	var l := pronta()
	var a: Fighter = l[0]
	var b: Fighter = l[1]
	m.music_name = "marca"
	m.add_hazard({"owner": a, "node": Node3D.new(), "pos": Vector3(-8, 1, 0), "life": 9.0, "projectile": true})
	var antes: Arena = m.stage_root
	confere("golpe de peso na parede, com menos de metade da vida: racha", racha())
	confere("os dois param", a.vel == Vector3.ZERO and b.vel == Vector3.ZERO and m.stage_root == antes)
	var tempo: float = m.timer
	var vida := b.hp
	var va := a.hp
	var mana := [a.meter, b.meter]
	var dura := acaba() * DT
	confere("dura ate 1,6 s", dura > 0.8 and dura <= 1.6, "%.2f s" % dura)
	confere("outra arena, uma so, com luz e ambiente dela", m.stage_root != antes and arenas() == 1 and m.travessia.atual != m.stage_idx \
			and m.sprite_light == Arena.info(Roster.STAGES[m.travessia.atual].id).sprite and m.env_node.environment == m.stage_root.env and m.stage_root.viva.m == m \
			and b.model.mat.get_shader_parameter("rim_color") == m.sprite_light[1])
	confere("golpes soltos somem", m.hazards.is_empty())
	confere("no centro e no chao, um de cada lado", absf(a.position.x + b.position.x) < 0.01 and absf(a.position.x - b.position.x) < 4.0 and a.position.y == 0.0 and b.position.y == 0.0 and a.position.x < b.position.x)
	confere("um de frente para o outro", a.facing == 1 and b.facing == -1)
	confere("relogio, mana e vida de quem bateu ficam como estavam", m.timer == tempo and a.hp == va and mana == [a.meter, b.meter])
	confere("dano fixo e pequeno", is_equal_approx(vida - b.hp, Travessia.DANO), str(vida - b.hp))
	confere("a musica nao muda", m.music_name == "marca")
	confere("quem apanhou esta no chao, o outro livre", b.state == Estado.DOWN and a.state == Estado.IDLE, "%s %s" % [a.state, b.state])
	passa(90)
	confere("e levanta normalmente", b.state in [Estado.IDLE, Estado.WALK, Estado.BLOCK] and b.combo_taken == 0, b.state)
	await process_frame
	confere("nada sobra da travessia", m.travessia.get_child_count() == 0 and m.travessia.vidro == null)
	arruma(0.3)
	confere("uma vez por luta", not racha() and m.travessia.usada)


func t_quando_nao() -> void:
	pronta(0, 0.7)
	confere("vida alta: nao racha", not racha())
	for g in ["light1", "light3", "air", "throw"]:
		pronta()
		confere("golpe fraco ou agarrao (%s): nao racha" % g, not racha(g))
	for g in ["heavy", "fwd", "back", "special", "ult"]:
		pronta()
		confere("golpe de peso (%s): racha" % g, racha(g))
	m.aj.valores.travessia = false
	pronta()
	confere("desligada nas configuracoes: nao racha", not racha())
	m.aj.valores.erase("travessia")
	confere("ligada por padrao", m.aj.v("travessia"))
	pronta()
	m.fighters[1].position.x = 0.0  # longe do limite, e o outro junto
	m.fighters[0].position.x = -1.0
	confere("no meio da arena: nao racha", not racha())
	await process_frame


func t_modos() -> void:
	for modo in ORDEM:
		_entra_em(modo)
		var quer: bool = modo in Travessia.MODOS
		arruma()
		confere("modo %d: %s" % [modo, "racha" if quer else "nunca racha"], racha() == quer)
		acaba()
		await process_frame
	m.game_mode = Modo.TORRE
	m.sel[1] = Roster.BOSS
	confere("a chefe na Torre: nunca", not m.travessia.vale())
	m.go_mode()


func t_dano() -> void:
	var l := pronta(0, 0.01)
	l[1].hp = 6.0
	l[0].hp = 3.0
	racha()
	acaba()
	confere("nao mata", l[1].hp >= 1.0 and m.round_state == "fight", str(l[1].hp))
	for folga in [0.0, 0.004, 0.02]:
		l = pronta(0, 0.4)
		racha()
		l[0].hp = l[0].max_hp * (l[1].hp / l[1].max_hp - folga)
		acaba()
		var r0: float = l[0].hp / l[0].max_hp
		var r1: float = l[1].hp / l[1].max_hp
		confere("nao passa para tras quem estava na frente (folga %.3f)" % folga, r1 >= r0 - 0.00001, "%.4f %.4f" % [r0, r1])
	await process_frame


## Alguem sem vida no mesmo passo da batida: o nocaute manda.
func t_mortes() -> void:
	for caso in ["quem bateu na parede", "quem deu o golpe", "os dois"]:
		var l := pronta()
		bate()
		for i in 60:
			if l[1].position.x > 11.6:
				break
			passa()
		if caso != "quem deu o golpe":
			l[1].hp = 0.0
		if caso != "quem bateu na parede":
			l[0].hp = 0.0
		var rachou := false
		for i in 20:
			passa()
			rachou = rachou or m.travessia.ativa
		confere("sem vida por dano que ja corria (%s): nocaute, sem travessia" % caso, not rachou and m.round_state == "ko")
		confere("  placar certo (%s)" % caso, [l[0].rounds_won, l[1].rounds_won] == {"quem bateu na parede": [1, 0], "quem deu o golpe": [0, 1], "os dois": [0, 0]}[caso])
		Engine.time_scale = 1.0
		await process_frame
	# marcado neste passo, morto antes do fim dele
	var l2 := pronta()
	racha("light1")
	l2[1].set_state(Estado.LAUNCHED)
	m.travessia.peso[1] = true
	m.travessia.encosta(l2[1])
	l2[1].hp = 0.0
	m.travessia.depois()
	confere("marcado e morto no mesmo passo: nao racha", not m.travessia.ativa)


func t_relogio() -> void:
	var l := pronta()
	racha()
	m.timer = 0.02
	acaba()
	confere("o relogio nao corre na travessia", m.round_state == "fight" and m.timer > 0.0)
	passa(3)
	confere("e o tempo acaba depois dela, com o vencedor certo", m.round_state == "ko" and l[0].rounds_won == 1 and l[1].rounds_won == 0)
	pronta()
	bate()
	m.timer = 0.01
	var rachou := false
	for i in 60:
		passa()
		rachou = rachou or m.travessia.ativa
	confere("tempo esgotado antes da parede: nao racha", not rachou)
	await process_frame


func t_pausa_e_saidas() -> void:
	for t in FASES:
		pronta()
		racha()
		ate(t)
		m.go_pause()
		var antes: float = m.travessia.t
		passa(120)
		confere("pausa em %.2f: tudo espera" % t, m.travessia.t == antes and m.travessia.ativa)
		m.despausa()
		acaba()
		passa(100)
		confere("  e segue ao voltar", m.fighters[1].state in [Estado.IDLE, Estado.WALK, Estado.BLOCK] and arenas() == 1)
		for como in ["revanche", "menu", "selecao", "cpu x cpu"]:
			pronta(Modo.CPU_CPU if como == "cpu x cpu" else 0)
			racha()
			ate(t)
			m.go_pause()
			match como:
				"revanche": m.reinicia_luta()
				"menu": m.sai_da_luta(true)
				_: m.sai_da_luta(false)
			await process_frame
			await process_frame
			var v: Travessia = m.travessia
			confere("  sair em %.2f (%s): nada fica" % [t, como], not v.ativa and v.get_child_count() == 0 and v.vidro == null and arenas() == 1 and _limpo() == "" and m.hitstop <= 0.0, _limpo())
			if como == "revanche":
				confere("  a revanche volta para a arena escolhida e pode rachar de novo", v.atual == m.stage_idx and not v.usada)
			luta(2, 4)
			passa(30)
			confere("  e a luta seguinte anda", m.fighters[0].position.y == 0.0 and not v.usada and v.atual == m.stage_idx)


func t_rounds_e_revanche() -> void:
	var l := pronta()
	racha()
	acaba()
	var nova: Arena = m.stage_root
	l[1].hp = 1.0
	passa(100)
	l[1].hp = 0.0
	passa()
	confere("nocaute depois da travessia", m.round_state == "ko")
	for i in 400:
		passa()
		if m.round_num == 2:
			break
	confere("o round seguinte fica na arena nova", m.round_num == 2 and m.stage_root == nova and arenas() == 1)
	arruma()
	confere("e nela nao racha de novo", not racha())
	Engine.time_scale = 1.0
	m.start_match()
	confere("revanche: arena escolhida", m.stage_root != nova and m.travessia.atual == m.stage_idx)
	await process_frame


## O replay do nocaute so guarda quadros da arena em que a luta acabou.
func t_replay() -> void:
	m.replay.pedido = true
	m.aj.valores.replay = true
	var l := pronta()
	l[0].rounds_won = 1
	passa(60)
	confere("antes: ja havia quadros guardados", m.replay.quadros.size() > 30)
	racha()
	ate(0.7)
	confere("a troca joga fora os quadros da outra arena", m.replay.quadros.is_empty() and m.replay.fichas.is_empty())
	acaba()
	passa(60)
	var arena: Arena = m.stage_root
	l[1].hp = 0.0
	l[1].set_state(Estado.LAUNCHED)
	l[1].vel = Vector3(4, 7, 0)
	passa()
	var de: float = m.replay.quadros[0].t
	for i in 300:
		passa()
		if m.replay.tocando:
			break
	confere("o replay toca, na arena nova", m.replay.tocando and m.stage_root == arena and arena.visible)
	var longe := false
	for q in m.replay.quadros:
		for p in q.pes:
			longe = longe or absf(p.x) > 6.0 or p.y > 6.0
	confere("e nenhum quadro e de antes da queda", not longe, "desde %.2f" % de)
	m.replay.acaba()
	m.replay.pedido = false
	m.aj.valores.erase("replay")
	Engine.time_scale = 1.0
	m.go_mode()
	await process_frame


## Um round por luta: cada luta tem a sua travessia, e a vida que sobra segue adiante.
func t_equipe() -> void:
	_entra_em(Modo.EQUIPE)
	arruma()
	confere("equipe: racha na primeira luta", racha())
	acaba()
	passa(80)
	var luta1: int = m.equipe.lutas
	m.fighters[1].hp = 0.0
	for i in 900:
		passa()
		if i % 4 == 0:
			await process_frame
		if m.equipe == null or m.equipe.lutas > luta1 and m.mode == "fight":
			break
	confere("equipe: a proxima luta comeca na arena escolhida", m.equipe != null and m.equipe.lutas == luta1 + 1 and m.travessia.atual == m.stage_idx and not m.travessia.usada and arenas() == 1)
	arruma()
	confere("equipe: e pode rachar tambem", racha())
	acaba()
	m.sai_da_luta(true)
	await process_frame


## Botao apertado na queda sai assim que os pes tocam o chao; o que veio antes de rachar nao.
func t_comandos() -> void:
	for caso in [[0.8, true], [-1.0, false]]:
		var l := pronta()
		if not caso[1]:
			l[0].buffer = "heavy"
			l[0].buffer_t = 9.0
			l[0].set_state(Estado.JUMP)  # no ar o forte so sai uma vez: fica guardado
			l[0].air_attack_used = true
			l[0].position.y = 3.0
		racha()
		l[0].controller = null
		if caso[1]:
			ate(caso[0])
			var e := InputEventKey.new()
			e.keycode = KEY_K
			e.physical_keycode = KEY_K
			e.pressed = true
			Input.parse_input_event(e)
			Input.flush_buffered_events()
		acaba()
		passa(2)
		confere("botao %s: %s" % ["na queda" if caso[1] else "de antes de rachar", "sai" if caso[1] else "nao sai"], (l[0].state == Estado.ATTACK and l[0].move_name == "heavy") == caso[1], l[0].state + " " + l[0].move_name)
		var s := InputEventKey.new()
		s.keycode = KEY_K
		s.physical_keycode = KEY_K
		Input.parse_input_event(s)
		await process_frame


## Aura, Despertar, couraca e habilidades abertas: atravessam ou somem, sem estado preso.
func t_efeitos() -> void:
	var l := pronta()
	l[0].desperto_t = 6.0
	l[0].despertou = true
	l[1].desperto_t = 5.0
	l[1].despertou = true
	l[1].meter = 100.0
	racha()
	var d0: float = l[0].desperto_t
	acaba()
	confere("o Despertar espera e continua", l[0].desperto_t == d0 and l[1].desperto_t > 4.0 and l[0].forma.is_inside_tree())
	var ruim := ""
	for id in 16:
		for n in ["special", "special2", "ult", "back"]:
			for quando in [6, 22, 60]:
				l = luta(id, (id + 5) % 16, 1.4, 0)
				l[0].start_move(n)
				for i in quando:
					passa()
				while m.hitstop > 0.0 or m.ult_freeze > 0.0:
					passa()
				if m.round_state != "fight" or m.travessia.usada:
					continue
				l[1].hp = l[1].max_hp * 0.4
				l[1].set_state(Estado.LAUNCHED)
				l[1].model.visible = false  # pior caso: escondido por uma habilidade
				m.travessia.peso[1] = true
				m.travessia.encosta(l[1])
				m.travessia.depois()
				if not m.travessia.ativa:
					ruim += " %s %s %d nao rachou" % [l[0].data.id, n, quando]
					continue
				acaba()
				var vida: float = l[1].hp
				await process_frame
				if not m.hazards.is_empty() or l[0].state != Estado.IDLE or l[1].state != Estado.DOWN or not l[0].model.visible or not l[1].model.visible:
					ruim += "\n  %s %s %d: golpes %d %s %s" % [l[0].data.id, n, quando, m.hazards.size(), l[0].state, l[1].state]
				l[0].meter = 0.0
				for i in 120:
					passa()
					if i % 10 == 0:
						await process_frame
				if not l[0].can_act() or not l[1].can_act() or l[0].position.y > 0.0 or l[1].hp < vida:
					ruim += "\n  %s %s %d depois: %s %s vida %.0f de %.0f" % [l[0].data.id, n, quando, l[0].state, l[1].state, l[1].hp, vida]
	confere("no meio de cada habilidade dos 16: nada fica preso nem continua batendo", ruim == "", ruim)


## Dedos ao acaso, com a parede sempre pronta para rachar.
func t_acaso() -> void:
	var n := 0
	var ruim := ""
	for s in 10:
		seed(900 + s)
		m.game_mode = Modo.CPU_CPU
		m.sel = [(s * 3) % 16, (s * 5 + 1) % 16]
		m.stage_idx = s % Roster.STAGES.size()
		m.start_match()
		var antes: int = m.travessia.total
		var q := 0
		var rn := 0
		while m.mode == "fight" and q < 60 * 400:
			if m.round_num != rn and m.round_state == "fight":  # todos ja entram feridos e no canto
				rn = m.round_num
				for f in m.fighters:
					f.hp = f.max_hp * 0.5
					f.position.x += 7.5 if s % 2 else -7.5
			passa()
			q += 1
			if q % 4 == 0:
				await process_frame
			if m.travessia.usada and not m.travessia.ativa and m.mode == "fight":  # de novo, e de novo
				m.travessia.usada = false
				m.travessia.destino = (m.travessia.atual + 1) % Roster.STAGES.size()
				for f in m.fighters:
					f.position.x += 7.5
			if m.mode == "fight" and m.round_state == "fight" and not m.travessia.ativa:
				for f in m.fighters:
					if f.can_act() and (f.position.y > 0.3 or not f.model.visible) or f.hp <= 0.0:
						ruim += " luta %d %s %s" % [s, f.data.id, f.state]
						q = 99999
		if q == 60 * 400:
			ruim += " luta %d sem fim" % s
		n += m.travessia.total - antes
	confere("lutas inteiras com muitas travessias acabam", ruim == "" and n >= 4, "%d travessias%s" % [n, ruim])
