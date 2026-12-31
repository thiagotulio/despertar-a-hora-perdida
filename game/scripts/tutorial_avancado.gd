class_name TutorialAvancado
extends Tutorial
## Segunda parte do tutorial: as regras do meio da luta. Mesmo formato do basico: o boneco colabora e a licao passa quando o jogador faz.
## Tambem guarda qual das duas partes ja foi concluida (progresso.cfg, secao "jogo", chave "tutorial").

const AVANCADAS := [
	{"id": "escapa", "nome": "Escapar do agarrão", "texto": "Aperte Agarrar logo depois que ele segurar você, quando a barra encher. Antes disso não vale.", "botoes": ["throw"], "meta": 1, "boneco": "agarra"},
	{"id": "contra", "nome": "Contragolpe", "texto": "Acerte o rival enquanto ele prepara o golpe: o CONTRAGOLPE dá 25% a mais de dano.", "botoes": ["light"], "meta": 1, "boneco": "prepara", "barra": true},
	{"id": "antiaereo", "nome": "Derrubar quem pula", "texto": "Ele vai pular em cima de você. Aperte o forte quando ele estiver chegando, ainda no ar.", "botoes": ["heavy"], "meta": 1, "boneco": "pula", "barra": true},
	{"id": "assina", "nome": "Golpe de assinatura", "texto": "Segure para trás, longe do rival, e aperte forte. O de Seo Ha-jun é o Corta e Some.", "botoes": ["tras"], "meta": 1, "boneco": "parado"},
	{"id": "quebra", "nome": "Quebrar a defesa", "texto": "Golpe defendido gasta a barra DEFESA dele. Bata sem parar até ela acabar e ele ficar tonto.", "botoes": ["light", "light", "light", "heavy"], "meta": 1, "boneco": "defende"},
	{"id": "ruptura", "nome": "Ruptura", "texto": "Deixe o combo pegar e aperte Agarrar do segundo golpe em diante: a Ruptura gasta duas barras de mana.", "botoes": ["throw"], "meta": 1, "boneco": "combo", "barra": true},
	{"id": "parede", "nome": "Jogar na parede", "texto": "Faça o combo no ar: o último forte joga na parede. Depois que ele quicar, acerte de novo antes de cair.", "botoes": ["heavy", "up", "light", "light", "heavy", "light"], "meta": 1, "boneco": "parado"},
]
const PREPARO := 0.6  # o golpe lento do boneco na licao do contragolpe
static var avancado := false  # qual parte a proxima luta de tutorial abre
static var feitas := {}       # "basico" e "avancado" ja concluidos


static func cria(g) -> Tutorial:
	return TutorialAvancado.new(g) if avancado else Tutorial.new(g)


## Do arquivo: so vale o que for verdadeiro de verdade.
static func le(v: Variant) -> Dictionary:
	var d := {}
	if v is Dictionary:
		for k in ["basico", "avancado"]:
			if v.get(k) is bool and v[k]:
				d[k] = true
	return d


static func anota(g, k: String) -> void:
	feitas[k] = true
	g._save_progress()


## O basico tambem conta para quem terminou antes de a marca existir (a conquista do tutorial).
static func feito_em(g, k: String) -> bool:
	return feitas.has(k) or k == "basico" and "tutorial" in g.conq.d.feitas


func _init(g) -> void:
	largura = 860.0
	super(g)


func _licoes() -> Array:
	return AVANCADAS


func _concluiu() -> void:
	TutorialAvancado.anota(game, "avancado")


func quebravel() -> bool:
	return lista[idx].id == "quebra"


func comeca(i: int) -> void:
	super(i)
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	for f in [a, b]:
		f.combo_taken = 0
		f.guarda = 0.0
		f.wall_ok = false
	a.meter = 100.0
	b.meter = 0.0
	antes.merge({"q": game.quebras, "b": game.bursts, "w": game.walls, "c": game.est[0].contras})
	match lista[idx].id:
		"antiaereo":
			a.position.x = -1.1
			b.position.x = 1.1
		"parede":
			a.position.x = 8.5
			b.position.x = 9.5


