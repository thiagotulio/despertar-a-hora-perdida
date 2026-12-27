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
