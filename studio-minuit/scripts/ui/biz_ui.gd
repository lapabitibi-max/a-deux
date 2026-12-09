class_name BizUI
extends RefCounted
## Interfaces de carrière : direct (spectateurs, chat, réactions, dons virtuels, bilan)
## et centre Carrière (commandites, collaborations, équipe).


# =================================================================== direct
class LiveShow:
	extends Control
	signal finished(result: Dictionary)
	var t := 0.0
	var hype := 0.35
	var hype_sum := 0.0
	var peak := 0.0
	var donations := 0.0
	var _cool := {}
	var _chat: VBoxContainer
	var _viewers: Label
	var _timer: ProgressBar
	var _hype: ProgressBar
	var _chat_t := 0.0
	var _done := false
	var rng := RandomNumberGenerator.new()

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		theme = UI.theme()
		rng.randomize()
		var top := UI.card(Color(0.07, 0.11, 0.25, 0.92), 26, 14, Color("#FF4D5E"), 3)
		top.anchor_right = 1.0
		top.offset_left = 20
		top.offset_right = -20
		top.offset_top = 40
		add_child(top)
		var tv := UI.vbox(8)
		var th := UI.hbox(10)
		var pill := UI.label("●  " + Loc.t("live_title").to_upper(), 20, UI.WHITE, "title_bold")
		var ps := UI.flat(Color("#FF4D5E"), 14)
		ps.content_margin_left = 12
		ps.content_margin_right = 12
		pill.add_theme_stylebox_override("normal", ps)
		th.add_child(pill)
		th.add_child(UI.icon("views", 36))
		_viewers = UI.label("0", UI.M, UI.WHITE, "title_bold")
		_viewers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		th.add_child(_viewers)
		th.add_child(UI.label(Loc.t("live_hype"), 18, UI.LAVENDER, "title"))
		_hype = UI.bar(hype, UI.PINK, 18)
		_hype.custom_minimum_size.x = 160
		_hype.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		th.add_child(_hype)
		tv.add_child(th)
		_timer = UI.bar(0.0, UI.GOLD, 12)
		tv.add_child(_timer)
		top.add_child(tv)
		var chat_bg := UI.card(Color(0.04, 0.07, 0.15, 0.7), 22, 12)
		chat_bg.anchor_top = 1.0
		chat_bg.anchor_bottom = 1.0
		chat_bg.anchor_right = 0.6
		chat_bg.offset_left = 16
		chat_bg.offset_top = -470
		chat_bg.offset_bottom = -186
		chat_bg.clip_contents = true
		add_child(chat_bg)
		_chat = UI.vbox(6)
		_chat.alignment = BoxContainer.ALIGNMENT_END
		chat_bg.add_child(_chat)
		var row := UI.hbox(10)
		row.anchor_top = 1.0
		row.anchor_bottom = 1.0
		row.anchor_right = 1.0
		row.offset_left = 20
		row.offset_right = -20
		row.offset_top = -170
		row.offset_bottom = -30
		add_child(row)
		var reacts := [["hello", "heart"], ["question", "comment"], ["challenge", "trophy"]]
		if Game.state.profile.get("toby_adopted", false):
			reacts.append(["toby", "paw"])
		for r in reacts:
			var b := UI.button(Loc.t("live_r_" + r[0]), "primary" if r[0] != "toby" else "pink", r[1], 20, 120)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.pressed.connect(_react.bind(r[0], b))
			row.add_child(b)
		_say(Loc.t("live_chat_start"), UI.GOLD)

	func _react(kind: String, b: Button) -> void:
		if _done or float(_cool.get(kind, 0.0)) > t:
			return
		_cool[kind] = t + 4.0
		b.disabled = true
		get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(b): b.disabled = false)
		hype = minf(1.0, hype + (0.18 if kind == "toby" else 0.13))
		_say(Loc.t("live_you_" + kind), UI.PINK)
		Sfx.play("pop")
		for i in 2:
			_say_random()

	func _say(text: String, col := Color.WHITE) -> void:
		var l := UI.label(text, 17, col, "title")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 160
		var pc := PanelContainer.new()
		var sb := UI.flat(Color(1, 0.78, 0.2, 0.22) if col == UI.GOLD else Color(1, 1, 1, 0.09), 14)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 4
		pc.add_theme_stylebox_override("panel", sb)
		pc.add_child(l)
		_chat.add_child(pc)
		while _chat.get_child_count() > 6:
			_chat.get_child(0).free()

	## Gros chiffre animé (don, réaction) qui s'envole au-dessus de la scène.
	func _pop(text: String, col: Color) -> void:
		var l := UI.label(text, 40, col, "title")
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.10, 0.22))
		l.position = Vector2(size.x * rng.randf_range(0.6, 0.78), size.y * 0.5)
		add_child(l)
		l.pivot_offset = Vector2(50, 24)
		l.scale = Vector2(0.3, 0.3)
		var tw := l.create_tween().set_parallel(true)
		tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "position:y", l.position.y - 180.0, 1.7)
		tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(1.2)
		tw.chain().tween_callback(l.queue_free)

	func _say_random() -> void:
		var pool: Array = Game._comment_pool("generic_good")
		if pool.is_empty():
			return
		_say("%s : %s" % [Game._username(), Game._fill_comment(str(pool[rng.randi() % pool.size()]))], UI.LAVENDER)

	func _process(delta: float) -> void:
		if _done:
			return
		t += delta
		hype = maxf(0.05, hype - delta * 0.022)
		hype_sum += hype * delta
		var frac := t / Biz.LIVE_LEN_S
		var v := Biz.live_viewers(Game.state, hype, frac) * rng.randf_range(0.97, 1.03)
		peak = maxf(peak, v)
		_viewers.text = Loc.t("live_viewers", {"n": Loc.num(round(v))})
		_hype.value = hype
		_timer.value = frac
		_chat_t -= delta
		if _chat_t <= 0.0:
			_chat_t = rng.randf_range(0.8, 2.2) / (0.5 + hype)
			_say_random()
			# dons virtuels (pièces du jeu) : plus fréquents quand l'ambiance est bonne
			if rng.randf() < 0.12 + hype * 0.2:
				var d := round(rng.randf_range(5, 25) * (1.0 + float(Game.state.res.level) * 0.08))
				donations += d
				_say(Loc.t("live_donation", {"u": Game._username(), "c": Loc.num(d)}), UI.GOLD)
				_pop("+" + Loc.num(d), UI.GOLD)
				Sfx.play("coin")
		if t >= Biz.LIVE_LEN_S:
			_finish()

	func _finish() -> void:
		_done = true
		var res := Biz.live_finish(Game.state, peak, hype_sum / maxf(1.0, t), donations, Game.now())
		var sh := Widgets.Sheet.new(Loc.t("live_end"), false)
		add_child(sh)
		for spec in [["views", "live_peak", Loc.num(res.peak)], ["subs", "live_new_subs", "+" + Loc.num(res.subs)],
				["coin", "live_donations", "+" + Loc.num(res.coins)], ["xp", "live_xp", "+" + Loc.num(res.xp)]]:
			sh.body.add_child(Widgets.stat_row(spec[0], Loc.t(spec[1]), spec[2], UI.GOLD))
		var ok := UI.button(Loc.t("live_ok"), "gold", "sparkle", UI.M, 88)
		ok.pressed.connect(func():
			finished.emit(res)
			queue_free())
		sh.footer.add_child(ok)


