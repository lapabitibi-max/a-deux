extends Node
## Point d'entrée : accueil (onboarding) → cinématique 3D → jeu.
## Relie le monde 3D, l'interface, les fenêtres modales et la simulation.

var world: StudioWorld
var hud: Hud
var ui_layer: CanvasLayer
var modal_layer: CanvasLayer
var _stage := "?"
var _lang0 := ""
var _text0 := 1.0
var _cine_skip := false
var _in_cinematic := false


func _ready() -> void:
	name = "Main"
	add_child(TouchScroll.new())
	var s: Dictionary = Game.state.settings
	UI.text_scale = float(s.get("text_scale", 1.0))
	UI.reduced_motion = bool(s.get("reduced_motion", false))
	UI.reset_theme()
	_lang0 = Loc.lang
	_text0 = UI.text_scale
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)
	modal_layer = CanvasLayer.new()
	modal_layer.layer = 10
	add_child(modal_layer)
	Game.toast.connect(_on_toast)
	Game.level_up.connect(_on_level_up)
	Game.trophy_unlocked.connect(_on_trophy)
	Game.profile_changed.connect(_on_profile_changed)
	Game.property_changed.connect(_on_property_changed)
	Game.city_changed.connect(_on_city_changed)
	if not Game.state.profile.onboarding_done:
		if int(Game.state.profile.get("onboarding_step", 0)) >= 11:
			_start_cinematic()
		else:
			_start_onboarding()
	else:
		_start_game()
		_show_offline_summary()


func _on_toast(t: String, i: String) -> void:
	if hud:
		hud.toast(t, i)


func _back_to_idle() -> void:
	if world.activity == "idle":
		world.player.play("idle")


func add_modal(c: Control) -> void:
	if c.theme == null:
		c.theme = UI.theme()
	modal_layer.add_child(c)


func has_modal() -> bool:
	for c in modal_layer.get_children():
		if not c.is_queued_for_deletion():
			return true
	return false


# =================================================================== accueil
func _start_onboarding() -> void:
	var ob = load("res://scripts/ui/onboarding.gd").new()
	ui_layer.add_child(ob)
	ob.finished.connect(func():
		ob.queue_free()
		_start_cinematic())


# =================================================================== jeu
func _build_world() -> void:
	if world:
		return
	world = StudioWorld.new()
	world.name = "World"
	add_child(world)
	move_child(world, 0)
	world.setup(Game.state)
	world.interacted.connect(_on_interact)


func _start_game() -> void:
	_build_world()
	hud = Hud.new()
	ui_layer.add_child(hud)
	hud.tab_changed.connect(_on_tab)
	hud.create_pressed.connect(_open_wizard)
	hud.publish_pressed.connect(_publish)
	hud.minigame_pressed.connect(_open_minigame)
	hud.missions_pressed.connect(_open_missions)
	hud.trophies_pressed.connect(_trophy_sheet)
	hud.live_pressed.connect(_open_live)
	hud.biz_pressed.connect(_open_biz)
	hud.settings_pressed.connect(func():
		hud.set_tab("profile")
		var pp = hud.pages.get("profile")
		if pp and pp.has_method("_settings"):
			pp._settings())
	hud.claim_tutorial.connect(func(id: String):
		if Game.claim_mission(id):
			hud.toast(Loc.t("coach_reward"), "gift")
			world.burst_confetti(world.player.position + Vector3(0, 1.5, 0), 30))
	hud.coach_target = _coach_target
	for b in hud.side_buttons():
		b.pressed.connect(_on_side.bind(str(b.get_meta("act"))))
	hud.arrange_action.connect(_on_arrange_action)
	world.arrange_changed.connect(func(on: bool):
		hud.set_arranging(on)
		hud.set_rooms_visible(world.room.zones.size() > 1))
	world.arrange_selected.connect(hud.arrange_state)
	hud.set_rooms_visible(world.room.zones.size() > 1)
	_sync_production(true)
	_music()


func _music() -> void:
	Sfx.music("theme_night" if world and world.phase == "night" else "theme_cosy", 1.5)
	if world:
		Sfx.soundscape(str(Game.state.city.current), world.phase)


var _zone_i := 0


func _on_side(act: String) -> void:
	match act:
		"rot_l": world.rig.rotate_step(-1)
		"rot_r": world.rig.rotate_step(1)
		"center":
			_zone_i = 0
			world.rig.recenter()
			Sfx.play("tap")
		"rooms":
			var zs: Array = world.room.zones
			if zs.size() < 2:
				return
			_zone_i = (_zone_i + 1) % zs.size()
			var z: Dictionary = zs[_zone_i]
			var r: Rect2 = z.rect
			world.rig.focus(Vector3(r.get_center().x, 0.5, r.get_center().y), clampf(maxf(r.size.x, r.size.y) * 1.25, 4.5, world.rig.max_size), 0.6)
			hud.toast(Loc.t("zone_toast", {"n": Loc.t("zone_" + str(z.kind)), "i": _zone_i + 1, "m": zs.size()}), "pin")
			Sfx.play("whoosh")
		"arrange":
			world.start_arrange()


func _on_arrange_action(act: String) -> void:
	match act:
		"rotate":
			world.rotate_sel()
			Sfx.play("switch")
		"ok":
			world.end_arrange(true)
			hud.toast(Loc.t("arr_saved"), "check")
			Sfx.play("chime")
		"cancel":
			world.end_arrange(false)
			Sfx.play("back")
		"reset":
			world.reset_arrange()
			hud.toast(Loc.t("arr_restored"), "sofa")


