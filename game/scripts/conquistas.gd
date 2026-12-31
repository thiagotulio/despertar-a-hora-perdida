class_name Conquistas
extends Node
## Conquistas e registro do jogador. Conta so luta de gente: vs CPU, dois jogadores, historia e Torre.
## Quem grava o arquivo e sempre main._save_progress, que chama grava(): um so escritor, nada se apaga.

const SECAO := "registro"
## id, rank, titulo, descricao, medida (ver medida()), meta, segredo
const LISTA := [
	["primeira", "E", "Despertou Rank E", "Vença sua primeira luta. Todo protagonista começa fraco.", "vitorias", 1],
	["tutorial", "E", "Li e Aceito os Termos", "Chegue ao fim do tutorial. Pular tudo também vale, como em qualquer contrato.", "tutorial", 1],
	["combo6", "E", "Aperta Tudo Que Vai", "Faça um combo de 6 golpes.", "combo", 6],
	["hora1", "E", "Que Horas São?", "Faça uma Hora Perdida: defenda no instante exato.", "horas", 1],
	["duelo", "E", "Amizade em Teste", "Termine uma luta no modo 2 jogadores e continue falando com a pessoa.", "duelos", 1],
	["derrota10", "E", "Morri, Mas Passo Bem", "Perca 10 lutas. O SISTEMA chama isso de treinamento.", "derrotas", 10],
	["v10", "D", "Caçador de Meio Período", "Vença 10 lutas. Sem carteira assinada.", "vitorias", 10],
	["perf1", "D", "Nem Amassou a Roupa", "Vença um round sem perder vida.", "perfeitas", 1],
	["virada", "D", "Flashback Motivacional", "Perca um round, lembre do seu treino e vença a luta.", "virada", 1],
	["agarra", "D", "Abraço Não Solicitado", "Acerte 25 agarrões.", "agarroes", 25],
	["contra", "D", "Interrompi Seu Monólogo", "Acerte 25 contragolpes: bata no meio do golpe do rival.", "contras", 25],
	["parede", "D", "Reforma Sem Alvará", "Jogue o rival na parede 20 vezes.", "paredes", 20],
	["desafios", "C", "Decorou, Mas com Estilo", "Complete sete desafios de combo de um lutador.", "desafios", 7],
	["proprios", "C", "Isso é Só Meu", "Complete os quatro desafios próprios de um lutador.", "proprios", 4],
	["ruptura", "C", "Me Solta, Sou o Protagonista", "Use a Ruptura 10 vezes para sair de combos.", "rupturas", 10],
	["desperto", "C", "Segundo Despertar", "Vença uma luta em que você usou o Despertar. O terceiro sai na próxima temporada.", "desperto", 1],
	["supremas", "C", "Gritar o Golpe Ajuda", "Use a suprema 30 vezes.", "supremas", 30],
	["fim1", "C", "A Hora Voltou. E o Sono?", "Termine a história com um lutador.", "finais", 1],
	["seq5", "C", "Arco Sem Derrota", "Vença 5 lutas seguidas. O autor está sendo generoso.", "seq_max", 5],
	["combo10", "C", "Capítulo Só de Pancada", "Faça um combo de 10 golpes.", "combo", 10],
	["torre10", "B", "Elevador em Manutenção", "Vença o andar 10 da Torre. De escada.", "torre", 10],
	["taca", "C", "Arco do Torneio", "Vença um torneio. Todo mangá tem um, e sempre atrasa a história.", "titulos", 1],
	["taca_limpa", "B", "Ninguém Lembra do Segundo Lugar", "Vença um torneio sem perder nenhum round.", "taca_limpa", 1],
	["tacas5", "A", "Falta Estante", "Vença torneios com 5 lutadores diferentes.", "tacas", 5],
	["fio", "B", "1 de Vida É Vida", "Vença uma luta com 5% da vida ou menos.", "fio", 1],
	["dificil", "B", "Escolhi o Portal Vermelho", "Vença uma luta na dificuldade DIFÍCIL ou acima. Ninguém obrigou.", "dificil", 1],
	["v50", "B", "Só Mais Uma e Eu Durmo", "Vença 50 lutas.", "vitorias", 50],
	["elenco", "B", "Crise de Identidade", "Vença com os 15 lutadores iniciais.", "elenco", 15],
	["arenas", "B", "Turista da Hora Perdida", "Lute em todas as arenas. Não há lojinha.", "arenas", 17],
	["perf10", "A", "Armadura de Roteiro", "Vença 10 rounds sem perder vida.", "perfeitas", 10],
	["hora50", "A", "Relojoeiro Honorário", "Faça 50 Horas Perdidas. Kyung-min aprova, em silêncio.", "horas", 50],
	["combo15", "A", "O Rival Pediu Pausa", "Faça um combo de 15 golpes.", "combo", 15],
	["torre26", "S", "Regressor Rank S", "Vença o andar 26 da Torre. Finja que é a sua segunda vida.", "torre", 26],
	["v100", "S", "Monarca da Madrugada", "Vença 100 lutas. Levante-se e vá beber água.", "vitorias", 100],
	["finais", "SS", "Li Até os Comentários", "Veja a história final dos 16 lutadores.", "finais", 16],
	["gato", "D", "Pago em Sachês", "Vença 5 lutas com Mestre Bolota. Não é gordo, é pelo.", "gato", 5, true],
	["sino", "E", "Volte a Dormir", "Perca para a Sineira. Ela avisou.", "sino", 1, true],
	["fenda1", "D", "Voltei Antes da Janta", "Feche a Fenda do Dia pela primeira vez. Amanhã abre outra, claro.", "fendas", 1],
	["fenda_s", "A", "Print ou Não Aconteceu", "Tire rank S na Fenda do Dia. A guilda vai pedir prova.", "fenda_pts", 6800],
	["fenda7", "A", "Login Diário", "Feche a Fenda 7 dias seguidos. O SISTEMA não paga bônus.", "fenda_dias", 7],
	["equipe1", "D", "Trabalho em Grupo", "Vença um confronto 3 contra 3. Desta vez, os três fizeram.", "equipes", 1],
	["solo3", "B", "O Grupo Sou Eu", "Vença um 3 contra 3 em que um só lutador derrube os três.", "solo", 1],
	["assist", "C", "Agradeço aos Envolvidos", "Derrube um rival com o golpe do companheiro que você chamou.", "assist", 1],
	["quebra10", "C", "Abre, É o Protagonista", "Quebre a defesa do rival 10 vezes.", "quebras", 10],
	["verdade1", "B", "Precisamos Conversar", "Veja um final verdadeiro. O reflexo também tinha coisas a dizer.", "verdadeiros", 1],
	["verdade16", "SS", "Alta da Terapia", "Veja o final verdadeiro dos 16 lutadores.", "verdadeiros", 16],
]
const PADRAO := {"lutas": 0, "vitorias": 0, "derrotas": 0, "duelos": 0, "perfeitas": 0, "seq": 0, "seq_max": 0, "combo": 0, "combo_com": "", "tempo": 0.0,
	"golpes": 0, "horas": 0, "contras": 0, "supremas": 0, "agarroes": 0, "rupturas": 0, "paredes": 0, "torre": 0, "quebras": 0, "equipes": 0,
	"lut": {}, "arenas": {}, "finais": [], "marcas": {}, "feitas": {}}

