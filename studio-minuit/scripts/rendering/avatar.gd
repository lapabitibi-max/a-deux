class_name Avatar
extends Node3D
## Personnage 3D chibi entièrement personnalisable.
## Squelette hiérarchique (hanches > torse > cou > tête, épaules > coudes,
## hanches > genoux) animé par une bibliothèque d'animations générées.
## Les vêtements et accessoires sont attachés aux articulations.

signal anim_finished(name: String)

const ANIMS_LOOP := ["idle", "idle_look", "walk", "sit", "type", "film", "talk", "wave", "dance", "sleep", "think", "play_pet", "eat", "phone", "sing", "game"]

var data: Dictionary = {}
var opts: Dictionary = {}
var ap: AnimationPlayer
var j := {}                  # articulations
var _eyes: Array[Node3D] = []
var _blink_t := 2.0
var current := ""
var _rest := {}


func _init() -> void:
	opts = DB.options.get("avatar", {})


func build(avatar: Dictionary) -> void:
	data = avatar.duplicate(true)
	for c in get_children():
		c.free()
	j.clear()
	_eyes.clear()
	var body := str(data.get("body", "regular"))
	var wscale: float = {"slim": 0.88, "regular": 1.0, "round": 1.18, "tall": 0.96}.get(body, 1.0)
	var leg := 1.12 if body == "tall" else 1.0
	var skin := _col("skin", data.get("skin", 1))
	var top_c := _col("clothes_colors", data.get("top_color", 0))
	var bot_c := _col("clothes_colors", data.get("bottom_color", 0))
	var shoe_c := _col("clothes_colors", data.get("shoes_color", 1))
	var acc_c := _col("clothes_colors", data.get("accent_color", 4))
	var hair_c := _col("hair_color", data.get("hair_color", 1))

	var hip_y := 0.46 * leg
	MK.blob(self, 0.42, 0.4)
	var hips := MK.node(self, "Hips", Vector3(0, hip_y, 0))
	j.hips = hips
	var torso := MK.node(hips, "Torso", Vector3(0, 0.02, 0))
	j.torso = torso
	var tw := 0.36 * wscale
	var th := 0.36 * (1.06 if body == "tall" else 1.0)
	var top := str(data.get("top", "hoodie"))
	var bottom := str(data.get("bottom", "pants"))
	# torse (haut du vêtement)
	MK.add(torso, MK.rounded_box(Vector3(tw, th, 0.25 * wscale), 0.1), MK.mat(top_c, "toon"), Vector3(0, th * 0.5, 0))
	# bassin (bas du vêtement)
	MK.add(hips, MK.rounded_box(Vector3(tw * 0.98, 0.14, 0.24 * wscale), 0.07), MK.mat(bot_c if bottom != "skirt" else bot_c, "toon"), Vector3(0, 0.0, 0))
	match top:
		"hoodie":
			MK.add(torso, MK.torus_mesh(0.08, 0.16), MK.mat(top_c.darkened(0.12), "toon"), Vector3(0, th + 0.0, -0.06), Vector3(70, 0, 0), Vector3(1.1, 1, 0.9))
			MK.add(torso, MK.rounded_box(Vector3(tw * 0.62, 0.1, 0.04), 0.03), MK.mat(top_c.darkened(0.1), "toon"), Vector3(0, th * 0.28, 0.125 * wscale))
			for sx in [-1, 1]:
				MK.add(torso, MK.capsule_mesh(0.008, 0.12), MK.mat(CREAM_C, "toon"), Vector3(0.04 * sx, th - 0.07, 0.13 * wscale), Vector3(0, 0, 0))
			# logo couronne sur le hoodie
			MK.add(torso, MK.rounded_box(Vector3(0.08, 0.05, 0.01), 0.01), MK.mat(acc_c, "toon"), Vector3(-0.07 * wscale, th * 0.72, 0.126 * wscale))
		"sweater":
			MK.add(torso, MK.rounded_box(Vector3(tw * 1.02, 0.05, 0.255 * wscale), 0.025), MK.mat(top_c.darkened(0.15), "toon"), Vector3(0, 0.03, 0))
			MK.add(torso, MK.rounded_box(Vector3(tw * 1.01, 0.04, 0.255 * wscale), 0.02), MK.mat(acc_c, "toon"), Vector3(0, th * 0.62, 0))
		"jacket":
			MK.add(torso, MK.rounded_box(Vector3(tw * 0.34, th * 0.9, 0.02), 0.01), MK.mat(acc_c, "toon"), Vector3(0, th * 0.5, 0.126 * wscale))
			MK.add(torso, MK.rounded_box(Vector3(tw * 1.04, 0.06, 0.26 * wscale), 0.03), MK.mat(top_c.darkened(0.2), "toon"), Vector3(0, th - 0.02, 0))
		"dress_top":
			MK.add(hips, MK.cyl_mesh(tw * 0.5, tw * 0.75, 0.26), MK.mat(top_c, "toon"), Vector3(0, -0.08, 0))
		"tank":
			MK.add(torso, MK.rounded_box(Vector3(tw * 0.5, 0.04, 0.02), 0.01), MK.mat(acc_c, "toon"), Vector3(0, th * 0.55, 0.126 * wscale))
		"tshirt":
			MK.add(torso, MK.rounded_box(Vector3(0.09, 0.09, 0.01), 0.02), MK.mat(acc_c, "toon"), Vector3(0, th * 0.62, 0.126 * wscale))
	if bottom == "skirt":
		MK.add(hips, MK.cyl_mesh(tw * 0.5, tw * 0.72, 0.22), MK.mat(bot_c, "toon"), Vector3(0, -0.07, 0))

	# cou + tête
	var neck := MK.node(torso, "Neck", Vector3(0, th, 0))
	j.neck = neck
	MK.add(neck, MK.cyl_mesh(0.06, 0.07, 0.08), MK.mat(skin, "toon"), Vector3(0, 0.02, 0))
	var head := MK.node(neck, "Head", Vector3(0, 0.33, 0.0))
	head.scale = Vector3.ONE * 0.9   # proportions V5 : tête un peu moins dominante
	j.head = head
	_build_head(head, skin, hair_c, acc_c)

	# bras
	var sleeves := top in ["hoodie", "sweater", "jacket"]
	var short_sleeves := top in ["tshirt", "dress_top"]
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0
		var sh := MK.node(torso, "Shoulder" + side, Vector3(sx * (tw * 0.5 + 0.035), th - 0.06, 0))
		j["shoulder" + side] = sh
		var arm_c := top_c if (sleeves or short_sleeves) else skin
		MK.add(sh, MK.capsule_mesh(0.058, 0.22), MK.mat(arm_c, "toon"), Vector3(0, -0.09, 0))
		var el := MK.node(sh, "Elbow" + side, Vector3(0, -0.19, 0))
		j["elbow" + side] = el
		MK.add(el, MK.capsule_mesh(0.052, 0.2), MK.mat(top_c if sleeves else skin, "toon"), Vector3(0, -0.08, 0))
		if sleeves:
			MK.add(el, MK.cyl_mesh(0.056, 0.056, 0.03), MK.mat(top_c.darkened(0.15), "toon"), Vector3(0, -0.16, 0))
		# main : paume, pouce vers l'avant, quatre doigts légèrement repliés
		var sk := MK.mat(skin, "toon")
		MK.add(el, MK.rounded_box(Vector3(0.085, 0.095, 0.06), 0.03), sk, Vector3(0, -0.2, 0.0))
		MK.add(el, MK.capsule_mesh(0.019, 0.07), sk, Vector3(-0.04 * sx, -0.19, 0.03), Vector3(30, 0, 30.0 * sx))
		for fi in 4:
			MK.add(el, MK.capsule_mesh(0.0145, 0.062), sk, Vector3(-0.03 + fi * 0.02, -0.258 + absf(fi - 1.5) * 0.004, 0.008), Vector3(14, 0, 0), Vector3.ONE, false)
		var hand := MK.node(el, "Hand" + side, Vector3(0, -0.21, 0.02))
		j["hand" + side] = hand

	# jambes
	var shoes := str(data.get("shoes", "sneakers"))
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0
		var hp := MK.node(hips, "Hip" + side, Vector3(sx * tw * 0.24, -0.04, 0))
		j["hip" + side] = hp
		var thigh_c := bot_c if bottom in ["pants", "joggers", "shorts"] else skin
		MK.add(hp, MK.capsule_mesh(0.075 * clampf(wscale, 0.9, 1.15), 0.24 * leg), MK.mat(thigh_c, "toon"), Vector3(0, -0.1 * leg, 0))
		var kn := MK.node(hp, "Knee" + side, Vector3(0, -0.2 * leg, 0))
		j["knee" + side] = kn
		var shin_c := bot_c if bottom in ["pants", "joggers"] else skin
		MK.add(kn, MK.capsule_mesh(0.065, 0.22 * leg), MK.mat(shin_c, "toon"), Vector3(0, -0.09 * leg, 0))
		if bottom == "joggers":
			MK.add(kn, MK.cyl_mesh(0.07, 0.07, 0.04), MK.mat(bot_c.darkened(0.2), "toon"), Vector3(0, -0.17 * leg, 0))
		var foot := MK.node(kn, "Foot" + side, Vector3(0, -0.2 * leg, 0))
		match shoes:
			"boots":
				MK.add(foot, MK.rounded_box(Vector3(0.14, 0.14, 0.22), 0.05), MK.mat(shoe_c.darkened(0.3), "toon"), Vector3(0, -0.02, 0.03))
			"slippers":
				MK.add(foot, MK.rounded_box(Vector3(0.16, 0.08, 0.24), 0.04), MK.mat(Color("#FFD1E8"), "fur"), Vector3(0, -0.04, 0.04))
				MK.add(foot, MK.sphere_mesh(0.05), MK.mat(Color.WHITE, "fur"), Vector3(0, 0.0, 0.12))
			_:
				# basket : semelle épaisse, tige arrondie, bout rond, languette, lacets, col
				var up := MK.mat(shoe_c, "toon")
				MK.add(foot, MK.rounded_box(Vector3(0.148, 0.04, 0.25), 0.018), MK.mat(Color("#F4F0FF"), "toon"), Vector3(0, -0.072, 0.045))
				MK.add(foot, MK.rounded_box(Vector3(0.132, 0.085, 0.15), 0.04), up, Vector3(0, -0.025, 0.0))
				MK.add(foot, MK.sphere_mesh(0.066, 1), up, Vector3(0, -0.04, 0.1), Vector3.ZERO, Vector3(1.0, 0.68, 1.12))
				MK.add(foot, MK.rounded_box(Vector3(0.07, 0.03, 0.09), 0.014), up, Vector3(0, 0.01, 0.06), Vector3(-18, 0, 0))
				for li in 3:
					MK.add(foot, MK.capsule_mesh(0.007, 0.07), MK.mat(CREAM_C, "toon"), Vector3(0, 0.0 - li * 0.012, 0.035 + li * 0.028), Vector3(0, 0, 90), Vector3.ONE, false)
				MK.add(foot, MK.rounded_box(Vector3(0.136, 0.025, 0.06), 0.01), MK.mat(acc_c, "toon"), Vector3(0, -0.045, -0.055))
				MK.add(foot, MK.cyl_mesh(0.045, 0.045, 0.01, 12), MK.mat(Color("#2B2440")), Vector3(0, 0.018, -0.03), Vector3.ZERO, Vector3(1.0, 1, 1.2), false)
	_build_anims()
	play("idle")


