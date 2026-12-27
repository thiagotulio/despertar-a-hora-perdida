extends RefCounted
## DADOS (so constantes; nao cite Fighter, Golpes nem Roster aqui).
const DATA := {
	"id": "mae", "name": "CHAE MAE-HWA", "title": "A Espada da Última Flor", "rank": "ESPADACHIM BEBERRONA",
	"style": "sword", "color": Color(1.0, 0.45, 0.65), "hp": 1050.0, "speed": 5.2, "power": 1.04, "throw_back": false,
	"special": "Passo da Pétala", "special2": "Gole", "ult": "Mil Flores", "stats": [3, 4, 4],
	"desc": "Mestra de um templo de espada falido. Fala como sábia, mas só pensa em bebida e bolinhos. Luta melhor torta do que reta.",
	"special_desc": "Solta pétalas que flutuam devagar e disparam todas juntas no rival.",
	"special2_desc": "Bebe da cabaça: por alguns segundos bate mais forte e, cambaleando, escapa sozinha do primeiro golpe.",
	"ult_desc": "Uma ameixeira gigante brota atrás do rival. Cada pétala que cai é um corte, e o último corta tudo.",
}
const HEAD := Vector2(98, 106)      # centro do rosto no 1o quadro parado (recorte 40x40)
const RANGES := [Vector2(1.5, 8.5), Vector2(2.6, 12.0)]  # distancias em que a CPU usa especial e segunda
const TESTE := {}                    # distancia do rival no --filme, se o golpe pedir: {"especial2": 1.2}
const SONS := ["mae_gole", "mae_petalas", "mae_corte"]
const MOVES := {
	"light1": [0.08, 0.06, 0.15, {"dmg": 33, "lunge": 0.35, "cancel": "C1", "sfx": "slash_hit"}],
	"light2": [0.10, 0.07, 0.17, {"dmg": 39, "lunge": 0.35, "cancel": "C2", "sfx": "slash_hit"}],
	# giro completo: a lamina passa duas vezes
	"light3": [0.13, 0.10, 0.23, {"dmg": 47, "lunge": 0.45, "kb": 2.0, "stun": 0.42, "cancel": "C3", "sfx": "slash_hit"}],
	"heavy": [0.18, 0.09, 0.30, {"dmg": 71, "lunge": 0.4, "kb": 2.6, "stun": 0.5, "launch": 7.2, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	# estocada longa: tropeca para a frente e finge que foi de proposito
	"fwd": [0.21, 0.13, 0.30, {"dmg": 76, "lunge": 1.9, "kb": 4.8, "stun": 0.55, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	"low": [0.14, 0.11, 0.27, {"dmg": 49, "lunge": 0.4, "kb": 1.4, "launch": 4.4, "hitstop": 0.07, "cancel": "CH", "sfx": "slash_hit"}],
	"air": [0.08, 0.30, 0.10, {"dmg": 47, "kb": 2.0, "sfx": "slash_hit"}],
	# o floreio da lamina corta de leve e segura quem esta perto ate as petalas chegarem
	"special": [0.26, 0.08, 0.32, {"dmg": 12, "kb": 0.3, "stun": 0.8, "sfx": "slash_hit", "cost": 25.0, "events": [[0.24, "ev_petalas"]], "cancel": "CS"}],
	"special2": [0.30, 0.22, 0.20, {"clip": "gole", "cost": 25.0, "events": [[0.10, "ev_gole"], [0.42, "ev_bebada"]], "cancel": "CS"}],
	"ult": [0.5, 0.1, 2.2, {"cost": 100.0, "events": [[0.5, "ev_mil_flores"]]}],
}
const STAGE := {"id": "ameixeiras", "name": "Templo das Ameixeiras", "desc": "Telhado furado, vista linda e mais jarros do que alunos.", "music": "ameixeiras"}
const ARENA := {"floor": "piso_pedra", "tint": Color(0.66, 0.70, 0.80), "wet": 0.18, "sink": 24, "flicker": 0.05,
	"amb": Color(0.80, 0.68, 0.78), "sun": Color(1.0, 0.82, 0.66), "sun_e": 0.75, "ang": Vector3(-42, 26, 0),
	"sprite": [Color(1.0, 0.95, 0.95), Color(1.0, 0.68, 0.62), -1.0, 0.8], "fx": "petals", "fxc": Color(1.0, 0.55, 0.72)}
const MOTIVE := "A hora que some toda noite é justamente a hora em que a taverna abre. Para Mae-hwa, isso já é caso de guerra."
const TAUNT := "O sábio não luta. O sábio aposta uma jarra de vinho de ameixa e depois luta."
const REPLY := "A flor cai sem pressa, jovem. Já eu estou com pressa: a taverna fecha."
const ENDING := "Mae-hwa devolve a hora perdida e chega à taverna no minuto em que ela abre. A fama enche o templo de alunos. A primeira lição é carregar jarros; a segunda, buscar os bolinhos."
