class_name RoomPlan
extends RefCounted
## V5 : plan architectural dessiné à la main pour chacun des 13 logements.
##
## Coordonnées de plan (u, v) en mètres depuis le coin arrière-gauche : u vers la droite
## (mur du fond, v = 0), v vers l'avant (mur de gauche, u = 0). La caméra par défaut regarde
## depuis l'avant-droite : seuls les murs du fond et de gauche sont des murs extérieurs pleins.
##
## Pièces fermées (salle de bain, chambre) : cloisons pleines à hauteur de porte, une seule
## porte sur une face visible, battant ouvert vers l'intérieur. Les cloisons dont la face
## intérieure tourne le dos à la caméra s'abaissent (coupe « maison de poupée »), ainsi que
## celles qui masqueraient le personnage.

const TALL := 2.2              # cloisons pleines intérieures
const DOOR_H := 1.95
const DOOR_W := 0.88
const PONY := 1.0
const OUTDOOR := ["pool", "terrace", "garden"]

static var R: Room
static var LK: Dictionary


# =================================================================== données de plan
## Découpe d'un logement : studio (cw × cd), pièces, réglages du coin studio, fenêtres.
static func plan(home: String, W: float, D: float) -> Dictionary:
	var d := _def(home)
	var bx := -W / 2.0
	var bz := -D / 2.0
	var cw := minf(float(d.get("cw", W)), W)
	var cd := minf(float(d.get("cd", D)), D)
	var zones: Array = [_zone("studio", "studio", Rect2(bx, bz, cw, cd), "")]
	for z in d.get("zones", []):
		var r := Rect2(bx + float(z[2]), bz + float(z[3]), float(z[4]) - float(z[2]), float(z[5]) - float(z[3]))
		zones.append(_zone(str(z[0]), str(z[1]), r, str(z[6]) if z.size() > 6 else ""))
	return {"cw": cw, "cd": cd, "zones": zones, "core": d.get("core", {}),
		"win_back": d.get("win_back", []), "win_style": d.get("win_style", "classic"),
		"skip_back": d.get("skip_back", []), "skip_left": d.get("skip_left", [])}


static func _zone(id: String, kind: String, r: Rect2, floor: String) -> Dictionary:
	return {"id": id, "kind": kind, "rect": r, "center": Vector3(r.get_center().x, 0, r.get_center().y), "floor": floor}


