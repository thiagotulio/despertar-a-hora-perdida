class_name Pagina
extends Node
## Pagina de manhwa no fim da luta: quadros inclinados com fotos da propria luta, nanquim, reticula e onomatopeias.
## So le o estado da luta (nada aqui muda vida, numeros ou sorteios). As fotos sao desenhadas pela placa de video, sem
## placar, numa camera propria e pequena; no maximo uma por quadro do jogo, e nenhuma volta para a memoria do processador.

const TAM := Vector2i(960, 540)
const VAGAS := ["combo0", "combo1", "ult0", "ult1", "choque", "final", "vence"]
const MODOS := [Modo.CPU, Modo.DOIS, Modo.CPU_CPU, Modo.HISTORIA, Modo.TORNEIO, Modo.SOMBRA]  # contra a CPU, dois jogadores, CPU x CPU, historia e torneio
const COMBO_MIN := 3
const SOM_ULT := {"seo": "TUM TUM TUM!", "yoon": "ZUUUUM!", "do": "DOOONG!", "park": "SOOOC!", "cheol": "CLAAANG!", "elia": "FUUUSH!",
	"theo": "CABUUUM!", "nara": "ZÁÁÁS!", "gato": "MIAAAU!", "mae": "XIIIM!", "nano": "BZZZZT!", "rosa": "RAAASG!", "ryu": "CLIQUE!",
	"casulo": "CROOOC!", "dami": "TCHÁÁÁ!", "sori": "BLÉÉÉM!"}
const SOM_COMBO := ["PÁ! PÁ! PÁ!", "TUM! TÁ! PÁ!", "SOC! PÁ! TUM!", "PÁ! TUM! PÁ!"]
const SOM_FINAL := ["CRAAAC!", "BUUUM!", "PÁÁÁÁ!", "POOOU!"]

var m: Jogo
var vista := false          # a pagina desta luta ja foi mostrada
var fotos := {}             # vaga -> {quem, n, chave, foco, golpe, ordem}
var sorte := RandomNumberGenerator.new()  # sorteio proprio: nao mexe no da luta

var fonte: SubViewport      # a camera que fotografa
var olho: Camera3D
var guarda := {}            # vaga -> SubViewport 2D com a copia da foto
var fila: Array = []        # [vaga, passos de espera, dados]
var copia := ""             # foto desenhada no quadro anterior, a guardar neste
var luta_id := 0
var estado := ""
var golpes := [0, 0]
var combo := [0, 0]
var supremas := [0, 0]
var ordem := 0


func _init(jogo: Jogo) -> void:
	m = jogo
	sorte.randomize()


## Esta luta pode ter pagina? No modo equipe, so a que fecha o confronto. Fora: treino, desafios, tutorial, torre e os modos automaticos de teste.
func vale() -> bool:
	return m.auto_mode == "" and m.fighters.size() == 2 and (m.game_mode in MODOS or m.equipe and m.equipe.decide()) and m.is_physics_processing()


func foto(vaga: String) -> Texture2D:
	return guarda[vaga].get_texture()


# ================================================================== fotos

func _monta() -> void:
	fonte = SubViewport.new()
	fonte.size = TAM
	fonte.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fonte.gui_disable_input = true
	add_child(fonte)
	olho = Camera3D.new()
	olho.fov = m.cam.fov
	olho.far = m.cam.far
	fonte.add_child(olho)
	olho.current = true
	for v in VAGAS:
		var g := SubViewport.new()
		g.size = TAM
		g.disable_3d = true
		g.gui_disable_input = true
		g.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(g)
		var r := TextureRect.new()
		r.texture = fonte.get_texture()
		r.size = TAM
		g.add_child(r)
		guarda[v] = g


