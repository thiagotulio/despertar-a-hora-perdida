class_name Regras
extends RefCounted
## Regras da luta: dano, defesa, contra-golpe, agarrao, parede, Ruptura e Despertar.

const DESGASTE := 0.25   # quanto da forca do golpe vira desgaste na defesa
const COMBO_MAX := 24     # golpes seguidos: este derruba, e ate cair ninguem mais acerta (a suprema escapa do limite)
const TONTO := 0.95      # segundos aberto depois que a defesa quebra

var m: Jogo


func _init(jogo: Jogo) -> void:
	m = jogo


func _push_apart() -> void:
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	# câmera: não deixa se afastarem demais, nem com um deles no chao: juntar depois daria um tranco
	var sep := b.position.x - a.position.x
	if absf(sep) > 13.0:
		var excess := (absf(sep) - 13.0) * 0.5 * signf(sep)
		a.position.x += excess
		b.position.x -= excess
	if a.state in [Estado.DOWN, Estado.KO] or b.state in [Estado.DOWN, Estado.KO]:
		return
	if a.state == Estado.GETUP and a.rola != 0 or b.state == Estado.GETUP and b.rola != 0:
		return  # quem rola passa por tras
	if a.assina.passa_t > 0.0 or b.assina.passa_t > 0.0:
		return  # trocando de lado
	var dx := b.position.x - a.position.x
	if absf(dx) < 0.7 and absf(a.position.y - b.position.y) < 1.4:
		var push := (0.7 - absf(dx)) * 0.5
		var s := signf(dx) if dx != 0.0 else float(a.facing)
		a.position.x -= s * push
		b.position.x += s * push
	for f in m.fighters:
		f.position.x = clampf(f.position.x, -m.STAGE_HALF, m.STAGE_HALF)


