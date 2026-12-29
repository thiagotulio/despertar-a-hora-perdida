class_name QualidadeAuto
extends Node
## Qualidade geral "Automática": mede a placa de vídeo na primeira luta e guarda a maior qualidade que cabe em
## 60 quadros com folga. Depois de decidir, nao mexe mais, a nao ser que a tela fique bem maior.
## Usa o tempo de desenho da placa, e nao os FPS: com sincronizacao vertical os FPS nao mostram a folga.

enum {FORA, MEDINDO, PRONTA}   # valores de "qualidade_auto", guardados nos ajustes
const ALTA := 2
const CABE := 10.0     # ms por quadro tipico (60 quadros dao 16,7, e golpes cheios de efeito pesam mais): acima disso, desce
const SOBRA := 3.5     # Alta abaixo disso: a Ultra, que pesa ate 2,8 vezes mais, deve caber
const LENTO := 16.7    # ja esta perdendo quadros: desce na hora, sem esperar o round acabar
const TEMPO := 4.0     # segundos de luta medidos em cada qualidade
const MINIMO := 60     # quadros medidos
const PULA := 0.6      # segundos ignorados depois de cada troca

var aj: Ajustes
var ms: Array[float] = []
var t := 0.0
var pula := PULA
var alvo := -1           # qualidade decidida, a espera do intervalo entre rounds
var desceu := false      # ja se mostrou pesado: nao tenta subir
var ligado := false
var falso := Callable()  # testes: recebe a qualidade e devolve os ms


func recomeca() -> void:
	ms.clear()
	t = 0.0
	pula = PULA
	alvo = -1


func _process(delta: float) -> void:
	var m := aj.m
	var na_luta: bool = m.mode == "fight" and not m.paused and (m.auto_mode == "" or falso.is_valid()) and DisplayServer.get_name() != "headless"
	if na_luta and aj.v("qualidade_auto") == PRONTA and _pixels() > aj.v("auto_pixels") * 1.3:
		aj.liga_auto()  # a tela cresceu desde a medida
	var mede: bool = na_luta and aj.v("qualidade_auto") == MEDINDO
	if mede != ligado:
		ligado = mede
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), mede)
		pula = PULA
	if not mede:
		return
	if m.round_state != "fight":
		if alvo >= 0 and m.round_state == "intro":  # no nocaute a troca travava o golpe final: refaz os desenhos de tudo
			_troca(alvo)
		return
	if alvo >= 0 or not (aj.foco or falso.is_valid()):
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	if pula > 0.0:
		pula -= real
		return
	t += real
	var q := aj.qualidade()
	ms.append(falso.call(q) if falso.is_valid() else RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if t >= TEMPO and ms.size() >= MINIMO:
		_decide(q)


func _decide(q: int) -> void:
	ms.sort()
	var meio := ms[ms.size() / 2]  # mediana: engasgos e outros programas usando a placa nao contam
	recomeca()
	if meio > CABE and q > 0 and q <= 3:
		desceu = true
		if meio > LENTO:
			_troca(q - 1)
		else:
			alvo = q - 1
	elif q == ALTA and not desceu and meio > 0.0 and meio < SOBRA:
		alvo = q + 1
	else:  # coube, ou a placa nao informa o tempo (0): fica como esta
		aj.valores.qualidade_auto = PRONTA
		aj.valores.auto_pixels = _pixels()
		desceu = false
		aj.salva()
		aj.mudou.emit("qualidade")


func _troca(q: int) -> void:
	aj.poe_qualidade(q)
	recomeca()


func _pixels() -> int:
	var s := get_window().size
	return s.x * s.y
