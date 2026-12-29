class_name DespertoVisual
extends Node3D
## Visual do Despertar de cada lutador: contorno e luz no desenho (uniforms desperto_* do sprite.gdshader)
## e particulas em pixel art, desenhadas aqui mesmo a partir de letras. Zera tudo fora do Despertar.

## Cada desenho: '#' na cor clara, '+' na cor do contorno, '.' vazio.
const DESENHOS := {
	"adaga": ["...#...", "..##...", "..##+..", "..##+..", "..#++..", ".+++++.", "...+...", "...+..."],
	"chama": ["...+...", "..++...", "..+++..", ".++#++.", ".+##++.", ".+###+.", "..+#+.."],
	"orbe": ["..+++..", ".+###+.", "+##.##+", "+#...#+", "+##.##+", ".+###+.", "..+++.."],
	"relogio": ["..+++..", ".+.#.+.", "+..#..+", "+..##.+", "+.....+", ".+...+.", "..+++.."],
	"punho": [".####..", "######+", "######+", "#####++", ".####+.", "..##+.."],
	"faisca": ["...#...", "...#...", "..+#+..", "###.###", "..+#+..", "...#...", "...#..."],
	"gelo": ["...#...", "#..#..#", ".#.#.#.", "..###..", ".#.#.#.", "#..#..#", "...#..."],
	"engrenagem": ["..#.#..", ".#####.", "##+.+##", ".#...#.", "##+.+##", ".#####.", "..#.#.."],
	"caveira": [".#####.", "#######", "#++#++#", "#++#++#", "###+###", ".#####.", ".#.#.#."],
	"raio": ["....##.", "...##..", "..##...", ".#####.", "...##..", "..##...", ".##....", ".#....."],
	"petala": [".##....", "####+..", "#####+.", ".#####+", "..###+.", "...+..."],
	"cubo": ["#####", "#+++#", "#+.+#", "#+++#", "#####"],
	"rosa": ["..###..", ".#++##.", "##+#+##", "#+##+##", "##++##.", ".####..", "...+..."],
	"coracao": [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."],
	"folha": ["....##.", "..####.", ".##+##.", "##+###.", "#+###..", "+##....", "+......"],
	"olho": ["..###..", ".#...#.", "#..+..#", "#.+++.#", "#..+..#", ".#...#.", "..###.."],
	"nota": ["...###.", "...#.##", "...#..#", "...#...", ".###...", "####...", ".##...."],
}
## id: contorno, brilho, desenho, movimento (sobe, cai, salta, gira), quantas, tamanho, sombra no corpo (0 a 1).
const TABELA := {
	"seo": [Color(0.1, 1.0, 0.55), Color(0.75, 1.0, 0.85), "adaga", "sobe", 15, 0.36, 0.45],
	"yoon": [Color(0.35, 0.5, 1.0), Color(0.8, 0.9, 1.0), "orbe", "gira", 14, 0.32, 0.15],
	"do": [Color(1.0, 0.75, 0.2), Color(1.0, 0.95, 0.7), "relogio", "gira", 11, 0.36, 0.2],
	"park": [Color(1.0, 0.22, 0.12), Color(1.0, 0.8, 0.35), "chama", "sobe", 18, 0.3, 0.25],
	"cheol": [Color(1.0, 0.45, 0.08), Color(1.0, 0.92, 0.55), "faisca", "salta", 20, 0.26, 0.3],
	"elia": [Color(0.3, 0.85, 1.0), Color(0.92, 1.0, 1.0), "gelo", "cai", 17, 0.32, 0.0],
	"theo": [Color(1.0, 0.8, 0.1), Color(1.0, 0.97, 0.7), "engrenagem", "salta", 13, 0.36, 0.1],
	"nara": [Color(0.62, 0.25, 1.0), Color(0.88, 0.75, 1.0), "caveira", "sobe", 14, 0.36, 0.5],
	"gato": [Color(0.45, 0.75, 1.0), Color(1.0, 1.0, 1.0), "raio", "salta", 14, 0.32, 0.0],
	"mae": [Color(1.0, 0.4, 0.65), Color(1.0, 0.88, 0.94), "petala", "cai", 22, 0.26, 0.0],
	"nano": [Color(0.6, 1.0, 0.15), Color(0.93, 1.0, 0.75), "cubo", "sobe", 18, 0.15, 0.3],
	"rosa": [Color(1.0, 0.1, 0.32), Color(1.0, 0.6, 0.7), "rosa", "cai", 16, 0.32, 0.35],
	"ryu": [Color(1.0, 0.25, 0.9), Color(1.0, 0.85, 1.0), "coracao", "sobe", 16, 0.3, 0.0],
	"casulo": [Color(0.5, 0.95, 0.25), Color(0.85, 1.0, 0.6), "folha", "cai", 17, 0.32, 0.4],
	"dami": [Color(0.1, 1.0, 0.75), Color(1.0, 0.88, 0.4), "olho", "gira", 12, 0.34, 0.2],
	"sori": [Color(1.0, 0.7, 0.25), Color(1.0, 0.95, 0.75), "nota", "sobe", 15, 0.36, 0.35],
}

static var texturas := {}

var linha: Array
var part: CPUParticles3D
var forca := 0.0


static func textura(nome: String, contorno: Color, brilho: Color) -> ImageTexture:
	var k := nome + contorno.to_html()
	if not texturas.has(k):
		var d: Array = DESENHOS[nome]
		var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)  # borda vazia em volta
		for y in d.size():
			var s: String = d[y]
			for x in s.length():
				if s[x] != ".":
					img.set_pixel(x + 1, y + 1, brilho if s[x] == "#" else contorno)
		texturas[k] = ImageTexture.create_from_image(img)
	return texturas[k]


