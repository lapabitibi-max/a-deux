extends Control
## Onglet « Matériel » : chaque emplacement (caméra, audio, ordinateur,
## lumière, décor) avec son niveau actuel, l'amélioration et le prochain
## modèle. Chaque achat change réellement l'objet 3D dans le studio.

signal show_in_studio(slot: String)

var _list: GridContainer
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
	var tc := UI.card(Color("#2E3E70"), 24, 18)
	var tv := UI.vbox(8)
	_total_lbl = UI.label("", UI.S, UI.WHITE, "title")
	tv.add_child(_total_lbl)
	_total = UI.bar(0.0, UI.TEAL, 20)
	tv.add_child(_total)
	tv.add_child(UI.para(Loc.t("gear_note"), UI.XS, UI.LAVENDER))
	tc.add_child(tv)
	v.add_child(tc)
	_list = UI.responsive_grid(620.0, 2, 16)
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
		var c := _slot_card(s)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(c)


func _slot_card(s: Dictionary) -> Control:
	var sid := str(s.id)
	var lvl := int(Game.state.res.level)
	var cur := Game.gear_tier(sid)
	var idx := DB.tier_index(sid, str(cur.id))
	var tiers: Array = s.tiers
	var glvl := Sim.gear_level(Game.state, str(cur.id))
	var maxl := int(DB.equipment.max_level)
	var bonus := float(DB.equipment.get("upgrade_bonus", 0.035))
	var c := UI.card(Color("#293456"), 28, 20)
	var v := UI.vbox(12)
	# en-tête : emplacement, modèle actuel, étoiles d'amélioration
	var h := UI.hbox(14)
	var ic := PanelContainer.new()
	ic.add_theme_stylebox_override("panel", UI.flat(Color("#58538B"), 24))
	ic.custom_minimum_size = Vector2(92, 92)
	ic.add_child(UI.icon(str(s.icon), 70))
	h.add_child(ic)
	var tv := UI.vbox(4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label(Loc.n(s.name) + "  ·  " + Loc.t("gear_tier", {"n": idx + 1, "m": tiers.size()}), UI.XS, UI.LAVENDER, "title"))
	var nm := UI.label(Loc.n(cur.name), UI.M, UI.WHITE, "title_bold")
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(nm)
	var stars := UI.hbox(2)
	for i in maxl:
		var st := UI.icon("star", 28)
		st.modulate = Color.WHITE if i < glvl else Color(1, 1, 1, 0.2)
		stars.add_child(st)
	tv.add_child(stars)
	h.add_child(tv)
	var see := UI.icon_button("house", "dark", 70)
	see.tooltip_text = Loc.t("gear_see")
	see.pressed.connect(func(): show_in_studio.emit(sid))
	h.add_child(see)
	v.add_child(h)
	# comparaison 3D isolée : modèle actuel → modèle suivant (ou modèle ultime)
	var nxt := DB.next_tier(sid, str(cur.id))
	var cmp := PanelContainer.new()
	cmp.add_theme_stylebox_override("panel", UI.flat(Color("#FFF5E5"), 24))
	var ch := UI.hbox(4)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	var q_cur := float(cur.quality) + (glvl - 1) * bonus
	ch.add_child(_shot(sid, str(cur.id), Loc.t("gear_now_short"), Loc.t("gear_q", {"p": Loc.percent(q_cur).trim_prefix("+")})))
	if not nxt.is_empty():
		var ar := UI.icon("chevron", 40)
		ar.modulate = Color("#C59A2E")
		ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ch.add_child(ar)
		ch.add_child(_shot(sid, str(nxt.id), Loc.t("gear_next_short"), Loc.t("gear_q", {"p": Loc.percent(float(nxt.quality)).trim_prefix("+")})))
	cmp.add_child(ch)
	v.add_child(cmp)
	v.add_child(UI.para(Loc.n(cur.get("desc", {})), UI.XS, Color(1, 1, 1, 0.75)))
	# 1) améliorer le modèle actuel (étoiles)
	var up_box := _section(Loc.t("gear_sec_upgrade"), "star")
	var uv: VBoxContainer = up_box.get_meta("col")
	if glvl < maxl:
		uv.add_child(UI.para(Loc.t("gear_upgrade_info", {"s": glvl, "m": maxl, "p": Loc.percent(bonus)}), UI.XS, UI.LAVENDER))
		var cost := Sim.upgrade_cost(cur, glvl)
		var up := UI.button(Loc.t("gear_upgrade", {"n": glvl + 1, "c": Loc.num(cost)}), "teal", "coin", UI.S, 78)
		up.disabled = not Game.can_afford(cost)
		if first_upgrade == null and not up.disabled:
			first_upgrade = up
		up.pressed.connect(func():
			if Game.upgrade_gear(sid):
				Sfx.play("purchase")
				rebuild())
		uv.add_child(up)
	else:
		uv.add_child(UI.label(Loc.t("gear_stars_max"), UI.XS, UI.GOLD, "title"))
	v.add_child(up_box)
	# 2) acheter le modèle suivant (remplace l'objet dans le studio)
	var buy_box := _section(Loc.t("gear_sec_buy"), "sparkle")
	var bv: VBoxContainer = buy_box.get_meta("col")
	if nxt.is_empty():
		bv.add_child(UI.label(Loc.t("gear_max"), UI.S, UI.GOLD, "title"))
	else:
		var nh := UI.hbox(10)
		var nl := UI.label(Loc.n(nxt.name), UI.S, UI.WHITE, "title_bold")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nh.add_child(nl)
		nh.add_child(UI.label(Loc.percent(float(nxt.quality) - q_cur), UI.S, UI.GREEN, "title"))
		bv.add_child(nh)
		bv.add_child(UI.para(Loc.n(nxt.get("desc", {})), UI.XS, Color(1, 1, 1, 0.75)))
		var buy: Button
		if lvl < int(nxt.level):
			buy = UI.button(Loc.t("lock_level", {"n": int(nxt.level)}), "dark", "lock", UI.S, 78)
			buy.disabled = true
		else:
			buy = UI.button(Loc.t("gear_buy", {"c": Loc.num(float(nxt.price))}), "gold", "coin", UI.S, 80)
			buy.disabled = not Game.can_afford(float(nxt.price))
			if first_buy == null and not buy.disabled:
				first_buy = buy
			buy.pressed.connect(func():
				if Game.buy_next_gear(sid):
					Sfx.play("purchase")
					Sfx.haptic(40, 0.7)
					rebuild()
					show_in_studio.emit(sid))
		bv.add_child(buy)
	v.add_child(buy_box)
	# 3) objectif ultime : aperçu du meilleur modèle de l'emplacement
	var top: Dictionary = tiers[tiers.size() - 1]
	if str(top.id) != str(cur.id):
		var th := UI.hbox(12)
		var mini := _shot(sid, str(top.id), "", "", Vector2(120, 96))
		mini.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		th.add_child(mini)
		var tl := UI.vbox(2)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tl.add_child(UI.label(Loc.t("gear_ultimate"), UI.XS, UI.GOLD, "title"))
		var tn := UI.label(Loc.n(top.name), UI.S, UI.WHITE, "title_bold")
		tn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.add_child(tn)
		tl.add_child(UI.label(Loc.t("gear_ultimate_info", {"n": int(top.level), "p": Loc.percent(float(top.quality)).trim_prefix("+")}), UI.XS, UI.LAVENDER))
		th.add_child(tl)
		v.add_child(th)
	c.add_child(v)
	return c