var m: Jogo
var d := {}            # os numeros guardados, com as chaves de PADRAO
var fila: Array = []   # avisos esperando a vez: [rank, linha, titulo]
var caixa: Control
var aviso: Aviso
var aviso_t := 0.0
var na_luta := false


func _init(g: Jogo) -> void:
	m = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	carrega()


func _ready() -> void:
	caixa = Control.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.anchor_left = 0.5
	caixa.anchor_right = 0.5
	caixa.offset_left = -800
	caixa.offset_right = 800
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.tela_ui.get_parent().add_child(caixa)
	# saves antigos: o que ja foi feito entra de uma vez, com um aviso so
	var n := avalia(true)
	if n > 0:
		fila.append(["S", "O SISTEMA REVIU O SEU PASSADO", "1 conquista reconhecida" if n == 1 else "%d conquistas reconhecidas" % n])


# ------------------------------------------------------------------ arquivo

func carrega() -> void:
	d = PADRAO.duplicate(true)
	var cf := ConfigFile.new()
	if cf.load("user://%sprogresso.cfg" % m.perfil) != OK:
		return
	for k in PADRAO:
		var v: Variant = cf.get_value(SECAO, k, d[k])
		if typeof(v) == typeof(d[k]):
			d[k] = v
		elif (v is int or v is float) and (d[k] is int or d[k] is float):
			d[k] = int(v) if d[k] is int else float(v)


## Chamado por main._save_progress, com o arquivo ja lido.
func grava(cf: ConfigFile) -> void:
	for k in d:
		cf.set_value(SECAO, k, d[k])


func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_CLOSE_REQUEST and na_luta:  # fechou no meio da luta: guarda o tempo
		m._save_progress()


# ------------------------------------------------------------------ ganchos

## Luta que entra no registro: gente no comando do lado 1, sem treino e sem modo automatico.
func vale() -> bool:
	return m.auto_mode == "" and m.game_mode in [Modo.CPU, Modo.DOIS, Modo.HISTORIA, Modo.TORRE, Modo.TORNEIO, Modo.FENDA, Modo.EQUIPE] and m.fighters.size() == 2 and m.fighters[0].controller == null and not m.casa.facilita()


