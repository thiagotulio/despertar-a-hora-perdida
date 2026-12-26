extends Node
## Despertar: A Hora Perdida — fluxo do jogo, luta, câmera e interface.

const STAGE_HALF := 12.0
const ROUND_TIME := 99.0
const CYAN := Color(0.35, 0.85, 1.0)

var fx: FX
var world: Node3D
var stage_root: Arena
var cam: Camera3D
var env_node: WorldEnvironment
var ui: CanvasLayer
var menu_ui: Control
var golpe_som: SonsGolpe  # sons de soco, chute, lamina, defesa e queda
var tela_ui: Control  # raiz das telas de scripts/telas: ocupa a janela toda
var hud: Control
var overlay: Control
var font: Font        # textos corridos
var font_bold: Font   # letra do jogo (arte_2d/fonte/gera.cjs): titulos, nomes e numeros
var font_corte: Font  # a mesma, inclinada: impacto
var sfx_players: Array = []
var vozes: Vozes
var sfx_streams := {}
var music: AudioStreamPlayer

var mode := "title"
var ctl: Controle
var aj: Ajustes
var tela: Tela = null  # tela de menu aberta (scripts/telas)
var perfil := ""       # --perfil nome: testes usam outros arquivos de progresso e ajustes
var game_mode := 0  # 0 = vs CPU, 1 = 2 jogadores, 2 = CPU vs CPU, 3 = historia, 4 = treino, 5 = desafios, 6 = torre
var torre: Torre = null
var torre_rec := {}   # lutador -> andares vencidos
var torneio: Torneio = null  # game_mode 8; existe desde a selecao
var torneio_rec := {}  # lutador -> titulos
var est := [{}, {}]   # numeros da luta, por lado
var golpe_lbl := [null, null]
var diff := 1
var story_step := 0
var story_foes: Array = []
var boss_unlocked := false
var dummy_mode := 0  # treino: veja Treino.BONECO
var dummy_ai: FighterAI
var train_dmg := 0.0
var train_hits := 0
var train_t := 0.0
var treino: Treino = null  # so no game_mode 4
var base_speed := 1.0
var perfects := 0
var filme = null
var replay: Replay  # nocaute final em camera lenta
var pagina: Pagina  # pagina de manhwa antes do resultado
var throws := 0
var bursts := 0
var chases := 0
var walls := 0
var contras := 0
var despertares := 0
var trial: Desafios = null
var trials_done := {}
var conq: Conquistas  # conquistas e registro do jogador
var aula: Tutorial = null  # tutorial (game_mode 7)
var music_name := ""
const MUSIC_DB := {"menu": -1.0, "rooftop": 0.0, "pier": -1.0, "workshop": 1.0, "market": 0.0, "dungeon": 0.0, "belfry": -1.0, "vitoria": 1.0}
var sprite_light: Array = [Color.WHITE, Color.WHITE, 1.0, 0.5]  # tom, cor e lado da luz da arena, forca
var sel := [0, 3]
var sel_locked := [false, false]
var cor := [0, 0]        # cor da roupa de cada lado (scripts/cores.gd)
var cor_pref := {}       # ultima cor que o jogador usou com cada lutador
var stage_idx := 0
var fighters: Array = []
var hazards: Array = []
var clock := 0.0
var round_num := 1
var round_state := "intro"
var round_t := 0.0
var timer := ROUND_TIME
var hitstop := 0.0
var shake_amp := 0.0
var ult_freeze := 0.0
var ult_user: Fighter = null
var paused := false
var pausa_quem := 0
var match_winner: Fighter = null
var cam_target := Vector3.ZERO
var cam_look := Vector3.ZERO
var title_fighters: Array = []

# HUD
var placar: HudLuta
var combo_lbl: Array = []
var combo_t := [0.0, 0.0]
var anuncio_tw: Tween
var announce_lbl: HudLuta.Impacto
var sys_panel: PanelContainer
var sys_lbl: Label
var cutin: Control
var flash_rect: ColorRect
var dim_rect: ColorRect
var quadro: ColorRect   # quadro de impacto (shaders/quadro.gdshader)
var quadro_tw: Tween
var quadro_fundo: MeshInstance3D
var quadro_de: Fighter
var cam_gira := 0.0

# testes automáticos
var auto_shots := ""
var auto_mode := ""
var auto_t := 0.0
var auto_idx := 0


func _ready() -> void:
	randomize()
	var ar := OS.get_cmdline_user_args()
	if ar.find("--perfil") >= 0:
		perfil = "teste_%s_" % ar[ar.find("--perfil") + 1]
	for i in ar.size():
		if ar[i] in ["--autofight", "--posetest", "--menus", "--showcase", "--historia", "--torre", "--torneio", "--treino", "--filme", "--video", "--desafios", "--alinhar", "--duelo", "--novos"]:
			auto_mode = ar[i]
	aj = Ajustes.new()
	aj.m = self
	add_child(aj)
	ctl = Controle.new()
	ctl.m = self
	add_child(ctl)
	ctl.prepara()
	ctl.desconectou.connect(_pad_caiu)
	_fontes()
	fx = FX.new()
	add_child(fx)
	world = Node3D.new()
	add_child(world)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.far = 400.0
	add_child(cam)
	env_node = WorldEnvironment.new()
	add_child(env_node)
	_setup_audio()
	ui = CanvasLayer.new()
	add_child(ui)
	var theme := Theme.new()
	var ft := FontVariation.new()  # so nos rotulos: desce o texto para a mesma linha da letra do jogo
	ft.base_font = font
	ft.baseline_offset = 0.2
	theme.default_font = ft
	theme.default_font_size = 22
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.theme = theme
	ui.add_child(root_ctrl)
	quadro = ColorRect.new()
	quadro.set_anchors_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.material = ShaderMaterial.new()
	quadro.material.shader = preload("res://shaders/quadro.gdshader")
	quadro.visible = false
	root_ctrl.add_child(quadro)
	dim_rect = ColorRect.new()
	dim_rect.color = Color(0, 0, 0, 0)
	dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(dim_rect)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(hud)
	menu_ui = Control.new()
	menu_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(menu_ui)
	tela_ui = Control.new()
	tela_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(tela_ui)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(overlay)
	for c in [hud, menu_ui, overlay]:  # desenhados em 1600 de largura: ficam no meio nas telas ultralargas
		c.anchor_left = 0.5
		c.anchor_right = 0.5
		c.offset_left = -800
		c.offset_right = 800
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(flash_rect)

	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--shots" and i + 1 < args.size():
			auto_shots = args[i + 1]
		if args[i] in ["--autofight", "--posetest", "--menus", "--showcase", "--historia", "--torre", "--torneio", "--treino", "--filme", "--video", "--desafios", "--alinhar"]:
			auto_mode = args[i]
		if args[i] == "--speed" and i + 1 < args.size():
			base_speed = float(args[i + 1])
			Engine.max_physics_steps_per_frame = 64
			Engine.physics_ticks_per_second = int(60 * base_speed)  # mantem o passo de 1/60 s: a luta acelerada e identica
	Engine.time_scale = base_speed
	_load_progress()
	aj.carrega()
	conq = Conquistas.new(self)
	add_child(conq)
	replay = Replay.new(self)
	add_child(replay)
	pagina = Pagina.new(self)
	add_child(pagina)
	for i in args.size():
		if args[i] == "--duelo" and i + 4 < args.size():
			auto_mode = "--video"
			duel_seed = int(args[i + 4])
			VIDEO = [[0.0, "selecao"], [3.0, int(args[i + 1]), int(args[i + 2]), int(args[i + 3])]]
	for i in args.size():
		if args[i] == "--novos" and i + 1 < args.size():  # montagem: selecao e luta de cada dupla nova
			auto_mode = "--video"
			duel_seed = int(args[i + 1])
			montage = true
			VIDEO = [[0.0, "titulo"]]
			var at := 2.0
			for d in [[9, 13, 15], [11, 10, 13], [14, 12, 14]]:
				VIDEO.append([at, "selecao", d[0], d[1]])
				VIDEO.append([at + 2.4, d[0], d[1], d[2]])
				at += 27.0
	if auto_mode == "--posetest":
		_pose_test()
	elif auto_mode == "--showcase":
		_showcase()
	elif auto_mode == "--autofight":
		game_mode = 2
		sel = [randi() % n_play(), randi() % n_play()]
		stage_idx = randi() % Roster.STAGES.size()
		for i in args.size():
			if args[i] == "--sel" and i + 2 < args.size():
				sel = [int(args[i + 1]), int(args[i + 2])]
			if args[i] == "--stage" and i + 1 < args.size():
				stage_idx = int(args[i + 1])
		start_match()
	elif auto_mode in ["--historia", "--torre", "--torneio", "--treino", "--filme", "--desafios", "--alinhar"]:
		_auto_start(args)
	else:
		go_title()
	if args.find("--roteiro") >= 0:
		var rt := Roteiro.new()
		rt.m = self
		add_child(rt)
		rt.roda(args[args.find("--roteiro") + 1])


# ================================================================== entrada

func human_input(p: int) -> Dictionary:
	return treino.filtra(ctl.luta(p)) if treino else ctl.luta(p)


# ================================================================== áudio

func _setup_audio() -> void:
	aj.prepara_audio()
	vozes = Vozes.new(self)
	add_child(vozes)
	var names := ["hit_light", "hit_heavy", "block", "slash", "jump", "magic", "beam", "boom", "meter_full", "menu_move", "menu_ok", "system", "ko", "shadow", "gong", "slash_hit", "wall", "burst", "perfect", "miau", "rugido", "choque",
		"desperta", "desperta_fim", "contra", "impacto", "rola", "voz_round1", "voz_round2", "voz_round3", "voz_lute", "voz_ko", "voz_perfeito", "voz_despertar", "voz_tempo", "voz_final"]
	for m in Roster.MODS.values():
		names.append_array(m.SONS)
	golpe_som = SonsGolpe.new(self)
	names.append_array(SonsGolpe.nomes())
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx_streams[n] = load(path)
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		sfx_players.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Musica"
	add_child(music)


## Troca a musica com uma passagem curta; a mesma musica continua de onde estava.
func play_music(n: String) -> void:
	if n == music_name:
		return
	music_name = n
	var old := music
	if old.playing:
		var tw := old.create_tween()
		tw.tween_property(old, "volume_db", -60.0, 0.5 * base_speed)
		tw.tween_callback(old.queue_free)
	else:
		old.queue_free()
	music = AudioStreamPlayer.new()
	music.bus = "Musica"
	add_child(music)
	var path := "res://assets/audio/mus_%s.wav" % n
	if n == "" or not ResourceLoader.exists(path):
		return
	var st: AudioStreamWAV = load(path)
	if n != "vitoria":
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
	music.stream = st
	_music_vol()
	music.play()


func _music_vol() -> void:
	if "--semmusica" in OS.get_cmdline_user_args():  # gravar so com os efeitos
		music.volume_db = -80.0
		return
	music.volume_db = -9.0 + float(MUSIC_DB.get(music_name, 0.0))  # o volume do jogador fica no canal Musica


func sfx(n: String, db := 0.0, pitch_var := 0.08, pitch := 1.0) -> void:
	if not sfx_streams.has(n):
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx_streams[n]
			p.bus = "Interface" if n in ["menu_move", "menu_ok", "system"] else "Vozes" if n.begins_with("voz_") else "Efeitos"
			p.volume_db = db - 4.0
			p.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
			p.play()
			return


# ================================================================== cenário

func load_stage(idx: int) -> void:
	if stage_root:
		stage_root.queue_free()
	var id: String = Roster.STAGES[idx].id
	stage_root = Arena.new()
	world.add_child(stage_root)
	sprite_light = Arena.info(id).sprite
	env_node.environment = stage_root.setup(id)


func clear_fighters() -> void:
	replay.limpa()
	for f in fighters:
		f.queue_free()
	fighters.clear()
	for f in title_fighters:
		f.queue_free()
	title_fighters.clear()
	limpa_golpes()


## Tira da luta projeteis, golpes marcados e os desenhos deles.
func limpa_golpes() -> void:
	for h in hazards:
		if is_instance_valid(h.node):
			h.node.queue_free()
	hazards.clear()
	get_tree().call_group("relogio", "queue_free")


func make_fighter(idx: int, p: int) -> Fighter:
	var f := Fighter.new()
	world.add_child(f)
	var c: int = cor[p]
	if p == 1 and sel[0] == sel[1] and c == cor[0]:  # iguais: o segundo troca de roupa, so nesta luta
		c = (cor[0] + 1) % Cores.TOTAL
	f.cor = c if mode != "title" else 0
	f.setup(self, Roster.LIST[idx], p)
	return f


# ================================================================== menus

func clear_menu() -> void:
	if vozes and mode in ["dialog", "results"]:  # saiu da tela: a fala dela para
		vozes.cala()
	if tela:
		tela.fechar()
		tela = null
	for c in menu_ui.get_children() + tela_ui.get_children():
		c.queue_free()


## Abre uma tela de scripts/telas no lugar da atual. nome = novo mode; vazio mantem (menus por cima da luta).
func abre(t: Tela, nome := "") -> void:
	clear_menu()
	if nome != "":
		mode = nome
	t.m = self
	t.raiz = Control.new()
	t.raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela_ui.add_child(t.raiz)
	tela = t
	t.abrir()


## Escurece o fundo atras dos menus para o texto ficar legivel.
func shade(a := 0.5) -> void:
	shade_in(menu_ui, a)


func shade_in(pai: Control, a := 0.5) -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.07, a)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(bg)


func _fontes() -> void:
	var texto := SystemFont.new()
	texto.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
	font = texto
	var sobra := SystemFont.new()  # simbolos que a letra do jogo nao tem
	sobra.font_names = PackedStringArray(["Segoe UI Black", "Segoe UI Symbol", "Arial Black"])
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fontes/despertar.ttf")
	fv.fallbacks = [sobra]
	font_bold = fv
	var fc := FontVariation.new()
	fc.base_font = fv.base_font
	fc.fallbacks = [sobra]
	fc.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
	font_corte = fc


func lbl(parent: Control, text: String, size: int, pos: Vector2, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, width := 0.0, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	if bold:
		l.add_theme_font_override("font", font_bold)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(3, size / 7))
	l.horizontal_alignment = align
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	if width > 0.0:  # depois de ligar a quebra, senao a linha inteira conta como largura minima
		l.size.x = width
	return l


func sys_style(col := CYAN, alpha := 0.85) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.05, 0.12, alpha)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	sb.shadow_color = Color(col.r, col.g, col.b, 0.22)
	sb.shadow_size = 8
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


func sys_window(parent: Control, title: String, body: String, pos: Vector2, w: float, col := CYAN) -> PanelContainer:
	var pc := PanelContainer.new()
	var cx := HudLuta.Janela.new()
	cx.cor = col
	cx.content_margin_left = 26
	cx.content_margin_right = 26
	cx.content_margin_top = 12
	cx.content_margin_bottom = 16
	pc.add_theme_stylebox_override("panel", cx)
	pc.position = pos
	pc.custom_minimum_size = Vector2(w, 0)
	var vb := VBoxContainer.new()
	pc.add_child(vb)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", font_bold)
	t.add_theme_font_size_override("font_size", 25)
	t.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.25))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var line := ColorRect.new()
	line.color = Color(col.r, col.g, col.b, 0.5)
	line.custom_minimum_size = Vector2(0, 2)
	vb.add_child(line)
	var b := Label.new()
	b.text = body
	b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(b)
	parent.add_child(pc)
	return pc


