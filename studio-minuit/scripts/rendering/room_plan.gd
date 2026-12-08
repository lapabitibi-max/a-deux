class_name RoomPlan
extends RefCounted
## Plan intérieur des grands logements : le studio occupe le coin arrière-gauche,
## les autres pièces (salon, cuisine, salle de bain, piscine…) se répartissent
## autour, séparées par des murets bas avec passages (vue « maison de poupée »).
## Chaque logement a sa propre liste de pièces ; chaque pièce a son sol et son mobilier.

const PLANS := {
	"modern_apartment": ["kitchen", "living", "bath"],
	"creative_loft": ["music", "living", "kitchen"],
	"paris_apartment": ["salon", "kitchen", "terrace"],
	"seoul_studio": ["gaming", "podcast", "kitchen"],
	"luxury_condo": ["living", "gaming", "kitchen", "bath"],
	"sydney_house": ["living", "kitchen", "terrace", "bath"],
	"pool_villa": ["living", "kitchen", "pool", "bedroom", "bath"],
	"manor": ["library", "salon", "cinema", "dining", "bath"],
	"penthouse": ["cinema", "living", "kitchen", "terrace"],
	"future_villa": ["holo", "gaming", "pool", "kitchen", "bedroom"],
	"celebrity_estate": ["cinema", "living", "pool", "garden", "kitchen", "bedroom"],
	"creator_house": ["podcast", "living", "garden", "kitchen"],
}
const OUTDOOR := ["pool", "terrace", "garden"]
const WALL_H := 0.95
const DOOR := 1.1


## Découpe du logement : dimensions du studio et liste des pièces.
static func plan(home: String, W: float, D: float) -> Dictionary:
	var bx := -W / 2.0
	var bz := -D / 2.0
	var kinds: Array = PLANS.get(home, [])
	var core := Rect2(bx, bz, W, D)
	if kinds.is_empty() or W < 8.5:
		return {"cw": W, "cd": D, "zones": [_zone("studio", "studio", core)]}
	var cw := clampf(snappedf(W * 0.52, 0.5), 6.5, 7.5)
	var cd := clampf(snappedf(D * 0.56, 0.5), 5.5, 6.8)
	core = Rect2(bx, bz, cw, cd)
	var rx := W / 2.0
	var fz := D / 2.0
	var rects: Array = [Rect2(bx + cw, bz, rx - bx - cw, cd), Rect2(bx, bz + cd, cw, fz - bz - cd), Rect2(bx + cw, bz + cd, rx - bx - cw, fz - bz - cd)]
	if kinds.size() == 2:
		rects = [rects[0], Rect2(bx, bz + cd, W, fz - bz - cd)]
	elif kinds.size() == 1:
		rects = [Rect2(bx + cw, bz, rx - bx - cw, D)]
	# découpe la plus grande pièce tant qu'il manque des pièces
	while rects.size() < kinds.size():
		var bi := 0
		for i in rects.size():
			if (rects[i] as Rect2).get_area() > (rects[bi] as Rect2).get_area():
				bi = i
		var r: Rect2 = rects[bi]
		var a: Rect2
		var b: Rect2
		if r.size.x >= r.size.y:
			var hw := snappedf(r.size.x / 2.0, 0.25)
			a = Rect2(r.position, Vector2(hw, r.size.y))
			b = Rect2(r.position + Vector2(hw, 0), Vector2(r.size.x - hw, r.size.y))
		else:
			var hd := snappedf(r.size.y / 2.0, 0.25)
			a = Rect2(r.position, Vector2(r.size.x, hd))
			b = Rect2(r.position + Vector2(0, hd), Vector2(r.size.x, r.size.y - hd))
		rects[bi] = a
		rects.insert(bi + 1, b)
	# pièces extérieures (piscine, terrasse, jardin) vers l'avant-droite
	var order := range(rects.size())
	order.sort_custom(func(i, j): return (rects[i] as Rect2).end.y + (rects[i] as Rect2).end.x * 0.5 > (rects[j] as Rect2).end.y + (rects[j] as Rect2).end.x * 0.5)
	var out_k: Array = kinds.filter(func(k): return k in OUTDOOR)
	var in_k: Array = kinds.filter(func(k): return not k in OUTDOOR)
	var assign := {}
	for i in order:
		if not out_k.is_empty():
			assign[i] = out_k.pop_front()
	for i in rects.size():
		if not assign.has(i):
			assign[i] = in_k.pop_front()
	var zones: Array = [_zone("studio", "studio", core)]
	for i in rects.size():
		zones.append(_zone(str(assign[i]) + "_" + str(i), str(assign[i]), rects[i]))
	return {"cw": cw, "cd": cd, "zones": zones}


static func _zone(id: String, kind: String, r: Rect2) -> Dictionary:
	return {"id": id, "kind": kind, "rect": r, "center": Vector3(r.get_center().x, 0, r.get_center().y)}


# =================================================================== construction
static func build(room: Room, zones: Array) -> void:
	for z in zones:
		if str(z.kind) != "studio":
			_floor(room, z)
	_walls(room, zones)
	for z in zones:
		if str(z.kind) != "studio":
			_furnish(room, z)


