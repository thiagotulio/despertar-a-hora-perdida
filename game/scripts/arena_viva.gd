class_name ArenaViva
extends Node3D
## A vida de cada arena, so com shader e particulas: o que se mexe na pintura, nevoa, primeiro plano, bichos no ceu,
## e a reacao a luta (queda, Despertar, suprema, round decisivo). Le o estado da luta no main, sem ganchos la.

const PX := 0.0387
# tipos de movimento de um trecho da pintura (shaders/pintura.gdshader)
const BALANCA := 1.0
const PANO := 2.0
const AGUA := 3.0
const FOGO := 4.0
const QUEDA := 5.0
const NEON := 6.0
const RODA := 7.0
const RELOGIO := 8.0
const SEGUNDO := 9.0
const NUVEM := 10.0
const PULSA := 11.0
const FLUTUA := 12.0
const TELAO := 13.0
const JANELAS := 14.0
const RAIO := 15.0
const FACHO := 16.0
const BOLHAS := 17.0
const NEVOA := 18.0
const VAPOR := 19.0
const MONITOR := 20.0
const SOL := 22.0
const GALHOS := 23.0
const OURO := 24.0

## trechos: [x, y, largura, altura, tipo, forca, velocidade, extra] em pixels da pintura; o ultimo a cobrir um pixel vale.
## bruma: cor da nevoa e do vapor na pintura. veu: cor e forca da nevoa entre a pintura e os lutadores, altura, vento.
## frente: silhueta na beira de baixo [estilo, cor, luz]. po: o que levanta do chao numa queda [cor, gravidade, tamanho].
## teto: cai poeira do alto nos golpes fortes. aves: [cor, altura, quantas, velocidade]. extra: segunda particula.
const VIDA := {
	"rooftop": {"bruma": Color(0.35, 0.45, 0.9), "veu": [Color(0.32, 0.38, 0.85, 0.22), 1.6, 0.25], "po": [Color(0.55, 0.7, 1.0), -4.0, 0.05],
		"poca": 0.8, "extra": ["sobe", Color(0.35, 0.85, 1.0), 26], "aves": [Color(0.75, 0.2, 0.35), 5.2, 3, 0.9], "frente": [4, Color(0.03, 0.03, 0.08), Color(0.12, 0.2, 0.4)],
		"trechos": [[0, 0, 792, 185, NUVEM, 6, 0.09, 0.02], [165, 165, 520, 135, JANELAS, 0.16, 0.25, 0.05], [516, 216, 16, 52, NEON, 0.8, 1.0, 1],
			[340, 222, 46, 16, NEON, 0.6, 1.0, 4], [438, 248, 42, 18, NEON, 0.7, 1.0, 7], [222, 214, 14, 30, NEON, 0.8, 1.0, 12], [618, 238, 20, 16, NEON, 0.6, 1.0, 17],
			[722, 256, 40, 40, RODA, 1, 7, 0], [752, 174, 26, 26, RODA, 1, 5, 0]]},
	"dungeon": {"bruma": Color(0.55, 0.1, 0.07), "veu": [Color(0.42, 0.10, 0.07, 0.30), 1.3, 0.18], "po": [Color(0.75, 0.42, 0.32), -5.0, 0.06],
		"teto": true, "aves": [Color(0.05, 0.01, 0.02), 4.4, 4, 2.2], "pulso": 0.25, "frente": [2, Color(0.05, 0.02, 0.02), Color(0.3, 0.1, 0.06)],
		"trechos": [[0, 235, 792, 85, NEVOA, 0.45, 0.12, 0], [360, 28, 72, 230, PULSA, 0.55, 2.6, 0], [285, 118, 80, 80, SEGUNDO, 28, 0.9, -1], [443, 118, 80, 80, SEGUNDO, 28, 1.3, -1],
			[98, 0, 14, 104, BALANCA, 2, 1.1, 0], [122, 66, 14, 98, BALANCA, 2, 1.3, 1], [277, 0, 14, 98, BALANCA, 2, 1.0, 2],
			[36, 134, 28, 42, FOGO, 2.5, 1, 0], [224, 154, 24, 32, FOGO, 2.5, 1, 0], [282, 174, 16, 26, FOGO, 2, 1, 0], [493, 176, 16, 26, FOGO, 2, 1, 0], [544, 152, 24, 32, FOGO, 2.5, 1, 0], [734, 132, 30, 46, FOGO, 2.5, 1, 0]]},
	"belfry": {"bruma": Color(1.0, 0.7, 0.6), "veu": [Color(1.0, 0.62, 0.55, 0.26), 1.5, 0.4], "po": [Color(0.9, 0.25, 0.28), -1.2, 0.08],
		"resto": Color(0.62, 0.10, 0.14, 0.05), "aves": [Color(0.25, 0.06, 0.16), 5.0, 4, 1.0],
		"trechos": [[0, 190, 792, 80, NUVEM, 5, 0.1, -0.12], [345, 0, 118, 172, BALANCA, 2.5, 1.5, 0], [18, 13, 112, 142, PANO, 4, 2.2, 1], [168, 13, 58, 172, PANO, 4, 2.0, 1],
			[256, 0, 90, 168, PANO, 4, 2.1, 1], [462, 0, 72, 168, PANO, 4, 2.3, 1], [572, 13, 64, 172, PANO, 4, 1.9, 1], [676, 13, 66, 154, PANO, 4, 2.2, 1]]},
	"pier": {"bruma": Color(0.55, 0.7, 0.85), "veu": [Color(0.40, 0.55, 0.70, 0.26), 1.7, 0.9], "chuva": 1.0, "poca": 0.9, "po": [Color(0.75, 0.9, 1.0), -9.0, 0.05], "raio": true,
		"trechos": [[0, 14, 690, 150, NUVEM, 7, 0.12, 0.012], [0, 200, 640, 84, AGUA, 2.4, 1.9, 0.016], [640, 190, 152, 60, AGUA, 1.8, 2.3, 0.05], [474, 0, 234, 76, FACHO, 1, 1.0, 0],
			[222, 222, 18, 20, FOGO, 1, 1, 0], [550, 222, 18, 20, FOGO, 1, 1, 0], [234, 158, 20, 40, BALANCA, 2, 2.4, 0], [545, 182, 18, 26, BALANCA, 2, 2.0, 2], [80, 170, 16, 26, BALANCA, 2, 2.2, 1]]},
	"workshop": {"bruma": Color(0.8, 0.65, 0.4), "veu": [Color(0.75, 0.55, 0.28, 0.16), 2.4, 0.12], "po": [Color(0.85, 0.68, 0.42), -3.0, 0.05], "teto": true,
		"extra": ["faisca", Color(1.0, 0.85, 0.45), 14],
		"trechos": [[108, 58, 104, 104, RODA, 1, 1, 0.13], [104, 134, 90, 90, RODA, 1, 1, 0.15], [570, 62, 108, 108, RODA, 1, 1, 0.13], [540, 168, 90, 90, RODA, 1, 1, 0.15],
			[290, 58, 212, 212, RELOGIO, 1, 1, 0], [238, 62, 52, 172, BALANCA, 8, 3.14, 0], [722, 120, 70, 120, PULSA, 0.25, 3.1, 0], [48, 128, 36, 40, PULSA, 0.3, 2.7, 0]]},
	"market": {"bruma": Color(0.95, 0.85, 0.75), "veu": [Color(0.75, 0.62, 0.55, 0.20), 1.8, 0.3], "poca": 0.9, "po": [Color(0.7, 0.85, 0.95), -8.0, 0.045], "pulso": 0.1,
		"extra": ["vapor", Color(0.95, 0.9, 0.85, 0.12), 10],
		"trechos": [[420, 60, 330, 125, JANELAS, 0.12, 0.2, 0.05], [30, 130, 200, 58, PANO, 2, 1.7, 0], [300, 176, 140, 34, PANO, 2, 1.5, 0], [70, 76, 270, 58, PANO, 2.5, 1.4, 0], [150, 116, 150, 60, PANO, 2, 1.4, 0],
			[78, 150, 96, 88, VAPOR, 0.42, 0.9, 0], [330, 160, 60, 60, VAPOR, 0.3, 0.8, 0], [270, 130, 30, 30, NEON, 0.6, 1, 3], [602, 192, 28, 62, BALANCA, 3, 1.8, 0], [200, 262, 380, 60, AGUA, 1, 1.2, 0.05]]},
	"forja": {"bruma": Color(1.0, 0.4, 0.12), "veu": [Color(0.55, 0.20, 0.08, 0.30), 2.2, 0.2], "po": [Color(1.0, 0.6, 0.2), 1.5, 0.05], "teto": true, "pulso": 0.35,
		"frente": [2, Color(0.05, 0.02, 0.01), Color(0.5, 0.18, 0.04)],
		"trechos": [[130, 0, 60, 190, BALANCA, 2, 1.0, 0], [530, 0, 50, 150, BALANCA, 2, 1.2, 1], [276, 20, 38, 80, QUEDA, 1.3, 2.4, 0], [300, 90, 62, 200, QUEDA, 1.3, 2.4, 0], [436, 8, 72, 280, QUEDA, 1.3, 2.4, 0], [508, 170, 46, 120, QUEDA, 1.3, 2.4, 0],
			[0, 288, 320, 48, PULSA, 0.35, 1.6, 0], [480, 288, 312, 48, PULSA, 0.35, 1.6, 2]]},
	"coroas": {"bruma": Color(1.0, 1.0, 1.0), "veu": [Color(1.0, 1.0, 1.0, 0.38), 1.3, 0.35], "po": [Color(0.75, 0.95, 1.0), -2.0, 0.05], "aves": [Color(0.95, 0.98, 1.0), 5.4, 5, 1.1],
		"extra": ["sobe", Color(0.55, 0.9, 1.0), 20],
		"trechos": [[0, 60, 792, 215, NUVEM, 7, 0.08, 0.62], [40, 102, 32, 116, QUEDA, 0.7, 2.0, 1], [222, 142, 26, 92, QUEDA, 0.7, 2.0, 1], [482, 108, 50, 98, QUEDA, 0.7, 2.0, 1], [572, 180, 46, 88, QUEDA, 0.7, 2.0, 1], [730, 90, 52, 126, QUEDA, 0.7, 2.0, 1],
			[282, 182, 34, 88, PANO, 2.5, 1.9, 0], [472, 182, 34, 88, PANO, 2.5, 1.9, 0], [312, 98, 34, 74, FLUTUA, 3, 1.5, 0], [380, 62, 32, 66, FLUTUA, 3, 1.5, 1.6], [450, 104, 34, 70, FLUTUA, 3, 1.5, 3.1], [380, 212, 34, 72, FLUTUA, 3, 1.5, 4.7]]},
	"obra": {"bruma": Color(1.0, 0.9, 0.6), "veu": [Color(0.95, 0.78, 0.48, 0.24), 1.5, 0.9], "po": [Color(0.86, 0.72, 0.48), -1.5, 0.07], "resto": Color(0.80, 0.62, 0.34, 0.05), "aves": [Color(0.25, 0.18, 0.1), 5.0, 4, 0.9],
		"extra": ["vento", Color(0.95, 0.82, 0.55, 0.5), 30], "frente": [1, Color(0.16, 0.13, 0.04), Color(0.55, 0.45, 0.12)],
		"trechos": [[0, 0, 792, 132, NUVEM, 7, 0.07, 0.36], [706, 123, 28, 28, RODA, 1, 0.9, -1], [667, 144, 20, 20, RODA, 1, 1.1, -1], [617, 152, 14, 14, RODA, 1, 1.3, -1], [464, 14, 24, 82, BALANCA, 4, 1.3, 0], [522, 92, 26, 90, BALANCA, 4, 1.1, 1], [208, 84, 22, 74, BALANCA, 3, 1.4, 2],
			[316, 98, 52, 44, PANO, 2.5, 2.3, 0], [262, 130, 56, 52, PANO, 2.5, 2.1, 0], [672, 260, 32, 32, RODA, 1, 1.6, 0], [540, 168, 160, 62, GALHOS, 1, 1.4, 0]]},
	"sombras": {"bruma": Color(0.42, 0.18, 0.75), "veu": [Color(0.38, 0.16, 0.72, 0.36), 1.5, 0.22], "po": [Color(0.72, 0.4, 1.0), 1.0, 0.06], "pulso": 0.25,
		"extra": ["sobe", Color(0.75, 0.4, 1.0), 26], "frente": [2, Color(0.03, 0.01, 0.06), Color(0.25, 0.1, 0.45)],
		"trechos": [[0, 236, 792, 100, NEVOA, 0.5, 0.1, 0], [320, 0, 160, 142, PULSA, 0.35, 1.1, 0], [60, 158, 250, 46, FOGO, 2.2, 0.8, 0.09], [480, 158, 260, 46, FOGO, 2.2, 0.8, 0.09], [66, 68, 30, 58, FLUTUA, 3, 1.2, 0], [250, 90, 30, 56, FLUTUA, 3, 1.3, 2],
			[472, 42, 28, 48, FLUTUA, 3, 1.1, 4], [698, 36, 34, 62, FLUTUA, 3, 1.2, 1], [326, 138, 22, 28, FLUTUA, 2, 1.6, 3], [609, 132, 22, 28, FLUTUA, 2, 1.5, 5]]},
	"telhado": {"bruma": Color(0.5, 0.4, 0.8), "veu": [Color(0.38, 0.32, 0.62, 0.24), 1.6, 0.8], "chuva": 0.9, "poca": 0.8, "po": [Color(0.8, 0.82, 1.0), -9.0, 0.05], "raio": true, "bolts": 4,
		"trechos": [[0, 0, 792, 112, NUVEM, 7, 0.12, 0.012], [280, 96, 230, 100, JANELAS, 0.12, 0.2, 0.05], [600, 90, 192, 110, JANELAS, 0.10, 0.2, 0.06], [232, 2, 116, 128, RAIO, 1, 1, 0], [142, 22, 56, 62, RAIO, 1, 1, 1],
			[474, 34, 80, 112, RAIO, 1, 1, 2], [588, 8, 96, 94, RAIO, 1, 1, 3], [200, 118, 90, 60, NEON, 0.8, 1, 2], [74, 150, 82, 46, PANO, 3, 3.0, 0], [600, 180, 60, 76, PULSA, 0.2, 1.7, 0]]},
	"ameixeiras": {"bruma": Color(0.95, 0.88, 0.95), "veu": [Color(0.95, 0.85, 0.92, 0.32), 1.5, 0.25], "po": [Color(1.0, 0.62, 0.76), -1.0, 0.08], "resto": Color(1.0, 0.50, 0.66, 0.07), "aves": [Color(0.3, 0.25, 0.35), 5.2, 3, 0.7],
		"extra": ["vagalume", Color(1.0, 0.85, 0.5), 14], "frente": [1, Color(0.12, 0.11, 0.13), Color(0.42, 0.36, 0.42)],
		"trechos": [[60, 172, 110, 80, NEVOA, 0.35, 0.07, 0], [545, 172, 120, 80, NEVOA, 0.35, 0.07, 0], [0, 4, 176, 176, GALHOS, 2, 1.5, 0], [636, 14, 156, 180, GALHOS, 2, 1.4, 0], [190, 116, 24, 48, BALANCA, 3, 1.7, 0], [225, 132, 22, 40, BALANCA, 3, 1.9, 1],
			[551, 132, 22, 40, BALANCA, 3, 1.8, 2], [576, 116, 24, 48, BALANCA, 3, 1.6, 3], [104, 134, 26, 46, BALANCA, 3, 1.5, 4], [698, 168, 26, 50, BALANCA, 3, 1.7, 5], [252, 190, 36, 68, VAPOR, 0.6, 0.7, 0]]},
	"laboratorio": {"bruma": Color(0.4, 0.9, 0.55), "veu": [Color(0.22, 0.60, 0.40, 0.26), 1.4, 0.2], "po": [Color(0.6, 1.0, 0.5), -5.0, 0.045], "teto": true, "pulso": 0.2,
		"extra": ["vapor", Color(0.6, 1.0, 0.7, 0.10), 8], "frente": [4, Color(0.02, 0.04, 0.03), Color(0.1, 0.3, 0.16)],
		"trechos": [[60, 52, 30, 36, NEON, 0.7, 1, 2], [236, 86, 30, 60, PULSA, 0.6, 5, 0], [518, 88, 28, 104, PULSA, 0.6, 4, 2], [106, 0, 44, 122, BALANCA, 2, 1.1, 0], [648, 0, 46, 122, BALANCA, 2, 1.2, 1], [152, 72, 38, 98, PANO, 2, 1.5, 0],
			[600, 0, 38, 210, BALANCA, 4, 0.7, 0], [104, 178, 50, 86, BOLHAS, 1, 0.22, 0], [643, 178, 50, 86, BOLHAS, 1, 0.22, 0], [266, 123, 58, 42, MONITOR, 0.8, 1, 0], [264, 178, 57, 42, MONITOR, 0.8, 1.2, 0], [460, 208, 50, 36, MONITOR, 0.5, 1, 1]]},
	"baile": {"bruma": Color(1.0, 0.9, 0.7), "veu": [Color(0.85, 0.55, 0.50, 0.14), 1.6, 0.12], "po": [Color(1.0, 0.85, 0.45), -2.5, 0.05], "teto": true, "resto": Color(0.95, 0.75, 0.35, 0.035),
		"extra": ["brilho", Color(1.0, 0.86, 0.5), 30],
		"trechos": [[232, 50, 90, 150, NUVEM, 4, 0.09, 0.015], [495, 60, 70, 130, NUVEM, 4, 0.09, 0.015], [620, 60, 80, 130, NUVEM, 4, 0.09, 0.015], [50, 40, 46, 266, PANO, 2.5, 1.1, 1], [296, 40, 58, 266, PANO, 2.5, 1.2, 1], [438, 40, 46, 266, PANO, 2.5, 1.0, 1], [700, 40, 50, 200, PANO, 2.5, 1.1, 1],
			[500, 185, 292, 72, OURO, 0.7, 1.6, 0], [486, 0, 144, 132, BALANCA, 2.5, 1.2, 0], [0, 0, 44, 102, BALANCA, 2.5, 1.2, 1], [748, 0, 44, 102, BALANCA, 2.5, 1.2, 2], [363, 50, 64, 64, SEGUNDO, 20, 1, 1]]},
	"estudio": {"bruma": Color(0.9, 0.7, 1.0), "veu": [Color(0.58, 0.26, 0.75, 0.26), 1.6, 0.25], "poca": 0.8, "po": [Color(1.0, 0.55, 0.9), -5.0, 0.05], "pulso": 0.15,
		"extra": ["brilho", Color(1.0, 0.5, 0.9), 22], "frente": [4, Color(0.04, 0.02, 0.07), Color(0.4, 0.12, 0.4)], "aves": [Color(1.0, 0.25, 0.4), 5.3, 2, 1.2],
		"trechos": [[310, 36, 130, 100, JANELAS, 0.16, 0.25, 0.06], [172, 102, 82, 84, TELAO, 0.7, 1.2, 0], [548, 18, 112, 112, TELAO, 0.7, 1.2, 0], [290, 138, 84, 62, TELAO, 0.6, 1.6, 2], [62, 160, 36, 52, NEON, 0.5, 1, 4], [154, 182, 38, 46, NEON, 0.5, 1, 9], [422, 184, 34, 36, PULSA, 0.3, 2, 0],
			[240, 210, 166, 60, TELAO, 0.45, 2.6, 0], [496, 150, 180, 34, PANO, 2, 2, 0], [536, 196, 60, 56, VAPOR, 0.6, 0.9, 0], [482, 178, 24, 52, BALANCA, 3, 1.7, 0], [601, 178, 26, 52, BALANCA, 3, 1.8, 2], [720, -4, 44, 44, RODA, 1, 9, 0], [706, 78, 46, 46, RODA, 1, 8, 0], [704, 238, 50, 50, RODA, 1, 7, 0]]},
	"condominio": {"bruma": Color(0.6, 0.8, 0.7), "veu": [Color(0.32, 0.48, 0.40, 0.30), 1.4, 0.15], "po": [Color(0.75, 0.70, 0.45), -4.0, 0.055], "teto": true, "pulso": 0.12,
		"extra": ["vagalume", Color(1.0, 0.75, 0.3), 18], "frente": [4, Color(0.05, 0.04, 0.03), Color(0.2, 0.17, 0.1)],
		"trechos": [[656, 90, 136, 130, JANELAS, 0.14, 0.2, 0.05], [452, 46, 60, 110, GALHOS, 1.2, 0.9, 0], [355, 96, 66, 180, PULSA, 0.3, 1.9, 0], [108, 4, 106, 62, NEON, 0.8, 1, 5], [604, 78, 26, 36, NEON, 0.6, 1, 11], [38, 10, 24, 58, FLUTUA, 1.5, 1.6, 0], [108, 72, 28, 42, FLUTUA, 1.5, 1.5, 2],
			[168, 94, 24, 32, FLUTUA, 1.5, 1.7, 4], [442, 28, 24, 36, FLUTUA, 1.5, 1.6, 1], [503, 36, 24, 36, FLUTUA, 1.5, 1.4, 3], [641, 40, 24, 40, FLUTUA, 1.5, 1.5, 5], [689, 6, 24, 36, FLUTUA, 1.5, 1.6, 2], [226, 86, 22, 28, FLUTUA, 1.5, 1.7, 1]]},
	"tumba": {"bruma": Color(1.0, 0.85, 0.5), "veu": [Color(0.80, 0.60, 0.30, 0.22), 1.5, 0.3], "po": [Color(1.0, 0.82, 0.35), -7.0, 0.055], "teto": true, "resto": Color(0.86, 0.64, 0.30, 0.08), "aves": [Color(0.05, 0.03, 0.02), 4.8, 3, 2.0],
		"extra": ["areia", Color(0.95, 0.76, 0.42), 60], "frente": [2, Color(0.12, 0.07, 0.02), Color(0.75, 0.5, 0.15)],
		"trechos": [[0, 205, 330, 90, OURO, 1, 1.4, 0], [500, 205, 292, 90, OURO, 1, 1.4, 0], [340, 36, 114, 232, SOL, 0.7, 0.6, 0], [176, 58, 40, 94, BALANCA, 3, 1.2, 0], [604, 26, 32, 134, BALANCA, 3, 1.0, 1], [334, 164, 28, 32, FOGO, 2, 1, 0], [438, 164, 28, 32, FOGO, 2, 1, 0],
			[574, 182, 28, 36, FOGO, 2, 1, 0], [742, 152, 44, 50, FOGO, 2.5, 1, 0], [14, 58, 48, 128, FLUTUA, 1.2, 1.1, 0], [736, 86, 48, 58, FLUTUA, 1.2, 1.3, 2]]},
}

