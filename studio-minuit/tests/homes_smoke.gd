extends Node3D
## Construit chaque logement (avec sa ville) une fois, pour détecter les erreurs d'exécution.
func _ready():
	Game.save_dir = "user://test_tmp"
	for c in DB.cities:
		var st := Game.default_state()
		st.profile.onboarding_done = true
		st.profile.toby_adopted = true
		st.properties.active = str(c.get("home", "small_room"))
		st.city.current = str(c.id)
		Game.state = st
		var w := StudioWorld.new()
		add_child(w)
		w.setup(st)
		await get_tree().process_frame
		print("SMOKE ok ", c.id, " ", st.properties.active)
		w.queue_free()
		await get_tree().process_frame
	print("SMOKE done")
	get_tree().quit()