func apply_hit(att: Fighter, def: Fighter, mv: Dictionary, last: bool, dir: int) -> String:
	if def.invuln > 0.0 or def.state in [Estado.DOWN, Estado.KO, Estado.GETUP, Estado.HELD] or m.round_state != "fight":
		return ""
	var dmg: float = mv.get("last_dmg", mv.dmg) if last else mv.dmg
	dmg *= att.data.power * (1.25 if att.boost > 0.0 else 1.0) * (1.2 if att.desperto_t > 0.0 else 1.0)
	if att.controller != null and not att.dummy and m.game_mode in [Modo.CPU, Modo.HISTORIA, Modo.SOMBRA]:
		dmg *= Roster.DIFFS[m.diff].dmg if att.pid == 1 else 1.0
	if m.game_mode == Modo.TORNEIO:
		dmg *= m.torneio.dano(att)
	elif m.equipe:
		dmg *= m.equipe.dano(att)
	var kb: float = mv.get("last_kb", mv.kb) if last else mv.kb
	var launch: float = mv.get("last_launch", mv.launch) if last else mv.launch
	var hit_y := def.position.y + 1.2
	var spark_pos := Vector3(def.position.x - dir * 0.25, hit_y, 0.3)
	if mv.has("contact"):
		spark_pos = mv.contact
	elif mv.has("startup") and not mv.get("throw", false):  # a faisca sai de onde a arma encostou
		spark_pos = att.contact
	if def.napping() and not mv.get("throw", false) and mv.get("cost", 0.0) < 100.0:
		_nap_shock(att, def, mv, spark_pos)
		return "block"
	if def.assina.aparou(att, mv, spark_pos, dir):
		return "block"
	var blocking: bool = def.state in [Estado.BLOCK, Estado.BLOCKSTUN] and def.position.y <= 0.01 and dir == -def.facing
	if blocking and not mv.get("unblockable", false):
		if def.guard_t <= Fighter.PERFECT:
			_perfect_guard(att, def, mv, spark_pos)
			return "block"
		var chip: float = mv.get("chip", 0.12 if mv.get("cost", 0.0) > 0.0 else 0.04)
		def.hp = maxf(1.0, def.hp - dmg * chip)
		if mv.get("quebra", false) or _desgasta(def, dmg * (0.5 if mv.get("cost", 0.0) >= 100.0 else 1.0)):  # a suprema tem muitos golpes
			_quebra_defesa(att, def, spark_pos, dir)
			return "block"
		def.stun = maxf(0.15, mv.stun * 0.6)
		def.set_state(Estado.BLOCKSTUN)
		def.vel.x = dir * (kb * 0.7 + 1.0)
		if m.treino:
			m.treino.toque(att, def, mv, dmg * chip, true)
		if m.torre:
			m.torre.defendeu(att, def)
		_ganha(def, 3.0)
		att.meter = minf(100.0, att.meter + 2.0)
		m.fx.spark(spark_pos, Color(0.5, 0.8, 1.0), dir)
		m.golpe_som.defesa(att, mv)
		m.hitstop = 0.04
		m._vibra(def, "defesa")
		return "block"
	# pegou o rival no meio do proprio golpe
	var contra: bool = def.state == Estado.ATTACK and def.st_time < def.move.startup + def.move.active and not def.move.get("armor", false)
	if contra:
		dmg *= 1.25
		m.contras += 1
		m.est[att.pid].contras += 1
	var scale := maxf(0.3, 1.0 - 0.07 * def.combo_taken)
	dmg *= scale
	if m.torre:
		dmg = m.torre.ajusta(att, def, dmg, mv.get("cost", 0.0) > 0.0)
	if m.fenda:
		dmg = m.fenda.ajusta(att, def, dmg)
	elif m.contrato:
		dmg = m.contrato.ajusta(att, def, dmg, mv)
	var e: Dictionary = m.est[att.pid]
	e.neste = dmg if def.combo_taken == 0 else e.neste + dmg
	e.dano += minf(dmg, def.hp)
	m.licao.levou(att, def, mv, minf(dmg, def.hp))
	m.travessia.levou(def, mv)
	def.hp = maxf(0.0, def.hp - dmg)
	def.combo_taken += 1
	e.golpes += 1
	e.combo = maxi(e.combo, def.combo_taken)
	if m.torre and def.hp <= 0.0 and m.torre.levanta(def):
		def.invuln = 1.2
		m.flash(0.5, Color(1.0, 0.7, 0.2))
		m.fx.clock_face(def.position + Vector3(0, 1.1, 0), Color(1.0, 0.7, 0.2))
		m.sfx("perfect", 0.0, 0.0)
		m._tag(def.pid, "HORA EXTRA!")
	def.hurt_by_ult = mv.get("cost", 0.0) >= 100.0
	if m.aula and att.pid == 0:
		m.aula.on_hit(att.move_name if mv.has("startup") else "", def.combo_taken)
	if m.trial and att.pid == 0:
		m.trial.on_hit(att.move_name if mv.has("startup") else mv.src, def.combo_taken == 1, not mv.has("startup"))
	if m.training():
		def.hp = maxf(1.0, def.hp)
		if att.pid == 0:
			m.train_dmg = dmg if def.combo_taken == 1 else m.train_dmg + dmg
			m.train_hits = def.combo_taken
		if m.treino:
			m.treino.toque(att, def, mv, dmg, false, contra)
		m.train_t = 0.0
	def.flash_t = 0.07
	if def.hp > 0.0:
		m.vozes.dor(def, contra or mv.get("hitstop", 0.06) >= 0.1)
	var pid_att := att.pid
	m.combo_lbl_show(pid_att, def.combo_taken)
	var before_att := att.meter
	var before_def := def.meter
	att.meter = minf(100.0, att.meter + dmg * 0.11 + 1.0)
	def.meter = minf(100.0, def.meter + dmg * 0.06)
	if before_att < 100.0 and att.meter >= 100.0:
		_gain_check(att)
	if before_def < 100.0 and def.meter >= 100.0:
		_gain_check(def)
	var airborne := def.position.y > 0.05 or def.state == Estado.LAUNCHED
	if def.hp > 0.0 and def.state == Estado.ATTACK and def.move.get("armor", false) and def.st_time < def.move.startup + def.move.active \
			and not mv.get("throw", false) and mv.get("cost", 0.0) < 100.0:  # couraca: sente o golpe, mas nao para
		m.hitstop = 0.07
		m.fx.spark(spark_pos, Color(1, 0.9, 0.6), dir, true)
		m.golpe_som.toca("defesa_forte", 1.5)
		def.assina.aguentou()
		def.combo_taken = 0  # ninguem ficou preso: o proximo golpe abre outro combo
		return "hit"
	if def.hp <= 0.0:
		def.set_state(Estado.LAUNCHED)
		def.vel = Vector3(dir * 5.0, 8.0, 0)
	elif launch > 0.0 or airborne:
		def.set_state(Estado.LAUNCHED)
		var pop := launch if launch > 0.0 else maxf(3.0, 6.0 - def.combo_taken * 0.4)
		def.vel = Vector3(dir * maxf(kb * 0.6, 1.2), pop, 0)
		if mv.get("wall", false):
			def.wall_ok = true
		if att.position.y > 0.05 and att.move_name in ["air", "air2"] and mv.has("startup"):  # os dois ficam um instante no ar
			att.vel = Vector3(dir * 1.6, 4.6, 0)
			def.vel = Vector3(dir * 1.7, 4.9, 0)
	elif mv.get("freeze", 0.0) > 0.0:
		def.stun = mv.freeze
		def.set_state(Estado.FROZEN)
	else:
		def.stun = mv.stun + (0.14 if contra else 0.0)
		def.set_state(Estado.HITSTUN)
		def.vel.x = dir * kb
		if mv.get("pull", false):  # traz o rival ate a frente de quem puxou
			def.vel.x = -dir * minf(11.0, sqrt(22.0 * maxf(0.0, absf(def.position.x - att.position.x) - 1.2)))
	if def.combo_taken >= COMBO_MAX and def.hp > 0.0 and mv.get("cost", 0.0) < 100.0:
		def.set_state(Estado.LAUNCHED)
		def.vel = Vector3(dir * 3.0, 4.0, 0)
		def.wall_ok = false
		def.invuln = 1.2
	var big: bool = mv.get("hitstop", 0.06) >= 0.1 or last and mv.get("hits", 1) > 1
	m.hitstop = mv.get("hitstop", 0.06)
	if contra:
		m.hitstop += 0.06
		m.fx.spark(spark_pos, HudLuta.OURO, 0, true)
		m.sfx("contra", 0.0, 0.05)
		m._tag(att.pid, "CONTRAGOLPE!")
	m.shake(0.18 if big or contra else 0.07)
	m._vibra(def, "forte" if big else "leve")
	if big:
		m._vibra(att, "leve")
	m.fx.spark(spark_pos, att.data.color, dir, big)
	m.golpe_som.acerto(att, mv, big)
	return "hit"


