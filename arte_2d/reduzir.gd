extends SceneTree
## Reduz quadros 256x224 mantendo o pe em (116,214): -- <escala> <arquivo.png>...
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var k := float(a[0])
	for i in range(1, a.size()):
		var g := Image.load_from_file(a[i])
		g.convert(Image.FORMAT_RGBA8)
		g.fix_alpha_edges()
		var w := roundi(g.get_width() * k)
		var h := roundi(g.get_height() * k)
		g.resize(w, h, Image.INTERPOLATE_LANCZOS)
		for y in h:
			for x in w:  # contorno firme, sem borda transparente
				var c := g.get_pixel(x, y)
				c.a = clampf((c.a - 0.3) * 2.5, 0.0, 1.0)
				g.set_pixel(x, y, c)
		var o := Image.create(256, 224, false, Image.FORMAT_RGBA8)
		o.blit_rect(g, Rect2i(0, 0, w, h), Vector2i(116 - roundi(116 * k), 214 - roundi(214 * k)))
		o.save_png(a[i])
	quit()
