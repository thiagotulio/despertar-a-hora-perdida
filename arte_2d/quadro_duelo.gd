extends SceneTree
## Quadro inicial 1920x1080 com dois lutadores frente a frente.
## -- <esquerda.png> <direita.png> <arena.png> <saida.png>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var bg := Image.load_from_file(a[2]); bg.convert(Image.FORMAT_RGBA8)
	var w := roundi(bg.get_height() * 16.0 / 9.0)
	bg = bg.get_region(Rect2i((bg.get_width() - w) / 2, 0, w, bg.get_height()))
	bg.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	for i in 2:
		var g := Image.load_from_file(a[i]); g.convert(Image.FORMAT_RGBA8); g = g.get_region(g.get_used_rect())
		if i == 1: g.flip_x()
		var k := maxi(1, 760 / g.get_height())
		g.resize(g.get_width() * k, g.get_height() * k, Image.INTERPOLATE_NEAREST)
		bg.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i([500, 1420][i] - g.get_width() / 2, 1050 - g.get_height()))
	bg.convert(Image.FORMAT_RGB8); bg.save_png(a[3]); quit()