## Sol propre à chaque pièce (carrelage, parquet, terrasse, gazon…).
static func _floor(room: Room, z: Dictionary) -> void:
	var r: Rect2 = z.rect
	var kind := str(z.kind)
	var mat: Material
	match kind:
		"kitchen", "dining":
			mat = Tex.tri_mat(Tex.floor_tex("tile", Color("#E9E1D2"), room.primary), 0.6, "gloss")
		"bath":
			mat = Tex.tri_mat(Tex.floor_tex("tile", Color("#CFE6F2"), room.primary), 0.45, "gloss")
		"pool":
			mat = Tex.tri_mat(Tex.floor_tex("tile", Color("#F4EEE4"), room.primary), 0.5, "gloss")
		"terrace":
			mat = Tex.tri_mat(Tex.floor_tex("wood", Color("#C79A6B"), room.primary), 0.7, "matte")
		"garden":
			mat = MK.mat(Color("#7CC86A"), "toon")
		"cinema", "gaming", "holo":
			mat = Tex.tri_mat(Tex.fabric_tex(Color("#2E2A4A"), Color("#3A3460")), 1.6, "soft")
		"library", "salon":
			mat = Tex.tri_mat(Tex.floor_tex("wood_dark", Color("#7A4E33"), room.primary), 0.55, "gloss")
		_:
			return
	MK.add(room, MK.rounded_box(Vector3(r.size.x - 0.02, 0.012, r.size.y - 0.02), 0.004, 1), mat, Vector3(r.get_center().x, 0.006, r.get_center().y), Vector3.ZERO, Vector3.ONE, false)


## Murets intérieurs avec passage au milieu ; garde-corps vitré côté extérieur.
static func _walls(room: Room, zones: Array) -> void:
	var W := room.W
	var D := room.D
	var wall := Color(str(room.style.wall)).lightened(0.08)
	var cap := Color(str(room.style.wall2)).lightened(0.25)
	for z in zones:
		var r: Rect2 = z.rect
		# bord droit (x = r.end.x) et bord avant (z = r.end.y) s'ils sont intérieurs
		if r.end.x < W / 2.0 - 0.05:
			var nb := _neighbor(zones, Vector2(r.end.x + 0.1, r.get_center().y), z)
			_segment(room, Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), wall, cap, _open(z, nb))
		if r.end.y < D / 2.0 - 0.05:
			var nb2 := _neighbor(zones, Vector2(r.get_center().x, r.end.y + 0.1), z)
			_segment(room, Vector3(r.position.x, 0, r.end.y), Vector3(r.end.x, 0, r.end.y), wall, cap, _open(z, nb2))


static func _neighbor(zones: Array, p: Vector2, self_z: Dictionary) -> Dictionary:
	for z in zones:
		if z != self_z and (z.rect as Rect2).has_point(p):
			return z
	return {}


static func _open(a: Dictionary, b: Dictionary) -> bool:
	return str(a.get("kind", "")) in OUTDOOR or str(b.get("kind", "")) in OUTDOOR


