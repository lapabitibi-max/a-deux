class_name Hud
extends Control
## Interface de jeu : barre du haut (niveau, pièces, abonnés, missions),
## 5 onglets fixes (Studio, Chaîne, Matériel, Monde, Profil), carte de
## production, bouton « Créer une vidéo », contrôles caméra, coach du tutoriel.

signal tab_changed(tab: String)
signal create_pressed
signal publish_pressed
signal minigame_pressed(kind: String)
signal missions_pressed
signal claim_tutorial(id: String)

const TABS := [["studio", "home"], ["channel", "channel"], ["gear", "gear_tab"], ["world", "world"], ["profile", "profile"]]

var tab := "studio"
var pages := {}
var page_root: Control
var studio_ui: Control
var _coins_l: Label
var _subs_l: Label
var _lvl_l: Label
var _xp: ProgressBar
var _name_l: Label
var _tab_btns := {}
var _mission_badge: Label
var _prod_card: PanelContainer
var _prod_title: Label
var _prod_bar: ProgressBar
var _prod_time: Label
var _prod_btn: Button
var _prod_icon: TextureRect
var _create_btn: Button
var _coach: PanelContainer
var _coach_text: Label
var _coach_btn: Button
var _coach_arrow: TextureRect
var coach_target := Callable()     # renvoie une position écran ou Vector2(-1,-1)
var tiles := {}                     # tuiles latérales : missions, trophies, live, biz
var _coach_skip: Button
var _mis_head: Label
var _toasts: VBoxContainer
var _shown_coins := 0.0
var _boost_l: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme()
	page_root = Control.new()
	page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_root.offset_top = 132
	page_root.offset_bottom = -144
	page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page_root)
	studio_ui = Control.new()
	studio_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	studio_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_root.add_child(studio_ui)
	_build_top()
	_build_studio_controls()
	_build_tabbar()
	_build_coach()
	_toasts = UI.vbox(10)
	_toasts.anchor_left = 0.0
	_toasts.anchor_right = 1.0
	_toasts.offset_top = 150
	_toasts.offset_left = 140
	_toasts.offset_right = -104
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_shown_coins = Game.coins()
	refresh()


# ------------------------------------------------------------ barre du haut
signal trophies_pressed
signal settings_pressed
signal live_pressed
signal biz_pressed

var _portrait: Portrait
var _portrait_rect: TextureRect
var _xp_l: Label
var _mis_title: Label
var _mis_bar: ProgressBar
var _mis_prog: Label
var _mis_reward: Label
var _mis_card: Button
var _av_hash := 0


