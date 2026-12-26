class_name Arena
extends Node3D
## Arena 2.5D: fundo pintado em pixel art que se move mais devagar que a camera, piso com sombra e
## reflexo, luzes e particulas. Cada arena e uma entrada de DATA.

const Z := -10.0
const PX := 0.0387        # metros por pixel da pintura: na tela fica do tamanho do pixel dos lutadores
const LARGO := 1.6        # a pintura continua espelhada para os lados: telas ultralargas nao mostram o vazio
const FOLLOW := 0.7       # quanto a pintura acompanha a camera (1 = fundo no infinito)

## sink: quanto da base da pintura fica escondido atras do piso, em pixels.
## sprite: tom dos lutadores, cor e lado da luz de contorno, forca.
const DATA := {
	"rooftop": {"floor": "piso_pedra", "tint": Color(0.40, 0.44, 0.72), "wet": 0.34, "sink": 8, "flicker": 0.05,
		"swirl": Vector4(394, 88, 84, 0.45), "amb": Color(0.45, 0.5, 0.8), "sun": Color(0.6, 0.75, 1.0), "sun_e": 0.7, "ang": Vector3(-52, -25, 0),
		"sprite": [Color(0.86, 0.9, 1.0), Color(0.4, 0.8, 1.0), 1.0, 0.8], "fx": "motes", "fxc": Color(0.4, 0.8, 1.0)},
	"dungeon": {"floor": "piso_pedra", "tint": Color(0.55, 0.32, 0.27), "wet": 0.2, "sink": 26, "flicker": 0.22,
		"amb": Color(0.7, 0.42, 0.38), "sun": Color(1.0, 0.6, 0.4), "sun_e": 0.6, "ang": Vector3(-55, 25, 0),
		"sprite": [Color(1.0, 0.86, 0.84), Color(1.0, 0.4, 0.2), 1.0, 0.8], "fx": "embers", "fxc": Color(1.0, 0.45, 0.15)},
	"belfry": {"floor": "piso_pedra", "tint": Color(0.92, 0.66, 0.60), "wet": 0.22, "sink": 6, "flicker": 0.0,
		"amb": Color(0.75, 0.6, 0.75), "sun": Color(1.0, 0.75, 0.5), "sun_e": 0.75, "ang": Vector3(-42, 28, 0),
		"sprite": [Color(1.0, 0.93, 0.9), Color(1.0, 0.65, 0.35), -1.0, 0.9], "fx": "petals", "fxc": Color(0.85, 0.2, 0.25)},
	"pier": {"floor": "piso_madeira", "tint": Color(0.42, 0.52, 0.66), "wet": 0.42, "sink": 40, "flicker": 0.08,
		"amb": Color(0.5, 0.62, 0.8), "sun": Color(0.75, 0.9, 1.0), "sun_e": 0.7, "ang": Vector3(-50, -20, 0),
		"sprite": [Color(0.86, 0.92, 1.0), Color(1.0, 0.85, 0.5), 1.0, 0.7], "fx": "rain", "fxc": Color(0.7, 0.85, 1.0)},
	"workshop": {"floor": "piso_madeira", "tint": Color(0.78, 0.56, 0.38), "wet": 0.24, "sink": 40, "flicker": 0.04,
		"amb": Color(0.75, 0.62, 0.5), "sun": Color(1.0, 0.85, 0.55), "sun_e": 0.7, "ang": Vector3(-48, 8, 0),
		"sprite": [Color(1.0, 0.95, 0.88), Color(1.0, 0.8, 0.4), 1.0, 0.8], "fx": "motes", "fxc": Color(1.0, 0.8, 0.4)},
	"market": {"floor": "piso_pedra", "tint": Color(0.36, 0.46, 0.50), "wet": 0.5, "sink": 44, "flicker": 0.12,
		"amb": Color(0.55, 0.62, 0.68), "sun": Color(1.0, 0.8, 0.6), "sun_e": 0.65, "ang": Vector3(-50, 30, 0),
		"sprite": [Color(0.95, 0.94, 0.96), Color(1.0, 0.55, 0.25), -1.0, 0.8], "fx": "motes", "fxc": Color(1.0, 0.7, 0.35)},
	"forja": {"floor": "piso_pedra", "tint": Color(0.46, 0.32, 0.27), "wet": 0.22, "sink": 20, "flicker": 0.18,
		"amb": Color(0.72, 0.48, 0.38), "sun": Color(1.0, 0.65, 0.35), "sun_e": 0.65, "ang": Vector3(-52, 10, 0),
		"sprite": [Color(1.0, 0.9, 0.84), Color(1.0, 0.5, 0.15), -1.0, 0.9], "fx": "embers", "fxc": Color(1.0, 0.55, 0.15)},
	"coroas": {"floor": "piso_pedra", "tint": Color(0.82, 0.86, 0.88), "wet": 0.24, "sink": 20, "flicker": 0.0,
		"amb": Color(0.78, 0.86, 0.95), "sun": Color(1.0, 0.97, 0.88), "sun_e": 0.7, "ang": Vector3(-48, -22, 0),
		"sprite": [Color(1.0, 1.0, 1.0), Color(0.6, 0.95, 1.0), 1.0, 0.6], "fx": "motes", "fxc": Color(0.8, 1.0, 1.0)},
	"obra": {"floor": "piso_madeira", "tint": Color(0.86, 0.72, 0.5), "wet": 0.1, "sink": 20, "flicker": 0.0,
		"amb": Color(0.85, 0.78, 0.62), "sun": Color(1.0, 0.86, 0.6), "sun_e": 0.75, "ang": Vector3(-42, 30, 0),
		"sprite": [Color(1.0, 0.97, 0.9), Color(1.0, 0.8, 0.45), -1.0, 0.7], "fx": "motes", "fxc": Color(1.0, 0.9, 0.6)},
	"sombras": {"floor": "piso_pedra", "tint": Color(0.36, 0.28, 0.52), "wet": 0.38, "sink": 20, "flicker": 0.1,
		"amb": Color(0.56, 0.46, 0.8), "sun": Color(0.75, 0.6, 1.0), "sun_e": 0.65, "ang": Vector3(-52, -18, 0),
		"sprite": [Color(0.94, 0.88, 1.0), Color(0.72, 0.4, 1.0), 1.0, 1.0], "fx": "embers", "fxc": Color(0.7, 0.35, 1.0)},
	"telhado": {"floor": "piso_pedra", "tint": Color(0.40, 0.38, 0.60), "wet": 0.42, "sink": 24, "flicker": 0.16,
		"amb": Color(0.6, 0.55, 0.85), "sun": Color(1.0, 0.85, 0.6), "sun_e": 0.7, "ang": Vector3(-50, 18, 0),
		"sprite": [Color(0.95, 0.93, 1.0), Color(1.0, 0.8, 0.35), 1.0, 0.8], "fx": "rain", "fxc": Color(0.8, 0.8, 1.0)},
}

