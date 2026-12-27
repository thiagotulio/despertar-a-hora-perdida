class_name Historia
extends RefCounted
## Modo historia: dialogos, sequencia de rivais e final.

var m: Jogo


func _init(jogo: Jogo) -> void:
	m = jogo


func start_story() -> void:
	m._save_progress()
	m.story_step = 0
	m.story_foes = Roster.story_foes(m.sel[0])
	go_dialog()


func go_dialog() -> void:
	m.mode = "dialog"
	m.play_music("menu")
	m.clear_hud()
	m.clear_menu()
	m.clear_fighters()
	m.sel[1] = m.story_foes[m.story_step]
	m.stage_idx = Roster.HOME[m.sel[1]]
	m.load_stage(m.stage_idx)
	var a := m.make_fighter(m.sel[0], 0)
	a.position = Vector3(-1.15, 0, 0)
	var b := m.make_fighter(m.sel[1], 1)
	b.position = Vector3(1.15, 0, 0)
	b.facing = -1
	a.opp = b
	b.opp = a
	m.title_fighters = [a, b]
	a.visible = false
	b.visible = false
	var pa := m._art(m.menu_ui, a.data.id, 3.0, false, a.cor)
	pa.position = Vector2(400 - pa.size.x * 0.5, 800 - pa.size.y)
	var pb := m._art(m.menu_ui, b.data.id, 3.0, true, b.cor)
	pb.position = Vector2(1200 - pb.size.x * 0.5, 800 - pb.size.y)
	var faixa := ColorRect.new()  # para o texto nao brigar com o cenario
	faixa.color = Color(0.0, 0.01, 0.04, 0.72)
	faixa.position = Vector2(-800, 0)
	faixa.size = Vector2(3200, 168 if m.story_step == 0 else 92)
	m.menu_ui.add_child(faixa)
	m.lbl(m.menu_ui, "CAPÍTULO %d DE %d  •  %s" % [m.story_step + 1, m.story_foes.size(), Roster.STAGES[m.stage_idx].name], 30, Vector2(0, 40), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.sys_window(m.menu_ui, b.data.name + "  •  " + b.data.title, "“" + Encontros.fala_rival(a.data.id, b.data.id) + "”", Vector2(960, 585), 580, b.data.color)
	m.sys_window(m.menu_ui, a.data.name + "  •  " + a.data.title, "“" + Encontros.fala_heroi(a.data.id, b.data.id) + "”", Vector2(60, 670), 580, a.data.color)
	if m.story_step == 0:  # o narrador conta por que ele subiu
		m.lbl(m.menu_ui, Roster.MOTIVE[a.data.id], 25, Vector2(250, 92), a.data.color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1100)
	Encontros.toca(m.vozes, a.data.id, b.data.id, m.story_step == 0)
	m.ctl.dicas(m.menu_ui, [["ok", "lutar"], ["back", "abandona"]], 850)


func _story_continue() -> void:
	if m.match_winner == null or m.match_winner.pid != 0:
		m.start_match()
		return
	m.story_step += 1
	if m.story_step < m.story_foes.size():
		go_dialog()
	else:
		go_ending()


func go_ending() -> void:
	m.vozes.cala()
	m.mode = "ending"
	m.play_music("menu")
	m.clear_hud()
	m.clear_menu()
	m.clear_fighters()
	var news := not m.boss_unlocked
	m.boss_unlocked = true
	m._save_progress()
	m.conq.fim_historia()
	m.load_stage(2)
	var a := m.make_fighter(m.sel[0], 0)
	a.set_state(Estado.WIN)
	m.title_fighters = [a]
	m.lbl(m.menu_ui, "FIM", 90, Vector2(0, 40), a.data.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var txt: String = Roster.ENDING[a.data.id]
	if news:
		txt += "\n\n[ BAEK SO-RI foi liberada na seleção ]"
	m.sys_window(m.menu_ui, "[ SISTEMA ] A hora voltou", txt, Vector2(400, 620), 800, a.data.color)
	m.vozes.fala([[a.data.id, "fim"]])
	m.ctl.dicas(m.menu_ui, [["ok", "volta ao título"]], 856)
