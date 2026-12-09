extends Node3D
## Capture du studio 3D avec un état configurable par variables d'environnement :
## PROP=id, STYLE=id, GEAR="camera=cam_4k,light=light_ring", TROPHIES="tr_10,tr_100",
## TYPES="gaming,music", PHASE=day|sunset|night, ZOOM=facteur, SHOT=chemin.png
func _ready():
	Game.save_dir = "user://test_tmp"
	var st := Game.default_state()
	st.profile.onboarding_done = true
	st.profile.channel_name = OS.get_environment("CHANNEL") if OS.get_environment("CHANNEL") != "" else "Nova Studio"
	st.profile.toby_adopted = true
	st.profile.room_style = OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "cosy"
	if OS.get_environment("PROP") != "":
		st.properties.active = OS.get_environment("PROP")
		# la ville correspondant au logement (bancs d'essai)
		for c in DB.cities:
			if str(c.get("home", "")) == st.properties.active:
				st.city.current = str(c.id)
	for kv in OS.get_environment("GEAR").split(",", false):
		var p := kv.split("=")
		st.gear[p[0]] = p[1]
	st.trophies = Array(OS.get_environment("TROPHIES").split(",", false))
	st.profile.creator_types = Array(OS.get_environment("TYPES").split(",", false))
	st.settings.ambiance = OS.get_environment("PHASE") if OS.get_environment("PHASE") != "" else "night"
	st.settings.quality = "high"
	Game.state = st
	var w := StudioWorld.new()
	add_child(w)
	w.setup(st)
	w.preview = true
	if OS.get_environment("ZOOM") != "":
		w.rig.zoom_by(float(OS.get_environment("ZOOM")))
	if OS.get_environment("FOCUS") != "":
		w.rig.focus(w.room.spot(OS.get_environment("FOCUS")).pos, 3.5, 0.01)
	# réglages d'exposition à l'essai (TM=agx|filmic|aces, EXPO, TMW, AMB, SUN)
	if OS.get_environment("TM") != "":
		w.env.tonemap_mode = {"agx": Environment.TONE_MAPPER_AGX, "aces": Environment.TONE_MAPPER_ACES, "filmic": Environment.TONE_MAPPER_FILMIC}[OS.get_environment("TM")]
	if OS.get_environment("EXPO") != "":
		w.env.tonemap_exposure = float(OS.get_environment("EXPO"))
	if OS.get_environment("TMW") != "":
		w.env.tonemap_white = float(OS.get_environment("TMW"))
	if OS.get_environment("AMB") != "":
		w.env.ambient_light_energy = float(OS.get_environment("AMB"))
	if OS.get_environment("SUN") != "":
		w.sun.light_energy = float(OS.get_environment("SUN"))
	if OS.get_environment("YAW") != "":
		w.rig.yaw_deg = float(OS.get_environment("YAW"))
	if OS.get_environment("TOP") != "":
		# vue de dessus orthographique (contrôle du plan)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(w.room.W, w.room.D) + 0.8
		add_child(cam)
		cam.global_position = w.room.global_position + Vector3(0, 30, 0)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		cam.make_current()
	w.player.play(OS.get_environment("ANIM") if OS.get_environment("ANIM") != "" else "idle")
	await get_tree().create_timer(float(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 1.0).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
	get_tree().quit()
