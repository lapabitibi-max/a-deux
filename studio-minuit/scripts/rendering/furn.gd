class_name Furn
extends RefCounted
## Bibliothèque de mobilier V5 (modèles procéduraux détaillés, style cartoon premium).
## Convention : chaque meuble est construit autour de son centre au sol, face avant vers +Z
## (dos au mur quand le lacet vaut 0). Chaque meuble pose une ombre de contact douce.

const INK := Color("#2A2624")
const CREAM := Color("#F4EFE6")
const BRASS := Color("#C9A45C")
const LEAF := Color("#4E8F4E")
static var _mc := {}


# =================================================================== matériaux
static func wood(c: Color) -> Material:
	var k := "w" + c.to_html()
	if not _mc.has(k):
		var m := Tex.tri_mat(Tex.grain_tex(c), 2.6, "matte")
		m.roughness = 0.62
		_mc[k] = m
	return _mc[k]


static func fab(c: Color) -> Material:
	var k := "f" + c.to_html()
	if not _mc.has(k):
		var m := Tex.tri_mat(Tex.weave_tex(c), 5.0, "toon")
		m.roughness = 0.95
		m.metallic_specular = 0.12
		_mc[k] = m
	return _mc[k]


static func velvet(c: Color) -> Material:
	var k := "v" + c.to_html()
	if not _mc.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		m.metallic_specular = 0.2
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.rim_enabled = true
		m.rim = 0.55
		m.rim_tint = 0.2
		_mc[k] = m
	return _mc[k]


static func leather(c: Color) -> Material:
	var k := "l" + c.to_html()
	if not _mc.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.42
		m.metallic_specular = 0.45
		m.rim_enabled = true
		m.rim = 0.25
		m.rim_tint = 0.5
		_mc[k] = m
	return _mc[k]


static func soft(c: Color) -> Material:
	return MK.mat(c, "soft")


static func metal(c: Color) -> Material:
	return MK.mat(c, "metal")


static func gloss(c: Color) -> Material:
	return MK.mat(c, "gloss")


static func glass() -> Material:
	return MK.mat(Color(0.82, 0.92, 0.97), "glass")


static func glow(c: Color, e := 1.6) -> Material:
	return MK.mat(c, "glow", e)


static func vcol() -> Material:
	if not _mc.has("vcol"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_mc["vcol"] = m
	return _mc["vcol"]


static func _col(o: Dictionary, k: String, d: String) -> Color:
	var v: Variant = o.get(k, d)
	return v if v is Color else Color(str(v))


# =================================================================== outils
static func root(parent: Node3D, name: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := MK.node(parent, name, pos)
	n.rotation_degrees.y = yaw
	return n


## Ombre de contact douce sous un meuble (n'entre pas dans l'emprise au sol).
static func shade(n: Node3D, sx: float, sz: float, a := 0.5) -> void:
	var b := MK.blob(n, 0.5, a, Vector3(0, 0.013, 0))
	b.scale = Vector3(sx * 1.18, 1, sz * 1.18)
	b.set_meta("shadow", true)


## Bloque la navigation sous un meuble (emprise tournée par quarts de tour).
static func block(room: Node3D, n: Node3D, sx: float, sz: float) -> void:
	if not room.has_method("_blk"):
		return
	var y := absf(sin(n.rotation.y))
	var w := sx if y < 0.7 else sz
	var d := sz if y < 0.7 else sx
	room.call("_blk", n.position.x, n.position.z, w, d)


## Instances multiples colorées (livres, pots…) en un seul appel de rendu.
static func multi(parent: Node3D, mesh: Mesh, xf: Array, cols: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i % cols.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = vcol()
	parent.add_child(mi)
	return mi


static func _legs(n: Node3D, w: float, d: float, h: float, c: Color, r := 0.025, inset := 0.06, taper := true) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			MK.add(n, MK.cyl_mesh(r * (0.7 if taper else 1.0), r, h, 8), wood(c), Vector3(sx * (w / 2.0 - inset), h / 2.0, sz * (d / 2.0 - inset)))


# =================================================================== lits
## o : w, l, frame ("wood" | "upholstered" | "metal" | "panel"), wood, head, duvet, sheet, throw, pillow, accent
static func bed(parent: Node3D, name: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var n := root(parent, name, pos, yaw)
	var bw := float(o.get("w", 1.4))
	var bl := float(o.get("l", 2.05))
	var frame := str(o.get("frame", "wood"))
	var wd := _col(o, "wood", "#B7794A")
	var head := _col(o, "head", "#8FA77A")
	var duvet := _col(o, "duvet", "#8FA77A")
	var sheet := _col(o, "sheet", "#F4EFE6")
	var thr := _col(o, "throw", "#D9774E")
	var pil := _col(o, "pillow", "#F6F1E8")
	var acc := _col(o, "accent", "#D9774E")
	var hz := -bl / 2.0
	# sommier, cadre et pieds
	if frame == "upholstered":
		MK.add(n, MK.rounded_box(Vector3(bw + 0.1, 0.26, bl + 0.06), 0.06), fab(head), Vector3(0, 0.21, 0.02))
		_legs(n, bw + 0.04, bl, 0.08, wd.darkened(0.3), 0.022, 0.08, false)
	elif frame == "metal":
		MK.add(n, MK.rounded_box(Vector3(bw + 0.02, 0.2, bl - 0.02), 0.03), soft(sheet.darkened(0.12)), Vector3(0, 0.26, 0))
		for sx in [-1, 1]:
			MK.add(n, MK.rounded_box(Vector3(0.035, 0.035, bl), 0.01), metal(INK), Vector3(sx * (bw / 2.0 + 0.01), 0.3, 0))
			for sz in [-1, 1]:
				MK.add(n, MK.cyl_mesh(0.018, 0.018, 0.34, 8), metal(INK), Vector3(sx * (bw / 2.0 + 0.01), 0.17, sz * (bl / 2.0 - 0.02)))
	else:
		MK.add(n, MK.rounded_box(Vector3(bw + 0.08, 0.22, bl + 0.04), 0.035), wood(wd), Vector3(0, 0.22, 0.02))
		MK.add(n, MK.rounded_box(Vector3(bw + 0.1, 0.035, bl + 0.06), 0.015), wood(wd.darkened(0.08)), Vector3(0, 0.335, 0.02))
		_legs(n, bw + 0.04, bl, 0.12, wd.darkened(0.18), 0.03, 0.06)
	# matelas et drap
	MK.add(n, MK.rounded_box(Vector3(bw - 0.02, 0.2, bl - 0.06), 0.075, 4), soft(sheet), Vector3(0, 0.45, 0.02))
	# couette : dessus moelleux, retombées sur les côtés et au pied, revers du drap
	var dl := bl * 0.68
	var dz := bl / 2.0 - dl / 2.0 + 0.03
	var dm := fab(duvet)
	MK.add(n, MK.rounded_box(Vector3(bw + 0.08, 0.1, dl), 0.05, 4), dm, Vector3(0, 0.575, dz))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.06, 0.28, dl - 0.04), 0.03), dm, Vector3(sx * (bw / 2.0 + 0.03), 0.46, dz))
	MK.add(n, MK.rounded_box(Vector3(bw + 0.08, 0.28, 0.06), 0.03), dm, Vector3(0, 0.46, bl / 2.0 + 0.05))
	for k in 3:
		MK.add(n, MK.capsule_mesh(0.028, bw * 0.74), dm, Vector3(sin(k * 2.3) * 0.08, 0.62, dz - dl * 0.28 + k * dl * 0.24), Vector3(0, 8.0 * (k - 1), 90), Vector3(1, 1, 0.55))
	MK.add(n, MK.rounded_box(Vector3(bw + 0.09, 0.11, 0.24), 0.05, 4), soft(sheet.darkened(0.03)), Vector3(0, 0.6, dz - dl / 2.0 + 0.08))
	# plaid replié au pied, retombant d'un côté
	var tm := fab(thr)
	MK.add(n, MK.rounded_box(Vector3(bw + 0.12, 0.05, 0.44), 0.025), tm, Vector3(0, 0.65, bl / 2.0 - 0.32))
	MK.add(n, MK.rounded_box(Vector3(0.05, 0.32, 0.44), 0.025), tm, Vector3(bw / 2.0 + 0.085, 0.5, bl / 2.0 - 0.32))
	MK.add(n, MK.rounded_box(Vector3(bw + 0.13, 0.012, 0.05), 0.005), soft(thr.lightened(0.3)), Vector3(0, 0.676, bl / 2.0 - 0.45))
	# oreillers distincts + coussin décoratif
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(bw * 0.43, 0.16, 0.38), 0.075, 4), soft(pil), Vector3(sx * bw * 0.235, 0.62, hz + 0.3), Vector3(-20, 0, sx * 3.0))
	MK.add(n, MK.rounded_box(Vector3(bw * 0.4, 0.15, 0.34), 0.07, 4), soft(pil.darkened(0.04)), Vector3(-bw * 0.12, 0.7, hz + 0.42), Vector3(-34, 6, 0))
	MK.add(n, MK.rounded_box(Vector3(bw * 0.28, 0.14, 0.3), 0.065, 4), fab(acc), Vector3(bw * 0.12, 0.71, hz + 0.5), Vector3(-36, -8, 0))
	# tête de lit
	match frame:
		"upholstered":
			MK.add(n, MK.rounded_box(Vector3(bw + 0.16, 1.05, 0.14), 0.07), fab(head), Vector3(0, 0.62, hz - 0.02))
			var nch := int(bw / 0.24)
			for k in nch:
				MK.add(n, MK.rounded_box(Vector3((bw + 0.06) / nch - 0.02, 0.82, 0.06), 0.03), fab(head.lightened(0.04)), Vector3(-(bw + 0.06) / 2.0 + (k + 0.5) * (bw + 0.06) / nch, 0.68, hz + 0.06))
		"metal":
			MK.add(n, MK.rounded_box(Vector3(bw + 0.04, 0.04, 0.04), 0.015), metal(INK), Vector3(0, 1.05, hz - 0.02))
			for k in int(bw / 0.16) + 1:
				MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.72, 6), metal(INK), Vector3(-bw / 2.0 + k * bw / int(bw / 0.16), 0.7, hz - 0.02))
			for sx in [-1, 1]:
				MK.add(n, MK.cyl_mesh(0.022, 0.022, 1.08, 8), metal(INK), Vector3(sx * (bw / 2.0 + 0.01), 0.54, hz - 0.02))
				MK.add(n, MK.sphere_mesh(0.035), metal(BRASS), Vector3(sx * (bw / 2.0 + 0.01), 1.1, hz - 0.02))
		"panel":
			MK.add(n, MK.rounded_box(Vector3(bw + 0.5, 1.0, 0.06), 0.02), wood(wd.lightened(0.05)), Vector3(0, 0.6, hz - 0.05))
			for k in 5:
				MK.add(n, MK.rounded_box(Vector3(0.015, 0.92, 0.012), 0.004), wood(wd.darkened(0.15)), Vector3(-bw * 0.4 + k * bw * 0.2, 0.6, hz - 0.015))
			MK.add(n, MK.rounded_box(Vector3(bw - 0.1, 0.5, 0.08), 0.05), fab(head), Vector3(0, 0.78, hz))
		_:
			MK.add(n, MK.rounded_box(Vector3(bw + 0.12, 0.95, 0.09), 0.04), wood(wd.darkened(0.04)), Vector3(0, 0.56, hz - 0.03))
			MK.add(n, MK.rounded_box(Vector3(bw - 0.12, 0.55, 0.07), 0.05), fab(head), Vector3(0, 0.66, hz + 0.02))
			MK.add(n, MK.rounded_box(Vector3(bw + 0.18, 0.05, 0.12), 0.02), wood(wd.darkened(0.1)), Vector3(0, 1.04, hz - 0.03))
	shade(n, bw + 0.25, bl + 0.2)
	return n


