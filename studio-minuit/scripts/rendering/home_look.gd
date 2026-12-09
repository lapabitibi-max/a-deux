class_name HomeLook
extends RefCounted
## Direction artistique par logement (d'après les images de référence V4) :
## palette, matériaux de sol et de murs, lambris, moulures, guirlandes.
## Les couleurs préférées du joueur restent réservées aux néons et au gaming.
##
## Clés : wall, wall2 (chapeaux/socle), wains (lambris bas, "" = aucun),
## floor_kind ("wood" | "herringbone" | "marble" | "tile"), floor, wood,
## bed (couette), a (textile principal), b (textile d'accent), rug (jute),
## sofa, kitchen (façades), metal (poignées/robinets), brick ("" | "left" | "back" | "both"),
## mould (moulures murales), lights ("fairy" | "sconce").

const BASE := {
	"wall": "#F2E4D0", "wall2": "#C9A98C", "wains": "#E8D3B8", "floor_kind": "wood", "floor": "#C98A5B",
	"wood": "#B7794A", "bed": "#8FA77A", "a": "#8FA77A", "b": "#D9774E", "rug": "#E3CDAE",
	"sofa": "#C8B39A", "kitchen": "#8FA77A", "metal": "#2E2A2A", "brick": "", "mould": false, "lights": "fairy",
}

