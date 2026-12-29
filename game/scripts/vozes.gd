class_name Vozes
extends Node
## Vozes dos lutadores: gritos na luta e falas nas telas. Cada um tem um canal so: a fala mais importante corta a outra.
## Os arquivos saem de ferramentas/gera_vozes_ia.mjs (timbres em ferramentas/vozes_ia.json).

const TODAS := ["a1", "a2", "a3", "f1", "forte2", "d1", "d2", "d3", "ko", "desp", "sp1", "sp2", "ult"]
const PESO := {"a": 1, "d": 2, "f": 3, "sp": 4, "ult": 5, "desp": 5, "ko": 6}

var m: Jogo
var bocas: Array = []      # um canal por lutador
var peso := [0, 0]
var espera := [0.0, 0.0]   # descanso entre gritos comuns
var ultimo := ["", ""]
var tela: AudioStreamPlayer
var fila: Array = []
var sons := {}
var sorte := RandomNumberGenerator.new()  # separado, para nao mexer nas lutas com semente
var conta := {}            # quantas vezes cada tipo tocou, para os testes


func _init(g: Jogo) -> void:
	m = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "Vozes"
		add_child(p)
		bocas.append(p)
	tela = bocas.pop_back()
	tela.finished.connect(_proxima)


func som(id: String, n: String) -> AudioStream:
	var k := id + "_" + n
	if not sons.has(k):
		var c := "res://assets/audio/vozes/%s.wav" % k
		sons[k] = load(c) if ResourceLoader.exists(c) else null
	return sons[k]


## Carrega antes da luta, para nao engasgar no primeiro grito.
func prepara(ids: Array) -> void:
	for id in ids:
		for n in TODAS:
			som(id, n)


func _process(delta: float) -> void:
	for p in 2:
		espera[p] = maxf(0.0, espera[p] - delta)


func _diz(f: Fighter, n: String, tipo: String, db := 0.0) -> void:
	var p: int = f.pid
	if p > 1:
		return
	var boca: AudioStreamPlayer = bocas[p]
	if boca.playing and PESO[tipo] < peso[p]:
		return
	var s := som(f.data.id, n)
	if s == null:
		return
	peso[p] = PESO[tipo]
	ultimo[p] = n
	conta[tipo] = conta.get(tipo, 0) + 1
	boca.stream = s
	boca.volume_db = db
	# no espelho, o segundo lutador fala um pouco mais grave
	var igual: bool = p == 1 and f.opp != null and f.opp.data.id == f.data.id
	boca.pitch_scale = (0.93 if igual else 1.0) * (1.0 if tipo in ["sp", "ult"] else sorte.randf_range(0.96, 1.04))
	boca.play()


func _um(p: int, ops: Array) -> String:
	var id: String = m.fighters[p].data.id
	var l := ops.filter(func(x): return x != ultimo[p] and som(id, x) != null)
	if l.is_empty():
		return ops[0]
	return l[sorte.randi() % l.size()]


func golpe(f: Fighter, n: String) -> void:
	match n:
		"special": _diz(f, "sp1", "sp")
		"special2": _diz(f, "sp2", "sp")
		"ult": _diz(f, "ult", "ult", 2.0)
		"heavy", "fwd", "back", "air3", "throw":
			if espera[f.pid] <= 0.0 or n == "throw":
				# a palavra e tempero: aparece menos que o grito
				_diz(f, "forte2" if sorte.randf() < 0.3 else _um(f.pid, ["f1", "a2", "a3"]), "f")
				espera[f.pid] = 0.9
		_:
			if espera[f.pid] <= 0.0 and sorte.randf() < (0.7 if n == "light3" else 0.3):
				_diz(f, _um(f.pid, ["a1", "a2", "a3"]), "a", -2.0)
				espera[f.pid] = 0.7


func dor(f: Fighter, forte: bool) -> void:
	if espera[f.pid] > (0.35 if forte else 0.0):
		return
	_diz(f, "d3" if forte and sorte.randf() < 0.5 else _um(f.pid, ["d1", "d2"]), "d", 0.0 if forte else -2.0)
	espera[f.pid] = 0.9


func cai(f: Fighter) -> void:
	_diz(f, "ko", "ko", 1.0)


func desperta(f: Fighter) -> void:
	_diz(f, "desp", "desp", 1.0)


## Falas de tela, uma depois da outra: [[id, qual], ...]. Corta a anterior.
func fala(lista: Array) -> void:
	fila = lista.duplicate()
	_proxima()


func _proxima() -> void:
	tela.stop()
	while not fila.is_empty():
		var x: Array = fila.pop_front()
		var s := som(x[0], x[1])
		if s:
			conta[x[1]] = conta.get(x[1], 0) + 1
			tela.stream = s
			tela.volume_db = 3.0
			tela.play()
			return


func cala() -> void:
	fila.clear()
	for b in bocas + [tela]:
		b.stop()
