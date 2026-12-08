extends Control
## Onglet « Matériel » : chaque emplacement (caméra, audio, ordinateur,
## lumière, décor) avec son niveau actuel, l'amélioration et le prochain
## modèle. Chaque achat change réellement l'objet 3D dans le studio.

signal show_in_studio(slot: String)

var _list: VBoxContainer
var _total: ProgressBar
var _total_lbl: Label


var first_buy: Button = null
var first_upgrade: Button = null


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
	v.add_child(UI.title(Loc.t("tab_gear"), UI.XL, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	var tc := UI.card(Color("#3B2770"), 24, 18)
	var tv := UI.vbox(8)
	_total_lbl = UI.label("", UI.S, UI.WHITE, "title")
	tv.add_child(_total_lbl)
	_total = UI.bar(0.0, UI.TEAL, 20)
	tv.add_child(_total)
	tv.add_child(UI.para(Loc.t("gear_note"), UI.XS, UI.LAVENDER))
	tc.add_child(tv)
	v.add_child(tc)
	_list = UI.vbox(16)
	v.add_child(_list)
	Game.coins_changed.connect(_on_coins)
	rebuild()


func _on_coins(_a: float) -> void:
	if visible:
		rebuild()


func rebuild() -> void:
	first_buy = null
	first_upgrade = null
	UI.clear(_list)
	var g := Sim.gear_quality(Game.state)
	_total.value = clampf(float(g.total), 0.0, 1.0)
	_total_lbl.text = Loc.t("gear_total", {"p": Loc.percent(float(g.total))})
	for s in DB.slots:
		_list.add_child(_slot_card(s))


func _slot_card(s: Dictionary) -> Control:
	var lvl := int(Game.state.res.level)
	var cur := Game.gear_tier(str(s.id))
	var idx := DB.tier_index(str(s.id), str(cur.id))
	var glvl := Sim.gear_level(Game.state, str(cur.id))
	var c := UI.card(Color("#3B2770"), 28, 20)
	var v := UI.vbox(12)
	var h := UI.hbox(14)
	var ic := PanelContainer.new()
	ic.add_theme_stylebox_override("panel", UI.flat(Color("#5A35B8"), 24))
	ic.custom_minimum_size = Vector2(100, 100)
	ic.add_child(UI.icon(str(s.icon), 76))
	h.add_child(ic)
	var tv := UI.vbox(4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label(Loc.n(s.name), UI.XS, UI.LAVENDER, "title"))
	tv.add_child(UI.label(Loc.n(cur.name), UI.M, UI.WHITE, "title_bold"))
	var stars := UI.hbox(2)
	for i in int(DB.equipment.max_level):
		var st := UI.icon("star", 30)
		st.modulate = Color.WHITE if i < glvl else Color(1, 1, 1, 0.2)
		stars.add_child(st)
	stars.add_child(UI.label("  " + Loc.t("gear_tier", {"n": idx + 1, "m": (s.tiers as Array).size()}), UI.XS, UI.LAVENDER))
	tv.add_child(stars)
	h.add_child(tv)
	var see := UI.icon_button("house", "dark", 70)
	see.tooltip_text = Loc.t("gear_see")
	see.pressed.connect(func(): show_in_studio.emit(str(s.id)))
	h.add_child(see)
	v.add_child(h)
	v.add_child(UI.para(Loc.n(cur.get("desc", {})), UI.XS, Color(1, 1, 1, 0.75)))
	# amélioration du modèle actuel
	if glvl < int(DB.equipment.max_level):
		var cost := Sim.upgrade_cost(cur, glvl)
		var up := UI.button(Loc.t("gear_upgrade", {"n": glvl + 1, "c": Loc.num(cost)}), "teal", "coin", UI.S, 80)
		up.disabled = not Game.can_afford(cost)
		if first_upgrade == null and not up.disabled:
			first_upgrade = up
		up.pressed.connect(func():
			if Game.upgrade_gear(str(s.id)):
				Sfx.play("purchase")
				rebuild())
		v.add_child(up)
	# prochain modèle
	var nxt := DB.next_tier(str(s.id), str(cur.id))
	if nxt.is_empty():
		v.add_child(UI.label(Loc.t("gear_max"), UI.S, UI.GOLD, "title"))
	else:
		var nc := UI.card(Color("#2B1A55"), 22, 16, Color("#FFD45C") if lvl >= int(nxt.level) and Game.can_afford(float(nxt.price)) else Color("#5A44A0"), 3)
		var nv := UI.vbox(8)
		# aperçu 3D : l'objet actuel dans le studio → le prochain modèle
		var pv := UI.hbox(6)
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		pv.add_child(_shot(str(s.id), str(cur.id), Loc.t("gear_now")))
		var ar := UI.icon("chevron", 40)
		ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pv.add_child(ar)
		pv.add_child(_shot(str(s.id), str(nxt.id), Loc.t("gear_then")))
		nv.add_child(pv)
		var nh := UI.hbox(10)
		nh.add_child(UI.icon("sparkle", 36))
		var nl := UI.label(Loc.t("gear_next", {"n": Loc.n(nxt.name)}), UI.S, UI.WHITE, "title_bold")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nh.add_child(nl)
		nh.add_child(UI.label(Loc.percent(float(nxt.quality) - float(cur.quality)), UI.S, UI.GREEN, "title"))
		nv.add_child(nh)
		nv.add_child(UI.para(Loc.n(nxt.get("desc", {})), UI.XS, Color(1, 1, 1, 0.75)))
		var buy: Button
		if lvl < int(nxt.level):
			buy = UI.button(Loc.t("lock_level", {"n": int(nxt.level)}), "dark", "lock", UI.S, 80)
			buy.disabled = true
		else:
			buy = UI.button(Loc.t("gear_buy", {"c": Loc.num(float(nxt.price))}), "gold", "coin", UI.S, 84)
			buy.disabled = not Game.can_afford(float(nxt.price))
			if first_buy == null and not buy.disabled:
				first_buy = buy
			buy.pressed.connect(func():
				if Game.buy_next_gear(str(s.id)):
					Sfx.play("purchase")
					Sfx.haptic(40, 0.7)
					rebuild()
					show_in_studio.emit(str(s.id)))
		nv.add_child(buy)
		nc.add_child(nv)
		v.add_child(nc)
	c.add_child(v)
	return c


## Vignette 3D d'un modèle de matériel posé dans le studio du joueur.
func _shot(slot: String, tier_id: String, caption: String) -> Control:
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(150, 110)
	frame.add_theme_stylebox_override("panel", UI.flat(Color("#4A2F8F"), 18))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(tr)
	v.add_child(frame)
	var l := UI.label(caption, UI.XS, UI.LAVENDER, "title")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	GearShot.request(slot, tier_id, tr)
	return v
