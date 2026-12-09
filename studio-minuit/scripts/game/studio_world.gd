class_name StudioWorld
extends Node3D
## Monde 3D du studio : lumière jour/nuit, pièce, personnage, Toby, caméra,
## bulle de pièces à récolter, effets (confettis, cœurs), sélection tactile.

signal interacted(id: String)
signal arrived(spot: String)
signal arrange_changed(on: bool)
signal arrange_selected(valid: bool, has_sel: bool)

const AV_SCALE := 1.3
const WALK_SPEED := 1.9

var env: Environment
var sun: DirectionalLight3D
var _backdrop_mat: ShaderMaterial
var room: Room
var player: Avatar
var toby: Toby
var city: CityEnv
var rig: CameraRig
var coin_bubble: Node3D
var _coin_label: Label3D
var phase := ""
var activity := "idle"          # ce que fait le personnage
var _path := PackedVector3Array()
var _path_spot := ""
var _after_anim := "idle"
var _after_yaw := 0.0
var _toby_path := PackedVector3Array()
var _toby_wait := 3.0
var _idle_t := 6.0
var _step_t := 0.0
var _phase_t := 0.0
var preview := false            # mode aperçu (onboarding) : pas d'IA, pas d'entrée


func _ready() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0          # V5 : blancs et crèmes lisibles (plus de surexposition)
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.08
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	room = Room.new()
	room.name = "Room"
	add_child(room)
	rig = CameraRig.new()
	rig.name = "Rig"
	add_child(rig)
	# fond dégradé + bokeh attaché à la caméra (remplace le vide uni)
	_backdrop_mat = ShaderMaterial.new()
	_backdrop_mat.shader = load("res://shaders/backdrop.gdshader")
	var bq := QuadMesh.new()
	bq.size = Vector2(600, 600)
	var bmi := MeshInstance3D.new()
	bmi.mesh = bq
	bmi.material_override = _backdrop_mat
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bmi.position = Vector3(0, 0, -110)
	rig.cam.add_child(bmi)
	sun.shadow_opacity = 0.85
	rig.tapped.connect(_on_tap)
	city = CityEnv.new()
	city.name = "City"
	city.rig = rig
	add_child(city)
	_make_coin_bubble()


## Construit tout depuis l'état de jeu.
func setup(st: Dictionary) -> void:
	apply_quality(str(st.get("settings", {}).get("quality", "medium")))
	room.build(st)
	rig.setup_for_room(room.W, room.D, room.H)
	_build_player(st.profile.get("avatar", {}))
	_build_toby(st)
	_build_city(st)
	update_phase(true)
	var s := room.spot("center")
	player.position = s.pos
	player.rotation.y = s.yaw
	if toby:
		toby.position = room.toby_points[0] if room.toby_points.size() > 0 else Vector3(1, 0, 1)


func rebuild_room(st: Dictionary) -> void:
	if arranging:
		end_arrange(false)
	room.build(st)
	rig.setup_for_room(room.W, room.D, room.H)
	_build_toby(st)
	_build_city(st)
	player.position = room.nearest_free(player.position)
	# Toby suit toujours le joueur dans chaque nouveau logement
	if toby:
		toby.position = room.nearest_free(player.position + Vector3(0.7, 0, 0.5))
	_path = PackedVector3Array()
	update_phase(true)


func _build_city(st: Dictionary) -> void:
	if city == null or preview:
		return
	city.build(str(st.get("city", {}).get("current", "nova_bay")), room.W, room.D)
	city.set_phase(phase)


func _build_player(av: Dictionary) -> void:
	if player and is_instance_valid(player):
		player.queue_free()
	player = Avatar.new()
	player.name = "Player"
	add_child(player)
	player.build(av)
	player.scale = Vector3.ONE * AV_SCALE
	MK.hotspot(player, "player", Vector3(0.6, 1.4, 0.5), Vector3(0, 0.7, 0))


func refresh_avatar(av: Dictionary) -> void:
	var p := player.position
	var r := player.rotation.y
	_build_player(av)
	player.position = p
	player.rotation.y = r
	player.play(activity_anim())


func _build_toby(st: Dictionary) -> void:
	var adopted: bool = st.profile.get("toby_adopted", false)
	if not adopted:
		if toby and is_instance_valid(toby):
			toby.queue_free()
		toby = null
		return
	if toby == null or not is_instance_valid(toby):
		toby = Toby.new()
		toby.name = "Toby"
		toby.voice = true
		add_child(toby)
		toby.position = room.toby_points[0] if room.toby_points.size() > 0 else Vector3(1, 0, 1)
	toby.build(str(st.toby.get("accessory", "bandana")), Color(str(st.profile.get("color_accent", "#FF62D0"))))
	toby.scale = Vector3.ONE * 0.95
	MK.hotspot(toby, "toby", Vector3(0.7, 0.8, 0.9), Vector3(0, 0.4, 0.1))


