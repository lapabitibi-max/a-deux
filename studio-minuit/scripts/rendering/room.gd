class_name Room
extends Node3D
## Pièce du joueur en diorama isométrique (vue en coupe, deux murs).
## Tout est reconstruit depuis l'état de jeu : propriété (taille, sol, fenêtres,
## extras), style de chambre, couleurs préférées, niveau de chaque matériel,
## trophées gagnés, types de créateur, Toby adopté.
## Expose : points d'intérêt (spots), grille de navigation, zones touchables.

const CELL := 0.25
const DESK_H := 0.74
const SEAT_H := 0.39
const DARK := Color("#2B2440")
const GREY := Color("#9A97A8")
const OFFWHITE := Color("#F4F1FA")
const GOLD := Color("#FFD45C")

var W := 6.0
var D := 6.0
var H := 2.55
var bx := -3.0
var bz := -3.0
## Studio « cœur » (lit, bureau, tournage) : coin arrière-gauche du logement.
## Dans les petits logements il occupe toute la pièce ; dans les grands, les
## autres pièces (salon, cuisine…) se répartissent autour (voir RoomPlan).
var CW := 6.0
var CD := 6.0
var ex := 3.0      # bord droit du studio
var ez := 3.0      # bord avant du studio
var zones: Array = []          # [{id, kind, rect: Rect2, center: Vector3}]
var home_id := ""
## V5 : plan dessiné du logement (RoomPlan) et réglages du coin studio.
var plan_d: Dictionary = {}
var core: Dictionary = {}
var entry_z := 0.0             # porte d'entrée (mur de gauche)
var trophy_z := 0.0            # vitrine à trophées (mur de gauche)
## Cloisons intérieures qui s'abaissent : [{node, n: Vector2 (côté pièce), a, b: Vector2}]
var inner_walls: Array = []
## Position du personnage : une cloison qui le masque à la caméra s'abaisse.
var cut_focus := Vector3(INF, 0, INF)
## Lumières d'ambiance des pièces [lumière, énergie de nuit] : atténuées le jour.
var amb_lights: Array = []
var _flickers: Array = []      # [lumière, énergie de base]
var _bed_node: Node3D
## Réaménagement : meubles déplaçables et points d'intérêt qui les suivent.
const MOVABLE := ["Bed", "Nightstand", "Plant", "TobyBed", "Prop_", "Extra_", "CoffeeTable", "TvUnit",
	"Dining", "Lounger", "Bench", "Arcade", "Tree", "GuestBed", "TerraceTable", "Fridge"]
const SPOT_LINKS := {"Bed#0": ["bed", "bed_lie"], "Plant#0": ["plant"], "TobyBed#0": ["toby_bed", "toby_near"],
	"Extra_sofa#0": ["sofa"], "Extra_armchair#0": ["sofa"]}
var movables: Array[Node3D] = []
var _links := {}               # clé -> [[spot, position locale, écart de lacet]]
var style: Dictionary = {}
var city_id := "nova_bay"       # vue des fenêtres assortie à la ville
var primary := Color("#A83CFF")      # textile principal du logement (HomeLook.a)
var accent := Color("#FF62D0")       # textile d'accent du logement (HomeLook.b)
var fav_primary := Color("#A83CFF")  # couleurs préférées du joueur : néons et gaming
var fav_accent := Color("#FF62D0")
var look: Dictionary = {}            # direction artistique du logement (HomeLook)
var spots := {}                # nom -> {"pos": Vector3, "yaw": float}
var gear_nodes := {}           # slot -> Node3D (pour l'animation d'achat)
var astar := AStarGrid2D.new()
var toby_points: Array[Vector3] = []
var lamp_on := true
var phase := "night"

var _window_mats: Array[StandardMaterial3D] = []
var _lamp_light: OmniLight3D
var _lamp_shade: MeshInstance3D
var _key_light: OmniLight3D
var _key_energy := 0.0
var _blinkers: Array[MeshInstance3D] = []
var _desk_x := 0.0
var _desk_w := 1.3
var _t := 0.0


func _c(v) -> Color:
	return Color(str(v))


# =================================================================== build
func build(st: Dictionary) -> void:
	for ch in get_children():
		ch.free()
	spots.clear()
	gear_nodes.clear()
	toby_points.clear()
	_window_mats.clear()
	_blinkers.clear()
	inner_walls.clear()
	amb_lights.clear()
	_flickers.clear()
	_key_light = null
	var prof: Dictionary = st.get("profile", {})
	var prop := DB.prop(st.get("properties", {}).get("active", "small_room"))
	var lay: Dictionary = prop.get("layout", {"w": 6.0, "d": 6.0, "h": 3.0, "windows": 1, "floor": "wood", "extras": []})
	W = float(lay.w)
	D = float(lay.d)
	H = float(lay.h) * 0.95
	bx = -W / 2.0
	bz = -D / 2.0
	home_id = str(prop.get("id", "small_room"))
	var plan := RoomPlan.plan(home_id, W, D)
	plan_d = plan
	core = plan.get("core", {})
	entry_z = bz + float(core.get("entry", D - 0.85))
	trophy_z = bz + float(core.get("trophy", 2.95))
	CW = float(plan.get("cw", W))
	CD = float(plan.get("cd", D))
	ex = bx + CW
	ez = bz + CD
	zones = plan.get("zones", [])
	city_id = str((st.get("city", {}) as Dictionary).get("current", "nova_bay"))
	style = DB.style(str(prof.get("room_style", "cosy")))
	if style.is_empty():
		style = DB.options.room_styles[0]
	fav_primary = _c(prof.get("color_primary", "#A83CFF"))
	fav_accent = _c(prof.get("color_accent", "#FF62D0"))
	# V4 : palette et matériaux propres au logement (références graphiques)
	look = HomeLook.get_look(home_id)
	style = style.duplicate()
	for k in ["wall", "wall2", "floor", "rug", "bed", "wood"]:
		style[k] = str(look[k])
	primary = HomeLook.col(look, "a")
	accent = HomeLook.col(look, "b")
	var extras: Array = lay.get("extras", [])
	var decor_i := DB.tier_index("decor", str(st.gear.get("decor", "set_basic")))
	_init_nav()

	_plan_desk(decor_i, DB.tier_index("computer", str(st.gear.get("computer", "pc_old_laptop"))))
	_build_shell(str(look.get("floor_kind", lay.get("floor", "wood"))), int(lay.get("windows", 1)), extras)
	_build_bed()
	_build_nightstand()
	_build_desk(decor_i, st)
	_build_film_area(st, extras)
	_build_trophies(st.get("trophies", []))
	_build_door()
	var pp: Array = core.get("plant", [CW - 0.38, 0.38])
	_build_plant(Vector3(bx + float(pp[0]), 0, bz + float(pp[1])), 1.0)
	_build_props(prof.get("creator_types", []))
	if zones.size() > 1:
		RoomPlan.build(self, plan_d)
	else:
		_build_extras(extras)
	if prof.get("toby_adopted", false):
		_build_toby_bed()
	if str(prof.get("channel_name", "")) != "":
		_build_neon(str(prof.channel_name), decor_i)
	RoomDecor.dress(self, int(lay.get("windows", 1)), extras)
	# points où Toby peut se promener
	for p in [Vector3(bx + CW * 0.55, 0, bz + CD * 0.68), Vector3(bx + CW * 0.3, 0, bz + CD * 0.45),
			Vector3(ex - 0.9, 0, ez - 0.9), Vector3(bx + CW * 0.7, 0, bz + CD * 0.4)]:
		toby_points.append(nearest_free(p))
	# Toby se promène aussi dans les autres pièces
	for z in zones:
		if str(z.id) != "studio" and not str(z.kind) in ["pool"]:
			toby_points.append(nearest_free(z.center))
	_spot("center", Vector3(bx + CW * 0.5, 0, bz + CD * 0.62), 0.6)
	_register_movables()
	_collect_walls()
	for l in find_children("*", "OmniLight3D", true, false):
		if l.has_meta("flicker"):
			_flickers.append([l, (l as OmniLight3D).light_energy])
	var over: Dictionary = st.get("layouts", {}).get(layout_key(), {})
	if not over.is_empty():
		apply_layout(over)
	else:
		sync_after_move()      # navigation calculée depuis la géométrie réelle (cloisons, portes)
	set_phase(phase)


## Clé de sauvegarde du réaménagement : les plans V5 invalident les dispositions V4.
func layout_key() -> String:
	return home_id + "@5"


# =================================================================== réaménagement
static func key_of(n: Node) -> String:
	return str(n.get_meta("akey", ""))


func _register_movables() -> void:
	movables.clear()
	_links.clear()
	var count := {}
	for ch in get_children():
		if not ch is Node3D or not ch.has_meta("bn"):
			continue
		var bn := str(ch.get_meta("bn"))
		var ok := false
		for pre in MOVABLE:
			if bn == pre or (pre.ends_with("_") and bn.begins_with(pre)):
				ok = true
		if not ok:
			continue
		var k := "%s#%d" % [bn, int(count.get(bn, 0))]
		count[bn] = int(count.get(bn, 0)) + 1
		ch.set_meta("akey", k)
		movables.append(ch)
		var inv := (ch as Node3D).transform.affine_inverse()
		var links: Array = []
		for sid in SPOT_LINKS.get(k, []):
			if spots.has(sid) and not _spot_taken(sid):
				links.append([sid, inv * (spots[sid].pos as Vector3), float(spots[sid].yaw) - (ch as Node3D).rotation.y])
		_links[k] = links


func _spot_taken(sid: String) -> bool:
	for k in _links:
		for l in _links[k]:
			if l[0] == sid:
				return true
	return false


## Positions actuelles de tous les meubles déplaçables (pour la sauvegarde).
func layout_dict() -> Dictionary:
	var d := {}
	for n in movables:
		d[key_of(n)] = [snappedf(n.position.x, 0.01), snappedf(n.position.z, 0.01), roundi(n.rotation_degrees.y)]
	return d


func apply_layout(d: Dictionary) -> void:
	for n in movables:
		var v: Variant = d.get(key_of(n))
		if v is Array and (v as Array).size() >= 3:
			n.position.x = clampf(float(v[0]), bx + 0.2, W / 2.0 - 0.2)
			n.position.z = clampf(float(v[1]), bz + 0.2, D / 2.0 - 0.2)
			n.rotation_degrees.y = float(v[2])
	sync_after_move()


## Après un déplacement : points d'intérêt, navigation et promenades de Toby.
func sync_after_move() -> void:
	for n in movables:
		for l in _links.get(key_of(n), []):
			var p: Vector3 = n.transform * (l[1] as Vector3)
			spots[l[0]] = {"pos": p, "yaw": n.rotation.y + float(l[2])}
	rebuild_nav()
	for i in toby_points.size():
		toby_points[i] = nearest_free(toby_points[i])
	for sid in spots:
		if not sid in ["bed_lie", "toby_bed", "desk", "sofa"]:
			var sp: Vector3 = spots[sid].pos
			if astar.is_point_solid(_cell(sp)):
				spots[sid].pos = nearest_free(sp)


## Emprise au sol d'un objet (rectangle x/z) : seules les parties basses comptent
## (un parasol, un palmier ou une suspension n'occupent que leur pied).
func footprint(n: Node3D) -> Rect2:
	var bb := _foot_aabb(n, n.transform)
	return Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z)


static func _foot_aabb(n: Node3D, xf: Transform3D, ymax := 1.0) -> AABB:
	var out := AABB()
	var has := false
	if n.has_meta("shadow"):
		return out
	if n is GeometryInstance3D and not (n is CPUParticles3D or n is GPUParticles3D) and n.visible:
		var a: AABB = xf * (n as VisualInstance3D).get_aabb()
		if a.position.y < ymax:
			out = a
			has = true
	for c in n.get_children():
		if c is Node3D:
			var b := _foot_aabb(c as Node3D, xf * (c as Node3D).transform, ymax)
			if b.size != Vector3.ZERO:
				out = b if not has else out.merge(b)
				has = true
	return out


## Obstacles au sol (tous les objets posés sauf `except`), calculés depuis la géométrie.
func obstacles(except: Node3D = null) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for ch in get_children():
		if not ch is Node3D or ch == except or ch is Light3D or ch == _cut_back or ch == _cut_left:
			continue
		var bb := _foot_aabb(ch as Node3D, (ch as Node3D).transform)
		if bb.size == Vector3.ZERO or bb.end.y < 0.08 or bb.size.y < 0.08 or bb.position.y > 0.5:
			continue
		if bb.size.x > W * 0.9 and bb.size.z > D * 0.9:
			continue
		out.append(Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z))
	return out


func can_place(n: Node3D, obs: Array[Rect2]) -> bool:
	var f := footprint(n)
	if f.position.x < bx + 0.12 or f.position.y < bz + 0.12 or f.end.x > W / 2.0 - 0.05 or f.end.y > D / 2.0 - 0.05:
		return false
	var bb := _foot_aabb(n, n.transform)
	if bb.size.y < 0.08:
		return true       # tapis : peut passer sous les meubles
	var g := f.grow(-0.03)
	for o in obs:
		if g.intersects(o):
			return false
	return true


## Reconstruit la grille de navigation depuis la géométrie réelle.
func rebuild_nav() -> void:
	_init_nav()
	for o in obstacles():
		_blk(o.get_center().x, o.get_center().y, o.size.x, o.size.y)


