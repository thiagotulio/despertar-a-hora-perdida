class_name Treino
extends Control
## Modo treino (Modo.TREINO): boneco, gravacao, vida e mana, velocidade, posicao e os mostradores
## (dados do golpe, regua de quadros, historico de comandos e caixas). Nasce com o HUD da luta e some com ele.
## Opcoes na pausa (scripts/telas/tela_treino.gd) e nos atalhos: segurar ENTER / SELECT + um comando de luta.

const BONECO := ["parado", "defende tudo", "pula", "luta (CPU)", "defende após o 1º golpe", "repete a gravação", "repete o golpe"]
const ORDEM := [6, 0, 1, 4, 2, 3, 5]  # como aparece no menu e no toque rapido
const LICAO := 6                   # so existe no treino aberto pelo resultado (scripts/licao.gd)
const VEL := [1.0, 0.5, 0.25]
const CPU := [0.35, 0.6, 0.85, 1.0]  # os mesmos niveis de Roster.DIFFS
const PADRAO := {"boneco": 0, "cpu": 1, "vida": 0, "mana": 0, "vel": 0, "pos": 0, "dados": true, "regua": true, "historico": false, "caixas": false}
const LIMITE := 1200               # quadros gravados: 20 s
const NOMES := {"light1": "Fraco 1", "light2": "Fraco 2", "light3": "Fraco 3", "heavy": "Forte", "fwd": "Golpe longo", "low": "Rasteira",
	"air": "Fraco no ar", "air2": "Fraco no ar 2", "air3": "Forte no ar", "throw": "Agarrão"}
const ATALHOS := [["left", "Canto esquerdo"], ["down", "Centro"], ["right", "Canto direito"], ["up", "Velocidade"],
	["light", "Grava / para"], ["heavy", "Repete a gravação"], ["special", "Caixas"], ["ult", "Quadro a quadro"]]
const VERDE := Color(0.3, 0.85, 0.45)
const VERMELHO := Color(1.0, 0.27, 0.27)
const AZUL := Color(0.3, 0.55, 1.0)
const AMARELO := Color(1.0, 0.82, 0.3)
const ROXO := Color(0.72, 0.5, 1.0)
const LARANJA := Color(1.0, 0.55, 0.2)
const CORES := [Color(0.16, 0.2, 0.28), VERDE, VERMELHO, AZUL, AMARELO, ROXO, LARANJA, Color(0.45, 0.6, 0.68)]
const REGUA := 66

static var gravacao: Array = []    # um comando por quadro; frente = 1, para valer dos dois lados

var m: Jogo
var op := PADRAO.duplicate()
var salvo := 0                     # o boneco escolhido antes da licao: e ele que fica no arquivo
var gravando := false
var toca := 0                      # quadro da gravacao que o boneco repete
var folga := 0.0
var entrada := {}                  # comando do jogador que vai para o boneco enquanto grava
var guarda_t := 0.0
var congelado := false
var passo := 0
var toques: Array = []             # apertos com o tempo parado: valem no proximo passo
var mudar_pos := false             # espera a pausa da suprema acabar

var ex := false                    # segurando o botao dos atalhos
var ex_ms := 0
var ex_solto := false              # so vale depois de solto: o ENTER que fechou a pausa nao conta
var ex_usou := false
var ex_ant := {}

var hist: Array = []               # {d: Vector2i, b: [acoes], n: quadros}
var tq := 0
var golpe := {"id": "", "nome": "", "q": [0, 0, 0], "dano": 0.0}
var conta := [0, 0, 0]
var medindo := false
var medi_t := 0.0
var mem := {}                      # golpe -> [ao acertar, na defesa]
var vant := {}                     # contato em andamento
var dele := ""                     # vantagem do jogador depois do ultimo golpe do boneco
var maior := [0, 0.0]              # golpes e dano do maior combo
var regua := [[], []]
var ocio := 0
var caixas: Control


func prepara(jogo: Jogo) -> void:
	m = jogo
	size = Vector2(1600, 900)
	mouse_filter = MOUSE_FILTER_IGNORE
	_le()
	salvo = op.boneco
	if m.licao.golpe != "":
		op.boneco = LICAO
	caixas = Control.new()
	caixas.mouse_filter = MOUSE_FILTER_IGNORE
	caixas.show_behind_parent = true
	caixas.draw.connect(_desenha_caixas)
	add_child(caixas)
	aplica()


