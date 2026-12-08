class_name HomeViewer
extends SubViewportContainer
## Aperçu 3D interactif d'un logement : la vraie scène (pièces, meubles, matériel
## du joueur, Toby, ville autour). Glisser pour se déplacer, pincer pour zoomer,
## boutons pour tourner, recentrer et comparer avec le logement actuel.

var vp: SubViewport
var room: Room
var city: CityEnv
var rig: CameraRig
var _home := ""
var _city := ""


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(0, 460)
	set_meta("no_scroll", true)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)


func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9CC8F0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#E6DCFF")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	vp.add_child(sun)
	room = Room.new()
	vp.add_child(room)
	rig = CameraRig.new()
	vp.add_child(rig)
	city = CityEnv.new()
	city.rig = rig
	vp.add_child(city)
	# commandes superposées
	var bar := UI.hbox(8)
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.offset_left = -232
	bar.offset_right = -10
	bar.offset_top = 10
	add_child(bar)
	for spec in [["back", -1], ["chevron", 1], ["house", 0]]:
		var b := UI.icon_button(spec[0], "dark", 64)
		var d: int = spec[1]
		b.pressed.connect(func():
			if d == 0:
				rig.recenter()
			else:
				rig.rotate_step(d))
		bar.add_child(b)
	if _home != "":
		show_home(_home, _city)


func show_home(home_id: String, city_id: String) -> void:
	_home = home_id
	_city = city_id
	if room == null:
		return
	var st: Dictionary = Game.state.duplicate(true)
	st.properties.active = home_id
	st.city.current = city_id
	room.build(st)
	city.build(city_id, room.W, room.D)
	city.set_phase("day")
	rig.hud_top = 0.02
	rig.hud_bottom = 0.02
	rig.setup_for_room(room.W, room.D, room.H)
	rig.input_enabled = true


func _process(_d: float) -> void:
	if room and rig and is_visible_in_tree():
		var yw := deg_to_rad(rig.yaw_deg)
		room.update_cut(Vector2(sin(yw), cos(yw)))