func go_title() -> void:
	vozes.cala()
	mode = "title"
	play_music("menu")
	paused = false
	Engine.time_scale = base_speed
	clear_hud()
	clear_menu()
	clear_fighters()
	load_stage(0)
	var a := make_fighter(0, 0)
	a.position = Vector3(-1.6, 0, 0)
	a.facing = 1
	var b := make_fighter(3, 1)
	b.position = Vector3(1.6, 0, 0)
	b.facing = -1
	a.opp = b
	b.opp = a
	a.meter = 100.0
	b.meter = 100.0
	title_fighters = [a, b]
	abre(TelaTitulo.new(), "title")


func go_mode() -> void:
	torneio = null
	paused = false
	play_music("menu")
	abre(TelaMenu.new(), "mode")


func escolhe_modo(g: int) -> void:
	game_mode = g
	cor = [0, 0]  # tutorial e CPU x CPU nao passam pela selecao: nada de roupa da luta anterior
	if g == 7:  # sempre a mesma dupla, sem passar pela selecao
		sel = [0, 3]
		stage_idx = Roster.HOME[0]
		start_match()
	elif g == 2:
		sel = [randi() % n_play(), randi() % n_play()]
		go_stage()
	elif g == 8:
		abre(TelaTorneio.new(), "torneio")
	else:
		go_select()


## As telas abaixo aceitam para onde voltar (da pausa, voltam para a pausa).
func go_help(volta := Callable()) -> void:
	abre(TelaAjuda.new(volta), "" if paused else "help")


func go_options(volta := Callable()) -> void:
	abre(TelaAjustes.new(volta), "" if paused else "options")


func go_controls(volta := Callable()) -> void:
	abre(TelaControles.new(volta), "" if paused else "options")


func go_tipo(volta := Callable()) -> void:
	abre(TelaTipo.new(volta), "" if paused else "options")


func sair() -> void:
	_save_progress()
	aj.salva()
	get_tree().quit()


func trial_saved(i: int) -> void:
	var id: String = fighters[0].data.id
	var l: Array = trials_done.get(id, [])
	if not i in l:
		l.append(i)
	trials_done[id] = l
	_save_progress()
	conq.avalia()


func training() -> bool:
	return game_mode in [4, 5, 7]


func go_select() -> void:
	play_music("menu")
	torre = null
	if torneio:
		torneio.na_selecao()
	sel_locked = [false, game_mode in [3, 5, 6, 8]]
	sel = [sel[0] % n_play(), sel[1] % n_play()]
	cor = [cor_de(0), 0]
	clear_fighters()
	clear_hud()
	if stage_root == null:
		load_stage(0)
	abre(TelaSelecao.new(), "select")


## Quantas cartas por fileira: uma fileira ate 10, duas ou mais acima disso.
func grid_cols(n: int) -> int:
	return n if n <= 10 else ceili(n / 2.0) if n <= 20 else 10


## Anda numa grade: lados percorrem a lista toda, cima e baixo trocam de fileira.
func grid_move(i: int, n: int, dx: int, dy: int) -> int:
	if dx != 0:
		return posmod(i + dx, n)
	var cols := grid_cols(n)
	var rows := ceili(n / float(cols))
	return mini(posmod(i / cols + dy, rows) * cols + i % cols, n - 1)


## Cor que o jogador deixou neste lutador; o lado 2 so herda a dele em 2 jogadores.
func cor_de(p: int) -> int:
	return clampi(int(cor_pref.get(Roster.LIST[sel[p]].id, 0)), 0, Cores.TOTAL - 1) if p == 0 else 0


func n_play() -> int:
	return Roster.LIST.size() if boss_unlocked or auto_mode != "" else Roster.BOSS


func _load_progress() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://%sprogresso.cfg" % perfil) == OK:
		boss_unlocked = cf.get_value("jogo", "sineira", false)
		diff = clampi(cf.get_value("jogo", "dificuldade", 1), 0, Roster.DIFFS.size() - 1)
		trials_done = cf.get_value("jogo", "desafios", {})
		var tr: Variant = cf.get_value("jogo", "torre", {})
		torre_rec = tr if tr is Dictionary else {}
		torneio_rec = Torneio.le(cf.get_value("jogo", "torneios", {}))
		var cp: Variant = cf.get_value("jogo", "cores", {})
		cor_pref = cp if cp is Dictionary else {}


func _save_progress() -> void:
	if auto_mode != "":
		return
	var cf := ConfigFile.new()
	cf.load("user://%sprogresso.cfg" % perfil)
	cf.set_value("jogo", "sineira", boss_unlocked)
	cf.set_value("jogo", "dificuldade", diff)
	cf.set_value("jogo", "desafios", trials_done)
	cf.set_value("jogo", "torre", torre_rec)
	cf.set_value("jogo", "torneios", torneio_rec)
	cf.set_value("jogo", "cores", cor_pref)
	conq.grava(cf)
	cf.save("user://%sprogresso.cfg" % perfil)


func go_diff() -> void:
	abre(TelaDificuldade.new(), "diff")


func dificuldade_ok() -> void:
	if torneio:
		torneio.comeca()
	elif game_mode == 3:
		start_story()
	else:
		go_stage()


# ------------------------------------------------------------------ historia

func start_story() -> void:
	_save_progress()
	story_step = 0
	story_foes = Roster.story_foes(sel[0])
	go_dialog()