func _section(title: String, icon: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.flat(Color("#1E2642"), 20, Color("#3E4C78"), 2))
	var m := UI.margin(16, 12, 16, 14)
	var hv := UI.hbox(8)
	hv.add_child(UI.icon(icon, 30))
	hv.add_child(UI.label(title, UI.XS, UI.GOLD, "title"))
	var v := UI.vbox(8)
	v.add_child(hv)
	m.add_child(v)
	p.add_child(m)
	var col := UI.vbox(8)
	v.add_child(col)
	p.set_meta("col", col)
	return p


## Rendu 3D isolé d'un modèle (objet seul sur socle).
func _shot(slot: String, tier_id: String, caption: String, sub := "", sz := Vector2(0, 176)) -> Control:
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tr := TextureRect.new()
	tr.custom_minimum_size = sz
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if caption == "":
		var fr := PanelContainer.new()
		fr.add_theme_stylebox_override("panel", UI.flat(Color("#FFF5E5"), 18))
		fr.add_child(tr)
		v.add_child(fr)
	else:
		v.add_child(tr)
		var l := UI.label(caption, UI.XS, UI.INK, "title_bold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		if sub != "":
			var sl := UI.label(sub, 18, Color("#777495"), "title")
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(sl)
	GearShot.request("iso:" + slot, tier_id, tr)
	return v
