class_name TelaRegistro
extends Tela
## Registro do jogador: conquistas, numeros e dossie dos lutadores e das arenas, e memorias (dados de scripts/conquistas.gd).

const ABAS := ["CONQUISTAS", "NÚMEROS", "GALERIA", "MEMÓRIAS"]
const VISTAS := 5  # fileiras de conquistas por vez
## nome no botao, arquivos de voz (varios: um por toque)
const FALAS := [["Escolha", ["escolha"]], ["Provocação", ["prov"]], ["Resposta", ["resp"]], ["Vitória", ["vit"]], ["Despertar", ["desp"]], ["Derrota", ["ko"]],
	["Habilidade", ["sp1"]], ["Segunda", ["sp2"]], ["Suprema", ["ult"]], ["Golpe forte", ["forte2"]], ["Gritos", ["a1", "a2", "a3", "f1"]], ["Dor", ["d1", "d2", "d3"]]]
const OURO := Color(1.0, 0.82, 0.3)

static var aba := 0
static var quem := 0
static var arena := 0
static var arenas := false  # galeria: lutadores ou arenas

var palco: Control
var topo := 0          # primeira fileira de conquistas na tela
var foco := 1          # galeria: 0 lutadores/arenas, 1 faixa, 2 botoes
var botao := 0
var bts: Array = []
var vez := 0
var legenda: Label
var tocando := false   # musica da arena
var roda := 0
var mem := AbaMemorias.new(self)


func abrir() -> void:
	m.ctl.mudou_aparelho.connect(desenha)
	desenha()


func fechar() -> void:
	m.ctl.mudou_aparelho.disconnect(desenha)
	m.vozes.cala()
	_musica(false)
	mem.para()
	mem.t = null  # solta o ciclo entre a tela e a aba


func _musica(on: bool) -> void:
	if on != tocando:
		tocando = on
		m.play_music(Roster.STAGES[arena].get("music", Roster.STAGES[arena].id) if on else "menu")