func go_dialog() -> void:
	mode = "dialog"
	play_music("menu")
	clear_hud()
	clear_menu()
	clear_fighters()
	sel[1] = story_foes[story_step]
	stage_idx = Roster.HOME[sel[1]]
	load_stage(stage_idx)
	var a := make_fighter(sel[0], 0)
	a.position = Vector3(-1.15, 0, 0)
	var b := make_fighter(sel[1], 1)
	b.position = Vector3(1.15, 0, 0)
	b.facing = -1
	a.opp = b
	b.opp = a
	title_fighters = [a, b]
	a.visible = false
	b.visible = false
	var pa := _art(menu_ui, a.data.id, 3.0, false, a.cor)
	pa.position = Vector2(400 - pa.size.x * 0.5, 800 - pa.size.y)
	var pb := _art(menu_ui, b.data.id, 3.0, true, b.cor)
	pb.position = Vector2(1200 - pb.size.x * 0.5, 800 - pb.size.y)
	var faixa := ColorRect.new()  # para o texto nao brigar com o cenario
	faixa.color = Color(0.0, 0.01, 0.04, 0.72)
	faixa.position = Vector2(-800, 0)
	faixa.size = Vector2(3200, 168 if story_step == 0 else 92)
	menu_ui.add_child(faixa)
	lbl(menu_ui, "CAPÍTULO %d DE %d  •  %s" % [story_step + 1, story_foes.size(), Roster.STAGES[stage_idx].name], 30, Vector2(0, 40), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	sys_window(menu_ui, b.data.name + "  •  " + b.data.title, "“" + Encontros.fala_rival(a.data.id, b.data.id) + "”", Vector2(960, 585), 580, b.data.color)
	sys_window(menu_ui, a.data.name + "  •  " + a.data.title, "“" + Encontros.fala_heroi(a.data.id, b.data.id) + "”", Vector2(60, 670), 580, a.data.color)
	if story_step == 0:  # o narrador conta por que ele subiu
		lbl(menu_ui, Roster.MOTIVE[a.data.id], 25, Vector2(250, 92), a.data.color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1100)
	Encontros.toca(vozes, a.data.id, b.data.id, story_step == 0)
	ctl.dicas(menu_ui, [["ok", "lutar"], ["back", "abandona"]], 850)


func _story_continue() -> void:
	if match_winner == null or match_winner.pid != 0:
		start_match()
		return
	story_step += 1
	if story_step < story_foes.size():
		go_dialog()
	else:
		go_ending()


func go_ending() -> void:
	vozes.cala()
	mode = "ending"
	play_music("menu")
	clear_hud()
	clear_menu()
	clear_fighters()
	var news := not boss_unlocked
	boss_unlocked = true
	_save_progress()
	conq.fim_historia()
	load_stage(2)
	var a := make_fighter(sel[0], 0)
	a.set_state("win")
	title_fighters = [a]
	lbl(menu_ui, "FIM", 90, Vector2(0, 40), a.data.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var txt: String = Roster.ENDING[a.data.id]
	if news:
		txt += "\n\n[ BAEK SO-RI foi liberada na seleção ]"
	sys_window(menu_ui, "[ SISTEMA ] A hora voltou", txt, Vector2(400, 620), 800, a.data.color)
	vozes.fala([[a.data.id, "fim"]])
	ctl.dicas(menu_ui, [["ok", "volta ao título"]], 856)


# ------------------------------------------------------------------ treino

func _dummy_input(f: Fighter, dt: float) -> Dictionary:
	if aula:
		return aula.boneco(dt)
	return treino.boneco(f, dt) if treino else {}


func _train_tick(dt: float) -> void:
	if treino:
		treino.tique(dt)
		return
	train_t += dt
	fighters[0].meter = 100.0
	if train_t > 1.6:
		for f in fighters:
			f.hp = move_toward(f.hp, f.max_hp, f.max_hp * dt * 2.0)


func go_stage() -> void:
	mode = "stage"
	_draw_stage()


func _draw_stage() -> void:
	clear_menu()
	load_stage(stage_idx)
	var st: Dictionary = Roster.STAGES[stage_idx]
	var cols := grid_cols(Roster.STAGES.size())
	var rows := ceili(Roster.STAGES.size() / float(cols))
	lbl(menu_ui, "ESCOLHA A ARENA", 46, Vector2(0, 40), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	sys_window(menu_ui, "[ SISTEMA ] Portal detectado", "◀   " + st.name + "   ▶\n" + st.desc, Vector2(500, 600.0 - (rows - 1) * 86.0), 600)
	ctl.dicas(menu_ui, [["dir", "escolhe"], ["ok", "entrar"], ["back", "volta"]], 862)
	for i in Roster.STAGES.size():
		var on := i == stage_idx
		var fr := Panel.new()
		fr.add_theme_stylebox_override("panel", sys_style(CYAN if on else Color(0.3, 0.4, 0.5), 0.9))
		var gap := 1500.0 / cols
		var in_row: int = mini(cols, Roster.STAGES.size() - i / cols * cols)
		fr.position = Vector2(804 - in_row * gap * 0.5 + i % cols * gap, 862 - (rows - i / cols) * 86)
		fr.size = Vector2(gap - 8.0, 78)
		menu_ui.add_child(fr)
		var th := TextureRect.new()
		th.texture = Arena.picture(Roster.STAGES[i].id)
		th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		th.position = fr.position + Vector2(5, 5)
		th.size = fr.size - Vector2(10, 10)
		th.modulate = Color.WHITE if on else Color(0.5, 0.5, 0.55)
		menu_ui.add_child(th)


func _process(delta: float) -> void:
	clock += delta
	var n := ctl.nav()
	if tela:
		var t := tela
		t.tick(delta)
	else:
		match mode:
			"dialog":
				if n.ok:
					sfx("system")
					start_match()
				elif n.back:
					go_title()
			"ending":
				if n.ok or n.back:
					sfx("menu_ok")
					go_title()
			"stage":
				if n.dir != Vector2i.ZERO:
					stage_idx = grid_move(stage_idx, Roster.STAGES.size(), n.dir.x, n.dir.y)
					sfx("menu_move", -6.0)
					_draw_stage()
				elif n.ok:
					sfx("system")
					start_match()
				elif n.back:
					_back_to_select()
			"fight":
				if not replay.tocando:
					_fight_menu_input()
	if mode in ["title", "select", "mode", "help", "options", "stage", "diff", "dialog", "ending"]:
		for f in title_fighters:
			f.st_time += delta
			f.animate(delta)
	if replay.tocando:
		replay.passo(delta)
	else:
		_update_camera(delta)
	if quadro.visible:
		_quadro_foco()
	_update_hud(delta)
	if auto_mode != "":
		_auto_step(delta)


## Os dois lados escolhidos: segue para a dificuldade, a arena ou direto para a luta.
func selecao_ok() -> void:
	if torneio:
		go_diff()
		return
	match game_mode:
		5:
			sel[1] = 3 if sel[0] != 3 else 1
			stage_idx = Roster.HOME[sel[0]]
			start_match()
		6: comeca_torre()
		0, 3: go_diff()
		_: go_stage()


func comeca_torre() -> void:
	game_mode = 6
	torre = Torre.new(self)
	sobe_torre()


## Entra no andar atual da Torre.
func sobe_torre() -> void:
	sel[1] = torre.rival
	stage_idx = Roster.HOME[sel[1]]
	start_match()


## Rounds para vencer a luta.
func alvo() -> int:
	return 1 if game_mode == 6 else 2


# ================================================================== partida

func start_match() -> void:
	mode = "fight"
	paused = false
	if game_mode != 6:
		torre = null
	Engine.time_scale = base_speed
	clear_menu()
	clear_fighters()
	load_stage(stage_idx)
	var a := make_fighter(sel[0], 0)
	var b := make_fighter(sel[1], 1)
	a.opp = b
	b.opp = a
	if game_mode == 2:
		a.controller = FighterAI.new(0.7)
	elif auto_mode in ["--historia", "--torre"]:
		a.controller = FighterAI.new(1.0)
	if game_mode != 1:
		b.controller = FighterAI.new(Roster.DIFFS[diff].level if game_mode in [0, 3] else torre.nivel() if game_mode == 6 else 0.7)
	if game_mode == 8:
		torneio.arma(a, b)
	if training():
		dummy_mode = 0
		b.dummy = true
		dummy_ai = b.controller
		train_dmg = 0.0
		train_hits = 0
	if game_mode == 3 and sel[1] == Roster.BOSS:
		b.max_hp = 1250.0
	fighters = [a, b]
	vozes.cala()
	vozes.prepara([a.data.id, b.data.id])
	if game_mode == 6:
		torre.arma(a, b)
	for p in 2:
		est[p] = {"dano": 0.0, "golpes": 0, "combo": 0, "perfeitas": 0, "supremas": 0, "contras": 0, "neste": 0.0}
	hitstop = 0.0
	ult_freeze = 0.0
	ult_user = null
	round_num = 1
	match_winner = null
	build_hud()
	play_music("sori" if game_mode in [3, 6] and sel[1] == Roster.BOSS else Roster.STAGES[stage_idx].get("music", Roster.STAGES[stage_idx].id))  # a chefe tem tema proprio na historia e na torre
	start_round()
	trial = Desafios.new(self) if game_mode == 5 else null
	aula = Tutorial.new(self) if game_mode == 7 else null


func start_round() -> void:
	round_state = "intro"
	round_t = 0.0
	timer = ROUND_TIME
	Engine.time_scale = base_speed
	fighters[0].reset_round(-2.4, 1)
	fighters[1].reset_round(2.4, -1)
	if game_mode == 6:
		torre.entra(fighters[0], fighters[1])
	limpa_golpes()
	var opp_name: String = fighters[1].data.name
	if game_mode == 6:
		var g: String = "GUARDIÃO %s\n" % torre.afixo if torre.guardiao() else ""
		show_system("[ TORRE ]  Andar %d" % torre.andar, g + "Derrote %s." % opp_name, 2.2, Color(1.0, 0.45, 0.35) if g != "" else CYAN)
	elif not game_mode in [5, 7]:  # no desafio ja ha a janela do combo
		show_system("[ MISSÃO ]  Round %d" % round_num, "Derrote %s." % opp_name if game_mode in [0, 3] else "Complete a sequência" if game_mode == 5 else "Treino livre" if game_mode == 4 else "%s  vs  %s" % [fighters[0].data.name, opp_name])
	sfx("system")


func _fight_menu_input() -> void:
	var q := ctl.pausa()
	if q >= 0:
		pausa_quem = q
		go_pause()
	elif ctl.nav().extra and round_state == "fight":
		if game_mode == 5 and trial and not trial.demo:
			trial.start_demo()
		elif game_mode == 7 and aula:
			aula.pula()


func go_pause() -> void:
	replay.acaba()
	paused = true
	abre(TelaPausa.new())


func despausa() -> void:
	paused = false
	clear_menu()


func reinicia_luta() -> void:
	paused = false
	start_match()


func sai_da_luta(menu_principal: bool) -> void:
	paused = false
	Engine.time_scale = base_speed  # podia estar na camera lenta do K.O.
	if menu_principal:
		clear_hud()
		clear_fighters()
		go_title()
		go_mode()
	else:
		_back_to_select()


func _pad_caiu(p: int) -> void:
	if mode == "fight" and not paused and auto_mode == "" and p < fighters.size() and fighters[p].controller == null and not fighters[p].dummy:
		pausa_quem = p
		go_pause()


## Desenhos animados por tween que precisam andar junto com o golpe (grupo "relogio"): param na pausa e no congelamento.
func _relogio() -> void:
	var pm := Node.PROCESS_MODE_DISABLED if paused or hitstop > 0.0 or ult_freeze > 0.0 else Node.PROCESS_MODE_INHERIT
	for n in get_tree().get_nodes_in_group("relogio"):
		n.process_mode = pm


func _physics_process(delta: float) -> void:
	_relogio()
	if (mode != "fight" and mode != "results") or paused or replay.tocando or treino and treino.segura():
		return
	replay.grava(delta)
	for i in fighters.size():
		var f: Fighter = fighters[i]
		f.inp = {}
		# no congelamento do impacto e das supremas os botoes continuam valendo
		if f.controller == null and not f.dummy and not (trial and trial.demo) and round_state == "fight" and (hitstop > 0.0 or ult_freeze > 0.0):
			f.inp = human_input(i)
			f.feed()
			for k in ["jump", "dash"]:  # estes nao passam pelo buffer: saem no primeiro passo livre
				if f.inp.get(k):
					f.espera[k] = f.inp[k]
	if hitstop > 0.0:
		hitstop -= delta
		for f in fighters:
			f.animate(0.0)
		return
	if ult_freeze > 0.0:
		ult_freeze -= delta
		ult_user.animate(delta)
		if ult_freeze <= 0.0:
			_end_ult_cutin()
		return
	round_t += delta
	if filme:
		filme.tick(delta)
	match round_state:
		"intro":
			if round_t > 0.25 and round_t - delta <= 0.25:
				if not game_mode in [5, 7]:  # nos desafios, taparia a sequencia de botoes
					announce("ANDAR %d" % torre.andar if game_mode == 6 else "ROUND FINAL" if round_final() else "ROUND %d" % round_num, Color.WHITE, 322.0, 0.72)
					if game_mode != 6:
						sfx("voz_final" if round_final() else "voz_round%d" % round_num, 3.0, 0.0)
				sfx("gong", -6.0, 0.0)
			if round_t > 1.7 and round_t - delta <= 1.7:
				announce("LUTE!", Color(1.0, 0.85, 0.3), 668.0 if game_mode == 7 else 322.0, 0.72)
				sfx("voz_lute", 3.0, 0.0)
				sfx("boom", -10.0)
			if round_t >= 2.0:
				round_state = "fight"
				for f in fighters:
					f.set_state("idle")
		"fight":
			if not training():
				timer -= delta
			for i in 2:
				var f: Fighter = fighters[i]
				if f.dummy:
					f.inp = _dummy_input(f, delta)
				elif i == 0 and trial and trial.demo:
					f.inp = trial.demo_input()
				elif f.controller != null:
					f.inp = f.controller.get_input(f, self, delta)
				else:
					f.inp = human_input(i)
					f.inp.merge(f.espera, true)
				f.espera.clear()
			if training():
				_train_tick(delta)
			if trial:
				trial.tick(delta)
			if aula:
				aula.tick(delta)
			if timer <= 0.0:
				timer = 0.0
				_time_over()
		"ko":
			if round_t > 0.75 and Engine.time_scale < base_speed:
				Engine.time_scale = base_speed
			if round_t >= 2.7:
				_after_ko()
		"over":
			if round_t >= (1.7 if game_mode == 6 else 2.6) and mode == "fight":
				go_results()
	for f in fighters:
		f.tick(delta)
	_push_apart()
	_update_hazards(delta)
	for f in fighters:
		f.animate(delta)
	if round_state == "fight":
		for f in fighters:
			if f.hp <= 0.0:
				_on_ko(f)
				break


func _push_apart() -> void:
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]
	# câmera: não deixa se afastarem demais, nem com um deles no chao: juntar depois daria um tranco
	var sep := b.position.x - a.position.x
	if absf(sep) > 13.0:
		var excess := (absf(sep) - 13.0) * 0.5 * signf(sep)
		a.position.x += excess
		b.position.x -= excess
	if a.state in ["down", "ko"] or b.state in ["down", "ko"]:
		return
	if a.state == "getup" and a.rola != 0 or b.state == "getup" and b.rola != 0:
		return  # quem rola passa por tras
	var dx := b.position.x - a.position.x
	if absf(dx) < 0.7 and absf(a.position.y - b.position.y) < 1.4:
		var push := (0.7 - absf(dx)) * 0.5
		var s := signf(dx) if dx != 0.0 else float(a.facing)
		a.position.x -= s * push
		b.position.x += s * push
	for f in fighters:
		f.position.x = clampf(f.position.x, -STAGE_HALF, STAGE_HALF)


func apply_hit(att: Fighter, def: Fighter, m: Dictionary, last: bool, dir: int) -> String:
	if def.invuln > 0.0 or def.state in ["down", "ko", "getup", "held"] or round_state != "fight":
		return ""
	var dmg: float = m.get("last_dmg", m.dmg) if last else m.dmg
	dmg *= att.data.power * (1.25 if att.boost > 0.0 else 1.0) * (1.2 if att.desperto_t > 0.0 else 1.0)
	if att.controller != null and not att.dummy and game_mode in [0, 3]:
		dmg *= Roster.DIFFS[diff].dmg if att.pid == 1 else 1.0
	if game_mode == 8:
		dmg *= torneio.dano(att)
	var kb: float = m.get("last_kb", m.kb) if last else m.kb
	var launch: float = m.get("last_launch", m.launch) if last else m.launch
	var hit_y := def.position.y + 1.2
	var spark_pos := Vector3(def.position.x - dir * 0.25, hit_y, 0.3)
	if m.has("contact"):
		spark_pos = m.contact
	elif m.has("startup") and not m.get("throw", false):  # a faisca sai de onde a arma encostou
		spark_pos = att.contact
	if def.napping() and not m.get("throw", false) and m.get("cost", 0.0) < 100.0:
		_nap_shock(att, def, m, spark_pos)
		return "block"
	var blocking: bool = def.state in ["block", "blockstun"] and def.position.y <= 0.01 and dir == -def.facing
	if blocking and not m.get("unblockable", false):
		if def.guard_t <= Fighter.PERFECT:
			_perfect_guard(att, def, m, spark_pos)
			return "block"
		var chip: float = m.get("chip", 0.12 if m.get("cost", 0.0) > 0.0 else 0.04)
		def.hp = maxf(1.0, def.hp - dmg * chip)
		def.stun = maxf(0.15, m.stun * 0.6)
		def.set_state("blockstun")
		def.vel.x = dir * (kb * 0.7 + 1.0)
		if treino:
			treino.toque(att, def, m, dmg * chip, true)
		if torre:
			torre.defendeu(att, def)
		_ganha(def, 3.0)
		att.meter = minf(100.0, att.meter + 2.0)
		fx.spark(spark_pos, Color(0.5, 0.8, 1.0), dir)
		golpe_som.defesa(att, m)
		hitstop = 0.04
		_vibra(def, "defesa")
		return "block"
	# pegou o rival no meio do proprio golpe
	var contra: bool = def.state == "attack" and def.st_time < def.move.startup + def.move.active and not def.move.get("armor", false)
	if contra:
		dmg *= 1.25
		contras += 1
		est[att.pid].contras += 1
	var scale := maxf(0.3, 1.0 - 0.07 * def.combo_taken)
	dmg *= scale
	if torre:
		dmg = torre.ajusta(att, def, dmg, m.get("cost", 0.0) > 0.0)
	var e: Dictionary = est[att.pid]
	e.neste = dmg if def.combo_taken == 0 else e.neste + dmg
	e.dano += minf(dmg, def.hp)
	def.hp = maxf(0.0, def.hp - dmg)
	def.combo_taken += 1
	e.golpes += 1
	e.combo = maxi(e.combo, def.combo_taken)
	if torre and def.hp <= 0.0 and torre.levanta(def):
		def.invuln = 1.2
		flash(0.5, Color(1.0, 0.7, 0.2))
		fx.clock_face(def.position + Vector3(0, 1.1, 0), Color(1.0, 0.7, 0.2))
		sfx("perfect", 0.0, 0.0)
		_tag(def.pid, "HORA EXTRA!")
	def.hurt_by_ult = m.get("cost", 0.0) >= 100.0
	if aula and att.pid == 0:
		aula.on_hit(att.move_name if m.has("startup") else "", def.combo_taken)
	if trial and att.pid == 0:
		trial.on_hit(att.move_name if m.has("startup") else m.src, def.combo_taken == 1)
	if training():
		def.hp = maxf(1.0, def.hp)
		if att.pid == 0:
			train_dmg = dmg if def.combo_taken == 1 else train_dmg + dmg
			train_hits = def.combo_taken
		if treino:
			treino.toque(att, def, m, dmg, false, contra)
		train_t = 0.0
	def.flash_t = 0.07
	if def.hp > 0.0:
		vozes.dor(def, contra or m.get("hitstop", 0.06) >= 0.1)
	var pid_att := att.pid
	combo_lbl_show(pid_att, def.combo_taken)
	var before_att := att.meter
	var before_def := def.meter
	att.meter = minf(100.0, att.meter + dmg * 0.11 + 1.0)
	def.meter = minf(100.0, def.meter + dmg * 0.06)
	if before_att < 100.0 and att.meter >= 100.0:
		_gain_check(att)
	if before_def < 100.0 and def.meter >= 100.0:
		_gain_check(def)
	var airborne := def.position.y > 0.05 or def.state == "launched"
	if def.hp > 0.0 and def.state == "attack" and def.move.get("armor", false) and def.st_time < def.move.startup + def.move.active \
			and not m.get("throw", false) and m.get("cost", 0.0) < 100.0:  # couraca: sente o golpe, mas nao para
		hitstop = 0.07
		fx.spark(spark_pos, Color(1, 0.9, 0.6), dir, true)
		golpe_som.toca("defesa_forte", 1.5)
		return "hit"
	if def.hp <= 0.0:
		def.set_state("launched")
		def.vel = Vector3(dir * 5.0, 8.0, 0)
	elif launch > 0.0 or airborne:
		def.set_state("launched")
		var pop := launch if launch > 0.0 else maxf(3.0, 6.0 - def.combo_taken * 0.4)
		def.vel = Vector3(dir * maxf(kb * 0.6, 1.2), pop, 0)
		if m.get("wall", false):
			def.wall_ok = true
		if att.position.y > 0.05 and att.move_name in ["air", "air2"] and m.has("startup"):  # os dois ficam um instante no ar
			att.vel = Vector3(dir * 1.6, 4.6, 0)
			def.vel = Vector3(dir * 1.7, 4.9, 0)
	elif m.get("freeze", 0.0) > 0.0:
		def.stun = m.freeze
		def.set_state("frozen")
	else:
		def.stun = m.stun + (0.14 if contra else 0.0)
		def.set_state("hitstun")
		def.vel.x = dir * kb
		if m.get("pull", false):  # traz o rival ate a frente de quem puxou
			def.vel.x = -dir * minf(11.0, sqrt(22.0 * maxf(0.0, absf(def.position.x - att.position.x) - 1.2)))
	var big: bool = m.get("hitstop", 0.06) >= 0.1 or last and m.get("hits", 1) > 1
	hitstop = m.get("hitstop", 0.06)
	if contra:
		hitstop += 0.06
		fx.spark(spark_pos, HudLuta.OURO, 0, true)
		sfx("contra", 0.0, 0.05)
		_tag(att.pid, "CONTRA-GOLPE!")
	shake(0.18 if big or contra else 0.07)
	_vibra(def, "forte" if big else "leve")
	if big:
		_vibra(att, "leve")
	fx.spark(spark_pos, att.data.color, dir, big)
	golpe_som.acerto(att, m, big)
	return "hit"


## Vibra o controle de quem joga este lutador (CPU nao vibra).
func _vibra(f: Fighter, tipo: String) -> void:
	if f.controller == null and not f.dummy:
		ctl.vibrar(f.pid, tipo)


## Mexeu com o gato dormindo: projetil vira energia, golpe corpo a corpo volta como choque.
func _nap_shock(att: Fighter, def: Fighter, m: Dictionary, at: Vector3) -> void:
	sfx("choque", 0.0, 0.05)
	fx.spark(at, def.data.color, 0, true)
	if not m.has("startup"):
		_ganha(def, 10.0)
		_tag(def.pid, "ABSORVEU!")
		return
	var dir := 1 if att.position.x >= def.position.x else -1
	fx.bolt(Vector3(att.position.x, 0, 0), 1.3, "raio_azul")
	sfx("miau", 0.0, 0.05, 1.25)
	def.set_state("idle")
	def.invuln = 0.25
	att.model.visible = true
	apply_hit(def, att, {"dmg": 85.0, "kb": 4.0, "stun": 0.5, "launch": 6.5, "hitstop": 0.14, "cost": 25.0, "sfx": "choque",
		"src": "special2", "unblockable": true, "contact": at}, true, dir)
	if duel_seed >= 0:
		print("USOU gato CHOQUE %.1f" % auto_t)
	_tag(def.pid, "NÃO ACORDE\nO GATO!")


## Hora Perdida: defender no instante exato anula o golpe e, se for corpo a corpo, para o tempo do rival.
func _perfect_guard(att: Fighter, def: Fighter, m: Dictionary, at: Vector3) -> void:
	def.guard_t = 9.0
	_ganha(def, 12.0)
	def.set_state("idle")
	def.invuln = 0.1
	fx.clock_face(def.position + Vector3(0, 1.1, 0), def.data.color)
	fx.spark(at, Color(0.8, 0.95, 1.0), 0)
	sfx("perfect", 0.0, 0.0)
	sfx("block", -6.0, 0.0, 1.3)
	hitstop = 0.14
	shake(0.08)
	if m.has("startup") and att.state == "attack":
		att.stun = 0.6
		att.set_state("frozen")
		att.model.visible = true
	perfects += 1
	est[def.pid].perfeitas += 1
	_vibra(def, "perfeita")
	_tag(def.pid, "HORA PERDIDA!")


func throw_release(att: Fighter, def: Fighter, m: Dictionary) -> void:
	var dir := -att.facing if m.back else att.facing
	def.position.x = clampf(att.position.x + dir * 0.7, -STAGE_HALF, STAGE_HALF)
	def.set_state("idle")
	apply_hit(att, def, m, true, dir)
	throws += 1
	conq.conta("agarroes", att)


func throw_escape(att: Fighter, def: Fighter) -> void:
	for f in [att, def]:
		f.set_state("back")
		f.vel.x = -f.facing * 7.0
	fx.spark((att.position + def.position) * 0.5 + Vector3(0, 1.2, 0.2), Color(0.8, 0.95, 1.0), 0)
	golpe_som.toca("escapa", 1.0)
	hitstop = 0.08
	_tag(def.pid, "ESCAPOU!")


## Pulo que persegue o rival lancado pelo golpe forte: abre o combo no ar.
func chase(f: Fighter) -> void:
	chases += 1
	f.set_state("jump")
	f.air_attack_used = false
	f.vel = Vector3(f.facing * 3.0, 11.0, 0)
	f.opp.vel = Vector3(f.facing * 2.7, 11.5, 0)
	fx.afterimage(f)
	fx.dust(f.position, 1.0)
	sfx("jump", -2.0, 0.05, 1.2)


## O rival encostou no limite da tela (os dois estao na distancia maxima)?
func at_edge(f: Fighter) -> bool:
	return absf(f.position.x - f.opp.position.x) >= 12.8


func wall_bounce(f: Fighter) -> void:
	walls += 1
	conq.conta("paredes", f.opp)
	var side := signf(f.vel.x)
	f.vel = Vector3(-side * 3.4, 8.0, 0)
	f.set_state("launched")
	hitstop = 0.09
	shake(0.3)
	fx.spark(f.position + Vector3(side * 0.3, 1.0, 0.2), Color(1, 0.95, 0.85), int(-side), true)
	fx.dust(f.position, 1.4)
	golpe_som.toca("parede", 3.5)


## Ruptura: gasta duas barras para explodir a aura e sair do combo do rival.
func burst(f: Fighter) -> void:
	bursts += 1
	conq.conta("rupturas", f)
	f.meter -= Fighter.BURST
	f.invuln = 0.6
	f.wall_ok = false
	f.vel = Vector3(0, 4.0 if f.position.y > 0.05 else 0.0, 0)
	f.set_state("jump" if f.position.y > 0.05 else "idle")
	f.combo_taken = 0
	f.face_opp()
	var o: Fighter = f.opp
	if absf(o.position.x - f.position.x) < 4.0 and not o.state in ["ko", "down", "getup"]:
		o.model.visible = true
		o.stun = 0.4
		o.set_state("hitstun")
		o.vel = Vector3(f.facing * 10.0, 0, 0)
	fx.clock_face(f.position + Vector3(0, 1.1, 0), f.data.color)
	fx.spark(f.position + Vector3(0, 1.1, 0.2), f.data.color, 0, true)
	flash(0.35, f.data.color)
	hitstop = 0.16
	shake(0.25)
	sfx("burst", 0.0)
	_tag(f.pid, "RUPTURA!")


## Despertar: uma vez por luta, com pouca vida. Empurra o rival e deixa o lutador mais forte e mais rapido por um tempo.
func desperta(f: Fighter) -> void:
	despertares += 1
	f.despertou = true
	f.desperto_t = Fighter.DESPERTO
	f.pose_t = 0.0
	f.invuln = 0.6
	f.face_opp()
	f.vel = Vector3.ZERO
	f.set_state("desperta")
	var o: Fighter = f.opp
	if absf(o.position.x - f.position.x) < 4.5 and not o.state in ["ko", "down", "getup", "launched"]:
		o.model.visible = true
		o.stun = 0.35
		o.set_state("hitstun")
		o.vel = Vector3(f.facing * 11.0, 0, 0)
	ult_freeze = 1.1
	ult_user = f
	_vibra(f, "suprema")
	fx.clock_face(f.position + Vector3(0, 1.1, 0), f.data.color)
	fx.glow_burst(f.position + Vector3(0, 1.0, -0.2), f.data.color, 1.6)
	impacto(f, f.data.color, 0.16)
	shake(0.3)
	sfx("desperta", 3.0, 0.0)
	var tw := f.create_tween().set_ignore_time_scale(true)  # preso ao lutador: some com ele. Primeiro o quadro, depois a faixa
	tw.tween_interval(0.17 / base_speed)
	tw.tween_callback(func() -> void:
		if is_instance_valid(f) and ult_user == f and ult_freeze > 0.0:
			_show_cutin(f, "[ SISTEMA ]  %s RECUPEROU A HORA PERDIDA" % f.data.name, "DESPERTAR")
			sfx("voz_despertar", 3.0, 0.0))
	tw.tween_interval(0.5 / base_speed)  # e por fim o grito dele, depois do narrador
	tw.tween_callback(func() -> void:
		if is_instance_valid(f) and f.hp > 0.0 and f.desperto_t > 0.0:
			vozes.desperta(f))
	if duel_seed >= 0:
		print("USOU ", f.data.id, " DESPERTAR %.1f" % auto_t)


## Quadro de impacto: a cena vira nanquim por um instante, com riscos saindo do ponto do golpe.
func impacto(f: Fighter, cor: Color, dura := 0.2) -> void:
	var clar: float = Arena.claroes
	if clar <= 0.0:
		return
	var mt: ShaderMaterial = quadro.material
	var tam := get_viewport().get_visible_rect().size
	quadro_de = f
	_quadro_foco()
	mt.set_shader_parameter("aspecto", tam.x / tam.y)
	mt.set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
	mt.set_shader_parameter("semente", randf() * 50.0)
	var cheio := clar >= 1.0
	mt.set_shader_parameter("forca", 1.0 if cheio else -1.0)
	_nanquim(cheio)
	quadro.visible = true
	if quadro_tw:
		quadro_tw.kill()
	quadro_tw = create_tween().set_ignore_time_scale(true)
	quadro_tw.tween_interval(dura)
	quadro_tw.tween_callback(func() -> void:
		_nanquim(false)
		quadro.hide()
		if cheio:
			flash(0.45))


## Os riscos seguem o lutador enquanto a camera se mexe.
func _quadro_foco() -> void:
	if is_instance_valid(quadro_de):
		quadro.material.set_shader_parameter("foco", cam.unproject_position(quadro_de.position + Vector3(0, 0.95, 0)) / get_viewport().get_visible_rect().size)


## Some com o cenario e deixa so os lutadores, em cinza, sobre um fundo verde que o quadro.gdshader troca pelos riscos.
func _nanquim(on: bool) -> void:
	if stage_root:
		stage_root.visible = not on
	fx.visible = not on
	for f in fighters:
		f.model.mat.set_shader_parameter("nanquim", 1.0 if on else 0.0)
		f.model.blob.visible = not on
		f.aura.visible = not on
	if quadro_fundo == null:
		quadro_fundo = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(300, 200)
		quadro_fundo.mesh = qm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.albedo_color = Color(0, 1, 0)
		bm.disable_fog = true
		quadro_fundo.material_override = bm
		quadro_fundo.position = Vector3(0, 0, -40)
		cam.add_child(quadro_fundo)
	quadro_fundo.visible = on


## Aviso curto no lugar do contador de golpes.
func _tag(p: int, text: String) -> void:
	if combo_lbl.size() < 2:
		return
	combo_lbl[p].mostra(0, 0, text)
	combo_t[p] = 1.1
	combo_lbl[p].scale = Vector2(1.3, 1.3)
	combo_lbl[p].create_tween().tween_property(combo_lbl[p], "scale", Vector2.ONE, 0.14)


## Da mana e avisa so na hora em que a barra enche.
func _ganha(f: Fighter, v: float) -> void:
	var antes := f.meter
	f.meter = minf(100.0, f.meter + v)
	if antes < 100.0:
		_gain_check(f)


func _gain_check(f: Fighter) -> void:
	if f.meter >= 100.0:
		sfx("meter_full", -8.0, 0.0)


func no_mana(f: Fighter) -> void:
	if f.controller == null:
		show_system("[ SISTEMA ]", "Mana insuficiente.", 0.9)


func announce_skill(f: Fighter, name: String) -> void:
	if duel_seed >= 0:
		print("USOU ", f.data.id, " ", name, " %.1f" % auto_t)
	if game_mode in [4, 5] or auto_mode != "" or aj.v("avisos"):
		_nome_golpe(f, name)


func _on_ko(f: Fighter) -> void:
	_vibra(f, "ko")
	_vibra(f.opp, "ko")
	round_state = "ko"
	round_t = 0.0
	for x in fighters:
		x.buffer = ""
	Engine.time_scale = 0.3 * base_speed
	var duplo: bool = f.opp.hp <= 0.0  # caiu junto: ninguem leva o round
	var clean: bool = f.opp.hp >= f.opp.max_hp
	vozes.cai(f)
	impacto(f, Color(1.0, 0.25, 0.2), 0.3)
	var tw := create_tween().set_ignore_time_scale(true)  # primeiro o golpe, depois o letreiro
	tw.tween_interval(0.62 / base_speed)
	tw.tween_callback(func() -> void:
		if mode == "fight" and round_state == "ko":
			announce("PERFEITO!" if clean else "K.O. DUPLO!" if duplo else "K.O.", Color(1.0, 0.85, 0.3) if clean else Color(1.0, 0.25, 0.2), 668.0)
			sfx("voz_perfeito" if clean else "voz_ko", 4.0, 0.0))
	sfx("impacto", 2.0, 0.0)
	sfx("ko", -5.0, 0.0, 0.8)
	shake(0.35)
	replay.ko(f, duplo)
	if not duplo:
		f.opp.rounds_won += 1
		conq.ko(f)


func _time_over() -> void:
	round_state = "ko"
	round_t = 1.3
	for x in fighters:
		x.buffer = ""
	announce("TEMPO!", Color.WHITE, 668.0)
	sfx("voz_tempo", 4.0, 0.0)
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]
	var ra := a.hp / a.max_hp
	var rb := b.hp / b.max_hp
	if ra > rb:
		a.rounds_won += 1
	elif rb > ra:
		b.rounds_won += 1


func _after_ko() -> void:
	Engine.time_scale = base_speed
	for f in fighters:
		if f.rounds_won >= alvo():
			match_winner = f
	if match_winner:
		if replay.comeca():
			return
		round_state = "over"
		round_t = 0.0
		match_winner.set_state("win")
		if match_winner.data.id == "gato":
			sfx("miau", 0.0)
		match_winner.facing = 1 if match_winner.position.x < 0.0 else -1
		announce(match_winner.data.name + " VENCE!", match_winner.data.color, 668.0)
		sfx("system")
		vozes.fala([[match_winner.data.id, "vence"]])
		return
	round_num += 1
	start_round()


func round_final() -> bool:
	return alvo() > 1 and not training() and fighters[0].rounds_won == alvo() - 1 and fighters[1].rounds_won == alvo() - 1


func _back_to_select() -> void:
	if game_mode == 7:
		sai_da_luta(true)
	elif game_mode == 2:
		go_mode()
	elif game_mode == 8:
		torneio.abre_chave()
	else:
		go_select()


func go_results() -> void:
	if pagina.mostra():  # volta por aqui quando a pagina fecha
		return
	play_music("vitoria")
	conq.fim_luta()
	if game_mode == 8:
		torneio.terminou()
		return
	if game_mode == 6:
		if match_winner.pid == 0:
			var cura := torre.venceu(fighters[0], est[0])
			abre(TelaTorre.new(true, cura), "torre")
		else:
			torre.soma(est[0])
			abre(TelaTorre.new(false), "torre")
		return
	abre(TelaResultado.new(), "results")
	if not pagina.vista:  # senao ja falou na pagina
		vozes.fala([[match_winner.data.id, "vit"]])


# ================================================================== projéteis e habilidades

func add_hazard(h: Dictionary) -> void:
	var defaults := {"vel": Vector3.ZERO, "half": Vector2(0.4, 0.4), "dmg": 50.0, "kb": 2.0, "stun": 0.4, "launch": 0.0,
		"life": 1.5, "delay": 0.0, "hits": 1, "rehit": 0.1, "last": -9.0, "count": 0, "projectile": false,
		"hitstop": 0.07, "sfx": "hit_heavy", "cost": 25.0, "t": 0.0, "on_end": "", "dir": 0}
	for k in defaults:
		if not h.has(k):
			h[k] = defaults[k]
	if not h.has("src"):
		h.src = h.owner.move_name if h.owner.state == "attack" else "special"
	if h.node:
		world.add_child(h.node)
		h.node.global_position = h.pos
		h.node.visible = h.delay <= 0.0
	hazards.append(h)


func projectile_threat(me: Fighter) -> bool:
	for h in hazards:
		if h.owner != me and (h.projectile or h.get("threat", false)):
			var dx: float = me.position.x - h.pos.x
			if absf(dx) < 4.0 and (h.vel.x == 0.0 or signf(dx) == signf(h.vel.x)):
				return true
	return false


## Ha um muro do rival entre os dois?
func wall_ahead(me: Fighter) -> bool:
	for h in hazards:
		if h.owner != me and h.get("solid", false) and (h.pos.x - me.position.x) * me.facing > 0.0 and absf(h.pos.x - me.position.x) < 1.6:
			return true
	return false


func _haz_rect(h: Dictionary) -> Rect2:
	return Rect2(Vector2(h.pos.x, h.pos.y + h.get("mid", 0.0)) - h.half, h.half * 2.0)


func _update_hazards(dt: float) -> void:
	var dead := []
	for h in hazards:
		h.t += dt
		if h.t < h.delay:
			continue
		var owner: Fighter = h.owner
		var target: Fighter = owner.opp
		if h.has("track"):
			var j: float = h.track
			h.erase("track")
			h.pos.x = clampf(target.position.x + randf_range(-j, j), -STAGE_HALF, STAGE_HALF)
		if h.has("start"):
			var begin: Callable = h.start
			h.erase("start")
			begin.call()
		h.life -= dt
		if h.has("path"):
			h.pos = h.path.call(h.t - h.delay)
		else:
			h.vel.y -= h.get("grav", 0.0) * dt
			h.pos += h.vel * dt
		if is_instance_valid(h.node):
			h.node.visible = true
			h.node.global_position = h.pos
			if h.has("spin"):
				h.node.rotation.z += h.spin * dt
		var box := _haz_rect(h)
		if h.count < h.hits and h.t - h.last >= h.rehit and h.t - h.delay <= h.get("until", 99.0) and not h.get("par", {}).get("pegou", false):
			var c := box.intersection(target.body_rect())
			if c.size.x > 0.0 and c.size.y > 0.0:
				var d: int = h.dir if h.dir != 0 else (int(signf(h.vel.x)) if h.vel.x != 0.0 else int(signf(target.position.x - h.pos.x)))
				if h.has("par"):  # empurra para longe de quem bateu, e a defesa de frente vale
					d = int(signf(target.position.x - owner.position.x))
				if d == 0:
					d = owner.facing
				h.contact = Vector3(c.get_center().x, c.get_center().y, 0.3)
				var res := apply_hit(owner, target, h, h.count == h.hits - 1, d)
				if res != "":
					h.count += 1
					h.last = h.t
					if h.has("par"):
						h.par.pegou = true
					if h.count >= h.hits and h.projectile:
						h.life = 0.0
		if h.get("fuse", false) and (h.pos.y <= 0.2 or box.intersects(target.body_rect()) and target.invuln <= 0.0):
			h.life = 0.0
		if h.get("solid", false) and target.position.y < 1.3 and not target.state in ["down", "ko", "held"]:  # o muro barra o rival
			var gap: float = target.position.x - h.pos.x
			if absf(gap) < 0.85:
				target.position.x = clampf(h.pos.x + (signf(gap) if gap != 0.0 else float(h.dir)) * 0.85, -STAGE_HALF, STAGE_HALF)
		# choque de projéteis
		if h.projectile or h.get("solid", false):
			for o in hazards:
				if h.life > 0.0 and o != h and o.owner != h.owner and o.projectile and o.life > 0.0 and o.t >= o.delay and box.grow(0.1).intersects(_haz_rect(o)):
					if h.projectile:
						h.life = 0.0
					o.life = 0.0
					fx.spark(o.pos, Color.WHITE, 0, true)
					sfx("boom", -6.0)
		if absf(h.pos.x) > STAGE_HALF + 4.0 and not h.has("path") or h.pos.y < -2.0:
			h.life = 0.0
		if h.life <= 0.0:
			dead.append(h)
	for h in dead:
		hazards.erase(h)
		if h.on_end is Callable:
			h.on_end.call(h)
		elif h.on_end != "":
			call(h.on_end, h)
		if is_instance_valid(h.node):
			var n: Node3D = h.node
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.12)
			tw.tween_callback(n.queue_free)


