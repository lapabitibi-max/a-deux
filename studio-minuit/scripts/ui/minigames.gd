class_name Minigames
extends Control
## Mini-jeux facultatifs pendant la production (aucune pénalité si on les ignore) :
##  - "film" : Prise parfaite — toucher quand le curseur est dans la zone (3 essais).
##  - "edit" : Montage rythmé — toucher les plans qui s'allument (12 plans).

signal done(kind: String, score: float)

var kind := "film"
var sheet: Widgets.Sheet
var _t := 0.0
var _scores: Array[float] = []
var _area: Control
var _msg: Label
var _btn: Button
var _cursor := 0.0
var _zone := Vector2(0.42, 0.58)
var _running := true
# montage
var _tiles: Array[Button] = []
var _lit := -1
var _lit_t := 0.0
var _round := 0
var _hits := 0
const EDIT_ROUNDS := 12


func _init(k: String) -> void:
	kind = k


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet = Widgets.Sheet.new(Loc.t("mg_title_" + kind), false)
	sheet.closed.connect(queue_free)
	add_child(sheet)
	sheet.body.add_child(UI.para(Loc.t("mg_help_" + kind), UI.S, UI.LAVENDER))
	_msg = UI.title("", UI.XL, UI.GOLD)
	sheet.body.add_child(_msg)
	if kind == "film":
		_area = Control.new()
		_area.custom_minimum_size = Vector2(0, 120)
		_area.draw.connect(_draw_film)
		sheet.body.add_child(_area)
		_btn = UI.button(Loc.t("mg_action"), "pink", "video", UI.XL, 130)
		_btn.button_down.connect(_film_tap)
		sheet.footer.add_child(_btn)
		_zone = _new_zone()
	else:
		var g := UI.grid(3, 14, 14)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for i in 9:
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 150)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.focus_mode = Control.FOCUS_NONE
			_style_tile(b, false)
			b.button_down.connect(_edit_tap.bind(i))
			_tiles.append(b)
			g.add_child(b)
		sheet.body.add_child(g)
		_area = UI.bar(0.0, UI.TEAL, 22)
		sheet.body.add_child(_area)
		_next_tile()


func _new_zone() -> Vector2:
	var w := randf_range(0.12, 0.2)
	var c := randf_range(0.2, 0.8)
	return Vector2(c - w / 2.0, c + w / 2.0)


func _process(delta: float) -> void:
	if not _running:
		return
	_t += delta
	if kind == "film":
		var speed := 0.9 + _scores.size() * 0.35
		_cursor = 0.5 + 0.5 * sin(_t * speed * PI)
		_area.queue_redraw()
	else:
		_lit_t -= delta
		if _lit_t <= 0.0:
			_round += 1
			_next_tile()


func _draw_film() -> void:
	var s := _area.size
	var r := Rect2(Vector2(0, 30), Vector2(s.x, 60))
	_area.draw_style_box(UI.flat(Color(0, 0, 0, 0.35), 30), r)
	var z := Rect2(Vector2(r.position.x + _zone.x * r.size.x, r.position.y), Vector2((_zone.y - _zone.x) * r.size.x, r.size.y))
	_area.draw_style_box(UI.flat(Color("#60D85B"), 20), z)
	var mid := Rect2(Vector2(z.position.x + z.size.x * 0.35, r.position.y), Vector2(z.size.x * 0.3, r.size.y))
	_area.draw_style_box(UI.flat(Color("#FFD45C"), 14), mid)
	var x := r.position.x + _cursor * r.size.x
	_area.draw_rect(Rect2(Vector2(x - 6, 14), Vector2(12, 92)), Color.WHITE)
	for i in 3:
		var c := Color("#FF62D0") if i < _scores.size() else Color(1, 1, 1, 0.2)
		_area.draw_circle(Vector2(s.x / 2.0 - 40 + i * 40, 112), 9, c)


func _film_tap() -> void:
	if not _running:
		return
	var center := (_zone.x + _zone.y) / 2.0
	var half := (_zone.y - _zone.x) / 2.0
	var d := absf(_cursor - center)
	var sc := 0.0
	if d <= half * 0.3:
		sc = 1.0
		_feedback("mg_perfect", "sparkle")
	elif d <= half:
		sc = 0.75
		_feedback("mg_good", "pop")
	else:
		sc = clampf(0.45 - (d - half) * 1.5, 0.1, 0.45)
		_feedback("mg_miss", "error")
	_scores.append(sc)
	_zone = _new_zone()
	if _scores.size() >= 3:
		_finish()


func _feedback(key: String, snd: String) -> void:
	_msg.text = Loc.t(key)
	Sfx.play(snd)
	Sfx.haptic(25 if snd != "error" else 60, 0.5)
	UI.pop_in(_msg)


func _style_tile(b: Button, lit: bool) -> void:
	var col := Color("#FF62D0") if lit else Color("#3B2770")
	var s := UI.flat(col, 24, Color("#FFD45C") if lit else Color("#5A44A0"), 4 if lit else 2)
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.icon = UI.icon_tex("video") if lit else null
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _next_tile() -> void:
	if _lit >= 0:
		_style_tile(_tiles[_lit], false)
	if _round >= EDIT_ROUNDS:
		_finish()
		return
	(_area as ProgressBar).value = float(_round) / EDIT_ROUNDS
	var n := randi() % 9
	if n == _lit:
		n = (n + 4) % 9
	_lit = n
	_lit_t = maxf(0.55, 1.05 - _round * 0.04)
	_style_tile(_tiles[_lit], true)


func _edit_tap(i: int) -> void:
	if not _running:
		return
	if i == _lit:
		_hits += 1
		_feedback("mg_cut", "pop")
		_round += 1
		_next_tile()
	else:
		_feedback("mg_wrong", "error")


func _finish() -> void:
	_running = false
	var score := 0.0
	if kind == "film":
		for s in _scores:
			score += s
		score /= maxf(1.0, _scores.size())
	else:
		score = float(_hits) / EDIT_ROUNDS
	score = clampf(score, 0.3, 1.0)
	Game.set_minigame_score(kind, score)
	_msg.text = Loc.t("mg_result", {"p": int(round(score * 100))})
	Sfx.play("levelup" if score >= 0.9 else "chime")
	if _btn:
		_btn.disabled = true
	var ok := UI.button(Loc.t("mg_continue"), "gold", "check", UI.L, 96)
	ok.pressed.connect(func():
		done.emit(kind, score)
		sheet.close())
	sheet.footer.add_child(ok)
