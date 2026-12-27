extends SceneTree
## Mede a CPU e o equilibrio sem janela: junta duas CPUs quaisquer e imprime uma linha JSON por luta.
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/medidor.gd -- --speed 32 --perfil teste_x \
##   --niveis 0.7 0.7 [--ia arq1 arq2] [--vezes 2] [--parte k n] [--dif 0..3] [--so i] [--sem_chefe]
## --ia: "atual", "novato" (iniciante apertando botoes), "batedor" (so anda para cima e bate) ou o caminho de outro .gd. --dif: usa o dano daquela dificuldade no lado 2.

var m
var niveis := [0.7, 0.7]
var ias := ["atual", "atual"]
var vezes := 2
var parte := Vector2i(0, 1)
var dif := -1
var so := -1
var sem_chefe := false
var fila: Array = []
var lado: Array = []
var lutando := false
var quadros := 0


class Novato extends Comando:
	## Imita quem pegou o jogo agora: anda para cima, aperta fraco e forte, defende pouco e tarde.
	var t := 0.0
	var out := {}
	var seg := 0.0
	var ult_ativo := 0.0
	func get_input(me, game, dt: float) -> Dictionary:
		t -= dt
		seg -= dt
		var o := {"x": 0.0, "late": true}
		var d: float = me.opp.position.x - me.position.x
		if seg > 0.0:
			o.merge(out, true)
			return o
		if t > 0.0:
			return o
		t = randf_range(0.22, 0.55)
		var r := randf()
		if absf(d) > 1.7:
			out = {"x": signf(d)}
			seg = randf_range(0.2, 0.5)
			if r < 0.12: o.jump = true
			elif r < 0.24: o.special = true
			elif r < 0.30: out = {"block": true}
			t = seg
		elif r < 0.5: o.light = true
		elif r < 0.72: o.heavy = true
		elif r < 0.80: o.special = true
		elif r < 0.84: o.throw = true
		elif r < 0.88 and me.meter >= 100.0: o.ult = true
		elif r < 0.95:
			out = {"block": true}
			seg = randf_range(0.3, 0.6)
		else:
			out = {"x": -signf(d)}
			seg = 0.3
		return o


class Batedor extends Comando:
	## So anda para a frente e bate, sem defender nem usar mana.
	var t := 0.0
	func get_input(me, _game, dt: float) -> Dictionary:
		t -= dt
		var d: float = me.opp.position.x - me.position.x
		var o := {"x": signf(d) if absf(d) > 1.3 else 0.0}
		if absf(d) < 1.7 and t <= 0.0:
			t = randf_range(0.22, 0.45)
			o["light" if randf() < 0.7 else "heavy"] = true
		return o


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		match a[i]:
			"--niveis": niveis = [float(a[i + 1]), float(a[i + 2])]
			"--ia": ias = [a[i + 1], a[i + 2]]
			"--vezes": vezes = int(a[i + 1])
			"--parte": parte = Vector2i(int(a[i + 1]), int(a[i + 2]))
			"--dif": dif = int(a[i + 1])
			"--so": so = int(a[i + 1])
			"--sem_chefe": sem_chefe = true
	m = load("res://main.tscn").instantiate()
	root.add_child(m)


func _monta() -> void:
	var n: int = Roster.LIST.size() - int(sem_chefe)
	var k := 0
	for i in n:
		for j in n:
			if i == j or so >= 0 and i != so and j != so:
				continue
			if k % parte.y == parte.x:
				for _v in vezes:
					fila.append([i, j])
			k += 1


func _ia(p: int):
	if ias[p] == "novato":
		return Novato.new()
	if ias[p] == "batedor":
		return Batedor.new()
	return (FighterAI if ias[p] == "atual" else load(ias[p])).new(niveis[p])


func _comeca() -> void:
	m.auto_mode = "--medidor"  # sem replay nem pagina de manhwa: eles esperam alguem apertar um botao
	m.game_mode = Modo.CPU_CPU if dif < 0 else 0
	m.diff = maxi(0, dif)
	m.sel = fila.pop_front()
	m.stage_idx = 0
	m.start_match()
	for p in 2:
		m.fighters[p].controller = _ia(p)
	lado = []
	for p in 2:
		lado.append({"id": m.fighters[p].data.id, "golpes": {}, "dano": {}, "parado": 0, "acerto": 0, "defesa": 0, "bloq": 0, "leva": 0, "baixo_def": 0, "baixo_leva": 0, "chance": 0, "pune": 0,
			"rep": 0, "ini": 0, "maxrep": 0, "ult": [], "fatal": 0, "fatal_ko": 0, "_seq": 0, "_ant": "", "_est": "", "_g": "", "_t": 0.0, "_jan": 0.0, "_u": [], "_hp": 0.0, "_ohp": 0.0, "_fat": false, "_bl": false})
	lutando = true
	quadros = 0


