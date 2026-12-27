class_name TelaFenda
extends Tela
## Fenda do Dia: a regra e os tres rivais antes de entrar, os pontos entre as lutas e o resultado no fim.

const AMARELO := Color(1.0, 0.85, 0.35)
var idx := 0
var ops: Array = []
var bts: Array = []
var clique := -1
var perg: MenuPecas.Pergunta
var trava := 0.0   # quem ainda esta batendo nao confirma sem querer


func abrir() -> void:
	var f: Fenda = m.fenda
	var fim := f.acabou()
	var cor: Color = f.regra[4]
	trava = 0.0 if f.placar.is_empty() else 0.6
	MenuPecas.fundo(raiz, Roster.STAGES[f.arenas[mini(f.etapa, Fenda.LUTAS - 1)]].id, cor, false, 0.34)
	MenuPecas.rodape(raiz, cor)
	var palco := MenuPecas.palco(raiz)
	m.lbl(palco, "FENDA DO DIA" if not fim else "FENDA FECHADA!" if f.fechou else "A FENDA CONTINUA ABERTA", 56, Vector2(70, 26), Color(1.0, 0.45, 0.4) if fim and not f.fechou else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, Fenda.curta(f.dia), 56, Vector2(1130, 26), cor.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_RIGHT, 400, true)
	_regras(palco, f)
	for i in Fenda.LUTAS:
		_rival(palco, f, i, Rect2(70 + i * 494, 300, 472, 300))
	_pontos(palco, f, fim)
	if fim:
		ops = ["Tentar de novo", "Trocar lutador", "Menu principal"]
	else:
		ops = ["Entrar na fenda" if f.etapa == 0 else "Enfrentar o guardião" if f.guardiao() else "Próxima luta"]
	for i in ops.size():
		var w := 440.0
		var b := MenuPecas.botao(palco, m, ops[i], Rect2(800 - w * 0.5 + (i - (ops.size() - 1) * 0.5) * (w + 40), 752, w, 58), 31, true)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == 0
		bts.append(b)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "seleção"]] if fim else [["ok", "luta"], ["back", "seleção" if f.etapa == 0 else "desiste"]], 838)


## A regra do dia e, ao lado, a que so o guardiao traz.
func _regras(palco: Control, f: Fenda) -> void:
	for k in 2:
		var g: Array = [f.regra, f.extra][k]
		var r := Rect2(70 + k * 741, 122, 719, 156)
		var p := MenuPecas.painel(palco, r, g[4], 0.94, k == 0)
		var ic := TelaTorre.BencaoIcone.new()
		ic.id = g[3]
		ic.cor = g[4]
		ic.position = Vector2(76, 78)
		p.add_child(ic)
		m.lbl(p, "REGRA DE HOJE" if k == 0 else "O GUARDIÃO TAMBÉM TRAZ", 19, Vector2(146, 10), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, g[1], 34, Vector2(146, 30), g[4].lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, g[2], 23, Vector2(146, 78), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 550)


