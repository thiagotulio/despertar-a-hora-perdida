class_name TelaTitulo
extends Tela
## Capa do jogo: a arte em camadas, o logo e o convite para comecar.

const ENTRADA := 2.6
static var ja_viu := false  # a entrada so roda na primeira vez

var cena: CapaCena
var aviso: Control
var k := 0.0
var t := 0.0


func abrir() -> void:
	cena = CapaCena.new()
	raiz.add_child(cena)
	aviso = Control.new()
	aviso.size = Vector2(1600, 40)
	aviso.pivot_offset = Vector2(800, 14)
	aviso.scale = Vector2(1.25, 1.25)
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(aviso)
	m.ctl.dicas(aviso, [["ok", "começar"]], 0)
	raiz.resized.connect(_ajusta)
	_ajusta()
	if ja_viu:
		k = 1.0
	tick(0.0)


func _ajusta() -> void:
	aviso.position = Vector2((raiz.size.x - 1600.0) / 2.0, raiz.size.y - 48.0)


func tick(delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	# delta 0 e o desenho de abrir(): o aperto que trouxe ate aqui (ESC no menu) nao vale de novo
	if delta > 0.0 and (n.ok or m.ctl.pausa() >= 0 or m.ctl.estranho_apertou()):
		ja_viu = true
		m.sfx("menu_ok")
		m.go_mode()
		return
	t += delta
	if k < 1.0:
		if n.dir != Vector2i.ZERO or n.back or n.extra or n.aba != 0:
			k = 1.0  # qualquer outro botao pula a entrada
		else:
			k = minf(1.0, k + delta / ENTRADA)
		if k >= 1.0:
			ja_viu = true
			cena.bate()
			m.sfx("gong", -8.0)
	cena.tremor = float(m.aj.v("tremor"))
	cena.quadro(delta, k)
	aviso.modulate.a = 0.0 if k < 1.0 else 0.86 + 0.14 * sin(t * 3.2)