const CREAM_C := Color("#FFF5E5")


func _col(list_key: String, idx) -> Color:
	var arr: Array = opts.get(list_key, [])
	if arr.is_empty():
		return Color.WHITE
	var i := int(idx)
	return Color(arr[clampi(i, 0, arr.size() - 1)])


func _build_head(head: Node3D, skin: Color, hair_c: Color, acc_c: Color) -> void:
	var face := str(data.get("face", "round"))
	var hs: Vector3 = {"round": Vector3(1, 1, 1), "oval": Vector3(0.94, 1.06, 0.97), "soft_square": Vector3(1.05, 0.97, 1.0), "heart": Vector3(1.03, 1.0, 0.97)}.get(face, Vector3.ONE)
	var R := 0.34
	MK.add(head, MK.sphere_mesh(R, 2), MK.mat(skin, "toon"), Vector3.ZERO, Vector3.ZERO, hs)
	if face == "soft_square":
		MK.add(head, MK.rounded_box(Vector3(0.5, 0.24, 0.46), 0.12), MK.mat(skin, "toon"), Vector3(0, -0.14, 0.02))
	elif face == "heart":
		MK.add(head, MK.sphere_mesh(0.12), MK.mat(skin, "toon"), Vector3(0, -0.24, 0.12))
	# oreilles
	for sx in [-1, 1]:
		MK.add(head, MK.sphere_mesh(0.07), MK.mat(skin.darkened(0.04), "toon"), Vector3(sx * R * hs.x * 0.98, -0.02, 0), Vector3.ZERO, Vector3(0.6, 1, 0.9))
		if data.get("extra", "") == "earrings":
			MK.add(head, MK.sphere_mesh(0.022), MK.mat(Color("#FFD45C"), "gloss"), Vector3(sx * R * hs.x * 1.0, -0.1, 0.01))
	# yeux
	var eye_c := _col("eyes", data.get("eyes", 0))
	var shape := str(data.get("eye_shape", "round"))
	for sx in [-1, 1]:
		var e := MK.node(head, "Eye" + ("L" if sx > 0 else "R"), Vector3(sx * 0.125, -0.01, R * hs.z * 0.9))
		if shape == "happy":
			MK.add(e, MK.arc_mesh(0.045, 0.012, 25, 155), MK.mat(Color("#2A1A4A"), "toon"), Vector3(0, -0.03, 0.01), Vector3.ZERO, Vector3(1, 1, 0.6))
		else:
			var sy := 0.62 if shape == "sleepy" else 1.0
			MK.add(e, MK.sphere_mesh(0.07), MK.mat(eye_c.darkened(0.35), "gloss"), Vector3.ZERO, Vector3.ZERO, Vector3(0.82, 1.08 * sy, 0.4))
			MK.add(e, MK.sphere_mesh(0.045), MK.mat(eye_c, "gloss"), Vector3(0, -0.02 * sy, 0.012), Vector3.ZERO, Vector3(0.8, 0.8 * sy, 0.4))
			MK.add(e, MK.sphere_mesh(0.022), MK.mat(Color.WHITE, "glow", 1.2), Vector3(0.022, 0.03 * sy, 0.03), Vector3.ZERO, Vector3(1, 1, 0.5), false)
			MK.add(e, MK.sphere_mesh(0.011), MK.mat(Color.WHITE, "glow", 1.2), Vector3(-0.02, -0.025 * sy, 0.03), Vector3.ZERO, Vector3(1, 1, 0.5), false)
			if shape == "sparkle":
				MK.add(e, MK.sphere_mesh(0.014), MK.mat(Color("#FFE27A"), "glow", 1.5), Vector3(-0.025, 0.035, 0.032), Vector3.ZERO, Vector3.ONE, false)
			if shape == "sleepy":
				MK.add(e, MK.sphere_mesh(0.075), MK.mat(skin.darkened(0.06), "toon"), Vector3(0, 0.035, -0.002), Vector3.ZERO, Vector3(0.95, 0.6, 0.5))
			_eyes.append(e)
	# sourcils
	var brows := str(data.get("brows", "soft"))
	for sx in [-1, 1]:
		var rot: float = {"soft": -8.0, "bold": -4.0, "arched": -18.0, "flat": 0.0}.get(brows, -8.0) * sx
		var thick := 0.03 if brows == "bold" else 0.02
		MK.add(head, MK.rounded_box(Vector3(0.1, thick, 0.03), thick * 0.45), MK.mat(hair_c.darkened(0.25), "toon"), Vector3(sx * 0.125, 0.1, R * 0.92), Vector3(0, 0, rot))
	# nez
	match str(data.get("nose", "button")):
		"button": MK.add(head, MK.sphere_mesh(0.025), MK.mat(skin.darkened(0.12), "toon"), Vector3(0, -0.08, R * 0.98))
		"small": MK.add(head, MK.sphere_mesh(0.016), MK.mat(skin.darkened(0.15), "toon"), Vector3(0, -0.08, R * 0.99))
		"round": MK.add(head, MK.sphere_mesh(0.035), MK.mat(skin.darkened(0.08), "toon"), Vector3(0, -0.085, R * 0.96))
	# bouche
	var mouth_c := Color("#7A2E3E")
	match str(data.get("mouth", "smile")):
		"smile":
			MK.add(head, MK.arc_mesh(0.05, 0.011, 205, 335), MK.mat(mouth_c, "toon"), Vector3(0, -0.105, R * 0.93), Vector3(-12, 0, 0), Vector3(1, 1, 0.6))
		"grin":
			MK.add(head, MK.sphere_mesh(0.05), MK.mat(mouth_c, "toon"), Vector3(0, -0.155, R * 0.88), Vector3.ZERO, Vector3(1.3, 0.55, 0.5))
			MK.add(head, MK.rounded_box(Vector3(0.1, 0.02, 0.02), 0.008), MK.mat(Color.WHITE, "toon"), Vector3(0, -0.14, R * 0.92))
		"open":
			MK.add(head, MK.sphere_mesh(0.042), MK.mat(mouth_c, "toon"), Vector3(0, -0.16, R * 0.88), Vector3.ZERO, Vector3(1, 0.9, 0.5))
			MK.add(head, MK.sphere_mesh(0.022), MK.mat(Color("#FF8FA0"), "toon"), Vector3(0, -0.18, R * 0.9))
		"smirk":
			MK.add(head, MK.capsule_mesh(0.012, 0.09), MK.mat(mouth_c, "toon"), Vector3(0.02, -0.15, R * 0.92), Vector3(0, 0, 75))
		"tongue":
			MK.add(head, MK.sphere_mesh(0.045), MK.mat(mouth_c, "toon"), Vector3(0, -0.155, R * 0.88), Vector3.ZERO, Vector3(1.2, 0.6, 0.5))
			MK.add(head, MK.sphere_mesh(0.025), MK.mat(Color("#FF7A8C"), "toon"), Vector3(0.01, -0.175, R * 0.93), Vector3.ZERO, Vector3(1, 0.7, 0.6))
	# joues
	var extra := str(data.get("extra", "none"))
	if extra in ["blush", "none", "freckles"]:
		for sx in [-1, 1]:
			var c := Color(1.0, 0.55, 0.65, 0.42 if extra == "blush" else 0.22)
			MK.add(head, MK.sphere_mesh(0.045), MK.mat(c, "alpha"), Vector3(sx * 0.19, -0.1, R * 0.82), Vector3.ZERO, Vector3(1, 0.6, 0.3), false)
	if extra == "freckles":
		for p in [Vector3(0.15, -0.07, 0.3), Vector3(0.19, -0.09, 0.28), Vector3(0.17, -0.11, 0.29)]:
			for sx in [-1, 1]:
				MK.add(head, MK.sphere_mesh(0.008), MK.mat(Color("#A0603A"), "toon"), Vector3(p.x * sx, p.y, p.z), Vector3.ZERO, Vector3.ONE, false)
	if extra == "mole":
		MK.add(head, MK.sphere_mesh(0.01), MK.mat(Color("#5A3020"), "toon"), Vector3(-0.13, -0.15, 0.3))
	_build_hair(head, hair_c, R, hs)
	_build_head_acc(head, acc_c, R)


