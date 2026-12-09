extends Control
## Onglet « Monde » : parcours des 13 villes dans l'ordre (une ville = un logement
## unique + un environnement unique), carte permanente « Prochaine destination »
## et aperçu 3D manipulable du logement avant d'emménager.

signal moved

var _box: VBoxContainer
var _sel := ""
var _detail: VBoxContainer
var _viewer: HomeViewer
var _path: Control
var move_btn: Button = null      # cible du tutoriel (Emménager)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var m := UI.margin(22, 20, 22, 40)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(m)
	var v := UI.vbox(18)
	m.add_child(v)
	v.add_child(UI.title(Loc.t("tab_world"), UI.XL, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	_box = UI.vbox(18)
	v.add_child(_box)
	rebuild()


func rebuild() -> void:
	UI.clear(_box)
	move_btn = null
	_viewer = null
	_build_next()
	_build_path()
	_detail = UI.vbox(12)
	_box.add_child(_detail)
	if _sel != "":
		_show_city(_sel)


# ------------------------------------------------------------ prochaine destination
func _cond_row(parent: Control, ok: bool, text: String) -> void:
	var h := UI.hbox(10)
	var ic := UI.icon("check" if ok else "lock", 34)
	ic.modulate = Color("#2F9E3A") if ok else Color("#C24A6A")
	h.add_child(ic)
	var l := UI.label(text, 21, UI.INK, "title")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	parent.add_child(h)


func _thumb(kind: String, id: String, h: float) -> Control:
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(0, h)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UI.flat(Color("#BFE0F7") if kind == "@city" else Color("#202C55"), 20))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tr)
	GearShot.request(kind, id, tr)
	return frame


func _build_next() -> void:
	var nid := Game.next_city()
	var card := UI.card(Color("#FFF8EC"), 30, 20, UI.GOLD, 4)
	var v := UI.vbox(10)
	var head := UI.hbox(10)
	head.add_child(UI.icon("plane", 40))
	var hl := UI.label(Loc.t("wd_next_title"), UI.S, Color("#B07A12"), "title_bold")
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	v.add_child(head)
	if nid == "":
		v.add_child(UI.label(Loc.t("wd_all_done"), UI.M, UI.INK, "title_bold"))
		v.add_child(UI.para(Loc.t("wd_all_done_sub"), 20, Color("#505D88")))
		card.add_child(v)
		_box.add_child(card)
		return
	var c := DB.city(nid)
	var cs := Game.city_status(nid)
	var hp := DB.prop(str(c.get("home", "")))
	v.add_child(UI.label("%d · %s" % [int(cs.index) + 1, Loc.n(c.name)], UI.L, UI.INK, "title_bold"))
	v.add_child(UI.label(Loc.n(hp.get("name", {})), UI.S, Color("#877BF7"), "title"))
	var pics := UI.hbox(10)
	pics.add_child(_thumb("@city", nid, 190))
	pics.add_child(_thumb("@home", str(hp.get("id", "")), 190))
	v.add_child(pics)
	var lvl := int(Game.state.res.level)
	_cond_row(v, bool(cs.level_ok), Loc.t("wd_need_level", {"n": int(cs.level), "c": lvl}))
	if float(cs.price) > 0.0:
		_cond_row(v, bool(cs.money_ok), Loc.t("wd_need_money", {"p": Loc.num(float(cs.price)), "c": Loc.num(Game.coins())}))
	if int(cs.index) > 0:
		_cond_row(v, bool(cs.prev_ok), Loc.t("wd_need_prev", {"c": str(cs.prev)}))
	var perks: Dictionary = hp.get("perks", {})
	# n'afficher que les bonus non nuls
	var parts: PackedStringArray = []
	for e in [["views", float(c.bonus.get("views", 0.0)) + float(perks.get("views", 0.0))],
			["revenue", float(perks.get("revenue", 0.0))], ["quality", float(perks.get("quality", 0.0))]]:
		if absf(float(e[1])) > 0.0001:
			parts.append("%s %s" % [Loc.t("wd_bonus_" + str(e[0])), Loc.percent(float(e[1]))])
	var bonus := Loc.t("wd_next_bonus", {"list": " · ".join(parts)})
	var bl := UI.label(bonus, 20, Color("#2F9E3A"), "title")
	bl.visible = not parts.is_empty()
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(bl)
	# progression vers le déblocage (niveau et argent)
	var pl := clampf(float(lvl) / maxf(1.0, float(cs.level)), 0.0, 1.0)
	var pm := 1.0 if float(cs.price) <= 0.0 else clampf(Game.coins() / float(cs.price), 0.0, 1.0)
	var prog := minf(pl, pm) if bool(cs.prev_ok) else 0.0
	var ph := UI.hbox(10)
	var bar := UI.bar(prog, UI.GREEN if prog >= 1.0 else Color("#877BF7"), 22, Color("#F7F2E7"))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(bar)
	ph.add_child(UI.label(Loc.t("wd_ready") if prog >= 1.0 else "%d %%" % int(prog * 100.0), 19, UI.INK, "title_bold"))
	v.add_child(ph)
	var row := UI.hbox(10)
	var see := UI.button(Loc.t("wd_preview"), "dark", "views", UI.S, 84)
	see.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	see.pressed.connect(func(): _select(nid))
	row.add_child(see)
	var b := _move_button(nid, cs)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	v.add_child(row)
	card.add_child(v)
	_box.add_child(card)


