class_name ControleTeclado
extends Control
## Desenho do teclado com as teclas de cada jogador acesas e a acao escrita em cada uma. 1400 x 330.

var ctl: Controle
var foco := ""       # acao realcada
var foco_p := -1
var nomes := true    # escreve a acao em cada tecla

const CURTO := {"left": "andar", "right": "andar", "up": "pular", "down": "defender", "light": "fraco", "heavy": "forte", "special": "habilid.",
	"special2": "2ª habil.", "ult": "suprema", "throw": "agarrar", "avanco": "avanço"}
const CORES := [Color(0.35, 0.85, 1.0), Color(1.0, 0.5, 0.42)]
const T := 70.0
const PASSO := 75.0
const LINHAS := [
	[0.0, 0, [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P]],
	[0.3, 1, [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON]],
	[0.8, 2, [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH]],
	[12.15, 2, [KEY_UP]], [11.15, 3, [KEY_LEFT, KEY_DOWN, KEY_RIGHT]],
	[14.7, 0, [KEY_KP_7, KEY_KP_8, KEY_KP_9]], [14.7, 1, [KEY_KP_4, KEY_KP_5, KEY_KP_6]], [14.7, 2, [KEY_KP_1, KEY_KP_2, KEY_KP_3]], [14.7, 3, [KEY_KP_0]],
	[3.0, 3, [KEY_SPACE]],
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var de := {}
	for p in 2:
		for a in ctl.teclas[p]:
			for k in ctl.teclas[p][a]:
				de[k] = [p, a]
	var vistas := {}
	for l in LINHAS:
		for i in l[2].size():
			var k: int = l[2][i]
			vistas[k] = true
			var r := Rect2((l[0] + i) * PASSO, l[1] * PASSO, T * (4.3 if k == KEY_SPACE else 1.0), T)
			var on: bool = de.has(k)
			var cor: Color = CORES[de[k][0]] if on else Color(0.3, 0.37, 0.47)
			var alvo: bool = on and foco == de[k][1] and foco_p == de[k][0]
			if on and foco != "" and not alvo:
				cor = cor.lerp(Color(0.25, 0.3, 0.4), 0.55)
			var s := ControleIcone.caixa(Color(cor.r * 0.22, cor.g * 0.22, cor.b * 0.26, 0.95) if not alvo else Color(cor.r * 0.6, cor.g * 0.6, cor.b * 0.6), Color.WHITE if alvo else cor, 9, 3 if alvo else 2)
			draw_style_box(s, r)
			var nome := ctl.nome_tecla(k)
			if on and not nomes:
				ControleIcone.escreve(self, ctl, nome.trim_prefix("Num"), r, 34, Color.WHITE)
			elif on:
				ControleIcone.escreve(self, ctl, nome.trim_prefix("Num"), Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 40)), 26, Color.WHITE)
				ControleIcone.escreve(self, ctl, CURTO[de[k][1]], Rect2(r.position + Vector2(0, 42), Vector2(r.size.x, 24)), 16, cor.lerp(Color.WHITE, 0.45), ctl.m.font)
			else:
				ControleIcone.escreve(self, ctl, nome.trim_prefix("Num"), r, 20 if nomes else 26, Color(0.45, 0.52, 0.62))
	var fora: Array = []
	for k in de:
		if not vistas.has(k):
			fora.append("%s: %s (P%d)" % [ctl.nome_tecla(k), Controle.NOMES[de[k][1]].to_lower(), de[k][0] + 1])
	var f: Font = ctl.m.font
	draw_string(f, Vector2(14.7 * PASSO, -12), "TECLADO NUMÉRICO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16 if nomes else 24, Color(0.7, 0.8, 0.9))
	if not fora.is_empty():
		draw_string(f, Vector2(0, 4 * PASSO + 28), "Outras teclas:  " + "   •   ".join(fora), HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if nomes else 28, Color.WHITE)
