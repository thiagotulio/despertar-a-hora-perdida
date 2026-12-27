class_name AbaMemorias
extends RefCounted
## Aba MEMÓRIAS do Registro: reler os finais da História e ouvir as músicas do jogo. Nada novo vai para o save.

const OURO := TelaRegistro.OURO
## arquivo (assets/audio/mus_*.wav), nome de exibicao. A ordem e a da lista.
const MUSICAS := [["menu", "Sala de Espera da Meia-Noite"], ["rooftop", "Azul sobre Seul"], ["pier", "Farol na Tempestade"], ["workshop", "Mil Ponteiros"],
	["market", "Sopa e Chão Molhado"], ["dungeon", "Degraus Vermelhos"], ["belfry", "Acima das Nuvens"], ["forja", "Parcelado no Martelo"],
	["coroas", "Aula Flutuante"], ["obra", "Prazo de Ontem"], ["sombras", "Joelhos no Escuro"], ["telhado", "Trovão de Almofada"],
	["condominio", "Elevador em Manutenção"], ["tumba", "Mil Anos de Porta Aberta"], ["ameixeiras", "Jarros ao Luar"], ["laboratorio", "Atualização Pendente"],
	["baile", "Último Capítulo"], ["estudio", "Ao Vivo e Atrasado"], ["sori", "O Último Badalar"], ["vitoria", "Mais uma Tigela"]]

static var lado := 0   # 0 finais, 1 musicas
static var quem := 0
static var faixa := 0

var t: TelaRegistro
var m: Jogo
var tocando := ""      # musica escolhida na lista
var realces: Array = []


func _init(tela: TelaRegistro) -> void:
	t = tela


## Quem terminou a Historia (ou viu o final verdadeiro, que vem depois dela).
func abriu(i: int) -> bool:
	var id: String = Roster.LIST[i].id
	return id in m.conq.d.finais or verdadeiro(i)


func verdadeiro(i: int) -> bool:
	return m.historia.vistos.has(Roster.LIST[i].id)


func desenha() -> void:
	m = t.m
	realces.clear()
	_finais()
	_musicas()


