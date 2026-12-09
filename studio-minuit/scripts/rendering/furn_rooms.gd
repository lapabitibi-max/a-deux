class_name FurnX
extends RefCounted
## Bibliothèque de mobilier V5 (suite) : cuisines, salles de bain, salle à manger, cinéma,
## musique, jeu, extérieur (piscine, terrasse, jardin) et objets propres à certaines villes.

const INK := Color("#2A2624")
const CREAM := Color("#F4EFE6")
const BRASS := Color("#C9A45C")
const CHROME := Color("#C9CDD2")
const LEAF := Color("#4E8F4E")


static func _c(o: Dictionary, k: String, d: String) -> Color:
	var v: Variant = o.get(k, d)
	return v if v is Color else Color(str(v))


# =================================================================== cuisine
## Linéaire de cuisine adossé au mur (face +Z), longueur totale len.
## o : len, body, top ("wood" | "marble" | "quartz"), wood, metal, upper (bool), style ("modern" | "rustic" | "retro" | "luxe"),
##     fridge ("steel" | "cream" | "retro" | "none"), hood (bool), tile
static func kitchen(parent: Node3D, name: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var L := float(o.get("len", 2.6))
	var body := _c(o, "body", "#8FA77A")
	var wd := _c(o, "wood", "#B7794A")
	var mt := _c(o, "metal", "#2E2A2A")
	var st := str(o.get("style", "modern"))
	var fr := str(o.get("fridge", "steel"))
	var upper := bool(o.get("upper", true))
	var tile := _c(o, "tile", "#F2EDE4")
	var fw := 0.0 if fr == "none" else 0.74
	var cl := L - fw
	var x0 := -L / 2.0
	var bm: Material = Furn.wood(body) if st == "rustic" else MK.mat(body, "matte")
	var top_kind := str(o.get("top", "wood"))
	var tm: Material
	match top_kind:
		"marble":
			tm = Tex.tri_mat(Tex.floor_tex("marble", Color("#F1ECE4")), 1.2, "gloss")
		"quartz":
			tm = MK.mat(Color("#ECE7DF"), "gloss")
		_:
			tm = Furn.wood(wd.lightened(0.08))
	# socle en retrait + caissons
	MK.add(n, MK.rounded_box(Vector3(cl, 0.1, 0.52), 0.01), MK.mat(INK.lightened(0.05)), Vector3(x0 + cl / 2.0, 0.05, -0.04))
	MK.add(n, MK.rounded_box(Vector3(cl, 0.78, 0.6), 0.015), bm, Vector3(x0 + cl / 2.0, 0.49, -0.01))
	MK.add(n, MK.rounded_box(Vector3(cl + 0.03, 0.045, 0.66), 0.012), tm, Vector3(x0 + cl / 2.0, 0.902, 0.01))
	# modules : tiroirs, évier, lave-vaisselle, plaque + four
	var nm := maxi(2, int(round(cl / 0.6)))
	var mw := cl / nm
	var sink_i := 0 if nm <= 2 else 1
	var hob_i := nm - 1
	for i in nm:
		var cx := x0 + mw * (i + 0.5)
		var fz := 0.295
		if i == hob_i:
			# four encastré + plaque de cuisson
			MK.add(n, MK.rounded_box(Vector3(mw - 0.04, 0.56, 0.02), 0.012), MK.mat(INK, "gloss"), Vector3(cx, 0.42, fz + 0.005))
			MK.add(n, MK.rounded_box(Vector3(mw - 0.14, 0.3, 0.01), 0.01), MK.mat(Color("#3A3532"), "glass"), Vector3(cx, 0.4, fz + 0.02), Vector3.ZERO, Vector3.ONE, false)
			MK.add(n, MK.rounded_box(Vector3(mw - 0.16, 0.02, 0.03), 0.008), MK.mat(CHROME, "metal"), Vector3(cx, 0.62, fz + 0.04))
			MK.add(n, MK.rounded_box(Vector3(mw - 0.04, 0.16, 0.02), 0.01), bm, Vector3(cx, 0.8, fz + 0.005))
			MK.add(n, MK.rounded_box(Vector3(mw - 0.06, 0.012, 0.5), 0.006), MK.mat(Color("#1E1B1A"), "gloss"), Vector3(cx, 0.93, 0.0))
			for k in 4:
				var hx := cx - mw * 0.2 + (k % 2) * mw * 0.4
				var hz := -0.11 + floorf(k / 2.0) * 0.22
				MK.add(n, MK.torus_mesh(0.06, 0.075, 18, 4), MK.mat(Color("#55504C")), Vector3(hx, 0.938, hz), Vector3.ZERO, Vector3(1, 0.3, 1), false)
			for k in 4:
				MK.add(n, MK.cyl_mesh(0.016, 0.016, 0.02, 10), MK.mat(CHROME, "metal"), Vector3(cx - 0.18 + k * 0.12, 0.8, fz + 0.025), Vector3(90, 0, 0))
			# casserole + poêle
			MK.add(n, MK.cyl_mesh(0.09, 0.085, 0.1, 16), MK.mat(Color("#C8603A") if st != "luxe" else CHROME, "gloss"), Vector3(cx - mw * 0.2, 0.99, -0.11))
			MK.add(n, MK.cyl_mesh(0.095, 0.095, 0.012, 16), MK.mat(Color("#C8603A").darkened(0.1) if st != "luxe" else CHROME, "gloss"), Vector3(cx - mw * 0.2, 1.045, -0.11))
		elif i == sink_i:
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(mw / 2.0 - 0.025, 0.7, 0.02), 0.012), bm, Vector3(cx + sx * mw / 4.0, 0.47, fz + 0.005))
				_handle(n, Vector3(cx + sx * 0.04, 0.72, fz + 0.025), mt, st, true)
			# évier creusé : cuve sombre + rebord inox + robinet col de cygne
			MK.add(n, MK.rounded_box(Vector3(0.5, 0.012, 0.4), 0.03), MK.mat(CHROME, "metal"), Vector3(cx, 0.928, -0.01))
			MK.add(n, MK.rounded_box(Vector3(0.44, 0.02, 0.34), 0.03), MK.mat(Color("#5E6266"), "gloss"), Vector3(cx, 0.93, -0.01), Vector3.ZERO, Vector3.ONE, false)
			MK.add(n, MK.cyl_mesh(0.025, 0.03, 0.05, 10), MK.mat(mt, "metal"), Vector3(cx, 0.95, -0.24))
			MK.add(n, MK.strand([Vector3(cx, 0.95, -0.24), Vector3(cx, 1.22, -0.23), Vector3(cx, 1.26, -0.12), Vector3(cx, 1.16, -0.06)], 0.013, 0.012, 1.0, 10, 6), MK.mat(mt, "metal"))
			MK.add(n, MK.rounded_box(Vector3(0.08, 0.16, 0.02), 0.008), MK.mat(Color("#D9C9AE")), Vector3(cx + 0.3, 1.0, -0.22), Vector3(-12, 0, 0))
		elif i % 2 == 0:
			for r in 3:
				var h := [0.18, 0.24, 0.26][r] as float
				var y := [0.8, 0.57, 0.29][r] as float
				MK.add(n, MK.rounded_box(Vector3(mw - 0.03, h - 0.025, 0.02), 0.01), bm, Vector3(cx, y, fz + 0.005))
				_handle(n, Vector3(cx, y + h * 0.25, fz + 0.025), mt, st, false)
		else:
			MK.add(n, MK.rounded_box(Vector3(mw - 0.03, 0.7, 0.02), 0.012), bm, Vector3(cx, 0.47, fz + 0.005))
			_handle(n, Vector3(cx + mw * 0.32, 0.72, fz + 0.025), mt, st, true)
	# crédence
	var tile_m := Tex.tri_mat(Tex.tile_tex("subway" if st != "retro" else "square", tile, tile.darkened(0.12)), 2.0, "gloss")
	MK.add(n, MK.rounded_box(Vector3(cl, 0.56, 0.015), 0.004, 1), tile_m, Vector3(x0 + cl / 2.0, 1.2, -0.3), Vector3.ZERO, Vector3.ONE, false)
	# haut : placards ou étagères ouvertes + hotte
	var hob_x := x0 + mw * (hob_i + 0.5)
	if upper:
		var uw := cl
		var nu := maxi(2, int(round(uw / 0.6)))
		for i in nu:
			var ux := x0 + uw / nu * (i + 0.5)
			if bool(o.get("hood", true)) and absf(ux - hob_x) < mw * 0.5:
				continue
			MK.add(n, MK.rounded_box(Vector3(uw / nu - 0.01, 0.66, 0.34), 0.012), bm, Vector3(ux, 1.82, -0.14))
			MK.add(n, MK.rounded_box(Vector3(uw / nu - 0.04, 0.62, 0.02), 0.01), bm, Vector3(ux, 1.82, 0.035))
			_handle(n, Vector3(ux + (uw / nu) * 0.3 * (1 if i % 2 == 0 else -1), 1.6, 0.05), mt, st, true)
		MK.add(n, MK.rounded_box(Vector3(cl - 0.1, 0.012, 0.03), 0.004, 1), Furn.glow(Color("#FFE2B0"), 2.2), Vector3(x0 + cl / 2.0, 1.475, 0.0), Vector3.ZERO, Vector3.ONE, false)
	else:
		for r in 2:
			var sy := 1.55 + r * 0.38
			MK.add(n, MK.rounded_box(Vector3(cl * 0.72, 0.04, 0.24), 0.012), Furn.wood(wd), Vector3(x0 + cl * 0.42, sy, -0.18))
			for k in 5:
				var px := x0 + cl * 0.1 + k * cl * 0.13
				if r == 0:
					MK.add(n, MK.cyl_mesh(0.045, 0.04, 0.13, 10), MK.mat(Color(0.95, 0.92, 0.85, 0.6), "alpha"), Vector3(px, sy + 0.085, -0.18))
					MK.add(n, MK.cyl_mesh(0.047, 0.047, 0.025, 10), Furn.wood(wd.darkened(0.1)), Vector3(px, sy + 0.16, -0.18))
				elif k % 2 == 0:
					for j in 3:
						MK.add(n, MK.cyl_mesh(0.09, 0.09, 0.012, 16), MK.mat(Color("#F2EEE6"), "gloss"), Vector3(px, sy + 0.03 + j * 0.016, -0.18))
				else:
					Furn.hanging_pot(n, Vector3(px, sy + 0.02, -0.18), 0.6)
		MK.add(n, MK.rounded_box(Vector3(cl * 0.7, 0.012, 0.03), 0.004, 1), Furn.glow(Color("#FFE2B0"), 2.0), Vector3(x0 + cl * 0.42, 1.525, -0.1), Vector3.ZERO, Vector3.ONE, false)
	if bool(o.get("hood", true)):
		var hm: Material = MK.mat(CHROME, "metal") if st in ["modern", "luxe"] else bm
		MK.add(n, MK.rounded_box(Vector3(mw * 0.95, 0.12, 0.46), 0.02), hm, Vector3(hob_x, 1.62, -0.08))
		MK.add(n, MK.cyl_mesh(0.12, 0.3, 0.2, 4), hm, Vector3(hob_x, 1.78, -0.12), Vector3(0, 45, 0), Vector3(1.2, 1, 0.8))
		MK.add(n, MK.rounded_box(Vector3(0.26, 0.6, 0.22), 0.015), hm, Vector3(hob_x, 2.15, -0.2))
		MK.add(n, MK.rounded_box(Vector3(mw * 0.8, 0.01, 0.02), 0.004, 1), Furn.glow(Color("#FFE2B0"), 1.8), Vector3(hob_x, 1.555, 0.1), Vector3.ZERO, Vector3.ONE, false)
	# petits électroménagers, fruits, herbes aromatiques
	var p0 := x0 + mw * 0.5
	if nm > 2:
		_coffee_machine(n, Vector3(x0 + mw * 2.5 if nm > 3 else p0, 0.925, -0.12))
	_kettle(n, Vector3(p0 - 0.12, 0.925, -0.08), Color("#E8DDCB") if st != "modern" else INK)
	_fruit_bowl(n, Vector3(p0 + 0.12, 0.925, 0.06))
	for k in 3:
		MK.add(n, MK.cyl_mesh(0.045, 0.038, 0.08, 10), MK.mat(Color("#D98A62"), "gloss"), Vector3(x0 + mw * (sink_i + 0.5) + 0.38 + k * 0.1, 0.965, -0.2))
		for j in 4:
			MK.add(n, MK.sphere_mesh(0.028), MK.mat(LEAF.lightened(0.08 * j), "toon"), Vector3(x0 + mw * (sink_i + 0.5) + 0.38 + k * 0.1 + cos(j * 1.6) * 0.02, 1.03 + j * 0.01, -0.2 + sin(j * 1.6) * 0.02), Vector3.ZERO, Vector3(1, 0.7, 1))
	MK.add(n, MK.cyl_mesh(0.05, 0.045, 0.14, 12), MK.mat(Color("#EDE6DA"), "gloss"), Vector3(hob_x + mw * 0.36, 0.995, -0.2))
	for k in 3:
		MK.add(n, MK.cyl_mesh(0.007, 0.007, 0.2, 5), Furn.wood(wd.darkened(0.2)), Vector3(hob_x + mw * 0.36 + (k - 1) * 0.015, 1.1, -0.2), Vector3((k - 1) * 8.0, 0, (k - 1) * 6.0))
	# réfrigérateur
	if fr != "none":
		var fx := L / 2.0 - fw / 2.0
		_fridge(n, Vector3(fx, 0, -0.02), fr, mt)
	Furn.shade(n, L + 0.05, 0.7)
	return n


