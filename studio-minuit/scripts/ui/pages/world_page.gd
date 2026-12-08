extends Control
## Onglet « Monde » : carte illustrée des villes (voyages, tendances locales,
## bonus) et logements (achat, emménagement). Le studio 3D est reconstruit
## à chaque déménagement.

signal moved

var tab := "map"
var _box: VBoxContainer
var _map: Control
var _sel := ""
var _city_card: VBoxContainer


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
	v.add_child(UI.title(Loc.t("tab_world"), UI.XL, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	var tabs := UI.hbox(10)
	for t in ["map", "homes"]:
		var c := UI.chip(Loc.t("wd_tab_" + t), tab == t, "primary")
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.pressed.connect(func():
			tab = t
			for ch in tabs.get_children():
				ch.set_pressed_no_signal(ch == c)
			rebuild())
		tabs.add_child(c)
	v.add_child(tabs)
	_box = UI.vbox(16)
	v.add_child(_box)
	_sel = str(Game.state.city.current)
	rebuild()


func rebuild() -> void:
	UI.clear(_box)
	if tab == "map":
		_build_map()
	else:
		_build_homes()


# ------------------------------------------------------------ carte
func _build_map() -> void:
	var cur := DB.city(str(Game.state.city.current))
	var here := UI.hbox(10)
	here.add_child(UI.icon("pin", 44))
	here.add_child(UI.label(Loc.t("wd_here", {"c": Loc.n(cur.name)}), UI.M, UI.WHITE, "title"))
	_box.add_child(here)
	_map = Control.new()
	_map.custom_minimum_size = Vector2(0, 720)
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_on_map_input)
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.add_child(_map)
	_city_card = UI.vbox(12)
	_box.add_child(_city_card)
	_show_city(_sel)


func _city_px(c: Dictionary) -> Vector2:
	var p: Array = c.pos
	var s := _map.size
	return Vector2(s.x * (0.08 + (float(p[0]) + 4.0) / 12.4 * 0.84), s.y * (0.1 + (float(p[1]) + 4.0) / 9.0 * 0.8))


func _draw_map() -> void:
	var s := _map.size
	_map.draw_style_box(UI.flat(Color("#3E63C9"), 34), Rect2(Vector2.ZERO, s))
	# vagues
	for i in 14:
		var y := s.y * (i + 0.5) / 14.0
		for k in 6:
			var x := fmod(k * s.x / 5.0 + i * 37.0, s.x)
			_map.draw_arc(Vector2(x, y), 14, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.12), 3)
	# îles : une tache douce sous chaque ville
	var lvl := int(Game.state.res.level)
	for c in DB.cities:
		var p := _city_px(c)
		var col := Color("#7BC96F") if lvl >= int(c.level) else Color("#5C6A86")
		_map.draw_circle(p + Vector2(4, 8), 58, Color(0, 0, 0, 0.18))
		_map.draw_circle(p, 58, Color("#F2D7A6"))
		_map.draw_circle(p, 50, col)
		_map.draw_circle(p + Vector2(-16, -12), 22, col.lightened(0.15))
	# routes vers les villes visitées
	var home := _city_px(DB.city("nova_bay"))
	for id in Game.state.city.visited:
		if id != "nova_bay":
			_dashed(home, _city_px(DB.city(id)))
	var f := UI.font("title_bold")
	for c in DB.cities:
		var p := _city_px(c)
		var unlocked := lvl >= int(c.level)
		var is_cur: bool = c.id == Game.state.city.current
		var pc := Color(str(c.color)) if unlocked else Color("#4A4560")
		if c.id == _sel:
			_map.draw_circle(p + Vector2(0, -36), 34, Color("#FFD45C"))
		_map.draw_circle(p + Vector2(0, -36), 28, pc)
		_map.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -22), p + Vector2(14, -22), p + Vector2(0, -2)]), pc)
		var ic := UI.icon_tex("house" if is_cur else ("lock" if not unlocked else "pin"))
		if ic:
			_map.draw_texture_rect(ic, Rect2(p + Vector2(-18, -54), Vector2(36, 36)), false)
		var name := Loc.n(c.name)
		var fs := int(UI.XS * UI.text_scale)
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_map.draw_string_outline(f, p + Vector2(-w / 2.0, 40), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color("#2A1A4A"))
		_map.draw_string(f, p + Vector2(-w / 2.0, 40), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _dashed(a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 18.0)
	for i in n:
		if i % 2 == 0:
			_map.draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), Color(1, 1, 1, 0.55), 4)


