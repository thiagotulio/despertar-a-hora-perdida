extends SceneTree
## Cartelas animadas do promocional. Gravar com:
## --path game --write-movie X.avi --fixed-fps 60 --resolution 1600x900 -s ../arte_2d/cartelas.gd -- <pasta arte_2d>
## 0-3 frase 1 | 3-6 frase 2 | 6-10 desfile dos 16 | 10-12.5 arenas | 12.5-18.5 logo saindo do branco
const IDS := ["seo", "yoon", "do", "park", "cheol", "elia", "theo", "nara", "gato", "mae", "nano", "rosa", "ryu", "casulo", "dami", "sori"]
var t := 0.0
var root2: Control
var bg: TextureRect
var shade: ColorRect
var white: ColorRect
var big: Label
var small: Label
var row: Control
var arenas: Array = []
var arena_tex := {}
var bold: SystemFont

func _tex(p: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(p))

func _initialize() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	bold = SystemFont.new(); bold.font_names = PackedStringArray(["Segoe UI Black", "Arial Black"]); bold.font_weight = 900
	root2 = Control.new(); root2.size = Vector2(1600, 900); root.add_child(root2)
	for f in DirAccess.get_files_at(dir + "/arenas"):
		if f.ends_with(".png") and not f.begins_with("piso"):
			var n := f.get_basename(); arenas.append(n); arena_tex[n] = _tex(dir + "/arenas/" + f)
	bg = TextureRect.new(); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; bg.size = Vector2(1600, 900); bg.pivot_offset = Vector2(800, 450); root2.add_child(bg)
	shade = _rect(Color.BLACK)
	row = Control.new(); root2.add_child(row)
	var x := 0.0
	for id in IDS:
		var g := Image.load_from_file(dir + "/referencias/" + id + ".png"); g.convert(Image.FORMAT_RGBA8); g = g.get_region(g.get_used_rect())
		var s := Sprite2D.new(); s.texture = ImageTexture.create_from_image(g); s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; s.centered = false
		var k := 520.0 / g.get_height()
		if g.get_width() * k > 560.0: k = 560.0 / g.get_width()
		s.scale = Vector2(k, k); s.position = Vector2(x, 850 - g.get_height() * k); row.add_child(s)
		x += g.get_width() * k * 0.92 + 20.0
	row.set_meta("w", x)
	big = _label(80, 0); small = _label(36, 0)
	white = _rect(Color.WHITE)

func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new(); r.color = c; r.size = Vector2(1600, 900); root2.add_child(r); return r

func _label(s: int, y: float) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", bold); l.add_theme_font_size_override("font_size", s)
	l.size = Vector2(1600, 200); l.position.y = y; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.pivot_offset = Vector2(800, 100)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.35)); l.add_theme_constant_override("outline_size", 14); root2.add_child(l); return l

func _process(d: float) -> bool:
	small.text = ""; row.visible = false; white.color.a = 0.0; big.scale = Vector2.ONE; big.modulate.a = 1.0
	big.add_theme_font_size_override("font_size", 62); big.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	if t < 6.0:
		var u := fmod(t, 3.0)
		bg.texture = arena_tex["rooftop"]; bg.scale = Vector2.ONE * (1.0 + t * 0.02); shade.color.a = 0.62
		big.text = "SEUL PERDEU UMA HORA ESTA NOITE." if t < 3.0 else "VOCÊ FOI O ÚNICO QUE ACORDOU."
		big.position.y = 400; big.modulate.a = smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(2.6, 3.0, u)); big.scale = Vector2.ONE * (1.0 + u * 0.015)
		if t < 0.6: shade.color.a = lerpf(1.0, 0.62, t / 0.6)
	elif t < 10.0:
		var u := t - 6.0
		bg.texture = arena_tex["rooftop"]; shade.color.a = 0.55; row.visible = true
		row.position.x = lerpf(200.0, 1400.0 - float(row.get_meta("w")), u / 4.0)
		big.text = "16 LUTADORES"; big.add_theme_font_size_override("font_size", 120); big.position.y = 70
		big.scale = Vector2.ONE * (1.0 + 0.5 * pow(maxf(0.0, 1.0 - u * 5.0), 2.0)); white.color.a = maxf(0.0, 0.8 - u * 5.0)
	elif t < 12.5:
		var u := t - 10.0
		bg.texture = arena_tex[arenas[int(u / 2.5 * arenas.size()) % arenas.size()]]; bg.scale = Vector2.ONE * 1.02; shade.color.a = 0.15
		big.text = "17 ARENAS"; big.add_theme_font_size_override("font_size", 120); big.position.y = 350
		big.scale = Vector2.ONE * (1.0 + 0.5 * pow(maxf(0.0, 1.0 - u * 5.0), 2.0)); white.color.a = maxf(0.0, 0.8 - u * 5.0)
	else:
		var u := t - 12.5
		bg.texture = arena_tex["rooftop"]; bg.scale = Vector2.ONE * (1.12 - u * 0.015); shade.color.a = 0.35 + 0.65 * smoothstep(5.2, 6.0, u)
		big.text = "DESPERTAR"; big.add_theme_font_size_override("font_size", 190); big.position.y = 270
		big.scale = Vector2.ONE * (1.0 + 0.25 * pow(maxf(0.0, 1.0 - u * 1.4), 2.0)); big.modulate.a = 1.0 - smoothstep(5.2, 6.0, u)
		small.text = "A  HORA  PERDIDA"; small.position.y = 535; small.add_theme_font_size_override("font_size", 56)
		small.add_theme_color_override("font_color", Color(0.35, 0.9, 1.0)); small.modulate.a = smoothstep(1.0, 1.6, u) * big.modulate.a
		white.color.a = 1.0 - smoothstep(0.0, 1.1, u)
	t += 1.0 / 60.0
	return t > 18.55
