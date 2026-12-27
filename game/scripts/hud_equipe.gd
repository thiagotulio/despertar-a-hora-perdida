class_name HudEquipe
extends Control
## Os tres rostos de cada equipe, embaixo da barra de vida e perto do relogio: o da vez em destaque, os caidos apagados.
## O proximo mostra a ajuda: enche de baixo para cima enquanto recarrega e brilha quando da para chamar.

const LADO := 40.0
const VAO := 9.0
const X := 684.0   # borda de dentro do lado esquerdo; o direito e espelhado
const Y := 122.0
var e: Equipe
var rostos: Array = [[], []]


func _init(eq: Equipe) -> void:
	e = eq
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for p in 2:
		for i in Equipe.TAM:
			rostos[p].append(SpriteBody.portrait(Roster.LIST[e.times[p][i]].id, e.roupas[p][i]))


func _process(_delta: float) -> void:
	queue_redraw()


## Quadro do lutador i do lado p. O primeiro fica perto do relogio.
func quadro(p: int, i: int) -> Rect2:
	var x := X - LADO - i * (LADO + VAO)
	return Rect2(x if p == 0 else 1600.0 - x - LADO, Y, LADO, LADO)


func _draw() -> void:
	if e.m.fighters.size() < 2:
		return
	for p in 2:
		for i in Equipe.TAM:
			var r := quadro(p, i)
			var cor: Color = Roster.LIST[e.times[p][i]].color
			var vez: bool = i == e.atual[p]
			var caiu: bool = i < e.atual[p] or vez and e.m.fighters[p].hp <= 0.0
			draw_rect(r.grow(4.0 if vez else 2.0), HudLuta.TINTA)
			draw_rect(r, cor.darkened(0.72))
			var orig := Rect2(Vector2.ZERO, rostos[p][i].get_size())
			if p == 1:  # olha para dentro
				orig.size.x = -orig.size.x
			draw_texture_rect_region(rostos[p][i], r, orig, Color(0.45, 0.45, 0.52) if caiu else Color.WHITE if vez else Color(0.72, 0.75, 0.82))
			if caiu:
				draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), HudLuta.SANGUE, 4.0, true)
				draw_line(r.position + Vector2(LADO - 6, 6), r.position + Vector2(6, LADO - 6), HudLuta.SANGUE, 4.0, true)
			if i == e.atual[p] + 1 and is_instance_valid(e.ajuda[p]):
				_ajuda(r, e.ajuda[p])
				continue
			draw_rect(r.grow(3.0 if vez else 1.0), HudLuta.OURO if vez and not caiu else Color(0.4, 0.42, 0.5) if caiu else Color(cor, 0.7), false, 3.0 if vez else 2.0)


func _ajuda(r: Rect2, a: Ajuda) -> void:
	var azul: Color = e.m.CYAN
	if a.recarga > 0.0:
		var falta: float = LADO * a.recarga / Ajuda.RECARGA
		draw_rect(Rect2(r.position, Vector2(LADO, falta)), Color(0.0, 0.0, 0.03, 0.72))
		draw_rect(Rect2(r.position + Vector2(0, falta), Vector2(LADO, LADO - falta)), Color(azul, 0.22))
		draw_rect(Rect2(r.position + Vector2(0, falta - 1.0), Vector2(LADO, 2.0)), azul)
		draw_rect(r.grow(1.0), Color(azul, 0.45), false, 2.0)
	elif a.dono.meter < Ajuda.CUSTO:  # pronta, mas falta mana
		draw_rect(r.grow(1.0), Color(azul, 0.55), false, 2.0)
	else:
		var b: float = 0.5 + 0.5 * sin(e.m.clock * 5.0)
		draw_rect(r.grow(6.0), Color(azul, 0.12 + 0.2 * b), false, 4.0)
		draw_rect(r.grow(2.0), azul.lerp(Color.WHITE, 0.6 * b), false, 3.0)
