class_name Estrelas
extends Control
## Fileira de tres estrelas dos contratos.

var n := 0
var raio := 14.0


static func poe(pai: Control, pos: Vector2, quantas: int, r := 14.0) -> Estrelas:
	var e := Estrelas.new()
	e.n = quantas
	e.raio = r
	e.position = pos
	e.size = Vector2(r * 7.2, r * 2.2)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(e)
	return e


static func estrela(em: CanvasItem, p: Vector2, r: float, cheia: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.UP.rotated(i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	em.draw_colored_polygon(pts, Contratos.OURO if cheia else Color(0.1, 0.14, 0.22, 0.9))
	pts.append(pts[0])
	em.draw_polyline(pts, Color(1.0, 0.95, 0.7) if cheia else Color(0.5, 0.58, 0.7), maxf(1.5, r * 0.09), true)


func _draw() -> void:
	for i in 3:
		estrela(self, Vector2(raio * 1.1 + i * raio * 2.4, raio * 1.1), raio, i < n)
