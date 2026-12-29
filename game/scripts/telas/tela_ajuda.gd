class_name TelaAjuda
extends Tela
## Como jogar: controle, teclado, golpes e dicas, sempre com os botoes atuais.

const ABAS := ["CONTROLE", "TECLADO", "GOLPES", "DICAS"]
const GOLPES := [
	["light", "Golpe fraco", "Rápido. Aperte até 3 vezes seguidas."],
	["heavy", "Golpe forte", "No fim do combo, joga o rival para cima."],
	["fwd", "Golpe longo", "Frente + forte. Alcança de longe."],
	["low", "Rasteira", "Baixo + forte. Derruba."],
	["tras", "Golpe de assinatura", "Trás + forte. Cada lutador tem o seu."],
	["special", "Habilidade", "1 barra de mana."],
	["special2", "Segunda habilidade", "1 barra. Também sai com defesa + habilidade."],
	["ex1", "Habilidade reforçada", "Habilidade + forte, juntos. 2 barras."],
	["ex2", "Segunda reforçada", "Segunda habilidade + forte, juntos. 2 barras."],
	["ult", "Suprema", "4 barras, a mana cheia."],
	["throw", "Agarrar", "Passa pela defesa. Também sai com defesa + fraco."],
	["throw", "Ruptura", "Apanhando: sai do combo por 2 barras."],
	["dash", "Avanço e recuo", "Dois toques para a frente ou para trás."],
	["desperta", "Despertar", "Com pouca vida, uma vez por luta: defesa + suprema."],
	["air", "Combo no ar", "Depois do forte: pule e bata fraco, fraco, forte."],
]
const DICAS := [
	["COMBO", "light", "Fraco até 3 vezes e forte: o rival voa. Habilidade e suprema emendam no combo."],
	["HORA PERDIDA", "down", "Defenda no instante exato do golpe. O rival congela e você ganha mana."],
	["DEFESA QUEBRADA", "down", "Defender sem parar gasta a defesa. Se ela acabar, você fica aberto por um segundo."],
	["COMBO NO AR", "up", "Depois do forte, pule e bata fraco, fraco, forte. O último joga na parede."],
	["RUPTURA", "throw", "Apanhando, aperte agarrar para sair do combo. Custa 2 barras."],
	["DESPERTAR", "desperta", "Com menos de 35% da vida, uma vez por luta: 10 segundos mais forte e mais rápido."],
	["CONTRAGOLPE", "heavy", "Acerte o rival no meio do golpe dele: 25% a mais de dano."],
	["LEVANTAR", "down", "Caiu? Defenda para levantar na hora, ou segure um lado para sair rolando."],
	["AGARRÃO", "throw", "Passa pela defesa. Para escapar, agarre de volta na hora."],
	["AVANÇO E RECUO", "dash", "O recuo desvia no começo. O avanço emenda em ataque. Na Equipe, baixo + avanço pede ajuda."],
	["ALCANCE", "fwd", "O golpe só vale quando a arma encosta no corpo. Quem pisca está protegido."],
	["MANA", "ult", "Bater, apanhar e defender enchem as barras. A Hora Perdida é o que mais dá."],
]

var aba := -1
var palco: Control


func abrir() -> void:
	if aba < 0:
		aba = 0 if m.ctl.usando_controle else 1
	if not m.ctl.mudou_aparelho.is_connected(desenha):
		m.ctl.mudou_aparelho.connect(desenha)
	desenha()


func fechar() -> void:
	if m.ctl.mudou_aparelho.is_connected(desenha):
		m.ctl.mudou_aparelho.disconnect(desenha)


## Quem esta lendo: da pausa, quem pausou.
func _quem() -> int:
	return m.pausa_quem if m.paused else 0