## Table de chevet avec tiroir, lampe (abat-jour lumineux), livre et petite plante.
static func nightstand(parent: Node3D, name: String, pos: Vector3, yaw: float, wd: Color, lamp: Color, plant := true) -> Node3D:
	var n := root(parent, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(0.46, 0.46, 0.4), 0.03), wood(wd), Vector3(0, 0.29, 0))
	_legs(n, 0.42, 0.36, 0.08, wd.darkened(0.2), 0.016, 0.03)
	MK.add(n, MK.rounded_box(Vector3(0.4, 0.17, 0.02), 0.012), wood(wd.lightened(0.06)), Vector3(0, 0.4, 0.2))
	MK.add(n, MK.rounded_box(Vector3(0.12, 0.018, 0.02), 0.006), metal(BRASS), Vector3(0, 0.42, 0.215))
	MK.add(n, MK.cyl_mesh(0.06, 0.075, 0.12, 14), gloss(Color("#E9DFCF")), Vector3(-0.06, 0.58, -0.03))
	MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.12, 6), metal(BRASS), Vector3(-0.06, 0.7, -0.03))
	MK.add(n, MK.cyl_mesh(0.085, 0.13, 0.15, 18), glow(lamp, 1.5), Vector3(-0.06, 0.82, -0.03))
	MK.add(n, MK.rounded_box(Vector3(0.16, 0.03, 0.12), 0.006), soft(Color("#3F6E7A")), Vector3(0.12, 0.535, 0.06), Vector3(0, 12, 0))
	if plant:
		MK.add(n, MK.cyl_mesh(0.04, 0.032, 0.07, 10), gloss(Color("#D98A62")), Vector3(0.14, 0.555, -0.08))
		for k in 5:
			var a := k * 1.25
			MK.add(n, MK.sphere_mesh(0.03), MK.mat(LEAF.lightened(0.1 * (k % 2)), "toon"), Vector3(0.14 + cos(a) * 0.03, 0.62 + (k % 2) * 0.03, -0.08 + sin(a) * 0.03), Vector3.ZERO, Vector3(1, 0.6, 1))
	shade(n, 0.5, 0.44)
	return n


