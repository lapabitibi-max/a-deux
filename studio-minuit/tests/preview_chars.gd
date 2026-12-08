extends Node3D
## Aperçu des personnages (outil de développement) : grille de coiffures + Toby.

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#3A2A5A")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#C8B8F0")
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.4
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var styles: Array = DB.options.avatar.hair
	var n := styles.size()
	for i in n:
		var a := Avatar.new()
		add_child(a)
		a.build({"hair": styles[i], "hair_color": i % 6, "skin": i % 5, "top": ["hoodie", "tshirt", "sweater", "jacket"][i % 4], "eye_shape": ["round", "sparkle", "happy", "round"][i % 4], "hat": OS.get_environment("HAT")})
		a.position = Vector3((i % 7) * 1.0 - 3.0, 0, -(i / 7) * 1.7)
	var accs := ["vest", "harness", "bandana"]
	for k in (0 if OS.get_environment("HAT") != "" else 3):
		var t := Toby.new()
		add_child(t)
		t.build(accs[k], Color("#FF62D0"))
		t.position = Vector3(-1.2 + k * 1.2, 0, 1.6)
		t.rotation_degrees.y = [-30, 0, 30][k]
		t.scale = Vector3.ONE * 1.6
		if k == 1:
			t.play("boop")
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.3, 4.0)
	cam.look_at(Vector3(0, 0.6, 0.6))
	cam.fov = 48
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/preview.png")
	get_tree().quit()
