class_name TrophyModel
extends RefCounted
## Modèles 3D des trophées : une silhouette unique par palier (bois, bronze,
## argent, or, diamant, rubis, néon, cosmique, légende). Le modèle regarde +Z,
## pied à y = 0, environ 0,13 × 0,30 m (échelle 1).

const DARK := Color("#2B2440")
const CREAM := Color("#FFF5E5")
const GOLD := Color("#FFD45C")


static func build(parent: Node3D, tier: String, c: Color, name := "Trophy") -> Node3D:
	var t := MK.node(parent, name)
	match tier:
		"wood": _wood(t, c)
		"bronze": _medal(t, c)
		"silver": _cup(t, c, "metal", false)
		"gold": _cup(t, c, "metal", true)
		"diamond": _gem(t, c, false)
		"ruby": _gem(t, c, true)
		"neon": _neon(t, c)
		"cosmic": _planet(t, c)
		"legend": _crown(t, c)
		_: _cup(t, c, "metal", false)
	return t


## Socle en deux étages avec un liseré (couleur du palier).
static func _base(t: Node3D, top: Color, trim: Color, w := 0.13) -> void:
	MK.add(t, MK.rounded_box(Vector3(w, 0.045, w), 0.012), MK.mat(top, "gloss"), Vector3(0, 0.0225, 0))
	MK.add(t, MK.rounded_box(Vector3(w * 0.78, 0.03, w * 0.78), 0.01), MK.mat(top.lightened(0.08), "gloss"), Vector3(0, 0.06, 0))
	MK.add(t, MK.rounded_box(Vector3(w * 0.62, 0.016, 0.004), 0.003), MK.mat(trim, "metal"), Vector3(0, 0.024, w / 2.0 + 0.001), Vector3.ZERO, Vector3.ONE, false)


