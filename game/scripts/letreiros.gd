class_name Letreiros
extends RefCounted
## Avisos por cima da luta: combo, anuncios, janelas do Sistema, nome do golpe e faixa da suprema.

var m: Jogo
var anuncio_tw: Tween
var golpe_lbl := [null, null]


func _init(jogo: Jogo) -> void:
	m = jogo


func combo_lbl_show(p: int, n: int) -> void:
	if n < 2 or m.combo_lbl.size() < 2:
		return
	m.combo_lbl[p].mostra(n, roundi(m.est[p].neste))
	m.combo_t[p] = 1.2
	m.combo_lbl[p].scale = Vector2(1.25, 1.25)
	m.combo_lbl[p].create_tween().tween_property(m.combo_lbl[p], "scale", Vector2.ONE, 0.12)


## Aviso curto no lugar do contador de golpes.
func _tag(p: int, text: String) -> void:
	if m.combo_lbl.size() < 2:
		return
	m.combo_lbl[p].mostra(0, 0, text)
	m.combo_t[p] = 1.1
	m.combo_lbl[p].scale = Vector2(1.3, 1.3)
	m.combo_lbl[p].create_tween().tween_property(m.combo_lbl[p], "scale", Vector2.ONE, 0.14)


## y e tam: no comeco do round fica acima das cabecas; no fim, embaixo, para nao tapar os rostos.
func announce(text: String, col: Color, y := 374.0, tam := 1.0) -> void:
	if m.announce_lbl == null:
		return
	if anuncio_tw:
		anuncio_tw.kill()
	m.announce_lbl.texto = text
	m.announce_lbl.cor = col
	m.announce_lbl.corte = 0.0
	m.announce_lbl.modulate.a = 1.0
	m.announce_lbl.position.y = y
	m.announce_lbl.scale = Vector2(1.7, 1.7) * tam
	m.announce_lbl.rotation = -0.05
	var tw := m.announce_lbl.create_tween()
	anuncio_tw = tw
	tw.set_ignore_time_scale(true)
	tw.tween_property(m.announce_lbl, "scale", Vector2.ONE * tam, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m.announce_lbl, "corte", 1.0, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.85)
	tw.tween_property(m.announce_lbl, "modulate:a", 0.0, 0.3)


func show_system(title: String, body: String, life := 2.2, col := m.CYAN) -> void:
	if is_instance_valid(m.sys_panel):
		m.sys_panel.queue_free()
	var pc := m.sys_window(m.overlay, title, body, Vector2(550, 168), 500, col)
	m.sys_panel = pc
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(pc, "modulate:a", 1.0, 0.12)
	tw.tween_interval(life)
	tw.tween_property(pc, "modulate:a", 0.0, 0.3)
	tw.tween_callback(pc.queue_free)


## Nome da habilidade, embaixo do retrato de quem usou: o meio da tela fica livre para a luta.
func _nome_golpe(f: Fighter, nome: String) -> void:
	var p := f.pid
	if is_instance_valid(golpe_lbl[p]):
		golpe_lbl[p].queue_free()
	var w := m.font_corte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 64.0
	var x := 20.0 if p == 0 else 1580.0 - w
	var no := Control.new()
	no.position = Vector2(x + (-60.0 if p == 0 else 60.0), 146)
	no.modulate.a = 0.0
	m.overlay.add_child(no)
	golpe_lbl[p] = no
	var s := 18.0 if p == 0 else -18.0
	for q in [[Vector2(0, 5), f.data.color], [Vector2.ZERO, Color(HudLuta.TINTA, 0.95)]]:  # sombra na cor do lutador
		var pg := Polygon2D.new()
		pg.polygon = PackedVector2Array([Vector2(maxf(s, 0.0), 0), Vector2(w + minf(s, 0.0) + maxf(s, 0.0), 0), Vector2(w + minf(-s, 0.0) + maxf(s, 0.0) - 0.0, 46), Vector2(maxf(-s, 0.0), 46)])
		pg.position = q[0]
		pg.color = q[1]
		no.add_child(pg)
	m.lbl(no, nome, 34, Vector2(0, 0), f.data.color.lerp(Color.WHITE, 0.55), HORIZONTAL_ALIGNMENT_CENTER, w, true).add_theme_font_override("font", m.font_corte)
	var tw := no.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(no, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(no, "position:x", x, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(no, "modulate:a", 0.0, 0.25)
	tw.tween_callback(no.queue_free)


func flash(a: float, col := Color.WHITE) -> void:
	m.flash_rect.color = Color(col.r, col.g, col.b, a)
	var tw := m.flash_rect.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(m.flash_rect, "color:a", 0.0, 0.35)


func _show_cutin(f: Fighter, linha := "[ SISTEMA ]  HABILIDADE SUPREMA ATIVADA", nome := "") -> void:
	if is_instance_valid(m.cutin):
		m.cutin.queue_free()
	m.dim_rect.color = Color(0, 0, 0, 0.5)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.overlay.add_child(c)
	m.cutin = c
	var band := ColorRect.new()
	band.color = Color(f.data.color.r * 0.3, f.data.color.g * 0.3, f.data.color.b * 0.3, 0.92)
	band.position = Vector2(-800 - 2400 * f.facing, 560)  # sobra dos lados para telas ultralargas
	band.size = Vector2(3200, 170)
	band.pivot_offset = Vector2(1600, 85)
	band.rotation = -0.045 * f.facing
	c.add_child(band)
	var edge := ColorRect.new()
	edge.color = f.data.color
	edge.position = Vector2(0, 0)
	edge.size = Vector2(3200, 7)
	band.add_child(edge)
	var edge2: ColorRect = edge.duplicate()
	edge2.position = Vector2(0, 163)
	band.add_child(edge2)
	m.lbl(band, linha, 25, Vector2(800, 14), f.data.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.lbl(band, nome if nome != "" else f.data.ult.to_upper(), 98, Vector2(800, 32), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true).add_theme_font_override("font", m.font_corte)
	var tw := band.create_tween()
	tw.tween_property(band, "position:x", -800.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# desenho grande entra pelo lado de quem ativou e continua deslizando devagar
	var art := m._art(c, "gato_forma" if f.data.id == "gato" else f.data.get("art_ult", f.data.id), 4.0, f.facing < 0, f.cor)
	var ax := 60.0 if f.facing > 0 else 1540.0 - art.size.x
	art.position = Vector2(ax - 1100.0 * f.facing, 90)
	c.move_child(art, 0)
	var ta := art.create_tween()
	ta.tween_property(art, "position:x", ax, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ta.tween_property(art, "position:x", ax + 50.0 * f.facing, 1.2)


func _end_ult_cutin() -> void:
	m.dim_rect.color.a = 0.0
	if is_instance_valid(m.cutin):
		var c := m.cutin
		var tw := c.create_tween()
		tw.tween_property(c, "modulate:a", 0.0, 0.2)
		tw.tween_callback(c.queue_free)
