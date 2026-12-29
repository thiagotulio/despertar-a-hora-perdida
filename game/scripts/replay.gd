class_name Replay
extends Node
## Replay do nocaute final. A cada passo da fisica guarda o que estava desenhado (lutadores, golpes e efeitos);
## quando a luta acaba por K.O., congela a logica, esconde tudo e mostra copias em camera lenta.
## So le o estado da luta: nada aqui muda vida, numeros, sorteios, vozes ou musica.

const ANTES := 1.8        # segundos de luta guardados antes do golpe final
const DEPOIS := 0.45      # quanto continua depois que o corpo chega ao chao
const DEPOIS_MAX := 1.5
const ESPERA := 0.3       # quem ainda batia nos botoes no fim da luta nao pula sem querer
const FAIXA := 0.115      # altura de cada tira de cinema
## O que muda no desenho dos lutadores (sprite.gdshader) de um passo para o outro.
const PARS := ["cell", "flip", "flash", "frozen", "aura", "desperto", "fade"]

var m: Jogo
var tocando := false
var pedido := false       # --replay na linha de comando: vale tambem nos modos automaticos
var t := 0.0
var quadros: Array = []   # {t, nos: {id: [...]}, pes, hp, est}
var fichas := {}          # id do no -> como refazer a copia dele
var t_ko := -1.0
var t_chao := -1.0
var caido: Fighter

# reproducao
var pos := 0.0
var i := 0
var real := 0.0
var pular := false
var copias := {}
var palco: Node3D
var camada: Control
var veu: ColorRect
var escondidos: Array = []
var olho := Vector3.ZERO
var mira := Vector3.ZERO


func _init(jogo: Jogo) -> void:
	m = jogo
	pedido = "--replay" in OS.get_cmdline_user_args()


func _notification(o: int) -> void:
	if o == NOTIFICATION_PREDELETE:
		_solta()


## Esta luta pode ter replay?
func vale() -> bool:
	if not m.aj.v("replay") or m.fighters.size() < 2:
		return false
	if not (m.game_mode in [Modo.CPU, Modo.DOIS, Modo.CPU_CPU, Modo.HISTORIA, Modo.TORNEIO, Modo.SOMBRA] or m.game_mode == Modo.TORRE and m.torre and m.torre.guardiao() or m.fenda and m.fenda.guardiao() or m.equipe and m.equipe.decide()):
		return false
	return pedido or m.auto_mode == "" and m.is_physics_processing()  # sem fisica propria: testes passo a passo


# ================================================================== gravacao

func _solta() -> void:
	for id in fichas:
		if fichas[id].has("no"):
			fichas[id].no.free()
	fichas.clear()
	quadros.clear()


func limpa() -> void:
	if tocando:
		_desmonta()
	_solta()
	t = 0.0
	t_ko = -1.0
	t_chao = -1.0
	caido = null


## Chamado no comeco de cada passo da luta.
func grava(dt: float) -> void:
	if m.mode != "fight" or not m.round_state in ["fight", "ko"]:
		if not quadros.is_empty():
			limpa()
		return
	if m.ult_freeze > 0.0 or m.round_state == "ko" and t_ko < 0.0 or not vale():
		return
	var decide := false  # so o round que pode acabar com a luta
	for f in m.fighters:
		decide = decide or f.rounds_won >= m.alvo() - 1
	if not decide or t_ko >= 0.0 and (t > t_ko + DEPOIS_MAX or t_chao >= 0.0 and t > t_chao + DEPOIS):
		return
	t += dt
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	if t_ko >= 0.0 and t_chao < 0.0 and caido.state in [Estado.DOWN, Estado.KO] and caido.position.y < 0.05:
		t_chao = t
	var nos := {}
	for n in m.world.get_children():
		if n is Fighter:
			_lutador(n, nos)
		elif n is Node3D and not n is Arena:
			_varre(n, nos)
	for n in m.fx.get_children():
		_varre(n, nos)
	quadros.append({"t": t, "nos": nos, "pes": [a.position, b.position], "hp": [a.hp, b.hp], "est": [a.state, b.state]})
	if t_ko < 0.0:
		while quadros[0].t < t - ANTES:
			quadros.pop_front()
		if quadros.size() % 20 == 0 or Engine.get_physics_frames() % 40 == 0:
			_descarta()


