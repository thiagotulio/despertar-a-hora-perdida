class_name Travessia
extends Node
## Travessia: um golpe de peso joga o rival ferido na parede, a hora racha e a luta segue em outra arena.
## No maximo uma vez por luta. Enquanto passa, a logica da luta fica parada: quem anda e o passo() daqui.
## O round seguinte continua na arena nova; a revanche volta para a escolhida, porque main.stage_idx nao muda.

const LIMIAR := 0.5       # vida (fracao) abaixo da qual a parede racha
const DANO := 25.0        # fixo: nunca derruba nem tira a frente de quem apanhou
const RACHA := 0.55       # segundos ate o vidro ceder
const QUEDA := 0.55       # e ate os dois chegarem ao chao
const FIM := 1.25
const ALTO := 6.5
const FRACOS := ["light1", "light2", "light3", "air", "air2", "low", "throw"]
## Fora daqui a arena faz parte da historia, da condicao ou da aula.
const MODOS := [Modo.CPU, Modo.DOIS, Modo.CPU_CPU, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.EQUIPE, Modo.SOMBRA]
const RESET := ["casulo", "dami", "nano", "rosa"]  # habilidades presas a golpes soltos, que somem na travessia

var m: Jogo
var usada := false
var ativa := false
var trocou := false
var chegou := false
var t := 0.0
var quem: Fighter          # quem bateu na parede
var pendente: Fighter      # bateu neste passo; so vale depois de conferidos os nocautes
var peso := [false, false] # o ultimo golpe que cada lado levou foi de peso?
var destino := -1
var atual := -1            # indice da arena em que a luta esta
var nova: Arena
var nova_env: Environment
var palco: SubViewport     # a arena nova e desenhada aqui na entrada da luta, para nada compilar no meio do golpe
var foto: SubViewport      # o quadro que se parte: a cena sem o placar
var foto_cam: Camera3D
var vidro: Vidro
var sorteio := RandomNumberGenerator.new()  # so dele: nao gasta o acaso da luta
var total := 0             # travessias desde a abertura do jogo (medicoes)


func _init(jogo: Jogo) -> void:
	m = jogo


## Saiu da luta sem passar por clear_fighters (CPU x CPU volta direto ao menu).
func _process(_delta: float) -> void:
	if ativa and m.mode != "fight":
		limpa()


## Tudo volta ao comeco: chamado quando os lutadores somem.
func limpa() -> void:
	if ativa and m.fighters.size() == 2:
		m.hitstop = 0.0
		for f in m.fighters:
			f.position.y = 0.0
	ativa = false
	usada = false
	pendente = null
	quem = null
	peso = [false, false]
	destino = -1
	_solta()


func _solta() -> void:
	for n in [nova, palco, foto, vidro]:
		if is_instance_valid(n):
			n.queue_free()
	nova = null
	palco = null
	foto = null
	vidro = null


func comeca() -> void:
	atual = m.stage_idx
	if not vale():
		return
	var l := range(Roster.STAGES.size())
	l.erase(m.stage_idx)
	if m.auto_mode != "":  # nos testes a mesma semente leva a mesma arena
		sorteio.seed = hash([m.sel, m.stage_idx])
	destino = l[sorteio.randi() % l.size()]
	ResourceLoader.load_threaded_request(_pintura())


func _pintura() -> String:
	return "res://assets/stages/%s.png" % Roster.STAGES[destino].id


## Esta luta pode mudar de arena?
func vale() -> bool:
	return m.aj.v("travessia") and m.game_mode in MODOS and not (m.game_mode == Modo.TORRE and m.sel[1] == Roster.BOSS)


# ================================================================== quando

## Regras.apply_hit avisa cada golpe que entrou sem defesa.
func levou(def: Fighter, mv: Dictionary) -> void:
	var n: String = def.opp.move_name if mv.has("startup") else mv.get("src", "special")
	peso[def.pid] = not n in FRACOS


## O lutador lancado encostou no limite.
func encosta(f: Fighter) -> void:
	if pode(f):
		pendente = f


func pode(f: Fighter) -> bool:
	return not usada and not ativa and destino >= 0 and vale() and m.mode == "fight" and m.round_state == "fight" and peso[f.pid] \
			and f.state == Estado.LAUNCHED and f.hp > 0.0 and f.opp.hp > 0.0 and f.hp <= f.max_hp * LIMIAR


## Fim do passo da luta: ninguem caiu nem comecou suprema junto com a batida.
func depois() -> void:
	var f := pendente
	pendente = null
	if f and pode(f) and m.ult_freeze <= 0.0:
		_racha(f)


# ================================================================== a sequencia

