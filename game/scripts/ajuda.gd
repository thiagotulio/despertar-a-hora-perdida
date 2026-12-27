class_name Ajuda
extends Fighter
## Modo Equipe: o proximo companheiro salta para dentro da tela, da o golpe longo dele e sai.
## Aproveita do Fighter so o desenho e o alcance do golpe. Nao esta em m.fighters: ninguem o acerta, e quem bate, para as regras,
## e o lutador em campo (dono). E filho do dono: some junto com ele em recomeco, saida e fim de luta, e o replay o grava.

const CUSTO := 25.0
const RECARGA := 8.0
const FORCA := 0.6        # do dano do golpe
const ENTRADA := 0.34
const SAIDA := 0.42
const FUNDO := -0.12      # um pouco atras dos dois

var dono: Fighter
var fase := ""            # "" fora da tela | entra | bate | sai
var recarga := 0.0
var pedido_t := 0.0
var cpu_t := 1.0
var de := Vector3.ZERO
var ate := Vector3.ZERO


func prepara(f: Fighter, i: int, roupa: int) -> void:
	dono = f
	game = f.game
	pid = f.pid
	data = Roster.LIST[i]
	opp = f.opp
	cor = roupa
	top_level = true
	visible = false
	f.add_child(self)
	model = SpriteBody.new()
	add_child(model)
	model.setup(data.id, data.color, false, cor)
	model.mat.set_shader_parameter("fade", 1.0)
	var lt: Array = game.sprite_light
	model.set_light(lt[0], lt[1], lt[2], lt[3])
	move_name = "fwd"
	move = Golpes.moves_for(data.id).fwd
	_fit("fwd", move)


func pronta() -> bool:
	return fase == "" and recarga <= 0.0


## Chamado no comeco de cada passo da luta, antes dos lutadores: o avanco pedido junto nao sai.
func passo(dt: float) -> void:
	recarga = maxf(0.0, recarga - dt)
	pedido_t -= dt
	if dono.inp.get("ajuda", false):
		dono.inp.erase("dash")
		pedido_t = 0.2  # vale um instante, como os golpes
	elif dono.controller is FighterAI and _cpu_quer(dt):
		pedido_t = 0.05
	if pedido_t > 0.0:
		_tenta()
	if fase != "":
		_age_ajuda(dt)


## A CPU chama de vez em quando, com o rival ao alcance; quanto mais forte, mais vezes.
func _cpu_quer(dt: float) -> bool:
	cpu_t -= dt
	if cpu_t > 0.0:
		return false
	cpu_t = 0.5
	var d := absf(opp.position.x - dono.position.x)
	return pronta() and dono.meter >= CUSTO and dono.can_act() and d > 1.0 and d < 3.8 and opp.invuln <= 0.0 \
			and not opp.state in [Estado.DOWN, Estado.GETUP, Estado.KO] and randf() < 0.16 * dono.controller.level


func _tenta() -> void:
	if not pronta() or game.round_state != "fight" or dono.hp <= 0.0:
		pedido_t = 0.0
		return
	if not dono.can_act() or dono.position.y > 0.0:
		return
	pedido_t = 0.0
	if dono.meter < CUSTO:
		game.no_mana(dono)
		return
	dono.meter -= CUSTO
	recarga = RECARGA
	game.equipe.ajudas[pid] += 1
	facing = dono.facing
	var x: float = opp.position.x - facing * (move.reach + float(move.get("lunge", 0.0))) * 0.7
	var a := dono.position.x - facing * 0.6
	var b := dono.position.x + facing * 1.6
	ate = Vector3(clampf(clampf(x, minf(a, b), maxf(a, b)), -ARENA, ARENA), 0.0, FUNDO)
	de = ate + Vector3(-facing * 3.4, 3.2, 0.0)
	hits_in_move = 0
	last_hit_t = -10.0
	arc_done = false
	_fase("entra")
	visible = true
	model.mat.set_shader_parameter("fade", 1.0)
	game._tag(pid, "%s!" % data.name)
	game.sfx("jump", -5.0, 0.1, 1.2)