## Plan de chaque logement (dimensions dans data/world.json).
static func _def(home: String) -> Dictionary:
	match home:
		"small_room":      # Nova Bay 8 × 6,5 : chambre de débutant, kitchenette sauge, salle d'eau
			return {"cw": 5.6, "cd": 6.5,
				"zones": [["kitchen_1", "kitchen", 5.6, 0.0, 8.0, 3.8, "tile:checker:#F2EDE4:#B9C9A6:0.7"],
					["bath_1", "bath", 5.6, 3.8, 8.0, 6.5, "tile:hex:#F4F0E8:#D3DED6:0.5"]],
				"core": {"props": [[3.3, 5.95], [4.1, 5.95], [1.0, 4.5]], "plant_kind": "monstera"},
				"skip_back": [[5.6, 8.0]]}
		"cozy_room":       # Chambly 8,5 × 7 : cuisine olive avec îlot, coin lecture, salle d'eau
			return {"cw": 5.6, "cd": 7.0,
				"zones": [["kitchen_1", "kitchen", 5.6, 0.0, 8.5, 3.9, "tile:square:#E9D6BA:#D2B48E:0.6"],
					["bath_1", "bath", 5.6, 4.3, 8.5, 7.0, "tile:hex:#F4F0E8:#E3D2BF:0.5"]],
				"core": {"bed_o": {"frame": "wood", "duvet": "#D9773A", "throw": "#EFE6D6", "head": "#C9A27A", "accent": "#6F7D4A"},
					"toby": [4.75, 6.45], "props": [[5.1, 3.4], [4.15, 5.85], [1.2, 4.55]], "plant_kind": "fig"},
				"skip_back": [[5.6, 8.5]]}
		"modern_apartment":  # Montréal 9,5 × 8,5 : briques, salon bleu pétrole, salle de bain avec baignoire
			return {"cw": 5.8, "cd": 5.0,
				"zones": [["kitchen_1", "kitchen", 5.8, 0.0, 9.5, 3.0, "tile:square:#ECE6DC:#D8CFC0:0.6"],
					["dining_1", "dining", 5.8, 3.0, 9.5, 5.2, ""],
					["living_1", "living", 0.0, 5.0, 4.6, 8.5, ""],
					["bath_1", "bath", 4.6, 5.6, 7.6, 8.5, "tile:square:#F4F0E8:#DDD5C8:0.5"]],
				"core": {"bed_o": {"frame": "wood", "duvet": "#3F6E7A", "throw": "#E8D9B8", "head": "#8A5A36", "accent": "#E3A64A"},
					"toby": [8.5, 6.45], "props": [[5.35, 3.4], [5.35, 4.2], [0.9, 4.4]], "plant_kind": "fig"},
				"skip_back": [[5.8, 9.5]]}
		"creative_loft":   # Toronto 10,5 × 9 : loft industriel, chambre vitrée, cuisine verte, musique
			return {"cw": 6.0, "cd": 5.4,
				"zones": [["bedroom_1", "bedroom", 0.0, 5.8, 4.0, 9.0, "wood:#9A6A44"],
					["kitchen_1", "kitchen", 6.0, 0.0, 10.5, 3.4, ""],
					["living_1", "living", 4.0, 5.4, 7.2, 9.0, ""],
					["music_1", "music", 7.2, 3.4, 10.5, 6.2, ""],
					["bath_1", "bath", 7.2, 6.2, 10.5, 9.0, "tile:square:#E9E6E0:#CFCAC2:0.55"]],
				"core": {"bed": [1.05, 7.45, 90.0], "bed_o": {"frame": "upholstered", "head": "#5E5048", "duvet": "#6E7F4E", "throw": "#C8603A", "w": 1.6, "accent": "#C8603A"},
					"ns_side": -1, "entry": 4.75, "desk_min": 0.6, "neon": [0.85, 2.3], "toby": [5.3, 4.75],
					"props": [[5.55, 3.0], [5.55, 3.75], [4.4, 5.0]], "win_left": [1.2], "win_from": 1.9, "plant_kind": "monstera"},
				"win_style": "industrial", "skip_back": [[6.0, 10.5]]}
		"paris_apartment":  # Paris 10 × 8,5 : haussmannien, salon cheminée, salle de bain dorée, balcon
			return {"cw": 5.6, "cd": 5.2,
				"zones": [["kitchen_1", "kitchen", 5.6, 0.0, 10.0, 3.2, "tile:checker:#F2EDE4:#2E2A2A:0.6"],
					["bath_1", "bath", 7.4, 3.2, 10.0, 5.6, "tile:hex:#F4F0E8:#D9CFC0:0.45"],
					["terrace_1", "terrace", 7.4, 5.6, 10.0, 8.5, "stone:#D9CFC0"],
					["salon_1", "salon", 0.0, 5.2, 7.4, 8.5, ""]],
				"core": {"bed_o": {"frame": "upholstered", "head": "#D8C8B2", "duvet": "#7E8FA6", "throw": "#C9A45C", "accent": "#5B7290"},
					"toby": [4.9, 4.55], "props": [[5.2, 2.2], [5.2, 3.0], [6.4, 4.6]], "plant_kind": "olive"},
				"win_style": "french", "skip_back": [[5.6, 10.0]], "skip_left": [[3.9, 7.1]]}
		"seoul_studio":    # Séoul 10,5 × 9 : bois clair, genkan, salle de jeu RGB, repas au sol
			return {"cw": 5.6, "cd": 5.4,
				"zones": [["bath_1", "bath", 5.6, 0.0, 8.2, 2.8, "tile:square:#EEF0EC:#DCE0DA:0.5"],
					["kitchen_1", "kitchen", 8.2, 0.0, 10.5, 3.2, "wood:#D6B486"],
					["gaming_1", "gaming", 6.6, 5.6, 10.5, 9.0, "carpet:#2E2C36"],
					["living_1", "living", 0.0, 5.4, 6.6, 9.0, ""]],
				"core": {"bed_o": {"frame": "panel", "wood": "#C49A66", "duvet": "#9DAE8E", "throw": "#EFE6D8", "accent": "#2F6F6B"},
					"toby": [6.1, 3.35], "props": [[5.1, 3.3], [4.5, 4.95], [1.2, 4.5]], "plant_kind": "snake"},
				"skip_back": [[5.6, 10.5]]}
		"luxury_condo":    # New York 11 × 9,5 : chambre vitrée, cuisine verte, cinéma bordeaux
			return {"cw": 6.6, "cd": 4.8,
				"zones": [["kitchen_1", "kitchen", 0.0, 4.8, 3.6, 9.5, ""],
					["living_1", "living", 6.6, 0.0, 11.0, 4.6, ""],
					["cinema_1", "cinema", 7.2, 5.0, 11.0, 9.5, "carpet:#3A2226"],
					["bath_1", "bath", 3.6, 6.4, 7.2, 9.5, "marble:#F1ECE4"]],
				"core": {"bed_o": {"frame": "upholstered", "head": "#5E5048", "duvet": "#7A8A5A", "throw": "#C9A45C", "accent": "#2F5A43"},
					"trophy": 3.75, "desk_min": 2.95, "film": [3.9, 2.95], "toby": [4.3, 5.6],
					"props": [[6.25, 2.4], [6.25, 3.2], [5.2, 4.45]], "win_left": [1.05], "frames": false, "plant": [10.6, 3.7], "plant_kind": "olive"},
				"win_back": [[7.1, 10.8]], "win_style": "industrial", "skip_left": [[4.6, 7.8]]}
		"sydney_house":    # Sydney 12,5 × 10 : chambre à claustras, terrasse vitrée, rotin, sauge
			return {"cw": 6.2, "cd": 5.2,
				"zones": [["bedroom_1", "bedroom", 6.2, 0.0, 9.6, 3.6, "wood:#E2C9A0"],
					["kitchen_1", "kitchen", 9.6, 0.0, 12.5, 3.6, "tile:square:#F2EDE4:#E2D9CC:0.6"],
					["dining_1", "dining", 9.0, 3.6, 12.5, 6.4, ""],
					["terrace_1", "terrace", 9.0, 6.4, 12.5, 10.0, "deck"],
					["living_1", "living", 4.2, 5.2, 9.0, 10.0, ""],
					["bath_1", "bath", 0.0, 6.6, 4.2, 10.0, "tile:square:#F4F0E8:#DCD4C8:0.5"]],
				"core": {"bed": [7.9, 1.1, 0.0], "bed_o": {"frame": "wood", "wood": "#C9A06A", "duvet": "#A9BCA0", "throw": "#E9DCC6", "head": "#E9DCC6", "w": 1.6, "accent": "#D88A6A"},
					"ns_side": 1, "entry": 5.9, "desk_min": 0.6, "neon": [0.9, 2.25], "toby": [5.6, 4.65],
					"props": [[4.6, 4.75], [3.8, 4.75], [0.9, 4.45]], "win_left": [1.2], "win_from": 1.9, "plant_kind": "bird"},
				"skip_back": [[6.2, 12.5]]}
		"pool_villa":      # Miami 14 × 12 : deux chambres, salon arrondi, piscine, terrasse
			return {"cw": 6.4, "cd": 5.6,
				"zones": [["bedroom_1", "bedroom", 6.4, 0.0, 10.2, 4.0, "wood:#E8D5B8"],
					["kitchen_1", "kitchen", 10.2, 0.0, 14.0, 3.4, ""],
					["dining_1", "dining", 10.2, 3.4, 14.0, 6.0, ""],
					["living_1", "living", 4.2, 5.6, 10.2, 8.0, ""],
					["bedroom_2", "bedroom", 0.0, 8.0, 4.2, 12.0, "wood:#E8D5B8"],
					["bath_1", "bath", 4.2, 8.4, 7.4, 12.0, "tile:square:#F7F2EA:#E9DCC6:0.5"],
					["terrace_1", "terrace", 10.2, 6.0, 14.0, 8.0, "stone:#F2E8DA"],
					["pool_1", "pool", 7.4, 8.0, 14.0, 12.0, "stone:#F2E8DA"]],
				"core": {"bed": [8.3, 1.1, 0.0], "bed_o": {"frame": "upholstered", "head": "#F2E6D6", "duvet": "#F08A74", "throw": "#A8C3A0", "w": 1.6, "accent": "#F08A74"},
					"ns_side": 1, "entry": 6.9, "desk_min": 0.6, "neon": [0.9, 2.25], "toby": [5.7, 4.95],
					"props": [[4.8, 5.15], [4.0, 5.15], [0.9, 4.45]], "win_left": [1.2], "win_from": 1.9, "plant_kind": "palm"},
				"skip_back": [[6.4, 14.0]]}
		"manor":           # Londres 15 × 13 : bibliothèque, Chesterfield, cinéma rouge, bain damier
			return {"cw": 7.0, "cd": 6.0,
				"zones": [["kitchen_1", "kitchen", 7.0, 0.0, 11.0, 3.4, "tile:checker:#F2EDE4:#2E2A2A:0.6"],
					["dining_1", "dining", 7.0, 3.4, 11.0, 6.4, ""],
					["library_1", "library", 11.0, 0.0, 15.0, 6.4, ""],
					["salon_1", "salon", 0.0, 6.0, 4.6, 13.0, ""],
					["bath_1", "bath", 4.6, 8.6, 9.4, 13.0, "tile:checker:#F2EDE4:#2A2624:0.55"],
					["cinema_1", "cinema", 9.4, 7.6, 15.0, 13.0, "carpet:#5A1A22"]],
				"core": {"bed_o": {"frame": "wood", "wood": "#4E3322", "head": "#4E3322", "duvet": "#7A8A5A", "throw": "#8C1E2A", "accent": "#2E4F3A"},
					"toby": [6.4, 7.1], "props": [[6.5, 3.6], [6.5, 4.4], [4.3, 5.6]], "win_left": [1.05, 4.6], "plant_kind": "fig"},
				"skip_back": [[7.0, 15.0]], "skip_left": [[9.9, 11.7]]}
		"penthouse":       # Dubaï 14 × 11 : marbre, noyer et or, suite parentale, piscine à débordement
			return {"cw": 6.6, "cd": 5.4,
				"zones": [["bedroom_1", "bedroom", 6.6, 0.0, 10.6, 4.2, ""],
					["kitchen_1", "kitchen", 10.6, 0.0, 14.0, 3.2, ""],
					["dining_1", "dining", 10.6, 3.2, 14.0, 6.6, ""],
					["living_1", "living", 4.0, 5.4, 10.6, 8.0, ""],
					["bath_1", "bath", 0.0, 7.4, 4.0, 11.0, "marble:#E9E1D6"],
					["pool_1", "pool", 7.4, 8.0, 14.0, 11.0, "stone:#EFE6D8"]],
				"core": {"bed": [8.6, 1.15, 0.0], "bed_o": {"frame": "upholstered", "head": "#EEE4D4", "duvet": "#D8C3A0", "throw": "#C9A45C", "w": 1.8, "accent": "#C9A45C"},
					"ns_side": 1, "entry": 6.5, "desk_min": 0.6, "neon": [0.9, 2.3], "toby": [5.95, 4.85],
					"props": [[5.0, 4.95], [4.2, 4.95], [0.9, 4.45]], "win_left": [1.2], "win_from": 1.9, "plant_kind": "palm"},
				"win_style": "bay", "skip_back": [[6.6, 14.0]]}
		"future_villa":    # Tokyo 15 × 13 : shoji, jardin zen, salle de jeu, salle de montage
			return {"cw": 7.0, "cd": 5.8,
				"zones": [["bedroom_1", "bedroom", 7.0, 0.0, 11.0, 4.2, "wood:#C9A87A"],
					["kitchen_1", "kitchen", 11.0, 0.0, 15.0, 3.2, ""],
					["dining_1", "dining", 11.0, 3.2, 15.0, 6.2, ""],
					["living_1", "living", 4.4, 5.8, 11.0, 8.0, ""],
					["garden_1", "garden", 0.0, 8.4, 4.4, 13.0, ""],
					["bath_1", "bath", 4.4, 9.0, 8.6, 13.0, "tile:square:#E9E6E0:#CFCAC2:0.55"],
					["gaming_1", "gaming", 8.6, 8.0, 11.8, 13.0, "carpet:#2E2C36"],
					["editing_1", "editing", 11.8, 8.0, 15.0, 13.0, "carpet:#34323A"]],
				"core": {"bed": [9.0, 1.15, 0.0], "bed_o": {"frame": "panel", "wood": "#B08A5E", "duvet": "#9DAE8E", "throw": "#E9DCC6", "w": 1.6, "accent": "#3E6E8A"},
					"ns_side": 1, "entry": 7.4, "desk_min": 0.6, "neon": [0.9, 2.3], "toby": [6.3, 5.25],
					"props": [[5.4, 5.35], [4.6, 5.35], [0.9, 4.45]], "win_left": [1.2], "win_from": 1.9, "plant_kind": "snake"},
				"skip_back": [[7.0, 15.0]]}
		"celebrity_estate":  # Los Angeles 16 × 14 : villa, cinéma, galerie des trophées, piscine et jardin
			return {"cw": 7.0, "cd": 6.0,
				"zones": [["bedroom_1", "bedroom", 7.0, 0.0, 11.0, 4.4, ""],
					["kitchen_1", "kitchen", 11.0, 0.0, 16.0, 3.4, ""],
					["dining_1", "dining", 11.0, 3.4, 16.0, 6.0, ""],
					["bedroom_2", "bedroom", 0.0, 6.4, 4.2, 9.6, "wood:#D9C3A0"],
					["trophy_1", "trophy", 0.0, 9.6, 5.4, 14.0, "marble:#EFE8DE"],
					["living_1", "living", 4.2, 6.0, 11.4, 9.6, ""],
					["music_1", "music", 11.4, 6.0, 16.0, 9.6, "wood:#8A6A4A"],
					["cinema_1", "cinema", 5.4, 9.6, 8.6, 14.0, "carpet:#3A2226"],
					["bath_1", "bath", 8.6, 10.2, 11.6, 14.0, "marble:#EFE8DE"],
					["pool_1", "pool", 11.6, 9.6, 16.0, 14.0, "stone:#F2E8DA"]],
				"core": {"bed": [9.0, 1.15, 0.0], "bed_o": {"frame": "upholstered", "head": "#E9DCC6", "duvet": "#F2D7B0", "throw": "#C8603A", "w": 1.8, "accent": "#C8603A"},
					"ns_side": 1, "desk_min": 0.6, "neon": [0.9, 2.4], "toby": [6.35, 5.3],
					"props": [[5.4, 5.45], [4.6, 5.45], [0.9, 4.45]], "entry": 13.0, "win_left": [1.2], "win_from": 1.9, "plant_kind": "palm"},
				"win_style": "bay", "skip_back": [[7.0, 16.0]]}
	return {}


# =================================================================== construction
static func build(room: Room, pl: Dictionary) -> void:
	R = room
	LK = room.look
	for z in pl.get("zones", []):
		_floor(z)
	match room.home_id:
		"small_room": _nova_bay()
		"cozy_room": _chambly()
		"modern_apartment": _montreal()
		"creative_loft": _toronto()
		"paris_apartment": _paris()
		"seoul_studio": _seoul()
		"luxury_condo": _new_york()
		"sydney_house": _sydney()
		"pool_villa": _miami()
		"manor": _london()
		"penthouse": _dubai()
		"future_villa": _tokyo()
		"celebrity_estate": _los_angeles()
	R = null


static func P(u: float, v: float, y := 0.0) -> Vector3:
	return Vector3(R.bx + u, y, R.bz + v)


static func _l(k: String) -> Color:
	return HomeLook.col(LK, k)


static func C(h: String) -> Color:
	return Color(h)


# ------------------------------------------------------------------ sols
static func _floor(z: Dictionary) -> void:
	var spec := str(z.get("floor", ""))
	if spec == "":
		return
	var r: Rect2 = z.rect
	_floor_patch(r, spec)