func prepara(id: String, cor: Color, mat: ShaderMaterial) -> void:
	linha = TABELA.get(id, [cor, cor.lerp(Color.WHITE, 0.6), "chama", "sobe", 14, 0.26, 0.2])
	mat.set_shader_parameter("desperto_cor", linha[0])
	mat.set_shader_parameter("desperto_brilho", linha[1])
	mat.set_shader_parameter("desperto_sombra", linha[6])
	part = CPUParticles3D.new()
	part.emitting = false
	part.amount = FX._qtd(linha[4])
	part.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(linha[5])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = textura(linha[2], linha[0], linha[1])
	q.material = m
	part.mesh = q
	part.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	var c := Curve.new()
	c.add_point(Vector2(0, 0.2))
	c.add_point(Vector2(0.18, 1))
	c.add_point(Vector2(0.7, 0.9))
	c.add_point(Vector2(1, 0))
	part.scale_amount_curve = c
	part.scale_amount_min = 0.6
	part.scale_amount_max = 1.1
	part.direction = Vector3.UP
	part.gravity = Vector3.ZERO
	match linha[3]:
		"sobe":
			part.lifetime = 1.1
			part.position = Vector3(0, 0.35, -0.12)
			part.emission_box_extents = Vector3(0.75, 0.35, 0.02)
			part.spread = 12.0
			part.initial_velocity_min = 0.9
			part.initial_velocity_max = 1.9
			part.angle_min = -14.0
			part.angle_max = 14.0
		"cai":
			part.lifetime = 1.8
			part.position = Vector3(0, 2.1, 0.1)
			part.emission_box_extents = Vector3(1.0, 0.25, 0.15)
			part.direction = Vector3(0.5, -1, 0)
			part.spread = 25.0
			part.initial_velocity_min = 0.6
			part.initial_velocity_max = 1.2
			part.angle_max = 360.0
			part.angular_velocity_min = -120.0
			part.angular_velocity_max = 120.0
		"salta":
			part.lifetime = 0.6
			part.position = Vector3(0, 0.8, 0.1)
			part.emission_box_extents = Vector3(0.6, 0.7, 0.1)
			part.spread = 85.0
			part.gravity = Vector3(0, -4.0, 0)
			part.initial_velocity_min = 1.0
			part.initial_velocity_max = 2.4
			part.angle_min = -30.0
			part.angle_max = 30.0
		"gira":  # em volta do corpo
			part.lifetime = 1.6
			part.position = Vector3(0, 0.95, -0.12)
			part.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			part.emission_ring_axis = Vector3.BACK
			part.emission_ring_radius = 1.05
			part.emission_ring_inner_radius = 0.85
			part.emission_ring_height = 0.02
			part.spread = 180.0
			part.initial_velocity_min = 0.05
			part.initial_velocity_max = 0.2
			part.angular_velocity_min = -90.0
			part.angular_velocity_max = 90.0
	add_child(part)


## Chamado a cada quadro pelo Fighter. resta = segundos de Despertar.
func atualiza(on: bool, resta: float, dt: float, mat: ShaderMaterial) -> void:
	var alvo := 0.0
	if on:
		alvo = 1.0 if resta > 2.0 or fmod(resta, 0.3) > 0.12 else 0.35  # pisca no fim
	if alvo == forca and alvo == 0.0:
		return
	forca = alvo if not on else move_toward(forca, alvo, maxf(dt, 0.016) * 6.0)
	mat.set_shader_parameter("desperto", forca)
	if on:
		part.layers = 1
	part.emitting = on


## Corta tudo na hora (novo round).
func apaga(mat: ShaderMaterial) -> void:
	forca = 0.0
	mat.set_shader_parameter("desperto", 0.0)
	part.layers = 0  # restart() ainda solta uma particula: some com ela ate o proximo Despertar
	part.emitting = false
	part.restart()
	part.emitting = false