func desenha() -> void:
	limpa()
	m.shade_in(raiz, 0.86)
	palco = Control.new()
	palco.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	palco.position -= Vector2(800, 450)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(palco)
	m.lbl(palco, "COMO JOGAR", 48, Vector2(0, 22), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	TelaControles.abas(m, palco, ABAS, aba, 106)
	match aba:
		0: _controle()
		1: _teclado()
		2: _golpes()
		3: _dicas()
	m.ctl.dicas(palco, [["aba", "outra página"], ["back", "volta"]], 842)


func _controle() -> void:
	var c: Controle = m.ctl
	var d := ControleDesenho.new()
	d.ctl = c
	d.jogador = _quem() if c.dupla() else 0
	var f := c.aparelho_de(_quem())
	d.fam = f if f != "teclado" else c.icones if c.icones != "auto" else "xbox"
	for k in c.apertado:
		if f == "teclado" and k != Controle.TECLADO:
			d.fam = c.familia(k)
	d.scale = Vector2(1.28, 1.28)
	d.position = Vector2(800, 470)
	palco.add_child(d)
	m.lbl(palco, "Defender + fraco agarra.   Defender + forte dá rasteira.   Defender + habilidade usa a segunda.   Troque qualquer botão em Configurações, Controles.", 19, Vector2(100, 786), Color(0.78, 0.87, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 1400)


func _teclado() -> void:
	var t := ControleTeclado.new()
	t.ctl = m.ctl
	t.position = Vector2(137, 260)
	palco.add_child(t)
	m.lbl(palco, "JOGADOR 1", 24, Vector2(137, 190), ControleTeclado.CORES[0], HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "JOGADOR 2", 24, Vector2(337, 190), ControleTeclado.CORES[1], HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(palco, "Sozinho, você pode usar as duas partes do teclado. Em dois jogadores com um controle só, quem está no controle é o P1 e o teclado inteiro fica com o P2.\nESC pausa a luta.", 21, Vector2(200, 640), Color(0.85, 0.92, 0.98), HORIZONTAL_ALIGNMENT_CENTER, 1200)


func _cartao(pos: Vector2, tam: Vector2) -> Panel:
	var p := Panel.new()
	var s: StyleBoxFlat = m.sys_style(Color(0.35, 0.6, 0.8), 0.92)
	s.shadow_size = 5
	s.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", s)
	p.position = pos
	p.size = tam
	palco.add_child(p)
	return p


func _golpes() -> void:
	var dados := {}
	if m.paused and m.fighters.size() > _quem():
		dados = m.fighters[_quem()].data
	for i in GOLPES.size():
		var g: Array = GOLPES[i]
		var p := _cartao(Vector2(80 + i % 2 * 730, 166 + i / 2 * 83), Vector2(710, 77))
		var ic: ControleIcone = m.ctl.icone(p, g[0], Vector2(0, 18), 40.0, _quem())
		ic.position.x = 110 - ic.size.x * 0.5
		var nome: String = g[1]
		if g[0] in ["special", "special2", "ult"] and dados.has(g[0]):
			nome += ":  " + str(dados[g[0]])
		var texto: String = g[2]
		if g[0] == "tras" and not dados.is_empty():
			nome = "Assinatura:  " + Assinatura.nome(dados.id)
			texto = Assinatura.DADOS[dados.id].frase
		if g[0] in ["ex1", "ex2"] and not dados.is_empty():  # na pausa: a do lutador, com o que ela faz
			var k := int(g[0] == "ex2")
			nome = "Reforçada:  %s+" % dados[["special", "special2"][k]]
			texto = Reforco.TEXTOS[dados.id][k]
		m.lbl(p, nome, 23, Vector2(222, 4), m.CYAN, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, texto, 20, Vector2(222, 38), Color(0.92, 0.95, 1.0))


func _dicas() -> void:
	for i in DICAS.size():
		var d: Array = DICAS[i]
		var p := _cartao(Vector2(80 + i % 2 * 730, 170 + i / 2 * 108), Vector2(710, 101))
		var ic: ControleIcone = m.ctl.icone(p, d[1], Vector2(0, 31), 40.0, _quem())
		ic.position.x = 95 - ic.size.x * 0.5
		m.lbl(p, d[0], 23, Vector2(192, 4), m.CYAN, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		var l: Label = m.lbl(p, d[2], 21, Vector2(192, 36), Color(0.92, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 500)
		l.size.x = 500  # so vale depois de ligar a quebra de linha


func tick(_delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	var d: int = n.aba if n.aba != 0 else n.dir.x
	if n.back or n.ok:
		m.sfx("menu_ok")
		sai()
	elif d != 0:
		aba = posmod(aba + d, ABAS.size())
		m.sfx("menu_move", -6.0)
		desenha()
