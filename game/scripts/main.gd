class_name Jogo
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
var game_mode := Modo.CPU  # veja modo.gd
var torre: Torre = null
var torre_rec := {}   # lutador -> andares vencidos
var torneio: Torneio = null  # modo torneio; existe desde a selecao
var torneio_rec := {}  # lutador -> titulos
var fenda: Fenda = null  # modo Fenda do Dia
var equipe: Equipe = null  # modo Equipe 3 contra 3; existe desde a entrada
var contrato: Contratos = null  # modo Contratos; existe desde a lista
var contratos_rec := {}  # contrato -> estrelas
var fenda_rec := {}      # dia, pontos, seq, fechadas, ultimo, recorde (veja Fenda.le)
var est := [{}, {}]   # numeros da luta, por lado
var diff := 1
var story_step := 0
var story_foes: Array = []
var boss_unlocked := false
var dummy_mode := 0  # treino: veja Treino.BONECO
var dummy_ai: FighterAI
var train_dmg := 0.0
var train_hits := 0
var train_t := 0.0
var treino: Treino = null  # so no modo treino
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
var quebras := 0  # defesas quebradas
var despertares := 0
var trial: Desafios = null
var trials_done := {}
var conq: Conquistas  # conquistas e registro do jogador
var aula: Tutorial = null  # so no modo tutorial
var music_name := ""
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
var announce_lbl: HudLuta.Impacto
var sys_panel: PanelContainer
var sys_lbl: Label
var cutin: Control
var flash_rect: ColorRect
var dim_rect: ColorRect
var quadro: ColorRect   # quadro de impacto (shaders/quadro.gdshader)

# partes do jogo, cada uma num arquivo
var sons := Sons.new(self)
var soltos := GolpesSoltos.new(self)
var regras := Regras.new(self)
var camera := CameraLuta.new(self)
var letreiros := Letreiros.new(self)
var licao := Licao.new(self)  # o que derrubou o jogador, e o treino contra isso
var historia := Historia.new(self)
var casa := RegrasCasa.new(self)  # regras da casa e placar de 2 jogadores
var sombra := Sombra.new(self)  # habitos da pessoa, e a luta contra eles
var auto := Automacao.new(self)
var travessia := Travessia.new(self)  # a hora racha e a luta muda de arena
var avisou_save := false

# testes automáticos
var auto_shots := ""
var auto_mode := ""


func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	var teste := Automacao.texto(args, "--perfil").validate_filename()
	if teste != "":
		perfil = "teste_%s_" % teste
	auto.le_opcoes(args)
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
	sons._setup_audio()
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

	Engine.time_scale = base_speed
	_load_progress()
	aj.carrega()
	conq = Conquistas.new(self)
	add_child(conq)
	replay = Replay.new(self)
	add_child(replay)
	add_child(travessia)
	pagina = Pagina.new(self)
	add_child(pagina)
	Aquece.liga(self)
	auto.comeca(args)


# ================================================================== entrada

func human_input(p: int) -> Dictionary:
	return treino.filtra(ctl.luta(p)) if treino else ctl.luta(p)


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
	travessia.limpa()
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
	if mode != "title" and (game_mode == Modo.HISTORIA and historia.secreto() or game_mode == Modo.SOMBRA):  # o reflexo veste a quinta cor, e o heroi nunca a mesma
		f.cor = Cores.REFLEXO if p == 1 else f.cor % Cores.REFLEXO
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
	casa.zera_placar()
	torneio = null
	equipe = null
	contrato = null
	paused = false
	play_music("menu")
	abre(TelaMenu.new(), "mode")


