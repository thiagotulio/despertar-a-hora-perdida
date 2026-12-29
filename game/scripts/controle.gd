class_name Controle
extends Node
## Entrada do jogo: teclado e controles, menus e luta, nomes dos botoes, vibracao.
## Tudo chega por _input e vira "codigo" por aparelho: tecla fisica no teclado (aparelho TECLADO),
## botao 0..20, gatilho 104/105 e direcoes do analogico 200..213 nos controles.

signal mudou_aparelho          # os botoes mostrados na tela mudaram (outro aparelho, outra marca ou remapeou)
signal desconectou(p: int)     # o controle do jogador p caiu

const TECLADO := -1
const LT := 104
const RT := 105
const AN := 200   # analogico na luta: esquerda, direita, cima, baixo
const ANM := 210  # analogico nos menus, na mesma ordem
const DIRS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const DPAD := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]

## Acoes de luta, na ordem da tela de remapear. O controle nao remapeia left/right: direcional e analogico sao fixos.
const ACOES := ["left", "right", "up", "down", "light", "heavy", "special", "special2", "ult", "throw", "avanco"]
const NOMES := {"left": "Andar para a esquerda", "right": "Andar para a direita", "up": "Pular", "down": "Defender", "light": "Golpe fraco", "heavy": "Golpe forte",
	"special": "Habilidade", "special2": "Segunda habilidade", "ult": "Suprema", "throw": "Agarrar / Ruptura", "avanco": "Avanço rápido"}
const TECLAS_PADRAO := [
	{"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S], "light": [KEY_J], "heavy": [KEY_K], "special": [KEY_L],
		"special2": [KEY_O], "ult": [KEY_I], "throw": [KEY_U], "avanco": [KEY_P]},
	{"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN], "light": [KEY_KP_1, KEY_COMMA], "heavy": [KEY_KP_2, KEY_PERIOD],
		"special": [KEY_KP_3, KEY_SLASH], "special2": [KEY_KP_7], "ult": [KEY_KP_0, KEY_KP_5], "throw": [KEY_KP_4, KEY_KP_6], "avanco": [KEY_KP_8]},
]
## LT e a segunda habilidade: o avanco ja sai com dois toques na direcao (e no clique do analogico direito).
const BOTOES_PADRAO := {"up": [JOY_BUTTON_A], "down": [JOY_BUTTON_LEFT_SHOULDER], "light": [JOY_BUTTON_X], "heavy": [JOY_BUTTON_Y], "special": [JOY_BUTTON_B],
	"special2": [LT], "ult": [JOY_BUTTON_RIGHT_SHOULDER], "throw": [RT], "avanco": [JOY_BUTTON_RIGHT_STICK]}
const PADROES := {"ctl_teclas_1": TECLAS_PADRAO[0], "ctl_teclas_2": TECLAS_PADRAO[1], "ctl_botoes_1": BOTOES_PADRAO, "ctl_botoes_2": BOTOES_PADRAO,
	"ctl_zona": 0.3, "ctl_vibra": 80, "ctl_pulo": true, "ctl_icones": "auto", "ctl_dupla": 0, "ctl_tipos": {}, "ctl_mapas": {}}
## Menus: fixos, para nunca ficarem inacessiveis. Um conjunto por metade do teclado.
const MENU_T := [
	{"dir": [KEY_A, KEY_D, KEY_W, KEY_S], "ok": [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_J], "back": [KEY_ESCAPE, KEY_BACKSPACE],
		"extra": [KEY_ENTER], "aba_e": [KEY_Q], "aba_d": [KEY_E], "pausa": [KEY_ESCAPE]},
	{"dir": [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN], "ok": [KEY_KP_1, KEY_COMMA], "back": [], "extra": [], "aba_e": [KEY_KP_2, KEY_PERIOD], "aba_d": [KEY_KP_3, KEY_SLASH], "pausa": []},
]
const MENU_B := {"ok": [JOY_BUTTON_A], "back": [JOY_BUTTON_B], "extra": [JOY_BUTTON_BACK], "aba_e": [JOY_BUTTON_LEFT_SHOULDER],
	"aba_d": [JOY_BUTTON_RIGHT_SHOULDER], "pausa": [JOY_BUTTON_START]}
const ATRASO := 0.35   # segurar para repetir nos menus
const REPETE := 0.09
const ICONES := ["auto", "xbox", "ps", "nintendo", "generico"]
const VIBRA := {  # motor fraco, motor forte, duracao
	"leve": [0.25, 0.08, 0.08], "forte": [0.5, 0.6, 0.16], "defesa": [0.3, 0.0, 0.06],
	"perfeita": [0.85, 0.25, 0.22], "suprema": [0.7, 0.9, 0.5], "ko": [1.0, 1.0, 0.6]}

var m: Jogo
var usando_controle := false
var aparelho := "teclado"      # do jogador 1: teclado, xbox, ps, nintendo ou generico
var marca := ""                # muda junto com os botoes mostrados; as telas comparam para redesenhar

