class_name FighterAI
extends Comando
## CPU: decide a cada poucos décimos de segundo entre aproximar, combar, bloquear e usar habilidades.
## O jeito de cada lutador esta em jeito_cpu.gd; a dificuldade so muda level (0.35 facil, 0.6 normal, 0.85 dificil, 1.0 pesadelo).
## Ela enxerga o rival com atraso (veja atraso()) e nunca le o botao: so o que ja apareceu na tela.

var level := 0.6  # 0..1
var think_t := 0.0
var block_t := 0.0
var queue: Array = []  # [[botao, espera], ...]
var wait_t := 0.0
var move_dir := 0.0
var move_t := 0.0
var want_jump := false
var chased := false
var queda := -1  # como levantar: 0 na hora, 1 rola para a frente, 2 rola para tras, 3 fica no chao

var jeito: Dictionary = JeitoCPU.COMUM
var proprio := {}          # jeito que vale no lugar do da tabela (scripts/sombra.gd)
var est: Array = [0.5, 0.4, 0.4, 0.4]  # [ataque, distancia, defesa, manha]
var visao: Array = []      # o rival nos ultimos instantes: a CPU so ve com atraso
var visto := {}            # o que ela enxerga agora
var relogio := 0.0
var golpe_visto := -1.0    # quando comecou o ultimo golpe ja julgado
var no_ar_visto := false
var caiu_visto := false
var puniu := -1.0
# costumes do rival, de 0 a 1; valem para a luta toda
var defende := 0.0
var pula := 0.0
var rola_lado := 0.0       # -1 foge rolando, 1 rola para as costas
var agarra := 0.0
var preso := false         # ja contou este agarrao
var solta_t := -1.0        # em que instante do agarrao tenta escapar

var rende := {}            # como cada comeco de ataque tem se saido: -1 sempre defendido, 1 sempre entra
var aberta := ""           # comeco de ataque ainda sem resultado
var passo := 0.0           # rondando entre uma decisao e outra
var passo_t := 0.0
var pausa_t := 0.0         # descuido: fica aberta, sem guarda (so nas dificuldades baixas)
var tedio := 0.0           # ha quanto tempo ninguem encosta em ninguem
var cheia_t := 0.0         # ha quanto tempo esta com a mana cheia
var pulo_visto := false
var apanhou := false       # saindo de uma sequencia do rival

var defendeu := false      # acabou de defender: talvez seja a vez dela
var correu_visto := false
var levantou := false
var julgou := false        # ja decidiu se emenda ou para neste golpe
var ultimo := ""           # ultimo jeito de abrir o ataque, para nao virar rotina
var seguidas := 0
var vicio := {}            # quanto o rival repete cada golpe: o repetido e defendido antes
var vicio_visto := -1.0
var vicio_julgado := -1.0

## Dano que a suprema costuma tirar quando acerta, medido em luta: diz quando ela decide.
const SUPREMA := {"seo": 196, "yoon": 205, "do": 223, "park": 174, "cheol": 245, "elia": 231, "theo": 276, "nara": 264, "gato": 261, "mae": 217,
	"nano": 228, "rosa": 208, "ryu": 226, "casulo": 226, "dami": 262, "sori": 233}

## Distancias em que cada habilidade costuma acertar: [especial, segunda].
const RANGES := {
	"seo": [Vector2(0.0, 6.0), Vector2(1.5, 6.0)], "yoon": [Vector2(2.0, 9.0), Vector2(1.5, 8.0)], "do": [Vector2(2.0, 9.0), Vector2(0.6, 2.4)],
	"park": [Vector2(0.0, 3.0), Vector2(0.0, 1.5)], "sori": [Vector2(1.5, 7.0), Vector2(1.6, 5.4)], "cheol": [Vector2(1.7, 6.0), Vector2(3.0, 12.0)],
	"elia": [Vector2(1.5, 9.0), Vector2(2.0, 6.4)], "theo": [Vector2(0.6, 1.9), Vector2(3.4, 5.4)], "nara": [Vector2(1.5, 6.5), Vector2(1.5, 8.0)],
	"gato": [Vector2(1.6, 7.0), Vector2(1.2, 2.2)],
}


func _init(lv := 0.6) -> void:
	level = lv


## Tempo de reacao em segundos: 0.37 no facil, 0.31 no normal, 0.24 no dificil e nunca menos que 0.2, o de uma pessoa atenta.
func atraso() -> float:
	return maxf(0.2, lerpf(0.46, 0.2, level))


## Quanto ela sabe jogar de verdade (combos longos, castigo, mana): 0 ate o facil, 1 no pesadelo.
func mestria() -> float:
	return clampf((level - 0.35) / 0.65, 0.0, 1.0)