## Étoile plate à 5 branches (dans le plan XY, face à +Z).
static func _star(t: Node3D, r: float, col: Color, pos: Vector3, kind := "metal", energy := 1.0) -> void:
	var s := MK.node(t, "Star", pos)
	MK.add(s, MK.cyl_mesh(r * 0.42, r * 0.42, r * 0.28, 10), MK.mat(col, kind, energy), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(sin(a), cos(a), 0)
		MK.add(s, MK.cyl_mesh(0.0, r * 0.3, r * 0.62, 4), MK.mat(col, kind, energy), d * r * 0.52, Vector3(0, 0, -rad_to_deg(a)), Vector3(1, 1, 0.45), false)


static func _wood(t: Node3D, c: Color) -> void:
	_base(t, c.darkened(0.35), c.lightened(0.2), 0.12)
	# plaque arrondie en bois clair + étoile crème gravée
	MK.add(t, MK.rounded_box(Vector3(0.11, 0.16, 0.026), 0.02), MK.mat(c, "matte"), Vector3(0, 0.155, 0))
	MK.add(t, MK.rounded_box(Vector3(0.09, 0.14, 0.008), 0.016), MK.mat(c.darkened(0.15), "matte"), Vector3(0, 0.155, 0.012), Vector3.ZERO, Vector3.ONE, false)
	_star(t, 0.032, CREAM, Vector3(0, 0.165, 0.019), "matte")


static func _medal(t: Node3D, c: Color) -> void:
	_base(t, DARK, c)
	# potence et médaille suspendue à un ruban
	MK.add(t, MK.cyl_mesh(0.006, 0.006, 0.2, 8), MK.mat(DARK.lightened(0.2), "metal"), Vector3(-0.045, 0.17, 0))
	MK.add(t, MK.cyl_mesh(0.006, 0.006, 0.2, 8), MK.mat(DARK.lightened(0.2), "metal"), Vector3(0.045, 0.17, 0))
	MK.add(t, MK.cyl_mesh(0.006, 0.006, 0.1, 8), MK.mat(DARK.lightened(0.2), "metal"), Vector3(0, 0.27, 0), Vector3(0, 0, 90))
	for sx in [-1, 1]:
		MK.add(t, MK.rounded_box(Vector3(0.024, 0.08, 0.006), 0.003), MK.mat(Color("#5B8BD9") if sx < 0 else Color("#E8E3F0")), Vector3(sx * 0.012, 0.23, 0), Vector3(0, 0, sx * 12))
	MK.add(t, MK.cyl_mesh(0.045, 0.045, 0.014, 28), MK.mat(c, "metal"), Vector3(0, 0.155, 0), Vector3(90, 0, 0))
	MK.add(t, MK.torus_mesh(0.038, 0.046, 28, 6), MK.mat(c.lightened(0.25), "metal"), Vector3(0, 0.155, 0.006), Vector3(90, 0, 0), Vector3.ONE, false)
	_star(t, 0.022, c.lightened(0.35), Vector3(0, 0.155, 0.011))


static func _cup(t: Node3D, c: Color, kind: String, grand: bool) -> void:
	_base(t, DARK, c)
	var y0 := 0.075
	if grand:
		MK.add(t, MK.cyl_mesh(0.032, 0.04, 0.03, 18), MK.mat(c, kind), Vector3(0, y0 + 0.015, 0))
		y0 += 0.03
	MK.add(t, MK.cyl_mesh(0.012, 0.024, 0.06, 14), MK.mat(c, kind), Vector3(0, y0 + 0.03, 0))
	MK.add(t, MK.sphere_mesh(0.018), MK.mat(c.lightened(0.15), kind), Vector3(0, y0 + 0.065, 0))
	var cw := 0.07 if grand else 0.062
	var ch := 0.1 if grand else 0.085
	MK.add(t, MK.cyl_mesh(cw, 0.022, ch, 24), MK.mat(c, kind), Vector3(0, y0 + 0.075 + ch / 2.0, 0))
	MK.add(t, MK.torus_mesh(cw - 0.006, cw + 0.004, 28, 6), MK.mat(c.lightened(0.2), kind), Vector3(0, y0 + 0.075 + ch, 0), Vector3.ZERO, Vector3.ONE, false)
	for sx in [-1, 1]:
		MK.add(t, MK.torus_mesh(0.02, 0.03, 16, 6), MK.mat(c, kind), Vector3(sx * (cw + 0.012), y0 + 0.075 + ch * 0.6, 0), Vector3(90, 0, 0))
	if grand:
		# couvercle bombé + étoile posée dessus
		MK.add(t, MK.sphere_mesh(cw - 0.004, 2), MK.mat(c, kind), Vector3(0, y0 + 0.075 + ch, 0), Vector3.ZERO, Vector3(1, 0.32, 1))
		MK.add(t, MK.cyl_mesh(0.006, 0.01, 0.024, 8), MK.mat(c, kind), Vector3(0, y0 + 0.075 + ch + 0.028, 0))
		_star(t, 0.028, c.lightened(0.3), Vector3(0, y0 + 0.075 + ch + 0.062, 0))
	else:
		_star(t, 0.016, c.lightened(0.3), Vector3(0, y0 + 0.075 + ch * 0.5, cw * 0.62))


static func _gem(t: Node3D, c: Color, ruby: bool) -> void:
	var metal := GOLD if ruby else Color("#D9DDE8")
	_base(t, DARK, metal)
	# griffes et pierre taillée (couronne + pavillon à facettes)
	MK.add(t, MK.cyl_mesh(0.014, 0.03, 0.06, 8), MK.mat(metal, "metal"), Vector3(0, 0.105, 0))
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		MK.add(t, MK.cyl_mesh(0.004, 0.005, 0.05, 6), MK.mat(metal, "metal"), Vector3(cos(a) * 0.04, 0.155, sin(a) * 0.04), Vector3(sin(a) * 25, 0, -cos(a) * 25), Vector3.ONE, false)
	var segs := 8 if not ruby else 6
	var gc := c.lightened(0.1)
	MK.add(t, MK.cyl_mesh(0.0, 0.065, 0.075, segs), MK.mat(gc, "gloss", 1.3), Vector3(0, 0.175, 0), Vector3(180, 0, 0))
	MK.add(t, MK.cyl_mesh(0.042, 0.065, 0.03, segs), MK.mat(gc.lightened(0.25), "gloss", 1.3), Vector3(0, 0.227, 0))
	MK.add(t, MK.cyl_mesh(0.042, 0.042, 0.004, segs), MK.mat(Color(1, 1, 1, 0.9), "glow", 0.8), Vector3(0, 0.243, 0), Vector3.ZERO, Vector3.ONE, false)
	# éclats
	for k in 3:
		var a := TAU * k / 3.0
		MK.add(t, MK.sphere_mesh(0.006), MK.mat(Color.WHITE, "glow", 2.0), Vector3(cos(a) * 0.08, 0.23 + 0.02 * k, sin(a) * 0.05 + 0.03), Vector3.ZERO, Vector3.ONE, false)


static func _neon(t: Node3D, c: Color) -> void:
	_base(t, Color("#1B1730"), c)
	# anneau néon + éclair lumineux au centre
	MK.add(t, MK.rounded_box(Vector3(0.02, 0.05, 0.02), 0.006), MK.mat(DARK.lightened(0.15), "gloss"), Vector3(0, 0.1, 0))
	MK.add(t, MK.torus_mesh(0.072, 0.086, 36, 8), MK.mat(c, "glow", 2.4), Vector3(0, 0.2, 0), Vector3(90, 0, 0), Vector3.ONE, false)
	MK.add(t, MK.cyl_mesh(0.072, 0.072, 0.008, 36), MK.mat(Color("#1B1730"), "gloss"), Vector3(0, 0.2, -0.004), Vector3(90, 0, 0))
	var bolt := Color("#7FE7FF")
	MK.add(t, MK.rounded_box(Vector3(0.022, 0.07, 0.01), 0.004), MK.mat(bolt, "glow", 2.2), Vector3(0.008, 0.225, 0.006), Vector3(0, 0, -22), Vector3.ONE, false)
	MK.add(t, MK.rounded_box(Vector3(0.04, 0.016, 0.01), 0.004), MK.mat(bolt, "glow", 2.2), Vector3(0.0, 0.198, 0.006), Vector3(0, 0, -10), Vector3.ONE, false)
	MK.add(t, MK.rounded_box(Vector3(0.022, 0.07, 0.01), 0.004), MK.mat(bolt, "glow", 2.2), Vector3(-0.008, 0.17, 0.006), Vector3(0, 0, -22), Vector3.ONE, false)


static func _planet(t: Node3D, c: Color) -> void:
	_base(t, Color("#1E2642"), c.lightened(0.3))
	MK.add(t, MK.cyl_mesh(0.01, 0.018, 0.08, 10), MK.mat(Color("#D9DDE8"), "metal"), Vector3(0, 0.11, 0))
	MK.add(t, MK.sphere_mesh(0.06, 2), MK.mat(c, "gloss", 1.0), Vector3(0, 0.2, 0))
	MK.add(t, MK.sphere_mesh(0.061, 2), MK.mat(Color(c.lightened(0.4), 0.5), "glow", 0.6), Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(1, 0.25, 1), false)
	MK.add(t, MK.torus_mesh(0.075, 0.098, 40, 6), MK.mat(Color("#FFD9A8"), "gloss"), Vector3(0, 0.2, 0), Vector3(18, 0, -14), Vector3(1, 0.35, 1), false)
	MK.add(t, MK.sphere_mesh(0.014), MK.mat(Color("#BFC6D8"), "matte"), Vector3(0.09, 0.27, 0.03), Vector3.ZERO, Vector3.ONE, false)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		MK.add(t, MK.sphere_mesh(0.005), MK.mat(Color.WHITE, "glow", 2.0), Vector3(cos(a) * 0.1, 0.12 + 0.05 * k, sin(a) * 0.06), Vector3.ZERO, Vector3.ONE, false)


static func _crown(t: Node3D, c: Color) -> void:
	_base(t, Color("#5B2A3E"), GOLD)
	# coussin de velours + couronne dorée sertie
	MK.add(t, MK.rounded_box(Vector3(0.12, 0.04, 0.12), 0.018), MK.mat(Color("#A8324E"), "soft"), Vector3(0, 0.095, 0))
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		MK.add(t, MK.sphere_mesh(0.008), MK.mat(GOLD, "metal"), Vector3(cos(a) * 0.058, 0.08, sin(a) * 0.058), Vector3.ZERO, Vector3.ONE, false)
	var y := 0.115
	MK.add(t, MK.cyl_mesh(0.05, 0.048, 0.04, 28), MK.mat(GOLD, "metal"), Vector3(0, y + 0.02, 0))
	MK.add(t, MK.torus_mesh(0.046, 0.054, 28, 6), MK.mat(GOLD.lightened(0.15), "metal"), Vector3(0, y + 0.002, 0), Vector3.ZERO, Vector3.ONE, false)
	for k in 6:
		var a := TAU * k / 6.0
		var p := Vector3(cos(a) * 0.046, y + 0.058, sin(a) * 0.046)
		MK.add(t, MK.cyl_mesh(0.0, 0.016, 0.045, 6), MK.mat(GOLD, "metal"), p, Vector3.ZERO, Vector3.ONE, false)
		MK.add(t, MK.sphere_mesh(0.007), MK.mat(CREAM, "gloss"), p + Vector3(0, 0.026, 0), Vector3.ZERO, Vector3.ONE, false)
		var gem: Color = [Color("#FF5A6E"), Color("#65DDE7"), Color("#60D85B")][k % 3]
		MK.add(t, MK.sphere_mesh(0.008), MK.mat(gem, "gloss", 1.2), Vector3(cos(a) * 0.051, y + 0.02, sin(a) * 0.051), Vector3.ZERO, Vector3.ONE, false)
	MK.add(t, MK.sphere_mesh(0.03, 1), MK.mat(Color("#A8324E"), "soft"), Vector3(0, y + 0.03, 0), Vector3.ZERO, Vector3(1, 0.9, 1))
	_star(t, 0.018, GOLD, Vector3(0, y + 0.085, 0))
