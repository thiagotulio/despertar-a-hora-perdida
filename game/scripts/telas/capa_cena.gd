class_name CapaCena
extends Control
## A arte da capa em camadas. Serve para a tela de titulo (animada) e para gerar as capas fora do jogo.
## Tudo e medido em pixels da arte, com a origem no alto e no centro; a escala cobre qualquer proporcao.

const UI := "res://assets/ui/capa_%s.png"
const ARTE := "res://assets/sprites/arte_%s.png"
const NOITE := Color(0.02, 0.035, 0.1)
const CIANO := Color(0.35, 0.95, 1.0)
const BRASA := Color(1.0, 0.5, 0.15)

## Area que sempre aparece (pixels da arte) e lugar de cada peca, pelo centro.
## elenco: [id, x, y, virado, escuro] do fundo para a frente
const FORMATOS := {
	"horizontal": {
		"area": Vector2(640, 360), "foco": Vector2(34, 116), "sori": Vector2(20, 172), "seo": Vector2(-52, 214), "logo": Vector2(0, 284),
		"cidade": 262.0, "nevoa": 190.0, "frente": 262.0,
		"elenco": [["yoon", -206, 134, true, 0.3], ["do", 216, 130, false, 0.3], ["nara", -228, 204, true, 0.05], ["theo", 252, 200, false, 0.12], ["gato", -178, 262, true, 0.0], ["ryu", 262, 254, false, 0.0]],
	},
	"vertical": {
		"area": Vector2(500, 750), "foco": Vector2(8, 190), "sori": Vector2(8, 236), "seo": Vector2(-14, 466), "logo": Vector2(0, 642),
		"cidade": 500.0, "nevoa": 490.0, "frente": 552.0,
		"elenco": [["yoon", -160, 330, true, 0.25], ["do", 190, 292, false, 0.2], ["nara", -150, 424, true, 0.05], ["theo", 178, 398, false, 0.1], ["gato", -146, 532, true, 0.0], ["ryu", 176, 524, false, 0.0]],
	},
	"quadrada": {
		"area": Vector2(540, 540), "foco": Vector2(10, 150), "sori": Vector2(12, 196), "seo": Vector2(-30, 316), "logo": Vector2(0, 462),
		"cidade": 380.0, "nevoa": 330.0, "frente": 412.0,
		"elenco": [["yoon", -180, 222, true, 0.3], ["do", 212, 226, false, 0.2], ["nara", -180, 300, true, 0.05], ["theo", 204, 318, false, 0.1], ["gato", -160, 388, true, 0.0], ["ryu", 206, 388, false, 0.0]],
	},
}
const BATIDA := 6.5  # segundos entre as badaladas

var f: Dictionary
var com_logo := true
var tremor := 1.0
var mundo: Node2D
var camadas: Array = []   # {no, base, fundo (0 longe, 1 perto), abre}
var t := 0.0
var badalada := 9.0       # tempo desde a ultima
var ceu: Sprite2D
var relogio: Sprite2D
var clarao: ColorRect
var fogo: ColorRect
var sori: Sprite2D
var seo: Sprite2D
var logo: Sprite2D
var elenco: Array = []
var nevoas: Array = []
var pontos: Control
var fagulhas: Array = []