func apply_quality(q: String) -> void:
	match q:
		"low":
			sun.shadow_enabled = false
			env.glow_enabled = false
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
			get_viewport().scaling_3d_scale = 0.75
		"high":
			sun.shadow_enabled = true
			env.glow_enabled = true
			get_viewport().msaa_3d = Viewport.MSAA_4X
			get_viewport().scaling_3d_scale = 1.0
		_:
			sun.shadow_enabled = true
			env.glow_enabled = true
			get_viewport().msaa_3d = Viewport.MSAA_2X
			get_viewport().scaling_3d_scale = 1.0


# =================================================================== jour / nuit
static func phase_for_hour(h: int) -> String:
	if h >= 7 and h < 17:
		return "day"
	if h >= 17 and h < 20:
		return "sunset"
	if h >= 5 and h < 7:
		return "sunset"
	return "night"


func update_phase(force := false) -> void:
	var setting := "auto"
	if not Game.state.is_empty():
		setting = str(Game.state.settings.get("ambiance", "auto"))
	var p := setting
	if setting == "auto":
		p = phase_for_hour(Time.get_datetime_dict_from_system().hour)
	if p == phase and not force:
		return
	phase = p
	match p:
		"day":
			env.background_color = Color("#27335E")
			env.ambient_light_color = Color("#EFE3D2")    # lumière chaude, matières lisibles
			env.ambient_light_energy = 0.4
			sun.light_color = Color("#FFE8C8")
			sun.light_energy = 0.92
			sun.rotation_degrees = Vector3(-55, 38, 0)
		"sunset":
			env.background_color = Color("#3A2E62")
			env.ambient_light_color = Color("#EBC3C0")
			env.ambient_light_energy = 0.5
			sun.light_color = Color("#FFC09A")
			sun.light_energy = 0.88
			sun.rotation_degrees = Vector3(-30, 60, 0)
		_:
			env.background_color = Color("#141B3D")
			env.ambient_light_color = Color("#B3A79C")    # nuit douce : l'intérieur reste chaud (pas de dominante violette)
			env.ambient_light_energy = 0.4
			sun.light_color = Color("#A9B8E0")
			sun.light_energy = 0.45
			sun.rotation_degrees = Vector3(-60, 30, 0)
	if _backdrop_mat:
		var bg := env.background_color
		# vrai ciel : bleu le jour, orangé-rose au coucher, bleu nuit étoilé
		var sk: Array = {"day": ["#3E86E0", "#BFE4FF", "#FFF4C8", 0.15], "sunset": ["#3B2C7E", "#FF9E6E", "#FFC27A", 0.5]}.get(p, ["#070B26", "#2B2463", "#6A4FD0", 1.0])
		_backdrop_mat.set_shader_parameter("top_col", Color(sk[0]))
		_backdrop_mat.set_shader_parameter("bot_col", Color(sk[1]))
		_backdrop_mat.set_shader_parameter("halo_col", Color(sk[2]))
		_backdrop_mat.set_shader_parameter("bokeh", sk[3])
	room.set_phase(p)
	if city:
		city.set_phase(p)


# =================================================================== personnage
func activity_anim() -> String:
	match activity:
		"desk": return "type"
		"film": return "talk"
		"sleep": return "sleep"
		"pet": return "play_pet"
		"phone": return "phone"
		"think": return "think"
		"dance": return "dance"
		"celebrate": return "celebrate"
		"sit": return "sit"
		"game": return "game"
	return "idle"


## Fait marcher le personnage vers un point d'intérêt puis jouer une animation.
func go(spot_id: String, anim := "idle", new_activity := "idle") -> void:
	if player == null:
		return
	var s := room.spot(spot_id)
	activity = new_activity
	_path = room.path(player.position, s.pos)
	_path_spot = spot_id
	_after_anim = anim
	_after_yaw = float(s.yaw)
	_idle_t = randf_range(8.0, 14.0)
	if _path.size() == 0 or player.position.distance_to(s.pos) < 0.12:
		_arrive()
	else:
		player.play("walk")