func _build_top() -> void:
	var bg := PanelContainer.new()
	var st := UI.flat(Color("#2A1660"), 0)
	st.corner_radius_bottom_left = 30
	st.corner_radius_bottom_right = 30
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 14
	st.content_margin_bottom = 12
	st.border_width_bottom = 3
	st.border_color = Color("#5A3AB0")
	st.shadow_color = Color(0.05, 0.02, 0.12, 0.45)
	st.shadow_size = 8
	bg.add_theme_stylebox_override("panel", st)
	bg.anchor_right = 1.0
	bg.custom_minimum_size.y = 128
	add_child(bg)
	var h := UI.hbox(10)
	bg.add_child(h)
	# portrait 3D de l'avatar (cadre blanc et or)
	var pf := Panel.new()
	pf.custom_minimum_size = Vector2(98, 98)
	pf.add_theme_stylebox_override("panel", UI.flat(Color("#7B4DFF"), 49, UI.WHITE, 5))
	pf.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_portrait = Portrait.new(Vector2i(196, 196))
	add_child(_portrait)
	_portrait_rect = TextureRect.new()
	_portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.texture = _portrait.get_texture()
	Portrait.shared_head = _portrait.get_texture()
	pf.add_child(_portrait_rect)
	var pb := Button.new()
	pb.flat = true
	pb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pb.focus_mode = Control.FOCUS_NONE
	pb.pressed.connect(set_tab.bind("profile"))
	pf.add_child(pb)
	h.add_child(pf)
	# niveau + XP
	var nv := UI.vbox(2)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.alignment = BoxContainer.ALIGNMENT_CENTER
	var nh := UI.hbox(6)
	_lvl_l = UI.label("", UI.M, UI.WHITE, "title_bold")
	nh.add_child(_lvl_l)
	_name_l = UI.label("", UI.XS, UI.LAVENDER, "title")
	_name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_l.custom_minimum_size.x = 40
	nh.add_child(_name_l)
	nv.add_child(nh)
	var xpw := Control.new()
	xpw.custom_minimum_size = Vector2(0, 26)
	_xp = UI.bar(0.0, Color("#9B6BFF"), 26, Color("#170B38"))
	_xp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xpw.add_child(_xp)
	_xp_l = UI.label("", 17, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	_xp_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xp_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xpw.add_child(_xp_l)
	nv.add_child(xpw)
	_boost_l = UI.label("", 17, UI.PINK, "title")
	nv.add_child(_boost_l)
	h.add_child(nv)
	var cv := UI.vbox(6)
	var coins := UI.counter("coin", "0", 172)
	_coins_l = coins.find_child("Value", true, false)
	cv.add_child(coins)
	var subs := UI.counter("subs", "0", 172)
	_subs_l = subs.find_child("Value", true, false)
	cv.add_child(subs)
	h.add_child(cv)
	var gear := UI.icon_button("settings", "dark", 70)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(func(): settings_pressed.emit())
	h.add_child(gear)


# ------------------------------------------------------------ studio
func _side_tile(icon_name: String, text: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(112, 112)
	var s := UI.flat(Color("#4A2C9A"), 24, Color("#2A1660"), 0)
	s.border_width_bottom = 6
	s.border_color = Color("#24104F")
	s.shadow_color = Color(0.05, 0.02, 0.12, 0.4)
	s.shadow_size = 5
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, UI.GlossBox.wrap(s, 0.13))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UI.vbox(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UI.icon(icon_name, 62)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := UI.label(text, 17, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color("#1B0B3F"))
	v.add_child(l)
	b.add_child(v)
	UI.press_fx(b)
	return b


var _left_col: Control
var _bottom_row: Control
var _side_col: Control
var arr_bar: PanelContainer
var arr_hint: Label
var arr_ok: Button
var arr_rot: Button
signal arrange_action(act: String)


func _build_studio_controls() -> void:
	# tuiles à gauche : missions, succès
	var left := UI.vbox(10)
	_left_col = left
	left.offset_left = 14
	left.offset_top = 20
	studio_ui.add_child(left)
	var mb := _side_tile("mission", Loc.t("hud_missions"))
	mb.pressed.connect(func(): missions_pressed.emit())
	tiles["missions"] = mb
	_mission_badge = UI.badge("!")
	_mission_badge.position = Vector2(80, -8)
	_mission_badge.visible = false
	mb.add_child(_mission_badge)
	left.add_child(mb)
	var tb := _side_tile("trophy", Loc.t("hud_trophies"))
	tb.pressed.connect(func(): trophies_pressed.emit())
	tiles["trophies"] = tb
	left.add_child(tb)
	var lb := _side_tile("live", Loc.t("hud_live"))
	lb.pressed.connect(func(): live_pressed.emit())
	tiles["live"] = lb
	left.add_child(lb)
	var bb := _side_tile("revenue", Loc.t("hud_biz"))
	bb.pressed.connect(func(): biz_pressed.emit())
	tiles["biz"] = bb
	left.add_child(bb)
	# caméra (petits boutons à droite)
	var side := UI.vbox(10)
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.offset_left = -84
	side.offset_right = -14
	side.offset_top = 20
	studio_ui.add_child(side)
	_side_col = side
	for spec in [["back", "rot_l"], ["chevron", "rot_r"], ["house", "center"], ["pin", "rooms"], ["sofa", "arrange"]]:
		var b := UI.icon_button(spec[0], "dark", 66)
		b.set_meta("act", spec[1])
		b.tooltip_text = Loc.t("side_" + str(spec[1]))
		side.add_child(b)
	# rangée du bas : carte mission (ou production) + bouton créer
	var row := UI.hbox(12)
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.anchor_right = 1.0
	row.offset_left = 16
	row.offset_right = -16
	row.offset_top = -196
	row.offset_bottom = -16
	studio_ui.add_child(row)
	_bottom_row = row
	_build_arrange_bar()
	_mis_card = Button.new()
	_mis_card.focus_mode = Control.FOCUS_NONE
	_mis_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ms := UI.flat(Color("#F6F1FF"), 28, Color("#B99BFF"), 4)
	ms.shadow_color = Color(0.05, 0.02, 0.12, 0.45)
	ms.shadow_size = 8
	for k in ["normal", "hover", "pressed"]:
		_mis_card.add_theme_stylebox_override(k, ms)
	_mis_card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_mis_card.pressed.connect(func(): missions_pressed.emit())
	UI.press_fx(_mis_card)
	var mh := UI.hbox(12)
	mh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mic := UI.icon("mission", 72)
	mic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(mic)
	var mv := UI.vbox(4)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mis_head = UI.label(Loc.t("hud_main_mission"), 18, Color("#7B4DFF"), "title_bold")
	_mis_head.clip_text = true
	mv.add_child(_mis_head)
	_mis_title = UI.label("", 22, UI.INK, "title_bold")
	_mis_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mis_title.max_lines_visible = 2
	mv.add_child(_mis_title)
	var bh := UI.hbox(8)
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bw := Control.new()
	bw.custom_minimum_size = Vector2(0, 24)
	bw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mis_bar = UI.bar(0.0, Color("#7B4DFF"), 24, Color("#DCD0F7"))
	_mis_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bw.add_child(_mis_bar)
	_mis_prog = UI.label("", 16, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	_mis_prog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mis_prog.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mis_prog.add_theme_constant_override("outline_size", 5)
	_mis_prog.add_theme_color_override("font_outline_color", Color("#3B2380"))
	bw.add_child(_mis_prog)
	bh.add_child(bw)
	_mis_reward = UI.label("", 18, UI.INK, "title_bold")
	var rs := UI.flat(Color("#FFE9A8"), 14, Color("#F2B530"), 2)
	rs.content_margin_left = 10
	rs.content_margin_right = 10
	_mis_reward.add_theme_stylebox_override("normal", rs)
	bh.add_child(_mis_reward)
	mv.add_child(bh)
	mh.add_child(mv)
	_mis_card.add_child(mh)
	row.add_child(_mis_card)
	# carte de production (remplace la mission pendant une création)
	_prod_card = UI.card(Color("#F6F1FF"), 28, 14, Color("#FF62D0"), 4)
	_prod_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_prod_card)
	var pv := UI.vbox(6)
	var ph := UI.hbox(10)
	_prod_icon = UI.icon("video", 48)
	ph.add_child(_prod_icon)
	_prod_title = UI.label("", 22, UI.INK, "title_bold")
	_prod_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(_prod_title)
	_prod_time = UI.label("", 20, Color("#7B4DFF"), "title_bold")
	ph.add_child(_prod_time)
	pv.add_child(ph)
	_prod_bar = UI.bar(0.0, UI.PINK, 20, Color("#DCD0F7"))
	pv.add_child(_prod_bar)
	_prod_btn = UI.button("", "gold", "sparkle", 22, 64)
	_prod_btn.pressed.connect(_on_prod_btn)
	pv.add_child(_prod_btn)
	_prod_card.add_child(pv)
	# bouton créer (tuile dorée)
	_create_btn = Button.new()
	_create_btn.focus_mode = Control.FOCUS_NONE
	_create_btn.custom_minimum_size = Vector2(190, 0)
	UI.style_button(_create_btn, "gold", 22)
	var cv := UI.vbox(2)
	cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cic := UI.icon("video", 78)
	cic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cv.add_child(cic)
	var cl := UI.label(Loc.t("hud_create"), 22, UI.INK, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(cl)
	_create_btn.add_child(cv)
	UI.press_fx(_create_btn)
	_create_btn.pressed.connect(func(): create_pressed.emit())
	row.add_child(_create_btn)
	UI.pulse(_create_btn, 1.03, 1.8)


## Barre du mode réaménagement (remplace la carte mission et le bouton créer).
func _build_arrange_bar() -> void:
	arr_bar = PanelContainer.new()
	arr_bar.add_theme_stylebox_override("panel", UI.flat(Color("#FFF5E5"), 28, Color("#E8C77A"), 4))
	arr_bar.anchor_top = 1.0
	arr_bar.anchor_bottom = 1.0
	arr_bar.anchor_right = 1.0
	arr_bar.offset_left = 16
	arr_bar.offset_right = -16
	arr_bar.offset_top = -230
	arr_bar.offset_bottom = -16
	arr_bar.visible = false
	studio_ui.add_child(arr_bar)
	var m := UI.margin(16, 12, 16, 12)
	arr_bar.add_child(m)
	var v := UI.vbox(10)
	m.add_child(v)
	var hh := UI.hbox(10)
	hh.add_child(UI.icon("sofa", 40))
	var t := UI.label(Loc.t("arr_title"), UI.S, UI.INK, "title_bold")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(t)
	var reset := UI.button(Loc.t("arr_reset"), "dark", "", UI.XS, 56)
	reset.pressed.connect(func(): arrange_action.emit("reset"))
	hh.add_child(reset)
	v.add_child(hh)
	arr_hint = UI.label(Loc.t("arr_hint"), UI.XS, Color("#5A4A7A"))
	arr_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(arr_hint)
	var row := UI.hbox(10)
	var cancel := UI.button(Loc.t("arr_cancel"), "dark", "close", UI.S, 70)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): arrange_action.emit("cancel"))
	row.add_child(cancel)
	arr_rot = UI.button(Loc.t("arr_rotate"), "teal", "chevron", UI.S, 70)
	arr_rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arr_rot.pressed.connect(func(): arrange_action.emit("rotate"))
	row.add_child(arr_rot)
	arr_ok = UI.button(Loc.t("arr_ok"), "gold", "check", UI.S, 70)
	arr_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arr_ok.pressed.connect(func(): arrange_action.emit("ok"))
	row.add_child(arr_ok)
	v.add_child(row)


func set_arranging(on: bool) -> void:
	arr_bar.visible = on
	_bottom_row.visible = not on
	_left_col.visible = not on
	for b in side_buttons():
		var a := str(b.get_meta("act"))
		b.visible = not on or a in ["rot_l", "rot_r", "center"]
	arr_rot.disabled = true
	arr_hint.text = Loc.t("arr_hint")
	if on:
		_hide_coach()


func arrange_state(valid: bool, has_sel: bool) -> void:
	arr_rot.disabled = not has_sel
	arr_ok.disabled = not valid
	arr_hint.text = Loc.t("arr_hint") if not has_sel else (Loc.t("arr_ok_place") if valid else Loc.t("arr_bad_place"))
	arr_hint.add_theme_color_override("font_color", Color("#5A4A7A") if valid else Color("#D23A4E"))


func set_rooms_visible(on: bool) -> void:
	for b in side_buttons():
		if str(b.get_meta("act")) == "rooms":
			b.visible = on and not arr_bar.visible


func side_buttons() -> Array:
	var out: Array = []
	for b in studio_ui.find_children("*", "Button", true, false):
		if b.has_meta("act"):
			out.append(b)
	return out


func _on_prod_btn() -> void:
	var st := Game.production_stage()
	if st == "ready":
		publish_pressed.emit()
	elif st == "film" and not Game.state.production.draft.has("film_score"):
		minigame_pressed.emit("film")
	elif st == "edit" and not Game.state.production.draft.has("edit_score"):
		minigame_pressed.emit("edit")


# ------------------------------------------------------------ onglets
func _build_tabbar() -> void:
	var bar := PanelContainer.new()
	var st := UI.flat(Color("#24124F"), 0)
	st.corner_radius_top_left = 30
	st.corner_radius_top_right = 30
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 10
	st.content_margin_bottom = 14
	st.border_width_top = 3
	st.border_color = Color("#5A3AB0")
	bar.add_theme_stylebox_override("panel", st)
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.anchor_right = 1.0
	bar.offset_top = -144
	add_child(bar)
	var h := UI.hbox(8)
	bar.add_child(h)
	for spec in TABS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 116
		var v := UI.vbox(0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := UI.icon(spec[1], 56)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := UI.label(Loc.t("tab_" + spec[0]), 18, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
		l.name = "L"
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
		b.add_child(v)
		UI.press_fx(b, "select")
		b.pressed.connect(set_tab.bind(spec[0]))
		_tab_btns[spec[0]] = b
		h.add_child(b)
	_style_tabs()


func _style_tabs() -> void:
	for id in _tab_btns:
		var b: Button = _tab_btns[id]
		var on: bool = id == tab
		var s := UI.flat(Color("#FFC93C") if on else Color("#4A2C9A"), 22)
		s.border_width_bottom = 7 if on else 5
		s.border_color = Color("#D98A10") if on else Color("#2A1563")
		if on:
			s.shadow_color = Color(1.0, 0.75, 0.2, 0.35)
			s.shadow_size = 8
		for k in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(k, s)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var l := b.find_child("L", true, false) as Label
		if l:
			l.add_theme_color_override("font_color", UI.INK if on else UI.WHITE)


func set_tab(id: String) -> void:
	if id == tab and id != "studio":
		return
	tab = id
	_style_tabs()
	studio_ui.visible = id == "studio"
	for k in pages:
		(pages[k] as Control).visible = k == id
	tab_changed.emit(id)


func add_page(id: String, page: Control) -> void:
	if pages.has(id) and is_instance_valid(pages[id]):
		pages[id].queue_free()
	var bg := UI.gradient_rect(Color("#3B2084"), Color("#24124F"))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(bg)
	page.move_child(bg, 0)
	page_root.add_child(page)
	pages[id] = page
	page.visible = id == tab


func tab_button(id: String) -> Control:
	return _tab_btns.get(id)


# ------------------------------------------------------------ rafraîchissement
func refresh() -> void:
	var res: Dictionary = Game.state.res
	_lvl_l.text = Loc.t("hud_level", {"n": int(res.level)})
	var need := float(Sim.xp_needed(int(res.level)))
	_xp.value = float(res.xp) / need
	_xp_l.text = "%s / %s" % [Loc.num(float(res.xp)), Loc.num(need)]
	_name_l.text = str(Game.state.profile.channel_name)
	var av: Dictionary = Game.state.profile.get("avatar", {})
	var hh := str(av).hash()
	if hh != _av_hash and _portrait.is_inside_tree():
		_av_hash = hh
		_portrait.head(av)
	var main_m: Dictionary = {}
	for mv in Game.mission_list():
		if not mv.claimed and (main_m.is_empty() or (mv.done and not main_m.done)):
			main_m = mv
	var chn := Game.current_chapter()
	if _mis_head and not chn.is_empty():
		_mis_head.text = Loc.t("hud_chapter_line", {"n": int(chn.index) + 1, "c": str(chn.name)})
	if not main_m.is_empty():
		_mis_title.text = str(main_m.title)
		_mis_bar.value = clampf(float(main_m.progress) / maxf(1.0, float(main_m.target)), 0.0, 1.0)
		_mis_prog.text = Loc.t("ms_done") if main_m.done else "%s / %s" % [Loc.num(minf(float(main_m.progress), float(main_m.target))), Loc.num(float(main_m.target))]
		_mis_reward.text = "+" + Loc.num(float(main_m.reward.get("coins", 0)))
	_subs_l.text = Loc.num(float(res.subs))
	var ready := false
	for mv in Game.mission_list():
		if mv.done and not mv.claimed:
			ready = true
	_mission_badge.visible = ready


func _process(delta: float) -> void:
	if Game.state.is_empty():
		return
	_t += delta
	# compteur de pièces animé
	var target := Game.coins()
	_shown_coins = lerpf(_shown_coins, target, minf(1.0, delta * 6.0))
	if absf(_shown_coins - target) < 0.5:
		_shown_coins = target
	_coins_l.text = Loc.num(floor(_shown_coins))
	var boost := float(Game.state.toby.boost_until) - Game.now()
	_boost_l.text = Loc.t("hud_toby_boost", {"t": Loc.duration(boost)}) if boost > 0 else ""
	# production
	var producing := Game.is_producing()
	_prod_card.visible = producing
	_mis_card.visible = not producing
	_create_btn.visible = not producing
	if producing:
		var st := Game.production_stage()
		var p := Game.production_progress()
		_prod_bar.value = p
		var pr: Dictionary = Game.state.production
		match st:
			"film":
				_prod_title.text = Loc.t("prod_film")
				_prod_icon.texture = UI.icon_tex("video")
				var left := float(pr.start) + float(pr.film) - Game.now()
				_prod_time.text = Loc.duration(maxf(0.0, left))
				var can: bool = not pr.draft.has("film_score")
				_prod_btn.visible = can
				_prod_btn.text = Loc.t("prod_mg_film")
				UI.style_button(_prod_btn, "teal", UI.M)
			"edit":
				_prod_title.text = Loc.t("prod_edit")
				_prod_icon.texture = UI.icon_tex("eq_computer")
				var left2 := float(pr.start) + float(pr.film) + float(pr.edit) - Game.now()
				_prod_time.text = Loc.duration(maxf(0.0, left2))
				var can2: bool = not pr.draft.has("edit_score")
				_prod_btn.visible = can2
				_prod_btn.text = Loc.t("prod_mg_edit")
				UI.style_button(_prod_btn, "teal", UI.M)
			"ready":
				_prod_title.text = Loc.t("prod_ready")
				_prod_icon.texture = UI.icon_tex("sparkle")
				_prod_time.text = ""
				_prod_btn.visible = true
				_prod_btn.text = Loc.t("prod_publish")
				UI.style_button(_prod_btn, "gold", UI.L)
	if int(_t * 2) != int((_t - delta) * 2):
		refresh()
	_update_coach()


# ------------------------------------------------------------ toasts
func toast(text: String, icon_name := "sparkle") -> void:
	var c := UI.card(Color(0.14, 0.07, 0.32, 0.93), 22, 10, Color("#FFC93C"), 2)
	c.size_flags_horizontal = Control.SIZE_FILL
	var h := UI.hbox(8)
	h.add_child(UI.icon(icon_name if icon_name != "" else "sparkle", 34))
	var l := UI.para(text, 20, UI.WHITE)
	l.custom_minimum_size.x = 0
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	c.add_child(h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_child(c)
	UI.pop_in(c)
	while _toasts.get_child_count() > 2:
		_toasts.get_child(0).queue_free()
		break
	var tw := c.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)


## Texte flottant (ex. « +120 » au-dessus d'un objet).
func float_text(pos: Vector2, text: String, color := UI.GOLD) -> void:
	var l := UI.title(text, UI.XL, color)
	l.position = pos - Vector2(100, 40)
	l.custom_minimum_size.x = 200
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 120, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------ coach du tutoriel
func _build_coach() -> void:
	_coach = UI.card(Color("#FFF5E5"), 30, 18, Color("#FF62D0"), 4)
	_coach.anchor_right = 1.0
	_coach.anchor_top = 1.0
	_coach.anchor_bottom = 1.0
	_coach.offset_left = 24
	_coach.offset_right = -24
	_coach.offset_top = -470
	_coach.offset_bottom = -330
	_coach.mouse_filter = Control.MOUSE_FILTER_STOP
	var h := UI.hbox(14)
	h.add_child(UI.icon("toby_bubble", 92))
	var v := UI.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_text = UI.para("", UI.S, UI.INK)
	v.add_child(_coach_text)
	_coach_btn = UI.button(Loc.t("coach_claim"), "gold", "gift", UI.S, 72)
	_coach_btn.pressed.connect(func(): claim_tutorial.emit(str(_coach_btn.get_meta("id", ""))))
	v.add_child(_coach_btn)
	_coach_skip = UI.button(Loc.t("coach_skip"), "dark", "", 16, 44)
	_coach_skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	_coach_skip.pressed.connect(func():
		Game.state.profile.tutorial_done = true
		Game.mark_dirty()
		toast(Loc.t("coach_skipped"), "sparkle"))
	v.add_child(_coach_skip)
	h.add_child(v)
	_coach.add_child(h)
	add_child(_coach)
	_coach_arrow = UI.icon("chevron", 80)
	_coach_arrow.rotation_degrees = 90
	_coach_arrow.pivot_offset = Vector2(40, 40)
	_coach_arrow.modulate = Color("#FFD45C")
	add_child(_coach_arrow)
	_coach.visible = false
	_coach_arrow.visible = false


## Onglets où le coach peut apparaître pour chaque type d'action.
const GOTO_TABS := {"create": ["studio"], "collect": ["studio"], "toby": ["studio"], "trophies": ["studio"],
	"live": ["studio"], "biz": ["studio"], "arrange": ["studio"], "gear_buy": ["studio", "gear"],
	"gear_upgrade": ["studio", "gear"], "channel": ["studio", "channel"], "reply": ["studio", "channel"],
	"avatar": ["studio", "profile"], "world": ["studio", "world"]}


func _hide_coach() -> void:
	_coach.visible = false
	_coach_arrow.visible = false


func _update_coach() -> void:
	var p: Dictionary = Game.state.profile
	if p.get("tutorial_done", false) or not p.get("onboarding_done", false) or (arr_bar and arr_bar.visible):
		_hide_coach()
		return
	var cur := {}
	for mv in Game.mission_list():
		if mv.kind == "main" and (mv.done and not mv.claimed or str(mv.get("state", "")) == "current"):
			cur = mv
			break
	# le tutoriel guidé couvre les chapitres 1 à 3 (tout le jeu de base)
	if cur.is_empty() or (int(cur.get("chapter", 0)) >= 3 and not cur.done):
		p.tutorial_done = true
		Game.mark_dirty()
		_hide_coach()
		toast(Loc.t("coach_done"), "trophy")
		return
	var goto := str(cur.get("goto", "none"))
	var need_lvl: bool = int(cur.get("level", 0)) > int(Game.state.res.level) and not cur.done
	if need_lvl:
		goto = "create"
	var tabs_ok: Array = GOTO_TABS.get(goto, ["studio"])
	var wrong_tab: bool = not tab in tabs_ok
	_coach.visible = true
	_coach_skip.visible = not cur.done
	if wrong_tab:
		# mauvais onglet : on indique simplement où revenir, flèche sur l'onglet
		var dest := str(tabs_ok[tabs_ok.size() - 1])
		_coach_text.text = "%s\n%s" % [cur.title, Loc.t("coach_wrong_tab", {"t": Loc.t("tab_" + dest)})]
		_coach_btn.visible = false
		var tb := tab_button(dest)
		_coach_arrow.visible = tb != null and tb.is_visible_in_tree()
		if _coach_arrow.visible:
			var r := tb.get_global_rect()
			_coach_arrow.position = Vector2(r.get_center().x, r.position.y + 10) - Vector2(40, 92) + Vector2(0, sin(_t * 5.0) * 10.0)
	elif cur.done:
		_coach_text.text = Loc.t("coach_well_done", {"m": cur.title})
		_coach_btn.visible = true
		_coach_btn.set_meta("id", cur.id)
		_coach_arrow.visible = false
	else:
		var txt := "%s\n%s" % [cur.title, cur.get("hint", "")]
		if need_lvl:
			txt = "%s\n%s" % [cur.title, Loc.t("coach_need_level", {"n": int(cur.level)})]
		if goto == "create" and Game.is_producing() and tab == "studio":
			txt = "%s\n%s" % [cur.title, Loc.t("coach_tuto_publish" if Game.production_stage() == "ready" else "coach_tuto_wait")]
		_coach_text.text = txt
		_coach_btn.visible = false
		var pos := Vector2(-1, -1)
		if coach_target.is_valid():
			pos = coach_target.call(goto)
		_coach_arrow.visible = pos.x >= 0
		if _coach_arrow.visible:
			_coach_arrow.position = pos - Vector2(40, 92) + Vector2(0, sin(_t * 5.0) * 10.0)
	_place_coach(_coach_arrow.visible and _coach_arrow.position.y > size.y * 0.55)


## Le coach se pose au-dessus des commandes du bas (bouton créer, carte de
## production ou barre d'onglets), en laissant la place de la flèche si elle
## pointe vers ces commandes.
func _place_coach(arrow_below: bool) -> void:
	var base_y := size.y - 190.0
	if tab == "studio":
		var c: Control = _prod_card if _prod_card.visible else _create_btn
		base_y = c.get_global_rect().position.y - get_global_rect().position.y
	else:
		var tb := tab_button("studio")
		if tb:
			base_y = tb.get_global_rect().position.y - get_global_rect().position.y - 14.0
	var bottom := base_y - (100.0 if arrow_below else 18.0)
	var h := _coach.get_combined_minimum_size().y
	_coach.anchor_top = 0.0
	_coach.anchor_bottom = 0.0
	_coach.offset_top = bottom - h
	_coach.offset_bottom = bottom
