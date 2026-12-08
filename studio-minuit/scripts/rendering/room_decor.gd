class_name RoomDecor
extends RefCounted
## Habillage purement décoratif de la chambre (aucun effet de jeu, aucune collision) :
## ombres de contact, occlusion factice dans les angles, lambris, posters encadrés,
## guirlande lumineuse, étagère garnie, horloge et lumières d'ambiance.

static var _cache := {}


static func dress(r: Room, n_windows: int, extras: Array) -> void:
	var W := r.W
	var D := r.D
	var H := r.H
	var bx := r.bx
	var bz := r.bz
	var wall := Color(str(r.style.wall))
	var wood := Color(str(r.style.wood))
	var panorama := "panorama" in extras or "bay_window" in extras
	var n_left := r.win_left.size()
	_contact_shadows(r)
	# ombre douce sous le diorama : la pièce « pose » au lieu de flotter
	var g := MK.blob(r, maxf(W, D) * 0.78, 0.55, Vector3(-0.1, -0.46, -0.1))
	g.scale = Vector3(1.0, 1.0, 1.0)
	# --- occlusion factice : sol contre les murs, bas des murs, angle vertical
	_ao_quad(r, Vector2(W, 0.55), Vector3(0, 0.004, bz + 0.275), Vector3(-90, 0, 0), 0.5)
	_ao_quad(r, Vector2(D, 0.55), Vector3(bx + 0.275, 0.004, 0), Vector3(-90, 90, 0), 0.5)
	_ao_quad(r, Vector2(W, 0.7), Vector3(0, 0.35, bz + 0.006), Vector3(0, 0, 180), 0.45)
	_ao_quad(r, Vector2(D, 0.7), Vector3(bx + 0.006, 0.35, 0), Vector3(0, 90, 180), 0.45)
	_ao_quad(r, Vector2(H, 0.5), Vector3(bx + 0.25, H / 2.0, bz + 0.007), Vector3(0, 0, 90), 0.4)
	_ao_quad(r, Vector2(H, 0.5), Vector3(bx + 0.007, H / 2.0, bz + 0.25), Vector3(0, 90, -90), 0.4)
	_ao_quad(r, Vector2(W, 0.35), Vector3(0, H - 0.175, bz + 0.006), Vector3(0, 0, 0), 0.25)
	_ao_quad(r, Vector2(D, 0.35), Vector3(bx + 0.006, H - 0.175, 0), Vector3(0, 90, 0), 0.25)
	# --- lambris bicolore (bas des murs) + cimaise
	var low := wall.darkened(0.16).lerp(r.primary, 0.12)
	var rail := wood.lightened(0.2)
	if not panorama:
		MK.add(r, MK.rounded_box(Vector3(W, 0.82, 0.016), 0.006), Tex.tri_mat(Tex.wall_tex("panels", low), 0.9, "soft"), Vector3(0, 0.41, bz + 0.009), Vector3.ZERO, Vector3.ONE, false)
		MK.add(r, MK.rounded_box(Vector3(W, 0.045, 0.045), 0.015), MK.mat(rail, "gloss"), Vector3(0, 0.84, bz + 0.02), Vector3.ZERO, Vector3.ONE, false)
	if not "bricks" in extras:
		MK.add(r, MK.rounded_box(Vector3(0.016, 0.82, D), 0.006), Tex.tri_mat(Tex.wall_tex("panels", low), 0.9, "soft"), Vector3(bx + 0.009, 0.41, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(r, MK.rounded_box(Vector3(0.045, 0.045, D), 0.015), MK.mat(rail, "gloss"), Vector3(bx + 0.02, 0.84, 0), Vector3.ZERO, Vector3.ONE, false)
	# --- galerie de cadres sur le mur de gauche (entre le lit et la porte)
	# (l'étagère à trophées occupe le mur de gauche : cadres entre elle et la porte)
	var zt := bz + 2.95 + 0.85
	if n_left < 2 and zt + 0.25 < D / 2.0 - 1.35 and (n_left < 2 or absf(r.win_left[n_left - 1] - zt) > 1.0):
		_frame(r, Vector2(0.32, 0.4), Vector3(bx + 0.02, 1.85, zt + 0.1), 1, r.accent, Color("#4FE3C1"), Room.DARK)
		_frame(r, Vector2(0.32, 0.28), Vector3(bx + 0.02, 1.38, zt + 0.1), 2, Color("#FFB347"), r.primary, Room.OFFWHITE)
	if n_left == 0:
		_frame(r, Vector2(0.44, 0.56), Vector3(bx + 0.02, 2.1, bz + 0.55), 0, r.primary, r.accent, wood)
	# --- étagère murale garnie au-dessus du lit (si pas de fenêtre à gauche)
	if n_left == 0:
		_book_shelf(r, Vector3(bx + 0.13, 1.5, bz + 1.15), 1.1, wood)
	# --- horloge au-dessus de la porte
	var ck := MK.node(r, "Clock", Vector3(bx + 0.03, minf(2.38, H - 0.35), D / 2.0 - 0.85))
	MK.add(ck, MK.cyl_mesh(0.16, 0.16, 0.04, 28), MK.mat(r.primary.darkened(0.2), "gloss"), Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, false)
	MK.add(ck, MK.cyl_mesh(0.135, 0.135, 0.045, 28), MK.mat(Room.OFFWHITE, "soft"), Vector3(0.004, 0, 0), Vector3(0, 0, 90), Vector3.ONE, false)
	MK.add(ck, MK.rounded_box(Vector3(0.012, 0.09, 0.016), 0.005), MK.mat(Room.DARK), Vector3(0.03, 0.04, 0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(ck, MK.rounded_box(Vector3(0.012, 0.016, 0.07), 0.005), MK.mat(Room.DARK), Vector3(0.03, 0.0, 0.03), Vector3.ZERO, Vector3.ONE, false)
	# --- guirlande lumineuse le long du haut des murs
	_fairy(r, Vector3(bx + 0.25, H - 0.22, bz + 0.06), Vector3(W / 2.0 - 0.2, H - 0.22, bz + 0.06))
	_fairy(r, Vector3(bx + 0.06, H - 0.22, bz + 0.25), Vector3(bx + 0.06, H - 0.22, D / 2.0 - 0.3))
	# --- lumières d'ambiance localisées (chaleur + néon)
	_omni(r, Color("#FFC27A"), Vector3(bx + W * 0.3, H - 0.45, bz + 0.5), 0.55, 3.2)
	_omni(r, r.accent, Vector3(bx + 0.85, 1.6, bz + 0.45), 0.7, 2.0)
	_omni(r, Color("#8FB8FF"), Vector3(bx + W * 0.62, 1.5, bz + 0.6), 0.35, 2.6)


static func _omni(r: Node3D, c: Color, p: Vector3, e: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.position = p
	r.add_child(l)


static func _ao_quad(r: Node3D, size: Vector2, pos: Vector3, rot: Vector3, a: float) -> void:
	if not _cache.has("ao"):
		var g := Gradient.new()
		g.set_color(0, Color(0.06, 0.02, 0.14, 1.0))
		g.set_color(1, Color(0.06, 0.02, 0.14, 0.0))
		g.add_point(0.35, Color(0.06, 0.02, 0.14, 0.35))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		gt.width = 4
		gt.height = 64
		var m := StandardMaterial3D.new()
		m.albedo_texture = gt
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_cache["ao"] = m
	var q := QuadMesh.new()
	q.size = size
	var mi := MK.add(r, q, _cache["ao"], pos, rot, Vector3.ONE, false)
	mi.transparency = 1.0 - a


## Ombres de contact sous chaque meuble posé au sol.
static func _contact_shadows(r: Node3D) -> void:
	for ch in r.get_children():
		if not (ch is Node3D) or ch is MeshInstance3D or ch is Light3D:
			continue
		var wb := _aabb(ch as Node3D, Transform3D.IDENTITY)
		if wb.size == Vector3.ZERO or wb.position.y > 0.2 or wb.size.y < 0.12:
			continue
		if wb.size.x * wb.size.z > 7.0 or wb.size.x * wb.size.z < 0.01:
			continue
		# ombre attachée au meuble (elle le suit quand on le déplace)
		var n3 := ch as Node3D
		var bb := _aabb(n3, n3.transform.affine_inverse())
		var c := bb.get_center()
		var s := MK.blob(n3, 0.5, 0.42, Vector3(c.x, 0.008 - n3.position.y, c.z))
		s.scale = Vector3(bb.size.x * 1.25 + 0.15, 1, bb.size.z * 1.25 + 0.15)
		s.set_meta("shadow", true)


static func _aabb(n: Node3D, xf: Transform3D) -> AABB:
	var t := xf * n.transform
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		out = t * (n as MeshInstance3D).get_aabb()
		first = false
	for ch in n.get_children():
		if ch is Node3D and not (ch is Light3D):
			var b := _aabb(ch as Node3D, t)
			if b.size == Vector3.ZERO:
				continue
			out = b if first else out.merge(b)
			first = false
	return out


## Cadre mural (mur de gauche, face +X) avec une affiche illustrée procédurale.
static func _frame(r: Node3D, size: Vector2, pos: Vector3, design: int, a: Color, b: Color, fc: Color) -> void:
	var n := MK.node(r, "Frame", pos)
	n.rotation_degrees.y = 90
	MK.add(n, MK.rounded_box(Vector3(size.x + 0.06, size.y + 0.06, 0.035), 0.012), MK.mat(fc, "gloss"), Vector3(0, 0, 0.0175), Vector3.ZERO, Vector3.ONE, false)
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = poster_tex(design, a, b)
	m.roughness = 0.45
	m.metallic_specular = 0.5
	MK.add(n, q, m, Vector3(0, 0, 0.037), Vector3.ZERO, Vector3.ONE, false)


static func poster_tex(design: int, a: Color, b: Color) -> ImageTexture:
	var key := "poster%d%s%s" % [design, a.to_html(), b.to_html()]
	if _cache.has(key):
		return _cache[key]
	var w := 96
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var top := a.darkened(0.55)
	var bot := b.lerp(a, 0.3)
	for y in h:
		var t := float(y) / h
		for x in w:
			var c := top.lerp(bot, t)
			var u := float(x) / w
			match design:
				0: # coucher de soleil + collines
					var d := Vector2(u - 0.5, t - 0.52).length()
					if d < 0.22 and int(t * 40) % 3 != 0:
						c = Color("#FFD45C").lerp(Color("#FF7A9C"), clampf((t - 0.3) * 2.5, 0, 1))
					if t > 0.62 + 0.06 * sin(u * 7.0):
						c = a.darkened(0.45)
					if t > 0.74 + 0.05 * sin(u * 5.0 + 2.0):
						c = a.darkened(0.65)
				1: # cercles concentriques
					var d := Vector2(u - 0.5, t - 0.45).length()
					if int(d * 22.0) % 2 == 0 and d < 0.4:
						c = b.lightened(0.2)
				2: # vagues
					if int((t + 0.06 * sin(u * 9.0)) * 10.0) % 2 == 0:
						c = c.lerp(a.lightened(0.3), 0.6)
				_: # pochette « patte de chien »
					var p := Vector2(u - 0.5, t - 0.5)
					if Vector2(p.x, p.y - 0.06).length() < 0.15:
						c = Room.OFFWHITE
					for k in 4:
						var ang := -2.3 + k * 0.53
						if Vector2(p.x - cos(ang) * 0.2, p.y + 0.06 - sin(ang) * 0.2 * -1.0 - 0.1).length() < 0.065:
							c = Room.OFFWHITE
			if x < 4 or y < 4 or x >= w - 4 or y >= h - 4:
				c = Room.OFFWHITE
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _book_shelf(r: Node3D, pos: Vector3, length: float, wood: Color) -> void:
	var n := MK.node(r, "WallShelf", pos)
	MK.add(n, MK.rounded_box(Vector3(0.24, 0.04, length), 0.012), MK.mat(wood.lightened(0.12)), Vector3(0.0, 0, 0))
	for sz in [-1, 1]:
		MK.add(n, MK.rounded_box(Vector3(0.14, 0.12, 0.03), 0.01), MK.mat(Room.DARK), Vector3(-0.05, -0.07, sz * (length / 2.0 - 0.12)), Vector3.ZERO, Vector3.ONE, false)
	var cols := [Color("#E8566C"), Color("#4FA3E3"), Color("#F2C14E"), Color("#6CC59A"), Color("#B07CE8"), Color("#F28E5C"), Color("#5B5F97"), Color("#EDE6D6")]
	var z := -length / 2.0 + 0.08
	var i := 0
	while z < length * 0.12:
		var bh := 0.17 + float((i * 37) % 7) * 0.018
		var bt := 0.035 + float((i * 13) % 3) * 0.012
		MK.add(n, MK.rounded_box(Vector3(0.16, bh, bt), 0.006), MK.mat(cols[i % cols.size()], "soft"), Vector3(0.0, 0.02 + bh / 2.0, z + bt / 2.0), Vector3(-7 if i == 5 else 0, 0, 0))
		z += bt + 0.006
		i += 1
	# pile couchée + petite plante + figurine Toby
	for k in 3:
		MK.add(n, MK.rounded_box(Vector3(0.16, 0.03, 0.2 - k * 0.02), 0.006), MK.mat(cols[(k + 3) % cols.size()], "soft"), Vector3(0, 0.035 + k * 0.032, length * 0.2))
	MK.add(n, MK.cyl_mesh(0.055, 0.045, 0.09, 14), MK.mat(Color("#F4EEE6"), "gloss"), Vector3(0, 0.065, length * 0.38))
	for k in 6:
		var ang := TAU * k / 6.0
		MK.add(n, MK.strand([Vector3(0, 0.1, length * 0.38), Vector3(cos(ang) * 0.06, 0.2, length * 0.38 + sin(ang) * 0.06), Vector3(cos(ang) * 0.12, 0.17, length * 0.38 + sin(ang) * 0.12)], 0.028, 0.004, 0.35, 6, 5), MK.mat(Color("#4CC38A").darkened(0.1 * (k % 2)), "toon"))
	MK.add(n, MK.sphere_mesh(0.045), MK.mat(Color("#F1EDE6"), "fur"), Vector3(0, 0.07, length * 0.06 + 0.04), Vector3.ZERO, Vector3(1, 0.85, 1.2))
	MK.add(n, MK.sphere_mesh(0.032), MK.mat(Color("#F1EDE6"), "fur"), Vector3(0.02, 0.13, length * 0.06 + 0.06))


## Guirlande lumineuse : fil en chaînettes + ampoules lumineuses multicolores chaudes.
static func _fairy(r: Node3D, a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var n_arcs := maxi(2, int(length / 1.1))
	var bulb_cols := [Color("#FFD27A"), Color("#FF9AD5"), Color("#FFE9B0"), Color("#9FD8FF")]
	var k := 0
	for i in n_arcs:
		var p0 := a.lerp(b, float(i) / n_arcs)
		var p1 := a.lerp(b, float(i + 1) / n_arcs)
		var pts := []
		for s in 7:
			var t := s / 6.0
			pts.append(p0.lerp(p1, t) + Vector3(0, -0.13 * sin(PI * t), 0))
		MK.add(r, MK.strand(pts, 0.006, 0.006, 1.0, 12, 4), MK.mat(Color("#3A3048")), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		for s in 4:
			var t := (s + 0.5) / 4.0
			var p: Vector3 = p0.lerp(p1, t) + Vector3(0, -0.13 * sin(PI * t) - 0.025, 0)
			MK.add(r, MK.sphere_mesh(0.022), MK.mat(bulb_cols[k % bulb_cols.size()], "glow", 2.6), p, Vector3.ZERO, Vector3(1, 1.25, 1), false)
			k += 1
