extends SceneTree
## Mede, em cada quadro do atlas, o corpo (onde se apanha) e o contorno do golpe (onde se bate).
## Grava game/assets/sprites/<id>_caixas.json. Uso (na raiz): godot --headless -s arte_2d/medir_acerto.gd [-- --ver pasta]
## Unidades: pixels a partir do pe do lutador; x para a frente, y para cima.
const W := 256
const H := 224
const FX := 116
const FY := 214
const ROW := 8      # altura de cada faixa do contorno
const TORSOS := {"gato": 66}  # largura da coluna do corpo; os outros usam 34


func _init() -> void:
	var see := ""
	var a := OS.get_cmdline_user_args()
	if a.size() > 1 and a[0] == "--ver":
		see = a[1]
	var only := ""
	for i in a.size():
		if a[i] == "--so" and i + 1 < a.size():
			only = a[i + 1]
	for f in DirAccess.get_files_at("game/assets/sprites"):
		if not f.ends_with(".json") or "_caixas" in f:
			continue
		if only == "" or f.get_basename() == only:
			_measure(f.get_basename(), see)
	quit()


func _measure(id: String, see: String) -> void:
	var torso: int = TORSOS.get(id, 34)
	var own := "arte_2d/clipes/%s.json" % id
	if FileAccess.file_exists(own):  # lutador em arquivo proprio: "torso" opcional
		torso = int(JSON.parse_string(FileAccess.get_file_as_string(own)).get("torso", 34))
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("game/assets/sprites/%s.json" % id))
	var at := Image.load_from_file("game/assets/sprites/%s.png" % id)
	at.convert(Image.FORMAT_RGBA8)
	var d := at.get_data()
	var tw := at.get_width()
	var cols := int(info.cols)
	var cells := []
	var n := cols * int(info.rows)
	var lying := {}  # quadros em que o corpo esta deitado ou caindo: vale o contorno inteiro
	for k in ["fall", "down"]:
		for p in info.clips[k]:
			for i in p:
				lying[int(i)] = true
	var flying := {}
	for k in ["air", "airh", "jump", "back"]:
		for p in info.clips.get(k, []):
			for i in p:
				flying[int(i)] = true
	for c in n:
		var ox := c % cols * W
		var oy := c / cols * H
		# corpo: a coluna de torso px com mais tinta perto do pe; topo e base ignoram armas finas
		var ink := PackedInt32Array()
		ink.resize(W)
		for x in W:
			for y in H:
				if d[((oy + y) * tw + ox + x) * 4 + 3] > 100:
					ink[x] += 1
		var best := 0
		var bx := FX - torso / 2
		for x in range(FX - 42, FX + 24):
			var s := 0
			for k in torso:
				s += ink[x + k]
			if s > best:
				best = s
				bx = x
		var top := H
		var bot := 0
		for y in H:
			var s := 0
			for x in range(bx, bx + torso):
				if d[((oy + y) * tw + ox + x) * 4 + 3] > 100:
					s += 1
			if s >= 11:
				top = mini(top, y)
				bot = maxi(bot, y)
		if lying.has(c):
			var l := W
			var r := 0
			top = H
			bot = 0
			for x in W:
				if ink[x] >= 9:
					l = mini(l, x)
					r = maxi(r, x)
			for y in H:
				var s := 0
				for x in range(l, r + 1):
					if d[((oy + y) * tw + ox + x) * 4 + 3] > 100:
						s += 1
				if s >= 9:
					top = mini(top, y)
					bot = maxi(bot, y)
			cells.append({"b": [l - FX, FY - bot, r - FX, FY - top], "g": []})
			continue
		if not flying.has(c):
			bot = FY - 1  # pernas abertas: o corpo vai ate o chao
		top = maxi(top, bot - 122)  # rastros e armas erguidas nao sao corpo
		if best == 0:
			cells.append({"b": [-17, 0, 17, 120], "g": []})
			continue
		# golpe: em cada faixa, da frente do corpo ate o ultimo pixel cheio
		var g := []
		for r in range(0, H, ROW):
			var hi := -1
			var lo := W
			for x in range(0, W):
				var s := 0
				for y in range(r, r + ROW):
					if d[((oy + y) * tw + ox + x) * 4 + 3] > 100:
						s += 1
				if s >= 2:
					hi = maxi(hi, x)
					lo = mini(lo, x)
			if hi >= 0:
				g.append([FY - r - ROW, lo - FX, hi - FX])
		cells.append({"b": [bx - FX, FY - bot, bx + torso - FX, FY - top], "g": g})
	var f := FileAccess.open("game/assets/sprites/%s_caixas.json" % id, FileAccess.WRITE)
	f.store_string(JSON.stringify(cells))
	f.close()
	print("CAIXAS ", id, " ", n)
	if see != "":
		var ph := []
		for m in ["light1", "light2", "light3", "heavy", "air", "special", "ult", "fwd", "low", "special2"]:
			if info.clips.has(m):
				for p in info.clips[m].size():
					for i in info.clips[m][p]:
						ph.append([int(i), p])
		var o := Image.create(12 * W / 2, ceili(ph.size() / 12.0) * H / 2, false, Image.FORMAT_RGBA8)
		o.fill(Color(0.16, 0.17, 0.2))
		for k in ph.size():
			var c: int = ph[k][0]
			var im := at.get_region(Rect2i(c % cols * W, c / cols * H, W, H))
			var b: Array = cells[c].b
			var base := Image.create(W, H, false, Image.FORMAT_RGBA8)
			base.fill(Color(0.35, 0.16, 0.16) if ph[k][1] == 1 else Color(0.16, 0.17, 0.2))
			base.blend_rect(im, Rect2i(0, 0, W, H), Vector2i.ZERO)
			for x in range(b[0] + FX, b[2] + FX):
				for y in [FY - b[1], FY - b[3]]:
					base.set_pixel(clampi(x, 0, W - 1), clampi(y, 0, H - 1), Color.CYAN)
			for y in range(FY - b[3], FY - b[1]):
				base.set_pixel(clampi(b[0] + FX, 0, W - 1), clampi(y, 0, H - 1), Color.CYAN)
				base.set_pixel(clampi(b[2] + FX, 0, W - 1), clampi(y, 0, H - 1), Color.CYAN)
			base.resize(W / 2, H / 2, Image.INTERPOLATE_BILINEAR)
			o.blit_rect(base, Rect2i(0, 0, W / 2, H / 2), Vector2i(k % 12 * W / 2, k / 12 * H / 2))
		o.save_png(see.path_join("caixas_%s.png" % id))
