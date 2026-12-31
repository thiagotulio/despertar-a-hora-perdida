class_name Ajustes
extends Node
## Preferencias do jogador: guarda, valida, salva e aplica tela, video e audio.

signal mudou(chave: String)

const MODOS := ["janela", "sem_borda", "tela_cheia"]
const RESOLUCOES := [Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1440, 900),
	Vector2i(1600, 900), Vector2i(1600, 1000), Vector2i(1680, 1050), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2240, 1260),
	Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(2560, 1600), Vector2i(3440, 1440), Vector2i(3840, 2160)]
const LIMITES := [60, 75, 120, 144, 165, 240, 0]  # quadros por segundo; 0 = sem limite
const ESCALAS := [50, 60, 70, 80, 90, 100, 125, 150, 200]
const ITENS_VIDEO := ["antisserrilhado", "escala", "sombras", "reflexo", "clima", "brilho"]
## Baixa, Media, Alta (aparencia original) e Ultra, na ordem de ITENS_VIDEO.
const PREDEFINICOES := [[1, 70, 1, 0, 1, 0], [2, 90, 2, 1, 1, 2], [3, 100, 3, 1, 2, 2], [4, 150, 4, 2, 3, 2]]
## Sombra: tamanho do mapa e suavidade da borda.
const SOMBRAS := [[1024, 0], [1024, 0], [2048, 1], [4096, 2], [8192, 4]]
## Som: ganho das 10 faixas (31 Hz a 16 kHz), compressor [limiar, razao, ganho, volta em ms], abertura do estereo.
## O compressor do Godot aperta cerca do dobro do que a razao diz: 1.3 rende 2:1 e 1.6 rende 5:1 (medido).
const MIXAGENS := [
	{},
	{"eq": [-1.0, 0.0, 0.0, -1.0, -1.5, -1.0, -1.5, -3.0, -2.5, -1.0], "abre": 0.7},
	{"eq": [-12.0, -6.0, -2.0, 0.0, 1.0, 2.0, 3.0, 2.0, 1.0, 0.0], "comp": [-18.0, 1.3, 4.0, 200.0]},
	{"eq": [-8.0, -5.0, -3.0, -1.0, 0.0, 1.0, 1.0, 0.0, -2.0, -3.0], "comp": [-30.0, 1.6, 14.0, 300.0]},
]
const ESPERA_MS := 10000  # tempo para confirmar a troca de tela

var m: Jogo
var valores := {}
var padroes := {
	# tela
	"modo_tela": "janela", "modo_antes": "janela", "monitor": -1, "resolucao": Vector2i(1600, 900),
	"vsync": 1, "fps_max": 0, "mostra_fps": false,
	# video
	"antisserrilhado": 3, "escala": 100, "sombras": 3, "reflexo": 1, "clima": 2, "brilho": 2, "gama": 100,
	"qualidade_auto": 0, "auto_pixels": 0,  # scripts/qualidade_auto.gd; quem nunca salvou ajustes comeca na automatica
	# audio
	"vol_geral": 100, "vol_musica": 80, "vol_efeitos": 80, "vol_vozes": 90, "vol_interface": 80,
	"mixagem": 0, "mono": false, "aparelho": "Default", "mudo_foco": false,
	# jogo
	"tremor": 1.0,     # 0 a 1
	"claroes": 2,      # 0 desligados, 1 reduzidos, 2 normais
	"contador": true, "avisos": true, "replay": true, "travessia": true,
}
var meus: Array = []       # chaves deste arquivo (o resto e de outros modulos)
var validos := {           # listas ou faixas [minimo, maximo] aceitas
	"modo_tela": MODOS, "modo_antes": MODOS, "vsync": [0, 1, 2], "fps_max": LIMITES,
	"antisserrilhado": [0, 1, 2, 3, 4], "escala": ESCALAS, "sombras": [0, 1, 2, 3, 4], "reflexo": [0, 1, 2], "clima": [0, 1, 2, 3],
	"brilho": [0, 1, 2, 3], "mixagem": [0, 1, 2, 3], "claroes": [0, 1, 2], "qualidade_auto": [0, 1, 2],
}
const FAIXAS := {"gama": [50, 150], "vol_geral": [0, 100], "vol_musica": [0, 100], "vol_efeitos": [0, 100], "vol_vozes": [0, 100], "vol_interface": [0, 100], "tremor": [0.0, 1.0], "monitor": [-1, 63]}