func _fase(s: String) -> void:
	fase = s
	st_time = 0.0


func _age_ajuda(dt: float) -> void:
	st_time += dt
	match fase:
		"entra":
			var k := minf(1.0, st_time / ENTRADA)
			position = Vector3(lerpf(de.x, ate.x, k), de.y * (1.0 - k * k), FUNDO)
			play("jump", st_time, 14.0)
			if k >= 1.0:
				game.fx.dust(position, 0.7)
				_fase("bate")
		"bate":
			_bate(dt)
		"sai":
			var k := minf(1.0, st_time / SAIDA)
			position = Vector3(de.x - facing * 3.6 * k, 6.0 * k * (1.4 - k), FUNDO)
			play("jump", st_time, 14.0)
			model.mat.set_shader_parameter("fade", clampf((1.0 - k) * 2.5, 0.0, 1.0))
			if k >= 1.0:
				fase = ""
				visible = false
	_mostra()


func _bate(dt: float) -> void:
	var s: float = move.startup
	var a: float = move.active
	var gap: float = (opp.position.x - position.x) * facing
	if st_time < s + a * 0.5 and not (gap > 0.0 and gap < 0.8 and opp.position.y < 1.2):
		position.x = clampf(position.x + facing * float(move.get("lunge", 0.0)) / (s + a * 0.5) * dt, -ARENA, ARENA)
	play_move()
	if st_time >= s and not arc_done:
		arc_done = true
		game.golpe_som.vento(self)
	var n: int = move.get("hits", 1)
	if st_time >= s and dono.hp > 0.0 and hits_in_move < n and (hits_in_move == 0 or st_time - last_hit_t >= move.get("rehit", 99.0)) \
			and live(st_time) and strike_hit():
		var res := _acerta(hits_in_move == n - 1)
		if res != "":
			hits_in_move += 1
			last_hit_t = st_time
		if res == "block" and opp.state == Estado.IDLE:  # Hora Perdida: anula o resto
			hits_in_move = n
	if st_time >= s + a + move.recovery:
		de = position
		_fase("sai")
		game.sfx("jump", -9.0, 0.1, 1.2)


## O golpe passa pelas regras de sempre, em nome do dono, sem a forca extra que ele tiver agora.
func _acerta(ultimo: bool) -> String:
	var mv := move.duplicate()
	mv.erase("startup")  # nao e o corpo do dono: a redoma do gato e a Hora Perdida nao pegam nele
	var peso: float = FORCA * data.power / dono.data.power
	if dono.desperto_t > 0.0:
		peso /= 1.2
	if dono.boost > 0.0:
		peso /= 1.25
	for k in ["dmg", "last_dmg"]:
		if mv.has(k):
			mv[k] = mv[k] * peso
	mv.merge({"contact": contact, "src": "ajuda", "som": SonsGolpe.TIPOS.get(data.id, {}).get("fwd", "soco")}, true)
	var d := int(signf(opp.position.x - dono.position.x))  # empurra para longe do dono, e a defesa de frente vale
	var res: String = game.apply_hit(dono, opp, mv, ultimo, d if d != 0 else facing)
	if opp.hp <= 0.0:
		dono.invuln = maxf(dono.invuln, 0.1)  # neste mesmo passo nada mais derruba o dono
		if pid == 0 and game.conq.vale():
			game.conq.marca("assist")
	return res


func _mostra() -> void:
	model.place(facing, game.cam)


## No quadro de impacto tudo vira nanquim: ele tambem.
func _process(_dt: float) -> void:
	if visible:
		model.mat.set_shader_parameter("nanquim", dono.model.mat.get_shader_parameter("nanquim"))
		model.blob.visible = dono.model.blob.visible