# ================================================================== opcoes

func _arquivo() -> String:
	return "user://%streino.cfg" % m.perfil


func _le() -> void:
	var cf := ConfigFile.new()
	if m.auto_mode != "" or not Arquivo.abre(cf, _arquivo()):
		return
	for k in PADRAO:
		var v: Variant = cf.get_value("treino", k, PADRAO[k])
		if typeof(v) == typeof(PADRAO[k]):
			op[k] = v
	for k in {"boneco": BONECO.size(), "cpu": CPU.size(), "vida": 3, "mana": 3, "vel": VEL.size()}:
		op[k] = clampi(op[k], 0, {"boneco": BONECO.size(), "cpu": CPU.size(), "vida": 3, "mana": 3, "vel": VEL.size()}[k] - 1)
	op.pos = clampi(op.pos, -1, 1)
	if op.boneco == LICAO or op.boneco == 5 and gravacao.is_empty():
		op.boneco = 0


func muda(k: String, v: Variant) -> void:
	op[k] = v
	if k == "boneco" and v != LICAO:
		salvo = v
	aplica()
	salva()


func salva() -> void:
	if m.auto_mode != "":
		return
	var cf := ConfigFile.new()
	for k in op:
		cf.set_value("treino", k, salvo if k == "boneco" else op[k])
	Arquivo.grava(cf, _arquivo())


func aplica() -> void:
	if m.dummy_mode != op.boneco:
		toca = 0
		folga = 0.0
		guarda_t = 0.0
	m.dummy_mode = op.boneco
	if m.dummy_ai:
		m.dummy_ai.level = CPU[op.cpu]


func restaura() -> void:
	op = PADRAO.duplicate()
	salvo = 0
	congelado = false
	aplica()
	salva()


func proximo_boneco() -> void:
	var i: int = ORDEM.find(m.dummy_mode)
	i = (i + 1) % ORDEM.size()
	while not tem(ORDEM[i]):
		i = (i + 1) % ORDEM.size()
	muda("boneco", ORDEM[i])


## Este boneco esta disponivel agora?
func tem(b: int) -> bool:
	return m.licao.golpe != "" if b == LICAO else b != 5 or not gravacao.is_empty()


# ================================================================== ganchos do main

## Inicio de cada passo da luta: true segura o passo (quadro a quadro).
func segura() -> bool:
	if not congelado or m.round_state != "fight":
		return false
	if passo <= 0 or Engine.time_scale <= 0.0:
		if not ex:
			toques.append_array(m.ctl.novos_l)
		return true
	passo -= 1
	m.ctl.novos_l = toques + m.ctl.novos_l
	toques = []
	return false


## Comandos do jogador antes de chegarem ao lutador.
func filtra(d: Dictionary) -> Dictionary:
	if ex:
		return {}
	_anota(d)
	if not gravando:
		return d
	# grava: quem obedece e o boneco. O que foi apertado no congelamento do impacto espera o proximo passo
	for k in d:
		if k in ["x", "block", "late"] or not entrada.has(k) or d[k]:
			entrada[k] = d[k]
	return {}


## Comandos do boneco.
func boneco(f: Fighter, dt: float) -> Dictionary:
	if gravando:
		var d := entrada.duplicate()
		entrada.clear()
		var q := {}
		for k in d:
			if d[k]:
				q[k] = d[k] * f.facing if k in ["x", "dash"] else true
		gravacao.append(q)
		if gravacao.size() >= LIMITE:
			para()
		return d
	match m.dummy_mode:
		1:
			_vira(f)
			return {"block": true}
		2:
			return {"jump": f.can_act()}
		3:
			return m.dummy_ai.get_input(f, m, dt)
		4:
			_vira(f)
			guarda_t = 1.0 if f.combo_taken > 0 or f.state in [Estado.HITSTUN, Estado.LAUNCHED, Estado.DOWN, Estado.BLOCKSTUN] else guarda_t - dt
			return {"block": true, "late": true} if guarda_t > 0.0 else {}
		5:
			return _repete(f, dt)
		LICAO:
			return m.licao.boneco(f, dt)
	return {}