static func _segment(room: Room, p0: Vector3, p1: Vector3, wall: Color, cap: Color, glass: bool) -> void:
	var along_x := absf(p1.x - p0.x) > absf(p1.z - p0.z)
	var length := (p1 - p0).length()
	if length < 0.6:
		return
	# passage centré ; segment trop court : laissé ouvert
	var parts: Array = []
	if length < DOOR + 1.0:
		return
	var half := (length - DOOR) / 2.0
	parts.append([0.0, half])
	parts.append([half + DOOR, length])
	var dir := (p1 - p0).normalized()
	for pr in parts:
		var a: float = pr[0]
		var b: float = pr[1]
		var seg_l: float = b - a
		var c := p0 + dir * (a + seg_l / 2.0)
		var size := Vector3(seg_l, WALL_H, 0.12) if along_x else Vector3(0.12, WALL_H, seg_l)
		if glass:
			var gs := Vector3(seg_l, 0.95, 0.03) if along_x else Vector3(0.03, 0.95, seg_l)
			MK.add(room, MK.rounded_box(gs, 0.01, 1), MK.mat(Color(0.75, 0.9, 1.0, 0.28), "alpha"), c + Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
			var rail := Vector3(seg_l, 0.05, 0.06) if along_x else Vector3(0.06, 0.05, seg_l)
			MK.add(room, MK.rounded_box(rail, 0.02, 1), MK.mat(Color("#E8E2F0"), "metal"), c + Vector3(0, 1.0, 0))
			var n_posts := int(seg_l / 0.9) + 1
			for k in n_posts + 1:
				var pp := p0 + dir * (a + seg_l * k / float(maxi(1, n_posts)))
				MK.add(room, MK.cyl_mesh(0.025, 0.025, 1.0, 8), MK.mat(Color("#E8E2F0"), "metal"), pp + Vector3(0, 0.5, 0))
		else:
			MK.add(room, MK.rounded_box(size, 0.03), MK.mat(wall, "soft"), c + Vector3(0, WALL_H / 2.0, 0))
			var cs := Vector3(seg_l + 0.04, 0.05, 0.18) if along_x else Vector3(0.18, 0.05, seg_l + 0.04)
			MK.add(room, MK.rounded_box(cs, 0.02, 1), MK.mat(cap, "soft"), c + Vector3(0, WALL_H + 0.025, 0))
		room._blk(c.x, c.z, size.x + 0.1, size.z + 0.1)


# =================================================================== mobilier par pièce
static func _furnish(room: Room, z: Dictionary) -> void:
	var r: Rect2 = z.rect
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var back := r.position.y + 0.45          # côté arrière de la pièce
	var on_wall := absf(r.position.y - room.bz) < 0.01
	match str(z.kind):
		"living":
			_rug(room, c + Vector3(0, 0, 0.1), Vector2(minf(2.6, r.size.x - 0.6), minf(1.9, r.size.y - 0.8)), room.accent.lightened(0.35), room.primary.lightened(0.45))
			room._extra("sofa", Vector3(c.x, 0, back + 0.1))
			_coffee_table(room, Vector3(c.x, 0, back + 1.05))
			_tv_unit(room, Vector3(c.x, 0, minf(r.end.y - 0.4, back + 2.3)), 180.0)
			room._build_plant(Vector3(r.end.x - 0.4, 0, r.position.y + 0.4), 1.05)
		"kitchen":
			_kitchen(room, r, on_wall)
		"dining":
			_dining(room, c, 6)
			_sideboard(room, Vector3(c.x, 0, r.position.y + 0.3), minf(1.8, r.size.x - 0.8))
		"bath":
			_bath(room, r, on_wall)
		"bedroom":
			_bedroom(room, r)
		"gaming":
			room._extra("gaming_room", Vector3(c.x, 0, back + 0.35))
			for k in 2:
				_beanbag(room, Vector3(c.x - 0.55 + k * 1.1, 0, back + 1.35), room.primary.lightened(0.1) if k == 0 else room.accent)
			if r.size.x > 2.6:
				_arcade(room, Vector3(r.end.x - 0.45, 0, r.end.y - 0.5))
		"cinema":
			_cinema(room, r)
		"library":
			room._extra("library", Vector3(c.x, 0, r.position.y + 0.25))
			_rug(room, c + Vector3(0, 0, 0.3), Vector2(minf(2.2, r.size.x - 0.6), minf(1.6, r.size.y - 1.0)), Color("#B5523B"), Color("#E7B66A"))
			room._extra("armchair", Vector3(c.x - 0.6, 0, c.z + 0.2))
			_floor_lamp(room, Vector3(c.x + 0.3, 0, c.z + 0.1))
		"salon":
			room._extra("fireplace", Vector3(c.x, 0, r.position.y + 0.25))
			_rug(room, c + Vector3(0, 0, 0.3), Vector2(minf(2.4, r.size.x - 0.6), minf(1.6, r.size.y - 1.0)), Color("#B5523B"), Color("#E7B66A"))
			room._extra("armchair", Vector3(c.x - 0.75, 0, c.z + 0.5))
			room._extra("armchair", Vector3(c.x + 0.75, 0, c.z + 0.5))
			if r.size.x > 3.2:
				room._extra("library", Vector3(r.end.x - 0.9, 0, r.end.y - 0.3))
		"podcast":
			room._extra("podcast_corner", Vector3(c.x, 0, c.z))
			if on_wall:
				for k in 3:
					MK.add(room, MK.rounded_box(Vector3(0.5, 0.5, 0.05), 0.04), MK.mat(room.accent.darkened(0.25) if k % 2 == 0 else room.primary.darkened(0.3), "soft"), Vector3(c.x - 0.6 + k * 0.6, 1.6, room.bz + 0.03))
			MK.add(room, MK.rounded_box(Vector3(0.55, 0.12, 0.08), 0.03), MK.mat(Color("#FF4D5E"), "glow", 2.0), Vector3(c.x, 1.95 if on_wall else 1.2, r.position.y + 0.06), Vector3.ZERO, Vector3.ONE, false)
		"music":
			room._extra("music_corner", Vector3(c.x, 0, c.z - 0.3))
			_amp(room, Vector3(c.x + 0.9, 0, c.z + 0.4))
			_rug(room, c + Vector3(0, 0, 0.2), Vector2(minf(2.2, r.size.x - 0.5), 1.4), Color("#3D3560"), room.accent)
		"holo":
			room._extra("holo", Vector3(c.x, 0, c.z - 0.3))
			room._extra("sofa", Vector3(c.x, 0, minf(r.end.y - 0.6, c.z + 1.2)))
		"pool":
			_pool(room, r)
		"terrace":
			_terrace(room, r)
		"garden":
			_garden(room, r)


static func _rug(room: Room, c: Vector3, size: Vector2, a: Color, b: Color) -> void:
	MK.add(room, MK.rounded_box(Vector3(size.x, 0.02, size.y), 0.01, 1), Tex.tri_mat(Tex.fabric_tex(a, b), 1.2, "toon"), Vector3(c.x, 0.016, c.z), Vector3.ZERO, Vector3.ONE, false)


static func _coffee_table(room: Room, p: Vector3) -> void:
	var n := MK.node(room, "CoffeeTable", p)
	var wood := Color(str(room.style.wood))
	MK.add(n, MK.rounded_box(Vector3(0.9, 0.05, 0.5), 0.02), MK.mat(wood.lightened(0.1), "gloss"), Vector3(0, 0.38, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.05, 0.36, 0.42), 0.02), MK.mat(wood.darkened(0.15)), Vector3(sx * 0.38, 0.18, 0))
	MK.add(n, MK.cyl_mesh(0.06, 0.05, 0.1, 12), MK.mat(room.accent, "gloss"), Vector3(0.2, 0.46, 0))
	MK.add(n, MK.rounded_box(Vector3(0.22, 0.03, 0.16), 0.01), MK.mat(room.primary.lightened(0.3)), Vector3(-0.18, 0.42, 0.04))
	room._blk(p.x, p.z, 0.95, 0.55)


