class_name SpriteBody
extends Node3D
## Corpo 2.5D: um lutador desenhado quadro a quadro num plano que sempre olha para a camera.
## Os atlas saem de arte_2d/montar_atlas.gd.

const PX := 0.0142            # metros por pixel
const CELL := Vector2(256, 224)
const FOOT := Vector2(116, 214)  # pe do personagem dentro da celula
const RESERVA := "seo"
const ROSTOS := {"seo": Vector2(125, 103), "yoon": Vector2(122, 115), "do": Vector2(121, 112), "park": Vector2(120, 94), "sori": Vector2(122, 111),
	"cheol": Vector2(132, 115), "elia": Vector2(122, 107), "theo": Vector2(127, 100), "nara": Vector2(143, 109), "gato": Vector2(134, 114)}

const GUARDADOS := 4          # atlas que ficam na memoria (~28 MB cada): os dois da luta e os dois anteriores

static var cache := {}        # id -> quadros e caixas (leves)
static var recentes: Array = []  # [id, atlas], o mais novo no fim

var mat: ShaderMaterial
var clips: Dictionary
var cols := 8
var quad: MeshInstance3D
var blob: MeshInstance3D
var facing := 1
var boxes: Array
var cell := 0             # quadro mostrado agora


## Quadros e caixas de um lutador, sem o atlas. Se os arquivos dele falharem, usa os do primeiro para o jogo nao parar.
static func load_data(id: String) -> Dictionary:
	if not cache.has(id):
		var info: Variant = Arquivo.json("res://assets/sprites/%s.json" % id, TYPE_DICTIONARY)
		var caixas: Variant = Arquivo.json("res://assets/sprites/%s_caixas.json" % id, TYPE_ARRAY)
		if info == null or caixas == null or not info.has_all(["clips", "cols", "rows"]):
			push_error("Desenhos de '%s' incompletos" % id)
			assert(id != RESERVA, "Sem os desenhos de reserva o jogo nao abre")
			return load_data(RESERVA) if id != RESERVA else {}
		info["boxes"] = caixas
		cache[id] = info
	return cache[id]


## Folha de quadros do lutador. So as ultimas ficam presas aqui; as outras saem da memoria quando ninguem mais usa.
static func textura(id: String) -> Texture2D:
	for r in recentes:
		if r[0] == id:
			recentes.erase(r)
			recentes.append(r)
			return r[1]
	var t: Texture2D = load("res://assets/sprites/%s.png" % id)
	recentes.append([id, t])
	if recentes.size() > GUARDADOS:
		recentes.pop_front()
	return t


## Centro do rosto no primeiro quadro parado (ferramentas/gera_rostos.gd recorta por aqui).
static func centro_rosto(id: String) -> Vector2:
	return Roster.MODS[id].HEAD if Roster.MODS.has(id) else ROSTOS[id]


## Rosto do lutador, para o placar e a selecao. Vem de um arquivo pequeno: nao carrega o atlas.
static func portrait(id: String, cor := 0) -> Texture2D:
	var chave := "rosto_%s_%d" % [id, cor]
	if not cache.has(chave):
		var t: Texture2D = load("res://assets/sprites/rosto_%s.png" % id)
		if cor > 0:
			var im := t.get_image()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGBA8)
			Cores.pinta_imagem(im, id, cor)
			t = ImageTexture.create_from_image(im)
		cache[chave] = t
	return cache[chave]


func setup(id: String, color: Color, ghost := false, cor := 0) -> void:
	var info := load_data(id)
	clips = info.clips
	cols = int(info.cols)
	boxes = info.boxes
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/sprite.gdshader")
	mat.set_shader_parameter("atlas", textura(id))
	mat.set_shader_parameter("grid", Vector2(cols, info.rows))
	mat.set_shader_parameter("glow_color", color)
	mat.set_shader_parameter("ghost", 1.0 if ghost else 0.0)
	if cor > 0:
		Cores.aplica(mat, id, cor)
	var q := QuadMesh.new()
	q.size = CELL * PX
	quad = MeshInstance3D.new()
	quad.mesh = q
	quad.material_override = mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not ghost else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	# sombra redonda de contato, presa ao chao
	blob = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.5, 0.62)
	blob.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0.02, 0.6))
	gr.set_color(1, Color(0, 0, 0.02, 0.0))
	gt.gradient = gr
	bm.albedo_texture = gt
	blob.material_override = bm
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blob)
	show_frame("idle", 0, 0)


func set_light(tint: Color, rim: Color, side: float, amount: float) -> void:
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("rim_color", rim)
	mat.set_shader_parameter("rim_side", side)
	mat.set_shader_parameter("rim_amount", amount)


func count(clip: String, phase := 0) -> int:
	var c: Array = clips[clip]
	return c[phase].size() if phase < c.size() else 0


func show_frame(clip: String, phase: int, i: int) -> void:
	var list: Array = clips[clip][phase]
	var n := int(list[clampi(i, 0, list.size() - 1)])
	cell = n
	mat.set_shader_parameter("cell", Vector2(n % cols, n / cols))


## Quanto o quadro avanca para a frente do pe, em metros.
func extent(clip: String, phase: int, i: int) -> float:
	var x := 0.0
	for g in boxes[int(clips[clip][phase][i])].g:
		x = maxf(x, g[2])
	return x * PX


## Corpo do quadro mostrado (onde se apanha), relativo ao pe.
func body(f: int) -> Rect2:
	var b: Array = boxes[cell].b
	var x0: float = b[0] if f > 0 else -b[2]
	var y0 := maxf(0.0, b[1])
	return Rect2(x0 * PX, y0 * PX, (b[2] - b[0]) * PX, (b[3] - 7.0 - y0) * PX)  # 7: a ponta do cabelo nao apanha


## Faixas do golpe no quadro mostrado (onde se bate): do centro do corpo ate a ponta da arma.
func strike(f: int) -> Array:
	var out := []
	var h := 8.0 * PX
	for g in boxes[cell].g:
		if g[2] > 0.0:
			var x0 := maxf(g[1], 0.0)
			out.append(Rect2((x0 if f > 0 else -g[2]) * PX, g[0] * PX, (g[2] - x0) * PX, h))
	return out


## Vira para a camera e mantem os pes no lugar, dos dois lados.
func place(f: int, cam: Camera3D, ground_y := 0.0) -> void:
	facing = f
	mat.set_shader_parameter("flip", float(f))
	if cam:
		var d := cam.global_position - global_position
		global_rotation = Vector3(0, clampf(atan2(d.x, d.z), -0.6, 0.6), 0)
	quad.position = Vector3((CELL.x * 0.5 - FOOT.x) * PX * f, (FOOT.y - CELL.y * 0.5) * PX, 0)
	blob.global_position = Vector3(global_position.x, ground_y + 0.015, global_position.z)
	var h := maxf(0.0, global_position.y - ground_y)
	blob.scale = Vector3.ONE * maxf(0.35, 1.0 - h * 0.28)


func head() -> Vector3:
	return global_position + Vector3(0, 1.5, 0)
