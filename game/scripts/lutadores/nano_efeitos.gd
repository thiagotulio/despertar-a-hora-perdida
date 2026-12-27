extends RefCounted
## HABILIDADES. Uma instancia por lutador. f = Fighter, g = main.gd (Node). Deixe os dois SEM tipo e declare tipos nas variaveis locais.

const PRATA := Color(0.85, 0.95, 0.9)
const COPIA_VIDA := 6.0
const FALAS := ["Atualização disponível. Reiniciar durante a luta?", "Instalando punho gigante. Não desligue o herdeiro.",
	"Seu rival não é compatível com esta versão.", "Li os termos de uso por você. Aceitei tudo."]

var enxames: Array = []   # enxames soltos (perigos de main.gd)
var copia := {}           # holograma de pe, ou vazio
var t := 0.0


func reset(f: Fighter, _g: Jogo) -> void:
	enxames.clear()
	copia = {}
	f.moves.special2.cost = 25.0


func tick(f: Fighter, g: Jogo, dt: float) -> void:
	t += dt
	for h in enxames.duplicate():
		if h.life <= 0.0 or not is_instance_valid(h.node):
			enxames.erase(h)
			continue
		_guia(f, g, h, dt)
	if not copia.is_empty() and (copia.life <= 0.0 or not is_instance_valid(copia.node)):
		_esquece(f)
	# a CPU volta quando o rival passa perto do holograma
	if not copia.is_empty() and f.controller is FighterAI and copia.t > 0.8 and f.can_act() and g.round_state == "fight" \
			and absf(f.opp.position.x - copia.pos.x) < 1.5 and absf(f.position.x - copia.pos.x) > 1.2 and randf() < (f.controller as FighterAI).level * 0.05:
		f.buffer = "special2"
		f.buffer_t = 0.1


# ------------------------------------------------------------ Enxame

## Nuvem de nanitos: vai atras do rival devagar; quando encosta, gruda nele e morde ate acabar.
func ev_enxame(f: Fighter, g: Jogo) -> void:
	g.sfx("nano_enxame", 0.0, 0.05)
	var n := Node3D.new()
	n.set_meta("fase", 0.0)
	for i in 9:
		var s: Sprite3D = g.fx.prop("nano_robo", 0.72, false)
		n.add_child(s)
	var h := {"owner": f, "node": n, "pos": f.position + Vector3(f.facing * 1.0, 1.2, 0.2), "vel": Vector3(f.facing * 4.4, 0, 0), "half": Vector2(0.36, 0.36),
		"dmg": 17.0, "kb": 0.15, "stun": 0.36, "hits": 5, "rehit": 0.15, "last_kb": 2.2, "life": 2.6, "projectile": true, "hitstop": 0.025, "sfx": "nano_metal", "src": "special"}
	g.add_hazard(h)
	enxames.append(h)
	_nuvem(h, f.facing)


func _guia(f: Fighter, g: Jogo, h: Dictionary, dt: float) -> void:
	var dono: Fighter = h.owner  # muda quando a Rosalind devolve o enxame
	var alvo: Vector3 = dono.opp.position + Vector3(0, 0.95, 0.2)
	if h.count > 0:
		if h.projectile:  # grudou: nao e mais projetil e tem pouco tempo de vida
			h.projectile = false
			h.life = minf(h.life, 1.0)
			g.sfx("nano_enxame", -5.0, 0.05, 1.3)
		h.pos = alvo
		h.vel = Vector3.ZERO
		h.dir = dono.facing
		if h.count >= h.hits:
			h.life = minf(h.life, 0.12)
	else:
		var quer: Vector3 = alvo - h.pos
		quer.z = 0.0
		h.vel = h.vel.move_toward(quer.normalized() * 4.6, 12.0 * dt)
	_nuvem(h, 1 if h.vel.x >= 0.0 else -1)


## Os robozinhos giram em volta do centro, cada um no seu ritmo.
func _nuvem(h: Dictionary, lado: int) -> void:
	var n: Node3D = h.node
	var raio := 0.52 if h.count > 0 else 0.4
	for i in n.get_child_count():
		var s: Sprite3D = n.get_child(i)
		var a := t * (7.0 + i % 3 * 2.0) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4
		var r := raio * (0.45 + 0.55 * absf(sin(i * 1.7 + t * 3.0)))
		s.position = Vector3(cos(a) * r * 1.25, sin(a) * r, 0.02 * i)
		s.flip_h = lado < 0
		s.rotation.z = sin(t * 20.0 + i) * 0.3


# ------------------------------------------------------------ Copia de Seguranca

## Primeira vez: deixa o holograma. Segunda: volta para ele num piscar e o mesmo golpe sai la, mais forte.
func ev_copia(f: Fighter, g: Jogo) -> void:
	if g.round_state != "fight":
		return
	if copia.is_empty():
		_grava(f, g)
	else:
		_restaura(f, g)


func _grava(f: Fighter, g: Jogo) -> void:
	g.sfx("nano_copia", -2.0, 0.0)
	var n := Node3D.new()
	var corpo := SpriteBody.new()
	n.add_child(corpo)
	corpo.setup("nano", f.data.color, true)
	corpo.blob.visible = false
	var base: Sprite3D = g.fx.prop("nano_disco", 0.9)
	base.position = Vector3(0, -0.06, 0.12)
	n.add_child(base)
	var lado: int = f.facing
	var onde := Vector3(f.position.x, 0, -0.25)
	var cam: Camera3D = g.cam
	var pisca := func(tt: float) -> Vector3:
		corpo.show_frame("idle", 0, int(tt * 9.0) % corpo.count("idle"))
		corpo.place(lado, cam)
		var acaba := clampf((COPIA_VIDA - tt) / 1.2, 0.25, 1.0)  # vai falhando perto do fim
		corpo.mat.set_shader_parameter("fade", clampf(tt * 5.0, 0.0, 1.0) * (0.62 + 0.12 * sin(tt * 31.0)) * acaba)
		return onde
	copia = {"owner": f, "node": n, "pos": onde, "path": pisca, "hits": 0, "life": COPIA_VIDA}
	g.add_hazard(copia)
	f.moves.special2.cost = 0.0