# =================================================================== centre Carrière
static func hub(tab := "sponsor") -> Widgets.Sheet:
	var sh := Widgets.Sheet.new(Loc.t("biz_title"), true)
	var tabs := UI.hbox(8)
	sh.body.add_child(tabs)
	var box := UI.vbox(14)
	sh.body.add_child(box)
	var fill := func(id: String) -> void:
		UI.clear(box)
		for ch in tabs.get_children():
			ch.set_pressed_no_signal(ch.get_meta("id") == id)
		match id:
			"sponsor": _sponsors(box)
			"collab": _collabs(box)
			"staff": _staff(box)
	for id in ["sponsor", "collab", "staff"]:
		var c := UI.chip(Loc.t("biz_tab_" + id), id == tab, "primary")
		c.set_meta("id", id)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.pressed.connect(func(): fill.call(id))
		tabs.add_child(c)
	fill.call(tab)
	return sh


static func _light_card() -> PanelContainer:
	return UI.card(Color("#F6F1FF"), 24, 18, Color("#BBAAFF"), 2)


static func _locked(box: Control, feature: String) -> bool:
	if Biz.unlocked(Game.state, feature):
		return false
	var c := _light_card()
	var h := UI.hbox(12)
	h.add_child(UI.icon("lock", 48))
	h.add_child(UI.para(Loc.t("lock_level", {"n": int(Biz.UNLOCK[feature])}) + " · " + Loc.t("biz_why_" + feature), 20, UI.INK))
	c.add_child(h)
	box.add_child(c)
	return true