func _nova() -> void:
	luta_id = m.fighters[0].get_instance_id()
	vista = false
	fotos.clear()
	fila.clear()
	copia = ""
	golpes = [0, 0]
	combo = [0, 0]
	supremas = [0, 0]
	ordem = 0
	estado = ""
	if fonte == null:
		_monta()
	var vp := get_viewport()  # o mesmo acabamento da tela: nenhum shader novo para compilar no meio da luta
	fonte.msaa_3d = vp.msaa_3d
	fonte.use_hdr_2d = vp.use_hdr_2d
	_mira(0.0, 1.0, 6.0, 0.0, 0.0)
	fonte.render_target_update_mode = SubViewport.UPDATE_ONCE  # na apresentacao, para a primeira foto ja achar tudo pronto


## Observa a luta logo depois de cada passo dela.
func _physics_process(_delta: float) -> void:
	if m.mode != "fight" or m.paused or m.replay.tocando or not vale():
		return
	if m.fighters[0].get_instance_id() != luta_id:
		_nova()
	for x in fila:
		x[1] -= 1
	for p in 2:
		var f: Fighter = m.fighters[p]
		var e: Dictionary = m.est[p]
		if e.supremas > supremas[p]:
			supremas[p] = e.supremas
			_pede("ult%d" % p, 26, {"quem": p, "nome": f.data.ult})
		if e.golpes > golpes[p]:
			if golpes == [0, 0]:
				_pede("choque", 5, {"quem": p})
			golpes[p] = e.golpes
		if e.combo > combo[p] and e.combo >= COMBO_MIN and m.round_state == "fight":
			combo[p] = e.combo
			_pede("combo%d" % p, 5, {"quem": p, "n": e.combo})  # 5 passos: o clarao branco do golpe ja passou
	if m.round_state != estado:
		estado = m.round_state
		if estado == "ko":
			var tempo: bool = m.fighters[0].hp > 0.0 and m.fighters[1].hp > 0.0
			_pede("final", 0, {"tempo": tempo})
	if estado == "over" and m.round_t >= 1.0 and not fotos.has("vence") and not _na_fila("vence"):
		_pede("vence", 0, {"quem": m.match_winner.pid})


func _na_fila(vaga: String) -> bool:
	return fila.any(func(x: Array) -> bool: return x[0] == vaga)


func _pede(vaga: String, espera: int, d: Dictionary) -> void:
	for x in fila:
		if x[0] == vaga:  # combo que ainda cresce: vale o golpe mais novo, sem adiar a foto
			x[2] = d
			return
	fila.append([vaga, espera, d])


func _process(_delta: float) -> void:
	if fonte == null:
		return
	if copia != "":  # a foto saiu no quadro passado: copia para a vaga dela
		fotos[copia].chave = _nanquim()  # o quadro de impacto pode ter acabado entre o pedido e o desenho
		guarda[copia].render_target_update_mode = SubViewport.UPDATE_ONCE
		copia = ""
		return
	if m.mode != "fight" or m.replay.tocando:
		return
	for i in fila.size():
		if fila[i][1] <= 0 and (fila[i][1] < -14 or not (fila[i][0] == "choque" or fila[i][0].begins_with("combo")) or not _clarao()):
			var x: Array = fila.pop_at(i)
			_tira(x[0], x[2])
			return


func _nanquim() -> bool:
	return is_instance_valid(m.camera.quadro_fundo) and m.camera.quadro_fundo.visible


## Alguem ainda esta branco do golpe?
func _clarao() -> bool:
	return m.fighters.any(func(f: Fighter) -> bool: return f.flash_t > 0.0)