## Meuble déplaçable touché par un rayon (le plus proche).
func movable_hit(from: Vector3, dir: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var inv := global_transform.affine_inverse()
	var lf := inv * from
	var ld := (inv.basis * dir).normalized()
	for n in movables:
		var bb := _local_aabb(n, n.transform).grow(0.05)
		if bb.size.y < 0.1:
			bb.size.y = 0.1
		var hit: Variant = bb.intersects_ray(lf, ld)
		if hit != null:
			var d := lf.distance_to(hit as Vector3)
			if d < best_d:
				best_d = d
				best = n
	return best


# =================================================================== coupe des murs
## Regroupe chaque mur extérieur avec tout ce qui y est fixé (cadres, fenêtres, étagères…).
## Quand la caméra passe derrière un mur, ce groupe s'abaisse (vue « maison de poupée »)
## au lieu de masquer l'intérieur : tout reste visible et atteignable sous tous les angles.
var _cut_back: Node3D
var _cut_left: Node3D


func _collect_walls() -> void:
	_cut_back = Node3D.new()
	_cut_back.name = "CutBack"
	_cut_left = Node3D.new()
	_cut_left.name = "CutLeft"
	var back: Array[Node3D] = []
	var left: Array[Node3D] = []
	for ch in get_children():
		if not (ch is Node3D) or ch is Light3D:
			continue
		# le matériel posé (lampe de bureau, etc.) et les meubles ne sont pas accrochés au mur
		if ch in gear_nodes.values() or ch in movables or ch.has_meta("iw"):
			continue
		var bb := _local_aabb(ch as Node3D, (ch as Node3D).transform)
		if bb.size == Vector3.ZERO:
			continue
		var thin_b := bb.end.z < bz + 0.5 and bb.size.z < 0.6 and bb.size.x < W + 1.0
		var thin_l := bb.end.x < bx + 0.5 and bb.size.x < 0.6 and bb.size.z < D + 1.0
		var mounted := bb.position.y > 0.12 or (bb.size.z if thin_b else bb.size.x) < 0.36
		if not mounted:
			continue
		if thin_b and (not thin_l or bb.end.z - bz < bb.end.x - bx):
			back.append(ch)
		elif thin_l:
			left.append(ch)
	add_child(_cut_back)
	add_child(_cut_left)
	for n in back:
		n.reparent(_cut_back, false)
	for n in left:
		n.reparent(_cut_left, false)


static func _local_aabb(n: Node3D, xf: Transform3D) -> AABB:
	var out := AABB()
	var has := false
	if n.has_meta("shadow"):
		return out
	if n is GeometryInstance3D and not (n is CPUParticles3D or n is GPUParticles3D) and n.visible:
		var a: AABB = xf * (n as VisualInstance3D).get_aabb()
		out = a
		has = true
	for c in n.get_children():
		if c is Node3D:
			var b := _local_aabb(c as Node3D, xf * (c as Node3D).transform)
			if b.size != Vector3.ZERO:
				out = b if not has else out.merge(b)
				has = true
	return out


## dir = direction (plan XZ) du centre vers la caméra.
func update_cut(dir: Vector2) -> void:
	if _cut_back == null or not is_instance_valid(_cut_back):
		return
	var fb := smoothstep(0.2, -0.35, dir.y)
	var fl := smoothstep(0.2, -0.35, dir.x)
	_cut_back.scale.y = lerpf(1.0, 0.12, fb)
	_cut_left.scale.y = lerpf(1.0, 0.12, fl)
	# cloisons intérieures : abaissées quand la pièce qu'elles ferment tourne le dos à la caméra,
	# ou quand elles cachent le personnage
	var f := Vector2(cut_focus.x, cut_focus.z)
	var has_f := is_finite(cut_focus.x)
	var dn := dir.normalized()
	for w in inner_walls:
		var node: Node3D = w.node
		if not is_instance_valid(node):
			continue
		var s := smoothstep(0.15, -0.25, dn.dot(w.n as Vector2))
		if s < 0.99 and has_f and _hides(f, dn, w.a, w.b):
			s = 1.0
		var tgt := lerpf(1.0, 0.1, s)
		if absf(node.scale.y - tgt) > 0.002:
			node.scale.y = lerpf(node.scale.y, tgt, 0.22)
			var show := node.scale.y > 0.55
			for ch in node.get_children():
				if ch.has_meta("mounted"):
					(ch as Node3D).visible = show


## La cloison [a, b] coupe-t-elle la ligne de vue du personnage (au point f) vers la caméra ?
static func _hides(f: Vector2, dn: Vector2, a: Vector2, b: Vector2) -> bool:
	var reach := 2.4            # au-delà, la ligne de vue passe au-dessus d'une cloison de 2,2 m
	var p2 := f + dn * reach
	var r := p2 - f
	var sg := b - a
	var den := r.x * sg.y - r.y * sg.x
	if absf(den) < 1e-5:
		return false
	var t := ((a.x - f.x) * sg.y - (a.y - f.y) * sg.x) / den
	var u := ((a.x - f.x) * r.y - (a.y - f.y) * r.x) / den
	return t > 0.0 and t < 1.0 and u > -0.15 and u < 1.15


func _spot(id: String, pos: Vector3, yaw: float) -> void:
	spots[id] = {"pos": pos, "yaw": yaw}


func spot(id: String) -> Dictionary:
	return spots.get(id, spots.get("center", {"pos": Vector3.ZERO, "yaw": 0.0}))


# =================================================================== navigation
func _init_nav() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, int(ceil(W / CELL)), int(ceil(D / CELL)))
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	# bord de sécurité le long des murs
	for x in astar.region.size.x:
		astar.set_point_solid(Vector2i(x, 0), true)
	for y in astar.region.size.y:
		astar.set_point_solid(Vector2i(0, y), true)


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int((p.x - bx) / CELL), 0, astar.region.size.x - 1), clampi(int((p.z - bz) / CELL), 0, astar.region.size.y - 1))


func _cell_pos(c: Vector2i) -> Vector3:
	return Vector3(bx + (c.x + 0.5) * CELL, 0, bz + (c.y + 0.5) * CELL)


## Bloque un rectangle (centre x/z, taille x/z) pour la navigation.
func _blk(cx: float, cz: float, sx: float, sz: float) -> void:
	var a := _cell(Vector3(cx - sx / 2.0 + 0.02, 0, cz - sz / 2.0 + 0.02))
	var b := _cell(Vector3(cx + sx / 2.0 - 0.02, 0, cz + sz / 2.0 - 0.02))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			astar.set_point_solid(Vector2i(x, y), true)


func nearest_free(p: Vector3) -> Vector3:
	var c := _cell(p)
	if not astar.is_point_solid(c):
		return Vector3(p.x, 0, p.z)
	# anneaux successifs : la cellule libre la plus proche (pas la première rencontrée)
	for r in range(1, 14):
		var best := Vector3.INF
		var bd := INF
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var q := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(q) and not astar.is_point_solid(q):
					var cp := _cell_pos(q)
					var dd := Vector2(cp.x - p.x, cp.z - p.z).length_squared()
					if dd < bd:
						bd = dd
						best = cp
		if bd < INF:
			return best
	return p


## Chemin entre deux points (liste de positions au sol).
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := _cell(nearest_free(from))
	var b := _cell(nearest_free(to))
	var ids := astar.get_id_path(a, b)
	for i in ids.size():
		if i == 0:
			continue
		out.append(_cell_pos(ids[i]))
	out.append(Vector3(to.x, 0, to.z))
	return out


