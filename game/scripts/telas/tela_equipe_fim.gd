class_name TelaEquipeFim
extends Tela
## Fim do confronto de equipes: quem venceu, quantos cada lutador derrubou e a revanche com as mesmas equipes.

var idx := 0
var ops := ["Revanche", "Trocar equipes", "Menu principal"]
var bts: Array = []
var clique := -1
var arte: TextureRect
var arte_x := 0.0
var t := 0.0


func abrir() -> void:
	var e: Equipe = m.equipe
	var w := e.vencedor
	var d: Dictionary = Roster.LIST[e.times[w][e.de_pe()]]
	var cor: Color = d.color
	var perdeu: bool = e.n == 1 and w == 1
	m.hud.visible = false
	m.overlay.visible = false
	m.shade_in(raiz, 0.62)
	MenuPecas.rodape(raiz, cor)
	var palco := MenuPecas.palco(raiz)
	arte = m._art(palco, d.id, m.zoom_ate(d.id, 720.0), false, e.roupas[w][e.de_pe()])
	arte_x = 300 - arte.size.x * 0.5
	arte.position = Vector2(arte_x - 90.0, 812 - arte.size.y)
	m.lbl(palco, ("DERROTA" if perdeu else "VITÓRIA") if e.n == 1 else "EQUIPE %d VENCE" % (w + 1), 78, Vector2(620, 14), Color(1.0, 0.45, 0.4) if perdeu else cor.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	var conta := "%d lutas" % e.lutas if e.lutas != 1 else "1 luta"
	if e.empates > 0:
		conta += ", %d %s" % [e.empates, "empate" if e.empates == 1 else "empates"]
	m.lbl(palco, "%s fechou o confronto   •   %s" % [d.name, conta], 28, Vector2(624, 120), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	for k in 2:
		_time(palco, e, w if k == 0 else 1 - w, 172.0 + k * 226.0, k == 0)
	for i in ops.size():
		var b := MenuPecas.botao(palco, m, ops[i], Rect2(624, 636 + i * 60, 620, 54), 31)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == 0
		bts.append(b)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "trocar equipes"]], 838)


## Uma equipe: rosto, nome e quantos cada um derrubou.
func _time(palco: Control, e: Equipe, p: int, y: float, venceu: bool) -> void:
	var tom: Color = [TelaEquipe.AZUL, TelaEquipe.VERMELHO][p]
	var pn := MenuPecas.painel(palco, Rect2(624, y, 906, 214), tom, 0.92, venceu)
	var quem := "EQUIPE DA CPU" if e.n == 1 and p == 1 else "SUA EQUIPE" if e.n == 1 else "EQUIPE DO JOGADOR %d" % (p + 1)
	m.lbl(pn, quem, 24, Vector2(24, 8), tom.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(pn, "VENCEU" if venceu else "ELIMINADA", 24, Vector2(582, 8), HudLuta.OURO if venceu else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_RIGHT, 300, true)
	for i in Equipe.TAM:
		var d: Dictionary = Roster.LIST[e.times[p][i]]
		var o := Vector2(24 + i * 290, 52)
		var caiu: bool = i < e.atual[p]
		var lutou: bool = i <= e.atual[p]
		MenuPecas.retangulo(pn, Rect2(o, Vector2(126, 126)), Color(d.color, 0.35))
		var r := m._face(pn, d.id, o + Vector2(3, 3), 120.0, false, e.roupas[p][i])
		if caiu:
			r.modulate = Color(0.42, 0.44, 0.52)
		var tam := 25
		while m.font_bold.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 142.0:
			tam -= 1
		m.lbl(pn, d.name, tam, o + Vector2(138, -2), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(pn, str(e.derrubou[p][i]), 46, o + Vector2(230, 26), HudLuta.OURO if e.derrubou[p][i] > 0 else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(pn, "derrubou", 20, o + Vector2(138, 46), MenuPecas.FRACO)
		m.lbl(pn, "caiu" if caiu else "de pé" if lutou else "nem entrou", 22, o + Vector2(138, 92), Color(1.0, 0.5, 0.45) if caiu else Color(0.55, 1.0, 0.75))


func fechar() -> void:
	m.hud.visible = true
	m.overlay.visible = true


func _vai(i: int) -> void:
	if i == idx:
		return
	bts[idx].escolhido = false
	idx = i
	bts[idx].escolhido = true
	m.sfx("menu_move", -6.0)


func tick(delta: float) -> void:
	t = minf(1.0, t + MenuPecas.dt(delta) * 3.2)
	arte.position.x = roundf(arte_x - 90.0 * pow(1.0 - t, 3.0))
	arte.modulate.a = t
	var n: Dictionary = m.ctl.nav()
	if n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, ops.size()))
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		m.sfx("menu_ok")
		match idx:
			0: m.equipe.recomeca()
			1: _troca()
			2: m.go_mode()
	elif n.back:
		m.sfx("menu_ok")
		_troca()


## Equipes novas, com o mesmo numero de jogadores.
func _troca() -> void:
	m.equipe = Equipe.new(m, m.equipe.n)
	m.go_select()
