extends SceneTree
## Desenhos grandes para supremas e dialogos: godot --headless -s arte_2d/montar_retratos.gd (rodar na raiz)
func _init() -> void:
	var ids := ["seo", "yoon", "do", "park", "sori", "cheol", "elia", "theo", "nara", "gato"]
	if not OS.get_cmdline_user_args().is_empty():
		ids = Array(OS.get_cmdline_user_args())
	for id in ids:
		var g := Image.load_from_file("arte_2d/referencias/%s.png" % id)
		g.convert(Image.FORMAT_RGBA8)
		if id == "sori":  # apaga a linha de chao que veio no desenho
			for y in range(240, 256):
				var n := 0
				for x in 256:
					n += 1 if g.get_pixel(x, y).a > 0.3 else 0
				if n > 75 or y > 243:
					for x in 256:
						g.set_pixel(x, y, Color(0, 0, 0, 0))
		g = g.get_region(g.get_used_rect())
		g.save_png("game/assets/sprites/arte_%s.png" % id)
		print("RETRATO ", id, " ", g.get_size())
	quit()
