extends SceneTree
## Provas de saves estragados, opcoes erradas na linha de comando e memoria dos desenhos. Sem janela:
## godot --headless --path . -s res://ferramentas/testa_dados.gd -- --perfil teste_x
var m: Jogo
var falhas := 0


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	saves()
	final_verdadeiro()
	conquistas_novas()
	arquivo()
	opcoes()
	await memoria()
	for f in ["dados_progresso.cfg", "dados_progresso.cfg.estragado", "dados_x.cfg", "dados_x.json"]:
		if FileAccess.file_exists("user://" + f):
			DirAccess.remove_absolute("user://" + f)
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


func confere(nome: String, ok: bool, info := "") -> void:
	if not ok:
		falhas += 1
	print("%s  %s  %s" % ["ok   " if ok else "FALHA", nome, info])


## Cada valor do save trocado por algo do tipo errado: o jogo abre com o padrao no lugar.
func saves() -> void:
	var antes := m.perfil
	m.perfil = "dados_"
	for lixo in [null, 7, "texto", [1, 2], {"seo": "x", "nao_existe": [1], 3: 4}, {"seo": {"a": 1}}, -5, 1.5]:
		var cf := ConfigFile.new()
		for k in ["sineira", "dificuldade", "desafios", "torre", "torneios", "cores", "fenda"]:
			cf.set_value("jogo", k, lixo)
		cf.save("user://dados_progresso.cfg")
		m._load_progress()
		var ok := m.diff >= 0 and m.diff < Roster.DIFFS.size()
		for id in m.trials_done:
			ok = ok and m.trials_done[id] is Array
		for d in [m.torre_rec, m.torneio_rec, m.cor_pref]:
			for id in d:
				ok = ok and d[id] is int
		m.go_select()  # a tela que mais le o save
		confere("save com %s nao quebra" % type_string(typeof(lixo)), ok and m.mode == "select")
	confere("desafios bons continuam, os ruins saem", Desafios.le({"seo": [0, 2, 2, 99, "a", -1], "do": 3}) == {"seo": [0, 2]})
	var f := FileAccess.open("user://dados_progresso.cfg", FileAccess.WRITE)
	f.store_string("[jogo\nisto nao e um save = = {")
	f.close()
	m.trials_done = {}
	m._load_progress()
	confere("save ilegivel vira copia, sem perder o arquivo", FileAccess.file_exists("user://dados_progresso.cfg.estragado"))
	m.perfil = antes


func arquivo() -> void:
	var cf := ConfigFile.new()
	cf.set_value("a", "b", 1)
	confere("grava e confirma", Arquivo.grava(cf, "user://dados_x.cfg") and Arquivo.grava(cf, "user://dados_x.cfg") and not FileAccess.file_exists("user://dados_x.cfg.novo"))
	confere("avisa quando nao da para gravar", not Arquivo.grava(cf, "user://pasta_que_nao_existe/x.cfg"))
	confere("json ausente devolve nulo", Arquivo.json("res://nao_existe.json", TYPE_DICTIONARY) == null)
	var f := FileAccess.open("user://dados_x.json", FileAccess.WRITE)
	f.store_string("{\"a\": ")
	f.close()
	confere("json cortado devolve nulo", Arquivo.json("user://dados_x.json", TYPE_DICTIONARY) == null)
	confere("lutador sem arquivos usa a reserva", SpriteBody.load_data("nao_existe") == SpriteBody.load_data(SpriteBody.RESERVA))


func opcoes() -> void:
	var a := PackedStringArray(["--sel", "99", "-3", "--stage", "abc", "--shots"])
	confere("--sel acima do limite", Automacao.indice(a, "--sel", 0, 16) == 15)
	confere("--sel negativo", Automacao.indice(a, "--sel", 0, 16, 2) == 0)
	confere("--stage com letras", Automacao.indice(a, "--stage", 4, 17) == 4)
	confere("opcao sem valor", Automacao.texto(a, "--shots", "x") == "x")
	confere("opcao ausente", Automacao.indice(a, "--rival", -1, 16) == -1)


func memoria() -> void:
	m.go_select()
	for i in 20:
		await process_frame
	var presos := 0
	for d in Roster.LIST:
		presos += int(ResourceLoader.has_cached("res://assets/sprites/%s.png" % d.id))
	confere("a selecao nao segura todos os atlas", presos <= SpriteBody.GUARDADOS, "%d na memoria" % presos)
	for d in Roster.LIST:  # o recorte guardado e igual ao do atlas de hoje
		var a := SpriteBody.textura(d.id).get_image()
		var b := SpriteBody.portrait(d.id).get_image()
		for im in [a, b]:
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGBA8)
		var r := a.get_region(Rect2i(Vector2i(SpriteBody.centro_rosto(d.id)) - Vector2i(20, 20), Vector2i(40, 40)))
		var ok := true
		for y in 40:
			for x in 40:
				var p := r.get_pixel(x, y)
				var q := b.get_pixel(x, y)
				ok = ok and is_equal_approx(p.a, q.a) and (p.a == 0.0 or p.is_equal_approx(q))
		confere("rosto de %s igual ao atlas" % d.id, ok, "" if ok else "rode ferramentas/gera_rostos.gd")