func go_point(p: Vector3) -> void:
	activity = "idle"
	var target := room.nearest_free(p)
	_path = room.path(player.position, target)
	_path_spot = ""
	_after_anim = "idle"
	_after_yaw = player.rotation.y
	if _path.size() > 0:
		player.play("walk")


func _arrive() -> void:
	_path = PackedVector3Array()
	var s := room.spot(_path_spot) if _path_spot != "" else {}
	if not s.is_empty():
		player.position = s.pos
	var target_yaw := _after_yaw
	match _path_spot:
		"desk":
			player.position.y = 0.0
		"bed":
			# s'allonger sur le lit
			var lie := room.spot("bed_lie")
			player.position = lie.pos
			target_yaw = float(lie.yaw)
	var tw := create_tween()
	tw.tween_property(player, "rotation:y", _shortest(player.rotation.y, target_yaw), 0.25)
	player.play(_after_anim)
	arrived.emit(_path_spot)


func _shortest(from: float, to: float) -> float:
	return from + wrapf(to - from, -PI, PI)


func _process(delta: float) -> void:
	if player == null:
		return
	_phase_t += delta
	if _phase_t > 30.0:
		_phase_t = 0.0
		update_phase()
	# marche
	if _path.size() > 0:
		var tgt := _path[0]
		var d := Vector3(tgt.x - player.position.x, 0, tgt.z - player.position.z)
		var step := WALK_SPEED * delta
		if d.length() <= step:
			player.position = Vector3(tgt.x, 0, tgt.z)
			_path.remove_at(0)
			if _path.size() == 0:
				_arrive()
		else:
			player.position += d.normalized() * step
			var yaw := atan2(d.x, d.z)
			player.rotation.y = lerp_angle(player.rotation.y, yaw, minf(1.0, delta * 12.0))
			_step_t -= delta
			if _step_t <= 0.0:
				_step_t = 0.38
				Sfx.play("step")
	elif not preview:
		_idle_behaviour(delta)
	if room and rig:
		var yw := deg_to_rad(rig.yaw_deg)
		room.cut_focus = player.position
		room.update_cut(Vector2(sin(yw), cos(yw)))
	if toby and not preview:
		_toby_ai(delta)
	_update_coin_bubble(delta)


## Petites actions spontanées quand le joueur ne fait rien.
func _idle_behaviour(delta: float) -> void:
	if arranging:
		return
	if activity != "idle":
		return
	_idle_t -= delta
	if _idle_t > 0.0:
		return
	_idle_t = randf_range(9.0, 16.0)
	var r := randi() % 6
	match r:
		0: player.play("idle_look")
		1: player.play("phone")
		2: player.play("think")
		3:
			if phase == "night" and randf() < 0.3:
				player.play("idle")
			else:
				player.play("dance")
		4: go_point(room.spot("center").pos + Vector3(randf_range(-1, 1), 0, randf_range(-0.8, 0.8)))
		_: player.play("idle")


# =================================================================== Toby
func _toby_ai(delta: float) -> void:
	if _toby_path.size() > 0:
		var tgt := _toby_path[0]
		var d := Vector3(tgt.x - toby.position.x, 0, tgt.z - toby.position.z)
		var step := 1.4 * delta
		if d.length() <= step:
			toby.position = Vector3(tgt.x, toby.position.y, tgt.z)
			_toby_path.remove_at(0)
			if _toby_path.size() == 0:
				if toby_sleep_on_arrival:
					toby_sleep_on_arrival = false
					toby.play("sleep")
				else:
					toby.play(["sit", "idle", "wag", "stretch"][randi() % 4])
		else:
			toby.position += d.normalized() * step
			toby.rotation.y = lerp_angle(toby.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 10.0))
		return
	_toby_wait -= delta
	if _toby_wait > 0.0:
		return
	_toby_wait = randf_range(5.0, 11.0)
	var target: Vector3
	if phase == "night" and room.spots.has("toby_bed") and randf() < 0.5:
		target = room.spot("toby_bed").pos
		_toby_path = room.path(toby.position, Vector3(target.x, 0, target.z))
		_toby_path.append(target)
		toby_sleep_on_arrival = true
	elif randf() < 0.45 and player:
		# rejoint le joueur
		target = room.nearest_free(player.position + Vector3(0.7, 0, 0.5))
		_toby_path = room.path(toby.position, target)
	else:
		target = room.toby_points[randi() % room.toby_points.size()] if room.toby_points.size() > 0 else toby.position
		_toby_path = room.path(toby.position, target)
	if _toby_path.size() > 0:
		toby.position.y = 0.0
		toby.play("walk")


