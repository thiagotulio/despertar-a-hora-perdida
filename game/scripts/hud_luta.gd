class_name HudLuta
extends Control
## HUD da luta, no estilo das janelas do SISTEMA dos manhwas: tudo inclinado e cortado a lamina.
## Desenha retrato, vida, mana, rounds e relogio dos dois lados. O main chama tick(delta).

const TINTA := Color(0.012, 0.02, 0.055)
const OURO := Color(1.0, 0.82, 0.3)
const SANGUE := Color(1.0, 0.22, 0.2)
const VX := 146.0       # comeco e fim da barra de vida (lado esquerdo; o direito e espelhado)
const VF := 716.0

var m: Jogo
var nomes := ["", ""]
var rastro := [1.0, 1.0]
var visto := [1.0, 1.0]
var espera := [0.0, 0.0]   # o rastro segura um instante antes de cair
var tranco := [0.0, 0.0]   # retrato treme quando apanha
var rosto := [null, null]
var icone := [null, null]  # botoes do Despertar, para quem joga


func prepara(jogo: Node) -> void:
	m = jogo
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for p in 2:
		var f: Fighter = m.fighters[p]
		rosto[p] = SpriteBody.portrait(f.data.id, f.cor)
		nomes[p] = ("P%d" % (p + 1)) if f.controller == null else ("BONECO" if f.dummy else "CPU")
		rastro[p] = f.hp / f.max_hp
		visto[p] = rastro[p]
		if f.controller == null and not f.dummy:
			icone[p] = m.ctl.icone(self, "desperta", Vector2.ZERO, 32.0, p)
			icone[p].visible = false


func tick(delta: float) -> void:
	for p in 2:
		var f: Fighter = m.fighters[p]
		var r := clampf(f.hp / f.max_hp, 0.0, 1.0)
		if r < visto[p] - 0.001:
			espera[p] = 0.35
			tranco[p] = minf(1.0, tranco[p] + 0.35 + (visto[p] - r) * 4.0)
		visto[p] = r
		espera[p] = maxf(0.0, espera[p] - delta)
		tranco[p] = move_toward(tranco[p], 0.0, delta * 3.5)
		if rastro[p] < r:
			rastro[p] = r
		elif espera[p] <= 0.0:
			rastro[p] = move_toward(rastro[p], r, delta * 0.55)
	queue_redraw()


## Ponto do lado esquerdo levado para o lado do jogador p.
func _x(p: int, x: float) -> float:
	return x if p == 0 else 1600.0 - x


## Telas mais altas que 16:9 (16:10): a barra de mana desce junto com a borda, sem cobrir os pes dos lutadores.
func _desce() -> float:
	return maxf(0.0, get_viewport_rect().size.y - 900.0)


func _fita(p: int, xa: float, xb: float, y: float, h: float, incl := 0.42) -> PackedVector2Array:
	var s := h * incl
	return PackedVector2Array([Vector2(_x(p, xa + s), y), Vector2(_x(p, xb + s), y), Vector2(_x(p, xb), y + h), Vector2(_x(p, xa), y + h)])


func _contorno(pts: PackedVector2Array, cor: Color, w := 2.0) -> void:
	var q := pts.duplicate()
	q.append(q[0])
	draw_polyline(q, cor, w, true)