func escolhe_modo(g: int) -> void:
	game_mode = g
	cor = [0, 0]  # tutorial e CPU x CPU nao passam pela selecao: nada de roupa da luta anterior
	if g == Modo.TUTORIAL:  # sempre a mesma dupla, sem passar pela selecao
		sel = [0, 3]
		stage_idx = Roster.HOME[0]
		start_match()
	elif g == Modo.CPU_CPU:
		sel = [randi() % n_play(), randi() % n_play()]
		go_stage()
	elif g == Modo.TORNEIO:
		abre(TelaTorneio.new(), "torneio")
	elif g == Modo.EQUIPE:
		abre(TelaEquipe.new(), "equipe")
	elif g == Modo.DESAFIOS:
		abre(TelaDesafios.new(), "desafios")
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
	return game_mode in [Modo.TREINO, Modo.DESAFIOS, Modo.TUTORIAL]


func go_select() -> void:
	play_music("menu")
	licao.esquece()
	sombra.devolve()
	torre = null
	fenda = null
	if torneio:
		torneio.na_selecao()
	sel_locked = [false, game_mode in [Modo.HISTORIA, Modo.DESAFIOS, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.CONTRATO, Modo.SOMBRA]]
	sel = [sel[0] % n_play(), sel[1] % n_play()]
	cor = [cor_de(0), 0]
	clear_fighters()
	clear_hud()
	if stage_root == null:
		load_stage(0)
	if game_mode == Modo.EQUIPE:
		abre(TelaEquipeMonta.new(), "select")
		return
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
	var id: String = Roster.LIST[sel[p]].id
	var k := int(cor_pref.get(id, 0)) if p == 0 else 0
	return k if k >= 0 and k < Cores.total(self, id) else 0


func n_play() -> int:
	return Roster.LIST.size() if boss_unlocked or auto_mode != "" else Roster.BOSS


func _load_progress() -> void:
	var cf := ConfigFile.new()
	if not Arquivo.abre(cf, "user://%sprogresso.cfg" % perfil):
		return
	boss_unlocked = cf.get_value("jogo", "sineira", false) is bool and cf.get_value("jogo", "sineira", false)
	var dif: Variant = cf.get_value("jogo", "dificuldade", 1)
	diff = clampi(int(dif), 0, Roster.DIFFS.size() - 1) if dif is int or dif is float else 1
	trials_done = Desafios.le(cf.get_value("jogo", "desafios", {}))
	torre_rec = Torneio.le_numeros(cf.get_value("jogo", "torre", {}), 1 << 30)
	contratos_rec = Contratos.le(cf.get_value("jogo", "contratos", {}))
	fenda_rec = Fenda.le(cf.get_value("jogo", "fenda", {}))
	torneio_rec = Torneio.le(cf.get_value("jogo", "torneios", {}))
	cor_pref = Torneio.le_numeros(cf.get_value("jogo", "cores", {}), Cores.REFLEXO)
	sombra.rec = Sombra.le(cf.get_value("jogo", "sombra", {}))
	historia.vistos = FinalVerdadeiro.le(cf.get_value("jogo", "verdadeiro", {}))
	casa.le(cf.get_value("jogo", "regras", {}))
	TutorialAvancado.feitas = TutorialAvancado.le(cf.get_value("jogo", "tutorial", {}))


func _save_progress() -> void:
	if auto_mode != "":
		return
	var cf := ConfigFile.new()
	cf.load("user://%sprogresso.cfg" % perfil)
	cf.set_value("jogo", "sineira", boss_unlocked)
	cf.set_value("jogo", "dificuldade", diff)
	cf.set_value("jogo", "desafios", trials_done)
	cf.set_value("jogo", "torre", torre_rec)
	cf.set_value("jogo", "fenda", fenda_rec)
	cf.set_value("jogo", "contratos", contratos_rec)
	cf.set_value("jogo", "torneios", torneio_rec)
	cf.set_value("jogo", "cores", cor_pref)
	cf.set_value("jogo", "sombra", sombra.rec)
	cf.set_value("jogo", "verdadeiro", historia.vistos)
	cf.set_value("jogo", "regras", casa.rec)
	cf.set_value("jogo", "tutorial", TutorialAvancado.feitas)
	conq.grava(cf)
	if not Arquivo.grava(cf, "user://%sprogresso.cfg" % perfil) and not avisou_save:
		avisou_save = true  # uma vez por sessao
		show_system("[ SISTEMA ]", "Não foi possível salvar o progresso. Confira o espaço em disco.", 4.0, Color(1.0, 0.6, 0.35))