const HC := Vector3(0, 0.07, -0.05)   # centre de la calotte


## Mèche effilée posée sur le crâne : suit la surface de « from » vers « to »,
## puis tombe (fall) en s'écartant (flare). Remplace les anciens blocs sphériques.
func _lock(head: Node3D, m: Material, from: Vector3, to: Vector3, r0: float, fall := 0.0, flare := Vector3.ZERO, rad := 0.372) -> void:
	var pts := []
	var f := from.normalized()
	var t := to.normalized()
	for i in 4:
		pts.append(HC + f.slerp(t, i / 3.0) * rad * (1.0 + 0.03 * i))
	var last: Vector3 = pts[3]
	if fall > 0.0:
		pts.append(last + Vector3(0, -fall * 0.5, 0) + flare * 0.4)
		pts.append(last + Vector3(0, -fall, 0) + flare)
	else:
		pts.append(last + (last - pts[2]).normalized() * 0.07 + flare)
	MK.add(head, MK.strand(pts, r0, r0 * 0.12, 0.8, 10 if fall > 0.0 else 8, 7), m)


func _build_hair(head: Node3D, hc: Color, R: float, hs: Vector3) -> void:
	var style := str(data.get("hair", "tousled"))
	# sous un couvre-chef, la chevelure est tassée pour ne jamais traverser l'accessoire
	var hat := str(data.get("hat", "none"))
	if hat in ["cap", "beanie", "bucket", "headphones"]:
		var hn := MK.node(head, "Hair")
		hn.position = Vector3(0, -0.02, 0)
		hn.scale = Vector3(0.95, 0.74, 0.95) if hat != "headphones" else Vector3(0.97, 0.86, 0.97)
		head = hn
	var m := MK.mat(hc, "hair")
	var hl := MK.mat(hc.lightened(0.14), "hair")
	var crown := Vector3(0, 1, -0.35)
	if style == "afro":
		MK.add(head, MK.fluff(R * 1.32, 0.14, 70, 28.0, 11), m, Vector3(0, 0.15, -0.1), Vector3.ZERO, Vector3(1.1, 1.0, 1.0))
		return
	if style == "curly":
		MK.add(head, MK.fluff(R * 1.1, 0.16, 54, 24.0, 13), m, Vector3(0, 0.08, -0.06), Vector3.ZERO, Vector3(hs.x * 1.04, 1.0, hs.z))
		for i in 7:
			var x := -0.24 + i * 0.08
			MK.add(head, MK.fluff(0.065, 0.3, 8, 6.0, 20 + i), hl if i % 2 == 0 else m, Vector3(x, 0.2 + 0.02 * (i % 2), 0.27 - absf(x) * 0.4))
		return
	var tight := style in ["buzz", "mohawk"]
	MK.add(head, MK.fluff(R * (1.03 if tight else 1.07), 0.03 if tight else 0.05, 26, 10.0, 12), m,
		Vector3(0, 0.03, -0.015) if tight else HC, Vector3.ZERO, Vector3(hs.x * 1.02, 1.0, hs.z))
	match style:
		"tousled":
			for i in 7:
				var x := -0.8 + i * 0.27
				_lock(head, hl if i % 2 == 0 else m, crown, Vector3(x, 0.38 + 0.08 * sin(i * 2.1), 0.95), 0.085, 0.0, Vector3(0, 0.03 * (i % 2), 0.02))
			for sx in [-1.0, 1.0]:
				_lock(head, m, crown, Vector3(sx, 0.25, 0.25), 0.08, 0.06)
				_lock(head, hl, crown, Vector3(sx * 0.9, 0.2, -0.5), 0.085, 0.07)
				_lock(head, m, crown, Vector3(sx * 0.35, 0.1, -1), 0.09, 0.08)
			for x in [-0.35, 0.0, 0.3]:
				_lock(head, hl, Vector3(0, 1, -0.1), Vector3(x, 1, 0.3), 0.07, 0.0, Vector3(0, 0.07, 0.03))
		"short":
			var part := Vector3(0.45, 1, 0.05)
			for i in 6:
				_lock(head, hl if i % 2 == 0 else m, part, Vector3(-0.85 + i * 0.3, 0.45, 0.92), 0.075, 0.0, Vector3(-0.02, 0, 0.01))
			for sx in [-1.0, 1.0]:
				_lock(head, m, part, Vector3(sx, 0.3, 0.1), 0.07)
				_lock(head, m, crown, Vector3(sx * 0.4, 0.15, -1), 0.08)
		"long", "wavy":
			var part := Vector3(0, 1, 0.15)
			var wave := Vector3(0, 0, 0.05) if style == "wavy" else Vector3.ZERO
			for sx in [-1.0, 1.0]:
				_lock(head, hl, part, Vector3(sx * 0.45, 0.38, 0.95), 0.08)
				_lock(head, m, part, Vector3(sx * 0.15, 0.45, 0.98), 0.07)
				_lock(head, hl, part, Vector3(sx * 0.95, 0.25, 0.45), 0.085, 0.5, Vector3(sx * 0.04, 0, 0.03) + wave)
				_lock(head, m, crown, Vector3(sx, 0.05, -0.1), 0.09, 0.55, Vector3(sx * 0.06, 0, -wave.z))
			for x in [-0.6, -0.2, 0.2, 0.6]:
				_lock(head, m if absf(x) < 0.3 else hl, crown, Vector3(x, 0.0, -1), 0.1, 0.6, Vector3(x * 0.08, 0, -0.04) + wave)
		"side_swept":
			var part := Vector3(-0.55, 1, 0.1)
			for i in 5:
				_lock(head, hl if i % 2 == 0 else m, part, Vector3(-0.5 + i * 0.32, 0.28 - i * 0.05, 0.95), 0.085, 0.0, Vector3(0.03, -0.03, 0.02))
			for sx in [-1.0, 1.0]:
				_lock(head, m, crown, Vector3(sx, 0.15, 0.0), 0.08, 0.12)
				_lock(head, m, crown, Vector3(sx * 0.4, 0.1, -1), 0.09, 0.1)
		"bob":
			for i in 7:
				_lock(head, hl if i % 2 == 0 else m, Vector3(0, 1, 0.2), Vector3(-0.75 + i * 0.25, 0.4, 0.95), 0.075)
			for sx in [-1.0, 1.0]:
				_lock(head, m, crown, Vector3(sx, 0.1, 0.25), 0.09, 0.24, Vector3(-sx * 0.04, 0, 0.04))
				_lock(head, hl, crown, Vector3(sx * 0.95, 0.05, -0.35), 0.1, 0.24, Vector3(-sx * 0.03, 0, 0.0))
				_lock(head, m, crown, Vector3(sx * 0.4, 0.0, -1), 0.1, 0.24, Vector3(0, 0, 0.04))
		"bun", "ponytail":
			for i in 6:
				var x := -0.8 + i * 0.32
				_lock(head, hl if i % 2 == 0 else m, Vector3(x, 0.42, 0.95), Vector3(x * 0.25, 1, -0.45), 0.075)
			for sx in [-1.0, 1.0]:
				_lock(head, m, Vector3(sx, 0.2, 0.2), Vector3(sx * 0.2, 1, -0.5), 0.075)
			var tie := MK.mat(Color("#FF62D0") if style == "bun" else Color("#FFD45C"), "toon")
			if style == "bun":
				MK.add(head, MK.fluff(0.15, 0.1, 18, 8.0, 14), hl, Vector3(0, 0.37, -0.14))
				MK.add(head, MK.torus_mesh(0.07, 0.11), tie, Vector3(0, 0.29, -0.1), Vector3(-20, 0, 0))
			else:
				MK.add(head, MK.strand([Vector3(0, 0.2, -0.3), Vector3(0, 0.17, -0.46), Vector3(0, -0.05, -0.55), Vector3(0, -0.3, -0.5), Vector3(0.02, -0.46, -0.42)], 0.11, 0.015, 0.85, 14, 8), m)
				MK.add(head, MK.strand([Vector3(0.03, 0.2, -0.3), Vector3(0.05, 0.14, -0.44), Vector3(0.06, -0.08, -0.5), Vector3(0.05, -0.32, -0.44)], 0.07, 0.01, 0.85, 12, 7), hl)
				MK.add(head, MK.torus_mesh(0.05, 0.085), tie, Vector3(0, 0.19, -0.33), Vector3(60, 0, 0))
		"spiky":
			for i in 11:
				var a := -1.3 + i * 0.26
				var d := Vector3(sin(a), cos(a) * 0.9 + 0.3, 0.25 + 0.25 * cos(a * 2.0)).normalized()
				var root := HC + d * 0.32
				MK.add(head, MK.strand([root, root + d * 0.12 + Vector3(0, 0.05, 0.02), root + d * 0.24 + Vector3(0, 0.12, -0.02)], 0.085, 0.0, 0.85, 6, 6), hl if i % 2 == 0 else m)
			for x in [-0.15, 0.05, 0.2]:
				_lock(head, m, Vector3(0, 1, 0.1), Vector3(x, 0.5, 0.95), 0.07, 0.0, Vector3(0, 0.04, 0.03))
		"braids":
			for sx in [-1.0, 1.0]:
				_lock(head, hl, Vector3(0, 1, 0.2), Vector3(sx * 0.9, 0.2, 0.35), 0.08)
				_lock(head, m, Vector3(0, 1, 0.0), Vector3(sx * 0.9, 0.1, -0.4), 0.08)
				_lock(head, m, crown, Vector3(sx * 0.35, 0.1, -1), 0.085, 0.08)
				for k in 3:
					var pts := []
					for t in 9:
						var ph := k * TAU / 3.0 + t * 1.4
						pts.append(Vector3(sx * 0.31 + cos(ph) * 0.028, -0.02 - t * 0.075, -0.06 + sin(ph) * 0.028))
					MK.add(head, MK.strand(pts, 0.036, 0.026, 1.0, 18, 6), hl if k == 1 else m)
				MK.add(head, MK.sphere_mesh(0.035), MK.mat(Color("#FF62D0"), "toon"), Vector3(sx * 0.31, -0.64, -0.06))
				MK.add(head, MK.fluff(0.045, 0.3, 8, 6.0, 30), m, Vector3(sx * 0.31, -0.7, -0.06))
		"mohawk":
			for i in 8:
				var a := deg_to_rad(-40 + i * 19)
				var d := Vector3(0, cos(a), sin(a) * -1.0)
				var root := Vector3(0, 0.03, -0.015) + d * 0.32
				MK.add(head, MK.strand([root, root + d * 0.12, root + d * 0.2 + Vector3(0, 0.02, -0.05)], 0.07, 0.0, 0.6, 6, 6), hl if i % 2 == 0 else m)


