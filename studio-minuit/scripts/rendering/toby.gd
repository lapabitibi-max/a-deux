class_name Toby
extends Node3D
## Toby, petit bichon maltais blanc : mascotte du jeu.
## Corps duveteux (amas de sphères), grandes oreilles beiges, yeux brillants.
## Animations générées : idle, wag, walk, sit, sleep, jump, play, bark, stretch, celebrate.

const WHITE := Color("#FFFFFF")
const CREAM := Color("#F6EEE6")
const EAR := Color("#EED9C0")

var ap: AnimationPlayer
var current := ""
var accessory_color := Color("#FF62D0")
var accessory := "bandana"
var _eyes: Array[Node3D] = []
var _blink := 3.0


func build(acc := "bandana", acc_color := Color("#FF62D0")) -> void:
	accessory = acc
	accessory_color = acc_color
	for c in get_children():
		c.free()
	_eyes.clear()
	var fur := MK.mat(WHITE, "fur")
	var fur2 := MK.mat(CREAM, "fur")
	var body := MK.node(self, "Body", Vector3(0, 0.3, 0))
	MK.add(body, MK.sphere_mesh(0.24, 2), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.92, 1.3))
	var clumps := [Vector3(0.16, 0.1, 0.12), Vector3(-0.16, 0.1, 0.12), Vector3(0.18, 0.05, -0.12), Vector3(-0.18, 0.05, -0.12),
		Vector3(0, 0.18, -0.05), Vector3(0, 0.16, 0.15), Vector3(0.12, -0.08, 0.2), Vector3(-0.12, -0.08, 0.2), Vector3(0, 0.12, -0.22)]
	for i in clumps.size():
		MK.add(body, MK.sphere_mesh(0.12 + (i % 3) * 0.015), fur if i % 2 == 0 else fur2, clumps[i])
	# accessoire au cou
	if accessory == "bandana":
		MK.add(body, MK.cyl_mesh(0.0, 0.1, 0.1, 3), MK.mat(accessory_color, "toon"), Vector3(0, 0.0, 0.33), Vector3(-75, 0, 180), Vector3(1, 1, 0.5))
		MK.add(body, MK.torus_mesh(0.13, 0.16), MK.mat(accessory_color, "toon"), Vector3(0, 0.08, 0.22), Vector3(48, 0, 0))
	elif accessory == "collar":
		MK.add(body, MK.torus_mesh(0.13, 0.155), MK.mat(accessory_color, "gloss"), Vector3(0, 0.08, 0.22), Vector3(48, 0, 0))
		MK.add(body, MK.sphere_mesh(0.035), MK.mat(Color("#FFD45C"), "metal"), Vector3(0, -0.01, 0.34))
	# tête
	var head := MK.node(body, "Head", Vector3(0, 0.24, 0.26))
	MK.add(head, MK.sphere_mesh(0.22, 2), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.05, 0.98, 1.0))
	for p in [Vector3(0, 0.17, -0.02), Vector3(0.12, 0.13, 0.0), Vector3(-0.12, 0.13, 0.0), Vector3(0.14, -0.04, 0.08), Vector3(-0.14, -0.04, 0.08)]:
		MK.add(head, MK.sphere_mesh(0.1), fur2 if p.y > 0.1 else fur, p)
	MK.add(head, MK.sphere_mesh(0.11), fur, Vector3(0, -0.06, 0.16), Vector3.ZERO, Vector3(1.1, 0.85, 0.9))
	MK.add(head, MK.sphere_mesh(0.042), MK.mat(Color("#1A1424"), "gloss"), Vector3(0, -0.02, 0.26), Vector3.ZERO, Vector3(1.2, 0.9, 1))
	MK.add(head, MK.sphere_mesh(0.012), MK.mat(Color.WHITE, "glow"), Vector3(0.012, 0.0, 0.295), Vector3.ZERO, Vector3.ONE, false)
	var mouth := MK.node(head, "Mouth", Vector3(0, -0.11, 0.21))
	MK.add(mouth, MK.sphere_mesh(0.035), MK.mat(Color("#FF8FA0"), "toon"), Vector3(0, -0.01, 0.0), Vector3.ZERO, Vector3(1, 0.7, 0.6))
	for sx in [-1, 1]:
		var e := MK.node(head, "Eye" + ("L" if sx > 0 else "R"), Vector3(sx * 0.085, 0.04, 0.18))
		MK.add(e, MK.sphere_mesh(0.045), MK.mat(Color("#1E1428"), "gloss"), Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.05, 0.55))
		MK.add(e, MK.sphere_mesh(0.016), MK.mat(Color.WHITE, "glow", 1.3), Vector3(0.014, 0.018, 0.022), Vector3.ZERO, Vector3.ONE, false)
		MK.add(e, MK.sphere_mesh(0.008), MK.mat(Color.WHITE, "glow", 1.3), Vector3(-0.012, -0.015, 0.024), Vector3.ZERO, Vector3.ONE, false)
		_eyes.append(e)
		var ear := MK.node(head, "Ear" + ("L" if sx > 0 else "R"), Vector3(sx * 0.17, 0.08, -0.02))
		MK.add(ear, MK.sphere_mesh(0.085), MK.mat(EAR, "fur"), Vector3(sx * 0.03, -0.1, 0), Vector3.ZERO, Vector3(0.65, 1.35, 0.8))
		MK.add(ear, MK.sphere_mesh(0.06), MK.mat(EAR.lightened(0.1), "fur"), Vector3(sx * 0.04, -0.19, 0.01))
	# joues roses
	for sx in [-1, 1]:
		MK.add(head, MK.sphere_mesh(0.03), MK.mat(Color(1, 0.6, 0.7, 0.45), "alpha"), Vector3(sx * 0.13, -0.05, 0.16), Vector3.ZERO, Vector3(1, 0.6, 0.4), false)
	# pattes
	for leg in [["FL", Vector3(0.12, -0.14, 0.16)], ["FR", Vector3(-0.12, -0.14, 0.16)], ["BL", Vector3(0.12, -0.14, -0.16)], ["BR", Vector3(-0.12, -0.14, -0.16)]]:
		var pv := MK.node(body, "Leg" + leg[0], leg[1])
		MK.add(pv, MK.capsule_mesh(0.06, 0.18), fur, Vector3(0, -0.06, 0))
		MK.add(pv, MK.sphere_mesh(0.055), fur2, Vector3(0, -0.13, 0.02), Vector3.ZERO, Vector3(1, 0.7, 1.2))
	# queue
	var tail := MK.node(body, "Tail", Vector3(0, 0.12, -0.28))
	MK.add(tail, MK.sphere_mesh(0.09), fur, Vector3(0, 0.07, -0.03))
	MK.add(tail, MK.sphere_mesh(0.075), fur2, Vector3(0, 0.15, 0.01))
	MK.add(tail, MK.sphere_mesh(0.06), fur, Vector3(0, 0.2, 0.06))
	_build_anims()
	play("idle")