static func _tv_unit(room: Room, p: Vector3, yaw: float) -> void:
	var n := MK.node(room, "TvUnit", p)
	n.rotation_degrees.y = yaw
	MK.add(n, MK.rounded_box(Vector3(1.5, 0.42, 0.4), 0.03), MK.mat(Room.DARK.lightened(0.12)), Vector3(0, 0.21, 0))
	MK.add(n, MK.rounded_box(Vector3(1.25, 0.7, 0.05), 0.02), MK.mat(Room.DARK.darkened(0.3), "gloss"), Vector3(0, 0.82, 0))
	room._screen(n, Vector2(1.19, 0.64), Vector3(0, 0.82, 0.03), "stats")
	room._blk(p.x, p.z, 1.55, 0.45)


static func _kitchen(room: Room, r: Rect2, on_wall: bool) -> void:
	var len := minf(r.size.x - 0.5, 3.2)
	var x0 := r.position.x + 0.25
	var z := r.position.y + 0.33
	var n := MK.node(room, "Kitchen", Vector3(x0 + len / 2.0, 0, z))
	var body := Color("#F4F1FA") if str(room.style.get("id", "")) != "gaming" else Color("#3A3458")
	var top := Color(str(room.style.wood)).lightened(0.15)
	MK.add(n, MK.rounded_box(Vector3(len, 0.86, 0.6), 0.03), MK.mat(body), Vector3(0, 0.43, 0))
	MK.add(n, MK.rounded_box(Vector3(len + 0.04, 0.05, 0.64), 0.015), MK.mat(top, "gloss"), Vector3(0, 0.885, 0))
	# portes de placards
	var nd := int(len / 0.5)
	for k in nd:
		var dx := -len / 2.0 + (k + 0.5) * len / nd
		MK.add(n, MK.rounded_box(Vector3(len / nd - 0.04, 0.7, 0.02), 0.01), MK.mat(body.darkened(0.04)), Vector3(dx, 0.43, 0.31))
		MK.add(n, MK.rounded_box(Vector3(0.12, 0.02, 0.02), 0.008), MK.mat(Room.GREY, "metal"), Vector3(dx, 0.72, 0.33))
	# évier et plaques
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.02, 0.38), 0.02), MK.mat(Room.GREY.lightened(0.2), "metal"), Vector3(-len / 4.0, 0.915, 0))
	MK.add(n, MK.strand([Vector3(-len / 4.0, 0.91, -0.22), Vector3(-len / 4.0, 1.2, -0.2), Vector3(-len / 4.0, 1.18, -0.05)], 0.012, 0.012, 1.0, 6, 6), MK.mat(Room.GREY, "metal"))
	MK.add(n, MK.rounded_box(Vector3(0.56, 0.015, 0.45), 0.02), MK.mat(Room.DARK, "gloss"), Vector3(len / 4.0, 0.915, 0))
	for k in 4:
		MK.add(n, MK.cyl_mesh(0.07, 0.07, 0.005, 16), MK.mat(Color("#FF7A4D"), "glow", 0.6), Vector3(len / 4.0 - 0.13 + (k % 2) * 0.26, 0.925, -0.1 + floorf(k / 2.0) * 0.2))
	# casserole, planche, fruits
	MK.add(n, MK.cyl_mesh(0.1, 0.09, 0.1, 14), MK.mat(room.accent, "gloss"), Vector3(len / 4.0 + 0.13, 0.98, 0.1))
	for k in 3:
		MK.add(n, MK.sphere_mesh(0.045), MK.mat([Color("#FF5A6E"), Color("#FFD45C"), Color("#7CC86A")][k], "gloss"), Vector3(-len / 2.0 + 0.2 + k * 0.08, 0.95, 0.12))
	if on_wall:
		MK.add(n, MK.rounded_box(Vector3(len * 0.6, 0.06, 0.25), 0.02), MK.mat(top), Vector3(0, 1.75, -0.18))
		for k in 4:
			MK.add(n, MK.cyl_mesh(0.04, 0.035, 0.11, 10), MK.mat([room.primary, room.accent, Room.OFFWHITE, Color("#4FE3C1")][k], "gloss"), Vector3(-len * 0.25 + k * len * 0.16, 1.84, -0.18))
	room._blk(n.position.x, z, len, 0.65)
	# réfrigérateur au bout
	var fx := minf(r.end.x - 0.45, x0 + len + 0.42)
	if fx - (x0 + len) > 0.3 or r.size.x - len > 1.2:
		var f := MK.node(room, "Fridge", Vector3(fx, 0, z + 0.02))
		MK.add(f, MK.rounded_box(Vector3(0.7, 1.85, 0.66), 0.06), MK.mat(Color("#E6E9F2"), "gloss"), Vector3(0, 0.925, 0))
		MK.add(f, MK.rounded_box(Vector3(0.02, 0.5, 0.03), 0.01), MK.mat(Room.GREY, "metal"), Vector3(-0.28, 1.25, 0.34))
		MK.add(f, MK.rounded_box(Vector3(0.66, 0.01, 0.01), 0.004), MK.mat(Room.GREY), Vector3(0, 1.2, 0.335))
		room._blk(fx, z, 0.72, 0.7)
	# îlot ou table selon la place
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	if r.size.y > 3.2:
		_dining(room, Vector3(c.x, 0, minf(r.end.y - 1.0, r.position.y + 2.1)), 4)