static var asa: ImageTexture
static var molde := {}   # um material de particula por cor

var m: Jogo              # main, para ler a luta
var a: Arena
var v: Dictionary
var veu: MeshInstance3D
var frente: MeshInstance3D
var extra: CPUParticles3D
var aves: CPUParticles3D
var resp: CPUParticles3D
var poeira: Array = []   # tres nuvens reaproveitadas
var caco: CPUParticles3D # poeira que cai do teto
var vez := 0
var t := 0.0
var agito := 0.0
var raio := 0.0
var prox_raio := 2.0
var tenso := 0.0         # round decisivo
var tom := Color.WHITE
var tom_f := 0.0
var escuro := 0.0
var onda_t := 9.0
var onda_x := 0.0
var onda_f := 0.0
var antes := ["", ""]
var frio := 0.0          # intervalo entre poeiras do teto


func monta(arena: Arena, id: String) -> void:
	a = arena
	m = a.get_parent().get_parent() as Jogo
	if not (m and "fighters" in m):  # fora do jogo (testes) nao ha luta para ler
		m = null
	v = VIDA.get(id, {})
	t = randf() * 60.0
	var tam: Vector2i = Arena.picture(id).get_size()
	var im := Image.create_empty(tam.x, tam.y, false, Image.FORMAT_R8)
	var reg := PackedVector4Array()
	var aj := PackedVector4Array()
	for r in v.get("trechos", []):
		reg.append(Vector4(r[0], r[1], r[2], r[3]))
		aj.append(Vector4(r[4], r[5], r[6], r[7]))
		im.fill_rect(Rect2i(r[0], r[1], r[2], r[3]), Color8(reg.size(), 0, 0))
	reg.resize(32)
	aj.resize(32)
	a.pintura.set_shader_parameter("mapa", ImageTexture.create_from_image(im))
	a.pintura.set_shader_parameter("reg", reg)
	a.pintura.set_shader_parameter("aj", aj)
	a.pintura.set_shader_parameter("bruma", v.get("bruma", Color.WHITE))
	a.floor_mat.set_shader_parameter("poca", v.get("poca", 0.0))
	a.floor_mat.set_shader_parameter("resto", v.get("resto", Color(0, 0, 0, 0)))
	var n: Array = v.get("veu", [Color(1, 1, 1, 0), 1.5, 0.2])
	var alto: float = 9.0 if v.has("chuva") else n[1]
	veu = _quadro(Vector2(46, alto), Vector3(0, alto * 0.5, -6.6), preload("res://shaders/veu.gdshader"))
	_poe(veu, {"cor": n[0], "altura": n[1], "vento": n[2]})
	if v.has("frente"):
		frente = _quadro(Vector2(30, 0.36), Vector3(0, 0.18, 3.4), preload("res://shaders/frente.gdshader"))
		_poe(frente, {"estilo": v.frente[0], "cor": v.frente[1], "luz": v.frente[2]})
	if v.has("extra"):
		extra = _extra(v.extra[0], v.extra[1], v.extra[2])
	if v.has("aves"):
		aves = _aves(v.aves)
	if v.has("chuva"):
		resp = _particula(Color(0.7, 0.85, 1.0, 0.6), 0.035, 46, 0.32)
		resp.position = Vector3(0, 0.03, -2.0)
		resp.emission_box_extents = Vector3(11, 0.0, 3.6)
		resp.direction = Vector3.UP
		resp.spread = 35.0
		resp.initial_velocity_min = 0.8
		resp.initial_velocity_max = 1.7
		resp.gravity = Vector3(0, -9.0, 0)
	var po: Array = v.get("po", [Color(0.8, 0.8, 0.86), -3.0, 0.05])
	for i in 3:
		var p := _particula(po[0], po[2], 26, 0.75)
		p.one_shot = true
		p.explosiveness = 0.95
		p.preprocess = 0.0
		p.emission_box_extents = Vector3(0.5, 0.02, 0.35)
		p.direction = Vector3(0, 1, -0.25)
		p.spread = 62.0
		p.gravity = Vector3(0, po[1], 0)
		p.damping_min = 1.0
		p.damping_max = 2.5
		p.emitting = false
		p.visible = false
		poeira.append(p)
	if v.get("teto", false):
		caco = _particula(po[0] * Color(0.8, 0.8, 0.8, 0.8), 0.045, 44, 1.5)
		caco.one_shot = true
		caco.explosiveness = 0.6
		caco.preprocess = 0.0
		caco.position = Vector3(0, 6.2, -4.5)
		caco.emission_box_extents = Vector3(7.0, 0.2, 2.0)
		caco.direction = Vector3.DOWN
		caco.gravity = Vector3(0, -5.0, 0)
		caco.initial_velocity_max = 1.0
		caco.emitting = false
		caco.visible = false
	atualiza()
	_process(0.0)


