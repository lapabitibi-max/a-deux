extends Control
## Première ouverture : accueil + 10 questions (une par écran) avec une scène 3D
## vivante au-dessus (personnage, chambre, Toby), barre de progression,
## transitions animées, sons et vibrations. Les réponses sont enregistrées au
## fil de l'eau (reprise possible) et restent modifiables dans le Profil.

signal finished

const STEPS := ["welcome", "channel", "pseudo", "age", "avatar", "creator", "personality", "dream", "room", "colors", "toby"]
const ANIM_FOR_TYPE := {"gaming": "game", "music": "sing", "vlog": "talk", "humor": "dance", "lifestyle": "wave",
	"tech": "think", "cooking": "eat", "animals": "play_pet", "travel": "wave", "fashion": "dance", "sport": "celebrate", "tutorial": "talk"}
const ANIM_FOR_PERS := {"creative": "think", "funny": "dance", "ambitious": "celebrate", "social": "wave",
	"mysterious": "idle_look", "calm": "idle", "energetic": "dance", "curious": "think", "kind": "wave"}

var step := 0
var prof: Dictionary
# scène 3D
var vpc: SubViewportContainer
var vp: SubViewport
var stage: Node3D
var cam: Camera3D
var av_group: Node3D
var avatar: Avatar
var toby: Toby
var room_prev: Room
var _cam_mode := ""
var _drag_rot := 0.0
var _auto_spin := 0.0
# interface
var card: PanelContainer
var content: VBoxContainer
var q_title: Label
var q_desc: Label
var scroll: ScrollContainer
var next_btn: Button
var back_btn: Button
var top_bar: HBoxContainer
var prog: ProgressBar
var step_lbl: Label
var welcome_box: VBoxContainer
var _name_edit: LineEdit
var _chips_box: HFlowContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	prof = Game.state.profile
	var bg := UI.gradient_rect(Color("#283B78"), Color("#0E1733"))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_build_stage()
	_build_ui()
	step = clampi(int(prof.get("onboarding_step", 0)), 0, STEPS.size() - 1)
	Sfx.music("theme_cosy", 1.5)
	_show_step(false)


# ============================================================ scène 3D
func _build_stage() -> void:
	vpc = SubViewportContainer.new()
	vpc.stretch = true
	vpc.anchor_right = 1.0
	vpc.anchor_bottom = 0.44
	vpc.offset_top = 96
	vpc.mouse_filter = Control.MOUSE_FILTER_STOP
	vpc.gui_input.connect(_on_stage_input)
	add_child(vpc)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#E4E0EE")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_hdr_threshold = 1.05
	we.environment = e
	stage.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 28, 0)
	l.light_energy = 1.05
	l.shadow_enabled = true
	stage.add_child(l)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.6, 2.0, -1.2)
	rim.light_color = Color("#FF8EBB")
	rim.light_energy = 1.4
	rim.omni_range = 5.0
	stage.add_child(rim)
	cam = Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	# groupe personnage : socle lumineux + avatar
	av_group = Node3D.new()
	stage.add_child(av_group)
	MK.add(av_group, MK.cyl_mesh(0.95, 1.05, 0.16, 48), MK.mat(Color("#4E488B"), "soft"), Vector3(0, -0.08, 0))
	MK.add(av_group, MK.torus_mesh(0.95, 1.0, 48, 6), MK.mat(Color("#FF8EBB"), "glow", 2.0), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, false)
	avatar = Avatar.new()
	av_group.add_child(avatar)
	avatar.build(prof.get("avatar", Game.default_avatar()))
	toby = Toby.new()
	av_group.add_child(toby)
	toby.build()
	toby.position = Vector3(0.78, 0, 0.12)
	toby.scale = Vector3.ONE * 0.85
	toby.rotation_degrees.y = -30
	toby.visible = false
	room_prev = Room.new()
	stage.add_child(room_prev)
	room_prev.position = Vector3(0, 0, -40)
	room_prev.build(Game.state)
	room_prev.set_phase("night")