var toby_sleep_on_arrival := false


func toby_boop() -> void:
	if toby == null:
		return
	_toby_path = PackedVector3Array()
	toby.play("boop")
	toby.hearts(5)
	_toby_wait = 4.0


func toby_react(anim := "jump") -> void:
	if toby == null:
		return
	_toby_path = PackedVector3Array()
	toby.play(anim)
	_toby_wait = 4.0
	burst_hearts(toby.global_position + Vector3(0, 0.9, 0))


# =================================================================== bulle de pièces
func _make_coin_bubble() -> void:
	coin_bubble = Node3D.new()
	coin_bubble.name = "CoinBubble"
	add_child(coin_bubble)
	MK.add(coin_bubble, MK.sphere_mesh(0.22, 2), MK.mat(Color(1, 0.85, 0.36, 0.35), "alpha"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	MK.add(coin_bubble, MK.cyl_mesh(0.13, 0.13, 0.035, 24), MK.mat(Color("#FFD45C"), "glow", 1.6), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	MK.add(coin_bubble, MK.cyl_mesh(0.09, 0.09, 0.04, 24), MK.mat(Color("#FFB830"), "glow", 1.4), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	_coin_label = MK.label3d(coin_bubble, "", 56, Color("#FFF5E5"), Vector3(0, 0.36, 0))
	_coin_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_coin_label.no_depth_test = true
	MK.hotspot(coin_bubble, "coins", Vector3(0.7, 0.8, 0.7))
	coin_bubble.visible = false


func _update_coin_bubble(delta: float) -> void:
	if Game.state.is_empty() or room == null:
		return
	var p := floor(float(Game.state.get("pending_coins", 0.0)))
	coin_bubble.visible = p >= 1.0 and not preview
	if not coin_bubble.visible:
		return
	var base: Vector3 = room.spot("desk").pos + Vector3(0.0, 2.0, -0.6)
	coin_bubble.position = base + Vector3(0, sin(Time.get_ticks_msec() / 500.0) * 0.08, 0)
	coin_bubble.rotation.y += delta * 1.6
	_coin_label.text = "+" + Loc.num(p)


# =================================================================== effets
func burst_confetti(at: Vector3, amount := 70) -> void:
	if UI.reduced_motion:
		amount = 18
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.04)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -6, 0)
	p.angular_velocity_min = -360
	p.angular_velocity_max = 360
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#FF62D0"), Color("#FFD45C"), Color("#65DDE7"), Color("#A83CFF")])
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	p.color_initial_ramp = g
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.6).timeout.connect(p.queue_free)


func burst_hearts(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.18)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = UI.icon_tex("heart")
	m.albedo_color = Color("#FF62D0")
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.mesh = q
	p.amount = 8
	p.one_shot = true
	p.explosiveness = 0.7
	p.lifetime = 1.4
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.4, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.1
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.8).timeout.connect(p.queue_free)


# =================================================================== sélection
func _on_tap(pos: Vector2) -> void:
	if preview or arranging:
		return
	var r := rig.pick(pos)
	if r.is_empty():
		return
	var id := str(r.get("id", ""))
	if id.begins_with("env:") and city:
		city.react(int(id.substr(4)))
		return
	if id == "toby" and toby and toby.nose and rig.cam.unproject_position(toby.nose.global_position).distance_to(pos) < 46.0:
		id = "toby_nose"
	if id != "":
		Sfx.play("tap")
		interacted.emit(id)
	elif r.has("ground"):
		var g: Vector3 = r.ground
		if absf(g.x) <= room.W / 2.0 and absf(g.z) <= room.D / 2.0:
			go_point(g)


# =================================================================== réaménagement
var arranging := false
var _sel: Node3D
var _snap := {}
var _obs: Array[Rect2] = []
var _grab := Vector3.ZERO
var _grid: MeshInstance3D
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _valid := true
var _moved_any := false


func start_arrange() -> void:
	if arranging:
		return
	arranging = true
	_snap = room.layout_dict()
	_sel = null
	_moved_any = false
	rig.drag_hook = _arr_hook
	_path = PackedVector3Array()
	# grille au sol (pas de 0,5 m)
	_grid = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(room.W, room.D)
	_grid.mesh = q
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = _grid_tex()
	gm.uv1_scale = Vector3(room.W / 0.5, room.D / 0.5, 1)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_grid.material_override = gm
	_grid.position = Vector3(0, 0.03, 0)
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(_grid)
	_mark = MeshInstance3D.new()
	var mq := PlaneMesh.new()
	mq.size = Vector2.ONE
	_mark.mesh = mq
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark.material_override = _mark_mat
	_mark.visible = false
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(_mark)
	arrange_changed.emit(true)
	arrange_selected.emit(true, false)


