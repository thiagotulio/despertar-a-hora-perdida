extends SceneTree
## Provas dos defeitos da luta, passo a passo e sem janela:
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/testa_luta.gd -- --perfil teste_x [--so nome]
## Fuzz (entradas sorteadas, procura estado sem saida): ... -- --perfil teste_x --fuzz semente lutas
const DT := 1.0 / 60.0
var m
var falhas := 0


## Comando roteirizado: lista de [passo, {entrada}].
class Mao extends Comando:
	var l := {}
	var n := 0
	var sempre := {}
	func get_input(_f, _g, _dt) -> Dictionary:
		n += 1
		var d: Dictionary = sempre.duplicate()
		d.merge(l.get(n, {}), true)
		return d


## Dedos ao acaso, com vicio em golpes.
class Dedos extends Comando:
	var x := 0.0
	var b := false
	func get_input(_f, _g, _dt) -> Dictionary:
		if randf() < 0.06:
			x = [-1.0, 0.0, 1.0, 1.0].pick_random()
			b = randf() < 0.3
		var d := {"x": x * _f.facing, "block": b}
		if randf() < 0.12:
			d[["light", "light", "heavy", "special", "special", "ult", "throw", "jump", "jump"].pick_random()] = true
		if randf() < 0.01:
			d.dash = [-1, 1].pick_random()
		return d


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	var a := OS.get_cmdline_user_args()
	if "--fuzz" in a:
		var i := a.find("--fuzz")
		await fuzz(int(a[i + 1]), int(a[i + 2]))
	else:
		var so: String = a[a.find("--so") + 1] if "--so" in a else ""
		var parte := a.find("--parte")  # --parte k n: so uma prova em cada n, para dividir entre processos
		var k := -1
		for t in get_script().get_script_method_list():
			if not t.name.begins_with("t_"):
				continue
			k += 1
			if so != "" and t.name != "t_" + so or parte >= 0 and k % int(a[parte + 2]) != int(a[parte + 1]):
				continue
			var t0 := Time.get_ticks_msec()
			await call(t.name)
			print("TEMPO  %s  %.1f s" % [t.name, (Time.get_ticks_msec() - t0) / 1000.0])
	print("TESTES FIM falhas=%d" % falhas)
	quit(falhas)


func confere(nome: String, ok: bool, info := "") -> void:
	if not ok:
		falhas += 1
	print("%s  %s  %s" % ["ok   " if ok else "FALHA", nome, info])


func luta(p: int, q: int, dist := 1.0, modo := 0) -> Array:
	m.game_mode = modo
	m.sel = [p, q]
	m.stage_idx = 0
	m.start_match()
	m.round_state = "fight"
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	for f in m.fighters:
		f.controller = Mao.new()
		f.set_state(Estado.IDLE)
		f.meter = 100.0
	a.position.x = -dist * 0.5
	b.position.x = dist * 0.5
	return [a, b]


func passa(n := 1) -> void:
	for i in n:
		m._physics_process(DT)


## Emenda fraco, fraco, forte sem pular, no chao e em quem ja voa, enquanto der.
class Teima extends Comando:
	func get_input(f, _g, _dt) -> Dictionary:
		if f.state == Estado.ATTACK and not f.move_connected:
			return {}
		return {"heavy": true} if f.state == Estado.ATTACK and f.move_name == "light2" else {"light": true, "x": float(f.facing)}


# ------------------------------------------------------------ provas

