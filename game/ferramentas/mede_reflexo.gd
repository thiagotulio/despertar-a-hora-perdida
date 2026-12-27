extends "res://ferramentas/testa_luta.gd"
## Mede o capitulo secreto e a chefe com a CPU no lugar da pessoa: vitorias do heroi em lutas de um round.
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/mede_reflexo.gd -- --perfil teste_x --parte k n


func t_mede() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--parte")
	var k := int(a[i + 1]) if i >= 0 else 0
	var n := int(a[i + 2]) if i >= 0 else 1
	for hero in 16:
		if hero % n != k:
			continue
		for caso in ["chefe", "reflexo"]:
			var v := 0
			var vida := 0.0
			for volta in 6:
				m.go_mode()
				m.game_mode = Modo.HISTORIA
				m.diff = 1
				m.sel = [hero, 0]
				m.cor = [0, 0]
				m.start_story()
				if caso == "reflexo":
					m.story_foes.append(hero)
				m.story_step = m.story_foes.size() - 1
				m.sel[1] = m.story_foes[m.story_step]
				m.historia.regra = null
				m.start_match()
				for f in m.fighters:
					f.controller = FighterAI.new(0.6)
				var q := 0
				while m.fighters[0].hp > 0.0 and m.fighters[1].hp > 0.0 and q < 6200:
					passa()
					q += 1
					if q % 60 == 0:
						await process_frame
				var h: float = m.fighters[0].hp / m.fighters[0].max_hp - m.fighters[1].hp / m.fighters[1].max_hp
				v += int(h > 0.0)
				vida += h
			print("MEDE %s %s %d/6 vida %.2f" % [Roster.LIST[hero].id, caso, v, vida / 6.0])