func _on_tab(id: String) -> void:
	if id != "studio" and world.arranging:
		world.end_arrange(false)
	world.visible = id == "studio"
	world.rig.input_enabled = id == "studio"
	for k in hud.pages.keys():
		if k != id and is_instance_valid(hud.pages[k]):
			hud.pages[k].queue_free()
			hud.pages.erase(k)
	match id:
		"channel":
			hud.add_page(id, load("res://scripts/ui/pages/channel_page.gd").new())
		"gear":
			var g = load("res://scripts/ui/pages/gear_page.gd").new()
			g.show_in_studio.connect(_show_gear_in_studio)
			hud.add_page(id, g)
		"world":
			var w = load("res://scripts/ui/pages/world_page.gd").new()
			hud.add_page(id, w)
		"profile":
			var p = load("res://scripts/ui/pages/profile_page.gd").new()
			p.profile_edited.connect(func(): world.refresh_avatar(Game.state.profile.avatar))
			p.replay_tutorial.connect(_replay_tutorial)
			hud.add_page(id, p)


func _show_gear_in_studio(slot: String) -> void:
	hud.set_tab("studio")
	var n: Node3D = world.room.gear_nodes.get(slot)
	if n:
		world.rig.focus(n.global_position + Vector3(0, 0.5, 0), 3.6, 0.7)
		world.room.pop_gear(slot)
		Sfx.play("sparkle")


func _replay_tutorial() -> void:
	Game.state.profile.tutorial_done = false
	Game.mark_dirty()
	hud.set_tab("studio")
	hud.toast(Loc.t("coach_replay"), "sparkle")


func settings_changed() -> void:
	Game.save_game()
	if Loc.lang != _lang0 or not is_equal_approx(float(Game.state.settings.text_scale), _text0):
		get_tree().reload_current_scene()
		return
	UI.reduced_motion = bool(Game.state.settings.reduced_motion)
	if world:
		world.apply_quality(str(Game.state.settings.quality))
		world.update_phase(true)
		_music()


# =================================================================== cinématique
func _start_cinematic() -> void:
	_in_cinematic = true
	_build_world()
	world.preview = true
	world.rig.input_enabled = false
	var door := world.room.spot("door")
	world.player.position = door.pos
	world.player.rotation.y = PI / 2.0
	if world.toby:
		world.toby.position = world.room.nearest_free(door.pos + Vector3(0.5, 0, -0.6))
	world.rig.focus(door.pos + Vector3(0.8, 0.6, 0), 4.2, 0.01)
	Sfx.music("theme_cosy", 2.0)
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(layer)
	var black := ColorRect.new()
	black.color = Color("#0B1126")
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	var cap := UI.card(Color(0.04, 0.08, 0.18, 0.86), 30, 24)
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.anchor_right = 1.0
	cap.offset_left = 30
	cap.offset_right = -30
	cap.offset_top = -330
	cap.offset_bottom = -170
	var cap_l := UI.para("", UI.L, UI.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	cap.add_child(cap_l)
	cap.modulate.a = 0.0
	layer.add_child(cap)
	var skip := UI.button(Loc.t("cine_skip"), "ghost", "chevron", UI.S, 76)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -240
	skip.offset_right = -24
	skip.offset_top = 40
	skip.offset_bottom = 116
	skip.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip.mouse_filter = Control.MOUSE_FILTER_STOP
	skip.pressed.connect(func(): _cine_skip = true)
	layer.add_child(skip)
	var tw := create_tween()
	tw.tween_property(black, "modulate:a", 0.0, 1.2)
	Sfx.play("door")
	# 1. entrée dans la chambre
	await _caption(cap, cap_l, Loc.t("cine_1", {"p": Game.state.profile.pseudo}))
	world.go("center", "idle_look")
	_toby_follow()
	world.rig.focus(world.room.spot("center").pos + Vector3(0, 0.6, 0), 6.5, 2.4)
	await _wait(3.6)
	# 2. le bureau et le matériel modeste
	await _caption(cap, cap_l, Loc.t("cine_2"))
	world.go("desk_front", "think")
	_toby_follow()
	world.rig.focus(world.room.spot("desk").pos + Vector3(0, 0.8, -0.3), 3.6, 1.6)
	await _wait(3.4)
	world.room.pop_gear("computer")
	Sfx.play("sparkle")
	await _wait(1.0)
	# 3. le coin tournage
	await _caption(cap, cap_l, Loc.t("cine_3"))
	world.go("film", "wave")
	_toby_follow()
	world.rig.focus(world.room.spot("film").pos + Vector3(0, 0.8, 0.6), 4.2, 1.6)
	await _wait(3.4)
	# 4. Toby
	if world.toby:
		await _caption(cap, cap_l, Loc.t("cine_4"))
		world.toby_react("jump")
		world.player.play("play_pet")
		Sfx.play("yip")
		await _wait(2.4)
	world.player.play("celebrate")
	var fv := world.rig.fit_view()
	world.rig.focus(fv[1], fv[0], 1.4, 45.0)
	var tw2 := create_tween()
	tw2.tween_property(cap, "modulate:a", 0.0, 0.3)
	skip.queue_free()
	await get_tree().create_timer(0.4).timeout
	_final_message(layer)


func _toby_follow() -> void:
	if world.toby == null:
		return
	var target := world.room.nearest_free(world.room.spot(world._path_spot).pos + Vector3(0.7, 0, 0.6))
	world._toby_path = world.room.path(world.toby.position, target)
	world.toby.play("walk")
	# arrivée gérée par la marche de Toby (même code que l'IA)
	world.preview = true
	_toby_walk_driver()


func _toby_walk_driver() -> void:
	while world._toby_path.size() > 0 and is_inside_tree():
		var dt := get_process_delta_time()
		var tgt := world._toby_path[0]
		var d := Vector3(tgt.x - world.toby.position.x, 0, tgt.z - world.toby.position.z)
		var step := 1.7 * dt
		if d.length() <= step:
			world.toby.position = Vector3(tgt.x, 0, tgt.z)
			world._toby_path.remove_at(0)
		else:
			world.toby.position += d.normalized() * step
			world.toby.rotation.y = lerp_angle(world.toby.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 10.0))
		await get_tree().process_frame
	if is_instance_valid(world.toby):
		world.toby.play("sit")


