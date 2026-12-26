extends SceneTree
## Monta o atlas de um lutador: godot --headless -s arte_2d/montar_atlas.gd -- <id> <pasta_saida>  (rodar na raiz)
## Sintaxe de clipes.json: "origem 1 2 3"; "/" separa preparo, impacto e volta; "|" troca a origem no meio;
## "+45" desce o quadro 45 px; "*" encosta o pixel mais baixo perto do chao (quadros no ar).
const W := 256
const H := 224
const COLS := 8


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var id := a[0]
	var base := "arte_2d/"
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + "clipes.json"))
	var clips: Dictionary = cfg.comum.duplicate()
	clips.merge(cfg[id] if cfg.has(id) else JSON.parse_string(FileAccess.get_file_as_string(base + "clipes/%s.json" % id)), true)
	var keys := {}
	var cells: Array = []
	var out := {}
	clips.erase("torso")
	for c in clips:
		var phases := []
		var src := ""
		var lift: bool = c in ["jump", "fall"]
		for part in str(clips[c]).split("/"):
			var idx := []
			for tk in part.split(" ", false):
				if tk == "|":
					continue
				if not tk[0].is_valid_int():
					src = tk
					continue
				var key := "%s %s %s" % [src, tk, lift]
				if not keys.has(key):
					keys[key] = cells.size()
					var n := tk.split("+")[0].replace("*", "")
					var g := Image.load_from_file("%squadros/%s_%s/%s.png" % [base, id, src, n])
					g.convert(Image.FORMAT_RGBA8)
					_clean(g)
					var dy := int(tk.split("+")[1]) if "+" in tk else 0
					if lift or "*" in tk:
						dy = 206 - g.get_used_rect().end.y
					cells.append(_shift(g, dy))
				idx.append(keys[key])
			phases.append(idx)
		out[c] = phases
	var rows := int(ceil(cells.size() / float(COLS)))
	var at := Image.create(W * COLS, H * rows, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		at.blit_rect(cells[i], Rect2i(0, 0, W, H), Vector2i(i % COLS * W, i / COLS * H))
	at.save_png("%s/%s.png" % [a[1], id])
	var f := FileAccess.open("%s/%s.json" % [a[1], id], FileAccess.WRITE)
	f.store_string(JSON.stringify({"cols": COLS, "rows": rows, "clips": out}))
	f.close()
	print("ATLAS ", id, " ", cells.size(), " quadros")
	quit()


func _shift(g: Image, dy: int) -> Image:
	var o := Image.create(W, H, false, Image.FORMAT_RGBA8)
	o.blit_rect(g, Rect2i(0, 0, W, H), Vector2i(0, dy))
	return o


## Apaga ciscos soltos (menos de 14 px), a linha de chao desenhada e os pixels da borda da celula.
func _clean(g: Image) -> void:
	var d := g.get_data()
	var seen := PackedByteArray()
	seen.resize(W * H)
	for i in W * H:
		var x := i % W
		if x == 0 or x == W - 1 or i < W or i >= W * (H - 1):
			d[i * 4 + 3] = 0
	for i in W * H:
		if seen[i] or d[i * 4 + 3] < 40:
			continue
		var st := PackedInt32Array([i])
		seen[i] = 1
		var k := 0
		while k < st.size():
			var p := st[k]
			k += 1
			for q in [p - 1, p + 1, p - W, p + W, p - W - 1, p - W + 1, p + W - 1, p + W + 1]:
				if q >= 0 and q < W * H and not seen[q] and d[q * 4 + 3] >= 40:
					seen[q] = 1
					st.append(q)
		if st.size() < 14:
			for p in st:
				d[p * 4 + 3] = 0
	g.set_data(W, H, false, Image.FORMAT_RGBA8, d)
