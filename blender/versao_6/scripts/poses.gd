class_name Poses
## Poses (graus por articulacao) e golpes de cada estilo de luta.
## Eixos locais do modelo: frente = +Z, esquerda = +X, cima = +Y.
## Braco/perna: X negativo leva para frente; Z abre para o lado (positivo = esquerda).

static func V(x: float, y: float = 0.0, z: float = 0.0) -> Vector3:
	return Vector3(x, y, z)


static func over(base: Dictionary, o: Dictionary) -> Dictionary:
	var d := base.duplicate()
	for k in o:
		d[k] = o[k]
	return d


static func lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var d := {}
	for k in b:
		var av: Vector3 = a.get(k, Vector3.ZERO)
		d[k] = av.lerp(b[k], t)
	for k in a:
		if not d.has(k):
			var av2: Vector3 = a[k]
			d[k] = av2.lerp(Vector3.ZERO, t)
	return d


static func apply(joints: Dictionary, pose: Dictionary, hips_rest: Vector3) -> void:
	for j in joints:
		var n: Node3D = joints[j]
		if n == null:
			continue
		n.rotation_degrees = pose.get(j, Vector3.ZERO)
	var h: Node3D = joints.get("Hips")
	if h:
		h.position = hips_rest + pose.get("off", Vector3.ZERO)


# ------------------------------------------------------------------ bases

static func stance(style: String) -> Dictionary:
	var legs := {
		"Thigh_L": V(-28, 0, 10), "Shin_L": V(32), "Foot_L": V(-4),
		"Thigh_R": V(16, 0, -8), "Shin_R": V(30), "Foot_R": V(-28),
	}
	match style:
		"daggers":
			return over(legs, {
				"Hips": V(0, -15), "Torso": V(22, -8), "Head": V(-18, 30),
				"UpperArm_L": V(-45, 0, 30), "LowerArm_L": V(-60), "Hand_L": V(-35),
				"UpperArm_R": V(-25, 0, -20), "LowerArm_R": V(-70), "Hand_R": V(-40),
				"Thigh_L": V(-38, 0, 14), "Shin_L": V(50), "Thigh_R": V(22, 0, -12), "Shin_R": V(45),
			})
		"sword":
			return over(legs, {
				"Hips": V(0, -25), "Torso": V(8, -15), "Head": V(-8, 40),
				"UpperArm_R": V(-40, 0, 25), "LowerArm_R": V(-50), "Hand_R": V(-45),
				"UpperArm_L": V(5, 0, 18), "LowerArm_L": V(-25),
			})
		"spear", "bell":
			return over(legs, {
				"Hips": V(0, -20), "Torso": V(10, -10), "Head": V(-10, 35),
				"UpperArm_R": V(-35, 0, 20), "LowerArm_R": V(-55), "Hand_R": V(-55, 0, 0),
				"UpperArm_L": V(-50, 0, 35), "LowerArm_L": V(-70),
			})
	# punhos (rua)
	return over(legs, {
		"Hips": V(0, -15), "Torso": V(12, -10), "Head": V(-10, 35),
		"UpperArm_L": V(-55, 0, 35), "LowerArm_L": V(-95),
		"UpperArm_R": V(-35, 0, -5), "LowerArm_R": V(-125),
	})