func _finais() -> void:
	var p := t.palco
	var n := Roster.LIST.size()
	var a := 0
	var v := 0
	for i in n:
		a += int(abriu(i))
		v += int(verdadeiro(i))
	MenuPecas.painel(p, Rect2(40, 140, 1010, 680), m.CYAN, 0.92)
	m.lbl(p, "FINAIS", 26, Vector2(60, 148), m.CYAN, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(p, "%d de %d" % [a, n], 22, Vector2(200, 152), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	m.lbl(p, "%d de %d verdadeiros" % [v, n], 22, Vector2(530, 152), OURO, HORIZONTAL_ALIGNMENT_RIGHT, 500, true)
	for i in n:
		var r := Rect2(60 + i % 8 * 122, 192 + i / 8 * 100, 116, 92)
		var on := i == quem
		var cor: Color = Roster.LIST[i].color
		if on:
			MenuPecas.retangulo(p, r.grow(4), Color.WHITE if lado == 0 else Color(1, 1, 1, 0.4))
		if verdadeiro(i):
			MenuPecas.retangulo(p, r.grow(1), OURO)
			MenuPecas.retangulo(p, r.grow(-3), Color("141a26"))
		MenuPecas.retangulo(p, r.grow(-3), cor.darkened(0.6 if on else 0.82))
		var f: TextureRect = m._face(p, Roster.LIST[i].id, r.position + Vector2(20, 8), 76.0, false)
		if t._boss_oculta(i):
			f.modulate = Color(0.02, 0.02, 0.07)
		elif not abriu(i):
			f.modulate = Color(0.25, 0.28, 0.36)
		if not abriu(i):
			m.lbl(p, "???", 24, r.position + Vector2(0, 58), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 116, true)
		t._toque(r, _escolhe.bind(i))
	_leitura()


func _leitura() -> void:
	var p := t.palco
	var x: Dictionary = Roster.LIST[quem]
	var claro: Color = x.color.lerp(Color.WHITE, 0.4)
	MenuPecas.retangulo(p, Rect2(60, 398, 970, 2), Color(x.color, 0.45))
	if not abriu(quem):
		var o := t._boss_oculta(quem)
		m.lbl(p, "???", 40, Vector2(60, 414), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, "[ FINAL BLOQUEADO ]  Termine a História com %s para abrir." % ("qualquer lutador e depois com quem falta" if o else x.name), 22, Vector2(60, 486), OURO, HORIZONTAL_ALIGNMENT_LEFT, 970)
		return
	m.lbl(p, x.name, 34, Vector2(60, 408), claro, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	MenuPecas.secao(p, m, "HISTÓRIA FINAL", Rect2(60, 462, 970, 30), claro)
	m.lbl(p, Roster.ENDING[x.id], 22, Vector2(60, 498), MenuPecas.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 970)
	MenuPecas.secao(p, m, "A HORA PERDIDA", Rect2(60, 640, 970, 30), OURO if verdadeiro(quem) else MenuPecas.FRACO)
	if verdadeiro(quem):
		m.lbl(p, FinalVerdadeiro.TEXTOS[x.id][2], 22, Vector2(60, 676), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 970)
	else:
		m.lbl(p, FinalVerdadeiro.ALEM, 22, Vector2(60, 676), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_LEFT, 970)


## De onde e a musica. A chefe continua em segredo ate ser liberada.
func origem(n: String) -> String:
	if n == "menu":
		return "Menu"
	if n == "vitoria":
		return "Vitória"
	if n == "sori":
		return "Tema de ???" if t._boss_oculta(Roster.BOSS) else "Tema de Baek So-ri"
	for s in Roster.STAGES:
		if s.get("music", s.id) == n:
			return s.name
	return ""


func _musicas() -> void:
	var p := t.palco
	MenuPecas.painel(p, Rect2(1066, 140, 494, 680), m.CYAN, 0.92)
	m.lbl(p, "MÚSICAS", 26, Vector2(1086, 148), m.CYAN, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	if tocando != "":
		m.lbl(p, "tocando", 20, Vector2(1340, 154), OURO, HORIZONTAL_ALIGNMENT_RIGHT, 200, true)
	for i in MUSICAS.size():
		var r := Rect2(1076, 186 + i * 31, 474, 30)
		var toca: bool = MUSICAS[i][0] == tocando
		if toca:
			MenuPecas.retangulo(p, r, Color(OURO, 0.22))
		var borda := MenuPecas.retangulo(p, Rect2(r.position, Vector2(5, 30)), Color.WHITE)
		borda.visible = lado == 1 and i == faixa
		var fundo := MenuPecas.retangulo(p, r, Color(1, 1, 1, 0.14))
		fundo.visible = borda.visible
		realces.append([borda, fundo])
		m.lbl(p, MUSICAS[i][1], 19, Vector2(1088, r.position.y + 2), OURO if toca else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		m.lbl(p, origem(MUSICAS[i][0]), 15, Vector2(1340, r.position.y + 5), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_RIGHT, 202)
		t._toque(r, _clica.bind(i))


func _escolhe(i: int) -> void:
	if m.tela != t:
		return
	lado = 0
	quem = i
	m.sfx("menu_move", -6.0)
	t.desenha()


func _clica(i: int) -> void:
	if m.tela != t:
		return
	lado = 1
	faixa = i
	toca(i)


## A faixa escolhida de novo para e devolve a musica do menu.
func toca(i: int) -> void:
	var n: String = MUSICAS[i][0]
	if n == tocando:
		para()
	else:
		tocando = n
		m.play_music(n)
		if n == "vitoria" and m.music.stream:  # nao repete: ao acabar volta a do menu
			var som := m.music
			som.finished.connect(func() -> void:
				if t != null and m.music == som:  # o som velho, sumindo, nao para o novo
					para()
					t.desenha())
	t.desenha()


func para() -> void:
	if tocando != "":
		tocando = ""
		m.play_music("menu")


func nav(n: Dictionary) -> void:
	var dx: int = n.dir.x
	var dy: int = n.dir.y
	if n.ok:
		if lado == 1:
			m.sfx("menu_ok")
			toca(faixa)
		return
	if lado == 0:
		if dx > 0 and quem % 8 == 7:
			lado = 1
		elif dx != 0:
			quem = clampi(quem + dx, 0, Roster.LIST.size() - 1)
		elif dy != 0:
			quem = posmod(quem + dy * 8, Roster.LIST.size())
		else:
			return
	elif dx < 0:
		lado = 0
	elif dy != 0:
		faixa = posmod(faixa + dy, MUSICAS.size())
	else:
		return
	m.sfx("menu_move", -6.0)
	t.desenha()