func go_diff() -> void:
	abre(TelaDificuldade.new(), "diff")


func dificuldade_ok() -> void:
	if torneio:
		torneio.comeca()
	elif game_mode == Modo.HISTORIA:
		start_story()
	else:
		go_stage()


# ------------------------------------------------------------------ treino

func _dummy_input(f: Fighter, dt: float) -> Dictionary:
	if aula:
		return aula.boneco(dt)
	if trial:
		return trial.boneco(f)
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
	ctl.dicas(menu_ui, [["dir", "escolhe"], ["ok", "entrar"]] + casa.dica() + [["back", "volta"]], 862)
	casa.na_arena()
	for i in Roster.STAGES.size():
		var on := i == stage_idx
		var fr := Panel.new()
		fr.add_theme_stylebox_override("panel", sys_style(CYAN if on else Color(0.3, 0.4, 0.5), 0.9))
		var gap := 1500.0 / cols
		var in_row: int = mini(cols, Roster.STAGES.size() - i / cols * cols)
		fr.position = Vector2(804 - in_row * gap * 0.5 + i % cols * gap, 862 - (rows - i / cols) * 86)
		fr.size = Vector2(gap - 8.0, 78)
		fr.gui_input.connect(_clica_arena.bind(i))
		menu_ui.add_child(fr)
		var th := TextureRect.new()
		th.texture = Arena.picture(Roster.STAGES[i].id)
		th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		th.position = fr.position + Vector2(5, 5)
		th.size = fr.size - Vector2(10, 10)
		th.modulate = Color.WHITE if on else Color(0.5, 0.5, 0.55)
		th.mouse_filter = Control.MOUSE_FILTER_IGNORE
		menu_ui.add_child(th)


## Mouse: o primeiro clique escolhe a arena, o clique na escolhida entra.
func _clica_arena(ev: InputEvent, i: int) -> void:
	if mode != "stage" or not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if i == stage_idx:
		sfx("system")
		start_match.call_deferred()
	else:
		stage_idx = i
		sfx("menu_move", -6.0)
		_draw_stage.call_deferred()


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
					historia.sai_do_final()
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
				elif n.aba != 0 and casa.vale():
					casa.abre()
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
		camera._update_camera(delta)
	if quadro.visible:
		camera._quadro_foco()
	_update_hud(delta)
	if auto_mode != "":
		auto._auto_step(delta)


## Os dois lados escolhidos: segue para a dificuldade, a arena ou direto para a luta.
func selecao_ok() -> void:
	if torneio:
		go_diff()
		return
	match game_mode:
		Modo.DESAFIOS:
			sel[1] = 3 if sel[0] != 3 else 1
			stage_idx = Roster.HOME[sel[0]]
			start_match()
		Modo.TORRE: comeca_torre()
		Modo.FENDA: comeca_fenda()
		Modo.CONTRATO: contrato.lutar()
		Modo.CPU, Modo.HISTORIA, Modo.SOMBRA: go_diff()
		_: go_stage()


func comeca_torre() -> void:
	game_mode = Modo.TORRE
	torre = Torre.new(self)
	sobe_torre()


## Entra no andar atual da Torre.
func sobe_torre() -> void:
	sel[1] = torre.rival
	stage_idx = Roster.HOME[sel[1]]
	start_match()


func comeca_fenda() -> void:
	game_mode = Modo.FENDA
	fenda = Fenda.new(self)
	clear_hud()
	clear_fighters()
	abre(TelaFenda.new(), "fenda")