# =================================================================== canapés et fauteuils
## o : kind ("straight" | "corner" | "curved" | "chesterfield" | "modular"), len, color, cushion, cushion2, wood, throw, mat ("fab" | "velvet" | "leather")
static func sofa(parent: Node3D, name: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var n := root(parent, name, pos, yaw)
	var kind := str(o.get("kind", "straight"))
	var L := float(o.get("len", 2.0))
	var c := _col(o, "color", "#C8B39A")
	var c1 := _col(o, "cushion", "#F3EADB")
	var c2 := _col(o, "cushion2", "#E3A64A")
	var wd := _col(o, "wood", "#6E4A32")
	var mk := str(o.get("mat", "fab"))
	var m: Material = velvet(c) if mk == "velvet" else (leather(c) if mk == "leather" else fab(c))
	var m2: Material = velvet(c.darkened(0.06)) if mk == "velvet" else (leather(c.darkened(0.08)) if mk == "leather" else fab(c.darkened(0.05)))
	var D := 0.9
	match kind:
		"curved":
			# canapé arrondi : segments disposés sur un arc
			var R := L * 0.62
			var segs := 7
			for k in segs:
				var a := deg_to_rad(-55.0 + 110.0 * (k + 0.5) / segs)
				var p := Vector3(sin(a) * R, 0, R - cos(a) * R - 0.1)
				var sg := MK.node(n, "Seg", p)
				sg.rotation.y = -a
				var sw := 2.0 * R * sin(deg_to_rad(110.0 / segs / 2.0)) + 0.04
				MK.add(sg, MK.rounded_box(Vector3(sw, 0.24, 0.82), 0.08), m2, Vector3(0, 0.2, 0))
				MK.add(sg, MK.rounded_box(Vector3(sw, 0.16, 0.62), 0.07, 4), m, Vector3(0, 0.38, 0.08))
				MK.add(sg, MK.rounded_box(Vector3(sw, 0.48, 0.2), 0.09, 4), m, Vector3(0, 0.56, -0.32), Vector3(-8, 0, 0))
			for k in 3:
				var a2 := deg_to_rad(-35.0 + 35.0 * k)
				MK.add(n, MK.rounded_box(Vector3(0.34, 0.32, 0.12), 0.12, 4), fab([c1, c2, c1][k]), Vector3(sin(a2) * (R - 0.35), 0.6, R - cos(a2) * (R - 0.35) - 0.1 - 0.12), Vector3(-14, -rad_to_deg(a2), 0))
			shade(n, L * 1.1, 1.2)
			return n
		"chesterfield":
			MK.add(n, MK.rounded_box(Vector3(L, 0.26, D), 0.05), m2, Vector3(0, 0.21, 0))
			_legs(n, L - 0.1, D - 0.1, 0.08, wd.darkened(0.2), 0.03, 0.05, false)
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.2, 0.42, D), 0.06), m, Vector3(sx * (L / 2.0 - 0.1), 0.42, 0))
				MK.add(n, MK.cyl_mesh(0.13, 0.13, D + 0.02, 16), m, Vector3(sx * (L / 2.0 - 0.08), 0.64, 0), Vector3(90, 0, 0))
			MK.add(n, MK.rounded_box(Vector3(L - 0.1, 0.42, 0.22), 0.07), m, Vector3(0, 0.55, -D / 2.0 + 0.11))
			MK.add(n, MK.cyl_mesh(0.1, 0.1, L - 0.06, 16), m, Vector3(0, 0.77, -D / 2.0 + 0.12), Vector3(0, 0, 90))
			# capitonnage : boutons en quinconce sur le dossier et les accoudoirs
			var bm := MK.mat(c.darkened(0.35), "soft")
			for r in 2:
				for k in int((L - 0.5) / 0.16):
					MK.add(n, MK.sphere_mesh(0.016), bm, Vector3(-L / 2.0 + 0.3 + k * 0.16 + (0.08 if r == 1 else 0.0), 0.48 + r * 0.14, -D / 2.0 + 0.225), Vector3.ZERO, Vector3.ONE, false)
			var ns := 3 if L > 1.8 else 2
			var cw := (L - 0.4) / ns
			for k in ns:
				MK.add(n, MK.rounded_box(Vector3(cw - 0.02, 0.14, D - 0.3), 0.05, 4), m, Vector3(-(L - 0.4) / 2.0 + cw * (k + 0.5), 0.41, 0.1))
			MK.add(n, MK.rounded_box(Vector3(0.36, 0.34, 0.12), 0.12, 4), fab(c1), Vector3(-L / 2.0 + 0.42, 0.62, -0.16), Vector3(-12, 18, 4))
			MK.add(n, MK.rounded_box(Vector3(0.34, 0.32, 0.12), 0.12, 4), fab(c2), Vector3(L / 2.0 - 0.42, 0.62, -0.16), Vector3(-12, -18, -4))
			shade(n, L + 0.15, D + 0.15)
			return n
	# droit / modulaire / angle
	var arm := 0.2 if kind != "modular" else 0.16
	MK.add(n, MK.rounded_box(Vector3(L, 0.22, D), 0.07), m2, Vector3(0, 0.2, 0))
	_legs(n, L - 0.12, D - 0.12, 0.09, wd, 0.024, 0.05)
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(arm, 0.5, D), 0.09, 4), m, Vector3(sx * (L / 2.0 - arm / 2.0), 0.39, 0))
	MK.add(n, MK.rounded_box(Vector3(L - 0.06, 0.3, 0.2), 0.08), m2, Vector3(0, 0.44, -D / 2.0 + 0.1))
	var nseat := 3 if L >= 2.2 else 2
	var cw2 := (L - arm * 2.0) / nseat
	for k in nseat:
		var cx := -(L - arm * 2.0) / 2.0 + cw2 * (k + 0.5)
		MK.add(n, MK.rounded_box(Vector3(cw2 - 0.025, 0.15, D - 0.24), 0.06, 4), m, Vector3(cx, 0.385, 0.08))
		MK.add(n, MK.rounded_box(Vector3(cw2 - 0.04, 0.42, 0.17), 0.08, 4), m, Vector3(cx, 0.68, -D / 2.0 + 0.2), Vector3(-9, 0, 0))
		# passepoil (couture) sur l'assise
		MK.add(n, MK.rounded_box(Vector3(cw2 - 0.03, 0.012, 0.012), 0.004, 1), soft(c.darkened(0.18)), Vector3(cx, 0.46, 0.08 + (D - 0.24) / 2.0), Vector3.ZERO, Vector3.ONE, false)
	if kind == "corner":
		# méridienne côté droit
		var ch := MK.node(n, "Chaise", Vector3(L / 2.0 - 0.45, 0, D / 2.0 + 0.45))
		MK.add(ch, MK.rounded_box(Vector3(0.9, 0.22, 0.9), 0.07), m2, Vector3(0, 0.2, 0))
		MK.add(ch, MK.rounded_box(Vector3(0.84, 0.15, 0.86), 0.06, 4), m, Vector3(-0.02, 0.385, 0))
		MK.add(ch, MK.rounded_box(Vector3(0.2, 0.5, 0.9), 0.09, 4), m, Vector3(0.35, 0.39, 0))
		_legs(ch, 0.8, 0.8, 0.09, wd, 0.024, 0.05)
	# coussins décoratifs + plaid
	MK.add(n, MK.rounded_box(Vector3(0.36, 0.34, 0.11), 0.12, 4), fab(c1), Vector3(-L / 2.0 + 0.42, 0.66, -0.18), Vector3(-12, 18, 4))
	MK.add(n, MK.rounded_box(Vector3(0.33, 0.31, 0.11), 0.11, 4), fab(c2), Vector3(-L / 2.0 + 0.7, 0.64, -0.2), Vector3(-12, 8, -3))
	MK.add(n, MK.rounded_box(Vector3(0.34, 0.32, 0.11), 0.12, 4), fab(c1), Vector3(L / 2.0 - 0.42, 0.66, -0.18), Vector3(-12, -18, -4))
	if o.has("throw"):
		var tm := fab(_col(o, "throw", "#EFE4D0"))
		MK.add(n, MK.rounded_box(Vector3(0.46, 0.04, 0.6), 0.02), tm, Vector3(L / 2.0 - 0.38, 0.47, 0.08), Vector3(0, 0, -6))
		MK.add(n, MK.rounded_box(Vector3(0.46, 0.3, 0.04), 0.02), tm, Vector3(L / 2.0 - 0.38, 0.33, D / 2.0 + 0.02))
	shade(n, L + 0.15, D + (0.95 if kind == "corner" else 0.15))
	return n


