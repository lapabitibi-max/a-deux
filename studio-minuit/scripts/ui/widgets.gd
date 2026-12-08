class_name Widgets
extends RefCounted
## Composants d'interface plus riches : feuille modale, graphique en ligne,
## miniature de vidéo fictive.


## Feuille modale (fond assombri + carte qui monte du bas).
class Sheet:
	extends Control
	signal closed
	var body: VBoxContainer
	var card: PanelContainer
	var header: HBoxContainer
	var scroll: ScrollContainer
	var footer: VBoxContainer
	var _closing := false
	var _full := false
	var dim: ColorRect

	var _kb := 0.0

	## Clavier Android ouvert : la fiche se raccourcit pour garder les boutons du bas visibles.
	func _process(_d: float) -> void:
		if card == null:
			return
		var kh := float(DisplayServer.virtual_keyboard_get_height())
		if kh > 0.0:
			kh *= get_viewport().get_visible_rect().size.y / maxf(1.0, float(DisplayServer.window_get_size().y))
		if absf(kh - _kb) > 1.0:
			_kb = kh
			card.offset_bottom = -kh
			if kh > 0.0:
				if scroll:
					scroll.follow_focus = true

	func _init(title_text: String, full := false, closable := true) -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		dim = ColorRect.new()
		dim.color = Color(0.05, 0.01, 0.12, 0.72)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		if closable:
			dim.gui_input.connect(func(ev):
				if ev is InputEventScreenTouch and not ev.pressed:
					close())
		add_child(dim)
		card = PanelContainer.new()
		var st := UI.flat(Color("#2B1A55"), 0)
		st.corner_radius_top_left = 44
		st.corner_radius_top_right = 44
		st.content_margin_left = 28
		st.content_margin_right = 28
		st.content_margin_top = 24
		st.content_margin_bottom = 36
		st.border_width_top = 4
		st.border_color = Color("#6A48C8")
		card.add_theme_stylebox_override("panel", st)
		card.anchor_right = 1.0
		card.anchor_bottom = 1.0
		_full = full
		card.anchor_top = 0.06 if full else 0.3
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(card)
		var v := UI.vbox(16)
		card.add_child(v)
		header = UI.hbox(12)
		var t := UI.title(title_text, UI.L, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header.add_child(t)
		if closable:
			var x := UI.icon_button("close", "dark", 68)
			x.pressed.connect(close)
			header.add_child(x)
		v.add_child(header)
		scroll = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		body = UI.vbox(16)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(body)
		footer = UI.vbox(12)
		v.add_child(footer)

	func _ready() -> void:
		if not _full:
			# fenêtre courte : hauteur ajustée au contenu (30 % à 70 % de l'écran)
			modulate.a = 0.0
			await get_tree().process_frame
			fit_height()
		if UI.reduced_motion:
			modulate.a = 1.0
			return
		modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "modulate:a", 1.0, 0.18)
		await get_tree().process_frame
		var y := card.position.y
		card.position.y = y + 220
		var tw2 := create_tween()
		tw2.tween_property(card, "position:y", y, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	## Fenêtre à hauteur fixe qui laisse voir le haut de l'écran (ex. aperçu 3D).
	func set_fixed_top(anchor: float, dim_alpha := 0.15) -> void:
		_full = true
		card.anchor_top = anchor
		dim.color.a = dim_alpha

	func fit_height() -> void:
		if _full or size.y <= 0.0:
			return
		var need := header.get_combined_minimum_size().y + body.get_combined_minimum_size().y
		need += footer.get_combined_minimum_size().y + 16.0 * 2.0 + 60.0 + 8.0
		card.anchor_top = 1.0 - clampf(need / size.y, 0.3, 0.7)

	func close() -> void:
		if _closing:
			return
		_closing = true
		closed.emit()
		if UI.reduced_motion:
			queue_free()
			return
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.15)
		tw.tween_callback(queue_free)


## Graphique en ligne (données réelles : historique ou vues d'une vidéo).
class LineChart:
	extends Control
	var points: PackedVector2Array = []
	var color := Color("#FF62D0")
	var fill := true
	var label_fmt := Callable()

	func _init(pts: PackedVector2Array = PackedVector2Array(), c := Color("#FF62D0"), h := 260) -> void:
		points = pts
		color = c
		custom_minimum_size = Vector2(0, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_points(pts: PackedVector2Array) -> void:
		points = pts
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(8, 12), size - Vector2(16, 44))
		draw_style_box(UI.flat(Color(0, 0, 0, 0.22), 18), Rect2(Vector2.ZERO, size))
		for i in 4:
			var y := r.position.y + r.size.y * i / 3.0
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.08), 2.0)
		if points.size() < 2:
			draw_string(UI.font("body"), Vector2(r.position.x + 12, r.position.y + r.size.y / 2.0), Loc.t("chart_empty"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(UI.S * UI.text_scale), Color(1, 1, 1, 0.6))
			return
		var x0 := points[0].x
		var x1 := points[points.size() - 1].x
		var y0 := INF
		var y1 := -INF
		for p in points:
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
		if is_equal_approx(y0, y1):
			y1 = y0 + 1.0
		if is_equal_approx(x0, x1):
			x1 = x0 + 1.0
		var pts := PackedVector2Array()
		for p in points:
			pts.append(Vector2(r.position.x + (p.x - x0) / (x1 - x0) * r.size.x, r.end.y - (p.y - y0) / (y1 - y0) * r.size.y))
		if fill:
			var poly := pts.duplicate()
			poly.append(Vector2(pts[pts.size() - 1].x, r.end.y))
			poly.append(Vector2(pts[0].x, r.end.y))
			var cols := PackedColorArray()
			for i in poly.size():
				cols.append(Color(color, 0.22))
			draw_polygon(poly, cols)
		draw_polyline(pts, color, 4.0, true)
		draw_circle(pts[pts.size() - 1], 8.0, color)
		var f := UI.font("title")
		var fs := int(UI.XS * UI.text_scale)
		draw_string(f, Vector2(r.position.x + 6, size.y - 8), Loc.num(y0), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.6))
		draw_string(f, Vector2(r.end.x - 200, size.y - 8), Loc.num(y1), HORIZONTAL_ALIGNMENT_RIGHT, 200, fs, Color(1, 1, 1, 0.85))


