extends SceneTree
## Quadro inicial 1920x1080 para gerar video: arena ao fundo e o lutador grande, em pixels nitidos.
## -- <referencia.png> <arena.png> <saida.png>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var bg := Image.load_from_file(a[1]); bg.convert(Image.FORMAT_RGBA8)
	var w := roundi(bg.get_height() * 16.0 / 9.0)
	bg = bg.get_region(Rect2i((bg.get_width() - w) / 2, 0, w, bg.get_height()))
	bg.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	var g := Image.load_from_file(a[0]); g.convert(Image.FORMAT_RGBA8); g = g.get_region(g.get_used_rect())
	var k := maxi(1, 860 / g.get_height())
	g.resize(g.get_width() * k, g.get_height() * k, Image.INTERPOLATE_NEAREST)
	bg.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(960 - g.get_width() / 2, 1040 - g.get_height()))
	bg.convert(Image.FORMAT_RGB8); bg.save_png(a[2]); quit()