func _physics_process(_dt: float) -> bool:
	if m == null or not m.is_node_ready():
		return false
	if not lutando:
		if fila.is_empty():
			if quadros > 0:
				return true
			_monta()
			if fila.is_empty():
				return true
		_comeca()
		return false
	if m.mode == "results":
		lutando = false
		var s := []
		for p in 2:
			var l: Dictionary = lado[p]
			for c in l.keys():
				if c.begins_with("_"):
					l.erase(c)
			l.rounds = m.fighters[p].rounds_won
			s.append(l)
		print("MEDE " + JSON.stringify({"v": m.match_winner.pid, "q": quadros, "l": s, "qb": m.quebras}))
		m.quebras = 0
		quadros = maxi(1, quadros)
		return false
	if m.mode == "fight" and m.round_state == "fight" and m.hitstop <= 0.0 and m.ult_freeze <= 0.0:
		quadros += 1
		for p in 2:
			_olha(m.fighters[p], lado[p])
	elif m.mode == "fight" and m.round_state != "fight":
		for p in 2:
			_fecha_ult(m.fighters[p], lado[p])
	return false


func _olha(f: Fighter, l: Dictionary) -> void:
	var o: Fighter = f.opp
	if f.state == Estado.IDLE and absf(f.vel.x) < 0.2:
		l.parado += 1
	if f.state == Estado.BLOCK:
		l.bloq += 1
	if f.state == Estado.ATTACK and (l._est != "attack" or f.move_name != l._g or f.st_time < l._t):
		l.golpes[f.move_name] = l.golpes.get(f.move_name, 0) + 1
		if l._est != "attack":  # abriu um ataque: e o mesmo de antes?
			l.ini += 1
			l._seq = l._seq + 1 if f.move_name == l._ant else 1
			l.rep += 1 if f.move_name == l._ant else 0
			l.maxrep = maxi(l.maxrep, l._seq)
			l._ant = f.move_name
		if f.move_name == "ult":
			l._u = [o.hp, 4.0]
	l._t = f.st_time
	l._g = f.move_name
	if f.state in [Estado.BLOCKSTUN, Estado.HITSTUN, Estado.LAUNCHED] and (f.state != l._est or f.st_time < 0.001 or f.hp < l._hp and f.state != Estado.BLOCKSTUN):
		var bx: bool = o.state == Estado.ATTACK and o.move_name == "low"
		if f.state == Estado.BLOCKSTUN:
			l.defesa += 1
			l.baixo_def += int(bx)
			l._bl = true
		else:
			l.leva += 1
			l.baixo_leva += int(bx)
			l._bl = false
	# defendeu e saiu da defesa com o rival ainda voltando do golpe
	if l._est == "blockstun" and f.state in [Estado.BLOCK, Estado.IDLE] and o.state == Estado.ATTACK and absf(o.position.x - f.position.x) < 2.0 \
			and o.st_time >= o.move.startup and o.move.startup + o.move.active + o.move.recovery - o.st_time > 0.1:
		l.chance += 1
		l._jan = 0.45
	if l._jan > 0.0:
		l._jan -= 1.0 / 60.0
		if o.state in [Estado.HITSTUN, Estado.LAUNCHED, Estado.HELD]:
			l.pune += 1
			l._jan = 0.0
	if o.hp < l._ohp:  # dano por golpe; "solto" e projetil ou efeito que chegou depois do golpe acabar
		var g: String = f.move_name if f.state == Estado.ATTACK else "solto"
		l.dano[g] = snappedf(l.dano.get(g, 0.0) + l._ohp - o.hp, 0.1)
	l._ohp = o.hp
	if not l._u.is_empty():
		l._u[1] -= 1.0 / 60.0
		if l._u[1] <= 0.0:
			_fecha_ult(f, l)
	if f.meter >= 100.0 and o.hp > 0.0 and o.hp <= 200.0 and not l._fat:
		l._fat = true
		l.fatal += 1
	if o.hp > 600.0:
		l._fat = false
	l._hp = f.hp
	l._est = f.state


func _fecha_ult(f: Fighter, l: Dictionary) -> void:
	if l._u.is_empty():
		return
	l.ult.append([roundi(l._u[0]), roundi(l._u[0] - f.opp.hp)])
	if l._fat and f.opp.hp <= 0.0:
		l.fatal_ko += 1
	l._u = []
