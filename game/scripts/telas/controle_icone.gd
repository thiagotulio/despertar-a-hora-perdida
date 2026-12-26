class_name ControleIcone
extends Control
## Icone de uma acao (tecla ou botao de controle), desenhado por codigo. Use m.ctl.icone(...).

const CORES := {
	"xbox": [Color(0.42, 0.85, 0.35), Color(1.0, 0.36, 0.33), Color(0.35, 0.65, 1.0), Color(1.0, 0.82, 0.25)],
	"ps": [Color(0.55, 0.75, 1.0), Color(1.0, 0.45, 0.5), Color(1.0, 0.6, 0.85), Color(0.4, 0.95, 0.75)],
}
const ESCURO := Color(0.06, 0.08, 0.13)
const CLARO := Color(0.93, 0.96, 1.0)

var ctl: Controle
var acao := ""
var jogador := 0
var alt := 32.0
var fam := ""        # forca um aparelho; vazio = o que esta em uso
var metade := -1     # forca uma metade do teclado
var pecas: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if acao != "":
		ctl.mudou_aparelho.connect(refaz)


func refaz() -> void:
	mudou(true)


## Mede e redesenha. ler = false usa as pecas ja postas a mao.
func mudou(ler: bool) -> void:
	if ler:
		pecas = ctl.pecas(acao, jogador, fam, metade)
	var w := 0.0
	for p in pecas:
		w += largura(ctl, p, alt) + 5.0
	size = Vector2(w - 5.0, alt)
	queue_redraw()


func _draw() -> void:
	var x := 0.0
	var f := fam if fam != "" else ctl.aparelho_de(jogador)
	for p in pecas:
		desenha(self, ctl, p, Vector2(x, 0), alt, f)
		x += largura(ctl, p, alt) + 5.0


static func _letra(ctl: Controle, t: String, tam: float) -> float:
	return ctl.m.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x


static func largura(ctl: Controle, p: Dictionary, h: float) -> float:
	match p.k:
		"mais":
			return h * 0.45
		"dir":
			return h
		"tecla":
			return maxf(h, _letra(ctl, p.v, h * 0.5) + h * 0.5)
	if p.c <= 3 or p.c in Controle.DPAD:
		return h
	return maxf(h * 1.25, _letra(ctl, p.v, h * 0.44) + h * 0.5)


