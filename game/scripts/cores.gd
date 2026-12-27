class_name Cores
## Cores alternativas dos lutadores. A cor 0 e o desenho original; as outras trocam so a roupa (e as vezes o cabelo).
## Quem pinta e shaders/cores.gdshaderinc; pinta() aqui faz a mesma conta para os retratos pequenos.

const TOTAL := 4
## Quinta cor, "Reflexo": so para quem viu o final verdadeiro do lutador. Nao tem faixas: o corpo inteiro vira reflexo (n = -1).
const REFLEXO := TOTAL
const SUAVE := 0.035   # beirada macia das faixas, para nao serrilhar

## Faixas do desenho original que mudam: [tom de, tom ate (graus, pode dar a volta), saturacao de, ate, brilho de, ate].
const FAIXAS := {
	"seo": [[100, 180, 0.15, 1, 0.08, 1]],
	"yoon": [[195, 250, 0.35, 1, 0.08, 1], [190, 260, 0.0, 0.33, 0.55, 1]],
	"do": [[325, 8, 0.35, 1, 0.08, 0.62], [0, 360, 0.0, 0.3, 0.08, 0.34]],
	"park": [[338, 10, 0.55, 1, 0.1, 1], [0, 360, 0.0, 0.3, 0.06, 0.34]],
	"cheol": [[2, 36, 0.56, 1, 0.1, 0.6], [0, 360, 0.0, 0.42, 0.08, 0.36]],
	"elia": [[160, 192, 0.4, 1, 0.08, 0.8], [285, 338, 0.3, 1, 0.08, 0.8]],
	"theo": [[27, 52, 0.72, 1, 0.5, 1], [0, 360, 0.0, 0.26, 0.15, 0.62]],
	"nara": [[235, 300, 0.3, 1, 0.12, 1], [0, 360, 0.0, 1.0, 0.04, 0.3]],
	"gato": [[205, 262, 0.1, 0.6, 0.1, 0.72], [342, 14, 0.6, 1, 0.2, 1]],
	"mae": [[325, 5, 0.5, 1, 0.1, 0.56]],
	"nano": [[70, 130, 0.45, 1, 0.15, 1], [0, 360, 0.0, 0.35, 0.05, 0.3]],
	"rosa": [[325, 8, 0.6, 1, 0.12, 1], [0, 360, 0.0, 0.4, 0.05, 0.26]],
	"ryu": [[23, 54, 0.72, 1, 0.3, 1], [170, 200, 0.45, 1, 0.1, 1], [275, 325, 0.4, 1, 0.15, 1]],
	"casulo": [[168, 205, 0.3, 1, 0.08, 1], [55, 125, 0.3, 1, 0.08, 1]],
	"dami": [[14, 34, 0.7, 1, 0.2, 0.75], [55, 105, 0.25, 1, 0.1, 0.8]],
	"sori": [[335, 10, 0.55, 1, 0.12, 1], [25, 60, 0.05, 0.3, 0.55, 1]],
}