func _restaura(f: Fighter, g: Jogo) -> void:
	var de: Vector3 = f.position
	g.fx.afterimage(f)
	g.fx.smoke(de + Vector3(0, 0.9, 0), f.data.color, 20)
	f.position = Vector3(clampf(copia.pos.x, -g.STAGE_HALF, g.STAGE_HALF), 0, 0)
	f.vel = Vector3.ZERO
	f.invuln = maxf(f.invuln, 0.15)
	f.face_opp()
	f.move = f.move.duplicate()
	f.move.merge({"dmg": 74.0, "kb": 3.6, "stun": 0.55, "launch": 5.5, "hitstop": 0.12}, true)
	g.fx.spark(f.position + Vector3(0, 1.0, 0.2), f.data.color, 0, true)
	g.sfx("nano_copia", 0.0, 0.0, 1.5)
	copia.life = 0.0
	_esquece(f)


func _esquece(f: Fighter) -> void:
	copia = {}
	f.moves.special2.cost = 25.0


# ------------------------------------------------------------ Atualizacao Total

func ev_atualizacao(f: Fighter, g: Jogo) -> void:
	g.show_system("[ IA ]", FALAS.pick_random(), 1.8, f.data.color)
	g.sfx("nano_metal", 0.0, 0.0, 0.6)
	g.sfx("boom", -6.0, 0.0, 1.2)
	g.flash(0.35, f.data.color)
	g.fx.pillar(f.position, f.data.color)
	# punhos de metal, um de cada lado
	for i in 4:
		var lado: int = f.facing if i % 2 == 0 else -f.facing
		var alto := 1.25 if i < 2 else 0.8
		var h := {"owner": f, "node": null, "pos": Vector3(0, alto, 0), "half": Vector2(0.7, 0.8), "dmg": 38.0, "kb": 0.3, "stun": 0.8,
			"delay": 0.16 + i * 0.24, "life": 0.14, "dir": lado, "hitstop": 0.06, "cost": 100.0, "track": 0.0, "sfx": "hit_heavy"}
		h["start"] = _soco.bind(f, g, h, lado)
		g.add_hazard(h)
	# e o gigante, do ceu
	var n: Sprite3D = g.fx.prop("nano_punho", 2.3)
	var p := {"owner": f, "node": n, "pos": Vector3(0, 9.0, 0.25), "vel": Vector3(0, -46.0, 0), "half": Vector2(1.3, 0.7), "mid": 0.7, "dmg": 150.0, "kb": 3.0,
		"stun": 0.7, "launch": 10.0, "delay": 1.24, "life": 0.196, "dir": f.facing, "hitstop": 0.18, "cost": 100.0, "track": 0.0, "on_end": _pouso}
	p["start"] = _aviso.bind(f, g, p)
	g.add_hazard(p)


func _soco(f: Fighter, g: Jogo, h: Dictionary, lado: int) -> void:
	var s: Sprite3D = g.fx.prop("nano_punho", 0.95, false)
	g.fx.add_child(s)
	s.rotation.z = lado * PI * 0.5  # o desenho aponta para baixo
	s.global_position = Vector3(h.pos.x - lado * 3.2, h.pos.y, 0.3)
	var tw := s.create_tween()
	tw.tween_property(s, "global_position:x", h.pos.x - lado * 1.0, 0.07)
	tw.tween_interval(0.13)
	tw.tween_property(s, "global_position:x", h.pos.x - lado * 2.6, 0.12)
	tw.parallel().tween_property(s, "scale", Vector3(0.05, 0.6, 1.0), 0.12)
	tw.tween_callback(s.queue_free)
	g.fx.spark(Vector3(h.pos.x, h.pos.y, 0.3), PRATA, lado)
	g.sfx("nano_metal", -4.0, 0.1, 0.9)


func _aviso(f: Fighter, g: Jogo, h: Dictionary) -> void:
	g.fx.mark(Vector3(h.pos.x, 0, 0), f.data.color, 1.3, 0.18)
	g.sfx("slash", 0.0, 0.0, 0.4)


## O punho encosta no chao, fica um instante e se desmancha em metal.
func _pouso(h: Dictionary) -> void:
	var f = h.owner
	if not is_instance_valid(f):
		return
	var g = f.game
	var x: float = h.pos.x
	if is_instance_valid(h.node):
		h.node.visible = false
	var s: Sprite3D = g.fx.prop("nano_punho", 2.3)
	g.fx.add_child(s)
	s.global_position = Vector3(x, -0.1, 0.25)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3(1.12, 0.88, 1.0), 0.05)
	tw.tween_property(s, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(0.35)
	tw.tween_property(s, "scale", Vector3(1.25, 0.02, 1.0), 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)
	g.fx.dust(Vector3(x, 0, 0), 2.2)
	g.fx.spark(Vector3(x, 0.4, 0.4), f.data.color, 0, true)
	g.fx.pillar(Vector3(x, 0, 0), f.data.color)
	g.flash(0.45, Color(0.9, 1.0, 0.8))
	g.sfx("boom", 2.0, 0.0, 0.8)
	g.shake(0.5)