static func _handle(n: Node3D, p: Vector3, mt: Color, st: String, vertical: bool) -> void:
	if st in ["rustic", "retro"]:
		MK.add(n, MK.sphere_mesh(0.018), MK.mat(mt, "metal"), p)
		return
	var s := Vector3(0.016, 0.14, 0.016) if vertical else Vector3(0.16, 0.016, 0.016)
	MK.add(n, MK.rounded_box(s, 0.006), MK.mat(mt, "metal"), p)


static func _coffee_machine(n: Node3D, p: Vector3) -> void:
	MK.add(n, MK.rounded_box(Vector3(0.2, 0.3, 0.24), 0.03), MK.mat(INK, "gloss"), p + Vector3(0, 0.15, 0))
	MK.add(n, MK.rounded_box(Vector3(0.16, 0.02, 0.1), 0.005), MK.mat(CHROME, "metal"), p + Vector3(0, 0.03, 0.08))
	MK.add(n, MK.cyl_mesh(0.035, 0.03, 0.06, 10), MK.mat(CREAM, "gloss"), p + Vector3(0, 0.07, 0.08))
	MK.add(n, MK.sphere_mesh(0.01), Furn.glow(Color("#7FE0A0"), 2.0), p + Vector3(0.06, 0.25, 0.121), Vector3.ZERO, Vector3.ONE, false)


static func _kettle(n: Node3D, p: Vector3, c: Color) -> void:
	MK.add(n, MK.cyl_mesh(0.06, 0.075, 0.16, 14), MK.mat(c, "gloss"), p + Vector3(0, 0.08, 0))
	MK.add(n, MK.torus_mesh(0.05, 0.065, 12, 5), MK.mat(c.darkened(0.2), "gloss"), p + Vector3(-0.06, 0.12, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.6))


static func _fruit_bowl(n: Node3D, p: Vector3) -> void:
	MK.add(n, MK.cyl_mesh(0.13, 0.07, 0.06, 18), Furn.wood(Color("#9A6A42")), p + Vector3(0, 0.03, 0))
	var cols := [Color("#E8452E"), Color("#F2C230"), Color("#E8452E"), Color("#8DBA4A"), Color("#F28C2E")]
	for k in 5:
		var a := k * 1.26
		MK.add(n, MK.sphere_mesh(0.042), MK.mat(cols[k], "gloss"), p + Vector3(cos(a) * 0.06, 0.075 + (0.03 if k == 4 else 0.0), sin(a) * 0.06))


static func _fridge(n: Node3D, p: Vector3, kind: String, mt: Color) -> void:
	var f := MK.node(n, "Fridge", p)
	match kind:
		"cream", "retro":
			var c := Color("#F2E6CC") if kind == "cream" else Color("#9FC7B8")
			MK.add(f, MK.rounded_box(Vector3(0.7, 1.7, 0.66), 0.12, 4), MK.mat(c, "gloss"), Vector3(0, 0.88, 0))
			MK.add(f, MK.rounded_box(Vector3(0.68, 0.015, 0.02), 0.005), MK.mat(c.darkened(0.15)), Vector3(0, 1.22, 0.33))
			for y in [1.45, 0.92]:
				MK.add(f, MK.rounded_box(Vector3(0.04, 0.16, 0.05), 0.015), MK.mat(CHROME, "metal"), Vector3(-0.28, y, 0.35))
			for sx in [-1, 1]:
				MK.add(f, MK.cyl_mesh(0.02, 0.025, 0.05, 8), MK.mat(CHROME, "metal"), Vector3(sx * 0.28, 0.02, 0.24))
		_:
			MK.add(f, MK.rounded_box(Vector3(0.72, 1.95, 0.68), 0.04), MK.mat(Color("#C9CDD2"), "metal"), Vector3(0, 0.975, 0))
			MK.add(f, MK.rounded_box(Vector3(0.005, 1.3, 0.02), 0.002), MK.mat(INK), Vector3(0, 1.3, 0.34))
			MK.add(f, MK.rounded_box(Vector3(0.7, 0.008, 0.02), 0.002), MK.mat(INK), Vector3(0, 0.62, 0.34))
			for sx in [-1, 1]:
				MK.add(f, MK.rounded_box(Vector3(0.02, 0.6, 0.03), 0.008), MK.mat(mt.lightened(0.1), "metal"), Vector3(sx * 0.04, 1.35, 0.36))
			MK.add(f, MK.rounded_box(Vector3(0.4, 0.02, 0.03), 0.008), MK.mat(mt.lightened(0.1), "metal"), Vector3(0, 0.55, 0.36))
			MK.add(f, MK.rounded_box(Vector3(0.1, 0.12, 0.01), 0.01), MK.mat(Color("#2E3A55"), "gloss"), Vector3(0.18, 1.45, 0.345))