func _caption(cap: Control, l: Label, text: String) -> void:
	if _cine_skip:
		return
	l.text = text
	var tw := create_tween()
	tw.tween_property(cap, "modulate:a", 1.0, 0.35)
	UI.pop_in(cap)
	Sfx.play("pop")
	await get_tree().create_timer(0.2).timeout


func _wait(t: float) -> void:
	var e := 0.0
	while e < t and not _cine_skip:
		await get_tree().process_frame
		e += get_process_delta_time()


func _final_message(layer: Control) -> void:
	var dim := UI.gradient_rect(Color(0.03, 0.06, 0.16, 0.15), Color(0.03, 0.06, 0.16, 0.92))
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var box := UI.vbox(30)
	box.anchor_top = 0.45
	box.anchor_right = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 44
	box.offset_right = -44
	box.offset_bottom = -110
	box.alignment = BoxContainer.ALIGNMENT_END
	layer.add_child(box)
	var t := UI.title(Loc.t("cine_final"), UI.XL, UI.WHITE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(t)
	var go := UI.button(Loc.t("cine_go"), "pink", "sparkle", UI.XL, 130)
	go.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(go)
	UI.pop_in(t, 0.1)
	UI.pop_in(go, 0.5)
	Sfx.play("sparkle")
	await get_tree().create_timer(0.8).timeout
	UI.pulse(go, 1.05, 1.3)
	go.pressed.connect(func():
		Sfx.play("levelup")
		Sfx.haptic(60, 0.8)
		Game.finish_onboarding()
		world.burst_confetti(world.player.position + Vector3(0, 1.6, 0), 90)
		var tw := create_tween()
		tw.tween_property(layer, "modulate:a", 0.0, 0.5)
		tw.tween_callback(layer.queue_free)
		world.preview = false
		world.rig.input_enabled = true
		world.player.play("idle")
		_in_cinematic = false
		_start_game())


# =================================================================== production
func _process(_d: float) -> void:
	if hud and world and not _in_cinematic:
		_sync_production(false)


func _sync_production(force: bool) -> void:
	var st := Game.production_stage()
	if st == _stage and not force:
		return
	var prev := _stage
	_stage = st
	match st:
		"film":
			world.go("film", "talk", "film")
			world.room.set_filming(true)
		"edit":
			world.room.set_filming(false)
			world.go("desk", "type", "desk")
			if prev == "film":
				Sfx.play("keyboard")
		"ready":
			world.room.set_filming(false)
			world.go("desk_front", "celebrate", "celebrate")
			if prev == "edit":
				hud.toast(Loc.t("prod_ready_toast"), "sparkle")
				Sfx.play("chime")
				Sfx.haptic(30, 0.5)
		_:
			world.room.set_filming(false)
			if world.activity in ["film", "desk", "celebrate"]:
				world.activity = "idle"
				world.player.play("idle")


func _open_wizard() -> void:
	if Game.is_producing():
		hud.toast(Loc.t("prod_busy"), "clock")
		return
	var w := VideoWizard.new()
	w.started.connect(func(draft: Dictionary):
		Game.start_production(draft)
		_sync_production(true)
		world.rig.focus(world.room.spot("film").pos + Vector3(0, 0.8, 0.4), 5.0, 0.8))
	add_modal(w)


func _open_minigame(kind: String) -> void:
	var m := Minigames.new(kind)
	add_modal(m)


func _publish() -> void:
	var v := Game.publish()
	if v.is_empty():
		return
	Sfx.play("publish")
	Sfx.haptic(50, 0.8)
	world.burst_confetti(world.player.position + Vector3(0, 1.8, 0), 70)
	var sh := Widgets.Sheet.new(Loc.t("pub_title"), false)
	add_modal(sh)
	var th := Widgets.Thumb.new(v.thumb, str(v.category), 520, str(v.title))
	th.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sh.body.add_child(th)
	var tl := UI.title(str(v.title), UI.M, UI.WHITE)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sh.body.add_child(tl)
	if v.viral:
		sh.body.add_child(UI.title(Loc.t("pub_viral"), UI.L, UI.GOLD))
	var stars := UI.hbox(6)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		var s := UI.icon("star", 60)
		s.modulate = Color.WHITE if i < clampi(int(round(float(v.quality) * 5.0)), 1, 5) else Color(1, 1, 1, 0.2)
		stars.add_child(s)
	sh.body.add_child(stars)
	sh.body.add_child(Widgets.stat_row("views", Loc.t("pub_views_now"), Loc.num(float(v.views))))
	sh.body.add_child(Widgets.stat_row("subs", Loc.t("pub_subs"), "+" + Loc.num(float(v.subs))))
	sh.body.add_child(Widgets.stat_row("xp", Loc.t("pub_xp"), "+" + str(Sim.xp_for_video(v, Game.state, Game.now()))))
	if float(v.trend) > 0:
		sh.body.add_child(Widgets.stat_row("chart", Loc.t("pub_trend"), "+" + Loc.percent(float(v.trend)), UI.GREEN))
	sh.body.add_child(UI.para(Loc.t("pub_note"), UI.S, UI.LAVENDER, HORIZONTAL_ALIGNMENT_CENTER))
	var h := UI.hbox(12)
	var see := UI.button(Loc.t("pub_see"), "primary", "channel", UI.S, 90)
	see.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	see.pressed.connect(func():
		sh.close()
		hud.set_tab("channel"))
	var ok := UI.button(Loc.t("pub_ok"), "gold", "check", UI.S, 90)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(sh.close)
	h.add_child(see)
	h.add_child(ok)
	sh.footer.add_child(h)
	world.player.play("celebrate")


# =================================================================== interactions 3D
func _on_interact(id: String) -> void:
	if has_modal() or _in_cinematic:
		return
	match id:
		"coins":
			var got := Game.collect()
			if got > 0:
				Sfx.play("coin")
				Sfx.haptic(30, 0.6)
				var sp := world.rig.cam.unproject_position(world.coin_bubble.global_position)
				hud.float_text(sp, "+" + Loc.num(got))
				world.burst_confetti(world.coin_bubble.global_position, 24)
		"computer":
			if not Game.is_producing():
				world.go("desk", "type", "desk")
				_open_wizard()
			elif Game.production_stage() == "edit" and not Game.state.production.draft.has("edit_score"):
				_open_minigame("edit")
			else:
				hud.toast(Loc.t("prod_busy"), "clock")
		"camera":
			if Game.production_stage() == "film" and not Game.state.production.draft.has("film_score"):
				_open_minigame("film")
			else:
				_gear_info("camera")
		"mic": _gear_info("audio")
		"light": _gear_info("light")
		"decor", "chair": _gear_info("decor")
		"bed":
			if not Game.is_producing():
				world.go("bed", "sleep", "sleep")
				hud.toast(Loc.t("act_nap"), "energy")
				get_tree().create_timer(7.0).timeout.connect(_wake_up)
		"lamp":
			world.room.toggle_lamp()
			Sfx.play("switch")
		"window":
			var order := ["auto", "day", "sunset", "night"]
			var cur := str(Game.state.settings.get("ambiance", "auto"))
			var nxt: String = order[(order.find(cur) + 1) % order.size()]
			Game.state.settings.ambiance = nxt
			world.update_phase(true)
			_music()
			hud.toast(Loc.t("act_ambiance", {"a": Loc.t("amb_" + nxt)}), "light")
		"door":
			Sfx.play("door")
			hud.set_tab("world")
		"trophies":
			_trophy_sheet()
		"toby", "toby_bed":
			_pet_toby()
		"toby_nose":
			world.toby_boop()
			Sfx.play("sparkle")
			Sfx.haptic(25, 0.4)
			if world.player.current != "sleep":
				world.player.play("wave")
			Game.pet_toby()
			hud.toast(Loc.t("act_toby_boop"), "heart")
		"plant":
			world.go("plant", "think")
			Sfx.play("sparkle")
			hud.toast(Loc.t("act_plant"), "sparkle")
		"neon":
			hud.set_tab("channel")
		"player":
			world.player.play(["wave", "dance", "celebrate", "surprise"][randi() % 4])
		_:
			if id.begins_with("prop_"):
				var anims := {"prop_console": "game", "prop_guitar": "sing", "prop_vlog_cam": "talk", "prop_ball": "celebrate",
					"prop_books": "think", "prop_mixer": "eat", "prop_pet_toys": "play_pet", "prop_globe": "think", "prop_rack": "dance"}
				var n := world.room.find_child("Prop_" + id.substr(5), true, false)
				if n:
					world.go_point(n.position + Vector3(-0.7, 0, 0.3))
					get_tree().create_timer(1.2).timeout.connect(func(): world.player.play(anims.get(id, "wave")))


func _open_biz(tab := "sponsor") -> void:
	if not has_modal():
		add_modal(BizUI.hub(tab))


## Direct : le personnage parle face caméra pendant que le chat défile.
func _open_live() -> void:
	if has_modal() or _in_cinematic:
		return
	var now := Game.now()
	if not Biz.unlocked(Game.state, "live"):
		hud.toast(Loc.t("lock_level", {"n": int(Biz.UNLOCK.live)}) + " · " + Loc.t("biz_why_live"), "lock")
		return
	if Game.is_producing():
		hud.toast(Loc.t("prod_busy"), "clock")
		return
	if not Biz.live_ready(Game.state, now):
		hud.toast(Loc.t("live_wait", {"t": Loc.duration(float(Biz.ensure(Game.state).live.next) - now)}), "clock")
		return
	world.go("film", "talk", "film")
	world.rig.focus(world.room.spot("film").pos + Vector3(0, 0.9, 0.3), 4.4, 0.8)
	var ls := BizUI.LiveShow.new()
	hud.visible = false
	ls.tree_exited.connect(func(): hud.visible = true)
	ls.finished.connect(func(r: Dictionary):
		Game.give_coins(float(r.coins))
		Game.add_xp(float(r.xp))
		Game.bump("lives_done")
		Sfx.play("publish")
		world.burst_confetti(world.player.position + Vector3(0, 1.8, 0), 50)
		Game.save_game()
		_back_to_idle()
		world.rig.recenter())
	add_modal(ls)


func _wake_up() -> void:
	if world.activity == "sleep":
		world.activity = "idle"
		world.go("bed", "idle")


func _pet_toby() -> void:
	if world.toby == null:
		return
	var p := world.room.nearest_free(world.toby.position + Vector3(-0.7, 0, 0.35))
	world.go_point(p)
	world._toby_path = PackedVector3Array()
	world._toby_wait = 4.0
	await get_tree().create_timer(0.9).timeout
	world.player.look_at(Vector3(world.toby.global_position.x, world.player.global_position.y, world.toby.global_position.z), Vector3.UP, true)
	world.player.play("play_pet")
	world.toby_react("happy")
	world.toby.hearts(3)
	Sfx.play("bark")
	Game.pet_toby()
	hud.toast(Loc.t("act_toby", {"m": int(DB.economy.toby_boost_minutes)}), "paw")
	get_tree().create_timer(2.5).timeout.connect(_back_to_idle)


func _gear_info(slot: String) -> void:
	var t := Game.gear_tier(slot)
	var sh := Widgets.Sheet.new(Loc.n(DB.slot(slot).name), false)
	add_modal(sh)
	var h := UI.hbox(14)
	h.add_child(UI.icon(str(DB.slot(slot).icon), 90))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(Loc.n(t.name), UI.L, UI.WHITE, "title_bold"))
	v.add_child(UI.para(Loc.n(t.get("desc", {})), UI.S, UI.LAVENDER))
	h.add_child(v)
	sh.body.add_child(h)
	var b := UI.button(Loc.t("gear_open_shop"), "gold", "gear_tab", UI.M, 96)
	b.pressed.connect(func():
		sh.close()
		hud.set_tab("gear"))
	sh.footer.add_child(b)


