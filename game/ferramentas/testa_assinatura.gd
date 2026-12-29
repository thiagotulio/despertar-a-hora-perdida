extends "res://ferramentas/testa_luta.gd"
## Golpe de assinatura (tras + forte), os 16 lutadores, sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_assinatura.gd -- --perfil teste_x [--so nome]

const I := {"seo": 0, "yoon": 1, "do": 2, "park": 3, "cheol": 4, "elia": 5, "theo": 6, "nara": 7, "gato": 8, "mae": 9, "nano": 10, "rosa": 11,
	"ryu": 12, "casulo": 13, "dami": 14, "sori": 15}


## Os dois a uma distancia; vira = o lutador fica do lado direito, olhando para a esquerda.
func par(id: String, dist: float, vira := false, rival := "park") -> Array:
	if rival == id:
		rival = "do"
	var l := luta(I[id], I[rival], dist)
	if vira:
		l[0].position.x = dist * 0.5
		l[1].position.x = -dist * 0.5
	for f in l:
		f.face_opp()
	l[1].meter = 40.0
	return l


## Tras + forte um instante e solta tudo; seg = quantos quadros segura tras.
func aperta(a: Fighter, seg := 1) -> void:
	var n: int = a.controller.n
	for k in seg:
		a.controller.l[n + 1 + k] = {"x": -a.facing, "heavy": k == 0}


## Roda ate o golpe acabar e tudo se acalmar. Devolve [dano, estados do rival, quadros ate ele acabar].
func ate_o_fim(a: Fighter, b: Fighter, teto := 200) -> Array:
	var est := {}
	var hp := b.hp
	var q := 0
	var fim := 0
	while q < teto:
		passa()
		q += 1
		est[b.state] = true
		if fim == 0 and q > 3 and a.state != Estado.ATTACK:
			fim = q
		if fim > 0 and a.can_act() and b.can_act() and m.hazards.is_empty() and q > fim + 3:
			break
	return [hp - b.hp, est, fim]


func t_comando() -> void:
	var ruim := ""
	for id in I:
		for vira in [false, true]:
			var l := par(id, 3.4, vira)
			aperta(l[0])
			passa(2)
			if l[0].state != Estado.ATTACK or l[0].move_name != "back":
				ruim += " %s%s:%s/%s" % [id, " virado" if vira else "", l[0].state, l[0].move_name]
			var r := ate_o_fim(l[0], l[1])
			if r[2] == 0 or r[2] > 110 or not l[0].can_act():
				ruim += " %s preso %d %s" % [id, r[2], l[0].state]
		await process_frame
	confere("tras + forte sai para os 16, dos dois lados, e acaba", ruim == "", ruim)
	var outros := [["neutro", {"heavy": true}, "heavy"], ["frente", {"heavy": true, "x": 1.0}, "fwd"], ["baixo", {"heavy": true, "block": true}, "low"], ["baixo e tras", {"heavy": true, "block": true, "x": -1.0}, "low"]]
	for c in outros:
		var l := par("yoon", 3.0)
		l[0].controller.l[1] = c[1]
		passa(2)
		confere("forte com %s continua igual" % c[0], l[0].move_name == c[2], l[0].move_name)


## De perto acerta parado e e defendido pela frente; de longe erra.
func t_acerta_defende_erra() -> void:
	var ruim := ""
	var linhas := ""
	for id in I:
		var perto := 1.6 if id != "gato" else 2.4
		for vira in [false, true]:
			var l := par(id, perto, vira)
			l[1].max_hp = 1000.0
			l[1].hp = 1000.0
			aperta(l[0])
			var r := ate_o_fim(l[0], l[1])
			if r[0] < 20.0 or r[0] > 130.0:
				ruim += " %s acerto %.0f" % [id, r[0]]
			if not vira:
				linhas += "\n  %s dano %.0f em %d quadros" % [id, r[0], r[2]]
			l = par(id, perto, vira)
			l[1].controller.sempre = {"block": true, "late": true}
			aperta(l[0])
			r = ate_o_fim(l[0], l[1])
			var passa_defesa: bool = id in ["mae", "casulo"]
			if passa_defesa != (r[0] > 15.0):
				ruim += " %s defendido %.0f" % [id, r[0]]
			l = par(id, 6.5, vira)
			aperta(l[0])
			r = ate_o_fim(l[0], l[1])
			if r[0] > 0.0:
				ruim += " %s de longe %.0f" % [id, r[0]]
		await process_frame
	confere("acerta de perto, e defendido (menos mae e casulo) e erra de longe", ruim == "", ruim + linhas)