# =================================================================== coque
func _build_shell(floor_kind: String, n_windows: int, extras: Array) -> void:
	var wall := _c(style.wall)
	var wall2 := _c(style.wall2)
	# socle du diorama
	MK.add(self, MK.rounded_box(Vector3(W + 0.6, 0.42, D + 0.6), 0.14), MK.mat(wall2.darkened(0.35), "soft"), Vector3(-0.1, -0.24, -0.1))
	# sol texturé
	var fbase := _c(style.floor)
	match floor_kind:
		"wood_light": fbase = fbase.lightened(0.22)
		"wood_dark": fbase = fbase.darkened(0.35)
		"concrete": fbase = Color("#A9A39B")
		"glow": fbase = Color("#1F1740")
	var fl := BoxMesh.new()
	fl.size = Vector3(W, 0.08, D)
	MK.add(self, fl, Tex.tri_mat(Tex.floor_tex(floor_kind, fbase, primary), 0.55, "gloss" if floor_kind in ["marble", "tile", "glow", "wood", "wood_light", "wood_dark", "herringbone"] else "matte", 0.6 if floor_kind == "glow" else 0.0), Vector3(0, -0.04, 0))
	# murs
	var brick := str(look.get("brick", ""))
	var wm := Tex.tri_mat(Tex.wall_tex("paint", wall), 0.7, "toon")
	var brick_m := Tex.tri_mat(Tex.wall_tex("bricks", Color("#A9533A")), 0.9, "toon")
	var back := BoxMesh.new()
	back.size = Vector3(W + 0.22, H, 0.22)
	MK.add(self, back, brick_m if brick in ["back", "both"] else wm, Vector3(-0.11, H / 2.0, bz - 0.11))
	var left := BoxMesh.new()
	left.size = Vector3(0.22, H, D)
	var lm := wm
	if "bricks" in extras or brick in ["left", "both"]:
		lm = brick_m
	MK.add(self, left, lm, Vector3(bx - 0.11, H / 2.0, 0))
	# chapeaux de murs (lecture « maquette »)
	MK.add(self, MK.rounded_box(Vector3(W + 0.3, 0.08, 0.3), 0.03), MK.mat(wall2.lightened(0.25), "soft"), Vector3(-0.15, H + 0.04, bz - 0.11))
	MK.add(self, MK.rounded_box(Vector3(0.3, 0.08, D + 0.04), 0.03), MK.mat(wall2.lightened(0.25), "soft"), Vector3(bx - 0.11, H + 0.04, 0.02))
	# plinthes
	var wood := _c(style.wood)
	MK.add(self, MK.rounded_box(Vector3(W, 0.1, 0.04), 0.015), MK.mat(wood.lightened(0.15)), Vector3(0, 0.05, bz + 0.02), Vector3.ZERO, Vector3.ONE, false)
	MK.add(self, MK.rounded_box(Vector3(0.04, 0.1, D), 0.015), MK.mat(wood.lightened(0.15)), Vector3(bx + 0.02, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
	# lambris, cimaise et corniche (sauf murs de briques et baies panoramiques)
	var pano := "panorama" in extras or "bay_window" in extras
	var lk_back := look.duplicate()
	if brick in ["back", "both"] or pano:
		lk_back["wains"] = ""
		lk_back["mould"] = false
	var lk_left := look.duplicate()
	if brick in ["left", "both"] or "bricks" in extras:
		lk_left["wains"] = ""
		lk_left["mould"] = false
	# éclairage d'ambiance : guirlande chaude, ou corniche lumineuse (luxe)
	var top := H - 0.2
	if str(look.get("lights", "fairy")) == "fairy":
		HomeLook.fairy_lights(self, Vector3(bx + 0.2, top, bz + 0.07), Vector3(bx + W - 0.25, top, bz + 0.07))
		HomeLook.fairy_lights(self, Vector3(bx + 0.07, top, bz + 0.2), Vector3(bx + 0.07, top, bz + D - 0.25))
	else:
		var warm := MK.mat(Color("#FFE2B0"), "glow", 1.3)
		MK.add(self, MK.rounded_box(Vector3(W - 0.1, 0.025, 0.04), 0.01), warm, Vector3(0.05, H - 0.13, bz + 0.06), Vector3.ZERO, Vector3.ONE, false)
		MK.add(self, MK.rounded_box(Vector3(0.04, 0.025, D - 0.1), 0.01), warm, Vector3(bx + 0.06, H - 0.13, 0.05), Vector3.ZERO, Vector3.ONE, false)
	if str(style.get("id", "")) == "gaming":
		# bandeau RGB réservé au style gaming (couleur préférée du joueur)
		MK.add(self, MK.rounded_box(Vector3(W - 0.1, 0.03, 0.03), 0.01), MK.mat(fav_primary, "glow", 2.0), Vector3(0.05, H - 0.32, bz + 0.03), Vector3.ZERO, Vector3.ONE, false)
		MK.add(self, MK.rounded_box(Vector3(0.03, 0.03, D - 0.1), 0.01), MK.mat(fav_primary, "glow", 2.0), Vector3(bx + 0.03, H - 0.32, 0.05), Vector3.ZERO, Vector3.ONE, false)
	# fenêtres
	var panorama := "panorama" in extras or "bay_window" in extras
	var n_left := 0
	if n_windows >= 2:
		n_left = 1
	if n_windows >= 6 and D >= 10.0:
		n_left = 2
	var n_back := maxi(1, n_windows - n_left)
	# segments libres du mur du fond (entre le lit et le bureau, puis après le bureau)
	var min_len := 1.7 if panorama else 1.15
	var segs: Array = []
	# V5 : fenêtres du fond seulement dans le studio (entre lit et bureau, après le bureau)
	# et là où le plan le prévoit (jamais derrière une cuisine, une salle de bain ou une tête de lit)
	var wf := bx + float(core.get("win_from", 1.85))
	var raw_segs: Array = [[wf, _desk_l], [_desk_r, (ex - 0.25) if CW < W - 0.1 else (W / 2.0 - 0.15)]]
	for sg in plan_d.get("win_back", []):
		raw_segs.append([bx + float(sg[0]), bx + float(sg[1])])
	for sg in raw_segs:
		if sg[1] - sg[0] >= min_len:
			segs.append(sg)
	var placed := 0
	var first_x := NAN
	var back_spans: Array = []
	var cap_total := 0
	for sg in segs:
		cap_total += maxi(1, int((sg[1] - sg[0]) / (2.6 if panorama else 1.9)))
	var want := mini(n_back, cap_total)
	for sg in segs:
		if placed >= want:
			break
		var cap := maxi(1, int((sg[1] - sg[0]) / (2.6 if panorama else 1.9)))
		var k := mini(cap, want - placed)
		var span: float = sg[1] - sg[0]
		for i in k:
			var x: float = sg[0] + span * (i + 0.5) / k
			var wwid := minf(1.5, span / k - 0.5) if not panorama else minf(2.4, span / k - 0.35)
			var wh := 1.05 if not panorama else H - 0.55
			var cy := 1.55 if not panorama else 0.25 + wh / 2.0
			_window(Vector3(x, cy, bz + 0.005), Vector2(wwid, wh), 0.0)
			back_spans.append([x - wwid / 2.0 - 0.25, x + wwid / 2.0 + 0.25])
			if is_nan(first_x):
				first_x = x
			placed += 1
	# fenêtres restantes : mur de gauche (loin de la porte)
	n_left = clampi(n_left + (n_back - placed), 0, 2)
	win_left.clear()
	if core.has("win_left"):
		for v in core.win_left:
			_window(Vector3(bx + 0.005, 1.6, bz + float(v)), Vector2(1.3, 1.0), 90.0)
			win_left.append(bz + float(v))
	else:
		for i in n_left:
			# 1re : au-dessus du lit ; 2e : après la vitrine à trophées, jamais sur la porte
			var z := bz + 1.05 if i == 0 else maxf(bz + D * 0.6, bz + 4.45)
			if i > 0 and (z + 0.7 > entry_z - 0.6 or z + 0.7 > ez):
				break
			_window(Vector3(bx + 0.005, 1.6, z), Vector2(1.3, 1.0), 90.0)
			win_left.append(z)
	# lambris, cimaise et moulures : interrompus derrière les cuisines, salles de bain, portes, vitrines
	var sk_back: Array = []
	for sg in plan_d.get("skip_back", []):
		sk_back.append([bx + float(sg[0]), bx + float(sg[1])])
	var mould_back: Array = sk_back.duplicate()
	mould_back.append_array(back_spans)
	mould_back.append([_desk_l, _desk_r])
	mould_back.append([bx + 0.1, bx + 1.6])
	HomeLook.dress_wall(self, lk_back, bx, W, bz, true, H, sk_back, mould_back)
	var sk_left: Array = [[entry_z - 0.6, entry_z + 0.6], [trophy_z - 0.75, trophy_z + 0.85]]
	for sg in plan_d.get("skip_left", []):
		sk_left.append([bz + float(sg[0]), bz + float(sg[1])])
	var mould_left: Array = sk_left.duplicate()
	for z in win_left:
		mould_left.append([z - 0.65, z + 0.65])
	HomeLook.dress_wall(self, lk_left, bz, D, bx, false, H, sk_left, mould_left)
	if is_nan(first_x):
		_spot("window", Vector3(bx + 1.1, 0, bz + 1.05), -PI / 2.0)
		MK.hotspot(self, "window", Vector3(0.3, 1.2, 1.4), Vector3(bx + 0.1, 1.6, bz + 1.05))
	else:
		_spot("window", Vector3(first_x, 0, bz + 1.1), PI)
		MK.hotspot(self, "window", Vector3(1.4, 1.2, 0.3), Vector3(first_x, 1.55, bz + 0.1))


func _window(pos: Vector3, size: Vector2, rot_y: float) -> void:
	var n := MK.node(self, "Window", pos)
	n.rotation_degrees.y = rot_y
	var q := QuadMesh.new()
	q.size = size
	var m := Tex.panel_mat(Tex.window_view(phase, int(pos.x * 7 + pos.z * 3), city_id))
	m.set_meta("seed", int(pos.x * 7 + pos.z * 3))
	_window_mats.append(m)
	MK.add(n, q, m, Vector3(0, 0, 0.012), Vector3.ZERO, Vector3.ONE, false)
	var fc := OFFWHITE if str(style.get("id", "")) in ["minimal", "modern"] else _c(style.wood).lightened(0.1)
	var t := 0.07
	MK.add(n, MK.rounded_box(Vector3(size.x + t * 2, t, 0.08), 0.02), MK.mat(fc), Vector3(0, size.y / 2.0 + t / 2.0, 0.03))
	MK.add(n, MK.rounded_box(Vector3(size.x + t * 2 + 0.12, t * 1.3, 0.2), 0.025), MK.mat(fc), Vector3(0, -size.y / 2.0 - t / 2.0, 0.08))
	MK.add(n, MK.rounded_box(Vector3(t, size.y, 0.08), 0.02), MK.mat(fc), Vector3(-size.x / 2.0 - t / 2.0, 0, 0.03))
	MK.add(n, MK.rounded_box(Vector3(t, size.y, 0.08), 0.02), MK.mat(fc), Vector3(size.x / 2.0 + t / 2.0, 0, 0.03))
	MK.add(n, MK.rounded_box(Vector3(0.035, size.y, 0.05), 0.01), MK.mat(fc), Vector3(0, 0, 0.03), Vector3.ZERO, Vector3.ONE, false)
	# rideaux (couleur du style)
	var cc := _c(style.rug).lightened(0.15)
	var cm := Tex.tri_mat(Tex.fabric_tex(cc, cc.darkened(0.06)), 3.0, "soft")
	var cm2 := MK.mat(cc.darkened(0.12), "soft")
	var top_y := size.y / 2.0 + 0.14
	var bot_y := -size.y / 2.0 - 0.16
	for sx in [-1, 1]:
		for f in 5:
			var fx: float = sx * (size.x / 2.0 + 0.04 + f * 0.055)
			var bulge := 0.035 * sin(f * 1.7)
			MK.add(n, MK.strand([Vector3(fx, top_y, 0.1), Vector3(fx + sx * 0.01, 0.1, 0.11 + bulge), Vector3(fx + sx * 0.03, bot_y + 0.2, 0.1 + bulge), Vector3(fx + sx * 0.05, bot_y, 0.1)], 0.042, 0.05, 1.0, 10, 7), cm if f % 2 == 0 else cm2)
		# embrasse
		MK.add(n, MK.torus_mesh(0.1, 0.13, 18, 6), MK.mat(GOLD, "metal"), Vector3(sx * (size.x / 2.0 + 0.16), -size.y * 0.12, 0.12), Vector3(90, 0, 0), Vector3(1.1, 1, 0.5), false)
	MK.add(n, MK.cyl_mesh(0.018, 0.018, size.x + 0.7, 8), MK.mat(GREY, "metal"), Vector3(0, size.y / 2.0 + 0.16, 0.1), Vector3(0, 0, 90), Vector3.ONE, false)


## Ambiance lumineuse : "day", "sunset", "night".
func set_phase(p: String) -> void:
	phase = p
	for m in _window_mats:
		m.albedo_texture = Tex.window_view(p, int(m.get_meta("seed", 1)), city_id)
	var k := {"day": 0.3, "sunset": 0.65}.get(p, 1.0) as float
	for al in amb_lights:
		if is_instance_valid(al[0]):
			(al[0] as OmniLight3D).light_energy = float(al[1]) * k
	_apply_lamp()


func _apply_lamp() -> void:
	if _lamp_light:
		var night := phase != "day"
		_lamp_light.light_energy = (1.4 if phase == "night" else 0.8) if (lamp_on and night) else (0.35 if lamp_on else 0.0)
	if _lamp_shade:
		_lamp_shade.material_override = MK.mat(_c(style.lamp), "glow", 1.4) if lamp_on else MK.mat(_c(style.lamp).darkened(0.35), "soft")


func toggle_lamp() -> void:
	lamp_on = not lamp_on
	_apply_lamp()


# =================================================================== mobilier
func _build_bed() -> void:
	var o: Dictionary = (core.get("bed_o", {}) as Dictionary).duplicate()
	if not o.has("duvet"):
		o["duvet"] = str(style.bed)
	if not o.has("wood"):
		o["wood"] = str(style.wood)
	if not o.has("throw"):
		o["throw"] = accent.to_html(false)
	var bw := float(o.get("w", 1.4))
	var bl := float(o.get("l", 2.05))
	var b: Array = core.get("bed", [0.1 + bw / 2.0, bl / 2.0 + 0.02, 0.0])
	var n := Furn.bed(self, "Bed", Vector3(bx + float(b[0]), 0, bz + float(b[1])), float(b[2]), o)
	_bed_node = n
	MK.hotspot(n, "bed", Vector3(bw, 0.8, bl), Vector3(0, 0.4, 0))
	_spot("bed", n.transform * Vector3(bw / 2.0 + 0.35, 0, 0.2), n.rotation.y - PI / 2.0)
	_spot("bed_lie", n.transform * Vector3(0, 0.6, -0.15), n.rotation.y)


func _build_nightstand() -> void:
	var o: Dictionary = core.get("bed_o", {})
	var bw := float(o.get("w", 1.4))
	var bl := float(o.get("l", 2.05))
	var side := float(core.get("ns_side", 1))
	var p := _bed_node.transform * Vector3(side * (bw / 2.0 + 0.3), 0, -bl / 2.0 + 0.25)
	var n := Furn.nightstand(self, "Nightstand", p, _bed_node.rotation_degrees.y, _c(style.wood), _c(style.lamp))
	for ch in n.get_children():
		if ch is MeshInstance3D and absf((ch as Node3D).position.y - 0.82) < 0.01:
			_lamp_shade = ch
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = _c(style.lamp)
	_lamp_light.omni_range = 3.2
	_lamp_light.light_energy = 1.2
	_lamp_light.position = Vector3(-0.06, 0.95, 0.12)
	n.add_child(_lamp_light)
	MK.hotspot(n, "lamp", Vector3(0.5, 1.0, 0.5), Vector3(0, 0.5, 0))


# ------------------------------------------------------------------ bureau
## Emplacement du bureau calculé AVANT les murs : les fenêtres évitent cette zone
## (aucun écran, ordinateur, baie ou étagère ne peut se retrouver devant une vitre).
var _desk_l := 0.0
var win_left: Array[float] = []    # fenêtres du mur de gauche (z)
var _desk_r := 0.0


func _plan_desk(decor_i: int, comp_i: int) -> void:
	_desk_w = [1.25, 1.3, 1.6, 1.6, 2.0, 2.2, 2.4][clampi(decor_i, 0, 6)]
	var bw := float((core.get("bed_o", {}) as Dictionary).get("w", 1.4))
	var min_x := bx + float(core.get("desk_min", 0.1 + bw + 0.55)) + _desk_w / 2.0 + 0.05
	_desk_x = maxf(bx + CW * 0.6, min_x)
	_desk_x = minf(_desk_x, ex - 0.8 - _desk_w / 2.0) if CW > 6.5 else minf(_desk_x, ex - 0.15 - _desk_w / 2.0)
	_desk_x = maxf(_desk_x, min_x)
	# écrans latéraux (3 moniteurs) et baie serveur débordent du plateau
	var over := 0.35 if comp_i >= 6 else 0.1
	_desk_l = _desk_x - _desk_w / 2.0 - over - 0.25
	_desk_r = _desk_x + _desk_w / 2.0 + over + 0.25 + (0.75 if comp_i >= 7 else 0.0)


func _build_desk(decor_i: int, st: Dictionary) -> void:
	var wood := _c(style.wood)
	var dd := 0.68 if decor_i >= 2 else 0.6
	var dz := bz + dd / 2.0 + 0.04
	var n := MK.node(self, "Desk", Vector3(_desk_x, 0, dz))
	gear_nodes["decor"] = n
	var top_c := wood if decor_i < 5 else (DARK.lightened(0.1) if str(style.get("id", "")) != "cosy" else wood.darkened(0.1))
	if decor_i == 0:
		# petite table simple
		MK.add(n, MK.rounded_box(Vector3(_desk_w, 0.05, dd), 0.02), MK.mat(top_c), Vector3(0, DESK_H - 0.025, 0))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				MK.add(n, MK.cyl_mesh(0.025, 0.025, DESK_H - 0.05, 8), MK.mat(top_c.darkened(0.2)), Vector3(sx * (_desk_w / 2 - 0.06), (DESK_H - 0.05) / 2.0, sz * (dd / 2 - 0.06)))
	else:
		MK.add(n, MK.rounded_box(Vector3(_desk_w, 0.06, dd), 0.025), MK.mat(top_c, "gloss" if decor_i >= 5 else "matte"), Vector3(0, DESK_H - 0.03, 0))
		# caisson à tiroirs + pied
		MK.add(n, MK.rounded_box(Vector3(0.42, DESK_H - 0.06, dd - 0.06), 0.03), MK.mat(top_c.darkened(0.08)), Vector3(_desk_w / 2 - 0.24, (DESK_H - 0.06) / 2.0, 0))
		for i in 3:
			MK.add(n, MK.rounded_box(Vector3(0.36, 0.16, 0.02), 0.015), MK.mat(top_c.lightened(0.06)), Vector3(_desk_w / 2 - 0.24, 0.13 + i * 0.2, dd / 2 - 0.02))
			MK.add(n, MK.rounded_box(Vector3(0.1, 0.02, 0.02), 0.008), MK.mat(GREY, "metal"), Vector3(_desk_w / 2 - 0.24, 0.17 + i * 0.2, dd / 2 + 0.005))
		MK.add(n, MK.rounded_box(Vector3(0.06, DESK_H - 0.06, dd - 0.1), 0.02), MK.mat(top_c.darkened(0.12)), Vector3(-_desk_w / 2 + 0.06, (DESK_H - 0.06) / 2.0, 0))
	if decor_i >= 4:
		# LED sous le bureau
		MK.add(n, MK.rounded_box(Vector3(_desk_w - 0.1, 0.02, 0.02), 0.008), MK.mat(accent, "glow", 2.5), Vector3(0, DESK_H - 0.07, dd / 2 - 0.03), Vector3.ZERO, Vector3.ONE, false)
	_blk(_desk_x, dz, _desk_w + 0.1, dd + 0.1)
	# chaise
	var chair_z := dz + dd / 2.0 + 0.42
	_build_chair(Vector3(_desk_x - 0.05, 0, chair_z), decor_i)
	_spot("desk", Vector3(_desk_x - 0.05, 0, chair_z), PI)
	_spot("desk_front", Vector3(_desk_x - 0.05, 0, chair_z + 0.55), PI)
	# ordinateur, micro, lumière de bureau
	var comp_i := DB.tier_index("computer", str(st.gear.get("computer", "pc_old_laptop")))
	var aud_i := DB.tier_index("audio", str(st.gear.get("audio", "mic_phone")))
	_build_computer(n, comp_i, dd)
	_build_audio(n, aud_i, dd)
	if decor_i >= 3:
		_build_wall_shelves(decor_i)
	# décor sur le bureau
	MK.add(n, MK.cyl_mesh(0.04, 0.035, 0.09, 12), MK.mat(accent.lightened(0.2), "gloss"), Vector3(-_desk_w / 2 + 0.16, DESK_H + 0.045, dd / 2 - 0.15))
	MK.add(n, MK.torus_mesh(0.02, 0.035, 12, 6), MK.mat(accent.lightened(0.2), "gloss"), Vector3(-_desk_w / 2 + 0.205, DESK_H + 0.05, dd / 2 - 0.15), Vector3(0, 0, 90))
	MK.hotspot(n, "computer", Vector3(_desk_w, 1.0, dd + 0.2), Vector3(0, DESK_H + 0.3, 0))


func _build_chair(pos: Vector3, decor_i: int) -> void:
	var n := MK.node(self, "Chair", pos)
	var cc := accent.darkened(0.2) if decor_i >= 1 else _c(style.wood)
	if decor_i == 0:
		# tabouret
		MK.add(n, MK.cyl_mesh(0.2, 0.2, 0.06, 18), MK.mat(cc.lightened(0.1)), Vector3(0, SEAT_H - 0.03, 0))
		for a in 3:
			var ang := TAU * a / 3.0
			MK.add(n, MK.cyl_mesh(0.02, 0.025, SEAT_H - 0.05, 8), MK.mat(cc.darkened(0.15)), Vector3(cos(ang) * 0.13, (SEAT_H - 0.05) / 2.0, sin(ang) * 0.13), Vector3(sin(ang) * 6, 0, -cos(ang) * 6))
		return
	var gaming := decor_i >= 5
	# piètement à roulettes
	for a in 5:
		var ang := TAU * a / 5.0
		MK.add(n, MK.rounded_box(Vector3(0.3, 0.035, 0.05), 0.015), MK.mat(DARK), Vector3(cos(ang) * 0.14, 0.06, sin(ang) * 0.14), Vector3(0, -rad_to_deg(ang), 0))
		MK.add(n, MK.sphere_mesh(0.03), MK.mat(DARK.darkened(0.3)), Vector3(cos(ang) * 0.27, 0.03, sin(ang) * 0.27))
	MK.add(n, MK.cyl_mesh(0.03, 0.03, SEAT_H - 0.12, 10), MK.mat(GREY, "metal"), Vector3(0, (SEAT_H - 0.12) / 2.0 + 0.06, 0))
	MK.add(n, MK.rounded_box(Vector3(0.5, 0.09, 0.48), 0.04), MK.mat(cc, "soft"), Vector3(0, SEAT_H - 0.04, 0))
	# dossier face au bureau : dans le dos du joueur (côté +z)
	var bh := 0.75 if gaming else 0.55
	MK.add(n, MK.rounded_box(Vector3(0.48, bh, 0.09), 0.06), MK.mat(cc, "soft"), Vector3(0, SEAT_H + bh / 2.0 + 0.02, 0.24), Vector3(-8, 0, 0))
	if gaming:
		MK.add(n, MK.rounded_box(Vector3(0.12, bh * 0.7, 0.1), 0.04), MK.mat(primary, "soft"), Vector3(0, SEAT_H + bh / 2.0 + 0.05, 0.25), Vector3(-8, 0, 0))
		for sx in [-1, 1]:
			MK.add(n, MK.rounded_box(Vector3(0.06, 0.04, 0.32), 0.02), MK.mat(DARK), Vector3(sx * 0.27, SEAT_H + 0.18, 0.02))
	MK.hotspot(n, "chair", Vector3(0.55, 1.0, 0.55), Vector3(0, 0.5, 0))


# ------------------------------------------------------------------ ordinateur
func _screen(parent: Node3D, size: Vector2, pos: Vector3, kind := "edit", rot := Vector3.ZERO) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := MK.add(parent, q, Tex.panel_mat(Tex.screen_tex(primary, kind), 1.15), pos, rot, Vector3.ONE, false)
	mi.name = "Screen"


func _monitor(parent: Node3D, pos: Vector3, w: float, h: float, yaw := 0.0, kind := "edit", curved := false) -> void:
	var m := MK.node(parent, "Monitor", pos)
	m.rotation_degrees.y = yaw
	MK.add(m, MK.rounded_box(Vector3(0.22, 0.02, 0.16), 0.008), MK.mat(DARK), Vector3(0, 0.01, 0))
	MK.add(m, MK.rounded_box(Vector3(0.05, 0.2, 0.04), 0.012), MK.mat(DARK), Vector3(0, 0.11, -0.02))
	MK.add(m, MK.rounded_box(Vector3(w, h, 0.04), 0.015), MK.mat(DARK.darkened(0.2), "gloss"), Vector3(0, 0.2 + h / 2.0, 0), Vector3(-4, 0, 0) if not curved else Vector3(-4, 0, 0), Vector3(1, 1, 1))
	_screen(m, Vector2(w - 0.04, h - 0.04), Vector3(0, 0.2 + h / 2.0, 0.022), kind, Vector3(-4, 0, 0))


func _build_computer(desk: Node3D, i: int, dd: float) -> void:
	var g := MK.node(desk, "Computer", Vector3(0, DESK_H, -0.02))
	gear_nodes["computer"] = g
	if i <= 2:
		# ordinateurs portables
		var body_c: Color = [Color("#6E6A80"), Color("#3B3550"), Color("#C9CCD8")][i]
		var thick := [0.04, 0.025, 0.018][i] as float
		var lap := MK.node(g, "Laptop", Vector3(0, 0, 0.02))
		if i == 2:
			# support incliné
			MK.add(lap, MK.rounded_box(Vector3(0.3, 0.08, 0.22), 0.01), MK.mat(GREY, "metal"), Vector3(0, 0.04, -0.02), Vector3(10, 0, 0))
			lap.position.y = 0.08
		MK.add(lap, MK.rounded_box(Vector3(0.42, thick, 0.3), 0.012), MK.mat(body_c, "metal" if i == 2 else "matte"), Vector3(0, thick / 2.0, 0))
		MK.add(lap, MK.rounded_box(Vector3(0.36, 0.004, 0.14), 0.002), MK.mat(DARK), Vector3(0, thick + 0.002, -0.04))
		var lid := MK.node(lap, "Lid", Vector3(0, thick, -0.15))
		lid.rotation_degrees.x = -14
		MK.add(lid, MK.rounded_box(Vector3(0.42, 0.28, 0.014), 0.012), MK.mat(body_c, "metal" if i == 2 else "matte"), Vector3(0, 0.14, 0))
		_screen(lid, Vector2(0.38, 0.24), Vector3(0, 0.14, 0.009), "edit")
		if i == 0:
			# autocollants sur le vieux portable (face arrière)
			MK.add(lid, MK.sphere_mesh(0.03), MK.mat(accent, "toon"), Vector3(0.1, 0.18, -0.008), Vector3.ZERO, Vector3(1, 1, 0.15))
		if i == 2:
			MK.add(g, MK.rounded_box(Vector3(0.4, 0.02, 0.13), 0.008), MK.mat(OFFWHITE), Vector3(0, 0.01, 0.2))
		MK.add(g, MK.rounded_box(Vector3(0.06, 0.02, 0.1), 0.01), MK.mat(OFFWHITE if i == 2 else DARK), Vector3(0.3, 0.01, 0.18))
		return
	# poste fixe : écran(s), clavier, souris, tour
	var n_mon := 1 if i <= 4 else (2 if i == 5 else 3)
	var mw := 0.62 if i != 4 else 0.78
	var mh := 0.36 if i != 4 else 0.36
	if n_mon == 1:
		_monitor(g, Vector3(0, 0, -0.12), mw, mh, 0, "edit", i == 4)
	elif n_mon == 2:
		_monitor(g, Vector3(-0.33, 0, -0.1), 0.6, 0.35, 12, "edit")
		_monitor(g, Vector3(0.33, 0, -0.1), 0.6, 0.35, -12, "stats")
	else:
		_monitor(g, Vector3(0, 0.02, -0.14), 0.62, 0.36, 0, "edit")
		_monitor(g, Vector3(-0.64, 0, -0.04), 0.55, 0.33, 22, "stats")
		_monitor(g, Vector3(0.64, 0, -0.04), 0.55, 0.33, -22, "chat")
	MK.add(g, MK.rounded_box(Vector3(0.46, 0.025, 0.15), 0.01), MK.mat(DARK if i != 4 else DARK.darkened(0.2)), Vector3(-0.02, 0.0125, 0.16))
	if i >= 4:
		MK.add(g, MK.rounded_box(Vector3(0.44, 0.006, 0.13), 0.004), MK.mat(primary, "glow", 1.8), Vector3(-0.02, 0.027, 0.16), Vector3.ZERO, Vector3.ONE, false)
	MK.add(g, MK.rounded_box(Vector3(0.3, 0.005, 0.24), 0.004), MK.mat(DARK.lightened(0.15)), Vector3(0.36, 0.003, 0.15))
	MK.add(g, MK.sphere_mesh(0.035), MK.mat(DARK), Vector3(0.36, 0.015, 0.15), Vector3.ZERO, Vector3(0.8, 0.45, 1.2))
	# tour à côté du bureau (au sol)
	var tower := MK.node(desk, "Tower", Vector3(-_desk_w / 2.0 + 0.22, 0, dd / 2.0 - 0.1))
	var th := 0.48 if i < 6 else 0.6
	MK.add(tower, MK.rounded_box(Vector3(0.22, th, 0.46), 0.025), MK.mat(DARK if i != 3 else OFFWHITE.darkened(0.08), "gloss"), Vector3(0, th / 2.0 + 0.02, 0))
	if i >= 4:
		# panneau vitré + ventilateurs RGB
		MK.add(tower, MK.rounded_box(Vector3(0.01, th - 0.06, 0.4), 0.005), MK.mat(primary.lightened(0.3), "glass"), Vector3(0.115, th / 2.0 + 0.02, 0), Vector3.ZERO, Vector3.ONE, false)
		for k in 2:
			MK.add(tower, MK.torus_mesh(0.05, 0.065, 16, 6), MK.mat(accent if k == 0 else primary, "glow", 2.2), Vector3(0.1, th * 0.35 + k * th * 0.38, 0.05), Vector3(0, 0, 90), Vector3.ONE, false)
	else:
		MK.add(tower, MK.sphere_mesh(0.012), MK.mat(Color("#4FE3C1"), "glow", 2.0), Vector3(0, th - 0.05, 0.232), Vector3.ZERO, Vector3.ONE, false)
	if i >= 7:
		# baie de serveurs
		var rack := MK.node(self, "Rack", Vector3(_desk_x + _desk_w / 2.0 + 0.38, 0, bz + 0.32))
		MK.add(rack, MK.rounded_box(Vector3(0.55, 1.5, 0.55), 0.03), MK.mat(DARK.darkened(0.1), "gloss"), Vector3(0, 0.75, 0))
		for r in 8:
			MK.add(rack, MK.rounded_box(Vector3(0.48, 0.12, 0.02), 0.01), MK.mat(DARK.lightened(0.12)), Vector3(0, 0.2 + r * 0.16, 0.28))
			var led := MK.add(rack, MK.sphere_mesh(0.012), MK.mat(Color("#4FE3C1") if r % 2 == 0 else accent, "glow", 2.4), Vector3(0.18, 0.2 + r * 0.16, 0.295), Vector3.ZERO, Vector3.ONE, false)
			_blinkers.append(led)
		_blk(rack.position.x, rack.position.z, 0.6, 0.6)


# ------------------------------------------------------------------ audio
func _build_audio(desk: Node3D, i: int, dd: float) -> void:
	var g := MK.node(desk, "Audio", Vector3(-_desk_w / 2.0 + 0.3, DESK_H, 0.02))
	gear_nodes["audio"] = g
	match i:
		0:
			# micro du téléphone : un téléphone posé
			MK.add(g, MK.rounded_box(Vector3(0.12, 0.02, 0.08), 0.008), MK.mat(DARK), Vector3(0, 0.01, 0.1), Vector3(0, 20, 0))
			var ph := MK.node(g, "Phone", Vector3(0, 0.02, 0.1))
			ph.rotation_degrees = Vector3(-18, 20, 0)
			MK.add(ph, MK.rounded_box(Vector3(0.09, 0.17, 0.014), 0.014), MK.mat(Color("#4A4560"), "gloss"), Vector3(0, 0.085, 0))
			_screen(ph, Vector2(0.078, 0.15), Vector3(0, 0.085, 0.0085), "chat")
			MK.add(ph, MK.capsule_mesh(0.012, 0.05), MK.mat(Color("#FF62D0"), "glow", 1.4), Vector3(0, 0.2, 0.02), Vector3.ZERO, Vector3.ONE, false)
		1:
			# micro-cravate + câble enroulé
			MK.add(g, MK.rounded_box(Vector3(0.06, 0.02, 0.09), 0.01), MK.mat(DARK), Vector3(0, 0.01, 0.12))
			MK.add(g, MK.torus_mesh(0.05, 0.058, 20, 5), MK.mat(DARK), Vector3(0.1, 0.004, 0.1))
			MK.add(g, MK.capsule_mesh(0.012, 0.04), MK.mat(DARK.lightened(0.1)), Vector3(0.12, 0.012, 0.18), Vector3(90, 0, 0))
		2:
			# micro USB sur petit trépied
			_mini_tripod(g, Vector3(0, 0, 0.05), 0.16)
			MK.add(g, MK.capsule_mesh(0.045, 0.2), MK.mat(DARK.lightened(0.08), "gloss"), Vector3(0, 0.26, 0.05))
			MK.add(g, MK.cyl_mesh(0.046, 0.046, 0.08, 14), MK.mat(GREY, "metal"), Vector3(0, 0.3, 0.05))
		_:
			# bras articulé + micro (dynamique ou statique)
			var arm := MK.node(g, "Arm", Vector3(-0.05, 0, -0.2))
			MK.add(arm, MK.rounded_box(Vector3(0.06, 0.08, 0.08), 0.01), MK.mat(DARK), Vector3(0, 0.04, 0))
			MK.add(arm, MK.cyl_mesh(0.012, 0.012, 0.5, 8), MK.mat(DARK), Vector3(0, 0.3, 0.08), Vector3(25, 0, 0))
			MK.add(arm, MK.cyl_mesh(0.012, 0.012, 0.45, 8), MK.mat(DARK), Vector3(0.0, 0.52, 0.38), Vector3(-70, 0, 0))
			var mic := MK.node(arm, "Mic", Vector3(0, 0.45, 0.6))
			if i == 3:
				MK.add(mic, MK.capsule_mesh(0.04, 0.18), MK.mat(DARK, "gloss"), Vector3.ZERO, Vector3(-20, 0, 0))
				MK.add(mic, MK.sphere_mesh(0.045), MK.mat(GREY, "metal"), Vector3(0, 0.07, 0.03))
			else:
				MK.add(mic, MK.torus_mesh(0.06, 0.07, 18, 6), MK.mat(GREY, "metal"), Vector3.ZERO, Vector3(0, 0, 0))
				MK.add(mic, MK.capsule_mesh(0.042, 0.2), MK.mat(GOLD if i >= 5 else OFFWHITE.darkened(0.1), "metal"), Vector3.ZERO)
				# filtre anti-pop
				MK.add(mic, MK.cyl_mesh(0.08, 0.08, 0.008, 20), MK.mat(DARK, "glass"), Vector3(0, 0.0, 0.14), Vector3(90, 0, 0), Vector3.ONE, false)
				MK.add(mic, MK.torus_mesh(0.075, 0.085, 20, 5), MK.mat(DARK), Vector3(0, 0.0, 0.14), Vector3(90, 0, 0))
	if i >= 5:
		# interface audio (boutons lumineux) + casque sur support
		MK.add(g, MK.rounded_box(Vector3(0.22, 0.06, 0.14), 0.015), MK.mat(Color("#C83A4E") if i == 5 else DARK), Vector3(0.18, 0.03, 0.12))
		for k in 2:
			MK.add(g, MK.torus_mesh(0.016, 0.022, 12, 4), MK.mat(Color("#4FE3C1"), "glow", 2.0), Vector3(0.13 + k * 0.08, 0.06, 0.15), Vector3.ZERO, Vector3.ONE, false)
		var hs := MK.node(desk, "Headset", Vector3(_desk_w / 2.0 - 0.15, DESK_H, -0.18))
		MK.add(hs, MK.cyl_mesh(0.05, 0.06, 0.02, 14), MK.mat(DARK), Vector3(0, 0.01, 0))
		MK.add(hs, MK.cyl_mesh(0.01, 0.01, 0.3, 8), MK.mat(DARK), Vector3(0, 0.16, 0))
		MK.add(hs, MK.torus_mesh(0.09, 0.11, 20, 6), MK.mat(DARK.lightened(0.1)), Vector3(0, 0.25, 0), Vector3(0, 0, 0), Vector3(1, 1, 0.4))
		for sx in [-1, 1]:
			MK.add(hs, MK.cyl_mesh(0.045, 0.045, 0.04, 14), MK.mat(accent), Vector3(sx * 0.1, 0.2, 0), Vector3(0, 0, 90))
	if i >= 6:
		# console de mixage + enceintes de monitoring
		var con := MK.node(self, "Console", Vector3(_desk_x, 0, bz + 0.95 + 0.6))
		con.position = Vector3(_desk_x + _desk_w / 2.0 + 0.45, 0, bz + 0.9)
		MK.add(con, MK.rounded_box(Vector3(0.5, 0.7, 0.45), 0.03), MK.mat(DARK.lightened(0.05)), Vector3(0, 0.35, 0))
		MK.add(con, MK.rounded_box(Vector3(0.48, 0.06, 0.4), 0.02), MK.mat(DARK.darkened(0.2)), Vector3(0, 0.73, 0), Vector3(12, 0, 0))
		for k in 6:
			MK.add(con, MK.rounded_box(Vector3(0.02, 0.012, 0.06), 0.004), MK.mat(OFFWHITE), Vector3(-0.2 + k * 0.08, 0.77, 0.02 + (k % 3) * 0.03))
			var led := MK.add(con, MK.sphere_mesh(0.01), MK.mat(Color("#4FE3C1") if k < 4 else accent, "glow", 2.0), Vector3(-0.2 + k * 0.08, 0.77, -0.12), Vector3.ZERO, Vector3.ONE, false)
			_blinkers.append(led)
		_blk(con.position.x, con.position.z, 0.55, 0.5)
		for sx in [-1, 1]:
			var sp := MK.node(desk, "Speaker", Vector3(sx * (_desk_w / 2.0 - 0.12), DESK_H, -0.18))
			MK.add(sp, MK.rounded_box(Vector3(0.16, 0.26, 0.18), 0.02), MK.mat(DARK, "gloss"), Vector3(0, 0.13, 0))
			MK.add(sp, MK.cyl_mesh(0.05, 0.05, 0.01, 16), MK.mat(GREY, "metal"), Vector3(0, 0.09, 0.09), Vector3(90, 0, 0))
			MK.add(sp, MK.cyl_mesh(0.02, 0.02, 0.01, 12), MK.mat(GREY, "metal"), Vector3(0, 0.2, 0.09), Vector3(90, 0, 0))
	if i >= 7:
		# panneaux acoustiques au mur
		for r in 2:
			for k in 3:
				var px := _desk_x - 0.6 + k * 0.6
				MK.add(self, MK.rounded_box(Vector3(0.5, 0.42, 0.06), 0.05), MK.mat(primary.darkened(0.35) if (r + k) % 2 == 0 else accent.darkened(0.4), "soft"), Vector3(px, 1.45 + r * 0.48, bz + 0.035))
	MK.hotspot(g, "mic", Vector3(0.35, 0.6, 0.35), Vector3(0, 0.3, 0))


func _mini_tripod(parent: Node3D, pos: Vector3, h: float) -> void:
	for a in 3:
		var ang := TAU * a / 3.0 + 0.5
		MK.add(parent, MK.cyl_mesh(0.007, 0.007, h, 6), MK.mat(DARK), pos + Vector3(cos(ang) * 0.04, h / 2.0, sin(ang) * 0.04), Vector3(sin(ang) * 18, 0, -cos(ang) * 18), Vector3.ONE, false)


# ------------------------------------------------------------------ étagères murales
func _build_wall_shelves(decor_i: int) -> void:
	var wood := _c(style.wood)
	var x := _desk_x
	for r in (2 if decor_i >= 4 else 1):
		var y := 1.5 + r * 0.42
		var sw := minf(_desk_w, 1.6)
		MK.add(self, MK.rounded_box(Vector3(sw, 0.04, 0.24), 0.015), MK.mat(wood.lightened(0.1) if decor_i < 6 else primary.darkened(0.2)), Vector3(x, y, bz + 0.14))
		if decor_i >= 6:
			MK.add(self, MK.rounded_box(Vector3(sw - 0.04, 0.01, 0.02), 0.004), MK.mat(accent, "glow", 2.0), Vector3(x, y - 0.025, bz + 0.25), Vector3.ZERO, Vector3.ONE, false)
		# livres et figurines
		var bxp := x - sw / 2.0 + 0.1
		for k in 6:
			var c: Color = [primary, accent, Color("#4FE3C1"), GOLD, OFFWHITE, primary.lightened(0.3)][(k + r) % 6]
			if k == 4:
				MK.add(self, MK.sphere_mesh(0.06), MK.mat(c, "toon"), Vector3(bxp + 0.05, y + 0.08, bz + 0.14))
				MK.add(self, MK.sphere_mesh(0.035), MK.mat(c.darkened(0.1), "toon"), Vector3(bxp + 0.05, y + 0.17, bz + 0.14))
				bxp += 0.16
			else:
				var bh := 0.16 + (k % 3) * 0.03
				MK.add(self, MK.rounded_box(Vector3(0.05, bh, 0.17), 0.008), MK.mat(c), Vector3(bxp, y + 0.02 + bh / 2.0, bz + 0.14), Vector3(0, 0, -6 if k == 3 else 0))
				bxp += 0.065
	MK.hotspot(self, "decor", Vector3(1.6, 0.8, 0.4), Vector3(x, 1.75, bz + 0.2))


# ------------------------------------------------------------------ coin tournage
func _build_film_area(st: Dictionary, extras: Array) -> void:
	var fx := bx + CW * 0.42
	var fz := bz + CD * 0.52
	if CW > 9.0:
		fx = bx + CW * 0.38
	if core.has("film"):
		fx = bx + float(core.film[0])
		fz = bz + float(core.film[1])
	_spot("film", Vector3(fx, 0, fz), 0.0)
	_spot("film_side", Vector3(fx + 0.7, 0, fz + 0.4), -PI / 2.0)
	# tapis
	MK.add(self, MK.cyl_mesh(1.05, 1.05, 0.02, 40), Tex.tri_mat(Tex.fabric_tex(_c(style.rug), _c(style.rug).lightened(0.25)), 1.2, "toon"), Vector3(fx + 0.2, 0.012, fz + 0.65), Vector3.ZERO, Vector3(1.25, 1, 1))
	# fond de tournage
	if "backdrop" in extras or DB.tier_index("decor", str(st.gear.get("decor", ""))) >= 5:
		var bd := MK.node(self, "Backdrop", Vector3(fx, 0, fz - 0.75))
		MK.add(bd, MK.cyl_mesh(0.025, 0.025, 2.0, 8), MK.mat(DARK), Vector3(0, 2.0, 0), Vector3(0, 0, 90))
		for sx in [-1, 1]:
			MK.add(bd, MK.cyl_mesh(0.02, 0.02, 2.0, 8), MK.mat(DARK), Vector3(sx * 1.0, 1.0, 0))
		MK.add(bd, MK.rounded_box(Vector3(1.9, 1.95, 0.02), 0.01), MK.mat(primary.darkened(0.25), "soft"), Vector3(0, 1.0, 0.03))
		_blk(fx, fz - 0.75, 2.1, 0.2)
	# caméra sur trépied (face au joueur)
	var cam_i := DB.tier_index("camera", str(st.gear.get("camera", "cam_phone_old")))
	var cpos := Vector3(fx, 0, fz + 1.65)
	_build_camera(cpos, cam_i)
	# lumière de tournage
	var li := DB.tier_index("light", str(st.gear.get("light", "light_desk")))
	_build_light(li, Vector3(fx, 0, fz))


func _build_camera(pos: Vector3, i: int) -> void:
	var n := MK.node(self, "CameraRig", pos)
	n.rotation_degrees.y = 180.0
	gear_nodes["camera"] = n
	var th := 1.25
	var heavy := i >= 6
	# vrai trépied : 3 pieds écartés qui se rejoignent sur une rotule + colonne centrale
	var lm := MK.mat(Color("#3A3550") if i < 8 else GOLD, "metal")
	var lr := 0.016 if not heavy else 0.024
	var hub_y := th - 0.32
	for a in 3:
		var ang := TAU * a / 3.0 + PI / 2.0
		var foot := Vector3(cos(ang) * 0.34, 0.0, sin(ang) * 0.34)
		var top := Vector3(cos(ang) * 0.04, hub_y, sin(ang) * 0.04)
		MK.add(n, MK.strand([foot + Vector3(0, 0.02, 0), foot.lerp(top, 0.5), top], lr, lr * 0.8, 1.0, 3, 7), lm)
		MK.add(n, MK.sphere_mesh(lr * 1.7), MK.mat(Color("#1B1726"), "soft"), foot + Vector3(0, lr * 0.9, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
		# entretoise vers la colonne
		MK.add(n, MK.strand([foot.lerp(top, 0.55), Vector3(0, hub_y * 0.52, 0)], lr * 0.5, lr * 0.5, 1.0, 2, 5), lm)
	MK.add(n, MK.cyl_mesh(0.045, 0.05, 0.07, 14), MK.mat(DARK), Vector3(0, hub_y, 0))
	MK.add(n, MK.cyl_mesh(0.016, 0.016, th - hub_y + 0.02, 10), MK.mat(GREY, "metal"), Vector3(0, (hub_y + th) / 2.0, 0))
	MK.add(n, MK.sphere_mesh(0.032), MK.mat(DARK, "gloss"), Vector3(0, th, 0))
	# poignée de rotule
	MK.add(n, MK.strand([Vector3(0, th, 0), Vector3(0.12, th - 0.03, 0.12), Vector3(0.22, th - 0.07, 0.22)], 0.011, 0.014, 1.0, 3, 6), MK.mat(DARK))
	if i >= 8:
		# rails de travelling
		for sx in [-1, 1]:
			MK.add(n, MK.cyl_mesh(0.02, 0.02, 1.6, 8), MK.mat(GREY, "metal"), Vector3(sx * 0.28, 0.03, 0), Vector3(90, 0, 0))
		MK.add(n, MK.rounded_box(Vector3(0.7, 0.05, 0.5), 0.02), MK.mat(DARK), Vector3(0, 0.07, 0))
	var head := MK.node(n, "Head", Vector3(0, th + 0.06, 0))
	# le « devant » de la caméra regarde -z du nœud (vers le joueur après rotation)
	match i:
		0, 1:
			# pince + téléphone bien visible, écran allumé côté opérateur
			MK.add(head, MK.rounded_box(Vector3(0.16, 0.035, 0.05), 0.012), MK.mat(DARK), Vector3(0, 0.0, 0))
			MK.add(head, MK.rounded_box(Vector3(0.022, 0.07, 0.05), 0.008), MK.mat(DARK), Vector3(-0.075, 0.03, 0))
			MK.add(head, MK.rounded_box(Vector3(0.022, 0.07, 0.05), 0.008), MK.mat(DARK), Vector3(0.075, 0.03, 0))
			MK.add(head, MK.rounded_box(Vector3(0.13, 0.24, 0.018), 0.018), MK.mat(Color("#4A4560") if i == 0 else accent.darkened(0.3), "gloss"), Vector3(0, 0.12, 0))
			_screen(head, Vector2(0.11, 0.21), Vector3(0, 0.12, 0.0105), "edit")
			MK.add(head, MK.cyl_mesh(0.016, 0.016, 0.012, 12), MK.mat(DARK.darkened(0.3), "gloss"), Vector3(0.03, 0.2, -0.012), Vector3(90, 0, 0))
			if i == 1:
				MK.add(head, MK.cyl_mesh(0.016, 0.016, 0.012, 12), MK.mat(DARK.darkened(0.3), "gloss"), Vector3(0.03, 0.165, -0.012), Vector3(90, 0, 0))
			var rec0 := MK.add(head, MK.sphere_mesh(0.012), MK.mat(Color("#FF4D5E"), "glow", 2.5), Vector3(-0.04, 0.22, 0.012), Vector3.ZERO, Vector3.ONE, false)
			_blinkers.append(rec0)
		2:
			MK.add(head, MK.capsule_mesh(0.04, 0.16), MK.mat(DARK.lightened(0.1), "gloss"), Vector3(0, 0.03, 0), Vector3(0, 0, 90))
			MK.add(head, MK.cyl_mesh(0.025, 0.025, 0.02, 14), MK.mat(Color("#1A1424"), "gloss"), Vector3(0, 0.03, -0.035), Vector3(90, 0, 0))
		_:
			var bw := 0.16 + (i - 3) * 0.025
			var bh := 0.1 + (i - 3) * 0.015
			var lens := 0.06 + (i - 3) * 0.025
			MK.add(head, MK.rounded_box(Vector3(bw, bh, 0.09 + (i - 3) * 0.02), 0.02), MK.mat(DARK if i != 6 else OFFWHITE.darkened(0.15), "gloss"), Vector3(0, bh / 2.0, 0))
			MK.add(head, MK.cyl_mesh(0.045 + (i - 3) * 0.006, 0.04 + (i - 3) * 0.006, lens, 18), MK.mat(DARK.darkened(0.2), "gloss"), Vector3(0, bh / 2.0, -0.05 - lens / 2.0), Vector3(90, 0, 0))
			MK.add(head, MK.cyl_mesh(0.03 + (i - 3) * 0.005, 0.03, 0.01, 18), MK.mat(primary.lightened(0.2), "glass"), Vector3(0, bh / 2.0, -0.05 - lens), Vector3(90, 0, 0), Vector3.ONE, false)
			# écran orientable vers le joueur
			MK.add(head, MK.rounded_box(Vector3(0.09, 0.06, 0.01), 0.006), MK.mat(DARK), Vector3(bw / 2.0 + 0.05, bh / 2.0, 0.02), Vector3(0, -30, 0))
			_screen(head, Vector2(0.08, 0.05), Vector3(bw / 2.0 + 0.05, bh / 2.0, 0.027), "edit", Vector3(0, -30, 0))
			# voyant d'enregistrement
			var rec := MK.add(head, MK.sphere_mesh(0.012), MK.mat(Color("#FF4D5E"), "glow", 2.5), Vector3(-bw / 2.0 + 0.02, bh - 0.01, -0.046), Vector3.ZERO, Vector3.ONE, false)
			rec.name = "Rec"
			_blinkers.append(rec)
			if i >= 5:
				MK.add(head, MK.capsule_mesh(0.016, 0.12), MK.mat(DARK), Vector3(0, bh + 0.04, -0.02), Vector3(90, 0, 0))
			if i >= 7:
				# cage, pare-soleil, moniteur externe
				MK.add(head, MK.rounded_box(Vector3(bw + 0.08, 0.02, 0.2), 0.008), MK.mat(GREY, "metal"), Vector3(0, bh + 0.08, 0))
				for sx in [-1, 1]:
					MK.add(head, MK.rounded_box(Vector3(0.02, bh + 0.08, 0.02), 0.008), MK.mat(GREY, "metal"), Vector3(sx * (bw / 2.0 + 0.04), bh / 2.0 + 0.04, 0.0))
				MK.add(head, MK.cyl_mesh(0.12, 0.08, 0.12, 4), MK.mat(DARK), Vector3(0, bh / 2.0, -0.12 - lens), Vector3(90, 45, 0))
				MK.add(head, MK.rounded_box(Vector3(0.2, 0.13, 0.03), 0.01), MK.mat(DARK), Vector3(0, bh + 0.2, 0.03))
				_screen(head, Vector2(0.18, 0.11), Vector3(0, bh + 0.2, 0.046), "edit")
			if i >= 8:
				MK.add(head, MK.rounded_box(Vector3(bw + 0.02, 0.015, 0.1), 0.006), MK.mat(GOLD, "metal"), Vector3(0, 0.0, 0.0))
	_blk(pos.x, pos.z, 0.5, 0.5)
	MK.hotspot(n, "camera", Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0))
	_spot("camera", Vector3(pos.x + 0.55, 0, pos.z + 0.25), -PI / 2.0)


func _build_light(i: int, film: Vector3) -> void:
	var g := MK.node(self, "FilmLight", film + Vector3(0.95, 0, 1.05))
	gear_nodes["light"] = g
	g.rotation.y = atan2(film.x - g.position.x, film.z - g.position.z)
	var energy := 0.0
	var col := Color("#FFF1DC")
	match i:
		0:
			# lampe de bureau (sur le bureau) ; pas de pied ici
			g.position = Vector3(_desk_x + _desk_w / 2.0 - 0.2, DESK_H, bz + 0.25)
			g.rotation.y = 0
			MK.add(g, MK.cyl_mesh(0.06, 0.07, 0.025, 14), MK.mat(DARK), Vector3(0, 0.012, 0))
			MK.add(g, MK.cyl_mesh(0.01, 0.01, 0.32, 8), MK.mat(DARK), Vector3(0, 0.16, 0.0), Vector3(-15, 0, 0))
			MK.add(g, MK.cyl_mesh(0.03, 0.08, 0.1, 14), MK.mat(accent), Vector3(0, 0.31, 0.07), Vector3(-60, 0, 0))
			MK.add(g, MK.sphere_mesh(0.03), MK.mat(Color("#FFF1DC"), "glow", 2.0), Vector3(0, 0.29, 0.1), Vector3.ZERO, Vector3.ONE, false)
			MK.hotspot(g, "light", Vector3(0.3, 0.45, 0.3), Vector3(0, 0.2, 0))
			return
		1:
			_stand(g, 1.45)
			MK.add(g, MK.torus_mesh(0.22, 0.26, 32, 8), MK.mat(Color("#FFF6EA"), "glow", 2.2), Vector3(0, 1.55, 0), Vector3(90, 0, 0), Vector3.ONE, false)
			MK.add(g, MK.rounded_box(Vector3(0.07, 0.13, 0.01), 0.01), MK.mat(DARK), Vector3(0, 1.5, 0.02))
			energy = 0.9
		2:
			_stand(g, 1.5)
			MK.add(g, MK.rounded_box(Vector3(0.45, 0.32, 0.05), 0.02), MK.mat(DARK), Vector3(0, 1.6, 0), Vector3(-10, 0, 0))
			MK.add(g, MK.rounded_box(Vector3(0.41, 0.28, 0.01), 0.01), MK.mat(Color("#FFF6EA"), "glow", 2.0), Vector3(0, 1.6, 0.03), Vector3(-10, 0, 0), Vector3.ONE, false)
			energy = 1.1
		3, 5, 6:
			_stand(g, 1.55)
			var s := 1.0 if i == 3 else (1.15 if i == 5 else 1.45)
			MK.add(g, MK.cyl_mesh(0.06 * s, 0.38 * s, 0.4 * s, 4 if i != 6 else 8), MK.mat(DARK), Vector3(0, 1.7, 0.0), Vector3(-90, 45 if i != 6 else 0, 0))
			MK.add(g, MK.cyl_mesh(0.36 * s, 0.36 * s, 0.01, 4 if i != 6 else 8), MK.mat(Color("#FFF6EA"), "glow", 1.9), Vector3(0, 1.7, 0.21 * s), Vector3(-90, 45 if i != 6 else 0, 0), Vector3.ONE, false)
			energy = 1.3 if i == 3 else (1.6 if i == 5 else 2.0)
			if i >= 5:
				# seconde source + tubes RGB
				var g2 := MK.node(self, "FillLight", film + Vector3(-1.0, 0, 1.0))
				g2.rotation.y = atan2(film.x - g2.position.x, film.z - g2.position.z)
				_stand(g2, 1.4)
				MK.add(g2, MK.rounded_box(Vector3(0.4, 0.3, 0.05), 0.02), MK.mat(DARK), Vector3(0, 1.55, 0))
				MK.add(g2, MK.rounded_box(Vector3(0.36, 0.26, 0.01), 0.01), MK.mat(Color("#FFF6EA"), "glow", 1.8), Vector3(0, 1.55, 0.03), Vector3.ZERO, Vector3.ONE, false)
				_blk(g2.position.x, g2.position.z, 0.45, 0.45)
			if i == 6:
				for k in 2:
					MK.add(self, MK.capsule_mesh(0.035, 1.3), MK.mat(primary if k == 0 else accent, "glow", 2.5), film + Vector3(-1.4 + k * 2.8, 0.7, -0.4))
		4:
			for k in 2:
				var t := MK.node(g, "Tube", Vector3(-0.15 + k * 0.3, 0, 0))
				MK.add(t, MK.cyl_mesh(0.08, 0.1, 0.04, 14), MK.mat(DARK), Vector3(0, 0.02, 0))
				MK.add(t, MK.capsule_mesh(0.035, 1.25), MK.mat(primary if k == 0 else accent, "glow", 2.6), Vector3(0, 0.68, 0), Vector3.ZERO, Vector3.ONE, false)
			col = primary.lerp(accent, 0.5).lightened(0.3)
			energy = 1.2
	_blk(g.position.x, g.position.z, 0.5, 0.5)
	MK.hotspot(g, "light", Vector3(0.5, 1.8, 0.5), Vector3(0, 0.9, 0))
	if energy > 0.0:
		_key_light = OmniLight3D.new()
		_key_light.light_color = col
		_key_light.omni_range = 3.0
		_key_light.light_energy = energy
		_key_energy = energy
		_key_light.position = Vector3(0, 1.6, 0.25)
		g.add_child(_key_light)


func _stand(g: Node3D, h: float) -> void:
	for a in 3:
		var ang := TAU * a / 3.0
		MK.add(g, MK.cyl_mesh(0.012, 0.012, 0.32, 6), MK.mat(DARK), Vector3(cos(ang) * 0.12, 0.08, sin(ang) * 0.12), Vector3(sin(ang) * 60, 0, -cos(ang) * 60), Vector3.ONE, false)
	MK.add(g, MK.cyl_mesh(0.016, 0.016, h, 8), MK.mat(DARK), Vector3(0, h / 2.0 + 0.1, 0))


## Allume la lumière de tournage plus fort pendant le tournage.
func set_filming(on: bool) -> void:
	if _key_light:
		var tw := create_tween()
		tw.tween_property(_key_light, "light_energy", _key_energy * (1.8 if on else 1.0), 0.4)


# ------------------------------------------------------------------ trophées
func _build_trophies(won: Array) -> void:
	var z := trophy_z
	var n := MK.node(self, "Trophies", Vector3(bx + 0.02, 1.25, z))
	var wood := _c(style.wood)
	MK.add(n, MK.rounded_box(Vector3(0.28, 0.05, 1.45), 0.02), MK.mat(wood.lightened(0.12)), Vector3(0.14, 0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.28, 0.05, 1.45), 0.02), MK.mat(wood.lightened(0.12)), Vector3(0.14, 0.45, 0))
	for sz in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.05, 0.14, 0.05), 0.01), MK.mat(DARK), Vector3(0.06, -0.08, sz * 0.6))
	# vitrine : fond sombre, rubans lumineux et plaque « Trophées » (liée au menu Trophées)
	MK.add(n, MK.rounded_box(Vector3(0.02, 1.0, 1.55), 0.03), MK.mat(DARK.lightened(0.08), "gloss"), Vector3(0.012, 0.36, 0), Vector3.ZERO, Vector3.ONE, false)
	for yy in [0.42, -0.03]:
		MK.add(n, MK.rounded_box(Vector3(0.012, 0.012, 1.4), 0.004), MK.mat(GOLD, "glow", 2.0), Vector3(0.27, yy, 0), Vector3.ZERO, Vector3.ONE, false)
	var plate := MK.label3d(n, Loc.t("pf_trophies").to_upper(), 64, GOLD, Vector3(0.03, 0.93, 0))
	plate.rotation_degrees.y = 90
	plate.pixel_size = 0.0035
	var list: Array = []
	for t in DB.progression.trophies:
		if t.id in won:
			list.append(t)
	for k in list.size():
		var t: Dictionary = list[k]
		var row := k / 5
		var col := k % 5
		var p := Vector3(0.15, 0.03 + row * 0.45, -0.56 + col * 0.28)
		_trophy(n, p, _c(t.color), str(t.tier), k)
	if list.is_empty():
		# emplacement vide qui invite à gagner le premier trophée
		MK.add(n, MK.rounded_box(Vector3(0.12, 0.02, 0.12), 0.01), MK.mat(DARK.lightened(0.2), "alpha"), Vector3(0.15, 0.04, 0))
	MK.hotspot(n, "trophies", Vector3(0.35, 0.9, 1.5), Vector3(0.15, 0.3, 0))
	_spot("trophies", Vector3(bx + 0.75, 0, z), -PI / 2.0)


