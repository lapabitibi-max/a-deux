class_name CameraRig
extends Node3D
## Caméra isométrique orthographique : glisser = déplacer, pincer / molette = zoom,
## rotation par quarts de tour (boutons), toucher bref = sélection (signal tapped).

signal tapped(screen_pos: Vector2)

var cam: Camera3D
var pitch_node: Node3D
var yaw_deg := 45.0
var pitch_deg := -33.0
var size := 10.0
var min_size := 4.0
var max_size := 16.0
var bounds := Rect2(-3, -3, 6, 6)
var input_enabled := true

var _touches := {}        # index -> position
var _press_pos := Vector2.ZERO
var _press_t := 0.0
var _moved := 0.0
var _pinch_d := 0.0
var _tw: Tween


func _ready() -> void:
	pitch_node = Node3D.new()
	pitch_node.name = "Pitch"
	add_child(pitch_node)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.near = 0.1
	cam.far = 120.0
	cam.position = Vector3(0, 0, 40)
	pitch_node.add_child(cam)
	cam.current = true
	_apply()


func setup_for_room(w: float, d: float) -> void:
	bounds = Rect2(-w / 2.0, -d / 2.0, w, d)
	var span := (w + d) * 0.64
	max_size = span * 1.5
	min_size = 3.2
	size = span
	position = Vector3(0, 0.6, 0)
	_apply()


func _apply() -> void:
	rotation_degrees.y = yaw_deg
	if pitch_node:
		pitch_node.rotation_degrees.x = pitch_deg
	if cam:
		cam.size = size


func _set_yaw(v: float) -> void:
	yaw_deg = v
	_apply()


func _set_size(v: float) -> void:
	size = v
	_apply()


func rotate_step(dir: int) -> void:
	_kill()
	var target := yaw_deg + 90.0 * dir
	_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_method(_set_yaw, yaw_deg, target, 0.45 if not UI.reduced_motion else 0.01)
	Sfx.play("whoosh")


func zoom_by(f: float) -> void:
	size = clampf(size * f, min_size, max_size)
	_apply()


## Recentre en douceur sur un point (et un niveau de zoom).
func focus(target: Vector3, new_size := -1.0, dur := 0.6) -> void:
	_kill()
	if new_size < 0.0:
		new_size = size
	var t := Vector3(clampf(target.x, bounds.position.x, bounds.end.x), target.y, clampf(target.z, bounds.position.y, bounds.end.y))
	if UI.reduced_motion:
		dur = 0.01
	_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(self, "position", t, dur)
	_tw.tween_method(_set_size, size, clampf(new_size, min_size, max_size), dur)


func recenter() -> void:
	focus(Vector3(0, 0.6, 0), (bounds.size.x + bounds.size.y) * 0.64)


func _kill() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()


func _pan(screen_delta: Vector2) -> void:
	if cam == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var units_per_px := size / vp.x
	var right := global_transform.basis.x
	var fwd := -global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	# l'axe vertical de l'écran correspond au sol vu en biais : on compense l'inclinaison
	var k := 1.0 / maxf(0.35, sin(deg_to_rad(-pitch_deg)))
	position -= right * screen_delta.x * units_per_px
	position += fwd * screen_delta.y * units_per_px * k
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_press_pos = event.position
				_press_t = Time.get_ticks_msec() / 1000.0
				_moved = 0.0
				_kill()
			elif _touches.size() == 2:
				var ps: Array = _touches.values()
				_pinch_d = (ps[0] as Vector2).distance_to(ps[1])
		else:
			var was_single := _touches.size() == 1
			_touches.erase(event.index)
			if was_single and _moved < 14.0 and Time.get_ticks_msec() / 1000.0 - _press_t < 0.45:
				tapped.emit(event.position)
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_moved += event.relative.length()
			if _moved > 6.0:
				_pan(event.relative)
		elif _touches.size() >= 2:
			_moved += 100.0
			var ps: Array = _touches.values()
			var d := (ps[0] as Vector2).distance_to(ps[1])
			if _pinch_d > 1.0 and d > 1.0:
				zoom_by(_pinch_d / d)
			_pinch_d = d
	elif event is InputEventMagnifyGesture:
		zoom_by(1.0 / event.factor)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.1)


## Rayon de sélection : renvoie l'identifiant « interact » touché, ou "".
func pick(screen_pos: Vector2) -> Dictionary:
	if cam == null:
		return {}
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 200.0)
	q.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		# pas d'objet : point au sol (y = 0) pour déplacer le personnage
		if absf(dir.y) > 0.001:
			var t := -from.y / dir.y
			return {"id": "", "ground": from + dir * t}
		return {}
	var c: Object = hit.collider
	var id := ""
	while c != null:
		if c.has_meta("interact"):
			id = str(c.get_meta("interact"))
			break
		c = (c as Node).get_parent() if c is Node else null
	return {"id": id, "pos": hit.position}