func _move_button(id: String, cs: Dictionary) -> Button:
	var b: Button
	if str(cs.state) == "current":
		b = UI.button(Loc.t("wd_you_are_here"), "dark", "pin", UI.S, 84)
		b.disabled = true
		return b
	var ok: bool = bool(cs.level_ok) and bool(cs.prev_ok) and bool(cs.money_ok)
	var price: float = float(cs.price)
	b = UI.button(Loc.t("wd_move_in") if price <= 0.0 else Loc.t("wd_move_in_c", {"c": Loc.num(price)}), "gold" if ok else "dark", "house" if ok else "lock", UI.S, 84)
	b.disabled = not ok
	if ok and move_btn == null:
		move_btn = b
	b.pressed.connect(func():
		if Game.relocate(id):
			Sfx.play("door")
			Sfx.play("chime")
			_sel = ""
			moved.emit()
			rebuild())
	return b


# ------------------------------------------------------------ parcours
func _cols() -> int:
	var w := get_viewport_rect().size.x
	return 5 if w > 1100 else (4 if w > 800 else 3)


func _build_path() -> void:
	var card := UI.card(Color("#242F52"), 30, 18, Color("#615B9B"), 3)
	var v := UI.vbox(12)
	var head := UI.hbox(10)
	var t := UI.label(Loc.t("wd_path_title"), UI.S, UI.WHITE, "title_bold")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var n_vis := 0
	for c in DB.cities:
		if str(c.id) in Game.state.city.visited:
			n_vis += 1
	head.add_child(UI.label(Loc.t("wd_path_prog", {"a": n_vis, "b": DB.cities.size()}), UI.XS, UI.GOLD, "title"))
	v.add_child(head)
	v.add_child(UI.bar(float(n_vis) / float(DB.cities.size()), UI.GOLD, 14, Color("#334170")))
	var lg := HFlowContainer.new()
	lg.add_theme_constant_override("h_separation", 14)
	for spec in [["pin", "wd_lg_here", UI.GOLD], ["check", "wd_lg_visited", UI.GREEN], ["sparkle", "wd_lg_next", Color("#FFABCC")], ["lock", "wd_lg_locked", UI.LAVENDER]]:
		var h := UI.hbox(4)
		var ic := UI.icon(spec[0], 26)
		ic.modulate = spec[2]
		h.add_child(ic)
		h.add_child(UI.label(Loc.t(spec[1]), 17, UI.LAVENDER))
		lg.add_child(h)
	v.add_child(lg)
	var n: int = DB.cities.size()
	var rows := int(ceil(float(n) / _cols()))
	_path = Control.new()
	_path.custom_minimum_size = Vector2(0, rows * 236.0 + 10.0)
	_path.draw.connect(_draw_path)
	v.add_child(_path)
	for i in n:
		_path.add_child(_stop(DB.cities[i], i))
	_path.resized.connect(_layout_path)
	card.add_child(v)
	_box.add_child(card)
	_layout_path.call_deferred()


