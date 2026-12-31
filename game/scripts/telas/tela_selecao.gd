class_name TelaSelecao
extends Tela
## Selecao de lutador: arte grande dos dois lados, retratos no meio e os golpes embaixo de cada um.

const X := [40.0, 1080.0]   # paineis de baixo
const W := 480.0
var fundo: MenuPecas.Fundo
var lados: Array = [null, null]
var cartas: Array = []
var marcas: Array = []
var grade: Control
var dica: Control
var palco: Control
var bio: Label              # quem e o lutador apontado
var cur := [0, 0]           # lugar na grade; o ultimo e o sorteio
var n := 0
var cols := 4
var desl := [0.0, 0.0]
var clique := -1
var veste := []             # [lado, cor] clicada


func abrir() -> void:
	n = m.n_play()
	cols = 4 if n + 1 <= 16 else 6
	cur = m.sel.duplicate()
	fundo = MenuPecas.fundo(raiz, _arena(0), _d(0).color, false, 0.42)
	MenuPecas.rodape(raiz, m.CYAN)
	palco = MenuPecas.palco(raiz)
	for p in 2:
		lados[p] = Control.new()
		lados[p].mouse_filter = Control.MOUSE_FILTER_IGNORE
		palco.add_child(lados[p])
	m.lbl(palco, "ESCOLHA SEU LUTADOR", 42, Vector2(0, 16), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	_grade()
	for p in 2:
		_lado(p)
	_marca()
	m.casa.mostra_placar(palco, Vector2(620, 640))


func _d(p: int) -> Dictionary:
	return Roster.LIST[m.sel[p]]


func _arena(p: int) -> String:
	return Roster.STAGES[Roster.HOME[m.sel[p]]].id


## So um lutador para escolher (historia, desafios e Torre)?
func _um() -> bool:
	return m.game_mode in [Modo.HISTORIA, Modo.DESAFIOS, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.CONTRATO, Modo.SOMBRA]


## De quem e o cursor do comando geral agora.
func _quem() -> int:
	return 1 if m.game_mode in [Modo.CPU, Modo.TREINO] and m.sel_locked[0] else 0


func _grade() -> void:
	var tam := 112.0 if cols == 4 else 80.0
	var gap := tam + 8.0
	var total := n + 1
	var linhas := ceili(total / float(cols))
	var y0 := 86.0 if cols == 4 else 150.0
	for i in total:
		var na_fila := mini(cols, total - i / cols * cols)
		var c := Carta.new()
		c.position = Vector2(804 - na_fila * gap * 0.5 + i % cols * gap, y0 + i / cols * gap)
		c.size = Vector2(tam, tam)
		c.fonte = m.font_bold
		if i < n:
			c.cor = Roster.LIST[i].color
			c.tex = SpriteBody.portrait(Roster.LIST[i].id)
			if m.game_mode == Modo.DESAFIOS:
				var f: int = m.trials_done.get(Roster.LIST[i].id, []).size()
				c.nota = "%d/%d" % [f, Desafios.TOTAL] if f > 0 else ""
			elif m.game_mode == Modo.SOMBRA:
				c.nota = "" if m.sombra.pronta(Roster.LIST[i].id) else "%d/%d" % [Sombra.MINIMO - m.sombra.faltam(Roster.LIST[i].id), Sombra.MINIMO]
			elif m.game_mode == Modo.TORRE:
				var r: int = m.torre_rec.get(Roster.LIST[i].id, 0)
				c.nota = Torre.rank(r)[1] if r > 0 else ""
			if m.torneio:
				var tt := Torneio.titulos(m, Roster.LIST[i].id)
				c.nota = "★ %d" % tt if tt > 0 else ""
		palco.add_child(c)
		c.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO:
				_vai(_quem(), i)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				clique = i)
		cartas.append(c)