## Tres cores por lutador: nome e, para cada faixa, [tom novo, saturacao x, saturacao +, brilho x]. [] deixa como esta.
const LISTA := {
	"seo": [["Entrega Urgente", [[355, 1.25, 0.1, 1.05]]], ["Madrugada", [[262, 1.0, 0.05, 1.0]]], ["Sol de Seul", [[42, 1.3, 0.12, 1.25]]]],
	"yoon": [["Maré Vermelha", [[352, 1.0, 0.0, 1.1], []]], ["Alga Funda", [[158, 0.95, 0.0, 1.0], []]], ["Noite sem Lua", [[275, 0.6, 0.0, 0.8], [275, 1.0, 0.32, 0.72]]]],
	"do": [["Ponteiro Azul", [[215, 1.0, 0.05, 1.15], []]], ["Bronze Velho", [[158, 0.95, 0.0, 1.0], []]], ["Casamento", [[45, 0.75, 0.0, 1.7], [225, 1.0, 0.35, 1.25]]]],
	"park": [["Canto Azul", [[215, 1.0, 0.0, 1.05], []]], ["Campeão", [[46, 1.0, 0.0, 1.2], []]], ["Treino Leve", [[160, 0.8, 0.0, 0.85], [160, 0.3, 0.05, 1.7]]]],
	"cheol": [["Aço Frio", [[212, 0.75, 0.0, 1.15], []]], ["Mestre da Forja", [[355, 1.1, 0.0, 1.05], []]], ["Mina Funda", [[150, 0.7, 0.0, 1.0], [265, 1.0, 0.2, 1.1]]]],
	"elia": [["Coroa de Fogo", [[356, 1.0, 0.0, 1.05], [28, 1.2, 0.1, 1.2]]], ["Violeta Real", [[268, 0.85, 0.0, 1.05], [210, 0.25, 0.0, 1.9]]], ["Trono Dourado", [[42, 1.0, 0.0, 1.25], [220, 0.6, 0.0, 0.55]]]],
	"theo": [["Engenheiro-Chefe", [[212, 0.85, 0.0, 0.95], []]], ["Segurança", [[95, 0.95, 0.0, 0.95], [220, 1.0, 0.25, 0.85]]], ["Demolição", [[358, 0.95, 0.0, 0.95], []]]],
	"nara": [["Lua de Sangue", [[352, 1.1, 0.05, 1.05], []]], ["Fogo-Fátuo", [[165, 1.0, 0.0, 1.05], []]], ["Sombra Branca", [[205, 0.7, 0.0, 1.1], [225, 0.35, 0.05, 3.0]]]],
	"gato": [["Laranja de Rua", [[27, 1.0, 0.45, 1.45], [205, 0.9, 0.0, 1.0]]], ["Tuxedo", [[230, 0.6, 0.0, 0.45], [46, 1.0, 0.0, 1.15]]], ["Siamês", [[32, 0.6, 0.12, 1.75], [265, 0.8, 0.0, 0.9]]]],
	"mae": [["Pinheiro", [[158, 1.0, 0.0, 0.95]]], ["Vinho de Arroz", [[222, 1.0, 0.05, 1.1]]], ["Mestra do Monte", [[42, 1.0, 0.05, 1.5]]]],
	"nano": [["Núcleo Vermelho", [[355, 1.0, 0.0, 1.05], []]], ["Núcleo Azul", [[200, 1.0, 0.0, 1.1], [225, 1.0, 0.3, 1.5]]], ["Protótipo", [[28, 1.0, 0.0, 1.15], [215, 0.5, 0.03, 3.2]]]],
	"rosa": [["Rosa Azul", [[218, 1.0, 0.0, 1.1], []]], ["Rosa Negra", [[285, 0.75, 0.0, 0.85], []]], ["Baile Branco", [[45, 0.9, 0.0, 1.15], [35, 0.25, 0.1, 3.4]]]],
	"ryu": [["Patrocinado", [[352, 0.95, 0.0, 0.95], [48, 0.9, 0.0, 1.25], []]], ["Neon", [[275, 0.75, 0.0, 0.85], [325, 0.8, 0.0, 1.2], [180, 1.0, 0.0, 1.0]]], ["Ao Vivo", [[205, 0.85, 0.0, 0.95], [22, 0.9, 0.0, 1.2], [48, 1.0, 0.0, 1.2]]]],
	"casulo": [["Mofo Roxo", [[30, 0.75, 0.0, 1.1], [280, 0.8, 0.0, 1.05]]], ["Ferrugem", [[215, 0.35, 0.0, 1.1], [16, 1.05, 0.05, 1.15]]], ["Geada", [[350, 0.8, 0.0, 1.0], [195, 0.75, 0.0, 1.4]]]],
	"dami": [["Selva", [[105, 0.6, 0.0, 0.9], [32, 0.9, 0.05, 1.05]]], ["Tumba Azul", [[210, 0.75, 0.0, 1.0], [35, 0.5, 0.0, 1.35]]], ["Rubi", [[350, 0.95, 0.0, 0.95], [225, 0.5, 0.0, 0.75]]]],
	"sori": [["Sino de Jade", [[162, 0.95, 0.0, 0.9], [150, 0.8, 0.05, 0.97]]], ["Meia-Noite", [[268, 0.85, 0.0, 0.95], [245, 0.8, 0.28, 0.42]]], ["Alvorada", [[28, 1.0, 0.0, 1.15], [345, 0.9, 0.12, 0.98]]]],
}


## Quantas cores o jogador pode escolher neste lutador.
static func total(m: Jogo, id: String) -> int:
	return TOTAL + int(m.historia.vistos.has(id))


static func nome(id: String, k: int) -> String:
	if k == REFLEXO:
		return "Reflexo"
	return "Original" if k <= 0 else LISTA[id][k - 1][0]