## Îlot avec plan en surplomb et tabourets côté +Z.
static func island(parent: Node3D, name: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var L := float(o.get("len", 1.6))
	var body := _c(o, "body", "#EFE6D6")
	var wd := _c(o, "wood", "#B7794A")
	var top_kind := str(o.get("top", "quartz"))
	var tm: Material = MK.mat(Color("#ECE7DF"), "gloss") if top_kind != "wood" else Furn.wood(wd.lightened(0.08))
	if top_kind == "marble":
		tm = Tex.tri_mat(Tex.floor_tex("marble", Color("#F1ECE4")), 1.2, "gloss")
	MK.add(n, MK.rounded_box(Vector3(L, 0.86, 0.62), 0.02), MK.mat(body), Vector3(0, 0.45, -0.12))
	for k in int(L / 0.5):
		MK.add(n, MK.rounded_box(Vector3(L / int(L / 0.5) - 0.03, 0.74, 0.02), 0.01), MK.mat(body.darkened(0.04)), Vector3(-L / 2.0 + (k + 0.5) * L / int(L / 0.5), 0.47, -0.44))
	MK.add(n, MK.rounded_box(Vector3(L + 0.1, 0.05, 0.92), 0.015), tm, Vector3(0, 0.905, 0.0))
	_fruit_bowl(n, Vector3(-L * 0.2, 0.93, -0.05))
	Furn.vase(n, Vector3(L * 0.25, 0.93, -0.1), Color("#E8A23A"), 1.0)
	var ns := maxi(2, int(L / 0.55))
	for k in ns:
		var sx := -L / 2.0 + (k + 0.5) * L / ns
		stool(n, Vector3(sx, 0, 0.62), str(o.get("stool", "wood")), wd)
	Furn.shade(n, L + 0.15, 1.4)
	return n


static func stool(parent: Node3D, p: Vector3, kind: String, wd: Color) -> void:
	var s := MK.node(parent, "Stool", p)
	var seat := Color("#C8603A") if kind == "leather" else wd
	MK.add(s, MK.cyl_mesh(0.17, 0.16, 0.06, 18), Furn.leather(seat) if kind == "leather" else Furn.wood(seat), Vector3(0, 0.66, 0))
	for k in 4:
		var a := TAU * k / 4.0 + 0.78
		MK.add(s, MK.cyl_mesh(0.014, 0.018, 0.66, 6), Furn.wood(wd.darkened(0.15)) if kind != "metal" else MK.mat(INK, "metal"), Vector3(cos(a) * 0.12, 0.32, sin(a) * 0.12), Vector3(sin(a) * 6.0, 0, -cos(a) * 6.0))
	MK.add(s, MK.torus_mesh(0.12, 0.135, 16, 4), Furn.wood(wd.darkened(0.15)) if kind != "metal" else MK.mat(INK, "metal"), Vector3(0, 0.24, 0))


# =================================================================== salle à manger
## o : seats (4 | 6), kind ("rect" | "round"), chair ("spindle" | "upholstered" | "rattan" | "bistro"), wood, seat, flowers
static func dining(parent: Node3D, name: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var seats := int(o.get("seats", 4))
	var wd := _c(o, "wood", "#B7794A")
	var kind := str(o.get("kind", "rect"))
	var ch := str(o.get("chair", "spindle"))
	var sc := _c(o, "seat", "#E9DCC6")
	var tw := 1.2 if seats <= 4 else 1.8
	var td := 0.85
	if kind == "round":
		MK.add(n, MK.cyl_mesh(0.55, 0.55, 0.05, 32), Furn.wood(wd), Vector3(0, 0.745, 0))
		MK.add(n, MK.cyl_mesh(0.06, 0.09, 0.7, 12), Furn.wood(wd.darkened(0.15)), Vector3(0, 0.37, 0))
		MK.add(n, MK.cyl_mesh(0.26, 0.3, 0.04, 20), Furn.wood(wd.darkened(0.15)), Vector3(0, 0.02, 0))
		for k in seats:
			var a := TAU * k / seats + PI / 4.0
			chair(n, Vector3(sin(a) * 0.72, 0, cos(a) * 0.72), rad_to_deg(a) + 180.0, ch, wd, sc)
		tw = 1.1
		td = 1.1
	else:
		MK.add(n, MK.rounded_box(Vector3(tw, 0.05, td), 0.02), Furn.wood(wd), Vector3(0, 0.745, 0))
		MK.add(n, MK.rounded_box(Vector3(tw - 0.12, 0.08, td - 0.12), 0.015), Furn.wood(wd.darkened(0.08)), Vector3(0, 0.68, 0))
		Furn._legs(n, tw - 0.02, td - 0.02, 0.7, wd.darkened(0.15), 0.032, 0.08)
		var per := seats / 2
		for side in [-1, 1]:
			for k in per:
				var cx := -tw / 2.0 + (k + 0.5) * tw / per
				chair(n, Vector3(cx, 0, side * (td / 2.0 + 0.2)), 0.0 if side > 0 else 180.0, ch, wd, sc)
		# chemin de table
		MK.add(n, MK.rounded_box(Vector3(tw * 0.8, 0.005, 0.28), 0.002, 1), Furn.fab(Color("#EDE3D2")), Vector3(0, 0.773, 0), Vector3.ZERO, Vector3.ONE, false)
	# couverts, bougies, fleurs
	Furn.vase(n, Vector3(0, 0.77, 0), _c(o, "flowers", "#F2F0E8"), 1.2)
	for sx in [-1, 1]:
		MK.add(n, MK.cyl_mesh(0.018, 0.018, 0.16, 8), Furn.soft(CREAM), Vector3(sx * 0.25, 0.85, 0.02))
		MK.add(n, MK.cyl_mesh(0.03, 0.035, 0.012, 10), MK.mat(BRASS, "metal"), Vector3(sx * 0.25, 0.776, 0.02))
		MK.add(n, MK.sphere_mesh(0.012), Furn.glow(Color("#FFD27A"), 2.6), Vector3(sx * 0.25, 0.94, 0.02), Vector3.ZERO, Vector3.ONE, false)
	if kind == "rect":
		var per2 := seats / 2
		for side in [-1, 1]:
			for k in per2:
				var px := -tw / 2.0 + (k + 0.5) * tw / per2
				MK.add(n, MK.cyl_mesh(0.11, 0.1, 0.012, 18), MK.mat(Color("#F6F2EA"), "gloss"), Vector3(px, 0.776, side * (td / 2.0 - 0.18)))
	Furn.shade(n, tw + 0.8, td + 0.9)
	return n


static func chair(parent: Node3D, p: Vector3, yaw: float, kind: String, wd: Color, sc: Color) -> void:
	var c := MK.node(parent, "Chair", p)
	c.rotation_degrees.y = yaw
	var wm := Furn.wood(wd)
	match kind:
		"upholstered":
			MK.add(c, MK.rounded_box(Vector3(0.44, 0.1, 0.44), 0.04, 4), Furn.fab(sc), Vector3(0, 0.47, 0))
			MK.add(c, MK.rounded_box(Vector3(0.42, 0.5, 0.08), 0.05, 4), Furn.fab(sc), Vector3(0, 0.76, -0.2), Vector3(-6, 0, 0))
			Furn._legs(c, 0.4, 0.4, 0.43, wd.darkened(0.1), 0.018, 0.04)
		"rattan":
			MK.add(c, MK.rounded_box(Vector3(0.44, 0.05, 0.44), 0.02), Furn.wood(Color("#C9A26A")), Vector3(0, 0.46, 0))
			MK.add(c, MK.rounded_box(Vector3(0.4, 0.06, 0.4), 0.03), Furn.fab(sc), Vector3(0, 0.5, 0.01))
			MK.add(c, MK.arc_mesh(0.22, 0.02, 10, 170, 12, 5), Furn.wood(Color("#C9A26A")), Vector3(0, 0.82, -0.04), Vector3(0, 0, 0))
			for k in 5:
				MK.add(c, MK.cyl_mesh(0.008, 0.008, 0.36, 5), Furn.wood(Color("#C9A26A")), Vector3(-0.16 + k * 0.08, 0.66, -0.18))
			Furn._legs(c, 0.4, 0.4, 0.44, Color("#A9824A"), 0.016, 0.03)
		"bistro":
			MK.add(c, MK.cyl_mesh(0.2, 0.2, 0.04, 16), Furn.wood(Color("#C9A26A")), Vector3(0, 0.46, 0))
			MK.add(c, MK.arc_mesh(0.2, 0.025, 0, 180, 12, 5), MK.mat(INK, "metal"), Vector3(0, 0.62, -0.02), Vector3(-80, 0, 0))
			MK.add(c, MK.rounded_box(Vector3(0.36, 0.26, 0.02), 0.03), Furn.wood(Color("#C9A26A")), Vector3(0, 0.72, -0.17), Vector3(-10, 0, 0))
			for k in 4:
				var a := TAU * k / 4.0 + 0.78
				MK.add(c, MK.cyl_mesh(0.01, 0.012, 0.46, 6), MK.mat(INK, "metal"), Vector3(cos(a) * 0.14, 0.23, sin(a) * 0.14), Vector3(sin(a) * 8, 0, -cos(a) * 8))
		_:
			MK.add(c, MK.rounded_box(Vector3(0.42, 0.04, 0.42), 0.015), wm, Vector3(0, 0.45, 0))
			MK.add(c, MK.rounded_box(Vector3(0.38, 0.03, 0.38), 0.015), Furn.fab(sc), Vector3(0, 0.485, 0.01))
			for k in 4:
				MK.add(c, MK.cyl_mesh(0.01, 0.01, 0.4, 5), wm, Vector3(-0.15 + k * 0.1, 0.67, -0.19))
			MK.add(c, MK.rounded_box(Vector3(0.42, 0.06, 0.04), 0.015), wm, Vector3(0, 0.88, -0.19))
			Furn._legs(c, 0.4, 0.4, 0.43, wd.darkened(0.1), 0.017, 0.03)


# =================================================================== salle de bain
## Douche vitrée (dos au mur -Z, parois de verre côté +Z et +X) ; frame : couleur du cadre.
static func shower(parent: Node3D, name: String, pos: Vector3, yaw: float, w: float, frame: Color, tile: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var tm := Tex.tri_mat(Tex.tile_tex("subway", tile, tile.darkened(0.15)), 2.2, "gloss")
	MK.add(n, MK.rounded_box(Vector3(w, 0.05, w), 0.02), MK.mat(Color("#ECE7DF"), "gloss"), Vector3(0, 0.025, 0))
	MK.add(n, MK.rounded_box(Vector3(0.12, 0.01, 0.12), 0.01), MK.mat(CHROME, "metal"), Vector3(0, 0.055, 0))
	MK.add(n, MK.rounded_box(Vector3(w, 2.05, 0.02), 0.004, 1), tm, Vector3(0, 1.08, -w / 2.0 + 0.01), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(0.02, 2.05, w), 0.004, 1), tm, Vector3(-w / 2.0 + 0.01, 1.08, 0), Vector3.ZERO, Vector3.ONE, false)
	var gm := MK.mat(Color(0.82, 0.92, 0.97), "glass")
	var fm := MK.mat(frame, "metal")
	MK.add(n, MK.rounded_box(Vector3(w, 1.95, 0.015), 0.004, 1), gm, Vector3(0, 1.03, w / 2.0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(0.015, 1.95, w), 0.004, 1), gm, Vector3(w / 2.0, 1.03, 0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(w + 0.02, 0.03, 0.03), 0.006), fm, Vector3(0, 2.01, w / 2.0))
	MK.add(n, MK.rounded_box(Vector3(0.03, 0.03, w + 0.02), 0.006), fm, Vector3(w / 2.0, 2.01, 0))
	MK.add(n, MK.rounded_box(Vector3(0.03, 2.0, 0.03), 0.006), fm, Vector3(w / 2.0, 1.0, w / 2.0))
	MK.add(n, MK.rounded_box(Vector3(0.025, 0.4, 0.025), 0.006), fm, Vector3(-0.05, 1.05, w / 2.0 + 0.03))
	# colonne de douche : barre, pomme pluie, mitigeur
	MK.add(n, MK.cyl_mesh(0.012, 0.012, 1.95, 8), fm, Vector3(w * 0.15, 1.0, -w / 2.0 + 0.05))
	MK.add(n, MK.rounded_box(Vector3(0.02, 0.02, 0.24), 0.006), fm, Vector3(w * 0.15, 1.96, -w / 2.0 + 0.16))
	MK.add(n, MK.cyl_mesh(0.13, 0.13, 0.02, 18), fm, Vector3(w * 0.15, 1.94, -w / 2.0 + 0.27))
	MK.add(n, MK.cyl_mesh(0.03, 0.03, 0.06, 10), fm, Vector3(w * 0.15, 1.1, -w / 2.0 + 0.04), Vector3(90, 0, 0))
	# niche : flacons
	MK.add(n, MK.rounded_box(Vector3(0.3, 0.02, 0.1), 0.005), MK.mat(Color("#ECE7DF"), "gloss"), Vector3(-w * 0.2, 1.2, -w / 2.0 + 0.06))
	for k in 3:
		MK.add(n, MK.cyl_mesh(0.022, 0.022, 0.12 - k * 0.02, 10), MK.mat([Color("#C9A45C"), Color("#F2EEE6"), Color("#7FA88F")][k], "gloss"), Vector3(-w * 0.2 - 0.09 + k * 0.09, 1.27, -w / 2.0 + 0.06))
	Furn.shade(n, w, w, 0.3)
	return n


## Baignoire : "free" (îlot ovale, pieds), "built" (encastrée avec tablier carrelé)
static func tub(parent: Node3D, name: String, pos: Vector3, yaw: float, kind: String, metal: Color, tile := Color("#ECE6DC")) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var white := MK.mat(Color("#F7F4EE"), "gloss")
	if kind == "built":
		var tm := Tex.tri_mat(Tex.tile_tex("square", tile, tile.darkened(0.12)), 2.2, "gloss")
		MK.add(n, MK.rounded_box(Vector3(1.62, 0.56, 0.78), 0.02), tm, Vector3(0, 0.28, 0))
		for sz in [-1, 1]:
			MK.add(n, MK.rounded_box(Vector3(1.62, 0.05, 0.1), 0.02), white, Vector3(0, 0.585, sz * 0.34))
		for sx in [-1, 1]:
			MK.add(n, MK.rounded_box(Vector3(0.1, 0.05, 0.78), 0.02), white, Vector3(sx * 0.76, 0.585, 0))
		MK.add(n, MK.rounded_box(Vector3(1.44, 0.03, 0.6), 0.2), MK.mat(Color("#BFE3EE"), "gloss"), Vector3(0, 0.565, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, MK.strand([Vector3(0.6, 0.6, -0.36), Vector3(0.62, 0.8, -0.36), Vector3(0.55, 0.82, -0.3)], 0.014, 0.012, 1.0, 8, 6), MK.mat(metal, "metal"))
	elif kind == "wood":
		# ofuro japonais : cuve carrée en lattes de hinoki cerclées
		var wm := Furn.wood(Color("#D9B98A"))
		MK.add(n, MK.rounded_box(Vector3(1.2, 0.04, 0.84), 0.02), Furn.wood(Color("#B8935F")), Vector3(0, 0.02, 0))
		for k in 13:
			var x := -0.57 + k * 0.095
			for sz in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.088, 0.62, 0.06), 0.012), wm, Vector3(x, 0.33, sz * 0.39))
		for k in 9:
			var z := -0.36 + k * 0.09
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.06, 0.62, 0.085), 0.012), wm, Vector3(sx * 0.57, 0.33, z))
		for y in [0.15, 0.52]:
			for sz in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(1.22, 0.035, 0.012), 0.004), MK.mat(Color("#3A3532"), "metal"), Vector3(0, y, sz * 0.425), Vector3.ZERO, Vector3.ONE, false)
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.012, 0.035, 0.86), 0.004), MK.mat(Color("#3A3532"), "metal"), Vector3(sx * 0.605, y, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, MK.rounded_box(Vector3(1.06, 0.03, 0.7), 0.05), MK.mat(Color("#BFE3EE"), "gloss"), Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, MK.rounded_box(Vector3(0.5, 0.025, 0.3), 0.01), wm, Vector3(0.3, 0.655, -0.2), Vector3(0, 10, 0))
		MK.add(n, MK.cyl_mesh(0.07, 0.07, 0.12, 14), wm, Vector3(-0.85, 0.06, 0.2))
		Furn.shade(n, 1.3, 0.95)
		return n
	else:
		MK.add(n, MK.rounded_box(Vector3(1.58, 0.5, 0.76), 0.3, 5), white, Vector3(0, 0.36, 0))
		MK.add(n, MK.rounded_box(Vector3(1.36, 0.04, 0.56), 0.24, 4), MK.mat(Color("#BFE3EE"), "gloss"), Vector3(0, 0.585, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, MK.torus_mesh(0.26, 0.31, 28, 6), white, Vector3(0, 0.6, 0), Vector3.ZERO, Vector3(2.5, 0.6, 1.25))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				MK.add(n, MK.sphere_mesh(0.045), MK.mat(metal, "metal"), Vector3(sx * 0.6, 0.08, sz * 0.24), Vector3.ZERO, Vector3(1, 1.6, 1))
		# robinet sur pied
		MK.add(n, MK.cyl_mesh(0.02, 0.025, 0.9, 10), MK.mat(metal, "metal"), Vector3(0.92, 0.45, 0))
		MK.add(n, MK.strand([Vector3(0.92, 0.9, 0), Vector3(0.9, 1.0, 0), Vector3(0.78, 0.98, 0), Vector3(0.74, 0.9, 0)], 0.014, 0.012, 1.0, 8, 6), MK.mat(metal, "metal"))
	# mousse et serviette
	for k in 6:
		MK.add(n, MK.sphere_mesh(0.06), MK.mat(Color("#FFFFFF"), "soft"), Vector3(-0.35 + k * 0.13, 0.61, -0.08 + (k % 2) * 0.14), Vector3.ZERO, Vector3(1, 0.6, 1))
	MK.add(n, MK.rounded_box(Vector3(0.3, 0.32, 0.04), 0.02), Furn.fab(Color("#7FA88F")), Vector3(-0.3, 0.45, 0.4))
	Furn.shade(n, 1.7, 0.85)
	return n


static func toilet(parent: Node3D, name: String, pos: Vector3, yaw: float) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var w := MK.mat(Color("#F7F4EE"), "gloss")
	MK.add(n, MK.cyl_mesh(0.13, 0.11, 0.3, 18), w, Vector3(0, 0.15, 0.05), Vector3.ZERO, Vector3(1, 1, 1.25))
	MK.add(n, MK.cyl_mesh(0.18, 0.15, 0.12, 20), w, Vector3(0, 0.36, 0.08), Vector3.ZERO, Vector3(1, 1, 1.3))
	MK.add(n, MK.torus_mesh(0.11, 0.18, 22, 6), w, Vector3(0, 0.43, 0.08), Vector3.ZERO, Vector3(1, 0.5, 1.3))
	MK.add(n, MK.cyl_mesh(0.17, 0.17, 0.03, 20), w, Vector3(0, 0.455, 0.08), Vector3.ZERO, Vector3(1, 1, 1.28))
	MK.add(n, MK.rounded_box(Vector3(0.4, 0.38, 0.17), 0.05), w, Vector3(0, 0.6, -0.2))
	MK.add(n, MK.rounded_box(Vector3(0.42, 0.04, 0.19), 0.02), w, Vector3(0, 0.8, -0.2))
	MK.add(n, MK.cyl_mesh(0.03, 0.03, 0.012, 12), MK.mat(CHROME, "metal"), Vector3(0, 0.825, -0.2))
	Furn.shade(n, 0.45, 0.7, 0.35)
	return n


## Meuble-vasque avec miroir rond, appliques, flacons et plante.
static func vanity(parent: Node3D, name: String, pos: Vector3, yaw: float, w: float, wd: Color, metal: Color, mirror := true) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(w, 0.5, 0.46), 0.02), Furn.wood(wd), Vector3(0, 0.55, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(w / 2.0 - 0.03, 0.42, 0.02), 0.01), Furn.wood(wd.lightened(0.06)), Vector3(sx * w / 4.0, 0.55, 0.235))
		MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.04, 8), MK.mat(metal, "metal"), Vector3(sx * 0.05, 0.62, 0.255), Vector3(90, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(w + 0.02, 0.04, 0.48), 0.012), MK.mat(Color("#ECE7DF"), "gloss"), Vector3(0, 0.82, 0))
	# vasque à poser + robinet
	MK.add(n, MK.cyl_mesh(0.18, 0.13, 0.12, 22), MK.mat(Color("#F7F4EE"), "gloss"), Vector3(0, 0.9, 0.04))
	MK.add(n, MK.cyl_mesh(0.15, 0.15, 0.01, 18), MK.mat(Color("#C7D9DE"), "gloss"), Vector3(0, 0.955, 0.04), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.strand([Vector3(0, 0.84, -0.18), Vector3(0, 1.1, -0.17), Vector3(0, 1.12, -0.06)], 0.012, 0.011, 1.0, 8, 6), MK.mat(metal, "metal"))
	for k in 3:
		MK.add(n, MK.cyl_mesh(0.025, 0.025, 0.12 + k * 0.02, 10), MK.mat([Color("#C9A45C"), Color("#F2EEE6"), Color("#7FA88F")][k], "gloss"), Vector3(w / 2.0 - 0.1 - k * 0.07, 0.9 + k * 0.01, -0.12))
	MK.add(n, MK.cyl_mesh(0.035, 0.03, 0.07, 10), MK.mat(Color("#D98A62"), "gloss"), Vector3(-w / 2.0 + 0.1, 0.875, -0.1))
	for j in 4:
		MK.add(n, MK.sphere_mesh(0.03), MK.mat(LEAF.lightened(0.07 * j), "toon"), Vector3(-w / 2.0 + 0.1 + cos(j * 1.6) * 0.025, 0.93 + j * 0.012, -0.1 + sin(j * 1.6) * 0.025), Vector3.ZERO, Vector3(1, 0.7, 1))
	if mirror:
		MK.add(n, MK.torus_mesh(0.27, 0.3, 32, 6), MK.mat(metal, "metal"), Vector3(0, 1.48, -0.21), Vector3(90, 0, 0))
		MK.add(n, MK.cyl_mesh(0.275, 0.275, 0.01, 32), MK.mat(Color("#C9DCE4"), "gloss"), Vector3(0, 1.48, -0.215), Vector3(90, 0, 0))
		for sx in [-1, 1]:
			MK.add(n, MK.cyl_mesh(0.035, 0.045, 0.14, 12), Furn.glow(Color("#FFE2B0"), 1.6), Vector3(sx * (0.42 if w >= 0.8 else 0.36), 1.52, -0.18))
			MK.add(n, MK.rounded_box(Vector3(0.03, 0.06, 0.05), 0.01), MK.mat(metal, "metal"), Vector3(sx * (0.42 if w >= 0.8 else 0.36), 1.43, -0.2))
	Furn.shade(n, w + 0.05, 0.5, 0.35)
	return n