## Guarda o rival de agora e recupera o de um instante atras; aprende os costumes dele.
func _observa(me: Fighter, opp: Fighter, dist: float, dt: float) -> void:
	relogio += dt
	visao.append({"t": relogio, "s": opp.state, "st": opp.st_time, "m": opp.move, "n": opp.move_name, "y": opp.position.y,
		"vx": opp.vel.x, "bateu": opp.move_connected, "r": opp.rola})
	while visao.size() > 1 and visao[1].t <= relogio - atraso():
		visao.pop_front()
	visto = visao[0]
	if dist < 2.2 and me.state == Estado.ATTACK and opp.can_act() or opp.state == Estado.BLOCKSTUN:
		defende = move_toward(defende, 1.0 if opp.state in [Estado.BLOCK, Estado.BLOCKSTUN] else 0.0, dt * 0.9)
	var ar: bool = visto.s == Estado.JUMP
	if ar and not no_ar_visto:
		pula = minf(1.0, pula + 0.22)
	no_ar_visto = ar
	pula = maxf(0.0, pula - dt * 0.02)
	agarra = maxf(0.0, agarra - dt * 0.012)
	tedio = 0.0 if me.state in [Estado.HITSTUN, Estado.BLOCKSTUN, Estado.LAUNCHED, Estado.HELD] or opp.state in [Estado.HITSTUN, Estado.BLOCKSTUN, Estado.LAUNCHED, Estado.HELD] else tedio + dt
	cheia_t = cheia_t + dt if me.meter >= 100.0 else 0.0
	# o comeco de ataque deu certo? defendido ou no vazio perde a vez para os outros
	if aberta != "" and me.state == Estado.ATTACK and me.move_connected:
		_anota(-1.0 if opp.state == Estado.BLOCKSTUN else 1.0)
	elif aberta != "" and queue.is_empty() and me.can_act() and me.st_time > 0.1:
		_anota(-0.4)


func _anota(nota: float) -> void:
	rende[aberta] = lerpf(rende.get(aberta, 0.0), nota, 0.4)
	aberta = ""


## Um golpe do rival que passou no vazio: quanto tempo ele ainda fica aberto (0 = nada).
func _aberto() -> float:
	if visto.s != Estado.ATTACK or visto.bateu or visto.m.is_empty() or visto.y > 0.1:
		return 0.0
	var fim: float = visto.m.startup + visto.m.active
	if visto.st < fim:
		return 0.0
	return maxf(0.0, fim + visto.m.recovery - visto.st - (relogio - visto.t))


func get_input(me: Fighter, game: Jogo, dt: float) -> Dictionary:
	var out := {"late": true, "x": 0.0, "jump": false, "block": false, "light": false, "heavy": false, "special": false, "ult": false, "throw": false, "dash": 0}
	var opp: Fighter = me.opp
	if opp == null:
		return out
	var dx := opp.position.x - me.position.x
	var dist := absf(dx)
	var toward := signf(dx)
	jeito = JeitoCPU.de(me.data.id) if proprio.is_empty() else proprio
	est = jeito.est
	_observa(me, opp, dist, dt)
	me.assina.cpu(out, self)
	think_t -= dt
	if _sem_controle(me, out, toward) or _atenta(me, opp, out, dist, toward, dt) or _reage(me, opp, out, dist, toward, dt, game):
		return out
	_le_o_rival(me, opp, dist, toward, dt)
	if not _segue_o_plano(me, out, toward, dt) and not _pensa(me, opp, out, dist, toward, dt):
		_escolhe(me, opp, out, dist, toward, game)
	return out


## Agarrada, apanhando ou no chao: so da para escapar, romper ou levantar. Estas etapas devolvem true quando ja decidiram o passo.
func _sem_controle(me: Fighter, out: Dictionary, toward: float) -> bool:
	if me.state == Estado.HELD:
		if not preso:  # aposta uma vez se escapa e quando; quem vive agarrando fica previsivel
			preso = true
			agarra = minf(1.0, agarra + 0.3)
			solta_t = randf_range(0.06, 0.17) if randf() < level * (0.3 + 0.5 * agarra) else -1.0
		out.throw = solta_t >= 0.0 and me.st_time >= solta_t
		return true
	preso = false
	if me.state in [Estado.HITSTUN, Estado.LAUNCHED]:
		queue.clear()
		block_t = 0.0
		defendeu = false
		pausa_t = 0.0
		apanhou = true
		out.throw = level > 0.35 and me.combo_taken >= 4 and me.meter >= Fighter.BURST and randf() < level * level * (0.007 if me.meter < 100.0 else 0.003)  # Ruptura
		return true
	if me.state == Estado.DOWN:
		if queda < 0:
			queda = [0, 0, 1, 2, 2, 3].pick_random() if randf() < level else 3
		out.block = queda == 0
		out.x = [0.0, toward, -toward, 0.0][queda]
		return true
	queda = -1
	return false


