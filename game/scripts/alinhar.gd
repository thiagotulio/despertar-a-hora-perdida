class_name Alinhar
extends RefCounted
## Teste: --alinhar --sel <heroi>. Executa cada golpe em varias distancias e compara, pixel a pixel, o desenho
## dos dois lutadores com o acerto contado. Aponta golpe que conta sem encostar e golpe que atravessa sem contar.

const MOVES := ["light1", "light2", "light3", "heavy", "fwd", "low", "back", "air", "air3", "special", "special2"]

var game: Jogo
var jobs := []
var t := -1.0
var job := []
var images := {}
var hit_gap := -1.0
var through := 0
var early := 0
var late := 0
var worst := 0.0
var counted := 0
var total := 0


func _init(g: Jogo) -> void:
	game = g
	for i in 2:
		g.fighters[i].controller = Filme.Ctl.new()
	print("ALCANCE ", g.fighters[0].data.id, " ", g.fighters[0].moves.keys().map(func(k): return "%s %.2f" % [k, g.fighters[0].moves[k].reach]))
	for n in MOVES:
		var m: Dictionary = g.fighters[0].moves[n]
		if m.dmg <= 0.0 or n.begins_with("special") and g.fighters[0].data.id in ["seo", "elia"]:
			continue  # so golpes de contato; os de teleporte mudam a distancia sozinhos
		for d in range(7, 32, 2):
			jobs.append([n, d * 0.1, 0.0])
			if n.begins_with("air"):
				jobs.append([n, d * 0.1, 0.9])


## Linhas opacas do quadro mostrado, em metros no mundo: {linha: [esquerda, direita]}.
func rows(f: Fighter) -> Dictionary:
	var id: String = f.data.id
	if not images.has(id):
		var im: Image = SpriteBody.textura(id).get_image()
		if im.is_compressed():
			im.decompress()
		images[id] = im
	var im: Image = images[id]
	var cx := (f.model.cell % f.model.cols) * 256
	var cy := (f.model.cell / f.model.cols) * 224
	var out := {}
	for y in range(0, 224, 3):
		var lo := 999
		var hi := -1
		for x in range(0, 256, 2):
			if im.get_pixel(cx + x, cy + y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
		if hi >= 0:
			var a := (lo - 116) * SpriteBody.PX * f.facing
			var b := (hi - 116) * SpriteBody.PX * f.facing
			out[int(round((f.position.y + (214 - y) * SpriteBody.PX) / 0.0426))] = [f.position.x + minf(a, b), f.position.x + maxf(a, b)]
	return out


## Maior sobreposicao horizontal entre os dois desenhos (negativa: distancia que falta).
func overlap(a: Fighter, b: Fighter) -> float:
	var ra := rows(a)
	var rb := rows(b)
	var best := -9.0
	for y in ra:
		for k in [y - 1, y, y + 1]:
			if rb.has(k):
				best = maxf(best, minf(ra[y][1], rb[k][1]) - maxf(ra[y][0], rb[k][0]))
	return best


## Chamado pelo lutador no quadro em que o golpe encosta.
func on_contact(a: Fighter, b: Fighter) -> void:
	if a.pid == 0:
		hit_gap = overlap(a, b)


func tick(dt: float) -> void:
	if game.round_state != "fight":
		return
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	if t < 0.0:
		if jobs.is_empty():
			print("ALINHAR %s: %d golpes, %d acertos, %d contaram sem encostar (pior %.2f m), %d atravessaram sem contar" % [a.data.id, total, counted, early, worst, late])
			game.filme = null
			game.get_tree().quit()
			return
		job = jobs.pop_front()
		for h in game.hazards:  # apaga tambem os desenhos
			if is_instance_valid(h.node):
				h.node.queue_free()
		game.hazards.clear()
		for f in [a, b]:
			f.reset_round(0.0, 1)
			f.set_state(Estado.IDLE)
			f.meter = 100.0
		a.position = Vector3(-job[1] * 0.5, job[2], 0)
		b.position = Vector3(job[1] * 0.5, 0, 0)
		b.facing = -1
		if job[0].begins_with("air"):
			a.position.y = 0.9 + job[2]
			a.vel.y = 0.0
			a.state = Estado.JUMP
		a.start_move(job[0])
		t = 0.0
		through = 0
		hit_gap = 0.0  # magia que acerta sem contato nao herda a medida anterior
		total += 1
		return
	t += dt
	if b.combo_taken > 0:
		counted += 1
		var o := hit_gap
		if o < -0.03:
			early += 1
			worst = maxf(worst, -o)
			print("  cedo  %s %s a %.1f m: faltavam %.2f m" % [a.data.id, job[0], job[1], -o])
		t = -1.0
		return
	if a.state != Estado.ATTACK or t > 1.5:
		if through >= 3:
			late += 1
			print("  passa %s %s a %.1f m: %d quadros encostando" % [a.data.id, job[0], job[1], through])
		t = -1.0
		return
	if a.move_frame(a.st_time)[0] == 1:  # so conta o que entra no corpo, nao a arma do rival nem a ponta do cabelo
		var ra := rows(a)
		var body := b.body_rect().grow_individual(-0.1, -0.1, -0.1, -0.1)
		for y in ra:
			var h: float = y * 0.0426
			var tip: float = ra[y][1]
			if h > body.position.y and h < body.end.y and tip > body.position.x and ra[y][0] < body.end.x:
				through += 1
				break
