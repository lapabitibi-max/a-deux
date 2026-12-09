extends Node
## État de la partie et règles du jeu (logique séparée de la présentation).
## Les écrans appellent ces méthodes ; les changements sont diffusés par signaux.

signal changed                      # n'importe quelle donnée a changé
signal coins_changed(amount: float)
signal level_up(level: int)
signal video_published(video: Dictionary)
signal production_changed
signal mission_ready(id: String)
signal trophy_unlocked(id: String)
signal toast(text: String, icon: String)
signal profile_changed               # apparence / chambre / couleurs modifiées
signal property_changed
signal city_changed

const TICK_S := 1.0
const AUTOSAVE_S := 20.0

var state: Dictionary = {}
var save_dir := SaveManager.DEFAULT_DIR
var load_status := "none"
var offline_summary: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _tick_acc := 0.0
var _save_acc := 0.0
var _dirty := false
var paused_sim := false


func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)
	if FileAccess.file_exists(SLOT_FLAG):
		save_dir = SaveManager.DEFAULT_DIR + "_test"
	load_game()


# ------------------------------------------------- mode propriétaire (tests)
## La partie de test est enregistrée à part : la partie normale reste intacte.
const SLOT_FLAG := "user://owner_test_slot"


func is_test_slot() -> bool:
	return save_dir != SaveManager.DEFAULT_DIR


func switch_slot(test: bool) -> void:
	save_game()
	if test:
		var f := FileAccess.open(SLOT_FLAG, FileAccess.WRITE)
		if f:
			f.store_string("1")
		var copy := state.duplicate(true)
		save_dir = SaveManager.DEFAULT_DIR + "_test"
		if SaveManager.load_state(save_dir).state == null:
			state = copy
			save_game()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT_FLAG))
		save_dir = SaveManager.DEFAULT_DIR
	load_game()


## Tout débloquer pour tester : matériel max autorisé, toutes les villes et logements.
func owner_unlock_all() -> void:
	var lvl := int(state.res.level)
	for sl in DB.slots:
		var sid := str(sl.id)
		var cur := str(state.gear.get(sid, ""))
		var nxt := DB.next_tier(sid, cur)
		while not nxt.is_empty() and int(nxt.level) <= lvl:
			cur = str(nxt.id)
			nxt = DB.next_tier(sid, cur)
		state.gear[sid] = cur
	for c in DB.cities:
		if int(c.level) <= lvl:
			if not c.id in state.city.unlocked:
				state.city.unlocked.append(c.id)
			var home := str(c.get("home", ""))
			if home != "" and not home in state.properties.owned:
				state.properties.owned.append(home)
	profile_changed.emit()
	changed.emit()
	save_game()


var fake_now := -1.0     # horloge simulée (tests de progression uniquement)


func now() -> float:
	return fake_now if fake_now >= 0.0 else Time.get_unix_time_from_system()


# ------------------------------------------------------------------ état
func default_state() -> Dictionary:
	var gear := {}
	for s in DB.slots:
		gear[s.id] = s.tiers[0].id
	return {
		"version": SaveManager.VERSION,
		"created_at": now(),
		"last_seen": now(),
		"trend_seed": randi() % 100000,
		"profile": {
			"onboarding_done": false, "tutorial_done": false, "tutorial_step": 0,
			"channel_name": "", "pseudo": "", "age": int(DB.options.age.default),
			"avatar": default_avatar(),
			"creator_types": [], "personality": [], "dream": "",
			"room_style": "cosy", "color_primary": "#A83CFF", "color_accent": "#FF62D0",
			"toby_adopted": false, "banner": 0, "description": "",
		},
		"res": {"coins": float(DB.economy.start_coins), "xp": 0.0, "level": 1, "subs": 0.0,
			"views_total": 0.0, "revenue_total": 0.0, "loyalty": 10.0, "reputation": 50.0},
		"pending_coins": 0.0,
		"videos": [],
		"production": {},
		"last_publish": 0.0,
		"gear": gear,
		"gear_levels": {},
		"properties": {"owned": ["small_room"], "active": "small_room"},
		"city": {"current": "nova_bay", "unlocked": ["nova_bay"], "visited": ["nova_bay"]},
		"missions": {"claimed": [], "daily_date": "", "daily": [], "daily_base": {}},
		"trophies": [],
		"trophy_dates": {},
		"stats": {"counters": {}, "history": [], "by_cat": {}},
		"toby": {"happiness": 80.0, "boost_until": 0.0, "accessory": "harness_vest", "look_v4": true},
		"settings": {"music": 0.6, "sfx": 0.9, "ambience": 0.35, "vibration": true,
			"reduced_motion": false, "lang": Loc.lang, "quality": "medium", "text_scale": 1.0,
			"ambiance": "auto"},
		"purchases": [],
		"layouts": {},        # logement -> {clé meuble: [x, z, rotation°]} (réaménagement)
	}