static func _dining(room: Room, p: Vector3, seats: int) -> void:
	var n := MK.node(room, "Dining", p)
	var wood := Color(str(room.style.wood))
	var tw := 1.1 if seats <= 4 else 1.7
	MK.add(n, MK.rounded_box(Vector3(tw, 0.05, 0.8), 0.02), MK.mat(wood.lightened(0.05), "gloss"), Vector3(0, 0.74, 0))
	MK.add(n, MK.cyl_mesh(0.05, 0.08, 0.72, 10), MK.mat(wood.darkened(0.2)), Vector3(-tw / 2.0 + 0.2, 0.36, 0))
	MK.add(n, MK.cyl_mesh(0.05, 0.08, 0.72, 10), MK.mat(wood.darkened(0.2)), Vector3(tw / 2.0 - 0.2, 0.36, 0))
	var per := int(seats / 2.0)
	for side in [-1, 1]:
		for k in per:
			var cx := -tw / 2.0 + (k + 0.5) * tw / per
			var ch := MK.node(n, "Chair", Vector3(cx, 0, side * 0.6))
			ch.rotation_degrees.y = 0.0 if side < 0 else 180.0
			MK.add(ch, MK.rounded_box(Vector3(0.4, 0.05, 0.4), 0.02), MK.mat(room.primary.lightened(0.25), "soft"), Vector3(0, 0.45, 0))
			MK.add(ch, MK.rounded_box(Vector3(0.4, 0.42, 0.05), 0.02), MK.mat(wood), Vector3(0, 0.68, -0.18))
			for lx in [-1, 1]:
				for lz in [-1, 1]:
					MK.add(ch, MK.cyl_mesh(0.015, 0.015, 0.44, 6), MK.mat(wood.darkened(0.2)), Vector3(lx * 0.17, 0.22, lz * 0.17))
	MK.add(n, MK.cyl_mesh(0.05, 0.06, 0.16, 12), MK.mat(Room.OFFWHITE, "gloss"), Vector3(0, 0.85, 0))
	for k in 3:
		MK.add(n, MK.sphere_mesh(0.05), MK.mat([room.accent, Color("#FFD45C"), Color("#FF8FA0")][k], "soft"), Vector3(-0.04 + k * 0.04, 0.96 + (k % 2) * 0.03, 0))
	room._blk(p.x, p.z, tw + 0.3, 1.7)


static func _sideboard(room: Room, p: Vector3, w: float) -> void:
	var wood := Color(str(room.style.wood))
	MK.add(room, MK.rounded_box(Vector3(w, 0.8, 0.42), 0.03), MK.mat(wood.darkened(0.05)), p + Vector3(0, 0.4, 0))
	MK.add(room, MK.cyl_mesh(0.08, 0.1, 0.3, 14), MK.mat(room.accent, "gloss"), p + Vector3(-w / 3.0, 0.95, 0))
	room._blk(p.x, p.z, w, 0.45)


static func _bath(room: Room, r: Rect2, on_wall: bool) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var z := r.position.y + 0.45
	var tub := MK.node(room, "Bathtub", Vector3(r.position.x + 0.95, 0, z))
	MK.add(tub, MK.rounded_box(Vector3(1.55, 0.55, 0.78), 0.2), MK.mat(Room.OFFWHITE, "gloss"), Vector3(0, 0.28, 0))
	MK.add(tub, MK.rounded_box(Vector3(1.35, 0.05, 0.58), 0.18), MK.mat(Color("#8FD3F0"), "gloss"), Vector3(0, 0.5, 0))
	for k in 5:
		MK.add(tub, MK.sphere_mesh(0.06), MK.mat(Room.OFFWHITE, "soft"), Vector3(-0.4 + k * 0.17, 0.55, -0.1 + (k % 2) * 0.16))
	MK.add(tub, MK.strand([Vector3(0.7, 0.5, -0.3), Vector3(0.72, 0.85, -0.32), Vector3(0.6, 0.9, -0.3)], 0.015, 0.015, 1.0, 6, 6), MK.mat(Room.GREY, "metal"))
	room._blk(tub.position.x, z, 1.6, 0.85)
	# lavabo + miroir
	var sx := minf(r.end.x - 0.45, r.position.x + 2.35)
	if sx - r.position.x > 2.0:
		var sk := MK.node(room, "Sink", Vector3(sx, 0, r.position.y + 0.3))
		MK.add(sk, MK.rounded_box(Vector3(0.7, 0.8, 0.45), 0.04), MK.mat(Color(str(room.style.wood)).lightened(0.1)), Vector3(0, 0.4, 0))
		MK.add(sk, MK.cyl_mesh(0.2, 0.17, 0.1, 18), MK.mat(Room.OFFWHITE, "gloss"), Vector3(0, 0.85, 0.02))
		if on_wall:
			MK.add(sk, MK.rounded_box(Vector3(0.55, 0.7, 0.03), 0.06), MK.mat(Color("#CFE8F7"), "glass"), Vector3(0, 1.5, -0.21))
		room._blk(sx, r.position.y + 0.3, 0.75, 0.5)
	# tapis de bain, serviettes, plante
	MK.add(room, MK.rounded_box(Vector3(0.8, 0.02, 0.5), 0.02, 1), MK.mat(room.accent.lightened(0.35), "soft"), Vector3(r.position.x + 0.95, 0.016, z + 0.75), Vector3.ZERO, Vector3.ONE, false)
	MK.add(room, MK.rounded_box(Vector3(0.35, 0.5, 0.05), 0.03), MK.mat(Color("#FFB6C9"), "soft"), Vector3(c.x + 0.6, 0.9, r.end.y - 0.12))
	room._build_plant(Vector3(r.end.x - 0.35, 0, r.end.y - 0.4), 0.8)


