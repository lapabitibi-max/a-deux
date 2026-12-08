extends Node3D
# Vérification visuelle : personnage + Toby (poses), rendu Mobile.
func _ready():
	var cam := Camera3D.new(); cam.position = Vector3(0.0, 1.2, 3.6); add_child(cam); cam.fov = 40
	var cs := OS.get_environment("CAM")
	if cs != "":
		var q := cs.split(",")
		cam.position = Vector3(float(q[0]), float(q[1]), float(q[2]))
		cam.look_at(Vector3(float(q[3]), float(q[4]), float(q[5])))
		if q.size() > 6: cam.fov = float(q[6])
	else:
		cam.position = Vector3(0.0, 1.3, 5.2); cam.look_at(Vector3(0, 0.6, 0))
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 25, 0); l.shadow_enabled = true; l.light_energy = 1.1; add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#38236A"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#B9A6F0"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; add_child(env)
	MK.box(self, Vector3(5, 0.1, 5), Color("#C98A5B"), Vector3(0, -0.05, 0), 0.04)
	var poses = OS.get_environment("POSES").split(",")
	var av := Avatar.new(); add_child(av)
	var d = Game.default_avatar()
	for kv in OS.get_environment("AV").split(";"):
		if kv.contains("="):
			var p = kv.split("="); d[p[0]] = int(p[1]) if p[1].is_valid_int() else p[1]
	av.build(d); av.position = Vector3(-0.5, 0, 0); av.rotation_degrees.y = 15
	var tb := Toby.new(); add_child(tb); tb.build(); tb.position = Vector3(0.6, 0, 0.3); tb.rotation_degrees.y = -30
	av.play(poses[0]); tb.play(poses[1] if poses.size() > 1 else "idle")
	await get_tree().create_timer(float(OS.get_environment("WAIT") if OS.get_environment("WAIT") != "" else "0.6")).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("SHOT"))
	get_tree().quit()
