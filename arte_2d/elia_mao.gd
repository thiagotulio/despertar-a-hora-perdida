extends SceneTree
## Troca a mao de tras da Elia em todos os quadros: tira a garra e os riscos soltos, poe a palma aberta e um orbe que flutua.
## Originais guardados em referencias/elia_quadros_antigos e referencias/elia_antiga.png; molde = elia_idle/1.png de la.
## godot --headless -s elia_mao.gd -- <molde idle/1 original> <mao nova> <pasta dos originais> <pasta de saida> <ref original> <ref saida>
const QUADROS := {"idle": [0,1,2,3,4,5,6,7], "walk": [1,2,3,4,5,6,7,8], "light1": [2,6,7,8], "light2": [1,2,3,4,5,6,7], "light3": [1,2,7],
	"heavy": [1,2,3,4,5,6,7], "fwd": [1], "low": [1,2,3,4,5,6,7], "special": [1,2,3,4,5,6,7], "throw": [1,3,8]}
const FIXO := {"elia_low/2.png": Vector2i(-6, 17), "elia_light2/2.png": Vector2i(8, 2)}  # mao coberta: encaixe a olho
var velha := []   # pele da mao antiga [Vector2i, Color]
var punho := []   # manga verde: firma o encaixe
var nova := []


func pele(c: Color) -> bool:
	return c.a > 0.5 and c.r > 0.35 and c.r > c.g + 0.07 and c.g > c.b - 0.02 and c.r - c.b < 0.5 and c.g < 0.8

func verde(c: Color) -> bool:
	return c.a > 0.5 and c.g > c.r + 0.1 and c.b > c.r + 0.05 and c.r < 0.35

func faisca(c: Color) -> bool:
	return c.a > 0.05 and ((c.r > 0.42 and c.g > c.r * 0.74 and c.b > 0.2) or (c.r > 0.72 and c.g > 0.66) or (c.b > 0.7 and c.g > 0.62) or c.a < 0.6 or (c.r > 0.75 and c.g > 0.55 and c.b < 0.6))

func img(p: String) -> Image:
	var i := Image.load_from_file(p); i.convert(Image.FORMAT_RGBA8); return i

func px(g: Image, p: Vector2i) -> Color:
	return g.get_pixelv(p) if Rect2i(Vector2i.ZERO, g.get_size()).has_point(p) else Color(0,0,0,0)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var t := img(a[0]); var v := img(a[1])
	for y in range(110, 134):
		for x in range(72, 94):
			var p := Vector2i(x, y)
			if y < 127 and x < 90 and pele(t.get_pixelv(p)): velha.append([p, t.get_pixelv(p)])
			if x < 92 and verde(t.get_pixelv(p)): punho.append([p, t.get_pixelv(p)])
			if y > 113 and y < 127 and pele(v.get_pixelv(p)): nova.append([p, v.get_pixelv(p)])
	print("pele ", velha.size(), " punho ", punho.size(), " nova ", nova.size())
	for clipe in QUADROS:
		for n in QUADROS[clipe]:
			var nome := "elia_%s/%d.png" % [clipe, n]
			var g := img(a[2] + "/" + nome)
			var d: Vector2i = FIXO[nome] if FIXO.has(nome) else acha(g, nome)
			troca(g, d, n, nome == "elia_low/2.png", clipe == "light2")
			g.save_png(a[3] + "/" + nome)
	var r := img(a[4])
	troca(r, acha(r, "ref"), 1, false)
	r.save_png(a[5])
	quit()

func acha(g: Image, nome: String) -> Vector2i:
	var melhor := 1e9; var d := Vector2i.ZERO
	var pts := velha + punho
	for oy in range(-12, 32):
		for ox in range(-22, 48):
			var e := 0.0
			for q in pts:
				var c := px(g, q[0] + Vector2i(ox, oy))
				e += (absf(c.r - q[1].r) + absf(c.g - q[1].g) + absf(c.b - q[1].b)) if c.a > 0.5 else 1.4
				if e >= melhor: break
			if e < melhor: melhor = e; d = Vector2i(ox, oy)
	print("%s %s %.2f" % [nome, d, melhor / pts.size()])
	return d

