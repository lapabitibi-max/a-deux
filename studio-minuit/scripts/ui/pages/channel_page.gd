extends Control
## Onglet « Chaîne » : page de la chaîne fictive, vidéos (statistiques en
## direct), statistiques (graphiques réels depuis l'historique), communauté
## (réponses prédéfinies, sans texte libre) et créateurs du monde.

var tab := "videos"
var _list: VBoxContainer
var _header: VBoxContainer
var _refresh_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var m := UI.margin(24, 20, 24, 40)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(m)
	var v := UI.vbox(18)
	m.add_child(v)
	_header = UI.vbox(14)
	v.add_child(_header)
	var tabs := UI.hbox(8)
	for t in ["videos", "stats", "community", "creators"]:
		var c := UI.chip(Loc.t("ch_tab_" + t), tab == t, "primary")
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.pressed.connect(func():
			tab = t
			for ch in tabs.get_children():
				ch.set_pressed_no_signal(ch == c)
			_build_list())
		tabs.add_child(c)
	v.add_child(tabs)
	_list = UI.vbox(14)
	v.add_child(_list)
	Game.bump("channel_opened")
	_build_header()
	_build_list()


func _process(delta: float) -> void:
	_refresh_t += delta
	if _refresh_t > 2.0 and visible:
		_refresh_t = 0.0
		_build_header()
		if tab == "videos":
			_refresh_video_rows()


func _build_header() -> void:
	UI.clear(_header)
	var p: Dictionary = Game.state.profile
	var res: Dictionary = Game.state.res
	var prim := Color(str(p.color_primary))
	var acc := Color(str(p.color_accent))
	# carte claire : bannière (scène 3D de la chaîne) + avatar + infos
	var card := PanelContainer.new()
	var cs := UI.flat(Color("#F6F1FF"), 30, Color("#BBAAFF"), 3)
	cs.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", cs)
	var cv := UI.vbox(0)
	card.add_child(cv)
	var banner := Panel.new()
	banner.custom_minimum_size = Vector2(0, 190)
	var bs := UI.flat(prim.darkened(0.35), 30)
	bs.corner_radius_bottom_left = 0
	bs.corner_radius_bottom_right = 0
	banner.add_theme_stylebox_override("panel", bs)
	banner.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var sky := UI.gradient_rect(prim.darkened(0.55), acc.darkened(0.1))
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.add_child(sky)
	var city := Control.new()
	city.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	city.mouse_filter = Control.MOUSE_FILTER_IGNORE
	city.draw.connect(_draw_city.bind(city, prim, acc))
	banner.add_child(city)
	var bt := UI.label(str(p.channel_name), 52, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	bt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bt.add_theme_constant_override("outline_size", 16)
	bt.add_theme_color_override("font_outline_color", prim.darkened(0.6))
	bt.rotation_degrees = -3
	bt.pivot_offset = Vector2(300, 95)
	banner.add_child(bt)
	cv.add_child(banner)
	var h := UI.hbox(16)
	var hm := UI.margin(18, -56, 18, 0)
	hm.add_child(h)
	cv.add_child(hm)
	var av := Panel.new()
	av.custom_minimum_size = Vector2(140, 140)
	av.add_theme_stylebox_override("panel", UI.flat(acc, 70, UI.WHITE, 6))
	av.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture = Portrait.shared_head
	av.add_child(tr)
	h.add_child(av)
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.spacer(0, 58))
	var nh := UI.hbox(6)
	var cn := UI.label(str(p.channel_name), UI.L, UI.INK, "title_bold")
	cn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cn.custom_minimum_size.x = 60
	nh.add_child(cn)
	if float(res.subs) >= 1000.0:
		nh.add_child(UI.icon("check", 34))
	info.add_child(nh)
	info.add_child(UI.label("@" + str(p.pseudo).to_lower().replace(" ", ""), 20, Color("#7C78A3")))
	var ch := DB.chapter_for(int(res.level))
	var lb := UI.label(Loc.t("hud_level", {"n": int(res.level)}) + " · " + Loc.n(ch.get("name", {})), 18, UI.INK, "title_bold")
	var ls := UI.flat(Color("#FFE9A8"), 14, Color("#F2B530"), 2)
	ls.content_margin_left = 10
	ls.content_margin_right = 10
	lb.add_theme_stylebox_override("normal", ls)
	lb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.add_child(lb)
	h.add_child(info)
	var tiles := UI.hbox(6)
	var tm := UI.margin(14, 12, 14, 0)
	tm.add_child(tiles)
	for spec in [["subs", float(res.subs), "st_subs"], ["views", float(res.views_total), "st_views"], ["revenue", float(res.revenue_total), "st_revenue"]]:
		var t := UI.hbox(6)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_child(UI.icon(spec[0], 44))
		var tv := UI.vbox(0)
		tv.add_child(UI.label(Loc.num(spec[1]), UI.M, UI.INK, "title_bold"))
		tv.add_child(UI.label(Loc.t(spec[2]), 17, Color("#7C78A3")))
		t.add_child(tv)
		tiles.add_child(t)
	cv.add_child(tm)
	_header.add_child(card)
	var dp := Game.dream_progress()
	if not dp.is_empty():
		var dc := UI.card(Color("#2E3E70"), 24, 18)
		var dv := UI.vbox(8)
		var dh := UI.hbox(10)
		dh.add_child(UI.icon(str(dp.icon), 44))
		var dl := UI.label(Loc.t("ch_dream", {"d": dp.name}), UI.S, UI.WHITE, "title")
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dh.add_child(dl)
		dh.add_child(UI.label("%s / %s" % [Loc.num(float(dp.value)), Loc.num(float(dp.target))], UI.XS, UI.LAVENDER))
		dv.add_child(dh)
		dv.add_child(UI.bar(float(dp.ratio), UI.GOLD, 18))
		dc.add_child(dv)
		_header.add_child(dc)


