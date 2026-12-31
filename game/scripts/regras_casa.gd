class_name RegrasCasa
extends RefCounted
## Regras da casa (rounds, tempo e vantagem) e o placar da sessao em 2 jogadores.
## So valem em vs CPU, 2 jogadores e CPU x CPU; nos outros modos tudo devolve o padrao.

const OPCOES := {"rounds": [1, 2, 3], "tempo": [60, 99, 0], "vida1": [100, 85, 70, 50], "vida2": [100, 85, 70, 50]}  # tempo 0 = sem limite
const PADRAO := {"rounds": 2, "tempo": 99, "vida1": 100, "vida2": 100}

var m: Jogo
var rec := PADRAO.duplicate()  # o que a pessoa escolheu; vai no save
var placar := [0, 0]
var seq := 0       # vitorias seguidas de seq_de
var seq_de := 0


func _init(jogo: Jogo) -> void:
	m = jogo


func vale() -> bool:
	return m.auto_mode == "" and m.game_mode in [Modo.CPU, Modo.DOIS, Modo.CPU_CPU]


## Valor em uso de uma regra: o escolhido, ou o padrao nos outros modos.
func v(k: String) -> int:
	return rec[k] if vale() else PADRAO[k]


## Do save: so entra o que esta na lista.
func le(x: Variant) -> void:
	rec = PADRAO.duplicate()
	if not x is Dictionary:
		return
	for k in OPCOES:
		var val: Variant = x.get(k)
		if val is int or val is float:
			for o in OPCOES[k]:
				if val == o:
					rec[k] = o


func alvo() -> int:
	return v("rounds")


func sem_limite() -> bool:
	return v("tempo") == 0


## Segundos do relogio (sem limite, ele fica parado no padrao).
func tempo() -> float:
	return m.ROUND_TIME if sem_limite() or not vale() else float(rec.tempo)


func vida(p: int) -> int:
	return v("vida%d" % (p + 1))


func arma(a: Fighter, b: Fighter) -> void:
	for f in [a, b]:
		var pct := vida(f.pid)
		if pct < 100:
			f.max_hp = roundf(f.max_hp * pct / 100.0)
			f.hp = f.max_hp


## Regras que deixam a vitoria facil: a luta fica fora do Registro e das conquistas.
func facilita() -> bool:
	return v("rounds") == 1 or v("vida2") < 100


## So o que foi mudado, em uma linha.
func resumo() -> String:
	var l: Array = []
	if rec.rounds != PADRAO.rounds:
		l.append("1 round" if rec.rounds == 1 else "%d rounds" % rec.rounds)
	if rec.tempo != PADRAO.tempo:
		l.append("sem limite" if rec.tempo == 0 else "%d s" % rec.tempo)
	if rec.vida1 != 100 or rec.vida2 != 100:
		l.append("vida %d%% × %d%%" % [rec.vida1, rec.vida2])
	return "  •  ".join(l)


# ------------------------------------------------------------------ telas

func dica() -> Array:
	return [["aba", "regras"]] if vale() else []


## Botao REGRAS na escolha da arena.
func na_arena() -> void:
	if not vale():
		return
	MenuPecas.painel(m.menu_ui, Rect2(40, 34, 250, 58), m.CYAN, 0.85, false)
	var b := MenuPecas.botao(m.menu_ui, m, "REGRAS", Rect2(40, 34, 250, 58), 32, true)
	b.apontou.connect(func() -> void: b.escolhido = true)
	b.mouse_exited.connect(func() -> void: b.escolhido = false)
	b.clicou.connect(abre)
	var t := resumo()
	if t != "":
		m.lbl(m.menu_ui, t, 20, Vector2(40, 100), Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 470)


func abre() -> void:
	m.sfx("menu_ok")
	m.abre(TelaRegras.new(m.go_stage), "stage")


# ------------------------------------------------------------------ placar

func zera_placar() -> void:
	placar = [0, 0]
	seq = 0


## Fim de luta (main.go_results). Sair no meio nao passa por aqui.
func conta() -> void:
	if m.game_mode != Modo.DOIS or m.match_winner == null:
		return
	var p: int = m.match_winner.pid
	placar[p] += 1
	seq = seq + 1 if p == seq_de else 1
	seq_de = p


func mostra_placar(pai: Control, pos: Vector2) -> void:
	if m.game_mode != Modo.DOIS or placar[0] + placar[1] == 0:
		return
	var w := 360.0
	MenuPecas.painel(pai, Rect2(pos, Vector2(w, 104)), m.CYAN, 0.9, false)
	m.lbl(pai, "PLACAR DA SESSÃO", 17, pos + Vector2(0, 7), MenuPecas.FRACO, HORIZONTAL_ALIGNMENT_CENTER, w, true)
	m.lbl(pai, "J1   %d × %d   J2" % placar, 34, pos + Vector2(0, 30), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, w, true)
	m.lbl(pai, "Jogador %d: %d seguidas" % [seq_de + 1, seq] if seq > 1 else "Jogador %d venceu a última" % (seq_de + 1), 18, pos + Vector2(0, 74), Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_CENTER, w)