## Qualidade de video: Baixa e "clima" reduzido ficam so com o que e barato (a pintura e o chao).
func atualiza() -> void:
	var cheio: bool = Arena.clima >= 1.0
	veu.visible = cheio
	if frente:
		frente.visible = cheio
	for p in [extra, aves, resp]:
		if p:
			p.visible = cheio
			p.emitting = cheio
	a.floor_mat.set_shader_parameter("chuva", float(v.get("chuva", 0.0)) * minf(1.0, Arena.clima) * 0.55)
	a.pintura.set_shader_parameter("pisca", Arena.claroes)


func _quadro(tam: Vector2, pos: Vector3, sh: Shader) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = tam
	var mt := ShaderMaterial.new()
	mt.shader = sh
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = mt
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = pos
	add_child(n)
	return n


func _poe(n: MeshInstance3D, d: Dictionary) -> void:
	for k in d:
		n.material_override.set_shader_parameter(k, d[k])


func _particula(cor: Color, tam: float, quantas: int, vida: float) -> CPUParticles3D:
	if not molde.has(cor):
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.vertex_color_use_as_albedo = true
		mt.albedo_color = cor
		molde[cor] = mt
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	q.material = molde[cor]
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.amount = quantas
	p.lifetime = vida
	p.preprocess = vida
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 2.4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	add_child(p)
	return p