func default_avatar() -> Dictionary:
	return {"body": "regular", "skin": 1, "face": "round", "eyes": 0, "eye_shape": "round",
		"brows": "soft", "nose": "button", "mouth": "smile", "hair": "tousled", "hair_color": 1,
		"top": "hoodie", "top_color": 0, "bottom": "pants", "bottom_color": 0, "shoes": "sneakers",
		"shoes_color": 1, "glasses": "none", "hat": "none", "extra": "none", "accent_color": 4}


## Fusion profonde : ajoute les nouveaux champs sans écraser la progression.
func _fill_defaults(target: Dictionary, defaults: Dictionary) -> void:
	for k in defaults:
		if not target.has(k):
			target[k] = defaults[k]
		elif typeof(defaults[k]) == TYPE_DICTIONARY and typeof(target[k]) == TYPE_DICTIONARY and not k in ["gear_levels", "by_cat", "counters", "daily_base"]:
			_fill_defaults(target[k], defaults[k])


func load_game() -> void:
	var r := SaveManager.load_state(save_dir)
	load_status = r.status
	if r.state == null:
		state = default_state()
	else:
		state = r.state
		# V4 : Toby porte sa veste beige et son harnais noir (seulement si l'ancien
		# accessoire par défaut n'avait jamais été changé)
		var tb: Dictionary = state.get("toby", {})
		if not tb.has("look_v4"):
			if str(tb.get("accessory", "bandana")) == "bandana":
				tb["accessory"] = "harness_vest"
			tb["look_v4"] = true
		_fill_defaults(state, default_state())
	sanitize()
	Loc.set_lang(state.settings.get("lang", Loc.lang))
	Sfx.apply_settings(state.settings)
	# progression hors ligne
	offline_summary = {}
	if state.profile.onboarding_done:
		offline_summary = Sim.offline(state, now())
		_after_progress()
	state.last_seen = now()
	_ensure_daily()


var no_save := false     # simulations de test : pas d'écriture disque


func save_game() -> void:
	state.last_seen = now()
	if no_save:
		return
	var err := SaveManager.save(state, save_dir)
	if err != OK:
		push_warning("Sauvegarde impossible : %s" % err)
	_dirty = false


func reset_game() -> void:
	state = default_state()
	save_game()
	changed.emit()


func mark_dirty() -> void:
	_dirty = true
	changed.emit()


func _process(delta: float) -> void:
	if state.is_empty() or not state.profile.onboarding_done:
		return
	_tick_acc += delta
	_save_acc += delta
	if _tick_acc >= TICK_S and not paused_sim:
		_tick_acc = 0.0
		var t := now()
		if t < float(state.last_seen) - 5.0:
			# horloge reculée pendant la partie : on resynchronise sans pénalité
			state.last_seen = t
		var a := Sim.advance(state, t, true)
		state.last_seen = t
		if a.views > 0.0 or a.coins > 0.0:
			_after_progress()
			changed.emit()
		_update_production(t)
		_biz_tick(t)
	if _save_acc >= AUTOSAVE_S:
		_save_acc = 0.0
		save_game()


func _biz_tick(t: float) -> void:
	Biz.refresh_offers(state, t, rng)
	if Biz.pay_salaries(state, t) > 0.0:
		coins_changed.emit(coins())
	var e := Biz.effects(state)
	if e.auto_collect and float(state.pending_coins) >= 50.0:
		collect()
	if e.auto_reply:
		state.res.loyalty = minf(100.0, float(state.res.get("loyalty", 10.0)) + 0.001)