# ajustes ja validados
var teclas: Array = TECLAS_PADRAO.duplicate(true)
var botoes: Array = [BOTOES_PADRAO.duplicate(true), BOTOES_PADRAO.duplicate(true)]
var zona := 0.3
var vibracao := 80
var pulo_analogico := true
var icones := "auto"
var dupla_modo := 0            # 2 jogadores: 0 controle no P1, 1 controle no P2, 2 os dois no teclado

var apertado := {TECLADO: {}}  # aparelho -> {codigo: true}
var engolido := {}             # aparelho -> {codigo: true}: nao vale na luta ate soltar
var eixo := {}                 # aparelho -> Vector2 do analogico esquerdo
var nomes := {}                # aparelho -> nome
var modelo := {}               # aparelho -> {guid, vid}, guardado porque some ao desligar
var vaga := [TECLADO, TECLADO] # controles na ordem em que entraram (apertaram algo)
var caiu := [{}, {}]           # controle que caiu de cada vaga: {dev, guid}
var ultimo := TECLADO          # ultimo aparelho usado
var novos_l: Array = []        # apertos ainda nao lidos pela luta
var novos_m: Array = []        # apertos deste quadro, para os menus
var rep := {}                  # repeticao por grupo: {dir, prox}
var nav_quadro := -1
var nav_grupo := {}
var trava := 0                 # ate quando os menus ignoram ok e back (ms)
var na_luta := false
var tap_t := [[-9.0, -9.0], [-9.0, -9.0]]
var vib_fim := {}
var vib_log: Array = []        # ultimas vibracoes pedidas (testes)
var tipos := {}                # chave do controle -> "xbox" ou "ps", escolhido pela pessoa
var mapas := {}                # chave do controle -> botoes ensinados (veja traduz)
var perguntados := {}          # chaves que ja viram a pergunta nesta sessao
var estranhos := {}            # aparelho -> true: o jogo nao conhece a ordem dos botoes dele
var cru := {}                  # aparelho -> {eixo: valor} como o controle manda
var ensina_cb := Callable()    # enquanto ensina: recebe (aparelho, "b" ou "a", numero, valor) e nada mais anda
var captando := ""             # "", "tecla" ou "botao"
var capta_cb: Callable


func prepara() -> void:
	process_priority = 100          # depois do main: limpa os apertos ja lidos
	process_physics_priority = 100
	for k in PADROES:
		m.aj.registra(k, PADROES[k])
	m.aj.mudou.connect(func(k: String) -> void:
		if k == "" or k.begins_with("ctl_"):
			rele())
	rele.call_deferred()  # aj.carrega() roda no mesmo _ready, antes disto
	Input.joy_connection_changed.connect(_joy)
	for d in Input.get_connected_joypads():
		_joy(d, true)


# ================================================================== ajustes guardados

## Rele e valida os ajustes. Roda sozinho depois de carregar e a cada mudanca de uma chave ctl_.
func rele() -> void:
	var t := [_mapa(m.aj.v("ctl_teclas_1"), TECLAS_PADRAO[0], "tecla"), _mapa(m.aj.v("ctl_teclas_2"), TECLAS_PADRAO[1], "tecla")]
	teclas = t if not _repete(t) else TECLAS_PADRAO.duplicate(true)
	for p in 2:
		var b := _mapa(m.aj.v("ctl_botoes_%d" % (p + 1)), BOTOES_PADRAO, "botao")
		botoes[p] = b if not _repete([b]) else BOTOES_PADRAO.duplicate(true)
	zona = clampf(_num(m.aj.v("ctl_zona"), 0.3), 0.1, 0.6)
	vibracao = clampi(int(_num(m.aj.v("ctl_vibra"), 80)), 0, 100)
	var pu: Variant = m.aj.v("ctl_pulo")
	pulo_analogico = pu if pu is bool else true
	var ic: Variant = m.aj.v("ctl_icones")
	icones = ic if ic is String and ic in ICONES else "auto"
	dupla_modo = clampi(int(_num(m.aj.v("ctl_dupla"), 0)), 0, 2)
	var ti: Variant = m.aj.v("ctl_tipos")
	tipos = {}
	if ti is Dictionary:
		for k in ti:
			if ti[k] is String and ti[k] in ICONES:
				tipos[k] = ti[k]
	var ma: Variant = m.aj.v("ctl_mapas")
	mapas = {}
	if ma is Dictionary:
		for k in ma:
			if _mapa_serve(ma[k]):
				mapas[k] = ma[k]
	marca = ""  # obriga a redesenhar as dicas


func _num(x: Variant, padrao: float) -> float:
	return float(x) if (x is float or x is int) and is_finite(float(x)) else padrao


func _mapa(x: Variant, padrao: Dictionary, tipo: String) -> Dictionary:
	var r := padrao.duplicate(true)
	if not x is Dictionary:
		return r
	for a in r:
		var l: Variant = x.get(a)
		if not l is Array or l.is_empty() or l.size() > 3:
			continue
		var ok := true
		for c in l:
			ok = ok and c is int and proibido(tipo, c) == ""
		if ok:
			r[a] = l.duplicate()
	return r


