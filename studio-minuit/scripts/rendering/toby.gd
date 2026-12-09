class_name Toby
extends Node3D
## Toby, petit bichon maltais blanc : mascotte du jeu.
## Corps duveteux (amas de sphères), grandes oreilles beiges, yeux brillants.
## Animations générées : idle, wag, walk, sit, sleep, jump, play, bark, stretch, celebrate.

const WHITE := Color("#C4BEB4")     # blanc cassé : ne « brûle » pas sous la lumière du studio
const CREAM := Color("#D2C5AD")
const EAR := Color("#D9B98C")       # oreilles crème (nettement plus chaudes que le corps)
const NOSE := Color("#2A2228")
const EYE := Color("#0E0B10")       # yeux noirs

var ap: AnimationPlayer
var current := ""
var accessory_color := Color("#FF62D0")
var accessory := "bandana"
var nose: Node3D
var _eyes: Array[Node3D] = []
var _blink := 3.0


## Toby d'après les photos : poil blanc ébouriffé, oreilles crème repliées,
## yeux brun foncé, truffe brun rosé, langue sortie, queue en panache.
func build(acc := "bandana", acc_color := Color("#FF62D0")) -> void:
	accessory = acc
	accessory_color = acc_color
	for c in get_children():
		c.free()
	_eyes.clear()
	var fur := MK.mat(WHITE, "fur")
	var fur2 := MK.mat(CREAM, "fur")
	MK.blob(self, 0.34, 0.4)
	var body := MK.node(self, "Body", Vector3(0, 0.3, 0))
	MK.add(body, MK.fluff(0.24, 0.16, 34, 12.0, 3), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.32))
	MK.add(body, MK.fluff(0.15, 0.2, 18, 10.0, 4), fur, Vector3(0, -0.02, 0.22), Vector3.ZERO, Vector3(1.05, 1.0, 0.8))
	# couche de poils fins (texture de fourrure) + longue robe qui retombe vers le sol
	MK.add(body, MK.fluff(0.25, 0.07, 90, 24.0, 31), fur, Vector3(0, 0.01, -0.01), Vector3.ZERO, Vector3(1.0, 0.88, 1.3))
	for i in 18:
		var a := TAU * i / 18.0
		var side := Vector3(cos(a) * 0.21, -0.02, sin(a) * 0.3)
		var low := side * 1.14 + Vector3(0, -0.15 - 0.015 * (i % 3), 0)
		MK.add(body, MK.strand([side + Vector3(0, 0.06, 0), side * 1.1 + Vector3(0, -0.06, 0), low], 0.075, 0.045, 1.0, 7, 7), fur if i % 3 else fur2)
	# mèches ébouriffées sur le dos et les flancs (cachées sous la veste)
	for i in (0 if accessory in ["vest", "harness_vest"] else 7):
		var a := -1.2 + i * 0.4
		var root := Vector3(sin(a) * 0.2, 0.12 + cos(a) * 0.06, -0.05 + (i % 3) * 0.08)
		MK.add(body, MK.strand([root, root + Vector3(sin(a) * 0.08, 0.02, -0.05), root + Vector3(sin(a) * 0.13, -0.05, -0.1)], 0.04, 0.004, 0.6, 6, 5), fur)
	match accessory:
		"bandana":
			MK.add(body, MK.cyl_mesh(0.0, 0.1, 0.1, 3), MK.mat(accessory_color, "toon"), Vector3(0, 0.0, 0.33), Vector3(-75, 0, 180), Vector3(1, 1, 0.5))
			MK.add(body, MK.torus_mesh(0.13, 0.16), MK.mat(accessory_color, "toon"), Vector3(0, 0.08, 0.22), Vector3(48, 0, 0))
		"collar":
			MK.add(body, MK.torus_mesh(0.13, 0.155), MK.mat(accessory_color, "gloss"), Vector3(0, 0.08, 0.22), Vector3(48, 0, 0))
			MK.add(body, MK.sphere_mesh(0.035), MK.mat(Color("#FFD45C"), "metal"), Vector3(0, -0.01, 0.34))
		"vest":
			# veste polaire beige (comme sur les photos)
			var fleece := MK.mat(Color("#E6D9BF"), "fur")
			MK.add(body, MK.fluff(0.25, 0.05, 40, 22.0, 9), fleece, Vector3(0, 0.03, 0.04), Vector3.ZERO, Vector3(1.12, 1.0, 1.15))
			MK.add(body, MK.torus_mesh(0.12, 0.175), fleece, Vector3(0, 0.08, 0.24), Vector3(48, 0, 0))
			MK.add(body, MK.torus_mesh(0.135, 0.15), MK.mat(Color("#7FA3C8"), "toon"), Vector3(0, 0.085, 0.25), Vector3(48, 0, 0))
		"harness_vest":
			# veste beige matelassée (couvre le dos) + harnais noir par-dessus
			var beige := MK.mat(Color("#D8C09A"), "soft")
			var quilt := MK.mat(Color("#BFA27A"), "soft")
			MK.add(body, MK.sphere_mesh(0.27, 2), beige, Vector3(0, 0.06, -0.01), Vector3.ZERO, Vector3(1.04, 0.78, 1.32))
			MK.add(body, MK.torus_mesh(0.125, 0.175), beige, Vector3(0, 0.09, 0.25), Vector3(48, 0, 0))
			for k in 4:
				MK.add(body, MK.torus_mesh(0.27, 0.278, 32, 4), quilt, Vector3(0, 0.07, -0.2 + k * 0.12), Vector3(90, 0, 0), Vector3(1.04, 1, 0.8))
			var blk := MK.mat(Color("#18161D"), "gloss")
			MK.add(body, MK.torus_mesh(0.135, 0.165), blk, Vector3(0, 0.09, 0.26), Vector3(48, 0, 0))
			MK.add(body, MK.torus_mesh(0.278, 0.3, 32, 6), blk, Vector3(0, 0.06, 0.1), Vector3(90, 0, 0), Vector3(1.04, 1, 0.8))
			MK.add(body, MK.rounded_box(Vector3(0.075, 0.03, 0.3), 0.012), blk, Vector3(0, 0.272, 0.13))
			MK.add(body, MK.torus_mesh(0.018, 0.032, 12, 6), MK.mat(Color("#D4D4DC"), "metal"), Vector3(0, 0.3, 0.05), Vector3(0, 0, 90))
		"harness":
			var black := MK.mat(Color("#23202A"), "toon")
			MK.add(body, MK.torus_mesh(0.13, 0.16), black, Vector3(0, 0.08, 0.22), Vector3(48, 0, 0))
			MK.add(body, MK.torus_mesh(0.2, 0.235), black, Vector3(0, 0.0, 0.05), Vector3(90, 0, 0), Vector3(1.05, 1, 0.95))
			MK.add(body, MK.rounded_box(Vector3(0.06, 0.03, 0.2), 0.012), black, Vector3(0, 0.215, 0.12))
			MK.add(body, MK.sphere_mesh(0.03), MK.mat(Color("#FF7A3C"), "gloss"), Vector3(0, -0.02, 0.35))
	# tête
	var head := MK.node(body, "Head", Vector3(0, 0.25, 0.27))
	MK.add(head, MK.fluff(0.2, 0.17, 30, 11.0, 5), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 0.98, 1.0))
	MK.add(head, MK.fluff(0.205, 0.06, 70, 22.0, 32), fur, Vector3(0, 0.0, -0.01), Vector3.ZERO, Vector3(1.06, 0.98, 1.0))
	# toupet ébouriffé
	for i in 6:
		var a := -0.9 + i * 0.36
		var root := Vector3(sin(a) * 0.1, 0.16, 0.04 + cos(a) * 0.03)
		MK.add(head, MK.strand([root, root + Vector3(sin(a) * 0.03, 0.03, -0.02), root + Vector3(sin(a) * 0.05, 0.03, -0.06)], 0.034, 0.014, 0.7, 6, 6), fur if i % 2 == 0 else fur2)
	# museau barbu
	MK.add(head, MK.fluff(0.105, 0.22, 16, 9.0, 6), fur, Vector3(0, -0.07, 0.15), Vector3.ZERO, Vector3(1.12, 0.86, 0.95))
	for sx in [-1.0, -0.35, 0.35, 1.0]:
		var r := Vector3(sx * 0.06, -0.12, 0.17)
		MK.add(head, MK.strand([r, r + Vector3(sx * 0.02, -0.035, 0.01), r + Vector3(sx * 0.03, -0.055, -0.01)], 0.034, 0.018, 0.7, 5, 6), fur)
	nose = MK.node(head, "Nose", Vector3(0, -0.03, 0.255))
	MK.add(nose, MK.sphere_mesh(0.044), MK.mat(NOSE, "gloss"), Vector3.ZERO, Vector3.ZERO, Vector3(1.25, 0.95, 0.95))
	MK.add(nose, MK.sphere_mesh(0.012), MK.mat(Color("#C9A3A0"), "glow", 0.8), Vector3(0.016, 0.018, 0.036), Vector3.ZERO, Vector3.ONE, false)
	var mouth := MK.node(head, "Mouth", Vector3(0, -0.12, 0.2))
	MK.add(mouth, MK.sphere_mesh(0.03), MK.mat(Color("#5A2A30"), "toon"), Vector3(0, 0.0, -0.005), Vector3.ZERO, Vector3(1.3, 0.6, 0.6))
	MK.add(mouth, MK.sphere_mesh(0.034), MK.mat(Color("#F07C98"), "toon"), Vector3(0, -0.04, 0.012), Vector3(10, 0, 0), Vector3(0.95, 1.25, 0.42))
	for sx in [-1, 1]:
		var e := MK.node(head, "Eye" + ("L" if sx > 0 else "R"), Vector3(sx * 0.082, 0.035, 0.172))
		MK.add(e, MK.sphere_mesh(0.046), MK.mat(EYE, "gloss"), Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.0, 0.55))
		MK.add(e, MK.sphere_mesh(0.03), MK.mat(Color("#4A2A1A"), "gloss"), Vector3(0, -0.008, 0.012), Vector3.ZERO, Vector3(0.9, 0.9, 0.4))
		MK.add(e, MK.sphere_mesh(0.015), MK.mat(Color.WHITE, "glow", 1.3), Vector3(0.014, 0.018, 0.024), Vector3.ZERO, Vector3.ONE, false)
		MK.add(e, MK.sphere_mesh(0.007), MK.mat(Color.WHITE, "glow", 1.3), Vector3(-0.013, -0.014, 0.025), Vector3.ZERO, Vector3.ONE, false)
		_eyes.append(e)
		# sourcil en mèche
		MK.add(head, MK.strand([Vector3(sx * 0.05, 0.09, 0.17), Vector3(sx * 0.09, 0.11, 0.18), Vector3(sx * 0.13, 0.1, 0.16)], 0.022, 0.004, 0.6, 5, 5), fur2)
		# oreille crème, base dressée et pointe repliée vers l'avant
		# oreille tombante couverte de longs poils légèrement beiges
		var ear := MK.node(head, "Ear" + ("L" if sx > 0 else "R"), Vector3(sx * 0.15, 0.1, -0.02))
		var em := MK.mat(EAR, "fur")
		var em2 := MK.mat(EAR.lerp(WHITE, 0.3), "fur")
		MK.add(ear, MK.fluff(0.075, 0.22, 14, 8.0, 40), em, Vector3(sx * 0.035, -0.04, 0.0), Vector3.ZERO, Vector3(0.7, 1.05, 1.0))
		MK.add(ear, MK.fluff(0.07, 0.25, 12, 8.0, 41), em2, Vector3(sx * 0.055, -0.13, 0.01), Vector3.ZERO, Vector3(0.75, 1.1, 1.0))
		for k in 4:
			var o := Vector3(sx * (0.04 + 0.012 * k), -0.12, -0.03 + k * 0.025)
			MK.add(ear, MK.strand([o, o + Vector3(sx * 0.03, -0.08, 0.0), o + Vector3(sx * 0.02, -0.15, 0.01)], 0.03, 0.004, 0.6, 6, 5), em if k % 2 else em2)
	# pattes
	for leg in [["FL", Vector3(0.12, -0.14, 0.17)], ["FR", Vector3(-0.12, -0.14, 0.17)], ["BL", Vector3(0.12, -0.14, -0.17)], ["BR", Vector3(-0.12, -0.14, -0.17)]]:
		var pv := MK.node(body, "Leg" + leg[0], leg[1])
		MK.add(pv, MK.fluff(0.07, 0.18, 12, 7.0, 50), fur, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(1.0, 1.7, 1.0))
		MK.add(pv, MK.fluff(0.06, 0.25, 10, 8.0, 7), fur2, Vector3(0, -0.13, 0.02), Vector3.ZERO, Vector3(1, 0.7, 1.2))
	# queue en panache relevée sur le dos
	var tail := MK.node(body, "Tail", Vector3(0, 0.12, -0.28))
	for k in 3:
		var o := (k - 1) * 0.035
		MK.add(tail, MK.strand([Vector3(o * 0.5, 0, 0), Vector3(o, 0.12, -0.07), Vector3(o * 1.6, 0.23, -0.02), Vector3(o * 2.2, 0.25, 0.08)], 0.07 - absf(o), 0.015, 0.7, 9, 7), fur if k != 1 else fur2)
	MK.add(tail, MK.fluff(0.07, 0.3, 12, 8.0, 8), fur, Vector3(0, 0.17, -0.06))
	_build_anims()
	play("idle")


