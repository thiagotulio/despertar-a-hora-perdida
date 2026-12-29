class_name Golpes
## Golpes de cada lutador. O alcance nao fica aqui: sai do desenho (veja Fighter.strike_hit).
## Cada linha: [preparo, impacto, volta, {extras}], em segundos.
## clip: outro desenho; lunge: quanto anda; hits/rehit: varios acertos; launch: joga para cima;
## fin: o ultimo acerto usa o desenho da volta; wall: quica na parede; events: chama ev_* em scripts/lutadores/<id>_efeitos.gd.

const C1 := ["light2", "heavy", "fwd", "low", "back", "special", "special2", "ult"]
const C2 := ["light3", "heavy", "fwd", "low", "back", "special", "special2", "ult"]
const C3 := ["heavy", "fwd", "low", "back", "special", "special2", "ult"]
const CH := ["special", "special2", "ult"]
const CS := ["ult"]

const BASE := {"dmg": 0.0, "kb": 1.4, "stun": 0.3, "launch": 0.0, "hitstop": 0.06, "cancel": [], "sfx": "hit_light"}

const LIST := {
	"seo": {
		"light1": [0.06, 0.06, 0.13, {"dmg": 30, "lunge": 0.4, "cancel": C1}],
		"light2": [0.08, 0.06, 0.15, {"dmg": 36, "lunge": 0.45, "cancel": C2}],
		"light3": [0.10, 0.08, 0.20, {"dmg": 44, "lunge": 0.5, "kb": 1.8, "stun": 0.42, "cancel": C3}],
		"heavy": [0.16, 0.08, 0.30, {"dmg": 68, "lunge": 0.5, "kb": 2.5, "stun": 0.5, "launch": 7.5, "hitstop": 0.1, "cancel": CH}],
		# corre rente ao chao e atravessa a guarda aberta com as duas laminas
		"fwd": [0.16, 0.14, 0.26, {"dmg": 34, "lunge": 2.3, "kb": 2.4, "stun": 0.46, "hits": 2, "rehit": 0.09, "last_kb": 4.5, "hitstop": 0.07, "cancel": CH}],
		"low": [0.11, 0.10, 0.24, {"dmg": 46, "lunge": 0.9, "kb": 1.6, "launch": 4.2, "hitstop": 0.07, "cancel": CH}],
		"air": [0.07, 0.30, 0.10, {"dmg": 46, "kb": 2.0}],
		"special": [0.32, 0.10, 0.30, {"dmg": 90, "kb": 3.0, "stun": 0.55, "hitstop": 0.12, "cost": 25.0, "events": [[0.0, "ev_vanish"], [0.2, "ev_teleport"]], "cancel": CS}],
		"special2": [0.16, 0.12, 0.26, {"cost": 25.0, "events": [[0.16, "ev_letters"]], "cancel": CS}],
		"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_army"]]}],
	},
	"yoon": {
		"light1": [0.08, 0.06, 0.15, {"dmg": 32, "lunge": 0.25, "cancel": C1}],
		"light2": [0.10, 0.07, 0.17, {"dmg": 38, "lunge": 0.3, "cancel": C2}],
		"light3": [0.12, 0.07, 0.22, {"dmg": 46, "lunge": 0.6, "kb": 2.2, "stun": 0.42, "cancel": C3, "sfx": "hit_heavy"}],
		"heavy": [0.19, 0.08, 0.30, {"dmg": 70, "lunge": 0.4, "kb": 3.0, "stun": 0.5, "launch": 7.0, "hitstop": 0.1, "cancel": CH, "sfx": "hit_heavy"}],
		"fwd": [0.24, 0.12, 0.30, {"dmg": 82, "lunge": 1.3, "kb": 5.0, "stun": 0.55, "hitstop": 0.11, "cancel": CH, "sfx": "hit_heavy"}],
		"low": [0.15, 0.10, 0.27, {"dmg": 50, "lunge": 0.4, "kb": 1.8, "launch": 4.4, "hitstop": 0.07, "cancel": CH}],
		"air": [0.08, 0.30, 0.10, {"dmg": 46, "kb": 2.0}],
		"special": [0.28, 0.05, 0.32, {"cost": 25.0, "events": [[0.26, "ev_orb"]], "cancel": CS}],
		"special2": [0.30, 0.10, 0.36, {"cost": 25.0, "events": [[0.28, "ev_geyser"]], "cancel": CS}],
		"ult": [0.55, 0.9, 0.5, {"cost": 100.0, "events": [[0.55, "ev_beam"]]}],
	},
	"do": {
		"light1": [0.08, 0.06, 0.15, {"dmg": 34, "lunge": 0.3, "cancel": C1}],
		"light2": [0.10, 0.06, 0.17, {"dmg": 40, "lunge": 0.35, "cancel": C2}],
		"light3": [0.11, 0.07, 0.22, {"dmg": 48, "lunge": 0.4, "kb": 1.9, "stun": 0.42, "cancel": C3}],
		"heavy": [0.20, 0.08, 0.32, {"dmg": 80, "lunge": 0.5, "kb": 3.2, "stun": 0.55, "launch": 6.0, "hitstop": 0.12, "cancel": CH, "sfx": "hit_heavy"}],
		"fwd": [0.20, 0.12, 0.30, {"dmg": 78, "lunge": 1.7, "kb": 5.0, "stun": 0.55, "hitstop": 0.11, "cancel": CH}],
		"low": [0.13, 0.09, 0.26, {"dmg": 52, "lunge": 0.5, "kb": 1.6, "launch": 4.2, "hitstop": 0.07, "cancel": CH}],
		"air": [0.08, 0.30, 0.10, {"dmg": 50, "kb": 2.2}],
		"special": [0.30, 0.05, 0.35, {"cost": 25.0, "events": [[0.28, "ev_wave"]], "cancel": CS}],
		"special2": [0.30, 0.12, 0.30, {"cost": 25.0, "events": [[0.28, "ev_clock"]], "cancel": CS}],
		"ult": [0.5, 0.1, 1.8, {"cost": 100.0, "events": [[0.5, "ev_stars"]]}],
	},
	"park": {
		"light1": [0.07, 0.06, 0.14, {"dmg": 36, "lunge": 0.45, "cancel": C1}],
		"light2": [0.08, 0.06, 0.16, {"dmg": 42, "lunge": 0.5, "cancel": C2}],
		"light3": [0.10, 0.07, 0.22, {"dmg": 46, "lunge": 0.45, "kb": 1.8, "stun": 0.42, "cancel": C3, "sfx": "hit_heavy"}],
		"heavy": [0.17, 0.08, 0.30, {"dmg": 72, "lunge": 0.55, "kb": 3.0, "stun": 0.5, "launch": 6.5, "hitstop": 0.11, "cancel": CH, "sfx": "hit_heavy"}],
		"fwd": [0.19, 0.12, 0.28, {"dmg": 80, "lunge": 1.8, "kb": 6.0, "stun": 0.55, "hitstop": 0.12, "cancel": CH, "sfx": "hit_heavy"}],
		"low": [0.10, 0.09, 0.24, {"dmg": 50, "lunge": 0.7, "kb": 1.2, "stun": 0.5, "hitstop": 0.08, "launch": 4.2, "cancel": CH, "sfx": "hit_heavy"}],
		"air": [0.07, 0.30, 0.10, {"dmg": 50, "kb": 2.2, "sfx": "hit_heavy"}],
		"special": [0.10, 0.50, 0.22, {"alt": true, "rehit": 0.085, "hits": 5, "dmg": 19, "lunge": 2.6, "kb": 0.6, "stun": 0.35, "last_kb": 4.5, "cost": 25.0, "cancel": CS, "hitstop": 0.04}],
		"special2": [0.09, 0.20, 0.42, {"dmg": 40, "hits": 2, "rehit": 0.1, "lunge": 0.7, "kb": 1.0, "stun": 0.5, "launch": 7.0, "last_launch": 9.5, "rise": 6.5, "armor": true, "cost": 25.0, "hitstop": 0.09, "cancel": CS, "sfx": "hit_heavy"}],
		"ult": [0.45, 1.0, 0.45, {"alt": true, "fin": true, "rehit": 0.085, "hits": 10, "dmg": 24, "dash": 16.0, "kb": 0.2, "stun": 0.45, "last_launch": 10.0, "last_dmg": 80, "last_kb": 3.0, "cost": 100.0, "hitstop": 0.035, "sfx": "hit_heavy"}],
	},
	"sori": {
		"light1": [0.086, 0.06, 0.153, {"dmg": 38, "lunge": 0.25, "cancel": C1, "sfx": "hit_heavy"}],
		"light2": [0.108, 0.07, 0.173, {"dmg": 45, "lunge": 0.3, "cancel": C2, "sfx": "hit_heavy"}],
		"light3": [0.13, 0.07, 0.224, {"dmg": 54, "lunge": 0.5, "kb": 2.2, "stun": 0.42, "cancel": C3, "sfx": "hit_heavy"}],
		"heavy": [0.205, 0.08, 0.306, {"dmg": 80, "lunge": 0.4, "kb": 3.0, "stun": 0.5, "launch": 7.0, "hitstop": 0.1, "cancel": CH, "sfx": "hit_heavy"}],
		# giro completo do malho na ponta do cabo: o golpe corpo a corpo mais longo do jogo
		"fwd": [0.24, 0.24, 0.32, {"dmg": 46, "lunge": 2.1, "kb": 1.4, "stun": 0.5, "hits": 2, "rehit": 0.12, "last_kb": 6.5, "hitstop": 0.09, "cancel": CH, "sfx": "hit_heavy"}],
		"low": [0.17, 0.12, 0.30, {"dmg": 58, "lunge": 0.4, "kb": 2.0, "launch": 4.6, "hitstop": 0.09, "cancel": CH, "sfx": "hit_heavy"}],
		"air": [0.086, 0.30, 0.10, {"dmg": 54, "kb": 2.0, "sfx": "hit_heavy"}],
		"air3": [0.16, 0.24, 0.12, {"clip": "airh", "dmg": 74, "kb": 9.0, "launch": 3.0, "hitstop": 0.13, "wall": true, "sfx": "hit_heavy"}],
		"special": [0.34, 0.06, 0.40, {"dmg": 60, "kb": 2.0, "stun": 0.4, "cost": 25.0, "events": [[0.34, "ev_toll"]], "cancel": CS, "sfx": "hit_heavy"}],
		# arremessa o malho, que vai longe e volta girando
		"special2": [0.24, 0.10, 0.50, {"cost": 25.0, "events": [[0.24, "ev_hammer"]], "cancel": CS}],
		"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_bell"]]}],
	},
	"cheol": {
		"light1": [0.10, 0.07, 0.17, {"dmg": 42, "lunge": 0.4, "cancel": C1, "sfx": "slash_hit"}],
		"light2": [0.10, 0.07, 0.18, {"dmg": 46, "lunge": 0.6, "cancel": C2, "sfx": "hit_heavy"}],
		"light3": [0.14, 0.08, 0.24, {"dmg": 56, "lunge": 0.5, "kb": 2.2, "stun": 0.44, "cancel": C3, "sfx": "hit_heavy"}],
		"heavy": [0.20, 0.09, 0.32, {"dmg": 82, "lunge": 0.5, "kb": 3.0, "stun": 0.55, "launch": 6.6, "hitstop": 0.12, "cancel": CH, "sfx": "hit_heavy"}],
		"fwd": [0.28, 0.12, 0.34, {"dmg": 100, "lunge": 1.4, "kb": 5.5, "stun": 0.6, "hitstop": 0.14, "cancel": CH, "sfx": "hit_heavy"}],
		"low": [0.17, 0.11, 0.30, {"dmg": 58, "lunge": 0.5, "kb": 1.8, "launch": 4.4, "hitstop": 0.09, "cancel": CH, "sfx": "hit_heavy"}],
		"air": [0.09, 0.30, 0.10, {"dmg": 54, "kb": 2.2, "sfx": "hit_heavy"}],
		"special": [0.30, 0.08, 0.36, {"dmg": 40, "kb": 1.4, "stun": 0.5, "cost": 25.0, "events": [[0.30, "ev_forge"]], "cancel": CS, "sfx": "hit_heavy"}],
		"special2": [0.24, 0.10, 0.18, {"clip": "tempera", "cost": 25.0, "events": [[0.24, "ev_temper"]], "cancel": CS}],
		"ult": [0.5, 0.1, 1.8, {"cost": 100.0, "events": [[0.5, "ev_masterpiece"]]}],
	},
	"elia": {
		"light1": [0.08, 0.06, 0.14, {"dmg": 31, "lunge": 0.35, "cancel": C1, "sfx": "slash_hit"}],
		"light2": [0.09, 0.08, 0.17, {"dmg": 38, "lunge": 0.4, "cancel": C2, "sfx": "hit_heavy"}],
		"light3": [0.12, 0.08, 0.22, {"dmg": 46, "lunge": 0.45, "kb": 2.0, "stun": 0.42, "cancel": C3, "sfx": "slash_hit"}],
		"heavy": [0.18, 0.09, 0.30, {"dmg": 70, "lunge": 0.4, "kb": 2.6, "stun": 0.5, "launch": 7.2, "hitstop": 0.1, "cancel": CH, "sfx": "slash_hit"}],
		"fwd": [0.17, 0.12, 0.30, {"dmg": 74, "lunge": 1.9, "kb": 4.6, "stun": 0.55, "hitstop": 0.1, "cancel": CH, "sfx": "slash_hit"}],
		"low": [0.15, 0.11, 0.26, {"dmg": 48, "lunge": 0.4, "kb": 1.6, "launch": 4.2, "hitstop": 0.07, "cancel": CH, "sfx": "slash_hit"}],
		"air": [0.08, 0.30, 0.10, {"dmg": 46, "kb": 2.0, "sfx": "slash_hit"}],
		"special": [0.26, 0.08, 0.30, {"cost": 25.0, "events": [[0.26, "ev_ice"]], "cancel": CS}],
		"special2": [0.16, 0.14, 0.26, {"clip": "fwd", "dmg": 78, "kb": 2.0, "stun": 0.55, "launch": 5.0, "hitstop": 0.12, "cost": 25.0, "events": [[0.10, "ev_bolt"]], "cancel": CS, "sfx": "slash_hit"}],
		"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_crowns"]]}],
	},
	"theo": {
		"light1": [0.08, 0.06, 0.15, {"dmg": 33, "lunge": 0.3, "cancel": C1, "sfx": "hit_heavy"}],
		"light2": [0.10, 0.07, 0.17, {"dmg": 39, "lunge": 0.35, "cancel": C2, "sfx": "hit_heavy"}],
		"light3": [0.12, 0.08, 0.23, {"dmg": 48, "lunge": 0.4, "kb": 2.2, "stun": 0.42, "cancel": C3, "sfx": "hit_heavy"}],
		"heavy": [0.18, 0.09, 0.30, {"dmg": 72, "lunge": 0.4, "kb": 2.8, "stun": 0.5, "launch": 7.0, "hitstop": 0.1, "cancel": CH, "sfx": "hit_heavy"}],
		"fwd": [0.24, 0.12, 0.32, {"dmg": 84, "lunge": 1.3, "kb": 5.2, "stun": 0.55, "hitstop": 0.12, "cancel": CH, "sfx": "hit_heavy"}],
		"low": [0.15, 0.11, 0.27, {"dmg": 50, "lunge": 0.4, "kb": 1.8, "launch": 4.4, "hitstop": 0.08, "cancel": CH, "sfx": "hit_heavy"}],
		"air": [0.08, 0.30, 0.10, {"dmg": 48, "kb": 2.0, "sfx": "hit_heavy"}],
		"special": [0.26, 0.08, 0.32, {"cost": 25.0, "events": [[0.26, "ev_wall"]], "cancel": CS}],
		"special2": [0.24, 0.08, 0.30, {"clip": "entulho", "cost": 25.0, "events": [[0.24, "ev_barrel"]], "cancel": CS}],
		"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_wrecking"]]}],
	},
	"gato": {
		"light1": [0.08, 0.06, 0.14, {"dmg": 34, "lunge": 0.35, "cancel": C1, "sfx": "slash_hit"}],
		"light2": [0.10, 0.07, 0.17, {"dmg": 40, "lunge": 0.35, "cancel": C2, "sfx": "slash_hit"}],
		# barrigada
		"light3": [0.13, 0.08, 0.22, {"dmg": 50, "lunge": 0.5, "kb": 2.0, "stun": 0.44, "cancel": C3, "sfx": "hit_heavy"}],
		"heavy": [0.18, 0.09, 0.30, {"dmg": 72, "lunge": 0.4, "kb": 2.8, "stun": 0.5, "launch": 7.0, "hitstop": 0.1, "cancel": CH, "sfx": "choque"}],
		# vira bola e rola por cima do rival
		"fwd": [0.18, 0.34, 0.26, {"dmg": 30, "lunge": 2.9, "kb": 0.8, "stun": 0.45, "hits": 3, "rehit": 0.09, "last_kb": 5.5, "hitstop": 0.06, "cancel": CH, "sfx": "choque"}],
		"low": [0.16, 0.10, 0.27, {"dmg": 52, "lunge": 0.4, "kb": 1.8, "launch": 4.4, "hitstop": 0.08, "cancel": CH, "sfx": "choque"}],
		"air": [0.08, 0.30, 0.10, {"dmg": 48, "kb": 2.0, "sfx": "slash_hit"}],
		"air3": [0.14, 0.26, 0.12, {"clip": "airh", "dmg": 66, "kb": 11.0, "launch": 4.0, "hitstop": 0.13, "wall": true, "sfx": "choque"}],
		"special": [0.28, 0.08, 0.32, {"cost": 25.0, "events": [[0.28, "ev_hairball"]], "cancel": CS}],
		"special2": [0.24, 1.0, 0.22, {"nap": true, "cost": 25.0, "events": [[0.0, "ev_yawn"], [0.24, "ev_nap"]]}],
		"ult": [0.55, 0.1, 2.0, {"cost": 100.0, "events": [[0.55, "ev_forma"]]}],
	},
	"nara": {
		"light1": [0.09, 0.07, 0.15, {"dmg": 34, "lunge": 0.3, "cancel": C1, "sfx": "slash_hit"}],
		"light2": [0.10, 0.07, 0.17, {"dmg": 40, "lunge": 0.35, "cancel": C2, "sfx": "slash_hit"}],
		"light3": [0.13, 0.09, 0.23, {"dmg": 48, "lunge": 0.4, "kb": 2.0, "stun": 0.42, "cancel": C3, "sfx": "slash_hit"}],
		"heavy": [0.18, 0.09, 0.30, {"dmg": 72, "lunge": 0.4, "kb": 2.6, "stun": 0.5, "launch": 7.2, "hitstop": 0.1, "cancel": CH, "sfx": "slash_hit"}],
		"fwd": [0.22, 0.18, 0.30, {"dmg": 42, "lunge": 1.6, "kb": 1.2, "stun": 0.5, "hits": 2, "rehit": 0.1, "last_kb": 5.0, "hitstop": 0.08, "cancel": CH, "sfx": "slash_hit"}],
		"low": [0.15, 0.11, 0.27, {"dmg": 50, "lunge": 0.4, "kb": 1.4, "launch": 4.4, "hitstop": 0.07, "cancel": CH, "sfx": "slash_hit"}],
		"air": [0.08, 0.30, 0.10, {"dmg": 48, "kb": 2.0, "sfx": "slash_hit"}],
		"special": [0.26, 0.08, 0.32, {"cost": 25.0, "events": [[0.26, "ev_harvest"]], "cancel": CS}],
		"special2": [0.24, 0.10, 0.24, {"clip": "invoca", "cost": 25.0, "events": [[0.22, "ev_shade"]], "cancel": CS}],
		"ult": [0.5, 0.1, 1.9, {"cost": 100.0, "events": [[0.5, "ev_reaper"]]}],
	},
}


