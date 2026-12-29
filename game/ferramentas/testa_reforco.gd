extends "res://ferramentas/testa_luta.gd"
## Habilidades reforcadas, os 16 lutadores, sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_reforco.gd -- --perfil teste_x [--so nome]
## Combos sem fim: ... --infinito semente tentativas lutador

const IDS := ["special", "special2"]
const OUTRO := ["theo special", "nara special", "mae special2", "nano special2", "rosa special"]  # nao e dano: veja t_efeitos


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if not "--infinito" in a:
		await super()
		return
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	var i := a.find("--infinito")
	await infinito(int(a[i + 1]), int(a[i + 2]), int(a[i + 3]))
	quit()


## Uma habilidade contra um rival parado. Devolve o que aconteceu.
func usa(i: int, n: String, dist: float, ex: bool, defende := false, mana := 60.0) -> Dictionary:
	seed(7)
	var l := luta(i, 3 if i != 3 else 0, dist)
	var a: Fighter = l[0]
	var b: Fighter = l[1]
	a.meter = mana
	b.meter = 40.0
	a.hp = a.max_hp * 0.5
	b.controller.sempre = {"block": defende, "late": true}
	a.controller.l[2] = {"special": true, "heavy": ex, "block": n == "special2"}
	passa(2)
	var r := {"a": a, "id": a.data.id, "b": b, "ex": a.state == Estado.ATTACK and a.move.has("ex"), "nome": a.move_name, "gasto": mana - a.meter, "soltos": 0, "acertos": 0, "dano": 0.0, "estados": {}, "x0": b.position.x}
	var vistos := []
	var hp := b.hp
	for q in 260:
		passa()
		if q % 6 == 0:
			await process_frame
		for h in m.hazards:
			if h.hits > 0 and not vistos.any(func(v): return is_same(v, h)):
				vistos.append(h)
		if b.hp < hp - 0.01:
			r.acertos += 1
			r.dano += hp - b.hp
		hp = b.hp
		r.estados[b.state] = true
	r.soltos = vistos.size()
	r.vida = a.hp - a.max_hp * 0.5
	return r


func t_trinta_e_dois() -> void:
	for i in 16:
		for n in IDS:
			var melhor := {}
			var normal := {}
			for d in [1.1, 1.8, 2.8, 4.2]:
				var x: Dictionary = await usa(i, n, d, true)
				var y: Dictionary = await usa(i, n, d, false)
				if melhor.is_empty() or x.dano > melhor.dano:
					melhor = x
					normal = y
			var id: String = melhor.id
			confere("%s %s reforcada sai e gasta 50" % [id, n], melhor.ex and melhor.nome == n and absf(melhor.gasto - 50.0) < 2.0, "gasto %.1f" % melhor.gasto)
			confere("%s %s reforcada acerta e faz mais que a normal" % [id, n], (melhor.dano > 0.0 or id == "mae") and (melhor.dano > normal.dano or melhor.soltos > normal.soltos or "%s %s" % [id, n] in OUTRO),
				"dano %d (normal %d) acertos %d (%d) soltos %d (%d) vida %d (%d) %s" % [melhor.dano, normal.dano, melhor.acertos, normal.acertos, melhor.soltos, normal.soltos, melhor.vida, normal.vida, " ".join(melhor.estados.keys())])
			var sobra := 0
			for h in m.hazards:
				if h.life < 90.0:
					sobra += 1
			passa(240)
			confere("%s %s: nada fica solto" % [id, n], m.hazards.is_empty(), "%d" % m.hazards.size())


func t_defendida() -> void:
	for i in 16:
		for n in IDS:
			var x: Dictionary = await usa(i, n, 2.0, true, true)
			confere("%s %s defendida nao arranca muita vida" % [x.id, n], x.dano < 70.0 or "%s %s" % [x.id, n] in ["seo special", "nara special2", "nano special"], "%d" % x.dano)  # estes tres pegam pelas costas


func t_pouca_mana() -> void:
	for i in 16:
		for n in IDS:
			var x: Dictionary = await usa(i, n, 2.0, true, false, 40.0)
			confere("%s %s com 40 de mana sai a normal" % [x.id, n], not x.ex and x.nome == n and x.gasto > 20.0 and x.gasto < 26.0, "%s %.1f" % [x.nome, x.gasto])