func _descarta() -> void:
	var velho: float = quadros[0].t
	for id in fichas.keys():
		if fichas[id].visto < velho:
			if fichas[id].has("no"):
				fichas[id].no.free()
			fichas.erase(id)


## O golpe que acabou de derrubar alguem.
func ko(f: Fighter, duplo: bool) -> void:
	if duplo or quadros.is_empty():
		return
	t_ko = t
	caido = f


func _ficha(n: Node, tipo: String) -> Dictionary:
	var id := n.get_instance_id()
	var fi: Dictionary = fichas.get(id, {})
	if fi.is_empty():
		fi = {"tipo": tipo, "nasce": t}
		fichas[id] = fi
	fi.visto = t
	return fi


## O quadro de impacto esconde sombra e aura por um instante: aqui elas contam como visiveis.
func _lutador(f: Fighter, nos: Dictionary) -> void:
	for n in f.get_children():
		if n == f.model:
			if n.visible:
				_corpo(n, nos, true)
		elif n == f.aura:
			_particula(n, nos)
		elif n == f.forma:
			if f.model.visible:
				_particula(f.forma.part, nos)
		else:
			_varre(n, nos)


func _varre(n: Node, nos: Dictionary) -> void:
	if not n is Node3D or not n.visible or n.is_queued_for_deletion():
		return
	if n is SpriteBody:
		_corpo(n, nos, n.blob.visible)
		return
	if n is MeshInstance3D:
		_malha(n, nos)
	elif n is CPUParticles3D:
		_particula(n, nos)
	elif n is Sprite3D or n is Label3D:
		var fi := _ficha(n, "sprite")
		if not fi.has("no"):
			fi.no = n.duplicate(0)
			_sem_filhos(fi.no)
		nos[n.get_instance_id()] = [n.global_transform, n.modulate, n.flip_h if n is Sprite3D else false]
	elif n is OmniLight3D:
		var fi := _ficha(n, "luz")
		if not fi.has("no"):
			fi.no = n.duplicate(0)
			_sem_filhos(fi.no)
		nos[n.get_instance_id()] = [n.global_transform, n.light_energy]
	for c in n.get_children():
		_varre(c, nos)