func _set_cam(mode: String) -> void:
	if mode == _cam_mode:
		return
	_cam_mode = mode
	av_group.visible = mode != "room"
	room_prev.visible = mode == "room"
	if mode == "room":
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.size = 9.2
		var piv := room_prev.position + Vector3(0, 0.4, 0)
		var dir := Vector3(sin(deg_to_rad(45)) * cos(deg_to_rad(33)), sin(deg_to_rad(33)), cos(deg_to_rad(45)) * cos(deg_to_rad(33)))
		cam.position = piv + dir * 30.0
		cam.look_at(piv)
	else:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 30.0
		var target := Vector3(0.25 if mode == "toby" else 0.0, 0.66, 0)
		var from := Vector3(0.45 if mode == "toby" else 0.0, 1.05, 4.1 if mode == "avatar" else 4.3)
		if UI.reduced_motion or not is_inside_tree():
			cam.position = from
			cam.look_at(target)
		else:
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(t: float): _cam_lerp(cam.position, from, target, t), 0.0, 1.0, 0.5)


func _cam_lerp(a: Vector3, b: Vector3, target: Vector3, t: float) -> void:
	cam.position = a.lerp(b, t)
	cam.look_at(target)


func _on_stage_input(ev: InputEvent) -> void:
	if ev is InputEventScreenDrag and _cam_mode != "room":
		_drag_rot += ev.relative.x * 0.012
		_auto_spin = 2.5
	elif ev is InputEventScreenTouch and ev.pressed and ev.double_tap:
		_drag_rot = 0.0
	elif ev is InputEventScreenTouch and not ev.pressed and _cam_mode == "avatar":
		avatar.play(["wave", "dance", "celebrate", "surprise"][randi() % 4])
		get_tree().create_timer(2.2).timeout.connect(_avatar_idle)


func _process(delta: float) -> void:
	if room_prev and room_prev.visible:
		room_prev.rotation.y += delta * 0.12 if not UI.reduced_motion else 0.0
	if av_group and av_group.visible:
		if _auto_spin > 0.0:
			_auto_spin -= delta
		elif STEPS[step] == "avatar":
			_drag_rot = lerpf(_drag_rot, 0.0, delta * 1.5)
		avatar.rotation.y = _drag_rot