## Continua o que estava acontecendo: despertar, seguir a sequencia, aproveitar o rival parado e segurar a guarda.
func _atenta(me: Fighter, opp: Fighter, out: Dictionary, dist: float, toward: float, dt: float) -> bool:
	if me.can_act() and me.pode_despertar() and randf() < level * (0.05 if dist > 2.2 else 0.015):
		out.ult = true
		out.block = true
		return true
	if me.state == Estado.BLOCKSTUN:
		defendeu = true
		if level > 0.4:
			block_t = maxf(block_t, 0.18)  # segue na guarda ate a sequencia do rival acabar
	elif defendeu and me.can_act():
		defendeu = false
		if _responde(me, opp, dist):
			block_t = 0.0
	if apanhou and me.can_act():  # levou uma sequencia: sai dela de guarda erguida
		apanhou = false
		if visto.s == Estado.ATTACK and dist < 2.4 and randf() < level * (0.4 + est[2] * 0.4):
			block_t = randf_range(0.2, 0.4)
	if me.state != Estado.ATTACK or not me.move_connected:
		julgou = false
	elif not julgou:
		julgou = true
		if opp.state == Estado.BLOCKSTUN and queue.size() > 0 and randf() < level * 0.85:
			_para_na_defesa(me, toward)
		elif opp.state in [Estado.HITSTUN, Estado.LAUNCHED] and "ult" in me.move.get("cancel", []) and _suprema_mata(me, opp) and randf() < level:
			queue = [["ult", 0.1]]  # emenda a suprema que acaba o round
			wait_t = 0.0
		elif opp.state in [Estado.HITSTUN, Estado.LAUNCHED] and randf() < mestria():
			_emenda(me, opp)
	if me.state == Estado.ATTACK and me.move_name == "heavy" and me.move_connected and not chased:
		chased = true
		if opp.state == Estado.LAUNCHED and queue.is_empty() and randf() < lerpf(level * 0.5, 0.95, mestria()):  # persegue o rival no ar
			out.jump = true
			queue = [["light", 0.17], ["light", 0.2], ["heavy", 0.3]]
			wait_t = 0.2
			return true
	elif me.state != Estado.ATTACK:
		chased = false
	if pausa_t > 0.0:  # descuido do iniciante: passeia de guarda aberta, e da para ver
		pausa_t -= dt
		out.x = _livre(me, passo if pausa_t > 0.35 else 0.0)
		return true
	if opp.state == Estado.FROZEN and me.can_act() and queue.is_empty():  # aproveita o rival parado no tempo
		if dist > _near(me):
			out.dash = int(toward) if randf() < level else 0
			out.x = toward
		else:
			queue = [["light", 0.2], ["light", 0.2], ["light", 0.24], ["heavy", 0.3]]
		return true
	# ergue a guarda antes do golpe: rival correndo para cima dela, ou ela acabando de levantar com ele por perto
	var corre: bool = visto.s == Estado.DASH
	if me.can_act() and block_t <= 0.0 and queue.is_empty() and dist < 3.4 and (corre and not correu_visto or levantou) and randf() < level * (0.25 + est[2] * 0.45):
		block_t = randf_range(0.25, 0.45)
	correu_visto = corre
	levantou = me.state == Estado.GETUP or levantou and not me.can_act()
	if block_t > 0.0:
		block_t -= dt
		out.block = true
		return true
	return false