## O golpe so conta com o desenho encostado, e nunca passa pelo rival parado sem contar.
func t_desenho() -> void:
	var ruim := ""
	for id in I:
		for d in range(9, 34, 3):
			var l := par(id, d * 0.1)
			var a: Fighter = l[0]
			var b: Fighter = l[1]
			aperta(a)
			var tocou := false
			var seguidos := 0  # um passo so ainda e o andar do proprio golpe
			for q in 90:
				var hp := b.hp
				passa()
				if a.state != Estado.ATTACK:
					break
				if b.hp < hp and m.hazards.is_empty():
					tocou = true
					if a.move_frame(a.st_time)[0] == 0 and id != "ryu":
						ruim += " %s bateu no preparo a %.1f" % [id, d * 0.1]
				elif not tocou and b.can_act() and a.move.dmg > 0.0 and a.live(a.st_time) and a.st_time >= a.move.startup and a.strike_hit() and a.move_connected == false:
					seguidos += 1
					if seguidos == 2:
						ruim += " %s atravessou a %.1f" % [id, d * 0.1]
		await process_frame
	confere("bate quando e onde o desenho mostra", ruim == "", ruim)


func t_mecanicas() -> void:
	# seo: sai longe, e forte de novo volta no golpe longo
	var l := par("seo", 1.4)
	aperta(l[0])
	ate_o_fim(l[0], l[1])
	confere("seo corta e fica longe", l[1].position.x - l[0].position.x > 2.0, "%.1f" % (l[1].position.x - l[0].position.x))
	l = par("seo", 1.4)
	aperta(l[0])
	l[0].controller.l[21] = {"heavy": true}
	passa(30)
	confere("seo volta com o golpe longo", l[0].move_name == "fwd" and l[0].state == Estado.ATTACK, l[0].move_name)
	# yoon: devolve o projetil
	l = par("yoon", 4.0, false, "yoon")
	l = luta(1, 5, 4.0)
	l[1].start_move("special")
	var hp: float = l[1].hp
	var volta := false
	for q in 120:
		if m.hazards.any(func(h): return h.owner == l[1] and h.pos.x - l[0].position.x < 2.6) and l[0].can_act():
			aperta(l[0])
		passa()
		volta = volta or m.hazards.any(func(h): return h.owner == l[0] and h.src == "back")
	confere("yoon devolve o projetil no dono", volta and l[0].hp == l[0].max_hp and l[1].hp < hp, "%s %.0f %.0f" % [volta, l[0].hp, l[1].hp])
	# do: apara o golpe e devolve; pelas costas, agarrao e suprema passam
	l = par("do", 1.3)
	aperta(l[0])
	passa(5)
	l[1].start_move("light1")
	var r := ate_o_fim(l[0], l[1])
	confere("do apara e devolve", l[0].hp == l[0].max_hp and r[0] > 70.0, "%.0f levou %.0f" % [r[0], l[0].max_hp - l[0].hp])
	l = par("do", 0.9)
	aperta(l[0])
	passa(5)
	l[1].start_move("throw")
	ate_o_fim(l[0], l[1])
	confere("do nao apara agarrao", l[0].hp < l[0].max_hp)
	# park: o golpe passa no vazio
	l = par("park", 1.3)
	aperta(l[0])
	l[1].controller.l[1] = {"light": true}
	r = ate_o_fim(l[0], l[1])
	confere("park desvia do fraco e acerta a volta", l[0].hp == l[0].max_hp and r[0] > 60.0, "%.0f" % r[0])
	# sori: toque e carga cheia, na defesa
	for seg in [1, 70]:
		l = par("sori", 1.6)
		l[1].controller.sempre = {"block": true, "late": true}
		aperta(l[0], seg)
		var quebrou: int = m.quebras
		r = ate_o_fim(l[0], l[1])
		confere("sori %s a defesa" % ("nao quebra com um toque" if seg == 1 else "cheia quebra"), (m.quebras > quebrou) == (seg > 1), "%d quadros" % r[2])
	l = par("sori", 1.6)
	aperta(l[0], 70)
	r = ate_o_fim(l[0], l[1])
	confere("sori carregada bate mais", r[0] > 100.0, "%.0f" % r[0])
	# cheol: aguenta um, nao dois
	for n in [1, 2]:
		l = par("cheol", 1.3)
		aperta(l[0])
		passa(4)
		for k in n:
			m.apply_hit(l[1], l[0], {"dmg": 20.0, "kb": 1.0, "stun": 0.3, "launch": 0.0, "contact": Vector3.ZERO, "src": "x"}, true, -1)
		confere("cheol com %d golpe(s) no preparo" % n, (l[0].state == Estado.ATTACK) == (n == 1), l[0].state)
		if n == 1:
			r = ate_o_fim(l[0], l[1])
			confere("cheol esquenta", r[0] > 90.0, "%.0f" % r[0])
	# elia: o gelo fica, congela quem pisa uma vez, e so ha um
	l = par("elia", 4.5)
	aperta(l[0])
	passa(40)
	confere("elia deixa um gelo e recua", m.hazards.size() == 1 and l[0].position.x < -2.8, "%d %.1f" % [m.hazards.size(), l[0].position.x])
	l[1].controller.sempre = {"x": -1.0}
	var gelou := false
	for q in 90:
		passa()
		gelou = gelou or l[1].state == Estado.FROZEN
	confere("elia congela quem pisa", gelou)
	# theo: longe, e quica na parede
	l = par("theo", 1.4)
	var x0: float = l[1].position.x
	aperta(l[0])
	ate_o_fim(l[0], l[1])
	confere("theo joga longe", l[1].position.x - x0 > 3.0, "%.1f" % (l[1].position.x - x0))
	l = par("theo", 1.4)
	l[0].position.x = 8.0
	l[1].position.x = 9.4
	var paredes: int = m.walls
	aperta(l[0])
	ate_o_fim(l[0], l[1])
	confere("theo quica na parede", m.walls == paredes + 1)
	# nara: troca de lado, tambem no canto
	for canto in [false, true]:
		l = par("nara", 1.4)
		if canto:
			l[0].position.x = -11.8
			l[1].position.x = -10.5
		aperta(l[0])
		ate_o_fim(l[0], l[1])
		confere("nara troca de lado%s" % (" no canto" if canto else ""), l[1].position.x < l[0].position.x, "%.1f %.1f" % [l[0].position.x, l[1].position.x])
	# gato: segurando, desiste
	l = par("gato", 2.4)
	aperta(l[0], 20)
	r = ate_o_fim(l[0], l[1])
	confere("gato finge e recua", r[0] == 0.0 and r[2] < 16 and l[0].position.x < -1.6, "%d quadros, x %.1f" % [r[2], l[0].position.x])
	# mae: termina nas costas; com o rival na parede, na frente
	l = par("mae", 1.6)
	aperta(l[0])
	r = ate_o_fim(l[0], l[1])
	confere("mae vai para as costas", l[0].position.x > l[1].position.x and r[0] > 40.0, "%.1f %.1f" % [l[0].position.x, l[1].position.x])
	l = par("mae", 1.6)
	l[0].position.x = 10.3
	l[1].position.x = 11.9
	aperta(l[0])
	r = ate_o_fim(l[0], l[1])
	confere("mae com o rival na parede fica na frente", l[0].position.x < l[1].position.x and r[0] > 40.0, "%.1f %.1f %.0f" % [l[0].position.x, l[1].position.x, r[0]])
	# nano: puxa
	l = par("nano", 2.2)
	aperta(l[0])
	r = ate_o_fim(l[0], l[1])
	confere("nano puxa", r[0] > 30.0 and l[1].position.x - l[0].position.x < 1.75, "%.1f" % (l[1].position.x - l[0].position.x))
	# rosa: recua e acerta a seta
	l = par("rosa", 1.4)
	aperta(l[0])
	r = ate_o_fim(l[0], l[1])
	confere("rosa recua e acerta de longe", r[0] > 20.0 and l[1].position.x - l[0].position.x > 2.6, "%.0f %.1f" % [r[0], l[1].position.x - l[0].position.x])
	# ryu: tres partes, e para se ninguem apertar
	l = par("ryu", 1.2)
	for k in 60:
		l[0].controller.l[k + 1] = {"heavy": true, "x": -1.0} if k % 5 == 0 else {}
	r = ate_o_fim(l[0], l[1])
	confere("ryu grava as tres partes, e a ultima derruba", m.est[0].combo == 3 and r[1].has(Estado.DOWN), "%d %.0f" % [m.est[0].combo, r[0]])
	# casulo: pega quem defende, nao quem pula
	l = par("casulo", 1.6)
	aperta(l[0])
	l[1].controller.l[18] = {"jump": true}
	r = ate_o_fim(l[0], l[1])
	confere("casulo nao pega no ar", r[0] == 0.0, "%.0f" % r[0])
	# dami: rouba mana
	l = par("dami", 1.6)
	l[0].meter = 10.0
	aperta(l[0])
	ate_o_fim(l[0], l[1])
	confere("dami rouba mana e recua", l[1].meter < 32.0 and l[0].meter > 24.0 and l[1].position.x - l[0].position.x > 2.4, "%.0f %.0f %.1f" % [l[0].meter, l[1].meter, l[1].position.x - l[0].position.x])