const LOOKS := {
	# Nova Bay : petite chambre côtière, sauge et terracotta
	"small_room": {},
	# Chambly : bois naturel, cuisine olive, fauteuil terracotta
	"cozy_room": {"floor": "#C27A48", "bed": "#EFE6D6", "a": "#C8603A", "b": "#D9774E", "sofa": "#C8603A",
		"kitchen": "#6F7D4A", "wains": "#EAD7BC"},
	# Montréal : mur de briques, canapé bleu pétrole, parquet chaleureux
	"modern_apartment": {"wall": "#EFE2CF", "floor": "#B8763F", "bed": "#3F6E7A", "a": "#3F6E7A",
		"b": "#E3A64A", "sofa": "#2F5F6B", "kitchen": "#EFE6D6", "brick": "back", "rug": "#E8D8BE"},
	# Toronto : loft industriel, briques, chevrons, cuisine verte, cuir cognac
	"creative_loft": {"wall": "#EFE3D2", "floor_kind": "herringbone", "floor": "#A86A3C", "wood": "#8A5A36",
		"bed": "#6E7F4E", "a": "#6E7F4E", "b": "#C8603A", "sofa": "#B0632F", "kitchen": "#3F5E46",
		"brick": "both", "wains": "", "metal": "#1E1E1E"},
	# Paris : haussmannien, moulures, chevrons, canapé bleu, laiton
	"paris_apartment": {"wall": "#F3EADC", "wall2": "#D8C8B2", "wains": "#EFE4D3", "floor_kind": "herringbone",
		"floor": "#B98552", "bed": "#7E8FA6", "a": "#5B7290", "b": "#C9A45C", "sofa": "#5B7290",
		"kitchen": "#9BAA86", "metal": "#C9A45C", "mould": true, "rug": "#9E3B2E"},
	# Séoul : bois clair, panneaux de bois, sauge et crème
	"seoul_studio": {"wall": "#F2E8DA", "wains": "#D9B98C", "floor": "#D6B486", "wood": "#C49A66",
		"bed": "#9DAE8E", "a": "#9DAE8E", "b": "#2F6F6B", "sofa": "#EFE6D8", "kitchen": "#CDA978", "rug": "#2F6F6B"},
	# New York : parquet foncé à chevrons, cuisine vert forêt, velours vert, doré
	"luxury_condo": {"wall": "#EDE2D2", "wains": "#6B4A32", "floor_kind": "herringbone", "floor": "#6E4128",
		"wood": "#5E3A24", "bed": "#7A8A5A", "a": "#2F5A43", "b": "#C9A45C", "sofa": "#2F5A43",
		"kitchen": "#2F4A38", "metal": "#C9A45C", "brick": "left", "lights": "sconce", "rug": "#D9C9AE"},
	# Sydney : bois clair, crème, rotin, sauge
	"sydney_house": {"wall": "#F5EBDD", "wains": "", "floor": "#DDBB8C", "wood": "#C9A06A", "bed": "#A9BCA0",
		"a": "#A9BCA0", "b": "#D88A6A", "sofa": "#F3EEE6", "kitchen": "#A7B79A", "rug": "#E9DCC6"},
	# Miami : crème, corail et sauge, sol clair
	"pool_villa": {"wall": "#F7E7D8", "wains": "", "floor_kind": "tile", "floor": "#EADBC6", "wood": "#C9A06A",
		"bed": "#F2E6D6", "a": "#F08A74", "b": "#A8C3A0", "sofa": "#F2E6D6", "kitchen": "#A8C3A0", "rug": "#E9DCC6"},
	# Londres : moulures, lambris foncé, Chesterfield vert, cuir, laiton
	"manor": {"wall": "#EBDDC6", "wall2": "#5E3A24", "wains": "#4E3322", "floor_kind": "herringbone",
		"floor": "#5E3A24", "wood": "#4E3322", "bed": "#7A8A5A", "a": "#2E4F3A", "b": "#8C1E2A",
		"sofa": "#2E4F3A", "kitchen": "#2F4A3A", "metal": "#C9A45C", "mould": true, "lights": "sconce", "rug": "#8C2E26"},
	# Dubaï : marbre clair, sable et or
	"penthouse": {"wall": "#F4EEE6", "wall2": "#D8CBB8", "wains": "", "floor_kind": "marble", "floor": "#F1ECE4",
		"wood": "#8A6A4A", "bed": "#D8C3A0", "a": "#D8C3A0", "b": "#C9A45C", "sofa": "#EEE4D4",
		"kitchen": "#F3EFE8", "metal": "#C9A45C", "lights": "sconce", "rug": "#E6D9C4"},
	# Tokyo : bois naturel, panneaux clairs, gris doux
	"future_villa": {"wall": "#F0E6D6", "wains": "#D2B48A", "floor": "#D2B48A", "wood": "#B08A5E", "bed": "#9DAE8E",
		"a": "#B8B2A6", "b": "#3E6E8A", "sofa": "#B8B2A6", "kitchen": "#CDA978", "rug": "#D9CDB6"},
	# Los Angeles : villa claire, sable, noyer, terracotta
	"celebrity_estate": {"wall": "#F4ECE0", "wains": "", "floor": "#D9B98C", "wood": "#7A5234", "bed": "#EFE6D6",
		"a": "#E6D6BE", "b": "#D2693C", "sofa": "#E6D6BE", "kitchen": "#7A5234", "metal": "#C9A45C",
		"lights": "sconce", "floor_kind": "marble", "rug": "#E3D3BA"},
	"creator_house": {"floor": "#C08A58", "bed": "#8FA77A", "sofa": "#C8B39A"},
}


static func get_look(home: String) -> Dictionary:
	var l := BASE.duplicate()
	var over: Dictionary = LOOKS.get(home, {})
	for k in over:
		l[k] = over[k]
	return l


static func col(l: Dictionary, k: String) -> Color:
	return Color(str(l.get(k, BASE.get(k, "#FFFFFF"))))