func _trophy(parent: Node3D, p: Vector3, c: Color, tier: String, k: int) -> void:
	# modèle unique par palier (voir TrophyModel), tourné vers la pièce (+X)
	var t := TrophyModel.build(parent, tier, c, "Trophy%d" % k)
	t.position = p
	t.rotation_degrees.y = 90
	t.scale = Vector3.ONE * 1.3


# ------------------------------------------------------------------ porte, plantes
func _build_door() -> void:
	var z := entry_z
	var n := MK.node(self, "Door", Vector3(bx + 0.005, 0, z))
	var wood := _c(style.wood)
	MK.add(n, MK.rounded_box(Vector3(0.06, 2.0, 0.92), 0.02), MK.mat(wood.lightened(0.18)), Vector3(0.03, 1.0, 0))
	MK.add(n, MK.rounded_box(Vector3(0.05, 1.9, 0.8), 0.02), MK.mat(wood.darkened(0.05)), Vector3(0.05, 0.96, 0))
	for r in 2:
		MK.add(n, MK.rounded_box(Vector3(0.02, 0.7, 0.6), 0.03), MK.mat(wood), Vector3(0.08, 0.55 + r * 0.85, 0))
	MK.add(n, MK.sphere_mesh(0.035), MK.mat(GOLD, "metal"), Vector3(0.11, 0.95, 0.3))
	# paillasson
	MK.add(self, MK.rounded_box(Vector3(0.5, 0.02, 0.8), 0.01), MK.mat(_c(style.rug).darkened(0.1), "soft"), Vector3(bx + 0.355, 0.01, z))
	MK.hotspot(n, "door", Vector3(0.3, 2.0, 1.0), Vector3(0.1, 1.0, 0))
	_spot("door", Vector3(bx + 0.55, 0, z), -PI / 2.0)


