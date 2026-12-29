class_name Licao
extends RefCounted
## O que te derrubou: anota os golpes que o jogador levou da CPU, escolhe o que mais tirou vida e diz como responder.
## No treino aberto pelo resultado, o boneco repete esse golpe. Conta em Regras.apply_hit; zera em main.start_match.

const MINIMO := 2         # acertos do mesmo golpe para valer uma licao
const FOLGA := 0.115      # alem do preparo do fraco, para chegar a tempo depois do empurrao da defesa (medida em t_licao_respostas)
const INTERVALO := 1.2    # segundos entre uma repeticao e outra

## Os golpes em que so segurar a defesa nao resolve. O resto do elenco se defende: a prova t_licao_respostas confere um por um.
const TEIMOSOS := {
	"seo special": "Vem pelas costas: defenda só depois que o rival sumir.",
	"nara special2": "Vem pelas costas e passa pela defesa: pule para a frente ou para trás assim que a marca surgir.",
	"rosa special": "Defenda a ida e pule para trás quando a seta voltar.",
	"seo ult": "Os ecos vêm dos dois lados: pule para trás assim que a suprema começar.",
	"casulo back": "Passa pela defesa: pule para trás assim que o braço recuar.",
	"mae back": "Vem pelas costas: solte a defesa e defenda de novo depois que o rival passar.",
	"sori back": "Carregada, quebra a defesa: acerte o rival enquanto o malho está erguido.",
	"dami ult": "Defenda e saia do sarcófago com um avanço antes que ele exploda.",
	"theo ult": "A defesa não segura a volta: acerte o rival antes que a suprema saia.",
	"gato ult": "A defesa não segura quase nada: acerte o rival antes que a suprema saia.",
	"nano ult": "A defesa não segura quase nada: acerte o rival antes que a suprema saia.",
}

var m: Jogo
var usos := [{}, {}]      # por lado: golpe -> quantas vezes saiu
var levados := {}         # golpe do rival -> {dano, vistos: {uso que entrou: veio no meio de um combo?}}
var golpe := ""           # o que o boneco repete no treino ("" = sem licao)
var rival := -1
var no_combo := false     # no treino, ele abre com o fraco (ou o forte, para os golpes no ar) e so segue se entrar
var dica := ""            # a resposta, na tela do treino
var t := 0.0
var tenta := -1.0         # ha quanto tempo tenta soltar o golpe; negativo = esperando


func _init(jogo: Jogo) -> void:
	m = jogo


## Toda luta comeca do zero. A licao so continua ao reiniciar o mesmo treino.
func zera() -> void:
	usos = [{}, {}]
	levados = {}
	t = 0.0
	tenta = -1.0
	if m.game_mode != Modo.TREINO or m.sel[1] != rival:
		esquece()


func esquece() -> void:
	golpe = ""
	rival = -1


# ================================================================== contas

func saiu(f: Fighter, n: String) -> void:
	usos[f.pid][n] = usos[f.pid].get(n, 0) + 1


## Marca do golpe solto: de quem saiu e em que uso. Rebatido, ele troca de dono e deixa de contar.
func marca(h: Dictionary) -> void:
	var id := _id(h.src)
	h.uso = [h.owner.pid, usos[h.owner.pid].get(id, 0)]


## Um golpe entrou sem defesa. Varios acertos do mesmo uso (rajada, projeteis da suprema) valem uma vez so.
func levou(att: Fighter, def: Fighter, mv: Dictionary, dano: float) -> void:
	if att.pid != 1 or not m.game_mode in [Modo.CPU, Modo.HISTORIA, Modo.SOMBRA]:
		return
	if mv.has("uso") and mv.uso[0] != att.pid:
		return
	var id: String = att.move_name if mv.has("startup") else _id(mv.get("src", "special"))
	if not levados.has(id):
		levados[id] = {"dano": 0.0, "vistos": {}}
	levados[id].dano += dano
	var uso: int = mv.uso[1] if mv.has("uso") else usos[1].get(id, 0)
	if not levados[id].vistos.has(uso):
		levados[id].vistos[uso] = def.combo_taken > 0


func _id(src: String) -> String:
	return src.get_slice("_", 0)  # "special_raio" ainda e o especial


## O golpe repetido que mais tirou vida: {id, vezes, dano, combo: quase sempre veio emendado}, ou vazio.
func pior() -> Dictionary:
	var r := {}
	for id in levados:
		var l: Dictionary = levados[id]
		if l.vistos.size() >= MINIMO and l.dano > r.get("dano", 0.0):
			r = {"id": id, "vezes": l.vistos.size(), "dano": l.dano, "combo": l.vistos.values().count(true) * 2 > l.vistos.size()}
	return r


## Como responder, pelas propriedades do golpe. Neste jogo a defesa e uma so, sem alto nem baixo.
func resposta(r: Dictionary) -> String:
	var f: Fighter = m.fighters[1]
	var mv: Dictionary = f.moves[r.id]
	if mv.get("throw", false):
		return "Passa pela defesa: aperte Agarrar assim que o rival segurar você, ou pule antes."
	if mv.get("nap", false):
		return "É o choque de quem bate no gato dormindo: não bata, agarre."
	if r.id in ["light2", "light3"]:
		return "Defenda desde o primeiro golpe da sequência."
	if r.combo or r.id == "air2":
		return "Veio no meio de um combo: defenda desde o primeiro golpe."
	if TEIMOSOS.has(f.data.id + " " + r.id):
		return TEIMOSOS[f.data.id + " " + r.id]
	if r.id.begins_with("air"):
		return "Defenda quando o rival cair em cima de você."
	return "Defenda e devolva na hora com o golpe fraco." if pune(mv, m.fighters[0]) else "Segure a defesa até o golpe acabar."