## Botoes ensinados: {"b": {numero: codigo}, "a": [[eixo, solto, apertado, codigo]...], "x": [eixo, solto, apertado], "y": idem}
func _mapa_serve(x: Variant) -> bool:
	if not x is Dictionary or not x.get("b") is Dictionary or not x.get("a") is Array:
		return false
	for k in x.b:
		if not k is int or not x.b[k] is int:
			return false
	var eixos: Array = x.a.duplicate()
	for k in ["x", "y"]:
		if x.has(k):
			eixos.append(x[k])
	for e in eixos:
		if not e is Array or e.size() < 3 or e in x.a and e.size() != 4:
			return false
		for n in e:
			if not (n is int or n is float) or not is_finite(float(n)):
				return false
		if absf(e[2] - e[1]) < 0.3:
			return false
	return true


func _repete(mapas: Array) -> bool:
	var vistos := {}
	for mp in mapas:
		for a in mp:
			for c in mp[a]:
				if vistos.has(c):
					return true
				vistos[c] = true
	return false


## Por que este botao nao pode virar golpe ("" = pode).
func proibido(tipo: String, c: int) -> String:
	if tipo == "tecla":
		if c in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			return "ESC e ENTER são do menu."
		if c <= 0 or c in [KEY_META, KEY_PRINT, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK, KEY_F4, KEY_F11]:
			return "Essa tecla é do Windows ou do jogo."
		return ""
	if c in DPAD:
		return "O direcional é fixo: anda, pula e defende."
	if c in [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]:
		return "Esse botão é do menu."
	return "" if c in [LT, RT] or c >= 0 and c <= 20 else "Esse botão não serve."


## Troca o botao de uma acao. Se ele ja era de outra, as duas trocam. Devolve o nome da outra acao, ou "".
func remapeia(tipo: String, p: int, acao: String, c: int) -> String:
	var mapas: Array = (teclas if tipo == "tecla" else botoes).duplicate(true)
	var velho: Array = mapas[p][acao]
	var outra := ""
	for q in ([0, 1] if tipo == "tecla" else [p]):  # o teclado e um so para os dois jogadores
		for a in mapas[q]:
			if (q != p or a != acao) and c in mapas[q][a]:
				mapas[q][a].erase(c)
				mapas[q][a].push_front(velho[0])
				outra = NOMES[a] + (" do P%d" % (q + 1) if q != p else "")
	mapas[p][acao] = [c]
	for q in 2:
		m.aj.muda("ctl_%s_%d" % ["teclas" if tipo == "tecla" else "botoes", q + 1], mapas[q])
	return outra


func restaura(tipo: String, p: int) -> void:
	if tipo == "tecla":  # as duas metades: restaurar so uma poderia repetir teclas da outra
		for q in 2:
			m.aj.muda("ctl_teclas_%d" % (q + 1), TECLAS_PADRAO[q].duplicate(true))
	else:
		m.aj.muda("ctl_botoes_%d" % (p + 1), BOTOES_PADRAO.duplicate(true))


## Espera um botao: cb(codigo), ou cb(-1) se cancelou com ESC ou START. Enquanto isso os menus nao recebem nada.
func captura(tipo: String, cb: Callable) -> void:
	captando = tipo
	capta_cb = cb


func solta_captura() -> void:
	captando = ""


# ================================================================== aparelhos

func _joy(dev: int, on: bool) -> void:
	if on:
		_registra(dev)
		var guid := Input.get_joy_guid(dev)
		# volta para o jogador que era dele: mesmo numero e modelo, depois mesmo modelo, depois qualquer um
		var melhor := -1
		var nota := 0
		for i in 2:
			if caiu[i].is_empty():
				continue
			var n := 1 + int(caiu[i].guid == guid) * 2 + int(caiu[i].dev == dev)
			if n > nota:
				nota = n
				melhor = i
		if melhor >= 0 and not dev in vaga:
			vaga[melhor] = dev
			if caiu[melhor].ultimo:
				ultimo = dev
			caiu[melhor] = {}
		return
	var p := jogador_de(dev)
	var usava := ultimo == dev
	apertado.erase(dev)
	cru.erase(dev)
	estranhos.erase(dev)
	engolido.erase(dev)
	eixo.erase(dev)
	rep.erase(dev)
	vib_fim.erase(dev)
	var i := vaga.find(dev)
	if i >= 0:
		vaga[i] = TECLADO
		caiu[i] = {"dev": dev, "guid": modelo[dev].guid, "ultimo": usava}
	if usava:
		ultimo = TECLADO
	if p >= 0 and (dupla() or usava):
		trava = Time.get_ticks_msec() + 500  # quem estava batendo nao fecha a pausa sem querer
		desconectou.emit(p)


## Modelo do controle: dois iguais dividem o tipo e os botoes ensinados.
func chave(dev: int) -> String:
	return "%s|%s" % [modelo[dev].guid if modelo.has(dev) else "", nomes.get(dev, "")]


## Controle em uso que ainda nao disse se e Xbox ou PlayStation, ou -1.
func falta_tipo() -> int:
	for d in vaga:
		if d != TECLADO and not tipos.has(chave(d)) and not perguntados.has(chave(d)):
			return d
	return -1


