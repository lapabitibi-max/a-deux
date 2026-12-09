extends Control
## Onglet « Profil » : aperçu 3D du personnage, modification de l'avatar et de
## toutes les réponses de l'accueil, trophées, réglages (audio, accessibilité,
## langue, qualité, ambiance), sauvegarde (export / import), tutoriel,
## réinitialisation, crédits.

signal profile_edited
signal replay_tutorial

var _vp: SubViewport
var _av: Avatar
var _box: VBoxContainer
var _main: Node
var edit_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main = get_tree().root.get_node_or_null("Main")
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var m := UI.margin(24, 20, 24, 40)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(m)
	_box = UI.vbox(16)
	m.add_child(_box)
	rebuild()


func rebuild() -> void:
	UI.clear(_box)
	var p: Dictionary = Game.state.profile
	var res: Dictionary = Game.state.res
	# aperçu 3D
	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.custom_minimum_size = Vector2(0, 420)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	vpc.add_child(_vp)
	var root := Node3D.new()
	_vp.add_child(root)
	var cam := Camera3D.new()
	cam.fov = 32
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.0, 3.3), Vector3(0, 0.72, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 25, 0)
	root.add_child(l)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#E4E0EE")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	root.add_child(we)
	MK.add(root, MK.cyl_mesh(0.85, 0.95, 0.12, 40), MK.mat(Color(str(p.color_primary)).darkened(0.3), "soft"), Vector3(0, -0.06, 0))
	_av = Avatar.new()
	root.add_child(_av)
	_av.build(p.avatar)
	_av.play("wave")
	vpc.gui_input.connect(func(ev):
		if ev is InputEventScreenDrag:
			_av.rotation.y += ev.relative.x * 0.012)
	_box.add_child(vpc)
	var name_l := UI.title(str(p.pseudo), UI.XL, UI.WHITE)
	_box.add_child(name_l)
	var ch := DB.chapter_for(int(res.level))
	_box.add_child(UI.label(Loc.t("pf_level_line", {"n": int(res.level), "c": Loc.n(ch.get("name", {}))}), UI.S, UI.GOLD, "title", HORIZONTAL_ALIGNMENT_CENTER))
	var xpb := UI.bar(float(res.xp) / float(Sim.xp_needed(int(res.level))), UI.GOLD, 18)
	_box.add_child(xpb)
	_box.add_child(UI.label(Loc.t("pf_xp", {"a": int(res.xp), "b": Sim.xp_needed(int(res.level))}), UI.XS, UI.LAVENDER, "body", HORIZONTAL_ALIGNMENT_CENTER))
	# actions principales
	var g := UI.grid(2, 12, 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for spec in [["pf_edit_avatar", "edit", _edit_avatar], ["pf_answers", "profile", _edit_answers],
			["pf_trophies", "trophy", _trophies], ["pf_settings", "settings", _settings],
			["pf_save", "check", _save_tools], ["pf_tutorial", "sparkle", func(): replay_tutorial.emit()]]:
		var b := UI.button(Loc.t(spec[0]), "primary", spec[1], UI.S, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(spec[2])
		if spec[0] == "pf_edit_avatar":
			edit_btn = b
		g.add_child(b)
	_box.add_child(g)
	_box.add_child(UI.spacer(0, 10))
	var credits := UI.button(Loc.t("pf_credits"), "ghost", "star", UI.S, 80)
	credits.pressed.connect(_credits)
	_box.add_child(credits)
	var reset := UI.button(Loc.t("pf_reset"), "danger", "close", UI.S, 80)
	reset.pressed.connect(_reset)
	_box.add_child(reset)
	_box.add_child(UI.para(Loc.t("pf_privacy"), UI.XS, UI.LAVENDER, HORIZONTAL_ALIGNMENT_CENTER))


func _sheet(title_key: String, full := true) -> Widgets.Sheet:
	var sh := Widgets.Sheet.new(Loc.t(title_key), full)
	_main.add_modal(sh)
	return sh


# ------------------------------------------------------------ avatar
func _edit_avatar() -> void:
	var sh := _sheet("pf_edit_avatar")
	var edited := [false]
	# l'aperçu 3D du profil reste visible au-dessus de l'éditeur
	sh.set_fixed_top(0.4)
	var ed := AvatarEditor.new(Game.state.profile.avatar)
	ed.changed.connect(func(av: Dictionary):
		Game.set_profile("avatar", av.duplicate(true))
		edited[0] = true
		_av.build(av)
		_av.play("wave"))
	sh.body.add_child(ed)
	sh.closed.connect(func():
		if edited[0]:
			Game.bump("avatar_edits")
		profile_edited.emit())


# ------------------------------------------------------------ réponses
func _edit_answers() -> void:
	var sh := _sheet("pf_answers")
	var p: Dictionary = Game.state.profile
	for key in ["channel_name", "pseudo"]:
		sh.body.add_child(UI.label(Loc.t("pf_f_" + key), UI.S, UI.LAVENDER, "title"))
		var le := LineEdit.new()
		le.text_submitted.connect(func(_t: String): le.release_focus())
		le.text = str(p[key])
		le.max_length = 24 if key == "channel_name" else 16
		var err := UI.label("", UI.XS, UI.RED)
		le.text_changed.connect(func(t: String):
			var r = load("res://scripts/ui/onboarding.gd").clean_name(t)
			if r.ok:
				Game.set_profile(key, r.value)
				err.text = ""
			else:
				err.text = Loc.t(r.why))
		sh.body.add_child(le)
		sh.body.add_child(err)
	# âge fictif
	sh.body.add_child(UI.label(Loc.t("pf_f_age"), UI.S, UI.LAVENDER, "title"))
	var ah := UI.hbox(12)
	var sl := HSlider.new()
	sl.min_value = float(DB.options.age.min)
	sl.max_value = float(DB.options.age.max)
	sl.step = 1
	sl.value = float(p.age)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size.y = 60
	var al := UI.label(str(p.age), UI.L, UI.GOLD, "title_bold")
	sl.value_changed.connect(func(v: float):
		Game.set_profile("age", int(v))
		al.text = str(int(v)))
	ah.add_child(sl)
	ah.add_child(al)
	sh.body.add_child(ah)
	_multi(sh.body, "creator_types", DB.options.creator_types, 3)
	_multi(sh.body, "personality", DB.options.personalities, 2)
	_single(sh.body, "dream", DB.options.dreams)
	_single(sh.body, "room_style", DB.options.room_styles)
	for key in ["color_primary", "color_accent"]:
		sh.body.add_child(UI.label(Loc.t("ob_" + key), UI.S, UI.LAVENDER, "title"))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		for pal in DB.options.palettes:
			var b := UI.chip(Loc.n(pal.name), str(p[key]).to_lower() == str(pal.color).to_lower())
			b.add_theme_color_override("font_color", Color(str(pal.color)).lightened(0.3))
			b.pressed.connect(func():
				Game.set_profile(key, str(pal.color))
				for c in flow.get_children():
					c.set_pressed_no_signal(c == b))
			flow.add_child(b)
		sh.body.add_child(flow)
	if not p.toby_adopted:
		var adopt := UI.button(Loc.t("ob_toby_adopt"), "gold", "paw", UI.M, 96)
		adopt.pressed.connect(func():
			Game.adopt_toby()
			adopt.queue_free())
		sh.body.add_child(adopt)
	sh.body.add_child(UI.para(Loc.t("pf_answers_note"), UI.XS, UI.LAVENDER))
	sh.closed.connect(func():
		profile_edited.emit()
		rebuild())


func _multi(parent: Control, key: String, items: Array, max_sel: int) -> void:
	parent.add_child(UI.label(Loc.t("pf_f_" + key), UI.S, UI.LAVENDER, "title"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	for it in items:
		var c := UI.chip(Loc.n(it.name), it.id in Game.state.profile[key])
		c.set_meta("id", it.id)
		c.toggled.connect(func(on: bool):
			var cur: Array = Game.state.profile[key]
			if on and not it.id in cur:
				if cur.size() >= max_sel:
					cur.pop_front()
				cur.append(it.id)
			elif not on and cur.size() > 1:
				cur.erase(it.id)
			Game.set_profile(key, cur)
			for ch in flow.get_children():
				ch.set_pressed_no_signal(ch.get_meta("id") in cur))
		flow.add_child(c)
	parent.add_child(flow)


func _single(parent: Control, key: String, items: Array) -> void:
	parent.add_child(UI.label(Loc.t("pf_f_" + key), UI.S, UI.LAVENDER, "title"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	for it in items:
		var c := UI.chip(Loc.n(it.name), str(Game.state.profile[key]) == str(it.id))
		c.set_meta("id", it.id)
		c.pressed.connect(func():
			Game.set_profile(key, it.id)
			for ch in flow.get_children():
				ch.set_pressed_no_signal(str(ch.get_meta("id")) == str(it.id)))
		flow.add_child(c)
	parent.add_child(flow)


# ------------------------------------------------------------ trophées
func _trophies() -> void:
	var sh := _sheet("pf_trophies")
	var won: Array = Game.state.trophies
	for t in DB.progression.trophies:
		var ok: bool = t.id in won
		var c := UI.card(Color("#2E3E70") if ok else Color("#232A40"), 24, 18, Color(str(t.color)) if ok else Color("#384160"), 3)
		var h := UI.hbox(14)
		var ic := UI.icon("trophy", 72)
		ic.modulate = Color(str(t.color)) if ok else Color(1, 1, 1, 0.25)
		h.add_child(ic)
		var v := UI.vbox(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UI.label(Loc.n(t.name), UI.S, UI.WHITE if ok else Color(1, 1, 1, 0.55), "title_bold"))
		var sub := Loc.t("pf_trophy_won") if ok else Loc.t("pf_trophy_goal", {"n": Loc.num(float(t.subs)), "r": Loc.num(float(t.reward))})
		v.add_child(UI.label(sub, UI.XS, UI.GOLD if ok else UI.LAVENDER))
		if not ok:
			v.add_child(UI.bar(clampf(float(Game.state.res.subs) / float(t.subs), 0.0, 1.0), Color(str(t.color)), 14))
		h.add_child(v)
		c.add_child(h)
		sh.body.add_child(c)


# ------------------------------------------------------------ réglages
func _settings() -> void:
	var sh := _sheet("pf_settings")
	var s: Dictionary = Game.state.settings
	for key in ["music", "sfx", "ambience"]:
		var h := UI.hbox(12)
		h.add_child(UI.icon({"music": "music", "sfx": "sound", "ambience": "light"}[key], 44))
		var l := UI.label(Loc.t("set_" + key), UI.S, UI.WHITE, "title")
		l.custom_minimum_size.x = 210
		h.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(s[key])
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size.y = 60
		sl.value_changed.connect(func(v: float):
			s[key] = v
			Game.apply_settings())
		h.add_child(sl)
		sh.body.add_child(h)
	for key in ["vibration", "reduced_motion"]:
		var c := UI.chip(Loc.t("set_" + key), bool(s[key]), "green")
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.toggled.connect(func(on: bool):
			s[key] = on
			UI.reduced_motion = bool(s.reduced_motion)
			Game.apply_settings())
		sh.body.add_child(c)
	_choice_row(sh.body, "set_text", "text_scale", [0.9, 1.0, 1.15, 1.3], ["S", "M", "L", "XL"])
	_choice_row(sh.body, "set_lang", "lang", ["fr", "en"], ["Français", "English"])
	_choice_row(sh.body, "set_quality", "quality", ["low", "medium", "high"], [Loc.t("q_low"), Loc.t("q_medium"), Loc.t("q_high")])
	_choice_row(sh.body, "set_ambiance", "ambiance", ["auto", "day", "sunset", "night"], [Loc.t("amb_auto"), Loc.t("amb_day"), Loc.t("amb_sunset"), Loc.t("amb_night")])
	_owner_tools(sh.body)
	sh.body.add_child(UI.para(Loc.t("set_note"), UI.XS, UI.LAVENDER))
	sh.closed.connect(_settings_closed)


func _settings_closed() -> void:
	if _main:
		_main.settings_changed()


func _choice_row(parent: Control, title_key: String, key: String, values: Array, labels: Array) -> void:
	var s: Dictionary = Game.state.settings
	parent.add_child(UI.label(Loc.t(title_key), UI.S, UI.LAVENDER, "title"))
	var h := UI.hbox(8)
	for i in values.size():
		var c := UI.chip(str(labels[i]), str(s.get(key, "")) == str(values[i]), "primary")
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.pressed.connect(func():
			s[key] = values[i]
			for ch in h.get_children():
				ch.set_pressed_no_signal(ch == c)
			Game.apply_settings())
		h.add_child(c)
	parent.add_child(h)


# ------------------------------------------------------------ sauvegarde
func _save_tools() -> void:
	var sh := _sheet("pf_save")
	sh.body.add_child(UI.para(Loc.t("save_explain"), UI.S, UI.LAVENDER))
	var ex := UI.button(Loc.t("save_export"), "teal", "check", UI.S, 90)
	var out := TextEdit.new()
	out.custom_minimum_size.y = 200
	out.editable = false
	out.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	out.visible = false
	ex.pressed.connect(func():
		Game.save_game()
		var txt := SaveManager.export_text(Game.state)
		out.text = txt
		out.visible = true
		DisplayServer.clipboard_set(txt)
		Game.toast.emit(Loc.t("save_copied"), "check"))
	sh.body.add_child(ex)
	sh.body.add_child(out)
	sh.body.add_child(UI.label(Loc.t("save_import"), UI.S, UI.WHITE, "title"))
	var inp := TextEdit.new()
	inp.custom_minimum_size.y = 200
	inp.placeholder_text = Loc.t("save_paste")
	inp.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	sh.body.add_child(inp)
	var msg := UI.label("", UI.XS, UI.RED)
	sh.body.add_child(msg)
	var im := UI.button(Loc.t("save_import_btn"), "gold", "plus", UI.S, 90)
	im.pressed.connect(func():
		var data = SaveManager.import_text(inp.text.strip_edges())
		if typeof(data) != TYPE_DICTIONARY:
			msg.text = Loc.t("save_import_bad")
			Sfx.play("error")
			return
		_confirm(Loc.t("save_import_confirm"), func():
			Game.state = data
			Game._fill_defaults(Game.state, Game.default_state())
			Game.save_game()
			get_tree().reload_current_scene()))
	sh.body.add_child(im)


# ------------------------------------------------------------ divers
func _confirm(text: String, on_yes: Callable) -> void:
	var sh := Widgets.Sheet.new(Loc.t("confirm_title"), false)
	_main.add_modal(sh)
	sh.body.add_child(UI.para(text, UI.M, UI.WHITE))
	var h := UI.hbox(12)
	var no := UI.button(Loc.t("confirm_no"), "dark", "", UI.M, 90)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(sh.close)
	var yes := UI.button(Loc.t("confirm_yes"), "danger", "check", UI.M, 90)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(func():
		sh.close()
		on_yes.call())
	h.add_child(no)
	h.add_child(yes)
	sh.footer.add_child(h)


func _reset() -> void:
	_confirm(Loc.t("reset_q1"), func():
		_confirm(Loc.t("reset_q2"), func():
			Game.reset_game()
			get_tree().reload_current_scene()))


func _credits() -> void:
	var sh := _sheet("pf_credits")
	for k in ["credits_1", "credits_2", "credits_3", "credits_4", "credits_5"]:
		sh.body.add_child(UI.para(Loc.t(k), UI.S, UI.WHITE))
	sh.body.add_child(UI.para("Godot Engine %s — MIT" % Engine.get_version_info().string, UI.XS, UI.LAVENDER))


# ------------------------------------------------------------ outils du propriétaire (tests)
## Empreinte SHA-256 du code (le code lui-même n'est pas stocké dans le source).
const OWNER_HASH := "c3ae61bb32a9eab7220734c1247a7d4626ddb6f5a879130c57eddab4cc112b21"


func _owner_tools(parent: Control) -> void:
	var c := UI.card(Color("#1A2340"), 22, 16, Color("#FF4D5E"), 3)
	var v := UI.vbox(10)
	v.add_child(UI.label(Loc.t("own_title"), UI.S, Color("#FF8A95"), "title_bold"))
	var code := LineEdit.new()
	code.placeholder_text = Loc.t("own_code")
	code.secret = true
	code.custom_minimum_size.y = 70
	code.add_theme_font_size_override("font_size", 28)
	v.add_child(code)
	var unlock := UI.button(Loc.t("own_unlock"), "dark", "lock", UI.S, 72)
	v.add_child(unlock)
	var tools := UI.vbox(10)
	tools.visible = false
	var lvl := _num_field(tools, Loc.t("own_level"), str(int(Game.state.res.level)))
	var money := _num_field(tools, Loc.t("own_coins"), String.num(floor(Game.coins()), 0))
	var subs := _num_field(tools, Loc.t("own_subs"), String.num(floor(float(Game.state.res.subs)), 0))
	tools.add_child(UI.label(Loc.t("own_limits"), UI.XS, UI.LAVENDER, "body"))
	var apply := UI.button(Loc.t("own_apply"), "gold", "check", UI.S, 76)
	apply.pressed.connect(func():
		var max_l := int(DB.economy.get("max_level", 100))
		var nl := clampi(int(lvl.text.to_int()), 1, max_l)
		var nc := Game.safe_num(money.text.to_float())
		Game.state.res.level = nl
		Game.state.res.xp = 0.0
		var before := Game.coins()
		Game.state.res.coins = nc
		Game.state.res.subs = Game.safe_num(subs.text.to_float(), 2.0e9)
		Game.sanitize()
		Game._after_progress()
		Game.coins_changed.emit(nc - before)
		Game.changed.emit()
		Game.profile_changed.emit()
		Game.mark_dirty()
		Game.save_game()
		Sfx.play("purchase")
		Game.toast.emit(Loc.t("own_done"), "check")
		rebuild())
	tools.add_child(apply)
	var all := UI.button(Loc.t("own_unlock_all"), "dark", "star", UI.S, 72)
	all.pressed.connect(func():
		Game.owner_unlock_all()
		Sfx.play("levelup")
		Game.toast.emit(Loc.t("own_done"), "check")
		rebuild())
	tools.add_child(all)
	var slot_b := UI.button(Loc.t("own_to_normal") if Game.is_test_slot() else Loc.t("own_to_test"), "dark", "save", UI.S, 72)
	slot_b.pressed.connect(func():
		Game.switch_slot(not Game.is_test_slot())
		Sfx.play("switch")
		get_tree().reload_current_scene())
	tools.add_child(slot_b)
	tools.add_child(UI.label(Loc.t("own_slot_now", {"s": Loc.t("own_slot_test") if Game.is_test_slot() else Loc.t("own_slot_normal")}), UI.XS, UI.LAVENDER, "body"))
	v.add_child(tools)
	var try_code := func(_t: String):
		code.release_focus()
		if code.text.strip_edges().to_lower().sha256_text() == OWNER_HASH:
			code.visible = false
			unlock.visible = false
			tools.visible = true
		else:
			code.text = ""
			code.placeholder_text = Loc.t("own_bad")
	unlock.pressed.connect(func(): try_code.call(""))
	code.text_submitted.connect(try_code)
	c.add_child(v)
	parent.add_child(c)


func _num_field(parent: Control, label_text: String, value: String) -> LineEdit:
	var h := UI.hbox(12)
	var l := UI.label(label_text, UI.S, UI.WHITE, "title")
	l.custom_minimum_size.x = 160
	h.add_child(l)
	var e := LineEdit.new()
	e.text = value
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size.y = 68
	e.add_theme_font_size_override("font_size", 28)
	e.text_submitted.connect(func(_t: String): e.release_focus())
	h.add_child(e)
	parent.add_child(h)
	return e
