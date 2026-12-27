extends SceneTree
## Recorta o rosto (40x40) de cada lutador para assets/sprites/rosto_<id>.png. Rode de novo quando um atlas mudar:
## godot --headless --path . -s res://ferramentas/gera_rostos.gd   (e depois --import)


func _initialize() -> void:
	for d in Roster.LIST:
		var im: Image = SpriteBody.textura(d.id).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var c := SpriteBody.centro_rosto(d.id)
		var erro := im.get_region(Rect2i(Vector2i(c) - Vector2i(20, 20), Vector2i(40, 40))).save_png("res://assets/sprites/rosto_%s.png" % d.id)
		print(d.id, " ", error_string(erro))
	quit()