var foco := true
var janela_rect := Rect2i()   # tamanho e lugar da janela antes de ocupar o monitor
var antes_da_troca := {}      # valores a devolver se a troca de tela nao for confirmada
var prazo := 0
var tela_forcada := false     # --resolution na linha de comando manda na janela
var camada: CanvasLayer
var gama_rect: ColorRect
var auto_q: QualidadeAuto
var fps_lbl: Label
var testando := false
var aparelho_pedido := "Default"


func _init() -> void:
	meus = padroes.keys()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	camada = CanvasLayer.new()
	camada.layer = 120
	add_child(camada)
	gama_rect = ColorRect.new()
	gama_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	gama_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gama_rect.visible = false
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/ajustes_gama.gdshader")
	gama_rect.material = sm
	camada.add_child(gama_rect)
	auto_q = QualidadeAuto.new()
	auto_q.aj = self
	add_child(auto_q)
	fps_lbl = Label.new()
	fps_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	fps_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fps_lbl.offset_left = 12.0
	fps_lbl.add_theme_font_size_override("font_size", 24)
	fps_lbl.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
	fps_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	fps_lbl.add_theme_constant_override("outline_size", 6)
	fps_lbl.visible = false
	camada.add_child(fps_lbl)


func _process(_delta: float) -> void:
	if pendente() and Time.get_ticks_msec() >= prazo:
		confirma_tela(false)
	if fps_lbl.visible:
		fps_lbl.text = "%d FPS" % roundi(Engine.get_frames_per_second())
	for l in m.combo_lbl:
		if is_instance_valid(l):
			l.visible = v("contador")
	if is_instance_valid(m.sys_panel) and not m.game_mode in [Modo.TREINO, Modo.DESAFIOS, Modo.TUTORIAL]:  # treino e desafios usam a janela para ensinar
		m.sys_panel.visible = v("avisos")


## F11 ou Alt+Enter: tela inteira e volta.
func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo) or m.auto_mode != "":
		return
	var enter: bool = ev.keycode in [KEY_ENTER, KEY_KP_ENTER]
	if ev.keycode != KEY_F11 and not (enter and ev.alt_pressed):
		return
	get_viewport().set_input_as_handled()
	alterna_tela()
	if enter:  # este Enter nao pode confirmar nada no menu: pula um quadro do jogo
		var q := Engine.get_process_frames()
		m.set_process(false)
		while Engine.get_process_frames() <= q:
			await get_tree().process_frame
		m.set_process(true)


func _notification(o_que: int) -> void:
	match o_que:
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT:
			foco = o_que == NOTIFICATION_APPLICATION_FOCUS_IN
			if m:
				_volume("vol_geral")
		NOTIFICATION_WM_CLOSE_REQUEST:
			if pendente():  # ninguem confirmou: guarda o que valia antes
				for k in ["modo_tela", "monitor", "resolucao"]:
					valores[k] = antes_da_troca[k]
				antes_da_troca = {}
			else:
				_anota_janela()
			salva()


# ================================================================== valores

## Outros modulos (ex.: Controle) registram as proprias chaves antes de carrega().
func registra(chave: String, padrao: Variant) -> void:
	padroes[chave] = padrao


func v(chave: String) -> Variant:
	return valores.get(chave, padroes.get(chave))


func muda(chave: String, val: Variant) -> void:
	if chave in ITENS_VIDEO:  # escolheu na mao: a automatica sai de cena
		valores.qualidade_auto = 0
	valores[chave] = _valida(chave, val)
	aplica(chave)
	mudou.emit(chave)


## Valor estranho (arquivo mexido ou de outra versao) vira o padrao.
func _valida(k: String, val: Variant) -> Variant:
	if not padroes.has(k):
		return val
	var pad: Variant = padroes[k]
	if pad == null:
		return val
	if pad is float and val is int:
		val = float(val)
	elif pad is int and val is float and is_finite(val):
		val = roundi(val)
	if typeof(val) != typeof(pad):
		return pad
	if validos.has(k) and not val in validos[k]:
		return pad
	if FAIXAS.has(k) and not (val >= FAIXAS[k][0] and val <= FAIXAS[k][1]):
		return pad
	if k == "resolucao" and (val.x < 640 or val.y < 360 or val.x > 16384 or val.y > 16384):
		return pad
	return val


