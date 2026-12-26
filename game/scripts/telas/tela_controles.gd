class_name TelaControles
extends Tela
## Remapear botoes (por jogador, controle e teclado) e ajustar o controle.

const ABAS := ["CONTROLE P1", "CONTROLE P2", "TECLADO P1", "TECLADO P2", "AJUSTES"]
const TEMPO := 6.0
const L := 50.0
const OPCOES := [
	["tipo", "Tipo de controle", "Xbox ou PlayStation. Serve também para ensinar os botões de um controle genérico."],
	["ctl_zona", "Zona morta do analógico", "Aumente se o personagem anda sozinho."],
	["ctl_vibra", "Vibração", "0% desliga. Mexa ou confirme para sentir."],
	["ctl_pulo", "Pular com o analógico", "Desligado, só o direcional para cima e o botão de pulo pulam."],
	["ctl_icones", "Ícones dos botões", "Automático segue o tipo escolhido acima, ou a marca do controle."],
	["ctl_dupla", "Dois jogadores", "Com dois controles, o segundo que apertar algo entra como P2."],
	["restaura", "Restaurar tudo", "Volta botões, teclas e ajustes ao padrão."],
]
const ICONES := {"auto": "Automático", "xbox": "Xbox", "ps": "PlayStation", "nintendo": "Nintendo", "generico": "Genérico"}
const DUPLA := ["Um controle: P1", "Um controle: P2", "Os dois no teclado"]

static var aba := 0
var idx := 0
var palco: Control
var aviso := ""
var bom := true
var espera := 0.0        # captura em andamento
var conta: Label
var vivo: StickVivo
var ligados: Label


func abrir() -> void:
	if not m.ctl.mudou_aparelho.is_connected(desenha):
		m.ctl.mudou_aparelho.connect(desenha)
		if aba < 4:
			aba = 0 if m.ctl.usando_controle else 2
	desenha()


func fechar() -> void:
	m.ctl.solta_captura()
	if m.ctl.mudou_aparelho.is_connected(desenha):
		m.ctl.mudou_aparelho.disconnect(desenha)


func _tipo() -> String:
	return "botao" if aba < 2 else "tecla"


func _acoes() -> Array:
	return Controle.ACOES.slice(2) if aba < 2 else Controle.ACOES


func _linhas() -> int:
	return OPCOES.size() if aba == 4 else _acoes().size() + 1


var rato_fila: Array = []

