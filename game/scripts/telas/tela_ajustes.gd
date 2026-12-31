class_name TelaAjustes
extends Tela
## Configuracoes: abas Tela, Video, Audio, Jogo e Controles.

const ABAS := ["Tela", "Vídeo", "Áudio", "Jogo", "Controles"]
static var aba_inicial := 0   # quem volta de outra tela cai na mesma aba
static var idx_inicial := 0

var aba := 0
var idx := 0
var base: Control             # 1600x900 no centro, para telas mais largas ou mais altas
var painel: AjustesPainel
var dica: Control
var dica_atual := ""
var itens: Array = []
var rascunho := {}            # modo, monitor e resolucao escolhidos e ainda nao aplicados
var dialogo: Control
var base_dialogo: Control
var pergunta := ""            # "tela" ou "padroes"
var escolha := 0
var tempo_lbl: Label
var opcoes_lbl: Array = []
var aberto_em := 0
var som_t := 0
var desvio := 0.0            # vista deslocada na aba Video, para ver os lutadores ao lado da lista


func abrir() -> void:
	limpa()
	aba = aba_inicial
	idx = idx_inicial
	aba_inicial = 0
	idx_inicial = 0
	m.hud.visible = false  # na pausa, o placar ficaria por baixo do titulo
	m.overlay.visible = false
	m.shade_in(raiz, 0.4)
	base = Control.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	base.offset_left = -800
	base.offset_right = 800
	base.offset_top = -450
	base.offset_bottom = 450
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(base)
	m.lbl(base, "CONFIGURAÇÕES", 50, Vector2(76, 30), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	painel = AjustesPainel.new()
	painel.m = m
	painel.abas = ABAS
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_monta()
	base.add_child(painel)
	painel.rato.connect(_rato)
	m.aj.mudou.connect(_mudou)
	if m.aj.pendente():
		_pergunta("tela")


func fechar() -> void:
	m.cam.h_offset = 0.0
	m.hud.visible = true
	m.overlay.visible = true
	if m.aj.mudou.is_connected(_mudou):
		m.aj.mudou.disconnect(_mudou)
	if m.aj.pendente():
		m.aj.confirma_tela(false)
	m.aj._anota_janela()
	m.aj.salva()


## Algo mudou por fora (F11, prazo vencido): mostra o valor de verdade.
func _mudou(chave: String) -> void:
	if chave == "modo_tela" or chave == "":
		rascunho.clear()
		if pergunta == "tela" and not m.aj.pendente():
			_fecha_pergunta()
	_monta()


# ================================================================== itens de cada aba

func _lista(t: String, k: String, ops: Array, desc: String) -> Dictionary:
	var i := -1
	for j in ops.size():
		if ops[j][0] == m.aj.v(k):
			i = j
	return {"t": t, "k": k, "ops": ops, "i": i, "valor": ops[i][1] if i >= 0 else str(m.aj.v(k)), "menos": i > 0, "mais": i < ops.size() - 1, "desc": desc}


func _liga(t: String, k: String, desc: String) -> Dictionary:
	return _lista(t, k, [[false, "Desligado"], [true, "Ligado"]], desc)


func _barra(t: String, k: String, desc: String, passo := 5, lo := 0, hi := 100, mult := 1.0) -> Dictionary:
	var n := roundi(float(m.aj.v(k)) * mult)
	return {"t": t, "k": k, "n": n, "passo": passo, "lo": lo, "hi": hi, "mult": mult, "barra": float(n - lo) / (hi - lo), "valor": "%d%%" % n, "menos": n > lo, "mais": n < hi, "desc": desc}


func _acao(t: String, faz: Callable, desc: String) -> Dictionary:
	return {"t": t, "acao": true, "faz": faz, "desc": desc}


func _val(k: String) -> Variant:
	return rascunho.get(k, m.aj.v(k))


func _monta() -> void:
	match aba:
		0: itens = _aba_tela()
		1: itens = _aba_video()
		2: itens = _aba_audio()
		3: itens = _aba_jogo()
		4: itens = _aba_controles()
	idx = clampi(idx, 0, itens.size() - 1)
	painel.aba = aba
	painel.linhas = itens
	painel.idx = idx
	painel.titulo = itens[idx].t
	painel.texto = itens[idx].desc
	_dicas()


func _rasc(t: String, k: String, ops: Array, desc: String) -> Dictionary:
	var i := -1
	for j in ops.size():
		if ops[j][0] == _val(k):
			i = j
	var novo := rascunho.has(k)
	return {"t": t, "k": k, "ops": ops, "i": i, "valor": ops[i][1] if i >= 0 else "", "menos": i > 0, "mais": i < ops.size() - 1, "rasc": true, "novo": novo,
		"desc": desc + ("\n\nAperte %s para aplicar." % m.ctl.texto("ok") if novo else "")}


func _aba_tela() -> Array:
	var r := []
	var modo: String = _val("modo_tela")
	r.append(_rasc("Modo de tela", "modo_tela", [["janela", "Janela"], ["sem_borda", "Janela sem borda"], ["tela_cheia", "Tela inteira"]],
		{"janela": "O jogo fica numa janela comum, que você pode mover e esticar.", "sem_borda": "Ocupa o monitor todo e deixa trocar de programa na hora.",
		"tela_cheia": "O jogo usa o monitor só para ele: menor atraso nos comandos. F11 ou Alt+Enter alternam."}[modo]))
	var n := DisplayServer.get_screen_count()
	var mon: int = _val("monitor") if rascunho.has("monitor") else m.aj.monitor()
	if n > 1:
		var ops := []
		for i in n:
			var s := DisplayServer.screen_get_size(i)
			ops.append([i, "%d  (%d × %d)" % [i + 1, s.x, s.y]])
		var d := _rasc("Monitor", "monitor", ops, "Em qual monitor o jogo aparece.")
		if d.i < 0:
			d.i = mon
			d.valor = ops[mon][1]
			d.menos = mon > 0
			d.mais = mon < n - 1
		r.append(d)
	if modo == "janela":
		var lista: Array = m.aj.resolucoes(mon)
		var atual: Vector2i = _val("resolucao")
		if not rascunho.has("resolucao") and m.get_window().mode == Window.MODE_WINDOWED:
			atual = m.get_window().size  # a janela pode ter sido esticada com o mouse
		if not atual in lista:
			lista.append(atual)
			lista.sort_custom(func(a, b): return a.x * a.y < b.x * b.y)
		var d := _rasc("Resolução da janela", "resolucao", lista.map(func(x): return [x, "%d × %d" % [x.x, x.y]]), "Tamanho da janela. Aparecem só os que cabem no seu monitor.")
		if d.i < 0:
			d.i = lista.find(atual)
			d.valor = "%d × %d" % [atual.x, atual.y]
			d.menos = d.i > 0
			d.mais = d.i < lista.size() - 1
		r.append(d)
	else:
		var s := DisplayServer.screen_get_size(mon)
		r.append({"t": "Resolução", "valor": "%d × %d" % [s.x, s.y], "desl": true, "desc": "Neste modo o jogo usa a resolução do monitor. Se ficar lento, diminua a \"Escala 3D\" na aba Vídeo."})
	r.append(_lista("Sincronização vertical", "vsync", [[0, "Desligada"], [1, "Ligada"], [2, "Adaptável"]],
		["Menor atraso, mas a imagem pode aparecer cortada em movimentos rápidos.", "Sem cortes na imagem. É o padrão.", "Sem cortes quando o jogo está rápido; não trava em metade dos quadros quando ele fica lento."][m.aj.v("vsync")]))
	r.append(_lista("Limite de quadros", "fps_max", Ajustes.LIMITES.map(func(x): return [x, "%d por segundo" % x if x > 0 else "Sem limite"]),
		"Limitar esquenta e gasta menos. A velocidade da luta é sempre a mesma." + (" A sincronização vertical também segura os quadros no ritmo do monitor." if m.aj.v("vsync") > 0 else "")))
	r.append(_liga("Mostrar quadros por segundo", "mostra_fps", "Contador de FPS no canto de baixo da tela."))
	return r


func _aba_video() -> Array:
	var q: int = m.aj.qualidade()
	var nomes := ["Baixa", "Média", "Alta", "Ultra", "Personalizada"]
	var au: int = m.aj.v("qualidade_auto")  # fica antes da Baixa na lista
	return [
		{"t": "Qualidade geral", "k": "qualidade", "i": -1 if au > 0 else q, "valor": "Automática (%s)" % nomes[q] if au > 0 else nomes[q], "menos": au == 0, "mais": au > 0 or q < 3,
			"desc": "O jogo mede sua placa de vídeo na próxima luta e fica com a maior qualidade que roda a 60 quadros com folga." if au == 1 else "Medida na sua placa de vídeo. O jogo só mede de novo se a tela ficar bem maior." if au == 2 else ["Para computadores simples: menos definição, sem reflexo e sem brilho.", "Equilíbrio entre beleza e velocidade.", "O visual original do jogo.", "Tudo no máximo. Pede uma boa placa de vídeo.", "Sua combinação. Escolha uma pronta com as setas."][q]},
		_lista("Antisserrilhado", "antisserrilhado", [[0, "Desligado"], [1, "FXAA"], [2, "MSAA 2x"], [3, "MSAA 4x"], [4, "MSAA 8x"]],
			"Suaviza os degraus nas bordas dos lutadores. FXAA é leve e deixa a imagem um pouco macia; MSAA é mais nítido."),
		_lista("Escala 3D", "escala", Ajustes.ESCALAS.map(func(x): return [x, "%d%%" % x]),
			"Definição da arena e dos lutadores. Abaixo de 100% fica mais rápido; acima, mais nítido. Os textos não mudam."),
		_lista("Sombras", "sombras", [[0, "Desligadas"], [1, "Baixas"], [2, "Médias"], [3, "Altas"], [4, "Ultra"]],
			"Definição da sombra dos lutadores no chão. Desligadas, fica só a mancha embaixo dos pés."),
		_lista("Reflexo do piso", "reflexo", [[0, "Desligado"], [1, "Nítido"], [2, "Molhado"]],
			"Reflexo do cenário no chão. Molhado espalha a luz e ondula devagar."),
		_lista("Partículas e clima", "clima", [[0, "Mínimas"], [1, "Poucas"], [2, "Normais"], [3, "Muitas"]],
			"Chuva, brasas, pétalas, faíscas e poeira. No mínimo, o clima some e os golpes soltam poucas faíscas."),
		_lista("Brilho das luzes", "brilho", [[0, "Desligado"], [1, "Suave"], [2, "Normal"], [3, "Forte"]],
			"Halo em volta de poderes, lâminas e luzes fortes."),
		_barra("Brilho da tela", "gama", "Clareia ou escurece a imagem toda, inclusive os menus. 100% é o original.", 5, 50, 150),
	]


func _aba_audio() -> Array:
	var r := [
		_barra("Volume geral", "vol_geral", "Volume de tudo no jogo."),
		_barra("Música", "vol_musica", "Volume das músicas."),
		_barra("Efeitos", "vol_efeitos", "Golpes e poderes da luta."),
		_barra("Vozes", "vol_vozes", "Gritos e falas dos lutadores e o narrador. A música abaixa um pouco quando alguém fala."),
		_barra("Interface", "vol_interface", "Sons dos menus e avisos do SISTEMA."),
		_lista("Tipo de som", "mixagem", [[0, "Caixas de som"], [1, "Fone de ouvido"], [2, "TV"], [3, "Noturno"]],
			["Som original, sem mudança. É o padrão.", "Agudos mais macios, graves cheios e lados menos separados, para não cansar.",
			"Tira o grave que a TV não reproduz e destaca golpes e melodias.", "Segura os sons fortes e levanta os fracos, com pouco grave: bom para não acordar ninguém."][m.aj.v("mixagem")]),
		_lista("Canais", "mono", [[false, "Estéreo"], [true, "Mono"]], "Mono junta os dois lados: ajuda quem usa um fone só ou ouve de um lado."),
	]
	var ap: String = m.aj.v("aparelho")
	var ops := []
	for a in AudioServer.get_output_device_list():
		ops.append([a, _nome_ap(a)])
	if not ops.any(func(o): return o[0] == ap):
		ops.append([ap, ap + " (desligado)"])
	r.append(_lista("Aparelho de som", "aparelho", ops, "Onde o jogo toca. Não muda os outros programas.\n\n" + ops.filter(func(o): return o[0] == ap)[0][1]))
	r.append(_liga("Silenciar em segundo plano", "mudo_foco", "Fica sem som quando você troca para outro programa."))
	r.append(_acao("Testar som", m.aj.testa_som, "Toca à esquerda, à direita e no centro. Em mono, os três saem iguais."))
	return r


## O Windows lista como "Alto-falantes (Realtek)": o nome que interessa vem inteiro na descricao.
func _nome_ap(a: String) -> String:
	return "Padrão do sistema" if a == "Default" else a


func _aba_jogo() -> Array:
	return [
		_barra("Tremor da câmera", "tremor", "Quanto a câmera treme nos golpes fortes. Em 0% ela fica firme.", 10, 0, 100, 100.0),
		_lista("Clarões", "claroes", [[0, "Desligados"], [1, "Reduzidos"], [2, "Normais"]],
			"Clarões na tela e luzes que piscam. Reduza se tiver sensibilidade à luz."),
		_liga("Contador de golpes", "contador", "Mostra os golpes seguidos do combo e avisos curtos, como RUPTURA."),
		_liga("Avisos do SISTEMA na luta", "avisos", "Janelas azuis com a missão do round e o nome das habilidades. No treino e nos desafios elas sempre aparecem."),
		_liga("Replay do golpe final", "replay", "Quando a luta acaba em K.O., mostra o golpe final de novo em câmera lenta. Qualquer botão pula."),
		_liga("Travessia de arena", "travessia", "Uma vez por luta, um golpe forte que joga na parede o rival com pouca vida racha a hora: a luta segue em outra arena."),
		_acao("Restaurar padrões", _pergunta.bind("padroes"), "Devolve tela, vídeo, áudio e jogo ao original. Os botões do controle não mudam."),
	]


func _aba_controles() -> Array:
	return [
		_acao("Tipo de controle", _abre_fora.bind("go_tipo"), "Escolha Xbox ou PlayStation. Se o seu controle é genérico e os botões saem trocados, ensine cada um ao jogo aqui."),
		_acao("Botões e controle", _abre_fora.bind("go_controls"), "Trocar botões, ajustar o controle e a vibração."),
		_acao("Golpes e comandos", _abre_fora.bind("go_help"), "Lista de golpes e como jogar."),
	]


## Abre outra tela que, ao fechar, volta para esta aba e este item.
func _abre_fora(qual: String) -> void:
	var g := m
	var v := volta
	var a := aba
	var i := idx
	g.call(qual, func():
		TelaAjustes.aba_inicial = a
		TelaAjustes.idx_inicial = i
		g.go_options(v))


# ================================================================== comandos

func tick(delta: float) -> void:
	var n: Dictionary = m.ctl.nav()
	painel.anda(delta)
	desvio = lerpf(desvio, 1.0 if aba == 1 else 0.0, 1.0 - exp(-delta * 7.0))
	m.cam.h_offset = -desvio * m.cam.position.z * 0.36
	painel.extra = "%d quadros por segundo" % roundi(Engine.get_frames_per_second()) if aba == 1 else ""
	if dialogo:
		_tick_pergunta(n)
		return
	if _faz_rato():
		return
	if n.aba != 0:
		_vai_aba(posmod(aba + n.aba, ABAS.size()))
	elif n.dir.y != 0:
		idx = posmod(idx + n.dir.y, itens.size())
		m.sfx("menu_move", -6.0)
		_monta()
	elif n.dir.x != 0:
		_muda(n.dir.x)
	elif n.ok:
		_ok()
	elif n.back:
		_volta()


## Uma acao do mouse por vez, feita no tick: pode trocar de tela.
var rato_fila: Array = []

func _rato(que: String, i: int, v: float) -> void:
	if dialogo == null:
		if que == "barra" and not rato_fila.is_empty() and rato_fila[-1][0] == "barra":
			rato_fila.pop_back()
		rato_fila.append([que, i, v])


func _faz_rato() -> bool:
	if rato_fila.is_empty():
		return false
	var x: Array = rato_fila.pop_front()
	match x[0]:
		"aba": _vai_aba(x[1])
		"volta": _volta()
		_:
			if x[1] >= itens.size():
				return true
			if x[1] != idx:
				idx = x[1]
				m.sfx("menu_move", -6.0)
				_monta()
			match x[0]:
				"ok": _ok()
				"seta": _muda(int(x[2]))
				"barra":
					var it: Dictionary = itens[idx]
					var novo := clampi(roundi(lerpf(it.lo, it.hi, x[2]) / it.passo) * int(it.passo), it.lo, it.hi)
					if novo != it.n and not it.get("desl", false):
						m.aj.muda(it.k, novo / it.mult if it.mult != 1.0 else novo)
						_amostra(it.k)
						_monta()
	return true


func _vai_aba(i: int) -> void:
	aba = i
	idx = 0
	rascunho.clear()
	painel.rolagem = 0.0
	painel.alvo_y = 0.0
	m.sfx("menu_move", -6.0)
	_monta()


func _volta() -> void:
	m.sfx("menu_ok")
	if not rascunho.is_empty():  # desiste da escolha nao aplicada
		rascunho.clear()
		_monta()
	else:
		sai()


func _muda(d: int) -> void:
	var it: Dictionary = itens[idx]
	if it.get("acao", false) or it.get("desl", false) or not it["mais" if d > 0 else "menos"]:
		return
	painel.seta(d)
	var k: String = it.k
	if it.has("n"):
		var novo := clampi(it.n + d * int(it.passo), it.lo, it.hi)
		m.aj.muda(k, novo / it.mult if it.mult != 1.0 else novo)
		_amostra(k)
	elif it.get("rasc", false):
		rascunho[k] = it.ops[it.i + d][0]
		if rascunho[k] == m.aj.v(k):
			rascunho.erase(k)
		if k == "monitor":
			rascunho.erase("resolucao")
		m.sfx("menu_move", -6.0)
	elif k == "qualidade":
		if it.i == 0 and d < 0:
			m.aj.liga_auto()
		else:
			m.aj.muda_qualidade(3 if it.i == 4 else it.i + d)
		m.sfx("menu_move", -6.0)
	else:
		m.aj.muda(k, it.ops[maxi(it.i, 0) + (d if it.i >= 0 else 0)][0])
		m.sfx("menu_move", -6.0)
	_monta()


## Cada volume mostra o proprio som; segurando a direcao, sem amontoar.
func _amostra(k: String) -> void:
	if Time.get_ticks_msec() - som_t < 110:
		return
	som_t = Time.get_ticks_msec()
	if k == "vol_efeitos":
		m.sfx("hit_heavy", -2.0, 0.0)
	elif k == "vol_vozes":
		m.vozes.fala([[["seo", "yoon", "cheol", "dami"].pick_random(), "sp1"]])
	elif k == "tremor":
		m.shake(0.35)
		m.sfx("hit_heavy", -8.0, 0.0)
	elif k != "vol_musica":
		m.sfx("menu_move", -6.0, 0.0)


func _ok() -> void:
	var it: Dictionary = itens[idx]
	if it.get("acao", false):
		m.sfx("menu_ok")
		it.faz.call()  # pode ter trocado de tela: nada depois disto
	elif not rascunho.is_empty():
		m.sfx("system")
		m.aj.troca_tela(rascunho.duplicate())
		_pergunta("tela")
	elif it.has("ops") and it.ops.size() == 2 and not it.get("rasc", false):
		_muda(1 if it.i == 0 else -1)


## A linha de dicas so e refeita quando muda (ela se atualiza sozinha ao trocar de aparelho).
func _dicas() -> void:
	var it: Dictionary = itens[idx]
	var l := [["aba", "troca de aba"]]
	if dialogo:
		l = [["dir", "escolhe"], ["ok", "confirma"], ["back", "volta"]]
	elif it.get("acao", false):
		l.append_array([["ok", "abre" if aba == 4 else "confirma"], ["back", "salva e volta"]])
	else:
		if not it.get("desl", false):
			l.append(["dir", "muda"])
		if not rascunho.is_empty():
			l.append_array([["ok", "aplica"], ["back", "desiste"]])
		else:
			l.append(["back", "salva e volta"])
	if str(l) == dica_atual and is_instance_valid(dica):
		return
	dica_atual = str(l)
	if is_instance_valid(dica):
		dica.queue_free()
	dica = m.ctl.dicas(base_dialogo if dialogo else base, l, 836)


# ================================================================== perguntas

func _pergunta(qual: String) -> void:
	pergunta = qual
	escolha = 0 if qual == "tela" else 1
	aberto_em = Time.get_ticks_msec()
	if dialogo:
		dialogo.queue_free()
	dialogo = Control.new()
	dialogo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(dialogo)
	m.shade_in(dialogo, 0.6)
	var cx := Control.new()
	cx.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialogo.add_child(cx)
	base_dialogo = Control.new()
	base_dialogo.position = Vector2(-800, -450)
	base_dialogo.size = Vector2(1600, 900)
	base_dialogo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cx.add_child(base_dialogo)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", m.sys_style(m.CYAN, 0.97))
	p.position = Vector2(-380, -160)
	p.size = Vector2(760, 320)
	cx.add_child(p)
	m.lbl(p, "[ SISTEMA ]", 24, Vector2(0, 20), m.CYAN, HORIZONTAL_ALIGNMENT_CENTER, 760, true)
	m.lbl(p, "Manter esta configuração?" if qual == "tela" else "Restaurar todos os padrões?", 36, Vector2(0, 62), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 760, true)
	tempo_lbl = m.lbl(p, "" if qual == "tela" else "Tela, vídeo, áudio e jogo voltam ao original.", 26, Vector2(0, 134), Color(0.8, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 760)
	opcoes_lbl.clear()
	for i in 2:
		var b := Panel.new()
		b.position = Vector2(60 + i * 330, 216)
		b.size = Vector2(310, 64)
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ev.relative != Vector2.ZERO and escolha != i:
				escolha = i
				_pinta_pergunta()
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				escolha = i
				clique_perg = true)
		p.add_child(b)
		opcoes_lbl.append([b, m.lbl(b, [["Manter", "Voltar"], ["Restaurar", "Cancelar"]][0 if qual == "tela" else 1][i], 28, Vector2(0, 11), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 310, true)])
	_pinta_pergunta()
	_dicas()


func _pinta_pergunta() -> void:
	for i in 2:
		var on := i == escolha
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.36, 0.52) if on else Color(0.02, 0.05, 0.12)
		sb.border_color = m.CYAN if on else Color(m.CYAN, 0.3)
		sb.set_border_width_all(3 if on else 2)
		opcoes_lbl[i][0].add_theme_stylebox_override("panel", sb)
		opcoes_lbl[i][1].modulate = Color.WHITE if on else Color(0.7, 0.76, 0.85)


func _fecha_pergunta() -> void:
	pergunta = ""
	if dialogo:
		dialogo.queue_free()
		dialogo = null
	dica_atual = ""


var clique_perg := false

func _tick_pergunta(n: Dictionary) -> void:
	if pergunta == "tela":
		tempo_lbl.text = "Volta sozinha em %d s" % m.aj.segundos()
	if Time.get_ticks_msec() - aberto_em < 350:  # a troca de tela pode engolir um aperto repetido
		return
	if clique_perg:
		clique_perg = false
		n.dir = Vector2i.ZERO
		n.ok = true
	if n.dir.x != 0:
		escolha = 0 if n.dir.x < 0 else 1
		m.sfx("menu_move", -6.0)
		_pinta_pergunta()
	elif n.ok or n.back:
		var sim: bool = n.ok and escolha == 0
		var qual := pergunta
		_fecha_pergunta()
		m.sfx("menu_ok")
		if qual == "tela":
			m.aj.confirma_tela(sim)
		elif sim:
			m.aj.restaura()
		_monta()
