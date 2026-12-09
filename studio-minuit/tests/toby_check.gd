extends Node3D
## Gros plan de Toby sous l'éclairage du studio (outil de vérification visuelle).
## SHOT=chemin.png godot --rendering-method mobile res://tests/toby_check.tscn

func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#6E5A9E")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#CFC4F0")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.4
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 0.9
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.05
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.06
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor_m.mesh = pm
	floor_m.material_override = MK.mat(Color("#B98A5F"))
	add_child(floor_m)
	var accs := ["harness_vest", "harness_vest", "harness_vest"]
	for k in 3:
		var t := Toby.new()
		add_child(t)
		t.build(accs[k], Color("#FF62D0"))
		t.position = Vector3(-1.1 + k * 1.1, 0, 0)
		t.rotation_degrees.y = [-35.0, 0.0, 90.0][k]
		t.scale = Vector3.ONE * 1.5
		t.play("idle")
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 34
	cam.position = Vector3(0, 1.25, 3.4)
	cam.look_at(Vector3(0, 0.45, 0))
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var p := OS.get_environment("SHOT")
	get_viewport().get_texture().get_image().save_png(p if p != "" else "user://toby.png")
	get_tree().quit()
