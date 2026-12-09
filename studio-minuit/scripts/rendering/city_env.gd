class_name CityEnv
extends Node3D
## V3.3 — Environnement urbain vivant autour du logement (île-diorama) :
## route + voitures/taxis, piétons, immeubles aux fenêtres qui s'allument,
## eau + bateaux, arbres/palmiers qui ondulent, nuages, oiseaux, avion,
## monument de la ville, néons, lampadaires, pluie/neige, parallaxe.
## Tout est léger : formes partagées, MultiMesh pour les immeubles.

const T := {
	"nova_bay": {"g": "#86B86A", "pal": ["#F2A48C", "#8FD1C4", "#86B6E8", "#F7D774", "#F4E3D3"], "town": true, "h": 1.4, "water": true, "lm": "lighthouse", "sty": [0, 0, 3], "cafes": true},
	"chambly": {"g": "#74AD5A", "pal": ["#D98B62", "#EBD3A8", "#B0603F", "#F3E2C2"], "town": true, "h": 1.2, "water": true, "lm": "fort", "trees": 1.6, "autumn": true, "sty": [0, 0, 2], "cafes": true},
	"montreal": {"g": "#E9EEF6", "mountains": "#D8E2EE", "pal": ["#A0614A", "#C7B9A8", "#7D8AA6", "#D9CFC0"], "h": 4.5, "water": true, "lm": "dome", "wx": "snow", "roof": "#F4F6FA", "bus": "#2F6FB5", "deck": 1, "sty": [0, 2, 1, 0], "metro": "#2F6FB5"},
	"toronto": {"g": "#7AA86A", "pal": ["#5F86C2", "#93B4DE", "#4C668F", "#C2D5EE"], "h": 6.0, "water": true, "lm": "tower", "bus": "#D8282E", "deck": 1, "tram": true, "sty": [1, 3, 1, 0], "metro": "#D8282E"},
	"paris": {"g": "#9DB07A", "cafes": true, "pal": ["#E6D3AE", "#DCC59C", "#CDB48A", "#EFE1C4"], "h": 2.2, "water": true, "lm": "iron_tower", "roof": "#6E7A8C", "sty": [2], "metro": "#2E7D4F"},
	"seoul": {"g": "#6E9A70", "mountains": "#5E8A6E", "pal": ["#5C6F9A", "#8FA3B8", "#55606E", "#7FC4C0", "#E6DED2"], "h": 6.5, "water": true, "lm": "namsan", "neon": 8, "bus": "#3BA55C", "deck": 1, "blossom": true, "sty": [3, 1, 0, 3], "metro": "#3BA55C"},
	"new_york": {"g": "#8A9A7A", "taxis": 2, "pal": ["#B07A5E", "#7A7068", "#C9A784", "#5E6A80"], "h": 9.0, "water": true, "lm": "skyline", "neon": 6, "sty": [0, 2, 1, 0, 3], "metro": "#3E8E4A", "tanks": true},
	"sydney": {"g": "#8CC06A", "pal": ["#F0E2CC", "#A8CBE6", "#E7B99A", "#8FBCD9"], "h": 5.0, "water": true, "lm": "sails", "palm": true, "sty": [1, 3, 0], "pave": false, "cafes": true},
	"miami": {"g": "#E8D7A8", "pal": ["#FF9DBA", "#7EDDD3", "#FFD27A", "#F7E8D0"], "h": 4.0, "water": true, "lm": "palm", "palm": true, "neon": 5, "sty": [3, 0, 3], "pave": false, "cafes": true},
	"london": {"g": "#7C9A6A", "pal": ["#A5634A", "#C9B79A", "#8C5440", "#D9CDB8"], "h": 3.2, "water": true, "lm": "clock", "wx": "rain", "roof": "#4E4A58", "bus": "#D8282E", "deck": 2, "sty": [2, 0, 2], "metro": "#C8282E"},
	"dubai": {"g": "#E3C48F", "pal": ["#E9DCC4", "#B8CCE0", "#D9C29A", "#94AFC8"], "h": 8.0, "water": true, "lm": "spire", "palm": true, "sty": [1, 1, 3], "pave": false},
	"tokyo": {"g": "#7FA070", "pal": ["#E9E1D6", "#9FA9B8", "#7E8796", "#F2C9C2"], "h": 7.0, "water": true, "lm": "tokyo_tower", "neon": 9, "blossom": true, "sty": [3, 1, 0], "metro": "#E8562E", "cafes": true},
	"los_angeles": {"g": "#C9B88A", "mountains": "#B89A6E", "pal": ["#F2D7B0", "#FFB89A", "#BFE2EA", "#F6E6C8"], "h": 2.6, "water": false, "lm": "hills", "palm": true, "sty": [0, 3], "pave": false},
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
var _wx_bands: Array = []   # [particles, centre] : pluie/neige autour du logement, jamais dedans
var _tl: Array = []         # matériaux rouge / orange / vert des feux tricolores
var _tl_state := 0          # 0 vert, 1 orange, 2 rouge
var _ads: Array = []        # panneaux lumineux (abribus, métro)
var _puddle: StandardMaterial3D
var _water_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func build(city_id: String, room_w: float, room_d: float) -> void:
	for ch in get_children():
		ch.free()
	_cars.clear(); _peds.clear(); _boats.clear(); _sway.clear(); _clouds.clear()
	_birds.clear(); _neons.clear(); _lamps.clear(); _react.clear(); _bpos.clear(); _mounts.clear()
	_rmat = null
	_plane = null; _beacon = null; _wx = null; _puddle = null
	_wx_bands.clear(); _tl.clear(); _ads.clear()
	city = city_id if T.has(city_id) else "nova_bay"
	th = T[city]
	_rng.seed = hash(city)
	h0 = maxf(room_w, room_d) / 2.0 + 0.9
	R = h0 * 1.6 + 9.0
	far = MK.node(self, "Far")
	sky = MK.node(self, "Sky")
	_ground()
	_road()
	_street()
	_buildings()
	_trees()
	if th.get("water", false):
		_water()
	_landmark()
	if th.has("mountains"):
		_mountains()
	if th.get("cafes", false):
		_cafes()
	if city == "montreal":
		_snow_banks()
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
	# grandes villes : chaussée entre les îlots (les îlots sont posés dans _buildings)
	var top := gc
	if not th.get("town", false) and th.get("pave", true) and city != "montreal":
		top = Color("#77727C")
	MK.add(self, MK.cyl_mesh(R, R, 0.04, 48), MK.mat(top, "soft"), Vector3(0, -0.52, 0), Vector3.ZERO, Vector3.ONE, false)
	# esplanade (trottoir) autour du diorama
	MK.add(self, MK.rounded_box(Vector3(h0 * 2.0, 0.08, h0 * 2.0), 0.08), MK.mat(Color("#D8D2E2"), "soft"), Vector3(0, -0.49, 0), Vector3.ZERO, Vector3.ONE, false)


func _road() -> void:
	var a := h0 + 0.75  # axe de la route
	var wxk := str(th.get("wx", ""))
	# Londres : chaussée mouillée, sombre et brillante ; Montréal : asphalte grisé par le sel
	var road := MK.mat(Color("#2B2933"), "gloss") if wxk == "rain" else MK.mat(Color("#55525E") if wxk == "snow" else Color("#3B3848"), "soft")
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
			if absf(o) < 0.9:
				continue   # passage piéton
			var lp := Vector3(o, -0.445, sgn * a) if horiz else Vector3(sgn * a, -0.445, o)
			MK.add(self, _box(Vector3(0.36, 0.01, 0.06) if horiz else Vector3(0.06, 0.01, 0.36)), line, lp, Vector3.ZERO, Vector3.ONE, false)
	# trottoir extérieur
	var ow := h0 + 1.5
	for k in 4:
		var horiz := k % 2 == 0
		var sgn := -1.0 if k < 2 else 1.0
		var sz := Vector3((ow + 0.8) * 2.0, 0.08, 0.8) if horiz else Vector3(0.8, 0.08, (ow + 0.8) * 2.0)
		var pos := Vector3(0, -0.47, sgn * (ow + 0.4)) if horiz else Vector3(sgn * (ow + 0.4), -0.47, 0)
		MK.add(self, _box(sz), MK.mat(Color("#A49E98") if wxk == "rain" else Color("#CFC8BE"), "soft"), pos, Vector3.ZERO, Vector3.ONE, false)
		# bordure de trottoir
		var cz := Vector3((ow + 0.8) * 2.0, 0.1, 0.05) if horiz else Vector3(0.05, 0.1, (ow + 0.8) * 2.0)
		var cp := Vector3(0, -0.47, sgn * (ow + 0.02)) if horiz else Vector3(sgn * (ow + 0.02), -0.47, 0)
		MK.add(self, _box(cz), MK.mat(Color("#E4DFD6"), "soft"), cp, Vector3.ZERO, Vector3.ONE, false)
	# voitures & taxis (2 voies, sens opposés)
	var wheel := MK.cyl_mesh(0.065, 0.065, 0.05, 12)
	var hub := MK.cyl_mesh(0.035, 0.035, 0.054, 10)
	var dark := MK.mat(Color("#1E1B28"), "soft")
	var glass := MK.mat(Color("#9FC4E8"), "gloss")
	var tint := MK.mat(Color("#33405A"), "gloss")
	var chrome := MK.mat(Color("#C9C6D0"), "metal")
	var head_m := MK.mat(Color("#FFF6D8"), "glow", 1.6)
	var tail_m := MK.mat(Color("#FF4A4A"), "glow", 1.4)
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
		# caisse, habitacle vitré teinté, toit peint, roues à jantes, phares et feux arrière
		var shape := 0 if taxi else i % 3        # 0 berline, 1 citadine, 2 SUV
		var cl: float = [0.6, 0.5, 0.62][shape]
		var ch: float = [0.12, 0.13, 0.17][shape]
		var paint := MK.mat(col, "gloss")
		var base_y := 0.055
		MK.add(car, MK.rounded_box(Vector3(cl, ch, 0.29), 0.05), paint, Vector3(0, base_y + ch / 2.0, 0), Vector3.ZERO, Vector3.ONE, false)
		var cab_l := cl * (0.62 if shape == 1 else 0.5)
		var cab_x := -cl * (0.02 if shape == 1 else 0.06)
		MK.add(car, MK.rounded_box(Vector3(cab_l, 0.12, 0.255), 0.05), tint, Vector3(cab_x, base_y + ch + 0.045, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(car, MK.rounded_box(Vector3(cab_l * 0.84, 0.03, 0.245), 0.012), paint, Vector3(cab_x, base_y + ch + 0.11, 0), Vector3.ZERO, Vector3.ONE, false)
		for wx in [-cl * 0.31, cl * 0.31]:
			for wz in [-0.135, 0.135]:
				MK.add(car, wheel, dark, Vector3(wx, 0.065, wz), Vector3(90, 0, 0), Vector3.ONE, false)
				MK.add(car, hub, chrome, Vector3(wx, 0.065, wz), Vector3(90, 0, 0), Vector3.ONE, false)
		for lz in [-0.09, 0.09]:
			MK.add(car, _box(Vector3(0.02, 0.035, 0.06)), head_m, Vector3(cl / 2.0, base_y + ch * 0.6, lz), Vector3.ZERO, Vector3.ONE, false)
			MK.add(car, _box(Vector3(0.02, 0.03, 0.06)), tail_m, Vector3(-cl / 2.0, base_y + ch * 0.6, lz), Vector3.ZERO, Vector3.ONE, false)
		MK.add(car, _box(Vector3(0.025, 0.03, 0.24)), chrome, Vector3(cl / 2.0 + 0.005, base_y + 0.03, 0), Vector3.ZERO, Vector3.ONE, false)
		if taxi:
			MK.add(car, _box(Vector3(0.12, 0.05, 0.08)), MK.mat(Color("#FFF3C2"), "glow", 1.2), Vector3(cab_x, base_y + ch + 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(car, _box(Vector3(cl * 0.7, 0.02, 0.292)), MK.mat(Color("#2B2440")), Vector3(0, base_y + ch * 0.55, 0), Vector3.ZERO, Vector3.ONE, false)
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


# =================================================================== mobilier urbain
## Passages piétons et feux tricolores au milieu de chaque côté, bancs, poubelles,
## bornes d'incendie, abribus et bouche de métro (nom générique), flaques sous la pluie.
func _street() -> void:
	var a := h0 + 0.75
	var walk := h0 + 1.5 + 0.4     # milieu du trottoir extérieur
	var white := MK.mat(Color("#F2EFE8"), "matte")
	var zebra := _box(Vector3(0.13, 0.008, 1.3))
	for c in [Color("#FF3B3B"), Color("#FFB020"), Color("#3BE07A")]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c.darkened(0.55)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.05
		_tl.append(m)
	var bin_m := MK.mat(Color("#3E5E4A"), "soft")
	var hyd_m := MK.mat(Color("#D8393B") if city != "london" else Color("#E8C23A"), "gloss")
	for k in 4:
		var horiz := k % 2 == 0
		var sgn := -1.0 if k < 2 else 1.0
		for j in 6:
			var o := -0.66 + j * 0.264
			var zp := Vector3(o, -0.446, sgn * a) if horiz else Vector3(sgn * a, -0.446, o)
			MK.add(self, zebra, white, zp, Vector3(0, 0 if horiz else 90, 0), Vector3.ONE, false)
		# feux : un de chaque côté du passage
		for e in [[h0 - 0.1, -0.95], [h0 + 1.6, 0.95]]:
			var d: float = e[0]
			var o2: float = e[1] * sgn
			_traffic_light(_side_pt(horiz, sgn, d, o2), 0.0 if horiz else 90.0)
		# bancs face à la rue, poubelle et borne d'incendie
		var face := (0.0 if sgn < 0 else 180.0) if horiz else (90.0 if sgn < 0 else -90.0)
		for o3 in [-0.55 * h0, 0.62 * h0]:
			if k == 3 and o3 > 0.0 and th.has("metro"):
				continue
			_bench(_side_pt(horiz, sgn, walk + 0.18, o3), face)
			var bn := Node3D.new()
			bn.position = _side_pt(horiz, sgn, walk + 0.2, o3 + 0.42)
			add_child(bn)
			MK.add(bn, MK.cyl_mesh(0.07, 0.06, 0.2, 10), bin_m, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(bn, MK.cyl_mesh(0.075, 0.075, 0.02, 10), MK.mat(Color("#2B2933")), Vector3(0, 0.21, 0), Vector3.ZERO, Vector3.ONE, false)
		var hy := Node3D.new()
		hy.position = _side_pt(horiz, sgn, h0 + 1.6, -0.3 * h0)
		add_child(hy)
		MK.add(hy, MK.cyl_mesh(0.035, 0.04, 0.16, 10), hyd_m, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(hy, MK.sphere_mesh(0.037, 1), hyd_m, Vector3(0, 0.165, 0), Vector3.ZERO, Vector3(1, 0.7, 1), false)
		MK.add(hy, MK.cyl_mesh(0.015, 0.015, 0.11, 6), hyd_m, Vector3(0, 0.11, 0), Vector3(90, 0, 0), Vector3.ONE, false)
	# abribus et métro sur le côté +x (face à la caméra par défaut)
	_bus_shelter(Vector3(h0 + 2.05, -0.43, -0.3 * h0))
	if th.has("metro"):
		_metro(Vector3(h0 + 2.06, -0.43, 0.42 * h0), Color(str(th.metro)))
	if str(th.get("wx", "")) == "rain":
		_puddles()


## Point d'un côté de la boucle : distance `d` du centre, abscisse `o` le long du côté.
func _side_pt(horiz: bool, sgn: float, d: float, o: float) -> Vector3:
	var y := -0.43 if d > h0 + 1.5 else -0.45
	return Vector3(o, y, sgn * d) if horiz else Vector3(sgn * d, y, o)


func _traffic_light(p: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot
	add_child(n)
	var pole := MK.mat(Color("#3A3F48"), "metal")
	MK.add(n, MK.cyl_mesh(0.018, 0.024, 0.86, 6), pole, Vector3(0, 0.43, 0), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(0.075, 0.25, 0.085), 0.02), MK.mat(Color("#24222A"), "soft"), Vector3(0, 0.95, 0), Vector3.ZERO, Vector3.ONE, false)
	for li in 3:
		for sx in [-1.0, 1.0]:
			MK.add(n, MK.sphere_mesh(0.025, 1), _tl[li], Vector3(sx * 0.04, 1.03 - li * 0.08, 0), Vector3.ZERO, Vector3(0.6, 1, 1), false)
	MK.add(n, _box(Vector3(0.05, 0.07, 0.04)), MK.mat(Color("#F2C230"), "soft"), Vector3(0, 0.38, 0.03), Vector3.ZERO, Vector3.ONE, false)


func _bench(p: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot
	add_child(n)
	var wood := MK.mat(Color("#B07A4E"), "soft")
	var iron := MK.mat(Color("#2F3A36"), "metal")
	for j in 3:
		MK.add(n, _box(Vector3(0.56, 0.018, 0.045)), wood, Vector3(0, 0.17, -0.05 + j * 0.052), Vector3.ZERO, Vector3.ONE, false)
	for j in 2:
		MK.add(n, _box(Vector3(0.56, 0.045, 0.018)), wood, Vector3(0, 0.24 + j * 0.065, -0.095), Vector3(-10, 0, 0), Vector3.ONE, false)
	for sx in [-0.23, 0.23]:
		MK.add(n, _box(Vector3(0.03, 0.17, 0.15)), iron, Vector3(sx, 0.085, -0.02), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, _box(Vector3(0.025, 0.2, 0.025)), iron, Vector3(sx, 0.27, -0.1), Vector3(-10, 0, 0), Vector3.ONE, false)
	_hot(n, "bench", Vector3(0.6, 0.4, 0.3), Vector3(0, 0.2, 0))


func _bus_shelter(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = -90.0      # ouvert vers la rue (-x)
	add_child(n)
	var frame := MK.mat(Color("#3A3F48"), "metal")
	var tone := Color(str(th.get("bus", "#2F6FB5")))
	MK.add(n, _box(Vector3(0.92, 0.5, 0.02)), MK.mat(Color("#BFD8EA"), "glass"), Vector3(0, 0.36, -0.15), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.rounded_box(Vector3(1.04, 0.045, 0.36), 0.015), MK.mat(tone, "gloss"), Vector3(0, 0.7, -0.02), Vector3.ZERO, Vector3.ONE, false)
	for sx in [-0.46, 0.46]:
		MK.add(n, _box(Vector3(0.03, 0.68, 0.03)), frame, Vector3(sx, 0.34, -0.15), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, _box(Vector3(0.6, 0.03, 0.1)), MK.mat(Color("#B07A4E"), "soft"), Vector3(-0.05, 0.19, -0.09), Vector3.ZERO, Vector3.ONE, false)
	for sx in [-0.25, 0.15]:
		MK.add(n, _box(Vector3(0.03, 0.19, 0.03)), frame, Vector3(sx, 0.095, -0.09), Vector3.ZERO, Vector3.ONE, false)
	# panneau publicitaire lumineux (visuel générique)
	var ad := StandardMaterial3D.new()
	ad.albedo_color = Color("#F6E7C9")
	ad.emission_enabled = true
	ad.emission = Color("#FFE2B0")
	_ads.append(ad)
	MK.add(n, _box(Vector3(0.03, 0.42, 0.26)), ad, Vector3(0.48, 0.34, -0.02), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, _box(Vector3(0.035, 0.16, 0.2)), MK.mat(tone.lightened(0.2), "soft"), Vector3(0.482, 0.4, -0.02), Vector3.ZERO, Vector3.ONE, false)
	# poteau d'arrêt au bord du trottoir
	MK.add(n, MK.cyl_mesh(0.014, 0.014, 0.9, 6), frame, Vector3(-0.62, 0.45, 0.3), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, MK.cyl_mesh(0.085, 0.085, 0.02, 16), MK.mat(tone, "gloss"), Vector3(-0.62, 0.86, 0.3), Vector3(90, 0, 0), Vector3.ONE, false)
	var lbl := Label3D.new()
	lbl.text = "BUS"
	lbl.font_size = 40
	lbl.pixel_size = 0.0028
	lbl.outline_size = 0
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(-0.62, 0.86, 0.312)
	n.add_child(lbl)
	_hot(n, "stop", Vector3(1.1, 0.8, 0.5), Vector3(0, 0.4, 0))


func _metro(p: Vector3, col: Color) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var wall := MK.mat(Color("#8E8A86"), "soft")
	var stp := MK.mat(Color("#B9B4AE"), "soft")
	var rail := MK.mat(col.darkened(0.15), "metal")
	# trémie : fond sombre, marches qui « descendent », murets et garde-corps
	MK.add(n, _box(Vector3(0.38, 0.012, 0.66)), MK.mat(Color("#1C1A20")), Vector3(0, 0.006, 0), Vector3.ZERO, Vector3.ONE, false)
	for j in 6:
		MK.add(n, _box(Vector3(0.34, 0.01, 0.07)), stp, Vector3(0, 0.013, 0.28 - j * 0.1), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, _box(Vector3(0.34, 0.03, 0.18)), MK.mat(Color("#141218")), Vector3(0, 0.015, -0.24), Vector3.ZERO, Vector3.ONE, false)
	for sx in [-0.2, 0.2]:
		MK.add(n, _box(Vector3(0.035, 0.2, 0.68)), wall, Vector3(sx, 0.1, 0), Vector3.ZERO, Vector3.ONE, false)
		MK.add(n, MK.cyl_mesh(0.012, 0.012, 0.66, 6), rail, Vector3(sx, 0.32, 0), Vector3(90, 0, 0), Vector3.ONE, false)
		for z in [-0.3, 0.0, 0.3]:
			MK.add(n, MK.cyl_mesh(0.01, 0.01, 0.12, 6), rail, Vector3(sx, 0.26, z), Vector3.ZERO, Vector3.ONE, false)
	MK.add(n, _box(Vector3(0.44, 0.2, 0.035)), wall, Vector3(0, 0.1, -0.34), Vector3.ZERO, Vector3.ONE, false)
	# totem lumineux « M » (signalétique générique)
	MK.add(n, MK.cyl_mesh(0.016, 0.016, 0.95, 6), MK.mat(Color("#3A3F48"), "metal"), Vector3(0.26, 0.47, 0.36), Vector3.ZERO, Vector3.ONE, false)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = col
	sm.emission_enabled = true
	sm.emission = col
	_ads.append(sm)
	MK.add(n, MK.rounded_box(Vector3(0.2, 0.2, 0.04), 0.03), sm, Vector3(0.26, 0.98, 0.36), Vector3.ZERO, Vector3.ONE, false)
	for fz in [1.0, -1.0]:
		var lbl := Label3D.new()
		lbl.text = "M"
		lbl.font_size = 64
		lbl.pixel_size = 0.0035
		lbl.outline_size = 0
		lbl.modulate = Color.WHITE
		lbl.position = Vector3(0.26, 0.98, 0.36 + fz * 0.022)
		lbl.rotation_degrees.y = 0.0 if fz > 0 else 180.0
		n.add_child(lbl)
	_hot(n, "metro", Vector3(0.6, 1.0, 0.8), Vector3(0, 0.4, 0))


## Flaques brillantes sur la chaussée et les trottoirs mouillés (reflètent le ciel et les lumières).
func _puddles() -> void:
	_puddle = StandardMaterial3D.new()
	_puddle.albedo_color = Color("#56627A")
	_puddle.roughness = 0.04
	_puddle.metallic = 0.55
	_puddle.metallic_specular = 1.0
	_puddle.emission_enabled = true
	_puddle.emission = Color("#9FB6DA")
	var disc := MK.cyl_mesh(1.0, 1.0, 0.004, 18)
	for i in 22:
		var k := i % 4
		var horiz := k % 2 == 0
		var sgn := -1.0 if k < 2 else 1.0
		var on_walk := i % 3 == 0
		var d := _rng.randf_range(h0 + 1.6, h0 + 2.2) if on_walk else _rng.randf_range(h0 + 0.15, h0 + 1.35)
		var o := _rng.randf_range(-h0 - 1.0, h0 + 1.0)
		if absf(o) < 0.9:
			o += 1.4
		var pos := _side_pt(horiz, sgn, d, o) + Vector3(0, 0.003, 0)
		var sc := Vector3(_rng.randf_range(0.12, 0.3), 1.0, _rng.randf_range(0.08, 0.18))
		MK.add(self, disc, _puddle, pos, Vector3(0, _rng.randf() * 180.0, 0), sc, false)


## Montréal : congères le long des bordures (ouvertes aux passages piétons).
func _snow_banks() -> void:
	var snow := MK.mat(Color("#F4F7FC"), "soft")
	var bank := MK.rounded_box(Vector3(1.0, 0.09, 0.16), 0.045)
	var lim := h0 + 1.3
	for k in 4:
		var horiz := k % 2 == 0
		var sgn := -1.0 if k < 2 else 1.0
		var o := -lim
		while o < lim:
			if absf(o + 0.5) > 1.2:
				var sx := _rng.randf_range(0.7, 1.05)
				for d in [h0 - 0.06, h0 + 1.6]:
					var pos := _side_pt(horiz, sgn, d, o + 0.5) + Vector3(0, 0.02, 0)
					MK.add(self, bank, snow, pos, Vector3(0, 0 if horiz else 90, 0), Vector3(sx, _rng.randf_range(0.8, 1.3), 1.0), false)
			o += 1.15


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
			var near_lm := pv.distance_to(lmv) < (4.2 if city == "los_angeles" else 3.0) or (pv.distance_to(lmv * tseg) < 1.6 and tseg > 0.3)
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
	var plots: Array = []
	var gear: Array = []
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
		var pool: Array = th.get("sty", [0])
		var sty := int(pool[_rng.randi() % pool.size()])
		# les tours vitrées sont les plus hautes ; les petits immeubles restent classiques
		if sty == 1 and hh < 1.6:
			sty = int(pool[0]) if int(pool[0]) != 1 else 3
		mm.set_instance_custom_data(i, Color(_rng.randf(), 0, sty / 4.0, 0))
		plots.append([p, w, dd])
		if not town and not th.has("roof") and hh > 1.1:
			gear.append([p, w, dd, hh])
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
	_rmat = ShaderMaterial.new()
	_rmat.shader = _bmat.shader
	_rmat.set_shader_parameter("h0", h0)
	_rmat.set_shader_parameter("roof_mode", 1.0)
	_plots(plots, town)
	_roof_gear(gear)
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
		var rmi := MultiMeshInstance3D.new()
		rmi.multimesh = rm
		rmi.material_override = _rmat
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


## Îlots : trottoir clair autour de chaque immeuble, la chaussée apparaît entre les blocs.
func _plots(plots: Array, town: bool) -> void:
	if plots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _box(Vector3.ONE)
	mm.instance_count = plots.size()
	for i in plots.size():
		var pl: Array = plots[i]
		var p: Vector3 = pl[0]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(pl[1] + 0.32, 0.03, pl[2] + 0.32)), p + Vector3(0, -0.485, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var c := Color("#CBC4BA")
	if town:
		c = Color(str(th.g)).lightened(0.12)
	elif city == "montreal":
		c = Color("#F2F5FA")
	elif not th.get("pave", true):
		c = Color("#E6DCC8")
	mi.material_override = MK.mat(c, "soft")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.add_child(mi)


## Équipements de toit (climatiseurs, édicules ; châteaux d'eau à New York), abaissés avec l'immeuble.
func _roof_gear(gear: Array) -> void:
	if gear.is_empty():
		return
	var tanks := bool(th.get("tanks", false))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _box(Vector3.ONE)
	var tm := MultiMesh.new()
	tm.transform_format = MultiMesh.TRANSFORM_3D
	tm.use_colors = true
	tm.use_custom_data = true
	tm.mesh = MK.cyl_mesh(0.5, 0.5, 1.0, 10)
	var boxes: Array = []
	var cyls: Array = []
	for g in gear:
		var p: Vector3 = g[0]
		var w: float = g[1]
		var dd: float = g[2]
		var hh: float = g[3]
		var top := -0.5 + hh
		# édicule d'ascenseur + 1 à 2 climatiseurs
		boxes.append([Vector3(w * 0.3, 0.22, dd * 0.3), p + Vector3(-w * 0.18, top + 0.11, -dd * 0.15), Color("#BDB8C2"), hh])
		for j in 1 + _rng.randi() % 2:
			boxes.append([Vector3(0.22, 0.12, 0.16), p + Vector3(w * 0.22, top + 0.06, dd * (0.22 - j * 0.3)), Color("#9AA0A8"), hh])
		if tanks and _rng.randf() < 0.55:
			cyls.append([Vector3(0.24, 0.26, 0.24), p + Vector3(w * 0.15, top + 0.24, dd * 0.18), Color("#8A5A3C"), hh])
			cyls.append([Vector3(0.27, 0.1, 0.27), p + Vector3(w * 0.15, top + 0.42, dd * 0.18), Color("#5A3A28"), hh])
	for pair in [[mm, boxes], [tm, cyls]]:
		var m: MultiMesh = pair[0]
		var arr: Array = pair[1]
		if arr.is_empty():
			continue
		m.instance_count = arr.size()
		for i in arr.size():
			var e: Array = arr[i]
			m.set_instance_transform(i, Transform3D(Basis().scaled(e[0]), e[1]))
			m.set_instance_color(i, e[2])
			m.set_instance_custom_data(i, Color(0, e[3], 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = _rmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.add_child(mi)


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
	var wc: Array = {"london": ["#5B8496", "#3D6070"], "montreal": ["#6E9FBE", "#2F5E84"], "miami": ["#45C4D8", "#1E8FB8"], "dubai": ["#4DB8D0", "#1F7FAE"]}.get(city, ["#3FA6DD", "#1E6FB0"])
	_water_mat.set_shader_parameter("col", Color(str(wc[0])))
	_water_mat.set_shader_parameter("deep", Color(str(wc[1])))
	_water_mat.set_shader_parameter("shore_z", start)
	_water_mat.set_shader_parameter("island_r", R - 0.15)
	var w := MeshInstance3D.new()
	w.mesh = pm
	w.material_override = _water_mat
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.position = Vector3(0, -0.465, start + depth / 2.0)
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


## Terrasses de café aux coins du trottoir : tables, chaises, parasols aux couleurs de la ville.
func _cafes() -> void:
	var ow := h0 + 1.5 + 0.4
	var table := MK.cyl_mesh(0.14, 0.14, 0.02, 14)
	var leg := MK.cyl_mesh(0.015, 0.015, 0.3, 6)
	var seat := MK.rounded_box(Vector3(0.13, 0.025, 0.13), 0.01)
	var back := _box(Vector3(0.13, 0.12, 0.015))
	var pal: Array = th.pal
	var c1 := Color("#C83A4E") if city == "paris" else Color(str(pal[0])).darkened(0.25)
	var c2 := Color("#2E5E8C") if city == "paris" else Color(str(pal[1 % pal.size()])).darkened(0.3)
	var chair_m := MK.mat(Color("#C83A4E") if city == "paris" else Color("#3A3F48"), "soft")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if sx > 0 and sz > 0 and th.get("water", false):
				continue   # coin du quai
			var c := Node3D.new()
			c.position = Vector3(sx * ow, -0.43, sz * ow)
			c.rotation_degrees.y = 45.0 if sx == sz else -45.0
			add_child(c)
			for k in 2:
				var o := Vector3((k - 0.5) * 0.52, 0, 0)
				MK.add(c, table, MK.mat(Color("#F4F1FA"), "gloss"), o + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, false)
				MK.add(c, leg, MK.mat(Color("#2B2440")), o + Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)
				for cz in [-0.19, 0.19]:
					MK.add(c, seat, chair_m, o + Vector3(0, 0.19, cz), Vector3.ZERO, Vector3.ONE, false)
					MK.add(c, back, chair_m, o + Vector3(0, 0.26, cz + 0.065 * signf(cz)), Vector3.ZERO, Vector3.ONE, false)
					for lx in [-0.05, 0.05]:
						MK.add(c, MK.cyl_mesh(0.007, 0.007, 0.19, 4), MK.mat(Color("#2B2440")), o + Vector3(lx, 0.095, cz), Vector3.ZERO, Vector3.ONE, false)
				MK.add(c, MK.cyl_mesh(0.025, 0.02, 0.06, 8), MK.mat(Color("#F4F1FA")), o + Vector3(0.04, 0.34, 0.02), Vector3.ZERO, Vector3.ONE, false)
			MK.add(c, MK.cyl_mesh(0.01, 0.01, 0.75, 6), MK.mat(Color("#F4F1FA")), Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(c, MK.cyl_mesh(0.02, 0.5, 0.14, 12), MK.mat(c1 if (sx + sz) == 0.0 else c2, "soft"), Vector3(0, 0.76, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(c, MK.cyl_mesh(0.5, 0.5, 0.03, 12), MK.mat(Color("#F4F1EA"), "soft"), Vector3(0, 0.68, 0), Vector3.ZERO, Vector3.ONE, false)
			# jardinière
			MK.add(c, _box(Vector3(0.7, 0.12, 0.1)), MK.mat(Color("#6E5A4A"), "soft"), Vector3(0, 0.06, -0.38), Vector3.ZERO, Vector3.ONE, false)
			MK.add(c, MK.rounded_box(Vector3(0.66, 0.1, 0.09), 0.04), MK.mat(Color("#5E9E58"), "soft"), Vector3(0, 0.15, -0.38), Vector3.ZERO, Vector3.ONE, false)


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
				MK.add(lm, MK.sphere_mesh(2.4 - i * 0.5, 1), MK.mat(Color("#A99A68").lerp(Color("#7E8E58"), 0.25 + i * 0.12), "soft"), Vector3(i * 1.8 - 1.8, -0.6, -i * 0.6), Vector3.ZERO, Vector3(1.2, 0.6, 1.0), false)
			MK.add(lm, MK.sphere_mesh(0.35, 1), white, Vector3(0, 0.95, 0), Vector3.ZERO, Vector3.ONE, false)
			MK.add(lm, _box(Vector3(0.9, 0.35, 0.4)), white, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, false)
			# grandes lettres blanches sur échafaudage, à flanc de colline (texte original du jeu :
			# le panneau réel est une marque déposée, il n'est pas reproduit)
			var word := "MINUIT HILLS"
			var lw := 0.3
			for li in word.length():
				var ch := word[li]
				if ch == " ":
					continue
				var x0 := (li - word.length() / 2.0) * lw
				var base := Vector3(-0.9 + x0 * 0.7071, 1.05 + li * 0.03, 0.4 - x0 * 0.7071)
				var lt := Label3D.new()
				lt.text = ch
				lt.font_size = 128
				lt.pixel_size = 0.0058
				lt.modulate = Color("#F7F4EE")
				lt.outline_size = 0
				lt.shaded = true
				lt.double_sided = true
				lt.position = base + Vector3(0, 0.36, 0)
				lt.rotation_degrees = Vector3(-8, 45, 0)
				lm.add_child(lt)
				for py in [0.1, 0.28]:
					MK.add(lm, MK.cyl_mesh(0.012, 0.012, 0.5, 4), MK.mat(Color("#8A7A66")), base + Vector3(0.04, py, -0.04), Vector3.ZERO, Vector3.ONE, false)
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
	# Quatre bandes autour du logement : la pluie et la neige ne tombent jamais à l'intérieur.
	# Les bandes côté caméra émettent plus bas (_process) pour ne pas voiler la pièce.
	var inner := h0 + 0.7
	var outer := R * 0.85
	var mid := (inner + outer) / 2.0
	var half := (outer - inner) / 2.0
	var bands := [
		[Vector3(0, 0, -mid), Vector3(outer, 0.2, half)],
		[Vector3(0, 0, mid), Vector3(outer, 0.2, half)],
		[Vector3(-mid, 0, 0), Vector3(half, 0.2, inner)],
		[Vector3(mid, 0, 0), Vector3(half, 0.2, inner)],
	]
	var area := 0.0
	for b in bands:
		area += b[1].x * b[1].z
	var mesh: Mesh
	var m: StandardMaterial3D
	if wx == "rain":
		var q := BoxMesh.new()
		q.size = Vector3(0.02, 0.36, 0.02)
		mesh = q
		m = MK.mat(Color(0.8, 0.88, 1.0, 0.6), "alpha")
	else:
		var sp := SphereMesh.new()
		sp.radius = 0.05
		sp.height = 0.1
		sp.radial_segments = 6
		sp.rings = 3
		mesh = sp
		m = MK.mat(Color("#FFFFFF"), "soft")
	mesh.surface_set_material(0, m)
	for b in bands:
		var p := CPUParticles3D.new()
		add_child(p)
		p.position = b[0] + Vector3(0, 5.0, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = b[1]
		p.local_coords = false
		p.mesh = mesh
		var share: float = b[1].x * b[1].z / area
		if wx == "rain":
			p.amount = maxi(40, int(520 * share))
			p.lifetime = 0.62
			p.direction = Vector3(0, -1, 0)
			p.spread = 1.5
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 10.0
			p.gravity = Vector3(0, -6, 0)
		else:
			p.amount = maxi(24, int(260 * share))
			p.lifetime = 5.5
			p.direction = Vector3(0, -1, 0)
			p.spread = 5.0
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.3
			p.gravity = Vector3(0, -0.4, 0)
		p.preprocess = p.lifetime
		_wx_bands.append([p, b[0]])
	_wx = _wx_bands[0][0]


# =================================================================== phases
func set_phase(p: String) -> void:
	phase = p
	_lit_target = {"day": 0.04, "sunset": 0.38}.get(p, 0.78)
	_day = {"day": 1.0, "sunset": 0.45}.get(p, 0.0)
	if _bmat:
		_bmat.set_shader_parameter("day", _day)
	if _water_mat:
		_water_mat.set_shader_parameter("day", maxf(0.35, _day))
		_water_mat.set_shader_parameter("sky_col", {"day": Color("#BFE2F4"), "sunset": Color("#F6B98E")}.get(p, Color("#2E3460")))
	var wet := 1.0 if str(th.get("wx", "")) == "rain" else 0.0
	if _bmat:
		_bmat.set_shader_parameter("wet", wet)
	if _rmat:
		_rmat.set_shader_parameter("wet", wet)
	if _puddle:
		_puddle.emission_energy_multiplier = {"day": 0.25, "sunset": 0.2}.get(p, 0.3)
		_puddle.albedo_color = {"day": Color("#8FA4C0"), "sunset": Color("#B69A9A")}.get(p, Color("#2C344A"))
	for m in _ads:
		(m as StandardMaterial3D).emission_energy_multiplier = 0.35 if p == "day" else 1.4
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
	# feux tricolores (cycle 10 s) ; les voitures s'arrêtent avant le passage au rouge
	var cyc := fmod(_t, 10.0)
	_tl_state = 0 if cyc < 5.5 else (1 if cyc < 7.0 else 2)
	for li in _tl.size():
		var on := (li == 2 and _tl_state == 0) or (li == 1 and _tl_state == 1) or (li == 0 and _tl_state == 2)
		(_tl[li] as StandardMaterial3D).emission_energy_multiplier = 2.6 if on else 0.05
	for bd in _wx_bands:
		var f := cut_factor(bd[1])
		(bd[0] as CPUParticles3D).position.y = lerpf(5.0, 3.0, f)
	for c in _cars:
		if _tl_state == 2 and _tl.size() > 0:
			var h: float = c[3]
			var lo := fposmod(c[1], h * 2.0)
			var before := (h - lo) if c[2] > 0 else (lo - h)
			if before > 0.75 and before < 1.05:
				continue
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
		n.position = Vector3(x, -0.46 + sin(_t * 1.6 + b[3]) * 0.025, b[3])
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