static func _bedroom(room: Room, r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var n := MK.node(room, "GuestBed", Vector3(c.x, 0, r.position.y + 1.15))
	var wood := Color(str(room.style.wood))
	MK.add(n, MK.rounded_box(Vector3(1.8, 0.32, 2.05), 0.06), MK.mat(wood), Vector3(0, 0.2, 0))
	MK.add(n, MK.rounded_box(Vector3(1.9, 1.0, 0.1), 0.05), MK.mat(room.primary.darkened(0.2), "soft"), Vector3(0, 0.6, -1.02))
	MK.add(n, MK.rounded_box(Vector3(1.75, 0.18, 1.95), 0.08), MK.mat(Room.OFFWHITE, "soft"), Vector3(0, 0.44, 0.02))
	MK.add(n, MK.rounded_box(Vector3(1.82, 0.12, 1.2), 0.06), Tex.tri_mat(Tex.fabric_tex(Color(str(room.style.bed)), room.accent), 1.6, "toon"), Vector3(0, 0.52, 0.38))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.6, 0.14, 0.34), 0.07), MK.mat(Room.OFFWHITE.darkened(0.03), "soft"), Vector3(sx * 0.42, 0.6, -0.75))
		MK.add(n, MK.rounded_box(Vector3(0.42, 0.48, 0.4), 0.04), MK.mat(wood.lightened(0.08)), Vector3(sx * 1.2, 0.24, -0.8))
		MK.add(n, MK.cyl_mesh(0.07, 0.12, 0.18, 14), MK.mat(Color("#FFE7B8"), "glow", 0.8), Vector3(sx * 1.2, 0.62, -0.8))
	room._blk(c.x, r.position.y + 1.15, 2.8, 2.15)
	_rug(room, Vector3(c.x, 0, r.position.y + 2.5), Vector2(minf(2.4, r.size.x - 0.4), 0.9), room.accent.lightened(0.3), Room.OFFWHITE)


static func _cinema(room: Room, r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var sw := minf(2.6, r.size.x - 0.6)
	var n := MK.node(room, "Cinema", Vector3(c.x, 0, r.position.y + 0.2))
	MK.add(n, MK.rounded_box(Vector3(sw, sw * 0.56, 0.06), 0.02), MK.mat(Room.DARK.darkened(0.4)), Vector3(0, 1.45, 0))
	room._screen(n, Vector2(sw - 0.1, sw * 0.56 - 0.1), Vector3(0, 1.45, 0.035), "edit")
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.3, 0.9, 0.3), 0.05), MK.mat(Room.DARK), Vector3(sx * (sw / 2.0 + 0.25), 0.45, 0.1))
	room._blk(c.x, r.position.y + 0.25, sw + 0.8, 0.45)
	var rows := 2 if r.size.y > 3.6 else 1
	for row in rows:
		var z := r.position.y + 1.7 + row * 1.0
		var seats := int(minf(4, (r.size.x - 0.6) / 0.75))
		for k in seats:
			var x := c.x + (k - (seats - 1) / 2.0) * 0.75
			var s := MK.node(room, "Seat", Vector3(x, row * 0.15, z))
			if row > 0:
				MK.add(room, MK.rounded_box(Vector3(0.75, 0.15, 0.9), 0.02), MK.mat(Room.DARK.lightened(0.1)), Vector3(x, 0.075, z))
			MK.add(s, MK.rounded_box(Vector3(0.62, 0.38, 0.62), 0.12), MK.mat(Color("#C83A4E"), "soft"), Vector3(0, 0.22, 0))
			MK.add(s, MK.rounded_box(Vector3(0.62, 0.5, 0.16), 0.08), MK.mat(Color("#A82E40"), "soft"), Vector3(0, 0.55, 0.26))
		room._blk(c.x, z, seats * 0.75, 0.75)
	# popcorn
	MK.add(room, MK.cyl_mesh(0.08, 0.06, 0.16, 12), MK.mat(Color("#FF5A6E")), Vector3(c.x + 0.4, 0.62, r.position.y + 1.45))