func t_combo_tem_fim() -> void:
	var ruim := ""
	var maior := 0
	for id in Roster.LIST.size():
		for canto in [false, true]:
			var l := luta(id, 15, 0.9)
			if canto:
				l[0].position.x = 8.0
				l[1].position.x = 8.9
			l[0].controller = Teima.new()
			var solto := 0  # passos em que o rival pode agir, depois do primeiro golpe
			for q in 60 * 14:
				l[1].hp = l[1].max_hp
				passa()
				solto += int(m.est[0].combo > 0 and l[1].state in [Estado.DOWN, Estado.GETUP, Estado.IDLE])
			maior = maxi(maior, m.est[0].combo)
			if m.est[0].combo > Regras.COMBO_MAX or solto == 0:
				ruim += " %s%s:%d" % [l[0].data.id, " canto" if canto else "", m.est[0].combo]
	confere("nenhum combo sem mana passa do limite", ruim == "", "maior %d%s" % [maior, ruim])



## Golpe absorvido pela couraca nao prende ninguem: nao pode abrir nem somar combo.
func t_couraca_sem_combo() -> void:
	var l := luta(13, 0, 1.0)
	l[0].start_move("special2")
	var golpe := {"dmg": 20.0, "kb": 1.0, "stun": 0.2, "launch": 0.0}
	for i in 3:
		m.regras.apply_hit(l[1], l[0], golpe, true, -1)
	var na: bool = l[0].state == Estado.ATTACK and l[0].hp < l[0].max_hp
	for i in 180:
		passa()
		if l[0].state == Estado.IDLE:
			break
	confere("couraca: ao voltar a agir nao ha combo guardado", na and l[0].state == Estado.IDLE and l[0].combo_taken == 0, "%s %d" % [l[0].state, l[0].combo_taken])
	l[0].invuln = 0.0
	m.regras.apply_hit(l[1], l[0], golpe, true, -1)
	confere("couraca: o golpe seguinte abre um combo novo", l[0].combo_taken == 1 and m.est[1].combo == 1 and is_equal_approx(m.est[1].neste, 20.0 * l[1].data.power), "%d, %d, %.1f" % [l[0].combo_taken, m.est[1].combo, m.est[1].neste])


func t_troca() -> void:
	for id in [0, 3, 4, 10]:
		var l := luta(id, id, 0.9)
		for f in l:
			f.controller.l[1] = {"light": true}
		passa(40)
		confere("dois golpes no mesmo quadro acertam os dois", l[0].hp < l[0].max_hp and l[1].hp < l[1].max_hp, "%s %d x %d" % [l[0].data.id, l[0].hp, l[1].hp])


func t_agarrao_duplo() -> void:
	var l := luta(0, 0, 0.9)
	for f in l:
		f.controller.l[1] = {"throw": true}
	passa(60)
	confere("dois agarroes no mesmo quadro se anulam", l[0].hp == l[0].max_hp and l[1].hp == l[1].max_hp, "%d x %d" % [l[0].hp, l[1].hp])


func t_ko_duplo() -> void:
	var l := luta(1, 1, 5.0)
	for f in l:
		f.hp = 5.0
		m.add_hazard({"owner": f, "node": null, "pos": f.opp.position + Vector3(0, 1, 0), "projectile": true, "dir": f.facing})
	passa(1)
	confere("KO duplo nao da o round a um lado so", l[0].hp <= 0.0 and l[1].hp <= 0.0 and l[0].rounds_won == l[1].rounds_won, "rounds %d-%d" % [l[0].rounds_won, l[1].rounds_won])
	for i in 60 * 8:
		passa()
		await process_frame
		if m.round_state == "fight":
			break
	confere("depois do KO duplo vem outro round", m.round_state == "fight" and l[0].hp == l[0].max_hp and l[1].hp == l[1].max_hp, "%s round %d" % [m.round_state, m.round_num])


func t_suprema_no_ko() -> void:
	var l := luta(0, 1, 0.9)
	l[1].hp = 5.0
	l[0].controller.l[1] = {"light": true}
	for i in range(3, 9):
		l[0].controller.l[i] = {"ult": true}
	passa(90)
	confere("suprema apertada no golpe final nao dispara depois do KO", l[1].hp <= 0.0 and l[0].meter > 50.0 and m.est[0].supremas == 0, "mana %d" % l[0].meter)