## Rounds para vencer a luta.
func alvo() -> int:
	return 1 if game_mode in [Modo.TORRE, Modo.FENDA, Modo.EQUIPE, Modo.CONTRATO] else casa.alvo()


# ================================================================== partida

func start_match() -> void:
	mode = "fight"
	paused = false
	if game_mode != Modo.TORRE:
		torre = null
	if game_mode != Modo.FENDA:
		fenda = null
	if game_mode != Modo.EQUIPE:
		equipe = null
	if game_mode != Modo.CONTRATO:
		contrato = null
	Engine.time_scale = base_speed
	licao.zera()
	sombra.zera()
	if game_mode == Modo.SOMBRA:
		sombra.espelha()
	clear_menu()
	clear_fighters()
	load_stage(stage_idx)
	var a := make_fighter(sel[0], 0)
	var b := make_fighter(sel[1], 1)
	a.opp = b
	b.opp = a
	if game_mode == Modo.CPU_CPU:
		a.controller = FighterAI.new(0.7)
	elif auto_mode in ["--historia", "--torre", "--fenda", "--contratos"]:
		a.controller = FighterAI.new(1.0)
	if game_mode != Modo.DOIS:
		b.controller = FighterAI.new(Roster.DIFFS[diff].level if game_mode in [Modo.CPU, Modo.HISTORIA, Modo.SOMBRA] else torre.nivel() if game_mode == Modo.TORRE else fenda.nivel() if fenda else 0.7)
	if game_mode == Modo.TORNEIO:
		torneio.arma(a, b)
	elif equipe:
		equipe.arma(a, b)
	elif game_mode == Modo.SOMBRA:
		sombra.arma(b)
	if training():
		dummy_mode = 0
		b.dummy = true
		dummy_ai = b.controller
		train_dmg = 0.0
		train_hits = 0
	if game_mode == Modo.HISTORIA and sel[1] == Roster.BOSS:
		b.max_hp = 1250.0
	if game_mode == Modo.HISTORIA:
		historia.arma(a, b)
	fighters = [a, b]
	vozes.cala()
	vozes.prepara([a.data.id, b.data.id])
	if game_mode == Modo.TORRE:
		torre.arma(a, b)
	elif fenda:
		fenda.arma(a, b)
	elif contrato:
		contrato.arma(a, b)
	casa.arma(a, b)
	for p in 2:
		est[p] = {"dano": 0.0, "golpes": 0, "combo": 0, "perfeitas": 0, "supremas": 0, "contras": 0, "neste": 0.0}
	hitstop = 0.0
	ult_freeze = 0.0
	ult_user = null
	round_num = 1
	match_winner = null
	build_hud()
	travessia.comeca()
	Aquece.liga(self)
	play_music("sori" if game_mode in [Modo.HISTORIA, Modo.TORRE] and sel[1] == Roster.BOSS else Roster.STAGES[stage_idx].get("music", Roster.STAGES[stage_idx].id))  # a chefe tem tema proprio na historia e na torre
	start_round()
	trial = Desafios.new(self) if game_mode == Modo.DESAFIOS else null
	aula = TutorialAvancado.cria(self) if game_mode == Modo.TUTORIAL else null