func _hand_pos(f: Fighter) -> Vector3:
	return f.position + Vector3(f.facing * 0.7, 1.25, 0)


func spawn_orb(f: Fighter) -> void:
	sfx("magic", -2.0)
	add_hazard({"owner": f, "node": fx.glow_ball(f.data.color, 0.32), "pos": _hand_pos(f), "vel": Vector3(f.facing * 9.0, 0, 0),
		"half": Vector2(0.35, 0.35), "dmg": 80.0, "kb": 3.0, "stun": 0.5, "life": 2.2, "projectile": true, "hitstop": 0.1})


func spawn_wave(f: Fighter) -> void:
	sfx("slash", 0.0, 0.0, 0.7)
	var n := fx.crescent(f.data.color, 1.1)
	if f.facing < 0:
		n.rotation.y = PI
	add_hazard({"owner": f, "node": n, "pos": f.position + Vector3(f.facing * 0.9, 0.9, 0), "vel": Vector3(f.facing * 12.0, 0, 0),
		"half": Vector2(0.4, 0.9), "dmg": 85.0, "kb": 3.5, "stun": 0.5, "launch": 0.0, "life": 1.6, "projectile": true, "hitstop": 0.1})


func spawn_beam(f: Fighter) -> void:
	sfx("beam", 0.0, 0.0, 0.6)
	sfx("boom", -4.0)
	var length := 16.0
	var n := fx.beam(f.data.color, length)
	if f.facing < 0:
		n.scale.x = -1.0
	var start := _hand_pos(f) + Vector3(0, 0.1, 0)
	world.add_child(n)
	n.add_to_group("relogio")
	n.global_position = start
	n.scale = Vector3(f.facing, 0.1, 1)  # espelha sem girar, para continuar atras dos lutadores
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(f.facing, 1, 1), 0.08)
	tw.tween_interval(0.75)
	tw.tween_property(n, "scale", Vector3(f.facing, 0.01, 1), 0.15)
	tw.tween_callback(n.queue_free)
	shake(0.25)
	flash(0.35, f.data.color)
	add_hazard({"owner": f, "node": null, "pos": start + Vector3(f.facing * length / 2.0, 0, 0), "half": Vector2(length / 2.0, 0.6),
		"dmg": 42.0, "kb": 1.0, "stun": 0.5, "hits": 7, "rehit": 0.11, "life": 0.85, "last_launch": 8.0, "last_dmg": 70.0,
		"hitstop": 0.04, "dir": f.facing, "cost": 100.0, "sfx": "hit_light"})