## Responde ao que viu o rival fazer: golpe, agarrao, projetil ou golpe no vazio.
func _reage(me: Fighter, opp: Fighter, out: Dictionary, dist: float, toward: float, dt: float, game: Jogo) -> bool:
	# reage a golpes e projéteis, uma decisao por golpe e so depois de ter tempo de ver
	var comeco: float = visto.t - visto.st if visto.s == Estado.ATTACK else -1.0
	var novo: bool = visto.s == Estado.ATTACK and absf(comeco - golpe_visto) > 0.03
	var perto: bool = visto.s == Estado.ATTACK and not visto.m.is_empty() and dist < visto.m.reach + 0.6
	var magia: bool = novo and not perto and visto.n in ["special", "special2", "ult"] and dist < 8.0
	var ve_golpe: bool = novo and (perto or magia) and me.can_act()
	if ve_golpe:
		golpe_visto = comeco
		if visto.n == "throw":  # agarrao nao se defende: sai de perto ou bate antes
			if randf() < level * (0.5 + agarra * 0.4):
				queue.clear()
				if _encurralado(me, -toward) or randf() < 0.4:
					queue = [["light", 0.2]]
					wait_t = 0.0
				else:
					out.jump = true
					out.x = -toward
				return true
			ve_golpe = false
	var bala := _projetil(me, game, dt)
	var tipo: String = Assinatura.DADOS[me.data.id].tipo
	if queue.is_empty() and me.can_act() and (bala > 0.0 and tipo == "rebate" and randf() < 0.2 + level * 0.5 or ve_golpe and perto and tipo == "para" and randf() < level * 0.3):
		queue = [["back", 0.4]]  # devolve o projetil, ou apara o golpe
		wait_t = maxf(0.0, bala - 0.25)
		block_t = 0.0
		return false
	if bala > 0.0 and queue.is_empty() and randf() < jeito.pulo * 2.0 * level:  # passa por cima e ja chega batendo
		out.jump = true
		out.x = toward
		queue = [["light", 0.35]]
		wait_t = 0.4
		return true
	if me.can_act() and (bala > 0.0 or _antecipa(opp, dist) or ve_golpe and randf() < level * (0.55 + est[2] * 0.35)):
		if me.guarda > 68.0 and bala <= 0.0 and not _encurralado(me, -toward) and randf() < level * 0.7:  # defesa por um fio: sai de perto
			queue.clear()
			out.dash = -int(toward)
			return true
		block_t = randf_range(0.25, 0.55)
		if bala > 0.0:
			block_t = bala + 0.12
		elif magia and visto.n == "ult":
			block_t = randf_range(1.1, 1.6)
		queue.clear()
		out.block = true
		out.late = level < 0.4 or randf() > level * level * 0.3  # so as vezes acerta o instante da Hora Perdida
		return true
	# golpe no vazio: pune enquanto ele volta
	var sobra := _aberto()
	if sobra > 0.0 and me.can_act() and absf(comeco - puniu) > 0.03:
		puniu = comeco
		if randf() < lerpf(level * level * 0.4, 1.0, mestria()) * (0.65 + est[2] * 0.35):
			move_t = 0.0
			if me.meter >= 100.0 and sobra > 0.3 and _vale_suprema(me, opp, dist) and randf() < mestria():
				queue = [["ult", 0.1]]
				wait_t = 0.0
			elif dist <= _near(me) + 0.2 and sobra > me.moves.light1.startup:
				queue = _combo(me)
				wait_t = 0.0
			elif dist < me.moves.fwd.reach + me.moves.fwd.lunge * 0.8 and sobra > me.moves.fwd.startup:
				queue = [["fwd", 0.4]]
				wait_t = 0.0
			elif dist < 4.0 and sobra > 0.25:
				out.dash = int(toward)
				queue = [["light", 0.2], ["light", 0.2], ["heavy", 0.3]]
				wait_t = 0.12
				return true
	return false


## Rival no ar ou caido: uma decisao por pulo e uma por queda.
func _le_o_rival(me: Fighter, opp: Fighter, dist: float, toward: float, dt: float) -> void:
	# rival pulando para cima dela: golpe que sobe ou guarda, uma decisao por pulo, mais certeira contra quem pula muito
	if visto.s != Estado.JUMP:
		pulo_visto = false
	elif not pulo_visto and dist < 2.1 and me.can_act() and queue.is_empty():
		pulo_visto = true
		if randf() < level * (0.3 + 0.65 * pula):
			queue = [["heavy", 0.35]]
			wait_t = 0.0
		elif randf() < level * 0.5:
			block_t = randf_range(0.25, 0.4)
	# rival caido: escolhe uma vez o que fazer quando ele levantar
	var caido: bool = visto.s in [Estado.DOWN, Estado.GETUP]
	if visto.s == Estado.GETUP and visto.r != 0 and visto.st < dt * 1.5:
		rola_lado = clampf(rola_lado + (0.35 if signf(visto.r) == -toward else -0.35), -1.0, 1.0)
	if caido and not caiu_visto and me.can_act() and opp.state in [Estado.DOWN, Estado.GETUP]:
		_espera_levantar(me, toward, dist)
	caiu_visto = caido