## Silhouette de ville nocturne (fictive) pour la bannière.
func _draw_city(c: Control, prim: Color, acc: Color) -> void:
	var w := c.size.x
	var h := c.size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	c.draw_circle(Vector2(w * 0.82, h * 0.25), 22, Color(1, 0.95, 0.85, 0.9))
	var x := -10.0
	while x < w:
		var bw := rng.randf_range(34, 70)
		var bh := rng.randf_range(h * 0.25, h * 0.75)
		var col := prim.darkened(rng.randf_range(0.45, 0.7))
		c.draw_rect(Rect2(x, h - bh, bw - 4, bh), col)
		var wy := h - bh + 10
		while wy < h - 10:
			var wx := x + 6
			while wx < x + bw - 12:
				if rng.randf() < 0.45:
					c.draw_rect(Rect2(wx, wy, 6, 8), Color("#FFD98A") if rng.randf() < 0.7 else acc.lightened(0.3))
				wx += 12
			wy += 16
		x += bw


func _build_list() -> void:
	UI.clear(_list)
	match tab:
		"videos": _videos()
		"stats": _stats()
		"community": _community()
		"creators": _creators()


# ------------------------------------------------------------ vidéos
func _videos() -> void:
	var vids: Array = Game.state.videos
	if vids.is_empty():
		var e := UI.card(Color("#2E3E70"), 26, 26)
		var ev := UI.vbox(12)
		ev.add_child(UI.icon("video", 90))
		ev.add_child(UI.para(Loc.t("ch_empty"), UI.M, UI.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		e.add_child(ev)
		_list.add_child(e)
		return
	var now := Game.now()
	var grid := UI.responsive_grid(600.0, 2, 14)
	_list.add_child(grid)
	for i in range(vids.size() - 1, maxi(-1, vids.size() - 41), -1):
		var v: Dictionary = vids[i]
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.custom_minimum_size.y = 160
		var st := UI.flat(Color("#F6F1FF"), 24, Color("#DCD4FF"), 2)
		for k in ["normal", "hover", "pressed"]:
			row.add_theme_stylebox_override(k, st)
		var h := UI.hbox(16)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(Thumbs.widget(v, 250))
		var tv := UI.vbox(4)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tl := UI.label(str(v.title), 22, UI.INK, "title_bold")
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.max_lines_visible = 2
		tv.add_child(tl)
		var stats := UI.label("", 18, Color("#6C6893"))
		stats.name = "Stats"
		stats.set_meta("vid", i)
		tv.add_child(stats)
		var meta := UI.hbox(6)
		if v.get("viral", false):
			meta.add_child(UI.badge(Loc.t("ch_viral")))
		if float(v.get("trend", 0.0)) > 0.0:
			meta.add_child(UI.badge(Loc.t("vw_hot")))
		tv.add_child(meta)
		h.add_child(tv)
		row.add_child(h)
		UI.press_fx(row)
		row.pressed.connect(_open_video.bind(i))
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(row)
	_refresh_video_rows()


func _refresh_video_rows() -> void:
	var now := Game.now()
	for l in _list.find_children("Stats", "Label", true, false):
		var i := int(l.get_meta("vid"))
		var v: Dictionary = Game.state.videos[i]
		(l as Label).text = Loc.t("ch_row", {"v": Loc.num(float(v.views)), "l": Loc.num(float(v.likes)), "t": Loc.ago(float(v.published_at), now)})


func _open_video(i: int) -> void:
	var v: Dictionary = Game.state.videos[i]
	var sh := Widgets.Sheet.new(str(v.title), true)
	get_tree().root.get_node("Main").add_modal(sh)
	var th := Widgets.Thumb.new(v.get("thumb", {}), str(v.category), 640)
	th.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sh.body.add_child(th)
	sh.body.add_child(UI.label("%s · %s · %s" % [Loc.n(DB.fmt(str(v.format)).name), Loc.n(DB.cat(str(v.category)).name), Loc.ago(float(v.published_at), Game.now())], UI.XS, UI.LAVENDER))
	var g := UI.grid(2, 10, 10)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(Widgets.stat_tile("views", Loc.num(float(v.views)), Loc.t("st_views")))
	g.add_child(Widgets.stat_tile("like", Loc.num(float(v.likes)), Loc.t("st_likes")))
	g.add_child(Widgets.stat_tile("subs", "+" + Loc.num(float(v.subs)), Loc.t("st_subs_gained")))
	g.add_child(Widgets.stat_tile("revenue", Loc.num(float(v.revenue)), Loc.t("st_revenue")))
	sh.body.add_child(g)
	# courbe des vues : calculée avec le même modèle que la simulation
	sh.body.add_child(UI.label(Loc.t("ch_views_curve"), UI.S, UI.LAVENDER, "title"))
	var pts := PackedVector2Array()
	var t0 := float(v.published_at)
	var t1 := maxf(t0 + 60.0, Game.now())
	for k in 30:
		var t := t0 + (t1 - t0) * k / 29.0
		pts.append(Vector2(t, Sim.views_at(v, t)))
	sh.body.add_child(Widgets.LineChart.new(pts, UI.PINK, 240))
	var q := float(v.quality)
	sh.body.add_child(Widgets.stat_row("star", Loc.t("vw_quality"), "%d / 5" % clampi(int(round(q * 5.0)), 1, 5), UI.GOLD))
	# commentaires
	sh.body.add_child(UI.title(Loc.t("ch_comments", {"n": (v.comments as Array).size()}), UI.M, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	for ci in (v.comments as Array).size():
		sh.body.add_child(_comment_card(v, ci))


func _comment_card(v: Dictionary, ci: int) -> Control:
	var cm: Dictionary = v.comments[ci]
	var c := UI.card(Color("#2E3E70") if str(cm.k) != "request" else Color("#37467A"), 22, 16)
	var cv := UI.vbox(8)
	var top := UI.hbox(10)
	top.add_child(UI.label(str(cm.u), UI.XS, UI.TEAL, "title"))
	if str(cm.k) == "request":
		top.add_child(UI.label(Loc.t("ch_request"), UI.XS, UI.GOLD, "title"))
	elif str(cm.k) == "toby":
		top.add_child(UI.icon("paw", 28))
	cv.add_child(top)
	cv.add_child(UI.para(Game.comment_text(cm), UI.S, UI.WHITE))
	if str(cm.r) == "":
		var rr := HFlowContainer.new()
		rr.add_theme_constant_override("h_separation", 8)
		rr.add_theme_constant_override("v_separation", 8)
		for rp in DB.community.replies:
			var b := UI.chip(Loc.n(rp.text))
			b.toggle_mode = false
			b.pressed.connect(func():
				Game.reply(str(v.id), ci, str(rp.id))
				Sfx.play("heart")
				var p := c.get_parent()
				var idx := c.get_index()
				var nc := _comment_card(v, ci)
				p.add_child(nc)
				p.move_child(nc, idx)
				c.queue_free())
			rr.add_child(b)
		cv.add_child(rr)
	else:
		var rp := {}
		for r in DB.community.replies:
			if r.id == cm.r:
				rp = r
		var rh := UI.hbox(8)
		rh.add_child(UI.icon("comment", 30))
		rh.add_child(UI.label(Loc.t("ch_you_replied", {"r": Loc.n(rp.get("text", {}))}), UI.XS, UI.PINK))
		cv.add_child(rh)
	c.add_child(cv)
	return c


# ------------------------------------------------------------ statistiques
func _stats() -> void:
	var h: Array = Game.state.stats.history
	var res: Dictionary = Game.state.res
	var g := UI.grid(2, 10, 10)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(Widgets.stat_tile("video", str((Game.state.videos as Array).size()), Loc.t("st_videos")))
	g.add_child(Widgets.stat_tile("heart", "%d %%" % int(res.loyalty), Loc.t("st_loyalty")))
	g.add_child(Widgets.stat_tile("xp", str(int(res.level)), Loc.t("st_level")))
	g.add_child(Widgets.stat_tile("trophy", str((Game.state.trophies as Array).size()), Loc.t("st_trophies")))
	_list.add_child(g)
	for spec in [[1, "ch_chart_subs", UI.PINK], [2, "ch_chart_views", UI.TEAL], [3, "ch_chart_revenue", UI.GOLD]]:
		_list.add_child(UI.label(Loc.t(spec[1]), UI.S, UI.LAVENDER, "title"))
		var pts := PackedVector2Array()
		for row in h:
			pts.append(Vector2(float(row[0]), float(row[spec[0]])))
		if h.size() > 0:
			pts.append(Vector2(Game.now(), float([0, res.subs, res.views_total, res.revenue_total][spec[0]])))
		_list.add_child(Widgets.LineChart.new(pts, spec[2], 220))
	_list.add_child(UI.label(Loc.t("ch_by_cat"), UI.S, UI.LAVENDER, "title"))
	var bc: Dictionary = Game.state.stats.by_cat
	var total := 0.0
	for k in bc:
		total += float(bc[k])
	if total <= 0:
		_list.add_child(UI.para(Loc.t("chart_empty"), UI.S, UI.LAVENDER))
	for k in bc:
		var row := UI.hbox(10)
		row.add_child(UI.icon(str(DB.cat(k).get("icon", "video")), 40))
		var l := UI.label(Loc.n(DB.cat(k).get("name", {})), UI.S, UI.WHITE)
		l.custom_minimum_size.x = 200
		row.add_child(l)
		var b := UI.bar(float(bc[k]) / total, Color(str(DB.cat(k).get("color", "#FF62D0"))), 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		row.add_child(UI.label(str(int(bc[k])), UI.S, UI.WHITE, "title"))
		_list.add_child(row)


# ------------------------------------------------------------ communauté
func _community() -> void:
	var res: Dictionary = Game.state.res
	var c := UI.card(Color("#2E3E70"), 24, 18)
	var cv := UI.vbox(8)
	cv.add_child(Widgets.stat_row("heart", Loc.t("st_loyalty"), "%d %%" % int(res.loyalty), UI.PINK))
	cv.add_child(UI.bar(float(res.loyalty) / 100.0, UI.PINK, 18))
	cv.add_child(UI.para(Loc.t("ch_safe_note"), UI.XS, UI.LAVENDER))
	c.add_child(cv)
	_list.add_child(c)
	var vids: Array = Game.state.videos
	var shown := 0
	for i in range(vids.size() - 1, -1, -1):
		var v: Dictionary = vids[i]
		for ci in (v.comments as Array).size():
			if str(v.comments[ci].r) == "":
				_list.add_child(UI.label(str(v.title), UI.XS, UI.LAVENDER))
				_list.add_child(_comment_card(v, ci))
				shown += 1
			if shown >= 12:
				return
	if shown == 0:
		_list.add_child(UI.para(Loc.t("ch_all_replied"), UI.M, UI.WHITE, HORIZONTAL_ALIGNMENT_CENTER))


# ------------------------------------------------------------ créateurs
func _creators() -> void:
	_list.add_child(UI.para(Loc.t("ch_creators_note"), UI.S, UI.LAVENDER))
	var lvl := int(Game.state.res.level)
	for cr in DB.community.creators:
		var c := UI.card(Color("#2E3E70"), 24, 18)
		var h := UI.hbox(14)
		var av := PanelContainer.new()
		av.custom_minimum_size = Vector2(96, 96)
		av.add_theme_stylebox_override("panel", UI.flat(Color(str(cr.color)), 48, UI.WHITE, 4))
		av.add_child(UI.title(str(cr.name).substr(0, 1), UI.XL, UI.WHITE))
		h.add_child(av)
		var v := UI.vbox(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UI.label(str(cr.name), UI.M, UI.WHITE, "title_bold"))
		v.add_child(UI.label("%s · %s" % [Loc.n(DB.cat(str(cr.spec)).get("name", {})), Loc.t("ch_subs_n", {"n": Loc.num(float(cr.subs))})], UI.XS, UI.LAVENDER))
		v.add_child(UI.label(Loc.n(cr.personality), UI.XS, UI.PINK))
		h.add_child(v)
		var ok := lvl >= 8
		var tag := UI.label(Loc.t("ch_collab_ok") if ok else Loc.t("lock_level", {"n": 8}), UI.XS, UI.GREEN if ok else UI.LAVENDER, "title")
		h.add_child(tag)
		c.add_child(h)
		_list.add_child(c)