## Devolve ao padrao so o que e destas abas; os botoes do controle tem o proprio "restaurar".
func restaura() -> void:
	for k in meus:
		if k in ["modo_tela", "modo_antes", "monitor", "resolucao"]:
			continue
		valores[k] = padroes[k]
	valores.modo_antes = padroes.modo_antes
	liga_auto()
	if v("modo_tela") != padroes.modo_tela or v("resolucao") != padroes.resolucao or v("monitor") != -1:
		troca_tela({"modo_tela": padroes.modo_tela, "resolucao": padroes.resolucao, "monitor": -1})
		confirma_tela(true)  # voltar para a janela comum e sempre seguro
	aplica()
	mudou.emit("")


func arquivo() -> String:
	return "user://%sajustes.cfg" % m.perfil


func carrega() -> void:
	tela_forcada = _janela_forcada()
	var cf := ConfigFile.new()
	if FileAccess.file_exists(arquivo()):
		if Arquivo.abre(cf, arquivo()) and cf.has_section("ajustes"):
			for k in cf.get_section_keys("ajustes"):
				valores[k] = _valida(k, cf.get_value("ajustes", k))
	elif FileAccess.file_exists("user://%sprogresso.cfg" % m.perfil):
		_migra()
	else:
		valores.qualidade_auto = 1
	aplica()


## O Godot nao conta quais opcoes da linha de comando usou (--resolution, --fullscreen): percebe pela janela
## diferente da do projeto, menos quando foi so um monitor pequeno que a encolheu.
func _janela_forcada() -> bool:
	if not _pode_janela():
		return false
	var w := get_window()
	var pad: Vector2i = padroes.resolucao
	var util := DisplayServer.screen_get_usable_rect(w.current_screen).size - Vector2i(0, _barra())
	var cabe := pad.x <= util.x and pad.y <= util.y
	return w.mode != Window.MODE_WINDOWED or w.size != pad and (cabe or w.size.x > pad.x or w.size.y > pad.y)


## Primeira vez com este arquivo: aproveita as opcoes antigas, guardadas junto do progresso.
func _migra() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://%sprogresso.cfg" % m.perfil) != OK or not cf.has_section("opcoes"):
		return
	for par in [["musica", ["vol_musica"]], ["efeitos", ["vol_efeitos", "vol_vozes", "vol_interface"]]]:
		var val: Variant = cf.get_value("opcoes", par[0], 8)
		if (val is int or val is float) and val >= 0 and val <= 10:
			for k in par[1]:
				valores[k] = roundi(val * 10.0)
	if cf.get_value("opcoes", "tremor", true) is bool:
		valores.tremor = 1.0 if cf.get_value("opcoes", "tremor", true) else 0.0
	var cheia: Variant = cf.get_value("opcoes", "tela_cheia", false)
	if cheia is bool and cheia:
		valores.modo_tela = "sem_borda"  # a antiga tela cheia ocupava o monitor sem ser exclusiva


func salva() -> void:
	if m.auto_mode != "":
		return
	var cf := ConfigFile.new()
	for k in valores:
		cf.set_value("ajustes", k, antes_da_troca.get(k, valores[k]))
	Arquivo.grava(cf, arquivo())


## Aplica uma chave, ou tudo quando vazia. Nos testes automaticos a janela nao muda.
func aplica(chave := "") -> void:
	var tudo := chave == ""
	if tudo and not tela_forcada:
		_aplica_janela(true)
	if tudo or chave in ["vsync", "fps_max"]:
		if _pode_janela():
			DisplayServer.window_set_vsync_mode([DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE][v("vsync")])
			Engine.max_fps = v("fps_max")
	if tudo or chave == "mostra_fps":
		fps_lbl.visible = v("mostra_fps")
	if tudo or chave in ITENS_VIDEO or chave == "claroes":
		_aplica_video()
	if tudo or chave == "gama":
		gama_rect.visible = v("gama") != 100
		gama_rect.material.set_shader_parameter("expoente", 100.0 / float(v("gama")))
	for k in ["vol_geral", "vol_musica", "vol_efeitos", "vol_vozes", "vol_interface"]:
		if tudo or chave == k:
			_volume(k)
	if tudo or chave in ["mixagem", "mono"]:
		_aplica_mixagem()
	if tudo or chave == "aparelho":
		_aplica_aparelho()
	if tudo or chave == "mudo_foco":
		_volume("vol_geral")


# ================================================================== tela

func _pode_janela() -> bool:
	return m.auto_mode == "" and DisplayServer.get_name() != "headless"


func monitor() -> int:
	var n: int = v("monitor")
	return n if n >= 0 and n < DisplayServer.get_screen_count() else DisplayServer.get_primary_screen()