static func shared(style: String) -> Dictionary:
	var s := stance(style)
	var up_arm := V(-175, 0, -10)
	var win := over(s, {"Torso": V(-5, 15), "Head": V(-15, 10), "UpperArm_R": up_arm, "LowerArm_R": V(-15),
		"Thigh_L": V(-8, 0, 10), "Shin_L": V(8), "Thigh_R": V(5, 0, -10), "Shin_R": V(8), "Foot_R": V(0)})
	if style == "daggers":
		win = over(win, {"UpperArm_L": V(-10, 0, 25), "LowerArm_L": V(-20), "UpperArm_R": V(-10, 0, -25), "LowerArm_R": V(-20), "Head": V(10, 20), "Torso": V(0, 10)})
	elif style == "sword":
		win = over(win, {"UpperArm_R": V(-10, 0, -10), "LowerArm_R": V(-10), "Hand_R": V(80), "Head": V(-5, 25)})
	elif style in ["spear", "bell"]:
		win = over(win, {"UpperArm_R": V(-20, 0, -15), "LowerArm_R": V(-10), "Hand_R": V(0), "UpperArm_L": V(-100, 0, 50), "LowerArm_L": V(-40)})
	return {
		"block": over(s, {"Torso": V(22, 0), "Head": V(12, 20), "UpperArm_L": V(-80, 0, -15), "LowerArm_L": V(-110),
			"UpperArm_R": V(-75, 0, 15), "LowerArm_R": V(-115), "Thigh_L": V(-38, 0, 12), "Shin_L": V(50),
			"Thigh_R": V(25, 0, -10), "Shin_R": V(48)}),
		"hit": over(s, {"Torso": V(-25, -15), "Head": V(-25, 0, 10), "UpperArm_L": V(-20, 0, 45), "LowerArm_L": V(-30),
			"UpperArm_R": V(-10, 0, -45), "LowerArm_R": V(-30), "Hips": V(0, -15)}),
		"fall": {"Hips": V(-55, -10), "Torso": V(-20), "Head": V(-20), "UpperArm_L": V(-150, 0, 30), "LowerArm_L": V(-20),
			"UpperArm_R": V(-150, 0, -30), "LowerArm_R": V(-20), "Thigh_L": V(-60, 0, 10), "Shin_L": V(40),
			"Thigh_R": V(-30, 0, -10), "Shin_R": V(60)},
		"down": {"Hips": V(-90, 0), "Head": V(10, -30), "UpperArm_L": V(-10, 0, 70), "LowerArm_L": V(-20),
			"UpperArm_R": V(-5, 0, -55), "LowerArm_R": V(-30), "Thigh_L": V(-12, 0, 10), "Shin_L": V(25),
			"Thigh_R": V(0, 0, -6), "Shin_R": V(5)},
		"getup": {"Hips": V(-10), "Torso": V(45), "Head": V(-25), "Thigh_L": V(-100, 0, 12), "Shin_L": V(130),
			"Thigh_R": V(-50, 0, -10), "Shin_R": V(125), "UpperArm_L": V(-20, 0, 30), "LowerArm_L": V(-30),
			"UpperArm_R": V(-20, 0, -30), "LowerArm_R": V(-30)},
		"jump": over(s, {"Thigh_L": V(-85, 0, 10), "Shin_L": V(115), "Thigh_R": V(-40, 0, -10), "Shin_R": V(95), "Torso": V(18, -5)}),
		"win": win,
		"ult": over(s, {"Torso": V(-12), "Head": V(-25), "UpperArm_L": V(-20, 0, 75), "LowerArm_L": V(-25),
			"UpperArm_R": V(-20, 0, -75), "LowerArm_R": V(-25), "Thigh_L": V(-10, 0, 20), "Shin_L": V(15),
			"Thigh_R": V(-10, 0, -20), "Shin_R": V(15), "Foot_R": V(0)}),
	}


# ------------------------------------------------------------------ golpes

static func _mv(wind: Dictionary, strike: Dictionary, st: float, act: float, rec: float, extra: Dictionary) -> Dictionary:
	var m := {"wind": wind, "strike": strike, "startup": st, "active": act, "recovery": rec,
		"dmg": 0.0, "reach": 1.2, "hy": Vector2(0.4, 1.9), "kb": 1.4, "stun": 0.3, "launch": 0.0,
		"hitstop": 0.06, "cancel": [], "sfx": "hit_light"}
	for k in extra:
		m[k] = extra[k]
	return m