# ============================================================ interface
func _build_ui() -> void:
	# barre du haut : retour, progression, étape
	var topm := UI.margin(24, 24, 24, 0)
	topm.anchor_right = 1.0
	add_child(topm)
	top_bar = UI.hbox(16)
	topm.add_child(top_bar)
	back_btn = UI.icon_button("back", "dark", 68)
	back_btn.pressed.connect(_back)
	top_bar.add_child(back_btn)
	var pv := UI.vbox(6)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_lbl = UI.label("", UI.XS, UI.LAVENDER, "title")
	pv.add_child(step_lbl)
	prog = UI.bar(0.0, UI.PINK, 20)
	pv.add_child(prog)
	top_bar.add_child(pv)
	# carte de question
	card = PanelContainer.new()
	var cs := UI.flat(Color("#202C55"), 0)
	cs.corner_radius_top_left = 44
	cs.corner_radius_top_right = 44
	cs.content_margin_left = 30
	cs.content_margin_right = 30
	cs.content_margin_top = 30
	cs.content_margin_bottom = 30
	cs.shadow_color = Color(0.01, 0.03, 0.10, 0.5)
	cs.shadow_size = 24
	cs.border_width_top = 4
	cs.border_color = Color("#7269C2")
	card.add_theme_stylebox_override("panel", cs)
	card.anchor_top = 0.42
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	add_child(card)
	var v := UI.vbox(14)
	card.add_child(v)
	q_title = UI.title("", UI.XL, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	q_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(q_title)
	q_desc = UI.para("", UI.S, Color(UI.WHITE, 0.78))
	v.add_child(q_desc)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	content = UI.vbox(16)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	next_btn = UI.button(Loc.t("ob_next"), "pink", "chevron", UI.L, 96)
	next_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next_btn.pressed.connect(_next)
	v.add_child(next_btn)
	# écran d'accueil (sans carte)
	welcome_box = UI.vbox(18)
	welcome_box.anchor_top = 0.5
	welcome_box.anchor_right = 1.0
	welcome_box.anchor_bottom = 1.0
	welcome_box.offset_left = 40
	welcome_box.offset_right = -40
	welcome_box.offset_bottom = -60
	welcome_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(welcome_box)


func _clear_content() -> void:
	for c in content.get_children():
		c.queue_free()
	_name_edit = null


func _show_step(animate := true) -> void:
	var id: String = STEPS[step]
	prof.onboarding_step = step
	var is_welcome := id == "welcome"
	card.visible = not is_welcome
	top_bar.visible = not is_welcome
	welcome_box.visible = is_welcome
	toby.visible = id == "toby" or (prof.get("toby_adopted", false) and step > STEPS.find("toby"))
	prog.value = float(step) / float(STEPS.size() - 1)
	step_lbl.text = Loc.t("ob_step", {"n": step, "total": STEPS.size() - 1})
	vpc.anchor_bottom = 0.62 if is_welcome else 0.44
	if is_welcome:
		_build_welcome()
		_set_cam("room")
		return
	_clear_content()
	q_title.text = Loc.t("ob_q_" + id)
	q_desc.text = Loc.t("ob_d_" + id)
	next_btn.text = Loc.t("ob_next")
	match id:
		"channel": _step_name("channel_name", 24)
		"pseudo": _step_name("pseudo", 16)
		"age": _step_age()
		"avatar": _step_avatar()
		"creator": _step_multi("creator_types", DB.options.creator_types, 3, "cat_")
		"personality": _step_multi("personality", DB.options.personalities, 2, "")
		"dream": _step_single("dream", DB.options.dreams)
		"room": _step_room()
		"colors": _step_colors()
		"toby": _step_toby()
	_set_cam("room" if id in ["room", "colors"] else ("toby" if id == "toby" else "avatar"))
	_validate()
	if animate and not UI.reduced_motion:
		card.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.25)
		var base := card.position.y
		card.position.y = base + 60
		tw.tween_property(card, "position:y", base, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_welcome() -> void:
	UI.clear(welcome_box)
	var logo := UI.title("STUDIO MINUIT", 76, UI.WHITE)
	logo.add_theme_color_override("font_outline_color", Color("#7D6FF7"))
	logo.add_theme_constant_override("outline_size", 16)
	welcome_box.add_child(logo)
	var sub := UI.title("VLOG TYCOON", UI.L, UI.GOLD)
	welcome_box.add_child(sub)
	welcome_box.add_child(UI.para(Loc.t("ob_welcome_text"), UI.M, Color(UI.WHITE, 0.9), HORIZONTAL_ALIGNMENT_CENTER))
	welcome_box.add_child(UI.spacer(0, 20))
	var go := UI.button(Loc.t("ob_start"), "pink", "sparkle", UI.XL, 120)
	go.pressed.connect(_next)
	welcome_box.add_child(go)
	UI.pulse(go, 1.04, 1.6)
	var langs := UI.hbox(12)
	langs.alignment = BoxContainer.ALIGNMENT_CENTER
	for l in Loc.LANGS:
		var c := UI.chip(l.to_upper(), Loc.lang == l, "primary")
		c.pressed.connect(func():
			Loc.set_lang(l)
			Game.state.settings.lang = l
			_build_welcome())
		langs.add_child(c)
	welcome_box.add_child(langs)
	welcome_box.add_child(UI.para(Loc.t("ob_privacy"), UI.XS, Color(UI.WHITE, 0.6), HORIZONTAL_ALIGNMENT_CENTER))
	for i in welcome_box.get_child_count():
		UI.pop_in(welcome_box.get_child(i), 0.08 * i)


# ------------------------------------------------------------ étapes
func _step_name(key: String, max_len: int) -> void:
	_name_edit = LineEdit.new()
	_name_edit.text_submitted.connect(func(_t: String): _name_edit.release_focus())
	_name_edit.max_length = max_len
	_name_edit.placeholder_text = Loc.t("ob_ph_" + key)
	_name_edit.text = str(prof.get(key, ""))
	_name_edit.custom_minimum_size.y = 96
	_name_edit.text_changed.connect(func(_t): _validate())
	_name_edit.text_submitted.connect(_on_submit)
	content.add_child(_name_edit)
	var hint := UI.label("", UI.XS, UI.LAVENDER)
	hint.name = "Hint"
	content.add_child(hint)
	var h := UI.hbox(10)
	h.add_child(UI.label(Loc.t("ob_ideas"), UI.S, UI.LAVENDER, "title"))
	h.add_child(UI.spacer(0, 0, true))
	var dice := UI.icon_button("dice", "gold", 64)
	dice.pressed.connect(_reroll.bind(key))
	h.add_child(dice)
	content.add_child(h)
	_chips_box = HFlowContainer.new()
	_chips_box.add_theme_constant_override("h_separation", 10)
	_chips_box.add_theme_constant_override("v_separation", 10)
	content.add_child(_chips_box)
	_fill_ideas(key)


func _avatar_idle() -> void:
	if is_instance_valid(avatar):
		avatar.play("idle")


func _on_submit(_t: String) -> void:
	if not next_btn.disabled:
		_next()


func _reroll(key: String) -> void:
	_fill_ideas(key)
	Sfx.play("sparkle")


func _fill_ideas(key: String) -> void:
	UI.clear(_chips_box)
	var ideas: Dictionary = DB.options.name_ideas
	var out: Array[String] = []
	for i in 6:
		var s := ""
		if key == "channel_name":
			var a: Array = ideas.channel_a if Loc.lang == "fr" else ideas.channel_en_a
			var b: Array = ideas.channel_b if Loc.lang == "fr" else ideas.channel_en_b
			s = "%s %s" % [a[randi() % a.size()], b[randi() % b.size()]]
			if prof.pseudo != "" and randf() < 0.3:
				s = (("%s Studio" % prof.pseudo) if randf() < 0.5 else ("Planète %s" % prof.pseudo)) if Loc.lang == "fr" else ("%s Studio" % prof.pseudo)
		else:
			var p: Array = ideas.pseudo
			s = str(p[randi() % p.size()])
		if not s in out:
			out.append(s)
	for s in out:
		var c := UI.chip(s)
		c.toggle_mode = false
		c.pressed.connect(func():
			_name_edit.text = s
			_validate())
		_chips_box.add_child(c)


## Refuse liens, adresses et caractères spéciaux : aucune donnée réelle.
static func clean_name(s: String) -> Dictionary:
	var t := s.strip_edges()
	if t.length() < 2:
		return {"ok": false, "why": "ob_err_short"}
	var low := t.to_lower()
	if "@" in t or "http" in low or "www." in low or ".com" in low:
		return {"ok": false, "why": "ob_err_link"}
	var digits := 0
	for ch in t:
		if ch >= "0" and ch <= "9":
			digits += 1
	if digits >= 6:
		return {"ok": false, "why": "ob_err_digits"}
	return {"ok": true, "value": t}


func _step_age() -> void:
	var a: Dictionary = DB.options.age
	var box := UI.vbox(18)
	var row := UI.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var minus := UI.icon_button("back", "dark", 90)
	var plus := UI.icon_button("plus", "dark", 90)
	var val := UI.title(str(prof.age), 96, UI.GOLD)
	val.custom_minimum_size.x = 200
	row.add_child(minus)
	row.add_child(val)
	row.add_child(plus)
	box.add_child(row)
	var sl := HSlider.new()
	sl.min_value = float(a.min)
	sl.max_value = float(a.max)
	sl.step = 1
	sl.value = float(prof.age)
	sl.custom_minimum_size.y = 64
	box.add_child(sl)
	var info := UI.card(Color("#2E3E70"), 26, 20)
	var iv := UI.vbox(6)
	var bl := UI.label("", UI.M, UI.WHITE, "title_bold")
	var bd := UI.para("", UI.S, UI.LAVENDER)
	iv.add_child(bl)
	iv.add_child(bd)
	info.add_child(iv)
	box.add_child(info)
	content.add_child(box)
	var refresh := func():
		var br := DB.age_bracket(int(prof.age))
		val.text = str(prof.age)
		bl.text = Loc.n(br.get("label", {}))
		bd.text = Loc.t("ob_age_bonus", {"bonus": Loc.n(br.get("desc", {}))})
	refresh.call()
	sl.value_changed.connect(func(v: float):
		prof.age = int(v)
		Sfx.play("tap")
		refresh.call())
	minus.pressed.connect(func(): sl.value = maxf(sl.min_value, sl.value - 1))
	plus.pressed.connect(func(): sl.value = minf(sl.max_value, sl.value + 1))


func _step_avatar() -> void:
	var ed := AvatarEditor.new(prof.get("avatar", Game.default_avatar()))
	ed.changed.connect(func(av: Dictionary):
		prof.avatar = av.duplicate(true)
		avatar.build(prof.avatar)
		avatar.play("wave")
		get_tree().create_timer(1.6).timeout.connect(_avatar_idle))
	content.add_child(ed)


func _step_multi(key: String, items: Array, max_sel: int, icon_prefix: String) -> void:
	var sel: Array = prof.get(key, [])
	content.add_child(UI.label(Loc.t("ob_pick_up_to", {"n": max_sel}), UI.XS, UI.LAVENDER))
	var g := UI.grid(3, 12, 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cards: Array[Button] = []
	for it in items:
		var ic := str(it.get("icon", icon_prefix + str(it.id)))
		var desc := Loc.n(it.get("desc", {}))
		var c := UI.choice_card(ic, Loc.n(it.name), desc if key != "creator_types" else "")
		c.button_pressed = it.id in sel
		c.toggled.connect(func(on: bool):
			var cur: Array = prof.get(key, [])
			if on and not it.id in cur:
				if cur.size() >= max_sel:
					cur.pop_front()
				cur.append(it.id)
			elif not on:
				cur.erase(it.id)
			prof[key] = cur
			for cc in cards:
				cc.set_pressed_no_signal(cc.get_meta("id") in cur)
			_react(key, it.id if on else "")
			_validate())
		c.set_meta("id", it.id)
		cards.append(c)
		g.add_child(c)
	content.add_child(g)


func _step_single(key: String, items: Array) -> void:
	var g := UI.grid(2, 12, 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cards: Array[Button] = []
	for it in items:
		var c := UI.choice_card(str(it.icon), Loc.n(it.name), Loc.n(it.get("desc", {})))
		c.button_pressed = str(prof.get(key, "")) == str(it.id)
		c.set_meta("id", it.id)
		c.toggled.connect(func(on: bool):
			if on:
				prof[key] = it.id
				_react(key, it.id)
			for cc in cards:
				cc.set_pressed_no_signal(str(prof.get(key, "")) == str(cc.get_meta("id")))
			_validate())
		cards.append(c)
		g.add_child(c)
	content.add_child(g)


func _step_room() -> void:
	_step_single("room_style", DB.options.room_styles)


func _step_colors() -> void:
	for key in ["color_primary", "color_accent"]:
		content.add_child(UI.label(Loc.t("ob_" + key), UI.M, UI.WHITE, "title"))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 12)
		for pal in DB.options.palettes:
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(96, 96)
			var sel := str(prof.get(key, "")).to_lower() == str(pal.color).to_lower()
			var st := UI.flat(Color(str(pal.color)), 48, UI.GOLD if sel else Color(1, 1, 1, 0.3), 7 if sel else 3)
			for s in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(s, st)
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			b.tooltip_text = Loc.n(pal.name)
			UI.press_fx(b, "select")
			b.pressed.connect(func():
				prof[key] = str(pal.color)
				_refresh_room()
				_clear_content()
				_step_colors())
			flow.add_child(b)
		content.add_child(flow)
	var note := UI.para(Loc.t("ob_colors_note"), UI.XS, UI.LAVENDER)
	content.add_child(note)


func _step_toby() -> void:
	toby.visible = true
	toby.play("wag")
	var adopted: bool = prof.get("toby_adopted", false)
	var row := UI.hbox(12)
	for acc in ["harness_vest", "bandana", "collar", "vest", "harness"]:
		var c := UI.chip(Loc.t("ob_toby_" + acc), str(Game.state.toby.accessory) == acc)
		c.pressed.connect(func():
			Game.state.toby.accessory = acc
			toby.build(acc, Color(str(prof.color_accent)))
			toby.play("jump")
			Sfx.play("yip")
			_clear_content()
			_step_toby())
		row.add_child(c)
	content.add_child(row)
	if adopted:
		var done := UI.card(Color("#2E3E70"), 26, 20)
		var h := UI.hbox(14)
		h.add_child(UI.icon("heart", 56))
		h.add_child(UI.para(Loc.t("ob_toby_done"), UI.M, UI.WHITE))
		done.add_child(h)
		content.add_child(done)
		next_btn.text = Loc.t("ob_finish")
	else:
		var adopt := UI.button(Loc.t("ob_toby_adopt"), "gold", "paw", UI.L, 104)
		adopt.pressed.connect(func():
			prof.toby_adopted = true
			Sfx.play("yip")
			Sfx.haptic(40, 0.6)
			toby.play("jump")
			avatar.play("play_pet")
			_clear_content()
			_step_toby())
		content.add_child(adopt)
		UI.pulse(adopt, 1.04, 1.4)
		next_btn.text = Loc.t("ob_later")


## Réaction du personnage aux choix (animation, couleur de la pièce).
func _react(key: String, id) -> void:
	if id == null or str(id) == "":
		return
	match key:
		"creator_types":
			avatar.play(ANIM_FOR_TYPE.get(str(id), "wave"))
		"personality":
			avatar.play(ANIM_FOR_PERS.get(str(id), "wave"))
		"dream":
			avatar.play("celebrate")
			Sfx.play("sparkle")
		"room_style":
			_refresh_room()


func _refresh_room() -> void:
	room_prev.build(Game.state)
	room_prev.set_phase("night")
	if toby.visible:
		toby.build(str(Game.state.toby.accessory), Color(str(prof.color_accent)))


func _validate() -> void:
	var id: String = STEPS[step]
	var ok := true
	match id:
		"channel", "pseudo":
			var r := clean_name(_name_edit.text if _name_edit else "")
			ok = r.ok
			var hint: Label = content.get_node_or_null("Hint")
			if hint:
				hint.text = "" if ok or (_name_edit and _name_edit.text.strip_edges() == "") else Loc.t(r.why)
				hint.add_theme_color_override("font_color", UI.RED)
		"creator":
			ok = (prof.get("creator_types", []) as Array).size() >= 1
		"personality":
			ok = (prof.get("personality", []) as Array).size() >= 1
		"dream":
			ok = str(prof.get("dream", "")) != ""
	next_btn.disabled = not ok


# ------------------------------------------------------------ navigation
func _next() -> void:
	var id: String = STEPS[step]
	if id in ["channel", "pseudo"]:
		var r := clean_name(_name_edit.text)
		if not r.ok:
			Sfx.play("error")
			return
		prof[("channel_name" if id == "channel" else "pseudo")] = r.value
	Sfx.play("whoosh")
	Sfx.haptic(18, 0.4)
	Game.mark_dirty()
	if step >= STEPS.size() - 1:
		_finish()
		return
	step += 1
	_show_step()
	Game.save_game()


func _back() -> void:
	if step <= 0:
		return
	step -= 1
	Sfx.play("back")
	_show_step()


func _finish() -> void:
	prof.onboarding_step = STEPS.size()
	if prof.get("toby_adopted", false):
		Game.state.toby.happiness = 90.0
	Game.save_game()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.5 if not UI.reduced_motion else 0.05)
	tw.tween_callback(func(): finished.emit())
