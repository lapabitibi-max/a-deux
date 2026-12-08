extends Node
## Pilote d'interface : lance le VRAI jeu (scenes/main.tscn) avec un état préparé,
## puis exécute une suite d'actions décrites par la variable d'environnement STEPS
## (séparées par « ; ») et enregistre des captures.
##   PRESET = fresh | answered | cine | game | mid      (état de départ)
##   STEPS  = "wait:1;shot:a.png;click:Suivant;ob:4;tab:gear;call:_open_wizard;…"
##   SHOTDIR = dossier des captures
## Actions : wait:s · shot:fichier · click:texte (premier bouton visible dont le
## texte contient « texte ») · ob:n (étape d'accueil) · tab:id · call:méthode de Main ·
## wiz:n (avance l'assistant de n écrans) · ready (production terminée) ·
## type:texte (saisie dans le champ visible) · back · away:h (absence de h heures) ·
## prod (lance une vidéo) · log:texte

var main: Node
var shotdir := ""


func _ready() -> void:
	Game.save_dir = "user://test_ui"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://test_ui"))
	shotdir = OS.get_environment("SHOTDIR")
	Game.state = _preset(OS.get_environment("PRESET"))
	Game.offline_summary = {}
	if OS.get_environment("AWAY_H") != "":
		var h := float(OS.get_environment("AWAY_H"))
		Game.state.last_seen = Game.now() - h * 3600.0
		Game.offline_summary = Sim.offline(Game.state, Game.now())
	Loc.set_lang(Game.state.settings.lang)
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	for raw in OS.get_environment("STEPS").split(";", false):
		var a := raw.strip_edges()
		var sep := a.find(":")
		var cmd := a if sep < 0 else a.substr(0, sep)
		var arg := "" if sep < 0 else a.substr(sep + 1)
		await _do(cmd, arg)
	print("UI_CHECK terminé")
	get_tree().quit()


