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
	page_root.offset_top = 150
	page_root.offset_bottom = -150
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
	_toasts.offset_top = 160
	_toasts.offset_left = 40
	_toasts.offset_right = -40
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_shown_coins = Game.coins()
	refresh()


# ------------------------------------------------------------ barre du haut
func _build_top() -> void:
	var bg := PanelContainer.new()
	var st := UI.flat(Color(0.09, 0.04, 0.2, 0.82), 0)
	st.corner_radius_bottom_left = 36
	st.corner_radius_bottom_right = 36
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 18
	st.content_margin_bottom = 14
	bg.add_theme_stylebox_override("panel", st)
	bg.anchor_right = 1.0
	bg.custom_minimum_size.y = 140
	add_child(bg)
	var h := UI.hbox(12)
	bg.add_child(h)
	# niveau
	var lv := PanelContainer.new()
	lv.custom_minimum_size = Vector2(96, 96)
	lv.add_theme_stylebox_override("panel", UI.flat(Color("#A83CFF"), 48, UI.GOLD, 5))
	_lvl_l = UI.title("1", UI.L, UI.WHITE)
	lv.add_child(_lvl_l)
	h.add_child(lv)
	var nv := UI.vbox(4)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_l = UI.label("", UI.S, UI.WHITE, "title_bold")
	_name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_l.custom_minimum_size.x = 80
	nv.add_child(_name_l)
	_xp = UI.bar(0.0, UI.GOLD, 16)
	nv.add_child(_xp)
	_boost_l = UI.label("", UI.XS, UI.PINK, "title")
	nv.add_child(_boost_l)
	h.add_child(nv)
	var coins := UI.counter("coin", "0", 170)
	_coins_l = coins.get_node("HBoxContainer/Value") if coins.has_node("HBoxContainer/Value") else coins.find_child("Value", true, false)
	h.add_child(coins)
	var subs := UI.counter("subs", "0", 150)
	_subs_l = subs.find_child("Value", true, false)
	h.add_child(subs)
	var mb := UI.icon_button("mission", "gold", 88)
	mb.pressed.connect(func(): missions_pressed.emit())
	_mission_badge = UI.badge("!")
	_mission_badge.position = Vector2(56, -6)
	_mission_badge.visible = false
	mb.add_child(_mission_badge)
	h.add_child(mb)