## Embaucher / améliorer / réactiver un employé (dépense réelle de pièces du jeu).
func hire(role: String) -> bool:
	var b := Biz.ensure(state)
	var r: Dictionary = Biz.ROLES.get(role, {})
	if r.is_empty() or int(state.res.level) < int(r.level):
		return false
	if b.staff.has(role):
		if b.staff[role].get("paused", false):
			b.staff[role].paused = false
			b.salary_t = now()
			mark_dirty()
			return true
		var lvl := int(b.staff[role].lvl)
		if lvl >= 5 or not spend(Biz.upgrade_cost(role, lvl), "staff_" + role):
			return false
		b.staff[role].lvl = lvl + 1
	else:
		if not spend(float(r.hire), "staff_" + role):
			return false
		b.staff[role] = {"lvl": 1, "paused": false}
		if float(b.salary_t) <= 0.0:
			b.salary_t = now()
		bump("staff_hired")
	mark_dirty()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not state.is_empty():
			save_game()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
	if what == NOTIFICATION_APPLICATION_RESUMED and not state.is_empty() and state.profile.onboarding_done:
		offline_summary = Sim.offline(state, now())
		state.last_seen = now()
		_after_progress()
		changed.emit()


# --------------------------------------------------------------- compteurs
func counter(id: String) -> float:
	match id:
		"subs": return float(state.res.subs)
		"views_total": return float(state.res.views_total)
		"level": return float(state.res.level)
		"revenue_total": return float(state.res.revenue_total)
		"cities_visited": return float(state.city.visited.size())
		"properties": return float(state.properties.owned.size())
		"trophies": return float(state.trophies.size())
		"videos_fav":
			var fav: Array = state.profile.creator_types
			var n := 0.0
			for c in fav:
				n += float(state.stats.by_cat.get(c, 0))
			return n
	return float(state.stats.counters.get(id, 0))


func bump(id: String, amount := 1.0) -> void:
	_story_frame = -1
	state.stats.counters[id] = float(state.stats.counters.get(id, 0)) + amount
	_check_missions()


# ---------------------------------------------------------------- monnaie
const MAX_SAFE := 1.0e15   # 1 000 T : bien en dessous de la limite des entiers 64 bits


static func safe_num(v, hi := MAX_SAFE) -> float:
	var f := float(v) if (v is float or v is int) else str(v).to_float()
	if is_nan(f) or is_inf(f):
		return 0.0
	return clampf(f, 0.0, hi)


## Corrige les valeurs corrompues (anciennes sauvegardes, mode propriétaire, dépassements).
func sanitize() -> void:
	if state.is_empty():
		return
	var res: Dictionary = state.res
	for k in ["coins", "subs", "views_total", "revenue_total", "xp"]:
		if res.has(k):
			res[k] = safe_num(res[k])
	res.level = clampi(int(safe_num(res.get("level", 1), 1000.0)), 1, int(DB.economy.get("max_level", 100)))
	state.pending_coins = safe_num(state.get("pending_coins", 0.0))


func coins() -> float:
	return float(state.res.coins)


func can_afford(price: float) -> bool:
	return coins() >= price - 0.001


func spend(price: float, item: String) -> bool:
	if not can_afford(price):
		return false
	state.res.coins = coins() - price
	state.purchases.append({"t": now(), "item": item, "price": price})
	if state.purchases.size() > 300:
		state.purchases = state.purchases.slice(-300)
	coins_changed.emit(-price)
	mark_dirty()
	return true


func give_coins(amount: float) -> void:
	state.res.coins = safe_num(coins() + amount)
	coins_changed.emit(amount)
	mark_dirty()


func collect() -> float:
	var p := floor(float(state.pending_coins))
	if p < 1.0:
		return 0.0
	state.pending_coins = float(state.pending_coins) - p
	give_coins(p)
	bump("collects")
	bump("coins_collected", p)
	return p


func add_xp(amount: float) -> void:
	var res: Dictionary = state.res
	res.xp = float(res.xp) + amount
	var max_level := int(DB.economy.get("max_level", 100))
	while int(res.level) < max_level and float(res.xp) >= Sim.xp_needed(int(res.level)):
		res.xp = float(res.xp) - Sim.xp_needed(int(res.level))
		res.level = int(res.level) + 1
		level_up.emit(int(res.level))
	_check_missions()
	mark_dirty()