## Botoes em quadros diferentes, nas duas ordens; e o que NAO deve virar reforcada.
func t_comando() -> void:
	for c in [[{"special": true}, {"heavy": true}], [{"heavy": true}, {"special": true}]]:
		for folga in [1, 2, 4, 9]:
			var l := luta(1, 3, 4.0)
			l[0].meter = 60.0
			l[0].controller.l[2] = c[0]
			l[0].controller.l[2 + folga] = c[1]
			passa(3 + folga)
			var ex: bool = l[0].state == Estado.ATTACK and l[0].move.has("ex")
			confere("%s, depois de %d quadros %s" % [c[0].keys()[0], folga, c[1].keys()[0]], ex == (folga <= 4) and (not ex or absf(l[0].meter - 10.0) < 1.5), "ex %s mana %d" % [ex, l[0].meter])
	for c in [["defesa + forte", {"heavy": true, "block": true}, "low"], ["frente + forte", {"heavy": true, "x": 1.0}, "fwd"], ["habilidade", {"special": true}, "special"],
			["defesa + habilidade", {"special": true, "block": true}, "special2"], ["agarrar", {"throw": true}, "throw"], ["suprema", {"ult": true}, "ult"], ["tras + habilidade", {"special": true, "x": -1.0}, "special"]]:
		var l := luta(1, 3, 4.0)
		l[0].controller.l[2] = c[1]
		passa(2)
		confere(c[0] + " continua igual", l[0].move_name == c[2] and not l[0].move.has("ex"), l[0].move_name)
	var l := luta(0, 3, 0.9)  # no congelamento do impacto, emendada no combo
	l[0].meter = 60.0
	l[0].controller.l[1] = {"light": true}
	l[0].controller.l[8] = {"special": true}
	l[0].controller.l[10] = {"heavy": true}
	var saiu := false
	for i in 40:
		passa()
		saiu = saiu or l[0].state == Estado.ATTACK and l[0].move.has("ex")
	confere("emenda no golpe fraco", saiu, l[0].move_name)
	l = luta(1, 3, 4.0)
	l[0].hp = 100.0
	l[0].controller.l[2] = {"ult": true, "block": true}
	passa(4)
	confere("Despertar continua igual", l[0].desperto_t > 0.0)


## Os que nao aparecem na conta de dano: esquivas da Mae, holograma do Nano, muro do Theo, vida e mana da Nara.
func t_efeitos() -> void:
	var l := luta(9, 3, 0.9)
	l[0].controller.l[2] = {"special": true, "heavy": true, "block": true}
	passa(45)
	var hp: float = l[0].hp
	var fugas := 0
	for i in 5:
		l[0].position.x = -0.45
		l[1].position.x = 0.45
		l[0].vel.x = 0.0
		l[1].controller.l[l[1].controller.n + 1] = {"light": true}
		var antes: int = l[0].reforco.doses + int(l[0].mod.esquiva)
		passa(36)
		fugas += antes - l[0].reforco.doses - int(l[0].mod.esquiva)
	confere("Gole reforcado escapa de tres golpes, e so tres", fugas == 3 and l[0].hp < hp, "fugas %d vida %d de %d" % [fugas, l[0].hp, hp])
	l = luta(10, 3, 1.6)
	l[0].controller.l[2] = {"special": true, "heavy": true, "block": true}
	passa(45)
	hp = l[1].hp
	l[0].meter = 60.0
	l[0].controller.l[l[0].controller.n + 1] = {"special": true, "heavy": true, "block": true}
	passa(3)
	confere("voltar ao holograma segue de graca", l[0].meter >= 60.0 and not l[0].move.has("ex"), "mana %d" % l[0].meter)
	passa(40)
	confere("holograma explode ao voltar", l[1].hp < hp - 90.0, "dano %d" % (hp - l[1].hp))
	l = luta(6, 3, 2.4)
	l[0].controller.l[2] = {"special": true, "heavy": true}
	passa(190)
	confere("muro anda e empurra", l[1].position.x > 4.5, "rival em %.1f" % l[1].position.x)
	l = luta(7, 3, 3.0)
	l[0].hp = 500.0
	l[0].controller.l[2] = {"special": true, "heavy": true}
	passa(60)
	confere("Colheita rouba vida e mana", l[0].hp > 530.0 and l[1].meter < 95.0, "vida %d mana do rival %d" % [l[0].hp, l[1].meter])
	l = luta(11, 3, 3.0)
	l[0].controller.l[2] = {"special": true, "heavy": true}
	var voltas := 0
	var lado := 0.0
	for i in 420:
		passa()
		for h in m.hazards:
			if lado != 0.0 and signf(h.vel.x) != lado:
				voltas += 1
			lado = signf(h.vel.x)
	confere("seta bate tres vezes nas bordas", voltas == 3, "%d" % voltas)
	l = luta(3, 1, 1.0)
	l[1].position.x = 10.5
	l[0].position.x = 9.3
	var paredes: int = m.walls
	l[0].controller.l[2] = {"special": true, "heavy": true}
	passa(110)
	confere("Rajada quica na parede", m.walls > paredes)


## O round acaba no meio: nada passa para o round seguinte.
func t_fim_de_round() -> void:
	for i in 16:
		for n in IDS:
			var l := luta(i, 3, 2.2)
			l[0].controller.l[2] = {"special": true, "heavy": true, "block": n == "special2"}
			passa(40)
			l[1].hp = 0.0
			for k in 60 * 7:
				passa()
				if k % 3 == 0:
					await process_frame
				if m.round_num == 2 and m.round_state == "fight":
					break
			var b: Fighter = l[1]
			passa(30)
			confere("%s %s: round 2 limpo" % [l[0].data.id, n], m.round_num == 2 and m.hazards.is_empty() and l[0].reforco.passos.is_empty() and b.hp == b.max_hp and l[0].model.visible and l[0].state in [Estado.IDLE, Estado.WALK],
				"round %d %s soltos %d %s hp %d" % [m.round_num, m.round_state, m.hazards.size(), l[0].state, b.hp])