## Porte-serviettes mural avec deux serviettes.
static func towels(parent: Node3D, pos: Vector3, yaw: float, a: Color, b: Color, metal: Color) -> void:
	var n := MK.node(parent, "Towels", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.6, 8), MK.mat(metal, "metal"), Vector3(0, 0, 0.06), Vector3(0, 0, 90))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.02, 0.03, 0.06), 0.006), MK.mat(metal, "metal"), Vector3(sx * 0.29, 0, 0.03))
	MK.add(n, MK.rounded_box(Vector3(0.26, 0.5, 0.04), 0.02), Furn.fab(a), Vector3(-0.13, -0.22, 0.07))
	MK.add(n, MK.rounded_box(Vector3(0.24, 0.42, 0.04), 0.02), Furn.fab(b), Vector3(0.14, -0.18, 0.07))
	MK.add(n, MK.rounded_box(Vector3(0.24, 0.03, 0.045), 0.01), Furn.fab(b.darkened(0.15)), Vector3(0.14, -0.33, 0.072))


## Armoire à deux portes.
static func wardrobe(parent: Node3D, name: String, pos: Vector3, yaw: float, w: float, c: Color, metal: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(w, 1.95, 0.58), 0.02), Furn.wood(c), Vector3(0, 1.03, 0))
	Furn._legs(n, w - 0.06, 0.5, 0.06, c.darkened(0.2), 0.02, 0.04)
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(w / 2.0 - 0.03, 1.85, 0.02), 0.01), Furn.wood(c.lightened(0.05)), Vector3(sx * w / 4.0, 1.03, 0.29))
		MK.add(n, MK.rounded_box(Vector3(w / 2.0 - 0.18, 0.7, 0.01), 0.01), Furn.wood(c.darkened(0.04)), Vector3(sx * w / 4.0, 1.45, 0.303))
		MK.add(n, MK.rounded_box(Vector3(w / 2.0 - 0.18, 0.7, 0.01), 0.01), Furn.wood(c.darkened(0.04)), Vector3(sx * w / 4.0, 0.6, 0.303))
		MK.add(n, MK.rounded_box(Vector3(0.016, 0.2, 0.02), 0.006), MK.mat(metal, "metal"), Vector3(sx * 0.05, 1.05, 0.31))
	MK.add(n, MK.rounded_box(Vector3(0.36, 0.2, 0.3), 0.02), Furn.fab(Color("#D9C9AE")), Vector3(-w * 0.2, 2.12, 0))
	Furn.shade(n, w + 0.05, 0.62)
	return n


# =================================================================== cinéma
## Mur d'écran avec rideaux de velours et appliques (dos au mur).
static func screen_wall(room: Node3D, name: String, pos: Vector3, yaw: float, w: float, curtain: Color) -> Node3D:
	var n := Furn.root(room, name, pos, yaw)
	var sw := w - 0.9
	var sh := sw * 0.5
	MK.add(n, MK.rounded_box(Vector3(w, 2.2, 0.06), 0.02), Furn.velvet(Color("#2A2228")), Vector3(0, 1.15, 0.0))
	MK.add(n, MK.rounded_box(Vector3(sw + 0.1, sh + 0.1, 0.05), 0.01), MK.mat(INK), Vector3(0, 1.25, 0.04))
	var q := QuadMesh.new()
	q.size = Vector2(sw, sh)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Furn.art_tex("sunset")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MK.add(n, q, m, Vector3(0, 1.25, 0.07), Vector3.ZERO, Vector3.ONE, false)
	var cm := Furn.velvet(curtain)
	for sx in [-1, 1]:
		for f in 5:
			var fx: float = sx * (sw / 2.0 + 0.06 + f * 0.07)
			MK.add(n, MK.strand([Vector3(fx, 2.25, 0.12), Vector3(fx + sx * 0.02, 1.2, 0.14 + 0.03 * sin(f * 1.7)), Vector3(fx + sx * 0.04, 0.05, 0.12)], 0.05, 0.055, 1.0, 10, 7), cm)
	MK.add(n, MK.rounded_box(Vector3(w, 0.18, 0.12), 0.03), cm, Vector3(0, 2.25, 0.12))
	for sx in [-1, 1]:
		Furn.sconce(n, Vector3(sx * (w / 2.0 - 0.12), 1.5, 0.03), 0.0)
	Furn.shade(n, w, 0.3, 0.3)
	return n