## Mur des trophées : rendus 3D sur des étagères, silhouettes pour ceux à
## gagner, date d'obtention, et revoir l'animation en touchant un trophée gagné.
func _trophy_sheet() -> void:
	var sh := Widgets.Sheet.new(Loc.t("pf_trophies"), true)
	add_modal(sh)
	var won: Array = Game.state.trophies
	var all: Array = DB.progression.trophies
	var head := UI.label(Loc.t("tr_wall_count", {"n": won.size(), "t": all.size()}), UI.S, UI.GOLD, "title_bold")
	sh.body.add_child(head)
	if not won.is_empty():
		sh.body.add_child(UI.para(Loc.t("tr_wall_hint"), UI.XS, UI.LAVENDER))
	var wall := UI.card(Color("#24305A"), 26, 14, Color("#3E4C78"), 2)
	var grid := GridContainer.new()
	grid.columns = 5 if get_viewport().get_visible_rect().size.x >= 800 else 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 16)
	wall.add_child(grid)
	sh.body.add_child(wall)
	for t in all:
		grid.add_child(_trophy_cell(t, t.id in won, sh))


func _trophy_cell(t: Dictionary, ok: bool, sh: Widgets.Sheet) -> Control:
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shelf := Button.new()
	shelf.custom_minimum_size = Vector2(0, 150)
	shelf.focus_mode = Control.FOCUS_NONE
	for st_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.07 if ok else 0.03)
		if st_name == "pressed":
			st.bg_color = Color(1, 1, 1, 0.16)
		st.set_corner_radius_all(14)
		st.corner_radius_bottom_left = 4
		st.corner_radius_bottom_right = 4
		st.border_width_bottom = 9          # tablette en bois sous le trophée
		st.border_color = Color("#B7794A")
		shelf.add_theme_stylebox_override(st_name, st)
	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.offset_bottom = -9
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not ok:
		tr.modulate = Color(0.1, 0.13, 0.26, 0.92)     # silhouette à débloquer
	GearShot.request("trophy", str(t.id), tr)
	shelf.add_child(tr)
	if not ok:
		var lk := UI.icon("lock", 34)
		lk.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lk.position -= Vector2(17, 17)
		lk.modulate = Color(1, 1, 1, 0.75)
		lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shelf.add_child(lk)
		shelf.disabled = true
	else:
		var id := str(t.id)
		shelf.pressed.connect(func():
			Sfx.play("tap")
			sh.close()
			_show_trophy(id, false))
	v.add_child(shelf)
	var parts := Loc.n(t.name).split(" — ")
	var nm := UI.label(parts[0], 17, UI.WHITE if ok else Color(1, 1, 1, 0.55), "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nm)
	var sub := ""
	if ok:
		var ts := float((Game.state.get("trophy_dates", {}) as Dictionary).get(str(t.id), 0.0))
		sub = Loc.t("tr_won_on", {"d": Loc.date(ts)}) if ts > 0.0 else Loc.t("tr_won_before")
	else:
		sub = parts[1] if parts.size() > 1 else Loc.num(float(t.subs))
	var sl := UI.label(sub, 15, UI.GOLD if ok else UI.LAVENDER, "body", HORIZONTAL_ALIGNMENT_CENTER)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sl)
	if not ok:
		v.add_child(UI.bar(clampf(float(Game.state.res.subs) / float(t.subs), 0.0, 1.0), Color(str(t.color)), 10))
	return v