func t_velocidade_do_menu() -> void:
	var l := luta(0, 1, 0.9)
	l[1].hp = 5.0
	l[0].controller.l[1] = {"light": true}
	passa(20)
	var antes := Engine.time_scale
	m.go_pause()
	m.sai_da_luta(false)
	confere("sair no KO nao deixa a selecao em camera lenta", antes < 1.0 and Engine.time_scale == 1.0, "%.2f -> %.2f" % [antes, Engine.time_scale])
	Engine.time_scale = 1.0


func t_bencao_fora_da_torre() -> void:
	m.sel = [0, 1]
	m.comeca_torre()
	m.torre.b[0] = {"forca": 5, "sede": 4}
	m.go_pause()
	m.sai_da_luta(true)
	m.escolhe_modo(2)
	var l := luta(0, 0, 0.9, 2)
	l[0].controller.l[1] = {"light": true}
	passa(30)
	var com: float = l[1].max_hp - l[1].hp
	m.torre = null
	l = luta(0, 0, 0.9, 2)
	l[0].controller.l[1] = {"light": true}
	passa(30)
	confere("bencaos da Torre nao vazam para outros modos", com == l[1].max_hp - l[1].hp, "dano %.1f, normal %.1f" % [com, l[1].max_hp - l[1].hp])


func t_entrada_no_congelamento() -> void:
	for par in [["jump", KEY_W, 1], ["dash", KEY_P, 1]]:
		var l := luta(1, 0, 4.0)
		l[0].controller = null
		passa(2)
		m.hitstop = 0.1
		m.ctl._lutando()
		passa(1)
		m.ctl.novos_l.append([Controle.TECLADO, par[1]])
		passa(1)
		m.ctl.novos_l.clear()
		passa(8)
		confere("%s apertado no congelamento sai" % par[0], l[0].state == par[0], l[0].state)


func t_segunda_habilidade_ao_pousar() -> void:
	var l := luta(0, 1, 5.0)
	l[0].controller.l[1] = {"jump": true}
	l[0].controller.l[40] = {"special": true, "block": true, "late": true}
	var saiu := ""
	for i in 70:
		passa()
		if l[0].state == Estado.ATTACK and saiu == "":
			saiu = l[0].move_name
	confere("segunda habilidade apertada ao pousar sai certa", saiu == "special2", saiu)


func t_defesa_das_espadas() -> void:
	var furou := 0
	var pegou := 0
	for i in 6:
		seed(i)
		var l := luta(2, 1, 3.0)
		l[1].controller.sempre = {"block": true, "late": true}
		l[0].controller.l[1] = {"ult": true}
		for k in 200:
			var antes: String = l[1].state
			var hp: float = l[1].hp
			passa()
			if l[1].hp < hp:
				if l[1].state == Estado.BLOCKSTUN: pegou += 1
				else: furou += 1
	confere("quem defende de frente segura as espadas do Do", furou == 0 and pegou > 0, "defendidas %d, furaram %d" % [pegou, furou])


func t_onda_da_sineira() -> void:
	for defende in [false, true]:
		for dist in [0.8, 1.1, 1.4]:
			var l := luta(15, 1, dist)
			l[1].controller.sempre = {"block": defende, "late": true}
			l[0].controller.l[1] = {"special": true}
			var ondas := 0
			var furou := false
			m.est[0].golpes = 0
			for k in 90:
				var c: int = m.hazards.filter(func(h): return h.projectile and h.count > 0).size()
				passa()
				ondas = maxi(ondas, m.hazards.filter(func(h): return h.count > 0).size())
				furou = furou or defende and l[1].state in [Estado.HITSTUN, Estado.LAUNCHED]
			var total: float = l[1].max_hp - l[1].hp
			confere("onda da Sineira %s a %.1f m" % ["na defesa" if defende else "acerta uma vez", dist], not furou if defende else m.est[0].golpes <= 2, "golpes %d, dano %d" % [m.est[0].golpes, total])