func _build_plant(pos: Vector3, s: float) -> void:
	var n := Furn.plant(self, "Plant", pos, str(core.get("plant_kind", "monstera")), s)
	MK.hotspot(n, "plant", Vector3(0.45, 1.1, 0.45) * s, Vector3(0, 0.55 * s, 0))
	if not spots.has("plant"):
		_spot("plant", nearest_free(pos + Vector3(-0.6, 0, 0.5)), PI * 0.75)


func _build_toby_bed() -> void:
	var tp: Array = core.get("toby", [CW - 0.6, CD - 0.6])
	var p := Vector3(bx + float(tp[0]), 0, bz + float(tp[1]))
	var n := Furn.toby_corner(self, "TobyBed", p, 0.0, accent.lightened(0.15))
	MK.hotspot(n, "toby_bed", Vector3(0.7, 0.4, 0.7), Vector3(0, 0.2, 0))
	_spot("toby_bed", p + Vector3(0, 0.08, 0), PI)
	_spot("toby_near", nearest_free(p + Vector3(0.1, 0, 0.75)), PI * 0.6)


# ------------------------------------------------------------------ enseigne néon
func _build_neon(text: String, decor_i: int) -> void:
	var t := text.substr(0, 16)
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/fredoka-latin-700-normal.woff2")
	l.font_size = 96
	l.outline_size = 18
	var c := fav_accent
	l.modulate = Color(c.r * 1.7, c.g * 1.7, c.b * 1.7)
	l.outline_modulate = Color(c.r, c.g, c.b, 0.55)
	l.pixel_size = clampf(1.3 / maxf(1.0, t.length() * 58.0), 0.0014, 0.0036)
	var nx := bx + 0.1 + 0.7
	var ny := minf(1.72, H - 0.55)
	if core.has("neon"):
		nx = bx + float(core.neon[0])
		ny = minf(float(core.neon[1]), H - 0.45)
	l.position = Vector3(nx, ny, bz + 0.04)
	l.shaded = false
	l.double_sided = false
	l.no_depth_test = false
	add_child(l)
	if decor_i >= 2:
		# fond de l'enseigne
		var w := t.length() * 58.0 * l.pixel_size + 0.3
		MK.add(self, MK.rounded_box(Vector3(w, 0.34, 0.03), 0.06), MK.mat(DARK.darkened(0.3), "gloss"), Vector3(nx, ny, bz + 0.016))
	MK.hotspot(self, "neon", Vector3(1.4, 0.45, 0.2), Vector3(nx, ny, bz + 0.1))