## o : kind ("club" | "wing" | "rattan" | "boucle"), color, cushion, wood
static func armchair(parent: Node3D, name: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var n := root(parent, name, pos, yaw)
	var kind := str(o.get("kind", "club"))
	var c := _col(o, "color", "#C8603A")
	var wd := _col(o, "wood", "#6E4A32")
	var ci := _col(o, "cushion", "#F3EADB")
	match kind:
		"wing":
			var lm := leather(c)
			MK.add(n, MK.rounded_box(Vector3(0.86, 0.26, 0.82), 0.06), lm, Vector3(0, 0.24, 0))
			_legs(n, 0.74, 0.7, 0.11, wd.darkened(0.2), 0.022, 0.04)
			MK.add(n, MK.rounded_box(Vector3(0.8, 0.12, 0.66), 0.05, 4), lm, Vector3(0, 0.42, 0.06))
			MK.add(n, MK.rounded_box(Vector3(0.84, 0.82, 0.16), 0.07), lm, Vector3(0, 0.74, -0.34), Vector3(-6, 0, 0))
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.14, 0.3, 0.7), 0.06), lm, Vector3(sx * 0.37, 0.5, 0.02))
				MK.add(n, MK.cyl_mesh(0.08, 0.08, 0.72, 12), lm, Vector3(sx * 0.37, 0.64, 0.02), Vector3(90, 0, 0))
				MK.add(n, MK.rounded_box(Vector3(0.1, 0.42, 0.3), 0.05), lm, Vector3(sx * 0.38, 0.95, -0.26))
			MK.add(n, MK.rounded_box(Vector3(0.44, 0.04, 0.5), 0.02), fab(Color("#8C2E26")), Vector3(0.12, 0.66, 0.0), Vector3(0, 10, -20))
		"rattan":
			var rm := wood(Color("#C9A26A"))
			MK.add(n, MK.torus_mesh(0.34, 0.4, 28, 8), rm, Vector3(0, 0.62, -0.06), Vector3(70, 0, 0), Vector3(1.0, 1.0, 1.2))
			for k in 9:
				var a := deg_to_rad(-80.0 + k * 20.0)
				MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.5, 6), rm, Vector3(sin(a) * 0.32, 0.52, -0.06 - cos(a) * 0.24), Vector3(-20, 0, rad_to_deg(a) * 0.4))
			MK.add(n, MK.cyl_mesh(0.34, 0.34, 0.06, 22), rm, Vector3(0, 0.36, 0.04))
			MK.add(n, MK.cyl_mesh(0.31, 0.31, 0.1, 22), fab(ci), Vector3(0, 0.43, 0.06))
			for k in 4:
				var a2 := TAU * k / 4.0 + 0.78
				MK.add(n, MK.cyl_mesh(0.018, 0.022, 0.36, 6), rm, Vector3(cos(a2) * 0.25, 0.18, sin(a2) * 0.25 + 0.04), Vector3(sin(a2) * 8, 0, -cos(a2) * 8))
			MK.add(n, MK.rounded_box(Vector3(0.36, 0.32, 0.12), 0.12, 4), fab(c), Vector3(0, 0.62, -0.14), Vector3(-15, 0, 0))
		"boucle":
			var bm := fab(c)
			MK.add(n, MK.rounded_box(Vector3(0.86, 0.38, 0.8), 0.18, 4), bm, Vector3(0, 0.22, 0))
			MK.add(n, MK.rounded_box(Vector3(0.62, 0.14, 0.56), 0.06, 4), bm, Vector3(0, 0.45, 0.08))
			MK.add(n, MK.arc_mesh(0.36, 0.13, -20, 200, 16, 10), bm, Vector3(0, 0.6, 0.02), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.0))
		_:
			var fm := fab(c)
			MK.add(n, MK.rounded_box(Vector3(0.9, 0.26, 0.84), 0.08), fab(c.darkened(0.06)), Vector3(0, 0.22, 0))
			_legs(n, 0.78, 0.72, 0.1, wd, 0.022, 0.04)
			MK.add(n, MK.rounded_box(Vector3(0.6, 0.15, 0.66), 0.06, 4), fm, Vector3(0, 0.42, 0.06))
			MK.add(n, MK.rounded_box(Vector3(0.84, 0.62, 0.22), 0.1, 4), fm, Vector3(0, 0.62, -0.3), Vector3(-8, 0, 0))
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.17, 0.5, 0.82), 0.08, 4), fm, Vector3(sx * 0.36, 0.42, 0))
			MK.add(n, MK.rounded_box(Vector3(0.36, 0.3, 0.11), 0.11, 4), fab(ci), Vector3(0.0, 0.64, -0.14), Vector3(-14, 10, 4))
	shade(n, 0.95, 0.9)
	return n


# =================================================================== tables, rangements, salon
## kind : "round_marble" | "oval_wood" | "rect_wood" | "glass"
static func coffee_table(parent: Node3D, name: String, pos: Vector3, yaw: float, kind: String, wd: Color, flowers: Color) -> Node3D:
	var n := root(parent, name, pos, yaw)
	match kind:
		"round_marble":
			MK.add(n, MK.cyl_mesh(0.44, 0.44, 0.06, 32), Tex.tri_mat(Tex.floor_tex("marble", Color("#EFEAE2")), 1.5, "gloss"), Vector3(0, 0.4, 0))
			MK.add(n, MK.cyl_mesh(0.3, 0.34, 0.37, 24), gloss(Color("#E8E1D6")), Vector3(0, 0.185, 0))
		"oval_wood":
			MK.add(n, MK.cyl_mesh(0.42, 0.42, 0.05, 28), wood(wd), Vector3(0, 0.38, 0), Vector3.ZERO, Vector3(1.4, 1, 0.85))
			MK.add(n, MK.cyl_mesh(0.36, 0.36, 0.03, 28), wood(wd.darkened(0.06)), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.4, 1, 0.85))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					MK.add(n, MK.cyl_mesh(0.025, 0.03, 0.36, 8), wood(wd.darkened(0.15)), Vector3(sx * 0.4, 0.18, sz * 0.2))
		"glass":
			MK.add(n, MK.rounded_box(Vector3(1.0, 0.025, 0.55), 0.01), glass(), Vector3(0, 0.4, 0), Vector3.ZERO, Vector3.ONE, false)
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.03, 0.4, 0.5), 0.01), metal(BRASS), Vector3(sx * 0.46, 0.2, 0))
		_:
			MK.add(n, MK.rounded_box(Vector3(1.0, 0.06, 0.56), 0.025), wood(wd), Vector3(0, 0.39, 0))
			MK.add(n, MK.rounded_box(Vector3(0.92, 0.03, 0.48), 0.015), wood(wd.darkened(0.06)), Vector3(0, 0.12, 0))
			_legs(n, 0.98, 0.54, 0.38, wd.darkened(0.12), 0.026, 0.05, false)
	# livres, vase fleuri, bougie
	MK.add(n, MK.rounded_box(Vector3(0.24, 0.03, 0.17), 0.006), soft(Color("#3F6E7A")), Vector3(-0.16, 0.445, 0.04), Vector3(0, 10, 0))
	MK.add(n, MK.rounded_box(Vector3(0.21, 0.025, 0.15), 0.006), soft(Color("#E8D8BE")), Vector3(-0.16, 0.472, 0.04), Vector3(0, -4, 0))
	vase(n, Vector3(0.16, 0.43, -0.02), flowers, 0.8)
	MK.add(n, MK.cyl_mesh(0.025, 0.025, 0.06, 10), soft(CREAM), Vector3(0.02, 0.46, 0.12))
	MK.add(n, MK.sphere_mesh(0.012), glow(Color("#FFD27A"), 2.4), Vector3(0.02, 0.5, 0.12), Vector3.ZERO, Vector3.ONE, false)
	shade(n, 1.05, 0.65)
	return n