func t_enxame_devolvido() -> void:
	var l := luta(10, 11, 4.0)
	l[0].controller.l[1] = {"special": true}
	l[1].controller.l[30] = {"special": true, "block": true, "late": true}
	var devolveu := false
	passa(20)
	for i in 300:
		passa()
		for h in m.hazards:
			if h.projectile and h.owner == l[1]:
				devolveu = true
	confere("enxame devolvido pela sombrinha volta em quem mandou", devolveu and l[0].hp < l[0].max_hp, "devolveu %s, vida do Nano %d" % [devolveu, l[0].hp])


func _sombras() -> Array:
	return m.world.get_children().filter(func(n): return n.get_class() == "Node3D" and n.get_child_count() > 0 and n.get_child(0) is SpriteBody and not n is Fighter)


func t_soldados_param_na_pausa() -> void:
	for id in [0, 7]:
		var l := luta(id, 1, 3.0)
		l[0].controller.l[1] = {"ult": true}
		while m.ult_freeze > 0.0 or m.hazards.is_empty():
			passa()
			await process_frame
		for i in 40:
			passa()
			await process_frame
		var antes := _sombras().size()
		m.paused = true
		for i in 200:
			passa()
			await process_frame
		confere("sombras da suprema esperam a pausa (%s)" % l[0].data.id, antes > 0 and _sombras().size() == antes, "%d -> %d" % [antes, _sombras().size()])
		m.paused = false


## O corte desenhado do soldado grande tem de estar no ar quando o golpe dele conta, mesmo depois das paradas dos anteriores.
func t_soldado_grande_no_tempo() -> void:
	var l := luta(0, 1, 3.0)
	l[1].max_hp = 5000.0
	l[1].hp = 5000.0
	l[0].controller.l[1] = {"ult": true}
	var fase := -9
	for i in 400:
		var s := _sombras()
		var g: Array = m.hazards.filter(func(h): return h.dmg == 95.0)
		var c: int = g[0].count if not g.is_empty() else 0
		passa()
		if not g.is_empty() and c == 0 and g[0].count == 1:
			fase = -1
			for n in s:
				if is_instance_valid(n) and n.scale.x > 1.3:
					var corpo: SpriteBody = n.get_child(0)
					for q in 3:
						if fase < 0 and float(corpo.cell) in corpo.clips.heavy[q]:
							fase = q
			break
		await process_frame
	confere("golpe do soldado grande conta com a lamina na frente", fase == 1, "fase desenhada %d (0 preparo, 1 impacto, 2 volta)" % fase)


func t_sem_tranco() -> void:
	var l := luta(3, 1, 12.5)
	l[1].hp = 500.0
	l[1].set_state(Estado.DOWN)
	var maior := 0.0
	for i in 90:
		l[0].vel.x = -9.0
		if i < 30:
			l[0].set_state(Estado.BACK)
			l[0].facing = 1
		l[1].st_time = 0.0 if i < 40 else 1.0
		var x: float = l[1].position.x
		passa()
		maior = maxf(maior, absf(l[1].position.x - x))
	confere("quem levanta longe nao e puxado de uma vez", maior < 0.3, "maior salto %.2f m" % maior)


func t_som_de_mana_cheia() -> void:
	var l := luta(1, 0, 1.0)
	l[0].controller.sempre = {"block": true, "late": true}
	for p in m.sfx_players:
		p.stop()
	for i in 3:
		m.apply_hit(l[1], l[0], l[1].moves.light1, true, -1)
		l[0].set_state(Estado.BLOCK)
	var n: int = m.sfx_players.filter(func(p): return p.playing and p.stream == m.sfx_streams.meter_full).size()
	confere("aviso de mana cheia nao repete a cada defesa", n == 0, "%d avisos" % n)


