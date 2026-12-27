extends SceneTree
## Provas do comportamento da CPU, sem janela: guarda contra projetil, parede, suprema desperdicada e adaptacao ao que o rival repete.
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/prova_cpu.gd -- --perfil teste_x [--ia outro.gd]
const DT := 1.0 / 60.0
var m
var ia: Variant = FighterAI


class Vicio extends Comando:
	## Repete um botao so, sempre que chega perto.
	var b := "heavy"
	var t := 0.0
	func get_input(me, _g, dt: float) -> Dictionary:
		t -= dt
		var d: float = me.opp.position.x - me.position.x
		var o := {"x": signf(d) if absf(d) > 1.2 else 0.0}
		if absf(d) < (1.3 if b == "throw" else 2.2) and t <= 0.0 and me.can_act():
			t = 0.7
			o[b] = true
		return o


class Parado extends Comando:
	var o := {}
	func get_input(_me, _g, _dt) -> Dictionary:
		var r := o
		o = {}
		return r


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if "--ia" in a:
		ia = load(a[a.find("--ia") + 1])
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	for n in Roster.DIFFS.size():
		var lv: float = Roster.DIFFS[n].level
		print("PROVA %s: orbe defendido ou evitado %s | andando contra a parede %s | reacao minima %.2f s" % [Roster.DIFFS[n].name, orbe(lv), parede(lv), ia.new(lv).atraso()])
		for b in ["heavy", "throw", "light"]:
			print("PROVA    rival so usa %s: evitou %s" % [b, vicio(lv, b)])
	quit()


func arma(p: int, q: int, x0: float, x1: float, lv: float) -> void:
	m.game_mode = Modo.CPU_CPU
	m.sel = [p, q]
	m.stage_idx = 0
	m.start_match()
	m.round_state = "fight"
	for i in 2:
		m.fighters[i].set_state(Estado.IDLE)
		m.fighters[i].position.x = [x0, x1][i]
	m.fighters[1].controller = ia.new(lv)


func orbe(lv: float) -> String:
	var ok := 0
	for k in 60:
		arma(1, [0, 2, 3, 7, 11][k % 5], -3.5, 3.5, lv)
		var a: Fighter = m.fighters[0]
		var b: Fighter = m.fighters[1]
		a.controller = Parado.new()
		a.meter = 100.0
		a.controller.o = {"special": true}
		var levou := false
		for i in 100:
			m._physics_process(DT)
			levou = levou or b.state in [Estado.HITSTUN, Estado.LAUNCHED]
		ok += int(not levou)
	return "%d%%" % roundi(ok / 0.6)


func parede(lv: float) -> String:
	var n := 0
	var tot := 0
	for k in 20:
		arma(3, k % Roster.LIST.size(), 9.0, 11.9, lv)
		m.fighters[0].controller = Parado.new()
		for i in 240:
			m._physics_process(DT)
			var b: Fighter = m.fighters[1]
			if absf(b.position.x) > 11.8 and b.can_act():
				tot += 1
				n += int(b.inp.get("x", 0.0) * b.position.x > 0.0)
	return "%d%%" % roundi(100.0 * n / maxi(1, tot))


## Quantos golpes o rival viciado erra ou ve defendidos: no comeco e depois de insistir.
func vicio(lv: float, b: String) -> String:
	var r := [[0, 0], [0, 0]]
	for k in 24:
		arma(3, k % Roster.BOSS, -1.5, 1.5, lv)
		var a: Fighter = m.fighters[0]
		var v := Vicio.new()
		v.b = b
		a.controller = v
		var n := 0
		var conta := false
		var hp := 0.0
		for i in 1500:
			m.fighters[1].hp = maxf(m.fighters[1].hp, 500.0)
			a.hp = maxf(a.hp, 500.0)
			m._physics_process(DT)
			var ataca: bool = a.state == Estado.ATTACK
			if ataca and not conta:
				conta = true
				hp = 0.0
				n += 1
			elif conta:
				hp = maxf(hp, 1.0 if a.move_connected and m.fighters[1].state in [Estado.HITSTUN, Estado.LAUNCHED, Estado.HELD, Estado.DOWN] else 0.0)
				if not ataca:
					conta = false
					var j := int(n > 6)
					r[j][0] += 1
					r[j][1] += int(hp == 0.0)
	return "%d%% no começo, %d%% depois" % [roundi(100.0 * r[0][1] / maxi(1, r[0][0])), roundi(100.0 * r[1][1] / maxi(1, r[1][0]))]