func spawn_stars(f: Fighter) -> void:
	sfx("system", 0.0)
	flash(0.3, f.data.color)
	var target: Fighter = f.opp
	for i in 7:
		var x := target.position.x
		var h := {"owner": f, "node": fx.sky_sword(f.data.color), "pos": Vector3(x, 13.0 + i * 0.5, randf_range(-0.3, 0.3)),
			"vel": Vector3(0, -30.0, 0), "half": Vector2(0.32, 0.9), "dmg": 40.0, "kb": 1.0, "stun": 0.55, "delay": 0.12 + i * 0.17,
			"life": 0.8, "dir": f.facing, "hitstop": 0.05, "cost": 100.0, "on_end": "_star_land", "track": 0.0 if i == 6 else 0.28}
		if i == 6:
			h.dmg = 80.0
			h.launch = 9.0
			h.hitstop = 0.14
		add_hazard(h)


func _star_land(h: Dictionary) -> void:
	var p: Vector3 = h.pos
	p.y = 0.2
	fx.spark(p, h.owner.data.color, 0, true)
	fx.pillar(Vector3(p.x, 0, 0), h.owner.data.color)
	fx.dust(Vector3(p.x, 0, 0), 1.3)
	sfx("boom", -10.0, 0.15)
	shake(0.12)


func spawn_army(f: Fighter) -> void:
	sfx("shadow", 0.0, 0.0, 0.7)
	sfx("boom", -8.0)
	flash(0.3, f.data.color * 0.6)
	var target: Fighter = f.opp
	var offs := [-1.3, 1.3, -1.0, 1.0, 0.0]
	for i in offs.size():
		var x: float = clampf(target.position.x + offs[i], -STAGE_HALF, STAGE_HALF)
		var big := i == offs.size() - 1
		var face := 1 if target.position.x > x else -1
		if big:
			face = f.facing
			x = clampf(target.position.x - f.facing * 1.1, -STAGE_HALF, STAGE_HALF)
		var delay := 0.1 + i * 0.28
		_spawn_soldier(f, x, face, delay, big)
		var h := {"owner": f, "node": null, "pos": Vector3(x + face * 0.7, 1.0, 0), "half": Vector2(0.8, 0.9),
			"dmg": 45.0, "kb": 1.5, "stun": 0.6, "delay": delay + 0.42, "life": 0.18, "dir": face, "hitstop": 0.06,
			"cost": 100.0, "sfx": "slash_hit"}
		if big:
			h.dmg = 95.0
			h.launch = 9.0
			h.hitstop = 0.15
			h.half = Vector2(1.15, 1.2)
		add_hazard(h)