func _tira(vaga: String, d: Dictionary) -> void:
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	var golpe := Vector3.INF  # de onde saem os riscos
	var alvo := (a.position + b.position) * 0.5 + Vector3(0, 1.05, 0)
	if vaga == "vence" or vaga.begins_with("ult") and m.ult_freeze > 0.0:
		var f: Fighter = m.fighters[d.quem]
		alvo = f.position + Vector3(0, 1.22 if vaga == "vence" else 1.12, 0)
		_mira(alvo.x + (0.0 if vaga == "vence" else f.facing * 0.35), alvo.y, 3.6 if vaga == "vence" else 3.9, f.facing * 0.06, f.facing * 0.03)
	else:
		var sep := absf(a.position.x - b.position.x)
		var alto := absf(a.position.y - b.position.y)
		var perto := clampf(maxf((sep + 2.1) / 1.224, (alto + 2.5) / 0.689), 3.6, 11.0)
		if vaga == "final" and not d.tempo:
			var caido: Fighter = a if a.hp <= 0.0 else b
			golpe = caido.position + Vector3(0, 0.95, 0)
			alvo = alvo.lerp(golpe, 0.15)
		_mira(alvo.x, alvo.y, perto, 0.07 * a.facing, 0.05 * a.facing)
	d.chave = _nanquim()
	d.foco = olho.unproject_position(alvo) / Vector2(TAM)
	d.golpe = d.foco if golpe == Vector3.INF else olho.unproject_position(golpe) / Vector2(TAM)
	d.ordem = ordem
	ordem += 1
	fotos[vaga] = d
	fonte.render_target_update_mode = SubViewport.UPDATE_ONCE
	copia = vaga


func _mira(x: float, y: float, dist: float, ang: float, gira: float) -> void:
	olho.position = Vector3(x + sin(ang) * dist, maxf(0.35, y + 0.1), cos(ang) * dist)
	olho.look_at(Vector3(x, y, 0))
	olho.rotate_object_local(Vector3.BACK, gira)


# ================================================================== pagina

## Fim da luta: abre a pagina se houver o que mostrar. true = o jogo espera; ela volta por go_results.
func mostra() -> bool:
	if vista or not vale() or not m.match_winner or m.fighters[0].get_instance_id() != luta_id or not fotos.has("final") or not fotos.has("vence"):
		return false
	vista = true
	m.play_music("vitoria")
	m.abre(Folha.new(self), "pagina")
	m.vozes.fala([[m.match_winner.data.id, "vit"]])
	return true


## Os dois momentos que abrem a pagina, na ordem em que aconteceram: primeiro os do vencedor, depois os do rival.
func momentos() -> Array:
	var w: int = m.match_winner.pid
	var l := ["ult%d" % w, "combo%d" % w, "ult%d" % (1 - w), "combo%d" % (1 - w), "choque"].filter(func(v: String) -> bool: return fotos.has(v)).slice(0, 2)
	l.sort_custom(func(x: String, y: String) -> bool: return fotos[x].ordem < fotos[y].ordem)
	return l


