extends RefCounted
## DADOS (so constantes; nao cite Fighter, Golpes nem Roster aqui).
const DATA := {
	"id": "nano", "name": "JIN MU-GYEOL", "title": "O Herdeiro de Metal", "rank": "MESTRE DE SEITA 7.0",
	"style": "scythe", "color": Color(0.65, 1.0, 0.2), "hp": 1020.0, "speed": 5.0, "power": 1.0, "throw_back": false,
	"special": "Enxame", "special2": "Cópia de Segurança", "ult": "Atualização Total", "stats": [5, 3, 4],
	"desc": "Herdou uma seita milenar e uma IA mal-educada na cabeça. É ela quem escolhe a arma que o braço dele vira.",
	"special_desc": "Nanitos perseguem o rival, grudam e mordem várias vezes.",
	"special2_desc": "Deixa um holograma. De novo: volta batendo.",
	"ult_desc": "Armadura de metal e um punho gigante que desce do céu.",
}
const HEAD := Vector2(113, 104)      # centro do rosto no 1o quadro parado (recorte 40x40)
const RANGES := [Vector2(1.5, 6.5), Vector2(0.6, 1.9)]  # distancias em que a CPU usa especial e segunda
const TESTE := {"especial2": 1.4}    # distancia do rival no --filme, se o golpe pedir
const SONS := ["nano_enxame", "nano_copia", "nano_metal"]  # nomes de .wav proprios em game/assets/audio
const MOVES := {
	"light1": [0.08, 0.07, 0.15, {"dmg": 33, "lunge": 0.35, "cancel": "C1", "sfx": "hit_light"}],
	# estaca
	"light2": [0.10, 0.07, 0.17, {"dmg": 39, "lunge": 0.35, "cancel": "C2", "sfx": "slash_hit"}],
	"light3": [0.12, 0.08, 0.23, {"dmg": 48, "lunge": 0.45, "kb": 2.0, "stun": 0.42, "cancel": "C3", "sfx": "hit_heavy"}],
	# lamina larga
	"heavy": [0.18, 0.09, 0.30, {"dmg": 72, "lunge": 0.4, "kb": 2.6, "stun": 0.5, "launch": 7.2, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	# chicote
	"fwd": [0.21, 0.14, 0.30, {"dmg": 76, "lunge": 1.3, "kb": 4.8, "stun": 0.55, "hitstop": 0.1, "cancel": "CH", "sfx": "slash_hit"}],
	# serra: tres dentadas rapidas rente ao chao
	"low": [0.15, 0.20, 0.25, {"dmg": 18, "lunge": 0.5, "kb": 0.4, "stun": 0.3, "hits": 3, "rehit": 0.06, "last_launch": 4.4, "last_kb": 1.4, "hitstop": 0.035, "cancel": "CH", "sfx": "nano_metal"}],
	# martelo
	"air": [0.08, 0.30, 0.10, {"dmg": 48, "kb": 2.0, "sfx": "hit_heavy"}],
	"special": [0.22, 0.08, 0.32, {"cost": 25.0, "events": [[0.20, "ev_enxame"]], "cancel": "CS"}],
	"special2": [0.18, 0.10, 0.24, {"dmg": 36, "kb": 2.4, "stun": 0.45, "hitstop": 0.08, "cost": 25.0, "events": [[0.10, "ev_copia"]], "cancel": "CS", "sfx": "nano_metal"}],
	"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_atualizacao"]]}],
}
const STAGE := {"id": "laboratorio", "name": "Templo Versão 7.0", "desc": "Mil anos de tradição e nenhum cabo organizado.", "music": "laboratorio"}
const ARENA := {"floor": "piso_pedra", "tint": Color(0.46, 0.44, 0.50), "wet": 0.34, "sink": 24, "flicker": 0.1,
	"amb": Color(0.5, 0.72, 0.62), "sun": Color(0.8, 1.0, 0.8), "sun_e": 0.7, "ang": Vector3(-50, 18, 0),
	"sprite": [Color(0.93, 1.0, 0.95), Color(0.55, 1.0, 0.4), 1.0, 0.8], "fx": "motes", "fxc": Color(0.6, 1.0, 0.35)}
const MOTIVE := "Toda noite a IA de Mu-gyeol trava por uma hora e pede para reiniciar. O suporte técnico, dizem, fica no campanário."
const TAUNT := "Ela analisou a sua guarda e está rindo. Eu pedi para não rir. Ela aumentou o volume."
const REPLY := "Atualização disponível? Agora não. Eu disse agora NÃO. Desculpe, não era com você."
const ENDING := "O sino era o servidor: cada badalada reiniciava a cidade inteira. Mu-gyeol desliga, espera dez segundos e liga de novo. Funciona. A IA pede cinco estrelas de avaliação."