func boneco(dt: float) -> Dictionary:
	var modo: String = lista[idx].boneco
	if won_t >= 0.0 or fim or modo in ["parado", "agarra"]:
		return super(dt)
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	var dx := a.position.x - b.position.x
	if modo == "defende":  # virado para o lado errado a defesa nao segura: solta para se virar
		return {} if signf(dx) != b.facing and b.can_act() else super(dt)
	if modo == "combo" and b.state == Estado.ATTACK:  # fraco, fraco, fraco, forte, enquanto estiver acertando
		if not b.move_connected:
			return {}
		return {"heavy": true} if b.move_name == "light3" else {"light": true}
	if modo == "pula" and b.state == Estado.JUMP:
		return {"light": true} if b.vel.y < 0.0 and absf(dx) < 1.0 else {}
	if not b.can_act() or a.state in [Estado.DOWN, Estado.GETUP, Estado.LAUNCHED, Estado.HITSTUN, Estado.HELD]:
		if b.state != Estado.ATTACK:
			ritmo = 0.0
		return {}
	var longe := 2.4 if modo == "pula" else 1.05
	if absf(dx) > longe:
		ritmo = minf(ritmo, TEMPO * 0.5)
		return {"x": signf(dx) * 0.6}
	if modo == "pula" and absf(dx) < 1.6 and absf(b.position.x - signf(dx)) < 8.0:
		return {"x": -signf(dx) * 0.8}  # abre distancia para poder pular em cima
	ritmo += dt
	match modo:
		"prepara":
			if ritmo >= TEMPO - PREPARO:  # o "frente + forte", devagar para dar tempo
				if b.moves.fwd.startup != PREPARO:
					b.moves.fwd = b.moves.fwd.duplicate()
					b.moves.fwd.startup = PREPARO
				return {"heavy": true, "x": float(b.facing)}
		"pula":
			if ritmo >= TEMPO:
				ritmo = 0.0
				return {"jump": true, "x": signf(dx)}
		"combo":
			if ritmo >= TEMPO - float(b.moves.light1.startup):
				return {"light": true}
	return {}


func on_hit(n: String, combo: int) -> void:
	if won_t >= 0.0 or fim:
		return
	var b: Fighter = game.fighters[1]
	match lista[idx].id:
		"antiaereo":  # chamado antes de o boneco mudar de estado: ainda esta no pulo dele
			if n == "heavy" and b.position.y > 0.05 and b.state in [Estado.JUMP, Estado.ATTACK]:
				_mais()
		"assina":
			if n == "back":
				_mais()
		"parede":  # acertou de novo depois de o rival quicar
			if game.walls > antes.w and combo >= 2 and b.state == Estado.LAUNCHED:
				_mais()


func tick(dt: float) -> void:
	if fim:
		return
	var a: Fighter = game.fighters[0]
	var b: Fighter = game.fighters[1]
	if b.state == Estado.ATTACK and b.move_name in ["fwd", "light1"]:
		ritmo += dt
	if won_t < 0.0:
		match lista[idx].id:
			"escapa":  # o boneco nunca recua sozinho: os dois recuando e o escape
				if a.state == Estado.BACK and b.state == Estado.BACK and estado != Estado.BACK:
					_mais()
			"contra":
				if game.est[0].contras > antes.c:
					_mais()
			"quebra":
				if game.quebras > antes.q:
					_mais()
			"ruptura":
				if game.bursts > antes.b:
					_mais()
			"parede":
				if b.combo_taken == 0:
					antes.w = game.walls
	super(dt)


func _recentra(a: Fighter, b: Fighter) -> void:
	if lista[idx].id != "parede":
		super(a, b)
	elif b.position.x < 6.5 or a.position.x > b.position.x:  # longe da parede ou de lado trocado
		a.position.x = 8.5
		b.position.x = 9.5
		a.face_opp()
		b.face_opp()
