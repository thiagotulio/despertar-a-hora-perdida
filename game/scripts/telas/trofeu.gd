class_name Trofeu
extends Control
## Taca do torneio, desenhada por codigo. O centro fica em (0, 0); cerca de 180 x 210 na escala 1.

var brilho := 1.0:   # 0 = so a silhueta, 1 = acesa
	set(v):
		if v != brilho:
			brilho = v
			queue_redraw()
var cor := Color(1.0, 0.8, 0.3)  # aura
var t := 0.0
const OURO := Color(1.0, 0.8, 0.32)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if brilho > 0.0:
		t += MenuPecas.dt(delta)
		queue_redraw()


func _forma(pts: Array, a: Color, b: Color) -> void:  # a = borda esquerda, b = direita
	var l := PackedVector2Array()
	var c := PackedColorArray()
	for p in pts:
		l.append(Vector2(p[0], p[1]))
		c.append(a.lerp(b, clampf((p[0] + 60.0) / 120.0, 0.0, 1.0)))
	draw_polygon(l, c)


func _draw() -> void:
	var claro := Color(0.1, 0.14, 0.22).lerp(OURO.lightened(0.45), brilho)
	var escuro := Color(0.06, 0.09, 0.15).lerp(OURO.darkened(0.45), brilho)
	var linha := Color(0.4, 0.55, 0.7, 0.6).lerp(Color(0.25, 0.12, 0.02), brilho)
	if brilho > 0.0:  # raios girando devagar
		for i in 12:
			var a := i * TAU / 12.0 + t * 0.25
			var r := 150.0 + 14.0 * sin(t * 2.0 + i * 2.1)
			draw_polygon(PackedVector2Array([Vector2(0, -30), Vector2(0, -30) + Vector2.from_angle(a - 0.09) * r, Vector2(0, -30) + Vector2.from_angle(a + 0.09) * r]),
				PackedColorArray([Color(cor, 0.34 * brilho), Color(cor, 0.0), Color(cor, 0.0)]))
	for s in [-1.0, 1.0]:  # alcas
		var arco := PackedVector2Array()
		for i in 15:
			var a := -PI * 0.62 + i / 14.0 * PI * 1.12
			arco.append(Vector2(s * (50.0 + cos(a) * 32.0), -52.0 + sin(a) * 32.0))
		draw_polyline(arco, linha, 15.0, true)
		draw_polyline(arco, claro if s < 0.0 else escuro.lerp(claro, 0.4), 9.0, true)
	var copo := [[-58, -98], [58, -98]]  # bojo
	for i in 13:
		var k := i / 12.0
		copo.append([56.0 - 44.0 * pow(k, 2.2), -92.0 + 98.0 * k])
	for i in range(12, -1, -1):
		var k := i / 12.0
		copo.append([-56.0 + 44.0 * pow(k, 2.2), -92.0 + 98.0 * k])
	_forma(copo, claro, escuro)
	_forma([[-62, -104], [62, -104], [62, -92], [-62, -92]], claro.lightened(0.2), escuro.lightened(0.15))
	_forma([[-9, 4], [9, 4], [9, 30], [-9, 30]], claro, escuro)
	_forma([[-17, 12], [17, 12], [17, 20], [-17, 20]], claro, escuro)
	_forma([[-26, 30], [26, 30], [38, 46], [-38, 46]], claro, escuro)
	_forma([[-50, 46], [50, 46], [56, 84], [-56, 84]], Color(0.16, 0.13, 0.2).lerp(cor.darkened(0.6), 0.5 * brilho), Color(0.05, 0.05, 0.1))
	_forma([[-26, 56], [26, 56], [26, 74], [-26, 74]], claro, escuro)
	# o relogio parado na Hora Perdida
	var c := Vector2(0, -52)
	draw_circle(c, 25, linha, true, -1.0, true)
	draw_circle(c, 22, Color(0.05, 0.08, 0.14).lerp(Color(1.0, 0.95, 0.8), brilho), true, -1.0, true)
	for i in 12:
		var d := Vector2.from_angle(i * TAU / 12.0)
		draw_line(c + d * 17.0, c + d * 20.0, linha, 2.0, true)
	draw_line(c, c + Vector2(0, -15), linha, 3.0, true)
	draw_line(c, c + Vector2(-9, -7), linha, 3.5, true)
	if brilho > 0.5:  # reflexo e faisca
		_forma([[-48, -86], [-40, -86], [-30, -34], [-36, -40]], Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.55))
		var f := maxf(0.0, sin(t * 1.7)) * 16.0
		var p := Vector2(44, -98)
		for d in [Vector2(1, 0), Vector2(0, 1)]:
			draw_colored_polygon(PackedVector2Array([p - d * (f + 0.5), p + d.orthogonal() * 2.5, p + d * (f + 0.5), p - d.orthogonal() * 2.5]), Color(1, 1, 1, 0.95))
