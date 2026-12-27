class_name Historia
extends RefCounted
## Modo historia: dialogos, sequencia de rivais e final.
## Um capitulo do meio acontece numa fenda (regra fixa por heroi). Quem sobe sem cair ainda enfrenta o proprio reflexo.

const CAP_REGRA := 2  # terceiro capitulo
## So regras que nao precisam de gancho no dano (scripts/fenda.gd).
const REGRA := {"seo": "vento", "yoon": "mare", "do": "relogio", "park": "desperta", "cheol": "mare", "elia": "leve", "theo": "relogio", "nara": "desperta",
	"gato": "leve", "mae": "leve", "nano": "mare", "rosa": "relogio", "ryu": "vento", "casulo": "desperta", "dami": "vento", "sori": "desperta"}

var m: Jogo
var vistos := {}        # id: true, quem ja viu o final verdadeiro (vai no progresso)
var tombou := false     # perdeu ou recomecou alguma luta desta subida
var nova := false       # a chefe foi liberada nesta subida
var falta := false      # o final verdadeiro vem depois do final comum
var regra: Fenda = null  # a fenda do capitulo atual


func _init(jogo: Jogo) -> void:
	m = jogo


func start_story() -> void:
	m._save_progress()
	m.story_step = 0
	m.story_foes = Roster.story_foes(m.sel[0])
	tombou = false
	nova = false
	falta = false
	go_dialog()


## O capitulo atual e o secreto: o rival e o proprio heroi, o que nao acontece em nenhum outro.
func secreto() -> bool:
	return m.story_step < m.story_foes.size() and m.story_foes[m.story_step] == m.sel[0]


func caiu() -> void:
	if not secreto():
		tombou = true


func _fenda_do_capitulo() -> Fenda:
	if m.story_step != CAP_REGRA or secreto():
		return null
	var f := Fenda.new(m)
	for r in Fenda.REGRAS:
		if r[0] == REGRA[Roster.LIST[m.sel[0]].id]:
			f.regra = r
			f.extra = r
	return f


## Comeco da luta, com os dois lutadores ja criados.
func arma(a: Fighter, b: Fighter) -> void:
	if secreto():
		b.data = b.data.duplicate()
		b.data.name = "REFLEXO"
		b.max_hp *= 1.1
	elif regra:
		regra.arma_regra(a, b)


## Comeco de cada round.
func entra() -> void:
	if secreto():  # o reflexo ja chega desperto
		m.fighters[1].desperto_t = Fighter.DESPERTO + 2.0
		m.fighters[1].despertou = true
	elif regra:
		regra.entra()


func limite() -> float:
	return regra.limite() if regra else m.ROUND_TIME


func tick(dt: float) -> void:
	if regra:
		regra.tick(dt)