func _build_head_acc(head: Node3D, acc: Color, R: float) -> void:
	var gl := str(data.get("glasses", "none"))
	var frame := MK.mat(Color("#2A1A4A"), "gloss")
	match gl:
		"round":
			for sx in [-1, 1]:
				MK.add(head, MK.torus_mesh(0.07, 0.085, 24, 6), frame, Vector3(sx * 0.125, -0.01, R * 0.97), Vector3(90, 0, 0))
			MK.add(head, MK.capsule_mesh(0.008, 0.08), frame, Vector3(0, 0.0, R * 1.0), Vector3(0, 0, 90))
		"square":
			for sx in [-1, 1]:
				MK.add(head, MK.torus_mesh(0.072, 0.09, 4, 4), frame, Vector3(sx * 0.125, -0.01, R * 0.97), Vector3(90, 45, 0))
			MK.add(head, MK.capsule_mesh(0.008, 0.08), frame, Vector3(0, 0.0, R * 1.0), Vector3(0, 0, 90))
		"star":
			for sx in [-1, 1]:
				MK.add(head, MK.torus_mesh(0.065, 0.09, 5, 4), MK.mat(Color("#FF62D0"), "gloss"), Vector3(sx * 0.125, -0.01, R * 0.97), Vector3(90, 0, 0))
		"visor":
			MK.add(head, MK.rounded_box(Vector3(0.42, 0.09, 0.05), 0.04), MK.mat(Color("#65DDE7"), "glass"), Vector3(0, 0.0, R * 0.98))
	var hat := str(data.get("hat", "none"))
	match hat:
		"cap":
			MK.add(head, MK.sphere_mesh(R * 1.17, 2), MK.mat(acc, "toon"), Vector3(0, 0.1, -0.03), Vector3.ZERO, Vector3(1.0, 0.72, 1.0))
			MK.add(head, MK.sphere_mesh(0.035), MK.mat(acc.darkened(0.2), "toon"), Vector3(0, 0.1 + R * 1.17 * 0.72, -0.03))
			MK.add(head, MK.rounded_box(Vector3(0.38, 0.03, 0.24), 0.015), MK.mat(acc.darkened(0.2), "toon"), Vector3(0, 0.1, R * 1.12), Vector3(-8, 0, 0))
		"beanie":
			MK.add(head, MK.sphere_mesh(R * 1.18, 2), MK.mat(acc, "toon"), Vector3(0, 0.12, -0.03), Vector3.ZERO, Vector3(1, 0.78, 1))
			MK.add(head, MK.torus_mesh(0.3, 0.4), MK.mat(acc.darkened(0.15), "toon"), Vector3(0, 0.12, -0.02), Vector3(-8, 0, 0), Vector3(1, 1.5, 1))
			MK.add(head, MK.sphere_mesh(0.08), MK.mat(Color.WHITE, "fur"), Vector3(0, 0.44, -0.05))
		"headphones":
			# arceau d'une oreille à l'autre par-dessus la tête (ne passe plus devant le visage)
			MK.add(head, MK.arc_mesh(0.42, 0.028, -8, 188, 28), MK.mat(Color("#2A1A4A"), "gloss"), Vector3(0, 0.03, -0.02))
			for sx in [-1, 1]:
				MK.add(head, MK.cyl_mesh(0.11, 0.11, 0.09, 24), MK.mat(acc, "gloss"), Vector3(sx * 0.39, -0.03, -0.02), Vector3(0, 0, 90))
				MK.add(head, MK.cyl_mesh(0.085, 0.085, 0.03, 24), MK.mat(Color("#2A1A4A"), "soft"), Vector3(sx * 0.345, -0.03, -0.02), Vector3(0, 0, 90))
		"bucket":
			# bob : calotte arrondie qui englobe la chevelure + large bord tombant
			MK.add(head, MK.sphere_mesh(R * 1.2, 2), MK.mat(acc, "toon"), Vector3(0, 0.1, -0.03), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
			MK.add(head, MK.cyl_mesh(R * 1.2, R * 1.62, 0.09, 32), MK.mat(acc.darkened(0.1), "toon"), Vector3(0, 0.09, -0.03), Vector3(-6, 0, 0))
			MK.add(head, MK.torus_mesh(R * 1.12, R * 1.22, 32, 8), MK.mat(acc.darkened(0.25), "toon"), Vector3(0, 0.16, -0.03), Vector3(-6, 0, 0))
		"crown":
			MK.add(head, MK.cyl_mesh(0.17, 0.17, 0.1, 10), MK.mat(Color("#FFD45C"), "metal"), Vector3(0, 0.47, -0.04))
			for i in 5:
				var a := TAU * i / 5.0
				MK.add(head, MK.cyl_mesh(0.0, 0.05, 0.1, 6), MK.mat(Color("#FFD45C"), "metal"), Vector3(cos(a) * 0.15, 0.56, sin(a) * 0.15 - 0.04))


# ------------------------------------------------------------- animations
func _build_anims() -> void:
	ap = AnimationPlayer.new()
	ap.name = "AP"
	add_child(ap)
	ap.playback_default_blend_time = 0.22
	var lib := AnimationLibrary.new()
	_rest = {
		"Hips:position": Vector3(0, j.hips.position.y, 0),
		"Hips:rotation": Vector3.ZERO,
		"Hips/Torso:rotation": Vector3.ZERO,
		"Hips/Torso/Neck/Head:rotation": Vector3.ZERO,
		"Hips/Torso/ShoulderL:rotation": Vector3(0, 0, 8),
		"Hips/Torso/ShoulderR:rotation": Vector3(0, 0, -8),
		"Hips/Torso/ShoulderL/ElbowL:rotation": Vector3(-10, 0, 0),
		"Hips/Torso/ShoulderR/ElbowR:rotation": Vector3(-10, 0, 0),
		"Hips/HipL:rotation": Vector3.ZERO,
		"Hips/HipR:rotation": Vector3.ZERO,
		"Hips/HipL/KneeL:rotation": Vector3.ZERO,
		"Hips/HipR/KneeR:rotation": Vector3.ZERO,
	}
	var hy: float = j.hips.position.y
	var A := {}
	A["idle"] = [3.0, {
		"Hips:position": [[0, Vector3(0, hy, 0)], [1.5, Vector3(0, hy - 0.008, 0)], [3, Vector3(0, hy, 0)]],
		"Hips/Torso:rotation": [[0, Vector3(0, 0, 0)], [1.5, Vector3(2, 0, 0)], [3, Vector3(0, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(0, 0, 0)], [1.5, Vector3(-3, 0, 3)], [3, Vector3(0, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(0, 0, 8)], [1.5, Vector3(3, 0, 10)], [3, Vector3(0, 0, 8)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(0, 0, -8)], [1.5, Vector3(3, 0, -10)], [3, Vector3(0, 0, -8)]],
	}]
	A["idle_look"] = [4.0, {
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3.ZERO], [1, Vector3(0, 30, 0)], [2, Vector3(0, 30, 0)], [2.6, Vector3(-8, -25, 0)], [3.4, Vector3(-8, -25, 0)], [4, Vector3.ZERO]],
		"Hips/Torso:rotation": [[0, Vector3.ZERO], [1, Vector3(0, 8, 0)], [2.6, Vector3(0, -6, 0)], [4, Vector3.ZERO]],
	}]
	A["walk"] = [0.8, {
		"Hips:position": [[0, Vector3(0, hy, 0)], [0.2, Vector3(0, hy + 0.03, 0)], [0.4, Vector3(0, hy, 0)], [0.6, Vector3(0, hy + 0.03, 0)], [0.8, Vector3(0, hy, 0)]],
		"Hips/HipL:rotation": [[0, Vector3(-28, 0, 0)], [0.4, Vector3(28, 0, 0)], [0.8, Vector3(-28, 0, 0)]],
		"Hips/HipR:rotation": [[0, Vector3(28, 0, 0)], [0.4, Vector3(-28, 0, 0)], [0.8, Vector3(28, 0, 0)]],
		"Hips/HipL/KneeL:rotation": [[0, Vector3(10, 0, 0)], [0.2, Vector3(5, 0, 0)], [0.4, Vector3(30, 0, 0)], [0.6, Vector3(40, 0, 0)], [0.8, Vector3(10, 0, 0)]],
		"Hips/HipR/KneeR:rotation": [[0, Vector3(30, 0, 0)], [0.2, Vector3(40, 0, 0)], [0.4, Vector3(10, 0, 0)], [0.6, Vector3(5, 0, 0)], [0.8, Vector3(30, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(25, 0, 8)], [0.4, Vector3(-25, 0, 8)], [0.8, Vector3(25, 0, 8)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-25, 0, -8)], [0.4, Vector3(25, 0, -8)], [0.8, Vector3(-25, 0, -8)]],
		"Hips/Torso:rotation": [[0, Vector3(4, 4, 0)], [0.4, Vector3(4, -4, 0)], [0.8, Vector3(4, 4, 0)]],
	}]
	var sit_hips := Vector3(0, hy - 0.16, -0.04)
	var sit_base := {
		"Hips:position": [[0, sit_hips]],
		"Hips/HipL:rotation": [[0, Vector3(-88, 0, 4)]],
		"Hips/HipR:rotation": [[0, Vector3(-88, 0, -4)]],
		"Hips/HipL/KneeL:rotation": [[0, Vector3(88, 0, 0)]],
		"Hips/HipR/KneeR:rotation": [[0, Vector3(88, 0, 0)]],
	}
	A["sit"] = [3.0, _with(sit_base, {
		"Hips/Torso:rotation": [[0, Vector3(-3, 0, 0)], [1.5, Vector3(-1, 0, 0)], [3, Vector3(-3, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-20, 0, 10)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-20, 0, -10)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-40, 0, 0)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-40, 0, 0)]],
	})]
	A["type"] = [0.6, _with(sit_base, {
		"Hips/Torso:rotation": [[0, Vector3(8, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(-6, 0, 0)], [0.3, Vector3(-3, 2, 0)], [0.6, Vector3(-6, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-45, 0, 6)], [0.15, Vector3(-50, 0, 6)], [0.3, Vector3(-45, 0, 6)], [0.45, Vector3(-48, 0, 6)], [0.6, Vector3(-45, 0, 6)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-50, 0, -6)], [0.15, Vector3(-45, 0, -6)], [0.3, Vector3(-49, 0, -6)], [0.45, Vector3(-44, 0, -6)], [0.6, Vector3(-50, 0, -6)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-48, 0, 0)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-48, 0, 0)]],
	})]
	A["game"] = [0.5, _with(sit_base, {
		"Hips/Torso:rotation": [[0, Vector3(6, 0, 0)], [0.25, Vector3(6, 4, 0)], [0.5, Vector3(6, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-50, 0, 12)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-50, 0, -12)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-60, 20, 0)], [0.25, Vector3(-64, 20, 0)], [0.5, Vector3(-60, 20, 0)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-60, -20, 0)], [0.25, Vector3(-56, -20, 0)], [0.5, Vector3(-60, -20, 0)]],
	})]
	A["film"] = [2.0, {
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-80, 0, -12)], [1, Vector3(-84, 0, -10)], [2, Vector3(-80, 0, -12)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-30, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-30, 0, 30)], [0.5, Vector3(-50, 0, 40)], [1, Vector3(-30, 0, 30)], [1.5, Vector3(-45, 0, 45)], [2, Vector3(-30, 0, 30)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-60, 0, 0)], [1, Vector3(-80, 0, 0)], [2, Vector3(-60, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(-5, 0, 0)], [0.5, Vector3(0, 6, 4)], [1, Vector3(-5, 0, 0)], [1.5, Vector3(0, -6, -4)], [2, Vector3(-5, 0, 0)]],
	}]
	A["talk"] = [1.6, {
		"Hips/Torso:rotation": [[0, Vector3(0, 0, 0)], [0.8, Vector3(3, 0, 2)], [1.6, Vector3(0, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-35, 0, 20)], [0.4, Vector3(-55, 0, 30)], [0.8, Vector3(-35, 0, 20)], [1.2, Vector3(-45, 0, 25)], [1.6, Vector3(-35, 0, 20)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-45, 0, -25)], [0.4, Vector3(-30, 0, -15)], [0.8, Vector3(-50, 0, -30)], [1.2, Vector3(-35, 0, -20)], [1.6, Vector3(-45, 0, -25)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-60, 0, 0)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-60, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(0, 0, 0)], [0.4, Vector3(-6, 5, 0)], [0.8, Vector3(2, -4, 0)], [1.2, Vector3(-4, 0, 3)], [1.6, Vector3(0, 0, 0)]],
	}]
	A["wave"] = [1.0, {
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(0, 0, -150)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(0, 0, -25)], [0.25, Vector3(0, 0, 20)], [0.5, Vector3(0, 0, -25)], [0.75, Vector3(0, 0, 20)], [1.0, Vector3(0, 0, -25)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(0, 0, 6)], [0.5, Vector3(-4, 0, 8)], [1, Vector3(0, 0, 6)]],
	}]
	A["celebrate"] = [1.2, {
		"Hips:position": [[0, Vector3(0, hy, 0)], [0.15, Vector3(0, hy - 0.06, 0)], [0.45, Vector3(0, hy + 0.25, 0)], [0.75, Vector3(0, hy, 0)], [0.9, Vector3(0, hy - 0.04, 0)], [1.2, Vector3(0, hy, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(0, 0, 20)], [0.4, Vector3(0, 0, 160)], [0.9, Vector3(0, 0, 150)], [1.2, Vector3(0, 0, 20)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(0, 0, -20)], [0.4, Vector3(0, 0, -160)], [0.9, Vector3(0, 0, -150)], [1.2, Vector3(0, 0, -20)]],
		"Hips/HipL/KneeL:rotation": [[0, Vector3.ZERO], [0.15, Vector3(30, 0, 0)], [0.45, Vector3(20, 0, 0)], [0.75, Vector3.ZERO]],
		"Hips/HipR/KneeR:rotation": [[0, Vector3.ZERO], [0.15, Vector3(30, 0, 0)], [0.45, Vector3(20, 0, 0)], [0.75, Vector3.ZERO]],
		"Hips/HipL:rotation": [[0, Vector3.ZERO], [0.15, Vector3(-20, 0, 0)], [0.45, Vector3(-10, 0, 0)], [0.75, Vector3.ZERO]],
		"Hips/HipR:rotation": [[0, Vector3.ZERO], [0.15, Vector3(-20, 0, 0)], [0.45, Vector3(-10, 0, 0)], [0.75, Vector3.ZERO]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3.ZERO], [0.45, Vector3(-15, 0, 0)], [1.2, Vector3.ZERO]],
	}]
	A["surprise"] = [1.0, {
		"Hips:position": [[0, Vector3(0, hy, 0)], [0.2, Vector3(0, hy + 0.1, -0.05)], [0.5, Vector3(0, hy, -0.05)], [1, Vector3(0, hy, 0)]],
		"Hips/Torso:rotation": [[0, Vector3.ZERO], [0.2, Vector3(-12, 0, 0)], [1, Vector3.ZERO]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(0, 0, 8)], [0.2, Vector3(-30, 0, 70)], [1, Vector3(0, 0, 8)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(0, 0, -8)], [0.2, Vector3(-30, 0, -70)], [1, Vector3(0, 0, -8)]],
	}]
	A["sleep"] = [4.0, {
		"Hips:position": [[0, Vector3(0, 0.12, 0)], [2, Vector3(0, 0.125, 0)], [4, Vector3(0, 0.12, 0)]],
		"Hips:rotation": [[0, Vector3(-90, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(10, 0, 12)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(0, 0, 14)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-30, 0, -10)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-80, 0, 0)]],
		"Hips/HipR/KneeR:rotation": [[0, Vector3(20, 0, 0)]],
	}]
	A["think"] = [2.4, {
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-40, 0, -5)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-125, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-30, 0, -10)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-70, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(-10, 10, 8)], [1.2, Vector3(-14, -6, 4)], [2.4, Vector3(-10, 10, 8)]],
	}]
	A["dance"] = [1.0, {
		"Hips:position": [[0, Vector3(-0.03, hy, 0)], [0.25, Vector3(0, hy - 0.04, 0)], [0.5, Vector3(0.03, hy, 0)], [0.75, Vector3(0, hy - 0.04, 0)], [1, Vector3(-0.03, hy, 0)]],
		"Hips/Torso:rotation": [[0, Vector3(0, 12, 6)], [0.5, Vector3(0, -12, -6)], [1, Vector3(0, 12, 6)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(0, 0, 140)], [0.5, Vector3(-40, 0, 40)], [1, Vector3(0, 0, 140)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-40, 0, -40)], [0.5, Vector3(0, 0, -140)], [1, Vector3(-40, 0, -40)]],
		"Hips/HipL/KneeL:rotation": [[0, Vector3(20, 0, 0)], [0.5, Vector3.ZERO], [1, Vector3(20, 0, 0)]],
		"Hips/HipR/KneeR:rotation": [[0, Vector3.ZERO], [0.5, Vector3(20, 0, 0)], [1, Vector3.ZERO]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(0, 0, -8)], [0.5, Vector3(0, 0, 8)], [1, Vector3(0, 0, -8)]],
	}]
	A["play_pet"] = [1.2, {
		"Hips:position": [[0, Vector3(0, hy - 0.2, 0)]],
		"Hips/HipL:rotation": [[0, Vector3(-70, 0, 6)]],
		"Hips/HipR:rotation": [[0, Vector3(-20, 0, -6)]],
		"Hips/HipL/KneeL:rotation": [[0, Vector3(110, 0, 0)]],
		"Hips/HipR/KneeR:rotation": [[0, Vector3(90, 0, 0)]],
		"Hips/Torso:rotation": [[0, Vector3(22, 0, 0)]],
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-60, 0, -10)], [0.6, Vector3(-75, 0, -5)], [1.2, Vector3(-60, 0, -10)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-20, 0, 0)], [0.6, Vector3(-5, 0, 0)], [1.2, Vector3(-20, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(12, 0, 10)]],
	}]
	A["eat"] = [1.4, {
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-30, 0, -10)], [0.5, Vector3(-60, 0, -15)], [0.9, Vector3(-60, 0, -15)], [1.4, Vector3(-30, 0, -10)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-60, 0, 0)], [0.5, Vector3(-120, 0, 0)], [0.9, Vector3(-120, 0, 0)], [1.4, Vector3(-60, 0, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3.ZERO], [0.6, Vector3(-6, 0, 0)], [1.0, Vector3(4, 0, 0)], [1.4, Vector3.ZERO]],
	}]
	A["phone"] = [2.0, {
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-40, 0, -5)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-70, -20, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-35, 0, 5)]],
		"Hips/Torso/ShoulderL/ElbowL:rotation": [[0, Vector3(-70, 20, 0)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(18, 0, 0)], [1, Vector3(20, 4, 0)], [2, Vector3(18, 0, 0)]],
	}]
	A["sing"] = [1.0, {
		"Hips/Torso/ShoulderR:rotation": [[0, Vector3(-60, 0, -10)]],
		"Hips/Torso/ShoulderR/ElbowR:rotation": [[0, Vector3(-100, 0, 0)]],
		"Hips/Torso/ShoulderL:rotation": [[0, Vector3(-20, 0, 50)], [0.5, Vector3(-40, 0, 80)], [1, Vector3(-20, 0, 50)]],
		"Hips/Torso/Neck/Head:rotation": [[0, Vector3(-12, 0, -6)], [0.5, Vector3(-16, 0, 6)], [1, Vector3(-12, 0, -6)]],
		"Hips/Torso:rotation": [[0, Vector3(-4, 0, 3)], [0.5, Vector3(-4, 0, -3)], [1, Vector3(-4, 0, 3)]],
	}]
	for name in A:
		var spec: Array = A[name]
		lib.add_animation(name, _make_anim(spec[0], spec[1], name in ANIMS_LOOP))
	ap.add_animation_library("", lib)
	ap.animation_finished.connect(func(n): anim_finished.emit(String(n)))