## Aparece e some aos poucos, sem estalar.
func _some(p: CPUParticles3D, picos := 1) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	for i in picos:
		g.add_point((i + 0.5) / picos, Color.WHITE)
		if i > 0:
			g.add_point(float(i) / picos, Color(1, 1, 1, 0.1))
	p.color_ramp = g


func _extra(tipo: String, cor: Color, n: int) -> CPUParticles3D:
	var p := _particula(cor, 0.045, n, 5.0)
	p.position = Vector3(0, 2.2, -4.2)
	p.emission_box_extents = Vector3(12, 2.2, 2.6)
	p.gravity = Vector3.ZERO
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_max = 0.9
	_some(p, 3 if tipo in ["vagalume", "brilho"] else 1)
	match tipo:
		"faisca":
			p.lifetime = 2.4
			p.initial_velocity_max = 0.5
		"vagalume":
			p.lifetime = 7.0
			p.spread = 180.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.35
			p.position.y = 1.4
			p.emission_box_extents.y = 1.3
		"brilho":
			p.lifetime = 6.0
			p.direction = Vector3.DOWN
			p.initial_velocity_min = 0.15
			p.initial_velocity_max = 0.45
			p.angular_velocity_min = -90.0
			p.angular_velocity_max = 90.0
			p.position.y = 3.6
		"vapor":
			(p.mesh as QuadMesh).size = Vector2(0.7, 0.7)
			p.position = Vector3(0, 0.2, -5.4)
			p.emission_box_extents = Vector3(11, 0.1, 0.6)
			p.scale_amount_max = 2.0
			p.initial_velocity_max = 0.7
			p.mesh.material.albedo_texture = _nuvem()
			p.mesh.material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		"vento":
			p.direction = Vector3(-1, 0.08, 0)
			p.spread = 6.0
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 4.2
			p.lifetime = 4.0
			p.position = Vector3(5.0, 0.9, -4.0)
			p.emission_box_extents = Vector3(14, 0.9, 2.6)
		"areia":
			# tres fios de areia escorrendo do teto
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
			var pts := PackedVector3Array()
			for x in [-7.4, -1.9, 5.6]:
				for i in 5:
					pts.append(Vector3(x + randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)))
			p.emission_points = pts
			p.position = Vector3(0, 6.6, -6.2)
			p.direction = Vector3.DOWN
			p.spread = 2.0
			p.gravity = Vector3(0, -5.0, 0)
			p.lifetime = 1.55
			p.initial_velocity_max = 0.6
	p.preprocess = p.lifetime
	return p


