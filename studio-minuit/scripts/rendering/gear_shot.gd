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
var base: MeshInstance3D     # socle sous l'objet isolé
var _hold: Node3D            # modèle temporaire (trophée)

## Objets gardés pour l'aperçu isolé : nœuds racine de la pièce, enfants du bureau.
const ISO_ROOT := {"camera": ["CameraRig"], "audio": ["Desk", "Console"], "computer": ["Desk", "Rack"],
	"light": ["FilmLight", "FillLight"], "decor": ["Desk", "Chair"]}
const ISO_DESK := {"audio": ["Audio", "Headset", "Speaker"], "computer": ["Computer", "Tower"]}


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
	e.ambient_light_color = Color("#ECE9EE")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color("#FFF2DE")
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
	base = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.04
	cm.height = 0.06
	cm.radial_segments = 48
	base.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("#D8C3A0")
	bm.roughness = 0.9
	base.material_override = bm
	base.visible = false
	add_child(base)
	_run()


func _run() -> void:
	if _busy:
		return
	_busy = true
	while not _queue.is_empty():
		var it: Array = _queue.pop_front()
		if not is_instance_valid(it[2]):
			continue          # vignette fermée entre-temps (page quittée)
		var target: Object = it[2]
		var key := str(it[0]) + "|" + str(it[1])
		if not _cache.has(key):
			var st: Dictionary = Game.state.duplicate(true)
			city.visible = str(it[0]) == "@city"
			room.visible = true
			base.visible = false
			if _hold:
				_hold.queue_free()
				_hold = null
			size = Vector2i(340, 280) if str(it[0]).begins_with("iso:") else Vector2i(300, 220)
			if str(it[0]) == "trophy":
				# trophée seul sur un socle (mur des trophées, déblocage)
				size = Vector2i(240, 280)
				room.visible = false
				var tr := DB.trophy(str(it[1]))
				_hold = Node3D.new()
				add_child(_hold)
				TrophyModel.build(_hold, str(tr.get("tier", "gold")), Color(str(tr.get("color", "#FFD45C"))))
				base.visible = true
				base.scale = Vector3(0.12, 0.6, 0.12)
				base.position = Vector3(0, -0.018, 0)
				var ctr := Vector3(0, 0.15, 0)
				cam.position = ctr + Vector3(0.32, 0.3, 1.0).normalized() * 0.78
				cam.look_at(ctr)
			elif str(it[0]) == "@city":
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
			elif str(it[0]).begins_with("iso:"):
				# objet seul sur un socle, cadré automatiquement (page Matériel)
				var slot := str(it[0]).substr(4)
				st.gear[slot] = str(it[1])
				room.build(st)
				_isolate(slot)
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
		if is_instance_valid(it[2]):
			target.set("texture", _cache[key])
	_busy = false


## Ne garde visible que le matériel de l'emplacement (et le plateau du bureau
## qui le porte), pose un socle dessous et cadre la caméra sur l'ensemble.
func _isolate(slot: String) -> void:
	var keep_root: Array = ISO_ROOT.get(slot, [])
	var desk_keep: Array = ISO_DESK.get(slot, [])
	var focus_nodes: Array[Node3D] = []
	for c in room.get_children():
		if not c is Node3D:
			continue
		var nm := str(c.name)
		(c as Node3D).visible = nm in keep_root
		if not (c as Node3D).visible:
			continue
		if nm == "Desk" and not desk_keep.is_empty():
			for d in c.get_children():
				if d is MeshInstance3D:
					continue      # plateau et pieds du bureau : contexte
				if d is Node3D:
					(d as Node3D).visible = str(d.name) in desk_keep
					if (d as Node3D).visible:
						focus_nodes.append(d)
		elif slot == "camera" and c.has_node("Head"):
			focus_nodes.append(c.get_node("Head"))      # le boîtier, pas tout le trépied
		else:
			focus_nodes.append(c)
	var box := AABB()
	var first := true
	for n in focus_nodes:
		for mi in _meshes(n):
			var b: AABB = mi.global_transform * mi.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		box = AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1, 1))
	if slot == "camera":
		box = box.grow(0.06)
		box.position.y -= 0.3      # haut du trépied visible
		box.size.y += 0.3
	# socle : sous le bureau s'il est visible, sinon sous l'objet
	var desk_vis := false
	for c in room.get_children():
		if c is Node3D and str(c.name) == "Desk" and (c as Node3D).visible:
			desk_vis = true
	var ctr := box.get_center()
	var rad := maxf(box.size.x, box.size.z) * 0.62 + 0.18
	base.visible = slot != "camera"
	base.scale = Vector3(rad, 1, rad)
	base.position = Vector3(ctr.x, (0.0 if desk_vis else box.position.y) - 0.03, ctr.z)
	var r := box.size.length() * 0.5
	var dist := r / sin(deg_to_rad(cam.fov * 0.5)) * 0.92
	var dir := Vector3(0.55, 0.42, 1.0).normalized()
	cam.position = ctr + dir * maxf(dist, 0.7)
	cam.look_at(ctr)


static func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh and not n.has_meta("shadow"):
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out