func start_round() -> void:
	round_state = "intro"
	round_t = 0.0
	timer = casa.tempo()
	Engine.time_scale = base_speed
	fighters[0].reset_round(-2.4, 1)
	fighters[1].reset_round(2.4, -1)
	if game_mode == Modo.TORRE:
		torre.entra(fighters[0], fighters[1])
	elif fenda:
		fenda.entra()
	elif contrato:
		contrato.entra()
	elif equipe:
		equipe.entra()
	if game_mode == Modo.HISTORIA:
		historia.entra()
	limpa_golpes()
	var opp_name: String = fighters[1].data.name
	if game_mode == Modo.TORRE:
		var g: String = "GUARDIÃO %s\n" % torre.afixo if torre.guardiao() else ""
		show_system("[ TORRE ]  Andar %d" % torre.andar, g + "Derrote %s." % opp_name, 2.2, Color(1.0, 0.45, 0.35) if g != "" else CYAN)
	elif fenda:
		show_system("[ FENDA ]  %s" % ("Guardião" if fenda.guardiao() else "Luta %d de %d" % [fenda.etapa + 1, Fenda.LUTAS]), "%s\nDerrote %s." % [fenda.nomes(), opp_name], 1.5, fenda.regra[4])
	elif equipe:
		equipe.aviso()
	elif contrato:
		contrato.aviso()
	elif game_mode == Modo.SOMBRA:
		sombra.aviso()
	elif not game_mode in [Modo.DESAFIOS, Modo.TUTORIAL]:  # no desafio ja ha a janela do combo
		show_system("[ MISSÃO ]  Round %d" % round_num, "Derrote %s." % opp_name if game_mode in [Modo.CPU, Modo.HISTORIA] else "Complete a sequência" if game_mode == Modo.DESAFIOS else "Treino livre" if game_mode == Modo.TREINO else "%s  vs  %s" % [fighters[0].data.name, opp_name])
	sfx("system")


func _fight_menu_input() -> void:
	var q := ctl.pausa()
	if q >= 0:
		pausa_quem = q
		go_pause()
	elif ctl.nav().extra and round_state == "fight":
		if game_mode == Modo.DESAFIOS and trial and not trial.demo:
			trial.start_demo()
		elif game_mode == Modo.TUTORIAL and aula:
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
	if game_mode == Modo.HISTORIA:
		historia.caiu()
	elif contrato:
		contrato.zera()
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
	if travessia.passo(delta):
		return
	replay.grava(delta)
	for i in fighters.size():
		var f: Fighter = fighters[i]
		f.inp = {}
		# no congelamento do impacto e das supremas os botoes continuam valendo
		if f.controller == null and not f.dummy and not (trial and trial.demo) and round_state == "fight" and (hitstop > 0.0 or ult_freeze > 0.0):
			f.inp = human_input(i)
			f.feed()
			for k in ["jump", "dash", "ajuda"]:  # estes nao passam pelo buffer: saem no primeiro passo livre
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
			letreiros._end_ult_cutin()
		return
	round_t += delta
	if filme:
		filme.tick(delta)
	match round_state:
		"intro":
			if round_t > 0.25 and round_t - delta <= 0.25:
				if not game_mode in [Modo.DESAFIOS, Modo.TUTORIAL]:  # nos desafios, taparia a sequencia de botoes
					announce("ANDAR %d" % torre.andar if game_mode == Modo.TORRE else ("GUARDIÃO" if fenda.guardiao() else "LUTA %d" % (fenda.etapa + 1)) if fenda else equipe.titulo() if equipe else contrato.titulo() if contrato else "ROUND FINAL" if round_final() else "ROUND %d" % round_num, Color.WHITE, 322.0, 0.72)
					if not game_mode in [Modo.TORRE, Modo.FENDA, Modo.EQUIPE, Modo.CONTRATO]:
						sfx("voz_final" if round_final() else "voz_round%d" % round_num, 3.0, 0.0)
				sfx("gong", -6.0, 0.0)
			if round_t > 1.7 and round_t - delta <= 1.7:
				announce("LUTE!", Color(1.0, 0.85, 0.3), 668.0 if game_mode == Modo.TUTORIAL else 322.0, 0.72)
				sfx("voz_lute", 3.0, 0.0)
				sfx("boom", -10.0)
			if round_t >= 2.0:
				round_state = "fight"
				for f in fighters:
					f.set_state(Estado.IDLE)
		"fight":
			if not training() and not casa.sem_limite():
				timer -= delta
			if fenda:
				fenda.tick(delta)
			elif contrato:
				contrato.tick(delta)
			if game_mode == Modo.HISTORIA:
				historia.tick(delta)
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
			if timer <= 0.0 and round_state == "fight":
				timer = 0.0
				_time_over()
		"ko":
			if round_t > 0.75 and Engine.time_scale < base_speed:
				Engine.time_scale = base_speed
			if round_t >= 2.7:
				_after_ko()
		"over":
			if round_t >= (1.7 if alvo() == 1 else 2.6) and mode == "fight":
				go_results()
	if equipe:
		equipe.passo(delta)
	for f in fighters:
		f.tick(delta)
	regras._push_apart()
	soltos._update_hazards(delta)
	for f in fighters:
		f.animate(delta)
	if round_state == "fight":
		sombra.tique(delta)
		for f in fighters:
			if f.hp <= 0.0:
				_on_ko(f)
				break
		travessia.depois()