func t_despertar_e_sair() -> void:
	var l := luta(0, 1, 5.0)
	l[0].hp = 100.0
	m.desperta(l[0])
	m.reinicia_luta()
	for i in 90:
		passa()
		await process_frame
	confere("reiniciar logo apos o Despertar (olhe se ha ERROR acima)", true)


func t_demonstracao_limpa() -> void:
	m.game_mode = Modo.DESAFIOS
	m.sel = [1, 3]
	m.stage_idx = 0
	m.start_match()
	m.round_state = "fight"
	var a: Fighter = m.fighters[0]
	a.set_state(Estado.IDLE)
	m.fighters[1].set_state(Estado.IDLE)
	a.controller = null
	m.trial.place()
	a.position.x = -4.0
	a.meter = 100.0
	a.start_move("special")
	passa(26)
	m.trial.idx = 0
	m.trial.start_demo()
	passa(600)
	confere("demonstracao do desafio nao falha por causa do projetil de antes", m.trial.fails == 0, "falhas %d" % m.trial.fails)
	m.ctl.novos_l.clear()


func t_treino_recomeca_limpo() -> void:
	var l := luta(0, 1, 3.0, 4)
	l[0].controller.l[1] = {"ult": true}
	for i in 90:
		passa()
		await process_frame
	var antes := _sombras().size()
	m.treino.posiciona(0)
	await process_frame
	await process_frame
	confere("recomecar o treino apaga os soldados da suprema", antes > 0 and _sombras().is_empty(), "%d -> %d" % [antes, _sombras().size()])


func t_controle_cai() -> void:
	m.game_mode = Modo.DOIS
	m.sel = [0, 1]
	m.start_match()
	m.round_state = "fight"
	for f in m.fighters:
		f.set_state(Estado.IDLE)
	for d in [0, 1]:
		m.ctl._registra(d)
		m.ctl._usou(d)
	confere("cada controle com seu jogador", m.ctl.controle_de(0) == 0 and m.ctl.controle_de(1) == 1)
	m.ctl._muda(1, 200, true)
	m.ctl._joy(1, false)
	confere("controle do P2 cai: pausa com o nome dele", m.paused and m.pausa_quem == 1 and m.tela is TelaPausa)
	m.despausa()
	passa(3)
	confere("sem o controle ninguem anda sozinho", m.ctl.luta(1).x == 0.0 and m.ctl.metades(1) == [0, 1] or m.ctl.metades(1) == [1, 0], str(m.ctl.metades(1)))
	m.ctl._joy(1, true)
	confere("controle volta para o P2", m.ctl.controle_de(1) == 1 and m.ctl.controle_de(0) == 0)
	m.ctl._joy(0, false)
	m.ctl._joy(1, false)
	confere("os dois caem: um pausa so", m.paused and m.tela is TelaPausa)
	m.sai_da_luta(true)
	confere("sai para o menu", m.mode == "mode" and not m.paused)


func t_sair_em_qualquer_hora() -> void:
	for id in 16:
		for quando in [3, 20, 70, 110]:
			var l := luta(id, (id + 5) % 16, 1.2)
			l[0].controller.l[1] = {"ult": true}
			for i in quando:
				passa()
				await process_frame
			m.go_pause()
			await process_frame
			m.sai_da_luta(quando % 20 == 0)
			for i in 12:
				passa()
				await process_frame
			if not _sombras().is_empty() or m.dim_rect.color.a > 0.0 or is_instance_valid(m.cutin) or Engine.time_scale != 1.0 or not m.hazards.is_empty():
				confere("sair no passo %d da suprema de %d" % [quando, id], false, "%s %.2f %s" % [_sombras(), m.dim_rect.color.a, m.cutin])
	confere("sair da luta no meio de cada suprema", true)


