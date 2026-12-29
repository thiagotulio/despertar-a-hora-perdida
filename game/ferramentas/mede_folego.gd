extends SceneTree
## Mede o folego do jogo com video de verdade e a janela fora do monitor: tempo ate o titulo, entrada na luta,
## maior quadro em cada momento da luta e memoria depois de 10 trocas. Cada execucao leva menos de 1 minuto.
## <godot> --audio-driver Dummy --position 9000,9000 --resolution 64x64 --path . -s res://ferramentas/mede_folego.gd -- --perfil teste_x
## Para medir como na primeira vez do jogador (sem shaders guardados), aponte APPDATA para uma pasta vazia.

const DUPLAS := [[0, 4, 0], [9, 15, 6]]  # lutador, rival, arena das duas primeiras lutas
var m
var fase := "abre"
var antes := 0
var t_fase := 0
var pior := {}   # fase -> maior quadro em ms
var lentos := []  # quadros acima de 33 ms: fase, ms desde o comeco dela, duracao
var res := {}
var conta := [0, 0, 0, 0, 0, 0, 0]  # pipelines (canvas, malha, superficie, desenho, especial), recursos e nos


class Mao extends Comando:
	var agora := {}
	func get_input(_f, _g, _dt) -> Dictionary:
		var d := agora
		agora = {}
		return d


func _initialize() -> void:
	DisplayServer.window_set_position(Vector2i(-6000, 0))
	RenderingServer.frame_post_draw.connect(_quadro)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	root.position = Vector2i(-6000, 0)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	await RenderingServer.frame_post_draw
	res.titulo = Time.get_ticks_msec()
	_fase("titulo")
	await _t(1.0)
	for k in DUPLAS.size():
		await _luta(k)
	_fase("trocas")
	for k in 10:
		m.sel = [(k * 3 + 1) % 16, (k * 5 + 2) % 16]
		m.stage_idx = k % Roster.STAGES.size()
		m.start_match()
		await _t(0.25)
	await _t(0.5)
	res.mem_mb = roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	res.video_mb = roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	res.pior = pior
	for l in lentos:
		print("LENTO %s +%d %.0f %s" % l)
	print("MEDIDA ", JSON.stringify(res))
	quit()


func _quadro() -> void:
	var d := []
	var i := 0
	for q in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.OBJECT_RESOURCE_COUNT, Performance.OBJECT_NODE_COUNT]:
		var v := int(Performance.get_monitor(q))
		d.append(v - conta[i])
		conta[i] = v
		i += 1
	var u := Time.get_ticks_usec()
	if antes > 0:
		var ms := (u - antes) / 1000.0
		pior[fase] = maxf(pior.get(fase, 0.0), snappedf(ms, 0.1))
		if ms > 33.4:
			lentos.append([fase, (u - t_fase) / 1000, ms, str(d)])
	antes = u


func _fase(n: String) -> void:
	fase = n
	t_fase = Time.get_ticks_usec()


func _t(s: float) -> void:
	await create_timer(s, true, false, true).timeout


## Entra na luta e devolve em quantos ms o segundo quadro dela saiu.
func _entra(k: int) -> int:
	m.game_mode = Modo.CPU
	m.sel = [DUPLAS[k][0], DUPLAS[k][1]]
	m.stage_idx = DUPLAS[k][2]
	var t := Time.get_ticks_usec()
	m.start_match()
	res["monta%d%s" % [k, fase]] = (Time.get_ticks_usec() - t) / 1000
	for f in m.fighters:
		f.controller = Mao.new()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - t) / 1000


func _faz(n: String, entrada: Dictionary, s: float, dist := 1.2) -> void:
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	for f in m.fighters:
		f.meter = 100.0
		f.set_state(Estado.IDLE)
		f.position = Vector3(dist * (-0.5 if f == a else 0.5), 0, 0)
		f.face_opp()
	_fase(n)
	a.controller.agora = entrada
	await _t(s)
	if not n.begins_with("ko"):
		b.hp = b.max_hp


func _luta(k: int) -> void:
	_fase("v1")
	res["entra%d" % k] = await _entra(k)
	_fase("intro%d" % k)
	await _t(2.3)
	if k == 0:  # a mesma luta de novo: o que ja esta carregado
		_fase("v2")
		res["de_novo"] = await _entra(k)
		_fase("intro_de_novo")
		await _t(2.3)
	await _faz("golpe%d" % k, {"light": true}, 1.0)
	await _faz("especial%d" % k, {"special": true}, 2.0, 3.0)
	await _faz("suprema%d" % k, {"ult": true}, 3.5, 3.0)
	var a: Fighter = m.fighters[0]
	a.hp = a.max_hp * 0.15
	await _faz("desperta%d" % k, {"ult": true, "block": true}, 2.5)
	res["desperto%d" % k] = a.despertou
	res["supremas%d" % k] = m.est[0].supremas
	for f in m.fighters:
		f.rounds_won = 1
	m.fighters[1].hp = 1.0
	await _faz("ko%d" % k, {"heavy": true}, 0.1)
	var viu := false
	var sobra := 20  # 2 s depois do replay: a vitoria e a pagina ou o resultado
	for q in 150:
		await _t(0.1)
		viu = viu or m.replay.tocando
		if viu and not m.replay.tocando:
			sobra -= 1
			if sobra == 0:
				break
	res["replay%d" % k] = viu
	res["fim%d" % k] = m.mode + " " + m.round_state