## Position (en serpentin) du i-ème arrêt.
func _stop_center(i: int) -> Vector2:
	var cols := _cols()
	var r := i / cols
	var k := i % cols
	if r % 2 == 1:
		k = cols - 1 - k
	var cw := _path.size.x / cols
	return Vector2(cw * (k + 0.5), 236.0 * r + 112.0)


func _layout_path() -> void:
	if _path == null or not is_instance_valid(_path):
		return
	var cw := _path.size.x / _cols()
	for i in _path.get_child_count():
		var node: Control = _path.get_child(i)
		var w := minf(cw - 14.0, 220.0)
		node.size = Vector2(w, 214)
		node.position = _stop_center(i) - Vector2(w / 2.0, 104)
	_path.queue_redraw()


func _draw_path() -> void:
	var n: int = DB.cities.size()
	for i in n - 1:
		var a := _stop_center(i)
		var b := _stop_center(i + 1)
		var done: bool = str(DB.cities[i + 1].id) in Game.state.city.visited
		var col := UI.GOLD if done else Color(0.78, 0.73, 1.00, 0.55)
		var d := b - a
		var steps := maxi(2, int(d.length() / 18.0))
		for s in steps:
			if s % 2 == 0:
				_path.draw_line(a + d * (float(s) / steps), a + d * (float(s + 1) / steps), col, 7.0 if done else 5.0, true)


func _stop(c: Dictionary, i: int) -> Control:
	var cs := Game.city_status(str(c.id))
	var stt := str(cs.state)
	var is_next := str(c.id) == Game.next_city()
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var border := {"current": UI.GOLD, "visited": UI.GREEN, "available": Color("#FFABCC")}.get(stt, Color("#615B9B")) as Color
	if is_next:
		border = Color("#FFABCC")
	var sb := UI.flat(Color("#334170") if stt != "locked" or is_next else Color("#273050"), 24, border, 4 if (stt != "locked" or is_next) else 2)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func(): _select(str(c.id)))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	var th := _thumb("@city", str(c.id), 150)
	if stt == "locked" and not is_next:
		th.modulate = Color(0.78, 0.78, 0.86)
	v.add_child(th)
	var nl := UI.label(Loc.n(c.name), 19, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	nl.clip_text = true
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var sub := Loc.t("lock_level", {"n": int(c.level)}) if not bool(cs.level_ok) else Loc.t("wd_st_" + ("next" if is_next and stt == "next" else stt))
	var sl := UI.label(sub, 15, UI.LAVENDER, "body", HORIZONTAL_ALIGNMENT_CENTER)
	sl.clip_text = true
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sl)
	# numéro d'étape
	var num := Label.new()
	num.text = str(i + 1)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_theme_font_size_override("font_size", 22)
	num.add_theme_color_override("font_color", UI.INK)
	var np := PanelContainer.new()
	np.add_theme_stylebox_override("panel", UI.flat(border if (stt != "locked" or is_next) else Color("#A19CCA"), 20))
	np.custom_minimum_size = Vector2(40, 40)
	np.position = Vector2(-8, -8)
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np.add_child(num)
	b.add_child(np)
	# badge d'état
	var icon := {"current": "pin", "visited": "check", "available": "sparkle"}.get(stt, "sparkle" if is_next else "lock") as String
	var ic := UI.icon(icon, 36)
	ic.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ic.offset_left = -30
	ic.offset_right = 6
	ic.offset_top = -10
	ic.offset_bottom = 26
	ic.modulate = border if (stt != "locked" or is_next) else UI.LAVENDER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	return b


