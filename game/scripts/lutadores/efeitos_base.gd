class_name EfeitosBase
extends RefCounted
## Base das habilidades de um lutador: uma instancia por lutador. Cada evento ev_x(f, g) listado em golpes.gd e um metodo aqui.


func mao(f: Fighter) -> Vector3:
	return f.position + Vector3(f.facing * 0.7, 1.25, 0)


## Sombra de um lutador: aparece, golpeia uma vez e se desfaz. wait e o tempo ate o golpe comecar a descer.
func fantasma(g: Jogo, id: String, clip: String, col: Color, x: float, face: int, wait: float, sc: float, delay: float) -> void:
	var holder := Node3D.new()
	g.world.add_child(holder)
	holder.add_to_group("relogio")
	holder.position = Vector3(x, 0, 0.1 if sc < 2.0 else -0.35)
	holder.scale = Vector3.ONE * sc
	var body := SpriteBody.new()
	holder.add_child(body)
	body.setup(id, col, true)
	body.blob.visible = false
	var step := func(phase: int, k: float):
		body.show_frame(clip, phase, int(k * body.count(clip, phase)))
		body.place(face, g.cam)
	step.call(0, 0.0)
	body.mat.set_shader_parameter("fade", 0.0)
	var tw := holder.create_tween()
	tw.tween_interval(delay + 0.001)
	tw.tween_method(func(v): body.mat.set_shader_parameter("fade", v), 0.0, 1.0, 0.12)
	tw.tween_method(func(k): step.call(0, k), 0.0, 0.99, wait + 0.12)
	tw.tween_method(func(k): step.call(1, k), 0.0, 0.99, 0.2)
	tw.tween_method(func(k): step.call(2, k), 0.0, 0.99, 0.16)
	tw.parallel().tween_method(func(v): body.mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.16)
	tw.tween_callback(holder.queue_free)