static func _sponsors(box: VBoxContainer) -> void:
	if _locked(box, "sponsor"):
		return
	var now := Game.now()
	Biz.refresh_offers(Game.state, now, Game.rng)
	var b := Biz.ensure(Game.state)
	if not b.sponsor.is_empty():
		var sp: Dictionary = b.sponsor
		var br := Biz.brand(str(sp.brand))
		var c := UI.card(Color("#FFF3D1"), 24, 18, UI.GOLD, 3)
		var v := UI.vbox(6)
		v.add_child(UI.label(Loc.t("sp_active") + " · " + str(br.name), 22, UI.INK, "title_bold"))
		v.add_child(UI.label(Loc.t("sp_offer", {"n": int(sp.count), "c": Loc.n(DB.cat(str(sp.cat)).get("name", {}))}), 20, UI.INK))
		v.add_child(UI.label(Loc.t("sp_progress", {"p": int(sp.progress), "n": int(sp.count), "t": Loc.duration(float(sp.deadline) - now)}), 18, Color("#7A5A10"), "title"))
		v.add_child(UI.bar(float(sp.progress) / float(sp.count), UI.GOLD, 18, Color("#EAD9A8")))
		c.add_child(v)
		box.add_child(c)
	if b.offers.is_empty():
		box.add_child(UI.para(Loc.t("sp_none", {"t": Loc.duration(maxf(0.0, float(b.sponsor_next) - now))}), 20, UI.LAVENDER))
	for o in b.offers:
		var br := Biz.brand(str(o.brand))
		var c := _light_card()
		var v := UI.vbox(6)
		var h := UI.hbox(10)
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(56, 56)
		dot.add_theme_stylebox_override("panel", UI.flat(Color(str(br.color)), 28, UI.WHITE, 3))
		dot.add_child(UI.label(str(br.name).substr(0, 1), 26, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(dot)
		var hv := UI.vbox(0)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hv.add_child(UI.label(str(br.name), 22, UI.INK, "title_bold"))
		hv.add_child(UI.label(Loc.t("sp_offer", {"n": int(o.count), "c": Loc.n(DB.cat(str(o.cat)).get("name", {}))}), 18, Color("#505D88")))
		h.add_child(hv)
		v.add_child(h)
		v.add_child(UI.label(Loc.t("sp_cond", {"q": int(float(o.min_q) * 100.0), "h": int(o.hours)}), 18, Color("#505D88")))
		v.add_child(UI.label(Loc.t("sp_reward", {"c": Loc.num(float(o.reward)), "x": int(o.xp)}), 20, Color("#2F9E3A"), "title_bold"))
		var row := UI.hbox(10)
		var no := UI.button(Loc.t("sp_refuse"), "dark", "", 20, 64)
		no.pressed.connect(func():
			Biz.refuse_offer(Game.state, str(o.id))
			Game.mark_dirty()
			_refill(box, "sponsor"))
		row.add_child(no)
		var yes := UI.button(Loc.t("sp_accept") if b.sponsor.is_empty() else Loc.t("sp_busy"), "green", "check", 20, 64)
		yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		yes.disabled = not b.sponsor.is_empty()
		yes.pressed.connect(func():
			if Biz.accept_offer(Game.state, str(o.id), Game.now()):
				Sfx.play("chime")
				Game.mark_dirty()
			_refill(box, "sponsor"))
		row.add_child(yes)
		v.add_child(row)
		c.add_child(v)
		box.add_child(c)


static func _refill(box: VBoxContainer, id: String) -> void:
	UI.clear(box)
	match id:
		"sponsor": _sponsors(box)
		"collab": _collabs(box)
		"staff": _staff(box)


static func _collabs(box: VBoxContainer) -> void:
	if _locked(box, "collab"):
		return
	var now := Game.now()
	var b := Biz.ensure(Game.state)
	if str(b.partner) != "":
		var c := UI.card(Color("#FFF3D1"), 24, 16, UI.GOLD, 3)
		c.add_child(UI.para(Loc.t("cb_partner", {"n": str(DB.creator(str(b.partner)).get("name", ""))}), 20, UI.INK))
		box.add_child(c)
	for cr in DB.community.creators:
		var c := _light_card()
		var v := UI.vbox(6)
		var h := UI.hbox(12)
		var av := PanelContainer.new()
		av.custom_minimum_size = Vector2(76, 76)
		av.add_theme_stylebox_override("panel", UI.flat(Color(str(cr.color)), 38, UI.WHITE, 4))
		av.add_child(UI.label(str(cr.name).substr(0, 1), 34, UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(av)
		var hv := UI.vbox(0)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hv.add_child(UI.label(str(cr.name), 22, UI.INK, "title_bold"))
		hv.add_child(UI.label("%s · %s" % [Loc.n(DB.cat(str(cr.spec)).get("name", {})), Loc.t("ch_subs_n", {"n": Loc.num(float(cr.subs))})], 17, Color("#505D88")))
		hv.add_child(UI.label(Loc.t("cb_rel", {"r": int(Biz.relationship(Game.state, str(cr.id)))}) + " · " + Loc.t("cb_chance", {"c": int(Biz.collab_chance(Game.state, cr) * 100.0)}), 17, Color("#877BF7"), "title"))
		h.add_child(hv)
		v.add_child(h)
		var cost := Biz.collab_cost(Game.state, cr)
		var ready := Biz.collab_ready(Game.state, str(cr.id), now)
		var wait := float(b.collab_next.get(str(cr.id), 0.0)) - now
		var btn := UI.button(Loc.t("cb_propose", {"c": Loc.num(cost)}) if ready else (Loc.t("cb_wait", {"t": Loc.duration(wait)}) if wait > 0.0 else Loc.t("cb_busy")), "primary", "collab", 20, 64)
		btn.disabled = not ready or not Game.can_afford(cost)
		btn.pressed.connect(func():
			if not Game.spend(cost, "collab_" + str(cr.id)):
				return
			var r := Biz.propose_collab(Game.state, cr, Game.now(), Game.rng.randf())
			Game.toast.emit(Loc.t("cb_yes" if r.ok else "cb_no", {"n": str(cr.name)}), "collab")
			Sfx.play("chime" if r.ok else "pop")
			Game.mark_dirty()
			_refill(box, "collab"))
		v.add_child(btn)
		c.add_child(v)
		box.add_child(c)


static func _staff(box: VBoxContainer) -> void:
	if _locked(box, "staff"):
		return
	box.add_child(UI.label(Loc.t("st_salary", {"c": Loc.num(Biz.salary_per_hour(Game.state))}), 20, UI.GOLD, "title_bold"))
	var lvl := int(Game.state.res.level)
	for role in Biz.ROLES:
		var r: Dictionary = Biz.ROLES[role]
		var c := _light_card()
		var v := UI.vbox(6)
		var h := UI.hbox(12)
		h.add_child(UI.icon(str(r.icon), 56))
		var hv := UI.vbox(0)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sl := Biz.staff_level(Game.state, role)
		hv.add_child(UI.label(Loc.t("st_role_" + role) + ("  ★%d" % sl if sl > 0 else ""), 22, UI.INK, "title_bold"))
		hv.add_child(UI.label(Loc.t("st_desc_" + role), 18, Color("#505D88")))
		hv.add_child(UI.label(Loc.t("st_pay", {"c": Loc.num(float(r.salary))}), 17, Color("#877BF7"), "title"))
		h.add_child(hv)
		v.add_child(h)
		var st: Dictionary = Biz.ensure(Game.state).staff.get(role, {})
		var btn: Button
		if lvl < int(r.level):
			btn = UI.button(Loc.t("lock_level", {"n": int(r.level)}), "dark", "lock", 20, 64)
			btn.disabled = true
		elif st.is_empty():
			btn = UI.button(Loc.t("st_hire", {"c": Loc.num(float(r.hire))}), "green", "plus", 20, 64)
			btn.disabled = not Game.can_afford(float(r.hire))
		elif st.get("paused", false):
			v.add_child(UI.label(Loc.t("st_paused"), 18, UI.RED, "title"))
			btn = UI.button(Loc.t("st_resume"), "gold", "check", 20, 64)
		elif sl >= 5:
			btn = UI.button(Loc.t("st_max"), "dark", "star", 20, 64)
			btn.disabled = true
		else:
			var cost := Biz.upgrade_cost(role, sl)
			btn = UI.button(Loc.t("st_upgrade", {"n": sl + 1, "c": Loc.num(cost)}), "primary", "xp", 20, 64)
			btn.disabled = not Game.can_afford(cost)
		btn.pressed.connect(func():
			if Game.hire(role):
				Sfx.play("chime")
			_refill(box, "staff"))
		v.add_child(btn)
		c.add_child(v)
		box.add_child(c)