## Petits cœurs qui s'envolent (caresse, « boop » sur la truffe).
func hearts(n := 4) -> void:
	for i in n:
		var h := Node3D.new()
		add_child(h)
		h.position = Vector3(randf_range(-0.15, 0.15), 0.75, 0.3)
		var m := MK.mat(Color("#FF5C8A"), "glow", 1.4)
		MK.add(h, MK.sphere_mesh(0.045), m, Vector3(-0.03, 0.02, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(h, MK.sphere_mesh(0.045), m, Vector3(0.03, 0.02, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(h, MK.cyl_mesh(0.0, 0.066, 0.08, 4), m, Vector3(0, -0.03, 0), Vector3(180, 45, 0), Vector3(1, 1, 0.5), false)
		h.scale = Vector3.ONE * 0.2
		var tw := h.create_tween().set_parallel(true)
		var d := 1.1 + i * 0.15
		tw.tween_property(h, "position", h.position + Vector3(randf_range(-0.25, 0.25), 0.7, 0), d).set_delay(i * 0.12)
		tw.tween_property(h, "scale", Vector3.ONE * 1.2, 0.3).set_delay(i * 0.12)
		tw.chain().tween_property(h, "scale", Vector3.ZERO, 0.25)
		tw.chain().tween_callback(h.queue_free)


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
		"Body/Head/EarL:rotation": [[0, Vector3.ZERO], [0.35, Vector3(0, 0, 14)], [0.7, Vector3.ZERO]],
		"Body/Head/EarR:rotation": [[0, Vector3.ZERO], [0.35, Vector3(0, 0, -14)], [0.7, Vector3.ZERO]],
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
	A["run"] = [0.32, true, {
		"Body:position": [[0, Vector3(0, 0.3, 0)], [0.08, Vector3(0, 0.37, 0)], [0.16, Vector3(0, 0.3, 0)], [0.24, Vector3(0, 0.37, 0)], [0.32, Vector3(0, 0.3, 0)]],
		"Body:rotation": [[0, Vector3(6, 0, 0)], [0.08, Vector3(-6, 0, 0)], [0.16, Vector3(6, 0, 0)], [0.24, Vector3(-6, 0, 0)], [0.32, Vector3(6, 0, 0)]],
		"Body/LegFL:rotation": [[0, Vector3(-55, 0, 0)], [0.16, Vector3(45, 0, 0)], [0.32, Vector3(-55, 0, 0)]],
		"Body/LegFR:rotation": [[0, Vector3(-45, 0, 0)], [0.16, Vector3(50, 0, 0)], [0.32, Vector3(-45, 0, 0)]],
		"Body/LegBL:rotation": [[0, Vector3(50, 0, 0)], [0.16, Vector3(-45, 0, 0)], [0.32, Vector3(50, 0, 0)]],
		"Body/LegBR:rotation": [[0, Vector3(45, 0, 0)], [0.16, Vector3(-50, 0, 0)], [0.32, Vector3(45, 0, 0)]],
		"Body/Head/EarL:rotation": [[0, Vector3(-30, 0, 20)], [0.16, Vector3(10, 0, -10)], [0.32, Vector3(-30, 0, 20)]],
		"Body/Head/EarR:rotation": [[0, Vector3(-30, 0, -20)], [0.16, Vector3(10, 0, 10)], [0.32, Vector3(-30, 0, -20)]],
		"Body/Tail:rotation": [[0, Vector3(-45, -25, 0)], [0.16, Vector3(-45, 25, 0)], [0.32, Vector3(-45, -25, 0)]],
	}]
	A["happy"] = [1.6, false, {
		"Body:rotation": [[0, Vector3.ZERO], [0.2, Vector3(0, 0, 8)], [0.4, Vector3(0, 0, -8)], [0.6, Vector3(0, 0, 8)], [0.8, Vector3(0, 0, -8)], [1.2, Vector3(0, 0, 0)]],
		"Body/Head:rotation": [[0, Vector3.ZERO], [0.3, Vector3(-18, 0, 22)], [0.9, Vector3(-18, 0, -18)], [1.4, Vector3(-8, 0, 10)], [1.6, Vector3.ZERO]],
		"Body/Head/EarL:rotation": [[0, Vector3.ZERO], [0.3, Vector3(0, 0, 30)], [1.4, Vector3(0, 0, 20)], [1.6, Vector3.ZERO]],
		"Body/Head/EarR:rotation": [[0, Vector3.ZERO], [0.3, Vector3(0, 0, -30)], [1.4, Vector3(0, 0, -20)], [1.6, Vector3.ZERO]],
		"Body/Tail:rotation": [[0, Vector3(-40, -45, 0)], [0.1, Vector3(-40, 45, 0)], [0.2, Vector3(-40, -45, 0)], [0.3, Vector3(-40, 45, 0)], [0.4, Vector3(-40, -45, 0)], [0.5, Vector3(-40, 45, 0)], [0.6, Vector3(-40, -45, 0)], [0.7, Vector3(-40, 45, 0)], [0.8, Vector3(-40, -45, 0)], [1.6, Vector3(-30, 0, 0)]],
		"Body/Head/Mouth:scale": [[0, Vector3.ONE], [0.3, Vector3(1.1, 1.3, 1.1)], [1.4, Vector3(1.1, 1.3, 1.1)], [1.6, Vector3.ONE]],
	}]
	A["boop"] = [1.4, false, {
		"Body:position": [[0, Vector3(0, 0.3, 0)], [0.08, Vector3(0, 0.3, -0.05)], [0.5, Vector3(0, 0.3, -0.02)], [0.7, Vector3(0, 0.36, 0)], [0.9, Vector3(0, 0.3, 0)]],
		"Body/Head:rotation": [[0, Vector3.ZERO], [0.08, Vector3(-22, 0, 0)], [0.3, Vector3(-10, 0, 0)], [0.45, Vector3(-6, 18, 0)], [0.55, Vector3(-6, -18, 0)], [0.65, Vector3(-6, 14, 0)], [0.75, Vector3(-6, -10, 0)], [1.0, Vector3(-12, 0, 16)], [1.4, Vector3.ZERO]],
		"Body/Head/EarL:rotation": [[0, Vector3.ZERO], [0.08, Vector3(-40, 0, 25)], [0.8, Vector3(-10, 0, 10)], [1.4, Vector3.ZERO]],
		"Body/Head/EarR:rotation": [[0, Vector3.ZERO], [0.08, Vector3(-40, 0, -25)], [0.8, Vector3(-10, 0, -10)], [1.4, Vector3.ZERO]],
		"Body/Tail:rotation": [[0, Vector3(-30, 0, 0)], [0.6, Vector3(-40, -40, 0)], [0.7, Vector3(-40, 40, 0)], [0.8, Vector3(-40, -40, 0)], [0.9, Vector3(-40, 40, 0)], [1.0, Vector3(-40, -40, 0)], [1.1, Vector3(-40, 40, 0)], [1.4, Vector3(-30, 0, 0)]],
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
	_voice(name)
	for e in _eyes:
		if is_instance_valid(e):
			e.scale.y = 0.12 if name == "sleep" else 1.0


## Petits sons de Toby (seulement le Toby du studio : voice = true),
## espacés pour ne jamais devenir envahissants.
var voice := false
var _voice_cd := 0.0


func _voice(name: String) -> void:
	if not voice:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _voice_cd:
		return
	var snd: String = {"happy": "toby_pant", "wag": "toby_pant", "play": "toby_pant", "boop": "yip", "jump": "yip", "sleep": "toby_snore", "bark": "bark"}.get(name, "")
	if snd == "":
		return
	if name == "wag" and randf() > 0.35:
		return
	_voice_cd = now + 6.0
	Sfx.play(snd, 0.06, -7.0 if snd != "bark" else -3.0)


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