static var tiles := {}
# qualidade de video, escrita por Ajustes; vale para a arena aberta (atualiza) e para as proximas
static var sombras := true
static var reflexo := 1    # 0 sem, 1 nitido, 2 difuso com ondulacao
static var clima := 1.0    # quantidade de particulas
static var brilho := 1.0   # forca do brilho das luzes
static var claroes := 1.0  # luzes que tremem
var board: MeshInstance3D
var floor_mat: ShaderMaterial
var size: Vector2
var base_y := 0.0
var dados: Dictionary
var pintura: ShaderMaterial
var sol: DirectionalLight3D
var tempo: CPUParticles3D
var quantas := 60  # particulas no nivel normal
var env: Environment
var viva: ArenaViva  # o que se mexe e reage a luta


static func picture(id: String) -> Texture2D:
	return load("res://assets/stages/%s.png" % id)


static func tile(id: String) -> Texture2D:
	if not tiles.has(id):
		var im: Image = picture(id).get_image()
		im.generate_mipmaps()
		tiles[id] = ImageTexture.create_from_image(im)
	return tiles[id]


## Dados da arena; as dos lutadores em arquivo proprio ficam no arquivo deles.
static func info(id: String) -> Dictionary:
	if DATA.has(id):
		return DATA[id]
	for m in Roster.MODS.values():
		if m.STAGE.id == id:
			return m.ARENA
	return {}