## Defesa dos dois lados: quem passa por cima do boneco nao pega as costas dele.
func _vira(f: Fighter) -> void:
	if f.can_act():
		f.face_opp()


func _repete(f: Fighter, dt: float) -> Dictionary:
	if toca >= gravacao.size():
		folga += dt
		if folga < 0.5 or not f.can_act() or gravacao.is_empty():
			return {}
		toca = 0
	folga = 0.0
	var d: Dictionary = gravacao[toca].duplicate()
	toca += 1
	for k in ["x", "dash"]:
		if d.has(k):
			d[k] = d[k] * f.facing
	return d


## Um quadro de luta (nao conta o congelamento do impacto): mede e cuida de vida e mana.
func tique(dt: float) -> void:
	if mudar_pos:
		posiciona(op.pos)
	tq += 1
	_mede()
	_mede_vantagem()
	_anda_regua()
	m.train_t += dt
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	if op.mana == 0:
		a.meter = 100.0
		if gravando or m.dummy_mode == 5:
			b.meter = 100.0
	elif op.mana == 1 and m.train_t > 1.6 and a.can_act():
		a.meter = move_toward(a.meter, 100.0, 200.0 * dt)
	for f in m.fighters:
		if op.vida == 1:
			f.hp = f.max_hp
		elif op.vida == 0 and m.train_t > 1.6:
			f.hp = move_toward(f.hp, f.max_hp, f.max_hp * dt * 2.0)


## Um golpe encostou. mv = golpe (com startup) ou projetil (com src).
func toque(att: Fighter, def: Fighter, mv: Dictionary, dano: float, bloqueou: bool, contra := false) -> void:
	var id: String = att.move_name if mv.has("startup") else mv.get("src", "special")
	if att.pid == 0 and not bloqueou:
		if id == golpe.id:
			golpe.dano += dano
		maior = [maxi(maior[0], m.train_hits), maxf(maior[1], m.train_dmg)]
	vant = {"att": att, "def": def, "id": id, "bloq": bloqueou, "contra": contra, "ta": -1, "td": -1, "cai": false}


# ================================================================== medidas

## Fase do golpe no instante t, pelas mesmas contas de Fighter.tick_move: 0 preparo, 1 ativo, 2 recuperacao.
func _fase(f: Fighter, t: float) -> int:
	var mv := f.move
	if t < mv.startup:
		return 0
	if mv.get("throw", false):
		return 1 if t <= mv.startup + mv.active and not f.move_connected else 2
	if mv.dmg > 0:
		return 1 if f.live(t) else 2
	return 1 if t < mv.startup + mv.active else 2


## O nome que o jogo mostra para um golpe.
static func nome(f: Fighter, id: String) -> String:
	if id == "back":
		return Assinatura.nome(f.data.id)
	return f.data.get(id, "Suprema") if id in ["special", "special2", "ult"] else NOMES.get(id, id)


func _mede() -> void:
	var f: Fighter = m.fighters[0]
	if f.state != Estado.ATTACK:
		if medindo:  # terminou sozinho: vale o medido (golpe aereo acaba ao pousar)
			medindo = false
			golpe.q = conta.duplicate()
		return
	if not medindo or f.move_name != golpe.id or f.st_time < medi_t:
		medindo = true
		conta = [0, 0, 0]
		var q := [0, 0, 0]
		var t := 0.0
		while t < f.move.startup + f.move.active + f.move.recovery and t < 10.0:
			q[_fase(f, t)] += 1
			t += 1.0 / 60.0
		golpe = {"id": f.move_name, "nome": nome(f, f.move_name) + ("+" if f.move.has("ex") else ""), "q": q, "dano": 0.0}
	medi_t = f.st_time
	conta[_fase(f, f.st_time)] += 1