func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = b[k]
	return out


func _make_anim(length: float, tracks: Dictionary, loop: bool) -> Animation:
	var an := Animation.new()
	an.length = length
	an.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var all := _rest.duplicate()
	for k in tracks:
		all[k] = tracks[k]
	for path in all:
		var ti := an.add_track(Animation.TYPE_VALUE)
		an.track_set_path(ti, NodePath(path))
		an.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
		var keys = all[path]
		var is_rot: bool = String(path).ends_with(":rotation")
		if typeof(keys) == TYPE_VECTOR3:
			keys = [[0.0, keys]]
		for kf in keys:
			var v: Vector3 = kf[1]
			an.track_insert_key(ti, float(kf[0]), _deg(v) if is_rot else v)
		if loop and keys.size() == 1:
			an.track_insert_key(ti, length, _deg(keys[0][1]) if is_rot else keys[0][1])
	return an


func _deg(v: Vector3) -> Vector3:
	return Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))


func play(name: String, blend := -1.0) -> void:
	if ap == null or not ap.has_animation(name):
		return
	if name == current and ap.is_playing():
		return
	if current == "sleep" and name != "sleep":
		for e in _eyes:
			if is_instance_valid(e):
				e.scale.y = 1.0
	current = name
	ap.play(name, blend)


func _process(delta: float) -> void:
	# clignement des yeux procédural
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_t = randf_range(2.2, 5.0)
		for e in _eyes:
			if is_instance_valid(e):
				var tw := create_tween()
				tw.tween_property(e, "scale:y", 0.1, 0.06)
				tw.tween_property(e, "scale:y", 1.0, 0.08)
	if current == "sleep":
		for e in _eyes:
			if is_instance_valid(e):
				e.scale.y = 0.1
