extends SceneTree
## Volume de cada canal e tempo de quadro numa luta CPU x CPU de verdade, sem tocar som no PC:
## godot --audio-driver Dummy --path . -s res://ferramentas/mede_luta.gd -- --perfil teste_x --arena 3 --dupla 3 12 [--seg 25]
var m
var t := 0.0
var seg := 25.0
var ar := 0
var du := [0, 1]
var c := {"Vozes": [], "Musica": [], "Efeitos": [], "Master": []}
var gpu := []
var cpu := []
var dt := []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		match a[i]:
			"--arena": ar = int(a[i + 1])
			"--dupla": du = [int(a[i + 1]), int(a[i + 2])]
			"--seg": seg = float(a[i + 1])
	m = load("res://main.tscn").instantiate()
	root.add_child(m)

func _process(d: float) -> bool:
	if not m.is_node_ready():
		return false
	if t == 0.0:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		m.game_mode = Modo.CPU_CPU
		m.sel = du
		m.stage_idx = ar
		m.start_match()
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	t += d
	if t < 3.0:
		return false
	for k in c:
		c[k].append(AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(k), 0))
	dt.append(d * 1000.0)
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if t < seg:
		return false
	var dif := []
	var efe := []
	for i in c.Vozes.size():
		if c.Vozes[i] > -24.0:
			dif.append(c.Vozes[i] - c.Musica[i])
			efe.append(c.Vozes[i] - c.Efeitos[i])
	print("LUTA arena %d | voz ativa %d%% | voz-musica %s | voz-efeitos %s | pico %.1f dB | quadro %s ms | gpu %s | fps medio %d" % [ar, 100 * dif.size() / c.Vozes.size(), q(dif), q(efe), c.Master.max(), q(dt), q(gpu), 1000.0 * dt.size() / dt.reduce(func(x, y): return x + y)])
	return true

func q(l: Array) -> String:
	if l.is_empty():
		return "-"
	l.sort()
	return "%.1f/%.1f/%.1f" % [l[l.size() / 10], l[l.size() / 2], l[l.size() * 99 / 100]]