## Defendido, sobra tempo para o golpe fraco do jogador? So golpe de corpo: do projetil, quem atirou ja se recompos.
static func pune(mv: Dictionary, quem: Fighter) -> bool:
	return mv.dmg > 0.0 and not mv.get("longe", false) and mv.get("hits", 1) == 1 and mv.get("cost", 0.0) == 0.0 \
			and mv.active + mv.recovery - maxf(0.15, mv.stun * 0.6) >= quem.moves.light1.startup + FOLGA


## Perdeu para a CPU?
func perdeu() -> bool:
	return m.game_mode in [Modo.CPU, Modo.HISTORIA, Modo.SOMBRA] and m.match_winner != null and m.match_winner.pid == 1


# ================================================================== treino

## Abre o treino com os mesmos lutadores, roupas e arena, e o boneco no golpe r (veja pior()).
func treina(r: Dictionary) -> void:
	dica = resposta(r)
	m.game_mode = Modo.TREINO
	golpe = r.id
	no_combo = r.combo and not r.id in ["light1", "light2", "light3", "throw"] or r.id == "air2"
	rival = m.sel[1]
	m.start_match()


## Comandos do boneco: chega na distancia do golpe, solta, espera o jogador se recompor e repete.
func boneco(f: Fighter, dt: float) -> Dictionary:
	f.meter = 100.0
	var o := f.opp
	if golpe == "back" and f.assina.no_golpe():  # segura a carga ate o fim
		tenta = -1.0
		t = 0.0
		return {"x": -float(f.facing)} if f.move.has("carga") else {}
	var livre: bool = not o.state in [Estado.HITSTUN, Estado.BLOCKSTUN, Estado.LAUNCHED, Estado.DOWN, Estado.GETUP, Estado.HELD, Estado.FROZEN]
	if tenta >= 0.0:
		tenta += dt
		if f.state == Estado.ATTACK and f.move_name == golpe or tenta > 1.5 or f.state in [Estado.HITSTUN, Estado.LAUNCHED, Estado.FROZEN]:
			tenta = -1.0
			t = 0.0
			return {}
		return _comando(f)
	if not f.can_act() or not livre:
		t = 0.0
		return {}
	t += dt
	if t < INTERVALO:
		return {}
	var recua: bool = not no_combo and (golpe in ["special", "special2"] or golpe.begins_with("air"))
	var falta: float = absf(o.position.x - f.position.x) - _distancia(f)
	if falta > 0.0 or falta < -0.4 and recua and t < INTERVALO + 1.0:
		var lado := f.facing if falta > 0.0 else -f.facing
		return {"x": float(lado), "dash": lado if falta > 2.5 else 0}
	tenta = 0.0
	return _comando(f)


func _comando(f: Fighter) -> Dictionary:
	var ar := golpe.begins_with("air")
	if no_combo and f.can_act():
		if tenta > 0.3:  # defenderam o comeco: acabou
			tenta = 9.0
			return {}
		return {"heavy": true} if ar else {"light": true}
	if no_combo and f.state == Estado.ATTACK and not f.move_name.begins_with("air"):
		if not f.move_connected or not f.opp.state in [Estado.HITSTUN, Estado.LAUNCHED]:
			return {}
		if ar:
			return {"jump": true}
	match golpe:
		"light1", "light2", "light3":
			return {"light": true}
		"fwd":
			return {"heavy": true, "x": float(f.facing)}
		"back":
			return {"heavy": true, "x": -float(f.facing)}
		"low":
			return {"heavy": true, "block": true}
		"special2":
			return {"special": true, "block": true}
		"air", "air2", "air3":
			if f.can_act():
				if tenta > 0.3:  # ja pousou
					tenta = 9.0
					return {}
				return {"jump": true, "x": float(f.facing)}
			if f.state == Estado.JUMP and (f.st_time < 0.15 if no_combo else f.vel.y > -2.0):
				return {}
			return {"heavy" if golpe == "air3" else "light": true}
	return {golpe: true}


## De onde o golpe alcanca.
func _distancia(f: Fighter) -> float:
	var n := golpe if not no_combo else "heavy" if golpe.begins_with("air") else "light1"
	match n:
		"throw":
			return 1.0
		"special", "special2":
			var id: String = f.data.id
			var r: Vector2 = (FighterAI.RANGES[id] if FighterAI.RANGES.has(id) else Roster.MODS[id].RANGES)[int(golpe == "special2")]
			return (r.x + r.y) * 0.5 if r.x > 3.0 else clampf(2.2, r.x + 0.3, maxf(r.x + 0.3, r.y - 0.4))
		"ult":
			return 2.6
		"air", "air2", "air3":
			return f.veloz() * 0.5 + 0.7
	var mv: Dictionary = f.moves[n]
	return maxf(0.9, (mv.reach + float(mv.get("lunge", 0.0))) * 0.75)