## Aperta os botoes ja combinados ou termina o passo que comecou.
func _segue_o_plano(me: Fighter, out: Dictionary, toward: float, dt: float) -> bool:
	if queue.size() > 0:
		wait_t -= dt
		if wait_t <= 0.0:
			var step: Array = queue.pop_front()
			match step[0]:
				"fwd":
					out.heavy = true
					out.x = toward
				"back":
					out.heavy = true
					out.x = -toward
				"low":
					out.heavy = true
					out.block = true
				"special2":
					out.special = true
					out.block = true
				_:
					out[step[0]] = true
			wait_t = step[1]
			me.reforco.cpu(out, level)
		return true
	if move_t > 0.0:
		move_t -= dt
		out.x = _livre(me, move_dir)
		if out.x != move_dir:  # chegou na parede: para de empurrar e resolve
			move_t = 0.0
			think_t = 0.0
		if want_jump:
			out.jump = true
			want_jump = false
		return true
	if not me.can_act():
		return true
	return false


## Entre uma decisao e outra: ronda, hesita ou erra, conforme a dificuldade.
func _pensa(me: Fighter, opp: Fighter, out: Dictionary, dist: float, toward: float, dt: float) -> bool:
	if think_t > 0.0:
		# rival colado e pronto para bater: quem sabe jogar nao fica de braco aberto
		if visto.s in [Estado.IDLE, Estado.WALK] and dist < _near(opp) + 0.4 and randf() < mestria() * (0.04 + est[2] * 0.1) * (1.0 - agarra):
			block_t = randf_range(0.15, 0.35)
		out.x = _ronda(me, opp, dist, toward, dt)
		return true
	think_t = randf_range(0.08, 0.22) * lerpf(2.5, 0.6, level)
	if randf() < (1.0 - level) * 0.45:  # hesita rondando, sem virar estatua: quanto menor a dificuldade, mais
		move_dir = [-toward, -toward, toward, 0.0].pick_random() if dist < 3.5 else [toward, toward, 0.0].pick_random()
		move_t = randf_range(0.15, 0.4) * lerpf(1.6, 0.8, level)
		return true
	if level < 0.5 and randf() < (0.5 - level) * 0.6:  # erro de iniciante: golpe pesado longe demais, ou um descuido
		if dist > 2.0 and dist < 3.6 and randf() < 0.5:
			queue = [["heavy", 0.4]]
			wait_t = 0.0
		else:
			pausa_t = randf_range(0.6, 1.1)
			passo = [-toward, 0.0, 0.0].pick_random()
		return true
	return false


## Escolhe o proximo ataque, a distancia ou a defesa.
func _escolhe(me: Fighter, opp: Fighter, out: Dictionary, dist: float, toward: float, game: Jogo) -> void:
	var id: String = me.data.id
	var hab: float = 0.07 + est[1] * 0.08  # quem luta de longe usa mais habilidade
	if me.meter < 75.0 and me.hp < me.max_hp * 0.4 and randf() < mestria():  # apertada: guarda mana para a Ruptura
		hab = 0.0
	if not visto.s in [Estado.IDLE, Estado.WALK, Estado.JUMP, Estado.ATTACK, Estado.DASH, Estado.BACK]:  # defendendo ou caido: habilidade so gasta mana
		hab *= 1.0 - mestria()
	var far: Array = RANGES[id] if RANGES.has(id) else Roster.MODS[id].RANGES
	var near := _near(me)
	var long_hit: Dictionary = me.moves.fwd
	var r := randf()
	var encurralou: bool = _encurralado(opp, toward)
	var espera: float = jeito.espera * clampf(1.6 - tedio * 0.4, 0.0, 1.0) * (0.3 if encurralou else 1.0)
	if _vale_suprema(me, opp, dist) and randf() < _vontade_suprema(me, opp):
		queue = [["ult", 0.1]]
	elif me.meter >= 25.0 and opp.hp < 80.0 and opp.invuln <= 0.0 and randf() < level * 0.5 and dist > far[0].x and dist < far[0].y:  # falta pouco: acaba de longe
		queue = [["special", 0.1]]
	elif me.meter >= 25.0 and r < hab and dist > far[0].x and dist < far[0].y:
		queue = [["special", 0.1]]
	elif me.meter >= 25.0 and r < hab * 1.9 and dist > far[1].x and dist < far[1].y and me.boost <= 0.0:
		queue = [["special2", 0.1]]
	elif randf() < me.assina.vontade(self, dist) * _peso("back") * (0.4 + level * 0.6) * (1.0 - espera * 0.5):
		_abre("back", me)
	elif dist > near and dist < long_hit.reach + long_hit.lunge * 0.8 and r < (0.2 + est[0] * 0.18) * _peso("fwd") * (1.0 - espera * 0.5):
		_abre("fwd", me)
	elif game.wall_ahead(me):
		out.jump = true
		out.x = toward
	elif visto.s in [Estado.BLOCK, Estado.BLOCKSTUN] and dist < 1.15 and randf() < (0.15 + level * (0.25 + defende * 0.35 + est[3] * 0.1)) * minf(1.3, _peso("throw")) * (0.3 if opp.guarda > 38.0 else 1.0):
		_abre("throw", me)
	elif dist > 1.4 and dist < jeito.gosta - 0.6 and me.meter >= 20.0 and not _encurralado(me, -toward) and randf() < est[1] * 0.13:  # guarda distancia
		move_dir = -toward
		move_t = randf_range(0.15, 0.35)
	elif dist > near and dist < 3.6 and randf() < espera:  # segura a vez: fica no limite do alcance, pronta para punir
		move_dir = [toward, -toward, 0.0].pick_random()
		move_t = randf_range(0.12, 0.25)
		if randf() < est[2] * 0.3:
			move_t = 0.0
			block_t = randf_range(0.15, 0.3)
	elif dist > 3.0 and randf() < (0.1 + level * 0.2) * (0.5 + est[0]) * jeito.abre.get("dash", 1.0):
		out.dash = int(toward)
	elif dist > near:
		move_dir = toward
		move_t = randf_range(0.15, 0.4)
		if randf() < 0.03 + jeito.pulo and dist < 4.5:
			want_jump = true
			queue = [["light", 0.35]]
			wait_t = 0.35
	else:
		var recuo: float = 0.3 if encurralou and randf() < jeito.parede else 1.0  # rival na parede: nao da espaco
		match _sorteia({"light": 0.45 + est[0] * 0.15, "heavy": 0.1, "low": 0.06, "throw": 0.02 + est[3] * 0.06 + defende * 0.1 * level,
				"finta": 0.07 * recuo, "sai": (0.14 - est[2] * 0.04) * recuo, "guarda": 0.03 + est[2] * 0.08}):
			"finta" when not _encurralado(me, -toward):  # finge que vai e recua
				out.dash = -int(toward)
			"sai" when not _encurralado(me, -toward):
				move_dir = -toward
				move_t = randf_range(0.2, 0.4)
			"guarda" when randf() > agarra * level:  # contra quem agarra, ficar defendendo e pedir
				block_t = 0.4
				out.block = true
			"heavy":
				_abre("heavy", me)
			"low":
				_abre("low", me)
			"throw":
				_abre("throw", me)
			_:
				_abre("light", me)