static func _floor_patch(r: Rect2, spec: String) -> void:
	var p := spec.split(":")
	var mat: Material
	match p[0]:
		"tile":
			mat = Tex.tri_mat(Tex.tile_tex(p[1], Color(p[2]), Color(p[3])), float(p[4]) if p.size() > 4 else 0.6, "gloss")
		"wood":
			mat = Tex.tri_mat(Tex.floor_tex("wood", Color(p[1]), Color(p[1]).darkened(0.2)), 0.55, "gloss")
		"herring":
			mat = Tex.tri_mat(Tex.floor_tex("herringbone", Color(p[1]), Color(p[1]).darkened(0.2)), 0.5, "gloss")
		"marble":
			mat = Tex.tri_mat(Tex.floor_tex("marble", Color(p[1]), Color(p[1]).darkened(0.1)), 0.45, "gloss")
		"stone":
			mat = Tex.tri_mat(Tex.tile_tex("square", Color(p[1]), Color(p[1]).darkened(0.08)), 0.35, "matte")
		"deck":
			mat = Tex.tri_mat(Tex.floor_tex("wood", Color("#B98A5F"), Color("#8A6040")), 0.75, "matte")
		"carpet":
			mat = Tex.tri_mat(Tex.weave_tex(Color(p[1]), 0.6), 4.0, "soft")
		"grass":
			mat = MK.mat(Color("#7CB86A"), "toon")
		_:
			return
	MK.add(R, MK.rounded_box(Vector3(r.size.x - 0.02, 0.012, r.size.y - 0.02), 0.004, 1), mat, Vector3(r.get_center().x, 0.006, r.get_center().y), Vector3.ZERO, Vector3.ONE, false)


# ------------------------------------------------------------------ cloisons
## Cloison de (u0, v0) à (u1, v1). n : côté de la pièce fermée (+x, -x, +z, -z).
## kind : "full" (pleine, coupe dynamique), "glass" (verrière noire), "french" (portes-fenêtres),
## "slat" (claustra en bois), "shoji" (panneaux coulissants), "pony" (muret).
## door : position du centre de la porte depuis (u0, v0) ; hinge : 0 / 1 = gond côté début / fin,
## -1 = simple passage, 2 = porte coulissante.
static func wall(u0: float, v0: float, u1: float, v1: float, n: Vector2, kind := "full", door := -1.0, hinge := 0, tile := "") -> void:
	var a := Vector2(R.bx + u0, R.bz + v0)
	var b := Vector2(R.bx + u1, R.bz + v1)
	var L := a.distance_to(b)
	var dir := (b - a) / L
	var along_x := absf(dir.x) > 0.5
	var spans: Array = [[0.0, L]]
	var d0 := 0.0
	var d1 := 0.0
	if door >= 0.0:
		d0 = clampf(door - DOOR_W / 2.0, 0.0, L)
		d1 = clampf(door + DOOR_W / 2.0, 0.0, L)
		spans = [[0.0, d0], [d1, L]]
	var cut := kind in ["full", "shoji"]
	for s in spans:
		var t0: float = s[0]
		var t1: float = s[1]
		if t1 - t0 < 0.04:
			continue
		var pa := a + dir * t0
		var pb := a + dir * t1
		_segment(pa, pb, along_x, n, kind, tile, cut)
	if door >= 0.0:
		# un panneau coulissant glisse du côté où la cloison est la plus longue
		_door_frame(a + dir * d0, a + dir * d1, along_x, n, kind, hinge, cut, -1.0 if door > L / 2.0 else 1.0)


static func _wall_node(pa: Vector2, pb: Vector2, n: Vector2, cut: bool) -> Node3D:
	var c := (pa + pb) / 2.0
	var node := MK.node(R, "IWall", Vector3(c.x, 0, c.y))
	node.set_meta("iw", true)
	if cut:
		R.inner_walls.append({"node": node, "n": n, "a": pa, "b": pb})
	return node


