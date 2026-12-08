class_name MK
extends RefCounted
## « Mesh Kit » : pipeline de modélisation procédurale du jeu.
## Génère des formes arrondies (style jouet), gère un cache de maillages
## et de matériaux partagés pour limiter les appels de rendu sur mobile.

static var _meshes := {}
static var _mats := {}


## Boîte aux arêtes arrondies (faces planes exactes + coins sphériques).
static func rounded_box(size: Vector3, radius: float, seg := 3) -> ArrayMesh:
	var key := "rb%s|%.3f|%d" % [size, radius, seg]
	if _meshes.has(key):
		return _meshes[key]
	var r := clampf(radius, 0.002, minf(size.x, minf(size.y, size.z)) * 0.5 - 0.0005)
	var h := size * 0.5 - Vector3(r, r, r)
	var rows: Array = []
	for k in seg + 1:
		rows.append([PI * 0.5 * k / seg, 1.0])
	for k in seg + 1:
		rows.append([PI * 0.5 + PI * 0.5 * k / seg, -1.0])
	var signs := [[1.0, 1.0], [-1.0, 1.0], [-1.0, -1.0], [1.0, -1.0]]
	var cols: Array = []
	for q in 4:
		for k in seg + 1:
			cols.append([PI * 0.5 * (q + float(k) / seg), signs[q][0], signs[q][1]])
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var nc := cols.size()
	for i in rows.size():
		var phi: float = rows[i][0]
		var y := cos(phi)
		var s := sin(phi)
		for j in nc:
			var th: float = cols[j][0]
			var n := Vector3(s * cos(th), y, s * sin(th))
			var off := Vector3(cols[j][1] * h.x, rows[i][1] * h.y, cols[j][2] * h.z)
			var p := off + n * r
			verts.append(p)
			norms.append(n)
			uvs.append(Vector2(p.x / size.x + 0.5, 0.5 - p.y / size.y))
	var idx := PackedInt32Array()
	for i in rows.size() - 1:
		for j in nc:
			var j2 := (j + 1) % nc
			_tri(idx, verts, norms, i * nc + j, i * nc + j2, (i + 1) * nc + j)
			_tri(idx, verts, norms, i * nc + j2, (i + 1) * nc + j2, (i + 1) * nc + j)
	# couvercles haut et bas (rectangles plats)
	var top := [0 * (seg + 1), 1 * (seg + 1), 2 * (seg + 1), 3 * (seg + 1)]
	_tri(idx, verts, norms, top[0], top[1], top[2])
	_tri(idx, verts, norms, top[0], top[2], top[3])
	var last := (rows.size() - 1) * nc
	_tri(idx, verts, norms, last + top[0], last + top[2], last + top[1])
	_tri(idx, verts, norms, last + top[0], last + top[3], last + top[2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = m
	return m


## Ajoute un triangle orienté vers l'extérieur (convention horaire de Godot).
static func _tri(idx: PackedInt32Array, v: PackedVector3Array, n: PackedVector3Array, a: int, b: int, c: int) -> void:
	var fn := (v[b] - v[a]).cross(v[c] - v[a])
	if fn.length_squared() < 1e-12:
		return
	var avg := n[a] + n[b] + n[c]
	if fn.dot(avg) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


## Tube courbé (arc de cercle dans le plan XY), bouts arrondis : sourires, yeux plissés, câbles.
## Angles en degrés, 0° = +X, 270° = bas (un sourire va de 200° à 340°).
static func arc_mesh(radius: float, thick: float, deg_from: float, deg_to: float, segs := 14, ring := 8) -> ArrayMesh:
	var key := "arc%.3f|%.3f|%.1f|%.1f|%d" % [radius, thick, deg_from, deg_to, segs]
	if _meshes.has(key):
		return _meshes[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var a0 := deg_to_rad(deg_from)
	var a1 := deg_to_rad(deg_to)
	for i in segs + 1:
		var a := lerpf(a0, a1, float(i) / segs)
		var c := Vector3(cos(a), sin(a), 0.0) * radius
		var out := Vector3(cos(a), sin(a), 0.0)
		for j in ring:
			var b := TAU * j / ring
			var dn := out * cos(b) + Vector3(0, 0, 1) * sin(b)
			v.append(c + dn * thick)
			n.append(dn)
	for i in segs:
		for j in ring:
			var p0 := i * ring + j
			var p1 := i * ring + (j + 1) % ring
			var p2 := (i + 1) * ring + j
			var p3 := (i + 1) * ring + (j + 1) % ring
			_tri(idx, v, n, p0, p2, p1)
			_tri(idx, v, n, p1, p2, p3)
	# bouts arrondis (petites calottes)
	for e in [0, 1]:
		var a := a0 if e == 0 else a1
		var c := Vector3(cos(a), sin(a), 0.0) * radius
		var tang := Vector3(-sin(a), cos(a), 0.0) * (-1.0 if e == 0 else 1.0)
		var tip := v.size()
		v.append(c + tang * thick)
		n.append(tang)
		var base := (0 if e == 0 else segs * ring)
		for j in ring:
			_tri(idx, v, n, tip, base + j, base + (j + 1) % ring)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = m
	return m


static func sphere_mesh(r := 0.5, detail := 1) -> SphereMesh:
	var key := "sp%.3f|%d" % [r, detail]
	if _meshes.has(key):
		return _meshes[key]
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14 + detail * 8
	m.rings = 8 + detail * 4
	_meshes[key] = m
	return m


static func cyl_mesh(top: float, bottom: float, h: float, segs := 20) -> CylinderMesh:
	var key := "cy%.3f|%.3f|%.3f|%d" % [top, bottom, h, segs]
	if _meshes.has(key):
		return _meshes[key]
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	_meshes[key] = m
	return m


static func capsule_mesh(r: float, h: float) -> CapsuleMesh:
	var key := "ca%.3f|%.3f" % [r, h]
	if _meshes.has(key):
		return _meshes[key]
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0 + 0.001)
	m.radial_segments = 16
	m.rings = 6
	_meshes[key] = m
	return m


static func torus_mesh(inner: float, outer: float, rings := 24, ring_segs := 10) -> TorusMesh:
	var key := "to%.3f|%.3f|%d|%d" % [inner, outer, rings, ring_segs]
	if _meshes.has(key):
		return _meshes[key]
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = rings
	m.ring_segments = ring_segs
	_meshes[key] = m
	return m


## Matériau partagé. kind : "toon" (personnages), "matte", "gloss", "glow", "glass".
static func mat(color: Color, kind := "matte", energy := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%.2f" % [color.to_html(), kind, energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.82
	m.metallic_specular = 0.25
	match kind:
		"toon":
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.roughness = 0.7
			m.rim_enabled = true
			m.rim = 0.35
			m.rim_tint = 0.6
		"soft":
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.roughness = 0.9
		"gloss":
			m.roughness = 0.25
			m.metallic_specular = 0.6
		"metal":
			m.roughness = 0.3
			m.metallic = 0.75
		"glow":
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = energy
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(color, 0.35)
			m.roughness = 0.05
			m.metallic_specular = 0.9
		"alpha":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"fur":
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.roughness = 1.0
			m.rim_enabled = true
			m.rim = 0.6
			m.rim_tint = 0.2
	_mats[key] = m
	return m


static func textured(tex: Texture2D, kind := "matte", emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.8
	m.metallic_specular = 0.2
	if kind == "glow":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emission > 0.0:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = emission
	return m


# ------------------------------------------------------------ assemblage
static func add(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, color: Color, pos := Vector3.ZERO, r := 0.04, kind := "matte", rot := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, rounded_box(size, r), mat(color, kind), pos, rot)


static func ball(parent: Node3D, r: float, color: Color, pos := Vector3.ZERO, scl := Vector3.ONE, kind := "matte") -> MeshInstance3D:
	return add(parent, sphere_mesh(r), mat(color, kind), pos, Vector3.ZERO, scl)


static func cyl(parent: Node3D, top: float, bottom: float, h: float, color: Color, pos := Vector3.ZERO, kind := "matte", rot := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, cyl_mesh(top, bottom, h), mat(color, kind), pos, rot)


static func capsule(parent: Node3D, r: float, h: float, color: Color, pos := Vector3.ZERO, kind := "matte", rot := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, capsule_mesh(r, h), mat(color, kind), pos, rot)


static func torus(parent: Node3D, inner: float, outer: float, color: Color, pos := Vector3.ZERO, kind := "matte", rot := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, torus_mesh(inner, outer), mat(color, kind), pos, rot)


static func node(parent: Node3D, name: String, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = pos
	parent.add_child(n)
	return n


## Zone touchable : le joueur peut toucher l'objet (rayon de sélection).
static func hotspot(parent: Node3D, id: String, size: Vector3, pos := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Hot_" + id
	body.set_meta("interact", id)
	body.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	parent.add_child(body)
	return body


static func label3d(parent: Node3D, text: String, size := 64, color := Color.WHITE, pos := Vector3.ZERO, outline := Color(0.1, 0.05, 0.2)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/fredoka-latin-700-normal.woff2")
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 12
	l.position = pos
	parent.add_child(l)
	return l