## Chamado no comeco de cada passo da fisica. true: a luta espera.
func passo(dt: float) -> bool:
	if not ativa:
		if destino >= 0 and m.round_state == "intro":  # ninguem joga ainda: a hora de carregar
			if nova == null and m.round_t > 0.9:
				_monta()
			elif foto == null and nova and m.round_t > 1.1:
				_camara()
		return false
	t += dt
	m.hitstop = 0.05  # para o que anda junto com os golpes (grupo "relogio")
	if not trocou:
		for f in m.fighters:
			f.animate(0.0)
		if t >= RACHA:
			_troca()
	else:
		_cai(dt)
	if vidro:
		vidro.t = t
		vidro.queue_redraw()
	if t >= FIM:
		ativa = false
		m.hitstop = 0.0
		_solta()
	return true


func _racha(f: Fighter) -> void:
	usada = true
	ativa = true
	trocou = false
	chegou = false
	total += 1
	quem = f
	t = 0.0
	if nova == null:
		_monta()
	for x in m.fighters:
		x.buffer = ""
		x.espera.clear()
		x.vel = Vector3.ZERO
		x.flash_t = 0.0  # senao ele cairia inteiro branco
	if m.quadro.visible:  # quadro de impacto ainda na tela
		if m.camera.quadro_tw:
			m.camera.quadro_tw.kill()
		m._nanquim(false)
		m.quadro.hide()
	_camara()
	vidro = Vidro.new()
	vidro.set_anchors_preset(Control.PRESET_FULL_RECT)
	vidro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.quadro.get_parent().add_child(vidro)
	m.quadro.get_parent().move_child(vidro, m.quadro.get_index() + 1)  # por baixo do placar e dos menus
	var tela := m.get_viewport().get_visible_rect().size
	var foco := m.cam.unproject_position(f.position + Vector3(0, 1.0, 0)).clamp(tela * 0.08, tela * 0.92)
	vidro.parte(foto.get_texture() if foto else null, tela, foco, float(m.aj.v("tremor")))
	m.shake(0.35)
	m._vibra(f, "forte")
	m._vibra(f.opp, "forte")
	m._tag(f.opp.pid, "A HORA RACHOU!")
	m.sfx("perfect", 0.0, 0.0, 0.7)
	m.sfx("impacto", -3.0, 0.0, 1.3)


func _troca() -> void:
	trocou = true
	m.limpa_golpes()
	for n in m.fx.get_children():
		n.queue_free()
	for n in m.world.get_children():
		if not (n is Fighter or n is Arena):
			n.queue_free()
	m.replay.limpa()  # o replay do nocaute nao pode misturar as duas arenas
	m.stage_root.queue_free()
	if nova.get_parent():
		nova.get_parent().remove_child(nova)
	m.stage_root = nova
	m.world.add_child(nova)
	nova.viva.m = m
	nova.visible = true
	nova.atualiza()
	m.env_node.environment = nova_env
	atual = destino
	nova = null
	m.sprite_light = Arena.info(Roster.STAGES[atual].id).sprite
	var lt: Array = m.sprite_light
	var lado := signf(quem.position.x - quem.opp.position.x)
	if lado == 0.0:
		lado = 1.0
	for f: Fighter in m.fighters:
		if f.mod and f.data.id in RESET:
			f.mod.reset(f, m)
			if "last_hp" in f.mod:
				f.mod.last_hp = f.hp
		f.assina.reset()
		f.reforco.passos.clear()
		f.reforco.onda = 0
		f.set_state(Estado.LAUNCHED if f == quem else Estado.JUMP)
		f.wall_ok = false
		f.rola = 0
		f.vel = Vector3.ZERO
		f.position = Vector3((1.6 if f == quem else -1.6) * lado, ALTO, 0.0)
		f.face_opp()
	for f: Fighter in m.fighters:
		f.facing = 1 if f.opp.position.x > f.position.x else -1
		f.model.visible = true
		f.model.set_light(lt[0], lt[1], lt[2], lt[3])
		for a in f.get_children():
			if a is Ajuda:
				a.fase = ""
				a.visible = false
				a.model.set_light(lt[0], lt[1], lt[2], lt[3])
	m.cam_target = Vector3.ZERO  # a camera recomeca ja no lugar certo
	m.flash(0.8, Color(0.8, 0.95, 1.0))
	m.shake(0.3)
	m.sfx("burst", -2.0, 0.0, 1.25)
	m.sfx("impacto", 0.0, 0.0, 0.85)


