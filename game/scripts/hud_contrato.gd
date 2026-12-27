class_name HudContrato
extends Control
## Faixa do contrato, embaixo do relogio: as tres estrelas e o progresso da condicao, ao vivo.

const R := Rect2(560, 127, 480, 36)
var k: Contratos


func _init(ct: Contratos) -> void:
	k = ct
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if k.m.fighters.size() < 2:
		return
	var fim: bool = k.m.round_state == "over"
	var ok := k.cumpriu()
	var cor: Color = (Contratos.VERDE if ok or k.segue() else Contratos.FALHOU) if fim else ContratosLista.RANKS[k.c.rank][2]
	draw_rect(R, Color(MenuPecas.TINTA, 0.85))
	draw_rect(Rect2(R.position + Vector2(0, R.size.y - 3), Vector2(R.size.x, 3)), Color(cor, 0.8))
	var n := (k.parcial() if ok or k.segue() else 0) if fim else k.parcial()
	for i in 3:
		Estrelas.estrela(self, R.position + Vector2(22 + i * 25, 17), 11.0, i < n)
	var t := (("Cumprido" if ok else "Falta rival" if k.segue() else "Falhou") if fim else k.progresso())
	var f: Font = k.m.font_bold
	var tam := 20
	while tam > 15 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > R.size.x - 104.0:
		tam -= 1
	draw_string(f, R.position + Vector2(92, 17 + (f.get_ascent(tam) - f.get_descent(tam)) * 0.5), t, HORIZONTAL_ALIGNMENT_CENTER, R.size.x - 104.0, tam, cor.lerp(Color.WHITE, 0.55))