## Altura da barra de titulo (a borda lateral do Windows 11 e invisivel e pode passar do monitor).
func _barra() -> int:
	var w := get_window()
	if w.mode == Window.MODE_WINDOWED and not w.borderless:
		return maxi(0, w.position.y - w.get_position_with_decorations().y)
	return roundi(32.0 * DisplayServer.screen_get_dpi(monitor()) / 96.0)


## Tamanhos de janela que cabem no monitor com a barra de titulo e a barra de tarefas.
func resolucoes(mon := -1) -> Array:
	var util := DisplayServer.screen_get_usable_rect(mon if mon >= 0 else monitor()).size - Vector2i(0, _barra())
	return RESOLUCOES.filter(func(r): return r.x <= util.x and r.y <= util.y)


func _aplica_janela(inicio := false) -> void:
	if not _pode_janela():
		return
	var w := get_window()
	var mon := monitor()
	if v("modo_tela") == "janela":
		if w.mode != Window.MODE_WINDOWED:
			w.mode = Window.MODE_WINDOWED
		w.borderless = false
		var r := janela_rect
		var tam: Vector2i = v("resolucao")
		if r.size == Vector2i.ZERO or r.size != tam or DisplayServer.get_screen_from_rect(Rect2(r)) != mon:
			if inicio and w.size == tam and w.current_screen == mon:
				r = Rect2i(w.position, tam)
			else:
				var util := DisplayServer.screen_get_usable_rect(mon)
				r = Rect2i(util.position + (util.size - tam) / 2, tam)
		_poe_janela(r, mon)
	else:
		_guarda_rect()
		if w.current_screen != mon:
			if w.mode != Window.MODE_WINDOWED:
				w.mode = Window.MODE_WINDOWED
			w.current_screen = mon
		var alvo := Window.MODE_EXCLUSIVE_FULLSCREEN if v("modo_tela") == "tela_cheia" else Window.MODE_FULLSCREEN
		if w.mode != alvo:
			w.mode = alvo


func _guarda_rect() -> void:
	var w := get_window()
	if w.mode == Window.MODE_WINDOWED and not w.borderless:
		janela_rect = Rect2i(w.position, w.size)


## Poe a janela no lugar pedido, encolhendo e empurrando o que precisar para a barra de titulo aparecer.
func _poe_janela(r: Rect2i, mon: int) -> void:
	var w := get_window()
	var util := DisplayServer.screen_get_usable_rect(mon)
	var barra := _barra()
	var cabe := util.size - Vector2i(0, barra)
	if r.size.x > cabe.x or r.size.y > cabe.y:
		var k := minf(float(cabe.x) / r.size.x, float(cabe.y) / r.size.y)
		r.size = Vector2i(Vector2(r.size) * k)
	r.position.x = clampi(r.position.x, util.position.x, util.end.x - r.size.x)
	r.position.y = clampi(r.position.y, util.position.y + barra, util.end.y - r.size.y)
	if w.size != r.size:
		w.size = r.size
	if w.position != r.position:
		w.position = r.position
	janela_rect = r


## O jogador pode ter esticado a janela com o mouse: guarda o tamanho dela.
func _anota_janela() -> void:
	if _pode_janela() and not tela_forcada and not pendente() and v("modo_tela") == "janela":
		_guarda_rect()
		var t := janela_rect.size
		if get_window().mode == Window.MODE_WINDOWED and t == _valida("resolucao", t):
			valores.resolucao = t


## Troca modo, monitor ou resolucao; volta sozinha em 10 s sem confirma_tela(true).
func troca_tela(novos: Dictionary) -> void:
	if pendente():
		confirma_tela(false)
	_anota_janela()
	_guarda_rect()
	antes_da_troca = {"modo_tela": v("modo_tela"), "monitor": v("monitor"), "resolucao": janela_rect.size if v("modo_tela") == "janela" else v("resolucao"), "rect": janela_rect}
	tela_forcada = false
	if novos.get("modo_tela") == "tela_cheia" and v("modo_tela") != "tela_cheia":
		valores.modo_antes = v("modo_tela")
	for k in novos:
		valores[k] = _valida(k, novos[k])
	if novos.has("resolucao") or novos.has("monitor"):
		janela_rect = Rect2i()
	prazo = Time.get_ticks_msec() + ESPERA_MS
	_aplica_janela()
	mudou.emit("modo_tela")


func pendente() -> bool:
	return not antes_da_troca.is_empty()


func segundos() -> int:
	return maxi(0, ceili((prazo - Time.get_ticks_msec()) / 1000.0))


