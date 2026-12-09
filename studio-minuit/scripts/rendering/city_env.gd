class_name CityEnv
extends Node3D
## V3.3 — Environnement urbain vivant autour du logement (île-diorama) :
## route + voitures/taxis, piétons, immeubles aux fenêtres qui s'allument,
## eau + bateaux, arbres/palmiers qui ondulent, nuages, oiseaux, avion,
## monument de la ville, néons, lampadaires, pluie/neige, parallaxe.
## Tout est léger : formes partagées, MultiMesh pour les immeubles.

const T := {
	"nova_bay": {"g": "#86B86A", "pal": ["#F2A48C", "#8FD1C4", "#86B6E8", "#F7D774", "#F4E3D3"], "town": true, "h": 1.4, "water": true, "lm": "lighthouse"},
	"chambly": {"g": "#74AD5A", "pal": ["#D98B62", "#EBD3A8", "#B0603F", "#F3E2C2"], "town": true, "h": 1.2, "water": true, "lm": "fort", "trees": 1.6, "autumn": true},
	"montreal": {"g": "#E9EEF6", "mountains": "#D8E2EE", "pal": ["#A0614A", "#C7B9A8", "#7D8AA6", "#D9CFC0"], "h": 4.5, "water": true, "lm": "dome", "wx": "snow", "roof": "#F4F6FA", "bus": "#2F6FB5", "deck": 1},
	"toronto": {"g": "#7AA86A", "pal": ["#5F86C2", "#93B4DE", "#4C668F", "#C2D5EE"], "h": 6.0, "water": true, "lm": "tower", "bus": "#D8282E", "deck": 1, "tram": true},
	"paris": {"g": "#9DB07A", "cafes": true, "pal": ["#E6D3AE", "#DCC59C", "#CDB48A", "#EFE1C4"], "h": 2.2, "water": true, "lm": "iron_tower", "roof": "#6E7A8C"},
	"seoul": {"g": "#6E9A70", "mountains": "#5E8A6E", "pal": ["#5C6F9A", "#8FA3B8", "#55606E", "#7FC4C0", "#E6DED2"], "h": 6.5, "water": true, "lm": "namsan", "neon": 8, "bus": "#3BA55C", "deck": 1, "blossom": true},
	"new_york": {"g": "#8A9A7A", "taxis": 2, "pal": ["#B07A5E", "#7A7068", "#C9A784", "#5E6A80"], "h": 9.0, "water": true, "lm": "skyline", "neon": 6},
	"sydney": {"g": "#8CC06A", "pal": ["#F0E2CC", "#A8CBE6", "#E7B99A", "#8FBCD9"], "h": 5.0, "water": true, "lm": "sails", "palm": true},
	"miami": {"g": "#E8D7A8", "pal": ["#FF9DBA", "#7EDDD3", "#FFD27A", "#F7E8D0"], "h": 4.0, "water": true, "lm": "palm", "palm": true, "neon": 5},
	"london": {"g": "#7C9A6A", "pal": ["#A5634A", "#C9B79A", "#8C5440", "#D9CDB8"], "h": 3.2, "water": true, "lm": "clock", "wx": "rain", "roof": "#4E4A58", "bus": "#D8282E", "deck": 2},
	"dubai": {"g": "#E3C48F", "pal": ["#E9DCC4", "#B8CCE0", "#D9C29A", "#94AFC8"], "h": 8.0, "water": true, "lm": "spire", "palm": true},
	"tokyo": {"g": "#7FA070", "pal": ["#E9E1D6", "#9FA9B8", "#7E8796", "#F2C9C2"], "h": 7.0, "water": true, "lm": "tokyo_tower", "neon": 9, "blossom": true},
	"los_angeles": {"g": "#C9B88A", "mountains": "#B89A6E", "pal": ["#F2D7B0", "#FFB89A", "#BFE2EA", "#F6E6C8"], "h": 2.6, "water": false, "lm": "hills", "palm": true},
}
const CAR_COLS := ["#E8434F", "#3D7BE0", "#F2EEE6", "#2E3238", "#5CC47A", "#FF9F43"]
const TAXI := "#FFC531"
const SKIN := ["#F2D3B8", "#D9A57F", "#A8714C", "#6B4530", "#FFE0C8"]

var city := "nova_bay"
var th: Dictionary = {}
var h0 := 4.0           # demi-côté de l'esplanade autour du diorama
var R := 15.0           # rayon de l'île urbaine
var rig: CameraRig
var far: Node3D         # calque lointain (parallaxe)
var sky: Node3D         # calque ciel (nuages, avion)
var _t := 0.0
var _bmat: ShaderMaterial
var _lit := 0.0
var _lit_target := 0.7
var _day := 0.0
var phase := "night"
var _cars: Array = []        # [node, s, speed, half]
var _peds: Array = []        # [node, s, speed, half, phase]
var _boats: Array = []       # [node, x0, speed, z]
var _sway: Array = []        # [node, phase, amp]
var _clouds: Array = []      # [node, speed]
var _birds: Array = []       # [node, a, r, y, wings]
var _plane: Node3D
var _plane_light: StandardMaterial3D
var _neons: Array = []       # [mat, base_energy, rate]
var _lamps: Array = []       # mats
var _beacon: Node3D
var _react: Array = []       # [kind, node]
var _bpos: Array = []        # [pos, hauteur] des immeubles
var _rmat: ShaderMaterial
var _landmark_n: Node3D
var _mounts: Array[Node3D] = []
var _cam_dir := Vector2(0.7071, 0.7071)
var _wx: CPUParticles3D
var _water_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func build(city_id: String, room_w: float, room_d: float) -> void:
	for ch in get_children():
		ch.free()
	_cars.clear(); _peds.clear(); _boats.clear(); _sway.clear(); _clouds.clear()
	_birds.clear(); _neons.clear(); _lamps.clear(); _react.clear(); _bpos.clear(); _mounts.clear()
	_rmat = null
	_plane = null; _beacon = null; _wx = null
	city = city_id if T.has(city_id) else "nova_bay"
	th = T[city]
	_rng.seed = hash(city)
	h0 = maxf(room_w, room_d) / 2.0 + 0.9
	R = h0 * 1.6 + 9.0
	far = MK.node(self, "Far")
	sky = MK.node(self, "Sky")
	_ground()
	_road()
	_buildings()
	_trees()
	if th.get("water", false):
		_water()
	_landmark()
	if th.has("mountains"):
		_mountains()
	if th.get("cafes", false):
		_cafes()
	_clouds_birds()
	_lamps_row()
	_weather()
	set_phase(phase)
	_lit = _lit_target