static func _pool(room: Room, r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var pw := maxf(1.6, r.size.x - 1.4)
	var pd := maxf(1.2, r.size.y - 2.0)
	var n := MK.node(room, "Pool", Vector3(c.x, 0, r.position.y + 0.6 + pd / 2.0))
	MK.add(n, MK.rounded_box(Vector3(pw + 0.3, 0.1, pd + 0.3), 0.05), MK.mat(Room.OFFWHITE), Vector3(0, 0.05, 0))
	var w := MK.add(n, MK.rounded_box(Vector3(pw, 0.04, pd), 0.05), MK.mat(Color("#3FC4EA"), "glow", 0.7), Vector3(0, 0.09, 0), Vector3.ZERO, Vector3.ONE, false)
	w.name = "Water"
	MK.add(n, MK.torus_mesh(0.12, 0.2, 20, 8), MK.mat(room.accent, "gloss"), Vector3(pw * 0.25, 0.13, 0.0))
	MK.add(n, MK.torus_mesh(0.12, 0.2, 20, 8), MK.mat(Color("#FFD45C"), "gloss"), Vector3(-pw * 0.2, 0.13, pd * 0.2))
	# échelle
	for sx in [-1, 1]:
		MK.add(n, MK.strand([Vector3(pw / 2.0 - 0.3 + sx * 0.12, 0.1, -pd / 2.0 + 0.1), Vector3(pw / 2.0 - 0.3 + sx * 0.12, 0.45, -pd / 2.0 - 0.05), Vector3(pw / 2.0 - 0.3 + sx * 0.12, 0.4, -pd / 2.0 - 0.2)], 0.015, 0.015, 1.0, 6, 6), MK.mat(Room.GREY, "metal"))
	room._blk(c.x, n.position.z, pw + 0.3, pd + 0.3)
	# transats + parasol devant
	var lz := minf(r.end.y - 0.55, n.position.z + pd / 2.0 + 0.7)
	for k in 2:
		_lounger(room, Vector3(c.x - 0.6 + k * 1.2, 0, lz))
	_parasol(room, Vector3(c.x + pw / 2.0 - 0.1, 0, lz), room.accent)


static func _lounger(room: Room, p: Vector3) -> void:
	var n := MK.node(room, "Lounger", p)
	n.rotation_degrees.y = 90.0
	MK.add(n, MK.rounded_box(Vector3(1.4, 0.1, 0.55), 0.04), MK.mat(Room.OFFWHITE, "soft"), Vector3(0, 0.3, 0))
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.1, 0.55), 0.04), MK.mat(Room.OFFWHITE, "soft"), Vector3(-0.62, 0.48, 0), Vector3(0, 0, -35))
	MK.add(n, MK.rounded_box(Vector3(1.0, 0.04, 0.5), 0.02), MK.mat(Color("#4FB3E8"), "soft"), Vector3(0.1, 0.37, 0))
	for sx in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.05, 0.28, 0.5), 0.02), MK.mat(Room.GREY), Vector3(sx * 0.55, 0.14, 0))
	room._blk(p.x, p.z, 0.6, 1.4)


static func _parasol(room: Room, p: Vector3, c: Color) -> void:
	MK.add(room, MK.cyl_mesh(0.02, 0.02, 1.9, 8), MK.mat(Room.OFFWHITE), p + Vector3(0, 0.95, 0))
	MK.add(room, MK.cyl_mesh(0.03, 0.85, 0.32, 12), MK.mat(c.lightened(0.15), "soft"), p + Vector3(0, 1.95, 0))
	MK.add(room, MK.cyl_mesh(0.18, 0.2, 0.05, 14), MK.mat(Room.GREY), p + Vector3(0, 0.025, 0))