## Gente dos dois lados: o modo de dois jogadores, os dois na final do torneio, ou duas equipes.
func sofa() -> bool:
	return m.game_mode == Modo.DOIS or m.game_mode in [Modo.TORNEIO, Modo.EQUIPE] and m.fighters[1].controller == null


func _process(delta: float) -> void:
	_avisos(MenuPecas.dt(delta))
	var agora: bool = m.mode == "fight" and vale()
	if agora and not m.paused:
		d.tempo += minf(MenuPecas.dt(delta), 0.25)
		_combo()
	elif na_luta and not agora:  # terminou ou abandonou
		m._save_progress()
	na_luta = agora


func _combo() -> void:
	for p in (2 if sofa() else 1):
		if m.est[p].get("combo", 0) > d.combo:
			d.combo = m.est[p].combo
			d.combo_com = m.fighters[p].data.id
			avalia()


## Fim de round por nocaute; f = quem caiu.
func ko(f: Fighter) -> void:
	if vale() and not sofa() and f.pid == 1 and f.opp.hp >= f.opp.max_hp:
		d.perfeitas += 1
		avalia()


func fim_luta() -> void:
	if not vale() or m.match_winner == null and not m.equipe:  # na Equipe a luta pode empatar: conta, sem vitoria nem derrota
		return
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	var e: Dictionary = m.est[0]
	_combo()
	d.lutas += 1
	var arena: String = Roster.STAGES[m.stage_idx].id
	d.arenas[arena] = d.arenas.get(arena, 0) + 1
	if sofa():  # sofa: conta a luta, mas nao vira vitoria contra a CPU
		d.duelos += 1
		_lut(a.data.id).l += 1
		if b.data.id != a.data.id:
			_lut(b.data.id).l += 1
		avalia()
		m._save_progress()
		return
	d.golpes += e.golpes
	d.horas += e.perfeitas
	d.contras += e.contras
	d.supremas += e.supremas
	for k in ["agarroes", "rupturas", "paredes", "quebras"]:
		d[k] += e.get(k, 0)
	var l := _lut(a.data.id)
	l.l += 1
	if m.match_winner == a:
		l.v += 1
		d.vitorias += 1
		d.seq += 1
		d.seq_max = maxi(d.seq_max, d.seq)
		if m.game_mode == Modo.TORRE:
			d.torre = maxi(d.torre, m.torre.andar)
		elif m.diff >= 2 and not m.game_mode in [Modo.FENDA, Modo.EQUIPE]:
			d.marcas["dificil"] = true
		if b.rounds_won > 0:
			d.marcas["virada"] = true
		if a.despertou:
			d.marcas["desperto"] = true
		if a.hp <= a.max_hp * 0.05:
			d.marcas["fio"] = true
	elif m.match_winner:
		d.derrotas += 1
		d.seq = 0
		if b.data.id == "sori":
			d.marcas["sino"] = true
	avalia()
	m._save_progress()


## Fim de um confronto 3 contra 3: so conta contra a CPU, com o lado 1 vencendo.
func confronto(e: Equipe) -> void:
	if e.n != 1 or e.vencedor != 0 or not vale():
		return
	d.equipes += 1
	if e.derrubou[0].max() >= Equipe.TAM:
		d.marcas["solo"] = true
	avalia()
	m._save_progress()  # fim_luta gravou antes de o confronto contar


func fim_historia() -> void:
	var id: String = Roster.LIST[m.sel[0]].id
	if m.auto_mode == "" and not id in d.finais:
		d.finais.append(id)
		m._save_progress()
	avalia()


## Golpe especial de uma luta (agarroes, rupturas, paredes): fica nos numeros da luta, que zeram sozinhos.
func conta(k: String, f: Fighter) -> void:
	m.est[f.pid][k] = m.est[f.pid].get(k, 0) + 1


func marca(k: String) -> void:
	if m.auto_mode == "":
		d.marcas[k] = true
		avalia()


func _lut(id: String) -> Dictionary:
	if not d.lut.has(id):
		d.lut[id] = {"l": 0, "v": 0}
	return d.lut[id]


# ------------------------------------------------------------------ contas

func medida(k: String) -> int:
	match k:
		"finais", "arenas":
			return d[k].size()
		"elenco":
			return Roster.LIST.filter(func(x): return x.id != "sori" and lutador(x.id).v > 0).size()
		"gato":
			return lutador("gato").v
		"torre":
			var n: int = d.torre
			for id in m.torre_rec:
				n = maxi(n, m.torre_rec[id])
			return n
		"fendas":
			return m.fenda_rec.get("fechadas", 0)
		"fenda_pts":
			return m.fenda_rec.get("recorde", 0)
		"fenda_dias":
			return Fenda.sequencia(m.fenda_rec, Fenda.hoje())
		"verdadeiros":
			return m.historia.vistos.size()
		"titulos":
			return Torneio.total(m)
		"tacas":
			return m.torneio_rec.size()
		"desafios", "proprios":
			var n := 0
			for id in m.trials_done:
				n = maxi(n, Desafios.feitos(m.trials_done[id], k == "proprios"))
			return n
	if not d.has(k):
		return int(d.marcas.has(k))
	return int(d[k])