func placar_hud() -> void:
	if regra:
		MenuPecas.retangulo(m.hud, Rect2(620, 129, 360, 32), Color(MenuPecas.TINTA, 0.8))
		m.lbl(m.hud, regra.nomes(), 20, Vector2(600, 131), regra.regra[4].lerp(Color.WHITE, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 400, true)


func go_dialog() -> void:
	m.mode = "dialog"
	m.play_music("menu")
	m.clear_hud()
	m.clear_menu()
	m.clear_fighters()
	var oculto := secreto()
	regra = _fenda_do_capitulo()
	m.sel[1] = m.story_foes[m.story_step]
	m.stage_idx = Roster.HOME[Roster.BOSS] if oculto else Roster.HOME[m.sel[1]]  # o secreto e no campanario
	m.load_stage(m.stage_idx)
	var a := m.make_fighter(m.sel[0], 0)
	a.position = Vector3(-1.15, 0, 0)
	var b := m.make_fighter(m.sel[1], 1)
	b.position = Vector3(1.15, 0, 0)
	b.facing = -1
	a.opp = b
	b.opp = a
	m.title_fighters = [a, b]
	a.visible = false
	b.visible = false
	var pa := m._art(m.menu_ui, a.data.id, 3.0, false, a.cor)
	pa.position = Vector2(400 - pa.size.x * 0.5, 800 - pa.size.y)
	var pb := m._art(m.menu_ui, b.data.id, 3.0, true, b.cor)
	pb.position = Vector2(1200 - pb.size.x * 0.5, 800 - pb.size.y)
	var faixa := ColorRect.new()  # para o texto nao brigar com o cenario
	faixa.color = Color(0.0, 0.01, 0.04, 0.72)
	faixa.position = Vector2(-800, 0)
	faixa.size = Vector2(3200, 168 if m.story_step == 0 or oculto or regra else 92)
	m.menu_ui.add_child(faixa)
	var cap := "CAPÍTULO SECRETO  •  A HORA PERDIDA" if oculto else "CAPÍTULO %d DE %d" % [m.story_step + 1, m.story_foes.size()]
	m.lbl(m.menu_ui, "%s  •  %s" % [cap, Roster.STAGES[m.stage_idx].name], 30, Vector2(0, 40), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var t: Array = FinalVerdadeiro.TEXTOS[a.data.id]
	m.sys_window(m.menu_ui, "REFLEXO DE " + a.data.name if oculto else b.data.name + "  •  " + b.data.title, "“" + (t[0] if oculto else Encontros.fala_rival(a.data.id, b.data.id)) + "”", Vector2(960, 585), 580, b.data.color)
	m.sys_window(m.menu_ui, a.data.name + "  •  " + a.data.title, "“" + (t[1] if oculto else Encontros.fala_heroi(a.data.id, b.data.id)) + "”", Vector2(60, 670), 580, a.data.color)
	if oculto:
		m.lbl(m.menu_ui, FinalVerdadeiro.NARRA, 25, Vector2(250, 92), a.data.color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1100)
	if regra:
		m.lbl(m.menu_ui, "LUTA DENTRO DE UMA FENDA  •  " + regra.nomes(), 26, Vector2(250, 86), regra.regra[4].lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 1100, true)
		m.lbl(m.menu_ui, regra.regra[2], 22, Vector2(250, 124), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1100)
	if m.story_step == 0:  # o narrador conta por que ele subiu
		m.lbl(m.menu_ui, Roster.MOTIVE[a.data.id], 25, Vector2(250, 92), a.data.color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 1100)
	if oculto:
		m.vozes.cala()  # nao ha voz gravada para o reflexo
	else:
		Encontros.toca(m.vozes, a.data.id, b.data.id, m.story_step == 0)
	m.ctl.dicas(m.menu_ui, [["ok", "lutar"], ["back", "abandona"]], 850)


func _story_continue() -> void:
	if m.match_winner == null or m.match_winner.pid != 0:
		if m.match_winner != null:
			caiu()
		m.start_match()
		return
	var fim_secreto := secreto()
	m.story_step += 1
	if m.story_step < m.story_foes.size():
		go_dialog()
	elif not tombou and not fim_secreto:  # subiu sem cair: falta a hora perdida
		_vence()
		m.story_foes.append(m.sel[0])
		go_dialog()
	else:
		falta = fim_secreto
		go_ending()


## Venceu a ultima rival: libera a chefe e conta a historia terminada, mesmo que abandone o secreto.
func _vence() -> void:
	nova = nova or not m.boss_unlocked
	m.boss_unlocked = true
	m._save_progress()
	m.conq.fim_historia()


func go_ending() -> void:
	m.vozes.cala()
	m.mode = "ending"
	m.play_music("menu")
	m.clear_hud()
	m.clear_menu()
	m.clear_fighters()
	_vence()
	m.load_stage(2)
	var a := m.make_fighter(m.sel[0], 0)
	a.set_state(Estado.WIN)
	m.title_fighters = [a]
	m.lbl(m.menu_ui, "FIM", 90, Vector2(0, 40), a.data.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	var txt: String = Roster.ENDING[a.data.id]
	if nova:
		txt += "\n\n[ BAEK SO-RI foi liberada na seleção ]"
	m.sys_window(m.menu_ui, "[ SISTEMA ] A hora voltou", txt, Vector2(400, 620), 800, a.data.color)
	if tombou:
		MenuPecas.retangulo(m.menu_ui, Rect2(580, 150, 440, 34), Color(MenuPecas.TINTA, 0.78))  # o desenho passa atras
		m.lbl(m.menu_ui, FinalVerdadeiro.ALEM, 21, Vector2(0, 152), Color(0.78, 0.85, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 1600)
	m.vozes.fala([[a.data.id, "fim"]])
	m.ctl.dicas(m.menu_ui, [["ok", "continua" if falta else "volta ao título"]], 856)


## Botao na tela de final: do final comum para o verdadeiro, se houver, ou para o titulo.
func sai_do_final() -> void:
	if falta:
		go_verdadeiro()
	else:
		m.go_title()


func go_verdadeiro() -> void:
	falta = false
	m.vozes.cala()
	m.clear_menu()
	var d: Dictionary = Roster.LIST[m.sel[0]]
	var novo: bool = not vistos.has(d.id)
	vistos[d.id] = true
	m._save_progress()
	m.conq.avalia()
	var cor: Color = d.color.lerp(Color.WHITE, 0.4)
	m.lbl(m.menu_ui, "FIM VERDADEIRO", 80, Vector2(0, 40), cor, HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.sys_window(m.menu_ui, "[ SISTEMA ] A hora perdida", FinalVerdadeiro.TEXTOS[d.id][2], Vector2(400, 600), 800, d.color)
	if novo:
		MenuPecas.retangulo(m.menu_ui, Rect2(520, 142, 560, 36), Color(MenuPecas.TINTA, 0.8))
		m.lbl(m.menu_ui, "Roupa Reflexo liberada para %s." % d.name, 22, Vector2(0, 144), Color(0.66, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 1600, true)
	m.ctl.dicas(m.menu_ui, [["ok", "volta ao título"]], 856)