static func make(row: Array) -> Dictionary:
	var m := BASE.duplicate()
	m.startup = row[0]
	m.active = row[1]
	m.recovery = row[2]
	m.merge(row[3], true)
	return m


static func moves_for(id: String) -> Dictionary:
	var mv := {}
	var rows: Dictionary = LIST[id] if LIST.has(id) else Roster.MODS[id].MOVES
	rows = rows.duplicate()
	rows.back = Assinatura.DADOS[id].golpe
	for n in rows:
		mv[n] = make(rows[n])
		if mv[n].cancel is String:  # nos arquivos de lutador: "C1", "C2", "C3", "CH" ou "CS"
			mv[n].cancel = {"C1": C1, "C2": C2, "C3": C3, "CH": CH, "CS": CS}[mv[n].cancel]
		if id in ["seo", "yoon", "do"] and mv[n].sfx == "hit_light":
			mv[n].sfx = "slash_hit"
	mv["throw"] = make([0.1, 0.07, 0.36, {"dmg": 95.0, "grab": 0.85, "kb": 5.0, "launch": 6.5, "hitstop": 0.12,
		"throw": true, "back": id in ["do", "park", "theo", "gato"] or Roster.MODS.has(id) and Roster.MODS[id].DATA.get("throw_back", false), "unblockable": true, "sfx": "hit_heavy"}])
	# no ar: fraco, fraco, forte. O forte joga longe e quica na parede
	mv["air2"] = mv.air.duplicate()
	mv["air2"].merge({"clip": "air", "startup": 0.06, "active": 0.22}, true)
	if not mv.has("air3"):
		mv["air3"] = mv.air.duplicate()
		mv["air3"].merge({"clip": "air", "startup": 0.12, "active": 0.22, "dmg": roundf(mv.air.dmg * 1.25), "kb": 13.0, "launch": 4.5,
			"hitstop": 0.12, "wall": true, "sfx": "hit_heavy"}, true)
	return mv