func _cai(dt: float) -> void:
	var u := minf(1.0, (t - RACHA) / QUEDA)
	for i in 2:
		var f: Fighter = m.fighters[i]
		f.position.y = ALTO * (1.0 - u * u)
		f.st_time += dt
		f.inp = {}
		if f.controller == null and not f.dummy:  # da queda em diante os botoes ja valem, como no congelamento do impacto
			f.inp = m.human_input(i)
			f.feed()
			for k in ["jump", "dash", "ajuda"]:
				if f.inp.get(k):
					f.espera[k] = f.inp[k]
		f.animate(dt)
	if u >= 1.0 and not chegou:
		chegou = true
		quem.set_state(Estado.DOWN)
		quem.opp.set_state(Estado.IDLE)
		for f in m.fighters:
			m.fx.dust(f.position, 1.4 if f == quem else 0.8)
		m.shake(0.25)
		m._vibra(quem, "forte")
		m.golpe_som.toca("queda_forte", 1.0)
		m.golpe_som.toca("aterrissa", -2.0)
		m.announce(Roster.STAGES[atual].name, Color(0.55, 0.92, 1.0), 300.0, 0.62)  # acima das cabecas
		_machuca()


## Pouco e fixo. Para antes de matar e antes de passar quem apanhou para tras na conta do tempo.
func _machuca() -> void:
	var f := quem
	var chao := 1.0
	var r := f.opp.hp / f.opp.max_hp
	if f.hp / f.max_hp >= r:
		chao = maxf(chao, r * f.max_hp + 1.0)
	var antes := f.hp
	f.hp = minf(f.hp, maxf(chao, f.hp - DANO))
	m.est[f.opp.pid].dano += antes - f.hp


# ================================================================== preparo

## Monta a arena nova num mundo so dela e a desenha uma vez.
func _monta() -> void:
	var id: String = Roster.STAGES[destino].id
	ResourceLoader.load_threaded_get(_pintura())
	palco = SubViewport.new()
	palco.own_world_3d = true
	palco.size = Vector2i(320, 180)
	_qualidade(palco)
	add_child(palco)
	nova = Arena.new()
	palco.add_child(nova)
	nova_env = nova.setup(id)
	var c := Camera3D.new()
	c.fov = m.cam.fov
	c.far = m.cam.far
	c.environment = nova_env
	c.position = Vector3(0, 1.5, 9.0)
	palco.add_child(c)
	c.make_current()
	palco.oversampling_override = m.get_viewport().get_oversampling()
	var nome := HudLuta.Impacto.new()  # as letras grandes do nome tambem ficam prontas
	nome.m = m
	nome.texto = Roster.STAGES[destino].name
	nome.corte = 1.0
	palco.add_child(nome)


## Fotografa a cena de agora. Na entrada da luta serve so para reservar a memoria da placa.
func _camara() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := m.get_viewport()
	if foto == null:
		foto = SubViewport.new()
		foto.world_3d = vp.find_world_3d()
		foto_cam = Camera3D.new()
		foto.add_child(foto_cam)
		add_child(foto)
		foto_cam.make_current()
	_qualidade(foto)
	foto.size = Vector2i(vp.get_texture().get_size())
	foto_cam.fov = m.cam.fov
	foto_cam.far = m.cam.far
	foto_cam.h_offset = m.cam.h_offset
	foto_cam.global_transform = m.cam.global_transform


func _qualidade(s: SubViewport) -> void:
	var vp := m.get_viewport()
	s.msaa_3d = vp.msaa_3d
	s.screen_space_aa = vp.screen_space_aa
	s.scaling_3d_mode = vp.scaling_3d_mode
	s.scaling_3d_scale = vp.scaling_3d_scale
	s.render_target_update_mode = SubViewport.UPDATE_ONCE


# ================================================================== o vidro