func _txt(p: int, x: float, y: float, t: String, tam: int, cor: Color, fonte: Font = null, borda := 6, fim := false) -> float:
	var fo: Font = fonte if fonte else m.font_bold
	var w := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var px := _x(p, x)
	if (p == 1) != fim:
		px -= w
	draw_string_outline(fo, Vector2(px, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, borda, Color(TINTA, 0.95))
	draw_string(fo, Vector2(px, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	return w


func _draw() -> void:
	if m == null or m.fighters.size() < 2:
		return
	for p in 2:
		var f: Fighter = m.fighters[p]
		_vida(p, f)
		_retrato(p, f)
		_guarda(p, f)
		_mana(p, f)
		_desperta(p, f)
	_relogio()


func _vida(p: int, f: Fighter) -> void:
	var cor: Color = f.data.color
	var r := clampf(f.hp / f.max_hp, 0.0, 1.0)
	var perigo := r <= 0.3 and r > 0.0
	var pulso: float = 0.5 + 0.5 * sin(m.clock * 9.0)
	var L := VF - VX
	draw_colored_polygon(_fita(p, VX - 40, VF + 10, 44, 42), Color(TINTA, 0.92))
	_contorno(_fita(p, VX - 40, VF + 10, 44, 42), Color(SANGUE.lerp(OURO, pulso), 1.0) if perigo else Color(cor.lerp(Color.WHITE, 0.25), 0.9), 2.0)
	draw_colored_polygon(_fita(p, VX, VF, 51, 28), Color(0.16, 0.05, 0.09, 0.95))
	if rastro[p] > r + 0.002:
		draw_colored_polygon(_fita(p, VX + L * r, VX + L * rastro[p], 51, 28), Color(1.0, 0.93, 0.85) if espera[p] > 0.0 else Color(0.95, 0.2, 0.22))
	if r > 0.004:
		var base := Color.from_hsv(cor.h, clampf(cor.s * 1.35, 0.62, 0.9), 1.0)  # viva mesmo nos lutadores de cor palida
		if perigo:
			base = SANGUE.lerp(OURO, pulso * 0.7)
		var a := base.darkened(0.45)
		var b := base.lerp(Color.WHITE, 0.12)
		draw_polygon(_fita(p, VX, VX + L * r, 51, 28), PackedColorArray([a.lerp(b, 0.35), b.lightened(0.2), b, a]))
		draw_colored_polygon(_fita(p, VX + 10, maxf(VX + 11, VX + L * r + 10), 53, 6), Color(1, 1, 1, 0.3))
		if r < 0.995:  # fio de luz onde a vida acaba
			draw_colored_polygon(_fita(p, VX + L * r - 4, VX + L * r, 51, 28), Color(1, 1, 1, 0.9))
	for k in range(1, 4):
		draw_colored_polygon(_fita(p, VX + L * k / 4.0 - 1.5, VX + L * k / 4.0 + 1.5, 51, 28), Color(TINTA, 0.55))
	# nome em cima; classe, numero de vida e rounds embaixo
	var w := _txt(p, VX + 4, 36, f.data.name, 34, Color.WHITE, null, 9)
	var q: String = nomes[p]
	var qw: float = m.font_bold.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_colored_polygon(_fita(p, VX + w + 18, VX + w + 34 + qw, 15, 23), cor.lerp(Color.WHITE, 0.15))
	_txt(p, VX + w + 31, 33, q, 19, TINTA, null, 0)
	draw_colored_polygon(_fita(p, VX - 40, VX + 350, 90, 25), Color(TINTA, 0.82))
	_txt(p, VX + 6, 109, f.data.rank, 19, cor.lerp(Color.WHITE, 0.6), null, 0)
	_txt(p, VX + 338, 109, "HP %d" % ceili(f.hp), 19, SANGUE.lerp(Color.WHITE, 0.35) if perigo else Color(0.75, 0.86, 0.98), null, 0, true)
	if m.casa.vida(p) < 100:  # vantagem: so quando nao e a vida inteira
		_txt(p, VX + 6, 134, "VIDA %d%%" % m.casa.vida(p), 17, OURO, null, 5)
	for k in m.alvo():
		var c := Vector2(_x(p, VF - 18 - k * (28 if m.alvo() > 2 else 36)), 104)
		var on: bool = f.rounds_won > k
		var lo := func(t: float) -> PackedVector2Array: return PackedVector2Array([c + Vector2(0, -t), c + Vector2(t, 0), c + Vector2(0, t), c + Vector2(-t, 0)])
		draw_colored_polygon(lo.call(14.0), Color(TINTA, 0.95))
		_contorno(lo.call(14.0), OURO if on else Color(0.6, 0.7, 0.85, 0.7))
		if on:
			draw_colored_polygon(lo.call(9.0), OURO)


## Defesa que resta, so enquanto esta gasta.
func _guarda(p: int, f: Fighter) -> void:
	if f.guarda <= 0.5:
		return
	var fim := VX + (460.0 if m.alvo() > 2 else 496.0)  # com 3 marcas de round, a faixa encurta
	var r := clampf(1.0 - f.guarda / Fighter.GUARDA_MAX, 0.0, 1.0)
	var pulso: float = 0.5 + 0.5 * sin(m.clock * 16.0)
	var cor := SANGUE.lerp(OURO, pulso) if r < 0.4 else Color(0.55, 0.85, 1.0)
	var some := clampf(f.guarda / 12.0, 0.0, 1.0)
	draw_colored_polygon(_fita(p, VX + 356, fim, 90, 25), Color(TINTA, 0.82 * some))
	_txt(p, VX + 368, 104, "DEFESA", 14, Color(cor.lerp(Color.WHITE, 0.4), some), null, 0)
	draw_colored_polygon(_fita(p, VX + 364, fim - 8, 107, 5), Color(0.1, 0.17, 0.32, some))
	if r > 0.02:
		draw_colored_polygon(_fita(p, VX + 364, VX + 364 + (fim - VX - 372) * r, 107, 5), Color(cor, some))


func _retrato(p: int, f: Fighter) -> void:
	var cor: Color = f.data.color
	var j: Vector2 = Vector2(sin(m.clock * 71.0), cos(m.clock * 57.0)) * 7.0 * tranco[p]
	var o: Vector2 = Vector2(24, 16) + j
	var quadro := func(e: float) -> PackedVector2Array:  # dois cantos cortados
		var a: Vector2 = o - Vector2(e, e)
		var b: Vector2 = o + Vector2(108 + e, 108 + e)
		var pts := PackedVector2Array([Vector2(a.x + 24, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - 24), Vector2(b.x - 24, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + 24)])
		for i in 6:
			pts[i].x = _x(p, pts[i].x)
		return pts
	draw_colored_polygon(quadro.call(8.0), Color(TINTA, 0.95))
	draw_colored_polygon(quadro.call(0.0), Color(cor.darkened(0.72), 1.0))
	var pts: PackedVector2Array = quadro.call(0.0)
	var uv := PackedVector2Array()
	for q in pts:
		uv.append(Vector2((_x(p, q.x) - o.x) / 108.0, (q.y - o.y) / 108.0))
	var tom := Color.WHITE.lerp(Color(1.0, 0.45, 0.42), tranco[p])
	if f.hp <= 0.0:
		tom = Color(0.42, 0.42, 0.5)
	draw_polygon(pts, PackedColorArray([tom]), uv, rosto[p])
	if f.desperto_t > 0.0 and f.hp > 0.0:
		cor = OURO
	_contorno(quadro.call(4.0), Color(cor, 0.25), 9.0)
	_contorno(quadro.call(4.0), cor.lerp(Color.WHITE, 0.25).lerp(SANGUE, tranco[p]), 3.0)


func _mana(p: int, f: Fighter) -> void:
	var cheia := f.meter >= 100.0
	var pulso: float = 0.5 + 0.5 * sin(m.clock * 10.0)
	var y := 838.0 + _desce()
	draw_colored_polygon(_fita(p, 30, 506, y - 8, 38), Color(TINTA, 0.88))
	_contorno(_fita(p, 30, 506, y - 8, 38), OURO.lerp(Color.WHITE, pulso * 0.5) if cheia else Color(0.4, 0.72, 1.0, 0.75))
	for k in 4:
		var a := 96.0 + k * 101.0
		var fr := clampf(f.meter / 25.0 - k, 0.0, 1.0)
		draw_colored_polygon(_fita(p, a, a + 95, y, 22), Color(0.1, 0.17, 0.32, 0.95))
		if fr > 0.02:
			var c := Color(0.24, 0.62, 1.0) if fr >= 1.0 else Color(0.2, 0.4, 0.78)
			if cheia:
				c = OURO.lerp(Color.WHITE, 0.45 * (0.5 + 0.5 * sin(m.clock * 10.0 - k * 1.1)))
			draw_polygon(_fita(p, a, a + 95 * fr, y, 22), PackedColorArray([c.lightened(0.35), c.lightened(0.35), c, c.darkened(0.25)]))
	_txt(p, 50, y + 20, "MP", 25, OURO if cheia else Color(0.62, 0.86, 1.0), null, 0)
	if cheia:
		_txt(p, 98, y - 16, "SUPREMA PRONTA", 27, OURO.lerp(Color.WHITE, pulso * 0.6), m.font_corte, 9)


## Embaixo, em cima da mana: o convite para despertar ou o tempo que resta desperto.
func _desperta(p: int, f: Fighter) -> void:
	var y := 758.0 + _desce()
	var pulso: float = 0.5 + 0.5 * sin(m.clock * 8.0)
	var ic: ControleIcone = icone[p]
	var convida: bool = ic != null and m.round_state == "fight" and not m.training() and f.pode_despertar()
	if ic:
		ic.visible = convida
	var cor: Color = f.data.color.lerp(Color.WHITE, 0.3)
	if f.desperto_t > 0.0 and f.hp > 0.0:
		draw_colored_polygon(_fita(p, 30, 420, y, 38), Color(TINTA, 0.9))
		draw_colored_polygon(_fita(p, 36, 36 + 378 * f.desperto_t / Fighter.DESPERTO, y + 28, 7), OURO)
		_contorno(_fita(p, 30, 420, y, 38), cor.lerp(OURO, pulso))
		_txt(p, 56, y + 25, "DESPERTO", 27, OURO.lerp(Color.WHITE, pulso * 0.5), m.font_corte, 6)
	elif convida:
		var w: float = m.font_corte.get_string_size("DESPERTAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var fim := 56 + w + 22 + ic.size.x + 18
		draw_colored_polygon(_fita(p, 30, fim, y - 4, 46), Color(cor.darkened(0.75).lerp(cor.darkened(0.45), pulso), 0.95))
		_contorno(_fita(p, 30, fim, y - 4, 46), cor.lerp(Color.WHITE, pulso), 3.0)
		_txt(p, 56, y + 30, "DESPERTAR", 30, Color.WHITE, m.font_corte, 8)
		var x := 56 + w + 22
		ic.position = Vector2(x if p == 0 else 1600.0 - x - ic.size.x, y + 3)


func _relogio() -> void:
	var c := Vector2(800, 64)
	var infinito: bool = m.training() or m.casa.sem_limite()
	var resta := 1.0 if infinito else clampf(m.timer / (m.fenda.limite() if m.fenda else m.contrato.limite() if m.contrato else m.historia.limite() if m.game_mode == Modo.HISTORIA else m.casa.tempo()), 0.0, 1.0)
	var aperto: bool = not infinito and m.timer <= 10.0
	var cor: Color = SANGUE.lerp(OURO, 0.5 + 0.5 * sin(m.clock * 9.0)) if aperto else m.CYAN
	var hexa := func(r: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for i in 6:
			q.append(c + Vector2(cos(i * TAU / 6.0) * r * 1.12, sin(i * TAU / 6.0) * r))
		return q
	draw_colored_polygon(hexa.call(63.0), Color(TINTA, 0.94))
	_contorno(hexa.call(63.0), Color(cor, 0.2), 9.0)
	_contorno(hexa.call(63.0), cor, 2.5)
	for i in 12:  # as doze horas: apagam conforme o round passa
		var a := -PI / 2.0 + i * TAU / 12.0
		var d := Vector2(cos(a) * 1.05, sin(a))
		draw_line(c + d * 43.0, c + d * 50.0, cor if float(i) / 12.0 < resta else Color(cor, 0.18), 3.0, true)
	var t := "∞" if infinito else str(ceili(m.timer))
	var tam := 54
	var w: float = m.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(m.font_bold, c + Vector2(-w * 0.5, 19), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor if aperto else Color.WHITE)


# ------------------------------------------------------------------ pecas

## Contador de golpes: numero enorme rasgado sobre um traco de tinta. texto troca o numero por um aviso curto.
class Combo extends Control:
	var m: Jogo
	var p := 0
	var cor := Color.WHITE
	var n := 0
	var dano := 0
	var texto := ""

	func mostra(golpes: int, d: int, aviso := "") -> void:
		n = golpes
		dano = d
		texto = aviso
		queue_redraw()

	func _escreve(t: String, tam: int, x: float, y: float, c: Color, borda: int) -> float:
		var fo: Font = m.font_corte
		var w := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var px := x if p == 0 else size.x - x - w
		draw_string_outline(fo, Vector2(px, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, borda, HudLuta.TINTA)
		draw_string(fo, Vector2(px, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)
		return w

	func _risco(y: float, h: float, w: float) -> void:
		var b := -70.0 - maxf(0.0, (get_viewport_rect().size.x - 1600.0) * 0.5)  # ultralarga: o traco ainda nasce na borda da tela
		var pts := PackedVector2Array([Vector2(b, y + h * 0.35), Vector2(w * 0.5, y), Vector2(w + 90, y - h * 0.12), Vector2(w * 0.86, y + h * 0.4), Vector2(w + 30, y + h * 0.62), Vector2(w * 0.4, y + h), Vector2(b, y + h * 1.08)])
		if p == 1:
			for i in pts.size():
				pts[i].x = size.x - pts[i].x
		draw_colored_polygon(pts, Color(HudLuta.TINTA, 0.72))

	func _draw() -> void:
		var fo: Font = m.font_corte
		if texto != "":
			var tw := fo.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
			_risco(30, 74, tw)
			_escreve(texto, 50, 0, 84, cor.lerp(Color.WHITE, 0.35), 12)
			return
		if n < 2:
			return
		var quente := clampf((n - 4) / 8.0, 0.0, 1.0)
		var c := Color.WHITE.lerp(HudLuta.OURO, quente)
		var tam := 104 + mini(n, 14) * 3
		var nw := fo.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		_risco(14, 126, nw + 170)
		if p == 0:
			_escreve(str(n), tam, 0, 112, c, 18)
			_escreve("GOLPES", 42, nw + 14, 82, cor.lerp(Color.WHITE, 0.3), 10)
			_escreve("%d de dano" % dano, 27, nw + 14, 112, Color(0.92, 0.95, 1.0), 8)
		else:
			_escreve("GOLPES", 42, 0, 82, cor.lerp(Color.WHITE, 0.3), 10)
			_escreve("%d de dano" % dano, 27, 0, 112, Color(0.92, 0.95, 1.0), 8)
			var gw := maxf(fo.get_string_size("GOLPES", HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x, fo.get_string_size("%d de dano" % dano, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x)
			_escreve(str(n), tam, gw + 14, 112, c, 18)


## Letreiro de impacto (ROUND 1, LUTE!, K.O.): letra gigante com contorno branco sobre um corte de tinta.
class Impacto extends Control:
	var m: Jogo
	var texto := ""
	var cor := Color.WHITE
	var corte := 0.0:  # 0 a 1, o rasgo de tinta abrindo
		set(v):
			corte = v
			queue_redraw()

	func _draw() -> void:
		if texto == "":
			return
		var fo: Font = m.font_corte
		var tam := 164
		var w := fo.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		if w > 1240.0:
			tam = int(tam * 1240.0 / w)
			w = fo.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var h := tam * 0.5
		var L := (w * 0.5 + 330.0) * corte
		var sobe := L * 0.075
		var tinta := PackedVector2Array([Vector2(-L, sobe + 10), Vector2(-L * 0.72, sobe * 0.72 - h * 0.5), Vector2(-L * 0.1, -h * 0.84), Vector2(L * 0.78, -sobe * 0.78 - h * 0.74), Vector2(L, -sobe - h * 0.42), Vector2(L * 0.87, -sobe * 0.87 - h * 0.08), Vector2(L * 0.96, -sobe * 0.96 + h * 0.16), Vector2(L * 0.55, -sobe * 0.55 + h * 0.66), Vector2(-L * 0.15, h * 0.84), Vector2(-L * 0.8, sobe * 0.8 + h * 0.66), Vector2(-L * 0.7, sobe * 0.7 + h * 0.3)])
		var luz := PackedVector2Array()
		for q in tinta:
			luz.append(q * Vector2(1.03, 1.0) + Vector2(0, signf(q.y) * 7.0))
		draw_colored_polygon(luz, Color(cor, 0.85))
		draw_colored_polygon(tinta, Color(HudLuta.TINTA, 0.95))
		for i in 9:  # riscos de velocidade nas pontas
			var lado := -1.0 if i % 2 == 0 else 1.0
			var y := (i - 4) * h * 0.27
			var x := lado * L * (0.8 + 0.07 * ((i * 5) % 4))
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - 3), Vector2(x + lado * (150 + (i * 37) % 120), y - lado * 14.0), Vector2(x, y + 3)]), Color(cor.lerp(Color.WHITE, 0.4), 0.8 * corte))
		var o := Vector2(-w * 0.5, tam * 0.35)
		draw_string_outline(fo, o + Vector2(7, 8), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 30, Color(HudLuta.TINTA, 1.0))
		draw_string_outline(fo, o, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 18, Color.WHITE)
		draw_string_outline(fo, o, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, HudLuta.TINTA)
		var c := cor if cor.get_luminance() < 0.93 else Color(0.55, 0.92, 1.0)
		draw_string(fo, o, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)


## Moldura das janelas do SISTEMA: cantos cortados, fio duplo e cantoneiras.
class Janela extends StyleBox:
	var cor := Color.CYAN
	var alfa := 0.9

	func _draw(ci: RID, r: Rect2) -> void:
		var a := r.position
		var b := r.end
		var k := 16.0
		var pts := PackedVector2Array([Vector2(a.x + k, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - k), Vector2(b.x - k, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + k)])
		var RS := RenderingServer
		RS.canvas_item_add_polygon(ci, pts, PackedColorArray([Color(cor.darkened(0.8), alfa), Color(HudLuta.TINTA, alfa), Color(HudLuta.TINTA, alfa), Color(HudLuta.TINTA, alfa), Color(cor.darkened(0.8), alfa), Color(cor.darkened(0.8), alfa)]))
		pts.append(pts[0])
		RS.canvas_item_add_polyline(ci, pts, PackedColorArray([Color(cor, 0.16)]), 12.0, true)
		RS.canvas_item_add_polyline(ci, pts, PackedColorArray([Color(cor, 0.85)]), 2.0, true)
		RS.canvas_item_add_polyline(ci, PackedVector2Array([Vector2(b.x - 42, a.y), Vector2(b.x, a.y), Vector2(b.x, a.y + 42)]), PackedColorArray([cor]), 5.0)
		RS.canvas_item_add_polyline(ci, PackedVector2Array([Vector2(a.x, b.y - 42), Vector2(a.x, b.y), Vector2(a.x + 42, b.y)]), PackedColorArray([cor]), 5.0)
