extends "res://ferramentas/testa_luta.gd"
## Impressao digital das habilidades: um codigo por lutador, golpe e distancia. Serve para provar que uma
## reorganizacao do codigo nao mudou a luta: rode antes e depois e compare as duas saidas.
## Tambem joga lutas inteiras de CPU x CPU, para provar o mesmo da inteligencia e das regras.
## godot --headless --fixed-fps 60 --path . -s res://ferramentas/impressao_golpes.gd -- --perfil teste_x

const CASOS := {
	"especial": {"special": true}, "especial2": {"special": true, "block": true}, "suprema": {"ult": true},
	"especial_ex": {"special": true, "heavy": true}, "especial2_ex": {"special": true, "heavy": true, "block": true},
}


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_physics_process(false)
	m.sfx_streams.clear()  # tocar um som sorteia o tom, e a fila de sons depende do relogio de verdade: atrapalharia a comparacao
	for i in Roster.LIST.size():
		for caso in CASOS:
			for dist in [1.2, 3.4]:
				var l := luta(i, 3 if i != 3 else 0, dist)
				await process_frame
				seed(11)
				l[0].controller.l[2] = CASOS[caso]
				var h := 0
				var soltos := 0
				for q in 300:
					passa()
					for f in l:
						h = hash([h, f.state, snappedf(f.hp, 0.01), snappedf(f.meter, 0.01), f.position.snappedf(0.001)])
					soltos = maxi(soltos, m.hazards.size())
					for z in m.hazards:
						h = hash([h, z.pos.snappedf(0.001), z.count])
				print("GOLPE %s %s %.1f %d dano=%.1f soltos=%d" % [l[0].data.id, caso, dist, h, l[1].max_hp - l[1].hp, soltos])
	for k in 16:
		await _cpu(k)
	quit()


func _cpu(k: int) -> void:
	var l := luta(k, (k * 7 + 3) % 16, 4.0, Modo.CPU_CPU)
	await process_frame
	seed(100 + k)
	m.vozes.sorte.seed = k
	for f in l:
		f.controller = FighterAI.new([0.35, 0.6, 0.85, 1.0][k % 4])
		f.meter = 0.0
	var h := 0
	var passos := 0
	while m.round_state == "fight" and passos < 60 * 60:
		passa()
		passos += 1
		for f in l:
			h = hash([h, f.state, f.move_name, snappedf(f.hp, 0.01), snappedf(f.meter, 0.01), f.position.snappedf(0.001)])
	print("GOLPE cpu %s x %s %d passos=%d vida=%.1f/%.1f" % [l[0].data.id, l[1].data.id, h, passos, l[0].hp, l[1].hp])