func troca(g: Image, d: Vector2i, n: int, escondida: bool, amarelo := false) -> void:
	var tam := g.get_size()
	if not escondida:
		var alvo := {}
		for q in velha:
			for y in range(-2, 3):
				for x in range(-2, 3):
					alvo[q[0] + d + Vector2i(x, y)] = maxi(absi(x), absi(y)) if not alvo.has(q[0] + d + Vector2i(x, y)) else mini(alvo[q[0] + d + Vector2i(x, y)], maxi(absi(x), absi(y)))
		var limite := 126 + d.y  # daqui para baixo e a manga
		for p in alvo:
			var c := px(g, p)
			if c.a == 0.0 or p.y > limite: continue
			if pele(c) or (alvo[p] <= 1 and c.get_luminance() < 0.22 and not verde(c) and c.r < c.b + 0.25 and p.y < limite - 2 and c.r < 0.25):
				g.set_pixelv(p, Color(0, 0, 0, 0))
	# riscos: grupos so de cor clara, perto da mao
	var janela := Rect2i(Vector2i(60, 92) + d, Vector2i(28 if escondida else 41, 34)).intersection(Rect2i(Vector2i.ZERO, tam))
	var visto := {}
	for y in range(janela.position.y, janela.end.y):
		for x in range(janela.position.x, janela.end.x):
			var s := Vector2i(x, y)
			if visto.has(s) or not faisca(g.get_pixelv(s)): continue
			var grupo := [s]; visto[s] = true
			var i := 0; var vizinho := 0
			while i < grupo.size() and grupo.size() < 400:
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						var p: Vector2i = grupo[i] + Vector2i(ox, oy)
						var c := px(g, p)
						if c.a == 0.0 or visto.has(p): continue
						if faisca(c): visto[p] = true; grupo.append(p)
						else: vizinho += 1
				i += 1
			var topo := 999; var fundo := 0; var dir := 0
			for p in grupo:
				topo = mini(topo, p.y); fundo = maxi(fundo, p.y); dir = maxi(dir, p.x)
			if fundo > 125 + d.y or (amarelo and topo > 113 + d.y and dir >= 81 + d.x):  # manga, guarda da espada: ficam
				continue
			if grupo.size() < (230 if vizinho <= grupo.size() * 0.6 else 60):
				for p in grupo: g.set_pixelv(p, Color(0, 0, 0, 0))
	if amarelo:
		for y in range(108, 123):
			for x in range(66, 82):
				var p := Vector2i(x, y) + d
				var c := px(g, p)
				if c.a > 0.0 and c.r > 0.75 and c.g > 0.62 and c.b < c.r - 0.12: g.set_pixelv(p, Color(0, 0, 0, 0))
	# restos escuros de 1 a 6 pixels soltos
	visto.clear()
	for y in range(janela.position.y, janela.end.y):
		for x in range(janela.position.x, janela.end.x):
			var s := Vector2i(x, y)
			if visto.has(s) or g.get_pixelv(s).a == 0.0: continue
			var grupo := [s]; visto[s] = true
			var i := 0
			while i < grupo.size() and grupo.size() < 40:
				for o in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
					var p: Vector2i = grupo[i] + o
					if px(g, p).a > 0.0 and not visto.has(p): visto[p] = true; grupo.append(p)
				i += 1
			if grupo.size() < 14:
				for p in grupo: g.set_pixelv(p, Color(0, 0, 0, 0))
	# mao nova, por tras do que ja existe
	if not escondida:
		var minha := {}
		for q in nova:
			var p: Vector2i = q[0] + d
			if Rect2i(Vector2i.ZERO, tam).has_point(p) and g.get_pixelv(p).a < 0.5:
				g.set_pixelv(p, q[1]); minha[p] = true
		for p in minha:
			for o in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
				if Rect2i(Vector2i.ZERO, tam).has_point(p + o) and g.get_pixelv(p + o).a < 0.1:
					g.set_pixelv(p + o, Color8(34, 14, 18))
	# orbe de gelo e luz
	var c0 := Vector2(82.0 + d.x, 107.5 + d.y + [0.0, 0.0, -1.0, -1.0, -2.0, -1.0, -1.0, 0.0][n % 8])
	for y in range(-6, 7):
		for x in range(-6, 7):
			var p := Vector2i(c0) + Vector2i(x, y)
			if not Rect2i(Vector2i.ZERO, tam).has_point(p) or g.get_pixelv(p).a > 0.1: continue
			var v := Vector2(p) + Vector2(0.5, 0.5) - c0
			var r := v.length(); var luz := (v - Vector2(-1.3, -1.5)).length()
			if r > 5.0: continue
			g.set_pixelv(p, Color8(62, 150, 222) if r > 4.2 else (Color.WHITE if luz < 1.7 else (Color8(214, 246, 255) if luz < 3.2 else Color8(138, 216, 250))))
	for k in 3:  # estilhacos girando em volta
		var ang := n * TAU / 8.0 + k * TAU / 3.0
		var p := Vector2i((c0 + Vector2(cos(ang) * 8.0, sin(ang) * 6.5)).floor())
		for o in ([Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)] if k == 0 else [Vector2i.ZERO]):
			if Rect2i(Vector2i.ZERO, tam).has_point(p + o) and g.get_pixelv(p + o).a < 0.1:
				g.set_pixelv(p + o, Color.WHITE if o == Vector2i.ZERO else Color8(150, 222, 250))