func _spawn_soldier(f: Fighter, x: float, face: int, delay: float, big: bool) -> void:
	var holder := Node3D.new()
	world.add_child(holder)
	holder.add_to_group("relogio")
	var sc := 1.45 if big else 1.0
	holder.position = Vector3(x - face * 4.5, 0, 0.08)
	holder.scale = Vector3.ONE * sc
	holder.visible = false
	var body := SpriteBody.new()
	holder.add_child(body)
	body.setup("seo", f.data.color, true)
	body.place(face, cam)
	var clip := "heavy" if big else "light3"
	var step := func(phase: int, k: float):
		body.show_frame(clip, phase, int(k * body.count(clip, phase)))
		body.place(face, cam)
	var tw := holder.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		holder.visible = true
		fx.spark(Vector3(x - face * 4.5, 1.0, 0), f.data.color, face))
	tw.tween_property(holder, "position:x", x, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(k): body.show_frame("walk", 0, int(k * 7.9)), 0.0, 1.0, 0.3)
	tw.tween_method(func(k): step.call(0, k), 0.0, 0.99, 0.1)
	tw.tween_method(func(k): step.call(1, k), 0.0, 0.99, 0.2)
	tw.tween_method(func(k): step.call(2, k), 0.0, 0.99, 0.12)
	tw.tween_property(holder, "position:x", x + face * 5.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "scale", Vector3(sc, sc, sc) * 0.05, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(holder.queue_free)


## Badalada: uma onda rente ao chao para cada lado. Pular passa por cima.
func spawn_toll(f: Fighter, x: float, delay: float, dmg: float) -> void:
	var speed := 9.0
	var life := 1.0
	fx.toll_ring(Vector3(x, 0, 0), f.data.color, speed, life, delay)
	if delay <= 0.0:
		sfx("gong", -2.0, 0.04, 1.3)
		fx.dust(Vector3(x, 0, 0), 1.4)
		shake(0.16)
	var par := {"pegou": false}  # as duas ondas nascem juntas: so uma acerta
	for d in [-1, 1]:
		add_hazard({"owner": f, "node": null, "par": par, "pos": Vector3(x, 0.2, 0), "vel": Vector3(d * speed, 0, 0), "half": Vector2(0.3, 0.1),
			"dmg": dmg, "kb": 2.5, "stun": 0.45, "launch": 5.0, "delay": delay, "life": life, "projectile": true, "hitstop": 0.07})


func spawn_bell(f: Fighter) -> void:
	sfx("gong", 0.0, 0.0, 0.6)
	flash(0.35, f.data.color)
	var n := fx.big_bell(f.data.color)
	n.scale = Vector3.ONE * 1.25
	add_hazard({"owner": f, "node": n, "pos": Vector3(f.opp.position.x, 13.0, 0), "vel": Vector3(0, -27.0, 0), "half": Vector2(1.0, 0.8),
		"dmg": 200.0, "kb": 1.5, "stun": 0.6, "launch": 8.0, "delay": 0.35, "life": 0.44, "dir": f.facing, "hitstop": 0.15, "cost": 100.0,
		"on_end": "_bell_land"})


func _bell_land(h: Dictionary) -> void:
	var x: float = h.pos.x
	fx.pillar(Vector3(x, 0, 0), h.owner.data.color)
	fx.spark(Vector3(x, 0.4, 0), h.owner.data.color, 0, true)
	sfx("gong", 0.0, 0.0, 0.8)
	sfx("boom", -2.0, 0.0, 0.7)
	shake(0.4)
	for i in 3:
		spawn_toll(h.owner, x, 0.15 + i * 0.5, 45.0)


func spawn_letters(f: Fighter) -> void:
	sfx("slash", -4.0, 0.1, 1.5)
	for i in 3:
		var v := Vector3(f.facing * 12.0, [0.0, 2.6, 5.4][i], 0)
		var n := fx.prop("carta", 1.1, false)
		n.flip_h = f.facing < 0
		n.rotation.z = atan2(v.y, absf(v.x)) * f.facing
		add_hazard({"owner": f, "node": n, "pos": _hand_pos(f) + Vector3(0, i * 0.12, 0), "vel": v, "half": Vector2(0.28, 0.16),
			"dmg": 26.0, "kb": 1.8, "stun": 0.42, "life": 0.9, "projectile": true, "hitstop": 0.05, "sfx": "slash_hit"})


## Avisa no chao e estoura onde o rival estava.
func spawn_geyser(f: Fighter) -> void:
	sfx("magic", -4.0, 0.0, 0.8)
	var x: float = f.opp.position.x
	fx.mark(Vector3(x, 0, 0), f.data.color, 0.6, 0.4)
	add_hazard({"owner": f, "node": null, "pos": Vector3(x, 1.15, 0), "half": Vector2(0.42, 1.15), "dmg": 78.0, "kb": 1.2, "launch": 10.0,
		"delay": 0.42, "life": 0.4, "dir": f.facing, "hitstop": 0.1, "start": func():
			fx.rise_prop("geiser", Vector3(x, -0.05, -0.05), 1.15, 0.1, 0.3)
			fx.spark(Vector3(x, 0.4, 0), f.data.color, 0, true)
			sfx("boom", -6.0, 0.0, 1.2)
			shake(0.15)})


func spawn_clock(f: Fighter) -> void:
	var p := f.position + Vector3(f.facing * 1.5, 1.15, 0)
	fx.clock_face(p, f.data.color)
	sfx("perfect", -2.0, 0.0, 0.8)
	add_hazard({"owner": f, "node": null, "pos": p, "half": Vector2(1.0, 1.1), "dmg": 24.0, "kb": 0.0, "stun": 0.5, "freeze": 0.85,
		"life": 0.16, "dir": f.facing, "hitstop": 0.08})


## O malho vai ate a ponta e volta para a mao de So-ri, acertando nas duas passagens.
func spawn_hammer(f: Fighter) -> void:
	sfx("slash", 0.0, 0.0, 0.6)
	var n := fx.prop("martelo", 1.0, false)
	n.position.z = 0.2
	var from := f.position + Vector3(f.facing * 0.9, 1.15, 0)
	var fly := func(t: float) -> Vector3:
		n.rotation.z = -f.facing * t * 26.0
		var k := sin(clampf(t / 0.62, 0.0, 1.0) * PI)
		return Vector3(clampf(lerpf(from.x, f.position.x + f.facing * 0.7, t / 0.62) + f.facing * k * 5.2, -STAGE_HALF - 1.0, STAGE_HALF + 1.0), from.y, 0.1)
	add_hazard({"owner": f, "node": n, "pos": from, "path": fly, "half": Vector2(0.62, 0.55), "dmg": 44.0, "kb": 1.6, "stun": 0.5,
		"hits": 2, "rehit": 0.26, "life": 0.62, "dir": f.facing, "hitstop": 0.09, "threat": true, "last_kb": 3.0})


func spawn_forge(f: Fighter) -> void:
	sfx("boom", -5.0, 0.0, 1.1)
	shake(0.18)
	var x0 := f.position.x
	for i in 4:
		var x := x0 + f.facing * (2.0 + i * 1.25)
		add_hazard({"owner": f, "node": null, "pos": Vector3(x, 0.85, 0), "half": Vector2(0.32, 0.85), "dmg": 46.0, "kb": 1.6, "launch": 6.0,
			"delay": 0.08 + i * 0.13, "life": 0.22, "dir": f.facing, "hitstop": 0.06, "threat": true, "start": func():
				fx.rise_prop("chama", Vector3(x, -0.05, -0.05), 1.0, 0.07, 0.16)
				fx.spark(Vector3(x, 0.3, 0), f.data.color, 0)
				sfx("burst", -12.0, 0.1, 1.3)})


func temper(f: Fighter) -> void:
	fx.spark(f.position + Vector3(0, 1.9, 0.2), f.data.color, 0, true)
	fx.pillar(f.position, f.data.color)
	flash(0.2, f.data.color)
	sfx("gong", -4.0, 0.0, 1.8)
	sfx("meter_full", -6.0, 0.0)
	_tag(f.pid, "EM BRASA!")


func spawn_masterpiece(f: Fighter) -> void:
	sfx("gong", 0.0, 0.0, 0.9)
	flash(0.3, f.data.color)
	for i in 6:
		var big := i == 5
		var h := {"owner": f, "node": null, "pos": Vector3(f.opp.position.x, 1.4, 0), "half": Vector2(0.34, 1.4), "dmg": 44.0, "kb": 0.8,
			"stun": 0.55, "delay": 0.14 + i * 0.22, "life": 0.18, "dir": f.facing, "hitstop": 0.05, "cost": 100.0, "track": 0.2, "sfx": "slash_hit"}
		if big:
			h.merge({"dmg": 100.0, "launch": 10.0, "hitstop": 0.16, "half": Vector2(0.6, 2.4), "delay": 1.42, "track": 0.0, "sfx": "hit_heavy"}, true)
			h.pos.y = 2.4
		h["start"] = func():
			var at := Vector3(h.pos.x, -0.6, 0.12 if big else -0.12)
			fx.rise_prop("espada", at, 1.7 if big else 0.9, 0.07, 0.3 if big else 0.14)
			fx.spark(Vector3(h.pos.x, 0.3, 0), f.data.color, 0, big)
			fx.dust(Vector3(h.pos.x, 0, 0), 1.4)
			sfx("boom", -4.0 if big else -11.0, 0.15)
			shake(0.35 if big else 0.12)
		add_hazard(h)


func spawn_ice(f: Fighter) -> void:
	sfx("magic", -2.0, 0.05, 1.4)
	var n := fx.prop("gelo", 0.95, false)
	n.flip_h = f.facing < 0
	add_hazard({"owner": f, "node": n, "pos": _hand_pos(f) + Vector3(f.facing * 0.5, -0.05, 0), "vel": Vector3(f.facing * 13.0, 0, 0), "half": Vector2(0.6, 0.2),
		"dmg": 52.0, "kb": 2.0, "stun": 0.5, "freeze": 0.6, "life": 1.3, "projectile": true, "hitstop": 0.09})


func bolt_dash(f: Fighter) -> void:
	var gap := (f.opp.position.x - f.position.x) * f.facing
	fx.afterimage(f)
	fx.bolt(Vector3(f.position.x, 0, 0), 1.2)
	f.position.x = clampf(f.position.x + f.facing * (gap - 1.15 if gap > 1.15 and gap < 6.6 else 0.0 if gap <= 1.15 else 5.0), -STAGE_HALF, STAGE_HALF)
	f.invuln = 0.12
	fx.afterimage(f)
	fx.spark(f.position + Vector3(0, 1.0, 0.2), f.data.color, 0, true)
	sfx("burst", -6.0, 0.05, 1.5)


## Fogo, gelo, vento e raio, um de cada vez, onde o rival estiver.
func spawn_crowns(f: Fighter) -> void:
	sfx("magic", 0.0, 0.0, 0.7)
	flash(0.3, f.data.color)
	var fire := {"owner": f, "node": null, "pos": Vector3(0, 0.9, 0), "half": Vector2(0.4, 0.9), "dmg": 52.0, "kb": 0.5, "stun": 0.6,
		"delay": 0.12, "life": 0.2, "dir": f.facing, "cost": 100.0, "track": 0.0}
	fire["start"] = func():
		fx.rise_prop("chama", Vector3(fire.pos.x, -0.05, 0.1), 1.2, 0.07, 0.25)
		fx.spark(Vector3(fire.pos.x, 0.5, 0), Color(1, 0.5, 0.1), 0, true)
		sfx("burst", -5.0)
	add_hazard(fire)
	var ice := {"owner": f, "node": null, "pos": Vector3(0, 1.05, 0), "half": Vector2(0.9, 0.3), "dmg": 52.0, "kb": 0.0, "stun": 0.6, "freeze": 0.5,
		"delay": 0.52, "life": 0.18, "dir": f.facing, "cost": 100.0, "track": 0.0}
	ice["start"] = func():
		for d in [-1, 1]:
			var s := fx.prop("gelo", 1.0, false)
			s.flip_h = d > 0
			fx.add_child(s)
			s.global_position = Vector3(ice.pos.x + d * 2.4, 1.05, 0.2)
			var tw := s.create_tween()
			tw.tween_property(s, "global_position:x", ice.pos.x + d * 0.3, 0.08)
			tw.tween_interval(0.25)
			tw.tween_callback(s.queue_free)
		sfx("magic", -2.0, 0.0, 1.6)
	add_hazard(ice)
	var wind := {"owner": f, "node": null, "pos": Vector3(0, 1.0, 0), "half": Vector2(0.9, 1.0), "dmg": 52.0, "kb": 0.4, "stun": 0.7, "launch": 7.5,
		"delay": 0.95, "life": 0.18, "dir": f.facing, "cost": 100.0, "track": 0.0, "sfx": "slash_hit"}
	wind["start"] = func():
		for i in 3:
			var c := fx.crescent(Color(0.4, 1.0, 0.5), 1.0)
			fx.add_child(c)
			c.global_position = Vector3(wind.pos.x, 0.6 + i * 0.5, 0.2)
			c.rotation.y = PI * (i % 2)
			var tw := c.create_tween()
			tw.tween_property(c, "scale", Vector3.ONE * 1.6, 0.22)
			tw.tween_callback(c.queue_free)
		sfx("slash", 0.0, 0.0, 0.8)
	add_hazard(wind)
	var bolt := {"owner": f, "node": null, "pos": Vector3(0, 2.6, 0), "half": Vector2(0.75, 2.6), "dmg": 110.0, "kb": 2.0, "stun": 0.6, "launch": 9.5,
		"delay": 1.38, "life": 0.14, "dir": f.facing, "cost": 100.0, "track": 0.0, "hitstop": 0.16}
	bolt["start"] = func():
		for i in 3:
			fx.bolt(Vector3(bolt.pos.x + (i - 1) * 0.45, 0, 0), 1.9)
		fx.pillar(Vector3(bolt.pos.x, 0, 0), Color(1.0, 0.95, 0.5))
		flash(0.5, Color(1.0, 0.97, 0.75))
		sfx("boom", 0.0, 0.0, 1.1)
		shake(0.4)
	add_hazard(bolt)


## Muro: bate ao subir, depois fica de pe segurando projeteis e a passagem do rival.
func spawn_wall(f: Fighter) -> void:
	for h in hazards:
		if h.owner == f and h.get("solid", false):
			h.life = 0.0
	var x := clampf(f.position.x + f.facing * 1.5, -STAGE_HALF, STAGE_HALF)
	var n := fx.prop("muro", 1.0)
	sfx("wall", -2.0, 0.0, 0.8)
	shake(0.2)
	fx.dust(Vector3(x, 0, 0), 1.6)
	var h := {"owner": f, "node": n, "pos": Vector3(x, -1.5, -0.05), "half": Vector2(0.55, 0.78), "mid": 0.78, "dmg": 72.0, "kb": 4.5,
		"stun": 0.5, "launch": 5.0, "until": 0.2, "life": 2.6, "dir": f.facing, "solid": true, "hitstop": 0.1, "sfx": "hit_heavy"}
	h["path"] = func(t: float) -> Vector3: return Vector3(x, minf(0.0, -1.5 + t * 20.0), -0.05)
	add_hazard(h)


func spawn_barrel(f: Fighter) -> void:
	sfx("jump", -4.0, 0.0, 0.8)
	add_hazard({"owner": f, "node": fx.prop("dinamite", 1.0, false), "pos": f.position + Vector3(f.facing * 0.7, 1.5, 0),
		"vel": Vector3(f.facing * 6.4, 5.4, 0), "grav": 17.0, "spin": -f.facing * 9.0, "half": Vector2(0.2, 0.25), "hits": 0, "fuse": true,
		"life": 3.0, "threat": true, "on_end": "_barrel_boom"})


func _barrel_boom(h: Dictionary) -> void:
	var p := Vector3(h.pos.x, maxf(0.5, h.pos.y), 0)
	fx.spark(p, Color(1.0, 0.7, 0.2), 0, true)
	fx.smoke(p, Color(0.6, 0.5, 0.4), 24)
	fx.glow_burst(p, Color(1.0, 0.6, 0.2), 1.0)
	fx.dust(Vector3(p.x, 0, 0), 1.6)
	sfx("boom", -3.0, 0.1)
	shake(0.25)
	add_hazard({"owner": h.owner, "node": null, "pos": p, "half": Vector2(0.95, 0.9), "dmg": 78.0, "kb": 3.0, "launch": 8.0,
		"life": 0.1, "hitstop": 0.1, "src": "special2"})


## Bola de demolicao: pendulo que varre a arena, ida e volta, acompanhando o rival.
func spawn_wrecking(f: Fighter) -> void:
	sfx("wall", 0.0, 0.0, 0.6)
	var n := Node3D.new()
	var ball := fx.prop("bola", 1.1, false)
	n.add_child(ball)
	var chain := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 9.0, 0.05)
	chain.mesh = bm
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color(0.16, 0.16, 0.2)
	chain.material_override = cm
	chain.position = Vector3(0, 5.4, -0.05)
	n.add_child(chain)
	var state := {"x": f.opp.position.x, "side": 0}
	var swing := func(t: float) -> Vector3:
		state.x = lerpf(state.x, f.opp.position.x, 0.05)
		var a := -f.facing * cos(minf(t / 0.85, 2.0) * PI) * 1.15
		var s := int(signf(a))
		if s != state.side:
			state.side = s
			sfx("slash", 0.0, 0.05, 0.5)
			shake(0.12)
		n.rotation.z = a
		return Vector3(state.x + sin(a) * 9.0, 10.1 - cos(a) * 9.0, 0.15)
	add_hazard({"owner": f, "node": n, "pos": Vector3(state.x, 12.0, 0), "path": swing, "half": Vector2(0.95, 0.95), "dmg": 130.0, "kb": 3.0,
		"stun": 0.9, "hits": 2, "rehit": 0.5, "last_launch": 8.5, "last_kb": 11.0, "wall": true, "life": 1.7, "hitstop": 0.16, "cost": 100.0, "early": true})


func spawn_harvest(f: Fighter) -> void:
	sfx("slash", 0.0, 0.0, 0.6)
	sfx("shadow", -6.0)
	var n := fx.crescent(f.data.color, 1.05)
	if f.facing < 0:
		n.rotation.y = PI
	add_hazard({"owner": f, "node": n, "pos": f.position + Vector3(f.facing * 1.0, 0.95, 0), "vel": Vector3(f.facing * 11.0, 0, 0), "half": Vector2(0.4, 0.85),
		"dmg": 62.0, "kb": 2.0, "stun": 0.62, "pull": true, "life": 0.62, "projectile": true, "hitstop": 0.1, "sfx": "slash_hit"})


## Uma sombra brota atras do rival e corta na direcao de Nara: a defesa comum nao cobre as costas.
func spawn_shade(f: Fighter) -> void:
	sfx("shadow", -2.0, 0.0, 0.8)
	var face := -f.facing
	var x: float = clampf(f.opp.position.x - face * 1.15, -STAGE_HALF, STAGE_HALF)
	fx.mark(Vector3(x, 0, 0), f.data.color, 0.5, 0.35)
	_spawn_ghost("nara", "light1", f.data.color, x, face, 0.22, 1.05, 0.0)
	add_hazard({"owner": f, "node": null, "pos": Vector3(x + face * 0.8, 1.0, 0), "half": Vector2(0.75, 0.6), "dmg": 66.0, "kb": 4.0, "stun": 0.55,
		"delay": 0.5, "life": 0.14, "dir": face, "hitstop": 0.09, "sfx": "slash_hit"})


func spawn_reaper(f: Fighter) -> void:
	sfx("shadow", 0.0, 0.0, 0.5)
	flash(0.35, f.data.color)
	var clips := ["light1", "heavy"]
	for i in 2:
		var face: int = f.facing if i == 0 else -f.facing
		var h := {"owner": f, "node": null, "pos": Vector3(0, 1.4, 0), "half": Vector2(2.2, 1.4), "dmg": 120.0, "kb": 1.5, "stun": 0.9, "delay": 0.5 + i * 0.75,
			"life": 0.16, "dir": f.facing, "hitstop": 0.16, "cost": 100.0, "sfx": "slash_hit", "track": 0.0}
		if i == 1:
			h.launch = 10.0
			h.kb = 3.0
		h["start"] = func():
			sfx("slash", 2.0, 0.0, 0.45)
			shake(0.3)
		add_hazard(h)
		# a sombra nasce pelo relogio da luta, como o golpe dela
		add_hazard({"owner": f, "node": null, "pos": f.position, "hits": 0, "delay": maxf(0.02, i * 0.75), "life": 0.02, "start": func():
			if round_state == "fight":
				var x: float = f.opp.position.x - face * 1.9
				fx.smoke(Vector3(x, 1.4, -0.2), f.data.color, 50)
				_spawn_ghost("nara", clips[i], f.data.color, x, face, 0.22, 2.5, 0.0)})


## Bola de pelo: quica pelo chao e, onde estoura, cai um raio.
func spawn_hairball(f: Fighter) -> void:
	sfx("miau", -5.0, 0.05, 0.6)
	sfx("choque", -8.0, 0.1, 1.4)
	var n := fx.prop("pelo", 0.85, false)
	var from := f.position + Vector3(f.facing * 0.85, 1.15, 0)
	var hop := func(t: float) -> Vector3:
		n.rotation.z = -f.facing * t * 9.0
		var y := 1.15 - 5.5 * t * t if t < 0.4 else 0.3 + 0.75 * absf(sin((t - 0.4) * 7.5))
		return Vector3(from.x + f.facing * 8.0 * t, maxf(0.3, y), 0.1)
	add_hazard({"owner": f, "node": n, "pos": from, "path": hop, "half": Vector2(0.3, 0.3), "dmg": 34.0, "kb": 0.6, "stun": 0.55,
		"life": 1.05, "dir": f.facing, "projectile": true, "hitstop": 0.05, "sfx": "choque", "src": "special", "on_end": "_hairball_bolt"})


func _hairball_bolt(h: Dictionary) -> void:
	var x: float = clampf(h.pos.x, -STAGE_HALF, STAGE_HALF)
	fx.mark(Vector3(x, 0, 0), h.owner.data.color, 0.55, 0.12)
	add_hazard({"owner": h.owner, "node": null, "pos": Vector3(x, 1.5, 0), "half": Vector2(0.5, 1.5), "dmg": 48.0, "kb": 2.4, "launch": 6.5,
		"delay": 0.14, "life": 0.12, "dir": h.dir, "hitstop": 0.1, "sfx": "choque", "src": "special_raio", "start": func():
			fx.bolt(Vector3(x, 0, 0), 1.5, "raio_azul")
			fx.spark(Vector3(x, 0.3, 0), h.owner.data.color, 0, true)
			sfx("boom", -8.0, 0.1, 1.4)
			shake(0.18)})