static func moves_for(style: String, id: String) -> Dictionary:
	var s := stance(style)
	var sh := shared(style)
	var mv := {}
	var C1 := ["light2", "heavy", "special", "ult"]
	var C2 := ["light3", "heavy", "special", "ult"]
	var C3 := ["heavy", "special", "ult"]
	var CH := ["special", "ult"]
	match style:
		"fists":
			var jab := over(s, {"Torso": V(10, 12), "UpperArm_L": V(-90, 0, 55), "LowerArm_L": V(-5), "Head": V(-5, 30)})
			var cross := over(s, {"Hips": V(0, 15), "Torso": V(15, 30), "UpperArm_R": V(-90, 0, 22), "LowerArm_R": V(-5), "Thigh_R": V(12, 0, -10), "Foot_R": V(-45), "Head": V(-5, 15)})
			mv["light1"] = _mv(over(s, {"Torso": V(14, -18)}), jab, 0.07, 0.06, 0.14, {"dmg": 36, "reach": 1.35, "lunge": 0.4, "cancel": C1})
			mv["light2"] = _mv(over(s, {"Torso": V(14, -25)}), cross, 0.08, 0.06, 0.16, {"dmg": 42, "reach": 1.4, "lunge": 0.45, "cancel": C2})
			mv["light3"] = _mv(over(s, {"Torso": V(28, -25), "UpperArm_L": V(-15, 0, 20), "LowerArm_L": V(-100), "Thigh_L": V(-45, 0, 10), "Shin_L": V(60)}),
				over(s, {"Torso": V(-15, 20), "UpperArm_L": V(-155, 0, 30), "LowerArm_L": V(-45), "Thigh_L": V(-10, 0, 10), "Shin_L": V(10), "Head": V(-20, 25)}),
				0.1, 0.07, 0.22, {"dmg": 46, "reach": 1.2, "lunge": 0.3, "kb": 1.8, "stun": 0.42, "cancel": C3, "sfx": "hit_heavy"})
			mv["heavy"] = _mv(over(s, {"Hips": V(0, 20), "Torso": V(-5, 10), "Thigh_R": V(-60, 0, -10), "Shin_R": V(100)}),
				over(s, {"Hips": V(0, 60), "Torso": V(-25, 20), "Thigh_R": V(-95, 0, 55), "Shin_R": V(5), "Foot_R": V(30),
					"Thigh_L": V(-5, 0, 5), "Shin_L": V(10), "UpperArm_R": V(-20, 0, -40), "UpperArm_L": V(-60, 0, 60)}),
				0.17, 0.08, 0.3, {"dmg": 72, "reach": 1.6, "lunge": 0.4, "kb": 4.0, "stun": 0.5, "launch": 6.5, "hitstop": 0.11, "cancel": CH, "sfx": "hit_heavy", "hy": Vector2(0.5, 2.0)})
			mv["air"] = _mv(sh.jump, over(sh.jump, {"Thigh_L": V(-90, 0, 40), "Shin_L": V(5), "Thigh_R": V(20, 0, -10), "Shin_R": V(110), "Torso": V(-10)}),
				0.07, 0.3, 0.1, {"dmg": 50, "reach": 1.3, "kb": 2.2, "hy": Vector2(-0.6, 1.2), "sfx": "hit_heavy"})
			mv["special"] = _mv(s, jab, 0.1, 0.45, 0.25, {"strike2": cross, "alt": true, "rehit": 0.09, "hits": 5, "dmg": 19,
				"lunge": 2.4, "reach": 1.3, "kb": 0.6, "stun": 0.35, "last_kb": 4.5, "cost": 25.0, "cancel": ["ult"], "hitstop": 0.04})
			mv["ult"] = _mv(sh.ult, jab, 0.45, 1.0, 0.45, {"strike2": cross, "alt": true, "hold_wind": true, "rehit": 0.085, "hits": 10,
				"dmg": 24, "dash": 16.0, "reach": 1.2, "kb": 0.2, "stun": 0.45, "last_launch": 10.0, "last_dmg": 80, "last_kb": 3.0,
				"cost": 100.0, "hitstop": 0.035, "sfx": "hit_heavy"})
		"daggers":
			var stab := over(s, {"Torso": V(18, 15), "UpperArm_L": V(-90, 0, 50), "LowerArm_L": V(0), "Hand_L": V(-80)})
			var slash_w := over(s, {"Torso": V(15, -35), "UpperArm_R": V(-85, 0, -70), "LowerArm_R": V(-20), "Hand_R": V(-60)})
			var slash := over(s, {"Torso": V(18, 35), "UpperArm_R": V(-90, 0, 65), "LowerArm_R": V(-5), "Hand_R": V(-70), "Head": V(-10, 10)})
			mv["light1"] = _mv(over(s, {"Torso": V(20, -15)}), stab, 0.06, 0.06, 0.13, {"dmg": 30, "reach": 1.25, "lunge": 0.35, "cancel": C1, "sfx": "slash_hit"})
			mv["light2"] = _mv(slash_w, slash, 0.08, 0.06, 0.15, {"dmg": 36, "reach": 1.35, "lunge": 0.35, "arc": 15.0, "cancel": C2, "sfx": "slash_hit"})
			mv["light3"] = _mv(over(s, {"Hips": V(0, -50), "Torso": V(20, -20)}),
				over(s, {"Hips": V(0, 70), "Torso": V(15, 20), "UpperArm_L": V(-90, 0, 85), "LowerArm_L": V(0), "UpperArm_R": V(-90, 0, -85), "LowerArm_R": V(0), "Hand_L": V(-80), "Hand_R": V(-80)}),
				0.1, 0.08, 0.2, {"dmg": 44, "reach": 1.35, "lunge": 0.35, "arc": -8.0, "kb": 1.8, "stun": 0.42, "cancel": C3, "sfx": "slash_hit"})
			mv["heavy"] = _mv(over(s, {"Torso": V(40), "UpperArm_L": V(40, 0, 20), "UpperArm_R": V(40, 0, -20), "LowerArm_L": V(-20), "LowerArm_R": V(-20), "Thigh_L": V(-60, 0, 12), "Shin_L": V(80)}),
				over(s, {"Torso": V(-20, 10), "UpperArm_L": V(-170, 0, 20), "UpperArm_R": V(-165, 0, -20), "LowerArm_L": V(-10), "LowerArm_R": V(-10), "Head": V(-25, 20), "Thigh_L": V(-20, 0, 10), "Shin_L": V(20)}),
				0.16, 0.08, 0.3, {"dmg": 68, "reach": 1.45, "lunge": 0.5, "kb": 2.5, "stun": 0.5, "launch": 7.5, "hitstop": 0.1, "arc": 80.0, "cancel": CH, "sfx": "slash_hit"})
			mv["air"] = _mv(sh.jump, over(sh.jump, {"UpperArm_R": V(-60, 0, 30), "LowerArm_R": V(-10), "UpperArm_L": V(-70, 0, 40), "Torso": V(30)}),
				0.07, 0.3, 0.1, {"dmg": 46, "reach": 1.3, "kb": 2.0, "hy": Vector2(-0.6, 1.3), "arc": 60.0, "sfx": "slash_hit"})
		"sword":
			var thrust := over(s, {"Torso": V(15, 20), "UpperArm_R": V(-90, 0, 35), "LowerArm_R": V(0), "Hand_R": V(-80), "Thigh_L": V(-50, 0, 10), "Shin_L": V(50)})
			var over_w := over(s, {"UpperArm_R": V(-200, 0, 0), "LowerArm_R": V(-20), "UpperArm_L": V(-190, 0, 10), "LowerArm_L": V(-30), "Torso": V(-15, 10)})
			var over_s := over(s, {"UpperArm_R": V(-75, 0, 30), "LowerArm_R": V(0), "Hand_R": V(-70), "UpperArm_L": V(-75, 0, 10), "LowerArm_L": V(-20), "Torso": V(35, 15), "Thigh_L": V(-55, 0, 10), "Shin_L": V(55)})
			mv["light1"] = _mv(over(s, {"Torso": V(10, -20), "UpperArm_R": V(-30, 0, 10), "LowerArm_R": V(-90)}), thrust, 0.08, 0.06, 0.15, {"dmg": 34, "reach": 1.55, "lunge": 0.3, "cancel": C1, "sfx": "slash_hit"})
			mv["light2"] = _mv(over(s, {"UpperArm_R": V(-165, 0, -25), "LowerArm_R": V(-30), "Torso": V(0, -20)}),
				over(s, {"UpperArm_R": V(-55, 0, 70), "LowerArm_R": V(0), "Hand_R": V(-60), "Torso": V(22, 30)}),
				0.1, 0.06, 0.17, {"dmg": 40, "reach": 1.6, "lunge": 0.3, "arc": 45.0, "cancel": C2, "sfx": "slash_hit"})
			mv["light3"] = _mv(over(s, {"Torso": V(10, 45), "UpperArm_R": V(-90, 0, 75), "LowerArm_R": V(-10)}),
				over(s, {"Torso": V(10, -35), "UpperArm_R": V(-90, 0, -45), "LowerArm_R": V(0), "Hand_R": V(-70)}),
				0.11, 0.07, 0.22, {"dmg": 48, "reach": 1.65, "lunge": 0.35, "arc": 0.0, "kb": 1.9, "stun": 0.42, "cancel": C3, "sfx": "slash_hit"})
			mv["heavy"] = _mv(over_w, over_s, 0.2, 0.08, 0.32, {"dmg": 80, "reach": 1.7, "lunge": 0.4, "kb": 4.0, "stun": 0.55, "launch": 6.0, "hitstop": 0.12, "arc": 88.0, "cancel": CH, "sfx": "hit_heavy"})
			mv["air"] = _mv(over(sh.jump, {"UpperArm_R": V(-190), "LowerArm_R": V(-20)}), over(sh.jump, {"UpperArm_R": V(-70, 0, 20), "LowerArm_R": V(0), "Hand_R": V(-60), "Torso": V(30)}),
				0.08, 0.3, 0.1, {"dmg": 50, "reach": 1.5, "kb": 2.2, "hy": Vector2(-0.6, 1.3), "arc": 80.0, "sfx": "slash_hit"})
			mv["special"] = _mv(over_w, over_s, 0.3, 0.05, 0.35, {"cost": 25.0, "events": [[0.28, "ev_wave"]], "arc": 90.0, "cancel": ["ult"]})
			mv["ult"] = _mv(sh.ult, over(s, {"UpperArm_R": V(-185, 0, -5), "LowerArm_R": V(-5), "Hand_R": V(0), "Head": V(-30, 20), "Torso": V(-10, 0)}),
				0.5, 0.1, 1.8, {"hold_wind": true, "cost": 100.0, "events": [[0.5, "ev_stars"]]})
		"spear", "bell":
			var poke := over(s, {"Torso": V(15, 25), "UpperArm_R": V(-90, 0, 30), "LowerArm_R": V(0), "Hand_R": V(-90), "UpperArm_L": V(-80, 0, 10), "LowerArm_L": V(-40), "Thigh_L": V(-55, 0, 10), "Shin_L": V(55)})
			var cast := over(s, {"Torso": V(10, 20), "UpperArm_L": V(-92, 0, 50), "LowerArm_L": V(0), "Hand_L": V(70)})
			mv["light1"] = _mv(over(s, {"Torso": V(10, -20), "UpperArm_R": V(-20, 0, 10), "LowerArm_R": V(-100)}), poke, 0.08, 0.06, 0.15, {"dmg": 32, "reach": 1.9, "lunge": 0.25, "cancel": C1, "sfx": "slash_hit"})
			mv["light2"] = _mv(over(s, {"Torso": V(10, -30), "UpperArm_R": V(-90, 0, -50), "LowerArm_R": V(-10), "Hand_R": V(-90)}),
				over(s, {"Torso": V(10, 35), "UpperArm_R": V(-90, 0, 75), "LowerArm_R": V(0), "Hand_R": V(-90)}),
				0.1, 0.07, 0.17, {"dmg": 38, "reach": 1.9, "lunge": 0.25, "arc": 10.0, "cancel": C2, "sfx": "slash_hit"})
			mv["light3"] = _mv(over(s, {"Torso": V(10, -30), "UpperArm_R": V(-10, 0, 10), "LowerArm_R": V(-110)}), over(poke, {"Torso": V(25, 30)}),
				0.12, 0.07, 0.22, {"dmg": 46, "reach": 2.05, "lunge": 0.6, "kb": 2.2, "stun": 0.42, "cancel": C3, "sfx": "hit_heavy"})
			mv["heavy"] = _mv(over(s, {"UpperArm_R": V(-175, 0, 0), "LowerArm_R": V(-10), "Hand_R": V(-90), "Torso": V(-15)}),
				over(s, {"UpperArm_R": V(-70, 0, 30), "LowerArm_R": V(0), "Hand_R": V(-90), "Torso": V(35, 15), "Thigh_L": V(-55, 0, 10), "Shin_L": V(55)}),
				0.19, 0.08, 0.3, {"dmg": 70, "reach": 2.0, "lunge": 0.3, "kb": 3.6, "stun": 0.5, "launch": 7.0, "hitstop": 0.1, "arc": 85.0, "cancel": CH, "sfx": "hit_heavy"})
			mv["air"] = _mv(sh.jump, over(sh.jump, {"UpperArm_R": V(-45, 0, 25), "LowerArm_R": V(0), "Hand_R": V(-90), "Torso": V(25)}),
				0.08, 0.3, 0.1, {"dmg": 46, "reach": 1.7, "kb": 2.0, "hy": Vector2(-0.9, 1.2), "sfx": "slash_hit"})
			mv["special"] = _mv(over(s, {"UpperArm_L": V(10, 0, 30), "LowerArm_L": V(-90), "Torso": V(0, -25)}), cast, 0.28, 0.05, 0.32,
				{"cost": 25.0, "events": [[0.26, "ev_orb"]], "cancel": ["ult"]})
			mv["ult"] = _mv(sh.ult, poke, 0.55, 0.9, 0.5, {"hold_wind": true, "cost": 100.0, "events": [[0.55, "ev_beam"]]})
	if id == "sori":
		# malho-sino: mais lento e pesado que a lanca
		for n in ["light1", "light2", "light3", "heavy", "air"]:
			mv[n].startup *= 1.08
			mv[n].recovery *= 1.02
			mv[n].dmg = roundf(mv[n].dmg * 1.18)
			mv[n].reach -= 0.05
			mv[n].sfx = "hit_heavy"
		mv["special"] = _mv(mv.heavy.wind, mv.heavy.strike, 0.34, 0.06, 0.4, {"dmg": 60, "reach": 1.6, "kb": 2.0, "stun": 0.4,
			"cost": 25.0, "events": [[0.34, "ev_toll"]], "cancel": ["ult"], "sfx": "hit_heavy", "arc": 85.0})
		mv["ult"] = _mv(sh.ult, over(sh.ult, {"UpperArm_R": V(-185, 0, -5), "LowerArm_R": V(-5), "Hand_R": V(-90), "Head": V(-30, 20)}),
			0.5, 0.1, 1.9, {"hold_wind": true, "cost": 100.0, "events": [[0.5, "ev_bell"]]})
	if id == "seo":
		mv["special"] = _mv(over(s, {"Torso": V(40), "Head": V(-20)}),
			over(s, {"Torso": V(18, 35), "UpperArm_R": V(-90, 0, 65), "LowerArm_R": V(-5), "Hand_R": V(-70), "UpperArm_L": V(-30, 0, 70), "LowerArm_L": V(-10)}),
			0.32, 0.1, 0.3, {"dmg": 90, "reach": 1.4, "kb": 3.0, "stun": 0.55, "hitstop": 0.12, "arc": 25.0, "cost": 25.0,
				"events": [[0.0, "ev_vanish"], [0.2, "ev_teleport"]], "cancel": ["ult"], "sfx": "slash_hit"})
		mv["ult"] = _mv(sh.ult, over(sh.ult, {"UpperArm_R": V(-130, 0, -20), "LowerArm_R": V(-10), "Head": V(-10, 30)}),
			0.5, 0.1, 1.9, {"hold_wind": true, "cost": 100.0, "events": [[0.5, "ev_army"]]})
	return mv