## Bolota de fumaca em pixels, feita na hora.
static func _nuvem() -> ImageTexture:
	var im := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length()
			im.set_pixel(x, y, Color(1, 1, 1, 1.0 if d < 4.5 else 0.6 if d < 6.3 else 0.3 if d < 7.6 else 0.0))
	return ImageTexture.create_from_image(im)


## Passaros, morcegos ou drones ao longe: dois quadros de asa, 7 por 5 pixels cada.
func _aves(d: Array) -> CPUParticles3D:
	if asa == null:
		var im := Image.create_empty(14, 5, false, Image.FORMAT_RGBA8)
		for q in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 2), Vector2i(5, 1), Vector2i(6, 0), Vector2i(7, 4), Vector2i(8, 3), Vector2i(9, 2), Vector2i(10, 2), Vector2i(11, 2), Vector2i(12, 3), Vector2i(13, 4)]:
			im.set_pixelv(q, Color.WHITE)
		asa = ImageTexture.create_from_image(im)
	var p := _particula(d[0], PX, d[2], 26.0 / d[3])
	var mt: StandardMaterial3D = p.mesh.material.duplicate()
	mt.albedo_texture = asa
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.particles_anim_h_frames = 2
	mt.particles_anim_v_frames = 1
	mt.particles_anim_loop = true
	(p.mesh as QuadMesh).size = Vector2(PX * 7.0, PX * 5.0)
	p.mesh.material = mt
	p.position = Vector3(-15.0, d[1], -9.3)
	p.emission_box_extents = Vector3(2.0, 1.1, 0.2)
	p.direction = Vector3.RIGHT
	p.spread = 4.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = d[3] * 0.85
	p.initial_velocity_max = d[3] * 1.2
	p.anim_speed_min = 26.0 / d[3] * 2.0
	p.anim_speed_max = 26.0 / d[3] * 3.0
	p.preprocess = p.lifetime
	return p