# ------------------------------------------------------------ studio
func _build_studio_controls() -> void:
	# boutons caméra (côté droit)
	var side := UI.vbox(12)
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.offset_left = -104
	side.offset_right = -20
	side.offset_top = 30
	studio_ui.add_child(side)
	for spec in [["back", "rot_l"], ["chevron", "rot_r"], ["house", "center"]]:
		var b := UI.icon_button(spec[0], "dark", 80)
		b.set_meta("act", spec[1])
		side.add_child(b)
	# carte de production
	_prod_card = UI.card(Color(0.13, 0.06, 0.28, 0.94), 30, 18, Color("#FF62D0"), 3)
	_prod_card.anchor_top = 1.0
	_prod_card.anchor_bottom = 1.0
	_prod_card.anchor_right = 1.0
	_prod_card.offset_left = 24
	_prod_card.offset_right = -24
	_prod_card.offset_top = -250
	_prod_card.offset_bottom = -20
	studio_ui.add_child(_prod_card)
	var pv := UI.vbox(10)
	var ph := UI.hbox(12)
	_prod_icon = UI.icon("video", 56)
	ph.add_child(_prod_icon)
	_prod_title = UI.label("", UI.M, UI.WHITE, "title_bold")
	_prod_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(_prod_title)
	_prod_time = UI.label("", UI.S, UI.LAVENDER, "title")
	ph.add_child(_prod_time)
	pv.add_child(ph)
	_prod_bar = UI.bar(0.0, UI.PINK, 22)
	pv.add_child(_prod_bar)
	_prod_btn = UI.button("", "gold", "sparkle", UI.M, 88)
	_prod_btn.pressed.connect(_on_prod_btn)
	pv.add_child(_prod_btn)
	_prod_card.add_child(pv)
	# grand bouton créer
	_create_btn = UI.button(Loc.t("hud_create"), "pink", "video", UI.XL, 130)
	_create_btn.anchor_top = 1.0
	_create_btn.anchor_bottom = 1.0
	_create_btn.anchor_left = 0.5
	_create_btn.anchor_right = 0.5
	_create_btn.offset_left = -270
	_create_btn.offset_right = 270
	_create_btn.offset_top = -160
	_create_btn.offset_bottom = -24
	_create_btn.pressed.connect(func(): create_pressed.emit())
	studio_ui.add_child(_create_btn)
	UI.pulse(_create_btn, 1.03, 1.8)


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
	var st := UI.flat(Color("#1C0F3D"), 0)
	st.corner_radius_top_left = 36
	st.corner_radius_top_right = 36
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 18
	st.border_width_top = 3
	st.border_color = Color("#4B2F8F")
	bar.add_theme_stylebox_override("panel", st)
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.anchor_right = 1.0
	bar.offset_top = -150
	add_child(bar)
	var h := UI.hbox(6)
	bar.add_child(h)
	for spec in TABS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 118
		var v := UI.vbox(2)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := UI.icon(spec[1], 58)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := UI.label(Loc.t("tab_" + spec[0]), UI.XS, UI.WHITE, "title", HORIZONTAL_ALIGNMENT_CENTER)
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
		var s := UI.flat(Color("#FF62D0") if on else Color(0, 0, 0, 0), 28)
		if on:
			s.border_width_bottom = 6
			s.border_color = Color("#C93AA6")
		for k in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(k, s)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.modulate = Color.WHITE if on else Color(1, 1, 1, 0.72)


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
	var bg := ColorRect.new()
	bg.color = Color("#1E1240")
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
	_lvl_l.text = str(int(res.level))
	_xp.value = float(res.xp) / float(Sim.xp_needed(int(res.level)))
	_name_l.text = str(Game.state.profile.channel_name)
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
	var c := UI.card(Color(0.12, 0.06, 0.27, 0.95), 26, 14, Color("#FFD45C"), 3)
	var h := UI.hbox(12)
	h.add_child(UI.icon(icon_name if icon_name != "" else "sparkle", 46))
	var l := UI.para(text, UI.S, UI.WHITE)
	h.add_child(l)
	c.add_child(h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_child(c)
	UI.pop_in(c)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).queue_free()
		break
	var tw := c.create_tween()
	tw.tween_interval(2.8)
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


func _update_coach() -> void:
	var p: Dictionary = Game.state.profile
	if p.get("tutorial_done", false) or not p.get("onboarding_done", false):
		_coach.visible = false
		_coach_arrow.visible = false
		return
	var cur := {}
	for mv in Game.mission_list():
		if mv.kind == "tutorial":
			cur = mv
			break
	if cur.is_empty():
		p.tutorial_done = true
		Game.mark_dirty()
		_coach.visible = false
		_coach_arrow.visible = false
		toast(Loc.t("coach_done"), "trophy")
		return
	_coach.visible = true
	if cur.done:
		_coach_text.text = Loc.t("coach_well_done", {"m": cur.title})
		_coach_btn.visible = true
		_coach_btn.set_meta("id", cur.id)
		_coach_arrow.visible = false
	else:
		var key := "coach_" + str(cur.id)
		if cur.id == "tuto_create" and Game.is_producing() and tab == "studio":
			key = "coach_tuto_publish" if Game.production_stage() == "ready" else "coach_tuto_wait"
		_coach_text.text = Loc.t(key)
		_coach_btn.visible = false
		var pos := Vector2(-1, -1)
		if coach_target.is_valid():
			pos = coach_target.call(str(cur.id))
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