## Gasta a defesa e diz se ela acabou. Nos desafios e nas licoes (fora a de quebrar) ela nao quebra.
func _desgasta(def: Fighter, forca: float) -> bool:
	if m.game_mode == Modo.DESAFIOS or m.game_mode == Modo.TUTORIAL and not (m.aula and m.aula.quebravel()):
		return false
	def.guarda += forca * DESGASTE * (m.fenda.desgaste() if m.fenda else m.contrato.desgaste() if m.contrato else 1.0)
	def.guarda_t = 1.1
	return def.guarda >= Fighter.GUARDA_MAX


## Defesa quebrada: quem so se tranca fica aberto por quase um segundo.
func _quebra_defesa(att: Fighter, def: Fighter, at: Vector3, dir: int) -> void:
	m.quebras += 1
	m.conq.conta("quebras", att)
	def.guarda = 0.0
	def.guard_t = 9.0
	def.stun = TONTO
	def.set_state(Estado.HITSTUN)
	def.combo_taken = 0
	def.vel.x = dir * 2.0
	m.hitstop = 0.16
	m.shake(0.25)
	m.flash(0.25, Color(0.6, 0.85, 1.0))
	m.fx.spark(at, Color(0.6, 0.85, 1.0), 0, true)
	m.fx.glow_burst(def.position + Vector3(0, 1.0, -0.2), Color(0.5, 0.8, 1.0), 1.0)
	m.golpe_som.toca("defesa_forte", 4.0, 0.75)
	m.golpe_som.toca("parede", 0.0, 1.35)
	m._vibra(def, "forte")
	m._tag(att.pid, "DEFESA QUEBRADA!")