## Cor que representa cada roupa nos quadradinhos da selecao.
const BASE := {"seo": "3a8a60", "yoon": "24508c", "do": "7a2136", "park": "c02a30", "cheol": "7a4522", "elia": "2a7c80", "theo": "f0a020", "nara": "7030c0", "gato": "565c78", "mae": "7a2236", "nano": "60d820", "rosa": "d01038", "ryu": "eaa820", "casulo": "205a68", "dami": "a05020", "sori": "a01c30"}


static func amostra(id: String, k: int) -> Color:
	if k == REFLEXO:
		return Color("5fa8e0")
	var c := Color(BASE[id])
	if k > 0:
		var r: Array = LISTA[id][k - 1][1][0]
		c = Color.from_hsv(r[0] / 360.0, clampf(c.s * r[1] + r[2], 0.0, 1.0), clampf(c.v * r[3], 0.0, 1.0))
	return c


## Regras de uma cor no formato do shader: a = faixa de tom e saturacao, b = brilho e destino, c = somas.
static func regras(id: String, k: int) -> Dictionary:
	if k == REFLEXO:
		k = 0
		var r := regras(id, k)
		r.n = -1
		return r
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var c := PackedVector4Array()
	if k > 0:
		var novas: Array = LISTA[id][k - 1][1]
		for i in novas.size():
			if novas[i].is_empty():
				continue
			var f: Array = FAIXAS[id][i]
			var n: Array = novas[i]
			a.append(Vector4(f[0] / 360.0, f[1] / 360.0, f[2], f[3]))
			b.append(Vector4(f[4], f[5], n[0] / 360.0, n[1]))
			c.append(Vector4(n[2], n[3], 0, 0))
	var total := a.size()
	while a.size() < 3:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
		c.append(Vector4.ZERO)
	return {"n": total, "a": a, "b": b, "c": c}


static func aplica(mat: ShaderMaterial, id: String, k: int) -> void:
	var r := regras(id, k)
	mat.set_shader_parameter("cor_n", r.n)
	mat.set_shader_parameter("cor_a", r.a)
	mat.set_shader_parameter("cor_b", r.b)
	mat.set_shader_parameter("cor_c", r.c)


## Material para os desenhos da interface. null na cor original.
static func material(id: String, k: int) -> ShaderMaterial:
	if k <= 0:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cor_ui.gdshader")
	aplica(mat, id, k)
	return mat


## Quanto x esta dentro de [de, ate]. Limite em 0 ou 1 nao tem beirada.
static func _faixa(x: float, de: float, ate: float) -> float:
	return (1.0 if de <= 0.0 else smoothstep(de - SUAVE, de + SUAVE, x)) * (1.0 if ate >= 1.0 else 1.0 - smoothstep(ate - SUAVE, ate + SUAVE, x))


## A mesma conta de reflexo() no shader.
static func _reflexo(p: Color) -> Color:
	var l := p.r * 0.3 + p.g * 0.59 + p.b * 0.11
	var g := Color(0.03, 0.03, 0.09).lerp(Color(0.13, 0.15, 0.36), smoothstep(0.0, 0.35, l))
	g = g.lerp(Color(0.27, 0.43, 0.70), smoothstep(0.35, 0.68, l))
	g = g.lerp(Color(0.80, 0.96, 1.0), smoothstep(0.68, 0.97, l))
	g = g.lerp(Color(0.25, 0.92, 1.0), smoothstep(0.62, 0.85, p.s) * smoothstep(0.55, 0.9, p.v) * 0.6)
	g = g.lerp(p, 0.1)
	g.a = p.a
	return g


static func pinta(p: Color, r: Dictionary) -> Color:
	if r.n < 0:
		return _reflexo(p)
	for i in r.n:
		var a: Vector4 = r.a[i]
		var b: Vector4 = r.b[i]
		var c: Vector4 = r.c[i]
		var larg := fposmod(a.y - a.x, 1.0)
		if a.y - a.x < 1.0 and fposmod(p.h - a.x, 1.0) > larg:
			continue
		var q := _faixa(p.s, a.z, a.w) * _faixa(p.v, b.x, b.y)
		if q <= 0.0:
			continue
		var novo := Color.from_hsv(b.z, clampf(p.s * b.w + c.x, 0.0, 1.0), clampf(p.v * c.y, 0.0, 1.0), p.a)
		return p.lerp(novo, q)  # a primeira faixa que serve manda
	return p


static func pinta_imagem(im: Image, id: String, k: int) -> void:
	var r := regras(id, k)
	for y in im.get_height():
		for x in im.get_width():
			var p := im.get_pixel(x, y)
			if p.a > 0.0:
				im.set_pixel(x, y, pinta(p, r))