# ------------------------------------------------------------ détail d'une ville
func _select(id: String) -> void:
	_sel = id
	Sfx.play("select")
	_show_city(id)
	await get_tree().process_frame
	var sc := get_child(0) as ScrollContainer
	if sc and is_instance_valid(_detail):
		sc.ensure_control_visible(_detail)


func _show_city(id: String) -> void:
	UI.clear(_detail)
	_viewer = null
	var c := DB.city(id)
	if c.is_empty():
		return
	var cs := Game.city_status(id)
	var hp := DB.prop(str(c.get("home", "")))
	var card := UI.card(Color("#F6F1FF"), 28, 20, Color("#BBAAFF"), 3)
	var v := UI.vbox(10)
	v.add_child(UI.title("%d · %s" % [int(cs.index) + 1, Loc.n(c.name)], UI.L, UI.INK, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UI.para(Loc.n(c.desc), 20, Color("#505D88")))
	# aperçu 3D manipulable : vraie scène du logement + ville
	_viewer = HomeViewer.new()
	v.add_child(_viewer)
	_viewer.show_home(str(hp.get("id", "small_room")), id)
	var cmp := UI.hbox(10)
	var b_new := UI.button(Loc.t("wd_compare_new"), "primary", "house", 19, 64)
	b_new.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_cur := UI.button(Loc.t("wd_compare_cur"), "dark", "back", 19, 64)
	b_cur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_new.pressed.connect(func(): _viewer.show_home(str(hp.get("id", "small_room")), id))
	b_cur.pressed.connect(func(): _viewer.show_home(str(Game.state.properties.active), str(Game.state.city.current)))
	cmp.add_child(b_new)
	cmp.add_child(b_cur)
	v.add_child(cmp)
	v.add_child(UI.label(Loc.t("wd_viewer_hint"), 17, Color("#7C78A3")))
	var tr: Array = []
	for t in c.get("trends", []):
		tr.append(Loc.n(DB.cat(str(t)).get("name", {})))
	var r1 := Widgets.stat_row("chart", Loc.t("wd_trends"), ", ".join(tr), UI.INK)
	var r2 := Widgets.stat_row("views", Loc.t("wd_bonus"), Loc.percent(float(c.bonus.get("views", 0.0))), Color("#2F9E3A"))
	for r in [r1, r2]:
		(r.get_child(1) as Label).add_theme_color_override("font_color", Color("#505D88"))
		v.add_child(r)
	if not hp.is_empty():
		var hh := UI.hbox(10)
		hh.add_child(UI.icon("house", 48))
		var hv := UI.vbox(2)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hv.add_child(UI.label(Loc.n(hp.name), UI.M, UI.INK, "title_bold"))
		hv.add_child(UI.label("%d m²" % int(hp.get("area", 0)), UI.XS, Color("#505D88")))
		hh.add_child(hv)
		v.add_child(hh)
		v.add_child(UI.para(Loc.n(hp.desc), 19, Color("#505D88")))
		var perks: Dictionary = hp.perks
		var pk := UI.label(Loc.t("wd_perks", {"q": Loc.percent(float(perks.quality)), "v": Loc.percent(float(perks.views)), "o": int(perks.offline_h), "r": Loc.percent(float(perks.revenue))}), UI.XS, Color("#2F9E3A"), "title")
		pk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(pk)
	if str(cs.state) != "current":
		_cond_row(v, bool(cs.level_ok), Loc.t("wd_need_level", {"n": int(cs.level), "c": int(Game.state.res.level)}))
		if float(cs.price) > 0.0:
			_cond_row(v, bool(cs.money_ok), Loc.t("wd_need_money", {"p": Loc.num(float(cs.price)), "c": Loc.num(Game.coins())}))
		if int(cs.index) > 0:
			_cond_row(v, bool(cs.prev_ok), Loc.t("wd_need_prev", {"c": str(cs.prev)}))
	v.add_child(_move_button(id, cs))
	card.add_child(v)
	_detail.add_child(card)
	UI.pop_in(card)