func _build_anims() -> void:
	ap = AnimationPlayer.new()
	ap.name = "AP"
	add_child(ap)
	ap.playback_default_blend_time = 0.2
	var lib := AnimationLibrary.new()
	var rest := {
		"Body:position": Vector3(0, 0.3, 0), "Body:rotation": Vector3.ZERO,
		"Body/Head:rotation": Vector3.ZERO, "Body/Tail:rotation": Vector3(-20, 0, 0),
		"Body/Head/EarL:rotation": Vector3.ZERO, "Body/Head/EarR:rotation": Vector3.ZERO,
		"Body/LegFL:rotation": Vector3.ZERO, "Body/LegFR:rotation": Vector3.ZERO,
		"Body/LegBL:rotation": Vector3.ZERO, "Body/LegBR:rotation": Vector3.ZERO,
		"Body/Head/Mouth:scale": Vector3.ONE,
	}
	var A := {}
	A["idle"] = [2.0, true, {
		"Body:position": [[0, Vector3(0, 0.3, 0)], [1, Vector3(0, 0.305, 0)], [2, Vector3(0, 0.3, 0)]],
		"Body/Tail:rotation": [[0, Vector3(-20, -18, 0)], [0.5, Vector3(-20, 18, 0)], [1, Vector3(-20, -18, 0)], [1.5, Vector3(-20, 18, 0)], [2, Vector3(-20, -18, 0)]],
		"Body/Head:rotation": [[0, Vector3(0, 0, 0)], [1, Vector3(-4, 0, 6)], [2, Vector3(0, 0, 0)]],
	}]
	A["wag"] = [0.5, true, {
		"Body/Tail:rotation": [[0, Vector3(-30, -35, 0)], [0.125, Vector3(-30, 35, 0)], [0.25, Vector3(-30, -35, 0)], [0.375, Vector3(-30, 35, 0)], [0.5, Vector3(-30, -35, 0)]],
		"Body/Head:rotation": [[0, Vector3(-6, 0, 10)], [0.25, Vector3(-6, 0, 12)], [0.5, Vector3(-6, 0, 10)]],
		"Body:rotation": [[0, Vector3(0, 0, 3)], [0.25, Vector3(0, 0, -3)], [0.5, Vector3(0, 0, 3)]],
		"Body/Head/EarL:rotation": [[0, Vector3(0, 0, 10)], [0.25, Vector3(0, 0, -5)], [0.5, Vector3(0, 0, 10)]],
		"Body/Head/EarR:rotation": [[0, Vector3(0, 0, -10)], [0.25, Vector3(0, 0, 5)], [0.5, Vector3(0, 0, -10)]],
	}]
	A["walk"] = [0.5, true, {
		"Body:position": [[0, Vector3(0, 0.3, 0)], [0.125, Vector3(0, 0.33, 0)], [0.25, Vector3(0, 0.3, 0)], [0.375, Vector3(0, 0.33, 0)], [0.5, Vector3(0, 0.3, 0)]],
		"Body/LegFL:rotation": [[0, Vector3(-35, 0, 0)], [0.25, Vector3(35, 0, 0)], [0.5, Vector3(-35, 0, 0)]],
		"Body/LegBR:rotation": [[0, Vector3(-35, 0, 0)], [0.25, Vector3(35, 0, 0)], [0.5, Vector3(-35, 0, 0)]],
		"Body/LegFR:rotation": [[0, Vector3(35, 0, 0)], [0.25, Vector3(-35, 0, 0)], [0.5, Vector3(35, 0, 0)]],
		"Body/LegBL:rotation": [[0, Vector3(35, 0, 0)], [0.25, Vector3(-35, 0, 0)], [0.5, Vector3(35, 0, 0)]],
		"Body/Tail:rotation": [[0, Vector3(-30, -20, 0)], [0.25, Vector3(-30, 20, 0)], [0.5, Vector3(-30, -20, 0)]],
		"Body/Head/EarL:rotation": [[0, Vector3(0, 0, 8)], [0.25, Vector3(0, 0, -4)], [0.5, Vector3(0, 0, 8)]],
		"Body/Head/EarR:rotation": [[0, Vector3(0, 0, -8)], [0.25, Vector3(0, 0, 4)], [0.5, Vector3(0, 0, -8)]],
	}]
	A["sit"] = [2.0, true, {
		"Body:position": [[0, Vector3(0, 0.3, -0.04)]],
		"Body:rotation": [[0, Vector3(-28, 0, 0)]],
		"Body/Head:rotation": [[0, Vector3(25, 0, 0)], [1, Vector3(22, 0, 8)], [2, Vector3(25, 0, 0)]],
		"Body/LegBL:rotation": [[0, Vector3(-60, 0, 0)]],
		"Body/LegBR:rotation": [[0, Vector3(-60, 0, 0)]],
		"Body/LegFL:rotation": [[0, Vector3(28, 0, 0)]],
		"Body/LegFR:rotation": [[0, Vector3(28, 0, 0)]],
		"Body/Tail:rotation": [[0, Vector3(30, -15, 0)], [1, Vector3(30, 15, 0)], [2, Vector3(30, -15, 0)]],
	}]
	A["sleep"] = [3.0, true, {
		"Body:position": [[0, Vector3(0, 0.18, 0)], [1.5, Vector3(0, 0.19, 0)], [3, Vector3(0, 0.18, 0)]],
		"Body/Head:rotation": [[0, Vector3(22, 0, 20)]],
		"Body/LegFL:rotation": [[0, Vector3(-80, 0, 0)]],
		"Body/LegFR:rotation": [[0, Vector3(-80, 0, 0)]],
		"Body/LegBL:rotation": [[0, Vector3(80, 0, 0)]],
		"Body/LegBR:rotation": [[0, Vector3(80, 0, 0)]],
		"Body/Tail:rotation": [[0, Vector3(40, 60, 0)]],
		"Body/Head/EarL:rotation": [[0, Vector3(0, 0, 15)]],
		"Body/Head/EarR:rotation": [[0, Vector3(0, 0, -15)]],
	}]
	A["jump"] = [0.7, false, {
		"Body:position": [[0, Vector3(0, 0.3, 0)], [0.1, Vector3(0, 0.26, 0)], [0.35, Vector3(0, 0.62, 0)], [0.6, Vector3(0, 0.3, 0)], [0.7, Vector3(0, 0.3, 0)]],
		"Body:rotation": [[0, Vector3.ZERO], [0.2, Vector3(-15, 0, 0)], [0.45, Vector3(10, 0, 0)], [0.7, Vector3.ZERO]],
		"Body/LegFL:rotation": [[0, Vector3.ZERO], [0.3, Vector3(-50, 0, 0)], [0.6, Vector3.ZERO]],
		"Body/LegFR:rotation": [[0, Vector3.ZERO], [0.3, Vector3(-50, 0, 0)], [0.6, Vector3.ZERO]],
		"Body/LegBL:rotation": [[0, Vector3.ZERO], [0.3, Vector3(50, 0, 0)], [0.6, Vector3.ZERO]],
		"Body/LegBR:rotation": [[0, Vector3.ZERO], [0.3, Vector3(50, 0, 0)], [0.6, Vector3.ZERO]],
		"Body/Tail:rotation": [[0, Vector3(-40, -30, 0)], [0.2, Vector3(-40, 30, 0)], [0.4, Vector3(-40, -30, 0)], [0.7, Vector3(-40, 30, 0)]],
		"Body/Head/EarL:rotation": [[0, Vector3.ZERO], [0.35, Vector3(0, 0, 40)], [0.7, Vector3.ZERO]],
		"Body/Head/EarR:rotation": [[0, Vector3.ZERO], [0.35, Vector3(0, 0, -40)], [0.7, Vector3.ZERO]],
	}]
	A["play"] = [0.8, true, {
		"Body:position": [[0, Vector3(0, 0.27, 0.0)], [0.2, Vector3(0, 0.36, 0.02)], [0.4, Vector3(0, 0.27, 0.0)], [0.6, Vector3(0, 0.36, 0.02)], [0.8, Vector3(0, 0.27, 0.0)]],
		"Body:rotation": [[0, Vector3(12, 0, 0)], [0.2, Vector3(-8, 0, 0)], [0.4, Vector3(12, 0, 0)], [0.6, Vector3(-8, 0, 0)], [0.8, Vector3(12, 0, 0)]],
		"Body/LegFL:rotation": [[0, Vector3(-40, 0, 0)], [0.2, Vector3(10, 0, 0)], [0.4, Vector3(-40, 0, 0)], [0.6, Vector3(10, 0, 0)], [0.8, Vector3(-40, 0, 0)]],
		"Body/LegFR:rotation": [[0, Vector3(-40, 0, 0)], [0.2, Vector3(10, 0, 0)], [0.4, Vector3(-40, 0, 0)], [0.6, Vector3(10, 0, 0)], [0.8, Vector3(-40, 0, 0)]],
		"Body/Tail:rotation": [[0, Vector3(-40, -40, 0)], [0.1, Vector3(-40, 40, 0)], [0.2, Vector3(-40, -40, 0)], [0.3, Vector3(-40, 40, 0)], [0.4, Vector3(-40, -40, 0)], [0.5, Vector3(-40, 40, 0)], [0.6, Vector3(-40, -40, 0)], [0.7, Vector3(-40, 40, 0)], [0.8, Vector3(-40, -40, 0)]],
		"Body/Head:rotation": [[0, Vector3(-10, 0, -10)], [0.4, Vector3(-10, 0, 10)], [0.8, Vector3(-10, 0, -10)]],
	}]
	A["bark"] = [0.8, false, {
		"Body/Head:rotation": [[0, Vector3.ZERO], [0.08, Vector3(-18, 0, 0)], [0.2, Vector3(4, 0, 0)], [0.4, Vector3(-18, 0, 0)], [0.55, Vector3(4, 0, 0)], [0.8, Vector3.ZERO]],
		"Body/Head/Mouth:scale": [[0, Vector3.ONE], [0.08, Vector3(1.3, 2.2, 1.2)], [0.2, Vector3.ONE], [0.4, Vector3(1.3, 2.2, 1.2)], [0.55, Vector3.ONE]],
		"Body/Tail:rotation": [[0, Vector3(-30, -30, 0)], [0.2, Vector3(-30, 30, 0)], [0.4, Vector3(-30, -30, 0)], [0.6, Vector3(-30, 30, 0)], [0.8, Vector3(-30, 0, 0)]],
	}]
	A["stretch"] = [2.0, false, {
		"Body:rotation": [[0, Vector3.ZERO], [0.5, Vector3(18, 0, 0)], [1.4, Vector3(18, 0, 0)], [2, Vector3.ZERO]],
		"Body:position": [[0, Vector3(0, 0.3, 0)], [0.5, Vector3(0, 0.26, -0.03)], [1.4, Vector3(0, 0.26, -0.03)], [2, Vector3(0, 0.3, 0)]],
		"Body/LegFL:rotation": [[0, Vector3.ZERO], [0.5, Vector3(-70, 0, 0)], [1.4, Vector3(-70, 0, 0)], [2, Vector3.ZERO]],
		"Body/LegFR:rotation": [[0, Vector3.ZERO], [0.5, Vector3(-70, 0, 0)], [1.4, Vector3(-70, 0, 0)], [2, Vector3.ZERO]],
		"Body/Head:rotation": [[0, Vector3.ZERO], [0.6, Vector3(-25, 0, 0)], [1.4, Vector3(-25, 0, 0)], [2, Vector3.ZERO]],
		"Body/Tail:rotation": [[0, Vector3(-20, 0, 0)], [0.8, Vector3(-60, 0, 0)], [2, Vector3(-20, 0, 0)]],
	}]
	for name in A:
		var spec: Array = A[name]
		var an := Animation.new()
		an.length = spec[0]
		an.loop_mode = Animation.LOOP_LINEAR if spec[1] else Animation.LOOP_NONE
		var all := rest.duplicate()
		for k in spec[2]:
			all[k] = spec[2][k]
		for path in all:
			var ti := an.add_track(Animation.TYPE_VALUE)
			an.track_set_path(ti, NodePath(path))
			an.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
			var keys = all[path]
			if typeof(keys) == TYPE_VECTOR3:
				keys = [[0.0, keys]]
			var rot: bool = String(path).ends_with(":rotation")
			for kf in keys:
				var v: Vector3 = kf[1]
				an.track_insert_key(ti, float(kf[0]), Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z)) if rot else v)
		lib.add_animation(name, an)
	ap.add_animation_library("", lib)
	ap.animation_finished.connect(func(_n): play("idle"))


func play(name: String) -> void:
	if ap == null or not ap.has_animation(name):
		return
	if name == current and ap.is_playing() and ap.get_animation(name).loop_mode != Animation.LOOP_NONE:
		return
	current = name
	ap.play(name)
	for e in _eyes:
		if is_instance_valid(e):
			e.scale.y = 0.12 if name == "sleep" else 1.0


func _process(delta: float) -> void:
	if current == "sleep":
		return
	_blink -= delta
	if _blink <= 0.0:
		_blink = randf_range(2.5, 6.0)
		for e in _eyes:
			if is_instance_valid(e):
				var tw := create_tween()
				tw.tween_property(e, "scale:y", 0.12, 0.05)
				tw.tween_property(e, "scale:y", 1.0, 0.08)
