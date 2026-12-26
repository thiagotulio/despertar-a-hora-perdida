extends RefCounted
## DADOS (so constantes; nao cite Fighter, Golpes nem Roster aqui).
const DATA := {
	"id": "ryu", "name": "KANG RYU-JIN", "title": "O Rei da Transmissão", "rank": "STREAMER ENDIVIDADO",
	"style": "fists", "color": Color(1.0, 0.3, 0.9), "hp": 1010.0, "speed": 5.5, "power": 1.0, "throw_back": false,
	"special": "Drone na Cara", "special2": "Chuva de Presentes", "ult": "Viralizou", "stats": [3, 5, 3],
	"desc": "Transmite as próprias brigas ao vivo e narra tudo, inclusive as surras que leva. Deve três meses de aluguel e aceita curtidas como entrada.",
	"special_desc": "O drone voa em zigue-zague, bate e tira uma foto que deixa tonto.",
	"special2_desc": "A audiência manda três presentes sorteados: coração, foguete ou patinho.",
	"ult_desc": "A tela enche de comentários e uma horda de fãs atropela o rival.",
}
const HEAD := Vector2(124, 107)      # centro do rosto no 1o quadro parado (recorte 40x40)
const RANGES := [Vector2(1.6, 6.5), Vector2(1.5, 8.0)]  # distancias em que a CPU usa especial e segunda
const TESTE := {"especial": 4.2}                    # distancia do rival no --filme, se o golpe pedir: {"especial2": 1.2}
const SONS := ["ryu_flash", "ryu_pato", "ryu_plateia"]
const MOVES := {
	# chute na canela, joelhada e pau de selfie na cara
	"light1": [0.08, 0.06, 0.14, {"dmg": 31, "lunge": 0.35, "cancel": "C1"}],
	"light2": [0.09, 0.07, 0.16, {"dmg": 38, "lunge": 0.45, "cancel": "C2", "sfx": "hit_heavy"}],
	"light3": [0.12, 0.08, 0.22, {"dmg": 45, "lunge": 0.4, "kb": 1.9, "stun": 0.42, "cancel": "C3", "sfx": "slash_hit"}],
	"heavy": [0.17, 0.09, 0.30, {"dmg": 70, "lunge": 0.45, "kb": 2.6, "stun": 0.5, "launch": 7.2, "hitstop": 0.1, "cancel": "CH", "sfx": "hit_heavy"}],
	# chute voador
	"fwd": [0.20, 0.16, 0.30, {"dmg": 76, "lunge": 2.2, "kb": 4.8, "stun": 0.52, "hitstop": 0.1, "cancel": "CH", "sfx": "hit_heavy"}],
	"low": [0.13, 0.11, 0.26, {"dmg": 47, "lunge": 0.6, "kb": 1.6, "launch": 4.3, "hitstop": 0.07, "cancel": "CH"}],
	"air": [0.08, 0.30, 0.10, {"dmg": 46, "kb": 2.0, "sfx": "hit_heavy"}],
	"special": [0.24, 0.08, 0.30, {"cost": 25.0, "events": [[0.24, "ev_drone"]], "cancel": "CS"}],
	"special2": [0.24, 0.10, 0.30, {"cost": 25.0, "events": [[0.22, "ev_presentes"]], "cancel": "CS"}],
	"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_viral"]]}],
}
const STAGE := {"id": "estudio", "name": "Beco ao Vivo", "desc": "O estúdio de Ryu-jin. O aluguel é do beco inteiro, e está atrasado.", "music": "estudio"}
const ARENA := {"floor": "piso_pedra", "tint": Color(0.44, 0.34, 0.56), "wet": 0.46, "sink": 24, "flicker": 0.12,
	"amb": Color(0.68, 0.54, 0.84), "sun": Color(1.0, 0.78, 0.92), "sun_e": 0.7, "ang": Vector3(-50, 18, 0),
	"sprite": [Color(0.97, 0.93, 1.0), Color(1.0, 0.45, 0.85), 1.0, 0.8], "fx": "motes", "fxc": Color(1.0, 0.6, 0.9)}
const MOTIVE := "A live de Ryu-jin cai toda noite, por exatamente uma hora. Os inscritos querem reembolso, e ele já gastou o dinheiro."
const TAUNT := "Fala, chat! Hoje tem convidado surpresa. Ele ainda não sabe, mas vai apanhar ao vivo."
const REPLY := "Sorria! São doze mil pessoas assistindo. Tá bom, doze. Mas são fiéis."
const ENDING := "Ryu-jin transmite a hora perdida inteira, sem cortes: cinco milhões de espectadores. O dono do beco também assistiu, e aumentou o aluguel."