func _on_map_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and not ev.pressed:
		var best := ""
		var bd := 90.0
		for c in DB.cities:
			var d := (ev.position as Vector2).distance_to(_city_px(c) + Vector2(0, -20))
			if d < bd:
				bd = d
				best = c.id
		if best != "":
			_sel = best
			Sfx.play("select")
			_map.queue_redraw()
			_show_city(best)


func _show_city(id: String) -> void:
	UI.clear(_city_card)
	var c := DB.city(id)
	if c.is_empty():
		return
	var lvl := int(Game.state.res.level)
	var card := UI.card(Color("#3B2770"), 28, 20, Color(str(c.color)), 3)
	var v := UI.vbox(10)
	v.add_child(UI.title(Loc.n(c.name), UI.L, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UI.para(Loc.n(c.desc), UI.S, Color(1, 1, 1, 0.8)))
	var tr: Array = []
	for t in c.get("trends", []):
		tr.append(Loc.n(DB.cat(str(t)).get("name", {})))
	v.add_child(Widgets.stat_row("chart", Loc.t("wd_trends"), ", ".join(tr)))
	v.add_child(Widgets.stat_row("views", Loc.t("wd_bonus"), "+" + Loc.percent(float(c.bonus.get("views", 0.0))), UI.GREEN))
	var b: Button
	if id == Game.state.city.current:
		b = UI.button(Loc.t("wd_you_are_here"), "dark", "pin", UI.S, 84)
		b.disabled = true
	elif lvl < int(c.level):
		b = UI.button(Loc.t("lock_level", {"n": int(c.level)}), "dark", "lock", UI.S, 84)
		b.disabled = true
	else:
		var known: bool = id in Game.state.city.unlocked
		b = UI.button(Loc.t("wd_go_free") if known else Loc.t("wd_go", {"c": Loc.num(float(c.travel_cost))}), "gold", "plane", UI.S, 90)
		b.disabled = not known and not Game.can_afford(float(c.travel_cost))
		b.pressed.connect(func():
			if Game.travel(id):
				Sfx.play("whoosh")
				Sfx.play("chime")
				rebuild())
	v.add_child(b)
	card.add_child(v)
	_city_card.add_child(card)
	UI.pop_in(card)


# ------------------------------------------------------------ logements
func _build_homes() -> void:
	_box.add_child(UI.para(Loc.t("wd_homes_note"), UI.S, UI.LAVENDER))
	var lvl := int(Game.state.res.level)
	var owned: Array = Game.state.properties.owned
	for p in DB.properties:
		var card := UI.card(Color("#3B2770"), 28, 20, UI.GOLD if p.id == Game.state.properties.active else Color("#5A44A0"), 3)
		var v := UI.vbox(10)
		var h := UI.hbox(12)
		h.add_child(UI.icon("house", 64))
		var tv := UI.vbox(2)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UI.label(Loc.n(p.name), UI.M, UI.WHITE, "title_bold"))
		tv.add_child(UI.label("%s · %d m²" % [Loc.n(DB.city(str(p.city)).get("name", {})), int(p.area)], UI.XS, UI.LAVENDER))
		h.add_child(tv)
		v.add_child(h)
		v.add_child(UI.para(Loc.n(p.desc), UI.XS, Color(1, 1, 1, 0.8)))
		var perks: Dictionary = p.perks
		var pl := Loc.t("wd_perks", {"q": Loc.percent(float(perks.quality)), "v": Loc.percent(float(perks.views)), "o": int(perks.offline_h), "r": Loc.percent(float(perks.revenue))})
		v.add_child(UI.label(pl, UI.XS, UI.GREEN))
		var b: Button
		if p.id == Game.state.properties.active:
			b = UI.button(Loc.t("wd_home_current"), "dark", "check", UI.S, 80)
			b.disabled = true
		elif p.id in owned:
			b = UI.button(Loc.t("wd_move"), "teal", "house", UI.S, 84)
			b.pressed.connect(func():
				if Game.move_to(str(p.id)):
					Sfx.play("door")
					moved.emit()
					rebuild())
		elif lvl < int(p.level):
			b = UI.button(Loc.t("lock_level", {"n": int(p.level)}), "dark", "lock", UI.S, 80)
			b.disabled = true
		else:
			b = UI.button(Loc.t("wd_buy", {"c": Loc.num(float(p.price))}), "gold", "coin", UI.S, 84)
			b.disabled = not Game.can_afford(float(p.price))
			b.pressed.connect(func():
				if Game.buy_property(str(p.id)):
					Sfx.play("purchase")
					rebuild())
		v.add_child(b)
		card.add_child(v)
		_box.add_child(card)