func define_tipo(dev: int, fam: String) -> void:
	if dev == TECLADO:  # sem controle ligado: vale para qualquer um
		m.aj.muda("ctl_icones", fam)
		return
	var t := tipos.duplicate()
	t[chave(dev)] = fam
	m.aj.muda("ctl_tipos", t)
	m.aj.muda("ctl_icones", "auto")


## Guarda (ou esquece, com mapa vazio) os botoes ensinados deste modelo.
func define_mapa(dev: int, mapa: Dictionary) -> void:
	var t := mapas.duplicate()
	if mapa.is_empty():
		t.erase(chave(dev))
	else:
		t[chave(dev)] = mapa
	m.aj.muda("ctl_mapas", t)
	solta_tudo(dev)


func solta_tudo(dev: int) -> void:
	for d in apertado:
		if d != TECLADO and chave(d) == chave(dev):
			apertado[d].clear()
			eixo[d] = Vector2.ZERO
			rep.erase(d)


func _registra(dev: int) -> void:
	if not apertado.has(dev):
		apertado[dev] = {}
		eixo[dev] = Vector2.ZERO
		nomes[dev] = Input.get_joy_name(dev)
		modelo[dev] = {"guid": Input.get_joy_guid(dev), "vid": int(Input.get_joy_info(dev).get("vendor_id", 0))}
		cru[dev] = {}
		if dev in Input.get_connected_joypads() and not Input.is_joy_known(dev) and _detecta(dev) == "generico":
			estranhos[dev] = true


## A pessoa mexeu de verdade neste aparelho (botao, ou eixo alem da metade).
func _usou(dev: int) -> void:
	ultimo = dev
	if dev != TECLADO and not dev in vaga:
		for i in 2:
			if vaga[i] == TECLADO:
				vaga[i] = dev
				caiu[i] = {}
				return


## Dois jogadores escolhendo ou lutando agora.
func dupla() -> bool:
	return (m.game_mode == Modo.DOIS or m.torneio and m.torneio.n == 2 or m.equipe and m.equipe.n == 2) and m.mode in ["select", "stage", "fight", "results"]


## Controle do jogador p nas partidas de dois, ou TECLADO.
func controle_de(p: int) -> int:
	if dupla_modo == 2:
		return TECLADO
	return vaga[1 - p] if dupla_modo == 1 else vaga[p]


## De quem e este aparelho: 0, 1 ou -1 (terceiro controle).
func jogador_de(dev: int) -> int:
	if not dupla():
		return 0
	for p in 2:
		if dev != TECLADO and controle_de(p) == dev:
			return p
	return -1


## Metades do teclado que o jogador p usa. Quem nao tem controle fica com o teclado inteiro se o outro tiver.
func metades(p: int) -> Array:
	if not dupla():
		return [0, 1]
	var eu := controle_de(p) != TECLADO
	var outro := controle_de(1 - p) != TECLADO
	if eu == outro:
		return [p]
	return [] if eu else [p, 1 - p]


func familia(dev: int) -> String:
	if dev == TECLADO:
		return "teclado"
	if icones != "auto":
		return icones
	return tipos.get(chave(dev), _detecta(dev))