# =================================================================== missions
func _open_missions() -> void:
	var sh := Widgets.Sheet.new(Loc.t("ms_title"), true)
	add_modal(sh)
	_fill_missions(sh)


var _ms_tab := "main"
var _ms_ch := -1


func _fill_missions(sh: Widgets.Sheet) -> void:
	UI.clear(sh.body)
	# onglets : principales (parcours), secondaires, quotidiennes
	var tabs := UI.hbox(8)
	for spec in [["main", "ms_tab_main"], ["career", "ms_tab_side"], ["daily", "ms_tab_daily"]]:
		var tb := UI.button(Loc.t(spec[1]), "gold" if _ms_tab == spec[0] else "dark", "", 20, 64)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = spec[0]
		tb.pressed.connect(func():
			_ms_tab = k
			Sfx.play("tap")
			_fill_missions(sh))
		tabs.add_child(tb)
	sh.body.add_child(tabs)
	if _ms_tab == "main":
		_fill_story(sh)
		return
	var any := false
	for mv in Game.mission_list():
		if mv.kind != _ms_tab:
			continue
		any = true
		sh.body.add_child(_mission_card(mv, sh, "current"))
	if not any:
		sh.body.add_child(UI.para(Loc.t("ms_none"), UI.S, UI.LAVENDER))