# ------------------------------------------------------------------ objets du type de créateur
func _build_props(types: Array) -> void:
	var slots := [Vector3(ex - 0.42, 0, bz + CD * 0.6), Vector3(ex - 0.42, 0, bz + CD * 0.6 + 0.75), Vector3(bx + CW * 0.62, 0, ez - 0.45)]
	if CW < W - 0.1:
		# grand logement : le passage vers les autres pièces reste libre
		slots = [Vector3(ex - 0.42, 0, bz + CD * 0.6 + 0.35), Vector3(ex - 0.42, 0, bz + CD * 0.6 + 1.1), Vector3(bx + CW * 0.62, 0, ez - 0.45)]
	if core.has("props"):
		slots.clear()
		for q in core.props:
			slots.append(Vector3(bx + float(q[0]), 0, bz + float(q[1])))
	var k := 0
	for tid in types:
		if k >= slots.size():
			break
		var ct := DB.creator_type(str(tid))
		var prop := str(ct.get("prop", ""))
		if prop == "":
			continue
		_prop(prop, slots[k])
		k += 1


func _prop(kind: String, p: Vector3) -> void:
	var n := MK.node(self, "Prop_" + kind, p)
	match kind:
		"console":
			MK.add(n, MK.rounded_box(Vector3(0.6, 0.35, 0.6), 0.15), MK.mat(primary.darkened(0.2), "soft"), Vector3(0, 0.18, 0))
			MK.add(n, MK.sphere_mesh(0.2), MK.mat(primary.darkened(0.1), "soft"), Vector3(0, 0.38, 0.1), Vector3.ZERO, Vector3(1.3, 0.6, 1))
			MK.add(n, MK.rounded_box(Vector3(0.18, 0.04, 0.1), 0.02), MK.mat(DARK), Vector3(0.05, 0.47, 0.05), Vector3(0, 20, 0))
			for sx in [-1, 1]:
				MK.add(n, MK.sphere_mesh(0.035), MK.mat(DARK), Vector3(0.05 + sx * 0.07, 0.47, 0.06))
			MK.add(n, MK.sphere_mesh(0.012), MK.mat(accent, "glow", 2.0), Vector3(0.05, 0.495, 0.05), Vector3.ZERO, Vector3.ONE, false)
		"guitar":
			MK.add(n, MK.cyl_mesh(0.02, 0.02, 0.15, 6), MK.mat(DARK), Vector3(0, 0.08, 0))
			var gt := MK.node(n, "Guitar", Vector3(0, 0.05, 0))
			gt.rotation_degrees = Vector3(-12, 30, 0)
			MK.add(gt, MK.sphere_mesh(0.17), MK.mat(Color("#D9813B"), "gloss"), Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1, 1, 0.35))
			MK.add(gt, MK.sphere_mesh(0.13), MK.mat(Color("#D9813B"), "gloss"), Vector3(0, 0.47, 0), Vector3.ZERO, Vector3(1, 1, 0.35))
			MK.add(gt, MK.cyl_mesh(0.045, 0.045, 0.01, 16), MK.mat(DARK), Vector3(0, 0.36, 0.06), Vector3(90, 0, 0))
			MK.add(gt, MK.rounded_box(Vector3(0.05, 0.5, 0.03), 0.01), MK.mat(Color("#5B3A2A")), Vector3(0, 0.8, 0))
			MK.add(gt, MK.rounded_box(Vector3(0.08, 0.12, 0.03), 0.015), MK.mat(Color("#5B3A2A")), Vector3(0, 1.1, 0))
		"vlog_cam":
			MK.add(n, MK.cyl_mesh(0.18, 0.18, 0.5, 18), MK.mat(_c(style.wood)), Vector3(0, 0.25, 0))
			MK.add(n, MK.rounded_box(Vector3(0.14, 0.09, 0.07), 0.02), MK.mat(DARK, "gloss"), Vector3(0, 0.55, 0))
			MK.add(n, MK.cyl_mesh(0.03, 0.03, 0.05, 14), MK.mat(DARK.darkened(0.2)), Vector3(0, 0.55, 0.06), Vector3(90, 0, 0))
			MK.add(n, MK.cyl_mesh(0.015, 0.015, 0.25, 8), MK.mat(DARK), Vector3(0.06, 0.62, -0.05), Vector3(0, 0, -20))
		"props_box":
			MK.add(n, MK.rounded_box(Vector3(0.5, 0.35, 0.4), 0.03), MK.mat(Color("#D9A25B")), Vector3(0, 0.175, 0))
			MK.add(n, MK.sphere_mesh(0.09), MK.mat(Color("#FF4D5E"), "toon"), Vector3(-0.1, 0.4, 0))
			MK.add(n, MK.cyl_mesh(0.0, 0.08, 0.2, 12), MK.mat(Color("#4FE3C1"), "toon"), Vector3(0.12, 0.45, 0.05), Vector3(0, 0, -15))
			MK.add(n, MK.sphere_mesh(0.03), MK.mat(GOLD, "toon"), Vector3(0.15, 0.56, 0.05))
		"plants":
			_build_plant(p, 0.8)
			n.queue_free()
			return
		"gadgets":
			MK.add(n, MK.cyl_mesh(0.2, 0.2, 0.55, 18), MK.mat(OFFWHITE), Vector3(0, 0.275, 0))
			var dr := MK.node(n, "Drone", Vector3(0, 0.6, 0))
			MK.add(dr, MK.rounded_box(Vector3(0.14, 0.05, 0.14), 0.02), MK.mat(DARK, "gloss"), Vector3.ZERO)
			for a in 4:
				var ang := TAU * a / 4.0 + PI / 4.0
				MK.add(dr, MK.cyl_mesh(0.05, 0.05, 0.01, 12), MK.mat(GREY, "metal"), Vector3(cos(ang) * 0.12, 0.03, sin(ang) * 0.12))
			MK.add(dr, MK.sphere_mesh(0.012), MK.mat(Color("#4FE3C1"), "glow", 2.0), Vector3(0, 0.0, 0.075), Vector3.ZERO, Vector3.ONE, false)
		"mixer":
			MK.add(n, MK.rounded_box(Vector3(0.6, 0.8, 0.45), 0.03), MK.mat(OFFWHITE.darkened(0.05)), Vector3(0, 0.4, 0))
			MK.add(n, MK.rounded_box(Vector3(0.62, 0.04, 0.47), 0.015), MK.mat(_c(style.wood)), Vector3(0, 0.82, 0))
			MK.add(n, MK.cyl_mesh(0.07, 0.09, 0.2, 14), MK.mat(Color("#FF62D0"), "gloss"), Vector3(-0.12, 0.94, 0))
			MK.add(n, MK.cyl_mesh(0.08, 0.06, 0.1, 14), MK.mat(Color("#C9CCD8"), "metal"), Vector3(0.15, 0.89, 0.02))
		"pet_toys":
			MK.add(n, MK.cyl_mesh(0.22, 0.18, 0.2, 18), MK.mat(Color("#D9A25B")), Vector3(0, 0.1, 0))
			MK.add(n, MK.sphere_mesh(0.07), MK.mat(Color("#FFD45C"), "toon"), Vector3(-0.08, 0.24, 0))
			MK.add(n, MK.capsule_mesh(0.035, 0.22), MK.mat(Color("#4FE3C1"), "toon"), Vector3(0.08, 0.25, 0.04), Vector3(0, 0, 70))
		"globe":
			MK.add(n, MK.cyl_mesh(0.18, 0.18, 0.5, 18), MK.mat(_c(style.wood)), Vector3(0, 0.25, 0))
			MK.add(n, MK.cyl_mesh(0.06, 0.08, 0.04, 14), MK.mat(GOLD, "metal"), Vector3(0, 0.52, 0))
			var gl := MK.add(n, MK.sphere_mesh(0.15, 2), MK.mat(Color("#4F8BFF"), "gloss"), Vector3(0, 0.7, 0))
			gl.name = "Globe"
			MK.add(n, MK.sphere_mesh(0.08), MK.mat(Color("#3FBF7F"), "toon"), Vector3(0.07, 0.75, 0.08), Vector3.ZERO, Vector3(1, 0.7, 0.6))
			MK.add(n, MK.torus_mesh(0.16, 0.175, 24, 4), MK.mat(GOLD, "metal"), Vector3(0, 0.7, 0), Vector3(0, 0, 70))
		"rack":
			for sx in [-1, 1]:
				MK.add(n, MK.cyl_mesh(0.015, 0.015, 1.3, 8), MK.mat(GREY, "metal"), Vector3(sx * 0.35, 0.65, 0))
			MK.add(n, MK.cyl_mesh(0.015, 0.015, 0.72, 8), MK.mat(GREY, "metal"), Vector3(0, 1.28, 0), Vector3(0, 0, 90))
			var cols := [accent, primary, Color("#4FE3C1"), GOLD]
			for k in 4:
				MK.add(n, MK.rounded_box(Vector3(0.12, 0.5, 0.32), 0.05), MK.mat(cols[k], "soft"), Vector3(-0.22 + k * 0.15, 0.98, 0))
		"ball":
			MK.add(n, MK.sphere_mesh(0.14, 2), MK.mat(OFFWHITE, "gloss"), Vector3(0, 0.14, 0))
			MK.add(n, MK.torus_mesh(0.135, 0.145, 24, 4), MK.mat(accent), Vector3(0, 0.14, 0), Vector3(90, 0, 0))
			MK.add(n, MK.rounded_box(Vector3(0.12, 0.08, 0.36), 0.03), MK.mat(DARK), Vector3(0.25, 0.04, 0.05))
		"books":
			for k in 5:
				var c: Color = [primary, accent, GOLD, Color("#4FE3C1"), OFFWHITE][k]
				MK.add(n, MK.rounded_box(Vector3(0.3, 0.06, 0.22), 0.01), MK.mat(c), Vector3(0, 0.03 + k * 0.062, 0), Vector3(0, k * 9, 0))
		_:
			pass
	_blk(p.x, p.z, 0.6, 0.6)
	MK.hotspot(n, "prop_" + kind, Vector3(0.6, 1.0, 0.6), Vector3(0, 0.5, 0))