## Emendado sem parar, no meio e no canto: o combo acaba.
func t_sem_fim() -> void:
	var ruim := ""
	for id in I:
		for canto in [false, true]:
			for modo in 3:
				var l := par(id, 1.0)
				if canto:
					l[0].position.x = 10.6
					l[1].position.x = 11.6
				var solto := 0
				for q in 60 * 8:
					l[1].hp = l[1].max_hp
					var a: Fighter = l[0]
					var d := {}
					if a.state != Estado.ATTACK:
						d = {"heavy": true, "x": -a.facing} if modo == 0 or modo == 1 and l[1].combo_taken % 2 == 1 else {"light": true}
					elif a.move_connected:
						d = {"heavy": true, "x": -a.facing} if modo < 2 or a.move_name == "light3" else {"light": true}
					a.controller.l = {a.controller.n + 1: d}
					passa()
					solto += int(m.est[0].combo > 0 and l[1].state in [Estado.DOWN, Estado.GETUP, Estado.IDLE, Estado.JUMP])
				if m.est[0].combo > 14 or solto == 0 and m.est[0].combo > 0:
					ruim += " %s%s/%d:%d" % [id, " canto" if canto else "", modo, m.est[0].combo]
		await process_frame
	confere("nenhum combo com ele passa de 14 golpes", ruim == "", ruim)