func desenha() -> void:
	limpa()
	bts.clear()
	var fundos := ["sombras", "workshop", Roster.STAGES[arena if arenas else Roster.HOME[quem]].id, "belfry"]
	MenuPecas.fundo(raiz, fundos[aba], m.CYAN, false, 0.32)
	MenuPecas.rodape(raiz, m.CYAN)
	palco = MenuPecas.palco(raiz)
	m.lbl(palco, "REGISTRO", 48, Vector2(0, 14), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	TelaControles.abas(m, palco, ABAS, aba, 90)
	for i in ABAS.size():
		_toque(Rect2(800 - ABAS.size() * 106 + i * 212, 90, 212, 40), _vai_aba.bind(i))
	match aba:
		0: _conquistas()
		1: _numeros()
		2: _galeria()
		3: mem.desenha()
	var dicas := [["aba", "outra página"], ["back", "volta"]]
	if aba == 0:
		dicas.push_front(["dir", "rola a lista"])
	elif aba == 2:
		dicas = [["dir", "escolhe"], ["ok", "ouve"]] + dicas
	elif aba == 3:
		dicas = [["dir", "escolhe"], ["ok", "toca ou para"]] + dicas
	m.ctl.dicas(palco, dicas, 842)


## Area que responde ao mouse.
func _toque(r: Rect2, f: Callable) -> void:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				f.call_deferred()
			elif ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
				roda = 1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	palco.add_child(c)


func _vai_aba(i: int) -> void:
	if i == aba or m.tela != self:
		return
	aba = i
	m.vozes.cala()
	_musica(false)
	mem.para()
	m.sfx("menu_move", -6.0)
	desenha()


func _boss_oculta(i: int) -> bool:
	return i == Roster.BOSS and not m.boss_unlocked


# ------------------------------------------------------------------ conquistas

func _fileiras() -> int:
	return ceili(Conquistas.LISTA.size() / 3.0)


func _conquistas() -> void:
	var q: Conquistas = m.conq
	var total := Conquistas.LISTA.size()
	var feitas: int = q.d.feitas.size()
	m.lbl(palco, "%d de %d" % [feitas, total], 26, Vector2(70, 142), OURO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	MenuPecas.barra(palco, Rect2(200, 156, 1290, 10), feitas / float(total), OURO)
	for i in range(topo * 3, mini(total, (topo + VISTAS) * 3)):
		_cartao(Conquistas.LISTA[i], Rect2(70 + i % 3 * 480, 186 + (i / 3 - topo) * 126, 466, 116))
	var trilho := Rect2(1512, 186, 6, VISTAS * 126 - 10)
	MenuPecas.retangulo(palco, trilho, Color(m.CYAN, 0.18))
	var p := VISTAS / float(_fileiras())
	MenuPecas.retangulo(palco, Rect2(trilho.position + Vector2(0, trilho.size.y * topo / float(_fileiras())), Vector2(6, trilho.size.y * p)), m.CYAN)
	_toque(Rect2(60, 180, 1480, 640), func() -> void: pass)


func _cartao(c: Array, r: Rect2) -> void:
	var q: Conquistas = m.conq
	var feita: bool = q.d.feitas.has(c[0])
	var oculta: bool = c.size() > 6 and not feita
	var cor := Conquistas.cor(c[1])
	var p := MenuPecas.painel(palco, r, cor if feita else Color(0.45, 0.55, 0.68), 0.92, false)
	MenuPecas.retangulo(p, Rect2(16, 18, 60, 60), Color(cor, 0.3 if feita else 0.1))
	m.lbl(p, c[1], 38 if c[1].length() == 1 else 32, Vector2(16, 20 if c[1].length() == 1 else 25), Color.WHITE if feita else Color(cor, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 60, true)
	m.lbl(p, "???" if oculta else c[2], 24, Vector2(90, 6), cor.lerp(Color.WHITE, 0.45) if feita else Color(0.8, 0.86, 0.93), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(p, "Conquista secreta. O SISTEMA finge que não sabe de nada." if oculta else c[3], 19, Vector2(90, 38), MenuPecas.TEXTO if feita else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 364)
	if feita:
		var dt: PackedStringArray = str(q.d.feitas[c[0]]).split("-")
		if dt.size() == 3:
			m.lbl(p, "%s/%s/%s" % [dt[2], dt[1], dt[0].right(2)], 15, Vector2(0, 86), cor, HORIZONTAL_ALIGNMENT_CENTER, 92, true)
	elif not oculta and c[5] > 1:
		var n := mini(q.medida(c[4]), c[5])
		m.lbl(p, "%d/%d" % [n, c[5]], 15, Vector2(0, 86), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 92, true)
		MenuPecas.barra(p, Rect2(90, 102, 350, 5), n / float(c[5]), cor)


# ------------------------------------------------------------------ numeros

func _numeros() -> void:
	var q: Conquistas = m.conq
	var d := q.d
	# favorito
	var fav := q.favorito()
	var r := Rect2(70, 160, 420, 656)
	if fav == "":
		MenuPecas.painel(palco, r, m.CYAN, 0.9)
		m.lbl(palco, "LUTADOR FAVORITO", 24, Vector2(70, 176), m.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 420, true)
		m.lbl(palco, "Ninguém ainda. Termine uma luta e o SISTEMA começa a fofocar.", 25, Vector2(110, 430), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 340)
	else:
		var x := _lut(fav)
		MenuPecas.painel(palco, r, x.color, 0.9)
		m.lbl(palco, "LUTADOR FAVORITO", 24, Vector2(70, 176), x.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 420, true)
		_arte(fav, Rect2(35, 212, 490, 476), false)
		var l := q.lutador(fav)
		m.lbl(palco, x.name, 34, Vector2(70, 694), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 420, true)
		m.lbl(palco, "%s   •   %s" % [_n(l.l, "luta", "lutas"), _n(l.v, "vitória", "vitórias")], 24, Vector2(70, 746), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 420)
	# quadros
	var solo: int = d.vitorias + d.derrotas
	var com: String = _lut(d.combo_com).name if d.combo_com != "" else "ninguém ainda"
	var l := [["LUTAS", str(d.lutas), "%d a dois" % d.duelos], ["VITÓRIAS", str(d.vitorias), "%d%% contra a CPU" % roundi(100.0 * d.vitorias / solo) if solo > 0 else "contra a CPU"],
		["PERFEITAS", str(d.perfeitas), "rounds sem perder vida"], ["MAIOR COMBO", str(d.combo), com],
		["TEMPO DE LUTA", q.tempo(), "sem contar o treino"], ["SEQUÊNCIA", str(d.seq_max), "agora: %d" % d.seq],
		["HORAS PERDIDAS", str(d.horas), "defesas no instante exato"], ["TORRE", "Andar %d" % q.medida("torre"), "Rank " + Torre.rank(q.medida("torre"))[1]]]
	for i in l.size():
		var c := Rect2(514 + i % 4 * 256, 160 + i / 4 * 124, 246, 114)
		var p := MenuPecas.painel(palco, c, m.CYAN, 0.9, false)
		m.lbl(p, l[i][0], 18, Vector2(0, 8), m.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 246, true)
		m.lbl(p, l[i][1], 38 if l[i][1].length() < 9 else 30, Vector2(0, 28 if l[i][1].length() < 9 else 34), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 246, true)
		m.lbl(p, l[i][2], 18, Vector2(0, 82), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 246)
	MenuPecas.secao(palco, m, "VITÓRIAS POR LUTADOR", Rect2(514, 412, 1014, 30), MenuPecas.TEXTO)
	for i in Roster.LIST.size():
		var x: Dictionary = Roster.LIST[i]
		var t := q.lutador(x.id)
		var p := MenuPecas.painel(palco, Rect2(514 + i % 4 * 256, 452 + i / 4 * 92, 246, 84), x.color if t.v > 0 else Color(0.4, 0.5, 0.62), 0.9, false)
		var o := _boss_oculta(i)
		var f: TextureRect = m._face(p, x.id, Vector2(12, 10), 64.0, false)
		f.modulate = Color(0.02, 0.02, 0.07) if o else Color.WHITE if t.l > 0 else Color(0.45, 0.5, 0.6)
		m.lbl(p, "???" if o else x.name, 19, Vector2(86, 8), x.color.lerp(Color.WHITE, 0.4) if t.l > 0 else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, str(t.v), 30, Vector2(86, 34), Color.WHITE if t.v > 0 else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, "em %s" % _n(t.l, "luta", "lutas"), 18, Vector2(132, 46), MenuPecas.FRACO)


func _n(n: int, um: String, varios: String) -> String:
	return "%d %s" % [n, um if n == 1 else varios]


func _lut(id: String) -> Dictionary:
	for x in Roster.LIST:
		if x.id == id:
			return x
	return Roster.LIST[0]


## Desenho do lutador no maior zoom inteiro que cabe em r, com os pes embaixo. Os largos passam um pouco da moldura.
func _arte(id: String, r: Rect2, flip: bool) -> TextureRect:
	var a: TextureRect = m._art(palco, id, 1.0, flip)
	var t := a.texture.get_size()
	a.size = t * maxf(1.0, floorf(minf(r.size.x / t.x, r.size.y / t.y)))
	a.position = (r.position + Vector2((r.size.x - a.size.x) * 0.5, r.size.y - a.size.y)).round()
	return a


# ------------------------------------------------------------------ galeria

func _galeria() -> void:
	for i in 2:
		var b := MenuPecas.botao(palco, m, ["LUTADORES", "ARENAS"][i], Rect2(596 + i * 210, 140, 198, 34), 22, true)
		b.escolhido = foco == 0 and int(arenas) == i
		if int(arenas) == i and foco != 0:
			b.apagado = m.CYAN
		b.clicou.connect(_troca_lista.bind(i == 1))
	var n := _faixa()
	var passo := 1460.0 / n
	for i in n:
		var on := i == (arena if arenas else quem)
		var cx := Rect2(70 + i * passo, 184, passo - 8, 72)
		var cor: Color = m.CYAN if arenas else Roster.LIST[i].color
		if on:
			MenuPecas.retangulo(palco, cx.grow(4), Color.WHITE if foco == 1 else Color(1, 1, 1, 0.45))
		MenuPecas.retangulo(palco, cx, cor.darkened(0.6 if on else 0.82))
		var f: TextureRect
		if arenas:
			f = _pintura(palco, i, cx)
		else:
			f = m._face(palco, Roster.LIST[i].id, cx.position + Vector2(cx.size.x * 0.5 - 36, 0), 72.0, false)
			if _boss_oculta(i):
				f.modulate = Color(0.02, 0.02, 0.07)
		if not on and not _boss_oculta(i):
			f.modulate = Color(0.6, 0.62, 0.7)
		_toque(cx, _escolhe.bind(i))
	if arenas:
		_arena()
	else:
		_dossie()


func _faixa() -> int:
	return Roster.STAGES.size() if arenas else Roster.LIST.size()


func _pintura(pai: Control, i: int, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/stages/%s.png" % Roster.STAGES[i].id)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.clip_contents = true
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	return t


func _dossie() -> void:
	var x: Dictionary = Roster.LIST[quem]
	var cor: Color = x.color
	var claro := cor.lerp(Color.WHITE, 0.4)
	var oculta := _boss_oculta(quem)
	MenuPecas.painel(palco, Rect2(40, 272, 430, 548), cor, 0.8, false)
	var a := _arte(x.id, Rect2(10, 280, 490, 530), false)
	MenuPecas.painel(palco, Rect2(486, 272, 1044, 548), cor, 0.92)
	if oculta:
		a.modulate = Color(0.02, 0.02, 0.07)
		m.lbl(palco, "???", 40, Vector2(514, 284), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(palco, "[ SISTEMA ]  Acesso negado. Termine a história com qualquer lutador para abrir esta ficha.", 26, Vector2(514, 350), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 980)
		return
	var nome: Label = m.lbl(palco, x.name, 38, Vector2(514, 280), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	if m.historia.vistos.has(x.id):  # viu o final verdadeiro
		m.lbl(palco, "• HORA PERDIDA", 18, Vector2(532 + nome.get_minimum_size().x, 298), OURO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, x.title, 24, Vector2(1000, 282), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 502)
	m.lbl(palco, x.rank, 18, Vector2(1000, 312), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_RIGHT, 502, true)
	MenuPecas.retangulo(palco, Rect2(514, 342, 988, 2), Color(cor, 0.45))
	m.lbl(palco, x.desc, 21, Vector2(514, 350), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 988)
	for i in 3:
		var k: String = ["special", "special2", "ult"][i]
		m.lbl(palco, x[k], 20, Vector2(514, 408 + i * 43), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(palco, x[k + "_desc"], 18, Vector2(764, 409 + i * 43), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 738)
	var leu: bool = x.id in m.conq.d.finais
	MenuPecas.secao(palco, m, "HISTÓRIA FINAL" if leu else "POR QUE SOBE ATÉ O SINO", Rect2(514, 540, 988, 30), claro)
	m.lbl(palco, Roster.ENDING[x.id] if leu else Roster.MOTIVE[x.id], 20, Vector2(514, 572), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 988)
	if not leu:
		m.lbl(palco, "[ FINAL BLOQUEADO ]  Termine a história com %s para ler." % x.name, 20, Vector2(514, 632), OURO)
	m.lbl(palco, "VOZ", 22, Vector2(514, 664), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	legenda = m.lbl(palco, "", 20, Vector2(590, 666), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 912)
	for i in FALAS.size():
		_bt(i, FALAS[i][0], Rect2(518 + i % 6 * 165, 716 + i / 6 * 46, 158, 40), 20)


func _arena() -> void:
	var s: Dictionary = Roster.STAGES[arena]
	var n: int = m.conq.d.arenas.get(s.id, 0)
	MenuPecas.painel(palco, Rect2(70, 272, 1460, 548), m.CYAN, 0.92)
	_pintura(palco, arena, Rect2(90, 292, 990, 420))
	m.lbl(palco, s.name, 36, Vector2(1104, 290), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 404, true)
	m.lbl(palco, s.desc, 24, Vector2(1104, 390), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 404)
	var dono := Roster.HOME.find(arena)
	if dono >= 0:
		var o := _boss_oculta(dono)
		var f: TextureRect = m._face(palco, Roster.LIST[dono].id, Vector2(1104, 540), 80.0, false)
		if o:
			f.modulate = Color(0.02, 0.02, 0.07)
		m.lbl(palco, "Casa de", 20, Vector2(1198, 548), MenuPecas.FRACO)
		m.lbl(palco, "???" if o else Roster.LIST[dono].name, 26, Vector2(1198, 574), Roster.LIST[dono].color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "Você lutou aqui %s." % _n(n, "vez", "vezes") if n > 0 else "Você ainda não lutou aqui.", 22, Vector2(1104, 660), MenuPecas.TEXTO)
	_bt(0, "Parar a música" if tocando else "Ouvir a música", Rect2(94, 742, 420, 54), 28)


func _bt(i: int, texto: String, r: Rect2, tam: int) -> void:
	var b := MenuPecas.botao(palco, m, texto, r, tam, true)
	b.escolhido = foco == 2 and i == botao
	b.apontou.connect(_foca.bind(i))
	b.clicou.connect(func() -> void:
		_foca(i)
		_aperta.call_deferred())
	bts.append(b)


## So muda o realce: redesenhar tudo apagaria a legenda da fala.
func _foca(i: int) -> void:
	var antes := foco
	foco = 2
	if botao != i:
		vez = 0
	botao = i
	if antes != 2:
		desenha.call_deferred()
	else:
		for k in bts.size():
			bts[k].escolhido = k == i


func _troca_lista(a: bool) -> void:
	foco = 0
	if a != arenas:
		arenas = a
		botao = 0
		m.vozes.cala()
		_musica(false)
	m.sfx("menu_move", -6.0)
	desenha.call_deferred()


func _escolhe(i: int) -> void:
	if m.tela != self:
		return
	foco = 1
	vez = 0
	m.vozes.cala()
	_musica(false)
	if arenas:
		arena = i
	else:
		quem = i
	m.sfx("menu_move", -6.0)
	desenha()


func _aperta() -> void:
	if m.tela != self or bts.is_empty():
		return
	if arenas:
		_musica(not tocando)
		desenha()
		return
	var x: Dictionary = Roster.LIST[quem]
	var l: Array = FALAS[botao][1]
	var n: String = l[vez % l.size()]
	vez += 1
	m.vozes.fala([[x.id, n]])
	# as falas longas tem texto; das outras, o nome do golpe ou o proprio botao
	var t: String = {"prov": Roster.TAUNT[x.id], "resp": Roster.REPLY[x.id], "vit": Roster.VITORIA[x.id]}.get(n, "")
	legenda.text = "“%s”" % t if t != "" else "%s %d de %d" % [FALAS[botao][0], (vez - 1) % l.size() + 1, l.size()] if l.size() > 1 else x[{"sp1": "special", "sp2": "special2", "ult": "ult"}[n]] if n in ["sp1", "sp2", "ult"] else FALAS[botao][0]


# ------------------------------------------------------------------ entrada

func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	if n.back:
		m.sfx("menu_ok")
		sai()
		return
	if n.aba != 0:
		_vai_aba(posmod(aba + n.aba, ABAS.size()))
		return
	var r := roda
	roda = 0
	if aba == 2:
		_nav_galeria(n)
	elif aba == 3:
		mem.nav(n)
	elif aba == 0 and n.dir.y + r != 0:
		var t := clampi(topo + signi(n.dir.y + r), 0, _fileiras() - VISTAS)
		if t != topo:
			topo = t
			m.sfx("menu_move", -6.0)
			desenha()
	elif n.dir.x != 0:
		_vai_aba(posmod(aba + n.dir.x, ABAS.size()))


func _nav_galeria(n: Dictionary) -> void:
	var dx: int = n.dir.x
	var dy: int = n.dir.y
	if n.ok:
		if foco == 2:
			_aperta()
		elif foco == 0:
			_troca_lista(not arenas)
		elif not bts.is_empty():
			_foca(0)
			m.sfx("menu_ok")
	elif dy != 0:
		if foco == 2 and not arenas and botao + dy * 6 >= 0 and botao + dy * 6 < bts.size():
			_foca(botao + dy * 6)
		else:
			var f := clampi(foco + dy, 0, 1 if bts.is_empty() else 2)
			if f == foco:
				return
			if f == 2:
				botao = mini(botao, 5)
			foco = f
			desenha()
		m.sfx("menu_move", -6.0)
	elif dx != 0:
		match foco:
			0: _troca_lista(not arenas)
			1: _escolhe(posmod((arena if arenas else quem) + dx, _faixa()))
			2:
				if not arenas:
					_foca(posmod(botao + dx, bts.size()))
					m.sfx("menu_move", -6.0)
