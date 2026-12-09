extends Node
## Tests automatisés (sans affichage) : simulation, économie, hors ligne,
## sauvegarde (atomique, secours, somme de contrôle, migration, export/import),
## missions (récompense unique), localisation.
## Lancement : godot --headless res://tests/unit_tests.tscn
## Code de sortie 0 si tout passe, 1 sinon.

var passed := 0
var failed := 0
const DIR := "user://unit_tmp"


func _ready() -> void:
	Game.save_dir = DIR
	Game.paused_sim = true
	_clean()
	for m in get_method_list():
		var n: String = m.name
		if n.begins_with("test_"):
			Game.state = Game.default_state()
			Game.state.profile.onboarding_done = true
			Game.state.profile.pseudo = "Nova"
			call(n)
	_clean()
	print("UNIT_TESTS %d réussis, %d échoués" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  ÉCHEC : ", what)


func _clean() -> void:
	var d := DirAccess.open(DIR)
	if d:
		for f in d.get_files():
			d.remove(f)


func _draft(cat := "gaming", fmt := "video") -> Dictionary:
	return {"format": fmt, "category": cat, "topic": "", "title": "Mon super test", "toby": false,
		"thumb": {"bg": "#A83CFF", "style": 0, "icon": "star", "text": "", "fg": "#FFFFFF", "toby": false, "score": 0.6}}


# ------------------------------------------------------------ simulation
func test_views_monotonic_and_bounded() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var v := Sim.make_video(Game.state, _draft(), 1000.0, rng)
	var prev := -1.0
	var mono := true
	for h in [0, 0.1, 1, 6, 24, 72, 24 * 30, 24 * 90]:
		var x := Sim.views_at(v, 1000.0 + h * 3600.0)
		if x < prev:
			mono = false
		prev = x
	ok(mono, "les vues d'une vidéo ne diminuent jamais")
	ok(Sim.views_at(v, 500.0) <= Sim.views_at(v, 1000.0) + 0.001, "aucune vue avant la publication")
	ok(Sim.views_at(v, 1000.0 + 3650 * 86400.0) == Sim.views_at(v, 1000.0 + 365 * 86400.0), "la traîne s'arrête (pas de croissance infinie)")


func test_advance_is_path_independent() -> void:
	# avancer en 1 fois ou en 50 petits pas donne le même résultat (modèle analytique)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var a := Game.default_state()
	var t0 := 10000.0
	for i in 4:
		a.videos.append(Sim.make_video(a, _draft(), t0 + i * 600.0, rng))
	var b := a.duplicate(true)
	Sim.advance(a, t0 + 86400.0, true)
	for k in 50:
		Sim.advance(b, t0 + 86400.0 * (k + 1) / 50.0, true)
	ok(absf(float(a.res.views_total) - float(b.res.views_total)) < 0.01, "vues identiques quel que soit le découpage")
	ok(absf(float(a.pending_coins) - float(b.pending_coins)) < 0.01, "revenus identiques quel que soit le découpage")


func test_trends_deterministic() -> void:
	var t := 1_700_000_000.0
	var a := Sim.trends(Game.state, t)
	var b := Sim.trends(Game.state, t + 60.0)
	ok(str(a) == str(b), "mêmes tendances dans une même période de 6 h")
	ok(Sim.trend_epoch(t) == Sim.trend_epoch(t + 60.0), "même époque de tendance")
	ok(Sim.trend_end(t) > t, "fin de tendance dans le futur")


func test_quality_bounds() -> void:
	var ex := Sim.expected(Game.state, _draft(), Game.now())
	ok(float(ex.quality) > 0.0 and float(ex.quality) <= 1.5, "qualité dans un intervalle raisonnable")
	ok(float(ex.potential) > 0.0, "potentiel de vues positif")
	ok(Sim.title_quality("") < Sim.title_quality("Ma chambre-studio en 24 h"), "un vrai titre vaut mieux qu'un titre vide")
	ok(Sim.title_quality("TOUT EN MAJUSCULES POUR CRIER") < Sim.title_quality("Tout en minuscules pour parler"), "les majuscules sont pénalisées")


# ------------------------------------------------------------ hors ligne
func test_offline_cap_and_clock() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := Game.default_state()
	var t0 := 1_000_000.0
	st.videos.append(Sim.make_video(st, _draft(), t0, rng))
	st.last_seen = t0
	var s1 := st.duplicate(true)
	var r1 := Sim.offline(s1, t0 + 48 * 3600.0)
	ok(r1.capped, "48 h d'absence : gains plafonnés")
	var s2 := st.duplicate(true)
	Sim.advance(s2, t0 + float(r1.cap_h) * 3600.0, true)
	ok(absf(float(s1.pending_coins) - float(s2.pending_coins)) < 0.01, "pièces hors ligne = pièces gagnées jusqu'au plafond seulement")
	ok(float(s1.res.views_total) >= float(s2.res.views_total), "les vues continuent après le plafond")
	var s3 := st.duplicate(true)
	var r3 := Sim.offline(s3, t0 - 3600.0)
	ok(r3.clock_issue and float(s3.pending_coins) == 0.0, "horloge reculée : aucun gain, aucune pénalité")
	ok(float(r1.cap_h) <= Sim.E("offline_max_h", 24), "plafond hors ligne borné")


# ------------------------------------------------------------ économie
func test_spend_never_negative() -> void:
	Game.state.res.coins = 100.0
	ok(not Game.spend(150.0, "test"), "achat refusé sans assez de pièces")
	ok(float(Game.state.res.coins) == 100.0, "solde inchangé après refus")
	ok(Game.spend(60.0, "test"), "achat accepté")
	ok(float(Game.state.res.coins) == 40.0, "solde débité exactement")


func test_gear_purchase_and_upgrade() -> void:
	Game.state.res.coins = 100000.0
	Game.state.res.level = 50
	var before := str(Game.state.gear.camera)
	ok(Game.buy_next_gear("camera"), "achat du modèle suivant")
	ok(str(Game.state.gear.camera) != before, "le matériel installé change")
	var tier := Game.gear_tier("camera")
	var c1 := Sim.upgrade_cost(tier, 1)
	var c2 := Sim.upgrade_cost(tier, 2)
	ok(c2 > c1, "le coût d'amélioration augmente")
	var q0: float = Sim.gear_quality(Game.state).total
	ok(Game.upgrade_gear("camera"), "amélioration acceptée")
	ok(float(Sim.gear_quality(Game.state).total) >= q0, "l'amélioration ne réduit jamais la qualité")
	Game.state.res.level = 1
	Game.state.res.coins = 1e12
	var locked := DB.next_tier("camera", str(Game.state.gear.camera))
	if not locked.is_empty() and int(locked.level) > 1:
		ok(not Game.buy_next_gear("camera"), "matériel verrouillé par le niveau")


func test_publish_flow() -> void:
	Game.start_production(_draft())
	ok(Game.production_stage() == "film", "la production commence par le tournage")
	ok(Game.publish().is_empty(), "impossible de publier avant la fin")
	var p: Dictionary = Game.state.production
	p.start = Game.now() - float(p.film) - float(p.edit) - 1.0
	ok(Game.production_stage() == "ready", "production terminée")
	var v := Game.publish()
	ok(not v.is_empty(), "publication réussie")
	ok(Game.state.videos.size() == 1 and not Game.is_producing(), "vidéo ajoutée, production libérée")
	ok(Game.counter("videos_published") == 1.0, "compteur de vidéos publiées")
	ok(v.comments.size() >= 3, "commentaires initiaux générés")


# ------------------------------------------------------------ missions
func test_mission_claim_once() -> void:
	Game.state.stats.counters["videos_published"] = 1
	var coins0 := float(Game.state.res.coins)
	ok(Game.claim_mission("tuto_create"), "récompense obtenue une fois")
	var coins1 := float(Game.state.res.coins)
	ok(coins1 > coins0, "pièces créditées")
	ok(not Game.claim_mission("tuto_create"), "deuxième réclamation refusée")
	ok(float(Game.state.res.coins) == coins1, "aucune récompense en double")
	ok(not Game.claim_mission("tuto_subs10"), "mission non terminée : refus")


func test_trophies_unlock_once() -> void:
	Game.state.res.subs = 150.0
	Game._after_progress()
	var n := (Game.state.trophies as Array).size()
	Game._after_progress()
	ok(n >= 2 and (Game.state.trophies as Array).size() == n, "trophées débloqués une seule fois")


# ------------------------------------------------------------ sauvegarde
func test_save_roundtrip() -> void:
	Game.state.res.coins = 1234.5
	Game.state.profile.channel_name = "Planète Nova"
	ok(SaveManager.save(Game.state, DIR) == OK, "sauvegarde écrite")
	var r := SaveManager.load_state(DIR)
	ok(r.status == "ok", "relecture OK")
	ok(float(r.state.res.coins) == 1234.5 and r.state.profile.channel_name == "Planète Nova", "données identiques")
	ok(not FileAccess.file_exists(SaveManager.path(DIR) + ".tmp"), "pas de fichier temporaire résiduel")


func test_save_corruption_uses_backup() -> void:
	Game.state.res.coins = 10.0
	SaveManager.save(Game.state, DIR)
	Game.state.res.coins = 20.0
	SaveManager.save(Game.state, DIR)   # 20 dans le principal, 10 dans la copie
	var f := FileAccess.open(SaveManager.path(DIR), FileAccess.WRITE)
	f.store_string("{\"format\":\"studio-minuit-save\",\"payload\":\"{}\",\"checksum\":\"faux\"}")
	f.close()
	var r := SaveManager.load_state(DIR)
	ok(r.status == "restored_backup", "fichier altéré détecté, copie de secours utilisée")
	ok(r.state != null and float(r.state.res.coins) == 10.0, "copie de secours chargée")


func test_save_migration_v0() -> void:
	var f := FileAccess.open(SaveManager.path(DIR), FileAccess.WRITE)
	f.store_string(JSON.stringify({"money": 500, "followers": 42, "views": 9000, "name": "Ancienne chaîne"}))
	f.close()
	var r := SaveManager.load_state(DIR)
	ok(r.status == "ok" and int(r.state.version) == SaveManager.VERSION, "ancien format migré")
	ok(float(r.state.res.coins) == 500.0 and float(r.state.res.subs) == 42.0, "valeurs conservées par la migration")
	var st: Dictionary = r.state
	Game._fill_defaults(st, Game.default_state())
	ok(st.has("gear") and st.has("settings") and st.profile.has("avatar"), "champs manquants complétés")


func test_export_import() -> void:
	Game.state.res.coins = 777.0
	var txt := SaveManager.export_text(Game.state)
	var back = SaveManager.import_text(txt)
	ok(back != null and float(back.res.coins) == 777.0, "export puis import identiques")
	ok(SaveManager.import_text("n'importe quoi") == null, "texte invalide refusé")
	ok(SaveManager.import_text(txt.replace("777", "999999")) == null, "texte modifié refusé (somme de contrôle)")


# ------------------------------------------------------------ localisation
func test_localisation() -> void:
	var miss := 0
	for k in Loc.strings:
		var e: Dictionary = Loc.strings[k]
		if str(e.get("fr", "")) == "" or str(e.get("en", "")) == "":
			miss += 1
	ok(miss == 0, "toutes les clés ont FR et EN")
	var old := Loc.lang
	Loc.lang = "fr"
	ok(Loc.num(1240000) == "1,24 M", "format FR : 1,24 M")
	ok(Loc.group(42580) == "42 580", "séparateur FR")
	Loc.lang = "en"
	ok(Loc.num(1240000) == "1.24M", "format EN : 1.24M")
	ok(Loc.t("cine_go") == "Start my adventure", "traduction EN")
	Loc.lang = "fr"
	ok(Loc.t("cine_final") == "Toute grande carrière commence par une première vidéo. La tienne commence maintenant !", "message final exact")
	ok(Loc.t("cine_go") == "Commencer mon aventure", "bouton final exact")
	Loc.lang = old


func test_names_are_safe() -> void:
	var OB = load("res://scripts/ui/onboarding.gd")
	ok(OB.clean_name("Planète Nova").ok, "nom normal accepté")
	ok(not OB.clean_name("www.monsite.com").ok, "lien refusé")
	ok(not OB.clean_name("moi@mail.com").ok, "adresse refusée")
	ok(not OB.clean_name("Nova 5145551234").ok, "numéro refusé")
	ok(not OB.clean_name("a").ok, "trop court refusé")


# ------------------------------------------------------------ V3 : carrière
func test_live_rewards() -> void:
	var st: Dictionary = Game.state
	st.res.level = 4
	ok(not Biz.live_ready(st, 1000.0), "direct verrouillé avant le niveau 5")
	st.res.level = 6
	st.res.subs = 2000.0
	ok(Biz.live_ready(st, 1000.0), "direct disponible au niveau 6")
	var v_low := Biz.live_viewers(st, 0.1, 1.0)
	var v_high := Biz.live_viewers(st, 1.0, 1.0)
	ok(v_high > v_low and v_low > 0.0, "l'ambiance augmente les spectateurs")
	var subs0 := float(st.res.subs)
	var r := Biz.live_finish(st, 120.0, 0.6, 50.0, 1000.0)
	ok(float(st.res.subs) == subs0 + float(r.subs) and float(r.subs) > 0.0, "abonnés du direct ajoutés")
	ok(float(r.coins) >= 50.0, "dons comptés")
	ok(not Biz.live_ready(st, 1500.0) and Biz.live_ready(st, 1000.0 + Biz.LIVE_COOLDOWN_S + 1.0), "délai entre deux directs")


func test_sponsor_flow() -> void:
	var st: Dictionary = Game.state
	st.res.level = 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Biz.refresh_offers(st, 5000.0, rng)
	var b := Biz.ensure(st)
	ok(b.offers.size() >= 1, "une offre de commandite arrive")
	var o: Dictionary = b.offers[0]
	ok(Biz.accept_offer(st, str(o.id), 5000.0), "offre acceptée")
	ok(not b.sponsor.is_empty() and b.offers.find(o) == -1, "contrat actif")
	var coins0 := Game.coins()
	for i in int(o.count):
		Game._biz_on_publish({"category": o.cat, "quality": 0.95})
	ok(b.sponsor.is_empty() and Game.coins() == coins0 + float(o.reward), "contrat rempli et payé une seule fois")
	Game._biz_on_publish({"category": o.cat, "quality": 0.95})
	ok(Game.coins() == coins0 + float(o.reward), "pas de double paiement")


func test_collab_flow() -> void:
	var st: Dictionary = Game.state
	st.res.level = 9
	var cr: Dictionary = DB.community.creators[0]
	ok(Biz.collab_ready(st, str(cr.id), 100.0), "collab possible")
	var r := Biz.propose_collab(st, cr, 100.0, 0.0)
	ok(r.ok and str(Biz.ensure(st).partner) == str(cr.id), "collab acceptée")
	ok(not Biz.collab_ready(st, str(cr.id), 200.0), "délai avant une nouvelle demande")
	var subs0 := float(st.res.subs)
	Game._biz_on_publish({"category": "vlog", "quality": 0.7})
	ok(float(st.res.subs) > subs0 and str(Biz.ensure(st).partner) == "", "vidéo commune : abonnés en plus, collab consommée")


func test_staff_never_negative() -> void:
	var st: Dictionary = Game.state
	st.res.level = 12
	st.res.coins = 5000.0
	Game.fake_now = 10000.0
	ok(Game.hire("editor"), "embauche")
	ok(float(st.res.coins) == 5000.0 - float(Biz.ROLES.editor.hire), "coût d'embauche débité")
	var t0 := Sim.production_times(st, "video", 10000.0)
	ok(float(t0.edit) < Sim.E("base_edit_s") / Sim.prod_speed(st, 10000.0) + 0.001, "montage accéléré")
	st.res.coins = 10.0
	Biz.pay_salaries(st, 10000.0 + 10.0 * 3600.0)
	ok(float(st.res.coins) >= 0.0 and not Biz.active(st, "editor"), "jamais de solde négatif : équipe en pause")
	Game.fake_now = -1.0


func test_economy_no_runaway() -> void:
	# boucle abonnés -> vues -> abonnés : la conversion ne vise que les non-abonnés
	var st: Dictionary = Game.state
	st.res.subs = 1000000.0
	var ex := Sim.expected(st, {"category": "gaming", "format": "video"}, 1000.0)
	ok(float(ex.new_share) < 0.2, "les abonnés existants ne se réabonnent pas")


func test_biz_save_roundtrip() -> void:
	Biz.ensure(Game.state).rel["luna"] = 55.0
	Game.save_game()
	Game.state = {}
	Game.load_game()
	ok(float(Biz.ensure(Game.state).rel.get("luna", 0)) == 55.0, "carrière conservée dans la sauvegarde")


func test_extreme_numbers_safe() -> void:
	Loc.set_lang("fr")
	ok(Loc.num(9223372036854775807.0).length() < 12, "num int64 max lisible")
	ok(not Loc.num(1e30).contains("922"), "num 1e30 sans débordement")
	ok(Loc.num(1500.0) == "1,5 k", "num 1,5 k")
	ok(Loc.num(2.3e9) == "2,3 G", "num 2,3 G")
	ok(Loc.num(1.2e12) == "1,2 T", "num 1,2 T")
	ok(Loc.num(INF) == "0" and Loc.num(NAN) == "0", "num inf/nan")
	Game.state.res.coins = 1e40
	Game.state.res.subs = -5.0
	Game.state.pending_coins = NAN
	Game.sanitize()
	ok(Game.coins() <= Game.MAX_SAFE, "coins plafonnées")
	ok(float(Game.state.res.subs) == 0.0, "abonnés négatifs corrigés")
	ok(float(Game.state.pending_coins) == 0.0, "nan corrigé")
	Game.give_coins(1e40)
	ok(Game.coins() <= Game.MAX_SAFE, "give_coins plafonné")
	Loc.set_lang("en")
	ok(Loc.num(2.3e9) == "2.3B", "num en B")
	Loc.set_lang("fr")


func test_relocate_keeps_toby_and_gear() -> void:
	Game.state.profile.toby_adopted = true
	Game.state.res.level = 7
	Game.state.res.coins = 1e6
	var gear_before: Dictionary = Game.state.gear.duplicate()
	ok(Game.relocate("chambly"), "emménager à Chambly")
	ok(Game.state.properties.active == "cozy_room", "logement de Chambly actif")
	ok(Game.state.profile.toby_adopted, "Toby toujours là")
	ok(Game.state.gear == gear_before, "matériel conservé")
	ok(not Game.relocate("los_angeles"), "ville verrouillée refusée")


func test_story_chapters_and_path() -> void:
	Game._story_frame = -1
	var chs: Array = Game.story_chapters()
	ok(chs.size() == 9, "9 chapitres d'histoire")
	var cur: Dictionary = Game.current_main()
	ok(not cur.is_empty() and int(cur.get("chapter", -1)) >= 0, "une mission principale en cours")
	ok(str(chs[0].state) == "current", "chapitre 1 en cours au départ")
	ok(str(chs[1].state) == "locked", "chapitre 2 verrouillé au départ")
	var has_main := false
	for mv in Game.mission_list():
		if mv.kind == "main":
			has_main = true
	ok(has_main, "la liste de missions montre la mission principale")
	# parcours des villes
	ok(str(Game.city_status("nova_bay").state) == "current", "Nova Bay = ville actuelle")
	ok(str(Game.city_status("chambly").state) == "next", "Chambly = prochaine destination")
	ok(str(Game.city_status("los_angeles").state) == "locked", "Los Angeles verrouillée")
	ok(Game.next_city() == "chambly", "prochaine ville = Chambly")
	# on ne peut pas sauter d'étape même avec niveau et argent
	Game.state.res.level = 99
	Game.state.res.coins = 1e12
	ok(not bool(Game.city_status("los_angeles").prev_ok), "étape précédente requise")
	ok(not Game.relocate("los_angeles"), "pas de saut direct vers Los Angeles")


func test_room_plans_and_layout() -> void:
	# V5 : chaque logement a un plan dessiné : pièces distinctes, sans chevauchement, dans les murs,
	# et toutes les pièces restent atteignables à pied (portes libres)
	var room := Room.new()
	add_child(room)
	var keep := str(Game.state.properties.active)
	var keep_prof: Dictionary = Game.state.profile.duplicate(true)
	# conditions les plus chargées : trois objets de créateur, panier de Toby, enseigne
	Game.state.profile.creator_types = ["gaming", "music", "vlog"]
	Game.state.profile.toby_adopted = true
	Game.state.profile.channel_name = "Studio Minuit"
	for hp in DB.properties:
		var home := str(hp.id)
		if RoomPlan._def(home).is_empty():
			continue
		var lay: Dictionary = hp.get("layout", {})
		var W := float(lay.get("w", 10.0))
		var D := float(lay.get("d", 10.0))
		var pl := RoomPlan.plan(home, W, D)
		var zs: Array = pl.zones
		ok(zs.size() >= 3, "plan avec plusieurs pièces : " + home)
		for i in zs.size():
			var r: Rect2 = zs[i].rect
			ok(r.position.x >= -W / 2.0 - 0.01 and r.end.x <= W / 2.0 + 0.01 and r.position.y >= -D / 2.0 - 0.01 and r.end.y <= D / 2.0 + 0.01, "pièce dans les murs : " + home)
			for j in range(i + 1, zs.size()):
				ok(not r.grow(-0.01).intersects((zs[j].rect as Rect2).grow(-0.01)), "pièces sans chevauchement : " + home)
		Game.state.properties.active = home
		room.build(Game.state)
		var from := room._cell(room.nearest_free(room.spot("center").pos))
		for z in room.zones:
			var to := room._cell(room.nearest_free(z.center))
			ok(room.astar.get_id_path(from, to).size() > 0, "pièce atteignable : %s / %s" % [home, z.id])
		for sid in ["desk", "film", "door", "bed", "trophies", "plant", "toby_bed", "camera"]:
			var to2 := room._cell(room.nearest_free(room.spot(sid).pos))
			ok(room.astar.get_id_path(from, to2).size() > 0, "point atteignable : %s / %s" % [home, sid])
	# réaménagement : la disposition sauvegardée est réappliquée à la reconstruction
	Game.state.properties.active = "modern_apartment"
	room.build(Game.state)
	ok(room.zones.size() == 5, "5 pièces à Montréal")
	ok(room.inner_walls.size() >= 3, "cloisons de la salle de bain")
	ok(room.movables.size() >= 5, "meubles déplaçables recensés")
	var bed: Node3D = null
	for n in room.movables:
		if Room.key_of(n) == "Bed#0":
			bed = n
	ok(bed != null, "lit déplaçable")
	var d := room.layout_dict()
	d["Bed#0"] = [0.5, 0.5, 90]
	Game.state["layouts"] = {room.layout_key(): d}
	room.build(Game.state)
	for n in room.movables:
		if Room.key_of(n) == "Bed#0":
			bed = n
	ok(absf(bed.position.x - 0.5) < 0.01 and absf(bed.position.z - 0.5) < 0.01 and roundi(bed.rotation_degrees.y) == 90, "disposition réappliquée")
	ok((room.spot("bed").pos as Vector3).distance_to(bed.position) < 1.6, "le point « lit » suit le lit")
	var obs := room.obstacles(bed)
	var desk: Node3D = null
	for ch in room.get_children():
		if ch.has_meta("bn") and str(ch.get_meta("bn")) == "Desk":
			desk = ch
	bed.position = Vector3(desk.position.x, 0, desk.position.z + 0.5)
	ok(not room.can_place(bed, obs), "le lit ne peut pas traverser le bureau")
	bed.position = Vector3(10.0, 0, 0.0)
	ok(not room.can_place(bed, obs), "le lit ne peut pas sortir du logement")
	Game.state["layouts"] = {}
	Game.state.properties.active = keep
	Game.state.profile = keep_prof
	room.queue_free()


func test_trophy_dates_and_models() -> void:
	# date d'obtention enregistrée au déblocage, conservée à la sauvegarde
	Game.fake_now = 1765000000.0
	Game.state.res.subs = 150.0
	Game._after_progress()
	ok("tr_100" in Game.state.trophies, "trophée bronze débloqué à 150 abonnés")
	ok(float(Game.state.trophy_dates.get("tr_100", 0)) == 1765000000.0, "date du trophée enregistrée")
	Game.save_game()
	Game.state = {}
	Game.load_game()
	ok(float(Game.state.trophy_dates.get("tr_10", 0)) == 1765000000.0, "date conservée après rechargement")
	# ancienne sauvegarde sans dates : le champ est recréé vide, sans erreur
	Game.state.erase("trophy_dates")
	Game.save_game()
	Game.state = {}
	Game.load_game()
	ok(Game.state.trophy_dates is Dictionary, "trophy_dates recréé pour une ancienne sauvegarde")
	Loc.set_lang("fr")
	ok(Loc.date(1765000000.0).ends_with("2025"), "date courte lisible")
	# un modèle 3D distinct par palier
	var root := Node3D.new()
	var counts := {}
	for t in DB.progression.trophies:
		var n := TrophyModel.build(root, str(t.tier), Color(str(t.color)))
		counts[str(t.tier)] = n.get_child_count()
	ok(counts.size() == 9, "9 paliers de trophées modélisés")
	root.free()
	Game.fake_now = -1.0


func test_soundscape_by_city() -> void:
	Sfx.soundscape("london", "day")
	ok(Sfx.soundscape_layers() == ["city", "rain"], "Londres : circulation + pluie")
	Sfx.soundscape("nova_bay", "night")
	ok(Sfx.soundscape_layers() == ["night", "waves"], "Nova Bay la nuit : grillons + vagues")
	Sfx.soundscape("los_angeles", "day")
	ok(Sfx.soundscape_layers() == ["birds", ""], "Los Angeles le jour : oiseaux")
	var missing := 0
	for c in DB.cities:
		ok(Sfx.CITY_AMB.has(str(c.id)), "paysage sonore défini pour " + str(c.id))
		for l in Sfx.CITY_AMB.get(str(c.id), []):
			if str(l) != "" and not ResourceLoader.exists(Sfx.AMB_DIR + "amb_%s.ogg" % str(l)):
				missing += 1
	ok(missing == 0 and ResourceLoader.exists(Sfx.AMB_DIR + "amb_night.ogg"), "fichiers d'ambiance présents")
	ok(ResourceLoader.exists("res://assets/audio/sfx/toby_pant.wav") and ResourceLoader.exists("res://assets/audio/sfx/toby_snore.wav"), "sons de Toby présents")
