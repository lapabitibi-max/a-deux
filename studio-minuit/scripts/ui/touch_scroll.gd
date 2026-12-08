class_name TouchScroll
extends Node
## Défilement tactile fluide partout : on peut faire glisser une liste même en
## commençant le geste sur un bouton, une carte ou un texte, avec inertie.
## Un glissé ne déclenche jamais le bouton sous le doigt.

const THRESHOLD := 12.0
var _down := false
var _dragging := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _sc: ScrollContainer
var _coast: ScrollContainer
var _axis := 1
var _pos := Vector2.ZERO
var _vel := 0.0
var _inject := false     # vrai pendant l'envoi de nos propres événements


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node)
	for sc in get_tree().root.find_children("*", "ScrollContainer", true, false):
		_on_node(sc)


## Le glissé natif de Godot ne marche que sur les zones vides : on le remplace.
func _on_node(n: Node) -> void:
	if n is ScrollContainer:
		(n as ScrollContainer).scroll_deadzone = 100000


func _input(e: InputEvent) -> void:
	if _inject:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down = true
			_dragging = false
			_start = e.position
			_last = e.position
			_sc = null
			_coast = null
			_vel = 0.0
		else:
			_down = false
			if _dragging:
				_dragging = false
				get_viewport().set_input_as_handled()
				# relâche hors écran : le bouton sous le doigt ne se déclenche pas
				var r := e.duplicate() as InputEventMouseButton
				r.position = Vector2(-99999, -99999)
				r.global_position = r.position
				_inject = true
				get_viewport().push_input(r)
				_inject = false
				if absf(_vel) > 60.0:
					_coast = _sc
	elif e is InputEventMouseMotion and _down:
		if not _dragging:
			var tot: Vector2 = e.position - _start
			if tot.length() < THRESHOLD:
				return
			_axis = 1 if absf(tot.y) >= absf(tot.x) else 0
			_sc = _find(_start, _axis)
			if _sc == null:
				_down = false
				return
			_dragging = true
			_pos = Vector2(_sc.scroll_horizontal, _sc.scroll_vertical)
			# le bouton sous le doigt doit savoir que le doigt l'a quitté,
			# sinon il se déclencherait au relâchement (achat involontaire)
			var away := InputEventMouseMotion.new()
			away.button_mask = MOUSE_BUTTON_MASK_LEFT
			away.position = Vector2(-99999, -99999)
			away.global_position = away.position
			_inject = true
			get_viewport().push_input(away)
			_inject = false
		var d: Vector2 = e.position - _last
		_last = e.position
		var dd := d.y if _axis == 1 else d.x
		_move(_sc, dd)
		var v: float = (e as InputEventMouseMotion).velocity.y if _axis == 1 else (e as InputEventMouseMotion).velocity.x
		_vel = lerpf(_vel, v, 0.5)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _coast == null or _down:
		return
	if not is_instance_valid(_coast) or not _coast.is_visible_in_tree() or absf(_vel) < 25.0:
		_coast = null
		return
	_move(_coast, _vel * delta)
	_vel *= exp(-3.2 * delta)


func _move(sc: ScrollContainer, d: float) -> void:
	if not is_instance_valid(sc):
		return
	var bar: ScrollBar = sc.get_v_scroll_bar() if _axis == 1 else sc.get_h_scroll_bar()
	var mx := maxf(0.0, bar.max_value - bar.page)
	if _axis == 1:
		_pos.y = clampf(_pos.y - d, 0.0, mx)
		sc.scroll_vertical = int(_pos.y)
	else:
		_pos.x = clampf(_pos.x - d, 0.0, mx)
		sc.scroll_horizontal = int(_pos.x)
	if (_pos.y if _axis == 1 else _pos.x) <= 0.0 or (_pos.y if _axis == 1 else _pos.x) >= mx:
		if not _down:
			_vel = 0.0


func _can(sc: ScrollContainer, axis: int) -> bool:
	if not sc.is_visible_in_tree():
		return false
	if axis == 1 and sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	if axis == 0 and sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	var bar: ScrollBar = sc.get_v_scroll_bar() if axis == 1 else sc.get_h_scroll_bar()
	return bar.max_value - bar.page > 1.0


## Liste défilante sous le doigt : d'abord les parents du contrôle touché,
## sinon la liste visible la plus « au-dessus » qui contient le point.
func _find(p: Vector2, axis: int) -> ScrollContainer:
	var vp := get_viewport()
	if vp.has_method("gui_get_hovered_control"):
		var c: Node = vp.call("gui_get_hovered_control")
		if c != null:
			while c != null:
				if c.has_meta("no_scroll"):
					return null      # zone 3D manipulable (aperçu de logement)
				if c is ScrollContainer and _can(c, axis):
					return c
				c = c.get_parent()
			return null
	var best: ScrollContainer = null
	for n in get_tree().root.find_children("*", "ScrollContainer", true, false):
		var sc := n as ScrollContainer
		if _can(sc, axis) and sc.get_global_rect().has_point(p):
			if best == null or sc.is_greater_than(best):
				best = sc
	return best