func _do(cmd: String, arg: String) -> void:
	match cmd:
		"wait":
			await get_tree().create_timer(float(arg)).timeout
		"shot":
			await RenderingServer.frame_post_draw
			var p := shotdir.path_join(arg)
			get_viewport().get_texture().get_image().save_png(p)
			print("SHOT ", p)
		"click":
			var b := _find_button(get_tree().root, arg)
			if b:
				print("CLICK ", arg)
				b.pressed.emit()
				if b.toggle_mode:
					b.button_pressed = not b.button_pressed
			else:
				push_error("UI_CHECK bouton introuvable : " + arg)
			await get_tree().create_timer(0.6).timeout
		"ob":
			var ob := _find_class(get_tree().root, "onboarding.gd")
			if ob:
				ob.step = int(arg)
				ob._show_step(false)
			await get_tree().create_timer(0.8).timeout
		"drag":
			# glissé simulé (souris = tactile émulé) : x,y,dy
			var a := arg.split(",")
			var p0 := Vector2(float(a[0]), float(a[1]))
			var dy := float(a[2])
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			ev.position = p0
			ev.global_position = p0
			get_viewport().push_input(ev)
			for i in 12:
				await get_tree().process_frame
				var mm := InputEventMouseMotion.new()
				mm.button_mask = MOUSE_BUTTON_MASK_LEFT
				mm.position = p0 + Vector2(0, dy * (i + 1) / 12.0)
				mm.global_position = mm.position
				mm.relative = Vector2(0, dy / 12.0)
				mm.velocity = Vector2(0, dy * 4.0)
				get_viewport().push_input(mm)
			var up := ev.duplicate() as InputEventMouseButton
			up.pressed = false
			up.position = p0 + Vector2(0, dy)
			up.global_position = up.position
			get_viewport().push_input(up)
			await get_tree().create_timer(1.0).timeout
		"touch":
			# glissé tactile réel (ScreenTouch/ScreenDrag) : x,y,dx,dy
			var a := arg.split(",")
			var p0 := Vector2(float(a[0]), float(a[1]))
			var dd := Vector2(float(a[2]), float(a[3]))
			var t := InputEventScreenTouch.new()
			t.index = 0
			t.pressed = true
			t.position = p0
			get_viewport().push_input(t)
			for i in 12:
				await get_tree().process_frame
				var dr := InputEventScreenDrag.new()
				dr.index = 0
				dr.position = p0 + dd * (i + 1) / 12.0
				dr.relative = dd / 12.0
				get_viewport().push_input(dr)
			var u := InputEventScreenTouch.new()
			u.index = 0
			u.pressed = false
			u.position = p0 + dd
			get_viewport().push_input(u)
			await get_tree().create_timer(0.5).timeout
		"owner":
			# ouvre les paramètres, saisit le code, règle niveau et argent (arg = code,niveau,argent)
			var a := arg.split(",")
			var pp: Node = main.hud.pages.get("profile")
			pp._settings()
			await get_tree().create_timer(0.8).timeout
			var edits := get_tree().root.find_children("*", "LineEdit", true, false)
			for e in edits:
				if e.secret:
					e.text = a[0]
					e.text_submitted.emit(a[0])
			await get_tree().create_timer(0.5).timeout
			var nums: Array = []
			for e in get_tree().root.find_children("*", "LineEdit", true, false):
				if e.virtual_keyboard_type == LineEdit.KEYBOARD_TYPE_NUMBER and e.is_visible_in_tree():
					nums.append(e)
			print("OWNER champs visibles : ", nums.size())
			if nums.size() == 2:
				nums[0].text = a[1]
				nums[1].text = a[2]
				for b in get_tree().root.find_children("*", "Button", true, false):
					if b.text == Loc.t("own_apply"):
						b.pressed.emit()
			await get_tree().create_timer(0.8).timeout
			print("OWNER niveau=", Game.state.res.level, " argent=", Game.coins())
		"toast":
			main.hud.toast(arg)
			await get_tree().create_timer(0.5).timeout
		"tab":
			main.hud.set_tab(arg)
			await get_tree().create_timer(0.8).timeout
		"call":
			var parts := arg.split(",")
			var m := parts[0]
			var args: Array = Array(parts.slice(1))
			main.callv(m, args)
			await get_tree().create_timer(0.8).timeout
		"rot":
			main.world.rig.rotate_step(int(arg))
			await get_tree().create_timer(0.9).timeout
		"zoom":
			main.world.rig.zoom_by(float(arg))
			await get_tree().create_timer(0.3).timeout
		"game":
			var gp := arg.split(",")
			Game.callv(gp[0], Array(gp.slice(1)))
			await get_tree().create_timer(1.0).timeout
		"wiz":
			var wz := _find_class(get_tree().root, "video_wizard.gd")
			for i in int(arg):
				if wz and is_instance_valid(wz):
					wz._forward()
					await get_tree().create_timer(0.3).timeout
			await get_tree().create_timer(0.6).timeout
		"ready":
			if Game.is_producing():
				var p: Dictionary = Game.state.production
				p.start = Game.now() - float(p.film) - float(p.edit) - 1.0
			await get_tree().create_timer(1.6).timeout
		"edit_stage":
			if Game.is_producing():
				var p: Dictionary = Game.state.production
				p.start = Game.now() - float(p.film) - 2.0
			await get_tree().create_timer(1.6).timeout
		"type":
			var le := _find_lineedit(get_tree().root)
			if le:
				le.text = arg
				le.text_changed.emit(arg)
			await get_tree().create_timer(0.4).timeout
		"interact":
			main._on_interact(arg)
			await get_tree().create_timer(1.0).timeout
		"lang":
			Game.state.settings.lang = arg
			Loc.set_lang(arg)
		"log":
			print("LOG ", arg)
		"close":
			var kids: Array = main.modal_layer.get_children()
			for i in range(kids.size() - 1, -1, -1):
				var m: Node = kids[i]
				if m.is_queued_for_deletion():
					continue
				var sh := m if m.has_method("close") else null
				if sh == null:
					for c in m.find_children("*", "", true, false):
						if c.has_method("close"):
							sh = c
							break
				if sh:
					sh.close()
				else:
					m.queue_free()
				break
			await get_tree().create_timer(0.6).timeout
		"prod":
			Game.start_production({"format": "video", "category": "gaming", "topic": "", "title": "Test", "toby": true,
				"thumb": {"bg": "#A83CFF", "style": 0, "icon": "star", "text": "", "fg": "#FFFFFF", "toby": true, "score": 0.6}})
			main._sync_production(true)
			await get_tree().create_timer(1.0).timeout
		"xp":
			Game.add_xp(float(arg))
			await get_tree().create_timer(1.2).timeout
		"subs":
			Game.state.res.subs = float(arg)
			Game._after_progress()
			await get_tree().create_timer(1.2).timeout
		"press":
			# appuie N fois sur le bouton dont le texte contient arg (mini-jeux)
			var parts2 := arg.split(",")
			for i in int(parts2[1]) if parts2.size() > 1 else 1:
				var b2 := _find_button(get_tree().root, parts2[0])
				if b2:
					print("PRESS ", parts2[0])
					b2.button_down.emit()
				await get_tree().create_timer(0.9).timeout
		"dump":
			var n := _find_class(get_tree().root, arg)
			if n:
				_dump(n, 0, 3)
		_:
			push_error("UI_CHECK action inconnue : " + cmd)


func _visible(c: CanvasItem) -> bool:
	var n: Node = c
	while n:
		if n is CanvasItem and not (n as CanvasItem).visible:
			return false
		if n is CanvasLayer and not (n as CanvasLayer).visible:
			return false
		n = n.get_parent()
	return true


func _find_button(n: Node, txt: String) -> BaseButton:
	# les fenêtres modales sont parcourues en premier (au-dessus)
	var kids := n.get_children()
	kids.reverse()
	for c in kids:
		var r := _find_button(c, txt)
		if r:
			return r
	if n is BaseButton and _visible(n) and not (n as BaseButton).disabled:
		var t := ""
		if n is Button:
			t = (n as Button).text
		if t == "":
			for ch in n.find_children("*", "Label", true, false):
				t += (ch as Label).text + " "
		if t.to_lower().contains(txt.to_lower()):
			return n
	return null