# ------------------------------------------------------------- production
func is_producing() -> bool:
	return not state.production.is_empty()


func start_production(draft: Dictionary) -> void:
	var t := now()
	var times := Sim.production_times(state, draft.get("format", "video"), t)
	state.production = {"draft": draft, "start": t, "film": times.film, "edit": times.edit, "film_done": false, "edit_done": false}
	production_changed.emit()
	mark_dirty()


## Étape de production : "film", "edit" ou "ready".
func production_stage(t := -1.0) -> String:
	if not is_producing():
		return ""
	if t < 0:
		t = now()
	var p: Dictionary = state.production
	var elapsed := t - float(p.start)
	if elapsed < float(p.film):
		return "film"
	if elapsed < float(p.film) + float(p.edit):
		return "edit"
	return "ready"


func production_progress(t := -1.0) -> float:
	if not is_producing():
		return 0.0
	if t < 0:
		t = now()
	var p: Dictionary = state.production
	var stage := production_stage(t)
	var elapsed := t - float(p.start)
	if stage == "film":
		return elapsed / float(p.film)
	if stage == "edit":
		return (elapsed - float(p.film)) / float(p.edit)
	return 1.0


func _update_production(t: float) -> void:
	if not is_producing():
		return
	var p: Dictionary = state.production
	var st := production_stage(t)
	if st != "film" and not p.film_done:
		p.film_done = true
		production_changed.emit()
	if st == "ready" and not p.edit_done:
		p.edit_done = true
		production_changed.emit()


## Mini-jeu réussi : améliore le score de tournage ou de montage.
func set_minigame_score(kind: String, score: float) -> void:
	if not is_producing():
		return
	state.production.draft[kind + "_score"] = clampf(score, 0.0, 1.0)
	if score >= 0.9:
		bump("minigame_perfect")
	mark_dirty()


func publish() -> Dictionary:
	if production_stage() != "ready":
		return {}
	var t := now()
	var draft: Dictionary = state.production.draft
	var v := Sim.make_video(state, draft, t, rng)
	_seed_comments(v, 3)
	state.videos.append(v)
	state.production = {}
	state.last_publish = t
	Sim.advance(state, t, true)
	var counters: Dictionary = state.stats.counters
	bump("videos_published")
	if v.format == "short":
		bump("shorts_published")
	if float(v.trend) > 0.0:
		bump("trend_videos")
	state.stats.by_cat[v.category] = int(state.stats.by_cat.get(v.category, 0)) + 1
	_biz_on_publish(v)
	add_xp(Sim.xp_for_video(v, state, t))
	_after_progress()
	video_published.emit(v)
	production_changed.emit()
	save_game()
	return v


## Collaboration en cours et commandite active : effets de la vidéo publiée.
func _biz_on_publish(v: Dictionary) -> void:
	var b := Biz.ensure(state)
	if str(b.partner) != "":
		var cr := DB.creator(str(b.partner))
		var extra := round(float(cr.get("subs", 0)) * 0.004 * (0.5 + float(v.get("quality", 0.5))))
		v["collab"] = str(b.partner)
		state.res.subs = float(state.res.subs) + extra
		b.rel[str(b.partner)] = minf(100.0, Biz.relationship(state, str(b.partner)) + 8.0)
		b.partner = ""
		bump("collabs_done")
		toast.emit(Loc.t("cb_done", {"n": str(cr.get("name", "")), "s": Loc.num(extra)}), "collab")
	if not b.sponsor.is_empty():
		var sp: Dictionary = b.sponsor
		if str(v.category) == str(sp.cat) and float(v.get("quality", 0.0)) >= float(sp.min_q):
			sp.progress = int(sp.progress) + 1
			v["sponsor"] = str(sp.brand)
			if int(sp.progress) >= int(sp.count):
				give_coins(float(sp.reward))
				add_xp(float(sp.xp))
				state.res.reputation = minf(100.0, float(state.res.get("reputation", 50.0)) + 4.0)
				b.sponsors_done = int(b.sponsors_done) + 1
				bump("sponsors_done")
				toast.emit(Loc.t("sp_done", {"b": str(Biz.brand(str(sp.brand)).name), "c": Loc.num(float(sp.reward))}), "revenue")
				b.sponsor = {}