## Quantos quadros um volta a agir antes do outro.
func _mede_vantagem() -> void:
	if vant.is_empty():
		return
	var a: Fighter = vant.att
	var d: Fighter = vant.def
	if vant.ta < 0 and a.state == Estado.ATTACK and a.move_name != vant.id:  # emendou: a conta fica para o proximo contato
		vant = {}
		return
	if vant.ta < 0 and a.can_act():
		vant.ta = tq
	if vant.td < 0 and (d.can_act() or d.state == Estado.JUMP):
		vant.td = tq
	vant.cai = vant.cai or d.state in [Estado.LAUNCHED, Estado.DOWN]
	if vant.ta < 0 or vant.td < 0:
		return
	var v: int = vant.td - vant.ta
	if a.pid == 0:
		if not mem.has(vant.id):
			mem[vant.id] = ["", ""]
		mem[vant.id][int(vant.bloq)] = _sinal(v) + (" cai" if vant.cai else " contra" if vant.contra else "")
	else:
		dele = _sinal(-v)
	vant = {}


func _sinal(v: int) -> String:
	return "+%d" % v if v > 0 else "−%d" % -v if v < 0 else "0"


func _codigo(f: Fighter) -> int:
	match f.state:
		Estado.ATTACK: return 1 + _fase(f, f.st_time)
		Estado.HITSTUN, Estado.HELD, Estado.FROZEN: return 4
		Estado.BLOCKSTUN: return 5
		Estado.LAUNCHED, Estado.DOWN, Estado.GETUP, Estado.KO: return 6
		Estado.DASH, Estado.BACK, Estado.JUMP: return 7
	return 0


## A regua para quando os dois estao livres e recomeca na proxima acao.
func _anda_regua() -> void:
	var c := [_codigo(m.fighters[0]), _codigo(m.fighters[1])]
	if c == [0, 0]:
		ocio += 1
		if ocio > 12:
			return
	else:
		if ocio > 12:
			regua = [[], []]
		ocio = 0
	for p in 2:
		regua[p].append(c[p])
		if regua[p].size() > REGUA:
			regua[p].pop_front()


func _anota(d: Dictionary) -> void:
	var baixo: bool = d.get("block", false) and not d.get("late", false)
	var dir := Vector2i(int(signf(d.get("x", 0.0))), int(baixo))
	var b := []
	if d.get("dash", 0) != 0:
		b.append("dash")
	for k in ["jump", "light", "heavy", "special", "ult", "throw"]:
		if d.get(k, false):
			b.append("up" if k == "jump" else "special2" if k == "special" and d.get("late", false) else k)
	if hist.is_empty() or hist[0].d != dir or not b.is_empty():
		hist.push_front({"d": dir, "b": b, "n": 1})
		if hist.size() > 12:
			hist.pop_back()
	else:
		hist[0].n += 1


# ================================================================== acoes

func grava() -> void:
	if gravando:
		para()
		return
	gravacao = []
	entrada.clear()
	gravando = true
	m.sfx("system", -4.0)


## Fim da gravacao: tira a espera do comeco e o boneco ja repete.
func para() -> void:
	gravando = false
	entrada.clear()
	while not gravacao.is_empty() and gravacao[0].is_empty():
		gravacao.pop_front()
	m.sfx("menu_ok")
	if gravacao.is_empty():
		m.show_system("[ TREINO ]", "Nada foi gravado.", 1.2)
	muda("boneco", 0 if gravacao.is_empty() else 5)
	toca = 0


func repete() -> void:
	if gravando:
		para()
	elif gravacao.is_empty():
		m.show_system("[ TREINO ]", "Grave uma ação do boneco primeiro.", 1.6)
	else:
		muda("boneco", 0 if m.dummy_mode == 5 else 5)


## Recomeca de perto: -1 boneco no canto esquerdo, 0 centro, 1 canto direito.
func posiciona(onde: int) -> void:
	if op.pos != onde:
		muda("pos", onde)
	mudar_pos = m.ult_freeze > 0.0
	if mudar_pos:
		return
	var x: Array = [[-9.8, -11.6], [-2.4, 2.4], [9.8, 11.6]][onde + 1]
	m.limpa_golpes()
	m.hitstop = 0.0
	for p in 2:
		var f: Fighter = m.fighters[p]
		f.reset_round(x[p], int(signf(x[1 - p] - x[p])))
		f.set_state(Estado.IDLE)
		f.stun = 0.0
		f.hurt_by_ult = false
		f.animate(0.0)
		m.combo_t[p] = 0.0
	m.train_hits = 0
	m.train_dmg = 0.0
	m.train_t = 0.0
	m.cam_target = Vector3.ZERO  # a camera corta, sem viajar
	medindo = false
	vant = {}
	regua = [[], []]
	toca = 0
	folga = 0.0
	guarda_t = 0.0