## Alguem caiu com forca: levanta o que ha no chao, sacode o que esta pendurado e solta poeira do teto.
func tombo(x: float, forca := 1.0) -> void:
	agito = minf(1.0, agito + 0.7 * forca)
	if Arena.clima <= 0.0:
		return
	var p: CPUParticles3D = poeira[vez % 3]
	vez += 1
	p.amount = maxi(6, roundi(26 * minf(1.0, Arena.clima) * minf(1.6, 0.6 + forca * 0.6)))
	p.initial_velocity_max = 2.0 + 1.2 * forca
	p.position = Vector3(x, 0.05, -0.5)
	p.visible = true
	p.restart()
	if caco and forca >= 1.0 and frio <= 0.0:
		frio = 1.2
		caco.position.x = x
		caco.visible = true
		caco.restart()


func _luta(delta: float) -> void:
	var alvo_tom := 0.0
	var alvo_esc := 0.0
	var alvo_tenso := 0.0
	if m and m.mode == "fight" and m.fighters.size() == 2:
		if m.alvo() > 1 and m.fighters[0].rounds_won == m.alvo() - 1 and m.fighters[1].rounds_won == m.alvo() - 1 or m.round_state in ["ko", "over"] and tenso > 0.5:
			alvo_tenso = 1.0
		for i in 2:
			var f: Fighter = m.fighters[i]
			if f.state != antes[i]:
				if antes[i] == "launched" and f.state in [Estado.DOWN, Estado.KO]:
					tombo(f.position.x, 1.6 if f.state == Estado.KO or f.hurt_by_ult else 1.0)
				elif f.state == Estado.DESPERTA:
					_onda(f, 1.0)
				antes[i] = f.state
			if f.desperto_t > 0.0 and alvo_tom < 0.22:  # enquanto dura, a cor dele fica no ar
				tom = tom.lerp(f.data.color, minf(1.0, delta * 6.0))
				alvo_tom = 0.20 * minf(1.0, f.desperto_t)
				alvo_esc = 0.10
		if m.ult_freeze > 0.0 and is_instance_valid(m.ult_user):
			var u: Fighter = m.ult_user
			tom = u.data.color
			alvo_tom = 0.62
			alvo_esc = 0.42
			if u.state != Estado.DESPERTA and onda_t > 1.6:
				_onda(u, 0.8)
		if m.shake_amp > 0.3:
			agito = minf(1.0, agito + delta * 5.0)
	tenso = move_toward(tenso, alvo_tenso, delta * 0.7)
	if tenso > 0.0 and alvo_tom < 0.1:  # round decisivo: tudo mais escuro e mais quente
		tom = tom.lerp(Color(1.0, 0.42, 0.34), minf(1.0, delta * 2.0))
		alvo_tom = 0.16 * tenso
	alvo_esc = maxf(alvo_esc, 0.20 * tenso)
	var k := minf(1.0, delta * (9.0 if alvo_tom > tom_f + 0.1 else 2.2))
	tom_f = lerpf(tom_f, alvo_tom, k)
	escuro = lerpf(escuro, alvo_esc, k)