## Entre uma decisao e outra, ronda na distancia de que gosta em vez de virar estatua.
func _ronda(me: Fighter, opp: Fighter, dist: float, toward: float, dt: float) -> float:
	passo_t -= dt
	if passo_t <= 0.0:
		passo_t = randf_range(0.18, 0.4)
		var quer: float = jeito.gosta
		if me.meter < 25.0 or tedio > 5.0:  # sem mana ou com a luta parada, chega mais
			quer = minf(quer, 2.0)
		if _encurralado(opp, toward):
			quer = lerpf(quer, 1.2, jeito.parede)
		if dist > quer + 0.5:
			passo = toward
		elif dist < quer - 0.7 and randf() < 0.5:
			passo = -toward
		else:
			passo = [toward, -toward, 0.0].pick_random()
	return _livre(me, passo)


## Com a parede (ou o limite da camera) nas costas, andar para la nao leva a lugar nenhum.
func _encurralado(f: Fighter, dir: float) -> bool:
	return f.position.x * dir > Fighter.ARENA - 0.5 or (f.position.x - f.opp.position.x) * dir > 12.6


func _livre(me: Fighter, dir: float) -> float:
	return 0.0 if dir != 0.0 and _encurralado(me, dir) else dir


## Projetil ou magia que vai encostar nela logo: devolve em quantos segundos, uma decisao por projetil e so depois de dar para ver.
func _projetil(me: Fighter, game: Jogo, dt: float) -> float:
	var perto := 0.0
	for h in game.hazards:
		if h.owner == me or h.t < h.delay or h.count >= h.hits or h.dmg <= 0.0:
			continue
		var vx: float = h.vel.x
		if h.has("path"):  # trajeto pronto: mede a velocidade pelo que andou
			vx = (h.pos.x - h.get("cpu_x", h.pos.x)) / dt
			h.cpu_x = h.pos.x
		if h.get("cpu_viu", false) or h.t - h.delay < atraso() or not me.can_act():
			continue
		var falta: float = me.position.x - h.pos.x
		var vao: float = maxf(0.0, absf(falta) - h.half.x - 0.35)
		if h.pos.y - h.half.y > 2.2 and h.vel.y >= 0.0 or absf(vx) < 0.5 and vao > 0.6 or absf(vx) >= 0.5 and signf(vx) != signf(falta):
			continue
		var chega := vao / maxf(absf(vx), 1.0)
		if chega < 0.4:
			h.cpu_viu = true
			if randf() < 0.25 + level * 0.7:
				perto = maxf(perto, chega + 0.05)
	return perto