func _init(formato := "horizontal") -> void:
	f = FORMATOS[formato]
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	var preto := ColorRect.new()
	preto.color = NOITE
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preto)
	mundo = Node2D.new()
	add_child(mundo)
	var foco: Vector2 = f.foco
	# o ceu se espelha para os lados: cobre tambem telas ultralargas
	ceu = _peca(load(UI % "ceu"), foco + Vector2(-2, 41), 0.05)
	ceu.region_enabled = true
	ceu.region_rect = Rect2(-700, -300, 1912, 1112)
	ceu.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	_cor(ceu, "tinta", Color(0.5, 0.64, 0.86))
	clarao = _luz(foco, 330.0, CIANO, 0.06)
	relogio = _peca(load(UI % "relogio"), foco, 0.1)
	_cor(relogio, "tinta", Color(0.62, 0.8, 0.9))
	for k in [-1, 0, 1]:
		var c := _peca(load(UI % "cidade"), Vector2(-60 + k * 512, f.cidade - 40.0), 0.18)
		_cor(c, "tinta", Color(0.62, 0.72, 0.95))
		c.flip_h = k != 0
	for e in f.elenco:
		if e[4] >= 0.3:
			_lutador(e)
	_nevoa(f.nevoa - 20.0, 0.75, Color(0.03, 0.09, 0.2, 0.7), 0.25)
	fogo = _luz(f.sori + Vector2(-112, -84), 150.0, BRASA, 0.42)
	sori = _peca(load(UI % "sori"), f.sori, 0.4)
	_some(sori, 0.62, 0.98, 0.9)
	_cor(sori, "some_lado", 1.0)
	for e in f.elenco:
		if e[4] < 0.3:
			_lutador(e)
	_nevoa(f.nevoa, 0.75, NOITE, 0.6)
	pontos = Control.new()
	pontos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pontos.draw.connect(_desenha_pontos)
	mundo.add_child(pontos)
	seo = _peca(load(UI % "seo"), f.seo, 0.85)
	_nevoa(f.frente - 34.0, 0.42, NOITE, 1.0)
	if com_logo:
		logo = _peca(load(UI % "logo"), f.logo, 1.0)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 13
	for i in 90:
		fagulhas.append([sorte.randf(), sorte.randf(), sorte.randf_range(6, 26), sorte.randf_range(0, TAU), sorte.randf() < 0.45, sorte.randi_range(1, 2)])
	resized.connect(_ajusta)
	_ajusta()
	quadro(0.0)