## Repete de proposito: fracos e reforcada, ou so reforcada, no meio e no canto, com a mana de verdade. A reforcada nao pode sustentar o combo.
## So recomeca os fracos depois de uma reforcada: a volta de fraco 3 para fraco 1 ja existia sem ela e nao entra na conta.
func t_sem_laco() -> void:
	for i in 16:
		var pior := 0
		var qual := ""
		for n in IDS:
			for modo in ["so ela", "fraco", "forte"]:
				for canto in [false, true]:
					var l := luta(i, 1, 1.0)
					if canto:
						l[1].position.x = 11.8
						l[0].position.x = 10.8
					l[1].max_hp = 99999.0
					l[1].hp = 99999.0
					var ex := {"special": true, "heavy": true, "block": n == "special2"}
					var preso := 0
					var pode := true
					for q in 900:
						var at: String = l[0].move_name if l[0].state == Estado.ATTACK else ""
						if at == "light1":
							pode = false
						elif at in IDS and l[0].move.has("ex"):
							pode = true
						var d := {"x": signf(l[1].position.x - l[0].position.x)}
						if l[0].meter >= 50.0 and (modo == "so ela" or l[0].state == Estado.ATTACK and l[0].move_connected and l[0].move_name in ["light3", "heavy"]):
							d = ex
						elif modo != "so ela" and q % 2 == 0 and (pode or at in ["light1", "light2"]):
							d = {"heavy": true} if modo == "forte" and l[0].move_name == "light2" and l[0].state == Estado.ATTACK else {"light": true}
						l[0].controller.sempre = d
						passa()
						if q % 10 == 0:
							await process_frame
						preso = preso + 1 if l[1].combo_taken > 0 else 0
						if preso > pior:
							pior = preso
							qual = "%s, %s%s" % [n, modo, ", canto" if canto else ""]
		confere("%s nao prende o rival para sempre" % m.fighters[0].data.id, pior < 60 * 8, "%.1f s (%s)" % [pior / 60.0, qual])


# ------------------------------------------------------------ combos sem fim

## Dedos sorteados contra um rival que so apanha. Guarda o maior combo com e sem o reforco.
func infinito(s: int, vezes: int, so: int) -> void:
	for i in 16:
		if so >= 0 and i != so:
			continue
		for ex in [false, true]:
			var topo := {"n": 0, "dano": 0.0, "usos": 0, "t": 0, "seq": ""}
			var topo_d := 0.0
			for k in vezes:
				seed(s + k)
				var l := luta(i, 1, [0.9, 1.4, 2.5].pick_random())
				var a: Fighter = l[0]
				var b: Fighter = l[1]
				if randf() < 0.4:  # rival no canto
					b.position.x = 11.8
					a.position.x = b.position.x - randf_range(0.9, 2.0)
				b.max_hp = 99999.0
				b.hp = b.max_hp
				var usos := 0
				var seq := []
				var ini := 0
				var ant := ""
				for q in 600:
					var d := {}
					if randf() < 0.3:
						var j: String = ["light", "light", "heavy", "heavy", "low", "fwd", "back", "special", "special2", "jump", "dash", "ex", "ex2", "ult"].pick_random()
						match j:
							"low": d = {"heavy": true, "block": true}
							"fwd": d = {"heavy": true, "x": a.facing}
							"back": d = {"heavy": true, "x": -a.facing}
							"special2": d = {"special": true, "block": true}
							"ex", "ex2": d = {"special": true, "heavy": ex, "block": j == "ex2"}
							"dash": d = {"dash": a.facing}
							_: d = {j: true}
					elif randf() < 0.5:
						d = {"x": signf(b.position.x - a.position.x)}
					a.controller.l = {a.controller.n + 1: d}
					passa()
					if q % 8 == 0:
						await process_frame
					if a.state == Estado.ATTACK and (a.move_name != ant or a.st_time < 0.02):
						if a.st_time < 0.02:
							seq.append(a.move_name + ("+" if a.move.has("ex") else ""))
							usos += int(a.move.has("ex"))
					ant = a.move_name if a.state == Estado.ATTACK else ""
					if b.combo_taken == 0:
						seq = seq.slice(-1)
						usos = 0
						ini = q
					if b.combo_taken > topo.n:
						topo = {"n": b.combo_taken, "dano": m.est[0].neste, "usos": usos, "t": q - ini, "seq": " ".join(seq)}
					topo_d = maxf(topo_d, m.est[0].neste)
			print("COMBO %s %s: %d golpes, %d de dano, %d reforcos, %.1f s, maior dano %d | %s" % [m.fighters[0].data.id, "com" if ex else "sem", topo.n, topo.dano, topo.usos, topo.t / 60.0, topo_d, topo.seq])
