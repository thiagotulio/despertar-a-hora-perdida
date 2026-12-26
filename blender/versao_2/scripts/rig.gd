class_name Rig
extends RefCounted
## Liga as poses do jogo (graus por articulacao, pensadas para bracos caidos na "pose I")
## ao esqueleto dos modelos novos, que foram feitos na "pose A" (bracos a 45 graus).
## Cada articulacao gira em torno do seu ponto (pivo) como nas pecas rigidas antigas;
## daqui sai a pose de cada osso do Skeleton3D, e o skinning deforma a malha.

var skel: Skeleton3D
var idx := {}            # nome do osso -> indice
var order: Array[int] = []  # pais antes dos filhos
var parent := {}         # indice -> indice do pai (-1 na raiz)
var pivot := {}          # indice -> articulacao na pose I (espaco do esqueleto)
var ab := {}             # indice -> correcao A->I vezes o repouso global do osso
var world := {}          # indice -> quadro da articulacao na ultima pose
var glob := {}           # indice -> pose global do osso na ultima pose


func _init(model: Node) -> void:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		push_error("Rig: modelo sem Skeleton3D")
		return
	skel = found[0]
	var n := skel.get_bone_count()
	for i in n:
		idx[skel.get_bone_name(i)] = i
		parent[i] = skel.get_bone_parent(i)
	var queue: Array[int] = []
	for r in skel.get_parentless_bones():
		queue.append(r)
	while not queue.is_empty():
		var b: int = queue.pop_front()
		order.append(b)
		for c in skel.get_bone_children(b):
			queue.append(c)
	# bracos: gira da pose A para a pose I em torno do ombro
	var fix := {}
	for side in ["L", "R"]:
		var ua: int = idx.get("UpperArm_" + side, -1)
		var la: int = idx.get("LowerArm_" + side, -1)
		if ua < 0 or la < 0:
			continue
		var s := skel.get_bone_global_rest(ua).origin
		var e := skel.get_bone_global_rest(la).origin
		var c := Basis(Quaternion((e - s).normalized(), Vector3.DOWN))
		var a := Transform3D(c, s - c * s)
		for nm in ["UpperArm_", "LowerArm_", "Hand_"]:
			if idx.has(nm + side):
				fix[idx[nm + side]] = a
	for i in n:
		var a: Transform3D = fix.get(i, Transform3D.IDENTITY)
		var rest := skel.get_bone_global_rest(i)
		ab[i] = a * rest
		pivot[i] = a * rest.origin
		world[i] = Transform3D(Basis(), pivot[i])
		glob[i] = rest


func apply(pose: Dictionary) -> void:
	if skel == null:
		return
	var off: Vector3 = pose.get("off", Vector3.ZERO)
	for i in order:
		var d: Vector3 = pose.get(skel.get_bone_name(i), Vector3.ZERO)
		var r := Basis.from_euler(d * (PI / 180.0))
		var p: int = parent[i]
		var w: Transform3D
		if p < 0:
			w = Transform3D(r, pivot[i] + off)
		else:
			w = world[p] * Transform3D(r, pivot[i] - pivot[p])
		world[i] = w
		var g: Transform3D = w * Transform3D(Basis(), -pivot[i]) * ab[i]
		glob[i] = g
		var l: Transform3D = g if p < 0 else glob[p].affine_inverse() * g
		skel.set_bone_pose_position(i, l.origin)
		skel.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())


## Posicao global da articulacao (ponto de giro) na ultima pose aplicada.
func joint_global(bone: String) -> Vector3:
	var i: int = idx.get(bone, -1)
	if i < 0 or skel == null:
		return Vector3.ZERO
	var w: Transform3D = world[i]
	return skel.global_transform * w.origin