## Miniature d'une vidéo fictive : fond coloré, pictogramme, texte, pastille.
class Thumb:
	extends Control
	var data: Dictionary = {}
	var texture: Texture2D:
		set(v):
			texture = v
			queue_redraw()

	func _init(thumb: Dictionary, cat_id: String, w := 260, title := "") -> void:
		data = thumb.duplicate()
		data["cat"] = cat_id
		custom_minimum_size = Vector2(w, w * 9.0 / 16.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		# photo 3D (avatar + Toby) rendue par le studio photo du jeu
		Thumbs.request({"title": title, "category": cat_id, "published_at": 0}, self)

	func _draw() -> void:
		var bg := Color(str(data.get("bg", DB.cat(str(data.get("cat", "vlog"))).get("color", "#7045D6"))))
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(UI.flat(bg, 16), r)
		if texture:
			var ts := texture.get_size()
			var k := maxf(size.x / ts.x, size.y / ts.y)
			var src := Rect2((ts - size / k) * 0.5, size / k)
			draw_texture_rect_region(texture, Rect2(Vector2(4, 4), size - Vector2(8, 8)), src, Color(bg.lightened(0.55), 1.0))
		# bandes décoratives
		var st := int(data.get("style", 0))
		if st == 1:
			for i in 6:
				draw_line(Vector2(i * size.x / 5.0, 0), Vector2(i * size.x / 5.0 - size.y * 0.5, size.y), Color(1, 1, 1, 0.12), size.x / 14.0)
		elif st == 2:
			draw_circle(size * Vector2(0.78, 0.4), size.y * 0.42, Color(1, 1, 1, 0.16))
		elif st == 3:
			draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), Color(0, 0, 0, 0.25))
		var ic := UI.icon_tex(str(data.get("icon", DB.cat(str(data.get("cat", "vlog"))).get("icon", "video"))))
		if ic:
			var s := size.y * (0.3 if texture else 0.62)
			draw_texture_rect(ic, Rect2(Vector2(size.x * 0.05, size.y * 0.08), Vector2(s, s)), false)
		var txt := str(data.get("text", ""))
		if txt != "":
			var f := UI.font("title_bold")
			# texte en bas de l'image : il ne cache jamais le visage
			var fs := int(size.y * (0.17 if texture else 0.2))
			var tw := size.x * 0.9
			var tp := Vector2(size.x * 0.05, size.y * 0.92) if texture else Vector2(size.x * 0.05, size.y * 0.6)
			draw_string_outline(f, tp, txt, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 9, Color("#2A1A4A"))
			draw_string(f, tp, txt, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, Color(str(data.get("fg", "#FFFFFF"))))
		if data.get("toby", false) and texture == null:
			var tt := UI.icon_tex("toby")
			if tt:
				draw_texture_rect(tt, Rect2(Vector2(size.x * 0.72, size.y * 0.5), Vector2(size.y * 0.45, size.y * 0.45)), false)
		draw_style_box(UI.flat(Color(0, 0, 0, 0), 16, Color(1, 1, 1, 0.25), 3), r)


## Ligne « icône + libellé + valeur » pour les récapitulatifs.
static func stat_row(icon_name: String, label_text: String, value_text: String, color := Color.WHITE) -> HBoxContainer:
	var h := UI.hbox(14)
	h.add_child(UI.icon(icon_name, 48))
	var l := UI.label(label_text, UI.S, Color(1, 1, 1, 0.8))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(UI.label(value_text, UI.M, color, "title_bold"))
	return h


## Petite tuile de statistique (valeur en grand + libellé).
static func stat_tile(icon_name: String, value_text: String, label_text: String) -> PanelContainer:
	var c := UI.card(Color("#3B2770"), 24, 16)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(4)
	var h := UI.hbox(8)
	h.add_child(UI.icon(icon_name, 40))
	h.add_child(UI.label(value_text, UI.L, UI.WHITE, "title_bold"))
	v.add_child(h)
	v.add_child(UI.label(label_text, UI.XS, UI.LAVENDER))
	c.add_child(v)
	return c