## Vibra o controle de quem joga este lutador (CPU nao vibra).
func _vibra(f: Fighter, tipo: String) -> void:
	if f.controller == null and not f.dummy:
		ctl.vibrar(f.pid, tipo)


func no_mana(f: Fighter) -> void:
	if f.controller == null:
		show_system("[ SISTEMA ]", "Mana insuficiente.", 0.9)


func announce_skill(f: Fighter, name: String) -> void:
	auto.usou(f, name)
	if game_mode in [Modo.TREINO, Modo.DESAFIOS] or auto_mode != "" or aj.v("avisos"):
		letreiros._nome_golpe(f, name)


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
	if contrato and contrato.tempo_acabou():
		return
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
		match_winner.set_state(Estado.WIN)
		if match_winner.data.id == "gato":
			sfx("miau", 0.0)
		match_winner.facing = 1 if match_winner.position.x < 0.0 else -1
		announce(contrato.frase() if contrato else match_winner.data.name + " VENCE!", match_winner.data.color, 668.0)
		sfx("system")
		vozes.fala([[match_winner.data.id, "vence"]])
		return
	if equipe:
		equipe.empatou()
		return
	if contrato:  # os dois cairam, ou o tempo acabou empatado
		contrato.encerra(false)
		return
	round_num += 1
	start_round()


func round_final() -> bool:
	return alvo() > 1 and not training() and fighters[0].rounds_won == alvo() - 1 and fighters[1].rounds_won == alvo() - 1


func _back_to_select() -> void:
	if game_mode == Modo.TUTORIAL:
		sai_da_luta(true)
	elif game_mode == Modo.CPU_CPU:
		go_mode()
	elif game_mode == Modo.TORNEIO:
		torneio.abre_chave()
	elif contrato:
		contrato.abre_lista()
	else:
		go_select()


func go_results() -> void:
	sombra.fim_luta()
	if pagina.mostra():  # volta por aqui quando a pagina fecha
		return
	if equipe:
		equipe.terminou()
		return
	if contrato:
		contrato.terminou()
		return
	play_music("vitoria")
	conq.fim_luta()
	casa.conta()
	if game_mode == Modo.TORNEIO:
		torneio.terminou()
		return
	if fenda:
		fenda.terminou()
		abre(TelaFenda.new(), "fenda")
		return
	if game_mode == Modo.TORRE:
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