func _fill_story(sh: Widgets.Sheet) -> void:
	var chs := Game.story_chapters()
	var cur := Game.current_chapter()
	if _ms_ch < 0 or _ms_ch >= chs.size():
		_ms_ch = int(cur.get("index", 0))
	# fil des chapitres (défilement horizontal)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 150)
	var row := UI.hbox(10)
	sc.add_child(row)
	for ch in chs:
		var cb := Button.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(170, 136)
		var sel: bool = int(ch.index) == _ms_ch
		var col := UI.GREEN if ch.complete else (UI.GOLD if ch.state == "current" else Color("#615B9B"))
		var sb := UI.flat(Color("#514A8C") if sel else Color("#273560"), 22, col if (sel or ch.state != "locked") else Color("#334170"), 4 if sel else 2)
		for st in ["normal", "hover", "pressed", "focus"]:
			cb.add_theme_stylebox_override(st, sb)
		var cv := UI.vbox(2)
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 10
		cv.offset_right = -10
		cv.offset_top = 8
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ih := UI.hbox(6)
		ih.add_child(UI.icon("check" if ch.complete else (str(ch.icon) if ch.state != "locked" else "lock"), 34))
		ih.add_child(UI.label(Loc.t("ms_chapter_n", {"n": int(ch.index) + 1}), 17, col if ch.state != "locked" else UI.LAVENDER, "title_bold"))
		cv.add_child(ih)
		var nl := UI.label(str(ch.name), 17, UI.WHITE if ch.state != "locked" else Color(1, 1, 1, 0.5), "title")
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.max_lines_visible = 2
		cv.add_child(nl)
		cv.add_child(UI.label("%d / %d" % [int(ch.done), int(ch.total)], 16, UI.LAVENDER))
		cb.add_child(cv)
		var idx: int = ch.index
		cb.pressed.connect(func():
			_ms_ch = idx
			Sfx.play("select")
			_fill_missions(sh))
		row.add_child(cb)
	sh.body.add_child(sc)
	var ch: Dictionary = chs[_ms_ch]
	# en-tête du chapitre + progression globale
	var hc := UI.card(Color("#FFF8EC"), 26, 16, UI.GOLD, 3)
	var hv := UI.vbox(6)
	hv.add_child(UI.label(Loc.t("ms_chapter_n", {"n": int(ch.index) + 1}) + " — " + str(ch.name), UI.M, UI.INK, "title_bold"))
	var ph := UI.hbox(10)
	var bar := UI.bar(float(ch.done) / maxf(1.0, float(ch.total)), UI.GREEN if ch.complete else Color("#877BF7"), 20, Color("#F7F2E7"))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(bar)
	ph.add_child(UI.label("%d / %d" % [int(ch.done), int(ch.total)], 19, UI.INK, "title_bold"))
	hv.add_child(ph)
	var rw: Dictionary = ch.reward
	hv.add_child(UI.label(Loc.t("ms_chapter_reward", {"c": Loc.num(float(rw.get("coins", 0))), "x": int(rw.get("xp", 0))}), 19, Color("#B07A12"), "title"))
	if ch.complete and not ch.claimed:
		var cbt := UI.button(Loc.t("ms_claim"), "gold", "gift", UI.S, 76)
		cbt.pressed.connect(func():
			if Game.claim_mission(str(ch.claim_id)):
				world.burst_confetti(world.player.position + Vector3(0, 1.6, 0), 60)
				Sfx.play("levelup")
				hud.toast(Loc.t("coach_reward"), "gift")
				_fill_missions(sh))
		hv.add_child(cbt)
	elif ch.claimed:
		hv.add_child(UI.label(Loc.t("ms_claimed"), 19, Color("#2F9E3A"), "title"))
	hc.add_child(hv)
	sh.body.add_child(hc)
	for mv in ch.missions:
		sh.body.add_child(_mission_card(mv, sh, str(mv.state)))