class Folha extends Tela:
	const PASSO := 0.42   # um quadro a cada tanto
	var pg: Pagina
	var pecas: Array = [] # [no, comeco, de onde vem, tipo]
	var t := 0.0
	var fim := 0.0
	var soou := 0
	var clique := false

	func _init(p: Pagina) -> void:
		super()
		pg = p

	func abrir() -> void:
		var w: Fighter = m.match_winner
		var cor: Color = w.data.color
		m.hud.visible = false
		m.overlay.visible = false
		var papel := ColorRect.new()
		papel.set_anchors_preset(Control.PRESET_FULL_RECT)
		papel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				clique = true)
		papel.material = ShaderMaterial.new()
		papel.material.shader = load("res://shaders/pagina_papel.gdshader")
		papel.material.set_shader_parameter("cor", cor)
		raiz.add_child(papel)
		var palco := MenuPecas.palco(raiz)
		var l := pg.momentos()
		var sons := []
		if l.size() == 2:
			_quadro(palco, l[0], [Vector2(40, 34), Vector2(722, 34), Vector2(632, 401), Vector2(40, 436)], Vector2(-900, 0))
			_quadro(palco, l[1], [Vector2(748, 34), Vector2(1560, 34), Vector2(1560, 346), Vector2(658, 399)], Vector2(900, 0))
			sons = [[l[0], Vector2(330, 350), 560.0, -0.09], [l[1], Vector2(1180, 316), 700.0, -0.06]]
		elif l.size() == 1:
			_quadro(palco, l[0], [Vector2(40, 34), Vector2(860, 34), Vector2(788, 385), Vector2(40, 430)], Vector2(-900, 0))
			sons = [[l[0], Vector2(560, 330), 560.0, -0.09]]
		if l.size() == 2:
			_quadro(palco, "final", [Vector2(40, 460), Vector2(1082, 398), Vector2(984, 822), Vector2(40, 822)], Vector2(-900, 0))
			_quadro(palco, "vence", [Vector2(1108, 396), Vector2(1560, 370), Vector2(1560, 822), Vector2(1010, 822)], Vector2(0, 600))
		else:  # so tres quadros: quem venceu ocupa a pagina de cima a baixo
			_quadro(palco, "final", [Vector2(40, 456 if l.size() == 1 else 34), Vector2(783, 411) if l.size() == 1 else Vector2(860, 34), Vector2(698, 822), Vector2(40, 822)], Vector2(-900, 0))
			_quadro(palco, "vence", [Vector2(887, 34), Vector2(1560, 34), Vector2(1560, 822), Vector2(725, 822)], Vector2(900, 0))
		sons.append(["final", Vector2(300, 730), 520.0, -0.1])
		for k in sons.size():
			_som(palco, sons[k], k * PASSO + 0.16)
		var n := l.size()
		for k in n:
			_legenda(palco, _texto(l[k]), Vector2(26, 22) if k == 0 else Vector2(1574, 22), k == 1, k * PASSO + 0.16)
		_legenda(palco, _texto("final"), Vector2(26, 474), false, n * PASSO + 0.16)
		var b := Balao.new()
		palco.add_child(b)
		b.prepara(m, "“%s”" % Roster.VITORIA[w.data.id], w.data.name, cor)
		b.position = Vector2(1580 - b.size.x, 812 - b.size.y)
		pecas.append([b, (n + 1) * PASSO + 0.25, Vector2.ZERO, "pop"])
		fim = (n + 1) * PASSO + 0.5
		m.ctl.dicas(palco, [["ok", "continuar"], ["back", "pular"]], 850).fundo = true
		for x in pecas:
			x[0].modulate.a = 0.0

	func fechar() -> void:
		m.hud.visible = true
		m.overlay.visible = true

	func _texto(vaga: String) -> String:
		var d: Dictionary = pg.fotos[vaga]
		if vaga == "final":
			var a: int = m.match_winner.rounds_won
			var b: int = m.match_winner.opp.rounds_won
			return "%s %d a %d." % ["O tempo acabou." if d.tempo else "O golpe final.", a, b]
		var nome: String = m.fighters[d.quem].data.name
		if vaga == "choque":
			return "%s acerta primeiro." % nome
		return "%s: %d golpes seguidos." % [nome, d.n] if vaga.begins_with("combo") else "%s: %s." % [nome, d.nome]

	func _quadro(palco: Control, vaga: String, pts: Array, de: Vector2) -> void:
		var d: Dictionary = pg.fotos[vaga]
		var q := Quadro.new()
		palco.add_child(q)
		var cor: Color = Color(1.0, 0.25, 0.2) if vaga == "final" else m.fighters[d.quem].data.color
		q.prepara(pg.foto(vaga), PackedVector2Array(pts), d, cor, pg.sorte.randf() * 50.0)
		pecas.append([q, pecas.size() * PASSO, de, "quadro"])

	func _som(palco: Control, x: Array, quando: float) -> void:
		var d: Dictionary = pg.fotos[x[0]]
		var s := ""
		var cor := Color(1.0, 0.86, 0.2)
		if x[0] == "final":
			s = "TRIIIM!" if d.tempo else Pagina.SOM_FINAL[pg.sorte.randi() % 4]
			cor = Color(1.0, 0.24, 0.18)
		elif x[0] == "choque":
			s = "POU!"
		elif x[0].begins_with("combo"):
			s = Pagina.SOM_COMBO[pg.sorte.randi() % 4]
		else:
			s = Pagina.SOM_ULT.get(m.fighters[d.quem].data.id, "BUUUM!")
			cor = m.fighters[d.quem].data.color.lerp(Color.WHITE, 0.25)
		var o := Onomatopeia.new()
		palco.add_child(o)
		o.prepara(m.font_bold, s, x[2], cor)
		o.position = x[1]
		o.rotation = x[3]
		pecas.append([o, quando, Vector2.ZERO, "pop"])

	## Caixa de narrador. direita = pos marca o canto direito.
	func _legenda(palco: Control, s: String, pos: Vector2, direita: bool, quando: float) -> void:
		var c := Legenda.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		palco.add_child(c)
		var lb: Label = m.lbl(c, s, 24, Vector2(16, 5), Color(0.04, 0.04, 0.08))
		lb.add_theme_constant_override("outline_size", 0)
		c.size = Vector2(m.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 32.0, 42)
		c.position = pos - Vector2(c.size.x if direita else 0.0, 0)
		pecas.append([c, quando, Vector2.ZERO, "surge"])

	func tick(delta: float) -> void:
		t += MenuPecas.dt(delta)
		var quadros := 0
		for x in pecas:
			var k := clampf((t - x[1]) / (0.22 if x[3] == "quadro" else 0.16), 0.0, 1.0)
			var no: Control = x[0]
			match x[3]:
				"quadro":
					no.position = x[2] * pow(1.0 - k, 3.0)
					no.modulate.a = 1.0 if k > 0.0 else 0.0
					no.anda(maxf(0.0, t - x[1]))
					quadros += int(k > 0.0)
				"pop":
					no.scale = Vector2.ONE * (1.0 + 0.9 * pow(1.0 - k, 2.0))
					no.modulate.a = k
				_:
					no.modulate.a = k
		if quadros > soou:  # um golpe por quadro que entra; pulando, so o ultimo
			soou = quadros
			var ultimo: bool = quadros == pecas.filter(func(x: Array) -> bool: return x[3] == "quadro").size()
			m.sfx("hit_light" if ultimo else "hit_heavy", -9.0)
		var n: Dictionary = m.ctl.nav()
		var toque: bool = n.ok or n.extra or clique or m.ctl.estranho_apertou()
		clique = false
		if t < 0.35:  # quem ainda batia nos botoes nao pula sem querer
			return
		if n.back or t >= fim and toque:
			m.sfx("menu_ok")
			if m.game_mode == Modo.TORNEIO:  # a chave nao cala a fala sozinha
				m.vozes.cala()
			m.go_results()
		elif toque:  # primeiro toque: a pagina inteira de uma vez
			t = fim