static func _segment(pa: Vector2, pb: Vector2, along_x: bool, n: Vector2, kind: String, tile: String, cut: bool) -> void:
	var L := pa.distance_to(pb)
	var node := _wall_node(pa, pb, n, cut)
	var sz := func(l: float, h: float, t: float) -> Vector3: return Vector3(l, h, t) if along_x else Vector3(t, h, l)
	var off := func(o: float) -> Vector3: return Vector3(0, 0, o) if along_x else Vector3(o, 0, 0)
	var nside := n.y if along_x else n.x       # +1 / -1 : côté intérieur sur l'axe perpendiculaire
	var wallc := _l("wall").lightened(0.04)
	var cap := _l("wall2").lightened(0.2)
	var trim := _l("wood").lightened(0.15)
	match kind:
		"full", "pony":
			var h := TALL if kind == "full" else PONY
			MK.add(node, MK.rounded_box(sz.call(L, h, 0.12), 0.02, 2), Tex.tri_mat(Tex.wall_tex("paint", wallc), 0.7, "toon"), Vector3(0, h / 2.0, 0))
			MK.add(node, MK.rounded_box(sz.call(L + 0.02, 0.05, 0.16), 0.015, 1), MK.mat(cap, "soft"), Vector3(0, h + 0.025, 0))
			for sd in [-1, 1]:
				MK.add(node, MK.rounded_box(sz.call(L, 0.09, 0.02), 0.006, 1), MK.mat(trim), Vector3(0, 0.045, 0) + off.call(sd * 0.07), Vector3.ZERO, Vector3.ONE, false)
			if tile != "" and kind == "full":
				# faïence côté salle de bain (jusqu'à 1,25 m)
				var tm := Tex.tri_mat(Tex.tile_tex("subway", Color(tile), Color(tile).darkened(0.12)), 2.2, "gloss")
				MK.add(node, MK.rounded_box(sz.call(L - 0.01, 1.25, 0.012), 0.003, 1), tm, Vector3(0, 0.625, 0) + off.call(nside * 0.067), Vector3.ZERO, Vector3.ONE, false)
		"glass", "french":
			var fc := Color("#22201F") if kind == "glass" else Color("#F4F0E8")
			var fm := MK.mat(fc, "metal" if kind == "glass" else "soft")
			MK.add(node, MK.rounded_box(sz.call(L, TALL, 0.02), 0.004, 1), MK.mat(Color(0.82, 0.9, 0.95), "glass"), Vector3(0, TALL / 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
			for y in ([0.05, 0.95, TALL - 0.03] if kind == "glass" else [0.05, TALL - 0.03]):
				MK.add(node, MK.rounded_box(sz.call(L, 0.05, 0.06), 0.008), fm, Vector3(0, y, 0))
			var nm := maxi(1, int(round(L / (0.6 if kind == "glass" else 0.9))))
			for k in nm + 1:
				var t := -L / 2.0 + L * k / nm
				MK.add(node, MK.rounded_box(sz.call(0.045, TALL, 0.06), 0.008), fm, (Vector3(t, TALL / 2.0, 0) if along_x else Vector3(0, TALL / 2.0, t)))
			if kind == "french":
				MK.add(node, MK.rounded_box(sz.call(L, 0.12, 0.1), 0.01), fm, Vector3(0, 0.06, 0))
		"slat":
			var wm := Furn.wood(_l("wood").lightened(0.1))
			MK.add(node, MK.rounded_box(sz.call(L, 0.08, 0.1), 0.015), wm, Vector3(0, TALL - 0.04, 0))
			MK.add(node, MK.rounded_box(sz.call(L, 0.05, 0.1), 0.015), wm, Vector3(0, 0.025, 0))
			var ns := int(L / 0.11)
			for k in ns:
				var t := -L / 2.0 + 0.055 + k * (L - 0.11) / maxf(1, ns - 1)
				MK.add(node, MK.rounded_box(sz.call(0.045, TALL - 0.1, 0.07), 0.01), wm, (Vector3(t, TALL / 2.0, 0) if along_x else Vector3(0, TALL / 2.0, t)))
		"shoji":
			FurnX.shoji(node, Vector3.ZERO, 0.0 if along_x else 90.0, L, TALL, _l("wood"))


static func _door_frame(pa: Vector2, pb: Vector2, along_x: bool, n: Vector2, kind: String, hinge: int, cut: bool, slide := 1.0) -> void:
	var dirv := (pb - pa).normalized()
	var nv := Vector3(n.x, 0, n.y)
	var fm := MK.mat(Color("#F1E8DA") if kind in ["full", "pony"] else (Color("#22201F") if kind == "glass" else _l("wood")), "soft")
	if kind in ["full", "shoji"]:
		# montants et linteau (chacun son nœud : le passage reste libre pour la navigation)
		for pj in [pa, pb]:
			var j := _wall_node(pj, pj, n, cut)
			MK.add(j, MK.rounded_box(Vector3(0.07, TALL, 0.16) if along_x else Vector3(0.16, TALL, 0.07), 0.015), fm, Vector3(0, TALL / 2.0, 0))
		var mid := (pa + pb) / 2.0
		var lt := _wall_node(pa, pb, n, cut)
		lt.position = Vector3(mid.x, 0, mid.y)
		var lw := pa.distance_to(pb)
		var lsz := Vector3(lw, TALL - DOOR_H, 0.12) if along_x else Vector3(0.12, TALL - DOOR_H, lw)
		MK.add(lt, MK.rounded_box(lsz, 0.01), Tex.tri_mat(Tex.wall_tex("paint", _l("wall").lightened(0.04)), 0.7, "toon"), Vector3(0, DOOR_H + (TALL - DOOR_H) / 2.0, 0))
		MK.add(lt, MK.rounded_box(Vector3(lw + 0.1, 0.08, 0.16) if along_x else Vector3(0.16, 0.08, lw + 0.1), 0.012), fm, Vector3(0, DOOR_H + 0.02, 0))
	if hinge < 0:
		return
	var dl := DOOR_W - 0.08
	var leaf: Node3D
	if hinge == 2 or kind in ["glass", "french", "slat", "shoji"]:
		# panneau coulissant rangé le long de la cloison, côté pièce
		var c := (pa + pb) / 2.0 + dirv * dl * 0.9 * slide
		leaf = MK.node(R, "DoorLeaf", Vector3(c.x, 0, c.y) + nv * 0.07)
		leaf.rotation_degrees.y = 0.0 if along_x else 90.0
		match kind:
			"glass":
				MK.add(leaf, MK.rounded_box(Vector3(dl, DOOR_H, 0.02), 0.005, 1), MK.mat(Color(0.82, 0.9, 0.95), "glass"), Vector3(0, DOOR_H / 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
				for y in [0.04, DOOR_H - 0.02]:
					MK.add(leaf, MK.rounded_box(Vector3(dl, 0.04, 0.04), 0.008), MK.mat(Color("#22201F"), "metal"), Vector3(0, y, 0))
				for sx in [-1, 1]:
					MK.add(leaf, MK.rounded_box(Vector3(0.04, DOOR_H, 0.04), 0.008), MK.mat(Color("#22201F"), "metal"), Vector3(sx * dl / 2.0, DOOR_H / 2.0, 0))
			"shoji":
				FurnX.shoji(leaf, Vector3.ZERO, 0.0, dl, DOOR_H, _l("wood"))
			_:
				var wm := Furn.wood(_l("wood").lightened(0.1))
				for k in int(dl / 0.1):
					MK.add(leaf, MK.rounded_box(Vector3(0.05, DOOR_H, 0.05), 0.01), wm, Vector3(-dl / 2.0 + 0.05 + k * 0.1, DOOR_H / 2.0, 0))
				MK.add(leaf, MK.rounded_box(Vector3(dl, 0.06, 0.06), 0.01), wm, Vector3(0, DOOR_H - 0.03, 0))
	else:
		# porte battante ouverte à 90° vers l'intérieur de la pièce
		var hp := pa + dirv * 0.05 if hinge == 0 else pb - dirv * 0.05
		var c3 := Vector3(hp.x, 0, hp.y) + nv * (dl / 2.0 + 0.02)
		leaf = MK.node(R, "DoorLeaf", c3)
		leaf.rotation_degrees.y = 90.0 if along_x else 0.0
		var wd := _l("wood").lightened(0.12)
		MK.add(leaf, MK.rounded_box(Vector3(dl, DOOR_H - 0.03, 0.045), 0.01), Furn.wood(wd), Vector3(0, (DOOR_H - 0.03) / 2.0, 0))
		for py in [0.55, 1.4]:
			for sd in [-1, 1]:
				MK.add(leaf, MK.rounded_box(Vector3(dl - 0.22, 0.62, 0.012), 0.01), Furn.wood(wd.darkened(0.05)), Vector3(0, py, sd * 0.026), Vector3.ZERO, Vector3.ONE, false)
		var hx := dl / 2.0 - 0.08
		for sd in [-1, 1]:
			MK.add(leaf, MK.sphere_mesh(0.028), MK.mat(_l("metal"), "metal"), Vector3(hx * (1 if hinge == 0 else -1) * (1 if along_x else -1) * (1 if (n.x + n.y) > 0 else -1), 0.98, sd * 0.045))
	leaf.set_meta("iw", true)
	if cut:
		R.inner_walls.append({"node": leaf, "n": n, "a": pa, "b": pb})


## Accroche un objet mural à la cloison la plus proche (il s'abaisse avec elle).
static func _mount(n: Node3D) -> void:
	var p := Vector2(n.global_position.x, n.global_position.z)
	var best: Dictionary = {}
	var bd := 0.45
	for w in R.inner_walls:
		var a: Vector2 = w.a
		var b: Vector2 = w.b
		if a.distance_to(b) < 0.2:
			continue
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + (b - a) * t)
		if d < bd:
			bd = d
			best = w
	if not best.is_empty():
		n.reparent(best.node, true)
		n.set_meta("mounted", true)


# ------------------------------------------------------------------ raccourcis de mobilier
static func sofa(u: float, v: float, yaw: float, o: Dictionary) -> Node3D:
	return Furn.sofa(R, "Extra_sofa", P(u, v), yaw, o)


static func chair(u: float, v: float, yaw: float, o: Dictionary) -> Node3D:
	return Furn.armchair(R, "Extra_armchair", P(u, v), yaw, o)


static func ctable(u: float, v: float, kind: String, flowers := "#F2C230") -> Node3D:
	return Furn.coffee_table(R, "CoffeeTable", P(u, v), 0.0, kind, _l("wood"), C(flowers))


static func rug(u: float, v: float, w: float, d: float, kind: String, a: String, b: String, c: String, round := false) -> void:
	Furn.rug(R, P(u, v), Vector2(w, d), kind, C(a), C(b), C(c), round)


static func plant(u: float, v: float, kind: String, s := 1.0, pot := "#E9DFCF") -> void:
	Furn.plant(R, "Plant", P(u, v), kind, s, C(pot))


static func lamp(u: float, v: float, yaw: float, kind: String) -> void:
	Furn.floor_lamp(R, "Extra_lamp", P(u, v), yaw, kind)


static func tv(u: float, v: float, yaw: float, w := 1.6) -> void:
	Furn.tv_unit(R, "TvUnit", P(u, v), yaw, w, _l("wood"))


static func art_on(u: float, v: float, y: float, yaw: float, w: float, h: float, kind: String, mount := false) -> void:
	var n := Furn.art(R, P(u, v, y), yaw, Vector2(w, h), kind, _l("metal") if _l("metal").v > 0.5 else C("#C9A45C"))
	if mount:
		_mount(n)


static func kitchen(u: float, v: float, yaw: float, o: Dictionary) -> void:
	FurnX.kitchen(R, "Kitchen", P(u, v), yaw, o)


static func vanity(u: float, v: float, yaw: float, w: float, mirror_y := 1.5) -> void:
	FurnX.vanity(R, "Vanity", P(u, v), yaw, w, _l("wood"), _l("metal"), false)
	var back := Vector3(0, 0, -0.235).rotated(Vector3.UP, deg_to_rad(yaw))
	var m := FurnX.round_mirror(R, P(u, v, mirror_y) + back, yaw, _metal_bath(), 0.26 if w < 0.9 else 0.3)
	_mount(m)


static func _metal_bath() -> Color:
	var m := _l("metal")
	return m if m.v > 0.5 else C("#C9CDD2")


static func towels(u: float, v: float, yaw: float, mount := true) -> void:
	var n := MK.node(R, "TowelHook", P(u, v, 1.2))
	FurnX.towels(n, Vector3.ZERO, yaw, _l("a").lightened(0.2), C("#F4EFE6"), _metal_bath())
	if mount:
		_mount(n)


static func pend(u: float, v: float, kind: String) -> void:
	FurnX.pendant(R, P(u, v), R.H - 0.05, kind, _l("metal") if _l("metal").v > 0.5 else Furn.BRASS)


## Point lumineux chaud d'une pièce (portée courte, sans ombre : économe sur mobile).
static func glow(u: float, v: float, y: float, c: String, e := 0.55, rng := 3.6) -> void:
	var l := OmniLight3D.new()
	l.light_color = C(c)
	l.light_energy = e
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.position = P(u, v, y)
	l.shadow_enabled = false
	R.add_child(l)
	R.amb_lights.append([l, e])


## Ruban LED le long d'une cloison (axe u), accroché à elle.
static func led_on(u0: float, u1: float, v: float, y: float, c: Color) -> void:
	var n := MK.node(R, "Led", P((u0 + u1) / 2.0, v, y))
	FurnX.led(n, Vector3(-(u1 - u0) / 2.0, 0, 0), Vector3((u1 - u0) / 2.0, 0, 0), c)
	_mount(n)


static func bath_mat(u: float, v: float, yaw := 0.0) -> void:
	Furn.rug(R, P(u, v), Vector2(0.9, 0.55), "stripes", C("#F2EEE6"), _l("a").lightened(0.25), C("#E9DFCF"), false, yaw)


# =================================================================== logements
static func _nova_bay() -> void:
	var tile := "#EAF0EA"
	wall(5.6, 3.8, 5.6, 6.5, Vector2(1, 0), "full", 0.6, 0, tile)
	wall(5.6, 3.8, 8.0, 3.8, Vector2(0, 1), "full", -1, 0, tile)
	# kitchenette sauge, étagères ouvertes, réfrigérateur rétro
	kitchen(6.8, 0.34, 0, {"len": 2.3, "body": "#8FA77A", "style": "retro", "fridge": "cream", "upper": false, "hood": false, "metal": "#C9A45C", "top": "wood", "tile": "#F2EDE4"})
	FurnX.bistro_set(R, "TerraceTable", P(6.85, 2.3), 0, "rattan")
	pend(6.85, 2.3, "rattan")
	# salle d'eau : douche vitrée, WC, vasque, miroir
	FurnX.toilet(R, "Toilet", P(6.75, 4.15), 0)
	vanity(7.55, 4.1, 0, 0.7)
	FurnX.shower(R, "Shower", P(6.13, 6.0), 0, 0.9, C("#2A2624"), C("#F2EDE4"))
	towels(5.67, 5.2, 90)
	bath_mat(7.0, 4.95)
	plant(7.75, 6.15, "snake", 0.7)
	glow(6.8, 5.1, 2.0, "#FFE2B0", 0.45, 3.0)
	# coin studio
	Furn.wall_shelf(R, P(2.0, 0.02, 1.95), 0, 1.0, _l("wood"))
	art_on(0.02, 4.4, 1.6, 90, 0.5, 0.4, "sea")


static func _chambly() -> void:
	var tile := "#EFE6D6"
	wall(5.6, 4.3, 5.6, 7.0, Vector2(1, 0), "full", 0.6, 0, tile)
	wall(5.6, 4.3, 8.5, 4.3, Vector2(0, 1), "full", -1, 0, tile)
	kitchen(7.05, 0.34, 0, {"len": 2.8, "body": "#6F7D4A", "style": "rustic", "fridge": "steel", "upper": true, "hood": true, "top": "wood", "metal": "#2E2A2A", "tile": "#EFE4D3"})
	FurnX.island(R, "Island", P(7.05, 2.2), 0, {"len": 1.5, "body": "#EFE6D6", "top": "wood", "stool": "wood", "wood": "#9A6A44"})
	pend(6.7, 2.15, "glass")
	pend(7.4, 2.15, "glass")
	# salle d'eau : douche vitrée, vasque, WC
	FurnX.shower(R, "Shower", P(8.0, 4.85), 0, 0.9, C("#2A2624"), C("#EFE6D6"))
	vanity(6.85, 4.6, 0, 0.8)
	FurnX.toilet(R, "Toilet", P(5.95, 6.2), 90)
	towels(5.67, 6.65, 90)
	bath_mat(6.9, 5.5)
	plant(8.15, 6.6, "fig", 0.6)
	glow(7.0, 5.6, 2.0, "#FFE2B0", 0.45, 3.0)
	# coin lecture : fauteuil terracotta, lampadaire, tapis rond
	rug(3.25, 6.3, 1.7, 1.7, "jute", "#D9C3A0", "#B8986E", "#EFE4D3", true)
	chair(3.25, 6.35, 15, {"kind": "club", "color": "#C8603A"})
	lamp(2.45, 6.6, 0, "tripod")
	plant(0.4, 4.95, "monstera", 0.9)
	art_on(0.02, 4.9, 1.65, 90, 0.5, 0.65, "botanical")


static func _montreal() -> void:
	var tile := "#F2EEE6"
	wall(0.0, 5.0, 3.4, 5.0, Vector2(0, 1), "pony")
	wall(4.6, 5.6, 4.6, 8.5, Vector2(1, 0), "full", 0.65, 0, tile)
	wall(4.6, 5.6, 7.6, 5.6, Vector2(0, 1), "full", -1, 0, tile)
	wall(7.6, 5.6, 7.6, 8.5, Vector2(-1, 0), "full", -1, 0, tile)
	kitchen(7.65, 0.34, 0, {"len": 3.5, "body": "#EFE6D6", "style": "modern", "fridge": "steel", "upper": true, "hood": true, "top": "quartz", "metal": "#2E2A2A"})
	FurnX.dining(R, "Dining", P(7.6, 4.1), 0, {"seats": 4, "chair": "spindle", "wood": _l("wood"), "flowers": "#F2C230"})
	pend(7.6, 4.1, "brass")
	# salon derrière le muret : canapé bleu pétrole, coussins crème et moutarde
	rug(1.8, 6.6, 2.6, 1.9, "jute", "#E8D8BE", "#C9B08A", "#F4EBDD")
	sofa(1.8, 5.55, 0, {"kind": "straight", "len": 2.0, "color": "#2F5F6B", "cushion": "#F2EEE6", "cushion2": "#E3A64A", "throw": "#E8D9B8"})
	ctable(1.8, 6.55, "oval_wood", "#F2C230")
	tv(2.3, 8.1, 180)
	lamp(3.25, 5.5, 0, "tripod")
	plant(0.35, 5.45, "fig", 0.9)
	# salle de bain : baignoire encastrée, vasque, WC
	FurnX.tub(R, "Tub", P(6.5, 6.05), 0, "built", _metal_bath(), C("#ECE6DC"))
	vanity(4.9, 7.3, 90, 0.8)
	FurnX.toilet(R, "Toilet", P(7.25, 7.9), -90)
	towels(6.5, 5.67, 0)
	bath_mat(6.0, 7.25)
	glow(6.1, 7.0, 2.0, "#FFE2B0", 0.5, 3.2)
	# coin lecture avant-droit
	chair(8.6, 7.7, -135, {"kind": "club", "color": "#E3A64A"})
	plant(9.1, 5.6, "monstera")
	glow(1.8, 6.6, 2.2, "#FFC27A", 0.5, 3.4)


static func _toronto() -> void:
	# chambre vitrée (verrière noire) côté gauche
	wall(0.0, 5.8, 4.0, 5.8, Vector2(0, 1), "glass")
	wall(4.0, 5.8, 4.0, 9.0, Vector2(-1, 0), "glass", 0.75, 2)
	rug(1.5, 7.45, 2.6, 2.2, "geo", "#3A3530", "#C9B08A", "#6E7F4E")
	art_on(0.02, 7.45, 1.85, 90, 1.0, 0.5, "abstract")
	plant(3.55, 8.6, "fig", 0.9)
	pend(2.2, 7.4, "glass")
	# cuisine vert forêt, îlot clair, suspensions dorées
	kitchen(8.25, 0.34, 0, {"len": 4.2, "body": "#3F5E46", "top": "marble", "metal": "#C9A45C", "style": "modern", "fridge": "steel", "upper": true, "hood": true, "tile": "#F4F1EA"})
	FurnX.island(R, "Island", P(8.25, 2.25), 0, {"len": 2.0, "body": "#EFE6D6", "top": "marble", "stool": "leather"})
	for u in [7.6, 8.25, 8.9]:
		pend(u, 2.2, "brass")
	# salon : canapé cuir cognac
	rug(5.6, 7.3, 2.8, 2.0, "stripes", "#5E5048", "#C9B08A", "#8A5A36")
	sofa(5.6, 6.25, 0, {"kind": "straight", "len": 2.2, "color": "#B0632F", "mat": "leather", "cushion": "#EFE6D6", "cushion2": "#6E7F4E"})
	ctable(5.6, 7.25, "rect_wood", "#E8A23A")
	tv(5.6, 8.6, 180)
	lamp(6.9, 5.75, 0, "arc")
	# coin musique : piano, guitare, ampli
	rug(8.8, 4.9, 2.4, 1.6, "persian", "#6E2E26", "#D9C3A0", "#2E3A55")
	FurnX.piano(R, "Extra_piano", P(8.4, 4.6), 0)
	FurnX.guitar(R, "Extra_guitar", P(9.7, 4.4), -30, C("#C8603A"))
	FurnX.amp(R, P(10.05, 5.4), -60)
	# salle de bain : douche vitrée, vasque, WC
	var tile := "#E9E6E0"
	wall(7.2, 6.2, 7.2, 9.0, Vector2(1, 0), "full", 0.6, 0, tile)
	wall(7.2, 6.2, 10.5, 6.2, Vector2(0, 1), "full", -1, 0, tile)
	FurnX.shower(R, "Shower", P(10.0, 6.75), 0, 0.9, C("#22201F"), C("#E9E6E0"))
	vanity(8.75, 6.5, 0, 1.0)
	FurnX.toilet(R, "Toilet", P(7.55, 8.3), 90)
	towels(7.27, 7.6, 90)
	bath_mat(8.8, 7.6)
	glow(8.8, 7.6, 2.0, "#FFE2B0", 0.45, 3.0)
	# coin studio : bibliothèque, plante
	Furn.bookshelf(R, "Extra_shelf", P(0.85, 0.22), 0, 1.3, 1.7, _l("wood"))
	glow(5.6, 7.2, 2.4, "#FFC27A", 0.5, 3.4)


static func _paris() -> void:
	var tile := "#F4F0E8"
	# cuisine sauge rétro, sol en damier, réfrigérateur crème
	kitchen(7.8, 0.34, 0, {"len": 4.2, "body": "#9BAA86", "style": "retro", "fridge": "cream", "upper": true, "hood": false, "top": "marble", "metal": "#C9A45C", "tile": "#F2EDE4"})
	FurnX.bistro_set(R, "Dining", P(6.9, 2.35), 0, "paris")
	pend(6.9, 2.35, "glass")
	# salle de bain : baignoire îlot, robinetterie dorée, sol hexagonal
	wall(7.4, 3.2, 7.4, 5.6, Vector2(1, 0), "full", 0.55, 0, tile)
	wall(7.4, 3.2, 10.0, 3.2, Vector2(0, 1), "full", -1, 0, tile)
	wall(7.4, 5.6, 10.0, 5.6, Vector2(0, -1), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(8.95, 4.75), 0, "free", Furn.BRASS)
	vanity(8.75, 3.46, 0, 0.8)
	FurnX.toilet(R, "Toilet", P(9.6, 3.5), 0)
	towels(7.47, 5.0, 90)
	glow(8.7, 4.4, 2.0, "#FFE2B0", 0.45, 2.8)
	# balcon : portes-fenêtres, garde-corps en fer forgé, bistrot, fleurs rouges
	wall(7.4, 5.6, 7.4, 8.5, Vector2(1, 0), "french", 1.4, 2)
	FurnX.bistro_set(R, "TerraceTable", P(8.65, 6.95), 0, "paris")
	FurnX.railing(R, P(7.45, 8.45), P(10.0, 8.45), "iron")
	FurnX.railing(R, P(9.95, 5.65), P(9.95, 8.45), "iron")
	FurnX.planter(R, P(8.75, 8.2), 0, 1.6, C("#D8282E"))
	FurnX.planter(R, P(9.7, 6.9), 90, 1.3, C("#E8452E"))
	plant(7.85, 8.05, "olive", 0.8, "#C8603A")
	# salon : cheminée de marbre et miroir doré, canapé bleu, tapis persan, bibliothèque
	Furn.fireplace(R, "Fireplace", P(0.25, 6.3), 90, "marble")
	rug(2.0, 6.35, 2.9, 2.1, "persian", "#9E3B2E", "#E8D9B8", "#2E3A55")
	sofa(3.35, 6.35, -90, {"kind": "straight", "len": 2.1, "color": "#5B7290", "cushion": "#EFE6D6", "cushion2": "#C9A45C", "mat": "velvet"})
	ctable(1.85, 6.35, "oval_wood", "#F28CA0")
	Furn.bookshelf(R, "Extra_shelf", P(0.2, 4.5), 90, 1.1, 2.1, _l("wood"))
	chair(5.0, 7.6, -150, {"kind": "wing", "color": "#C9A45C"})
	plant(6.85, 5.65, "fig")
	glow(2.0, 6.4, 2.4, "#FFC27A", 0.55, 3.6)


static func _seoul() -> void:
	var tile := "#EEF0EC"
	# salle de bain au fond : douche vitrée, WC, vasque
	wall(5.6, 0.0, 5.6, 2.8, Vector2(1, 0), "full", 2.0, 1, tile)
	wall(5.6, 2.8, 8.2, 2.8, Vector2(0, -1), "full", -1, 0, tile)
	wall(8.2, 0.0, 8.2, 2.8, Vector2(-1, 0), "full", -1, 0, tile)
	FurnX.shower(R, "Shower", P(7.7, 0.55), 0, 0.9, C("#C9CDD2"), C(tile))
	FurnX.toilet(R, "Toilet", P(6.95, 0.35), 0)
	FurnX.vanity(R, "Vanity", P(6.2, 0.3), 0, 0.7, _l("wood"), C("#C9CDD2"), false)
	FurnX.round_mirror(R, P(6.2, 0.02, 1.5), 0, C("#C9CDD2"), 0.24)
	towels(5.67, 1.0, 90)
	bath_mat(6.8, 1.4)
	# cuisine bois clair compacte
	kitchen(9.35, 0.34, 0, {"len": 2.2, "body": "#CDA978", "style": "modern", "fridge": "steel", "upper": true, "hood": true, "top": "quartz", "metal": "#2E2A2A"})
	# salle de jeu : poste RGB localisé, panneaux acoustiques, pouf
	wall(6.6, 5.6, 6.6, 9.0, Vector2(1, 0), "full", 0.6, 0)
	wall(6.6, 5.6, 10.5, 5.6, Vector2(0, 1), "full")
	var rgb := R.fav_primary
	var rgb2 := R.fav_accent
	FurnX.gaming_setup(R, "Gaming", P(8.6, 6.05), 0, rgb, rgb2)
	_mount(FurnX.acoustic(R, P(8.6, 5.67, 1.65), 0, 4, 2, C("#3A3640"), rgb.darkened(0.45)))
	led_on(6.8, 10.4, 5.68, 2.05, rgb)
	FurnX.beanbag(R, "Extra_beanbag", P(9.8, 8.3), rgb2.darkened(0.2))
	glow(8.6, 7.0, 1.4, "#9FA8FF", 0.5, 3.0)
	# salon : canapé crème, tapis vert, repas au sol, genkan
	rug(2.4, 7.0, 2.6, 1.8, "geo", "#5E8A5A", "#EFE6D8", "#2F6F6B")
	sofa(2.4, 5.95, 0, {"kind": "modular", "len": 2.0, "color": "#EFE6D8", "cushion": "#9DAE8E", "cushion2": "#2F6F6B"})
	tv(2.9, 8.6, 180, 1.5)
	FurnX.low_table(R, "Dining", P(5.1, 7.4), 0, _l("wood"), C("#9DAE8E"), C("#EFE6D8"))
	FurnX.shoe_rack(R, "ShoeRack", P(0.3, 7.05), 90, _l("wood"))
	_floor_patch(Rect2(R.bx, R.bz + 7.55, 1.2, 1.3), "tile:square:#BDB6AA:#A9A296:0.5")
	plant(6.05, 3.6, "snake", 0.9)
	pend(5.1, 7.4, "rattan")
	glow(3.2, 7.0, 2.2, "#FFC27A", 0.55, 3.6)


static func _new_york() -> void:
	# chambre vitrée autour du lit (verrière noire)
	wall(0.0, 2.7, 2.45, 2.7, Vector2(0, -1), "glass", 1.95, 2)
	wall(2.45, 0.0, 2.45, 2.7, Vector2(-1, 0), "glass")
	# cuisine vert forêt le long du mur gauche, salle à manger crème
	kitchen(0.34, 6.15, 90, {"len": 3.0, "body": "#2F4A38", "top": "marble", "metal": "#C9A45C", "style": "luxe", "fridge": "steel", "upper": true, "hood": true, "tile": "#F2EDE4"})
	rug(2.55, 6.6, 2.2, 2.6, "geo", "#2E2A2A", "#E8D9B8", "#C9A45C")
	FurnX.dining(R, "Dining", P(2.55, 6.6), 90, {"seats": 6, "chair": "upholstered", "seat": "#EFE6D6", "wood": "#5E3A24", "flowers": "#F2F0E8"})
	pend(2.55, 6.6, "glass")
	# salon : velours vert, tapis Art déco, lampe arc
	rug(8.9, 1.75, 3.2, 2.4, "geo", "#2E2A2A", "#D9C9AE", "#C9A45C")
	sofa(8.9, 0.6, 0, {"kind": "straight", "len": 2.4, "color": "#2F5A43", "mat": "velvet", "cushion": "#D9C9AE", "cushion2": "#C9A45C"})
	ctable(8.9, 1.85, "round_marble", "#F2F0E8")
	chair(7.35, 2.65, 60, {"kind": "boucle", "color": "#EFE6D8"})
	lamp(10.6, 0.5, -90, "arc")
	# cinéma privé : écran, rideaux, fauteuils bordeaux
	wall(7.2, 5.0, 11.0, 5.0, Vector2(0, 1), "full")
	wall(7.2, 5.0, 7.2, 9.5, Vector2(1, 0), "full", 0.6, -1)
	var sw := FurnX.screen_wall(R, "Screen", P(9.1, 5.1), 0, 3.0, C("#8C1E2A"))
	_mount(sw)
	FurnX.cinema_seats(R, "Seats", P(9.1, 6.7), 0, 2, 3, C("#7A1E2A"))
	glow(9.1, 7.6, 2.0, "#FFB070", 0.4, 3.2)
	# salle de bain : baignoire îlot, miroir doré
	var tile := "#F1ECE4"
	wall(3.6, 6.4, 3.6, 9.5, Vector2(1, 0), "full", 2.45, 1, tile)
	wall(3.6, 6.4, 7.2, 6.4, Vector2(0, 1), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(5.6, 7.45), 0, "free", Furn.BRASS)
	vanity(4.55, 6.7, 0, 1.0)
	FurnX.toilet(R, "Toilet", P(6.85, 8.5), -90)
	towels(3.67, 7.6, 90)
	bath_mat(5.6, 8.35)
	plant(6.8, 6.85, "snake", 0.7)
	glow(5.4, 7.6, 2.0, "#FFE2B0", 0.45, 3.0)
	for u in [3.7, 6.2]:
		Furn.sconce(R, P(u, 0.03, 2.0), 0)


static func _sydney() -> void:
	# chambre derrière des claustras coulissants
	wall(6.2, 0.0, 6.2, 3.6, Vector2(1, 0), "slat", 2.9, 2)
	wall(6.2, 3.6, 9.6, 3.6, Vector2(0, -1), "slat")
	wall(9.6, 0.0, 9.6, 3.6, Vector2(-1, 0), "slat")
	Furn.nightstand(R, "Nightstand", P(6.85, 0.3), 0, _l("wood"), C("#F2C98A"))
	art_on(7.9, 0.03, 1.75, 0, 1.0, 0.5, "sea")
	rug(7.9, 1.6, 2.6, 2.0, "jute", "#E9DCC6", "#C9B08A", "#F4EBDD")
	pend(7.9, 1.3, "rattan")
	plant(9.2, 3.2, "palm", 0.8)
	# cuisine sauge, salle à manger en rotin
	kitchen(11.05, 0.34, 0, {"len": 2.8, "body": "#A7B79A", "style": "modern", "fridge": "steel", "upper": false, "hood": true, "top": "wood", "metal": "#C9A45C"})
	FurnX.dining(R, "Dining", P(10.75, 5.0), 0, {"seats": 4, "kind": "round", "chair": "rattan", "wood": "#C9A06A", "flowers": "#B48CD8"})
	pend(10.75, 5.0, "rattan")
	# terrasse panoramique : baies coulissantes, garde-corps vitré, parasol, transats
	wall(9.0, 6.4, 12.5, 6.4, Vector2(0, 1), "french", 1.9, 2)
	wall(9.0, 6.4, 9.0, 10.0, Vector2(1, 0), "french", 1.6, 2)
	FurnX.railing(R, P(9.0, 9.95), P(12.5, 9.95), "glass")
	FurnX.railing(R, P(12.45, 6.4), P(12.45, 9.95), "glass")
	FurnX.lounger(R, "Lounger", P(10.3, 8.55), 0, C("#F2EEE6"))
	FurnX.lounger(R, "Lounger", P(11.6, 8.55), 0, C("#A9BCA0"))
	FurnX.parasol(R, "Extra_parasol", P(10.95, 7.6), C("#D88A6A"), C("#F7F4EE"))
	FurnX.palm(R, P(9.5, 9.45), 2.2)
	FurnX.bush(R, P(12.05, 6.95), C("#B48CD8"), 0.9)
	# salon : canapé crème d'angle, coussins sauge, fauteuil en rotin
	rug(6.4, 7.2, 3.0, 2.2, "jute", "#EDE3D2", "#C9B08A", "#F4EBDD")
	sofa(6.3, 6.0, 0, {"kind": "corner", "len": 2.4, "color": "#F3EEE6", "cushion": "#A9BCA0", "cushion2": "#D88A6A"})
	ctable(6.1, 7.25, "oval_wood", "#B48CD8")
	tv(6.3, 9.6, 180)
	chair(8.3, 7.6, -90, {"kind": "rattan", "color": "#C9A26A"})
	plant(4.7, 9.55, "monstera")
	# salle de bain avant-gauche : baignoire, vasque, WC
	var tile := "#F4F0E8"
	wall(0.0, 6.6, 4.2, 6.6, Vector2(0, 1), "full", 3.55, 1, tile)
	wall(4.2, 6.6, 4.2, 10.0, Vector2(-1, 0), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(0.45, 8.6), 90, "built", _metal_bath(), C("#ECE6DC"))
	vanity(1.7, 6.9, 0, 0.9)
	FurnX.toilet(R, "Toilet", P(3.85, 9.3), -90)
	bath_mat(2.2, 8.4)
	plant(3.7, 7.95, "snake", 0.7)
	glow(2.2, 8.3, 2.0, "#FFE2B0", 0.45, 3.0)
	# coin studio : fauteuil en rotin
	chair(0.8, 0.85, 40, {"kind": "rattan", "color": "#C9A26A"})
	lamp(0.35, 1.7, 0, "rattan")
	glow(6.3, 7.2, 2.3, "#FFC27A", 0.5, 3.6)


static func _miami() -> void:
	# chambre 1 (fond) : lit corail
	wall(6.4, 0.0, 6.4, 4.0, Vector2(1, 0), "full", 3.1, 1)
	wall(6.4, 4.0, 10.2, 4.0, Vector2(0, -1), "full")
	wall(10.2, 0.0, 10.2, 4.0, Vector2(-1, 0), "full")
	Furn.nightstand(R, "Nightstand", P(7.25, 0.3), 0, _l("wood"), C("#F2C98A"))
	art_on(8.3, 0.03, 1.8, 0, 1.0, 0.55, "flamingo")
	rug(8.3, 1.7, 2.6, 2.0, "stripes", "#F2E6D6", "#F08A74", "#A8C3A0")
	pend(8.3, 1.3, "rattan")
	plant(9.75, 3.55, "palm", 0.8)
	# cuisine sauge, salle à manger en rotin
	kitchen(12.1, 0.34, 0, {"len": 3.6, "body": "#A8C3A0", "style": "modern", "fridge": "steel", "upper": true, "hood": true, "top": "quartz", "metal": "#C9A45C"})
	FurnX.dining(R, "Dining", P(12.1, 4.7), 0, {"seats": 4, "kind": "round", "chair": "rattan", "wood": "#C9A06A", "flowers": "#F28CA0"})
	pend(12.1, 4.7, "rattan")
	# salon : canapé arrondi crème, coussins corail et sauge
	rug(7.3, 7.0, 3.2, 2.2, "stripes", "#F2E6D6", "#F08A74", "#E9DCC6")
	sofa(7.3, 6.35, 0, {"kind": "curved", "len": 2.6, "color": "#F2E6D6", "cushion": "#F08A74", "cushion2": "#A8C3A0"})
	ctable(7.3, 7.35, "round_marble", "#F28CA0")
	chair(5.2, 7.2, 60, {"kind": "rattan", "color": "#C9A26A"})
	# chambre 2 (avant-gauche) : lit sauge
	wall(0.0, 8.0, 4.2, 8.0, Vector2(0, 1), "full", 3.55, 1)
	Furn.bed(R, "GuestBed", P(1.1, 10.0), 90, {"w": 1.4, "frame": "wood", "wood": "#C9A06A", "duvet": "#A8C3A0", "throw": "#F08A74", "head": "#E9DCC6"})
	Furn.nightstand(R, "Nightstand", P(0.3, 8.95), 90, _l("wood"), C("#F2C98A"))
	art_on(0.02, 10.0, 1.75, 90, 0.9, 0.5, "sunset")
	plant(3.7, 11.5, "bird", 0.9)
	# salle de bain : baignoire îlot, vasque, WC
	var tile := "#F7F2EA"
	wall(4.2, 8.0, 4.2, 12.0, Vector2(1, 0), "full", -1, 0, tile)
	wall(4.2, 8.4, 7.4, 8.4, Vector2(0, 1), "full", 0.6, 0, tile)
	wall(7.4, 8.4, 7.4, 12.0, Vector2(-1, 0), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(5.95, 10.65), 0, "free", Furn.BRASS)
	vanity(6.5, 8.7, 0, 0.8)
	FurnX.toilet(R, "Toilet", P(4.55, 11.35), 90)
	towels(4.27, 10.3, 90)
	glow(5.8, 10.2, 2.0, "#FFE2B0", 0.45, 3.0)
	# piscine, terrasse, transats, parasols rayés, palmiers
	FurnX.pool(R, "Pool", P(10.4, 9.6), Vector2(4.0, 2.0), C("#F08A74"))
	FurnX.lounger(R, "Lounger", P(9.2, 11.35), 90, C("#F2EEE6"))
	FurnX.lounger(R, "Lounger", P(11.2, 11.35), 90, C("#F08A74"))
	FurnX.parasol(R, "Extra_parasol", P(10.2, 11.15), C("#F08A74"), C("#F7F4EE"))
	FurnX.bistro_set(R, "TerraceTable", P(11.8, 7.0), 0, "rattan")
	FurnX.parasol(R, "Extra_parasol", P(13.0, 7.0), C("#7FC4C0"), C("#F7F4EE"))
	FurnX.railing(R, P(7.4, 11.95), P(14.0, 11.95), "glass")
	FurnX.railing(R, P(13.95, 6.0), P(13.95, 11.95), "glass")
	FurnX.palm(R, P(13.35, 9.0), 2.6)
	FurnX.palm(R, P(8.0, 8.6), 2.3)
	FurnX.bush(R, P(13.35, 11.3), C("#F28CA0"))
	FurnX.bush(R, P(10.6, 6.35), C("#F2C230"), 0.8)
	# coin studio
	chair(0.8, 0.85, 40, {"kind": "rattan", "color": "#C9A26A"})
	glow(7.3, 7.0, 2.3, "#FFC27A", 0.5, 3.6)


static func _london() -> void:
	# cuisine vert foncé, laiton ; salle à manger
	kitchen(9.0, 0.34, 0, {"len": 4.0, "body": "#2F4A3A", "style": "luxe", "top": "marble", "metal": "#C9A45C", "fridge": "steel", "upper": true, "hood": true})
	rug(9.0, 4.9, 2.8, 2.4, "persian", "#6E2E26", "#D9C3A0", "#2E3A55")
	FurnX.dining(R, "Dining", P(9.0, 4.9), 0, {"seats": 6, "chair": "upholstered", "seat": "#2E4F3A", "wood": "#4E3322", "flowers": "#F2F0E8"})
	pend(9.0, 4.9, "glass")
	# bibliothèque : cheminée, rayonnages, fauteuils cuir
	Furn.fireplace(R, "Fireplace", P(13.0, 0.25), 0, "stone")
	Furn.bookshelf(R, "Extra_shelf", P(11.65, 0.2), 0, 1.1, 2.4, _l("wood"))
	Furn.bookshelf(R, "Extra_shelf", P(14.35, 0.2), 0, 1.1, 2.4, _l("wood"))
	rug(13.0, 2.3, 3.2, 2.4, "persian", "#8C2E26", "#E8D9B8", "#2E3A55")
	chair(11.9, 2.4, 90, {"kind": "wing", "color": "#7A4A2E"})
	chair(14.1, 2.4, -90, {"kind": "club", "color": "#7A4A2E"})
	ctable(13.0, 2.45, "oval_wood", "#F2F0E8")
	lamp(14.55, 4.0, 0, "tripod")
	glow(13.0, 1.4, 1.6, "#FFB070", 0.55, 3.4)
	# salon : Chesterfield vert, tapis persan, bibliothèque murale
	rug(2.2, 8.0, 3.2, 2.4, "persian", "#9E3B2E", "#E8D9B8", "#2E3A55")
	sofa(2.2, 6.9, 0, {"kind": "chesterfield", "len": 2.3, "color": "#2E4F3A", "mat": "velvet"})
	ctable(2.2, 8.0, "rect_wood", "#F2F0E8")
	tv(2.2, 9.65, 180)
	Furn.bookshelf(R, "Extra_shelf", P(0.2, 10.75), 90, 1.4, 2.2, _l("wood"))
	chair(3.85, 7.6, -100, {"kind": "wing", "color": "#7A4A2E"})
	lamp(0.4, 6.4, 0, "arc")
	# salle de bain : damier noir et blanc, baignoire îlot, robinets dorés
	var tile := "#F2EDE4"
	wall(4.6, 8.6, 4.6, 13.0, Vector2(1, 0), "full", 0.6, 0, tile)
	wall(4.6, 8.6, 9.4, 8.6, Vector2(0, 1), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(7.0, 10.7), 0, "free", Furn.BRASS)
	vanity(6.4, 8.9, 0, 1.0)
	FurnX.shower(R, "Shower", P(8.85, 9.15), -90, 0.9, Furn.BRASS, C(tile))
	FurnX.toilet(R, "Toilet", P(9.05, 12.2), -90)
	towels(4.67, 10.4, 90)
	bath_mat(7.0, 11.6)
	glow(7.0, 10.8, 2.0, "#FFE2B0", 0.45, 3.2)
	# cinéma : rideaux rouges, gradins
	wall(9.4, 7.6, 15.0, 7.6, Vector2(0, 1), "full")
	wall(9.4, 7.6, 9.4, 13.0, Vector2(1, 0), "full", 0.55, -1)
	var sw := FurnX.screen_wall(R, "Screen", P(12.2, 7.7), 0, 3.6, C("#8C1E2A"))
	_mount(sw)
	FurnX.cinema_seats(R, "Seats", P(12.2, 9.5), 0, 2, 4, C("#8C1E2A"))
	glow(12.2, 10.0, 2.0, "#FFB070", 0.4, 3.4)
	for u in [3.2, 6.2]:
		Furn.sconce(R, P(u, 0.03, 2.1), 0)


static func _dubai() -> void:
	# suite parentale : mur en noyer, lit large
	wall(6.6, 0.0, 6.6, 4.2, Vector2(1, 0), "full", 3.2, 1)
	wall(6.6, 4.2, 10.6, 4.2, Vector2(0, -1), "full")
	wall(10.6, 0.0, 10.6, 4.2, Vector2(-1, 0), "full")
	MK.add(R, MK.rounded_box(Vector3(3.0, 2.5, 0.04), 0.01), Furn.wood(C("#6E4A32")), P(8.6, 0.03, 1.3), Vector3.ZERO, Vector3.ONE, false)
	for k in 7:
		MK.add(R, MK.rounded_box(Vector3(0.02, 2.5, 0.05), 0.005), MK.mat(Furn.BRASS, "metal"), P(7.25 + k * 0.45, 0.04, 1.3), Vector3.ZERO, Vector3.ONE, false)
	Furn.nightstand(R, "Nightstand", P(7.3, 0.3), 0, C("#6E4A32"), C("#F2C98A"))
	rug(8.6, 1.9, 3.0, 2.2, "geo", "#EEE4D4", "#C9A45C", "#D8C3A0")
	pend(7.3, 0.35, "glass")
	pend(9.9, 0.35, "glass")
	# cuisine haut de gamme : marbre, îlot noyer
	kitchen(12.3, 0.34, 0, {"len": 3.4, "body": "#F3EFE8", "top": "marble", "metal": "#C9A45C", "style": "luxe", "fridge": "steel", "upper": true, "hood": true})
	FurnX.island(R, "Island", P(12.3, 2.15), 0, {"len": 1.8, "body": "#6E4A32", "top": "marble", "stool": "leather"})
	FurnX.dining(R, "Dining", P(12.3, 4.95), 0, {"seats": 6, "chair": "upholstered", "seat": "#EEE4D4", "wood": "#6E4A32", "flowers": "#F2F0E8"})
	pend(12.3, 4.95, "glass")
	# salon panoramique
	rug(7.3, 6.9, 3.4, 2.2, "geo", "#EEE4D4", "#C9A45C", "#D8C3A0")
	sofa(7.3, 6.0, 0, {"kind": "modular", "len": 2.8, "color": "#EEE4D4", "cushion": "#C9A45C", "cushion2": "#D8C3A0"})
	ctable(7.2, 7.1, "round_marble", "#F2F0E8")
	chair(4.85, 6.8, 80, {"kind": "boucle", "color": "#EFE6D8"})
	lamp(9.45, 5.8, 0, "arc")
	# salle de bain marbre : baignoire, double vasque, WC
	var tile := "#E9E1D6"
	wall(0.0, 7.4, 4.0, 7.4, Vector2(0, 1), "full", 3.35, 1, tile)
	wall(4.0, 7.4, 4.0, 11.0, Vector2(-1, 0), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(0.45, 9.2), 90, "built", Furn.BRASS, C("#E9E1D6"))
	vanity(1.7, 7.7, 0, 1.2)
	FurnX.toilet(R, "Toilet", P(3.65, 10.4), -90)
	bath_mat(2.2, 9.3)
	glow(2.0, 9.2, 2.0, "#FFE2B0", 0.45, 3.0)
	# piscine à débordement, transats, palmiers en jardinière
	FurnX.pool(R, "Pool", P(10.8, 9.15), Vector2(4.0, 1.8), C("#C9A45C"))
	FurnX.lounger(R, "Lounger", P(7.85, 9.4), 0, C("#EEE4D4"))
	FurnX.lounger(R, "Lounger", P(13.5, 8.95), 0, C("#EEE4D4"))
	FurnX.railing(R, P(7.4, 10.95), P(14.0, 10.95), "glass")
	FurnX.railing(R, P(13.95, 6.6), P(13.95, 10.95), "glass")
	FurnX.palm(R, P(13.5, 7.0), 2.4)
	FurnX.palm(R, P(13.55, 10.5), 2.2)
	chair(0.8, 0.85, 40, {"kind": "boucle", "color": "#EFE6D8"})
	glow(7.3, 6.9, 2.3, "#FFD9A0", 0.5, 3.6)


static func _tokyo() -> void:
	# chambre derrière des shoji, futon bas
	wall(7.0, 0.0, 7.0, 4.2, Vector2(1, 0), "shoji", 3.3, 2)
	wall(7.0, 4.2, 11.0, 4.2, Vector2(0, -1), "shoji")
	wall(11.0, 0.0, 11.0, 4.2, Vector2(-1, 0), "shoji")
	Furn.nightstand(R, "Nightstand", P(7.75, 0.3), 0, _l("wood"), C("#F7EFDF"), false)
	art_on(9.0, 0.03, 1.75, 0, 1.0, 0.5, "sea")
	pend(9.0, 1.3, "glass")
	plant(10.6, 3.8, "snake", 0.8)
	# cuisine bois clair, salle à manger
	kitchen(13.0, 0.34, 0, {"len": 3.8, "body": "#CDA978", "style": "modern", "fridge": "steel", "upper": true, "hood": true, "top": "quartz", "metal": "#2E2A2A"})
	FurnX.dining(R, "Dining", P(13.0, 4.7), 0, {"seats": 4, "chair": "spindle", "wood": _l("wood"), "flowers": "#F2B8C6"})
	pend(13.0, 4.7, "glass")
	# salon minimaliste
	rug(7.6, 7.2, 3.0, 1.8, "stripes", "#D9CDB6", "#B8B2A6", "#3E6E8A")
	sofa(7.6, 6.35, 0, {"kind": "straight", "len": 2.4, "color": "#B8B2A6", "cushion": "#3E6E8A", "cushion2": "#EFE6D8"})
	ctable(7.6, 7.35, "rect_wood", "#F2B8C6")
	# jardin zen intérieur
	FurnX.zen(R, P(2.2, 10.75), Vector2(3.6, 3.6))
	plant(0.45, 8.85, "snake", 1.1, "#3A3532")
	plant(3.95, 12.6, "snake", 1.0, "#3A3532")
	# salle de bain : bain en bois, douche, vasque
	var tile := "#E9E6E0"
	wall(4.4, 9.0, 4.4, 13.0, Vector2(1, 0), "full", -1, 0, tile)
	wall(4.4, 9.0, 8.6, 9.0, Vector2(0, 1), "full", 0.7, 0, tile)
	FurnX.tub(R, "Tub", P(7.6, 9.5), 0, "wood", C("#C9CDD2"))
	vanity(6.35, 9.3, 0, 0.8)
	FurnX.shower(R, "Shower", P(4.95, 12.45), 0, 0.9, C("#2A2624"), C(tile))
	FurnX.toilet(R, "Toilet", P(8.25, 11.8), -90)
	bath_mat(6.4, 10.8)
	glow(6.4, 10.8, 2.0, "#FFE2B0", 0.45, 3.0)
	# salle de jeu et salle de montage
	wall(8.6, 8.0, 15.0, 8.0, Vector2(0, 1), "full")
	wall(8.6, 8.0, 8.6, 13.0, Vector2(1, 0), "full", 0.5, 0)
	wall(11.8, 8.0, 11.8, 13.0, Vector2(1, 0), "shoji", 2.6, 2)
	var rgb := R.fav_primary
	FurnX.gaming_setup(R, "Gaming", P(10.65, 8.45), 0, rgb, R.fav_accent)
	_mount(FurnX.acoustic(R, P(10.65, 8.07, 1.7), 0, 4, 2, C("#3A3640"), rgb.darkened(0.45)))
	led_on(8.8, 11.7, 8.08, 2.05, rgb)
	FurnX.beanbag(R, "Extra_beanbag", P(9.4, 12.2), R.fav_accent.darkened(0.2))
	FurnX.edit_desk(R, "EditDesk", P(13.4, 8.5), 0, _l("wood"))
	_mount(FurnX.acoustic(R, P(13.4, 8.07, 1.75), 0, 3, 1, C("#4A4650"), C("#3E6E8A")))
	FurnX.softbox(R, P(14.6, 11.6), -135)
	glow(11.8, 10.5, 1.6, "#A8B4FF", 0.45, 3.4)
	glow(7.6, 7.0, 2.3, "#FFD9A0", 0.5, 3.6)


static func _los_angeles() -> void:
	# suite parentale
	wall(7.0, 0.0, 7.0, 4.4, Vector2(1, 0), "full", 3.4, 1)
	wall(7.0, 4.4, 11.0, 4.4, Vector2(0, -1), "full")
	wall(11.0, 0.0, 11.0, 4.4, Vector2(-1, 0), "full")
	Furn.nightstand(R, "Nightstand", P(7.8, 0.3), 0, _l("wood"), C("#F2C98A"))
	art_on(9.0, 0.03, 1.85, 0, 1.2, 0.6, "sunset")
	rug(9.0, 2.0, 3.0, 2.2, "geo", "#E9DCC6", "#C8603A", "#F4EBDD")
	pend(9.0, 1.4, "glass")
	plant(10.6, 4.0, "palm", 0.8)
	# cuisine et salle à manger
	kitchen(13.5, 0.34, 0, {"len": 4.6, "body": "#F2EDE4", "top": "marble", "metal": "#C9A45C", "style": "luxe", "fridge": "steel", "upper": true, "hood": true})
	FurnX.island(R, "Island", P(13.5, 2.2), 0, {"len": 2.2, "body": "#6E4A32", "top": "marble", "stool": "leather"})
	FurnX.dining(R, "Dining", P(13.5, 4.95), 0, {"seats": 6, "chair": "upholstered", "seat": "#E9DCC6", "wood": "#6E4A32", "flowers": "#F2F0E8"})
	pend(13.5, 4.95, "glass")
	# chambre d'amis
	wall(0.0, 6.4, 4.2, 6.4, Vector2(0, 1), "full", 3.6, 1)
	wall(4.2, 6.4, 4.2, 9.6, Vector2(-1, 0), "full")
	wall(0.0, 9.6, 4.2, 9.6, Vector2(0, -1), "full")
	Furn.bed(R, "GuestBed", P(1.1, 8.0), 90, {"w": 1.4, "frame": "upholstered", "head": "#E9DCC6", "duvet": "#BFE2EA", "throw": "#C8603A"})
	Furn.nightstand(R, "Nightstand", P(0.3, 6.95), 90, _l("wood"), C("#F2C98A"))
	art_on(0.02, 8.0, 1.75, 90, 0.9, 0.5, "sunset")
	plant(3.75, 9.15, "fig", 0.8)
	# galerie des trophées : hall d'entrée ouvert sur le salon
	for k in 3:
		FurnX.trophy_plinth(R, P(1.3 + k * 1.1, 9.95), [C("#FFD45C"), C("#C9CDD2"), C("#E8A23A")][k], 0.95)
	art_on(0.02, 11.4, 1.7, 90, 1.2, 0.8, "abstract")
	plant(0.45, 10.0, "bird", 1.0)
	rug(2.6, 12.0, 2.6, 1.8, "geo", "#EFE8DE", "#C9A45C", "#C8603A")
	glow(2.6, 11.2, 2.4, "#FFE2B0", 0.5, 3.2)
	# salon
	rug(7.4, 7.7, 3.8, 2.6, "geo", "#E9DCC6", "#C8603A", "#F4EBDD")
	sofa(7.4, 6.6, 0, {"kind": "corner", "len": 3.0, "color": "#F2E6D6", "cushion": "#C8603A", "cushion2": "#BFE2EA"})
	ctable(7.2, 7.8, "round_marble", "#F2F0E8")
	tv(7.0, 9.3, 180, 1.8)
	chair(10.3, 7.9, -90, {"kind": "boucle", "color": "#EFE6D8"})
	# studio musique et montage
	FurnX.piano(R, "Extra_piano", P(12.4, 6.75), 0)
	FurnX.guitar(R, "Extra_guitar", P(11.85, 8.9), 30, C("#C8603A"))
	FurnX.amp(R, P(12.9, 9.15), 0)
	FurnX.edit_desk(R, "EditDesk", P(14.6, 6.55), 0, _l("wood"))
	FurnX.softbox(R, P(15.6, 9.0), -135)
	# cinéma (passage depuis le hall)
	wall(5.4, 9.6, 8.6, 9.6, Vector2(0, 1), "full")
	wall(5.4, 9.6, 5.4, 14.0, Vector2(1, 0), "full", 1.2, -1)
	var sw := FurnX.screen_wall(R, "Screen", P(7.0, 9.7), 0, 2.8, C("#2A2228"))
	_mount(sw)
	FurnX.cinema_seats(R, "Seats", P(7.0, 11.4), 0, 2, 3, C("#3A2E2C"))
	glow(7.0, 12.0, 2.0, "#FFB070", 0.4, 3.2)
	# salle de bain (porte côté salon)
	var tile := "#EFE8DE"
	wall(8.6, 10.2, 8.6, 14.0, Vector2(1, 0), "full", -1, 0, tile)
	wall(8.6, 10.2, 11.6, 10.2, Vector2(0, 1), "full", 0.7, 0, tile)
	wall(11.6, 10.2, 11.6, 14.0, Vector2(-1, 0), "full", -1, 0, tile)
	FurnX.tub(R, "Tub", P(10.35, 12.95), 0, "free", Furn.BRASS)
	vanity(10.55, 10.5, 0, 1.0)
	FurnX.toilet(R, "Toilet", P(11.25, 11.75), -90)
	towels(8.67, 11.8, 90)
	glow(10.1, 12.0, 2.0, "#FFE2B0", 0.45, 3.0)
	# piscine, jardin paysager, palmiers
	FurnX.pool(R, "Pool", P(14.1, 11.2), Vector2(3.0, 2.0), C("#C8603A"))
	FurnX.lounger(R, "Lounger", P(13.2, 13.4), 90, C("#F2EEE6"))
	FurnX.lounger(R, "Lounger", P(15.0, 13.4), 90, C("#BFE2EA"))
	FurnX.parasol(R, "Extra_parasol", P(14.1, 13.45), C("#C8603A"), C("#F7F4EE"))
	FurnX.palm(R, P(15.7, 9.95), 2.8)
	FurnX.palm(R, P(12.0, 13.6), 2.5)
	FurnX.bush(R, P(15.75, 12.6), C("#F28CA0"))
	FurnX.railing(R, P(11.6, 13.95), P(16.0, 13.95), "glass")
	chair(0.8, 0.85, 40, {"kind": "boucle", "color": "#EFE6D8"})
	glow(7.4, 7.6, 2.4, "#FFD9A0", 0.5, 3.8)