## Rangées de fauteuils de cinéma inclinables (la 2e rangée sur une estrade).
static func cinema_seats(parent: Node3D, name: String, pos: Vector3, yaw: float, rows: int, per: int, c: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var vm := Furn.velvet(c)
	var vm2 := Furn.velvet(c.darkened(0.15))
	for r in rows:
		var z := r * 1.05
		var y0 := r * 0.22
		if r > 0:
			MK.add(n, MK.rounded_box(Vector3(per * 0.78 + 0.3, 0.22, 1.0), 0.02), Furn.velvet(Color("#3A2E2C")), Vector3(0, 0.11 + (r - 1) * 0.22, z))
			MK.add(n, MK.rounded_box(Vector3(per * 0.78 + 0.2, 0.012, 0.02), 0.004, 1), Furn.glow(Color("#FFC870"), 2.4), Vector3(0, y0 - 0.02, z - 0.505), Vector3.ZERO, Vector3.ONE, false)
		for k in per:
			var x := -(per - 1) * 0.39 + k * 0.78
			# fauteuil tourné vers l'écran (-Z) ; les rangées s'éloignent vers +Z
			var s := MK.node(n, "Seat", Vector3(x, y0, z))
			MK.add(s, MK.rounded_box(Vector3(0.62, 0.32, 0.78), 0.08), vm2, Vector3(0, 0.2, 0))
			MK.add(s, MK.rounded_box(Vector3(0.5, 0.14, 0.6), 0.06, 4), vm, Vector3(0, 0.42, -0.06))
			MK.add(s, MK.rounded_box(Vector3(0.58, 0.68, 0.22), 0.1, 4), vm, Vector3(0, 0.68, 0.3), Vector3(12, 0, 0))
			MK.add(s, MK.rounded_box(Vector3(0.44, 0.16, 0.12), 0.06), vm2, Vector3(0, 0.98, 0.34), Vector3(12, 0, 0))
			for sx in [-1, 1]:
				MK.add(s, MK.rounded_box(Vector3(0.1, 0.24, 0.72), 0.05), vm2, Vector3(sx * 0.31, 0.5, 0))
			MK.add(s, MK.cyl_mesh(0.04, 0.04, 0.03, 10), MK.mat(INK, "metal"), Vector3(0.31, 0.63, -0.22))
	Furn.shade(n, per * 0.78 + 0.3, rows * 1.05 + 0.2, 0.4)
	return n


# =================================================================== musique, jeu
static func piano(parent: Node3D, name: String, pos: Vector3, yaw: float) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.04, 0.8, 0.04), 0.01), MK.mat(INK, "metal"), Vector3(sx * 0.2, 0.36, 0), Vector3(0, 0, sx * 32.0))
		MK.add(n, MK.rounded_box(Vector3(0.04, 0.8, 0.04), 0.01), MK.mat(INK, "metal"), Vector3(sx * 0.2, 0.36, 0), Vector3(0, 0, -sx * 32.0))
	MK.add(n, MK.rounded_box(Vector3(1.3, 0.1, 0.34), 0.02), MK.mat(Color("#1E1B1A"), "gloss"), Vector3(0, 0.78, 0))
	MK.add(n, MK.rounded_box(Vector3(1.18, 0.02, 0.15), 0.005), MK.mat(Color("#F7F4EE"), "gloss"), Vector3(0, 0.84, 0.07))
	for k in 24:
		if k % 7 in [2, 6]:
			continue
		MK.add(n, MK.rounded_box(Vector3(0.022, 0.02, 0.09), 0.004), MK.mat(INK), Vector3(-0.56 + k * 0.048, 0.855, 0.04), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(0.3, 0.2, 0.01), 0.01), Furn.soft(Color("#F2EEE6")), Vector3(0.0, 0.97, -0.1), Vector3(-15, 0, 0))
	var b := MK.node(n, "Bench", Vector3(0, 0, 0.6))
	MK.add(b, MK.rounded_box(Vector3(0.6, 0.08, 0.32), 0.03), Furn.leather(INK.lightened(0.05)), Vector3(0, 0.48, 0))
	Furn._legs(b, 0.56, 0.28, 0.45, INK, 0.018, 0.03, false)
	Furn.shade(n, 1.35, 1.1, 0.4)
	return n


static func guitar(parent: Node3D, name: String, pos: Vector3, yaw: float, c: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	for k in 3:
		var a := TAU * k / 3.0
		MK.add(n, MK.cyl_mesh(0.008, 0.008, 0.32, 5), MK.mat(INK, "metal"), Vector3(cos(a) * 0.1, 0.15, sin(a) * 0.1 - 0.05), Vector3(sin(a) * 18.0, 0, -cos(a) * 18.0))
	var g := MK.node(n, "Body", Vector3(0, 0.05, 0))
	g.rotation_degrees.x = -12
	MK.add(g, MK.sphere_mesh(0.2, 1), Furn.wood(c), Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1, 1, 0.3))
	MK.add(g, MK.sphere_mesh(0.16, 1), Furn.wood(c), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1, 1, 0.3))
	MK.add(g, MK.cyl_mesh(0.055, 0.055, 0.01, 16), MK.mat(Color("#2A1E16")), Vector3(0, 0.42, 0.055), Vector3(90, 0, 0))
	MK.add(g, MK.rounded_box(Vector3(0.05, 0.55, 0.03), 0.01), Furn.wood(Color("#5A3A26")), Vector3(0, 0.88, 0.02))
	MK.add(g, MK.rounded_box(Vector3(0.08, 0.14, 0.03), 0.015), Furn.wood(Color("#3A2A1E")), Vector3(0, 1.2, 0.01))
	Furn.shade(n, 0.4, 0.4, 0.35)
	return n


static func beanbag(parent: Node3D, name: String, pos: Vector3, c: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, 0.0)
	MK.add(n, MK.fluff(0.36, 0.05, 6, 3.0, 9), Furn.fab(c), Vector3(0, 0.26, 0), Vector3.ZERO, Vector3(1, 0.72, 1))
	MK.add(n, MK.sphere_mesh(0.2), Furn.fab(c.darkened(0.08)), Vector3(0, 0.42, -0.14), Vector3.ZERO, Vector3(1.4, 0.8, 0.8))
	Furn.shade(n, 0.8, 0.8)
	return n


# =================================================================== extérieur
## Bain de soleil (dossier relevé, coussin).
static func lounger(parent: Node3D, name: String, pos: Vector3, yaw: float, cushion: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	var fm := Furn.wood(Color("#C9A26A"))
	MK.add(n, MK.rounded_box(Vector3(0.62, 0.06, 1.5), 0.02), fm, Vector3(0, 0.3, 0.15))
	Furn._legs(n, 0.58, 1.4, 0.28, Color("#A9824A"), 0.018, 0.05, false)
	MK.add(n, MK.rounded_box(Vector3(0.56, 0.08, 1.4), 0.04), Furn.fab(cushion), Vector3(0, 0.37, 0.15))
	MK.add(n, MK.rounded_box(Vector3(0.56, 0.08, 0.62), 0.04), Furn.fab(cushion), Vector3(0, 0.58, -0.55), Vector3(-48, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.62, 0.06, 0.62), 0.02), fm, Vector3(0, 0.54, -0.6), Vector3(-48, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.34, 0.1, 0.18), 0.05), Furn.fab(Color("#F2EEE6")), Vector3(0, 0.74, -0.68), Vector3(-48, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.02, 0.36), 0.01), Furn.fab(cushion.lightened(0.3)), Vector3(0.04, 0.42, 0.45), Vector3(0, 8, 0))
	Furn.shade(n, 0.75, 1.75, 0.4)
	return n


static var _stripe := {}
## Parasol à rayures (texture rayée sur le cône).
static func parasol(parent: Node3D, name: String, pos: Vector3, a: Color, b: Color, r := 0.95) -> Node3D:
	var n := Furn.root(parent, name, pos, 0.0)
	var key := a.to_html() + b.to_html()
	if not _stripe.has(key):
		var img := Image.create(64, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 64:
				img.set_pixel(x, y, a if (x / 8) % 2 == 0 else b)
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_stripe[key] = m
	MK.add(n, MK.cyl_mesh(0.2, 0.22, 0.08, 16), MK.mat(Color("#EDE6DA"), "gloss"), Vector3(0, 0.04, 0))
	MK.add(n, MK.cyl_mesh(0.022, 0.022, 2.2, 8), Furn.wood(Color("#C9A26A")), Vector3(0, 1.1, 0))
	MK.add(n, MK.cyl_mesh(0.02, r, 0.42, 16), _stripe[key], Vector3(0, 2.1, 0))
	MK.add(n, MK.cyl_mesh(r, r, 0.08, 16), _stripe[key], Vector3(0, 1.86, 0))
	MK.add(n, MK.sphere_mesh(0.04), Furn.wood(Color("#C9A26A")), Vector3(0, 2.33, 0))
	return n


## Table de bistrot ronde + deux chaises (« paris » : cannées ; « rattan »).
static func bistro_set(parent: Node3D, name: String, pos: Vector3, yaw: float, kind: String) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	MK.add(n, MK.cyl_mesh(0.34, 0.34, 0.03, 24), MK.mat(Color("#F2EEE6"), "gloss") if kind == "paris" else Furn.wood(Color("#C9A26A")), Vector3(0, 0.72, 0))
	MK.add(n, MK.cyl_mesh(0.025, 0.03, 0.7, 8), MK.mat(INK, "metal"), Vector3(0, 0.36, 0))
	MK.add(n, MK.cyl_mesh(0.2, 0.22, 0.02, 16), MK.mat(INK, "metal"), Vector3(0, 0.01, 0))
	MK.add(n, MK.cyl_mesh(0.035, 0.03, 0.07, 10), MK.mat(Color("#F7F4EE"), "gloss"), Vector3(0.08, 0.77, 0.06))
	MK.add(n, MK.cyl_mesh(0.035, 0.03, 0.07, 10), MK.mat(Color("#F7F4EE"), "gloss"), Vector3(-0.1, 0.77, -0.04))
	chair(n, Vector3(-0.5, 0, 0.2), 110.0, "bistro" if kind == "paris" else "rattan", Color("#C9A26A"), Color("#F2EEE6"))
	chair(n, Vector3(0.5, 0, 0.2), -110.0, "bistro" if kind == "paris" else "rattan", Color("#C9A26A"), Color("#F2EEE6"))
	Furn.shade(n, 1.5, 0.9, 0.35)
	return n


## Jardinière avec fleurs.
static func planter(parent: Node3D, pos: Vector3, yaw: float, w: float, flower: Color, pot := Color("#C8603A")) -> void:
	var n := MK.node(parent, "Planter", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(w, 0.3, 0.32), 0.03), MK.mat(pot, "matte"), Vector3(0, 0.15, 0))
	MK.add(n, MK.rounded_box(Vector3(w - 0.04, 0.02, 0.28), 0.01), MK.mat(Color("#4A3224")), Vector3(0, 0.3, 0))
	var k := 0
	var x := -w / 2.0 + 0.08
	while x < w / 2.0 - 0.05:
		MK.add(n, MK.sphere_mesh(0.09), MK.mat(LEAF.lightened(0.06 * (k % 2)), "toon"), Vector3(x, 0.36, sin(k * 1.7) * 0.06), Vector3.ZERO, Vector3(1, 0.8, 1))
		MK.add(n, MK.sphere_mesh(0.045), MK.mat(flower.lightened(0.1 * (k % 3)), "toon"), Vector3(x + 0.03, 0.45, sin(k * 1.7) * 0.06 + 0.03))
		MK.add(n, MK.sphere_mesh(0.04), MK.mat(flower, "toon"), Vector3(x - 0.04, 0.43, sin(k * 2.3) * 0.08))
		x += 0.14
		k += 1