## Vase et bouquet (pivoines/roses en petites sphères, tiges et feuilles).
static func vase(parent: Node3D, p: Vector3, flower: Color, s := 1.0) -> void:
	MK.add(parent, MK.cyl_mesh(0.045 * s, 0.06 * s, 0.13 * s, 14), gloss(Color("#EDE6DA")), p + Vector3(0, 0.065 * s, 0))
	for k in 7:
		var a := k * 0.9
		var r := 0.05 * s * (0.4 + 0.6 * float(k % 3) / 2.0)
		var fp := p + Vector3(cos(a) * r, (0.17 + 0.03 * (k % 2)) * s, sin(a) * r)
		MK.add(parent, MK.sphere_mesh(0.035 * s), MK.mat(flower.lightened(0.08 * (k % 3)), "toon"), fp, Vector3.ZERO, Vector3(1, 0.8, 1))
	for k in 4:
		var a2 := k * 1.6 + 0.4
		MK.add(parent, MK.sphere_mesh(0.03 * s), MK.mat(LEAF, "toon"), p + Vector3(cos(a2) * 0.07 * s, 0.13 * s, sin(a2) * 0.07 * s), Vector3.ZERO, Vector3(1.4, 0.4, 0.8))


## Meuble TV à lattes + téléviseur (écran animé fourni par la pièce).
static func tv_unit(room: Node3D, name: String, pos: Vector3, yaw: float, w: float, wd: Color, tv := 1.2) -> Node3D:
	var n := root(room, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(w, 0.42, 0.42), 0.03), wood(wd), Vector3(0, 0.29, 0))
	_legs(n, w - 0.1, 0.36, 0.08, wd.darkened(0.25), 0.018, 0.03)
	var nsl := int(w / 0.045)
	for k in nsl:
		MK.add(n, MK.rounded_box(Vector3(0.022, 0.34, 0.012), 0.005), wood(wd.lightened(0.07)), Vector3(-w / 2.0 + 0.04 + k * (w - 0.08) / nsl, 0.29, 0.215))
	# téléviseur sur pied
	var th := tv * 0.58
	MK.add(n, MK.rounded_box(Vector3(0.3, 0.02, 0.18), 0.008), metal(INK), Vector3(0, 0.51, -0.02))
	MK.add(n, MK.rounded_box(Vector3(0.05, 0.12, 0.03), 0.01), metal(INK), Vector3(0, 0.57, -0.04))
	MK.add(n, MK.rounded_box(Vector3(tv, th, 0.04), 0.012), gloss(INK), Vector3(0, 0.6 + th / 2.0, -0.04))
	if room.has_method("_screen"):
		room.call("_screen", n, Vector2(tv - 0.05, th - 0.05), Vector3(0, 0.6 + th / 2.0, -0.018), "stats")
	# console, enceinte barre, plante retombante
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.06, 0.08), 0.02), gloss(INK), Vector3(0, 0.53, 0.12))
	MK.add(n, MK.rounded_box(Vector3(0.26, 0.05, 0.18), 0.015), soft(Color("#F2F2F2")), Vector3(w / 2.0 - 0.25, 0.53, 0.04))
	hanging_pot(n, Vector3(-w / 2.0 + 0.2, 0.5, 0.0), 0.8)
	shade(n, w + 0.1, 0.5)
	return n


## Pot avec plante retombante (pothos) posé sur un meuble.
static func hanging_pot(parent: Node3D, p: Vector3, s := 1.0) -> void:
	MK.add(parent, MK.cyl_mesh(0.07 * s, 0.055 * s, 0.11 * s, 12), gloss(Color("#E9DFCF")), p + Vector3(0, 0.055 * s, 0))
	for k in 6:
		var a := k * 1.05
		var d := Vector3(cos(a), 0, sin(a))
		var b := p + Vector3(0, 0.11 * s, 0)
		var pts := [b, b + d * 0.08 * s + Vector3(0, 0.03, 0), b + d * 0.13 * s - Vector3(0, 0.12 * s, 0), b + d * 0.15 * s - Vector3(0, (0.22 + 0.06 * (k % 3)) * s, 0)]
		MK.add(parent, MK.strand(pts, 0.006, 0.004, 1.0, 8, 4), MK.mat(LEAF.darkened(0.1), "toon"))
		for j in 4:
			var t := (j + 1) / 5.0
			var q: Vector3 = (pts[1] as Vector3).lerp(pts[3] as Vector3, t)
			MK.add(parent, MK.sphere_mesh(0.026 * s), MK.mat(LEAF.lightened(0.08 * (j % 2)), "toon"), q, Vector3(0, a * 40.0, 0), Vector3(1.2, 0.35, 0.8))


