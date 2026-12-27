class_name TelaContratoFim
extends Tela
## Fim de um contrato: cumprido ou nao, as estrelas, as metas e o que fazer agora.

var idx := 0
var ops: Array = []     # [texto, o que faz]
var bts: Array = []
var clique := -1
var trava := 0.6        # quem ainda esta batendo nao confirma sem querer


func abrir() -> void:
	var k: Contratos = m.contrato
	var ok := k.ganhou > 0
	var cor: Color = ContratosLista.RANKS[k.c.rank][2] if ok else Contratos.FALHOU
	m.hud.visible = false
	m.overlay.visible = false
	m.shade_in(raiz, 0.62)
	MenuPecas.rodape(raiz, cor)
	var palco := MenuPecas.palco(raiz)
	var h: Fighter = m.fighters[0]
	var quem: Fighter = h if ok else m.fighters[1]
	var arte: TextureRect = m._art(palco, quem.data.id, m.zoom_ate(quem.data.id, 720.0), false, quem.cor)
	arte.position = Vector2(340 - arte.size.x * 0.5, 812 - arte.size.y)
	m.lbl(palco, "CONTRATO CUMPRIDO" if ok else "CONTRATO FALHOU", 64, Vector2(690, 26), cor.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "%s   %s" % [k.codigo(), k.c.nome], 30, Vector2(694, 116), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	Estrelas.poe(palco, Vector2(690, 168), k.ganhou, 44.0)
	var obs := "NOVO RECORDE!" if k.ganhou > k.antes else "Melhor até agora: %d de 3" % k.antes if k.antes > 0 else "A guilda aceita outra tentativa"
	if k.abriu >= 0:
		obs = "RANK %s ABERTO!" % ContratosLista.RANKS[k.abriu][0]
	m.lbl(palco, obs, 30, Vector2(1040, 196), Contratos.OURO if k.ganhou > k.antes else MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	MenuPecas.painel(palco, Rect2(694, 286, 836, 244), cor, 0.92, false)
	TelaContratos.metas(palco, m, k.c, Rect2(716, 294, 792, 228), k.ganhou, 25)
	var cel := [["Vida", "%d%%" % k.medida("vida")], ["Tempo", "%d s" % k.medida("tempo")], ["Maior combo", str(k.medida("combo"))], ["Golpes levados", str(k.medida("sofridos"))]]
	for i in 4:
		m.lbl(palco, cel[i][0], 21, Vector2(694 + i * 209, 540), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, 209)
		m.lbl(palco, cel[i][1], 29, Vector2(694 + i * 209, 566), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 209, true)
	ops = [["Repetir" if ok else "Tentar de novo", k.lutar]]
	if k.proximo() >= 0:
		var prox := ["Próximo contrato: " + ContratosLista.LISTA[k.proximo()].nome, k.escolhe.bind(k.proximo())]
		if ok:
			ops.push_front(prox)
		else:
			ops.append(prox)
	ops.append(["Voltar à lista", k.abre_lista])
	for i in ops.size():
		var b := MenuPecas.botao(palco, m, ops[i][0], Rect2(694, 632 + i * 60, 760, 54), 29)
		b.apontou.connect(_vai.bind(i))
		b.clicou.connect(func() -> void: clique = i)
		b.escolhido = i == 0
		bts.append(b)
	m.ctl.dicas(palco, [["dir", "escolhe"], ["ok", "confirma"], ["back", "lista"]], 838)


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
	trava -= MenuPecas.dt(delta)
	var n: Dictionary = m.ctl.nav()
	if trava > 0.0:
		clique = -1
	elif clique >= 0 or n.ok:
		if clique >= 0:
			_vai(clique)
		m.sfx("system")
		ops[idx][1].call()
	elif n.dir.y != 0:
		_vai(posmod(idx + n.dir.y, ops.size()))
	elif n.back:
		m.sfx("menu_ok")
		m.contrato.abre_lista()