# ------------------------------------------------------------------ extras de propriété
func _build_extras(extras: Array) -> void:
	var slots := [
		Vector3(bx + W * 0.22, 0, bz + D * 0.8),
		Vector3(W / 2.0 - 1.6, 0, bz + D * 0.42),
		Vector3(bx + W * 0.6, 0, bz + D * 0.86),
		Vector3(W / 2.0 - 1.4, 0, bz + D * 0.2),
		Vector3(bx + W * 0.24, 0, bz + D * 0.58),
	]
	var k := 0
	for e in extras:
		if e in ["bricks", "panorama", "bay_window"]:
			continue
		if k >= slots.size():
			break
		_extra(str(e), slots[k])
		k += 1


func _extra(kind: String, p: Vector3) -> void:
	var n := MK.node(self, "Extra_" + kind, p)
	var fp := Vector2(1.3, 1.0)
	var wood := _c(style.wood)
	match kind:
		"rug_round":
			MK.add(n, MK.cyl_mesh(0.7, 0.7, 0.02, 36), Tex.tri_mat(Tex.fabric_tex(accent.lightened(0.2), primary.lightened(0.3)), 1.4, "toon"), Vector3(0, 0.012, 0))
			fp = Vector2.ZERO
		"armchair", "sofa":
			var wide := 1.9 if kind == "sofa" else 0.9
			var c := HomeLook.col(look, "sofa") if kind == "sofa" else HomeLook.col(look, "b").lerp(HomeLook.col(look, "sofa"), 0.3)
			var fabric := Tex.tri_mat(Tex.fabric_tex(c, c.darkened(0.05)), 3.0, "soft")
			var legc := HomeLook.col(look, "wood").darkened(0.2)
			# socle, pieds en bois, accoudoirs arrondis
			MK.add(n, MK.rounded_box(Vector3(wide, 0.22, 0.84), 0.07), MK.mat(c.darkened(0.1), "soft"), Vector3(0, 0.19, 0))
			for lx in [-1, 1]:
				for lz in [-1, 1]:
					MK.add(n, MK.cyl_mesh(0.025, 0.018, 0.09, 8), MK.mat(legc), Vector3(lx * (wide / 2.0 - 0.09), 0.045, lz * 0.33))
			for sx in [-1, 1]:
				MK.add(n, MK.rounded_box(Vector3(0.18, 0.46, 0.84), 0.08), fabric, Vector3(sx * (wide / 2.0 - 0.09), 0.36, 0))
			# dossier et coussins séparés (assise + dos)
			MK.add(n, MK.rounded_box(Vector3(wide - 0.08, 0.5, 0.18), 0.08), MK.mat(c.darkened(0.06), "soft"), Vector3(0, 0.5, -0.34))
			var nseat := 2 if kind == "sofa" else 1
			var cw := (wide - 0.38) / nseat
			for k in nseat:
				var cx := -(wide - 0.38) / 2.0 + cw * (k + 0.5)
				MK.add(n, MK.rounded_box(Vector3(cw - 0.03, 0.14, 0.6), 0.06), fabric, Vector3(cx, 0.36, 0.05))
				MK.add(n, MK.rounded_box(Vector3(cw - 0.05, 0.36, 0.16), 0.08), fabric, Vector3(cx, 0.6, -0.22), Vector3(-10, 0, 0))
			# coussins décoratifs + plaid
			MK.add(n, MK.rounded_box(Vector3(0.32, 0.28, 0.1), 0.1), MK.mat(accent.lightened(0.15), "soft"), Vector3(-wide / 2.0 + 0.36, 0.56, -0.1), Vector3(-12, 18, 4))
			if kind == "sofa":
				MK.add(n, MK.rounded_box(Vector3(0.3, 0.26, 0.1), 0.1), MK.mat(Color("#F3EADB"), "soft"), Vector3(wide / 2.0 - 0.36, 0.55, -0.1), Vector3(-12, -18, -4))
				MK.add(n, MK.rounded_box(Vector3(0.5, 0.04, 0.62), 0.02), Tex.tri_mat(Tex.fabric_tex(Color("#EFE4D0"), accent.lightened(0.2)), 3.0, "soft"), Vector3(wide / 2.0 - 0.32, 0.45, 0.06), Vector3(0, 0, -8))
			fp = Vector2(wide + 0.1, 0.9)
			if not spots.has("sofa"):
				_spot("sofa", Vector3(p.x, 0, p.z + 0.05), 0.0)
		"kitchenette":
			MK.add(n, MK.rounded_box(Vector3(1.4, 0.8, 0.55), 0.03), MK.mat(OFFWHITE.darkened(0.04)), Vector3(0, 0.4, 0))
			MK.add(n, MK.rounded_box(Vector3(1.44, 0.05, 0.58), 0.015), MK.mat(wood), Vector3(0, 0.82, 0))
			MK.add(n, MK.rounded_box(Vector3(0.36, 0.3, 0.3), 0.03), MK.mat(DARK, "gloss"), Vector3(0.4, 1.0, -0.05))
			MK.add(n, MK.cyl_mesh(0.07, 0.07, 0.2, 14), MK.mat(accent, "gloss"), Vector3(-0.4, 0.95, 0))
			fp = Vector2(1.5, 0.65)
		"partition":
			MK.add(n, MK.rounded_box(Vector3(0.12, 1.6, 1.4), 0.03), MK.mat(wood.lightened(0.1)), Vector3(0, 0.8, 0))
			for r in 4:
				MK.add(n, MK.rounded_box(Vector3(0.3, 0.03, 1.3), 0.01), MK.mat(wood), Vector3(0, 0.3 + r * 0.4, 0))
			fp = Vector2(0.35, 1.45)
		"music_corner":
			_prop("guitar", p + Vector3(-0.4, 0, 0))
			MK.add(n, MK.rounded_box(Vector3(0.9, 0.12, 0.35), 0.02), MK.mat(DARK, "gloss"), Vector3(0.3, 0.7, 0))
			for k in 2:
				MK.add(n, MK.cyl_mesh(0.015, 0.015, 0.65, 6), MK.mat(DARK), Vector3(0.0 + k * 0.6, 0.33, 0))
			for k in 10:
				MK.add(n, MK.rounded_box(Vector3(0.07, 0.015, 0.14), 0.004), MK.mat(OFFWHITE), Vector3(-0.08 + k * 0.08, 0.77, 0.05))
		"mezzanine":
			# estrade basse avec bord lumineux et pouf
			MK.add(n, MK.rounded_box(Vector3(1.6, 0.22, 1.2), 0.04), MK.mat(wood.darkened(0.1)), Vector3(0, 0.11, 0))
			MK.add(n, MK.rounded_box(Vector3(1.62, 0.025, 0.025), 0.01), MK.mat(accent, "glow", 2.2), Vector3(0, 0.2, 0.6), Vector3.ZERO, Vector3.ONE, false)
			MK.add(n, MK.sphere_mesh(0.32), MK.mat(primary.lightened(0.15), "soft"), Vector3(0.3, 0.42, 0), Vector3.ZERO, Vector3(1, 0.65, 1))
			MK.add(n, MK.rounded_box(Vector3(0.5, 0.12, 0.35), 0.03), MK.mat(DARK), Vector3(-0.4, 0.28, -0.2))
			fp = Vector2(1.6, 1.2)
		"gaming_room":
			var tv := MK.node(n, "TV", Vector3(0, 0, -0.3))
			MK.add(tv, MK.rounded_box(Vector3(1.3, 0.4, 0.4), 0.03), MK.mat(DARK.lightened(0.05)), Vector3(0, 0.2, 0))
			MK.add(tv, MK.rounded_box(Vector3(1.2, 0.68, 0.05), 0.02), MK.mat(DARK.darkened(0.3), "gloss"), Vector3(0, 0.8, 0))
			_screen(tv, Vector2(1.14, 0.62), Vector3(0, 0.8, 0.03), "stats")
			MK.add(n, MK.rounded_box(Vector3(0.6, 0.3, 0.6), 0.15), MK.mat(primary.darkened(0.2), "soft"), Vector3(0, 0.15, 0.6))
		"garden":
			for k in 3:
				_build_plant(p + Vector3(-0.5 + k * 0.5, 0, 0), 0.9 + (k % 2) * 0.25)
			n.queue_free()
			return
		"podcast_corner":
			MK.add(n, MK.cyl_mesh(0.45, 0.45, 0.05, 28), MK.mat(wood), Vector3(0, 0.72, 0))
			MK.add(n, MK.cyl_mesh(0.05, 0.08, 0.7, 10), MK.mat(DARK), Vector3(0, 0.35, 0))
			for sx in [-1, 1]:
				MK.add(n, MK.cyl_mesh(0.03, 0.04, 0.05, 10), MK.mat(DARK), Vector3(sx * 0.2, 0.77, 0))
				MK.add(n, MK.capsule_mesh(0.03, 0.12), MK.mat(DARK, "gloss"), Vector3(sx * 0.2, 0.86, 0))
				MK.add(n, MK.rounded_box(Vector3(0.45, 0.4, 0.45), 0.12), MK.mat(accent.darkened(0.2), "soft"), Vector3(sx * 0.75, 0.2, 0))
			MK.add(n, MK.sphere_mesh(0.025), MK.mat(Color("#FF4D5E"), "glow", 2.5), Vector3(0, 0.78, 0.3), Vector3.ZERO, Vector3.ONE, false)
			fp = Vector2(2.0, 0.9)
		"terrace":
			MK.add(n, MK.rounded_box(Vector3(1.6, 0.06, 1.2), 0.02), Tex.tri_mat(Tex.floor_tex("wood", Color("#B98A5F")), 0.8), Vector3(0, 0.03, 0))
			MK.add(n, MK.cyl_mesh(0.03, 0.03, 1.5, 8), MK.mat(OFFWHITE), Vector3(0, 0.75, 0))
			MK.add(n, MK.cyl_mesh(0.02, 0.8, 0.3, 16), MK.mat(accent.lightened(0.3), "soft"), Vector3(0, 1.55, 0))
			MK.add(n, MK.rounded_box(Vector3(0.4, 0.1, 0.8), 0.04), MK.mat(OFFWHITE, "soft"), Vector3(0.5, 0.2, 0))
		"cinema":
			MK.add(n, MK.rounded_box(Vector3(1.6, 0.9, 0.05), 0.02), MK.mat(DARK.darkened(0.3)), Vector3(0, 1.1, -0.4))
			_screen(n, Vector2(1.5, 0.82), Vector3(0, 1.1, -0.37), "edit")
			for k in 2:
				MK.add(n, MK.rounded_box(Vector3(0.6, 0.4, 0.6), 0.15), MK.mat(Color("#C83A4E"), "soft"), Vector3(-0.4 + k * 0.8, 0.2, 0.4))
			fp = Vector2(1.7, 1.2)
		"pool":
			MK.add(n, MK.rounded_box(Vector3(2.0, 0.12, 1.3), 0.06), MK.mat(OFFWHITE), Vector3(0, 0.06, 0))
			var w := MK.add(n, MK.rounded_box(Vector3(1.8, 0.04, 1.1), 0.04), MK.mat(Color("#4FD8F0"), "glow", 0.9), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, false)
			w.name = "Water"
			MK.add(n, MK.torus_mesh(0.1, 0.17, 20, 8), MK.mat(accent, "gloss"), Vector3(0.4, 0.14, 0.1))
			fp = Vector2(2.1, 1.4)
		"library":
			for k in 2:
				MK.add(n, MK.rounded_box(Vector3(0.8, 1.8, 0.35), 0.03), MK.mat(wood.darkened(0.15)), Vector3(-0.42 + k * 0.84, 0.9, 0))
				for r in 4:
					for b in 6:
						var c: Color = [primary, accent, GOLD, Color("#4FE3C1"), OFFWHITE, Color("#FF4D5E")][(b + r + k) % 6]
						MK.add(n, MK.rounded_box(Vector3(0.09, 0.3, 0.25), 0.01), MK.mat(c), Vector3(-0.42 + k * 0.84 - 0.28 + b * 0.11, 0.25 + r * 0.42, 0.04))
			fp = Vector2(1.7, 0.45)
		"fireplace":
			MK.add(n, MK.rounded_box(Vector3(1.2, 0.9, 0.4), 0.04), MK.mat(Color("#C9B8A6")), Vector3(0, 0.45, 0))
			MK.add(n, MK.rounded_box(Vector3(0.7, 0.5, 0.1), 0.03), MK.mat(DARK.darkened(0.4)), Vector3(0, 0.35, 0.16))
			var f := MK.add(n, MK.sphere_mesh(0.14), MK.mat(Color("#FF9E3D"), "glow", 2.5), Vector3(0, 0.28, 0.17), Vector3.ZERO, Vector3(1.3, 1, 0.6), false)
			f.name = "Fire"
			_blinkers.append(f)
		"holo":
			MK.add(n, MK.cyl_mesh(0.35, 0.4, 0.1, 28), MK.mat(DARK, "gloss"), Vector3(0, 0.05, 0))
			var h := MK.add(n, MK.sphere_mesh(0.3, 2), MK.mat(Color(primary.r, primary.g, primary.b, 0.35), "alpha"), Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, false)
			h.name = "Holo"
			MK.add(n, MK.torus_mesh(0.34, 0.36, 32, 4), MK.mat(accent, "glow", 2.0), Vector3(0, 0.75, 0), Vector3(90, 0, 0), Vector3.ONE, false)
			fp = Vector2(0.8, 0.8)
		"backdrop":
			fp = Vector2.ZERO
		_:
			fp = Vector2.ZERO
	if fp != Vector2.ZERO:
		_blk(p.x, p.z, fp.x, fp.y)


# =================================================================== animation légère
func _process(delta: float) -> void:
	_t += delta
	# feux de cheminée : la flamme vacille doucement
	for i in _flickers.size():
		var fl: Array = _flickers[i]
		if is_instance_valid(fl[0]):
			(fl[0] as OmniLight3D).light_energy = float(fl[1]) * (0.82 + 0.12 * sin(_t * 7.3 + i) + 0.06 * sin(_t * 17.9 + i * 2.0))
	if _blinkers.is_empty():
		return
	var on := fmod(_t, 1.2) < 0.7
	for i in _blinkers.size():
		var b := _blinkers[i]
		if is_instance_valid(b):
			b.visible = on if i % 2 == 0 else not on


## Petit rebond visuel quand un objet vient d'être acheté.
func pop_gear(slot: String) -> void:
	var g: Node3D = gear_nodes.get(slot)
	if g == null or not is_instance_valid(g):
		return
	var s := g.scale
	g.scale = s * 0.2
	var tw := create_tween()
	tw.tween_property(g, "scale", s * 1.12, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "scale", s, 0.15)