static func _terrace(room: Room, r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var t := MK.node(room, "TerraceTable", Vector3(c.x, 0, c.z))
	MK.add(t, MK.cyl_mesh(0.42, 0.42, 0.04, 24), MK.mat(Room.OFFWHITE, "gloss"), Vector3(0, 0.72, 0))
	MK.add(t, MK.cyl_mesh(0.03, 0.03, 0.7, 8), MK.mat(Room.GREY, "metal"), Vector3(0, 0.36, 0))
	for k in 2:
		var ch := MK.node(t, "Chair", Vector3(-0.65 + k * 1.3, 0, 0))
		MK.add(ch, MK.rounded_box(Vector3(0.42, 0.06, 0.42), 0.03), MK.mat(room.accent.lightened(0.3), "soft"), Vector3(0, 0.44, 0))
		MK.add(ch, MK.rounded_box(Vector3(0.06, 0.5, 0.42), 0.03), MK.mat(Room.OFFWHITE), Vector3((-1 if k == 0 else 1) * 0.2, 0.68, 0))
	MK.add(t, MK.cyl_mesh(0.05, 0.04, 0.12, 10), MK.mat(Color("#FF8FA0"), "gloss"), Vector3(0.1, 0.8, 0.05))
	room._blk(c.x, c.z, 1.8, 0.9)
	_parasol(room, Vector3(c.x, 0, c.z - 0.05), Color("#FFD45C"))
	# jardinières le long du garde-corps
	for k in 2:
		room._build_plant(Vector3(r.end.x - 0.4, 0, r.position.y + 0.45 + k * maxf(0.9, r.size.y - 1.0)), 0.9)
	# guirlande guinguette
	var pts: Array = []
	for k in 9:
		var f := k / 8.0
		pts.append(Vector3(lerpf(r.position.x + 0.3, r.end.x - 0.3, f), 2.1 - sin(f * PI) * 0.25, r.position.y + 0.3))
	MK.add(room, MK.strand(pts, 0.008, 0.008, 1.0, 16, 4), MK.mat(Room.DARK))
	for k in range(1, 8):
		var q: Vector3 = pts[k]
		MK.add(room, MK.sphere_mesh(0.04), MK.mat([Color("#FFD45C"), Color("#FF8FA0"), Color("#8FD3F0")][k % 3], "glow", 2.2), q + Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, false)


static func _garden(room: Room, r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	# allée de pas japonais
	for k in 5:
		MK.add(room, MK.cyl_mesh(0.2, 0.2, 0.03, 14), MK.mat(Color("#D9D2C4")), Vector3(r.position.x + 0.5 + k * (r.size.x - 1.0) / 4.0, 0.02, c.z + sin(k * 1.3) * 0.25), Vector3.ZERO, Vector3(1, 1, 0.75), false)
	# arbre
	var tr := MK.node(room, "Tree", Vector3(r.end.x - 0.9, 0, r.position.y + 0.9))
	MK.add(tr, MK.cyl_mesh(0.08, 0.12, 1.3, 10), MK.mat(Color("#8B5A3C")), Vector3(0, 0.65, 0))
	MK.add(tr, MK.sphere_mesh(0.65, 2), MK.mat(Color("#4FAF5E"), "toon"), Vector3(0, 1.7, 0))
	MK.add(tr, MK.sphere_mesh(0.45, 2), MK.mat(Color("#6CC46F"), "toon"), Vector3(0.3, 1.95, 0.25))
	room._blk(tr.position.x, tr.position.z, 0.5, 0.5)
	# massifs de fleurs
	for k in 6:
		var fp := Vector3(r.position.x + 0.4 + (k % 3) * 0.35, 0, r.end.y - 0.35 - floorf(k / 3.0) * 0.3)
		MK.add(room, MK.sphere_mesh(0.16), MK.mat(Color("#5DB85C"), "toon"), fp + Vector3(0, 0.12, 0))
		MK.add(room, MK.sphere_mesh(0.06), MK.mat([Color("#FF8FA0"), Color("#FFD45C"), Color("#C9A0FF")][k % 3], "soft"), fp + Vector3(0.05, 0.27, 0.04))
	room._blk(r.position.x + 0.75, r.end.y - 0.5, 1.2, 0.8)
	# banc
	var b := MK.node(room, "Bench", Vector3(c.x, 0, r.position.y + 0.45))
	MK.add(b, MK.rounded_box(Vector3(1.2, 0.06, 0.4), 0.02), MK.mat(Color(str(room.style.wood))), Vector3(0, 0.45, 0))
	MK.add(b, MK.rounded_box(Vector3(1.2, 0.35, 0.05), 0.02), MK.mat(Color(str(room.style.wood))), Vector3(0, 0.7, -0.18))
	for sx in [-1, 1]:
		MK.add(b, MK.rounded_box(Vector3(0.06, 0.45, 0.38), 0.02), MK.mat(Room.DARK), Vector3(sx * 0.55, 0.22, 0))
	room._blk(c.x, b.position.z, 1.25, 0.45)
	room._build_plant(Vector3(r.position.x + 0.45, 0, r.position.y + 0.45), 1.1)


static func _beanbag(room: Room, p: Vector3, c: Color) -> void:
	MK.add(room, MK.sphere_mesh(0.36), MK.mat(c, "soft"), p + Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1, 0.62, 1))
	room._blk(p.x, p.z, 0.7, 0.7)


static func _arcade(room: Room, p: Vector3) -> void:
	var n := MK.node(room, "Arcade", p)
	n.rotation_degrees.y = -90.0
	MK.add(n, MK.rounded_box(Vector3(0.6, 1.7, 0.6), 0.05), MK.mat(room.primary.darkened(0.25), "gloss"), Vector3(0, 0.85, 0))
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.4, 0.04), 0.02), MK.mat(Room.DARK), Vector3(0, 1.3, 0.29), Vector3(-12, 0, 0))
	room._screen(n, Vector2(0.44, 0.34), Vector3(0, 1.3, 0.315), "stats", Vector3(-12, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.56, 0.06, 0.25), 0.02), MK.mat(Room.DARK.lightened(0.1)), Vector3(0, 0.98, 0.38))
	MK.add(n, MK.sphere_mesh(0.03), MK.mat(Color("#FF5A6E"), "glow", 1.5), Vector3(-0.12, 1.03, 0.38))
	MK.add(n, MK.rounded_box(Vector3(0.58, 0.08, 0.05), 0.02), MK.mat(room.accent, "glow", 2.0), Vector3(0, 1.62, 0.3), Vector3.ZERO, Vector3.ONE, false)
	room._blk(p.x, p.z, 0.65, 0.65)


static func _floor_lamp(room: Room, p: Vector3) -> void:
	MK.add(room, MK.cyl_mesh(0.15, 0.17, 0.03, 16), MK.mat(Room.DARK), p + Vector3(0, 0.015, 0))
	MK.add(room, MK.cyl_mesh(0.015, 0.015, 1.4, 8), MK.mat(Room.GOLD, "metal"), p + Vector3(0, 0.7, 0))
	MK.add(room, MK.cyl_mesh(0.15, 0.24, 0.28, 16), MK.mat(Color("#FFE7B8"), "glow", 0.9), p + Vector3(0, 1.45, 0))
	room._blk(p.x, p.z, 0.35, 0.35)


static func _amp(room: Room, p: Vector3) -> void:
	MK.add(room, MK.rounded_box(Vector3(0.55, 0.5, 0.32), 0.04), MK.mat(Room.DARK.darkened(0.1)), p + Vector3(0, 0.25, 0))
	MK.add(room, MK.rounded_box(Vector3(0.48, 0.32, 0.02), 0.02), Tex.tri_mat(Tex.fabric_tex(Color("#2B2440"), Color("#3A3458")), 3.0, "soft"), p + Vector3(0, 0.22, 0.165))
	MK.add(room, MK.rounded_box(Vector3(0.5, 0.06, 0.02), 0.01), MK.mat(Room.GOLD, "metal"), p + Vector3(0, 0.44, 0.165))
	room._blk(p.x, p.z, 0.6, 0.4)