func _find_lineedit(n: Node) -> LineEdit:
	for c in n.find_children("*", "LineEdit", true, false):
		if _visible(c):
			return c
	return null


func _find_class(n: Node, script_file: String) -> Node:
	for c in n.find_children("*", "", true, false):
		var s: Script = c.get_script()
		if s and s.resource_path.ends_with(script_file):
			return c
	return null


# ------------------------------------------------------------------ états
func _preset(name: String) -> Dictionary:
	var st := Game.default_state()
	st.settings.lang = OS.get_environment("LANG_UI") if OS.get_environment("LANG_UI") != "" else "fr"
	st.settings.quality = "high"
	if OS.get_environment("AMB") != "":
		st.settings.ambiance = OS.get_environment("AMB")
	if name in ["answered", "cine", "game", "mid"]:
		var p: Dictionary = st.profile
		p.channel_name = "Planète Nova"
		p.pseudo = "Nova"
		p.age = 19
		p.creator_types = ["gaming", "vlog"]
		p.personality = ["creative", "funny"]
		p.dream = DB.options.dreams[0].id
		p.room_style = "cosy"
		p.toby_adopted = true
		var av: Dictionary = p.avatar
		av.hair = "bun"
		av.hair_color = 3
		av.top_color = 2
		p.onboarding_step = 10
	if name == "cine":
		st.profile.onboarding_step = 11
	if name in ["game", "mid"]:
		st.profile.onboarding_done = true
		st.profile.onboarding_step = 11
	if name == "mid":
		_simulate_history(st)
		if OS.get_environment("LEVEL") != "":
			st.res.level = int(OS.get_environment("LEVEL"))
			st.res.coins = float(OS.get_environment("COINS")) if OS.get_environment("COINS") != "" else 60000.0
	return st


## Rejoue une petite carrière (15 vidéos sur 5 jours) avec la vraie simulation.
func _simulate_history(st: Dictionary) -> void:
	Game.state = st
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var end_t := Game.now() - float(OS.get_environment("AWAY_H") if OS.get_environment("AWAY_H") != "" else "0") * 3600.0
	var t := end_t - 5.0 * 86400.0
	st.created_at = t
	var cats := ["gaming", "vlog", "humor", "animals", "music"]
	var titles := ["Ma chambre-studio", "Défi chrono", "Toby découvre la neige", "Top 5 jeux cosy", "Ma routine du matin"]
	for i in 15:
		t += 7.0 * 3600.0
		var draft := {"format": "short" if i % 3 == 0 else "video", "category": cats[i % cats.size()], "topic": "",
			"title": titles[i % titles.size()] + (" #%d" % (i + 1)), "toby": i % 2 == 0,
			"thumb": {"bg": "#A83CFF", "style": i % 4, "icon": "star", "text": "WOW", "fg": "#FFFFFF", "toby": i % 2 == 0, "score": 0.7},
			"film_score": 0.8, "edit_score": 0.7}
		Sim.advance(st, t, true)
		var v := Sim.make_video(st, draft, t, rng)
		Game._seed_comments(v, 3)
		st.videos.append(v)
		st.last_publish = t
		var c: Dictionary = st.stats.counters
		c["videos_published"] = int(c.get("videos_published", 0)) + 1
		st.stats.by_cat[v.category] = int(st.stats.by_cat.get(v.category, 0)) + 1
		st.res.xp = float(st.res.xp) + Sim.xp_for_video(v, st, t)
		while float(st.res.xp) >= Sim.xp_needed(int(st.res.level)):
			st.res.xp = float(st.res.xp) - Sim.xp_needed(int(st.res.level))
			st.res.level = int(st.res.level) + 1
		st.stats.history.append([t, float(st.res.subs), float(st.res.views_total), float(st.res.revenue_total)])
	Sim.advance(st, end_t, true)
	st.stats.history.append([end_t, float(st.res.subs), float(st.res.views_total), float(st.res.revenue_total)])
	st.res.coins = 6000.0
	for tr in DB.progression.trophies:
		if float(st.res.subs) >= float(tr.subs):
			st.trophies.append(tr.id)
	st.missions.claimed = ["tuto_create", "tuto_collect", "tuto_upgrade", "tuto_channel", "tuto_toby", "tuto_subs10"]
	st.profile.tutorial_done = true
	st.last_seen = end_t


func _dump(n: Node, d: int, maxd: int) -> void:
	var info := ""
	if n is Control:
		info = "pos=%s size=%s anchors=(%s,%s,%s,%s) vis=%s" % [n.position, n.size, n.anchor_left, n.anchor_top, n.anchor_right, n.anchor_bottom, n.visible]
	print("  ".repeat(d), n.name, " [", n.get_class(), "] ", info)
	if d < maxd:
		for c in n.get_children():
			_dump(c, d + 1, maxd)
