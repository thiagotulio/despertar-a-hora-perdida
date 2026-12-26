extends RefCounted
## DADOS (so constantes; nao cite Fighter, Golpes nem Roster aqui).
const DATA := {
	"id": "rosa", "name": "ROSALIND VESPER", "title": "A Vilã que Leu o Final", "rank": "DUQUESA CONDENADA",
	"style": "rapier", "color": Color(0.95, 0.15, 0.35), "hp": 1040.0, "speed": 5.0, "power": 1.02, "throw_back": false,
	"special": "Flecha de Cortesia", "special2": "Convite Recusado", "ult": "Final Ruim", "stats": [4, 3, 4],
	"desc": "Lady Rosalind acordou dentro de um romance que já leu, no papel da vilã que morre no fim. Recusou o final por escrito e pôs uma besta na sombrinha.",
	"special_desc": "Uma seta que bate na borda da arena e volta, uma vez.",
	"special2_desc": "Abre a sombrinha: devolve projéteis e gira em quem encostar.",
	"ult_desc": "O relógio bate, as setas voam, e o lustre do salão despenca.",
}
const HEAD := Vector2(120, 104)      # centro do rosto no 1o quadro parado (recorte 40x40)
const RANGES := [Vector2(1.5, 8.0), Vector2(0.0, 1.6)]  # distancias em que a CPU usa especial e segunda
const TESTE := {"especial2": 1.5}    # distancia do rival no --filme, se o golpe pedir
const SONS := ["rosa_seta", "rosa_cristal", "rosa_abre"]
const MOVES := {
	# tapa de luva
	"light1": [0.08, 0.07, 0.14, {"dmg": 32, "lunge": 0.4, "cancel": "C1", "sfx": "hit_light"}],
	"light2": [0.11, 0.07, 0.18, {"dmg": 40, "lunge": 0.4, "cancel": "C2", "sfx": "slash_hit"}],
	# sombrinha aberta, girando como escudo que bate
	"light3": [0.12, 0.10, 0.23, {"dmg": 48, "lunge": 0.4, "kb": 2.0, "stun": 0.42, "cancel": "C3", "sfx": "hit_heavy"}],
	"heavy": [0.18, 0.09, 0.30, {"dmg": 72, "lunge": 0.4, "kb": 2.6, "stun": 0.5, "launch": 7.2, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	# estocada longa
	"fwd": [0.21, 0.13, 0.32, {"dmg": 80, "lunge": 1.7, "kb": 4.8, "stun": 0.55, "hitstop": 0.11, "cancel": "CH", "sfx": "slash_hit"}],
	# leque de saia
	"low": [0.16, 0.12, 0.28, {"dmg": 50, "lunge": 0.4, "kb": 1.6, "launch": 4.4, "hitstop": 0.07, "cancel": "CH", "sfx": "slash_hit"}],
	"air": [0.08, 0.30, 0.10, {"dmg": 47, "kb": 2.0, "sfx": "slash_hit"}],
	"special": [0.24, 0.08, 0.34, {"cost": 25.0, "events": [[0.24, "ev_seta"]], "cancel": "CS"}],
	"special2": [0.12, 0.60, 0.24, {"cost": 25.0, "events": [[0.0, "ev_abre"]], "cancel": "CS"}],
	"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_final"]]}],
}
const STAGE := {"id": "baile", "name": "Baile da Meia-Noite", "desc": "O último capítulo começa aqui. A anfitriã já leu, e não gostou.", "music": "baile"}
const ARENA := {"floor": "piso_pedra", "tint": Color(0.62, 0.42, 0.44), "wet": 0.40, "sink": 14, "flicker": 0.08,
	"amb": Color(0.72, 0.58, 0.70), "sun": Color(1.0, 0.85, 0.6), "sun_e": 0.7, "ang": Vector3(-50, 18, 0),
	"sprite": [Color(1.0, 0.95, 0.94), Color(1.0, 0.78, 0.4), 1.0, 0.85], "fx": "motes", "fxc": Color(1.0, 0.82, 0.45)}
const MOTIVE := "No livro, Rosalind morre à meia-noite em ponto. Se essa hora sumiu, alguém está mexendo no roteiro, e não foi ela."
const TAUNT := "Eu li até a última página. Você nem aparece no epílogo."
const REPLY := "Morrer no fim? Já recusei por escrito. Com cópia para o autor."
const ENDING := "Rosalind encontra a meia-noite roubada e a página em que ela morre. Dobra a folha, usa como marcador de chá e escreve o capítulo seguinte do próprio punho. Nele, a vilã janta bem e dorme cedo."