func desenha() -> void:
	limpa()
	conta = null
	vivo = null
	ligados = null
	m.shade_in(raiz, 0.86)
	palco = Control.new()
	palco.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	palco.position -= Vector2(800, 450)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(palco)
	m.lbl(palco, "CONTROLES", 48, Vector2(0, 22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	abas(m, palco, ABAS, aba, 106)
	for i in ABAS.size():
		var c := Control.new()
		c.position = Vector2(800.0 - ABAS.size() * 106.0 + i * 212.0 + 5, 106)
		c.size = Vector2(202, 40)
		c.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				rato_fila.append(["aba", i]))
		palco.add_child(c)
	if aba == 4:
		_ajustes()
	else:
		_mapa()
	if aviso != "":
		m.lbl(palco, aviso, 22, Vector2(780, 762), Color(0.55, 1.0, 0.75) if bom else Color(1.0, 0.72, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 760)
	var d := [["dir", "escolhe"], ["ok", "trocar botão"], ["aba", "outra página"], ["back", "volta e salva"]]
	if aba == 4:
		d = [["dir", "escolhe e muda"], ["ok", "testa ou confirma"], ["aba", "outra página"], ["back", "volta e salva"]]
	if espera > 0.0:
		d = [["pausa", "cancela"]]
	m.ctl.dicas(palco, d, 842)


## Fileira de abas com os botoes de trocar nas pontas. Serve tambem para a ajuda.
static func abas(jogo: Node, pai: Control, nomes: Array, atual: int, y: float) -> void:
	var w := 212.0
	var x := 800.0 - nomes.size() * w * 0.5
	for i in nomes.size():
		var on := i == atual
		var p := Panel.new()
		var s: StyleBoxFlat = jogo.sys_style(jogo.CYAN if on else Color(0.35, 0.45, 0.58), 0.95)
		if on:
			s.bg_color = Color(0.05, 0.3, 0.45, 0.95)
		else:
			s.shadow_size = 0
		p.add_theme_stylebox_override("panel", s)
		p.position = Vector2(x + i * w + 5, y)
		p.size = Vector2(w - 10, 40)
		pai.add_child(p)
		jogo.lbl(p, nomes[i], 18, Vector2(0, 5), Color.WHITE if on else Color(0.68, 0.76, 0.86), HORIZONTAL_ALIGNMENT_CENTER, w - 10, true)
	for k in 2:
		var ic := ControleIcone.new()
		ic.ctl = jogo.ctl
		pai.add_child(ic)
		ic.jogador = jogo.ctl.leitor()
		ic.pecas = [jogo.ctl.pecas("aba", ic.jogador)[k]]
		ic.mudou(false)
		var tam := ControleIcone.largura(jogo.ctl, ic.pecas[0], 32.0)
		ic.position = Vector2(x - tam - 12 if k == 0 else x + nomes.size() * w + 12, y + 4)


func _linha(i: int, texto: String) -> Panel:
	var on := i == idx
	var p := Panel.new()
	var s: StyleBoxFlat = m.sys_style(m.CYAN if on else Color(0.3, 0.38, 0.5), 0.9)
	s.shadow_size = 12 if on else 0
	s.set_border_width_all(2 if on else 1)
	if on:
		s.bg_color = Color(0.04, 0.2, 0.32, 0.95)
	p.add_theme_stylebox_override("panel", s)
	p.position = Vector2(70, 172 + i * L)
	p.size = Vector2(640, L - 6)
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO and i != idx:
			rato_fila.append(["linha", i])
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			rato_fila.append(["ok", i]))
	palco.add_child(p)
	m.lbl(p, texto, 22, Vector2(18, 6), Color.WHITE if on else Color(0.82, 0.88, 0.95))
	return p


func _mapa() -> void:
	var p := aba % 2
	var acoes := _acoes()
	var fam: String = "teclado" if aba >= 2 else _fam_controle(p)
	for i in acoes.size():
		var li := _linha(i, Controle.NOMES[acoes[i]])
		if i == idx and espera > 0.0:
			conta = m.lbl(li, "", 20, Vector2(300, 8), Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 322, true)
			_conta()
			continue
		var mapa: Dictionary = m.ctl.teclas[p] if aba >= 2 else m.ctl.botoes[p]
		var ic := ControleIcone.new()
		ic.ctl = m.ctl
		li.add_child(ic)
		ic.alt = 34.0
		ic.fam = fam
		ic.pecas = []
		for c in mapa[acoes[i]]:
			ic.pecas.append(m.ctl.peca(c, fam))
		ic.mudou(false)
		ic.position = Vector2(622 - ic.size.x, 5)
	_linha(acoes.size(), "Restaurar o padrão" + ("" if aba < 2 else " (os dois jogadores)"))
	var foco: String = acoes[idx] if idx < acoes.size() else ""
	if aba < 2:
		var d := ControleDesenho.new()
		d.ctl = m.ctl
		d.fam = fam
		d.jogador = p
		d.legendas = false
		d.foco = foco
		d.scale = Vector2(1.5, 1.5)
		d.position = Vector2(1160, 440)
		palco.add_child(d)
		m.lbl(palco, ("Direcional e analógico também andam, pulam e defendem." if m.ctl.pulo_analogico else "O direcional também anda, pula e defende.") if p == 0 else "Vale para o segundo controle nas lutas de 2 jogadores.", 20, Vector2(780, 700), Color(0.75, 0.84, 0.93), HORIZONTAL_ALIGNMENT_CENTER, 760)
	else:
		var t := ControleTeclado.new()
		t.ctl = m.ctl
		t.foco = foco
		t.foco_p = p
		t.nomes = false
		t.scale = Vector2(0.6, 0.6)
		t.position = Vector2(745, 330)
		palco.add_child(t)
		m.lbl(palco, "Azul: jogador 1.  Vermelho: jogador 2.  Sozinho, você pode usar as duas partes.", 20, Vector2(780, 700), Color(0.75, 0.84, 0.93), HORIZONTAL_ALIGNMENT_CENTER, 760)


## Marca do controle mostrado: o do jogador, ou o ultimo ligado, ou Xbox.
func _fam_controle(p: int) -> String:
	var c: Controle = m.ctl
	for d in [c.vaga[p], c.ultimo, c.vaga[0]]:
		if d != Controle.TECLADO:
			return c.familia(d)
	for d in c.apertado:
		if d != Controle.TECLADO:
			return c.familia(d)
	return c.icones if c.icones != "auto" else "xbox"


func _ajustes() -> void:
	var c: Controle = m.ctl
	for i in OPCOES.size():
		var k: String = OPCOES[i][0]
		var li := _linha(i, OPCOES[i][1])
		var v := ""
		match k:
			"tipo": v = ICONES[_fam_controle(0)]
			"ctl_zona": v = "%d%%" % roundi(c.zona * 100.0)
			"ctl_vibra": v = "%d%%" % c.vibracao if c.vibracao > 0 else "desligada"
			"ctl_pulo": v = "ligado" if c.pulo_analogico else "desligado"
			"ctl_icones": v = ICONES[c.icones]
			"ctl_dupla": v = DUPLA[c.dupla_modo]
		if v != "":
			m.lbl(li, ("%s  ▶" if i == idx and k == "tipo" else "◀  %s  ▶" if i == idx else "%s") % v, 22, Vector2(300, 6), m.CYAN if i == idx else Color(0.82, 0.88, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 322)
	m.lbl(palco, OPCOES[idx][2], 21, Vector2(70, 534), Color(0.75, 0.84, 0.93), HORIZONTAL_ALIGNMENT_CENTER, 640)
	vivo = StickVivo.new()
	vivo.ctl = c
	vivo.position = Vector2(1160, 340)
	palco.add_child(vivo)
	ligados = m.lbl(palco, "", 21, Vector2(780, 560), Color(0.9, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 760)
	_ligados()


func _ligados() -> void:
	var c: Controle = m.ctl
	var t := ""
	for d in c.apertado:
		if d != Controle.TECLADO:
			var n: String = c.nomes[d] if c.nomes[d] != "" else "Controle %d" % (d + 1)
			t += "%s  (%s)%s\n" % [n, ICONES[c.familia(d)], "" if d in c.vaga else "  aperte um botão para entrar"]
	ligados.text = t + ("Mexa o analógico para testar." if t != "" else "Nenhum controle ligado. Ligue um por cabo ou Bluetooth.")


func _conta() -> void:
	conta.text = "aperte a nova tecla  %d" % ceili(espera) if _tipo() == "tecla" else "aperte o novo botão  %d" % ceili(espera)


func _troca(d: int) -> void:
	aba = posmod(aba + d, ABAS.size())
	idx = mini(idx, _linhas() - 1)
	aviso = ""
	m.sfx("menu_move", -6.0)
	desenha()


func tick(delta: float) -> void:
	if vivo:
		vivo.queue_redraw()
		_ligados()
	if espera > 0.0:
		espera -= delta / maxf(Engine.time_scale, 0.01)
		if espera <= 0.0:
			_capturou(-2)
		elif conta:
			_conta()
		return
	var n: Dictionary = m.ctl.nav()
	if not rato_fila.is_empty():
		var x: Array = rato_fila.pop_front()
		if x[0] == "aba":
			if x[1] != aba:
				_troca(x[1] - aba)
			return
		if x[1] < _linhas():
			if x[1] != idx:
				idx = x[1]
				aviso = ""
				m.sfx("menu_move", -6.0)
				desenha()
			if x[0] == "ok":
				_confirma()
		return
	if n.back:
		m.aj.salva()
		m.sfx("menu_ok")
		sai()
	elif n.aba != 0:
		_troca(n.aba)
	elif n.dir.y != 0:
		idx = posmod(idx + n.dir.y, _linhas())
		aviso = ""
		m.sfx("menu_move", -6.0)
		desenha()
	elif n.dir.x != 0:
		if aba == 4:
			_muda(n.dir.x)
		else:
			_troca(n.dir.x)
	elif n.ok:
		_confirma()


func _confirma() -> void:
	m.sfx("menu_ok")
	if aba == 4:
		if OPCOES[idx][0] == "tipo":
			var g := m
			var v := volta
			g.go_tipo(func() -> void: g.go_controls(v))
		elif OPCOES[idx][0] == "restaura":
			m.ctl.perguntados.clear()
			for k in m.ctl.PADROES:
				m.aj.muda(k, m.ctl.PADROES[k].duplicate(true) if m.ctl.PADROES[k] is Dictionary else m.ctl.PADROES[k])
			_diz("Tudo voltou ao padrão.")
		elif OPCOES[idx][0] == "ctl_vibra":
			_testa_vibra()
		else:
			_muda(1)
	elif idx == _acoes().size():
		m.ctl.restaura(_tipo(), aba % 2)
		_diz("Botões de volta ao padrão.")
	else:
		espera = TEMPO
		aviso = ""
		m.ctl.captura(_tipo(), _capturou)
		desenha()


func _testa_vibra() -> void:
	if m.ctl.ultimo != Controle.TECLADO:
		m.ctl.vib_fim.clear()
		m.ctl.vibra_em(m.ctl.ultimo, "forte")


func _muda(d: int) -> void:
	var c: Controle = m.ctl
	match OPCOES[idx][0]:
		"ctl_zona": m.aj.muda("ctl_zona", clampf(snappedf(c.zona + d * 0.05, 0.05), 0.1, 0.6))
		"ctl_vibra":
			m.aj.muda("ctl_vibra", clampi(c.vibracao + d * 10, 0, 100))
			_testa_vibra()
		"ctl_pulo": m.aj.muda("ctl_pulo", not c.pulo_analogico)
		"ctl_icones": m.aj.muda("ctl_icones", Controle.ICONES[posmod(Controle.ICONES.find(c.icones) + d, Controle.ICONES.size())])
		"ctl_dupla": m.aj.muda("ctl_dupla", posmod(c.dupla_modo + d, 3))
		_: return
	m.sfx("menu_move", -6.0)
	aviso = ""
	desenha()


func _diz(t: String, ok := true) -> void:
	aviso = t
	bom = ok
	desenha()


## c: codigo apertado, -1 cancelou, -2 acabou o tempo.
func _capturou(c: int) -> void:
	if c >= 0:
		var nao: String = m.ctl.proibido(_tipo(), c)
		if nao != "":  # continua esperando outro
			espera = TEMPO
			_diz(nao + " Escolha outro.", false)
			return
	espera = 0.0
	m.ctl.solta_captura()
	if c < 0:
		_diz("Nada mudou." if c == -1 else "O tempo acabou. Nada mudou.", false)
		return
	var acao: String = _acoes()[idx]
	var outra: String = m.ctl.remapeia(_tipo(), aba % 2, acao, c)
	m.sfx("menu_ok")
	m.aj.salva()
	_diz("%s: pronto.%s" % [Controle.NOMES[acao], " Trocou de lugar com %s." % outra if outra != "" else ""])


## Analogico ao vivo, com a zona morta e a faixa que pula.
class StickVivo extends Control:
	var ctl: Controle

	func _draw() -> void:
		var r := 150.0
		draw_circle(Vector2.ZERO, r, Color(0.05, 0.08, 0.14, 0.95), true, -1.0, true)
		if ctl.pulo_analogico:
			var a := atan(1.0 / 0.9)
			var lim := maxf(0.62, ctl.zona + 0.15) * r
			var pts := PackedVector2Array()
			for i in 17:
				pts.append(Vector2.from_angle(-PI / 2 - (PI / 2 - a + 0.05) + (PI - 2 * a + 0.1) * i / 16.0) * r)
			for i in 17:
				pts.append(Vector2.from_angle(-PI / 2 + (PI / 2 - a + 0.05) - (PI - 2 * a + 0.1) * i / 16.0) * lim)
			draw_colored_polygon(pts, Color(0.3, 0.8, 0.6, 0.3))
			ControleIcone.escreve(self, ctl, "pula", Rect2(-60, -r + 4, 120, 40), 18, Color(0.7, 1.0, 0.85), ctl.m.font)
		draw_circle(Vector2.ZERO, ctl.zona * r, Color(1.0, 0.45, 0.4, 0.25), true, -1.0, true)
		draw_circle(Vector2.ZERO, ctl.zona * r, Color(1.0, 0.5, 0.45), false, 2.0, true)
		draw_circle(Vector2.ZERO, r, Color(0.6, 0.75, 0.9), false, 2.5, true)
		var v: Vector2 = ctl.eixo.get(ctl.ultimo, Vector2.ZERO)
		if v.length() > 1.0:
			v = v.normalized()
		draw_line(Vector2.ZERO, v * r, Color(0.35, 0.85, 1.0, 0.6), 3.0, true)
		draw_circle(v * r, 12, Color(0.35, 0.85, 1.0), true, -1.0, true)
		ControleIcone.escreve(self, ctl, "zona morta em vermelho", Rect2(-150, r + 8, 300, 30), 18, Color(1.0, 0.65, 0.6), ctl.m.font)
