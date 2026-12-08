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
	# une seule carte : chaque ville débloque son logement
	_box = UI.vbox(16)
	v.add_child(_box)
	_sel = str(Game.state.city.current)
	rebuild()


func rebuild() -> void:
	UI.clear(_box)
	_build_map()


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


func _blob(c: Vector2, r: float, seed: int, k := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var n := 1.0 + 0.13 * sin(a * 3.0 + seed) + 0.08 * sin(a * 5.0 + seed * 1.7)
		pts.append(c + Vector2(cos(a), sin(a) * 0.62) * r * n * k)
	return pts


## Carte illustrée : océan, îles avec plage, arbres et immeubles, routes, nuages, épingles.
func _draw_map() -> void:
	var s := _map.size
	_map.draw_style_box(UI.flat(Color("#3FA7E8"), 30, UI.WHITE, 4), Rect2(Vector2.ZERO, s))
	_map.draw_circle(s * 0.5, s.x * 0.42, Color(0.6, 0.9, 1.0, 0.18))
	for i in 12:
		var y := s.y * (i + 0.5) / 12.0
		for k in 5:
			var x := fmod(k * s.x / 4.0 + i * 53.0, s.x)
			_map.draw_arc(Vector2(x, y), 12, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.22), 3)
	var lvl := int(Game.state.res.level)
	# routes vers les villes visitées
	var home := _city_px(DB.city("nova_bay"))
	for id in Game.state.city.visited:
		if id != "nova_bay":
			_dashed(home, _city_px(DB.city(id)))
	for c in DB.cities:
		var p := _city_px(c)
		var seed := str(c.id).hash() % 1000
		var ok := lvl >= int(c.level)
		var grass := Color("#6CCB5F") if ok else Color("#8A93A8")
		var sand := Color("#F4DDA6") if ok else Color("#B8B4C4")
		_map.draw_colored_polygon(_blob(p + Vector2(0, 14), 64, seed), Color(0.05, 0.2, 0.45, 0.25))
		_map.draw_colored_polygon(_blob(p + Vector2(0, 6), 64, seed), Color("#2E8A4A") if ok else Color("#6A6F80"))
		_map.draw_colored_polygon(_blob(p, 64, seed), sand)
		_map.draw_colored_polygon(_blob(p + Vector2(0, -4), 54, seed, 0.95), grass)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		# immeubles (couleur de la ville)
		var bc := Color(str(c.color)) if ok else Color("#7C7890")
		for bi in 4:
			var bx := p.x - 28 + bi * 15 + rng.randf_range(-3, 3)
			var bh := rng.randf_range(22, 46)
			_map.draw_rect(Rect2(bx, p.y - 6 - bh, 13, bh), bc.darkened(0.15 * (bi % 2)))
			for wy in range(int(p.y - bh), int(p.y - 10), 8):
				_map.draw_rect(Rect2(bx + 3, wy, 3, 4), Color("#FFF1B8"))
				_map.draw_rect(Rect2(bx + 8, wy, 3, 4), Color("#FFF1B8"))
		# arbres
		for ti in 4:
			var tp := p + Vector2(rng.randf_range(-46, 46), rng.randf_range(4, 18))
			if absf(tp.x - p.x) < 30 and tp.y < p.y + 8:
				tp.x += 40.0 * signf(tp.x - p.x + 0.1)
			_map.draw_rect(Rect2(tp.x - 2, tp.y - 6, 4, 10), Color("#8A5A3A"))
			_map.draw_circle(tp + Vector2(0, -10), 9, Color("#3FA65A") if ok else Color("#7F8796"))
	# nuages
	for k in 3:
		var cp := Vector2(s.x * (0.2 + 0.3 * k), s.y * (0.08 + 0.38 * (k % 2)))
		for d in [Vector2(-18, 0), Vector2(0, -8), Vector2(18, 0)]:
			_map.draw_circle(cp + d, 16, Color(1, 1, 1, 0.75))
	var plane := UI.icon_tex("plane")
	if plane:
		_map.draw_texture_rect(plane, Rect2(Vector2(s.x * 0.42, s.y * 0.04), Vector2(56, 56)), false)
	var f := UI.font("title_bold")
	for c in DB.cities:
		var p := _city_px(c)
		var unlocked := lvl >= int(c.level)
		var is_cur: bool = c.id == Game.state.city.current
		if c.id == _sel:
			# épingle rouge
			_map.draw_circle(p + Vector2(0, -78), 22, Color("#FF4D5E"))
			_map.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -66), p + Vector2(16, -66), p + Vector2(0, -40)]), Color("#FF4D5E"))
			_map.draw_circle(p + Vector2(0, -78), 9, Color.WHITE)
		var ic := UI.icon_tex("house" if is_cur else ("lock" if not unlocked else ""))
		if ic and c.id != _sel:
			_map.draw_texture_rect(ic, Rect2(p + Vector2(-20, -74), Vector2(40, 40)), false)
		var name := Loc.n(c.name)
		var fs := int(18 * UI.text_scale)
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pill := Rect2(p + Vector2(-w / 2.0 - 12, 28), Vector2(w + 24, 32))
		_map.draw_style_box(UI.flat(Color("#2A1A4A") if c.id != _sel else Color("#4A2C9A"), 16, UI.WHITE, 2), pill)
		_map.draw_string(f, p + Vector2(-w / 2.0, 51), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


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
	var card := UI.card(Color("#F6F1FF"), 28, 20, Color("#B99BFF"), 3)
	var v := UI.vbox(10)
	v.add_child(UI.title(Loc.n(c.name), UI.L, UI.INK, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UI.para(Loc.n(c.desc), 20, Color("#5A4A88")))
	var tr: Array = []
	for t in c.get("trends", []):
		tr.append(Loc.n(DB.cat(str(t)).get("name", {})))
	var r1 := Widgets.stat_row("chart", Loc.t("wd_trends"), ", ".join(tr), UI.INK)
	var r2 := Widgets.stat_row("views", Loc.t("wd_bonus"), Loc.percent(float(c.bonus.get("views", 0.0))), Color("#2F9E3A"))
	for r in [r1, r2]:
		(r.get_child(1) as Label).add_theme_color_override("font_color", Color("#5A4A88"))
		v.add_child(r)
	var hp := DB.prop(str(c.get("home", "")))
	if not hp.is_empty():
		var frame := Panel.new()
		frame.custom_minimum_size = Vector2(0, 260)
		frame.add_theme_stylebox_override("panel", UI.flat(Color("#2B1A55"), 22))
		frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var shot_tr := TextureRect.new()
		shot_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shot_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shot_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.add_child(shot_tr)
		GearShot.request("@home", str(hp.id), shot_tr)
		v.add_child(frame)
		var hh := UI.hbox(10)
		hh.add_child(UI.icon("house", 48))
		var hv := UI.vbox(2)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hv.add_child(UI.label(Loc.n(hp.name), UI.M, UI.INK, "title_bold"))
		hv.add_child(UI.label("%d m²" % int(hp.get("area", 0)), UI.XS, Color("#5A4A88")))
		hh.add_child(hv)
		v.add_child(hh)
		v.add_child(UI.para(Loc.n(hp.desc), 19, Color("#5A4A88")))
		var perks: Dictionary = hp.perks
		v.add_child(UI.label(Loc.t("wd_perks", {"q": Loc.percent(float(perks.quality)), "v": Loc.percent(float(perks.views)), "o": int(perks.offline_h), "r": Loc.percent(float(perks.revenue))}), UI.XS, Color("#2F9E3A"), "title"))
	var b: Button
	var owned: bool = str(c.get("home", "")) in Game.state.properties.owned
	if id == Game.state.city.current and str(c.get("home", "")) == str(Game.state.properties.active):
		b = UI.button(Loc.t("wd_you_are_here"), "dark", "pin", UI.S, 84)
		b.disabled = true
	elif lvl < int(c.level):
		b = UI.button(Loc.t("lock_level", {"n": int(c.level)}), "dark", "lock", UI.S, 84)
		b.disabled = true
	else:
		var price := 0.0 if owned or hp.is_empty() else float(hp.price)
		b = UI.button(Loc.t("wd_move_in") if price <= 0.0 else Loc.t("wd_move_in_c", {"c": Loc.num(price)}), "gold", "house", UI.M, 90)
		b.disabled = price > 0.0 and not Game.can_afford(price)
		b.pressed.connect(func():
			if Game.relocate(id):
				Sfx.play("door")
				Sfx.play("chime")
				moved.emit()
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