func end_arrange(save: bool) -> void:
	if not arranging:
		return
	if save and _valid:
		var lays: Dictionary = Game.state.get("layouts", {})
		lays[room.layout_key()] = room.layout_dict()
		Game.state["layouts"] = lays
		room.sync_after_move()
		if _moved_any:
			Game.bump("arranged")
		Game.mark_dirty()
		Game.save_game()
	else:
		room.apply_layout(_snap)
	_drop_sel()
	arranging = false
	rig.drag_hook = Callable()
	if is_instance_valid(_grid):
		_grid.queue_free()
	if is_instance_valid(_mark):
		_mark.queue_free()
	player.position = room.nearest_free(player.position)
	if toby:
		toby.position = room.nearest_free(toby.position)
	arrange_changed.emit(false)


## Remet le logement dans sa disposition d'origine.
func reset_arrange() -> void:
	var lays: Dictionary = Game.state.get("layouts", {})
	lays.erase(room.layout_key())
	Game.mark_dirty()
	arranging = false
	rig.drag_hook = Callable()
	_sel = null
	var keep_cam := [rig.yaw_deg, rig.size, rig.position]
	room.build(Game.state)
	rig.position = keep_cam[2]
	player.position = room.nearest_free(player.position)
	if toby:
		toby.position = room.nearest_free(toby.position)
	update_phase(true)
	start_arrange()


func rotate_sel() -> void:
	if _sel == null:
		return
	_sel.rotation_degrees.y = fposmod(roundf(_sel.rotation_degrees.y / 90.0) * 90.0 + 90.0, 360.0)
	_moved_any = true
	_check_sel()


func _drop_sel() -> void:
	if _sel and is_instance_valid(_sel):
		_sel.position.y = 0.0
	_sel = null
	if is_instance_valid(_mark):
		_mark.visible = false


func _select(n: Node3D) -> void:
	_drop_sel()
	_sel = n
	_obs = room.obstacles(n)
	_sel.position.y = 0.04
	_check_sel()


func _check_sel() -> void:
	if _sel == null:
		return
	_valid = room.can_place(_sel, _obs)
	var f := room.footprint(_sel)
	_mark.visible = true
	_mark.position = Vector3(f.get_center().x, 0.04, f.get_center().y)
	_mark.scale = Vector3(maxf(0.3, f.size.x + 0.1), 1, maxf(0.3, f.size.y + 0.1))
	_mark_mat.albedo_color = Color(0.35, 0.9, 0.45, 0.45) if _valid else Color(1.0, 0.3, 0.35, 0.5)
	arrange_selected.emit(_valid, true)


func _floor_at(pos: Vector2) -> Variant:
	var from := rig.cam.project_ray_origin(pos)
	var dir := rig.cam.project_ray_normal(pos)
	if absf(dir.y) < 0.001:
		return null
	var t := -from.y / dir.y
	return from + dir * t


func _arr_hook(ph: String, pos: Vector2) -> bool:
	match ph:
		"press":
			var n := room.movable_hit(rig.cam.project_ray_origin(pos), rig.cam.project_ray_normal(pos))
			if n == null:
				return false
			if n != _sel:
				_select(n)
				Sfx.play("tap")
			var g: Variant = _floor_at(pos)
			_grab = (g as Vector3) - _sel.position if g != null else Vector3.ZERO
			_grab.y = 0
			return true
		"drag":
			if _sel == null:
				return false
			var g: Variant = _floor_at(pos)
			if g == null:
				return false
			var p: Vector3 = (g as Vector3) - _grab
			p.x = snappedf(p.x, 0.25)
			p.z = snappedf(p.z, 0.25)
			if p.x != _sel.position.x or p.z != _sel.position.z:
				_sel.position.x = clampf(p.x, -room.W / 2.0, room.W / 2.0)
				_sel.position.z = clampf(p.z, -room.D / 2.0, room.D / 2.0)
				_moved_any = true
				_check_sel()
			return true
		"release":
			if _sel and not _valid:
				Sfx.play("error")
			return true
	return false


func _grid_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0.0))
	for i in 64:
		for k in 2:
			img.set_pixel(i, k, Color(1, 1, 1, 0.55))
			img.set_pixel(k, i, Color(1, 1, 1, 0.55))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
