class_name Aquece
extends Node3D
## Aquece a placa de video na abertura do jogo (e na entrada da luta, se a qualidade mudou): desenha por poucos quadros,
## menor que um pixel e atras do cenario, um exemplar de cada tipo de efeito que so nasce no meio do golpe. Sem isto o
## Godot compila o desenho dele na hora e o quadro trava. Usa a camera do jogo para ter o mesmo acabamento (MSAA, HDR).
## Nada aqui sorteia numeros: particulas ficam de fora porque gastam o sorteio da luta ao nascer; as malhas delas usam
## estes mesmos materiais.

const QUADROS := 3
const MIUDO := 0.0001

static var feito := -1   # MSAA ja aquecido: trocou a qualidade, aquece de novo
static var guarda: Array[Material] = []  # presos aqui: o Godot joga fora o shader quando o ultimo material dele some

var tela: Control
var n := 0


static func liga(m: Jogo) -> void:
	var aa := m.get_viewport().msaa_3d
	if feito == aa or DisplayServer.get_name() == "headless":
		return
	feito = aa
	var q := Aquece.new()
	m.cam.add_child(q)
	q._monta(m)


func _monta(m: Jogo) -> void:
	position = Vector3(0, 0, -300)
	_malha(BoxMesh.new(), m.fx.add_mat(Color.BLACK, 1.0, 0.0))      # faisca, aura, bola, coluna
	_malha(m.fx.arc_mesh, m.fx.add_mat(Color.BLACK, 1.0, 0.0))      # corte: malha com cor por ponto
	_malha(QuadMesh.new(), _liso(true, false))                      # fundo verde do quadro de impacto
	_malha(QuadMesh.new(), _liso(false, true))                      # petalas
	_malha(QuadMesh.new(), _liso(false, false))                     # cacos e cartas
	var s := m.fx.prop("raio", MIUDO)                               # objetos em pixel art
	add_child(s)
	var l := OmniLight3D.new()                                      # a primeira luz redonda muda o desenho de tudo
	l.light_energy = 0.001
	l.omni_range = 0.01
	add_child(l)
	_letras("AO VIVO 0123456789.", m.font_bold, 40, 12, true)         # plateia do Ryu (lutadores/ryu_efeitos.gd)
	_letras("Z", null, 72, 18, false)                               # o cochilo do Bolota (fx.nap_dome)
	tela = Control.new()
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.quadro.get_parent().add_child(tela)
	var r := ColorRect.new()                                        # quadro de impacto com forca 0: repete a tela
	r.size = Vector2.ONE * 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = ShaderMaterial.new()
	r.material.shader = m.quadro.material.shader
	tela.add_child(r)
	var p := Polygon2D.new()                                        # faixa do nome do golpe
	p.polygon = PackedVector2Array([Vector2.ZERO, Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)])
	p.color = Color(0, 0, 0, 0)
	tela.add_child(p)


func _malha(malha: Mesh, mat: Material) -> void:
	guarda.append(mat)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.scale = Vector3.ONE * MIUDO
	add_child(mi)


## Texto no mundo: o desenho dele e as letras, no mesmo tamanho e contorno, ficam prontos.
func _letras(texto: String, fonte: Font, tam: int, contorno: int, por_cima: bool) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = fonte
	l.font_size = tam
	l.outline_size = contorno
	l.no_depth_test = por_cima
	l.pixel_size = MIUDO * 0.01
	add_child(l)


func _liso(sem_nevoa: bool, dois_lados: bool) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.disable_fog = sem_nevoa
	if dois_lados:
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mt


func _process(_delta: float) -> void:
	n += 1
	if n > QUADROS:
		tela.queue_free()
		queue_free()