## Garde-corps : "glass" (verre + main courante) ou "iron" (fer forgé à volutes).
static func railing(parent: Node3D, p0: Vector3, p1: Vector3, kind: String) -> void:
	var d := p1 - p0
	var L := d.length()
	if L < 0.1:
		return
	var dir := d / L
	var yaw := rad_to_deg(atan2(-dir.z, dir.x))
	var n := MK.node(parent, "Railing", (p0 + p1) / 2.0)
	n.rotation_degrees.y = yaw
	if kind == "iron":
		var im := MK.mat(INK, "metal")
		MK.add(n, MK.rounded_box(Vector3(L, 0.04, 0.05), 0.012), im, Vector3(0, 0.95, 0))
		MK.add(n, MK.rounded_box(Vector3(L, 0.03, 0.04), 0.01), im, Vector3(0, 0.08, 0))
		var nb := int(L / 0.12)
		for k in nb + 1:
			MK.add(n, MK.cyl_mesh(0.01, 0.01, 0.86, 5), im, Vector3(-L / 2.0 + k * L / maxf(1, nb), 0.51, 0))
		for k in int(L / 0.36):
			MK.add(n, MK.torus_mesh(0.06, 0.075, 14, 4), im, Vector3(-L / 2.0 + 0.18 + k * 0.36, 0.72, 0), Vector3(90, 0, 0))
	else:
		MK.add(n, MK.rounded_box(Vector3(L, 0.92, 0.025), 0.006, 1), MK.mat(Color(0.8, 0.92, 0.97), "glass"), Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, MK.rounded_box(Vector3(L + 0.02, 0.04, 0.06), 0.015), MK.mat(CHROME, "metal"), Vector3(0, 0.98, 0))
		var np := int(L / 1.2) + 1
		for k in np + 1:
			MK.add(n, MK.rounded_box(Vector3(0.04, 0.98, 0.05), 0.01), MK.mat(CHROME, "metal"), Vector3(-L / 2.0 + k * L / maxf(1, np), 0.49, 0))


## Piscine creusée : margelle, eau stylisée, marches, échelle, bouée.
static func pool(parent: Node3D, name: String, c: Vector3, size: Vector2, ring: Color) -> Node3D:
	var n := Furn.root(parent, name, c, 0.0)
	var coping := MK.mat(Color("#EFE8DC"), "soft")
	var pw := size.x
	var pd := size.y
	MK.add(n, MK.rounded_box(Vector3(pw + 0.4, 0.14, 0.2), 0.03), coping, Vector3(0, 0.07, -pd / 2.0 - 0.1))
	MK.add(n, MK.rounded_box(Vector3(pw + 0.4, 0.14, 0.2), 0.03), coping, Vector3(0, 0.07, pd / 2.0 + 0.1))
	MK.add(n, MK.rounded_box(Vector3(0.2, 0.14, pd), 0.03), coping, Vector3(-pw / 2.0 - 0.1, 0.07, 0))
	MK.add(n, MK.rounded_box(Vector3(0.2, 0.14, pd), 0.03), coping, Vector3(pw / 2.0 + 0.1, 0.07, 0))
	MK.add(n, MK.rounded_box(Vector3(pw, 0.04, pd), 0.01), Tex.tri_mat(Tex.tile_tex("square", Color("#7FD0E6"), Color("#5FB8D2")), 2.0, "gloss"), Vector3(0, 0.0, 0))
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/pool_water.gdshader")
	var wp := PlaneMesh.new()
	wp.size = Vector2(pw, pd)
	MK.add(n, wp, wm, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, false)
	# marches immergées
	for k in 3:
		MK.add(n, MK.rounded_box(Vector3(0.9 - k * 0.0, 0.03, 0.32), 0.01), MK.mat(Color("#BDE8F2"), "gloss"), Vector3(-pw / 2.0 + 0.5, 0.075 - k * 0.025, -pd / 2.0 + 0.16 + k * 0.3), Vector3.ZERO, Vector3.ONE, false)
	# échelle chromée
	for sx in [-1, 1]:
		MK.add(n, MK.strand([Vector3(pw / 2.0 - 0.6 + sx * 0.2, 0.05, pd / 2.0 - 0.1), Vector3(pw / 2.0 - 0.6 + sx * 0.2, 0.5, pd / 2.0 - 0.05), Vector3(pw / 2.0 - 0.6 + sx * 0.2, 0.55, pd / 2.0 + 0.12), Vector3(pw / 2.0 - 0.6 + sx * 0.2, 0.2, pd / 2.0 + 0.2)], 0.018, 0.018, 1.0, 10, 6), MK.mat(CHROME, "metal"))
	# bouée
	MK.add(n, MK.torus_mesh(0.12, 0.22, 24, 10), Furn.soft(ring), Vector3(pw * 0.15, 0.13, pd * 0.1), Vector3(0, 0, 0), Vector3(1, 0.7, 1))
	for k in 4:
		MK.add(n, MK.rounded_box(Vector3(0.1, 0.09, 0.07), 0.03), Furn.soft(Color("#F7F4EE")), Vector3(pw * 0.15 + cos(k * PI / 2.0) * 0.17, 0.14, pd * 0.1 + sin(k * PI / 2.0) * 0.17), Vector3(0, -k * 90.0, 0))
	return n


## Palmier extérieur (tronc annelé + palmes).
static func palm(parent: Node3D, pos: Vector3, h := 2.4) -> void:
	var n := MK.node(parent, "Palm", pos)
	var tm := Furn.wood(Color("#8A6A4A"))
	var segs := int(h / 0.25)
	for k in segs:
		MK.add(n, MK.cyl_mesh(0.07 - k * 0.002, 0.085 - k * 0.002, 0.26, 8), tm, Vector3(k * 0.012, 0.13 + k * 0.25, 0), Vector3(0, 0, -1.5 * k))
	var top := Vector3(segs * 0.012, segs * 0.25, 0)
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		MK.add(n, MK.strand([top, top + d * 0.4 + Vector3(0, 0.22, 0), top + d * 0.95 - Vector3(0, 0.15, 0)], 0.09, 0.02, 0.25, 10, 6), MK.mat(Color("#4FA45A").lerp(Color("#7CC86A"), 0.3 * (k % 2)), "toon"))
	MK.add(n, MK.sphere_mesh(0.1), MK.mat(Color("#6E4A32"), "toon"), top + Vector3(0, -0.05, 0))


## Massif de fleurs tropicales (hibiscus, bougainvillier).
static func bush(parent: Node3D, pos: Vector3, flower: Color, s := 1.0) -> void:
	var n := MK.node(parent, "Bush", pos)
	for k in 5:
		var a := k * 1.3
		MK.add(n, MK.sphere_mesh(0.22 * s), MK.mat(LEAF.lightened(0.05 * (k % 2)), "toon"), Vector3(cos(a) * 0.15 * s, 0.2 * s + (k % 2) * 0.08 * s, sin(a) * 0.15 * s), Vector3.ZERO, Vector3(1, 0.85, 1))
	for k in 9:
		var a2 := k * 2.1
		MK.add(n, MK.sphere_mesh(0.06 * s), MK.mat(flower.lightened(0.1 * (k % 3)), "toon"), Vector3(cos(a2) * 0.25 * s, 0.32 * s + (k % 3) * 0.06 * s, sin(a2) * 0.25 * s))


# =================================================================== objets culturels
## Table basse coréenne avec coussins de sol et service à thé.
static func low_table(parent: Node3D, name: String, pos: Vector3, yaw: float, wd: Color, c1: Color, c2: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(1.0, 0.06, 0.66), 0.03), Furn.wood(wd), Vector3(0, 0.33, 0))
	Furn._legs(n, 0.9, 0.56, 0.3, wd.darkened(0.15), 0.03, 0.05, false)
	for k in 4:
		var p := [Vector3(-0.3, 0, -0.6), Vector3(0.3, 0, -0.6), Vector3(-0.3, 0, 0.6), Vector3(0.3, 0, 0.6)][k] as Vector3
		MK.add(n, MK.rounded_box(Vector3(0.5, 0.1, 0.5), 0.05, 4), Furn.fab(c1 if k % 2 == 0 else c2), p + Vector3(0, 0.05, 0))
	MK.add(n, MK.sphere_mesh(0.08, 1), MK.mat(Color("#F2EEE6"), "gloss"), Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
	MK.add(n, MK.strand([Vector3(0.07, 0.43, 0), Vector3(0.13, 0.46, 0), Vector3(0.15, 0.5, 0)], 0.012, 0.008, 1.0, 6, 5), MK.mat(Color("#F2EEE6"), "gloss"))
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		MK.add(n, MK.cyl_mesh(0.05, 0.035, 0.05, 12), MK.mat(Color("#E9DFCF"), "gloss"), Vector3(cos(a) * 0.3, 0.385, sin(a) * 0.18))
		MK.add(n, MK.cyl_mesh(0.042, 0.042, 0.01, 12), MK.mat([Color("#C8603A"), Color("#8DBA4A"), Color("#F2C230"), Color("#E8452E")][k], "toon"), Vector3(cos(a) * 0.3, 0.405, sin(a) * 0.18))
	Furn.vase(n, Vector3(-0.32, 0.36, 0.0), Color("#F7F4EE"), 0.8)
	Furn.shade(n, 1.2, 1.6, 0.35)
	return n


## Meuble à chaussures + chaussons (entrée coréenne / japonaise).
static func shoe_rack(parent: Node3D, name: String, pos: Vector3, yaw: float, wd: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(0.8, 0.8, 0.34), 0.02), Furn.wood(wd), Vector3(0, 0.4, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.37, 0.72, 0.02), 0.01), Furn.wood(wd.lightened(0.06)), Vector3(sx * 0.19, 0.42, 0.17))
	MK.add(n, MK.cyl_mesh(0.05, 0.06, 0.18, 12), MK.mat(Color("#E9DFCF"), "gloss"), Vector3(-0.22, 0.89, 0))
	MK.add(n, MK.sphere_mesh(0.04), Furn.glow(Color("#FFD9A0"), 1.6), Vector3(0.2, 0.86, 0), Vector3.ZERO, Vector3(1, 1.4, 1))
	MK.add(n, MK.rounded_box(Vector3(0.12, 0.2, 0.12), 0.02), MK.mat(Color("#C49A66"), "soft"), Vector3(0.2, 0.9, 0))
	for k in 2:
		for sx in [-1, 1]:
			MK.add(n, MK.rounded_box(Vector3(0.1, 0.04, 0.26), 0.02), Furn.soft([Color("#E8DCC6"), Color("#7FA0B8")][k]), Vector3(-0.15 + k * 0.32 + sx * 0.06, 0.02, 0.4))
	Furn.shade(n, 0.85, 0.4, 0.4)
	return n