func _peca(tex: Texture2D, pos: Vector2, fundo: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/capa_camada.gdshader")
	s.material = mat
	_guarda(s, pos, fundo)
	return s


func _guarda(no: CanvasItem, pos: Vector2, fundo: float) -> void:
	mundo.add_child(no)
	camadas.append({"no": no, "base": pos, "fundo": fundo, "abre": 0.0, "soma": Vector2.ZERO})


func _cor(s: Sprite2D, chave: String, v: Variant) -> void:
	(s.material as ShaderMaterial).set_shader_parameter(chave, v)


func _some(s: Sprite2D, de: float, ate: float, forca := 1.0) -> void:
	_cor(s, "some_de", de)
	_cor(s, "some_ate", ate)
	_cor(s, "nevoa", Color(NOITE, forca))


func _lutador(e: Array) -> void:
	var s := _peca(load(ARTE % e[0]), Vector2(e[1], e[2]), 0.3 if e[4] >= 0.3 else 0.6)
	s.flip_h = e[3]
	var k: float = 1.0 - e[4]
	_cor(s, "tinta", Color(k * 0.86, k * 0.94, k * 1.08))
	_cor(s, "contorno", Color(CIANO, 0.85))
	# a luz do relogio vem do centro e de cima; o desenho virado tambem vira a direcao
	_cor(s, "luz", Vector2(-1, -1))
	_some(s, 0.5, 1.0, 0.85)
	camadas[-1].abre = signf(e[1]) * (1.0 if absf(e[1]) > 200.0 else 0.55)
	elenco.append(s)


func _luz(pos: Vector2, raio: float, cor: Color, forca: float) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(raio, raio) * 2.0
	r.pivot_offset = r.size / 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/capa_luz.gdshader")
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("forca", forca)
	r.material = mat
	_guarda(r, pos - r.size / 2.0, 0.1 if cor == CIANO else 0.4)
	return r


func _nevoa(y: float, cheio: float, cor: Color, fundo: float) -> void:
	var r := ColorRect.new()
	r.size = Vector2(1400, 420)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/capa_nevoa.gdshader")
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("tam", r.size)
	mat.set_shader_parameter("cheio", cheio * 170.0 / r.size.y)
	r.material = mat
	_guarda(r, Vector2(-700, y), fundo)
	nevoas.append(r)


func _ajusta() -> void:
	var a: Vector2 = f.area
	var e := minf(size.x / a.x, size.y / a.y)
	mundo.scale = Vector2(e, e)
	mundo.position = Vector2(size.x / 2.0, (size.y - a.y * e) / 2.0)
	# em tela larga o elenco se espalha; em tela alta nada muda
	var sobra := maxf(0.0, size.x / e - a.x) / 2.0
	for c in camadas:
		c.soma = Vector2(c.abre * sobra * 0.55, 0)


## O sino bate: o relogio pisca, um anel se abre.
func bate() -> void:
	badalada = 0.0


## Avanca a animacao. entrada vai de 0 a 1 na abertura.
func quadro(delta: float, entrada := 1.0) -> void:
	t += delta
	badalada += delta
	if entrada >= 1.0 and badalada > BATIDA:
		bate()
	var pulso := exp(-badalada * 2.6)
	# mira que passeia devagar: as camadas de perto andam mais
	var mira := Vector2(sin(t * 0.23) * 7.0, sin(t * 0.31 + 1.0) * 2.5) if delta > 0.0 or t > 0.0 else Vector2.ZERO
	var tranco := Vector2.ZERO
	if pulso > 0.05:
		tranco = Vector2(sin(t * 71.0), cos(t * 83.0)) * pulso * 1.6 * tremor
	for c in camadas:
		c.no.position = c.base + c.soma - mira * (c.fundo - 0.4) + tranco * c.fundo
	# respiracao: cada um no seu tempo
	sori.position.y += sin(t * 0.9) * 2.0
	seo.position.y += sin(t * 1.7) * 1.2
	for i in elenco.size():
		elenco[i].position.y += sin(t * 1.4 + i * 1.3) * 1.0
	_cor(relogio, "claro", pulso * 0.55)
	relogio.modulate.a = 0.9 + 0.1 * sin(t * 2.0)
	var mc := clarao.material as ShaderMaterial
	mc.set_shader_parameter("tempo", t)
	mc.set_shader_parameter("forca", 0.14 + 0.03 * sin(t * 1.3) + pulso * 0.4)
	mc.set_shader_parameter("raios", 0.12 + pulso * 0.2)
	mc.set_shader_parameter("anel", clampf(badalada * 0.7, 0.0, 1.0))
	(fogo.material as ShaderMaterial).set_shader_parameter("forca", 0.36 + 0.05 * sin(t * 2.3) + pulso * 0.6)
	for n in nevoas:
		n.material.set_shader_parameter("tempo", t)
	_abre(entrada)
	if logo:
		_cor(logo, "brilho", fmod(t, 5.0) / 1.1 - 0.15)
	pontos.queue_redraw()


## Entrada: o ceu clareia, a Sineira surge, o elenco chega dos lados, Seo entra e o logo cai.
func _abre(k: float) -> void:
	if k >= 1.0 and modulate.a == 1.0 and seo.modulate.a == 1.0 and (logo == null or logo.scale.x == 1.0):
		return
	modulate = Color(1, 1, 1, _faixa(k, 0.0, 0.2))
	var s := _faixa(k, 0.12, 0.45)
	sori.modulate.a = s
	fogo.modulate.a = s
	sori.position.y += (1.0 - s) * 26.0
	var g := _faixa(k, 0.32, 0.62)
	for i in elenco.size():
		elenco[i].modulate.a = g
		elenco[i].position.x += signf(elenco[i].position.x) * (1.0 - g) * 90.0
	var h := _faixa(k, 0.48, 0.72)
	seo.modulate.a = h
	seo.position += Vector2(-120, 30) * (1.0 - h)
	if logo:
		var l := _faixa(k, 0.72, 0.9)
		logo.modulate.a = minf(1.0, l * 2.0)
		logo.scale = Vector2.ONE * (1.0 + (1.0 - l) * 1.4)
		_cor(logo, "claro", 1.0 - _faixa(k, 0.86, 1.0))


func _faixa(k: float, a: float, b: float) -> float:
	var x := clampf((k - a) / (b - a), 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


## Brasas que sobem do lado quente e cacos de vidro azul que flutuam.
func _desenha_pontos() -> void:
	var w := maxf(size.x / mundo.scale.x, f.area.x) + 20.0
	var h := size.y / mundo.scale.y
	var topo: float = (f.area.y - h) / 2.0
	for p in fagulhas:
		var y: float = topo + h - fposmod(p[1] * h + t * p[2], h)
		var x: float = (p[0] - 0.5) * w + sin(t * 0.8 + p[3]) * 7.0
		var a: float = (0.55 + 0.45 * sin(t * 3.0 + p[3] * 5.0)) * smoothstep(0.0, 0.25, (y - topo) / h)
		var cor := Color(1.0, 0.62, 0.22, a) if p[4] else Color(0.55, 0.98, 1.0, a * 0.8)
		pontos.draw_rect(Rect2(floorf(x), floorf(y), p[5], p[5]), cor)