func _marca() -> void:
	for i in cartas.size():
		var q := []
		if cur[0] == i:
			q.append("P1")
		if cur[1] == i and not _um() and (m.game_mode == Modo.DOIS or m.sel_locked[0]):
			q.append("P2" if m.game_mode == Modo.DOIS else "RIVAL")
		cartas[i].quem = q
		cartas[i].pronto = cur[0] == i and m.sel_locked[0]
		cartas[i].queue_redraw()
	if bio:
		palco.remove_child(bio)
		bio.queue_free()
		bio = null
	if m.game_mode != Modo.DOIS and cur[_quem()] < n:
		bio = m.lbl(palco, _d(_quem()).desc, 22, Vector2(548, 606), Color(0.86, 0.91, 0.98), HORIZONTAL_ALIGNMENT_CENTER, 504)
	if dica:
		palco.remove_child(dica)
		dica.queue_free()
	var l := [["dir", "escolhe"], ["ok", "confirma"], ["aba", "cor da roupa"], ["back", "volta"]]
	if m.game_mode == Modo.DOIS:
		l[0][1] = "cada jogador escolhe o seu"
	elif _quem() == 1:
		l[0][1] = "agora escolha o rival" if m.game_mode == Modo.CPU else "agora escolha o boneco"
	dica = m.ctl.dicas(palco, l, 838)