func confirma_tela(fica: bool) -> void:
	if not pendente():
		return
	var antes := antes_da_troca
	antes_da_troca = {}
	if not fica:
		for k in ["modo_tela", "monitor", "resolucao"]:
			valores[k] = antes[k]
		janela_rect = antes.rect
		_aplica_janela()
	salva()
	mudou.emit("modo_tela")


## Atalho: tela inteira ou o modo que estava antes dela.
func alterna_tela() -> void:
	if not _pode_janela():
		return
	if pendente():
		confirma_tela(false)
		return
	_anota_janela()
	tela_forcada = false
	if v("modo_tela") == "tela_cheia":
		valores.modo_tela = v("modo_antes") if v("modo_antes") != "tela_cheia" else "janela"
	else:
		valores.modo_antes = v("modo_tela")
		valores.modo_tela = "tela_cheia"
	_aplica_janela()
	salva()
	mudou.emit("modo_tela")


# ================================================================== video

## Qualidade geral: 0 Baixa a 3 Ultra; 4 = Personalizada.
func qualidade() -> int:
	return _igual(ITENS_VIDEO.map(func(k): return v(k)))


func _igual(itens: Array) -> int:
	var i := PREDEFINICOES.find(itens)
	return i if i >= 0 else 4


func muda_qualidade(i: int) -> void:
	valores.qualidade_auto = 0
	poe_qualidade(i)


## Volta para a Alta e mede de novo na proxima luta.
func liga_auto() -> void:
	valores.qualidade_auto = 1
	auto_q.desceu = false
	auto_q.recomeca()
	poe_qualidade(QualidadeAuto.ALTA)


func poe_qualidade(i: int) -> void:
	for j in ITENS_VIDEO.size():
		valores[ITENS_VIDEO[j]] = PREDEFINICOES[clampi(i, 0, 3)][j]
	_aplica_video()
	mudou.emit("qualidade")