func _atalho(a: String) -> void:
	m.ctl.novos_l.clear()  # o botao do atalho nao vira golpe depois
	toques.clear()
	match a:
		"left": posiciona(-1)
		"down": posiciona(0)
		"right": posiciona(1)
		"up": muda("vel", (op.vel + 1) % VEL.size())
		"light":
			grava()
			return
		"heavy": repete()
		"special": muda("caixas", not op.caixas)
		"ult":
			congelado = not congelado
			passo = 0
	m.sfx("menu_move", -6.0)


func _extra() -> bool:
	for d in m.ctl.apertado:
		for c in (Controle.MENU_T[0] if d == Controle.TECLADO else Controle.MENU_B).extra:
			if m.ctl.apertado[d].has(c):
				return true
	return false


func _process(_delta: float) -> void:
	caixas.queue_redraw()
	queue_redraw()
	visible = m.tela == null  # atras dos menus ele atrapalharia a leitura
	if m.treino != self:
		return
	var luta: bool = m.mode == "fight" and not m.paused and m.tela == null and m.round_state == "fight"
	# menos passos por segundo, cada um de 1/60 s: a luta lenta e a mesma luta
	var v: float = 1.0 if not luta or congelado else VEL[op.vel]
	Engine.physics_ticks_per_second = int(60 * m.base_speed * v)
	Engine.time_scale = 0.0 if luta and congelado and passo <= 0 else m.base_speed * v
	if luta and congelado:
		m.shake_amp = 0.0
	if not luta:
		ex = false
		ex_solto = false
		return
	var on := _extra()
	if not ex_solto:
		ex_solto = not on
		return
	var fo: Array = m.ctl._fontes(0)
	if on:
		for l in ATALHOS:
			var ja: bool = m.ctl._segura(fo, l[0])
			if ex and ja and not ex_ant.get(l[0], false):
				ex_usou = true
				_atalho(l[0])
			ex_ant[l[0]] = ja
		if not ex:
			ex = true
			ex_usou = false
			ex_ms = Time.get_ticks_msec()
	elif ex:
		ex = false
		if not ex_usou and Time.get_ticks_msec() - ex_ms < 350:
			if congelado:
				passo += 1
			else:
				proximo_boneco()
				m.sfx("menu_move", -6.0)


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = int(60 * m.base_speed)
	if Engine.time_scale <= 0.0:
		Engine.time_scale = m.base_speed


# ================================================================== desenho

func _txt(pos: Vector2, s: String, tam: int, cor: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, neg := false) -> void:
	var fo: Font = m.font_bold if neg else m.font
	draw_string_outline(fo, pos, s, al, w, tam, 5, Color(0, 0, 0, 0.9))
	draw_string(fo, pos, s, al, w, tam, cor)


func _fundo(r: Rect2, cor: Color = Color(0.35, 0.85, 1.0)) -> void:
	draw_rect(r, Color(MenuPecas.TINTA, 0.72))
	draw_rect(r, Color(cor, 0.4), false, 1.5)


func _draw() -> void:
	if m.fighters.size() < 2:
		return
	_faixa()
	if op.dados:
		_desenha_dados()
	if op.regua:
		_desenha_regua()
	if op.historico:
		_desenha_historico()
	if ex and Time.get_ticks_msec() - ex_ms > 250:
		_desenha_atalhos()