## Alguem esta ao alcance e pode mesmo levar a suprema? Nunca em quem esta invencivel, no chao ou de guarda erguida.
func _vale_suprema(me: Fighter, opp: Fighter, dist: float) -> bool:
	if me.meter < 100.0 or opp.invuln > 0.0 or opp.state in [Estado.DOWN, Estado.GETUP, Estado.HELD, Estado.KO] or dist > (4.2 if me.data.id == "park" else 7.0):
		return false
	return not visto.s in [Estado.BLOCK, Estado.BLOCKSTUN, Estado.DOWN, Estado.GETUP] or randf() > 0.4 + level * 0.6


## Solta a suprema no meio do golpe do rival, para acabar o round, ou por cansar de guardar; quem sabe jogar prefere emendar no combo.
func _vontade_suprema(me: Fighter, opp: Fighter) -> float:
	if _suprema_mata(me, opp):
		return level * 0.8
	if visto.s == Estado.ATTACK and not visto.bateu:
		return 0.1 + level * 0.5
	return lerpf(0.12, 0.03, mestria()) + minf(0.25, cheia_t * 0.02)


## Confirmou que entrou: escolhe a melhor continuacao em vez de seguir a receita.
func _emenda(me: Fighter, opp: Fighter) -> void:
	var pode: Array = me.move.get("cancel", [])
	var falta := opp.hp / opp.max_hp
	if me.meter >= 100.0 and "ult" in pode and me.move_name != "light1" and opp.combo_taken <= 5 and randf() < 0.75:
		queue = [["ult", 0.1]]
		wait_t = 0.0
	elif me.move_name == "light3":
		queue = [["heavy", 0.3]]  # joga para cima e persegue
		wait_t = 0.0
	elif me.move_name in ["fwd", "low"] and "special" in pode and me.meter >= 25.0 and (me.meter < 80.0 or falta < 0.15) and randf() < 0.3 + est[1] * 0.4:
		queue = [["special", 0.2]]
		wait_t = 0.0


## Peso de um comeco de ataque: o gosto do lutador, e o que tem dado certo nesta luta.
func _peso(n: String) -> float:
	return jeito.abre.get(n, 1.0) * exp(rende.get(n, 0.0) * 1.3 * level)


func _sorteia(pesos: Dictionary) -> String:
	var total := 0.0
	for n in pesos:
		pesos[n] *= _peso(n)
		if n == ultimo and seguidas >= 2:  # nao vira rotina
			pesos[n] *= 0.35
		total += pesos[n]
	var x := randf() * total
	for n in pesos:
		x -= pesos[n]
		if x <= 0.0:
			return n
	return "light"


## Comeca um ataque e fica de olho no que ele rende.
func _abre(n: String, me: Fighter) -> void:
	queue = _varia(_combo(me) if n == "light" else [[n, 0.4 if n == "fwd" else 0.35]], me)
	aberta = queue[0][0] if not queue.is_empty() else ""


## Saiu da defesa com o rival ainda voltando do golpe: devolve com o que alcanca a tempo.
func _responde(me: Fighter, opp: Fighter, dist: float) -> bool:
	if opp.state != Estado.ATTACK or opp.position.y > 0.1 or opp.hits_in_move < int(opp.move.get("hits", 1)) and opp.st_time < opp.move.startup + opp.move.active:
		return false
	var resta: float = opp.move.startup + opp.move.active + opp.move.recovery - opp.st_time
	if randf() > level * (0.75 + est[2] * 0.3) * (0.4 if level < 0.45 else 1.0):
		return false
	if dist <= _near(me) + 0.25 and resta > me.moves.light1.startup - 0.03:
		queue = _combo(me)
	elif dist < me.moves.fwd.reach + me.moves.fwd.lunge * 0.8 and resta > me.moves.fwd.startup - 0.03:
		queue = [["fwd", 0.4]]
	else:
		return false
	wait_t = 0.0
	move_t = 0.0
	return true


## O rival defendeu o comeco do combo: para antes do golpe aberto e agarra, recua, defende ou insiste.
func _para_na_defesa(me: Fighter, toward: float) -> void:
	if randf() < level * (0.85 if me.opp.guarda > 38.0 else 0.25):  # desgasta a defesa dele: continua batendo
		return
	queue.clear()
	var r := randf()
	if r < 0.3 + defende * 0.3:
		queue = [["throw", 0.4]]
		wait_t = 0.45
	elif r < 0.7:
		block_t = randf_range(0.35, 0.55)
	elif r < 0.85 and not _encurralado(me, -toward):
		move_dir = -toward
		move_t = 0.45
	else:
		queue = [["low", 0.3]]
		wait_t = 0.05