func on_ult(f: Fighter) -> void:
	_vibra(f, "suprema")
	est[f.pid].supremas += 1
	ult_freeze = 0.95
	auto.usou(f, "SUPREMA")
	ult_user = f
	sfx("meter_full", 0.0, 0.0, 0.7)
	sfx("boom", -6.0, 0.0, 0.6)
	flash(0.5, f.data.color)
	_show_cutin(f)
	if auto_mode == "--autofight":
		print("ULT ", f.data.id)
		get_tree().create_timer(0.6).timeout.connect(_save_shot.bind("ult_a_%s_%d.png" % [f.data.id, auto.auto_idx]))
		get_tree().create_timer(1.9).timeout.connect(_save_shot.bind("ult_b_%s_%d.png" % [f.data.id, auto.auto_idx]))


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
	if game_mode == Modo.TORRE:
		lbl(hud, "ANDAR %d" % torre.andar, 28, Vector2(700, 128), Color(1.0, 0.5, 0.4) if torre.guardiao() else CYAN, HORIZONTAL_ALIGNMENT_CENTER, 200, true)
	if game_mode == Modo.TORNEIO:
		MenuPecas.retangulo(hud, Rect2(695, 129, 210, 32), Color(MenuPecas.TINTA, 0.8))
		lbl(hud, Torneio.FASES[torneio.fase].to_upper(), 22, Vector2(650, 130), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 300, true)
	if fenda:
		MenuPecas.retangulo(hud, Rect2(620, 129, 360, 32), Color(MenuPecas.TINTA, 0.8))
		lbl(hud, fenda.nomes(), 20, Vector2(600, 131), fenda.regra[4].lerp(Color.WHITE, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 400, true)
	if equipe:
		hud.add_child(HudEquipe.new(equipe))
	if contrato:
		hud.add_child(HudContrato.new(contrato))
	if game_mode == Modo.HISTORIA:
		historia.placar_hud()
	if game_mode == Modo.TREINO:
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


# ------------------------------------------------ historia, torneio e treino automaticos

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


# ================================================================== repasses
# O resto do jogo fala com o main; quem faz o trabalho sao os modulos.


func play_music(n: String) -> void:
	sons.play_music(n)


func sfx(n: String, db := 0.0, pitch_var := 0.08, pitch := 1.0) -> void:
	sons.sfx(n, db, pitch_var, pitch)


func add_hazard(h: Dictionary) -> void:
	soltos.add_hazard(h)


func wall_ahead(me: Fighter) -> bool:
	return soltos.wall_ahead(me)


func _haz_rect(h: Dictionary) -> Rect2:
	return soltos._haz_rect(h)


func apply_hit(att: Fighter, def: Fighter, m: Dictionary, last: bool, dir: int) -> String:
	return regras.apply_hit(att, def, m, last, dir)


func throw_release(att: Fighter, def: Fighter, m: Dictionary) -> void:
	regras.throw_release(att, def, m)


func throw_escape(att: Fighter, def: Fighter) -> void:
	regras.throw_escape(att, def)


func chase(f: Fighter) -> void:
	regras.chase(f)


func at_edge(f: Fighter) -> bool:
	return regras.at_edge(f)


func wall_bounce(f: Fighter) -> void:
	regras.wall_bounce(f)


func burst(f: Fighter) -> void:
	regras.burst(f)


func desperta(f: Fighter) -> void:
	regras.desperta(f)


func _ganha(f: Fighter, v: float) -> void:
	regras._ganha(f, v)


func shake(a: float) -> void:
	camera.shake(a)


func impacto(f: Fighter, cor: Color, dura := 0.2) -> void:
	camera.impacto(f, cor, dura)


func _nanquim(on: bool) -> void:
	camera._nanquim(on)


func combo_lbl_show(p: int, n: int) -> void:
	letreiros.combo_lbl_show(p, n)


func _tag(p: int, text: String) -> void:
	letreiros._tag(p, text)


func announce(text: String, col: Color, y := 374.0, tam := 1.0) -> void:
	letreiros.announce(text, col, y, tam)


func show_system(title: String, body: String, life := 2.2, col := CYAN) -> void:
	letreiros.show_system(title, body, life, col)


func flash(a: float, col := Color.WHITE) -> void:
	letreiros.flash(a, col)


func _show_cutin(f: Fighter, linha := "[ SISTEMA ]  HABILIDADE SUPREMA ATIVADA", nome := "") -> void:
	letreiros._show_cutin(f, linha, nome)


func start_story() -> void:
	historia.start_story()


func go_dialog() -> void:
	historia.go_dialog()


func _story_continue() -> void:
	historia._story_continue()


func go_ending() -> void:
	historia.go_ending()


func _save_shot(n: String) -> void:
	await auto._save_shot(n)