static func caixa(cor: Color, borda: Color, raio: float, esp := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(esp)
	s.set_corner_radius_all(int(raio))
	return s


## Texto centralizado num retangulo.
static func escreve(em: CanvasItem, ctl: Controle, t: String, r: Rect2, tam: float, cor: Color, fonte: Font = null) -> void:
	var f: Font = fonte if fonte else ctl.m.font_bold
	var s := int(tam)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	if w > r.size.x - 2.0:
		s = maxi(8, int(s * (r.size.x - 2.0) / w))
		w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var y := r.position.y + r.size.y * 0.5 + (f.get_ascent(s) - f.get_descent(s)) * 0.5
	em.draw_string(f, Vector2(r.position.x + (r.size.x - w) * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, cor)


static func desenha(em: CanvasItem, ctl: Controle, p: Dictionary, o: Vector2, h: float, fam: String) -> void:
	var r := Rect2(o, Vector2(largura(ctl, p, h), h))
	match p.k:
		"mais":
			escreve(em, ctl, "+", r, h * 0.6, CLARO)
			return
		"dir":
			cruz(em, r.get_center(), h * 0.5, p.v)
			return
		"tecla":
			em.draw_style_box(caixa(Color(0.5, 0.57, 0.68), Color(0, 0, 0, 0.6), h * 0.2, 1), r)
			em.draw_style_box(caixa(CLARO, Color(1, 1, 1), h * 0.17, 1), Rect2(r.position + Vector2(2, 1), r.size - Vector2(4, h * 0.17)))
			escreve(em, ctl, p.v, Rect2(r.position, r.size - Vector2(0, h * 0.14)), h * 0.5, ESCURO)
			return
	if p.c in Controle.DPAD:
		cruz(em, r.get_center(), h * 0.5, [2, 3, 0, 1][p.c - 11])
	elif p.c <= 3:
		face(em, ctl, p.c, r.get_center(), h * 0.5, fam)
	else:
		var s := caixa(Color(0.17, 0.21, 0.3), CLARO, h * 0.22)
		if p.c >= Controle.LT:  # gatilho: curvo em cima
			s.corner_radius_top_left = int(h * 0.5)
			s.corner_radius_top_right = int(h * 0.5)
		elif p.c in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]:
			s.set_corner_radius_all(int(h * 0.5))
		em.draw_style_box(s, r)
		escreve(em, ctl, p.v, r, h * 0.44, CLARO)


## Botao redondo: A B X Y nas cores do Xbox, simbolos no PlayStation, letras claras nos outros.
static func face(em: CanvasItem, ctl: Controle, c: int, o: Vector2, raio: float, fam: String, apagado := false) -> void:
	var cor: Color = CORES[fam][c] if CORES.has(fam) else CLARO
	if apagado:
		cor = cor.lerp(Color(0.3, 0.34, 0.42), 0.72)
	em.draw_circle(o, raio, Color(0, 0, 0, 0.6), true, -1.0, true)
	em.draw_circle(o, raio - 1.0, ESCURO.lerp(cor, 0.16), true, -1.0, true)
	em.draw_circle(o, raio - 2.0, cor, false, maxf(1.5, raio * 0.13), true)
	var e := maxf(2.0, raio * 0.17)
	var k := raio * 0.4
	if fam != "ps":
		escreve(em, ctl, ctl.nome_botao(c, fam), Rect2(o - Vector2(raio, raio), Vector2(raio, raio) * 2.0), raio * 1.15, cor.lerp(Color.WHITE, 0.0 if apagado else 0.25))
	elif c == 0:
		em.draw_line(o - Vector2(k, k), o + Vector2(k, k), cor, e, true)
		em.draw_line(o + Vector2(-k, k), o + Vector2(k, -k), cor, e, true)
	elif c == 1:
		em.draw_circle(o, k * 1.12, cor, false, e, true)
	elif c == 2:
		em.draw_rect(Rect2(o - Vector2(k, k) * 0.95, Vector2(k, k) * 1.9), cor, false, e, true)
	else:
		em.draw_polyline(PackedVector2Array([o + Vector2(0, -k * 1.2), o + Vector2(k * 1.15, k * 0.8), o + Vector2(-k * 1.15, k * 0.8), o + Vector2(0, -k * 1.2), o + Vector2(k * 0.2, -k * 0.9)]), cor, e, true)


## Direcional. aceso: 0 esquerda, 1 direita, 2 cima, 3 baixo, -1 todos.
static func cruz(em: CanvasItem, o: Vector2, raio: float, aceso: int, fundo := Color(0.17, 0.21, 0.3), cor := Color(0.55, 0.95, 1.0)) -> void:
	var a := raio * 0.36
	var b := raio * 0.96
	var pts := PackedVector2Array()
	for v in [[-a, -b], [a, -b], [a, -a], [b, -a], [b, a], [a, a], [a, b], [-a, b], [-a, a], [-b, a], [-b, -a], [-a, -a]]:
		pts.append(o + Vector2(v[0], v[1]))
	em.draw_colored_polygon(pts, fundo)
	pts.append(pts[0])
	em.draw_polyline(pts, CLARO, maxf(1.2, raio * 0.09), true)
	for i in 4:
		var d := Vector2(Controle.DIRS[i])
		var n := Vector2(-d.y, d.x) * a * 0.62
		var on := aceso == i or aceso < 0
		em.draw_colored_polygon(PackedVector2Array([o + d * b * 0.86, o + d * b * 0.42 + n, o + d * b * 0.42 - n]), cor if on else Color(0.4, 0.46, 0.56))