func _faixa() -> void:
	var t := "Boneco: %s" % (BONECO[m.dummy_mode] if m.dummy_mode != LICAO else "repete %s" % nome(m.fighters[1], m.licao.golpe))
	var cor := MenuPecas.TEXTO
	if gravando:
		t = ("● GRAVANDO  %.1f de 20 s   •   você comanda o boneco" % (gravacao.size() / 60.0)).replace(".", ",")
		cor = Color(1.0, 0.5, 0.45)
	elif congelado:
		t = "Quadro a quadro   •   toque %s: avança um" % m.ctl.texto("extra")
		cor = AMARELO
	else:
		if op.vel > 0:
			t += "   •   Velocidade %d%%" % roundi(VEL[op.vel] * 100.0)
		t += "   •   %s muda, segure para atalhos" % m.ctl.texto("extra")
	var w: float = m.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 44.0
	draw_rect(Rect2(800 - w * 0.5, 134, w, 36), Color(MenuPecas.TINTA, 0.8))
	_txt(Vector2(800 - w * 0.5, 160), t, 22, cor, HORIZONTAL_ALIGNMENT_CENTER, w)
	if m.dummy_mode == LICAO and not gravando:
		var wd: float = m.font.get_string_size(m.licao.dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 44.0
		draw_rect(Rect2(800 - wd * 0.5, 170, wd, 36), Color(MenuPecas.TINTA, 0.8))
		_txt(Vector2(200, 196), m.licao.dica, 22, AMARELO, HORIZONTAL_ALIGNMENT_CENTER, 1200)


func _desenha_dados() -> void:
	var r := Rect2(1328, 396, 258, 354)
	_fundo(r)
	var x := r.position.x + 14.0
	var w := r.size.x - 28.0
	var nome: String = golpe.nome if golpe.nome != "" else "Dados do golpe"
	var tam := 24
	while tam > 16 and m.font_bold.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > w:
		tam -= 1
	_txt(Vector2(x, 424), nome, tam, m.CYAN.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_LEFT, w, true)
	draw_rect(Rect2(x, 434, w, 1.5), Color(m.CYAN, 0.45))
	var mm: Array = mem.get(golpe.id, ["", ""])
	var tem: bool = golpe.id != ""
	var l := [["Preparo", str(golpe.q[0]) if tem else "", VERDE], ["Ativo", str(golpe.q[1]) if tem else "", VERMELHO], ["Recuperação", str(golpe.q[2]) if tem else "", AZUL],
		["Ao acertar", mm[0], AMARELO], ["Na defesa", mm[1], ROXO], ["Dano", str(roundi(golpe.dano)) if tem else "", null],
		["Combo", "%d  /  %d" % [m.train_hits, roundi(m.train_dmg)], null], ["Maior", "%d  /  %d" % [maior[0], roundi(maior[1])], null],
		["Após o golpe dele", dele, null]]
	for i in l.size():
		var y := 464.0 + i * 33.0 + (6.0 if i > 5 else 0.0)
		if i == 6:
			draw_rect(Rect2(x, y - 26, w, 1.5), Color(m.CYAN, 0.3))
		if l[i][2] != null:
			draw_rect(Rect2(x, y - 14, 12, 14), l[i][2])
		_txt(Vector2(x + (20 if l[i][2] != null else 0), y), l[i][0], 21, MenuPecas.FRACO)
		var v: String = l[i][1] if l[i][1] != "" else "–"
		var cv: Color = VERDE if v.begins_with("+") else VERMELHO.lerp(Color.WHITE, 0.25) if v.begins_with("−") else Color.WHITE
		_txt(Vector2(x, y), v, 22, cv, HORIZONTAL_ALIGNMENT_RIGHT, w, true)


func _desenha_regua() -> void:
	var o := Vector2(536, 818 + maxf(0.0, get_viewport_rect().size.y - 900.0))
	_fundo(Rect2(o - Vector2(8, 8), Vector2(REGUA * 8 + 16, 58)))
	for p in 2:
		for i in REGUA:
			var c: Color = CORES[regua[p][i]] if i < regua[p].size() else Color(0.08, 0.1, 0.16)
			draw_rect(Rect2(o + Vector2(i * 8, p * 22), Vector2(7, 19)), c)


func _desenha_historico() -> void:
	_fundo(Rect2(16, 396, 236, 354))
	var fam: String = m.ctl.aparelho_de(0)
	for i in hist.size():
		var h: Dictionary = hist[i]
		var y := 402.0 + i * 29.0
		_txt(Vector2(20, y + 21), str(mini(h.n, 99)), 20, MenuPecas.FRACO if i > 0 else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 34)
		var c := Vector2(80, y + 13)
		if h.d == Vector2i.ZERO:
			draw_circle(c, 3.0, MenuPecas.FRACO)
		else:
			var v := Vector2(h.d).normalized()
			var n := Vector2(-v.y, v.x)
			draw_line(c - v * 10.0, c + v * 2.0, Color.WHITE, 4.0)
			draw_colored_polygon(PackedVector2Array([c + v * 11.0, c + n * 8.0, c - n * 8.0]), Color.WHITE)
		var x := 104.0
		for b in h.b:
			if b == "dash":
				_txt(Vector2(x, y + 21), "avanço", 20, m.CYAN)
				x += 74.0
				continue
			for pc in m.ctl.pecas(b, 0):
				ControleIcone.desenha(self, m.ctl, pc, Vector2(x, y), 26.0, fam)
				x += ControleIcone.largura(m.ctl, pc, 26.0) + 4.0


func _desenha_atalhos() -> void:
	var r := Rect2(500, 226, 600, 236)
	draw_rect(r, Color(MenuPecas.TINTA, 0.94))
	draw_rect(r, Color(m.CYAN, 0.7), false, 2.0)
	var fam: String = m.ctl.aparelho_de(0)
	_txt(Vector2(500, 258), "Segurando %s, aperte:" % m.ctl.texto("extra"), 22, m.CYAN.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 600, true)
	for i in ATALHOS.size():
		var x := 524.0 + (i / 4) * 296.0
		var y := 276.0 + (i % 4) * 44.0
		for pc in m.ctl.pecas(ATALHOS[i][0], 0):
			ControleIcone.desenha(self, m.ctl, pc, Vector2(x, y), 32.0, fam)
			x += ControleIcone.largura(m.ctl, pc, 32.0) + 5.0
		_txt(Vector2(x + 8, y + 24), ATALHOS[i][1], 22, MenuPecas.TEXTO)


# ------------------------------------------------------------------ caixas

## Retangulo do mundo (plano da luta) na tela.
func _caixa(r: Rect2, cor: Color, cheio := 0.22, linha := 0.95) -> void:
	var pts := PackedVector2Array()
	for v in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		pts.append(m.cam.unproject_position(Vector3(v.x, v.y, 0.0)) - caixas.global_position)
	if cheio > 0.0:
		caixas.draw_colored_polygon(pts, Color(cor, cheio))
	pts.append(pts[0])
	caixas.draw_polyline(pts, Color(cor, linha), 2.0)


## As contas sao as da luta: Fighter.body_rect e strike, _haz_rect e o alcance do agarrao.
func _desenha_caixas() -> void:
	if not op.caixas or m.fighters.size() < 2 or m.mode != "fight":
		return
	for f in m.fighters:
		var livre: bool = f.invuln <= 0.0 and not f.state in [Estado.DOWN, Estado.KO, Estado.GETUP, Estado.HELD]
		_caixa(f.body_rect(), VERDE if livre else Color(0.6, 0.68, 0.78), 0.2 if livre else 0.05)
		if f.state != Estado.ATTACK or f.st_time < f.move.startup:
			continue
		if f.move.get("throw", false):  # o agarrao mede a distancia entre os pes, nao o desenho
			if _fase(f, f.st_time) == 1:
				var a: float = f.position.x - 0.3 * f.facing
				var b: float = f.position.x + (f.move.grab + 0.35) * f.facing
				_caixa(Rect2(minf(a, b), 0.0, absf(b - a), 0.3), AMARELO)
				_caixa(Rect2(f.opp.position.x - 0.03, 0.0, 0.06, 0.45), Color.WHITE)
		elif f.move.dmg > 0 and f.live(f.st_time):
			var vale: bool = f.hits_in_move < f.move.get("hits", 1)
			for r in f.model.strike(f.facing):
				r.position += Vector2(f.position.x, f.position.y)
				_caixa(r, VERMELHO if vale else VERMELHO.darkened(0.45), 0.35 if vale else 0.12, 0.5)
	for h in m.hazards:
		if h.t >= h.delay and h.dmg > 0.0:
			var vale: bool = h.count < h.hits and h.t - h.delay <= h.get("until", 99.0)
			_caixa(m._haz_rect(h), LARANJA if vale else LARANJA.darkened(0.45), 0.25 if vale else 0.06)