## Um quadro: a foto recortada no poligono e a moldura preta por cima.
class Quadro extends Control:
	var pts: PackedVector2Array
	var uvs: PackedVector2Array
	var meio := Vector2.ZERO
	var foto: Control
	var tex: Texture2D
	var zoom := 1.0

	func prepara(tx: Texture2D, p: PackedVector2Array, d: Dictionary, cor: Color, semente: float) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		tex = tx
		pts = p
		meio = d.foco
		foto = Control.new()
		foto.mouse_filter = MOUSE_FILTER_IGNORE
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/pagina_quadro.gdshader")
		mt.set_shader_parameter("chave", 1.0 if d.chave else 0.0)
		mt.set_shader_parameter("cor", cor)
		mt.set_shader_parameter("foco", d.golpe)
		mt.set_shader_parameter("semente", semente)
		mt.set_shader_parameter("riscos", 0.6 if d.has("n") or d.has("nome") else 0.0)
		foto.material = mt
		add_child(foto)
		foto.draw.connect(_foto)
		var aro := Control.new()
		aro.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(aro)
		aro.draw.connect(func() -> void:
			var c := pts.duplicate()
			c.append(pts[0])
			c.append(pts[1])  # fecha o canto
			aro.draw_polyline(c, Color(0.012, 0.012, 0.03), 9.0, true))
		_recorta()

	## A foto cobre o quadro inteiro, com o centro da acao no meio dele, e se aproxima devagar.
	func _recorta() -> void:
		var r := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			r = r.expand(p)
		var e := maxf(r.size.x / Pagina.TAM.x, r.size.y / Pagina.TAM.y) * zoom
		var tam := Vector2(Pagina.TAM) * e
		var c := (r.size * 0.5 / tam).clamp(Vector2.ZERO, Vector2(0.5, 0.5))
		var centro := meio.clamp(c, Vector2.ONE - c)
		uvs.clear()
		for p in pts:
			uvs.append(centro + (p - r.get_center()) / tam)
		foto.queue_redraw()

	func anda(t: float) -> void:
		if t < 6.0:
			zoom = 1.0 + 0.05 * (1.0 - pow(1.0 - t / 6.0, 2.0))
			_recorta()

	func _foto() -> void:
		foto.draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)


