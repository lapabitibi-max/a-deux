class_name VideoWizard
extends Control
## Assistant de création de vidéo : format → catégorie (tendances) → sujet →
## titre → miniature → récapitulatif (qualité attendue, durée) → tournage.

signal started(draft: Dictionary)

const STEPS := ["format", "category", "topic", "title", "thumb", "summary"]
const THUMB_COLORS := ["#7045D6", "#FF62D0", "#FF5A6E", "#FF9F43", "#FFD45C", "#60D85B", "#65DDE7", "#4D8BFF", "#2A2238", "#FAF8FF"]
const THUMB_ICONS := ["star", "heart", "sparkle", "trophy", "music", "light", "plane", "crown", "chart", "paw"]

var sheet: Widgets.Sheet
var step := 0
var draft := {"format": "video", "category": "", "topic": "", "title": "", "toby": false,
	"thumb": {"bg": "", "style": 0, "icon": "", "text": "", "fg": "#FFFFFF", "toby": false, "score": 0.5}}
var _title_edit: LineEdit
var _next: Button
var _step_lbl: Label
var _now := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_now = Game.now()
	var types: Array = Game.state.profile.get("creator_types", [])
	# recommandation de départ : type de créateur préféré, sinon tendance
	draft.category = str(types[0]) if types.size() > 0 else str(Sim.top_trend(Game.state, _now)[0])
	if DB.cat(draft.category).is_empty() or int(DB.cat(draft.category).get("unlock_level", 1)) > int(Game.state.res.level):
		draft.category = "vlog"
	draft.toby = bool(Game.state.profile.get("toby_adopted", false))
	sheet = Widgets.Sheet.new(Loc.t("vw_title"), true)
	sheet.closed.connect(queue_free)
	add_child(sheet)
	_step_lbl = UI.label("", UI.XS, UI.LAVENDER, "title")
	sheet.header.add_child(_step_lbl)
	sheet.header.move_child(_step_lbl, 1)
	var row := UI.hbox(12)
	var back := UI.button(Loc.t("vw_back"), "dark", "back", UI.M, 88)
	back.pressed.connect(_back)
	row.add_child(back)
	_next = UI.button(Loc.t("ob_next"), "pink", "chevron", UI.M, 88)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_forward)
	row.add_child(_next)
	sheet.footer.add_child(row)
	_show()