## Mexeu com o gato dormindo: projetil vira energia, golpe corpo a corpo volta como choque.
func _nap_shock(att: Fighter, def: Fighter, mv: Dictionary, at: Vector3) -> void:
	m.sfx("choque", 0.0, 0.05)
	m.fx.spark(at, def.data.color, 0, true)
	if not mv.has("startup"):
		_ganha(def, 10.0)
		m._tag(def.pid, "ABSORVEU!")
		return
	var dir := 1 if att.position.x >= def.position.x else -1
	m.fx.bolt(Vector3(att.position.x, 0, 0), 1.3, "raio_azul")
	m.sfx("miau", 0.0, 0.05, 1.25)
	def.set_state(Estado.IDLE)
	def.invuln = 0.25
	att.model.visible = true
	apply_hit(def, att, {"dmg": 85.0, "kb": 4.0, "stun": 0.5, "launch": 6.5, "hitstop": 0.14, "cost": 25.0, "sfx": "choque",
		"src": "special2", "unblockable": true, "contact": at}, true, dir)
	m.auto.usou(def, "CHOQUE")
	m._tag(def.pid, "NÃO ACORDE\nO GATO!")


## Hora Perdida: defender no instante exato anula o golpe e, se for corpo a corpo, para o tempo do rival.
func _perfect_guard(att: Fighter, def: Fighter, mv: Dictionary, at: Vector3) -> void:
	def.guard_t = 9.0
	_ganha(def, 12.0)
	def.guarda = maxf(0.0, def.guarda - 40.0)  # acertar o instante tambem conserta a defesa
	def.set_state(Estado.IDLE)
	def.invuln = 0.1
	m.fx.clock_face(def.position + Vector3(0, 1.1, 0), def.data.color)
	m.fx.spark(at, Color(0.8, 0.95, 1.0), 0)
	m.sfx("perfect", 0.0, 0.0)
	m.sfx("block", -6.0, 0.0, 1.3)
	m.hitstop = 0.14
	m.shake(0.08)
	if mv.has("startup") and att.state == Estado.ATTACK:
		att.stun = 0.6
		att.set_state(Estado.FROZEN)
		att.model.visible = true
	m.perfects += 1
	m.est[def.pid].perfeitas += 1
	m._vibra(def, "perfeita")
	m._tag(def.pid, "HORA PERDIDA!")


func throw_release(att: Fighter, def: Fighter, mv: Dictionary) -> void:
	var dir := -att.facing if mv.back else att.facing
	def.position.x = clampf(att.position.x + dir * 0.7, -m.STAGE_HALF, m.STAGE_HALF)
	def.set_state(Estado.IDLE)
	apply_hit(att, def, mv, true, dir)
	m.throws += 1
	m.conq.conta("agarroes", att)


func throw_escape(att: Fighter, def: Fighter) -> void:
	for f in [att, def]:
		f.set_state(Estado.BACK)
		f.vel.x = -f.facing * 7.0
	m.fx.spark((att.position + def.position) * 0.5 + Vector3(0, 1.2, 0.2), Color(0.8, 0.95, 1.0), 0)
	m.golpe_som.toca("escapa", 1.0)
	m.hitstop = 0.08
	m._tag(def.pid, "ESCAPOU!")


## Pulo que persegue o rival lancado pelo golpe forte: abre o combo no ar.
func chase(f: Fighter) -> void:
	m.chases += 1
	m.conq.conta("pulos", f)
	f.set_state(Estado.JUMP)
	f.air_attack_used = false
	f.vel = Vector3(f.facing * 3.0, 11.0, 0)
	f.opp.vel = Vector3(f.facing * 2.7, 11.5, 0)
	m.fx.afterimage(f)
	m.fx.dust(f.position, 1.0)
	m.sfx("jump", -2.0, 0.05, 1.2)


## O rival encostou no limite da tela (os dois estao na distancia maxima)?
func at_edge(f: Fighter) -> bool:
	return absf(f.position.x - f.opp.position.x) >= 12.8


