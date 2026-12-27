class_name CameraLuta
extends RefCounted
## Camera, tremor e quadro de impacto.

var m: Jogo
var quadro_tw: Tween
var quadro_fundo: MeshInstance3D
var quadro_de: Fighter
var cam_gira := 0.0


func _init(jogo: Jogo) -> void:
	m = jogo


func shake(a: float) -> void:
	m.shake_amp = maxf(m.shake_amp, a * float(m.aj.v("tremor")))


func _update_camera(delta: float) -> void:
	var pos: Vector3
	var look: Vector3
	match m.mode:
		"title":
			var ang := sin(m.clock * 0.25) * 0.45
			pos = Vector3(sin(ang) * 2.4, 1.35 + sin(m.clock * 0.3) * 0.1, 7.4)
			look = Vector3(sin(ang) * 1.4, 1.95, 0)
		"select":
			pos = Vector3(0, 1.4, 6.6)
			look = Vector3(0, 1.1, 0)
		"dialog":
			pos = Vector3(0, 1.5, 5.6)
			look = Vector3(0, 1.15, 0)
		"ending":
			pos = Vector3(sin(m.clock * 0.15) * 1.5, 1.4, 4.2)
			look = Vector3(0, 1.3, 0)
		"mode", "help", "diff", "options":
			var ang2 := sin(m.clock * 0.2) * 0.35
			pos = Vector3(sin(ang2) * 5.0, 1.5, 9.0)
			look = Vector3(sin(ang2) * 4.0, 2.2, 0)
		"stage":
			pos = Vector3(sin(m.clock * 0.25) * 2.0, 1.8, 11.0)
			look = Vector3(sin(m.clock * 0.25) * 2.0, 3.0, 0)
		_:
			if m.fighters.size() < 2:
				return
			var a: Fighter = m.fighters[0]
			var b: Fighter = m.fighters[1]
			var mid := (a.position + b.position) * 0.5
			var sep := absf(a.position.x - b.position.x)
			var dist := clampf(5.2 + sep * 0.55, 6.0, 12.0)
			var top := maxf(a.position.y, b.position.y)
			var hy := top * 0.42
			dist = minf(12.0, dist + top * 0.75)
			pos = Vector3(mid.x, 1.35 + hy + sep * 0.04, dist)
			look = Vector3(mid.x, 1.42 + hy + sep * 0.06, 0)
			if m.ult_freeze > 0.0 and m.ult_user:
				pos = m.ult_user.position + Vector3(m.ult_user.facing * -0.9, 1.5, 4.6)
				look = m.ult_user.position + Vector3(m.ult_user.facing * -0.9, 1.2, 0)
			elif m.mode == "results" or m.round_state == "over":
				var w: Fighter = m.match_winner
				if w:
					pos = w.position + Vector3(w.facing * 1.0, 1.5, 4.2)
					look = w.position + Vector3(0, 1.2, 0)
	var gira := 0.0
	var ritmo := 9.0 if m.ult_freeze > 0.0 else 5.0
	if m.mode == "fight" and m.round_state == "ko" and m.round_t < 0.7 and Engine.time_scale < m.base_speed:  # K.O.: chega perto de quem caiu
		var v: Fighter = m.fighters[0] if m.fighters[0].hp <= 0.0 else m.fighters[1]
		var lado := signf(v.position.x - v.opp.position.x)
		pos = Vector3(v.position.x - lado * 0.7, 1.2 + v.position.y * 0.6, 4.7)
		look = Vector3(v.position.x - lado * 0.45, 1.05 + v.position.y * 0.6, 0)
		gira = lado * 0.07
		ritmo = 16.0
	var k := minf(1.0, delta * ritmo)
	cam_gira = lerpf(cam_gira, gira, k)
	if m.cam_target == Vector3.ZERO:
		m.cam_target = pos
		m.cam_look = look
	m.cam_target = m.cam_target.lerp(pos, k)
	m.cam_look = m.cam_look.lerp(look, k)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * m.shake_amp * 0.5
	m.shake_amp = maxf(0.0, m.shake_amp - delta * 1.2)
	m.cam.position = m.cam_target + sh
	m.cam.look_at(m.cam_look + sh * 0.5)
	m.cam.rotate_object_local(Vector3.BACK, cam_gira)
	if m.stage_root:
		m.stage_root.follow(m.cam_target.x, m.cam)


## Quadro de impacto: a cena vira nanquim por um instante, com riscos saindo do ponto do golpe.
func impacto(f: Fighter, cor: Color, dura := 0.2) -> void:
	var clar: float = Arena.claroes
	if clar <= 0.0:
		return
	var mt: ShaderMaterial = m.quadro.material
	var tam := m.get_viewport().get_visible_rect().size
	quadro_de = f
	_quadro_foco()
	mt.set_shader_parameter("aspecto", tam.x / tam.y)
	mt.set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
	mt.set_shader_parameter("semente", randf() * 50.0)
	var cheio := clar >= 1.0
	mt.set_shader_parameter("forca", 1.0 if cheio else -1.0)
	_nanquim(cheio)
	m.quadro.visible = true
	if quadro_tw:
		quadro_tw.kill()
	quadro_tw = m.create_tween().set_ignore_time_scale(true)
	quadro_tw.tween_interval(dura)
	quadro_tw.tween_callback(func() -> void:
		_nanquim(false)
		m.quadro.hide()
		if cheio:
			m.flash(0.45))


## Os riscos seguem o lutador enquanto a camera se mexe.
func _quadro_foco() -> void:
	if is_instance_valid(quadro_de):
		m.quadro.material.set_shader_parameter("foco", m.cam.unproject_position(quadro_de.position + Vector3(0, 0.95, 0)) / m.get_viewport().get_visible_rect().size)


## Some com o cenario e deixa so os lutadores, em cinza, sobre um fundo verde que o quadro.gdshader troca pelos riscos.
func _nanquim(on: bool) -> void:
	if m.stage_root:
		m.stage_root.visible = not on
	m.fx.visible = not on
	for f in m.fighters:
		f.model.mat.set_shader_parameter("nanquim", 1.0 if on else 0.0)
		f.model.blob.visible = not on
		f.aura.visible = not on
	if quadro_fundo == null:
		quadro_fundo = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(300, 200)
		quadro_fundo.mesh = qm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.albedo_color = Color(0, 1, 0)
		bm.disable_fog = true
		quadro_fundo.material_override = bm
		quadro_fundo.position = Vector3(0, 0, -40)
		m.cam.add_child(quadro_fundo)
	quadro_fundo.visible = on
