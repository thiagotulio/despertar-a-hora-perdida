class_name TelaTreino
extends Tela
## Opcoes do treino, abertas pela pausa: abas Boneco, Luta e Mostrar. Tudo vale na hora e fica salvo.

const ABAS := ["Boneco", "Luta", "Mostrar"]
static var aba := 0
static var idx := 0
var base: Control
var painel: AjustesPainel
var dica: Control
var dica_atual := ""
var itens: Array = []
var solta := -1  # quadro de fisica em que a luta volta
var t: Treino
var rato_fila: Array = []


func abrir() -> void:
	limpa()
	t = m.treino
	m.hud.visible = false
	m.overlay.visible = false
	m.shade_in(raiz, 0.5)
	base = MenuPecas.palco(raiz)
	m.lbl(base, "OPÇÕES DO TREINO", 50, Vector2(76, 30), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
	painel = AjustesPainel.new()
	painel.m = m
	painel.abas = ABAS
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_monta()
	base.add_child(painel)
	painel.rato.connect(func(q: String, i: int, v: float) -> void: rato_fila.append([q, i, v]))


func fechar() -> void:
	m.hud.visible = not m.paused
	m.overlay.visible = not m.paused


func _lista(nome: String, k: String, ops: Array, desc: String) -> Dictionary:
	var i := 0
	for j in ops.size():
		if ops[j][0] == t.op[k]:
			i = j
	return {"t": nome, "k": k, "ops": ops, "i": i, "valor": ops[i][1], "menos": i > 0, "mais": i < ops.size() - 1, "desc": desc}


func _liga(nome: String, k: String, desc: String) -> Dictionary:
	return _lista(nome, k, [[false, "Desligado"], [true, "Ligado"]], desc)


func _acao(nome: String, faz: Callable, desc: String) -> Dictionary:
	return {"t": nome, "acao": true, "faz": faz, "desc": desc}


func _monta() -> void:
	match aba:
		0: itens = _aba_boneco()
		1: itens = _aba_luta()
		2: itens = _aba_mostrar()
	idx = clampi(idx, 0, itens.size() - 1)
	painel.aba = aba
	painel.linhas = itens
	painel.idx = idx
	painel.titulo = itens[idx].t
	painel.texto = itens[idx].desc
	_dicas()


func _aba_boneco() -> Array:
	var ops := []
	for i in Treino.ORDEM:
		if t.tem(i):
			ops.append([i, {4: "Após o 1º golpe", 5: "Repete gravação", 1: "Defende tudo", 0: "Parado", 2: "Pula", 3: "Luta (CPU)", Treino.LICAO: "Repete o golpe"}[i]])
	var r := [
		_lista("O que o boneco faz", "boneco", ops, {0: "Fica parado e apanha.", 1: "Defende dos dois lados. Agarrão e suprema que não se defende ainda passam.",
			4: "Leva o primeiro golpe e defende o resto: se o combo falhar, ele defende.", 2: "Pula sem parar, para treinar golpes contra quem está no ar.",
			3: "Luta de verdade, com a força escolhida abaixo.", 5: "Repete em laço o que você gravou, virado para o seu lado.",
			Treino.LICAO: "Repete o golpe que mais tirou sua vida, para você treinar a resposta."}[t.op.boneco]),
		_lista("Força da CPU", "cpu", [[0, "Fácil"], [1, "Normal"], [2, "Difícil"], [3, "Pesadelo"]], "Vale quando o boneco luta."),
		_acao("Gravar o boneco", _grava, "Volta para a luta com você no comando do boneco, por até 20 segundos.\n\nPara terminar: segure %s e aperte %s. Ele começa a repetir na hora." % [m.ctl.texto("extra"), m.ctl.texto("light")]),
	]
	if not Treino.gravacao.is_empty():
		r.append(_acao("Apagar gravação", _apaga, "Há %s segundos gravados. A gravação vale até fechar o jogo." % ("%.1f" % (Treino.gravacao.size() / 60.0)).replace(".", ",")))
	return r


func _aba_luta() -> Array:
	return [
		_lista("Vida", "vida", [[0, "Recupera"], [1, "Infinita"], [2, "Normal"]],
			["Desce com os golpes e volta sozinha quando o combo acaba.", "Nunca desce.", "Desce e não volta. Ninguém cai: ela para no fim da barra."][t.op.vida]),
		_lista("Mana", "mana", [[0, "Infinita"], [1, "Recupera"], [2, "Normal"]],
			["Sempre cheia.", "Gasta, e enche sozinha quando a ação para.", "Só enche lutando, como numa luta de verdade."][t.op.mana]),
		_lista("Velocidade", "vel", [[2, "25%"], [1, "50%"], [0, "100%"]], "Deixa a luta mais lenta para você ver e treinar cada passo."),
		{"t": "Quadro a quadro", "k": "", "ops": [[false, "Desligado"], [true, "Ligado"]], "i": int(t.congelado), "valor": "Ligado" if t.congelado else "Desligado",
			"menos": t.congelado, "mais": not t.congelado, "desc": "Para o tempo. Cada toque em %s avança um quadro, com os golpes e direções que você estiver apertando." % m.ctl.texto("extra")},
		_lista("Posição", "pos", [[-1, "Canto esquerdo"], [0, "Centro"], [1, "Canto direito"]], "Onde a luta recomeça ao reposicionar. Nos cantos, o boneco fica contra a parede."),
		_acao("Reposicionar agora", _posiciona, "Volta para a luta com os dois nos seus lugares.\n\nNa luta: segure %s e aperte uma direção." % m.ctl.texto("extra")),
		_acao("Restaurar padrões", _restaura, "Boneco parado, vida que recupera, mana infinita e velocidade normal."),
	]


func _aba_mostrar() -> Array:
	return [
		_liga("Dados do golpe", "dados", "Quadros de preparo, ativos e de recuperação (60 por segundo), o dano, o combo e o maior combo.\n\nA vantagem aparece quando o golpe encosta: com +3 você age 3 quadros antes do boneco."),
		_liga("Régua de quadros", "regua", "Linha do tempo dos dois, você em cima. Verde prepara, vermelho acerta, azul recupera, amarelo apanha, roxo defende, laranja cai."),
		_liga("Histórico de comandos", "historico", "Direções e botões que você apertou, com os quadros que cada um durou."),
		_liga("Caixas", "caixas", "Verde: corpo que pode apanhar. Cinza: não pode ser atingido. Vermelho: golpe. Laranja: projétil. Amarelo: alcance do agarrão."),
	]


# ================================================================== comandos

func tick(delta: float) -> void:
	if solta >= 0:
		# espera um passo de fisica, como na pausa: o botao daqui nao vira golpe
		if Engine.get_physics_frames() > solta:
			m.despausa()
		return
	painel.anda(delta)
	var n: Dictionary = m.ctl.nav()
	if not rato_fila.is_empty():  # o mouse vira o mesmo comando do teclado
		var x: Array = rato_fila.pop_front()
		if x[0] == "aba":
			n = {"aba": x[1] - aba, "dir": Vector2i.ZERO, "ok": false, "back": false}
		elif x[0] == "volta":
			n = {"aba": 0, "dir": Vector2i.ZERO, "ok": false, "back": true}
		elif x[1] < itens.size():
			if x[1] != idx:
				idx = x[1]
				m.sfx("menu_move", -6.0)
				_monta()
			n = {"aba": 0, "dir": Vector2i(int(x[2]) if x[0] == "seta" else 0, 0), "ok": x[0] == "ok", "back": false}
	if n.aba != 0:
		aba = posmod(aba + n.aba, ABAS.size())
		idx = 0
		painel.rolagem = 0.0
		painel.alvo_y = 0.0
		m.sfx("menu_move", -6.0)
		_monta()
	elif n.dir.y != 0:
		idx = posmod(idx + n.dir.y, itens.size())
		m.sfx("menu_move", -6.0)
		_monta()
	elif n.dir.x != 0:
		_muda(n.dir.x)
	elif n.ok:
		var it: Dictionary = itens[idx]
		if it.get("acao", false):
			m.sfx("menu_ok")
			it.faz.call()
		elif it.ops.size() == 2:
			_muda(1 if it.i == 0 else -1)
	elif n.back:
		m.sfx("menu_ok")
		sai()
	elif m.ctl.pausa() >= 0:
		_luta()


func _muda(d: int) -> void:
	var it: Dictionary = itens[idx]
	if it.get("acao", false) or not it["mais" if d > 0 else "menos"]:
		return
	painel.seta(d)
	m.sfx("menu_move", -6.0)
	if it.k == "":
		t.congelado = d > 0
		t.passo = 0
	else:
		t.muda(it.k, it.ops[it.i + d][0])
	_monta()


func _luta() -> void:
	solta = Engine.get_physics_frames()
	raiz.visible = false


func _grava() -> void:
	if t.gravando:
		t.para()
	t.grava()
	_luta()


func _apaga() -> void:
	Treino.gravacao = []
	if t.op.boneco == 5:
		t.muda("boneco", 0)
	_monta()


func _posiciona() -> void:
	t.posiciona(t.op.pos)
	_luta()


func _restaura() -> void:
	t.restaura()
	_monta()


func _dicas() -> void:
	var l := [["aba", "troca de aba"], ["ok", "confirma"] if itens[idx].get("acao", false) else ["dir", "muda"], ["back", "volta"]]
	if str(l) == dica_atual and is_instance_valid(dica):
		return
	dica_atual = str(l)
	if is_instance_valid(dica):
		dica.queue_free()
	dica = m.ctl.dicas(base, l, 836)