func t_quebra_de_defesa() -> void:
	var l := luta(3, 1)
	var a: Fighter = l[0]
	var b: Fighter = l[1]
	b.controller.sempre = {"block": true, "late": true}
	var quando := 0
	for i in 900:
		if a.can_act():
			a.position.x = b.position.x - 1.0
			a.start_move("light1")
		passa()
		if b.state == Estado.HITSTUN:
			quando = i
			break
	confere("segurar a defesa sem parar uma hora quebra", quando > 120 and quando < 900 and m.quebras > 0, "passo %d" % quando)
	confere("a quebra deixa aberto e zera o desgaste", b.stun > 0.8 and b.guarda == 0.0 and b.hp > b.max_hp * 0.9, "hp %.0f" % b.hp)
	l = luta(3, 1)
	b = l[1]
	b.guarda = 60.0
	passa(240)
	confere("a defesa se recupera sozinha", b.guarda == 0.0, "%.0f" % b.guarda)


func t_fenda_do_dia() -> void:
	var s := Fenda.sorteio("2026-12-26")
	confere("a mesma data sorteia a mesma fenda", s == Fenda.sorteio("2026-12-26") and s != Fenda.sorteio("2026-12-27"))
	var ruim := ""
	for i in 200:
		var d := Time.get_date_string_from_unix_time(1798243200 + i * 86400)
		var x := Fenda.sorteio(d)
		if x.regras[0] == x.regras[1] or x.rivais.size() != 4 or Roster.BOSS in x.rivais or x.rivais.count(x.rivais[0]) > 1:
			ruim = d
	confere("sorteio sem repetir regra nem rival", ruim == "", ruim)
	confere("vespera atravessa o ano", Fenda.vespera("2027-01-01") == "2026-12-31")
	var antes: Dictionary = m.fenda_rec
	m.fenda_rec = {"dia": "2026-12-25", "pontos": 900, "seq": 4, "fechadas": 9, "ultimo": "2026-12-25"}
	m.game_mode = Modo.FENDA
	for k in Fenda.REGRAS.size():  # cada regra numa luta, sem erro e com efeito
		m.sel = [s.rivais[0], 1]
		m.fenda = Fenda.new(m, "2026-12-26")
		m.fenda.regra = Fenda.REGRAS[k]
		m.fenda.lutar()
		m.round_state = "fight"
		var a: Fighter = m.fighters[0]
		var b: Fighter = m.fighters[1]
		for l in m.fighters:
			l.controller = Mao.new()
			l.set_state(Estado.IDLE)
		var vale := false
		match Fenda.REGRAS[k][0]:
			"leve": vale = a.grav < Fighter.GRAV and b.grav < Fighter.GRAV
			"mare":
				passa(60)
				vale = a.meter > 7.0 and b.meter > 7.0
			"vidro": vale = m.fenda.desgaste() > 1.0
			"sangue": vale = is_equal_approx(m.fenda.ajusta(a, b, 10.0), 14.0)
			"vento": vale = a.data.speed > Roster.LIST[m.sel[0]].speed and b.data.speed > Roster.LIST[m.sel[1]].speed
			"veneno":
				passa(60)
				vale = a.hp < a.max_hp and b.hp < b.max_hp
			"desperta": vale = a.desperto_t > 0.0 and b.desperto_t > 0.0
			"relogio": vale = m.timer <= 30.0
		confere("regra %s vale na luta" % Fenda.REGRAS[k][0], vale)
	confere("o heroi nunca luta contra ele mesmo", not m.sel[0] in m.fenda.rivais and m.fenda.rivais.size() == 3)
	for i in 3:
		m.fenda.lutar()
		m.match_winner = m.fighters[0]
		m.fenda.terminou()
	var c: Dictionary = m.fenda_rec
	confere("fechar no dia seguinte aumenta a sequencia", m.fenda.fechou and c.seq == 5 and c.fechadas == 10 and c.pontos == m.fenda.total, str(c))
	m.fenda = Fenda.new(m, "2026-12-26")
	m.fenda.lutar()
	m.match_winner = m.fighters[1]
	m.fenda.terminou()
	confere("perder encerra, sem apagar o melhor do dia", m.fenda.acabou() and not m.fenda.fechou and m.fenda_rec.pontos == c.pontos and m.fenda_rec.seq == 5)
	m.fenda = Fenda.new(m, "2026-12-29")
	confere("pular um dia zera a sequencia", Fenda.sequencia(m.fenda_rec, "2026-12-29") == 0)
	m.fenda_rec = antes
	luta(0, 1)
	confere("a regra nao vaza para outra luta", m.fenda == null and m.fighters[0].grav == Fighter.GRAV)