func _show() -> void:
	UI.clear(sheet.body)
	_title_edit = null
	_step_lbl.text = "%d / %d" % [step + 1, STEPS.size()]
	var id: String = STEPS[step]
	sheet.body.add_child(_stepper())
	sheet.body.add_child(UI.title(Loc.t("vw_q_" + id), UI.L, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	match id:
		"format": _format_step()
		"category": _category_step()
		"topic": _topic_step()
		"title": _title_step()
		"thumb": _thumb_step()
		"summary": _summary_step()
	_next.text = Loc.t("vw_start") if id == "summary" else Loc.t("ob_next")
	UI.style_button(_next, "gold" if id == "summary" else "pink", UI.M)
	_validate()
	for i in sheet.body.get_child_count():
		UI.pop_in(sheet.body.get_child(i), 0.03 * i)


## Étapes en pastilles (validées en vert, en cours en violet) comme dans la référence.
func _stepper() -> Control:
	var h := UI.hbox(0)
	for i in STEPS.size():
		var v := UI.vbox(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(46, 46)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var done := i < step
		var cur := i == step
		dot.add_theme_stylebox_override("panel", UI.flat(UI.GREEN if done else (Color("#7B4DFF") if cur else Color("#3A2470")), 23, UI.WHITE if (done or cur) else Color("#5A3AB0"), 3))
		if done:
			var ic := UI.icon("check", 30)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.add_child(ic)
		else:
			dot.add_child(UI.label(str(i + 1), 20, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(dot)
		var l := UI.label(Loc.t("vw_s_" + STEPS[i]), 15, UI.WHITE if (done or cur) else UI.LAVENDER, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
		h.add_child(v)
	return h


func _validate() -> void:
	var id: String = STEPS[step]
	var ok := true
	if id == "topic":
		ok = str(draft.topic) != ""
	elif id == "title":
		ok = str(draft.title).strip_edges().length() >= 3
	_next.disabled = not ok


func _forward() -> void:
	if step >= STEPS.size() - 1:
		_compute_thumb_score()
		Sfx.play("shutter")
		started.emit(draft.duplicate(true))
		sheet.close()
		return
	if STEPS[step] == "topic" and str(draft.title).strip_edges() == "":
		draft.title = _topic_text(str(draft.topic))
	step += 1
	Sfx.play("whoosh")
	_show()


func _back() -> void:
	if step == 0:
		sheet.close()
		return
	step -= 1
	_show()


# ------------------------------------------------------------ étapes
func _format_step() -> void:
	var lvl := int(Game.state.res.level)
	for fm in DB.formats:
		var locked := lvl < int(fm.get("unlock_level", 1))
		var c := UI.choice_card(str(fm.icon), Loc.n(fm.name), Loc.n(fm.desc) if not locked else Loc.t("lock_level", {"n": int(fm.unlock_level)}))
		c.button_pressed = draft.format == fm.id
		c.disabled = locked
		c.toggled.connect(func(on: bool):
			if on:
				draft.format = fm.id
			_show())
		sheet.body.add_child(c)


func _category_step() -> void:
	var trends := Sim.trends(Game.state, _now)
	var lvl := int(Game.state.res.level)
	var types: Array = Game.state.profile.get("creator_types", [])
	var info := UI.hbox(10)
	info.add_child(UI.icon("clock", 36))
	info.add_child(UI.label(Loc.t("vw_trend_ends", {"t": Loc.duration(Sim.trend_end(_now) - _now)}), UI.XS, UI.LAVENDER))
	sheet.body.add_child(info)
	var g := UI.grid(2, 12, 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cat in DB.categories:
		var locked := lvl < int(cat.get("unlock_level", 1))
		var tv := float(trends.get(cat.id, 0.0))
		var desc := ""
		if locked:
			desc = Loc.t("lock_level", {"n": int(cat.unlock_level)})
		elif tv > 0.0:
			desc = Loc.t("vw_trend_up", {"p": int(round(tv * 100))})
		elif tv < 0.0:
			desc = Loc.t("vw_trend_down", {"p": int(round(-tv * 100))})
		if cat.id in types and not locked:
			desc = (desc + " · " if desc != "" else "") + Loc.t("vw_fav")
		var c := UI.choice_card(str(cat.icon), Loc.n(cat.name), desc, Color(str(cat.color)))
		c.button_pressed = draft.category == cat.id
		c.disabled = locked
		if tv >= 0.5 and not locked:
			var hot := UI.badge(Loc.t("vw_hot"))
			hot.position = Vector2(8, 8)
			c.add_child(hot)
		c.toggled.connect(func(on: bool):
			if on and draft.category != cat.id:
				draft.category = cat.id
				draft.topic = ""
				draft.title = ""
			_show())
		g.add_child(c)
	sheet.body.add_child(g)


func _topic_text(id: String) -> String:
	var t := DB.topic(id)
	return str(t.get(Loc.lang, t.get("fr", "")))


func _topic_step() -> void:
	var cat := DB.cat(str(draft.category))
	var recent: Array = []
	for v in (Game.state.videos as Array).slice(-5):
		recent.append(v.get("topic", ""))
	for tp in cat.get("topics", []):
		var txt := str(tp.get(Loc.lang, tp.fr))
		var b := UI.choice_card("toby" if "toby" in str(tp.id) else str(cat.icon), txt, Loc.t("vw_recent") if tp.id in recent else "")
		b.custom_minimum_size.y = 110
		b.button_pressed = draft.topic == tp.id
		b.toggled.connect(func(on: bool):
			if on:
				draft.topic = tp.id
				draft.title = txt
				if "toby" in str(tp.id):
					draft.toby = bool(Game.state.profile.toby_adopted)
			_show())
		sheet.body.add_child(b)


func _title_step() -> void:
	_title_edit = LineEdit.new()
	_title_edit.text_submitted.connect(func(_t: String): _title_edit.release_focus())
	_title_edit.max_length = 60
	_title_edit.text = str(draft.title)
	_title_edit.custom_minimum_size.y = 96
	_title_edit.placeholder_text = Loc.t("vw_title_ph")
	sheet.body.add_child(_title_edit)
	var meter := UI.bar(Sim.title_quality(str(draft.title)), UI.GREEN, 20)
	sheet.body.add_child(meter)
	var tip := UI.para("", UI.XS, UI.LAVENDER)
	sheet.body.add_child(tip)
	var upd := func():
		var q := Sim.title_quality(str(draft.title))
		meter.value = q
		var n := str(draft.title).strip_edges().length()
		tip.text = Loc.t("vw_title_short") if n < 12 else (Loc.t("vw_title_long") if n > 48 else (Loc.t("vw_title_caps") if q < 0.85 else Loc.t("vw_title_good")))
	upd.call()
	_title_edit.text_changed.connect(func(t: String):
		draft.title = t
		upd.call()
		_validate())
	sheet.body.add_child(UI.label(Loc.t("vw_suggestions"), UI.S, UI.LAVENDER, "title"))
	var base := _topic_text(str(draft.topic))
	var pseudo := str(Game.state.profile.pseudo)
	var ideas: Array[String] = [base, Loc.t("vw_sug_1", {"t": base}), Loc.t("vw_sug_2", {"t": base, "p": pseudo})]
	if Game.state.profile.toby_adopted:
		ideas.append(Loc.t("vw_sug_toby", {"t": base}))
	var city := DB.city(str(Game.state.city.current))
	ideas.append(Loc.t("vw_sug_city", {"t": base, "c": Loc.n(city.name)}))
	for s in ideas:
		var c := UI.chip(s.substr(0, 60))
		c.toggle_mode = false
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.pressed.connect(func():
			draft.title = s.substr(0, 60)
			_title_edit.text = draft.title
			upd.call()
			_validate())
		sheet.body.add_child(c)


func _thumb_step() -> void:
	var th: Dictionary = draft.thumb
	if str(th.bg) == "":
		th.bg = str(DB.cat(str(draft.category)).get("color", "#7045D6"))
	if str(th.icon) == "":
		th.icon = str(DB.cat(str(draft.category)).get("icon", "star"))
	th.toby = bool(draft.toby)
	var preview := Widgets.Thumb.new(th, str(draft.category), 560, str(draft.title))
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sheet.body.add_child(preview)
	var score_bar := UI.bar(0.5, UI.GOLD, 20)
	sheet.body.add_child(score_bar)
	var refresh := func():
		_compute_thumb_score()
		preview.data = th.duplicate()
		preview.data["cat"] = draft.category
		preview.queue_redraw()
		score_bar.value = float(th.score)
	refresh.call()
	# texte
	var te := LineEdit.new()
	te.text_submitted.connect(func(_t: String): te.release_focus())
	te.max_length = 14
	te.placeholder_text = Loc.t("vw_thumb_text_ph")
	te.text = str(th.text)
	te.text_changed.connect(func(t: String):
		th.text = t
		refresh.call())
	sheet.body.add_child(UI.label(Loc.t("vw_thumb_text"), UI.S, UI.LAVENDER, "title"))
	sheet.body.add_child(te)
	# couleurs
	sheet.body.add_child(UI.label(Loc.t("vw_thumb_bg"), UI.S, UI.LAVENDER, "title"))
	var fc := HFlowContainer.new()
	fc.add_theme_constant_override("h_separation", 10)
	fc.add_theme_constant_override("v_separation", 10)
	for col in THUMB_COLORS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 70)
		b.focus_mode = Control.FOCUS_NONE
		var s := UI.flat(Color(col), 35, UI.GOLD if th.bg == col else Color(1, 1, 1, 0.3), 5 if th.bg == col else 2)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, s)
		UI.press_fx(b, "select")
		b.pressed.connect(func():
			th.bg = col
			th.fg = "#2A1A4A" if col in ["#FFD45C", "#FAF8FF", "#65DDE7"] else "#FFFFFF"
			_show())
		fc.add_child(b)
	sheet.body.add_child(fc)
	# style
	sheet.body.add_child(UI.label(Loc.t("vw_thumb_style"), UI.S, UI.LAVENDER, "title"))
	var sr := UI.hbox(10)
	for i in 4:
		var c := UI.chip(Loc.t("vw_style_%d" % i), int(th.style) == i)
		c.pressed.connect(func():
			th.style = i
			_show())
		sr.add_child(c)
	sheet.body.add_child(sr)
	# pictogramme
	sheet.body.add_child(UI.label(Loc.t("vw_thumb_icon"), UI.S, UI.LAVENDER, "title"))
	var ic := HFlowContainer.new()
	ic.add_theme_constant_override("h_separation", 10)
	ic.add_theme_constant_override("v_separation", 10)
	var icons: Array = [str(DB.cat(str(draft.category)).icon)] + THUMB_ICONS
	for name in icons:
		var b := UI.icon_button(name, "pink" if th.icon == name else "dark", 76)
		b.pressed.connect(func():
			th.icon = name
			_show())
		ic.add_child(b)
	sheet.body.add_child(ic)
	if Game.state.profile.toby_adopted:
		var tc := UI.chip(Loc.t("vw_with_toby"), bool(draft.toby), "pink")
		tc.pressed.connect(func():
			draft.toby = not bool(draft.toby)
			_show())
		sheet.body.add_child(tc)


## Score de miniature : lisible, contrastée, avec un texte court et un visuel.
func _compute_thumb_score() -> void:
	var th: Dictionary = draft.thumb
	var s := 0.4
	var n := str(th.text).strip_edges().length()
	if n >= 2 and n <= 12:
		s += 0.2
	elif n > 12:
		s += 0.1
	if int(th.style) != 0:
		s += 0.1
	if str(th.icon) != "" and str(th.icon) != str(DB.cat(str(draft.category)).get("icon", "")):
		s += 0.1
	if str(th.bg) != str(DB.cat(str(draft.category)).get("color", "")):
		s += 0.1
	if bool(draft.toby):
		s += 0.1
	th.score = clampf(s, 0.0, 1.0)
	th.toby = bool(draft.toby)


func _summary_step() -> void:
	_compute_thumb_score()
	var ex := Sim.expected(Game.state, draft, _now)
	var q := Sim.quality(Game.state, draft, _now)
	var times := Sim.production_times(Game.state, str(draft.format), _now)
	var card := UI.card(Color("#3B2770"), 26, 20)
	var v := UI.vbox(12)
	var h := UI.hbox(16)
	var th := Widgets.Thumb.new(draft.thumb, str(draft.category), 240, str(draft.title))
	h.add_child(th)
	var tv := UI.vbox(6)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tl := UI.label(str(draft.title), UI.M, UI.WHITE, "title_bold")
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(tl)
	tv.add_child(UI.label("%s · %s" % [Loc.n(DB.fmt(str(draft.format)).name), Loc.n(DB.cat(str(draft.category)).name)], UI.XS, UI.LAVENDER))
	h.add_child(tv)
	v.add_child(h)
	card.add_child(v)
	sheet.body.add_child(card)
	sheet.body.add_child(UI.label(Loc.t("vw_quality"), UI.S, UI.LAVENDER, "title"))
	var stars := UI.hbox(6)
	var nstars := clampi(int(round(float(q.total) * 5.0)), 1, 5)
	for i in 5:
		var s := UI.icon("star", 56)
		s.modulate = Color.WHITE if i < nstars else Color(1, 1, 1, 0.2)
		stars.add_child(s)
	sheet.body.add_child(stars)
	sheet.body.add_child(Widgets.stat_row("eq_camera", Loc.t("vw_f_gear"), Loc.percent(float(q.gear))))
	sheet.body.add_child(Widgets.stat_row("chart", Loc.t("vw_f_trend"), ("+" if float(ex.trend) >= 0 else "") + Loc.percent(float(ex.trend)), UI.GREEN if float(ex.trend) > 0 else (UI.RED if float(ex.trend) < 0 else UI.WHITE)))
	if float(ex.new_boost) > 1.0:
		sheet.body.add_child(Widgets.stat_row("sparkle", Loc.t("vw_f_new"), "x%.1f" % float(ex.new_boost), UI.GOLD))
	if float(ex.fatigue) < 0.99:
		sheet.body.add_child(Widgets.stat_row("clock", Loc.t("vw_f_fatigue"), Loc.percent(float(ex.fatigue)), UI.RED))
	sheet.body.add_child(Widgets.stat_row("views", Loc.t("vw_f_views"), "≈ " + Loc.num(float(ex.potential))))
	sheet.body.add_child(Widgets.stat_row("clock", Loc.t("vw_f_time"), Loc.duration(float(times.film) + float(times.edit))))
	sheet.body.add_child(UI.para(Loc.t("vw_minigame_hint"), UI.XS, UI.LAVENDER))