func setup(id: String) -> Environment:
	var d := info(id)
	dados = d
	var tex := picture(id)
	size = tex.get_size() * PX
	base_y = -float(d.sink) * PX
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/pintura.gdshader")
	pm.set_shader_parameter("tex", tex)
	pm.set_shader_parameter("size", tex.get_size())
	pm.set_shader_parameter("swirl", d.get("swirl", Vector4.ZERO))
	pintura = pm
	var q := QuadMesh.new()
	q.size = Vector2(size.x * LARGO, size.y)
	pm.set_shader_parameter("largo", LARGO)
	board = MeshInstance3D.new()
	board.mesh = q
	board.material_override = pm
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(board)
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = preload("res://shaders/piso.gdshader")
	floor_mat.set_shader_parameter("tile", tile(d.floor))
	floor_mat.set_shader_parameter("paint", tex)
	floor_mat.set_shader_parameter("tint", d.tint)
	floor_mat.set_shader_parameter("wet", d.wet)
	floor_mat.set_shader_parameter("board_size", size)
	var pl := PlaneMesh.new()
	pl.size = Vector2(70, 24)
	var fl := MeshInstance3D.new()
	fl.mesh = pl
	fl.material_override = floor_mat
	fl.position = Vector3(0, 0, Z + 12.0)
	add_child(fl)
	var sun := DirectionalLight3D.new()
	sol = sun
	sun.directional_shadow_max_distance = 40.0
	sun.light_color = d.sun
	sun.light_energy = d.sun_e
	sun.rotation_degrees = d.ang
	add_child(sun)
	_weather(d.fx, d.fxc)
	viva = ArenaViva.new()
	add_child(viva)
	follow(0.0)
	viva.monta(self, id)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.05)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(1, 1.0)
	env.set_glow_level(3, 1.0)
	env.set_glow_level(5, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = d.amb
	env.ambient_light_energy = 0.55
	atualiza()
	return env


## Leva a qualidade de video escolhida para esta arena, mesmo com a luta aberta.
func atualiza() -> void:
	if env == null:
		return
	sol.shadow_enabled = sombras
	floor_mat.set_shader_parameter("reflexo", reflexo)
	pintura.set_shader_parameter("flicker", dados.flicker * claroes)
	env.glow_enabled = brilho > 0.0
	env.glow_intensity = 0.34 * brilho
	var n := maxi(1, roundi(quantas * clima))
	if tempo.amount != n:
		tempo.amount = n
	var volta := clima > 0.0 and not tempo.visible
	tempo.visible = clima > 0.0
	tempo.emitting = clima > 0.0
	if volta:
		tempo.restart()
	viva.atualiza()


## A pintura anda junto com a camera, so que menos: da profundidade sem mostrar as bordas.
func follow(x: float, cam: Camera3D = null) -> void:
	var bx := x * FOLLOW
	var ahead := -cam.global_transform.basis.z if cam else Vector3.ZERO
	if ahead.z < -0.1:  # camera virada de lado perto da borda: a pintura acompanha o que aparece na tela
		var deep := cam.global_position.z - Z
		var yaw := atan2(ahead.x, -ahead.z)
		var half := atan(tan(deg_to_rad(cam.fov) * 0.5) * maxf(16.0 / 9.0, _aspecto()))
		var olho := cam.global_position.x + cam.h_offset  # as configuracoes deslocam a vista
		var left := olho + deep * tan(maxf(yaw - half, -1.3)) - 0.4
		var right := olho + deep * tan(minf(yaw + half, 1.3)) + 0.4
		if right - left < size.x:
			bx = clampf(bx, right - size.x * 0.5, left + size.x * 0.5)
		else:
			bx = (left + right) * 0.5
	board.position = Vector3(bx, base_y + size.y * 0.5, Z)
	floor_mat.set_shader_parameter("board", Vector3(bx, base_y, Z))
	if viva.veu:
		viva.segue(x)


func _aspecto() -> float:
	var t := get_viewport().get_visible_rect().size
	return t.x / maxf(t.y, 1.0)


func _weather(kind: String, col: Color) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(16, 3.5, 3.0)
	p.position = Vector3(0, 3.5, -5.0)
	p.direction = Vector3(0, 1, 0)
	p.gravity = Vector3.ZERO
	p.spread = 25.0
	p.amount = 60
	p.lifetime = 5.0
	p.preprocess = 5.0
	q.size = Vector2(0.03, 0.03)
	match kind:
		"motes":
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.35
			m.albedo_color.a = 0.7
		"embers":
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.3
			p.amount = 80
			q.size = Vector2(0.04, 0.04)
		"petals":
			p.position.y = 6.0
			p.direction = Vector3(1, -0.6, 0)
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.6
			p.lifetime = 8.0
			p.preprocess = 8.0
			q.size = Vector2(0.085, 0.045)
		"rain":
			p.position.y = 8.0
			p.direction = Vector3(-0.2, -1, 0)
			p.spread = 1.0
			p.initial_velocity_min = 15.0
			p.initial_velocity_max = 18.0
			p.amount = 260
			p.lifetime = 0.8
			m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			m.albedo_color.a = 0.35
			q.size = Vector2(0.018, 0.55)
			p.rotation_degrees.z = 0.0
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quantas = p.amount
	tempo = p
	add_child(p)
