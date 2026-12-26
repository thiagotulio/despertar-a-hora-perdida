extends SceneTree
## Troca o amarelo eletrico por branco-azulado, no lugar: godot --headless -s arte_2d/azular.gd -- <png ou pasta>...
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var fs := []
		if a.ends_with(".png"):
			fs = [a]
		else:
			for f in DirAccess.get_files_at(a):
				if f.ends_with(".png"):
					fs.append(a + "/" + f)
		for f in fs:
			var g := Image.load_from_file(f)
			g.convert(Image.FORMAT_RGBA8)
			for y in g.get_height():
				for x in g.get_width():
					var c := g.get_pixel(x, y)
					if c.a > 0.02 and c.v > 0.3 and (c.h > 0.125 and c.h < 0.235 and c.s > 0.36 or c.h > 0.145 and c.h < 0.235 and c.s > 0.08 and c.v > 0.9):
						var k := clampf(c.get_luminance() * 1.08, 0.0, 1.0)  # claro vira branco; escuro vira azul
						var n := Color(0.10, 0.28, 0.72).lerp(Color(0.45, 0.76, 1.0), clampf(k / 0.62, 0.0, 1.0))
						n = n.lerp(Color(0.86, 0.95, 1.0), clampf((k - 0.62) / 0.3, 0.0, 1.0))
						n.a = c.a
						g.set_pixel(x, y, n)
			g.save_png(f)
	quit()