## A CPU de todos usa o golpe, e a Sombra e o Como Jogar conhecem.
func t_cpu_usa() -> void:
	var falta := ""
	var linhas := ""
	var todos := 0
	for id in I:
		var usos := 0
		for s in 9:  # o acaso pode zerar tres lutas: so entao joga mais
			if s >= 3 and usos > 0:
				break
			seed(40 + s)
			var l := luta(I[id], [0, 3, 13][s % 3] if I[id] != [0, 3, 13][s % 3] else 6, 3.0, Modo.CPU_CPU)
			for f in l:
				f.controller = FighterAI.new(0.85)
			for q in 60 * 40:
				for f in l:
					f.hp = f.max_hp
				passa()
			usos += m.licao.usos[0].get("back", 0)
			await process_frame
		linhas += " %s:%d" % [id, usos]
		todos += usos
		if usos < 1:
			falta += " " + id
	confere("a CPU de todos usa em poucas lutas", falta == "" and todos >= 40, falta + " |" + linhas)
	confere("cada um tem nome e frase proprios", Assinatura.DADOS.size() == 16 and I.keys().all(func(k): return Assinatura.DADOS.values().filter(func(d): return d.nome == Assinatura.nome(k) or d.tipo == Assinatura.DADOS[k].tipo).size() == 1))
	var larga: Array = I.keys().filter(func(k): return m.font.get_string_size(Assinatura.DADOS[k].frase, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > 480.0)
	confere("a frase cabe no Como Jogar", larga.is_empty(), str(larga))
	confere("teclado e controle mostram o comando", m.ctl.pecas("tras", 0, "teclado").size() == 3 and m.ctl.pecas("tras", 0, "xbox").size() == 3 and m.ctl.texto("tras") != "")
	confere("a Sombra conta o golpe", "a_back" in Sombra.CAMPOS and Sombra.GOLPES.back == "a_back" and Sombra.ABERTURAS.has("a_back"))


## O replay guarda o golpe, com gelo e seta, sem erro.
func t_replay() -> void:
	var ruim := ""
	for id in ["elia", "rosa", "mae", "gato"]:
		var l := par(id, 1.6)
		m.aj.valores.replay = true
		m.replay.pedido = true
		l[0].rounds_won = m.alvo() - 1
		l[1].hp = 5.0
		aperta(l[0])
		for q in 240:
			passa()
			await process_frame
			if m.replay.tocando:
				break
		if l[1].hp > 0.0 or m.replay.quadros.is_empty() and not m.replay.tocando:
			ruim += " %s (vida %.0f, %d quadros)" % [id, l[1].hp, m.replay.quadros.size()]
		m.replay.acaba() if m.replay.tocando else m.replay.limpa()
	m.replay.pedido = false
	confere("o nocaute com ele vai para o replay", ruim == "", ruim)