func _detecta(dev: int) -> String:
	var n: String = str(nomes.get(dev, "")).to_lower()
	var marca_id: int = modelo[dev].vid if modelo.has(dev) else 0
	for f in [["xbox", ["xbox", "xinput", "x-box", "360"], 0x045e], ["ps", ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5", "wireless controller"], 0x054c],
			["nintendo", ["nintendo", "switch", "joy-con", "joycon", "pro controller"], 0x057e]]:
		if marca_id == f[2]:
			return f[0]
		for t in f[1]:
			if t in n:
				return f[0]
	return "xbox" if n == "" else "generico"


## Aparelho que o jogador p esta usando: teclado, xbox, ps, nintendo ou generico.
func aparelho_de(p: int) -> String:
	return familia(controle_de(p) if dupla() else ultimo)


# ================================================================== entrada crua

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		if not ev.echo:
			_muda(TECLADO, ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode, ev.pressed)
	elif ev is InputEventJoypadButton:
		_registra(ev.device)
		if ensina_cb.is_valid():
			ensina_cb.call(ev.device, "b", ev.button_index, 1.0 if ev.pressed else 0.0)
			return
		var mp: Dictionary = mapas.get(chave(ev.device), {})
		if mp.is_empty():
			_muda(ev.device, ev.button_index, ev.pressed)
		elif mp.b.has(ev.button_index):
			_muda(ev.device, mp.b[ev.button_index], ev.pressed)
	elif ev is InputEventJoypadMotion:
		_registra(ev.device)
		cru[ev.device][ev.axis] = ev.axis_value
		if ensina_cb.is_valid():
			ensina_cb.call(ev.device, "a", ev.axis, ev.axis_value)
			return
		var mp: Dictionary = mapas.get(chave(ev.device), {})
		if not mp.is_empty():
			_eixo_ensinado(ev.device, mp, ev.axis, ev.axis_value)
			return
		if absf(ev.axis_value) > 0.5 and ev.axis <= JOY_AXIS_RIGHT_Y and not ultimo == ev.device:
			_usou(ev.device)
		match ev.axis:
			JOY_AXIS_LEFT_X: eixo[ev.device].x = ev.axis_value
			JOY_AXIS_LEFT_Y: eixo[ev.device].y = ev.axis_value
			JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
				var c: int = 100 + ev.axis
				_muda(ev.device, c, ev.axis_value > (0.3 if apertado[ev.device].has(c) else 0.5))


## Eixo de um controle ensinado: vira analogico esquerdo ou botao, medido entre solto e apertado.
func _eixo_ensinado(dev: int, mp: Dictionary, qual: int, val: float) -> void:
	for k in ["x", "y"]:
		if mp.has(k) and mp[k][0] == qual:
			var t := clampf((val - mp[k][1]) / (mp[k][2] - mp[k][1]), -1.0, 1.0)
			if k == "x":
				eixo[dev].x = t
			else:
				eixo[dev].y = t
			if absf(t) > 0.5 and ultimo != dev:
				_usou(dev)
	for e in mp.a:
		if e[0] == qual:
			_muda(dev, e[3], (val - e[1]) / (e[2] - e[1]) > (0.3 if apertado[dev].has(e[3]) else 0.5))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:  # soltar fora da janela nao avisa
		for d in apertado:
			apertado[d].clear()
		for d in eixo:
			eixo[d] = Vector2.ZERO
		rep.clear()


func _muda(dev: int, c: int, on: bool) -> void:
	var ap: Dictionary = apertado[dev]
	if on == ap.has(c):
		return
	if not on:
		ap.erase(c)
		if engolido.has(dev):
			engolido[dev].erase(c)
		return
	ap[c] = true
	if dev == TECLADO or c < AN:  # folga do analogico nao conta como uso
		_usou(dev)
	if captando != "":
		if c == KEY_ESCAPE if dev == TECLADO else c == JOY_BUTTON_START:
			captando = ""
			capta_cb.call(-1)
		elif c < AN if dev != TECLADO else true:
			if captando == ("tecla" if dev == TECLADO else "botao"):
				capta_cb.call(c)
		return
	novos_m.append([dev, c])
	if _lutando():
		novos_l.append([dev, c])


## Analogico vira direcoes, com folga entre apertar e soltar para nao tremer no limite.
func _analogicos() -> void:
	for d in eixo:
		var v: Vector2 = eixo[d]
		var a := v.abs()
		var ap: Dictionary = apertado[d]
		for i in 4:
			var na_dir: float = v.x * DIRS[i].x + v.y * DIRS[i].y
			var lado := a.y if i < 2 else a.x
			var ja: bool = ap.has(AN + i)
			# cima pede inclinacao funda e quase vertical: andar na diagonal nao pula
			var lim: float = zona if i < 2 else maxf(0.62, zona + 0.15) if i == 2 else maxf(0.45, zona + 0.1)
			var razao: float = 0.4 if i < 2 else 0.9
			_muda(d, AN + i, na_dir >= lim * (0.7 if ja else 1.0) and na_dir >= lado * razao * (0.75 if ja else 1.0))
			ja = ap.has(ANM + i)
			_muda(d, ANM + i, na_dir >= (0.35 if ja else maxf(0.55, zona)) and (ja and a[1 - i / 2] < na_dir * 1.6 or na_dir > lado))


func _lutando() -> bool:
	return m.mode == "fight" and not m.paused and m.tela == null


func _process(_delta: float) -> void:
	_calcula()  # main ja leu; se nao leu, a repeticao continua andando
	novos_m.clear()
	var agora := _lutando()
	if agora != na_luta:
		na_luta = agora
		rep.clear()
		novos_l.clear()
		if agora:  # o botao que confirmou no menu nao vira golpe, pulo nem defesa
			for d in apertado:
				var e := {}
				for c in apertado[d]:
					if d == TECLADO and not c in [KEY_W, KEY_S, KEY_A, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] or d != TECLADO and c < AN and not c in DPAD:
						e[c] = true
				engolido[d] = e
		elif m.mode == "results":
			trava = Time.get_ticks_msec() + 500
	var nova := "%s %s %s %s" % [aparelho_de(0), aparelho_de(1), metades(0), metades(1)]
	if nova != marca:
		marca = nova
		aparelho = aparelho_de(0)
		usando_controle = aparelho != "teclado"
		mudou_aparelho.emit()


func _physics_process(_delta: float) -> void:
	novos_l.clear()


# ================================================================== menus

## Le os menus uma vez por quadro, um resultado por grupo: metades do teclado ("k0", "k1") e cada controle.
func _calcula() -> void:
	var q := Engine.get_process_frames()
	if q == nav_quadro:
		return
	nav_quadro = q
	_analogicos()
	nav_grupo.clear()
	var agora := Time.get_ticks_msec()
	for d in apertado:
		for g in (["k0", "k1"] if d == TECLADO else [d]):
			var mapa: Dictionary = MENU_B if d != TECLADO else MENU_T[0 if g is String and g == "k0" else 1]
			var r := {"dir": Vector2i.ZERO, "ok": false, "back": false, "extra": false, "aba": 0, "pausa": false}
			for n in novos_m:
				if n[0] != d:
					continue
				var i := _dir_menu(mapa, d, n[1])
				if i >= 0:
					r.dir = DIRS[i]
					rep[g] = {"i": i, "prox": agora + int(ATRASO * 1000)}
				for b in ["ok", "back", "extra"]:
					r[b] = r[b] or n[1] in mapa[b] and agora >= trava
				r.pausa = r.pausa or n[1] in mapa.pausa
				r.aba += int(n[1] in mapa.aba_d) - int(n[1] in mapa.aba_e)
			if r.dir == Vector2i.ZERO and rep.has(g):
				var segura := false
				for c in apertado[d]:
					segura = segura or _dir_menu(mapa, d, c) == rep[g].i
				if not segura:
					rep.erase(g)
				elif agora >= rep[g].prox:
					r.dir = DIRS[rep[g].i]
					rep[g].prox = agora + int(REPETE * 1000)
			nav_grupo[g] = r


func _dir_menu(mapa: Dictionary, d: int, c: int) -> int:
	if d == TECLADO:
		return mapa.dir.find(c)
	return c - ANM if c >= ANM else DPAD.find(c)


func _grupos(quem: int) -> Array:
	if quem < 0 or not dupla():
		return nav_grupo.keys()
	var l := []
	for k in metades(quem):
		l.append("k%d" % k)
	if controle_de(quem) != TECLADO:
		l.append(controle_de(quem))
	return l


## Menus. quem = -1 qualquer jogador, 0 ou 1 um deles. Vale so no quadro em que apertou; segurar a direcao repete.
## dir: Vector2i   ok, back, extra: bool   aba: -1, 0 ou 1 (LB/RB, Q/E)
func nav(quem := -1) -> Dictionary:
	_calcula()
	var r := {"dir": Vector2i.ZERO, "ok": false, "back": false, "extra": false, "aba": 0}
	for g in _grupos(quem):
		if not nav_grupo.has(g):
			continue
		var n: Dictionary = nav_grupo[g]
		if r.dir == Vector2i.ZERO:
			r.dir = n.dir
		for b in ["ok", "back", "extra"]:
			r[b] = r[b] or n[b]
		r.aba = clampi(r.aba + n.aba, -1, 1)
	return r


## Um controle de botoes desconhecidos apertou qualquer coisa: a capa aceita, senao ele nao passaria dela.
func estranho_apertou() -> bool:
	for n in novos_m:
		if n[1] < AN and estranhos.has(n[0]) and not mapas.has(chave(n[0])):
			return true
	return false


## Quem apertou pausa neste quadro: 0, 1 ou -1.
func pausa() -> int:
	_calcula()
	for g in nav_grupo:
		if nav_grupo[g].pausa:
			if not dupla():
				return 0
			if g is String:
				return 1 if metades(0).is_empty() else 0
			return maxi(0, jogador_de(g))
	return -1


# ================================================================== luta

## Pares [aparelho, mapa] que comandam o jogador p.
func _fontes(p: int) -> Array:
	var l := []
	if not dupla():
		if p == 0:
			l = [[TECLADO, teclas[0]], [TECLADO, teclas[1]]]
			for d in apertado:
				if d != TECLADO:
					l.append([d, botoes[0]])
		return l
	for k in metades(p):
		l.append([TECLADO, teclas[k]])
	if controle_de(p) != TECLADO:
		l.append([controle_de(p), botoes[p]])
	return l


func _serve(d: int, mapa: Dictionary, acao: String, c: int) -> bool:
	if c in mapa.get(acao, []):
		return true
	var i := ACOES.find(acao)
	if d == TECLADO or i > 3:
		return false
	return c == DPAD[i] or c == AN + i and (i != 2 or pulo_analogico)


func _segura(fontes: Array, acao: String) -> bool:
	for f in fontes:
		for c in apertado.get(f[0], {}):
			if _serve(f[0], f[1], acao, c) and not engolido.get(f[0], {}).has(c):
				return true
	return false


func _apertou(fontes: Array, acao: String) -> bool:
	for n in novos_l:
		for f in fontes:
			if f[0] == n[0] and _serve(f[0], f[1], acao, n[1]):
				return true
	return false


## Entrada de luta do jogador p.
func luta(p: int) -> Dictionary:
	_analogicos()
	var fo := _fontes(p)
	var x := float(_segura(fo, "right")) - float(_segura(fo, "left"))
	# dois toques rapidos na mesma direcao: avanco ou recuo
	var dash := 0
	var now := Time.get_ticks_msec() / 1000.0
	for k in 2:
		if _apertou(fo, ["left", "right"][k]):
			if now - tap_t[p][k] < 0.28:
				dash = [-1, 1][k]
				tap_t[p][k] = -9.0
			else:
				tap_t[p][k] = now
			tap_t[p][1 - k] = -9.0
	var eu: Fighter = m.fighters[p] if p < m.fighters.size() else null
	if _apertou(fo, "avanco"):
		dash = int(x) if x != 0.0 else eu.facing if eu else 1
	var guard := _segura(fo, "down")
	# modo Equipe: baixo + avanco (o botao, ou dois toques para a frente) chama o companheiro
	var ajuda: bool = m.equipe != null and guard and dash != 0 and (_apertou(fo, "avanco") or eu != null and dash == eu.facing)
	var light := _apertou(fo, "light")
	var dois := _apertou(fo, "special2")
	# no ar nao ha agarrao: baixo + fraco continua sendo o golpe aereo
	var agarra: bool = guard and light and not (eu and eu.position.y > 0.0 and eu.state in [Estado.JUMP, Estado.ATTACK])
	return {
		"dash": dash,
		"ajuda": ajuda,
		"throw": _apertou(fo, "throw") or agarra,
		"x": x,
		"jump": _apertou(fo, "up"),
		"block": guard or dois,         # segunda habilidade = defesa + habilidade
		"late": dois and not guard,     # e esse toque de defesa nao conta como Hora Perdida
		"light": light and not agarra,
		"heavy": _apertou(fo, "heavy"),
		"special": _apertou(fo, "special") or dois,
		"ult": _apertou(fo, "ult"),
	}


# ================================================================== nomes e icones

const FACE := {"xbox": ["A", "B", "X", "Y"], "generico": ["A", "B", "X", "Y"], "ps": ["✕", "○", "□", "△"], "nintendo": ["B", "A", "Y", "X"], "mudo": ["", "", "", ""]}
const OUTROS := {  # BACK, GUIDE, START, L3, R3, LB, RB, LT, RT
	"xbox": ["VIEW", "XBOX", "MENU", "LS", "RS", "LB", "RB", "LT", "RT"], "generico": ["SELECT", "HOME", "START", "L3", "R3", "LB", "RB", "LT", "RT"],
	"mudo": ["", "", "", "", "", "1", "1", "2", "2"],
	"ps": ["SHARE", "PS", "OPTIONS", "L3", "R3", "L1", "R1", "L2", "R2"], "nintendo": ["–", "HOME", "+", "LS", "RS", "L", "R", "ZL", "ZR"]}
const TECLA_NOME := {KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓", KEY_SPACE: "ESPAÇO", KEY_ENTER: "ENTER", KEY_KP_ENTER: "ENTER", KEY_ESCAPE: "ESC",
	KEY_BACKSPACE: "APAGAR", KEY_TAB: "TAB", KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_DELETE: "DEL", KEY_INSERT: "INS", KEY_HOME: "HOME", KEY_END: "END",
	KEY_PAGEUP: "PG↑", KEY_PAGEDOWN: "PG↓", KEY_KP_ADD: "Num+", KEY_KP_SUBTRACT: "Num-", KEY_KP_MULTIPLY: "Num*", KEY_KP_DIVIDE: "Num/", KEY_KP_PERIOD: "Num,"}


func nome_tecla(k: int) -> String:
	if TECLA_NOME.has(k):
		return TECLA_NOME[k]
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return "Num%d" % (k - KEY_KP_0)
	if k >= KEY_SPECIAL:
		return OS.get_keycode_string(k).to_upper()
	var r := 0
	if DisplayServer.get_name() != "headless":  # letra escrita nesta tecla no teclado da pessoa
		r = DisplayServer.keyboard_get_label_from_physical(k)
	return String.chr(r if r > 32 and r < KEY_SPECIAL else k).to_upper()


func nome_botao(c: int, fam: String) -> String:
	if c <= 3:
		return FACE[fam][c]
	if c in DPAD:
		return ["↑", "↓", "←", "→"][c - 11]
	if c >= LT:
		return OUTROS[fam][c - LT + 7]
	return OUTROS[fam][c - 4] if c <= 10 else "P%d" % (c - 15) if c >= 16 and c <= 19 else "EXTRA" if c == 15 else "TOQUE"


func peca(c: int, fam: String) -> Dictionary:
	return {"k": "tecla", "v": nome_tecla(c)} if fam == "teclado" else {"k": "botao", "c": c, "v": nome_botao(c, fam)}


## Desenhos de uma acao no aparelho do jogador p. fam forca um aparelho; metade forca uma metade do teclado.
## Alem das acoes de menu e de luta, aceita: low, fwd, dash e os passos dos desafios (light1, air, air3...).
func pecas(acao: String, p := 0, fam := "", metade := -1) -> Array:
	if fam == "":
		fam = aparelho_de(p)
	var tec := fam == "teclado"
	if metade < 0:
		metade = p if dupla() else 0
	acao = {"light1": "light", "light2": "light", "light3": "light", "air2": "light", "air3": "heavy"}.get(acao, acao)
	match acao:
		"dir":
			return [{"k": "tecla", "v": "WASD" if metade == 0 else "SETAS"}] if tec else [{"k": "dir", "v": -1}]
		"aba":
			return [peca(MENU_T[metade].aba_e[0], fam), peca(MENU_T[metade].aba_d[0], fam)] if tec else [peca(JOY_BUTTON_LEFT_SHOULDER, fam), peca(JOY_BUTTON_RIGHT_SHOULDER, fam)]
		"ok", "back", "extra", "pausa":
			var l: Array = MENU_T[metade][acao] if tec else MENU_B[acao]
			return [peca(l[0] if not l.is_empty() else MENU_T[0][acao][0], fam)]
		"low":
			return pecas("down", p, fam, metade) + [{"k": "mais"}] + pecas("heavy", p, fam, metade)
		"ex1", "ex2":
			return pecas("special" if acao == "ex1" else "special2", p, fam, metade) + [{"k": "mais"}] + pecas("heavy", p, fam, metade)
		"ajuda":
			return pecas("down", p, fam, metade) + [{"k": "mais"}] + pecas("avanco", p, fam, metade)
		"desperta":
			return pecas("down", p, fam, metade) + [{"k": "mais"}] + pecas("ult", p, fam, metade)
		"fwd":
			return pecas("right", p, fam, metade) + [{"k": "mais"}] + pecas("heavy", p, fam, metade)
		"tras":  # golpe de assinatura ("back" ja e o voltar dos menus)
			return pecas("left", p, fam, metade) + [{"k": "mais"}] + pecas("heavy", p, fam, metade)
		"dash":
			return pecas("right", p, fam, metade) + pecas("right", p, fam, metade)
		"air":
			return pecas("up", p, fam, metade) + pecas("light", p, fam, metade)
	if tec:
		return [peca(teclas[metade][acao][0], fam)] if teclas[metade].has(acao) else [{"k": "tecla", "v": acao}]
	if acao in ["left", "right"]:
		return [{"k": "dir", "v": ACOES.find(acao)}]
	var bp: Dictionary = botoes[p if dupla() else 0]
	return [peca(bp[acao][0], fam)] if bp.has(acao) else [{"k": "tecla", "v": acao}]


## Nome do botao no aparelho em uso. Acoes: dir ok back aba extra pausa left right up down light heavy special special2 ult throw avanco low fwd dash.
func texto(acao: String, p := 0) -> String:
	var t := ""
	for x in pecas(acao, p):
		var v: String = " + " if x.k == "mais" else ["direcional", "←", "→", "↑", "↓"][x.v + 1] if x.k == "dir" else x.v
		t += (" " if t != "" and x.k != "mais" and not t.ends_with(" ") else "") + v
	return t.replace(" ", "/") if acao == "aba" else t


## Icones de uma acao, desenhados por codigo. Trocam sozinhos com o aparelho. A largura sai em .size.x
func icone(pai: Control, acao: String, pos: Vector2, alt := 32.0, p := 0) -> ControleIcone:
	var i := ControleIcone.new()
	i.ctl = self
	i.acao = acao
	i.jogador = p
	i.alt = alt
	i.position = pos
	pai.add_child(i)
	i.refaz()
	return i


## De quem sao os botoes mostrados nos menus: de quem pausou, ou do jogador 1.
func leitor() -> int:
	return m.pausa_quem if m.paused else 0


## Linha de dicas centralizada, que se redesenha quando o aparelho muda. lista: [["ok", "confirma"], ...]
func dicas(pai: Control, lista: Array, y: float) -> Control:
	var l := LinhaDicas.new()
	l.ctl = self
	l.lista = lista
	l.position = Vector2(0, y)
	l.size = Vector2(1600, 30)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	l.refaz()
	mudou_aparelho.connect(l.refaz)
	return l


class LinhaDicas extends Control:
	var ctl: Controle
	var lista: Array
	var fundo := false  # faixa escura atras, para ler por cima da luta
	var largo := 0.0

	func _draw() -> void:
		if fundo:
			var a := 800.0 - largo * 0.5 - 22.0
			var b := 1600.0 - a
			draw_colored_polygon(PackedVector2Array([Vector2(a, -5), Vector2(b, -5), Vector2(b - 12, 33), Vector2(a - 12, 33)]), Color(0.02, 0.04, 0.08, 0.72))

	func refaz() -> void:
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var x := 0.0
		for d in lista:
			var ic := ctl.icone(self, d[0], Vector2(x, -2.0), 32.0, ctl.leitor())
			x += ic.size.x + 9.0
			ctl.m.lbl(self, d[1], 20, Vector2(x, 0), Color(0.92, 0.95, 1.0))
			x += ctl.m.font.get_string_size(d[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 38.0
		for c in get_children():
			c.position.x += roundf((1600.0 - x + 38.0) * 0.5)
		largo = x - 38.0
		queue_redraw()


# ================================================================== vibracao

## tipo: "leve", "forte", "defesa", "perfeita", "suprema", "ko". So vibra se o jogador p usa controle.
func vibrar(p: int, tipo: String) -> void:
	var d: int = controle_de(p) if dupla() else ultimo if p == 0 else TECLADO
	if d != TECLADO:
		vibra_em(d, tipo)


func vibra_em(d: int, tipo: String) -> void:
	if vibracao <= 0 or not VIBRA.has(tipo):
		return
	var v: Array = VIBRA[tipo]
	var peso: float = v[0] + v[1]
	var agora := Time.get_ticks_msec()
	if vib_fim.has(d) and agora < vib_fim[d][0] and peso < vib_fim[d][1]:  # a fraca nao corta a forte
		return
	vib_fim[d] = [agora + int(v[2] * 1000.0), peso]
	var f := vibracao / 100.0
	vib_log.append([d, tipo])
	if vib_log.size() > 20:
		vib_log.pop_front()
	Input.start_joy_vibration(d, v[0] * f, v[1] * f, v[2])