# ------------------------------------------------------------ communauté
func _username() -> String:
	var a: Array = DB.community.user_a
	var b: Array = DB.community.user_b
	return "%s%s%d" % [a[rng.randi() % a.size()], b[rng.randi() % b.size()], rng.randi_range(1, 99)]


func _comment_text(v: Dictionary) -> Dictionary:
	var c: Dictionary = DB.community
	var pool_id := ""
	var kind := "fan"
	var q := float(v.quality)
	var roll := rng.randf()
	if v.get("toby", false) and roll < 0.35:
		pool_id = "toby"
		kind = "toby"
	elif roll < 0.6 and c.category.has(v.category):
		pool_id = "category/" + str(v.category)
	elif roll < 0.75:
		pool_id = "requests"
		kind = "request"
	if pool_id == "" or _comment_pool(pool_id).is_empty():
		pool_id = "generic_good" if q > 0.55 else ("generic_ok" if q > 0.3 else "generic_low")
	var pool := _comment_pool(pool_id)
	var i := rng.randi() % pool.size()
	return {"text": _fill_comment(str(pool[i])), "kind": kind, "pool": pool_id, "i": i}


func _comment_pool(pool_id: String) -> Array:
	var c: Dictionary = DB.community
	if pool_id.begins_with("category/"):
		return Loc.list(c.category.get(pool_id.substr(9), {}))
	return Loc.list(c.get(pool_id, {}))


func _fill_comment(text: String) -> String:
	return text.replace("{pseudo}", str(state.profile.pseudo)).replace("{toby}", "Toby")


## Texte d'un commentaire dans la langue actuelle (les commentaires stockent
## une référence à la bibliothèque ; le texte enregistré sert de secours).
func comment_text(cm: Dictionary) -> String:
	if cm.has("p"):
		var pool := _comment_pool(str(cm.p))
		var i := int(cm.get("i", -1))
		if i >= 0 and i < pool.size():
			return _fill_comment(str(pool[i]))
	return str(cm.get("t", ""))


func _seed_comments(v: Dictionary, n: int) -> void:
	for i in n:
		var ct := _comment_text(v)
		v.comments.append({"u": _username(), "t": ct.text, "k": ct.kind, "p": ct.pool, "i": ct.i, "likes": rng.randi_range(0, 12), "r": ""})


## Les commentaires arrivent au fil des vues (plafonnés pour rester lisibles).
func _grow_comments() -> void:
	for v in state.videos:
		var target := mini(14, 3 + int(floor(log(float(v.views) + 1.0) / log(10.0) * 2.2)))
		if v.comments.size() < target:
			_seed_comments(v, 1)


func reply(video_id: String, index: int, reply_id: String) -> void:
	for v in state.videos:
		if v.id == video_id and index >= 0 and index < v.comments.size():
			var cm: Dictionary = v.comments[index]
			if cm.r != "":
				return
			cm.r = reply_id
			var rp := {}
			for r in DB.community.replies:
				if r.id == reply_id:
					rp = r
			var gain := float(rp.get("loyalty", 1.0)) * (1.0 + float(Sim.bonuses(state, now()).loyalty_gain))
			state.res.loyalty = clampf(float(state.res.loyalty) + gain * 0.6, 0.0, 100.0)
			bump("replies")
			mark_dirty()
			return


# --------------------------------------------------------------- matériel
func gear_tier(slot_id: String) -> Dictionary:
	return DB.tier(state.gear.get(slot_id, ""))


func buy_next_gear(slot_id: String) -> bool:
	var cur := gear_tier(slot_id)
	var nxt := DB.next_tier(slot_id, cur.get("id", ""))
	if nxt.is_empty() or int(state.res.level) < int(nxt.level):
		return false
	if not spend(float(nxt.price), nxt.id):
		return false
	state.gear[slot_id] = nxt.id
	bump("gear_bought")
	toast.emit(Loc.t("toast_installed", {"item": Loc.n(nxt.name)}), DB.slot(slot_id).icon)
	profile_changed.emit()
	save_game()
	return true


