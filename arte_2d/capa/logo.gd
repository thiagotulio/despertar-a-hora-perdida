extends SceneTree
## Desenha o logo (letras proprias em poligonos) em pixel art e salva em assets/ui.
const G := {
	"D": [38, [[0,0],[24,0],[37,13],[37,47],[24,60],[0,60]], [[12,11],[19,11],[25,17],[25,43],[19,49],[12,49]]],
	"E": [33, [[0,0],[34,0],[29,11],[12,11],[12,24],[28,24],[24,35],[12,35],[12,49],[34,49],[29,60],[0,60]]],
	"S": [36, [[10,0],[36,0],[31,11],[15,11],[12,14],[12,21],[15,24],[27,24],[36,33],[36,50],[26,60],[0,60],[5,49],[21,49],[24,46],[24,39],[21,36],[9,36],[0,27],[0,10]]],
	"P": [35, [[0,0],[26,0],[36,10],[36,28],[26,38],[12,38],[12,60],[0,60]], [[12,11],[20,11],[24,15],[24,23],[20,27],[12,27]]],
	"R": [37, [[0,0],[26,0],[36,10],[36,26],[29,34],[38,60],[25,60],[17,38],[12,38],[12,60],[0,60]], [[12,11],[20,11],[24,15],[24,23],[20,27],[12,27]]],
	"T": [34, [[0,0],[37,0],[32,11],[25,11],[25,60],[13,60],[13,11],[5,11]]],
	"A": [40, [[14,0],[26,0],[40,60],[27,60],[24.5,49],[15.5,49],[13,60],[0,60]], [[20,15],[23,38],[17,38]]],
	"H": [36, [[0,0],[12,0],[12,24],[24,24],[24,0],[36,0],[36,60],[24,60],[24,35],[12,35],[12,60],[0,60]]],
	"O": [40, [[12,0],[28,0],[40,12],[40,48],[28,60],[12,60],[0,48],[0,12]], [[16,11],[24,11],[28,16],[28,44],[24,49],[16,49],[12,44],[12,16]]],
	"I": [12, [[0,0],[12,0],[12,60],[0,60]]],
	"d": [38, [[0,0],[24,0],[37,13],[37,47],[24,60],[12,60],[0,84]], [[12,11],[19,11],[25,17],[25,43],[19,49],[12,49]]],
	"r": [37, [[0,0],[26,0],[36,10],[36,26],[29,34],[37,54],[62,84],[24,58],[17,38],[12,38],[12,60],[0,60]], [[12,11],[20,11],[24,15],[24,23],[20,27],[12,27]]],
}
const W := 410
const H := 118
var masc := PackedByteArray()  # 0 nada, 1 titulo, 2 subtitulo, 3 enfeite

