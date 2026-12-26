extends SceneTree
## Gera as capas. Uso: --path game --script gera.gd
const B := "user://capa/entrega/"
func _initialize() -> void: _roda()
func _roda() -> void:
	for d in [["horizontal", Vector2i(1920, 1080)], ["vertical", Vector2i(1000, 1500)], ["quadrada", Vector2i(1080, 1080)]]:
		var v := SubViewport.new()
		v.size = d[1]
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		var c = load("res://scripts/telas/capa_cena.gd").new(d[0])
		c.set_anchors_preset(Control.PRESET_TOP_LEFT)
		c.size = Vector2(d[1])
		v.add_child(c)
		for i in 3: await process_frame
		c.t = 0.0
		c.badalada = 9.0
		c.f = c.f
		c.quadro(0.0)
		if c.logo: c._cor(c.logo, "brilho", -1.0)
		for i in 3: await process_frame
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_png(B + "capa_%s.png" % d[0])
		print("ok ", d[0], im.get_size())
		v.queue_free()
	quit()