## Conquistas da Fenda, da Equipe, da guarda e do final verdadeiro, e a roupa Reflexo.
func conquistas_novas() -> void:
	var q := m.conq
	var antes := m.perfil
	m.perfil = "dados_"
	var velho := ConfigFile.new()  # registro de antes: sem os campos novos
	velho.set_value("registro", "vitorias", 3)
	velho.set_value("registro", "marcas", {})
	velho.save("user://dados_progresso.cfg")
	q.carrega()
	confere("registro antigo abre com os campos novos zerados", q.d.quebras == 0 and q.d.equipes == 0 and q.d.vitorias == 3)
	var ruim := ConfigFile.new()
	ruim.set_value("registro", "quebras", "muitas")
	ruim.set_value("registro", "equipes", [1])
	ruim.set_value("jogo", "fenda", {"fechadas": "x", "recorde": [2], "seq": {}, "ultimo": 7})
	ruim.set_value("jogo", "cores", {"seo": 99, "do": -3, "park": "x"})
	ruim.save("user://dados_progresso.cfg")
	q.carrega()
	m._load_progress()
	q.fila.clear()
	var n := q.avalia()
	confere("registro estragado vira zero e nao da conquista nova", q.d.quebras == 0 and q.d.equipes == 0 and n == 0, str(q.d.feitas.keys()))
	var novas := {"fenda1": ["fenda", "fechadas", 1], "fenda_s": ["fenda", "recorde", 6800], "fenda7": ["fenda", "seq", 7], "quebra10": ["d", "quebras", 10],
		"equipe1": ["d", "equipes", 1], "solo3": ["marca", "solo", 1], "assist": ["marca", "assist", 1], "verdade1": ["vistos", "", 1], "verdade16": ["vistos", "", 16]}
	var erro := ""
	for id in novas:
		var x: Array = novas[id]
		q.d = Conquistas.PADRAO.duplicate(true)
		for passo in [x[2] - 1, x[2]]:
			m.fenda_rec = {"ultimo": Fenda.hoje()}
			m.historia.vistos = {}
			match x[0]:
				"fenda": m.fenda_rec[x[1]] = passo
				"d": q.d[x[1]] = passo
				"marca":
					if passo > 0:
						q.d.marcas[x[1]] = true
				"vistos":
					for i in passo:
						m.historia.vistos[Roster.LIST[i].id] = true
			q.avalia()
			if q.d.feitas.has(id) != (passo == x[2]):
				erro += " %s em %d" % [id, passo]
		q.fila.clear()
		if q.avalia() != 0 or not q.fila.is_empty():
			erro += " %s repetiu" % id
	confere("cada conquista nova dispara na meta, e uma vez so", erro == "", erro)
	m.historia.vistos = {}
	var presa := ""
	m.sel = [0, 0]
	m.cor_pref = {"seo": Cores.REFLEXO}
	if m.cor_de(0) != 0 or Cores.total(m, "seo") != 4:
		presa = "liberada sem ver"
	m.historia.vistos = {"seo": true}
	if m.cor_de(0) != Cores.REFLEXO or Cores.total(m, "seo") != 5 or Cores.total(m, "do") != 4 or m.cor_de(1) != 0:
		presa += " nao liberou so ele"
	confere("roupa Reflexo: so para quem viu o final verdadeiro", presa == "", presa)
	var feio := ""
	for d in Roster.LIST:
		var r := Cores.regras(d.id, Cores.REFLEXO)
		var p := Cores.pinta(Color(0.9, 0.2, 0.1, 0.5), r)
		if r.n != -1 or p.b <= p.r or p.a != 0.5 or Cores.nome(d.id, Cores.REFLEXO) != "Reflexo":
			feio += " " + d.id
	confere("roupa Reflexo: fria e com nome nos 16", feio == "", feio)
	q.d = Conquistas.PADRAO.duplicate(true)
	q.fila.clear()
	m.historia.vistos = {}
	m.fenda_rec = {}
	m.cor_pref = {}
	m.perfil = antes


## Textos do final verdadeiro e o que o save pode trazer no lugar da lista de quem ja viu.
func final_verdadeiro() -> void:
	var ruim := ""
	var vistas := {}
	for d in Roster.LIST:
		var t: Array = FinalVerdadeiro.TEXTOS.get(d.id, [])
		if t.size() != 3 or not Historia.REGRA.has(d.id):
			ruim += " %s incompleto" % d.id
			continue
		for i in 3:
			if t[i] == "" or t[i].length() > [110, 110, 260][i] or vistas.has(t[i]) or "—" in t[i] or "–" in t[i]:
				ruim += " %s[%d] %d" % [d.id, i, t[i].length()]
			vistas[t[i]] = true
	confere("final verdadeiro: 16 lutadores, textos completos e no tamanho", ruim == "" and FinalVerdadeiro.TEXTOS.size() == 16, ruim)
	var antes := m.perfil
	m.perfil = "dados_"
	var bons := true
	for lixo in [null, 7, "texto", ["seo"], {"seo": 1, "nao_existe": true, 3: true, "do": "sim", "park": false}]:
		var cf := ConfigFile.new()
		cf.set_value("jogo", "verdadeiro", lixo)
		cf.save("user://dados_progresso.cfg")
		m._load_progress()
		bons = bons and m.historia.vistos.is_empty()
	confere("lista estragada de finais vistos vira vazia", bons)
	m.historia.vistos = {"seo": true, "sori": true}
	m._save_progress()
	m.historia.vistos = {}
	m._load_progress()
	confere("quem viu o final verdadeiro fica no progresso", m.historia.vistos == {"seo": true, "sori": true}, str(m.historia.vistos))
	DirAccess.remove_absolute("user://dados_progresso.cfg")
	var velho := ConfigFile.new()
	velho.set_value("jogo", "sineira", true)
	velho.save("user://dados_progresso.cfg")
	m._load_progress()
	confere("save antigo abre sem a lista", m.boss_unlocked and m.historia.vistos.is_empty())
	m.perfil = antes