func wall_bounce(f: Fighter) -> void:
	m.walls += 1
	m.travessia.encosta(f)
	m.conq.conta("paredes", f.opp)
	var side := signf(f.vel.x)
	f.vel = Vector3(-side * 3.4, 8.0, 0)
	f.set_state(Estado.LAUNCHED)
	m.hitstop = 0.09
	m.shake(0.3)
	m.fx.spark(f.position + Vector3(side * 0.3, 1.0, 0.2), Color(1, 0.95, 0.85), int(-side), true)
	m.fx.dust(f.position, 1.4)
	m.golpe_som.toca("parede", 3.5)


## Ruptura: gasta duas barras para explodir a aura e sair do combo do rival.
func burst(f: Fighter) -> void:
	m.bursts += 1
	m.conq.conta("rupturas", f)
	f.meter -= Fighter.BURST
	f.invuln = 0.6
	f.wall_ok = false
	f.vel = Vector3(0, 4.0 if f.position.y > 0.05 else 0.0, 0)
	f.set_state(Estado.JUMP if f.position.y > 0.05 else Estado.IDLE)
	f.combo_taken = 0
	f.face_opp()
	var o: Fighter = f.opp
	if absf(o.position.x - f.position.x) < 4.0 and not o.state in [Estado.KO, Estado.DOWN, Estado.GETUP]:
		o.model.visible = true
		o.stun = 0.4
		o.set_state(Estado.HITSTUN)
		o.vel = Vector3(f.facing * 10.0, 0, 0)
	m.fx.clock_face(f.position + Vector3(0, 1.1, 0), f.data.color)
	m.fx.spark(f.position + Vector3(0, 1.1, 0.2), f.data.color, 0, true)
	m.flash(0.35, f.data.color)
	m.hitstop = 0.16
	m.shake(0.25)
	m.sfx("burst", 0.0)
	m._tag(f.pid, "RUPTURA!")


## Despertar: uma vez por luta, com pouca vida. Empurra o rival e deixa o lutador mais forte e mais rapido por um tempo.
func desperta(f: Fighter) -> void:
	m.despertares += 1
	f.despertou = true
	f.desperto_t = Fighter.DESPERTO
	f.pose_t = 0.0
	f.invuln = 0.6
	f.face_opp()
	f.vel = Vector3.ZERO
	f.set_state(Estado.DESPERTA)
	var o: Fighter = f.opp
	if absf(o.position.x - f.position.x) < 4.5 and not o.state in [Estado.KO, Estado.DOWN, Estado.GETUP, Estado.LAUNCHED]:
		o.model.visible = true
		o.stun = 0.35
		o.set_state(Estado.HITSTUN)
		o.vel = Vector3(f.facing * 11.0, 0, 0)
	m.ult_freeze = 1.1
	m.ult_user = f
	m._vibra(f, "suprema")
	m.fx.clock_face(f.position + Vector3(0, 1.1, 0), f.data.color)
	m.fx.glow_burst(f.position + Vector3(0, 1.0, -0.2), f.data.color, 1.6)
	m.impacto(f, f.data.color, 0.16)
	m.shake(0.3)
	m.sfx("desperta", 3.0, 0.0)
	var tw := f.create_tween().set_ignore_time_scale(true)  # preso ao lutador: some com ele. Primeiro o quadro, depois a faixa
	tw.tween_interval(0.17 / m.base_speed)
	tw.tween_callback(func() -> void:
		if is_instance_valid(f) and m.ult_user == f and m.ult_freeze > 0.0:
			m._show_cutin(f, "[ SISTEMA ]  %s RECUPEROU A HORA PERDIDA" % f.data.name, "DESPERTAR")
			m.sfx("voz_despertar", 3.0, 0.0))
	tw.tween_interval(0.5 / m.base_speed)  # e por fim o grito dele, depois do narrador
	tw.tween_callback(func() -> void:
		if is_instance_valid(f) and f.hp > 0.0 and f.desperto_t > 0.0:
			m.vozes.desperta(f))
	m.auto.usou(f, "DESPERTAR")


## Da mana e avisa so na hora em que a barra enche.
func _ganha(f: Fighter, v: float) -> void:
	var antes := f.meter
	f.meter = minf(100.0, f.meter + v)
	if antes < 100.0:
		_gain_check(f)


func _gain_check(f: Fighter) -> void:
	if f.meter >= 100.0:
		m.sfx("meter_full", -8.0, 0.0)
