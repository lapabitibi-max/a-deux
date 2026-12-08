class_name AvatarEditor
extends VBoxContainer
## Éditeur d'avatar complet : catégories (corps, visage, cheveux, tenue,
## accessoires), options en puces et nuanciers, bouton aléatoire.
## Émet `changed(avatar)` à chaque modification (aperçu 3D en direct).

signal changed(avatar: Dictionary)

const TABS := [
	["body", "ae_tab_body", [["body", "opt"], ["skin", "color"]]],
	["face", "ae_tab_face", [["face", "opt"], ["eye_shape", "opt"], ["eyes", "color"], ["brows", "opt"], ["nose", "opt"], ["mouth", "opt"], ["extra", "opt"]]],
	["hair", "ae_tab_hair", [["hair", "opt"], ["hair_color", "color"]]],
	["outfit", "ae_tab_outfit", [["top", "opt"], ["top_color", "color"], ["bottom", "opt"], ["bottom_color", "color"], ["shoes", "opt"], ["shoes_color", "color"]]],
	["acc", "ae_tab_acc", [["glasses", "opt"], ["hat", "opt"], ["accent_color", "color"]]],
]

var avatar: Dictionary = {}
var _tab := 0
var _tabs_box: HBoxContainer
var _content: VBoxContainer


func _init(start: Dictionary = {}) -> void:
	avatar = start.duplicate(true) if not start.is_empty() else Game.default_avatar()
	add_theme_constant_override("separation", 14)


func _ready() -> void:
	var top := UI.hbox(10)
	_tabs_box = UI.hbox(8)
	_tabs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size.y = 70
	sc.add_child(_tabs_box)
	top.add_child(sc)
	var dice := UI.icon_button("dice", "gold", 70)
	dice.pressed.connect(randomize_all)
	top.add_child(dice)
	add_child(top)
	_content = UI.vbox(12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_content)
	_build_tabs()
	_build_content()


func _build_tabs() -> void:
	UI.clear(_tabs_box)
	for i in TABS.size():
		var c := UI.chip(Loc.t(TABS[i][1]), i == _tab, "primary")
		c.pressed.connect(_on_tab.bind(i))
		_tabs_box.add_child(c)


func _on_tab(i: int) -> void:
	_tab = i
	_build_tabs()
	_build_content()


func _build_content() -> void:
	UI.clear(_content)
	for field in TABS[_tab][2]:
		var key: String = field[0]
		var kind: String = field[1]
		_content.add_child(UI.label(Loc.t("ae_" + key), UI.S, UI.LAVENDER, "title"))
		if kind == "color":
			_content.add_child(_swatches(key))
		else:
			_content.add_child(_options(key))


func _options(key: String) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	var opts: Array = DB.options.avatar.get(key, [])
	for o in opts:
		var c := UI.chip(Loc.t("av_" + key + "_" + str(o)), str(avatar.get(key, "")) == str(o))
		c.pressed.connect(_set_opt.bind(key, str(o)))
		flow.add_child(c)
	return flow


func _swatches(key: String) -> Control:
	var src := key
	if key in ["top_color", "bottom_color", "shoes_color", "accent_color"]:
		src = "clothes_colors"
	var cols: Array = DB.options.avatar.get(src, [])
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	for i in cols.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(64, 64)
		var sel := int(avatar.get(key, 0)) == i
		var st := UI.flat(Color(str(cols[i])), 32, UI.GOLD if sel else Color(1, 1, 1, 0.35), 5 if sel else 2)
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(s, st)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.tooltip_text = str(cols[i])
		UI.press_fx(b, "select")
		b.pressed.connect(_set_opt.bind(key, i))
		flow.add_child(b)
	return flow


func _set_opt(key: String, value) -> void:
	avatar[key] = value
	_build_content()
	changed.emit(avatar)


func randomize_all() -> void:
	var o: Dictionary = DB.options.avatar
	for k in ["body", "face", "eye_shape", "brows", "nose", "mouth", "hair", "top", "bottom", "shoes"]:
		var a: Array = o.get(k, [])
		if a.size() > 0:
			avatar[k] = str(a[randi() % a.size()])
	for k in ["glasses", "hat", "extra"]:
		var a: Array = o.get(k, [])
		avatar[k] = "none" if randf() < 0.55 else str(a[randi() % a.size()])
	avatar.skin = randi() % (o.skin as Array).size()
	avatar.eyes = randi() % (o.eyes as Array).size()
	avatar.hair_color = randi() % (o.hair_color as Array).size()
	var cc := (o.clothes_colors as Array).size()
	avatar.top_color = randi() % cc
	avatar.bottom_color = randi() % cc
	avatar.shoes_color = randi() % cc
	avatar.accent_color = randi() % cc
	Sfx.play("sparkle")
	_build_content()
	changed.emit(avatar)