## Suprema do gato: ele volta a ser homem, golpeia dos dois lados na velocidade do raio e derruba a tempestade.
## A folha "forma" tem uma linha por gesto: 0 desperta, 1 soco, 2 chute, 3 comanda o raio.
func spawn_forma(f: Fighter) -> void:
	if duel_seed >= 0:
		print("USOU gato FORMA %.1f" % auto_t)
	sfx("rugido", 0.0, 0.0)
	sfx("boom", -2.0, 0.0, 1.2)
	flash(0.6, Color(0.88, 0.95, 1.0))
	shake(0.35)
	for d in [-0.5, 0.0, 0.5]:
		fx.bolt(Vector3(f.position.x + d, 0, 0), 1.8, "raio_azul")
	fx.pillar(f.position, f.data.color)
	f.model.visible = false
	f.invuln = 2.1
	var foe: Fighter = f.opp
	var n := fx.prop("forma", 1.0, false)
	n.hframes = 8
	n.vframes = 4
	var st := {"step": -1, "x": f.position.x, "y": 0.0, "face": f.facing}
	var act := func(t: float) -> Vector3:
		var step := 0 if t < 0.42 else 1 + int((t - 0.42) / 0.2) if t < 1.22 else 5
		if step != st.step:
			st.step = step
			if step > 0:
				st.face = f.facing if step % 2 == 1 else -f.facing
				var off := 1.3 if step < 5 else 2.2
				st.x = clampf(foe.position.x - st.face * off, -STAGE_HALF - 0.5, STAGE_HALF + 0.5)
				st.y = foe.position.y if step < 5 and foe.position.y > 0.4 else 0.0
				fx.bolt(Vector3(st.x, st.y, 0), 1.2, "raio_azul")
				fx.spark(Vector3(st.x, st.y + 1.0, 0.1), f.data.color, 0)
				sfx("choque", -4.0, 0.1, 1.2)
		var row := 0
		var col := 0
		if step == 0:
			col = mini(int(t / 0.42 * 8.0), 7)
		elif step < 5:
			var k := (t - 0.42 - (step - 1) * 0.2) / 0.2
			row = 1 if step % 2 == 1 else 2
			col = int(k * 4.0) % 4 + (0 if row == 1 else 4)
		else:
			row = 3
			col = mini(int((t - 1.22) / 0.38 * 4.0), 3) if t < 1.6 else mini(4 + int((t - 1.6) / 0.1), 7)
		n.frame = row * 8 + col
		n.flip_h = st.face < 0
		n.offset = Vector2(12.0 * st.face, 102.0)
		return Vector3(st.x, st.y, 0.22)
	add_hazard({"owner": f, "node": n, "pos": f.position, "path": act, "hits": 0, "life": 2.05, "on_end": "_forma_out"})
	for k in 4:
		var side: int = f.facing if k % 2 == 0 else -f.facing
		add_hazard({"owner": f, "node": null, "pos": Vector3(0, 1.3, 0), "half": Vector2(0.6, 1.3), "dmg": 50.0, "kb": 0.4, "stun": 0.8,
			"delay": 0.47 + k * 0.2, "life": 0.1, "dir": side, "hitstop": 0.06, "cost": 100.0, "track": 0.0, "sfx": "choque"})
	var b := {"owner": f, "node": null, "pos": Vector3(0, 3.0, 0), "half": Vector2(0.95, 3.0), "dmg": 150.0, "kb": 3.0, "stun": 0.6, "launch": 10.0,
		"delay": 1.6, "life": 0.14, "dir": f.facing, "cost": 100.0, "track": 0.0, "hitstop": 0.18, "sfx": "choque"}
	b["start"] = func():
		for k in 5:
			fx.bolt(Vector3(b.pos.x + (k - 2) * 0.4, 0, 0), 2.1 if k == 2 else 1.6, "raio_azul")
		fx.pillar(Vector3(b.pos.x, 0, 0), f.data.color)
		flash(0.6, Color(0.88, 0.95, 1.0))
		sfx("boom", 2.0, 0.0, 0.9)
		shake(0.5)
	add_hazard(b)


## O efeito passa: um estalo, fumaca, e o gato esta de volta.
func _forma_out(h: Dictionary) -> void:
	var f: Fighter = h.owner
	f.model.visible = true
	h.node.visible = false
	fx.smoke(h.pos + Vector3(0, 1.0, 0), Color(0.8, 0.9, 1.0))
	fx.smoke(f.position + Vector3(0, 0.9, 0), Color(0.8, 0.9, 1.0))
	sfx("miau", -4.0, 0.05, 0.9)


## Sombra de um lutador: aparece, golpeia uma vez e se desfaz. wait e o tempo ate o golpe comecar a descer.
func _spawn_ghost(id: String, clip: String, col: Color, x: float, face: int, wait: float, sc: float, delay: float) -> void:
	var holder := Node3D.new()
	world.add_child(holder)
	holder.add_to_group("relogio")
	holder.position = Vector3(x, 0, 0.1 if sc < 2.0 else -0.35)
	holder.scale = Vector3.ONE * sc
	var body := SpriteBody.new()
	holder.add_child(body)
	body.setup(id, col, true)
	body.blob.visible = false
	var step := func(phase: int, k: float):
		body.show_frame(clip, phase, int(k * body.count(clip, phase)))
		body.place(face, cam)
	step.call(0, 0.0)
	body.mat.set_shader_parameter("fade", 0.0)
	var tw := holder.create_tween()
	tw.tween_interval(delay + 0.001)
	tw.tween_method(func(v): body.mat.set_shader_parameter("fade", v), 0.0, 1.0, 0.12)
	tw.tween_method(func(k): step.call(0, k), 0.0, 0.99, wait + 0.12)
	tw.tween_method(func(k): step.call(1, k), 0.0, 0.99, 0.2)
	tw.tween_method(func(k): step.call(2, k), 0.0, 0.99, 0.16)
	tw.parallel().tween_method(func(v): body.mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.16)
	tw.tween_callback(holder.queue_free)


func on_ult(f: Fighter) -> void:
	_vibra(f, "suprema")
	est[f.pid].supremas += 1
	ult_freeze = 0.95
	if duel_seed >= 0:
		print("USOU ", f.data.id, " SUPREMA %.1f" % auto_t)
	ult_user = f
	sfx("meter_full", 0.0, 0.0, 0.7)
	sfx("boom", -6.0, 0.0, 0.6)
	flash(0.5, f.data.color)
	_show_cutin(f)
	if auto_mode == "--autofight":
		print("ULT ", f.data.id)
		get_tree().create_timer(0.6).timeout.connect(_save_shot.bind("ult_a_%s_%d.png" % [f.data.id, auto_idx]))
		get_tree().create_timer(1.9).timeout.connect(_save_shot.bind("ult_b_%s_%d.png" % [f.data.id, auto_idx]))


# ================================================================== câmera

func shake(a: float) -> void:
	shake_amp = maxf(shake_amp, a * float(aj.v("tremor")))


func _update_camera(delta: float) -> void:
	var pos: Vector3
	var look: Vector3
	match mode:
		"title":
			var ang := sin(clock * 0.25) * 0.45
			pos = Vector3(sin(ang) * 2.4, 1.35 + sin(clock * 0.3) * 0.1, 7.4)
			look = Vector3(sin(ang) * 1.4, 1.95, 0)
		"select":
			pos = Vector3(0, 1.4, 6.6)
			look = Vector3(0, 1.1, 0)
		"dialog":
			pos = Vector3(0, 1.5, 5.6)
			look = Vector3(0, 1.15, 0)
		"ending":
			pos = Vector3(sin(clock * 0.15) * 1.5, 1.4, 4.2)
			look = Vector3(0, 1.3, 0)
		"mode", "help", "diff", "options":
			var ang2 := sin(clock * 0.2) * 0.35
			pos = Vector3(sin(ang2) * 5.0, 1.5, 9.0)
			look = Vector3(sin(ang2) * 4.0, 2.2, 0)
		"stage":
			pos = Vector3(sin(clock * 0.25) * 2.0, 1.8, 11.0)
			look = Vector3(sin(clock * 0.25) * 2.0, 3.0, 0)
		_:
			if fighters.size() < 2:
				return
			var a: Fighter = fighters[0]
			var b: Fighter = fighters[1]
			var mid := (a.position + b.position) * 0.5
			var sep := absf(a.position.x - b.position.x)
			var dist := clampf(5.2 + sep * 0.55, 6.0, 12.0)
			var top := maxf(a.position.y, b.position.y)
			var hy := top * 0.42
			dist = minf(12.0, dist + top * 0.75)
			pos = Vector3(mid.x, 1.35 + hy + sep * 0.04, dist)
			look = Vector3(mid.x, 1.42 + hy + sep * 0.06, 0)
			if ult_freeze > 0.0 and ult_user:
				pos = ult_user.position + Vector3(ult_user.facing * -0.9, 1.5, 4.6)
				look = ult_user.position + Vector3(ult_user.facing * -0.9, 1.2, 0)
			elif mode == "results" or round_state == "over":
				var w: Fighter = match_winner
				if w:
					pos = w.position + Vector3(w.facing * 1.0, 1.5, 4.2)
					look = w.position + Vector3(0, 1.2, 0)
	var gira := 0.0
	var ritmo := 9.0 if ult_freeze > 0.0 else 5.0
	if mode == "fight" and round_state == "ko" and round_t < 0.7 and Engine.time_scale < base_speed:  # K.O.: chega perto de quem caiu
		var v: Fighter = fighters[0] if fighters[0].hp <= 0.0 else fighters[1]
		var lado := signf(v.position.x - v.opp.position.x)
		pos = Vector3(v.position.x - lado * 0.7, 1.2 + v.position.y * 0.6, 4.7)
		look = Vector3(v.position.x - lado * 0.45, 1.05 + v.position.y * 0.6, 0)
		gira = lado * 0.07
		ritmo = 16.0
	var k := minf(1.0, delta * ritmo)
	cam_gira = lerpf(cam_gira, gira, k)
	if cam_target == Vector3.ZERO:
		cam_target = pos
		cam_look = look
	cam_target = cam_target.lerp(pos, k)
	cam_look = cam_look.lerp(look, k)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake_amp * 0.5
	shake_amp = maxf(0.0, shake_amp - delta * 1.2)
	cam.position = cam_target + sh
	cam.look_at(cam_look + sh * 0.5)
	cam.rotate_object_local(Vector3.BACK, cam_gira)
	if stage_root:
		stage_root.follow(cam_target.x, cam)


# ================================================================== HUD

func clear_hud() -> void:
	for c in hud.get_children():
		c.queue_free()
	for c in overlay.get_children():
		c.queue_free()
	placar = null
	treino = null
	combo_lbl.clear()
	announce_lbl = null
	sys_panel = null
	cutin = null
	dim_rect.color.a = 0.0


func build_hud() -> void:
	clear_hud()
	hud.visible = true
	overlay.visible = true
	placar = HudLuta.new()
	hud.add_child(placar)
	placar.prepara(self)
	for p in 2:
		var cl := HudLuta.Combo.new()
		cl.m = self
		cl.p = p
		cl.cor = fighters[p].data.color
		cl.position = Vector2(56 if p == 0 else 1044, 236)
		cl.size = Vector2(500, 150)
		cl.pivot_offset = Vector2(500 if p == 1 else 0, 80)
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.modulate.a = 0.0
		hud.add_child(cl)
		combo_lbl.append(cl)
	if game_mode == 6:
		lbl(hud, "ANDAR %d" % torre.andar, 28, Vector2(700, 128), Color(1.0, 0.5, 0.4) if torre.guardiao() else CYAN, HORIZONTAL_ALIGNMENT_CENTER, 200, true)
	if game_mode == 8:
		MenuPecas.retangulo(hud, Rect2(695, 129, 210, 32), Color(MenuPecas.TINTA, 0.8))
		lbl(hud, Torneio.FASES[torneio.fase].to_upper(), 22, Vector2(650, 130), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 300, true)
	if game_mode == 4:
		treino = Treino.new()
		hud.add_child(treino)
		treino.prepara(self)
	announce_lbl = HudLuta.Impacto.new()
	announce_lbl.m = self
	announce_lbl.position = Vector2(800, 374)
	overlay.add_child(announce_lbl)


func _update_hud(delta: float) -> void:
	if fighters.size() < 2 or not is_instance_valid(placar):
		return
	placar.tick(delta)
	for p in 2:
		combo_t[p] = maxf(0.0, combo_t[p] - delta)
		combo_lbl[p].modulate.a = clampf(combo_t[p] * 3.0, 0.0, 1.0)


func combo_lbl_show(p: int, n: int) -> void:
	if n < 2 or combo_lbl.size() < 2:
		return
	combo_lbl[p].mostra(n, roundi(est[p].neste))
	combo_t[p] = 1.2
	combo_lbl[p].scale = Vector2(1.25, 1.25)
	combo_lbl[p].create_tween().tween_property(combo_lbl[p], "scale", Vector2.ONE, 0.12)