## Bibliothèque remplie de livres (instanciés), bibelots et plantes.
static func bookshelf(parent: Node3D, name: String, pos: Vector3, yaw: float, w: float, h: float, wd: Color) -> Node3D:
	var n := root(parent, name, pos, yaw)
	var d := 0.34
	var wm := wood(wd)
	MK.add(n, MK.rounded_box(Vector3(w, h, 0.03), 0.01), wood(wd.darkened(0.12)), Vector3(0, h / 2.0, -d / 2.0 + 0.015))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.04, h, d), 0.012), wm, Vector3(sx * (w / 2.0 - 0.02), h / 2.0, 0))
	var nsh := maxi(3, int(h / 0.38))
	var bxf: Array = []
	var bcol: Array = [Color("#8C2E26"), Color("#2F5A43"), Color("#C9A45C"), Color("#3F6E7A"), Color("#E8D8BE"), Color("#6E4A32"), Color("#D9774E"), Color("#2E3A55")]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(w * 100 + h * 10)
	for r in nsh + 1:
		var y := 0.04 + r * (h - 0.08) / nsh
		MK.add(n, MK.rounded_box(Vector3(w - 0.06, 0.03, d - 0.02), 0.008), wm, Vector3(0, y, 0))
		if r == nsh:
			break
		var x := -w / 2.0 + 0.07
		var lim := w / 2.0 - 0.07
		var deco_at := rng.randi_range(0, 2)
		var k := 0
		while x < lim - 0.04:
			if k == deco_at * 6 + 4 and x < lim - 0.22:
				# bibelot : petit vase ou plante
				if r % 2 == 0:
					MK.add(n, MK.cyl_mesh(0.045, 0.06, 0.14, 12), gloss(Color("#E9DFCF") if r % 4 == 0 else Color("#C8603A")), Vector3(x + 0.08, y + 0.085, 0.0))
				else:
					MK.add(n, MK.cyl_mesh(0.05, 0.04, 0.08, 10), gloss(Color("#D98A62")), Vector3(x + 0.08, y + 0.055, 0.0))
					for j in 4:
						MK.add(n, MK.sphere_mesh(0.035), MK.mat(LEAF.lightened(0.06 * j), "toon"), Vector3(x + 0.08 + cos(j * 1.6) * 0.03, y + 0.13 + j * 0.012, sin(j * 1.6) * 0.03), Vector3.ZERO, Vector3(1, 0.7, 1))
				x += 0.2
			else:
				var bw := rng.randf_range(0.03, 0.055)
				var bh := rng.randf_range(0.2, 0.3) * minf(1.0, (h / nsh) / 0.38)
				var lean := 0.0
				if rng.randf() < 0.08:
					lean = 12.0
				var t := Transform3D(Basis().rotated(Vector3(0, 0, 1), deg_to_rad(-lean)).scaled(Vector3(bw, bh, rng.randf_range(0.2, 0.26))), Vector3(x + bw / 2.0 + (bh * 0.1 if lean > 0 else 0.0), y + 0.015 + bh / 2.0, 0.01))
				bxf.append(t)
				x += bw + 0.004 + (0.04 if lean > 0 else 0.0)
			k += 1
	var cols: Array = []
	for i in bxf.size():
		cols.append((bcol[rng.randi() % bcol.size()] as Color).lightened(rng.randf_range(-0.05, 0.15)))
	var bm := MK.rounded_box(Vector3.ONE, 0.08, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	mm.instance_count = bxf.size()
	for i in bxf.size():
		mm.set_instance_transform(i, bxf[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = vcol()
	n.add_child(mi)
	shade(n, w + 0.05, d + 0.1)
	return n


## Cheminée : "stone" (pierre claire), "marble" (manteau blanc), "brick"
static func fireplace(parent: Node3D, name: String, pos: Vector3, yaw: float, kind: String) -> Node3D:
	var n := root(parent, name, pos, yaw)
	var mc := Color("#EDE6DA") if kind == "marble" else (Color("#B5654A") if kind == "brick" else Color("#D9CBB4"))
	var mm := gloss(mc) if kind == "marble" else soft(mc)
	MK.add(n, MK.rounded_box(Vector3(1.4, 1.05, 0.36), 0.03), mm, Vector3(0, 0.525, 0))
	MK.add(n, MK.rounded_box(Vector3(1.6, 0.08, 0.46), 0.02), mm, Vector3(0, 1.09, 0.03))
	MK.add(n, MK.rounded_box(Vector3(1.5, 0.06, 0.5), 0.02), soft(mc.darkened(0.15)), Vector3(0, 0.03, 0.08))
	MK.add(n, MK.rounded_box(Vector3(0.78, 0.62, 0.1), 0.04), MK.mat(Color("#1E1A18")), Vector3(0, 0.38, 0.14))
	MK.add(n, MK.arc_mesh(0.39, 0.05, 0, 180, 14, 6), mm, Vector3(0, 0.69, 0.18), Vector3(0, 0, 0))
	# bûches et flammes
	for k in 3:
		MK.add(n, MK.cyl_mesh(0.04, 0.04, 0.5, 8), wood(Color("#5A3A26")), Vector3(-0.05 + k * 0.05, 0.12 + (k % 2) * 0.05, 0.16), Vector3(0, 20.0 * (k - 1), 90))
	var fl := MK.node(n, "Flames", Vector3(0, 0.15, 0.17))
	for k in 5:
		MK.add(fl, MK.cyl_mesh(0.0, 0.06 - k * 0.006, 0.26 - k * 0.025, 8), glow(Color("#FFB347").lerp(Color("#FF6A2A"), k * 0.2), 2.6), Vector3(-0.16 + k * 0.08, 0.13, 0.0), Vector3.ZERO, Vector3.ONE, false)
	var lt := OmniLight3D.new()
	lt.light_color = Color("#FF9A4A")
	lt.light_energy = 1.1
	lt.omni_range = 2.6
	lt.position = Vector3(0, 0.4, 0.6)
	lt.set_meta("flicker", true)
	n.add_child(lt)
	# bougies et cadre sur le manteau
	for k in 3:
		MK.add(n, MK.cyl_mesh(0.025, 0.025, 0.12 + k * 0.04, 10), soft(CREAM), Vector3(-0.6 + k * 0.08, 1.19 + k * 0.02, 0.05))
		MK.add(n, MK.sphere_mesh(0.014), glow(Color("#FFD27A"), 2.6), Vector3(-0.6 + k * 0.08, 1.27 + k * 0.04, 0.05), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(0.26, 0.34, 0.04), 0.01), metal(BRASS), Vector3(0.48, 1.31, -0.08), Vector3(-6, 0, 0))
	vase(n, Vector3(0.15, 1.13, 0.02), Color("#F2A7B8"), 1.0)
	shade(n, 1.6, 0.6)
	return n


## Lampadaire : "arc" (arceau doré), "tripod" (trépied bois), "rattan"
static func floor_lamp(parent: Node3D, name: String, pos: Vector3, yaw: float, kind: String) -> Node3D:
	var n := root(parent, name, pos, yaw)
	var warm := Color("#FFE2B0")
	match kind:
		"arc":
			MK.add(n, MK.cyl_mesh(0.16, 0.17, 0.05, 20), gloss(Color("#EDE6DA")), Vector3(0, 0.025, 0))
			MK.add(n, MK.strand([Vector3(0, 0.05, 0), Vector3(0, 1.4, 0), Vector3(0.2, 1.85, 0.25), Vector3(0.55, 1.85, 0.7), Vector3(0.7, 1.7, 0.85)], 0.016, 0.016, 1.0, 16, 6), metal(BRASS))
			MK.add(n, MK.sphere_mesh(0.2, 1), metal(BRASS), Vector3(0.7, 1.62, 0.85), Vector3.ZERO, Vector3(1, 0.55, 1))
			MK.add(n, MK.sphere_mesh(0.08), glow(warm, 2.0), Vector3(0.7, 1.55, 0.85), Vector3.ZERO, Vector3.ONE, false)
		"rattan":
			MK.add(n, MK.cyl_mesh(0.14, 0.15, 0.04, 18), wood(Color("#8A6A4A")), Vector3(0, 0.02, 0))
			MK.add(n, MK.cyl_mesh(0.015, 0.015, 1.4, 8), wood(Color("#8A6A4A")), Vector3(0, 0.72, 0))
			MK.add(n, MK.sphere_mesh(0.24, 1), wood(Color("#D9B47E")), Vector3(0, 1.5, 0), Vector3.ZERO, Vector3(1, 0.85, 1))
			MK.add(n, MK.sphere_mesh(0.12), glow(warm, 1.8), Vector3(0, 1.45, 0), Vector3.ZERO, Vector3.ONE, false)
		_:
			for k in 3:
				var a := TAU * k / 3.0
				MK.add(n, MK.cyl_mesh(0.012, 0.016, 1.45, 6), wood(Color("#8A5A36")), Vector3(cos(a) * 0.12, 0.7, sin(a) * 0.12), Vector3(sin(a) * 6.0, 0, -cos(a) * 6.0))
			MK.add(n, MK.cyl_mesh(0.16, 0.22, 0.28, 20), soft(Color("#F2E6D2")), Vector3(0, 1.5, 0))
			MK.add(n, MK.cyl_mesh(0.15, 0.2, 0.2, 18), glow(warm, 1.4), Vector3(0, 1.45, 0), Vector3.ZERO, Vector3.ONE, false)
	shade(n, 0.45, 0.45)
	return n


## Plante d'intérieur : "monstera" | "fig" | "palm" | "snake" | "olive" | "bird"
static func plant(parent: Node3D, name: String, pos: Vector3, kind: String, s := 1.0, pot := Color("#E9DFCF")) -> Node3D:
	var n := root(parent, name, pos, 0.0)
	var ph := 0.34 * s
	MK.add(n, MK.cyl_mesh(0.19 * s, 0.14 * s, ph, 18), gloss(pot), Vector3(0, ph / 2.0, 0))
	MK.add(n, MK.torus_mesh(0.17 * s, 0.205 * s, 20, 6), gloss(pot.darkened(0.06)), Vector3(0, ph, 0))
	MK.add(n, MK.cyl_mesh(0.17 * s, 0.17 * s, 0.02, 16), MK.mat(Color("#4A3224")), Vector3(0, ph - 0.01, 0))
	var lm := MK.mat(LEAF, "toon")
	var lm2 := MK.mat(LEAF.lightened(0.15), "toon")
	match kind:
		"monstera":
			for k in 9:
				var a := TAU * k / 9.0 + (k % 2) * 0.4
				var h := (0.45 + (k % 3) * 0.18) * s
				var d := Vector3(cos(a), 0, sin(a))
				var b := Vector3(0, ph, 0)
				var tip := b + d * (0.28 + (k % 2) * 0.1) * s + Vector3(0, h, 0)
				MK.add(n, MK.strand([b, b + Vector3(0, h * 0.6, 0) + d * 0.05 * s, tip], 0.012 * s, 0.008 * s, 1.0, 8, 5), lm)
				MK.add(n, MK.sphere_mesh(0.16 * s), lm if k % 2 == 0 else lm2, tip + d * 0.08 * s, Vector3(-30.0, -rad_to_deg(a), 0), Vector3(1.0, 0.16, 1.25))
		"fig", "olive":
			MK.add(n, MK.cyl_mesh(0.025 * s, 0.035 * s, 0.9 * s, 8), wood(Color("#6E4A32")), Vector3(0, ph + 0.45 * s, 0))
			var cl := 14 if kind == "fig" else 22
			for k in cl:
				var a2 := k * 2.4
				var r := (0.12 + (k % 4) * 0.06) * s
				var y := ph + (0.7 + (k % 5) * 0.12) * s
				var sz := (0.11 if kind == "fig" else 0.06) * s
				MK.add(n, MK.sphere_mesh(sz), lm if k % 3 else lm2, Vector3(cos(a2) * r, y, sin(a2) * r), Vector3(k * 20.0, k * 37.0, 0), Vector3(1.2, 0.5, 0.9) if kind == "fig" else Vector3(1.6, 0.5, 0.6))
		"palm", "bird":
			for k in 8:
				var a3 := TAU * k / 8.0
				var d3 := Vector3(cos(a3), 0, sin(a3))
				var b3 := Vector3(0, ph, 0)
				var h3 := (0.7 + (k % 3) * 0.2) * s
				var tip3 := b3 + d3 * 0.45 * s + Vector3(0, h3, 0)
				MK.add(n, MK.strand([b3, b3 + Vector3(0, h3 * 0.8, 0) + d3 * 0.12 * s, tip3], 0.012 * s, 0.006 * s, 1.0, 8, 5), lm)
				if kind == "bird":
					MK.add(n, MK.sphere_mesh(0.18 * s), lm2, tip3, Vector3(-60, -rad_to_deg(a3), 0), Vector3(0.45, 0.12, 1.4))
				else:
					for j in 5:
						var q := b3.lerp(tip3, 0.45 + j * 0.12)
						MK.add(n, MK.sphere_mesh(0.07 * s), lm2 if j % 2 else lm, q, Vector3(0, -rad_to_deg(a3), 0), Vector3(1.6, 0.12, 0.4))
		_:
			for k in 9:
				var a4 := TAU * k / 9.0
				var h4 := (0.4 + (k % 3) * 0.15) * s
				MK.add(n, MK.cyl_mesh(0.004, 0.045 * s, h4, 6), MK.mat(LEAF.darkened(0.1).lerp(Color("#C9C25A"), 0.2 * (k % 2)), "toon"), Vector3(cos(a4) * 0.07 * s, ph + h4 / 2.0, sin(a4) * 0.07 * s), Vector3(sin(a4) * 10.0, 0, -cos(a4) * 10.0), Vector3(1, 1, 0.35))
	shade(n, 0.5 * s, 0.5 * s)
	return n


## Tapis : kind de Tex.rug_tex ; round = rond (bord découpé).
static func rug(parent: Node3D, pos: Vector3, size: Vector2, kind: String, a: Color, b: Color, c: Color, round := false, yaw := 0.0) -> MeshInstance3D:
	var key := "rug|%s|%s|%s|%s|%s" % [kind, a.to_html(), b.to_html(), c.to_html(), round]
	if not _mc.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = Tex.rug_tex(kind, a, b, c, round)
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.roughness = 1.0
		m.metallic_specular = 0.1
		if round:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mc[key] = m
	var pm := PlaneMesh.new()
	pm.size = size
	var mi := MK.add(parent, pm, _mc[key], pos + Vector3(0, 0.016, 0), Vector3(0, yaw, 0), Vector3.ONE, false)
	if round:
		MK.add(parent, MK.cyl_mesh(0.5, 0.5, 0.012, 40), soft(b.darkened(0.1)), pos + Vector3(0, 0.007, 0), Vector3(0, yaw, 0), Vector3(size.x * 0.98, 1, size.y * 0.98), false)
	else:
		MK.add(parent, MK.rounded_box(Vector3(size.x, 0.012, size.y), 0.005, 1), soft(b.darkened(0.1)), pos + Vector3(0, 0.007, 0), Vector3(0, yaw, 0), Vector3.ONE, false)
	return mi


## Tableau encadré (paysage marin, botanique, abstrait, coucher de soleil, ville).
static func art(parent: Node3D, pos: Vector3, yaw: float, size: Vector2, kind: String, frame := Color("#C9A45C")) -> Node3D:
	var n := MK.node(parent, "Art", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(size.x + 0.08, size.y + 0.08, 0.035), 0.01), gloss(frame) if frame != INK else MK.mat(INK), Vector3(0, 0, 0.018))
	MK.add(n, MK.rounded_box(Vector3(size.x + 0.01, size.y + 0.01, 0.01), 0.004, 1), soft(Color("#F6F1E8")), Vector3(0, 0, 0.035), Vector3.ZERO, Vector3.ONE, false)
	var q := QuadMesh.new()
	q.size = size * 0.86
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = art_tex(kind)
	mt.roughness = 0.9
	MK.add(n, q, mt, Vector3(0, 0, 0.042), Vector3.ZERO, Vector3.ONE, false)
	return n


static func art_tex(kind: String) -> ImageTexture:
	var key := "art|" + kind
	if _mc.has(key):
		return _mc[key]
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var u := float(x) / S
			var v := float(y) / S
			var c := Color("#F2E6D2")
			match kind:
				"sea":
					c = Color("#F6C9A0").lerp(Color("#9CC9DE"), v * 1.6) if v < 0.55 else Color("#3F8FB5").lerp(Color("#2E6F95"), (v - 0.55) * 2.0)
					if v > 0.75 and v < 0.85 + sin(u * 20.0) * 0.02:
						c = Color("#E9D8B4")
					if Vector2(u - 0.68, v - 0.35).length() < 0.08:
						c = Color("#FFE7B0")
				"sunset":
					c = Color("#FF9E6E").lerp(Color("#7A4E8C"), v)
					if Vector2(u - 0.5, v - 0.62).length() < 0.16 and v < 0.62:
						c = Color("#FFD27A")
					if v > 0.62:
						c = Color("#4A3A5C").lerp(Color("#2E2A40"), (v - 0.62) * 2.0)
				"botanical":
					c = Color("#F3EADB")
					var d := absf(u - 0.5 - sin(v * 6.0) * 0.06)
					if d < 0.012 and v > 0.15:
						c = Color("#4E7A4E")
					for k in 5:
						var ly := 0.25 + k * 0.13
						var lx := 0.5 + (0.12 if k % 2 == 0 else -0.12)
						if Vector2((u - lx) * 1.0, (v - ly) * 2.2).length() < 0.1:
							c = Color("#6E9A5E") if k % 2 == 0 else Color("#8FAF7A")
				"abstract":
					c = Color("#EFE4D3")
					if Vector2(u - 0.35, v - 0.4).length() < 0.22:
						c = Color("#D9774E")
					if u > 0.5 and v > 0.45 and v < 0.85:
						c = Color("#2F5A6B")
					if absf(v - 0.3 - u * 0.2) < 0.02:
						c = Color("#C9A45C")
				"flamingo":
					c = Color("#F7E3D3")
					if Vector2(u - 0.5, v - 0.42).length() < 0.15:
						c = Color("#F28C8C")
					if absf(u - 0.52) < 0.012 and v > 0.55:
						c = Color("#E07070")
					if v > 0.8:
						c = Color("#9CC9DE")
				_:
					# ville : silhouette au crépuscule
					c = Color("#F2B48C").lerp(Color("#5C6F9A"), v * 1.2)
					var bh := 0.5 + 0.3 * absf(sin(floor(u * 9.0) * 1.7))
					if v > 1.0 - bh * 0.6:
						c = Color("#2E3A55")
						if (x % 4 == 1) and (y % 5 == 2):
							c = Color("#FFD27A")
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_mc[key] = t
	return t


## Étagère murale flottante avec pots, livres et plante retombante.
static func wall_shelf(parent: Node3D, pos: Vector3, yaw: float, w: float, wd: Color, items := "mix") -> Node3D:
	var n := MK.node(parent, "Shelf", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(w, 0.04, 0.22), 0.012), wood(wd), Vector3(0, 0, 0.11))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.025, 0.1, 0.03), 0.006), metal(INK), Vector3(sx * (w / 2.0 - 0.12), -0.06, 0.03))
	var x := -w / 2.0 + 0.12
	var k := 0
	while x < w / 2.0 - 0.1:
		match (k + items.length()) % 4:
			0:
				hanging_pot(n, Vector3(x + 0.04, 0.02, 0.11), 0.75)
				x += 0.2
			1:
				for j in 4:
					MK.add(n, MK.rounded_box(Vector3(0.035, 0.2 - j * 0.015, 0.15), 0.005), soft([Color("#8C2E26"), Color("#E8D8BE"), Color("#3F6E7A"), Color("#C9A45C")][j]), Vector3(x + j * 0.04, 0.12 - j * 0.0075, 0.11))
				x += 0.22
			2:
				MK.add(n, MK.cyl_mesh(0.05, 0.05, 0.12, 12), gloss(Color("#F2EEE6")), Vector3(x + 0.05, 0.08, 0.11))
				MK.add(n, MK.cyl_mesh(0.035, 0.035, 0.09, 12), gloss(Color("#C8603A")), Vector3(x + 0.15, 0.065, 0.1))
				x += 0.24
			_:
				MK.add(n, MK.rounded_box(Vector3(0.16, 0.2, 0.02), 0.006), gloss(Color("#C9A45C")), Vector3(x + 0.08, 0.12, 0.04), Vector3(-8, 0, 0))
				x += 0.22
		k += 1
	return n


