class_name FX
extends Node3D
## Efeitos visuais: materiais toon, faíscas, cortes, fumaça e visuais dos especiais.

var toon_shader: Shader = preload("res://shaders/toon.gdshader")
var toon_skin_shader: Shader = preload("res://shaders/toon_skin.gdshader")
var outline_shader: Shader = preload("res://shaders/outline.gdshader")
var outline_mat: ShaderMaterial
var outline_thin: ShaderMaterial
var arc_mesh: ArrayMesh
var model_cache := {}
static var particulas := 1.0  # quantidade de faiscas, fumaca e poeira (Ajustes)
static var claroes := 1.0     # abaixo de 1 os efeitos nao piscam (Ajustes)

## Camada de render dos personagens (a luz de preenchimento so ilumina esta camada).
const CHAR_LAYER := 2
## Materiais de pecas pequenas (cabelo, rosto, maos, armas): contorno mais fino.
const THIN_OUTLINE := ["cabelo", "cabelo_raspado", "rosto", "luva", "faixa", "faixa_dobra", "cadarco", "metal",
	"ouro", "cabo", "lamina", "lamina_escura", "aco", "haste", "gravata", "detalhe", "cinto"]


func _ready() -> void:
	outline_mat = ShaderMaterial.new()
	outline_mat.shader = outline_shader
	outline_mat.set_shader_parameter("thickness", 0.009)
	outline_thin = ShaderMaterial.new()
	outline_thin.shader = outline_shader
	outline_thin.set_shader_parameter("thickness", 0.0045)
	arc_mesh = _build_arc()


static func _qtd(n: int) -> int:
	return maxi(3, roundi(n * particulas))


func add_mat(c: Color, energy := 2.0, alpha := 1.0) -> StandardMaterial3D:
	energy = 1.0 + (energy - 1.0) * 0.45  # brilho contido: o lutador continua visivel por baixo
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy, alpha)
	m.no_depth_test = false
	return m


func make_model(id: String, rim: Color, mats_out: Array, shadow := false) -> Node3D:
	if not model_cache.has(id):
		model_cache[id] = load("res://assets/models/%s.glb" % id)
	var ps: PackedScene = model_cache[id]
	var m: Node3D = ps.instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			var col := Color(0.8, 0.8, 0.8)
			var em := Color.BLACK
			var ee := 0.0
			var tex: Texture2D = null
			var etex: Texture2D = null
			var nm := ""
			if src:
				nm = src.resource_name
			if src is BaseMaterial3D:
				col = src.albedo_color
				tex = src.albedo_texture
				if src.emission_enabled:
					em = src.emission
					ee = src.emission_energy_multiplier * 1.5
					etex = src.emission_texture
			var sm := ShaderMaterial.new()
			sm.shader = toon_skin_shader if nm in ["rosto", "pele"] else toon_shader
			if etex:
				# so as partes claras da textura brilham (olhos), inclusive na versao sombra
				sm.set_shader_parameter("emission_tex", etex)
				sm.set_shader_parameter("use_emission_tex", true)
			if shadow:
				sm.set_shader_parameter("albedo", Color(rim.r * 0.05, rim.g * 0.05, rim.b * 0.05))
				sm.set_shader_parameter("emission", rim if ee > 0.0 else rim * 0.18)
				sm.set_shader_parameter("emission_energy", 6.0 if ee > 0.0 else 1.0)
				sm.set_shader_parameter("rim_color", rim)
				sm.set_shader_parameter("rim_amount", 3.0)
			else:
				sm.set_shader_parameter("albedo", col)
				if tex:
					sm.set_shader_parameter("albedo_tex", tex)
					sm.set_shader_parameter("use_albedo_tex", true)
				sm.set_shader_parameter("emission", em)
				sm.set_shader_parameter("emission_energy", ee)
				sm.set_shader_parameter("rim_color", rim)
				sm.set_shader_parameter("rim_amount", 0.45)
				if nm.begins_with("cabelo"):
					sm.set_shader_parameter("spec_amount", 0.14)
			sm.next_pass = outline_thin if nm in THIN_OUTLINE else outline_mat
			mi.set_surface_override_material(i, sm)
			mats_out.append(sm)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.layers = 1 | CHAR_LAYER  # recebe a luz de preenchimento dos personagens
	return m