# =================================================================== sol, route
func _ground() -> void:
	var gc := Color(str(th.g))
	# île (socle épais) + herbe/pavé
	MK.add(self, MK.cyl_mesh(R, R - 0.4, 1.4, 48), MK.mat(gc.darkened(0.45), "soft"), Vector3(0, -1.22, 0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(self, MK.cyl_mesh(R, R, 0.04, 48), MK.mat(gc, "soft"), Vector3(0, -0.52, 0), Vector3.ZERO, Vector3.ONE, false)
	# esplanade (trottoir) autour du diorama
	MK.add(self, MK.rounded_box(Vector3(h0 * 2.0, 0.08, h0 * 2.0), 0.08), MK.mat(Color("#D8D2E2"), "soft"), Vector3(0, -0.49, 0), Vector3.ZERO, Vector3.ONE, false)


func _road() -> void:
	var a := h0 + 0.75  # axe de la route
	var road := MK.mat(Color("#3B3848"), "soft")
	var line := MK.mat(Color("#F4F1FA"), "matte")
	for k in 4:
		var horiz := k % 2 == 0
		var sgn := -1.0 if k < 2 else 1.0
		var sz := Vector3((a + 0.75) * 2.0, 0.04, 1.5) if horiz else Vector3(1.5, 0.04, (a + 0.75) * 2.0)
		var pos := Vector3(0, -0.47, sgn * a) if horiz else Vector3(sgn * a, -0.47, 0)
		MK.add(self, _box(sz), road, pos, Vector3.ZERO, Vector3.ONE, false)
		# pointillés
		for i in int(a * 2.0 / 0.9):
			var o := -a + 0.45 + i * 0.9
			var lp := Vector3(o, -0.445, sgn * a) if horiz else Vector3(sgn * a, -0.445, o)
			MK.add(self, _box(Vector3(0.36, 0.01, 0.06) if horiz else Vector3(0.06, 0.01, 0.36)), line, lp, Vector3.ZERO, Vector3.ONE, false)
	# trottoir extérieur
	var ow := h0 + 1.5
	for k in 4:
		var horiz := k % 2 == 0
		var sgn := -1.0 if k < 2 else 1.0
		var sz := Vector3((ow + 0.8) * 2.0, 0.08, 0.8) if horiz else Vector3(0.8, 0.08, (ow + 0.8) * 2.0)
		var pos := Vector3(0, -0.47, sgn * (ow + 0.4)) if horiz else Vector3(sgn * (ow + 0.4), -0.47, 0)
		MK.add(self, _box(sz), MK.mat(Color("#CFC8BE"), "soft"), pos, Vector3.ZERO, Vector3.ONE, false)
	# voitures & taxis (2 voies, sens opposés)
	var body := MK.rounded_box(Vector3(0.56, 0.16, 0.28), 0.06)
	var cabin := MK.rounded_box(Vector3(0.3, 0.13, 0.24), 0.05)
	var wheel := MK.cyl_mesh(0.065, 0.065, 0.05, 10)
	var dark := MK.mat(Color("#1E1B28"), "soft")
	var glass := MK.mat(Color("#9FC4E8"), "gloss")
	for i in 8:
		var car := Node3D.new()
		add_child(car)
		var taxi := i % int(th.get("taxis", 3)) == 0
		var col := Color(TAXI) if taxi else Color(CAR_COLS[i % CAR_COLS.size()])
		if th.has("bus") and i % 3 == 1:
			# bus de la ville : impériale (Londres), tramway rouge (Toronto), bus urbain
			var bc := MK.mat(Color(str(th.bus)), "gloss")
			var two := int(th.get("deck", 2)) == 2
			var bh := 0.5 if two else 0.34
			MK.add(car, MK.rounded_box(Vector3(0.9 if two else 1.0, bh, 0.3), 0.05), bc, Vector3(0, 0.07 + bh / 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
			for yy in ([0.24, 0.46] if two else [0.27]):
				MK.add(car, _box(Vector3(0.8 if two else 0.9, 0.09, 0.31)), glass, Vector3(0, yy, 0), Vector3.ZERO, Vector3.ONE, false)
			if th.get("tram", false):
				MK.add(car, MK.cyl_mesh(0.008, 0.008, 0.5, 4), dark, Vector3(-0.15, 0.6, 0), Vector3(0, 0, -50), Vector3.ONE, false)
			MK.add(car, _box(Vector3(0.92, 0.03, 0.31)), MK.mat(Color("#F4E6C8")), Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, false)
			for wx in [-0.3, 0.3]:
				for wz in [-0.14, 0.14]:
					MK.add(car, wheel, dark, Vector3(wx, 0.065, wz), Vector3(90, 0, 0), Vector3.ONE, false)
			_hot(car, "car", Vector3(0.95, 0.6, 0.35), Vector3(0, 0.3, 0))
			var inner_b := i % 2 == 0
			var half_b := a - 0.35 if inner_b else a + 0.35
			_cars.append([car, _rng.randf() * half_b * 8.0, (0.9 + _rng.randf() * 0.3) * (1.0 if inner_b else -1.0), half_b])
			car.position.y = -0.45
			continue
		MK.add(car, body, MK.mat(col, "gloss"), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(car, cabin, glass, Vector3(-0.03, 0.25, 0), Vector3.ZERO, Vector3.ONE, false)
		for wx in [-0.17, 0.17]:
			for wz in [-0.13, 0.13]:
				MK.add(car, wheel, dark, Vector3(wx, 0.065, wz), Vector3(90, 0, 0), Vector3.ONE, false)
		if taxi:
			MK.add(car, _box(Vector3(0.12, 0.05, 0.08)), MK.mat(Color("#FFF3C2"), "glow", 1.2), Vector3(-0.03, 0.34, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(car, _box(Vector3(0.02, 0.04, 0.22)), MK.mat(Color("#FFF6D8"), "glow", 1.5), Vector3(0.285, 0.13, 0), Vector3.ZERO, Vector3.ONE, false)
		_hot(car, "car", Vector3(0.6, 0.4, 0.35), Vector3(0, 0.18, 0))
		var inner := i % 2 == 0
		var half := a - 0.35 if inner else a + 0.35
		_cars.append([car, _rng.randf() * half * 8.0, (1.1 + _rng.randf() * 0.5) * (1.0 if inner else -1.0), half])
		car.position.y = -0.45
	# piétons
	var torso := MK.rounded_box(Vector3(0.15, 0.2, 0.1), 0.045)
	var head := MK.sphere_mesh(0.065, 1)
	var leg := MK.capsule_mesh(0.03, 0.18)
	var hair_cols := ["#2B2440", "#6B4530", "#E8C27A", "#A8573F", "#1E1B28"]
	for i in 10:
		var p := Node3D.new()
		add_child(p)
		var shirt := Color.from_hsv(_rng.randf(), 0.45, 0.92)
		var pants := Color.from_hsv(_rng.randf(), 0.35, 0.45)
		var legs: Array = []
		for sx in [-0.04, 0.04]:
			var lg := Node3D.new()
			lg.position = Vector3(sx, 0.17, 0)
			p.add_child(lg)
			MK.add(lg, leg, MK.mat(pants, "soft"), Vector3(0, -0.08, 0), Vector3.ZERO, Vector3.ONE, false)
			legs.append(lg)
		MK.add(p, torso, MK.mat(shirt, "soft"), Vector3(0, 0.27, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(p, head, MK.mat(Color(SKIN[i % SKIN.size()]), "soft"), Vector3(0, 0.44, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(p, MK.sphere_mesh(0.068, 1), MK.mat(Color(hair_cols[i % hair_cols.size()]), "soft"), Vector3(0, 0.465, -0.012), Vector3.ZERO, Vector3(1.0, 0.75, 1.0), false)
		# nez : indique le sens de marche
		MK.add(p, MK.sphere_mesh(0.014, 1), MK.mat(Color(SKIN[i % SKIN.size()]).darkened(0.1), "soft"), Vector3(0, 0.44, 0.064), Vector3.ZERO, Vector3.ONE, false)
		_hot(p, "ped", Vector3(0.3, 0.6, 0.3), Vector3(0, 0.3, 0))
		_peds.append([p, _rng.randf() * (ow + 0.25) * 8.0, (0.32 + _rng.randf() * 0.2) * (1.0 if i % 2 == 0 else -1.0), ow + 0.25, _rng.randf() * TAU, legs])
		p.position.y = -0.43


## Position et cap sur une boucle carrée de demi-côté `half` à l'abscisse curviligne s.
static func loop_pos(s: float, half: float) -> Array:
	var per := half * 8.0
	s = fposmod(s, per)
	var side := int(s / (half * 2.0))
	var o := fmod(s, half * 2.0) - half
	match side:
		0: return [Vector3(o, 0, -half), 0.0]
		1: return [Vector3(half, 0, o), -PI / 2.0]
		2: return [Vector3(-o, 0, half), PI]
		_: return [Vector3(-half, 0, -o), PI / 2.0]


# =================================================================== immeubles
func _buildings() -> void:
	var pal: Array = th.pal
	var hmax := float(th.h)
	var town := bool(th.get("town", false))
	var xs: Array = []
	var cell := 1.55 if town else 1.75
	var lim := R - 1.0
	var start := h0 + 2.6
	var x := -lim
	while x <= lim:
		var z := -lim
		while z <= lim:
			var px := x + _rng.randf_range(-0.2, 0.2)
			var pz := z + _rng.randf_range(-0.2, 0.2)
			var inside := maxf(absf(px), absf(pz)) < start
			var in_water := bool(th.get("water", false)) and pz > start - 0.2
			# esplanade dégagée autour du monument + avenue qui y mène depuis le logement
			var lmv := Vector2(-(h0 + 4.2), -(h0 + 4.2))
			var pv := Vector2(px, pz)
			var tseg := clampf(pv.dot(lmv) / lmv.length_squared(), 0.0, 1.0)
			var near_lm := pv.distance_to(lmv) < 3.0 or (pv.distance_to(lmv * tseg) < 1.6 and tseg > 0.3)
			if not inside and not in_water and not near_lm and Vector2(px, pz).length() < R - 0.9:
				xs.append(Vector3(px, 0, pz))
			z += cell
		x += cell
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _box(Vector3.ONE)
	mm.instance_count = xs.size()
	var roofs: Array = []
	for i in xs.size():
		var p: Vector3 = xs[i]
		var d := Vector2(p.x, p.z).length()
		var w := _rng.randf_range(0.9, 1.35) * (0.95 if town else 1.15)
		var dd := _rng.randf_range(0.9, 1.35) * (0.95 if town else 1.15)
		# plus haut vers le centre-ville (loin derrière), plus bas près de la route
		var hh := maxf(0.6, hmax * _rng.randf_range(0.35, 1.0) * clampf((d - h0) / 7.0, 0.45, 1.0))
		if town:
			hh = _rng.randf_range(0.55, hmax)
		var tr := Transform3D(Basis().scaled(Vector3(w, hh, dd)), p + Vector3(0, -0.5 + hh / 2.0, 0))
		mm.set_instance_transform(i, tr)
		mm.set_instance_color(i, Color(str(pal[i % pal.size()])))
		mm.set_instance_custom_data(i, Color(_rng.randf(), 0, 0, 0))
		if town or th.has("roof"):
			roofs.append([p, w, dd, hh])
		_bpos.append([p, hh])
	_bmat = ShaderMaterial.new()
	_bmat.shader = load("res://shaders/building.gdshader")
	_bmat.set_shader_parameter("h0", h0)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _bmat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.add_child(mi)
	if roofs.size() > 0:
		var rm := MultiMesh.new()
		rm.transform_format = MultiMesh.TRANSFORM_3D
		rm.use_colors = true
		rm.use_custom_data = true
		var pm := PrismMesh.new()
		pm.size = Vector3.ONE
		rm.mesh = pm
		rm.instance_count = roofs.size()
		var rc := Color(str(th.get("roof", "#B5564A")))
		for i in roofs.size():
			var r: Array = roofs[i]
			var p: Vector3 = r[0]
			var rh := 0.45 if town else 0.3
			rm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(r[1] * 1.08, rh, r[2] * 1.08)), p + Vector3(0, -0.5 + r[3] + rh / 2.0, 0)))
			rm.set_instance_color(i, rc.lerp(Color("#7A3A34"), _rng.randf() * 0.4) if town else rc)
			rm.set_instance_custom_data(i, Color(0, r[3], 0, 0))
		var rmat := ShaderMaterial.new()
		rmat.shader = _bmat.shader
		rmat.set_shader_parameter("h0", h0)
		rmat.set_shader_parameter("roof_mode", 1.0)
		_rmat = rmat
		var rmi := MultiMeshInstance3D.new()
		rmi.multimesh = rm
		rmi.material_override = rmat
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.add_child(rmi)
	# néons animés sur les façades proches
	var n_neon := int(th.get("neon", 2))
	var cols := ["#FF4FD8", "#4FE8FF", "#FFD45C", "#7CFF6B", "#FF8A3D"]
	var cand: Array = []
	for p in xs:
		var q: Vector3 = p
		if maxf(absf(q.x), absf(q.z)) < start + 2.4:
			cand.append(q)
	for i in mini(n_neon, cand.size()):
		var q: Vector3 = cand[(i * 7) % cand.size()]
		var m := MK.mat(Color(cols[i % cols.size()]), "glow", 2.2)
		var face_x := absf(q.x) < absf(q.z)  # façade tournée vers la caméra
		var pos := q + (Vector3(0.62, 0.35, 0) if face_x else Vector3(0, 0.35, 0.62))
		var sign_n := MK.add(far, _box(Vector3(0.04, 0.22, 0.6) if face_x else Vector3(0.6, 0.22, 0.04)), m, pos, Vector3.ZERO, Vector3.ONE, false)
		_neons.append([m, 2.2, 1.5 + _rng.randf() * 3.0, sign_n])
		_hot(sign_n, "neon", Vector3(0.3, 0.4, 0.7) if face_x else Vector3(0.7, 0.4, 0.3), Vector3.ZERO)


# =================================================================== végétation
func _trees() -> void:
	var palm := bool(th.get("palm", false))
	var leaf := MK.mat(Color("#4FA45A") if city != "montreal" else Color("#3E7F5A"), "soft")
	var leaf2 := MK.mat(Color("#6CC26A"), "soft")
	# feuillage propre à la ville : érables d'automne, cerisiers en fleurs
	var tints: Array = []
	if th.get("autumn", false):
		tints = [MK.mat(Color("#D9772E"), "soft"), MK.mat(Color("#E8B33A"), "soft"), MK.mat(Color("#C2452D"), "soft")]
	elif th.get("blossom", false):
		tints = [MK.mat(Color("#F4B9CB"), "soft"), MK.mat(Color("#F9D6E0"), "soft"), MK.mat(Color("#EFA3BC"), "soft")]
	var snow := MK.mat(Color("#F6F8FF"), "soft")
	var trunk := MK.mat(Color("#8A5A3C"), "soft")
	var blob := MK.sphere_mesh(0.32, 1)
	var pts: Array = []
	var a := h0 + 2.12
	for i in 12:
		var s := (i + 0.5) / 12.0 * a * 8.0
		var lp: Array = loop_pos(s, a)
		pts.append(lp[0])
	# coins de l'esplanade
	for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1)]:
		pts.append(c * (h0 - 0.35))
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t := Node3D.new()
		t.position = p + Vector3(0, -0.45, 0)
		add_child(t)
		var k := float(th.get("trees", 1.0)) * _rng.randf_range(0.8, 1.1)
		if palm:
			for j in 4:
				MK.add(t, MK.cyl_mesh(0.05 - j * 0.006, 0.06 - j * 0.006, 0.36, 8), trunk, Vector3(j * 0.03, 0.18 + j * 0.34, 0), Vector3(0, 0, -4.0 * j), Vector3.ONE, false)
			for j in 7:
				var f := MK.add(t, _box(Vector3(0.6, 0.02, 0.14)), leaf2 if j % 2 == 0 else leaf, Vector3(0.12, 1.42, 0), Vector3(0, j * 51.4, -22), Vector3.ONE, false)
				f.position += Vector3(cos(deg_to_rad(j * 51.4)) * 0.26, 0, -sin(deg_to_rad(j * 51.4)) * 0.26)
			t.scale = Vector3.ONE * 0.8 * k
		elif city == "montreal":
			# sapins enneigés
			MK.add(t, MK.cyl_mesh(0.04, 0.05, 0.3, 8), trunk, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
			for j in 3:
				var cr := 0.42 - j * 0.11
				MK.add(t, MK.cyl_mesh(0.0, cr, 0.42, 10), leaf, Vector3(0, 0.45 + j * 0.26, 0), Vector3.ZERO, Vector3.ONE, false)
				MK.add(t, MK.cyl_mesh(0.0, cr * 0.62, 0.17, 10), snow, Vector3(0, 0.6 + j * 0.26, 0), Vector3.ZERO, Vector3.ONE, false)
			t.scale = Vector3.ONE * 0.9 * k
		else:
			var l1: Material = leaf if tints.is_empty() else tints[i % tints.size()]
			var l2: Material = leaf2 if tints.is_empty() else tints[(i + 1) % tints.size()]
			MK.add(t, MK.cyl_mesh(0.05, 0.07, 0.4, 8), trunk, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(t, blob, l1, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(1.0, 0.9, 1.0), false)
			MK.add(t, blob, l2, Vector3(0.12, 0.72, 0.06), Vector3.ZERO, Vector3.ONE * 0.7, false)
			MK.add(t, blob, l1, Vector3(-0.1, 0.68, -0.08), Vector3.ZERO, Vector3.ONE * 0.65, false)
			t.scale = Vector3.ONE * 0.85 * k
		_hot(t, "tree", Vector3(0.6, 1.2, 0.6), Vector3(0, 0.6, 0))
		_sway.append([t, _rng.randf() * TAU, 0.035 + _rng.randf() * 0.03])


# =================================================================== eau
func _water() -> void:
	var start := h0 + 2.4
	var depth := R - start + 2.0
	var pm := PlaneMesh.new()
	pm.size = Vector2(R * 2.0, depth)
	pm.subdivide_width = 24
	pm.subdivide_depth = 12
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = load("res://shaders/water.gdshader")
	_water_mat.set_shader_parameter("col", Color("#3FA6DD") if city != "london" else Color("#5B8496"))
	_water_mat.set_shader_parameter("deep", Color("#1E6FB0") if city != "london" else Color("#3D6070"))
	_water_mat.set_shader_parameter("shore_z", start)
	_water_mat.set_shader_parameter("island_r", R - 0.15)
	var w := MeshInstance3D.new()
	w.mesh = pm
	w.material_override = _water_mat
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.position = Vector3(0, -0.5, start + depth / 2.0)
	add_child(w)
	# quai
	var qw := sqrt(maxf(1.0, R * R - start * start)) * 2.0 - 0.4
	MK.add(self, MK.rounded_box(Vector3(qw, 0.16, 0.22), 0.05), MK.mat(Color("#C9C2D6"), "soft"), Vector3(0, -0.43, start), Vector3.ZERO, Vector3.ONE, false)
	var hull := MK.rounded_box(Vector3(0.9, 0.18, 0.34), 0.08)
	for i in 3:
		var b := Node3D.new()
		add_child(b)
		MK.add(b, hull, MK.mat(Color("#F4F1FA") if i != 1 else Color("#E8434F"), "gloss"), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
		if i == 1:
			var sail := PrismMesh.new()
			sail.size = Vector3(0.5, 0.75, 0.02)
			MK.add(b, sail, MK.mat(Color("#FFFFFF"), "soft"), Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, false)
		else:
			MK.add(b, MK.rounded_box(Vector3(0.34, 0.16, 0.24), 0.04), MK.mat(Color("#2B2440"), "gloss"), Vector3(-0.1, 0.2, 0), Vector3.ZERO, Vector3.ONE, false)
		_hot(b, "boat", Vector3(1.0, 0.6, 0.5), Vector3(0, 0.25, 0))
		var z := start + 1.4 + i * 1.6
		_boats.append([b, _rng.randf_range(-R, R), (0.35 + _rng.randf() * 0.3) * (1.0 if i % 2 == 0 else -1.0), z])


# =================================================================== reliefs et détails de ville
## Montagnes à l'horizon (Séoul, Montréal, Los Angeles), effacées si elles passent devant.
func _mountains() -> void:
	var col := Color(str(th.mountains))
	var snow := city in ["montreal", "seoul"]
	for i in 6:
		var ang := deg_to_rad(185.0 + i * 16.0 + _rng.randf_range(-5, 5))
		var rad := R + 2.0 + _rng.randf() * 2.5
		var hgt := 4.0 + _rng.randf() * 3.5
		var base := 2.6 + _rng.randf() * 1.6
		var m := Node3D.new()
		m.position = Vector3(cos(ang) * rad, -0.9, sin(ang) * rad)
		far.add_child(m)
		if city == "los_angeles":
			# collines arrondies
			MK.add(m, MK.sphere_mesh(1.0, 2), MK.mat(col.darkened(0.06 * (i % 3)).lerp(Color("#7E9A5E"), 0.45), "toon"), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(base * 1.1, hgt * 0.4, base * 0.9), false)
			_mounts.append(m)
			continue
		var cone := MK.cyl_mesh(0.0, base, hgt, 7)
		MK.add(m, cone, MK.mat(col.darkened(0.08 * (i % 3)), "toon"), Vector3(0, hgt / 2.0, 0), Vector3(0, i * 23.0, 0), Vector3.ONE, false)
		if snow:
			var cap := MK.cyl_mesh(0.0, base * 0.32, hgt * 0.32, 7)
			MK.add(m, cap, MK.mat(Color("#F6F8FF"), "soft"), Vector3(0, hgt * 0.84 + 0.02, 0), Vector3(0, i * 23.0, 0), Vector3(1.03, 1, 1.03), false)
		_mounts.append(m)


## Terrasses de café (Paris) aux coins du trottoir.
func _cafes() -> void:
	var ow := h0 + 1.5 + 0.4
	var table := MK.cyl_mesh(0.16, 0.16, 0.02, 14)
	var leg := MK.cyl_mesh(0.015, 0.015, 0.3, 6)
	var seat := MK.rounded_box(Vector3(0.14, 0.03, 0.14), 0.01)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Node3D.new()
			c.position = Vector3(sx * ow, -0.43, sz * ow)
			add_child(c)
			for k in 2:
				var o := Vector3((k - 0.5) * 0.5, 0, 0)
				MK.add(c, table, MK.mat(Color("#F4F1FA"), "gloss"), o + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, false)
				MK.add(c, leg, MK.mat(Color("#2B2440")), o + Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
				for cz in [-0.2, 0.2]:
					MK.add(c, seat, MK.mat(Color("#C83A4E"), "soft"), o + Vector3(0, 0.2, cz), Vector3.ZERO, Vector3.ONE, false)
			MK.add(c, MK.cyl_mesh(0.01, 0.01, 0.75, 6), MK.mat(Color("#F4F1FA")), Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(c, MK.cyl_mesh(0.02, 0.45, 0.14, 10), MK.mat(Color("#C83A4E") if (sx + sz) == 0.0 else Color("#2E5E8C"), "soft"), Vector3(0, 0.76, 0), Vector3.ZERO, Vector3.ONE, false)


# =================================================================== monument
func _landmark() -> void:
	var lm := Node3D.new()
	lm.position = Vector3(-(h0 + 4.2), -0.5, -(h0 + 4.2))
	far.add_child(lm)
	_landmark_n = lm
	var white := MK.mat(Color("#F4F1FA"), "soft")
	var dark := MK.mat(Color("#3B3848"), "soft")
	var gold := MK.mat(Color("#FFD45C"), "gloss")
	match str(th.lm):
		"lighthouse":
			for i in 5:
				MK.add(lm, MK.cyl_mesh(0.42 - i * 0.04, 0.46 - i * 0.04, 0.6, 18), MK.mat(Color("#E8434F") if i % 2 == 0 else Color("#F4F1FA"), "soft"), Vector3(0, 0.3 + i * 0.6, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.3, 0.3, 0.4, 14), MK.mat(Color("#FFF0B0"), "glow", 2.0), Vector3(0, 3.2, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.02, 0.38, 0.35, 14), MK.mat(Color("#E8434F"), "soft"), Vector3(0, 3.58, 0), Vector3.ZERO, Vector3.ONE, false)
			_beacon = Node3D.new()
			_beacon.position = Vector3(0, 3.2, 0)
			lm.add_child(_beacon)
			var beam := MK.add(_beacon, MK.cyl_mesh(0.05, 0.4, 3.0, 10), MK.mat(Color(1, 0.95, 0.6, 0.25), "alpha"), Vector3(1.5, 0, 0), Vector3(0, 0, 90), Vector3.ONE, false)
			beam.name = "Beam"
		"fort":
			MK.add(lm, _box(Vector3(2.4, 0.7, 2.4)), MK.mat(Color("#B9A88E"), "soft"), Vector3(0, 0.35, 0), Vector3.ZERO, Vector3.ONE, false)
			for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
				MK.add(lm, MK.cyl_mesh(0.32, 0.34, 1.1, 14), MK.mat(Color("#C9B89E"), "soft"), c * 1.15 + Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE, false)
				MK.add(lm, MK.cyl_mesh(0.02, 0.4, 0.45, 14), MK.mat(Color("#6E7A8C"), "soft"), c * 1.15 + Vector3(0, 1.32, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.02, 0.02, 0.9, 6), dark, Vector3(0, 1.15, 0), Vector3.ZERO, Vector3.ONE, false)
			var flag := MK.add(lm, _box(Vector3(0.4, 0.24, 0.02)), MK.mat(Color("#3D7BE0"), "soft"), Vector3(0.2, 1.45, 0), Vector3.ZERO, Vector3.ONE, false)
			_sway.append([flag, 0.0, 0.25])
		"dome":
			# biosphère : sphère argentée à armature (méridiens et parallèles)
			var frame := MK.mat(Color("#5E6A80"), "metal")
			MK.add(lm, MK.sphere_mesh(1.5, 2), MK.mat(Color("#DCE6F2"), "gloss"), Vector3(0, 1.2, 0), Vector3.ZERO, Vector3.ONE, false)
			for k in 4:
				MK.add(lm, MK.torus_mesh(1.49, 1.53, 40, 4), frame, Vector3(0, 1.2, 0), Vector3(90, k * 45.0, 0), Vector3.ONE, false)
			for k in 3:
				var yy := -0.75 + k * 0.75
				var rr := sqrt(maxf(0.0, 1.5 * 1.5 - yy * yy))
				MK.add(lm, MK.torus_mesh(rr - 0.02, rr + 0.02, 40, 4), frame, Vector3(0, 1.2 + yy, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(1.2, 1.3, 0.3, 24), MK.mat(Color("#B9C3D3"), "soft"), Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
		"tower":
			MK.add(lm, MK.cyl_mesh(0.16, 0.36, 5.0, 12), MK.mat(Color("#D8D2E2"), "soft"), Vector3(0, 2.5, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.sphere_mesh(0.55, 1), MK.mat(Color("#B9B2C8"), "gloss"), Vector3(0, 4.3, 0), Vector3.ZERO, Vector3(1, 0.55, 1), false)
			MK.add(lm, MK.cyl_mesh(0.6, 0.6, 0.12, 18), MK.mat(Color("#FFE7A0"), "glow", 1.4), Vector3(0, 4.3, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.02, 0.06, 1.6, 8), white, Vector3(0, 5.8, 0), Vector3.ZERO, Vector3.ONE, false)
			_beacon = MK.add(lm, MK.sphere_mesh(0.08, 1), MK.mat(Color("#FF3B4E"), "glow", 3.0), Vector3(0, 6.65, 0), Vector3.ZERO, Vector3.ONE, false)
		"namsan":
			# colline boisée et tour de télévision (Séoul)
			MK.add(lm, MK.sphere_mesh(2.2, 1), MK.mat(Color("#5E8A5E"), "soft"), Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1.2, 0.7, 1.0), false)
			MK.add(lm, MK.cyl_mesh(0.12, 0.2, 3.6, 12), MK.mat(Color("#EDEAE4"), "soft"), Vector3(0, 2.6, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.42, 0.36, 0.5, 18), MK.mat(Color("#E6E2DA"), "gloss"), Vector3(0, 4.2, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.44, 0.44, 0.08, 18), MK.mat(Color("#FFE7A0"), "glow", 1.4), Vector3(0, 4.05, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.02, 0.06, 1.3, 8), white, Vector3(0, 5.1, 0), Vector3.ZERO, Vector3.ONE, false)
			_beacon = MK.add(lm, MK.sphere_mesh(0.07, 1), MK.mat(Color("#FF3B4E"), "glow", 3.0), Vector3(0, 5.8, 0), Vector3.ZERO, Vector3.ONE, false)
		"tokyo_tower":
			# tour en treillis rouge-orangé et blanc, deux plateformes
			var red := MK.mat(Color("#E8562E"), "soft")
			for i in 4:
				var a := deg_to_rad(45 + i * 90)
				MK.add(lm, MK.cyl_mesh(0.05, 0.1, 3.0, 6), red if i % 2 == 0 else white, Vector3(cos(a) * 0.55, 1.4, sin(a) * 0.55), Vector3(-sin(a) * 10.0, 0, cos(a) * 10.0), Vector3.ONE, false)
			for k in 5:
				MK.add(lm, _box(Vector3(1.1 - k * 0.17, 0.05, 1.1 - k * 0.17)), red if k % 2 == 0 else white, Vector3(0, 0.4 + k * 0.6, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.7, 0.3, 0.7)), white, Vector3(0, 2.2, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.03, 0.22, 2.4, 4), red, Vector3(0, 4.1, 0), Vector3(0, 45, 0), Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.36, 0.18, 0.36)), white, Vector3(0, 3.8, 0), Vector3.ZERO, Vector3.ONE, false)
			_beacon = MK.add(lm, MK.sphere_mesh(0.07, 1), MK.mat(Color("#FFE7A0"), "glow", 3.0), Vector3(0, 5.4, 0), Vector3.ZERO, Vector3.ONE, false)
		"iron_tower":
			for i in 4:
				var a := deg_to_rad(45 + i * 90)
				MK.add(lm, MK.cyl_mesh(0.05, 0.12, 2.4, 6), MK.mat(Color("#8A6E5A"), "soft"), Vector3(cos(a) * 0.62, 1.1, sin(a) * 0.62), Vector3(-sin(a) * 15.0, 0, cos(a) * 15.0) , Vector3.ONE, false)
			MK.add(lm, _box(Vector3(1.05, 0.1, 1.05)), MK.mat(Color("#8A6E5A"), "soft"), Vector3(0, 1.0, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.6, 0.08, 0.6)), MK.mat(Color("#8A6E5A"), "soft"), Vector3(0, 2.25, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.03, 0.2, 2.2, 4), MK.mat(Color("#8A6E5A"), "soft"), Vector3(0, 3.35, 0), Vector3(0, 45, 0), Vector3.ONE, false)
			_beacon = MK.add(lm, MK.sphere_mesh(0.07, 1), MK.mat(Color("#FFE7A0"), "glow", 3.0), Vector3(0, 4.5, 0), Vector3.ZERO, Vector3.ONE, false)
		"skyline":
			MK.add(lm, _box(Vector3(1.2, 3.2, 1.2)), MK.mat(Color("#B8A894"), "soft"), Vector3(0, 1.6, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.85, 1.4, 0.85)), MK.mat(Color("#C9B9A4"), "soft"), Vector3(0, 3.9, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.5, 0.8, 0.5)), MK.mat(Color("#D8C8B4"), "soft"), Vector3(0, 5.0, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.02, 0.08, 1.4, 8), white, Vector3(0, 6.1, 0), Vector3.ZERO, Vector3.ONE, false)
			_beacon = MK.add(lm, MK.sphere_mesh(0.07, 1), MK.mat(Color("#FF3B4E"), "glow", 3.0), Vector3(0, 6.85, 0), Vector3.ZERO, Vector3.ONE, false)
		"sails":
			for i in 4:
				var sh := MK.add(lm, MK.sphere_mesh(0.8 - i * 0.12, 1), white, Vector3(i * 0.55, 0.1, 0), Vector3(0, 0, 25), Vector3(0.6, 1.4, 0.5), false)
				sh.rotation_degrees.y = 20
			MK.add(lm, _box(Vector3(2.8, 0.3, 1.2)), MK.mat(Color("#C9A98A"), "soft"), Vector3(0.8, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
		"palm":
			MK.add(lm, MK.rounded_box(Vector3(1.6, 2.6, 1.0), 0.2), MK.mat(Color("#FFC4D6"), "soft"), Vector3(0, 1.3, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(1.7, 0.12, 1.1)), MK.mat(Color("#4FE8FF"), "glow", 1.6), Vector3(0, 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.3, 3.4, 0.3)), MK.mat(Color("#A8E6E0"), "soft"), Vector3(0, 1.7, 0), Vector3.ZERO, Vector3.ONE, false)
		"clock":
			MK.add(lm, _box(Vector3(0.9, 3.6, 0.9)), MK.mat(Color("#C9B07A"), "soft"), Vector3(0, 1.8, 0), Vector3.ZERO, Vector3.ONE, false)
			for f in [Vector3(0.46, 0, 0), Vector3(0, 0, 0.46)]:
				var fv: Vector3 = f
				MK.add(lm, MK.cyl_mesh(0.3, 0.3, 0.03, 20), MK.mat(Color("#FFF6D8"), "glow", 0.9), fv + Vector3(0, 3.2, 0), Vector3(90, 0, 0) if fv.z > 0 else Vector3(0, 0, 90), Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.02, 0.66, 1.2, 4), MK.mat(Color("#4E4A58"), "soft"), Vector3(0, 4.2, 0), Vector3(0, 45, 0), Vector3.ONE, false)
			# grande roue d'observation au bord du fleuve
			var wheel_n := Node3D.new()
			wheel_n.position = Vector3(2.4, 2.0, 0.6)
			wheel_n.rotation_degrees.y = 45
			lm.add_child(wheel_n)
			MK.add(wheel_n, MK.torus_mesh(1.45, 1.52, 40, 4), MK.mat(Color("#F2EEE6"), "metal"), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
			for k in 8:
				var ang := k * PI / 8.0
				MK.add(wheel_n, MK.cyl_mesh(0.012, 0.012, 2.95, 4), MK.mat(Color("#DCD6CC"), "metal"), Vector3.ZERO, Vector3(0, 0, rad_to_deg(ang)), Vector3.ONE, false)
			for k in 16:
				var ang2 := k * TAU / 16.0
				MK.add(wheel_n, MK.sphere_mesh(0.08, 1), MK.mat(Color("#BFE3F2"), "gloss"), Vector3(cos(ang2) * 1.5, sin(ang2) * 1.5, 0), Vector3.ZERO, Vector3(1, 0.8, 1), false)
			for sx in [-1, 1]:
				MK.add(lm, MK.cyl_mesh(0.03, 0.05, 2.1, 6), MK.mat(Color("#DCD6CC"), "metal"), Vector3(2.4 + sx * 0.35, 1.0, 0.6 - sx * 0.35), Vector3(sx * 12.0, 45, 0), Vector3.ONE, false)
		"spire":
			for i in 6:
				MK.add(lm, MK.cyl_mesh(0.5 - i * 0.075, 0.58 - i * 0.075, 1.3, 12), MK.mat(Color("#C8D6E8").lightened(i * 0.04), "gloss"), Vector3(0, 0.65 + i * 1.3, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.01, 0.1, 1.8, 8), white, Vector3(0, 8.5, 0), Vector3.ZERO, Vector3.ONE, false)
			_beacon = MK.add(lm, MK.sphere_mesh(0.07, 1), MK.mat(Color("#FF3B4E"), "glow", 3.0), Vector3(0, 9.45, 0), Vector3.ZERO, Vector3.ONE, false)
		"pagoda":
			for i in 5:
				var s := 1.5 - i * 0.22
				MK.add(lm, _box(Vector3(s * 0.7, 0.55, s * 0.7)), MK.mat(Color("#E8434F"), "soft"), Vector3(0, 0.28 + i * 0.75, 0), Vector3.ZERO, Vector3.ONE, false)
				MK.add(lm, MK.cyl_mesh(0.05, s * 0.75, 0.22, 4), MK.mat(Color("#3B3848"), "soft"), Vector3(0, 0.66 + i * 0.75, 0), Vector3(0, 45, 0), Vector3.ONE, false)
			MK.add(lm, MK.cyl_mesh(0.01, 0.04, 0.8, 6), gold, Vector3(0, 4.3, 0), Vector3.ZERO, Vector3.ONE, false)
		_:
			# collines + observatoire
			for i in 3:
				MK.add(lm, MK.sphere_mesh(2.4 - i * 0.5, 1), MK.mat(Color("#B9A07A").darkened(i * 0.08), "soft"), Vector3(i * 1.8 - 1.8, -0.6, -i * 0.6), Vector3.ZERO, Vector3(1.2, 0.6, 1.0), false)
			MK.add(lm, MK.sphere_mesh(0.35, 1), white, Vector3(0, 0.95, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.9, 0.35, 0.4)), white, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, false)
			# grandes lettres blanches sur la colline
			var sign_l := Label3D.new()
			sign_l.text = "LOS ANGELES"
			sign_l.font_size = 96
			sign_l.pixel_size = 0.006
			sign_l.modulate = Color("#F7F4EE")
			sign_l.outline_size = 0
			sign_l.shaded = true
			sign_l.position = Vector3(-1.2, 0.55, 0.9)
			sign_l.rotation_degrees = Vector3(-12, 45, 0)
			lm.add_child(sign_l)
	_hot(lm, "landmark", Vector3(2.2, 5.0, 2.2), Vector3(0, 2.4, 0))


# =================================================================== ciel
func _clouds_birds() -> void:
	var puff := MK.sphere_mesh(0.6, 1)
	var cm := MK.mat(Color("#FFFFFF"), "soft")
	for i in 5:
		var c := Node3D.new()
		sky.add_child(c)
		for j in 4:
			MK.add(c, puff, cm, Vector3(j * 0.55 - 0.8, _rng.randf() * 0.2, _rng.randf_range(-0.2, 0.2)), Vector3.ZERO, Vector3(1.0, 0.55, 0.8) * _rng.randf_range(0.8, 1.25), false)
		c.position = Vector3(_rng.randf_range(-R, R), 6.5 + _rng.randf() * 3.0, -(h0 + 5.0 + _rng.randf() * 6.0))
		_hot(c, "cloud", Vector3(2.6, 0.9, 1.2), Vector3.ZERO)
		_clouds.append([c, 0.25 + _rng.randf() * 0.25])
	var wing := _box(Vector3(0.22, 0.015, 0.07))
	var bm := MK.mat(Color("#2B2440"), "soft")
	for i in 4:
		var b := Node3D.new()
		sky.add_child(b)
		var w1 := MK.add(b, wing, bm, Vector3(-0.1, 0, 0), Vector3.ZERO, Vector3.ONE, false)
		var w2 := MK.add(b, wing, bm, Vector3(0.1, 0, 0), Vector3.ZERO, Vector3.ONE, false)
		_birds.append([b, _rng.randf() * TAU, 3.0 + i * 0.7, 3.4 + _rng.randf() * 1.6, [w1, w2]])
	# avion
	_plane = Node3D.new()
	sky.add_child(_plane)
	var pw := MK.mat(Color("#F4F1FA"), "soft")
	MK.add(_plane, MK.capsule_mesh(0.09, 0.9), pw, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, false)
	MK.add(_plane, _box(Vector3(0.22, 0.02, 1.0)), pw, Vector3(0.02, 0, 0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(_plane, _box(Vector3(0.14, 0.22, 0.02)), pw, Vector3(-0.38, 0.12, 0), Vector3.ZERO, Vector3.ONE, false)
	_plane_light = MK.mat(Color("#FF3B4E"), "glow", 3.0)
	MK.add(_plane, MK.sphere_mesh(0.04, 1), _plane_light, Vector3(0, -0.06, 0.5), Vector3.ZERO, Vector3.ONE, false)
	_plane.position = Vector3(-R - 4.0, 10.5, -(h0 + 9.0))


func _lamps_row() -> void:
	var pole := MK.cyl_mesh(0.025, 0.03, 0.8, 6)
	var bulb := MK.sphere_mesh(0.07, 1)
	var a := h0 - 0.18
	for i in 8:
		var lp: Array = loop_pos((i + 0.25) / 8.0 * a * 8.0, a)
		var p: Vector3 = lp[0]
		MK.add(self, pole, MK.mat(Color("#3B3848"), "soft"), p + Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, false)
		var m := MK.mat(Color("#FFE7A0"), "glow", 2.0)
		var b := MK.add(self, bulb, m, p + Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE, false)
		_lamps.append(m)
		_hot(b, "lamp", Vector3(0.3, 0.9, 0.3), Vector3(0, -0.4, 0))


func _weather() -> void:
	var wx := str(th.get("wx", ""))
	if wx == "":
		return
	_wx = CPUParticles3D.new()
	add_child(_wx)
	_wx.position = Vector3(0, 9.0, 0)
	_wx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wx.emission_box_extents = Vector3(R * 0.8, 0.2, R * 0.8)
	_wx.local_coords = false
	var m: StandardMaterial3D
	if wx == "rain":
		_wx.amount = 260
		_wx.lifetime = 1.1
		_wx.direction = Vector3(0.1, -1, 0)
		_wx.spread = 3.0
		_wx.initial_velocity_min = 8.0
		_wx.initial_velocity_max = 10.0
		_wx.gravity = Vector3(0, -6, 0)
		var q := BoxMesh.new()
		q.size = Vector3(0.015, 0.32, 0.015)
		_wx.mesh = q
		m = MK.mat(Color(0.75, 0.85, 1.0, 0.55), "alpha")
	else:
		_wx.amount = 220
		_wx.lifetime = 6.0
		_wx.direction = Vector3(0.2, -1, 0)
		_wx.spread = 25.0
		_wx.initial_velocity_min = 0.8
		_wx.initial_velocity_max = 1.4
		_wx.gravity = Vector3(0, -0.4, 0)
		var s := SphereMesh.new()
		s.radius = 0.035
		s.height = 0.07
		s.radial_segments = 6
		s.rings = 3
		_wx.mesh = s
		m = MK.mat(Color("#FFFFFF"), "soft")
	_wx.mesh.surface_set_material(0, m)
	_wx.preprocess = _wx.lifetime


# =================================================================== phases
func set_phase(p: String) -> void:
	phase = p
	_lit_target = {"day": 0.04, "sunset": 0.38}.get(p, 0.78)
	_day = {"day": 1.0, "sunset": 0.45}.get(p, 0.0)
	if _bmat:
		_bmat.set_shader_parameter("day", _day)
	if _water_mat:
		_water_mat.set_shader_parameter("day", maxf(0.35, _day))
	for m in _lamps:
		(m as StandardMaterial3D).emission_energy_multiplier = 0.15 if p == "day" else 2.4
	for c in _clouds:
		for mi in (c[0] as Node3D).get_children():
			if mi is MeshInstance3D:
				(mi as MeshInstance3D).material_override = MK.mat({"day": Color("#FFFFFF"), "sunset": Color("#FFC7B0")}.get(p, Color("#55507A")), "soft")
				break


func _process(delta: float) -> void:
	_t += delta
	# décor ancré dans le monde : seule la « coupe » (cutaway) suit l'orientation de la caméra
	if rig:
		var yaw := deg_to_rad(rig.yaw_deg)
		_cam_dir = Vector2(sin(yaw), cos(yaw))
		sky.rotation.y = yaw - PI / 4.0   # ciel à l'infini : nuages et avion restent à l'horizon
		if _bmat:
			_bmat.set_shader_parameter("cam_dir", _cam_dir)
		if _rmat:
			_rmat.set_shader_parameter("cam_dir", _cam_dir)
		for m in _mounts:
			m.visible = cut_factor(Vector3(m.position.x, 0, m.position.z)) < 0.4
		if _landmark_n:
			var f := cut_factor(Vector3(_landmark_n.position.x, 0, _landmark_n.position.z))
			# le monument s'efface (au lieu de s'aplatir en disque flottant) quand il masque la maison
			_landmark_n.scale.y = lerpf(1.0, 0.55, f)
			_landmark_n.visible = f < 0.45
	# fenêtres qui s'allument progressivement
	_lit = move_toward(_lit, _lit_target, delta * 0.08)
	if _bmat:
		_bmat.set_shader_parameter("lit", _lit)
	for c in _cars:
		c[1] += c[2] * delta
		var lp: Array = loop_pos(c[1], c[3])
		var n: Node3D = c[0]
		n.position = Vector3(lp[0].x, n.position.y, lp[0].z)
		n.rotation.y = lp[1] + (0.0 if c[2] > 0 else PI)
	for pd in _peds:
		pd[1] += pd[2] * delta
		var lp: Array = loop_pos(pd[1], pd[3])
		var n: Node3D = pd[0]
		n.position = Vector3(lp[0].x, -0.43 + absf(sin(_t * 7.0 + pd[4])) * 0.02, lp[0].z)
		var sw := sin(_t * 7.0 + pd[4]) * 0.5
		(pd[5][0] as Node3D).rotation.x = sw
		(pd[5][1] as Node3D).rotation.x = -sw
		n.rotation.y = lp[1] + (PI / 2.0 if pd[2] > 0 else -PI / 2.0)
	for b in _boats:
		var n: Node3D = b[0]
		var x: float = fposmod(b[1] + b[2] * _t + R, R * 2.0) - R
		n.position = Vector3(x, -0.48 + sin(_t * 1.6 + b[3]) * 0.03, b[3])
		n.rotation.y = 0.0 if b[2] > 0 else PI
		n.rotation.z = sin(_t * 1.3 + b[3]) * 0.04
	for s in _sway:
		(s[0] as Node3D).rotation.z = sin(_t * 1.2 + s[1]) * s[2]
	for c in _clouds:
		var n: Node3D = c[0]
		n.position.x += c[1] * delta
		if n.position.x > R + 3.0:
			n.position.x = -R - 3.0
	for bd in _birds:
		var a: float = bd[1] + _t * 0.45 * (1.0 if int(bd[2] * 10) % 2 == 0 else -1.0)
		var n: Node3D = bd[0]
		n.position = Vector3(cos(a) * bd[2] - 2.0, bd[3] + sin(_t * 0.9 + bd[1]) * 0.3, sin(a) * bd[2] - h0 - 2.0)
		n.rotation.y = -a
		var flap := sin(_t * 11.0 + bd[1]) * 30.0
		var ws: Array = bd[4]
		(ws[0] as Node3D).rotation_degrees.z = flap
		(ws[1] as Node3D).rotation_degrees.z = -flap
	if _plane:
		_plane.position.x += 1.4 * delta
		if _plane.position.x > R + 6.0:
			_plane.position.x = -R - 6.0
		_plane_light.emission_energy_multiplier = 3.5 if fmod(_t, 1.2) < 0.15 else 0.3
	for nn in _neons:
		var sn: Node3D = nn[3]
		sn.visible = cut_factor(sn.position) < 0.3
		var m: StandardMaterial3D = nn[0]
		var on := sin(_t * nn[2]) > -0.6 or fmod(_t, 4.0) > 3.6
		m.emission_energy_multiplier = (nn[1] if on else 0.25) * (0.5 if phase == "day" else 1.0)
	if _beacon:
		if _beacon.get_node_or_null("Beam"):
			_beacon.rotation.y = _t * 1.2
			(_beacon.get_node("Beam") as Node3D).visible = phase != "day"
		else:
			_beacon.visible = fmod(_t, 1.6) < 0.8


## Même règle que le shader : 1 = objet entre la caméra et le studio (à abaisser).
func cut_factor(c: Vector3) -> float:
	var front := c.x * _cam_dir.x + c.z * _cam_dir.y
	var lat := absf(c.x * _cam_dir.y - c.z * _cam_dir.x)
	return smoothstep(-h0 * 0.9, -h0 * 0.35, front) * (1.0 - smoothstep(h0 * 1.15, h0 * 1.15 + 2.5, lat))


# =================================================================== interactions
func _hot(parent: Node3D, kind: String, size: Vector3, pos: Vector3) -> void:
	MK.hotspot(parent, "env:%d" % _react.size(), size, pos)
	_react.append([kind, parent])


## Petite animation + son quand on touche un élément du décor.
func react(idx: int) -> void:
	if idx < 0 or idx >= _react.size():
		return
	var kind: String = _react[idx][0]
	var n: Node3D = _react[idx][1]
	if not is_instance_valid(n):
		return
	var tw := create_tween()
	match kind:
		"car", "ped", "boat":
			var y := n.position.y
			tw.tween_property(n, "position:y", y + (0.35 if kind == "ped" else 0.22), 0.14).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", y, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
			Sfx.play({"car": "pop", "ped": "yip", "boat": "whoosh"}[kind])
		"tree":
			for k in 3:
				tw.tween_property(n, "rotation:x", 0.18, 0.07)
				tw.tween_property(n, "rotation:x", -0.18, 0.07)
			tw.tween_property(n, "rotation:x", 0.0, 0.07)
			Sfx.play("whoosh")
		"lamp":
			var m: StandardMaterial3D = (n as MeshInstance3D).material_override
			var e := m.emission_energy_multiplier
			m.emission_energy_multiplier = 6.0
			tw.tween_property(m, "emission_energy_multiplier", e, 0.6)
			Sfx.play("switch")
		"neon":
			n.scale = Vector3.ONE * 1.4
			tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC)
			Sfx.play("switch")
		_:
			var s := n.scale
			tw.tween_property(n, "scale", s * 1.15, 0.15).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "scale", s, 0.4).set_trans(Tween.TRANS_ELASTIC)
			Sfx.play("chime" if kind == "landmark" else "sparkle")


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b