func lutador(id: String) -> Dictionary:
	return d.lut.get(id, {"l": 0, "v": 0})


## Quem mais lutou; vazio se ninguem.
func favorito() -> String:
	var r := ""
	for x in Roster.LIST:
		if lutador(x.id).l > (lutador(r).l if r != "" else 0):
			r = x.id
	return r


func tempo() -> String:
	var s := int(d.tempo)
	return "%d h %02d min" % [s / 3600, s / 60 % 60] if s >= 3600 else "%d min %02d s" % [s / 60, s % 60]


## Procura conquistas novas e grava. Devolve quantas; calado = sem aviso.
func avalia(calado := false) -> int:
	if m.auto_mode != "":
		return 0
	var n := 0
	for c in LISTA:
		if not d.feitas.has(c[0]) and _feita(c):
			d.feitas[c[0]] = Time.get_date_string_from_system()
			n += 1
			if not calado:
				fila.append([c[1], "[ SISTEMA ]  CONQUISTA", c[2]])
	if n > 0:
		m._save_progress()
	return n


func _feita(c: Array) -> bool:
	# quem zerou antes de existir registro so deixou a chefe liberada
	return medida(c[4]) >= c[5] or c[0] == "fim1" and m.boss_unlocked


static func cor(rank: String) -> Color:
	for r in Torre.RANKS:
		if r[1] == rank:
			return r[2]
	return Color.WHITE


# ------------------------------------------------------------------ aviso na tela

## Na luta, a caixa fica no chao entre as barras de mana; nos menus, num canto sem texto, longe das dicas do rodape.
const CANTO := {"fenda": Vector2(800, 6), "contratos": Vector2(800, 6), "torre": Vector2(1084, 768),
	"results": Vector2(6, 6), "campeao": Vector2(6, 6)}  # o resto: canto de cima, a direita


func _avisos(dt: float) -> void:
	if aviso == null:
		if fila.is_empty() or m.mode == "title":
			return
		var x: Array = fila.pop_front()
		aviso = Aviso.new()
		aviso.prepara(m, x)
		caixa.add_child(aviso)
		aviso_t = 0.0
		m.sfx("meter_full", -4.0, 0.0)
	aviso_t += dt
	var vida := 3.4 if fila.is_empty() else 2.0
	var e := clampf(minf(aviso_t / 0.18, (vida - aviso_t) / 0.25), 0.0, 1.0)
	var luta: bool = m.mode == "fight" and not m.paused
	aviso.position = Vector2(545, 814) if luta else CANTO.get(m.mode, Vector2(1084, 6))
	if not luta and aviso.position.y > 450.0:  # telas 16:10: o palco desce junto
		aviso.position.y += (caixa.size.y - 900.0) * 0.5
	aviso.position.y += roundf((1.0 - e) * (20.0 if luta else -20.0))
	aviso.modulate.a = e
	if aviso_t >= vida:
		aviso.queue_free()
		aviso = null


class Aviso extends Control:
	var dados: Array
	var tom: Color
	var fonte: Font

	func prepara(m: Jogo, x: Array) -> void:
		dados = x
		tom = Conquistas.cor(x[0])
		fonte = m.font_bold
		size = Vector2(510, 64)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([Vector2(14, 0), Vector2(w, 0), Vector2(w, h - 14), Vector2(w - 14, h), Vector2(0, h), Vector2(0, 14)])
		draw_colored_polygon(pts, Color(MenuPecas.TINTA, 0.94))
		pts.append(pts[0])
		draw_polyline(pts, tom, 2.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(14, 0), Vector2(66, 0), Vector2(66, h), Vector2(0, h), Vector2(0, 14)]), Color(tom, 0.22))
		_texto(dados[0], Rect2(0, 0, 66, h), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(dados[1], Rect2(82, 5, w - 98, 22), 18, tom.lerp(Color.WHITE, 0.25), HORIZONTAL_ALIGNMENT_LEFT)
		_texto(dados[2], Rect2(82, 27, w - 98, 32), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)

	func _texto(s: String, r: Rect2, tam: int, c: Color, al: HorizontalAlignment) -> void:
		while tam > 16 and fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > r.size.x:
			tam -= 1
		draw_string(fonte, r.position + Vector2(0, r.size.y * 0.5 + (fonte.get_ascent(tam) - fonte.get_descent(tam)) * 0.5), s, al, r.size.x, tam, c)