## y e tam: no comeco do round fica acima das cabecas; no fim, embaixo, para nao tapar os rostos.
func announce(text: String, col: Color, y := 374.0, tam := 1.0) -> void:
	if announce_lbl == null:
		return
	if anuncio_tw:
		anuncio_tw.kill()
	announce_lbl.texto = text
	announce_lbl.cor = col
	announce_lbl.corte = 0.0
	announce_lbl.modulate.a = 1.0
	announce_lbl.position.y = y
	announce_lbl.scale = Vector2(1.7, 1.7) * tam
	announce_lbl.rotation = -0.05
	var tw := announce_lbl.create_tween()
	anuncio_tw = tw
	tw.set_ignore_time_scale(true)
	tw.tween_property(announce_lbl, "scale", Vector2.ONE * tam, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(announce_lbl, "corte", 1.0, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.85)
	tw.tween_property(announce_lbl, "modulate:a", 0.0, 0.3)


func show_system(title: String, body: String, life := 2.2, col := CYAN) -> void:
	if is_instance_valid(sys_panel):
		sys_panel.queue_free()
	var pc := sys_window(overlay, title, body, Vector2(550, 168), 500, col)
	sys_panel = pc
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(pc, "modulate:a", 1.0, 0.12)
	tw.tween_interval(life)
	tw.tween_property(pc, "modulate:a", 0.0, 0.3)
	tw.tween_callback(pc.queue_free)


## Nome da habilidade, embaixo do retrato de quem usou: o meio da tela fica livre para a luta.
func _nome_golpe(f: Fighter, nome: String) -> void:
	var p := f.pid
	if is_instance_valid(golpe_lbl[p]):
		golpe_lbl[p].queue_free()
	var w := font_corte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 64.0
	var x := 20.0 if p == 0 else 1580.0 - w
	var no := Control.new()
	no.position = Vector2(x + (-60.0 if p == 0 else 60.0), 146)
	no.modulate.a = 0.0
	overlay.add_child(no)
	golpe_lbl[p] = no
	var s := 18.0 if p == 0 else -18.0
	for q in [[Vector2(0, 5), f.data.color], [Vector2.ZERO, Color(HudLuta.TINTA, 0.95)]]:  # sombra na cor do lutador
		var pg := Polygon2D.new()
		pg.polygon = PackedVector2Array([Vector2(maxf(s, 0.0), 0), Vector2(w + minf(s, 0.0) + maxf(s, 0.0), 0), Vector2(w + minf(-s, 0.0) + maxf(s, 0.0) - 0.0, 46), Vector2(maxf(-s, 0.0), 46)])
		pg.position = q[0]
		pg.color = q[1]
		no.add_child(pg)
	lbl(no, nome, 34, Vector2(0, 0), f.data.color.lerp(Color.WHITE, 0.55), HORIZONTAL_ALIGNMENT_CENTER, w, true).add_theme_font_override("font", font_corte)
	var tw := no.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(no, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(no, "position:x", x, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(no, "modulate:a", 0.0, 0.25)
	tw.tween_callback(no.queue_free)


func flash(a: float, col := Color.WHITE) -> void:
	flash_rect.color = Color(col.r, col.g, col.b, a)
	var tw := flash_rect.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(flash_rect, "color:a", 0.0, 0.35)


func _show_cutin(f: Fighter, linha := "[ SISTEMA ]  HABILIDADE SUPREMA ATIVADA", nome := "") -> void:
	if is_instance_valid(cutin):
		cutin.queue_free()
	dim_rect.color = Color(0, 0, 0, 0.5)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(c)
	cutin = c
	var band := ColorRect.new()
	band.color = Color(f.data.color.r * 0.3, f.data.color.g * 0.3, f.data.color.b * 0.3, 0.92)
	band.position = Vector2(-800 - 2400 * f.facing, 560)  # sobra dos lados para telas ultralargas
	band.size = Vector2(3200, 170)
	band.pivot_offset = Vector2(1600, 85)
	band.rotation = -0.045 * f.facing
	c.add_child(band)
	var edge := ColorRect.new()
	edge.color = f.data.color
	edge.position = Vector2(0, 0)
	edge.size = Vector2(3200, 7)
	band.add_child(edge)
	var edge2: ColorRect = edge.duplicate()
	edge2.position = Vector2(0, 163)
	band.add_child(edge2)
	lbl(band, linha, 25, Vector2(800, 14), f.data.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	lbl(band, nome if nome != "" else f.data.ult.to_upper(), 98, Vector2(800, 32), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true).add_theme_font_override("font", font_corte)
	var tw := band.create_tween()
	tw.tween_property(band, "position:x", -800.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# desenho grande entra pelo lado de quem ativou e continua deslizando devagar
	var art := _art(c, "gato_forma" if f.data.id == "gato" else f.data.get("art_ult", f.data.id), 4.0, f.facing < 0, f.cor)
	var ax := 60.0 if f.facing > 0 else 1540.0 - art.size.x
	art.position = Vector2(ax - 1100.0 * f.facing, 90)
	c.move_child(art, 0)
	var ta := art.create_tween()
	ta.tween_property(art, "position:x", ax, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ta.tween_property(art, "position:x", ax + 50.0 * f.facing, 1.2)


func _end_ult_cutin() -> void:
	dim_rect.color.a = 0.0
	if is_instance_valid(cutin):
		var c := cutin
		var tw := c.create_tween()
		tw.tween_property(c, "modulate:a", 0.0, 0.2)
		tw.tween_callback(c.queue_free)


# ================================================================== testes automáticos

func _pose_test() -> void:
	mode = "posetest"
	load_stage(0)
	var states := ["idle", "light1", "light2", "light3", "heavy", "fwd", "low", "special", "block", "hit", "down", "win", "ult", "jump"]
	for fi in Roster.LIST.size():
		for si in states.size():
			var f := make_fighter(fi, 0)
			f.position = Vector3(-13.0 + si * 2.0, 0, -fi * 3.0)
			f.facing = 1
			f.dummy = true
			var s: String = states[si]
			f.set_meta("clip", s)
			title_fighters.append(f)
	cam.position = Vector3(0, 6, 11)
	cam.look_at(Vector3(0, 0.5, -4.5))
	cam.fov = 60


## Vitrine dos modelos: os quatro em guarda (angulo do jogo e de frente) e closes dos rostos.
func _showcase() -> void:
	mode = "showcase"
	var st := 0
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--stage" and i + 1 < args.size():
			st = int(args[i + 1])
	load_stage(st)
	for fi in Roster.LIST.size():
		var f := make_fighter(fi, 0)
		f.position = Vector3(-6.4 + fi * 1.6, 0, 0)
		f.facing = 1
		f.dummy = true
		f.state = "idle"
		title_fighters.append(f)
	cam.fov = 36


func _showcase_step(delta: float) -> void:
	# 0: angulo do jogo  1: de frente  2..5: rosto de cada um
	var phase := clampi(int((auto_t - 1.0) / 0.6), 0, 7)
	for f in title_fighters:
		f.st_time += delta
		f.animate(delta)
	if phase == 0:
		cam.position = Vector3(0, 1.35, 8.6)
		cam.look_at(Vector3(0, 0.95, 0))
	elif phase == 1:
		cam.position = Vector3(0, 1.3, 8.4)
		cam.look_at(Vector3(0, 0.95, 0))
	elif phase <= 6:
		var f: Fighter = title_fighters[phase - 2]
		var head: Vector3 = f.model.head()
		cam.position = head + Vector3(0.1, 0, 1.6)
		cam.look_at(head)
	var shots := ["vitrine_jogo.png", "vitrine_frente.png", "rosto_0.png", "rosto_1.png", "rosto_2.png", "rosto_3.png", "rosto_4.png"]
	if auto_idx < shots.size() and auto_t >= 1.4 + auto_idx * 0.6:
		_save_shot(shots[auto_idx])
		auto_idx += 1
	elif auto_idx >= shots.size() and auto_t > 1.4 + shots.size() * 0.6 + 0.3:
		get_tree().quit()


func _auto_step(delta: float) -> void:
	auto_t += delta
	if auto_mode == "--showcase":
		_showcase_step(delta)
		return
	if auto_mode == "--posetest":
		for f in title_fighters:
			var c: String = f.get_meta("clip")
			f.model.show_frame(c, 1 if f.model.count(c, 1) > 0 else 0, 0)
			f.model.place(1, cam)
		cam.position = Vector3(0, 7, 12)
		cam.look_at(Vector3(0, 0.3, -4.5))
		if auto_t > 1.5 and auto_idx == 0:
			auto_idx = 1
			_save_shot("poses.png")
			cam.position = Vector3(-5, 1.6, 4.5)
			cam.look_at(Vector3(-5, 1.0, 0))
		elif auto_t > 2.0 and auto_idx == 1:
			auto_idx = 2
			get_tree().quit()
		return
	if auto_mode in ["--historia", "--torneio", "--treino", "--desafios", "--torre"]:
		_auto_modes(delta)
		return
	if auto_mode == "--video":
		_video_step()
		return
	if auto_mode == "--menus":
		var acts := ["s:m_titulo", "go_mode", "s:m_modo", "go_options", "s:m_opcoes", "go_help", "s:m_ajuda", "go_select", "s:m_selecao", "go_diff", "s:m_dificuldade", "sel_hist", "s:m_historia", "go_stage", "s:m_arena", "quit"]
		if auto_idx < acts.size() and auto_t >= 1.5 + auto_idx * 0.8:
			var act: String = acts[auto_idx]
			auto_idx += 1
			if act.begins_with("s:"):
				_save_shot(act.substr(2) + ".png")
			elif act == "go_select":
				game_mode = 0
				sel = [8, 5]
				var ar := OS.get_cmdline_user_args()
				var at := ar.find("--sel")
				if at >= 0 and at + 2 < ar.size():
					sel = [int(ar[at + 1]), int(ar[at + 2])]
				go_select()
			elif act == "sel_hist":
				game_mode = 3
				sel = [7, 0]
				go_select()
			elif act == "quit":
				get_tree().quit()
			else:
				call(act)
		return
	if auto_mode == "--autofight":
		var marks := [3.0, 7.0, 12.0, 18.0, 25.0, 33.0, 42.0]
		if auto_idx < marks.size() and auto_t >= marks[auto_idx]:
			_save_shot("luta_%d.png" % auto_idx)
			auto_idx += 1
		if fighters.size() == 2 and auto_idx >= 2:
			for f in fighters:
				if f.meter < 100.0 and auto_t > 15.0:
					f.meter = minf(100.0, f.meter + delta * 20.0)
		if auto_t > 50.0 or mode == "results" and auto_t > 5.0:
			_save_shot("fim.png")
			print("AUTOFIGHT FIM hp=", fighters[0].hp, " ", fighters[1].hp, " rounds=", fighters[0].rounds_won, "-", fighters[1].rounds_won)
			get_tree().quit()


## Video de demonstracao: titulo, selecao e tres trechos de luta entre CPUs. Gravar com --write-movie.
var montage := false  # --novos semente
var duel_seed := -1  # --duelo a b arena semente: grava uma luta inteira entre dois lutadores
var VIDEO := [[0.0, "titulo"], [2.5, "selecao"], [6.0, 4, 15, 6], [20.0, 7, 0, 9], [34.0, 6, 3, 8], [48.0, 5, 7, 7], [62.0, 8, 6, 10]]


func _video_step() -> void:
	if auto_idx < VIDEO.size() and auto_t >= VIDEO[auto_idx][0]:
		var v: Array = VIDEO[auto_idx]
		auto_idx += 1
		seed(40 + auto_idx if duel_seed < 0 else duel_seed)
		if v[1] is String:
			if v[1] == "selecao":
				game_mode = 1
				sel = [v[2], v[3]] if v.size() > 3 else [15, 7] if duel_seed < 0 else [VIDEO[1][1], VIDEO[1][2]]
				go_select()
			return
		game_mode = 2
		sel = [v[1], v[2]]
		stage_idx = v[3]
		start_match()
		cam_target = Vector3.ZERO
		for f in fighters:
			f.meter = 60.0 if duel_seed < 0 else 90.0
	if montage:
		var seg := fmod(auto_t - 2.0, 27.0)
		if fighters.size() == 2 and mode == "fight" and seg > 14.0 and seg < 14.02:  # a segunda metade tambem merece supremas
			for f in fighters:
				f.meter = 100.0
		if auto_t >= 83.0:
			print("MONTAGEM semente=%d" % duel_seed)
			get_tree().quit()
	elif duel_seed >= 0:
		am_t = am_t + 1.0 / 60.0 if mode == "results" else 0.0
		if am_t > 3.5 or auto_t > 110.0:
			print("DUELO semente=%d tempo=%.0f vencedor=%s rounds=%d-%d" % [duel_seed, auto_t, match_winner.data.id if match_winner else "-", fighters[0].rounds_won if fighters.size() > 1 else 0, fighters[1].rounds_won if fighters.size() > 1 else 0])
			get_tree().quit()
	elif auto_t >= 76.0:
		get_tree().quit()


func _save_shot(n: String) -> void:
	if auto_shots == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(auto_shots.path_join(n))
	print("SHOT ", n)


# ------------------------------------------------ historia, torneio e treino automaticos

var tour: Array = []
var tour_log := {}
var am_t := 0.0
var am_mode := ""
var am_shot := false


func _auto_start(args: PackedStringArray) -> void:
	var hero := 0
	var foe := -1
	var part := Vector2i(0, 1)
	for i in args.size():
		if args[i] == "--sel" and i + 1 < args.size():
			hero = int(args[i + 1])
		if args[i] == "--rival" and i + 1 < args.size():
			foe = int(args[i + 1])
		if args[i] == "--parte" and i + 2 < args.size():
			part = Vector2i(int(args[i + 1]), int(args[i + 2]))
	match auto_mode:
		"--historia":
			game_mode = 3
			diff = 0
			sel = [hero, 0]
			start_story()
		"--torre":
			sel = [hero, 0]
			comeca_torre()
		"--treino":
			game_mode = 4
			sel = [hero, 1]
			start_match()
		"--desafios":
			game_mode = 5
			sel = [hero, 3 if hero != 3 else 1]
			stage_idx = Roster.HOME[hero]
			start_match()
		"--filme":
			game_mode = 2
			sel = [hero, 1 if hero != 1 else 2]
			stage_idx = Roster.HOME[hero]
			start_match()
			filme = Filme.new(self)
		"--alinhar":
			game_mode = 2
			sel = [hero, foe if foe >= 0 else 1 if hero != 1 else 2]
			start_match()
			filme = Alinhar.new(self)
		"--torneio":
			game_mode = 2
			var k := 0
			for i in Roster.LIST.size():
				for j in range(i + 1, Roster.LIST.size()):
					if k % part.y == part.x:
						for _r in 2:
							tour.append([i, j])
							tour.append([j, i])
					k += 1
			sel = tour[0]
			start_match()


func _auto_modes(delta: float) -> void:
	am_t += delta
	if mode != am_mode:
		am_mode = mode
		am_t = 0.0
		am_shot = false
	if auto_mode == "--desafios":
		if round_state != "fight":
			return
		if not trial.demo and trial.won_t < 0.0:
			if am_shot:
				print("DESAFIO %s %d %s: %s" % [fighters[0].data.id, trial.idx + 1, Desafios.LIST[trial.idx].name, "ok" if trial.fails == 0 else "FALHA"])
				trial.fails = 0
				trial.idx += 1
				if trial.idx >= Desafios.LIST.size():
					get_tree().quit()
					return
			am_shot = true
			trial.start_demo()
		if trial.idx == 3 and trial.best == 5 and auto_idx == 0:
			auto_idx = 1
			_save_shot("desafio_%s.png" % fighters[0].data.id)
		return
	if auto_mode == "--treino":
		var f: Fighter = fighters[0]
		if round_state != "fight":
			return
		dummy_mode = int(auto_t / 5.0) % 4
		if f.can_act():
			f.buffer = ["light", "heavy", "special", "ult"][int(auto_t) % 4]
			f.buffer_t = 0.2
		if not am_shot and auto_t > 7.0:
			am_shot = true
			_save_shot("treino.png")
		if auto_t > 24.0:
			print("TREINO OK hp=%d/%d combo=%d" % [f.opp.hp, f.opp.max_hp, train_hits])
			get_tree().quit()
		return
	match mode:
		"torre":
			if match_winner.pid != 0:
				print("TORRE %s parou no andar %d contra %s %s bencaos=%s dano=%d combo=%d" % [fighters[0].data.id, torre.andar, fighters[1].data.id, torre.afixo, torre.b[0], roundi(torre.dano), torre.combo])
				auto_idx += 1
				if auto_idx >= 3:
					get_tree().quit()
				else:
					comeca_torre()
			elif am_t > 0.1:
				torre.pega(torre.ofertas().pick_random())
				sobe_torre()
		"dialog":
			if am_t > 1.2 * base_speed and not am_shot:
				am_shot = true
				_save_shot("hist_%d_%d.png" % [sel[0], story_step])
			if am_t > 1.8 * base_speed:
				start_match()
		"results":
			if auto_mode == "--torneio":
				print("LUTA %s x %s -> %s (%d-%d)" % [fighters[0].data.id, fighters[1].data.id, match_winner.data.id, fighters[0].rounds_won, fighters[1].rounds_won])
				print("REGRAS perdidas=%d agarroes=%d rupturas=%d subidas=%d paredes=%d contras=%d despertares=%d" % [perfects, throws, bursts, chases, walls, contras, despertares])
				contras = 0
				despertares = 0
				bursts = 0
				chases = 0
				walls = 0
				perfects = 0
				throws = 0
				tour.pop_front()
				if tour.is_empty():
					get_tree().quit()
				else:
					sel = tour[0]
					start_match()
			elif am_t > 0.5:
				print("CAPITULO %d contra %s: %s" % [story_step + 1, fighters[1].data.id, "venceu" if match_winner.pid == 0 else "perdeu"])
				_story_continue()
		"ending":
			if am_t > 1.5 * base_speed and not am_shot:
				am_shot = true
				_save_shot("final_%d.png" % sel[0])
			if am_t > 2.2 * base_speed:
				print("HISTORIA COMPLETA ", Roster.LIST[sel[0]].id)
				get_tree().quit()


func _face(parent: Node, id: String, pos: Vector2, size: float, flip: bool, roupa := 0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = SpriteBody.portrait(id, roupa)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.flip_h = flip
	r.position = pos
	r.size = Vector2(size, size)
	parent.add_child(r)
	return r


## Passo de escala para _art que deixa todos com altura parecida e dentro de alt_max.
func zoom_ate(id: String, alt_max: float) -> float:
	var h: int = load("res://assets/sprites/arte_%s.png" % id).get_height()
	return maxf(1.0, minf(3.0, floorf(alt_max / h)) - (1.0 if h < 180 else 0.0))


## Desenho grande do lutador (escala inteira, pixels nitidos).
func _art(parent: Node, id: String, zoom: float, flip: bool, roupa := 0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/sprites/arte_%s.png" % id)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if roupa > 0 and Cores.LISTA.has(id):
		r.material = Cores.material(id, roupa)
	r.flip_h = flip
	if r.texture.get_height() < 180:  # desenhos menores ganham um passo de escala
		zoom += 1.0
	r.size = r.texture.get_size() * zoom
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r