func _onda(f: Fighter, forca: float) -> void:
	onda_t = 0.0
	onda_x = f.position.x
	onda_f = forca * (0.45 + 0.55 * Arena.claroes)
	tom = f.data.color
	agito = 1.0


func _process(delta: float) -> void:
	_luta(delta)
	var ritmo := 1.0 + 0.6 * tenso
	t += delta * ritmo
	agito = move_toward(agito, 0.25 * tenso, delta * 0.45)
	frio -= delta
	onda_t += delta
	var pm := a.pintura
	var fm := a.floor_mat
	if v.get("raio", false):
		prox_raio -= delta * (1.0 + tenso)
		if prox_raio <= 0.0:
			prox_raio = randf_range(3.5, 8.0)
			raio = Arena.claroes
			pm.set_shader_parameter("qual", float(randi() % int(v.get("bolts", 1))))
		raio = maxf(0.0, raio - delta * 1.9 * maxf(0.3, Arena.claroes))
		pm.set_shader_parameter("raio", raio * raio)
	var forca := onda_f * maxf(0.0, 1.0 - onda_t / 1.5)
	pm.set_shader_parameter("tempo", t)
	pm.set_shader_parameter("agito", agito)
	pm.set_shader_parameter("tom", tom)
	pm.set_shader_parameter("tom_f", tom_f)
	pm.set_shader_parameter("escuro", escuro)
	pm.set_shader_parameter("onda", Vector4((onda_x - a.board.position.x) / PX + a.size.x / PX * 0.5, a.size.y / PX - 60.0, onda_t * 420.0, forca))
	fm.set_shader_parameter("tempo", t)
	fm.set_shader_parameter("tom", tom)
	fm.set_shader_parameter("tom_f", tom_f)
	fm.set_shader_parameter("escuro", escuro)
	fm.set_shader_parameter("onda", Vector4(onda_x, 0.0, onda_t * 11.0, forca))
	fm.set_shader_parameter("pulso", float(v.get("pulso", 0.0)) * sin(t * 2.6) * sin(t * 1.1 + 1.0) + raio * raio * 0.8)
	if veu.visible:
		_poe(veu, {"tempo": t, "tom": tom, "tom_f": tom_f, "chuva": float(v.get("chuva", 0.0)) * (0.7 + 0.3 * tenso)})
	if frente and frente.visible:
		_poe(frente, {"tempo": t})
	a.tempo.speed_scale = ritmo


## A camada do meio e a da frente acompanham a camera; o desenho delas fica preso ao mundo.
func segue(x: float) -> void:
	veu.position.x = x
	if frente:
		frente.position.x = x
	if resp:
		resp.position.x = x
	if extra and v.extra[0] != "areia":
		extra.position.x = x * 0.5
