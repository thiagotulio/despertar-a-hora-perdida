class_name SonsGolpe
extends RefCounted
## Escolhe o som de cada golpe pelo que encosta no rival (soco, chute, lamina, arma ou magia), da defesa e da queda.
## Os sons saem de ferramentas/sons_golpe/*.cjs. Cada grupo tem variacoes numeradas, sorteadas sem repetir a ultima.

const GRUPOS := {"soco_leve": 4, "soco_forte": 3, "vento_soco": 3, "chute_leve": 3, "chute_forte": 3, "vento_chute": 3,
	"queda": 3, "queda_forte": 2, "parede": 2, "aterrissa": 3, "defesa": 4, "defesa_forte": 2, "defesa_arma": 3, "agarra": 2, "escapa": 2, "slash": 3, "slash_hit": 3}
const FORTES := ["light3", "heavy", "fwd", "back", "air3", "throw"]
const COMUNS := ["hit_light", "hit_heavy", "slash_hit"]  # os outros sons (choque, metal...) sao proprios do lutador e continuam por cima
const TIPOS := {
	"seo": {"light1": "lamina", "light2": "lamina", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "chute", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "lamina", "special2": "lamina", "ult": "lamina", "throw": "soco"},
	"yoon": {"light1": "lamina", "light2": "lamina", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "magia", "special2": "magia", "ult": "magia", "throw": "soco"},
	"do": {"light1": "lamina", "light2": "lamina", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "magia", "special2": "magia", "ult": "lamina", "throw": "soco"},
	"park": {"light1": "soco", "light2": "soco", "light3": "soco", "heavy": "soco", "fwd": "chute", "low": "soco", "air": "soco", "air2": "soco", "air3": "soco", "special": "soco", "special2": "soco", "ult": "soco", "throw": "soco"},
	"cheol": {"light1": "arma", "light2": "soco", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "magia", "ult": "lamina", "throw": "soco"},
	"elia": {"light1": "lamina", "light2": "magia", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "magia", "special2": "lamina", "ult": "magia", "throw": "soco"},
	"theo": {"light1": "arma", "light2": "arma", "light3": "chute", "heavy": "arma", "fwd": "arma", "low": "arma", "air": "arma", "air2": "arma", "air3": "arma", "special": "arma", "special2": "magia", "ult": "arma", "throw": "soco"},
	"nara": {"light1": "lamina", "light2": "chute", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "magia", "special2": "lamina", "ult": "lamina", "throw": "soco"},
	"gato": {"light1": "soco", "light2": "lamina", "light3": "soco", "heavy": "soco", "fwd": "soco", "low": "soco", "air": "lamina", "air2": "lamina", "air3": "soco", "special": "magia", "special2": "magia", "ult": "magia", "throw": "soco", "special_raio": "magia"},
	"mae": {"light1": "lamina", "light2": "lamina", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "lamina", "ult": "lamina", "throw": "soco"},
	"nano": {"light1": "soco", "light2": "lamina", "light3": "soco", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "arma", "air2": "arma", "air3": "arma", "special": "magia", "special2": "soco", "ult": "soco", "throw": "soco"},
	"rosa": {"light1": "soco", "light2": "lamina", "light3": "arma", "heavy": "lamina", "fwd": "lamina", "low": "chute", "air": "arma", "air2": "arma", "air3": "arma", "special": "lamina", "special2": "arma", "ult": "arma", "throw": "soco"},
	"ryu": {"light1": "chute", "light2": "chute", "light3": "arma", "heavy": "arma", "fwd": "chute", "low": "chute", "air": "arma", "air2": "arma", "air3": "arma", "special": "arma", "special2": "arma", "ult": "chute", "throw": "soco", "special_foto": "magia"},
	"casulo": {"light1": "soco", "light2": "soco", "light3": "soco", "heavy": "soco", "fwd": "soco", "low": "soco", "air": "chute", "air2": "chute", "air3": "chute", "special": "soco", "special2": "lamina", "ult": "arma", "throw": "soco"},
	"dami": {"light1": "soco", "light2": "lamina", "light3": "lamina", "heavy": "lamina", "fwd": "lamina", "low": "lamina", "air": "lamina", "air2": "lamina", "air3": "lamina", "special": "arma", "special2": "chute", "ult": "arma", "throw": "soco"},
	"sori": {"light1": "arma", "light2": "arma", "light3": "arma", "heavy": "arma", "fwd": "arma", "low": "arma", "air": "arma", "air2": "arma", "air3": "arma", "special": "arma", "special2": "arma", "ult": "arma", "throw": "soco"},
}

var m: Jogo
var ultimo := {}


func _init(jogo: Jogo) -> void:
	m = jogo


static func nomes() -> Array:
	var r := []
	for g in GRUPOS:
		for i in GRUPOS[g]:
			r.append("%s_%d" % [g, i + 1])
	return r


static func tipo(att: Fighter, mv: Dictionary) -> String:
	if mv.has("som"):  # golpe de um companheiro (scripts/ajuda.gd)
		return mv.som
	var golpe: String = att.move_name if mv.has("startup") else str(mv.get("src", ""))
	if golpe == "back":  # o som e o do desenho emprestado
		golpe = {"airh": "air3"}.get(mv.get("clip", ""), mv.get("clip", ""))
	return TIPOS.get(att.data.id, {}).get(golpe, "magia")


func toca(grupo: String, db := 0.0, tom := 1.0, varia := 0.04) -> void:
	var n: int = GRUPOS[grupo]
	var i := randi() % n
	if i == ultimo.get(grupo, -1):
		i = (i + 1 + randi() % (n - 1)) % n
	ultimo[grupo] = i
	m.sfx("%s_%d" % [grupo, i + 1], db, varia, tom)


func acerto(att: Fighter, mv: Dictionary, grande: bool) -> void:
	var t := tipo(att, mv)
	var som: String = mv.get("sfx", "hit_light")
	var forte: bool = grande or mv.has("startup") and mv.get("hits", 1) <= 1 and att.move_name in FORTES
	match t:
		"soco", "chute":
			toca(t + ("_forte" if forte else "_leve"), 2.5 if grande else 1.0 if forte else -1.0)
			if not som in COMUNS:
				m.sfx(som, -4.0)
			if grande:  # peso extra por baixo
				m.sfx("hit_heavy", -10.0, 0.05, 0.8)
		"lamina":
			if som in COMUNS:
				toca("slash_hit", -2.0 if grande else -4.0, 1.0, 0.06)
			else:
				m.sfx(som, -2.0 if grande else -4.0)
			toca("soco_forte" if grande else "soco_leve", -2.0 if grande else -7.0)
		"arma":
			m.sfx("hit_heavy" if som in COMUNS else som, -3.0 if grande else -6.0)
			toca("soco_forte" if forte else "soco_leve", 1.0 if grande else -2.0)
		_:
			m.sfx(som, -2.0 if grande else -4.0)
			if grande:
				m.sfx("hit_heavy", -6.0)


func defesa(att: Fighter, mv: Dictionary) -> void:
	var grande: bool = mv.get("hitstop", 0.06) >= 0.1
	if tipo(att, mv) == "lamina":
		toca("defesa_arma", 0.0)
		toca("defesa_forte" if grande else "defesa", -4.0)
	else:
		toca("defesa_forte" if grande else "defesa", 0.5)


## Golpe cortando o ar, antes de encostar.
func vento(f: Fighter) -> void:
	match tipo(f, f.move):
		"soco":
			toca("vento_soco", -5.0)
		"chute":
			toca("vento_chute", -4.0)
		_:
			toca("slash", -14.0, 1.0, 0.15)