func _sem_filhos(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.free()


func _corpo(s: SpriteBody, nos: Dictionary, sombra: bool) -> void:
	var fi := _ficha(s, "corpo")
	if not fi.has("mat"):
		fi.mat = s.mat
		fi.malha = s.quad.mesh
		fi.lanca = s.quad.cast_shadow
		fi.s_malha = s.blob.mesh
		fi.s_mat = s.blob.material_override
	var v := []
	for p in PARS:
		v.append(s.mat.get_shader_parameter(p))
	var g := s.global_transform
	nos[s.get_instance_id()] = [Transform3D(Basis.from_scale(g.basis.get_scale()), g.origin), s.quad.position, v, s.blob.global_transform if sombra else null]


func _malha(n: MeshInstance3D, nos: Dictionary) -> void:
	var fi := _ficha(n, "malha")
	if not fi.has("malha"):
		fi.malha = n.mesh
		fi.lanca = n.cast_shadow
		fi.camadas = n.layers
		fi.ordem = n.sorting_offset
		fi.mat = n.material_override
		if fi.mat == null and n.mesh and n.mesh.get_surface_count() == 1:
			fi.mat = n.get_active_material(0)
		fi.pecas = []
		if fi.mat == null and n.mesh:
			for k in n.mesh.get_surface_count():
				fi.pecas.append(n.get_surface_override_material(k))
	nos[n.get_instance_id()] = [n.global_transform, fi.mat.albedo_color if fi.mat is BaseMaterial3D else null]


func _particula(n: CPUParticles3D, nos: Dictionary) -> void:
	var fi := _ficha(n, "part")
	if not fi.has("no"):
		fi.no = n.duplicate(0)
		_sem_filhos(fi.no)
		fi.no.visible = true
	nos[n.get_instance_id()] = [n.global_transform, n.emitting]


# ================================================================== reproducao

## A luta acabou. Devolve true se o replay vai passar agora: o jogo espera e volta por _after_ko.
func comeca() -> bool:
	if t_ko < 0.0 or tocando or quadros.size() < 20 or not vale() or caido.hp > 0.0 or caido.opp.hp <= 0.0:
		return false
	tocando = true
	pular = false
	real = 0.0
	i = 0
	pos = quadros[0].t
	olho = Vector3.ZERO
	if m.quadro.visible:  # quadro de impacto ainda na tela
		if m.camera.quadro_tw:
			m.camera.quadro_tw.kill()
		m._nanquim(false)
		m.quadro.hide()
	escondidos.clear()
	for n in m.world.get_children() + [m.fx, m.hud, m.overlay]:
		if not n is Arena and n.visible:
			n.visible = false
			escondidos.append(n)
	palco = Node3D.new()
	m.add_child(palco)
	for id in fichas:
		if fichas[id].visto >= pos:
			copias[id] = _copia(fichas[id])
	_interface()
	_ritmo()
	return true


func _copia(fi: Dictionary) -> Dictionary:
	var c := {"tipo": fi.tipo, "nova": true}
	match fi.tipo:
		"corpo":
			c.mat = fi.mat.duplicate()
			c.mat.set_shader_parameter("nanquim", 0.0)
			c.no = _peca(fi.malha, c.mat, fi.lanca)
			c.sombra = _peca(fi.s_malha, fi.s_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		"malha":
			c.mat = fi.mat.duplicate() if fi.mat is BaseMaterial3D else fi.mat
			c.no = _peca(fi.malha, c.mat, fi.lanca)
			c.no.layers = fi.camadas
			c.no.sorting_offset = fi.ordem
			for k in fi.pecas.size():
				c.no.set_surface_override_material(k, fi.pecas[k])
		_:
			c.no = fi.no
			fi.erase("no")  # agora e do palco
			c.no.visible = false
			c.velha = fi.nasce < quadros[0].t
			palco.add_child(c.no)
	return c


func _peca(malha: Mesh, mat: Material, lanca: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malha
	n.material_override = mat
	n.cast_shadow = lanca
	n.visible = false
	palco.add_child(n)
	return n


func _interface() -> void:
	camada = Control.new()
	camada.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.hud.get_parent().add_child(camada)
	for k in 2:
		var r := ColorRect.new()
		r.color = Color(0.0, 0.0, 0.012)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_right = 1.0
		r.anchor_top = 0.0 if k == 0 else 1.0 - FAIXA
		r.anchor_bottom = FAIXA if k == 0 else 1.0
		camada.add_child(r)
		var fio := ColorRect.new()
		fio.color = Color(m.CYAN, 0.55)
		fio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fio.anchor_right = 1.0
		fio.anchor_top = FAIXA if k == 0 else 1.0 - FAIXA
		fio.anchor_bottom = fio.anchor_top
		fio.offset_top = 0.0 if k == 0 else -3.0
		fio.offset_bottom = fio.offset_top + 3.0
		camada.add_child(fio)
	var meio := Control.new()  # 1600 de largura no meio, como o placar
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.anchor_left = 0.5
	meio.anchor_right = 0.5
	meio.offset_left = -800
	meio.offset_right = 800
	camada.add_child(meio)
	var selo: PanelContainer = m.sys_window(meio, "[ SISTEMA ]  REPLAY", "Golpe final de %s" % caido.opp.data.name, Vector2(40, 8), 360, m.CYAN)  # dentro da tira de cima
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pisca := selo.create_tween().set_loops().set_ignore_time_scale(true)
	pisca.tween_property(selo, "modulate:a", 0.72, 0.7)
	pisca.tween_property(selo, "modulate:a", 1.0, 0.7)
	var dica: Label = m.lbl(meio, "Qualquer botão: pular", 24, Vector2(1100, 0), Color(0.82, 0.9, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 452)
	dica.anchor_top = 1.0
	dica.anchor_bottom = 1.0
	dica.offset_top = -68
	dica.offset_bottom = -34
	veu = ColorRect.new()
	veu.color = Color(0, 0, 0.012, 1.0)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(veu)


## Camera lenta: mais lenta em volta do golpe.
func _ritmo() -> void:
	var d := pos - t_ko
	var v := 0.62
	if d > -0.4:
		v = lerpf(0.62, 0.22, smoothstep(-0.4, -0.12, d))
	if d > 0.22:
		v = lerpf(0.22, 0.6, smoothstep(0.22, 0.6, d))
	Engine.time_scale = v * m.base_speed


func _input(ev: InputEvent) -> void:
	if tocando and real > ESPERA and ev.is_pressed() and not ev.is_echo() and (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton):
		pular = true


## Chamado no lugar da camera da luta, uma vez por quadro. delta ja vem na camera lenta.
func passo(delta: float) -> void:
	var dr: float = delta / maxf(Engine.time_scale, 0.01) * m.base_speed
	real += dr
	pos += delta
	var fim: float = quadros[-1].t
	if pular or pos >= fim:
		acaba()
		return
	while i < quadros.size() - 2 and quadros[i + 1].t <= pos:
		i += 1
		_batida(quadros[i - 1], quadros[i])
	var q: Dictionary = quadros[i]
	var s: Dictionary = quadros[i + 1]
	_camera(q, s, clampf((pos - q.t) / maxf(s.t - q.t, 0.0001), 0.0, 1.0), dr)
	_desenha(q, s, clampf((pos - q.t) / maxf(s.t - q.t, 0.0001), 0.0, 1.0))
	veu.color.a = maxf(1.0 - real / 0.25, 1.0 - (fim - pos) / 0.12)
	_ritmo()


## Tremor, som e poeira nos mesmos instantes da luta.
func _batida(q: Dictionary, s: Dictionary) -> void:
	var c := caido.pid
	if s.hp[c] <= 0.0 and q.hp[c] > 0.0:
		m.shake(0.42)
		m.flash(0.3)
		m.sfx("impacto", -3.0, 0.0, 0.8)
	elif s.hp[0] < q.hp[0] or s.hp[1] < q.hp[1]:
		m.shake(0.12)
	if q.est[c] == "launched" and s.est[c] in ["down", "ko"] and m.stage_root.viva:
		m.stage_root.viva.tombo(s.pes[c].x, 1.3)


func _meio(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	if a.origin.distance_squared_to(b.origin) > 1.5:  # sumiu daqui e apareceu la
		return a
	return Transform3D(a.basis.x.lerp(b.basis.x, k), a.basis.y.lerp(b.basis.y, k), a.basis.z.lerp(b.basis.z, k), a.origin.lerp(b.origin, k))


func _desenha(q: Dictionary, s: Dictionary, k: float) -> void:
	for id in copias:
		var c: Dictionary = copias[id]
		var a: Array = q.nos.get(id, [])
		if a.is_empty():
			c.no.visible = false
			if c.has("sombra"):
				c.sombra.visible = false
			continue
		var b: Array = s.nos.get(id, a)
		var x := _meio(a[0], b[0], k)
		match c.tipo:
			"corpo":
				var d: Vector3 = m.cam.position - x.origin
				var g := Basis(Vector3.UP, clampf(atan2(d.x, d.z), -0.6, 0.6)) * x.basis  # de frente para esta camera
				c.no.global_transform = Transform3D(g, x.origin + g * a[1])
				for p in PARS.size():
					if a[2][p] != null:
						c.mat.set_shader_parameter(PARS[p], a[2][p])
				c.sombra.visible = a[3] != null
				if a[3] != null:
					c.sombra.global_transform = _meio(a[3], b[3], k) if b[3] != null else a[3]
			"malha":
				c.no.global_transform = x
				if a[1] != null:
					c.mat.albedo_color = a[1].lerp(b[1], k)
			"sprite":
				c.no.global_transform = x
				c.no.modulate = a[1].lerp(b[1], k)
				if c.no is Sprite3D:
					c.no.flip_h = a[2]
			"luz":
				c.no.global_transform = x
				c.no.light_energy = lerpf(a[1], b[1], k)
			"part":
				c.no.global_transform = x
				if c.nova and not (c.no.one_shot and c.velha):  # estouro de antes do comeco nao se repete
					if c.no.one_shot:
						c.no.restart()
						c.no.emitting = true
					elif c.velha:
						c.no.preprocess = c.no.lifetime
						c.no.restart()
				if not c.no.one_shot:
					c.no.emitting = a[1]
				elif c.velha:
					c.no.emitting = false
		c.nova = false
		c.no.visible = true


## Antes do golpe os dois cabem no quadro; no golpe, chega perto de quem cai.
func _camera(q: Dictionary, s: Dictionary, k: float, dr: float) -> void:
	var c := caido.pid
	var v: Vector3 = q.pes[c].lerp(s.pes[c], k)
	var o: Vector3 = q.pes[1 - c].lerp(s.pes[1 - c], k)
	var tam := get_viewport().get_visible_rect().size
	var alto := 2.0 * tan(deg_to_rad(m.cam.fov) * 0.5)
	var largo := alto * tam.x / tam.y
	alto *= 1.0 - FAIXA * 2.0
	var sep := absf(v.x - o.x)
	var dist := clampf(maxf((sep + 2.5) / largo, (absf(v.y - o.y) + 2.35) / alto), 4.4, 11.0)
	var alvo := Vector3((v.x + o.x) * 0.5, (v.y + o.y) * 0.5 + 0.98, 0)
	var lado := signf(v.x - o.x)
	if lado == 0.0:
		lado = 1.0
	var d := pos - t_ko
	var perto := smoothstep(-0.35, 0.05, d)
	var cai := smoothstep(0.2, 0.7, d) * (1.0 - smoothstep(0.2, 1.0, v.y))  # no chao: desce e abre um pouco
	alvo = alvo.lerp(Vector3(v.x - lado * minf(sep * 0.4, 0.8), v.y * 0.85 + lerpf(0.92, 0.72, cai), 0), perto)
	dist = lerpf(dist, lerpf(4.3, 4.9, cai), perto)
	var ang := lado * lerpf(-0.17, 0.13, smoothstep(-ANTES, 0.9, d))
	var p := alvo + Vector3(sin(ang) * dist, 0.12, cos(ang) * dist)
	var f := 1.0 - exp(-dr * 7.0)
	if olho == Vector3.ZERO:
		f = 1.0
	olho = olho.lerp(p, f)
	mira = mira.lerp(alvo, f)
	var sh: Vector3 = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * m.shake_amp * 0.4
	m.shake_amp = maxf(0.0, m.shake_amp - dr * 1.2)
	m.cam.position = olho + sh
	m.cam.look_at(mira + sh * 0.5)
	m.cam.rotate_object_local(Vector3.BACK, lado * 0.045 * perto)
	if m.stage_root:
		m.stage_root.follow(olho.x, m.cam)


func _desmonta() -> void:
	tocando = false
	for n in escondidos:
		if is_instance_valid(n):
			n.visible = true
	escondidos.clear()
	copias.clear()
	palco.queue_free()
	camada.queue_free()
	Engine.time_scale = m.base_speed
	m.shake_amp = 0.0
	m.camera.cam_gira = 0.0
	m.cam_target = Vector3.ZERO  # a camera da luta recomeca no lugar certo


## Fim ou pulo: segue para a pose da vitoria como se nada tivesse acontecido.
func acaba() -> void:
	if not tocando:
		return
	limpa()
	m._after_ko()