## Golpe que o rival repete sem parar: quem ja espera o golpe reage em dois tercos do tempo (0.13 s no melhor caso).
func _antecipa(opp: Fighter, dist: float) -> bool:
	if opp.state != Estado.ATTACK:
		return false
	var inicio := relogio - opp.st_time
	if absf(inicio - vicio_visto) > 0.05:
		vicio_visto = inicio
		for k in vicio:
			vicio[k] *= 0.8
		vicio[opp.move_name] = vicio.get(opp.move_name, 0.0) + 1.0
	if level < 0.4 or vicio.get(opp.move_name, 0.0) < 2.6 or absf(inicio - vicio_julgado) < 0.05 or dist > opp.move.reach + float(opp.move.get("lunge", 0.0)) + 0.4 or opp.st_time < atraso() * 0.65:
		return false
	vicio_julgado = inicio
	return randf() < level * 0.7


## A suprema acaba com o que resta de vida do rival?
func _suprema_mata(me: Fighter, opp: Fighter) -> bool:
	return me.meter >= 100.0 and opp.hp <= SUPREMA.get(me.data.id, 180.0) * 0.9 * (1.2 if me.desperto_t > 0.0 else 1.0) * maxf(0.4, 1.0 - 0.07 * opp.combo_taken)


## Nao abre o ataque do mesmo jeito mais de duas vezes seguidas.
func _varia(q: Array, me: Fighter) -> Array:
	if q[0][0] == ultimo:
		seguidas += 1
		if seguidas > 2 and ultimo == "fwd":  # em vez da mesma investida, chega andando
			seguidas = 0
			move_dir = float(me.facing)
			move_t = 0.3
			return []
		if seguidas > 2:
			var outros := ["light", "heavy", "low", "throw"].filter(func(n): return n != ultimo)
			var n: String = outros.pick_random()
			q = _combo(me) if n == "light" else [[n, 0.35]]
	if q[0][0] != ultimo:
		ultimo = q[0][0]
		seguidas = 1
	return q


func _combo(me: Fighter) -> Array:
	var fim: String = "heavy" if randf() < mestria() else ["heavy", "heavy", "fwd", "low"].pick_random()
	var q := [["light", 0.2], ["light", 0.2], ["light", 0.24], [fim, 0.3]]
	if randf() < 0.35 * (1.0 - mestria()):  # as vezes encurta para surpreender
		q.remove_at(2)
	if me.meter >= 100.0 and randf() < level * 0.5:
		q.append(["ult", 0.2])
	elif me.meter >= 25.0 and randf() < 0.3 * (1.0 - mestria()):
		q.append([["special", "special2"].pick_random(), 0.2])
	if level < 0.45 or randf() > level + 0.25:  # nas dificuldades baixas os combos saem pela metade
		q.resize(randi_range(1, 2))
	return q


## Rival no chao: cerca quem costuma fugir, espera quem rola para as costas, e as vezes so recua. Nunca e certeza.
func _espera_levantar(me: Fighter, toward: float, dist: float) -> void:
	queue.clear()
	move_dir = 0.0
	move_t = 0.0
	if randf() < jeito.provoca * 0.35:  # graca para a plateia: pulinhos, ou chama com a guarda
		queue = [["jump", 0.8], ["jump", 0.1]] if randf() < 0.5 else [["block", 0.14], ["block", 0.14], ["block", 0.14]]
		wait_t = 0.15
		return
	if level < 0.45 and randf() < 0.45:  # comemora cedo demais
		pausa_t = randf_range(0.7, 1.2)
		passo = -toward
		return
	if randf() > level * (0.45 + est[0] * 0.35 + (jeito.parede * 0.3 if _encurralado(me.opp, toward) else 0.0)):
		move_dir = -toward if randf() < 0.5 else 0.0
		move_t = randf_range(0.3, 0.6)
	elif rola_lado < -0.3 or dist > 1.6:
		move_dir = toward
		move_t = 0.4 if dist > 1.6 or rola_lado < -0.6 else 0.25
	elif rola_lado > 0.3:  # fica no lugar e bate quando ele aparece atras
		queue = [["light", 0.2], ["light", 0.2], ["heavy", 0.3]]
		wait_t = 0.45
	else:
		queue = [[["throw", "low", "light", "light"].pick_random(), 0.35]]
		wait_t = randf_range(0.3, 0.6)


## Ate onde o primeiro golpe fraco alcanca, contando o passo a frente.
func _near(me: Fighter) -> float:
	return clampf(me.moves.light1.reach + me.moves.light1.lunge * 0.6, 1.1, 1.9)