## Panneau coulissant à croisillons (shoji / changhoji).
static func shoji(parent: Node3D, pos: Vector3, yaw: float, w: float, h: float, wd: Color) -> void:
	var n := MK.node(parent, "Shoji", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(w, h, 0.02), 0.004, 1), MK.mat(Color("#F7EFDF"), "soft"), Vector3(0, h / 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
	var fm := Furn.wood(wd)
	MK.add(n, MK.rounded_box(Vector3(w, 0.05, 0.05), 0.01), fm, Vector3(0, h, 0))
	MK.add(n, MK.rounded_box(Vector3(w, 0.05, 0.05), 0.01), fm, Vector3(0, 0.03, 0))
	for k in int(w / 0.22) + 1:
		MK.add(n, MK.rounded_box(Vector3(0.02, h, 0.035), 0.004), fm, Vector3(-w / 2.0 + k * w / int(w / 0.22), h / 2.0, 0))
	for k in int(h / 0.3):
		MK.add(n, MK.rounded_box(Vector3(w, 0.02, 0.035), 0.004), fm, Vector3(0, 0.3 + k * 0.3, 0))


## Jardin zen : gravier ratissé, pierres, bonsaï.
static func zen(parent: Node3D, c: Vector3, size: Vector2) -> void:
	var n := MK.node(parent, "Zen", c)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, Color("#E6DED0").darkened(0.08 if (y % 6) < 2 else 0.0))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 1.5
	MK.add(n, MK.rounded_box(Vector3(size.x, 0.06, size.y), 0.02), m, Vector3(0, 0.03, 0))
	MK.add(n, MK.rounded_box(Vector3(size.x + 0.1, 0.08, 0.06), 0.02), Furn.wood(Color("#6E4A32")), Vector3(0, 0.04, size.y / 2.0))
	MK.add(n, MK.rounded_box(Vector3(size.x + 0.1, 0.08, 0.06), 0.02), Furn.wood(Color("#6E4A32")), Vector3(0, 0.04, -size.y / 2.0))
	for k in 3:
		MK.add(n, MK.sphere_mesh(0.14 - k * 0.03, 1), MK.mat(Color("#8E8A84"), "soft"), Vector3(-size.x * 0.25 + k * 0.3, 0.08, -0.1 + k * 0.15), Vector3(0, k * 40.0, 0), Vector3(1.3, 0.7, 1))
	var b := MK.node(n, "Bonsai", Vector3(size.x * 0.28, 0.06, 0))
	MK.add(b, MK.rounded_box(Vector3(0.3, 0.1, 0.2), 0.02), MK.mat(Color("#3A3532"), "gloss"), Vector3(0, 0.05, 0))
	MK.add(b, MK.strand([Vector3(0, 0.1, 0), Vector3(0.05, 0.25, 0), Vector3(-0.04, 0.38, 0)], 0.025, 0.012, 1.0, 8, 5), Furn.wood(Color("#6E4A32")))
	for k in 4:
		MK.add(b, MK.sphere_mesh(0.08), MK.mat(Color("#4E7A4E").lightened(0.06 * k), "toon"), Vector3(-0.08 + k * 0.06, 0.4 + (k % 2) * 0.05, 0.0), Vector3.ZERO, Vector3(1.3, 0.6, 1))


# =================================================================== éléments muraux et éclairage
## Miroir rond à poser sur un mur (face +Z).
static func round_mirror(parent: Node3D, pos: Vector3, yaw: float, metal: Color, r := 0.28, sconces := true) -> Node3D:
	var n := MK.node(parent, "Mirror", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.torus_mesh(r - 0.01, r + 0.02, 32, 6), MK.mat(metal, "metal"), Vector3(0, 0, 0.03), Vector3(90, 0, 0))
	MK.add(n, MK.cyl_mesh(r, r, 0.01, 32), MK.mat(Color("#C9DCE4"), "gloss"), Vector3(0, 0, 0.022), Vector3(90, 0, 0), Vector3.ONE, false)
	MK.add(n, MK.cyl_mesh(r * 0.6, r * 0.2, 0.004, 24), MK.mat(Color(1, 1, 1, 0.25), "alpha"), Vector3(-r * 0.25, r * 0.25, 0.03), Vector3(90, 0, 30), Vector3.ONE, false)
	if sconces:
		for sx in [-1, 1]:
			MK.add(n, MK.cyl_mesh(0.035, 0.045, 0.14, 12), Furn.glow(Color("#FFE2B0"), 1.6), Vector3(sx * (r + 0.14), 0.04, 0.07))
			MK.add(n, MK.rounded_box(Vector3(0.03, 0.06, 0.06), 0.01), MK.mat(metal, "metal"), Vector3(sx * (r + 0.14), -0.05, 0.03))
	return n