func _p(a: Array, o: Vector2, e: float, sh: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in a:
		r.append(Vector2(o.x + q[0] * e - (q[1] - 60.0) * e * sh, o.y + q[1] * e))
	return r

func _pinta(gl: Array, o: Vector2, e: float, sh: float, v: int) -> void:
	var fora := _p(gl[1], o, e, sh)
	var furo := _p(gl[2], o, e, sh) if gl.size() > 2 else PackedVector2Array()
	for y in H:
		for x in W:
			var c := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(c, fora) and not (furo.size() > 0 and Geometry2D.is_point_in_polygon(c, furo)):
				masc[y * W + x] = v

func _m(x: int, y: int) -> int:
	return masc[y * W + x] if x >= 0 and y >= 0 and x < W and y < H else 0

func _init() -> void:
	masc.resize(W * H)
	var x := 12.0
	for l in "dESPERTAr":
		if l == "T": x -= 5.0
		_pinta(G[l], Vector2(x, 12), 1.0, 0.1, 1)
		x += G[l][0] + (2.0 if l in "TA" else 5.0)
	print("largura titulo ", x)
	# o corte: tudo abaixo da diagonal anda para a direita e abre uma fresta
	var nova := PackedByteArray(); nova.resize(W * H)
	for y in H:
		for xx in W:
			var corte := 51.0 - xx * 0.055
			if y < corte - 1.0: nova[y * W + xx] = _m(xx, y)
			elif y > corte + 1.0: nova[y * W + xx] = _m(xx - 3, y)
	masc = nova
	# subtitulo
	var tx := 0.0
	var sub := "A HORA PERDIDA"
	var e := 0.35
	for l in sub: tx += 11.0 if l == " " else G[l][0] * e + 5.0
	var sx := (W - tx) / 2.0 - 4.0
	var ini := sx
	for l in sub:
		if l != " ": _pinta(G[l], Vector2(roundf(sx), 84), e, 0.0, 2)
		if l == "O":  # o O e um relogio: ponteiros
			var cx := int(roundf(sx)) + 6
			for k in 4: masc[(94 - k) * W + cx] = 2
			for k in 3: masc[94 * W + cx + k] = 2
		sx += 11.0 if l == " " else G[l][0] * e + 5.0
	for k in 46:  # fios de ponteiro dos dois lados
		var g := 1 if k < 34 else 0
		for j in range(-g, g + 1):
			masc[(94 + j) * W + int(ini) - 9 - k] = 3
			masc[(94 + j) * W + int(sx) + 4 + k] = 3
	for a in range(-4, 5):
		for b in range(-4, 5):
			if absi(a) + absi(b) <= 4:
				masc[(94 + b) * W + int(ini) - 12 + a] = 3
				masc[(94 + b) * W + int(sx) + 7 + a] = 3
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for xx in W:
			var v := _m(xx, y)
			if v == 0:
				var d := 99.0
				for j in range(-4, 5):
					for i in range(-4, 5):
						if _m(xx + i, y + j) > 0: d = minf(d, Vector2(i, j).length())
				var som := 0
				for k in range(1, 5): som = maxi(som, _m(xx - k, y - k))  # sombra solida para baixo
				if d <= 2.3: im.set_pixel(xx, y, Color("060a1c"))
				elif d <= 3.4: im.set_pixel(xx, y, Color("1c5f9e") if som == 0 else Color("060a1c"))
				elif som > 0 or d <= 4.3: im.set_pixel(xx, y, Color("060a1c", 0.75))
				continue
			var c: Color
			var corte := 51.0 - xx * 0.055
			if v == 1:
				var frio := y < corte
				if frio:
					var f := clampf((y - 12.0) / 36.0, 0, 1)
					c = [Color("ffffff"), Color("e4fbff"), Color("b4f1ff"), Color("74dcfb"), Color("3fb7f0")][mini(4, int(f * 5.0 + (0.25 if (xx + y) % 2 == 0 else 0.0)))]
				else:
					var f := clampf((y - corte) / 30.0, 0, 1)
					c = [Color("fff3c4"), Color("ffd878"), Color("ffae3d"), Color("f07c22"), Color("c4501c")][mini(4, int(f * 5.0 + (0.25 if (xx + y) % 2 == 0 else 0.0)))]
				# chanfro
				if _m(xx, y - 1) == 0 or _m(xx - 1, y) == 0: c = Color.WHITE if frio else Color("fffbe6")
				elif _m(xx, y + 1) == 0 or _m(xx + 1, y) == 0: c = Color("1f77c4") if frio else Color("8a2f18")
				elif _m(xx, y + 2) == 0 or _m(xx + 2, y) == 0: c = c.lerp(Color("2a86d4") if frio else Color("a63c18"), 0.6)
			elif v == 2:
				c = Color("ffffff") if y < 95 else Color("ffe9b8")
			else:
				c = Color("ffc765") if y <= 94 else Color("d9822b")
			im.set_pixel(xx, y, c)
	im = im.get_region(im.get_used_rect())
	print("logo ", im.get_size())
	var b := "user://capa/"
	im.save_png(b + "game/assets/ui/capa_logo.png")
	var o := Image.create(im.get_width() * 3, im.get_height() * 3 + 140, false, Image.FORMAT_RGBA8)
	o.fill(Color("25304a"))
	var g := im.duplicate(); g.resize(im.get_width() * 3, im.get_height() * 3, Image.INTERPOLATE_NEAREST)
	o.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i.ZERO)
	o.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(10, im.get_height() * 3 + 5))
	var p := im.duplicate(); p.resize(200, 200 * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
	o.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(500, im.get_height() * 3 + 15))
	o.save_png(b + "tmp/logo_ver.png")
	quit()