## Lambris bas (panneaux + cimaise) et corniche en haut d'un mur.
## along_x : mur du fond (z = fixe) ; sinon mur de gauche (x = fixe).
static func dress_wall(parent: Node3D, l: Dictionary, start: float, length: float, fixed: float, along_x: bool, h: float, skip: Array = [], skip_mould: Variant = null) -> void:
	var sm: Array = skip if skip_mould == null else skip_mould
	var crown := col(l, "wall").darkened(0.06)
	var wood_trim := col(l, "wall2")
	var dep := 0.035
	# corniche (moulure haute) continue
	_bar(parent, along_x, start + length / 2.0, fixed, length, h - 0.05, 0.1, dep + 0.02, crown)
	if str(l.get("wains", "")) == "":
		return
	var wc := col(l, "wains")
	var ph := 0.92
	var x := start
	var panel := 0.62
	while x < start + length - 0.05:
		var w := minf(panel, start + length - x)
		var mid := x + w / 2.0
		var blocked := false
		for s in skip:
			if mid > float(s[0]) and mid < float(s[1]):
				blocked = true
		if not blocked:
			_bar(parent, along_x, mid, fixed, w - 0.04, ph / 2.0 + 0.06, ph - 0.12, dep * 0.6, wc)
			# cadre en relief du panneau
			_bar(parent, along_x, mid, fixed, w - 0.14, ph / 2.0 + 0.06, ph - 0.3, dep, wc.lightened(0.06))
		x += w
	# cimaise (rail) continue, sauf devant les obstacles
	_bar(parent, along_x, start + length / 2.0, fixed, length, ph + 0.04, 0.05, dep + 0.015, wood_trim.lightened(0.1))
	if bool(l.get("mould", false)):
		# grands cadres moulurés au-dessus de la cimaise (Paris, Londres)
		x = start + 0.4
		while x + 1.0 < start + length:
			var mid2 := x + 0.5
			var blocked2 := false
			for s in sm:
				if mid2 > float(s[0]) - 0.6 and mid2 < float(s[1]) + 0.6:
					blocked2 = true
			if not blocked2:
				for e in [[0.0, 0.55, 0.8, 0.025], [0.0, -0.55, 0.8, 0.025]]:
					_bar(parent, along_x, mid2 + float(e[0]), fixed, float(e[2]), 1.65 + float(e[1]), float(e[3]), dep, crown.lightened(0.04))
				for sx in [-0.4, 0.4]:
					_bar(parent, along_x, mid2 + sx, fixed, 0.025, 1.65, 1.1, dep, crown.lightened(0.04))
			x += 1.4


static func _bar(parent: Node3D, along_x: bool, a: float, fixed: float, length: float, y: float, hgt: float, dep: float, c: Color) -> void:
	var size := Vector3(length, hgt, dep) if along_x else Vector3(dep, hgt, length)
	var pos := Vector3(a, y, fixed + dep / 2.0) if along_x else Vector3(fixed + dep / 2.0, y, a)
	MK.add(parent, MK.rounded_box(size, minf(0.008, dep * 0.3), 1), MK.mat(c, "soft"), pos, Vector3.ZERO, Vector3.ONE, false)


## Guirlande lumineuse chaude en festons le long du haut d'un mur
## (ampoules regroupées dans un seul MultiMesh pour le mobile).
static func fairy_lights(parent: Node3D, p0: Vector3, p1: Vector3, sag := 0.12, spacing := 0.3) -> void:
	var length := (p1 - p0).length()
	var n := maxi(2, int(length / spacing))
	var swag := 1.25
	var pts: Array = []
	var bulbs: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		var s := fmod(t * length, swag) / swag
		var p := p0.lerp(p1, t) + Vector3(0, -sag * sin(PI * s), 0)
		pts.append(p)
		bulbs.append(p + Vector3(0, -0.03, 0))
	MK.add(parent, MK.strand(pts, 0.006, 0.006, 1.0, maxi(8, n), 4), MK.mat(Color("#3A3230"), "matte"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MK.sphere_mesh(0.026)
	mm.instance_count = bulbs.size()
	for i in bulbs.size():
		mm.set_instance_transform(i, Transform3D(Basis(), bulbs[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = MK.mat(Color("#FFD9A0"), "glow", 2.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Applique murale dorée à abat-jour (logements de luxe).
static func sconce(parent: Node3D, pos: Vector3, yaw: float, metal: Color) -> void:
	var n := MK.node(parent, "Sconce", pos)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(0.08, 0.16, 0.03), 0.012), MK.mat(metal, "metal"), Vector3(0, 0, 0.015), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.cyl_mesh(0.01, 0.01, 0.14, 6), MK.mat(metal, "metal"), Vector3(0, 0.02, 0.08), Vector3(90, 0, 0), Vector3.ONE, false)
	MK.add(n, MK.cyl_mesh(0.06, 0.09, 0.13, 16), MK.mat(Color("#FFE6BC"), "glow", 1.4), Vector3(0, 0.08, 0.15), Vector3.ZERO, Vector3.ONE, false)