## Cacos em aneis em volta da batida. Primeiro as rachaduras correm, em tres trancos como um ponteiro; depois tudo cai.
class Vidro extends Control:
	const SETORES := 14
	const ANEIS := [0.0, 0.05, 0.12, 0.22, 0.36, 0.56, 1.05]  # do ponto da batida ate alem do canto mais longe
	var tex: Texture2D
	var foco := Vector2.ZERO
	var raio := 1000.0
	var tela := Vector2(1600, 900)
	var treme := 1.0
	var cacos: Array = []
	var t := 0.0

	func parte(foto_tex: Texture2D, tam: Vector2, em: Vector2, tremor: float) -> void:
		tex = foto_tex
		tela = tam
		foco = em
		treme = tremor
		for c in [Vector2.ZERO, Vector2(tam.x, 0), Vector2(0, tam.y), tam]:
			raio = maxf(raio if c != Vector2.ZERO else 0.0, em.distance_to(c))
		var pts := []
		for a in ANEIS.size():
			var fila := []
			for s in SETORES:
				var ang := TAU * (s + randf_range(-0.3, 0.3) * float(a < ANEIS.size() - 1)) / SETORES
				var r: float = ANEIS[a] * raio * (randf_range(0.82, 1.18) if a < ANEIS.size() - 1 else 1.0)
				fila.append(em + Vector2.from_angle(ang) * r)
			pts.append(fila)
		for a in ANEIS.size() - 1:
			for s in SETORES:
				var p := (s + 1) % SETORES
				var q := [pts[a][s], pts[a + 1][s], pts[a + 1][p], pts[a][p]]
				if a == 0:
					_caco([q[0], q[1], q[2]])
				elif randf() < 0.5:
					_caco([q[0], q[1], q[2]])
					_caco([q[0], q[2], q[3]])
				else:
					_caco([q[0], q[1], q[3]])
					_caco([q[1], q[2], q[3]])

	func _caco(p: Array) -> void:
		var c: Vector2 = (p[0] + p[1] + p[2]) / 3.0
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for q in p:
			pts.append(q - c)
			uv.append((q / tela).clamp(Vector2.ZERO, Vector2.ONE))
		var fora := (c - foco).normalized()
		var d := c.distance_to(foco) / raio
		cacos.append({"c": c, "p": pts, "uv": uv, "d": d, "fora": fora, "solta": d * 0.16 + randf() * 0.07, "vel": fora * randf_range(160, 620) + Vector2(0, -randf_range(40, 260)),
			"gira": randf_range(-4.0, 4.0), "tomba": randf_range(3.0, 9.0), "luz": randf_range(0.72, 1.0), "treme": Vector2(randf_range(-1, 1), randf_range(-1, 1))})

	func _draw() -> void:
		if t < RACHA:
			_rachando(t / RACHA)
		else:
			_caindo(t - RACHA)

	func _rachando(k: float) -> void:
		if tex and t > 0.04:  # a foto ja esta pronta
			draw_texture_rect(tex, Rect2(Vector2.ZERO, tela), false)
		var frente: float = [0.2, 0.48, 1.1][mini(2, int(k * 3.0))] * (0.8 + 0.2 * smoothstep(0.0, 0.35, fmod(k * 3.0, 1.0)))
		var abre := 2.0 + 7.0 * k
		for x in cacos:
			if x.d > frente:
				continue
			var o: Vector2 = x.c + x.fora * abre * (1.0 - x.d * 0.5) + x.treme * 3.0 * treme * k
			var p := PackedVector2Array([o + x.p[0], o + x.p[1], o + x.p[2]])
			_pinta(p, x, 1.0)
			_borda(p, 0.35 + 0.65 * k)
		_relogio(k)

	func _caindo(s: float) -> void:
		for x in cacos:
			var u := maxf(0.0, s - x.solta)
			var a := 1.0 - smoothstep(0.28, 0.5, u)
			if a <= 0.0:
				continue
			var o: Vector2 = x.c + x.fora * 8.0 + x.vel * u + Vector2(0, 1500.0 * u * u)
			var b := Transform2D(x.gira * u, Vector2((1.0 - 0.5 * u) * cos(x.tomba * u), 1.0 - 0.5 * u), 0.0, o)
			var p: PackedVector2Array = b * x.p
			_pinta(p, x, a)
			_borda(p, a)

	func _pinta(p: PackedVector2Array, x: Dictionary, a: float) -> void:
		if absf((p[1] - p[0]).cross(p[2] - p[0])) < 2.0:  # de lado: nao ha o que desenhar
			return
		var c := Color(x.luz * 0.94, x.luz * 0.98, 1.0, a) if tex else Color(0.1, 0.2, 0.35, a * 0.5)
		draw_primitive(p, PackedColorArray([c, c, c]), x.uv, tex)

	func _borda(p: PackedVector2Array, a: float) -> void:
		var l := PackedVector2Array([p[0], p[1], p[2], p[0]])
		draw_polyline(l, Color(0.02, 0.05, 0.12, 0.6 * a), 7.0)
		draw_polyline(l, Color(0.82, 0.96, 1.0, 0.95 * a), 2.6, true)

	## O mostrador partido no ponto da batida: os ponteiros voltam.
	func _relogio(k: float) -> void:
		var r := 120.0 * minf(1.0, k * 5.0)
		var c := Color(0.8, 0.96, 1.0, 0.9)
		draw_arc(foco, r, 0.0, TAU, 48, c, 5.0, true)
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12.0)
			draw_line(foco + d * r * 0.84, foco + d * r * 0.96, c, 6.0 if i % 3 == 0 else 3.0, true)
		draw_line(foco, foco + Vector2.from_angle(-PI * 0.5 - k * k * TAU * 1.5) * r * 0.76, c, 5.0, true)
		draw_line(foco, foco + Vector2.from_angle(PI * 0.2 - k * k * TAU * 0.3) * r * 0.5, c, 8.0, true)