func make_aura(c: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = _qtd(40)
	p.lifetime = 0.8
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.45
	p.emission_ring_inner_radius = 0.2
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 15.0
	p.gravity = Vector3(0, 2.0, 0)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.8
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.04, 0.22, 0.04)
	mesh.material = add_mat(c, 3.0, 0.8)
	p.mesh = mesh
	p.position = Vector3(0, 0.1, 0)
	return p


func _build_arc() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var R := 1.0
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a0 := deg_to_rad(lerpf(-85.0, 85.0, t0))
		var a1 := deg_to_rad(lerpf(-85.0, 85.0, t1))
		var w0 := 0.32 * sin(t0 * PI)
		var w1 := 0.32 * sin(t1 * PI)
		var c0 := Color(1, 1, 1, pow(t0, 0.6))
		var c1 := Color(1, 1, 1, pow(t1, 0.6))
		var o0 := Vector3(cos(a0) * R, 0, sin(a0) * R)
		var o1 := Vector3(cos(a1) * R, 0, sin(a1) * R)
		var i0 := Vector3(cos(a0) * (R - w0), 0, sin(a0) * (R - w0))
		var i1 := Vector3(cos(a1) * (R - w1), 0, sin(a1) * (R - w1))
		for v in [[o0, c0], [i0, c0], [o1, c1], [o1, c1], [i0, c0], [i1, c1]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	return st.commit()


func _auto_free(n: Node, life: float) -> void:
	get_tree().create_timer(life, true, false, true).timeout.connect(n.queue_free)


## Rastro do avanco: copia do quadro atual, na cor do dono, que se desfaz em pixels.
func afterimage(f: Fighter) -> void:
	var b := SpriteBody.new()
	add_child(b)
	b.global_position = f.global_position + Vector3(0, 0, -0.1)
	b.setup(f.data.id, f.data.color, true)
	b.blob.visible = false
	b.mat.set_shader_parameter("cell", f.model.mat.get_shader_parameter("cell"))
	b.place(f.facing, f.game.cam)
	var tw := b.create_tween()
	tw.tween_method(func(v): b.mat.set_shader_parameter("fade", v), 0.55, 0.0, 0.2)
	tw.tween_callback(b.queue_free)


## Hora Perdida: mostrador de relogio que gira para tras atras de quem defendeu.
func clock_face(pos: Vector3, c: Color) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos + Vector3(0, 0, -0.35)
	var mats := []
	var bar := func(size: Vector3, at: Vector3, rot: float, parent: Node3D):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var m := add_mat(c, 2.2, 0.9)
		mats.append(m)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = at
		mi.rotation.z = rot
		parent.add_child(mi)
	for i in 60:
		var a := TAU * i / 60.0
		var big := i % 5 == 0
		bar.call(Vector3(0.05 if big else 0.025, 0.2 if big else 0.08, 0.02), Vector3(sin(a), cos(a), 0) * 1.25, -a, root)
	var hands := []
	for h in [[0.95, 0.045], [0.62, 0.075]]:
		var piv := Node3D.new()
		root.add_child(piv)
		bar.call(Vector3(h[1], h[0], 0.02), Vector3(0, h[0] * 0.5, 0), 0.0, piv)
		hands.append(piv)
	root.scale = Vector3.ONE * 0.4
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(hands[0], "rotation:z", TAU * 1.5, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(hands[1], "rotation:z", TAU * 0.3, 0.7)
	for m in mats:
		tw.tween_property(m, "albedo_color:a", 0.0, 0.25).set_delay(0.45)
	tw.chain().tween_callback(root.queue_free)


func slash_arc(f: Node3D, tilt: float, col = null, size := 1.0, face := 0) -> void:
	var c: Color = col if col != null else f.data.color
	var mi := MeshInstance3D.new()
	mi.mesh = arc_mesh
	var mat := add_mat(c.lerp(Color.WHITE, 0.25), 3.0, 1.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var fc: int = face if face != 0 else f.facing
	mi.global_position = f.global_position + Vector3(fc * 0.35, 1.15, 0.15)
	var b := Basis(Vector3(1, 0, 0), deg_to_rad(tilt))
	if fc < 0:
		b = Basis(Vector3.UP, PI) * b
	mi.basis = b.scaled(Vector3.ONE * 0.8 * size)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.25 * size, 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	tw.chain().tween_callback(mi.queue_free)


func spark(pos: Vector3, c: Color, dir: int, big := false) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = _qtd(26 if big else 14)
	p.lifetime = 0.35
	p.direction = Vector3(dir, 0.3, 0)
	p.spread = 75.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 13.0 if big else 9.0
	p.gravity = Vector3(0, -10, 0)
	p.damping_min = 8.0
	p.damping_max = 12.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.03, 0.16)
	mesh.material = add_mat(c.lerp(Color.WHITE, 0.4), 4.0)
	p.mesh = mesh
	p.particle_flag_align_y = true
	mesh.size = Vector3(0.03, 0.18, 0.03)
	add_child(p)
	p.global_position = pos
	p.emitting = true
	_auto_free(p, 1.0)
	var fl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	sm.radial_segments = 12
	sm.rings = 6
	fl.mesh = sm
	var fm := add_mat(c.lerp(Color.WHITE, 0.4), 2.0, 0.7)
	fl.material_override = fm
	add_child(fl)
	fl.global_position = pos + Vector3(0, 0, -0.45)
	fl.scale = Vector3.ONE * (0.5 if big else 0.35)
	var tw := fl.create_tween().set_parallel(true)
	tw.tween_property(fl, "scale", Vector3.ONE * (1.7 if big else 1.1), 0.14)
	tw.tween_property(fm, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(fl.queue_free)
	if big:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.45
		tm.outer_radius = 0.5
		ring.mesh = tm
		var rm := add_mat(c, 2.0, 0.6)
		ring.material_override = rm
		add_child(ring)
		ring.global_position = pos
		ring.rotation = Vector3(PI / 2, 0, 0)
		var tw2 := ring.create_tween().set_parallel(true)
		tw2.tween_property(ring, "scale", Vector3.ONE * 3.5, 0.25)
		tw2.tween_property(rm, "albedo_color:a", 0.0, 0.25)
		tw2.chain().tween_callback(ring.queue_free)


func smoke(pos: Vector3, c: Color, amount := 36) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = _qtd(amount)
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.5
	p.gravity = Vector3(0, 1.5, 0)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var mesh := SphereMesh.new()
	mesh.radius = 0.18
	mesh.height = 0.36
	mesh.radial_segments = 8
	mesh.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r * 0.25, c.g * 0.15, c.b * 0.35, 0.75)
	mesh.material = m
	p.mesh = mesh
	add_child(p)
	p.global_position = pos
	p.emitting = true
	_auto_free(p, 1.2)
	spark(pos, c, 0)


func dust(pos: Vector3, size := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = _qtd(maxi(6, int(26 * size)))
	p.lifetime = 0.5
	p.direction = Vector3(0, 0.2, 0)
	p.spread = 90.0
	p.flatness = 0.8
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5 * size
	p.gravity = Vector3(0, 0.5, 0)
	p.damping_min = 4.0
	p.damping_max = 6.0
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.075
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 0.8, 0.86, 0.5)
	mesh.material = m
	p.mesh = mesh
	add_child(p)
	p.global_position = pos + Vector3(0, 0.08, 0)
	p.emitting = true
	_auto_free(p, 1.0)


func glow_ball(c: Color, radius: float, light := true) -> Node3D:
	var root := Node3D.new()
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius * 0.55
	sm.height = radius * 1.1
	core.mesh = sm
	core.material_override = add_mat(Color.WHITE.lerp(c, 0.3), 3.0)
	root.add_child(core)
	var shell := MeshInstance3D.new()
	var sm2 := SphereMesh.new()
	sm2.radius = radius
	sm2.height = radius * 2.0
	shell.mesh = sm2
	shell.material_override = add_mat(c, 2.0, 0.6)
	root.add_child(shell)
	var tw := shell.create_tween().set_loops()
	tw.tween_property(shell, "scale", Vector3.ONE * 1.25, 0.12)
	tw.tween_property(shell, "scale", Vector3.ONE * 0.9, 0.12)
	if light:
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 3.0
		l.omni_range = 4.0
		root.add_child(l)
	var trail := CPUParticles3D.new()
	trail.amount = _qtd(30)
	trail.lifetime = 0.4
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = radius * 0.8
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.8
	trail.spread = 180.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	trail.scale_amount_curve = curve
	var tm := SphereMesh.new()
	tm.radius = radius * 0.3
	tm.height = radius * 0.6
	tm.radial_segments = 6
	tm.rings = 3
	tm.material = add_mat(c, 2.5, 0.7)
	trail.mesh = tm
	root.add_child(trail)
	return root


func crescent(c: Color, size: float) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = arc_mesh
	mi.material_override = add_mat(c.lerp(Color.WHITE, 0.2), 3.5)
	mi.rotation = Vector3(PI / 2, 0, 0)
	mi.scale = Vector3.ONE * size
	root.add_child(mi)
	var mi2 := MeshInstance3D.new()
	mi2.mesh = arc_mesh
	mi2.material_override = add_mat(c, 2.0, 0.6)
	mi2.rotation = Vector3(PI / 2, 0, 0)
	mi2.scale = Vector3.ONE * size * 0.8
	mi2.position = Vector3(-0.25, 0, 0)
	root.add_child(mi2)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 3.0
	l.omni_range = 4.0
	root.add_child(l)
	return root


func beam(c: Color, length: float) -> Node3D:
	var root := Node3D.new()
	for spec in [[0.55, 1.2, 0.2], [0.3, 1.5, 0.3], [0.12, 2.2, 0.6]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = spec[0]
		cm.bottom_radius = spec[0]
		cm.height = length
		cm.radial_segments = 16
		mi.mesh = cm
		mi.material_override = add_mat(c.lerp(Color.WHITE, 0.6 if spec[0] < 0.2 else 0.1), spec[1], spec[2])
		mi.rotation = Vector3(0, 0, PI / 2)
		mi.position = Vector3(length / 2.0, 0, 0)
		mi.position.z = -0.7  # passa por tras: o rival continua visivel
		root.add_child(mi)
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mi, "scale", Vector3(1, 1.0, 1.0) * Vector3(1.0, 1.0, 1.0), 0.0)
		tw.tween_property(mi, "scale", Vector3(1.25, 1, 1.25), 0.06)
		tw.tween_property(mi, "scale", Vector3(0.85, 1, 0.85), 0.06)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 3.0
	l.omni_range = 9.0
	l.position = Vector3(length * 0.3, 0, 1.0)
	root.add_child(l)
	return root


func sky_sword(c: Color) -> Node3D:
	var root := Node3D.new()
	var blade := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.22, 1.8, 0.06)
	blade.mesh = bm
	blade.material_override = add_mat(c.lerp(Color.WHITE, 0.3), 4.0)
	blade.rotation = Vector3(0, 0, PI)
	root.add_child(blade)
	var guard := MeshInstance3D.new()
	var gm := TorusMesh.new()  # ponteiro de relogio: aro vazado no alto
	gm.inner_radius = 0.16
	gm.outer_radius = 0.24
	guard.mesh = gm
	guard.material_override = add_mat(c, 3.0)
	guard.position = Vector3(0, 1.08, 0)
	guard.rotation = Vector3(PI / 2, 0, 0)
	root.add_child(guard)
	var trail := CPUParticles3D.new()
	trail.amount = _qtd(24)
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.3
	var tm := BoxMesh.new()
	tm.size = Vector3(0.05, 0.3, 0.05)
	tm.material = add_mat(c, 2.5, 0.7)
	trail.mesh = tm
	root.add_child(trail)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.5
	l.omni_range = 4.0
	root.add_child(l)
	return root


## Objeto em pixel art (assets/props), na mesma densidade de pixels dos lutadores. ground: apoiado pela base.
func prop(n: String, sc := 1.0, ground := true) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load("res://assets/props/%s.png" % n)
	s.pixel_size = SpriteBody.PX * sc
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	if ground:
		s.offset = Vector2(0, s.texture.get_height() * 0.5)
	return s


## Objeto que brota do chao, fica um instante e afunda de volta.
func rise_prop(n: String, pos: Vector3, sc: float, up: float, hold: float) -> void:
	var s := prop(n, sc)
	add_child(s)
	var h := s.texture.get_height() * s.pixel_size
	s.global_position = pos - Vector3(0, h, 0)
	var tw := s.create_tween()
	tw.tween_property(s, "global_position:y", pos.y, up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(s, "global_position:y", pos.y - h, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


## Redoma de estatica do cochilo: pisca, solta "Z" e some quando o gato acorda.
func nap_dome(f: Fighter) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = f.position + Vector3(0, 0.62, 0.0)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.95
	sm.height = 1.9
	mi.mesh = sm
	var m := add_mat(f.data.color, 0.9, 0.16)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(1.0, 0.96, 0.25)
	root.add_child(mi)
	var n := {"i": 0}
	var tw := root.create_tween().set_loops()
	var dele: WeakRef = weakref(f)  # a luta pode ser trocada no meio da soneca
	tw.tween_callback(func():
		var quem = dele.get_ref()
		if quem == null or not quem.napping():
			root.queue_free()
			return
		n.i += 1
		m.albedo_color.a = randf_range(0.10, 0.24) if claroes >= 1.0 else 0.17
		if n.i % 2 == 0:
			var a := randf() * PI
			var s := prop("faisca", randf_range(0.7, 1.1), false)
			root.add_child(s)
			s.position = Vector3(cos(a) * 0.9, sin(a) * 0.85, 0.3)
			s.rotation.z = randf() * TAU
			var t2 := s.create_tween()
			t2.tween_interval(0.09)
			t2.tween_callback(s.queue_free)
		if n.i % 5 == 1:
			var z := Label3D.new()
			z.text = "Z"
			z.font_size = 72
			z.outline_size = 18
			z.pixel_size = 0.004 + 0.0012 * (n.i / 5)
			z.modulate = Color(1, 1, 1)
			add_child(z)
			z.global_position = quem.position + Vector3(quem.facing * 0.45, 0.8, 0.4)
			var t3 := z.create_tween()
			t3.tween_property(z, "position", z.position + Vector3(quem.facing * 0.5, 1.1, 0), 0.9)
			t3.parallel().tween_property(z, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
			t3.tween_callback(z.queue_free))
	tw.tween_interval(0.05)


## Clarao redondo que cresce e some (explosoes).
func glow_burst(pos: Vector3, c: Color, radius: float) -> void:
	var b := glow_ball(c, 0.5, true)
	add_child(b)
	b.global_position = pos
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * radius * 2.0, 0.12)
	tw.tween_property(b, "scale", Vector3.ONE * 0.05, 0.12)
	tw.tween_callback(b.queue_free)


## Raio que cai do ceu e some piscando.
func bolt(pos: Vector3, sc := 1.6, art := "raio") -> void:
	var s := prop(art, sc)
	add_child(s)
	s.global_position = pos + Vector3(0, 0, 0.2)
	s.flip_h = randf() < 0.5
	var tw := s.create_tween()
	for i in 3:
		tw.tween_interval(0.05)
		tw.tween_callback(func(): s.visible = not s.visible or claroes < 1.0)
	tw.tween_interval(0.05)
	tw.tween_callback(s.queue_free)


## Aviso no chao de onde um golpe vai sair.
func mark(pos: Vector3, c: Color, radius: float, time: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	mi.mesh = tm
	var m := add_mat(c, 2.5, 0.9)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(pos.x, 0.05, 0)
	mi.scale = Vector3(radius * 1.8, 0.4, radius * 1.8)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(radius, 0.4, radius), time)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(mi.queue_free)


func pillar(pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.6
	cm.height = 14.0
	mi.mesh = cm
	var m := add_mat(c, 1.6, 0.28)
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos + Vector3(0, 7, -0.9)
	mi.scale = Vector3(0.1, 1, 0.1)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1, 1, 1), 0.1)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)


## Onda de som rente ao chao: anel que cresce na mesma velocidade dos golpes que ela carrega.
func toll_ring(pos: Vector3, c: Color, speed: float, life: float, delay := 0.0) -> void:
	for spec in [[0.94, 1.0, 4.0, 1.0], [0.8, 0.86, 2.0, 0.5]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = spec[0]
		tm.outer_radius = spec[1]
		tm.rings = 64
		tm.ring_segments = 8
		ring.mesh = tm
		var m := add_mat(c, spec[2], spec[3])
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring.add_to_group("relogio")  # para com a luta: a onda que acerta anda no mesmo passo
		ring.global_position = pos + Vector3(0, 0.12, 0)
		ring.scale = Vector3(0.05, 2.0, 0.05)
		ring.visible = false
		var r := speed * life
		var tw := ring.create_tween()
		tw.tween_interval(maxf(delay, 0.001))
		tw.tween_callback(ring.show)
		tw.tween_property(ring, "scale", Vector3(r, 2.0, r), life)
		tw.parallel().tween_property(m, "albedo_color:a", 0.0, life * 0.35).set_delay(life * 0.65)
		tw.tween_callback(ring.queue_free)


func big_bell(c: Color) -> Node3D:
	var root := Node3D.new()
	root.add_child(make_model("sino", c, []))
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 4.0
	l.omni_range = 6.0
	root.add_child(l)
	return root