## Letras tortas, cada uma no seu passo, com contorno branco e preto.
class Onomatopeia extends Control:
	var fonte: Font
	var texto := ""
	var cor := Color.WHITE
	var corpo := 110

	## largura = quanto pode ocupar; pos do no = centro das letras.
	func prepara(f: Font, s: String, largura: float, c: Color) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		fonte = f
		texto = s
		cor = c
		corpo = clampi(int(110.0 * largura / _largura(110)), 60, 130)

	func _largura(tam: int) -> float:
		return fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x

	func _draw() -> void:
		for camada in 3:
			var x := -_largura(corpo) * 0.5
			for i in texto.length():
				var ch := texto[i]
				var k := float(i) / maxf(1.0, texto.length() - 1.0)
				var e := 0.9 + 0.22 * k + (0.07 if i % 2 == 0 else -0.05)  # cresce para o fim, como um grito
				var pos := Vector2(x, corpo * 0.36 + (-0.05 if i % 2 == 0 else 0.05) * corpo)
				draw_set_transform(pos, 0.07 if i % 2 == 0 else -0.06, Vector2(e, e))
				if camada < 2:
					draw_char_outline(fonte, Vector2.ZERO, ch, corpo, int(corpo * (0.36 if camada == 0 else 0.2)), Color(0.012, 0.012, 0.03) if camada == 0 else Color.WHITE)
				else:
					draw_char(fonte, Vector2.ZERO, ch, corpo, cor)
				x += fonte.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x * lerpf(1.0, e, 0.5)


class Legenda extends Control:
	var cor := Color(1.0, 0.94, 0.72)

	func _draw() -> void:
		var p := PackedVector2Array([Vector2(6, 0), size * Vector2(1, 0), size - Vector2(6, 0), size * Vector2(0, 1)])
		draw_colored_polygon(p, cor)
		p.append(p[0])
		p.append(p[1])
		draw_polyline(p, Color(0.012, 0.012, 0.03), 4.0, true)


## Balao de fala com o rabo para cima, na direcao de quem venceu.
class Balao extends Control:
	const L := 480.0

	func prepara(m: Node, fala: String, nome: String, cor: Color) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var lb: Label = m.lbl(self, fala, 26, Vector2(48, 30), Color(0.03, 0.03, 0.07), HORIZONTAL_ALIGNMENT_CENTER, L - 96.0)
		lb.add_theme_constant_override("outline_size", 0)
		var h: float = m.font.get_multiline_string_size(fala, HORIZONTAL_ALIGNMENT_CENTER, L - 96.0, 26).y
		size = Vector2(L, h + 66.0)
		pivot_offset = size * 0.5
		var tag := Legenda.new()
		tag.cor = Color(0.02, 0.02, 0.05)
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		tag.size = Vector2(m.font_bold.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 32.0, 38)
		tag.position = Vector2(L - tag.size.x - 22.0, -22)
		add_child(tag)
		m.lbl(tag, nome, 24, Vector2(16, 5), cor.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)

	func _draw() -> void:
		var p := PackedVector2Array()
		var c := size * 0.5
		for i in 72:  # oval quase retangular
			var a := TAU * i / 72.0 - PI * 0.5
			var d := Vector2(cos(a), sin(a))
			if i == 68:
				p.append(Vector2(c.x - 66, -46))
			if i in [67, 68, 69]:
				continue
			p.append(c + Vector2(signf(d.x) * pow(absf(d.x), 0.55), signf(d.y) * pow(absf(d.y), 0.55)) * c)
		draw_colored_polygon(p, Color.WHITE)
		p.append(p[0])
		p.append(p[1])
		draw_polyline(p, Color(0.012, 0.012, 0.03), 5.0, true)
