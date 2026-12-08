class_name CameraRig
extends Node3D
## Caméra isométrique orthographique : glisser = déplacer, pincer / molette = zoom,
## rotation par quarts de tour (boutons), toucher bref = sélection (signal tapped).

signal tapped(screen_pos: Vector2)

var cam: Camera3D
var pitch_node: Node3D
var yaw_deg := 45.0
var pitch_deg := -36.0
var size := 10.0
var min_size := 4.0
var max_size := 16.0
var bounds := Rect2(-3, -3, 6, 6)
var input_enabled := true
## Glisser d'objet (réaménagement) : hook.call("press"|"drag"|"release", pos) ;
## si « press » renvoie true, le doigt déplace l'objet au lieu de la caméra.
var drag_hook := Callable()
var _ext := false

var _touches := {}        # index -> position
var _press_pos := Vector2.ZERO
var _press_t := 0.0
var _moved := 0.0
var _pinch_d := 0.0
var _tw: Tween
var _twist_a := 0.0
var room_size := Vector3(6, 2.55, 6)
var hud_top := 0.085
var hud_bottom := 0.23      # … et en bas (onglets + carte mission)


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


func setup_for_room(w: float, d: float, h := 2.55) -> void:
	bounds = Rect2(-w / 2.0, -d / 2.0, w, d)
	room_size = Vector3(w, h, d)
	min_size = 3.2
	_fit(true)
	if not get_viewport().size_changed.is_connected(_on_resize):
		get_viewport().size_changed.connect(_on_resize)


func _on_resize() -> void:
	if input_enabled:
		_fit(true)


## Cadre toute la pièce dans la zone utile de l'écran (entre le HUD et les onglets),
## quel que soit le format : téléphone, Fold plié (très haut) ou déplié (presque carré).
func fit_view(yaw := 45.0) -> Array:
	var vp := get_viewport().get_visible_rect().size
	var b := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch_deg))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			for y in [0.0, 0.85]:
				var c := Vector3(x * room_size.x, y * room_size.y, z * room_size.z)
				var p := Vector2(c.dot(b.x), c.dot(b.y))
				lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
				hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var ext := hi - lo
	var usable := maxf(0.4, 1.0 - hud_top - hud_bottom)
	# écran haut (téléphone) : on rogne légèrement les pointes du sol pour remplir l'écran
	var wk := 0.93 if vp.y / vp.x > 1.6 else 1.04
	var s := maxf(ext.x * wk, ext.y * 1.04 * vp.x / (vp.y * usable))
	# pivot = centre réel du logement : la rotation ne fait jamais sortir le studio de l'écran
	var mid := (hi + lo) * 0.5
	var pos := b.x * mid.x + b.y * mid.y
	return [s, pos]


func _fit(instant := false) -> void:
	var f := fit_view()
	max_size = f[0] * 1.35
	if instant:
		_kill()
		yaw_deg = 45.0
		size = f[0]
		position = f[1]
		_apply()
	else:
		focus(f[1], f[0], 0.6, 45.0)


func _apply() -> void:
	rotation_degrees.y = yaw_deg
	if pitch_node:
		pitch_node.rotation_degrees.x = pitch_deg
	if cam:
		cam.size = size
		# décalage vertical pour la zone utile (entre le HUD du haut et les onglets) :
		# appliqué à l'objectif, il ne déplace pas le pivot de rotation
		var vp := get_viewport().get_visible_rect().size
		cam.v_offset = -(hud_bottom - hud_top) * 0.5 * size * vp.y / maxf(1.0, vp.x)


func _set_yaw(v: float) -> void:
	yaw_deg = v
	_apply()


func _set_size(v: float) -> void:
	size = v
	_apply()


func rotate_step(dir: int) -> void:
	var target := snappedf(yaw_deg - 45.0, 90.0) + 45.0 + 90.0 * dir
	# recadrage pour la nouvelle orientation (pièces non carrées) : le studio reste centré
	var f := fit_view(target)
	focus(f[1], minf(size, f[0] * 1.05) if size < f[0] * 0.98 else f[0], 0.45, target)
	Sfx.play("whoosh")


func zoom_by(f: float) -> void:
	size = clampf(size * f, min_size, max_size)
	_apply()


## Recentre en douceur sur un point (et un niveau de zoom).
func focus(target: Vector3, new_size := -1.0, dur := 0.6, new_yaw := NAN) -> void:
	_kill()
	if new_size < 0.0:
		new_size = size
	var t := _clamp_pos(target)
	if UI.reduced_motion:
		dur = 0.01
	_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(self, "position", t, dur)
	_tw.tween_method(_set_size, size, clampf(new_size, min_size, max_size), dur)
	if not is_nan(new_yaw):
		var target_yaw := yaw_deg + wrapf(new_yaw - yaw_deg, -180.0, 180.0)
		_tw.tween_method(_set_yaw, yaw_deg, target_yaw, dur)


func recenter() -> void:
	_fit(false)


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
	position = _clamp_pos(position)


## Limites intelligentes : le point visé reste dans l'emprise du logement.
func _clamp_pos(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, bounds.position.x, bounds.end.x), clampf(p.y, -0.5, room_size.y), clampf(p.z, bounds.position.y, bounds.end.y))


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if _ext:
		if event is InputEventScreenDrag and event.index == 0:
			drag_hook.call("drag", event.position)
			return
		if event is InputEventScreenTouch and not event.pressed:
			_ext = false
			_touches.clear()
			drag_hook.call("release", event.position)
			return
		if event is InputEventScreenTouch and event.pressed:
			# deuxième doigt : on lâche l'objet et on passe au pincement
			_ext = false
			drag_hook.call("release", event.position)
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1 and drag_hook.is_valid() and drag_hook.call("press", event.position):
				_ext = true
				_kill()
				return
			if _touches.size() == 1:
				_press_pos = event.position
				_press_t = Time.get_ticks_msec() / 1000.0
				_moved = 0.0
				_kill()
			elif _touches.size() == 2:
				var ps: Array = _touches.values()
				_pinch_d = (ps[0] as Vector2).distance_to(ps[1])
				_twist_a = ((ps[1] as Vector2) - (ps[0] as Vector2)).angle()
		else:
			var was_single := _touches.size() == 1
			_touches.erase(event.index)
			# recentrage automatique quand on revient à la vue d'ensemble
			if _touches.is_empty() and _moved > 14.0 and size >= max_size / 1.35 * 0.97:
				recenter()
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
			# rotation à deux doigts
			var a := ((ps[1] as Vector2) - (ps[0] as Vector2)).angle()
			var da := wrapf(a - _twist_a, -PI, PI)
			if absf(da) < 0.5:
				_set_yaw(yaw_deg - rad_to_deg(da))
			_twist_a = a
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