## Horloge murale ronde.
static func clock(parent: Node3D, pos: Vector3, yaw: float, c := Color("#7A5BA6")) -> void:
	var n := MK.node(parent, "Clock", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.cyl_mesh(0.16, 0.16, 0.04, 24), gloss(c), Vector3(0, 0, 0.02), Vector3(90, 0, 0))
	MK.add(n, MK.cyl_mesh(0.13, 0.13, 0.01, 24), soft(CREAM), Vector3(0, 0, 0.042), Vector3(90, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.012, 0.09, 0.006), 0.003), MK.mat(INK), Vector3(0, 0.035, 0.05), Vector3(0, 0, -20))
	MK.add(n, MK.rounded_box(Vector3(0.012, 0.06, 0.006), 0.003), MK.mat(INK), Vector3(0.02, 0.0, 0.05), Vector3(0, 0, 70))


## Applique murale (laiton, abat-jour lumineux).
static func sconce(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n := MK.node(parent, "Sconce", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.cyl_mesh(0.04, 0.04, 0.02, 12), metal(BRASS), Vector3(0, 0, 0.01), Vector3(90, 0, 0))
	MK.add(n, MK.strand([Vector3(0, 0, 0.01), Vector3(0, 0.05, 0.08), Vector3(0, 0.1, 0.12)], 0.008, 0.008, 1.0, 6, 5), metal(BRASS))
	MK.add(n, MK.cyl_mesh(0.05, 0.08, 0.1, 14), glow(Color("#FFE2B0"), 1.6), Vector3(0, 0.15, 0.12))


# =================================================================== coin de Toby
## Panier rond rembourré, gamelles (eau, croquettes), balle, os et corde.
static func toby_corner(parent: Node3D, name: String, pos: Vector3, yaw: float, c: Color) -> Node3D:
	var n := root(parent, name, pos, yaw)
	MK.add(n, MK.torus_mesh(0.2, 0.36, 32, 12), fab(c), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 1.7, 1))
	MK.add(n, MK.cyl_mesh(0.27, 0.28, 0.08, 30), fab(c.darkened(0.08)), Vector3(0, 0.04, 0))
	MK.add(n, MK.cyl_mesh(0.24, 0.24, 0.05, 30), fab(Color("#F1E8DA")), Vector3(0, 0.1, 0))
	# gamelles sur un petit plateau
	var tray := MK.node(n, "Bowls", Vector3(-0.55, 0, 0.12))
	MK.add(tray, MK.rounded_box(Vector3(0.24, 0.02, 0.44), 0.01), wood(Color("#C49A66")), Vector3(0, 0.01, 0))
	for k in 2:
		var bz := -0.1 + k * 0.2
		MK.add(tray, MK.cyl_mesh(0.085, 0.065, 0.065, 18), gloss(Color("#F2EEE6") if k == 0 else Color("#E8B46A")), Vector3(0, 0.052, bz))
		if k == 0:
			MK.add(tray, MK.cyl_mesh(0.07, 0.07, 0.01, 16), gloss(Color("#8FCDE8")), Vector3(0, 0.075, bz))
		else:
			for j in 7:
				MK.add(tray, MK.sphere_mesh(0.016), MK.mat(Color("#8B5A3C"), "toon"), Vector3(cos(j * 0.9) * 0.035, 0.08, bz + sin(j * 0.9) * 0.035))
	MK.add(n, MK.sphere_mesh(0.055), gloss(Color("#D9533A")), Vector3(-0.1, 0.055, 0.45))
	MK.add(n, MK.torus_mesh(0.035, 0.06, 14, 6), MK.mat(Color("#F2EEE6"), "soft"), Vector3(-0.1, 0.055, 0.45), Vector3(90, 30, 0))
	var bone := MK.node(n, "Bone", Vector3(0.32, 0.03, 0.38))
	bone.rotation_degrees.y = 35
	MK.add(bone, MK.capsule_mesh(0.022, 0.18), soft(CREAM), Vector3.ZERO, Vector3(0, 0, 90))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			MK.add(bone, MK.sphere_mesh(0.027), soft(CREAM), Vector3(sx * 0.085, 0, sz * 0.022))
	MK.add(n, MK.strand([Vector3(0.36, 0.02, -0.3), Vector3(0.44, 0.03, -0.22), Vector3(0.5, 0.02, -0.3)], 0.018, 0.018, 1.0, 8, 6), soft(Color("#3F8FB5")))
	shade(n, 0.85, 0.85)
	return n