## Arte e ficha de um lado.
func _lado(p: int) -> void:
	var no: Control = lados[p]
	for c in no.get_children():
		c.queue_free()
	if p == 1 and _um():
		_missao(no)
		return
	desl[p] = 70.0
	var sorte: bool = cur[p] == n
	var d := _d(p)
	var cor: Color = Color(0.7, 0.8, 0.95) if sorte else d.color
	var cx: float = X[p] + W * 0.5
	if not sorte:
		var a: TextureRect = m._art(no, d.id, m.zoom_ate(d.id, 480.0), p == 1, m.cor[p])
		a.position = Vector2(roundf(cx - a.size.x * 0.5), 548 - a.size.y)
		if p == 1 and m.game_mode in [Modo.CPU, Modo.TREINO] and not m.sel_locked[0]:
			a.modulate = Color(0.4, 0.44, 0.56)
	else:
		m.lbl(no, "?", 300, Vector2(cx - 150, 110), cor, HORIZONTAL_ALIGNMENT_CENTER, 300, true)
	var r := Rect2(X[p], 540, W, 284)
	MenuPecas.painel(no, r, cor, 0.92, m.sel_locked[p] or p == _quem() or m.game_mode == Modo.DOIS)
	var papel: String = "JOGADOR 1" if p == 0 else {Modo.DOIS: "JOGADOR 2", Modo.TREINO: "BONECO"}.get(m.game_mode, "RIVAL")
	if m.sel_locked[p]:
		papel += "  •  PRONTO"
	var pw: float = m.font_bold.get_string_size(papel, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 28.0
	var px: float = X[p] + 16 if p == 0 else r.end.x - pw - 16
	MenuPecas.retangulo(no, Rect2(px, 511, pw, 30), cor)
	m.lbl(no, papel, 19, Vector2(px, 512), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, pw, true)
	if sorte:
		m.lbl(no, "SORTEIO", 34, r.position + Vector2(22, 10), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, "O destino escolhe por você.", 23, r.position + Vector2(22, 62), MenuPecas.TEXTO)
		return
	_amostras(no, p)
	var tam := 34
	while m.font_bold.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 256.0:
		tam -= 1
	m.lbl(no, d.name, tam, r.position + Vector2(22, 6 + (34 - tam) * 0.7), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(no, d.title, 20, r.position + Vector2(22, 52), cor.lerp(Color.WHITE, 0.4))
	for k in 3:
		var y: float = r.position.y + 14 + k * 22
		m.lbl(no, ["força", "velocidade", "alcance"][k], 15, Vector2(r.end.x - 212, y - 4), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_RIGHT, 92)
		for q in 5:
			MenuPecas.retangulo(no, Rect2(r.end.x - 112 + q * 19, y + 3, 15, 9), cor if q < d.stats[k] else Color(1, 1, 1, 0.14))
	MenuPecas.retangulo(no, Rect2(r.position + Vector2(22, 86), Vector2(W - 44, 2)), Color(cor, 0.4))
	var acoes := ["special", "special2", "ult"]
	for k in 3:
		var y: float = r.position.y + 90 + k * 63
		var ic: ControleIcone = m.ctl.icone(no, acoes[k], Vector2(0, y + 8), 30.0, p if m.game_mode == Modo.DOIS else 0)
		ic.position.x = X[p] + 46 - ic.size.x * 0.5
		m.lbl(no, d[acoes[k]], 20, Vector2(X[p] + 84, y - 2), cor.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(no, d[acoes[k] + "_desc"], 16, Vector2(X[p] + 84, y + 21), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, W - 92).add_theme_constant_override("line_spacing", -1)


## Nome da cor da roupa e um quadradinho por cor, na faixa logo acima da ficha.
func _amostras(no: Control, p: int) -> void:
	var id: String = _d(p).id
	var total := Cores.total(m, id)
	var w := total * 26.0
	var x0: float = X[p] + W - 16 - w if p == 0 else X[p] + 16
	for k in total:
		var q := Rect2(x0 + k * 26, 515, 22, 22)
		MenuPecas.retangulo(no, q.grow(3), Color.WHITE if k == m.cor[p] else Color(0, 0, 0, 0.7))
		var c := MenuPecas.retangulo(no, q, Cores.amostra(id, k))
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				veste = [p, k])
	var t := Cores.nome(id, m.cor[p])
	var tw: float = m.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 16.0
	var tx: float = x0 - tw - 8 if p == 0 else x0 + w + 6
	MenuPecas.retangulo(no, Rect2(tx, 511, tw, 30), Color(0.02, 0.03, 0.08, 0.85))
	m.lbl(no, t, 19, Vector2(tx, 512), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, tw, true)


## Lado direito dos modos de um lutador so: o que vem pela frente.
func _missao(no: Control) -> void:
	var sorte: bool = cur[0] == n
	var d := _d(0)
	var cor: Color = Color(0.7, 0.8, 0.95) if sorte else d.color
	var tit := ""
	var corpo := ""
	match m.game_mode:
		Modo.HISTORIA:
			tit = "HISTÓRIA"
			corpo = Roster.PROLOGUE + ("" if sorte else "\n\n" + Roster.MOTIVE[d.id])
		Modo.DESAFIOS:
			tit = "DESAFIOS"
			corpo = "Oito combos comuns e quatro desafios só de cada lutador."
			if not sorte:
				corpo += "\n\nConcluídos: %d de %d" % [m.trials_done.get(d.id, []).size(), Desafios.TOTAL]
		Modo.TORRE:
			tit = "A TORRE"
			corpo = "Um round por andar, e a vida não volta inteira. A cada vitória, escolha uma bênção e suba.\n\nA cada cinco andares há um guardião."
		Modo.CONTRATO:
			tit = "CONTRATO " + m.contrato.codigo()
			corpo = m.contrato.c.nome + "\n\n" + ".\n".join(Contratos.metas(m.contrato.c)) + "."
		Modo.SOMBRA:
			tit = Sombra.NOME
			corpo = "Escolha um lutador que ela já conhece." if sorte else m.sombra.ficha(d.id)
		Modo.FENDA:
			var hoje := Fenda.hoje()
			var pts := Fenda.pontos_de(m.fenda_rec, hoje)
			tit = "FENDA DO DIA"
			corpo = "Três lutas de um round. A regra e os rivais mudam todo dia e são os mesmos para todo mundo.\n\nRegra de hoje: %s.\n\n" % Fenda.REGRAS[Fenda.sorteio(hoje).regras[0]][1]
			corpo += "Seu melhor hoje: %s pontos." % Fenda.milhar(pts) if pts > 0 else "Você ainda não entrou hoje."
		Modo.TORNEIO:
			tit = "TORNEIO"
			corpo = "Quartas, semifinal e final. Os outros sete saem num sorteio, e a CPU fica mais forte a cada fase."
			if not sorte:
				var tt := Torneio.titulos(m, d.id)
				corpo += "\n\n" + ("★ %s com %s." % [Torneio.conta(tt), d.name] if tt > 0 else "%s ainda não tem títulos." % d.name)
	var r := Rect2(X[1], 150, W, 430)
	MenuPecas.painel(no, r, cor, 0.92)
	m.lbl(no, tit, 36, r.position + Vector2(26, 14), cor.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	MenuPecas.retangulo(no, Rect2(r.position + Vector2(26, 70), Vector2(W - 52, 2)), Color(cor, 0.45))
	m.lbl(no, corpo, 25, r.position + Vector2(26, 84), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, W - 52)
	if m.game_mode == Modo.TORRE and not sorte:
		var rec: int = m.torre_rec.get(d.id, 0)
		var rk := Torre.rank(rec)
		m.lbl(no, "Recorde: andar %d   •   Rank %s" % [rec, rk[1]] if rec > 0 else "Sem recorde com este lutador.", 25, Vector2(r.position.x + 26, 524), rk[2] if rec > 0 else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, W - 52, true)


func _anda(i: int, d: Vector2i) -> int:
	var total := n + 1
	if d.x != 0:
		return posmod(i + d.x, total)
	var linhas := ceili(total / float(cols))
	return mini(posmod(i / cols + d.y, linhas) * cols + i % cols, total - 1)


func _vai(p: int, i: int) -> void:
	if i == cur[p] or m.sel_locked[p]:
		return
	cur[p] = i
	if i < n:
		m.sel[p] = i
		m.cor[p] = m.cor_de(p)
		if p == 0 or m.game_mode != Modo.DOIS:
			fundo.troca(_arena(p), _d(p).color)
	m.sfx("menu_move", -6.0)
	_lado(p)
	if p == 0 and _um():
		_lado(1)
	_marca()
	_separa()


func _trava(p: int) -> void:
	if m.game_mode == Modo.SOMBRA and (cur[p] == n or not m.sombra.pronta(_d(p).id)):  # sem lutas bastantes, a ficha ao lado diz quantas faltam
		m.sfx("menu_move", -6.0, 0.0, 0.6)
		return
	if cur[p] == n:  # sorteia agora, e a carta mostra quem saiu
		cur[p] = randi() % n
		m.sel[p] = cur[p]
		m.cor[p] = m.cor_de(p)
		if p == 0 or m.game_mode != Modo.DOIS:
			fundo.troca(_arena(p), _d(p).color)
	m.sel_locked[p] = true
	_separa()
	m.sfx("menu_ok")
	m.vozes.fala([[_d(p).id, "escolha"]])
	if m.sel_locked[0] and m.sel_locked[1]:
		m.selecao_ok()
		return
	for q in 2:
		_lado(q)
	_marca()


## Troca a cor da roupa. Dois iguais nunca ficam com a mesma.
func _veste(p: int, passo: int) -> void:
	if cur[p] == n or m.sel_locked[p]:
		return
	var total := Cores.total(m, _d(p).id)
	m.cor[p] = posmod(m.cor[p] + passo, total)
	if p == 1 and m.sel[0] == m.sel[1] and m.cor[1] == m.cor[0]:
		m.cor[1] = posmod(m.cor[1] + passo, total)
	if p == 0:
		m.cor_pref[_d(0).id] = m.cor[0]
	m.sfx("menu_move", -6.0)
	_lado(p)
	desl[p] = 0.0
	if p == 0 and m.game_mode == Modo.DOIS:
		_separa()


## O lado 2 muda de roupa se ficou igual ao lado 1.
func _separa() -> void:
	if not _um() and cur[1] < n and m.sel[0] == m.sel[1] and m.cor[0] == m.cor[1]:
		m.cor[1] = (m.cor[0] + 1) % Cores.TOTAL
		_lado(1)
		desl[1] = 0.0


func tick(delta: float) -> void:
	for p in 2:  # a arte entra deslizando
		if desl[p] > 0.0:
			desl[p] = 0.0 if desl[p] < 1.0 else lerpf(desl[p], 0.0, minf(1.0, MenuPecas.dt(delta) * 18.0))
			for c in lados[p].get_children():
				if c is TextureRect and not c.is_queued_for_deletion():
					if not c.has_meta("x"):
						c.set_meta("x", c.position.x)
					c.position.x = roundf(c.get_meta("x") + desl[p] * (-1.0 if p == 0 else 1.0))
	var n1: Dictionary = m.ctl.nav(0 if m.game_mode == Modo.DOIS else -1)
	var n2: Dictionary = m.ctl.nav(1)
	if n1.back or n2.back:
		if m.sel_locked[0] or m.sel_locked[1] and not _um():
			m.sel_locked = [false, _um()]
			m.sfx("menu_move", -6.0)
			for q in 2:
				_lado(q)
			_marca()
		elif m.contrato:
			m.contrato.abre_lista()
		elif m.game_mode in [Modo.DESAFIOS, Modo.SOMBRA]:
			m.escolhe_modo(Modo.DESAFIOS)
		else:
			m.go_mode()
		return
	var p := _quem()
	if not veste.is_empty():
		_veste(veste[0], veste[1] - m.cor[veste[0]])
		veste = []
	if clique >= 0:
		var c := clique
		clique = -1
		if not m.sel_locked[p]:
			_vai(p, c)
			_trava(p)
			return
	if not m.sel_locked[p] and n1.aba != 0:
		_veste(p, n1.aba)
	if m.game_mode == Modo.DOIS and not m.sel_locked[1] and n2.aba != 0:
		_veste(1, n2.aba)
	if not m.sel_locked[p]:
		if n1.dir != Vector2i.ZERO:
			_vai(p, _anda(cur[p], n1.dir))
		elif n1.ok:
			_trava(p)
			if m.tela != self:
				return
	if m.game_mode == Modo.DOIS and not m.sel_locked[1]:
		if n2.dir != Vector2i.ZERO:
			_vai(1, _anda(cur[1], n2.dir))
		elif n2.ok:
			_trava(1)


## Retrato da grade.
class Carta extends Control:
	var tex: Texture2D
	var cor := Color(0.7, 0.8, 0.95)
	var fonte: Font
	var nota := ""
	var quem: Array = []
	var pronto := false

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var on := not quem.is_empty()
		draw_rect(r, Color(cor.r * 0.22, cor.g * 0.22, cor.b * 0.26, 0.95) if on else Color(0.03, 0.05, 0.1, 0.9))
		if tex:
			draw_texture_rect(tex, r.grow(-5), false, Color.WHITE if on else Color(0.72, 0.75, 0.82))
		else:
			draw_string(fonte, Vector2(0, size.y * 0.5 + size.y * 0.24), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(size.y * 0.66), cor)
		draw_rect(r.grow(-1), cor if on else Color(cor, 0.38), false, 5.0 if on else 2.0)
		if pronto:
			draw_rect(r.grow(3), Color.WHITE, false, 2.0)
		if nota != "":
			draw_string_outline(fonte, Vector2(0, size.y - 8), nota, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 9, 20, 7, Color.BLACK)
			draw_string(fonte, Vector2(0, size.y - 8), nota, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 9, 20, Color(1.0, 0.88, 0.45))
		for i in quem.size():
			var t: String = quem[i]
			var w := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 12.0
			var o := Vector2(5 if i == 0 else size.x - w - 5, 5)
			draw_rect(Rect2(o, Vector2(w, 23)), Color(0.35, 0.85, 1.0) if t == "P1" else Color(1.0, 0.42, 0.42))
			draw_string(fonte, o + Vector2(6, 18), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.02, 0.03, 0.08))
