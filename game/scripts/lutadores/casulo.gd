extends RefCounted
## DADOS (so constantes; nao cite Fighter, Golpes nem Roster aqui).
const DATA := {
	"id": "casulo", "name": "GU BON-SIK", "title": "O Vizinho do 604", "rank": "ZELADOR MEIO MONSTRO",
	"style": "fists", "color": Color(0.55, 0.85, 0.35), "hp": 1200.0, "speed": 4.2, "power": 0.93, "throw_back": true,
	"special": "Braço Comprido", "special2": "Casca Grossa", "ult": "Reunião de Condomínio", "stats": [5, 1, 3],
	"desc": "Zelador há vinte anos, desejou nunca mais ouvir reclamação. Metade virou monstro; a outra ainda rega a planta do hall.",
	"special_desc": "O braço monstro estica até longe, agarra e traz o rival de volta.",
	"special2_desc": "Endurece: aguenta golpes sem recuar e brota espinhos em volta.",
	"ult_desc": "O prédio cai em cima do rival: portas, geladeira e elevador.",
}
const HEAD := Vector2(122, 92)       # centro do rosto no 1o quadro parado (recorte 40x40)
const RANGES := [Vector2(1.6, 6.2), Vector2(0.0, 2.2)]  # distancias em que a CPU usa especial e segunda
const TESTE := {"especial": 4.5, "especial2": 1.3}
const SONS := ["casulo_ding", "casulo_casca"]
const MOVES := {
	# tapa, cabecada, dois punhos no chao
	"light1": [0.10, 0.08, 0.17, {"dmg": 38, "lunge": 0.4, "cancel": "C1", "sfx": "hit_heavy"}],
	"light2": [0.12, 0.08, 0.19, {"dmg": 44, "lunge": 0.6, "cancel": "C2", "sfx": "hit_heavy"}],
	"light3": [0.15, 0.09, 0.25, {"dmg": 54, "lunge": 0.6, "kb": 2.0, "stun": 0.46, "cancel": "C3", "sfx": "hit_heavy"}],
	"heavy": [0.21, 0.09, 0.32, {"dmg": 80, "lunge": 0.5, "kb": 2.6, "stun": 0.55, "launch": 6.8, "hitstop": 0.12, "cancel": "CH", "sfx": "hit_heavy"}],
	"fwd": [0.24, 0.20, 0.32, {"dmg": 88, "lunge": 2.4, "kb": 6.0, "stun": 0.55, "hitstop": 0.13, "cancel": "CH", "sfx": "hit_heavy"}],
	"low": [0.17, 0.12, 0.30, {"dmg": 56, "lunge": 0.4, "kb": 1.8, "launch": 4.4, "hitstop": 0.09, "cancel": "CH", "sfx": "hit_heavy"}],
	"air": [0.10, 0.30, 0.10, {"dmg": 54, "kb": 2.0, "sfx": "hit_heavy"}],
	"special": [0.24, 0.52, 0.30, {"cost": 25.0, "events": [[0.22, "ev_braco"]], "cancel": "CS"}],
	"special2": [0.14, 0.56, 0.22, {"armor": true, "cost": 25.0, "events": [[0.12, "ev_casca"]], "cancel": "CS"}],
	# a volta e a cena inteira: ruge, salta e bate com os dois bracos (veja tick em casulo_efeitos.gd)
	"ult": [0.5, 0.1, 2.5, {"cost": 100.0, "events": [[0.5, "ev_reuniao"]]}],
}
const STAGE := {"id": "condominio", "name": "Condomínio das Raízes", "desc": "Bloco B, térreo. O elevador está em manutenção desde sempre.", "music": "condominio"}
const ARENA := {"floor": "piso_pedra", "tint": Color(0.44, 0.54, 0.48), "wet": 0.32, "sink": 22, "flicker": 0.22,
	"amb": Color(0.55, 0.68, 0.6), "sun": Color(1.0, 0.8, 0.5), "sun_e": 0.65, "ang": Vector3(-50, 12, 0),
	"sprite": [Color(0.94, 1.0, 0.95), Color(1.0, 0.7, 0.25), 1.0, 0.8], "fx": "embers", "fxc": Color(1.0, 0.72, 0.25)}
const MOTIVE := "O sino toca fora do horário permitido pelo regimento interno. Bon-sik subiu para entregar a advertência em mãos."
const TAUNT := "Boa noite, vizinho. Desculpe incomodar, mas já passou das dez. E o senhor pisou na planta do hall."
const REPLY := "Prometo não fazer barulho. O braço, infelizmente, não prometeu nada."
const ENDING := "Bon-sik entrega a multa a So-ri, que pede desculpas e parcela em três vezes. O sino ganha horário de silêncio, o monstro ganha uma vaga no conselho, e a planta do hall, enfim, floresce."