func _mission_card(mv: Dictionary, sh: Widgets.Sheet, state: String) -> Control:
	var locked := state == "locked"
	var cur := state == "current"
	var border := UI.GOLD if (mv.done and not mv.claimed) else (Color("#FFABCC") if cur else Color("#615B9B"))
	var c := UI.card(Color("#2E3E70") if not locked else Color("#252F50"), 24, 16, border, 4 if cur else 2)
	var v := UI.vbox(8)
	var h := UI.hbox(10)
	var icn := "check" if mv.done else ("lock" if locked else ("sparkle" if cur else ("mission" if mv.kind != "daily" else "calendar")))
	var ic := UI.icon(icn, 42)
	ic.modulate = UI.GREEN if mv.done else (UI.LAVENDER if locked else Color.WHITE)
	h.add_child(ic)
	var tl := UI.label(str(mv.title), UI.S, UI.WHITE if not locked else Color(1, 1, 1, 0.55), "title_bold")
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(tl)
	if cur:
		h.add_child(UI.label(Loc.t("ms_now"), 16, Color("#FFABCC"), "title_bold"))
	v.add_child(h)
	if cur and str(mv.get("hint", "")) != "":
		var hl := UI.para(str(mv.hint), 19, Color("#FFF8EA"))
		v.add_child(hl)
		if int(mv.get("level", 0)) > int(Game.state.res.level):
			v.add_child(UI.label(Loc.t("coach_need_level", {"n": int(mv.level)}), 18, Color("#FFB3C7"), "title"))
	if not locked:
		var prog := clampf(float(mv.progress) / maxf(1.0, float(mv.target)), 0.0, 1.0)
		var ph := UI.hbox(10)
		var b := UI.bar(prog, UI.GREEN if mv.done else UI.PINK, 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ph.add_child(b)
		ph.add_child(UI.label("%s / %s" % [Loc.num(minf(float(mv.progress), float(mv.target))), Loc.num(float(mv.target))], UI.XS, UI.LAVENDER))
		v.add_child(ph)
	var rw: Dictionary = mv.reward
	var rl := Loc.t("ms_reward", {"c": Loc.num(float(rw.get("coins", 0))), "x": int(rw.get("xp", 0))})
	if mv.claimed:
		v.add_child(UI.label(Loc.t("ms_claimed"), UI.XS, UI.GREEN, "title"))
	elif mv.done:
		var cb := UI.button(Loc.t("ms_claim") + " · " + rl, "gold", "gift", UI.S, 80)
		cb.pressed.connect(func():
			if Game.claim_mission(str(mv.id)):
				world.burst_confetti(world.player.position + Vector3(0, 1.6, 0), 30)
				hud.toast(Loc.t("coach_reward"), "gift")
				_fill_missions(sh))
		v.add_child(cb)
	else:
		var rh := UI.hbox(10)
		var rlab := UI.label(rl, UI.XS, UI.GOLD)
		rlab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(rlab)
		if cur and str(mv.get("goto", "none")) != "none":
			var go := UI.button(Loc.t("ms_go"), "primary", "chevron", 19, 60)
			go.pressed.connect(func():
				sh.close()
				_goto(str(mv.goto)))
			rh.add_child(go)
		v.add_child(rh)
	c.add_child(v)
	return c


## Emmène le joueur à l'endroit exact de l'action demandée (onglet, panneau…).
func _goto(goto: String) -> void:
	if int(Game.current_main().get("chapter", 9)) < 3:
		Game.state.profile.tutorial_done = false     # le coach guide à nouveau jusqu'au bon bouton
	match goto:
		"gear_buy", "gear_upgrade": hud.set_tab("gear")
		"channel", "reply": hud.set_tab("channel")
		"avatar": hud.set_tab("profile")
		"world": hud.set_tab("world")
		"trophies":
			hud.set_tab("studio")
			_trophy_sheet()
		"live":
			hud.set_tab("studio")
			_open_live()
		"biz":
			hud.set_tab("studio")
			_open_biz()
		"collect", "toby":
			hud.set_tab("studio")
			var p: Vector3 = world.coin_bubble.global_position if goto == "collect" else (world.toby.global_position if world.toby else world.player.global_position)
			world.rig.focus(p, world.rig.size, 0.6)
		_: hud.set_tab("studio")


# =================================================================== événements
func _on_level_up(level: int) -> void:
	if hud == null:
		return
	Sfx.play("levelup")
	Sfx.haptic(60, 0.8)
	world.burst_confetti(world.player.position + Vector3(0, 1.8, 0), 90)
	world.player.play("celebrate")
	var sh := Widgets.Sheet.new(Loc.t("lv_title", {"n": level}), false)
	add_modal(sh)
	var unlocks: Array[String] = []
	for f in DB.formats:
		if int(f.unlock_level) == level:
			unlocks.append(Loc.t("lv_format", {"n": Loc.n(f.name)}))
	for c in DB.categories:
		if int(c.unlock_level) == level:
			unlocks.append(Loc.t("lv_cat", {"n": Loc.n(c.name)}))
	for s in DB.slots:
		for t in s.tiers:
			if int(t.level) == level:
				unlocks.append(Loc.t("lv_gear", {"n": Loc.n(t.name)}))
	for c in DB.cities:
		if int(c.level) == level:
			unlocks.append(Loc.t("lv_city", {"n": Loc.n(c.name)}))
	for p in DB.properties:
		if int(p.level) == level:
			unlocks.append(Loc.t("lv_home", {"n": Loc.n(p.name)}))
	var ch := DB.chapter_for(level)
	if int(ch.get("from", 0)) == level:
		sh.body.add_child(UI.title(Loc.t("lv_chapter", {"n": Loc.n(ch.name)}), UI.M, UI.GOLD))
	if unlocks.is_empty():
		sh.body.add_child(UI.para(Loc.t("lv_keep_going"), UI.M, UI.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	for u in unlocks:
		sh.body.add_child(Widgets.stat_row("sparkle", u, ""))
	var ok := UI.button(Loc.t("pub_ok"), "gold", "check", UI.M, 90)
	ok.pressed.connect(sh.close)
	sh.footer.add_child(ok)


func _on_trophy(id: String) -> void:
	if world:
		world.rebuild_room(Game.state)
		hud.set_rooms_visible(world.room.zones.size() > 1)
	if hud == null:
		return
	_show_trophy(id, true)


## Présentation animée d'un trophée : halo, rayons qui tournent, trophée 3D
## qui surgit et confettis (fresh = vient d'être gagné, avec récompense).
func _show_trophy(id: String, fresh: bool) -> void:
	var t := DB.trophy(id)
	if fresh:
		Sfx.play("levelup")
	var sh := Widgets.Sheet.new(Loc.t("tr_title") if fresh else Loc.t("pf_trophies"), false)
	add_modal(sh)
	var cc := CenterContainer.new()
	cc.custom_minimum_size = Vector2(0, 300)
	sh.body.add_child(cc)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(280, 300)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(stage)
	var col := Color(str(t.color))
	# halo radial couleur du palier
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.75))
	g.set_color(1, Color(col, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	var halo := TextureRect.new()
	halo.texture = gt
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.size = Vector2(300, 300)
	halo.position = Vector2(-10, 0)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(halo)
	# faisceaux de lumière qui tournent lentement derrière le trophée
	var rays := Node2D.new()
	rays.position = Vector2(140, 150)
	for k in 12:
		var a := TAU * k / 12.0
		var poly := Polygon2D.new()
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		poly.polygon = PackedVector2Array([d * 30.0 + n * 3.0, d * 150.0 + n * 20.0, d * 150.0 - n * 20.0, d * 30.0 - n * 3.0])
		poly.color = Color(col.lightened(0.55), 0.22 if k % 2 == 0 else 0.12)
		rays.add_child(poly)
	stage.add_child(rays)
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = Vector2(240, 280)
	tr.position = Vector2(20, 10)
	tr.pivot_offset = Vector2(120, 200)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GearShot.request("trophy", id, tr)
	stage.add_child(tr)
	if not UI.reduced_motion:
		var spin := rays.create_tween().set_loops()
		spin.tween_property(rays, "rotation", TAU, 14.0).from(0.0)
		tr.scale = Vector2(0.15, 0.15)
		tr.rotation = -0.35
		var tw := tr.create_tween().set_parallel(true)
		tw.tween_property(tr, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(tr, "rotation", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		halo.modulate.a = 0.0
		halo.create_tween().tween_property(halo, "modulate:a", 1.0, 0.5)
		if fresh:
			var cp := CPUParticles2D.new()
			cp.amount = 70
			cp.one_shot = true
			cp.explosiveness = 0.95
			cp.lifetime = 1.7
			cp.direction = Vector2(0, -1)
			cp.spread = 75.0
			cp.initial_velocity_min = 380.0
			cp.initial_velocity_max = 640.0
			cp.gravity = Vector2(0, 950)
			cp.scale_amount_min = 6.0
			cp.scale_amount_max = 11.0
			cp.angular_velocity_min = -320.0
			cp.angular_velocity_max = 320.0
			var cr := Gradient.new()
			cr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			cr.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
			cr.colors = PackedColorArray([UI.GOLD, UI.PINK, UI.TEAL, UI.LAVENDER, col])
			cp.color_initial_ramp = cr
			cp.position = Vector2(140, 90)
			stage.add_child(cp)
			cp.emitting = true
	sh.body.add_child(UI.title(Loc.n(t.name), UI.L, UI.WHITE))
	if fresh:
		sh.body.add_child(UI.para(Loc.t("tr_reward", {"c": Loc.num(float(t.reward))}), UI.M, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var ts := float((Game.state.get("trophy_dates", {}) as Dictionary).get(id, 0.0))
		sh.body.add_child(UI.para(Loc.t("tr_won_on", {"d": Loc.date(ts)}) if ts > 0.0 else Loc.t("tr_won_before"), UI.M, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var see := UI.button(Loc.t("tr_see"), "gold", "house", UI.M, 90)
	see.pressed.connect(func():
		sh.close()
		hud.set_tab("studio")
		var n := world.room.find_child("Trophies", true, false)
		if n:
			world.rig.focus(n.global_position, 3.4, 0.8))
	sh.footer.add_child(see)


func _on_profile_changed() -> void:
	if world == null or _in_cinematic:
		return
	world.rebuild_room(Game.state)
	hud.set_rooms_visible(world.room.zones.size() > 1)
	world.refresh_avatar(Game.state.profile.avatar)


func _on_property_changed() -> void:
	if world:
		world.rebuild_room(Game.state)
		hud.set_rooms_visible(world.room.zones.size() > 1)
		var s := world.room.spot("center")
		world.player.position = s.pos
		world.rig.recenter()
		hud.toast(Loc.t("toast_moved", {"n": Loc.n(DB.prop(str(Game.state.properties.active)).name)}), "house")


func _on_city_changed() -> void:
	_music()
	if hud:
		var c := DB.city(str(Game.state.city.current))
		hud.toast(Loc.t("toast_city", {"c": Loc.n(c.name)}), "plane")


func _show_offline_summary() -> void:
	var s: Dictionary = Game.offline_summary
	if s.is_empty() or float(s.get("elapsed", 0.0)) < 60.0:
		return
	var sh := Widgets.Sheet.new(Loc.t("off_title"), false)
	add_modal(sh)
	sh.body.add_child(UI.para(Loc.t("off_text", {"t": Loc.duration(float(s.elapsed))}), UI.M, UI.WHITE))
	sh.body.add_child(Widgets.stat_row("views", Loc.t("st_views"), "+" + Loc.num(float(s.views))))
	sh.body.add_child(Widgets.stat_row("subs", Loc.t("st_subs"), "+" + Loc.num(float(s.subs))))
	sh.body.add_child(Widgets.stat_row("coin", Loc.t("off_coins"), "+" + Loc.num(float(s.coins)), UI.GOLD))
	if s.get("capped", false):
		sh.body.add_child(UI.para(Loc.t("off_capped", {"h": int(s.cap_h)}), UI.XS, UI.LAVENDER))
	if s.get("clock_issue", false):
		sh.body.add_child(UI.para(Loc.t("off_clock"), UI.XS, UI.RED))
	var b := UI.button(Loc.t("off_collect"), "gold", "coin", UI.L, 100)
	b.pressed.connect(func():
		var got := Game.collect()
		if got > 0:
			Sfx.play("coin")
			hud.toast("+" + Loc.num(got), "coin")
		sh.close())
	sh.footer.add_child(b)


# =================================================================== coach
var _coach_focus_t := 0.0


func _coach_target(goto: String) -> Vector2:
	if has_modal():
		return Vector2(-1, -1)
	var page_tab := {"gear_buy": "gear", "gear_upgrade": "gear", "channel": "channel", "reply": "channel",
		"avatar": "profile", "world": "world"}.get(goto, "studio") as String
	if hud.tab != page_tab:
		return _center_top(hud.tab_button(page_tab))
	match goto:
		"create":
			if Game.production_stage() == "ready" or not Game.is_producing():
				return _center_top(hud._prod_btn if Game.is_producing() else hud._create_btn)
		"collect":
			if world.coin_bubble.visible:
				return _world_point(world.coin_bubble.global_position)
		"toby":
			if world.toby:
				return _world_point(world.toby.global_position + Vector3(0, 0.9, 0))
		"trophies", "live", "biz", "missions":
			return _center_top(hud.tiles.get(goto))
		"arrange":
			for b in hud.side_buttons():
				if str(b.get_meta("act")) == "arrange":
					return _center_top(b)
		"gear_buy", "gear_upgrade", "avatar", "world":
			var key := {"gear_buy": "first_buy", "gear_upgrade": "first_upgrade", "avatar": "edit_btn", "world": "move_btn"}[goto] as String
			var pg: Variant = hud.pages.get(page_tab)
			if pg != null and is_instance_valid(pg) and is_instance_valid(pg.get(key)):
				var fb: Control = pg.get(key)
				var r := fb.get_global_rect()
				if fb.is_visible_in_tree() and r.position.y > 150 and r.end.y < hud.size.y - 150:
					return Vector2(r.get_center().x, r.position.y + 10)
	return Vector2(-1, -1)


## Point 3D → écran ; si l'objet est hors de la zone visible, la caméra se recentre dessus.
func _world_point(p: Vector3) -> Vector2:
	var sp := world.rig.cam.unproject_position(p)
	var vs := hud.size
	if (sp.x < 40 or sp.x > vs.x - 40 or sp.y < vs.y * 0.12 or sp.y > vs.y * 0.72) and Time.get_ticks_msec() / 1000.0 - _coach_focus_t > 3.0:
		_coach_focus_t = Time.get_ticks_msec() / 1000.0
		world.rig.focus(p, world.rig.size, 0.6)
	return sp


func _center_top(c: Control) -> Vector2:
	if c == null or not c.is_visible_in_tree():
		return Vector2(-1, -1)
	var r := c.get_global_rect()
	return Vector2(r.position.x + r.size.x / 2.0, r.position.y + 10)
