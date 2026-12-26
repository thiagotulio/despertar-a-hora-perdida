extends SceneTree
const B := "user://capa/"
func _init() -> void:
	var n := 86
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(43, 43)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) - c
			var d := p.length()
			var g := clampf(1.0 - d / 46.0, 0, 1)
			g = floorf(g * 6.0 + (0.5 if (x + y) % 2 == 0 else 0.0)) / 6.0
			var cor := Color("0a1130").lerp(Color("35d6f5"), g)
			if d > 33.0 and d < 38.0: cor = Color("9ff6ff")
			var a := fposmod(p.angle() + TAU / 24.0, TAU / 12.0) - TAU / 24.0
			if d > 25.0 and d < 33.0 and absf(a) * d < 1.6: cor = Color("9ff6ff")
			if d >= 38.0 and d < 40.0: cor = Color("0a1130")
			im.set_pixel(x, y, cor)
	var s := Image.load_from_file(B + "game/assets/ui/capa_seo.png")
	s.convert(Image.FORMAT_RGBA8)
	var r := Rect2i(108, 14, 86, 78)
	# contorno escuro grosso para separar do fundo em tamanho pequeno
	var sil := Image.create(n, n, false, Image.FORMAT_RGBA8)
	sil.blit_rect(s, r, Vector2i(0, 8))
	for y in range(n):
		for x in range(n):
			if sil.get_pixel(x, y).a > 0.5: continue
			for q in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(2,0),Vector2i(-2,0),Vector2i(0,-2)]:
				var w: Vector2i = Vector2i(x, y) + q
				if w.x >= 0 and w.y >= 0 and w.x < n and w.y < n and sil.get_pixelv(w).a > 0.5:
					im.set_pixel(x, y, Color("060a1c")); break
	im.blend_rect(sil, Rect2i(0, 0, n, n), Vector2i.ZERO)
	for y in n:
		for x in n:
			var m := mini(mini(x, n - 1 - x), mini(y, n - 1 - y))
			var k := Vector2(maxf(0, 9 - minf(x, n - 1 - x)), maxf(0, 9 - minf(y, n - 1 - y))).length()
			if k > 9.5: im.set_pixel(x, y, Color(0, 0, 0, 0))
			elif m < 3 or k > 6.5: im.set_pixel(x, y, Color("ffae3d") if y > 43 + (43 - x) * 0.2 else Color("8fe9ff"))
	im.resize(258, 258, Image.INTERPOLATE_NEAREST)
	im = im.get_region(Rect2i(1, 1, 256, 256))
	im.save_png(B + "entrega/icone.png")
	var o := Image.create(700, 260, false, Image.FORMAT_RGBA8); o.fill(Color("808890"))
	o.blend_rect(im, Rect2i(0, 0, 256, 256), Vector2i(0, 2))
	var p := im.duplicate(); p.resize(32, 32, Image.INTERPOLATE_LANCZOS)
	o.blend_rect(p, Rect2i(0, 0, 32, 32), Vector2i(270, 10))
	p.resize(256, 256, Image.INTERPOLATE_NEAREST)
	o.blend_rect(p, Rect2i(0, 0, 256, 256), Vector2i(330, 2))
	o.save_png(B + "tmp/icone_ver.png"); quit()