func upgrade_gear(slot_id: String) -> bool:
	var cur := gear_tier(slot_id)
	var lvl := Sim.gear_level(state, cur.id)
	if lvl >= int(DB.equipment.max_level):
		return false
	var cost := Sim.upgrade_cost(cur, lvl)
	if not spend(cost, cur.id + "+%d" % (lvl + 1)):
		return false
	state.gear_levels[cur.id] = lvl + 1
	bump("gear_upgrades")
	save_game()
	return true


# ------------------------------------------------------------ immobilier
func buy_property(id: String) -> bool:
	var p := DB.prop(id)
	if p.is_empty() or id in state.properties.owned or int(state.res.level) < int(p.level):
		return false
	if not spend(float(p.price), id):
		return false
	state.properties.owned.append(id)
	toast.emit(Loc.t("toast_property", {"name": Loc.n(p.name)}), "house")
	save_game()
	return true


func move_to(id: String) -> bool:
	if not id in state.properties.owned:
		return false
	state.properties.active = id
	property_changed.emit()
	save_game()
	return true


# ----------------------------------------------------------------- villes
## Emménager dans une ville : on débloque la ville ET son logement en une fois.
## Matériel, trophées, tenues, argent, progression et Toby suivent le joueur.
## Parcours des villes dans l'ordre : chaque ville demande d'avoir vécu dans la précédente.
func city_status(id: String) -> Dictionary:
	var cs: Array = DB.cities
	var i := -1
	for k in cs.size():
		if str(cs[k].id) == id:
			i = k
	if i < 0:
		return {}
	var c: Dictionary = cs[i]
	var visited: bool = id in state.city.visited
	var home := str(c.get("home", ""))
	var owned: bool = home in state.properties.owned
	var prev_ok: bool = i == 0 or str(cs[i - 1].id) in state.city.visited or owned
	var lvl_ok := int(state.res.level) >= int(c.level)
	var price := 0.0 if owned else float(DB.prop(home).get("price", 0))
	var money_ok := coins() >= price - 0.001
	var stt := "locked"
	if id == str(state.city.current):
		stt = "current"
	elif visited or owned:
		stt = "visited"
	elif prev_ok and lvl_ok and money_ok:
		stt = "available"
	elif prev_ok:
		stt = "next"
	return {"id": id, "index": i, "state": stt, "level_ok": lvl_ok, "money_ok": money_ok, "prev_ok": prev_ok,
		"price": price, "owned": owned, "level": int(c.level), "home": home,
		"prev": Loc.n(cs[i - 1].name) if i > 0 else ""}


## Prochaine destination : première ville du parcours pas encore visitée.
func next_city() -> String:
	for c in DB.cities:
		if not str(c.id) in state.city.visited and not str(c.get("home", "")) in state.properties.owned:
			return str(c.id)
	return ""


func relocate(city_id: String) -> bool:
	var c := DB.city(city_id)
	if c.is_empty() or int(state.res.level) < int(c.level):
		return false
	if not bool(city_status(city_id).get("prev_ok", false)):
		return false
	var home := str(c.get("home", ""))
	var p := DB.prop(home)
	if p.is_empty():
		return false
	if not home in state.properties.owned:
		if not spend(float(p.price), home):
			return false
		state.properties.owned.append(home)
	if not city_id in state.city.unlocked:
		state.city.unlocked.append(city_id)
	if not city_id in state.city.visited:
		state.city.visited.append(city_id)
	state.city.current = city_id
	state.properties.active = home
	_check_missions()
	city_changed.emit()
	property_changed.emit()
	save_game()
	return true


func travel(id: String) -> bool:
	var c := DB.city(id)
	if c.is_empty() or int(state.res.level) < int(c.level) or id == state.city.current:
		return false
	if not id in state.city.unlocked:
		if not spend(float(c.travel_cost), "travel:" + id):
			return false
		state.city.unlocked.append(id)
	if not id in state.city.visited:
		state.city.visited.append(id)
	state.city.current = id
	_check_missions()
	city_changed.emit()
	save_game()
	return true