func _rival(palco: Control, f: Fenda, i: int, r: Rect2) -> void:
	var d: Dictionary = Roster.LIST[f.rivais[i]]
	var feita := i < f.placar.size()
	var vez := i == f.etapa and not f.acabou()
	var p := MenuPecas.painel(palco, r, d.color if vez or feita else Color(0.45, 0.55, 0.68), 0.94, vez)
	m.lbl(p, "GUARDIÃO" if i == Fenda.LUTAS - 1 else "LUTA %d" % (i + 1), 21, Vector2(24, 12), Color(1.0, 0.5, 0.4) if i == Fenda.LUTAS - 1 else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var rosto := m._face(p, d.id, Vector2(24, 48), 120.0, false)
	m.lbl(p, d.name, 30, Vector2(162, 50), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(p, d.title, 22, Vector2(162, 92), d.color.lerp(Color.WHITE, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 296)
	if not feita:
		m.lbl(p, Roster.STAGES[f.arenas[i]].name, 22, Vector2(24, 188), MenuPecas.FRACO)
		m.lbl(p, "É a sua vez" if vez else "Não chegou aqui" if f.acabou() else "Espera na fenda", 26, Vector2(24, 238), AMARELO if vez else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		return
	var l: Dictionary = f.placar[i]
	rosto.modulate = Color(0.45, 0.48, 0.6) if l.venceu else Color.WHITE
	m.lbl(p, Fenda.milhar(l.vitoria + l.vida + l.tempo + l.estilo), 36, Vector2(162, 126), AMARELO if l.venceu else Color(1.0, 0.5, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var partes := [["Vitória" if l.venceu else "Dano causado", l.vitoria], ["Vida", l.vida], ["Tempo", l.tempo], ["Estilo", l.estilo]]
	for k in 4:
		var pos := Vector2(24 + k % 2 * 222, 196 + k / 2 * 44)
		m.lbl(p, partes[k][0], 22, pos, MenuPecas.FRACO)
		m.lbl(p, str(partes[k][1]), 24, pos + Vector2(100, -2), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 100, true)


func _pontos(palco: Control, f: Fenda, fim: bool) -> void:
	var r := Rect2(70, 622, 1460, 112)
	MenuPecas.painel(palco, r, Fenda.rank(f.total)[2] if fim else m.CYAN, 0.94, false)
	var cel := []
	var hoje := Fenda.pontos_de(m.fenda_rec, f.dia)
	var seq := Fenda.sequencia(m.fenda_rec, f.dia)
	if f.placar.is_empty():
		cel = [["Seu lutador", Roster.LIST[m.sel[0]].name, Color.WHITE]]
	else:
		cel = [["Pontos", Fenda.milhar(f.total), AMARELO]]
		if fim:
			cel.append(["Rank", Fenda.rank(f.total)[1], Fenda.rank(f.total)[2]])
	var novo := fim and f.total > f.melhor_antes
	cel.append(["Melhor de hoje", (Fenda.milhar(hoje) + ("  NOVO!" if novo else "")) if hoje > 0 else "ainda nenhum", AMARELO if novo else Color.WHITE])
	cel.append(["Dias seguidos", str(seq) + ("  (+1)" if f.primeira else ""), AMARELO if f.primeira else Color.WHITE])
	cel.append(["Fendas fechadas", str(m.fenda_rec.get("fechadas", 0)), Color.WHITE])
	var w: float = r.size.x / cel.size()
	for i in cel.size():
		m.lbl(palco, cel[i][0], 22, Vector2(r.position.x + i * w, r.position.y + 14), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, w)
		m.lbl(palco, cel[i][1], 36, Vector2(r.position.x + i * w, r.position.y + 46), cel[i][2], HORIZONTAL_ALIGNMENT_CENTER, w, true)


func _vai(i: int) -> void:
	if i == idx or perg:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(delta: float) -> void:
	trava -= MenuPecas.dt(delta)
	var n: Dictionary = m.ctl.nav()
	if perg:
		var r := perg.tick(n)
		clique = -1
		if r == 1:
			m.go_select()
		elif r == 0:
			perg.fecha()
			perg = null
		return
	if trava > 0.0:
		clique = -1
	elif n.dir.x != 0 and ops.size() > 1:
		_vai(posmod(idx + n.dir.x, ops.size()))
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		clique = -1
		_entra()
	elif n.back:
		if m.fenda.etapa > 0 and not m.fenda.acabou():
			perg = MenuPecas.pergunta(raiz, m, "SAIR DA FENDA?", "Os pontos desta tentativa se perdem. Você pode entrar de novo hoje.", "Sair", "Não")
		else:
			m.sfx("menu_ok")
			m.go_select()


func _entra() -> void:
	m.sfx("system")
	if not m.fenda.acabou():
		m.fenda.lutar()
	elif idx == 0:
		m.comeca_fenda()
	elif idx == 1:
		m.go_select()
	else:
		m.go_mode()
