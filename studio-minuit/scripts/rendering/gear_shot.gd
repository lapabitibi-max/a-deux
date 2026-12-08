class_name GearShot
extends SubViewport
## Aperçu 3D d'un objet de matériel tel qu'il apparaîtra dans le studio
## (la vraie chambre du joueur est reconstruite hors écran avec ce modèle).

const FOCUS := {"camera": [1.42, 1.25], "audio": [0.2, 1.0], "computer": [0.25, 1.4], "light": [1.0, 2.3], "decor": [0.6, 2.6]}
static var _inst: GearShot
static var _cache := {}
static var _queue: Array = []
var _busy := false
var room: Room
var cam: Camera3D
var city: CityEnv


static func request(slot: String, tier_id: String, target: Object) -> void:
	var key := slot + "|" + tier_id
	if _cache.has(key):
		target.set("texture", _cache[key])
		return
	_queue.append([slot, tier_id, target])
	if _inst == null or not is_instance_valid(_inst):
		_inst = GearShot.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_inst)
	else:
		_inst._run()


func _init() -> void:
	size = Vector2i(300, 220)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#D8CCF5")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	room = Room.new()
	add_child(room)
	city = CityEnv.new()
	city.visible = false
	add_child(city)
	cam = Camera3D.new()
	cam.fov = 32
	add_child(cam)
	_run()


func _run() -> void:
	if _busy:
		return
	_busy = true
	while not _queue.is_empty():
		var it: Array = _queue.pop_front()
		var target: Object = it[2]
		if not is_instance_valid(target):
			continue
		var key := str(it[0]) + "|" + str(it[1])
		if not _cache.has(key):
			var st: Dictionary = Game.state.duplicate(true)
			city.visible = str(it[0]) == "@city"
			room.visible = true
			if str(it[0]) == "@city":
				# vignette illustrée de la ville : île, monument, ville et logement réels
				var c := DB.city(str(it[1]))
				st.properties.active = str(c.get("home", "small_room"))
				st.city.current = str(it[1])
				room.build(st)
				city.build(str(it[1]), 3.0, 3.0)
				city.set_phase("day")
				# cadrage sur le monument (reconnaissable) au bout de son avenue
				room.visible = false
				var lm := Vector3(-(city.h0 + 4.2), 0, -(city.h0 + 4.2))
				var p := lm + Vector3(0.8, 2.3, 0.8)
				cam.position = p + Vector3(1.0, 0.72, 1.0).normalized() * 15.5
				cam.look_at(p)
			elif str(it[0]) == "@home":
				# vue d'ensemble d'un logement (aperçu avant d'emménager)
				st.properties.active = str(it[1])
				room.build(st)
				var p := Vector3(0, 0.7, 0)
				cam.position = p + Vector3(1.0, 1.05, 1.0).normalized() * maxf(room.W, room.D) * 2.05
				cam.look_at(p)
			else:
				st.gear[str(it[0])] = str(it[1])
				room.build(st)
				var f: Array = FOCUS.get(str(it[0]), [0.5, 2.0])
				var n: Node3D = room.gear_nodes.get(str(it[0]))
				var p := (n.global_position if n else Vector3.ZERO) + Vector3(0, float(f[0]), 0)
				cam.position = p + Vector3(0.75, 0.55, 1.0).normalized() * float(f[1])
				cam.look_at(p)
			render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			_cache[key] = ImageTexture.create_from_image(get_texture().get_image())
		if is_instance_valid(target):
			target.set("texture", _cache[key])
	_busy = false