# ------------------------------------------------------------------- Toby
func adopt_toby() -> void:
	state.profile.toby_adopted = true
	profile_changed.emit()
	toast.emit(Loc.t("toast_toby_adopted"), "toby")
	save_game()


func pet_toby() -> void:
	if not state.profile.toby_adopted:
		return
	var tb: Dictionary = state.toby
	tb.happiness = minf(100.0, float(tb.happiness) + 8.0)
	tb.boost_until = now() + float(DB.economy.toby_boost_minutes) * 60.0
	bump("toby_pets")
	mark_dirty()


# --------------------------------------------------------------- missions
func _ensure_daily() -> void:
	var today := Time.get_date_string_from_system(true)
	var m: Dictionary = state.missions
	if m.daily_date == today:
		return
	m.daily_date = today
	var pool: Array = DB.progression.daily_pool.duplicate()
	var r := RandomNumberGenerator.new()
	r.seed = hash(today + str(state.trend_seed))
	for i in range(pool.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	m.daily = []
	m.daily_base = {}
	for i in mini(3, pool.size()):
		m.daily.append(pool[i].id)
		m.daily_base[pool[i].id] = counter(pool[i].counter)


# ------------------------------------------------- parcours de carrière
## Chapitres → missions principales ordonnées. Une mission est « faite » dès que son
## compteur réel atteint la cible : rien n'est jamais à refaire après une mise à jour.
var _story_cache: Array = []
var _story_frame := -1


func story_chapters() -> Array:
	var f := Engine.get_process_frames()
	if f == _story_frame and not _story_cache.is_empty():
		return _story_cache
	var out: Array = []
	var cur_ch := -1
	var chapters: Array = DB.progression.get("story", [])
	for i in chapters.size():
		var ch: Dictionary = chapters[i]
		var ms: Array = []
		var done_n := 0
		for m in ch.missions:
			var v := _mission_view(m, "main")
			v["goto"] = str(m.get("goto", "none"))
			v["hint"] = Loc.n(m.get("hint", {}))
			v["level"] = int(m.get("level", 0))
			v["chapter"] = i
			if v.claimed:
				v.done = true      # déjà accomplie avant une mise à jour : jamais à refaire
			if v.done:
				v["state"] = "done"
				done_n += 1
			elif cur_ch == -1 or cur_ch == i:
				v["state"] = "current" if cur_ch == -1 else "todo"
				cur_ch = i
			else:
				v["state"] = "locked"
			ms.append(v)
		var cid := "chapter:" + str(ch.id)
		out.append({"id": str(ch.id), "index": i, "name": Loc.n(ch.name), "icon": str(ch.get("icon", "mission")),
			"missions": ms, "done": done_n, "total": ms.size(), "complete": done_n == ms.size(),
			"reward": ch.get("reward", {}), "claimed": cid in state.missions.claimed, "claim_id": cid,
			"state": "done" if done_n == ms.size() else ("current" if cur_ch == i else ("locked" if cur_ch != -1 and i > cur_ch else "current"))})
	_story_cache = out
	_story_frame = f
	return out


## Mission principale en cours (ou {} si la carrière est terminée).
func current_main() -> Dictionary:
	for ch in story_chapters():
		for mv in ch.missions:
			if mv.state == "current":
				return mv
	return {}


func current_chapter() -> Dictionary:
	var chs := story_chapters()
	for ch in chs:
		if not ch.complete:
			return ch
	return chs.back() if not chs.is_empty() else {}


func mission_list() -> Array:
	## Missions actives : principale (parcours), secondaires (2), quotidiennes (3).
	var out: Array = []
	var claimed: Array = state.missions.claimed
	# missions principales terminées à réclamer, puis la mission en cours
	for ch in story_chapters():
		for mv in ch.missions:
			if mv.state == "done" and not mv.claimed:
				out.append(mv)
		if ch.complete and not ch.claimed:
			out.append({"id": ch.claim_id, "kind": "main", "title": Loc.t("ms_chapter_done", {"c": ch.name}), "progress": 1.0, "target": 1.0,
				"done": true, "claimed": false, "reward": ch.reward, "goto": "none", "hint": "", "state": "done", "chapter": ch.index})
	var cm := current_main()
	if not cm.is_empty():
		out.append(cm)
	var story_keys := {}
	for ch in DB.progression.get("story", []):
		for m in ch.missions:
			story_keys[str(m.counter) + ":" + str(m.target)] = true
	var n := 0
	for m in DB.progression.career:
		if not m.id in claimed and not story_keys.has(str(m.counter) + ":" + str(m.target)):
			out.append(_mission_view(m, "career"))
			n += 1
			if n >= 2:
				break
	_ensure_daily()
	for id in state.missions.daily:
		var key: String = "daily:" + state.missions.daily_date + ":" + id
		var d := DB.daily(id)
		var mv := _mission_view(d, "daily")
		mv.id = key
		mv.progress = counter(d.counter) - float(state.missions.daily_base.get(id, 0))
		mv.done = mv.progress >= float(d.target)
		mv.claimed = key in claimed
		var lvl := int(state.res.level)
		mv.reward = {"coins": round((80 + lvl * 35) * float(d.get("reward_mult", 1.0))), "xp": 10 + lvl * 2}
		out.append(mv)
	return out


func _mission_view(m: Dictionary, kind: String) -> Dictionary:
	var fav := ""
	if not state.profile.creator_types.is_empty():
		fav = Loc.n(DB.cat(state.profile.creator_types[0]).get("name", {}))
	var prog := counter(m.counter)
	return {"id": m.id, "kind": kind, "title": Loc.n(m.title).replace("{fav}", fav), "progress": prog,
		"target": float(m.target), "done": prog >= float(m.target), "claimed": m.id in state.missions.claimed,
		"reward": m.get("reward", {})}


func claim_mission(id: String) -> bool:
	if id in state.missions.claimed:
		return false     # jamais deux fois la même récompense
	_story_frame = -1
	for mv in mission_list():
		if mv.id == id and mv.done:
			state.missions.claimed.append(id)
			_story_frame = -1
			give_coins(float(mv.reward.get("coins", 0)))
			add_xp(float(mv.reward.get("xp", 0)))
			Sfx.play("chime")
			save_game()
			return true
	return false


func _check_missions() -> void:
	for mv in mission_list():
		if mv.done and not mv.claimed:
			mission_ready.emit(mv.id)


# ------------------------------------------------------- trophées & suivi
func _after_progress() -> void:
	_grow_comments()
	for tr in DB.progression.trophies:
		if float(state.res.subs) >= float(tr.subs) and not tr.id in state.trophies:
			state.trophies.append(tr.id)
			state.trophy_dates[tr.id] = now()
			give_coins(float(tr.reward))
			trophy_unlocked.emit(tr.id)
	_record_history()
	_check_missions()


func _record_history() -> void:
	var h: Array = state.stats.history
	var t := now()
	var interval := float(DB.economy.history_interval_s)
	if h.is_empty() or t - float(h[-1][0]) >= interval:
		h.append([t, float(state.res.subs), float(state.res.views_total), float(state.res.revenue_total)])
		var mx := int(DB.economy.history_max)
		if h.size() > mx:
			# sous-échantillonne la moitié la plus ancienne
			var half := h.size() / 2
			var old: Array = []
			for i in range(0, half, 2):
				old.append(h[i])
			state.stats.history = old + h.slice(half)


# ------------------------------------------------------------------ profil
func set_profile(key: String, value) -> void:
	state.profile[key] = value
	if key in ["avatar", "room_style", "color_primary", "color_accent", "toby_adopted"]:
		profile_changed.emit()
	mark_dirty()


func finish_onboarding() -> void:
	state.profile.onboarding_done = true
	state.last_seen = now()
	_ensure_daily()
	save_game()


func apply_settings() -> void:
	Sfx.apply_settings(state.settings)
	Loc.set_lang(state.settings.lang)
	mark_dirty()


func dream_progress() -> Dictionary:
	var d := DB.dream(state.profile.get("dream", ""))
	if d.is_empty():
		return {}
	var g: Dictionary = d.goal
	var v := counter(g.stat)
	return {"name": Loc.n(d.name), "value": v, "target": float(g.target), "ratio": clampf(v / float(g.target), 0.0, 1.0), "icon": d.icon}
