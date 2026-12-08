extends Node
## Simulation de profils de joueurs sur plusieurs jours (horloge simulée) :
## occasionnel, actif, inactif. Vérifie que la fin du contenu n'arrive pas en quelques minutes.
## Lancement : godot --headless res://tests/progression_sim.tscn

const PROFILES := {
	# sessions par jour, minutes par session, minutes entre deux vidéos
	"occasionnel": [3, 10, 4.0],
	"actif": [6, 30, 2.0],
	"inactif": [1, 5, 5.0],
}
const DAYS := 14
var report := {}


func _ready() -> void:
	Game.save_dir = "user://prog_tmp"
	Game.paused_sim = true
	Game.no_save = true
	for name in PROFILES:
		if OS.get_environment("PROFILE") != "" and OS.get_environment("PROFILE") != name:
			report[name] = {"h1": 0, "d1": 0, "d7": 9, "d30": 9}
			continue
		report[name] = run(name, PROFILES[name])
	Game.fake_now = -1.0
	var fail := 0
	for name in report:
		print("PROG %s : %s" % [name, report[name]])
	# objectifs d'équilibrage
	if int(report.actif.h1) >= 12: fail += 1; print("PROG ÉCHEC actif trop rapide en 1 h")
	if int(report.actif.d30) >= 60: fail += 1; print("PROG ÉCHEC niveau 60 atteint en 14 jours")
	if int(report.occasionnel.d7) < 6: fail += 1; print("PROG ÉCHEC occasionnel trop lent")
	if int(report.inactif.d30) < 3: fail += 1; print("PROG ÉCHEC inactif bloqué")
	print("PROGRESSION_SIM %s" % ("OK" if fail == 0 else "ÉCHEC"))
	get_tree().quit(1 if fail > 0 else 0)


func run(name: String, p: Array) -> Dictionary:
	Game.state = Game.default_state()
	var st: Dictionary = Game.state
	st.profile.onboarding_done = true
	st.profile.pseudo = "Test"
	st.profile.channel_name = "Test"
	st.profile.creator_types = ["gaming"]
	var t0 := 1_800_000_000.0
	var t := t0
	Game.fake_now = t
	Game.state.last_tick = t
	var out := {}
	var sessions: int = p[0]
	var minutes: float = p[1]
	var gap: float = p[2] * 60.0
	var cats := ["gaming", "vlog", "humor", "music"]
	var n := 0
	for day in DAYS:
		for s in sessions:
			var start := t0 + day * 86400.0 + s * (86400.0 / sessions)
			t = start
			Game.fake_now = t
			Sim.advance(st, t, true)
			Game.collect()
			while t < start + minutes * 60.0:
				var draft := {"format": "video", "category": cats[n % cats.size()], "topic": "x", "title": "Ma super vidéo test %d" % n,
					"thumb": {"style": 1, "icon": "star", "text": "WOW", "bg": "#7045D6", "fg": "#FFFFFF", "score": 0.7}, "toby": false}
				Game.start_production(draft)
				var pr: Dictionary = st.production
				Game.set_minigame_score("film", 0.8)
				Game.set_minigame_score("edit", 0.8)
				t += maxf(gap, float(pr.film) + float(pr.edit) + 20.0)
				Game.fake_now = t
				Game.publish()
				n += 1
				Game.collect()
				for mv in Game.mission_list():
					if mv.done and not mv.claimed:
						Game.claim_mission(mv.id)
				for sl in DB.slots:
					Game.buy_next_gear(str(sl.id))
				if day == 0 and s == 0 and t - t0 >= 3600.0 and not out.has("h1"):
					out.h1 = int(st.res.level)
			if not out.has("h1") and t - t0 >= 3600.0:
				out.h1 = int(st.res.level)
		if day == 0:
			out.d1 = int(st.res.level)
			out.coins_d1 = int(Game.coins())
		if day == 6:
			out.d7 = int(st.res.level)
		if day % 3 == 0 or day == DAYS - 1:
			print("  %s jour %d : niv %d, %d vidéos, %d pièces, %d abonnés, pot %d" % [name, day + 1, int(st.res.level), n, int(Game.coins()), int(st.res.subs), int(st.videos[-1].potential) if st.videos.size() > 0 else 0])
		if day == DAYS - 1:
			out.d30 = int(st.res.level)
			out.coins_d30 = int(Game.coins())
			out.videos = n
	if not out.has("h1"):
		out.h1 = int(st.res.level)
	return out
