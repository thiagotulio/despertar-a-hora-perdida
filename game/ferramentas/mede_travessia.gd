extends SceneTree
## Em quantas lutas CPU x CPU a hora racha, sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/mede_travessia.gd -- --perfil teste_x [--lutas 60] [--semente 1] [--modo 2]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var pega := func(n: String, p: int) -> int: return int(a[a.find(n) + 1]) if n in a else p
	var lutas: int = pega.call("--lutas", 60)
	seed(pega.call("--semente", 1))
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	m.auto_mode = "--medidor"  # sem replay nem pagina
	var com := 0
	var virou := 0
	var vidas := []
	for k in lutas:
		m.game_mode = pega.call("--modo", Modo.CPU_CPU)
		m.sel = [randi() % Roster.LIST.size(), randi() % Roster.LIST.size()]
		m.stage_idx = randi() % Roster.STAGES.size()
		m.start_match()
		var antes: int = m.travessia.total
		var quem: Fighter = null
		var q := 0
		while m.mode == "fight" and q < 60 * 400:
			m._physics_process(1.0 / 60.0)
			if quem == null and m.travessia.ativa:
				quem = m.travessia.quem
				vidas.append(roundi(100.0 * quem.hp / quem.max_hp))
			q += 1
			if q % 30 == 0:
				await process_frame
		if m.travessia.total > antes:
			com += 1
			virou += int(m.match_winner == quem)
	print("TRAVESSIA %d de %d lutas (%d%%), quem atravessou venceu %d, vida na hora: %s" % [com, lutas, 100 * com / lutas, virou, vidas])
	quit()