func _aplica_video() -> void:
	var vp := get_viewport()
	var aa: int = v("antisserrilhado")
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][aa]
	var e: int = v("escala")
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = e / 100.0
	if e < 100:  # so serve para ampliar, e depois da escala
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	var s: Array = SOMBRAS[v("sombras")]
	RenderingServer.directional_shadow_atlas_set_size(s[0], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(s[1])
	Arena.sombras = v("sombras") > 0
	Arena.reflexo = v("reflexo")
	Arena.clima = [0.0, 0.4, 1.0, 2.0][v("clima")]
	Arena.brilho = [0.0, 0.5, 1.0, 1.7][v("brilho")]
	Arena.claroes = [0.0, 0.3, 1.0][v("claroes")]
	FX.particulas = [0.35, 0.6, 1.0, 1.5][v("clima")]
	FX.claroes = Arena.claroes
	if m.flash_rect:
		m.flash_rect.modulate.a = Arena.claroes
	if is_instance_valid(m.stage_root):
		m.stage_root.atualiza()


# ================================================================== audio

## Cria os canais Musica, Efeitos e Interface, todos ligados ao Master, e os efeitos da mixagem.
func prepara_audio() -> void:
	for n in ["Musica", "Efeitos", "Interface", "Teste", "Vozes"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Efeitos" if n == "Teste" else "Master")
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Teste"), AudioEffectPanner.new())
	var abaixa := AudioEffectCompressor.new()  # a musica cede um pouco enquanto alguem fala
	abaixa.sidechain = "Vozes"
	abaixa.threshold = -18.0
	abaixa.ratio = 1.7
	abaixa.attack_us = 8000.0
	abaixa.release_ms = 350.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musica"), abaixa)
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectEQ10.new())
		AudioServer.add_bus_effect(0, AudioEffectCompressor.new())
		AudioServer.add_bus_effect(0, AudioEffectStereoEnhance.new())
		var lim := AudioEffectHardLimiter.new()  # so age perto do estouro
		lim.ceiling_db = -0.3
		AudioServer.add_bus_effect(0, lim)
		for i in 3:
			AudioServer.set_bus_effect_enabled(0, i, false)


func _volume(k: String) -> void:
	var b := AudioServer.get_bus_index({"vol_geral": "Master", "vol_musica": "Musica", "vol_efeitos": "Efeitos", "vol_vozes": "Vozes", "vol_interface": "Interface"}[k])
	if b < 0:
		return
	var vol: int = v(k)
	AudioServer.set_bus_volume_db(b, linear_to_db(maxf(vol, 0.01) / 100.0))
	if k == "vol_vozes":  # vozes mudas nao abaixam a musica
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Musica"), 0, vol > 0)
	AudioServer.set_bus_mute(b, vol == 0 or (b == 0 and v("mudo_foco") and not foco and m.auto_mode == ""))


func _aplica_mixagem() -> void:
	if AudioServer.get_bus_effect_count(0) < 4:
		return
	var x: Dictionary = MIXAGENS[v("mixagem")]
	AudioServer.set_bus_effect_enabled(0, 0, x.has("eq"))
	if x.has("eq"):
		for i in 10:
			AudioServer.get_bus_effect(0, 0).set_band_gain_db(i, x.eq[i])
	AudioServer.set_bus_effect_enabled(0, 1, x.has("comp"))
	if x.has("comp"):
		var c: AudioEffectCompressor = AudioServer.get_bus_effect(0, 1)
		c.threshold = x.comp[0]
		c.ratio = x.comp[1]
		c.gain = x.comp[2]
		c.release_ms = x.comp[3]
	var mono: bool = v("mono")
	AudioServer.set_bus_effect_enabled(0, 2, mono or x.has("abre"))
	AudioServer.get_bus_effect(0, 2).pan_pullout = 0.0 if mono else x.get("abre", 1.0)


## O aparelho guardado pode estar desligado agora: toca no padrao do sistema sem esquecer a escolha.
func _aplica_aparelho() -> void:
	var a: String = v("aparelho")
	if not a in AudioServer.get_output_device_list():
		a = "Default"
	if aparelho_pedido != a:  # o motor troca um instante depois: ler o atual aqui enganaria
		aparelho_pedido = a
		AudioServer.output_device = a


## Esquerda, direita e centro: confere volume, estereo e aparelho.
func testa_som() -> void:
	if testando or not m.sfx_streams.has("perfect"):
		return
	testando = true
	for lado in [-1.0, 1.0, 0.0]:
		AudioServer.get_bus_effect(AudioServer.get_bus_index("Teste"), 0).pan = lado
		var p := AudioStreamPlayer.new()
		p.bus = "Teste"
		p.stream = m.sfx_streams["perfect"]
		p.volume_db = -4.0
		add_child(p)
		p.play()
		await get_tree().create_timer(0.6, true, false, true).timeout
		p.queue_free()
	testando = false


## Estado real do aparelho (nao o que foi pedido), para os testes com --roteiro.
func estado(parte := "tudo") -> Dictionary:
	var r := {}
	if parte in ["tudo", "tela"]:
		r.merge({"modo": DisplayServer.window_get_mode(), "borda_fora": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS), "pos": DisplayServer.window_get_position(),
			"tam": DisplayServer.window_get_size(), "topo": DisplayServer.window_get_position_with_decorations().y, "monitor": DisplayServer.window_get_current_screen(),
			"vsync": DisplayServer.window_get_vsync_mode(), "fps_max": Engine.max_fps, "fps": roundi(Engine.get_frames_per_second()), "pendente": pendente()})
	if parte in ["tudo", "video"]:
		var vp := get_viewport()
		r.merge({"msaa": vp.msaa_3d, "fxaa": vp.screen_space_aa, "escala": vp.scaling_3d_scale, "filtro": vp.scaling_3d_mode, "gama": gama_rect.visible})
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)  # vale a partir da segunda leitura
		r.gpu_ms = snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), 0.001)
		if is_instance_valid(m.stage_root):
			var a: Arena = m.stage_root
			r.merge({"sombra": a.sol.shadow_enabled, "reflexo": a.floor_mat.get_shader_parameter("reflexo"), "clima": a.tempo.amount if a.tempo.visible else 0,
				"glow": a.env.glow_intensity if a.env.glow_enabled else 0.0, "tremeluz": a.pintura.get_shader_parameter("flicker")})
	if parte in ["tudo", "audio"]:
		for b in AudioServer.bus_count:
			r[AudioServer.get_bus_name(b)] = "mudo" if AudioServer.is_bus_mute(b) else "%.2f dB" % AudioServer.get_bus_volume_db(b)
		var ef := []
		for i in AudioServer.get_bus_effect_count(0):
			ef.append(AudioServer.is_bus_effect_enabled(0, i))
		r.merge({"efeitos_master": ef, "abertura": AudioServer.get_bus_effect(0, 2).pan_pullout, "aparelho": AudioServer.output_device, "aparelhos": AudioServer.get_output_device_list().size()})
	return r
