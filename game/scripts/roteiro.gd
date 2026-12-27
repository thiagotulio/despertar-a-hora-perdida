class_name Roteiro
extends Node
## Teste de menus e controle: --roteiro arquivo.txt [--shots pasta]. Um comando por linha:
##   espera 0.5 | botao 0 A [seg] | eixo 0 LX -1 [seg] | tecla ENTER [seg] | ve <expressao do main> | faz <expressao> | ate <expressao> | foto nome.png | fim
## Numero no lugar do nome = botao ou eixo cru. eixo aceita no fim o valor de repouso (padrao 0).
## Botoes: A B X Y LB RB LS RS BACK START CIMA BAIXO ESQ DIR. Eixos: LX LY RX RY LT RT. Varios juntos: "botao 0 LB+X".

const B := {"A": 0, "B": 1, "X": 2, "Y": 3, "BACK": 4, "START": 6, "LS": 7, "RS": 8, "LB": 9, "RB": 10, "CIMA": 11, "BAIXO": 12, "ESQ": 13, "DIR": 14}
const E := {"LX": 0, "LY": 1, "RX": 2, "RY": 3, "LT": 4, "RT": 5}
var m: Jogo


func _btn(dev: int, b: int, on: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = dev
	ev.button_index = b
	ev.pressed = on
	ev.pressure = 1.0 if on else 0.0
	Input.parse_input_event(ev)


func _axis(dev: int, a: int, val: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = dev
	ev.axis = a
	ev.axis_value = val
	Input.parse_input_event(ev)


func _key(k: int, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)


func _rato(pos: Vector2, bt: String) -> void:
	var v := get_viewport()
	var q := v.get_final_transform() * pos
	var mv := InputEventMouseMotion.new()
	mv.position = q
	mv.global_position = q
	mv.relative = Vector2(3, 0)
	Input.parse_input_event(mv)
	if bt != "":
		for on in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.position = q
			ev.global_position = q
			ev.button_index = {"E": 1, "D": 2, "CIMA": 4, "BAIXO": 5}[bt]
			ev.pressed = on
			Input.parse_input_event(ev)


func roda(arq: String) -> void:
	if not FileAccess.file_exists(arq):
		printerr("Roteiro nao encontrado: ", arq)
		get_tree().quit(1)
		return
	for l in FileAccess.get_file_as_string(arq).split("\n"):
		l = l.strip_edges()
		if l == "" or l.begins_with("#"):
			continue
		var p := l.split(" ", false)
		match p[0]:
			"espera":
				await _t(float(p[1]))
			"botao":
				for b in p[2].split("+"):
					_btn(int(p[1]), B.get(b, int(b)), true)
				await _t(float(p[3]) if p.size() > 3 else 0.07)
				for b in p[2].split("+"):
					_btn(int(p[1]), B.get(b, int(b)), false)
				await _t(0.12)
			"eixo":
				_axis(int(p[1]), E.get(p[2], int(p[2])), float(p[3]))
				await _t(float(p[4]) if p.size() > 4 else 0.07)
				_axis(int(p[1]), E.get(p[2], int(p[2])), float(p[5]) if p.size() > 5 else 0.0)
				await _t(0.12)
			"tecla":
				var k := OS.find_keycode_from_string(p[1])
				_key(k, true)
				await _t(float(p[2]) if p.size() > 2 else 0.07)
				_key(k, false)
				await _t(0.12)
			"rato":  # rato x y [E|D|BAIXO|CIMA]: coordenadas da tela de 1600x900
				_rato(Vector2(float(p[1]), float(p[2])), p[3] if p.size() > 3 else "")
				await _t(0.15)
			"ve", "faz":
				var ex := Expression.new()
				var src := l.substr(p[0].length() + 1)
				if ex.parse(src) != OK:
					print("ROTEIRO ERRO ", src, ": ", ex.get_error_text())
					continue
				var r: Variant = ex.execute([], m)
				if p[0] == "ve":
					print("VE ", src, " = ", r)
			"ate":  # espera a expressao valer, por no maximo 20 s
				var ea := Expression.new()
				ea.parse(l.substr(4))
				for _k in 400:
					if ea.execute([], m):
						break
					await _t(0.05)
			"foto":
				await m._save_shot(p[1])
			"fim":
				break
	print("ROTEIRO FIM")
	get_tree().quit()


func _t(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