func t_recuo_pisca() -> void:
	var l := luta(0, 1, 1.2)
	l[1].controller.l[1] = {"light": true}
	l[0].controller.l[4] = {"dash": -1}
	var piscou := false
	for i in 14:
		passa()
		await process_frame
		piscou = piscou or l[0].state == Estado.BACK and l[0].invuln > 0.0 and l[0].model.mat.get_shader_parameter("flash") > 0.0
	confere("recuo pisca enquanto nao pode ser atingido", piscou)


# ------------------------------------------------------------ fuzz

const LIMITE := {"attack": 4.5, "hitstun": 2.2, "launched": 6.0, "frozen": 2.2, "held": 1.0, "blockstun": 1.6, "getup": 0.6, "down": 0.9, "dash": 0.4, "back": 0.4, "desperta": 0.5, "jump": 2.5}

func fuzz(s: int, n: int) -> void:
	for k in n:
		seed(s + k)
		var i := (s + k) % 16
		var j := randi() % 16
		m.game_mode = Modo.CPU_CPU
		m.sel = [i, j]
		m.stage_idx = 0
		m.start_match()
		for f in m.fighters:
			f.controller = Dedos.new()
		var tempo := {}
		var vis := [0, 0]
		var passo := 0
		var parado := 0
		var avisos := {}
		while m.mode == "fight" and passo < 60 * 400:
			var est: String = m.round_state
			var ev := [m.fighters[0].state, m.fighters[1].state]
			passa()
			passo += 1
			if passo % 4 == 0:
				await process_frame
			if m.mode != "fight":
				break
			for p in 2:
				var f: Fighter = m.fighters[p]
				var q := ""
				if not f.position.is_finite() or not f.vel.is_finite():
					q = "posicao infinita"
				if f.st_time > LIMITE.get(f.state, 9999.0) and m.round_state == "fight":
					q = "preso em %s (%s) %.1f" % [f.state, f.move_name, f.st_time]
				vis[p] = 0 if f.model.visible else vis[p] + 1
				if vis[p] > 200:
					q = "invisivel em %s, golpe do rival %s" % [f.state, f.opp.move_name]
				if f.state in [Estado.IDLE, Estado.WALK, Estado.BLOCK] and not f.model.visible:
					q = "invisivel e livre"
				if f.state in [Estado.IDLE, Estado.WALK, Estado.BLOCK] and f.position.y > 0.3:
					q = "%s no ar y=%.2f vindo de %s" % [f.state, f.position.y, ev[p]]
				if f.hp <= 0.0 and m.round_state == "fight":
					q = "sem vida e lutando"
				if f.meter < 0.0 or f.meter > 100.0 or f.hp > f.max_hp + 0.01:
					q = "conta errada mana %.1f vida %.1f" % [f.meter, f.hp]
				if q != "" and not avisos.has(q.left(18)):
					avisos[q.left(18)] = true
					falhas += 1
					print("FUZZ semente %d %s x %s passo %d P%d: %s" % [s + k, m.fighters[0].data.id, m.fighters[1].data.id, passo, p + 1, q])
		if m.mode == "fight":
			falhas += 1
			print("FUZZ semente %d luta sem fim" % (s + k))
		elif "--ver" in OS.get_cmdline_user_args():
			print("luta %d %s x %s ok, %d passos" % [s + k, Roster.LIST[i].id, Roster.LIST[j].id, passo])