## Suspension (laiton, verre ou rotin) accrochée au plafond à la hauteur h.
static func pendant(parent: Node3D, pos: Vector3, h: float, kind: String, metal := BRASS) -> void:
	var n := MK.node(parent, "Pendant", pos)
	var drop := clampf(h - 1.0, 1.75, 2.2)       # hauteur de l'abat-jour : au-dessus des têtes
	MK.add(n, MK.cyl_mesh(0.006, 0.006, h - drop, 5), MK.mat(INK), Vector3(0, drop + (h - drop) / 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
	match kind:
		"glass":
			MK.add(n, MK.sphere_mesh(0.13), MK.mat(Color(1.0, 0.93, 0.8, 0.55), "alpha"), Vector3(0, drop - 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(n, MK.sphere_mesh(0.05), Furn.glow(Color("#FFD9A0"), 2.6), Vector3(0, drop - 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(n, MK.cyl_mesh(0.03, 0.03, 0.05, 10), MK.mat(metal, "metal"), Vector3(0, drop + 0.09, 0))
		"rattan":
			MK.add(n, MK.sphere_mesh(0.22, 1), Furn.wood(Color("#C9A26A")), Vector3(0, drop - 0.1, 0), Vector3.ZERO, Vector3(1, 0.7, 1), false)
			MK.add(n, MK.sphere_mesh(0.06), Furn.glow(Color("#FFD9A0"), 2.2), Vector3(0, drop - 0.16, 0), Vector3.ZERO, Vector3.ONE, false)
		_:
			MK.add(n, MK.cyl_mesh(0.04, 0.19, 0.17, 20), MK.mat(metal, "metal"), Vector3(0, drop - 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(n, MK.cyl_mesh(0.17, 0.17, 0.005, 18), Furn.glow(Color("#FFE2B0"), 2.4), Vector3(0, drop - 0.14, 0), Vector3.ZERO, Vector3.ONE, false)


## Panneaux acoustiques muraux (face +Z), grille cols × rows.
static func acoustic(parent: Node3D, pos: Vector3, yaw: float, cols: int, rows: int, a: Color, b: Color) -> Node3D:
	var n := MK.node(parent, "Acoustic", pos)
	n.rotation_degrees.y = yaw
	for i in cols:
		for j in rows:
			var c := a if (i + j) % 2 == 0 else b
			MK.add(n, MK.rounded_box(Vector3(0.42, 0.42, 0.05), 0.03, 2), Furn.fab(c), Vector3((i - (cols - 1) / 2.0) * 0.46, (j - (rows - 1) / 2.0) * 0.46, 0.025))
			for k in 3:
				MK.add(n, MK.rounded_box(Vector3(0.36, 0.05, 0.02), 0.01), Furn.fab(c.darkened(0.12)), Vector3((i - (cols - 1) / 2.0) * 0.46, (j - (rows - 1) / 2.0) * 0.46 - 0.12 + k * 0.12, 0.055), Vector3.ZERO, Vector3.ONE, false)
	return n


## Ruban LED (couleur contrôlée) le long d'un mur.
static func led(parent: Node3D, p0: Vector3, p1: Vector3, c: Color) -> void:
	var d := p1 - p0
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	MK.add(parent, MK.rounded_box(Vector3(d.length(), 0.018, 0.018), 0.006, 1), Furn.glow(c, 2.2), (p0 + p1) / 2.0, Vector3(0, yaw, 0), Vector3.ONE, false)


# =================================================================== studios de créateur
## Poste de jeu complet (bureau en L, deux écrans, chaise gamer, LED localisées), face +Z.
static func gaming_setup(room: Node3D, name: String, pos: Vector3, yaw: float, rgb: Color, rgb2: Color) -> Node3D:
	var n := Furn.root(room, name, pos, yaw)
	var top := MK.mat(Color("#25222A"), "gloss")
	MK.add(n, MK.rounded_box(Vector3(1.7, 0.05, 0.75), 0.02), top, Vector3(0, 0.74, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.06, 0.72, 0.6), 0.015), MK.mat(INK, "metal"), Vector3(sx * 0.8, 0.36, 0))
	MK.add(n, MK.rounded_box(Vector3(1.6, 0.012, 0.02), 0.004), Furn.glow(rgb, 2.4), Vector3(0, 0.7, 0.36), Vector3.ZERO, Vector3.ONE, false)
	# écrans
	for k in 2:
		var sx := -0.38 + k * 0.76
		var m := MK.node(n, "Screen", Vector3(sx, 0.77, -0.18))
		m.rotation_degrees.y = 12 * (1 - 2 * k)
		MK.add(m, MK.rounded_box(Vector3(0.22, 0.02, 0.16), 0.008), MK.mat(INK), Vector3(0, 0.01, 0))
		MK.add(m, MK.rounded_box(Vector3(0.04, 0.2, 0.04), 0.01), MK.mat(INK), Vector3(0, 0.11, -0.02))
		MK.add(m, MK.rounded_box(Vector3(0.7, 0.4, 0.04), 0.015), MK.mat(Color("#141218"), "gloss"), Vector3(0, 0.42, 0))
		if room.has_method("_screen"):
			room.call("_screen", m, Vector2(0.66, 0.36), Vector3(0, 0.42, 0.022), "game" if k == 0 else "chat")
	# clavier lumineux, souris, casque sur support
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.025, 0.16), 0.01), MK.mat(INK, "gloss"), Vector3(0, 0.775, 0.12))
	MK.add(n, MK.rounded_box(Vector3(0.46, 0.006, 0.12), 0.003), Furn.glow(rgb2, 1.6), Vector3(0, 0.79, 0.12), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(0.4, 0.005, 0.3), 0.004), MK.mat(Color("#2E2A36")), Vector3(0.45, 0.766, 0.12))
	MK.add(n, MK.sphere_mesh(0.03), MK.mat(INK, "gloss"), Vector3(0.45, 0.785, 0.12), Vector3.ZERO, Vector3(1, 0.6, 1.5))
	MK.add(n, MK.cyl_mesh(0.012, 0.05, 0.28, 8), MK.mat(INK, "metal"), Vector3(-0.7, 0.91, 0.0))
	MK.add(n, MK.torus_mesh(0.07, 0.09, 16, 6), MK.mat(INK, "gloss"), Vector3(-0.7, 1.1, 0.0), Vector3(0, 0, 90))
	# tour PC vitrée avec ventilateurs RGB
	var t := MK.node(n, "Tower", Vector3(0.62, 0, 0.0))
	MK.add(t, MK.rounded_box(Vector3(0.24, 0.5, 0.48), 0.02), MK.mat(INK, "gloss"), Vector3(0, 0.25, 0))
	MK.add(t, MK.rounded_box(Vector3(0.01, 0.44, 0.42), 0.005), MK.mat(Color(0.6, 0.7, 0.9, 0.3), "alpha"), Vector3(-0.121, 0.25, 0), Vector3.ZERO, Vector3.ONE, false)
	for k in 3:
		MK.add(t, MK.torus_mesh(0.045, 0.06, 18, 4), Furn.glow(rgb.lerp(rgb2, k / 2.0), 2.0), Vector3(-0.115, 0.12 + k * 0.13, 0.12), Vector3(0, 0, 90), Vector3.ONE, false)
	# chaise gamer face au bureau
	var c := MK.node(n, "Chair", Vector3(0, 0, 0.75))
	c.rotation_degrees.y = 180
	MK.add(c, MK.cyl_mesh(0.3, 0.3, 0.03, 5), MK.mat(INK, "metal"), Vector3(0, 0.06, 0))
	MK.add(c, MK.cyl_mesh(0.03, 0.03, 0.36, 8), MK.mat(INK, "metal"), Vector3(0, 0.24, 0))
	MK.add(c, MK.rounded_box(Vector3(0.52, 0.1, 0.5), 0.05, 4), Furn.leather(Color("#2A2630")), Vector3(0, 0.46, 0))
	MK.add(c, MK.rounded_box(Vector3(0.5, 0.82, 0.12), 0.07, 4), Furn.leather(Color("#2A2630")), Vector3(0, 0.92, 0.24), Vector3(8, 0, 0))
	for sx in [-1, 1]:
		MK.add(c, MK.rounded_box(Vector3(0.08, 0.7, 0.13), 0.04), Furn.leather(rgb.darkened(0.35)), Vector3(sx * 0.2, 0.92, 0.25), Vector3(8, 0, 0))
		MK.add(c, MK.rounded_box(Vector3(0.06, 0.04, 0.32), 0.015), MK.mat(INK), Vector3(sx * 0.27, 0.65, 0.02))
	MK.add(c, MK.rounded_box(Vector3(0.24, 0.1, 0.08), 0.04), Furn.leather(rgb.darkened(0.2)), Vector3(0, 1.22, 0.29), Vector3(8, 0, 0))
	Furn.shade(n, 1.8, 1.6, 0.4)
	return n


## Table de podcast ronde : deux micros sur bras, casques, fauteuils, voyant ON AIR.
static func podcast_set(parent: Node3D, name: String, pos: Vector3, yaw: float, c: Color) -> Node3D:
	var n := Furn.root(parent, name, pos, yaw)
	MK.add(n, MK.cyl_mesh(0.5, 0.5, 0.05, 28), Furn.wood(Color("#6E4A32")), Vector3(0, 0.74, 0))
	MK.add(n, MK.cyl_mesh(0.06, 0.12, 0.72, 12), MK.mat(INK, "metal"), Vector3(0, 0.36, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.cyl_mesh(0.035, 0.05, 0.04, 10), MK.mat(INK, "metal"), Vector3(sx * 0.22, 0.785, -0.1))
		MK.add(n, MK.strand([Vector3(sx * 0.22, 0.8, -0.1), Vector3(sx * 0.24, 1.05, -0.05), Vector3(sx * 0.3, 1.0, 0.08)], 0.012, 0.012, 1.0, 8, 5), MK.mat(INK, "metal"))
		MK.add(n, MK.capsule_mesh(0.035, 0.13), MK.mat(Color("#2A2630"), "gloss"), Vector3(sx * 0.3, 0.98, 0.1), Vector3(70, 0, 0))
		MK.add(n, MK.torus_mesh(0.05, 0.065, 14, 5), MK.mat(INK, "gloss"), Vector3(sx * 0.12, 0.79, 0.15), Vector3(90, 0, 0), Vector3(1, 1, 0.5))
		var ch := MK.node(n, "Seat", Vector3(sx * 0.95, 0, 0))
		ch.rotation_degrees.y = -90 * sx
		MK.add(ch, MK.rounded_box(Vector3(0.6, 0.38, 0.55), 0.14, 4), Furn.fab(c), Vector3(0, 0.22, 0))
		MK.add(ch, MK.rounded_box(Vector3(0.6, 0.5, 0.16), 0.08, 4), Furn.fab(c.darkened(0.06)), Vector3(0, 0.55, -0.24))
	MK.add(n, MK.rounded_box(Vector3(0.24, 0.08, 0.04), 0.02), Furn.glow(Color("#FF4D5E"), 2.2), Vector3(0, 0.82, -0.32), Vector3.ZERO, Vector3.ONE, false)
	Furn.shade(n, 2.4, 1.1, 0.4)
	return n


## Poste de montage : grand bureau, trois écrans, table de mixage, enceintes de monitoring.
static func edit_desk(room: Node3D, name: String, pos: Vector3, yaw: float, wd: Color) -> Node3D:
	var n := Furn.root(room, name, pos, yaw)
	MK.add(n, MK.rounded_box(Vector3(2.0, 0.06, 0.8), 0.02), Furn.wood(wd), Vector3(0, 0.74, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.5, 0.7, 0.74), 0.02), Furn.wood(wd.darkened(0.1)), Vector3(sx * 0.72, 0.36, 0))
		MK.add(n, MK.rounded_box(Vector3(0.14, 0.24, 0.16), 0.02), MK.mat(INK, "gloss"), Vector3(sx * 0.88, 0.89, -0.2))
		MK.add(n, MK.cyl_mesh(0.045, 0.045, 0.01, 14), MK.mat(Color("#4A4650")), Vector3(sx * 0.88, 0.86, -0.12), Vector3(90, 0, 0))
	for k in 3:
		var m := MK.node(n, "Screen", Vector3(-0.56 + k * 0.56, 0.77, -0.22))
		m.rotation_degrees.y = (1 - k) * 14
		MK.add(m, MK.rounded_box(Vector3(0.04, 0.22, 0.04), 0.01), MK.mat(INK), Vector3(0, 0.11, 0))
		MK.add(m, MK.rounded_box(Vector3(0.54, 0.32, 0.03), 0.012), MK.mat(Color("#141218"), "gloss"), Vector3(0, 0.4, 0))
		if room.has_method("_screen"):
			room.call("_screen", m, Vector2(0.5, 0.28), Vector3(0, 0.4, 0.017), "edit")
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.04, 0.22), 0.01), MK.mat(Color("#3A3640"), "gloss"), Vector3(0, 0.79, 0.15))
	for k in 8:
		MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.02, 8), MK.mat(BRASS, "metal"), Vector3(-0.2 + k * 0.057, 0.82, 0.12))
	var c := MK.node(n, "Chair", Vector3(0, 0, 0.7))
	c.rotation_degrees.y = 180
	MK.add(c, MK.cyl_mesh(0.28, 0.28, 0.03, 5), MK.mat(INK, "metal"), Vector3(0, 0.06, 0))
	MK.add(c, MK.cyl_mesh(0.03, 0.03, 0.36, 8), MK.mat(INK, "metal"), Vector3(0, 0.24, 0))
	MK.add(c, MK.rounded_box(Vector3(0.5, 0.09, 0.48), 0.04, 4), Furn.fab(Color("#3A3640")), Vector3(0, 0.46, 0))
	MK.add(c, MK.rounded_box(Vector3(0.46, 0.6, 0.08), 0.05, 4), MK.mat(Color("#2A2630")), Vector3(0, 0.84, 0.22), Vector3(8, 0, 0))
	Furn.shade(n, 2.1, 1.6, 0.4)
	return n


## Boîte à lumière (softbox) sur pied.
static func softbox(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n := MK.node(parent, "Softbox", pos)
	n.rotation_degrees.y = yaw
	for k in 3:
		var a := TAU * k / 3.0
		MK.add(n, MK.cyl_mesh(0.01, 0.01, 0.9, 6), MK.mat(INK, "metal"), Vector3(cos(a) * 0.16, 0.42, sin(a) * 0.16), Vector3(sin(a) * 20.0, 0, -cos(a) * 20.0))
	MK.add(n, MK.cyl_mesh(0.014, 0.014, 0.9, 6), MK.mat(INK, "metal"), Vector3(0, 1.2, 0))
	MK.add(n, MK.cyl_mesh(0.32, 0.12, 0.3, 4), MK.mat(INK), Vector3(0, 1.62, -0.05), Vector3(90, 45, 0))
	MK.add(n, MK.rounded_box(Vector3(0.44, 0.44, 0.01), 0.01), Furn.glow(Color("#FFF3E0"), 1.6), Vector3(0, 1.62, 0.1), Vector3.ZERO, Vector3.ONE, false)


## Ampli de guitare.
static func amp(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n := MK.node(parent, "Amp", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.42, 0.26), 0.03), MK.mat(INK), Vector3(0, 0.21, 0))
	MK.add(n, MK.rounded_box(Vector3(0.44, 0.28, 0.01), 0.01), Furn.fab(Color("#4A4238")), Vector3(0, 0.18, 0.131))
	MK.add(n, MK.rounded_box(Vector3(0.44, 0.06, 0.01), 0.01), MK.mat(BRASS, "metal"), Vector3(0, 0.37, 0.131))


## Socle de galerie avec trophée doré sous spot.
static func trophy_plinth(parent: Node3D, pos: Vector3, c: Color, h := 1.0) -> void:
	var n := MK.node(parent, "Plinth", pos)
	MK.add(n, MK.rounded_box(Vector3(0.42, h, 0.42), 0.02), MK.mat(Color("#F2EEE6"), "gloss"), Vector3(0, h / 2.0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.36, 0.3, 0.36), 0.01), MK.mat(Color(0.9, 0.95, 1.0, 0.25), "alpha"), Vector3(0, h + 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.cyl_mesh(0.05, 0.07, 0.04, 14), MK.mat(INK, "gloss"), Vector3(0, h + 0.02, 0))
	MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.08, 8), MK.mat(c, "metal"), Vector3(0, h + 0.08, 0))
	MK.add(n, MK.cyl_mesh(0.07, 0.03, 0.1, 16), MK.mat(c, "metal"), Vector3(0, h + 0.17, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.torus_mesh(0.02, 0.03, 10, 4), MK.mat(c, "metal"), Vector3(sx * 0.075, h + 0.18, 0), Vector3(90, 0, 0))
	MK.add(n, MK.cyl_mesh(0.06, 0.06, 0.004, 16), Furn.glow(Color("#FFE2B0"), 1.4), Vector3(0, h + 0.302, 0), Vector3.ZERO, Vector3.ONE, false)


## Haie taillée.
static func hedge(parent: Node3D, pos: Vector3, yaw: float, w: float) -> void:
	var n := MK.node(parent, "Hedge", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(w, 0.7, 0.45), 0.15, 3), MK.mat(Color("#4E8A4A"), "toon"), Vector3(0, 0.38, 0))
	MK.add(n, MK.rounded_box(Vector3(w + 0.04, 0.06, 0.48), 0.02), MK.mat(Color("#8E7A62")), Vector3(0, 0.03, 0))
