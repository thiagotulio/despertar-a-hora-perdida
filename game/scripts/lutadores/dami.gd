extends RefCounted
## DADOS (so constantes; nao cite Fighter, Golpes nem Roster aqui).
const DATA := {
	"id": "dami", "name": "OH DA-MI", "title": "A Ladra de Relíquias", "rank": "ARQUEÓLOGA",
	"style": "whip", "color": Color(0.1, 0.9, 0.7), "hp": 1105.0, "speed": 5.3, "power": 1.05, "throw_back": false,
	"special": "Relíquia Surpresa", "special2": "Gancho", "ult": "Maldição do Faraó", "stats": [3, 4, 5],
	"desc": "Jura que não rouba: resgata. Depois vende tudo e troca de país. Doze museus têm a foto dela na entrada, sorrindo.",
	"special_desc": "Ídolo que rola, máscara que volta ou ânfora de areia, nessa ordem.",
	"special2_desc": "Balança no chicote e chuta na descida.",
	"ult_desc": "Um sarcófago engole o rival e explode em ouro.",
}
const HEAD := Vector2(133, 105)      # centro do rosto no 1o quadro parado (recorte 40x40)
const RANGES := [Vector2(1.8, 6.0), Vector2(2.4, 5.4)]  # distancias em que a CPU usa especial e segunda
const TESTE := {"especial2": 4.0}
const SONS := ["dami_chicote", "dami_tampa", "dami_ouro"]
const MOVES := {
	"light1": [0.07, 0.06, 0.14, {"dmg": 31, "lunge": 0.35, "cancel": "C1"}],
	"light2": [0.09, 0.07, 0.16, {"dmg": 38, "lunge": 0.35, "cancel": "C2", "sfx": "slash_hit"}],
	"light3": [0.12, 0.09, 0.22, {"dmg": 48, "lunge": 0.2, "kb": 1.8, "stun": 0.44, "cancel": "C3", "sfx": "slash_hit"}],
	"heavy": [0.17, 0.09, 0.28, {"dmg": 74, "lunge": 0.35, "kb": 2.4, "stun": 0.5, "launch": 7.3, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	"fwd": [0.19, 0.12, 0.30, {"dmg": 70, "lunge": 0.7, "kb": 4.6, "stun": 0.5, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	"low": [0.14, 0.11, 0.26, {"dmg": 50, "lunge": 0.25, "kb": 1.3, "launch": 4.4, "hitstop": 0.07, "cancel": "CH", "sfx": "slash_hit"}],
	"air": [0.09, 0.28, 0.10, {"dmg": 46, "kb": 2.0, "sfx": "slash_hit"}],
	"special": [0.26, 0.08, 0.30, {"cost": 25.0, "events": [[0.24, "ev_a"]], "cancel": "CS"}],
	"special2": [0.34, 0.60, 0.24, {"dmg": 82, "kb": 3.4, "stun": 0.55, "launch": 5.5, "hitstop": 0.12, "cost": 25.0, "float": true, "events": [[0.14, "ev_hook"]]}],
	"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_tomb"]]}],
}
const STAGE := {"id": "tumba", "name": "Tumba Dourada", "desc": "Soterrada há mil anos. Da-mi já deixou a porta aberta.", "music": "tumba"}
const ARENA := {"floor": "piso_pedra", "tint": Color(0.66, 0.50, 0.32), "wet": 0.16, "sink": 22, "flicker": 0.08,
	"amb": Color(0.78, 0.64, 0.46), "sun": Color(1.0, 0.88, 0.6), "sun_e": 0.72, "ang": Vector3(-58, 6, 0),
	"sprite": [Color(1.0, 0.95, 0.86), Color(1.0, 0.82, 0.42), 1.0, 0.85], "fx": "motes", "fxc": Color(1.0, 0.88, 0.5)}
const MOTIVE := "O sino do campanário é a relíquia mais valiosa do mundo. Da-mi já tem comprador, frete e identidade falsa."
const TAUNT := "Roubar? Eu resgato. Aliás, bonito esse seu relógio. Quer que eu resgate também?"
const REPLY := "Seja breve. Tem um museu inteiro atrás de mim, e eles correm."
const ENDING := "Da-mi vende o sino. Na primeira badalada, o comprador perde uma hora e esquece que comprou. Ela já o vendeu onze vezes, e a cidade nunca mais perdeu nada."
