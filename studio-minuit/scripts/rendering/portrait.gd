class_name Portrait
extends SubViewport
## Petit studio photo hors écran : rend l'avatar (et Toby) une seule fois dans une texture.
## Sert au portrait du HUD, à l'avatar de la chaîne et aux miniatures de vidéos (vraies scènes 3D).

var avatar: Avatar
var toby: Toby
var cam: Camera3D
var env: Environment
var _stage: Node3D
var _busy := false
static var shared_head: Texture2D     # portrait de l'avatar partagé (HUD, chaîne, profil)


func _init(sz := Vector2i(256, 256)) -> void:
	size = sz
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	_stage = Node3D.new()
	add_child(_stage)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#D9CCFF")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.4
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 28, 0)
	key.light_energy = 1.05
	add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 1.8, -1.2)
	rim.light_color = Color("#FF62D0")
	rim.light_energy = 2.0
	rim.omni_range = 4.0
	add_child(rim)
	cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.current = true


func _clear() -> void:
	for c in _stage.get_children():
		c.free()
	avatar = null
	toby = null


## Portrait tête + épaules (fond transparent).
func head(av: Dictionary) -> void:
	_clear()
	transparent_bg = true
	avatar = Avatar.new()
	_stage.add_child(avatar)
	avatar.build(av)
	cam.fov = 30
	cam.position = Vector3(0.28, 1.28, 2.3)
	cam.look_at(Vector3(0, 1.12, 0))
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Scène de miniature : avatar + Toby devant un fond coloré, pose selon la vidéo.
func scene(av: Dictionary, bg: Color, accent: Color, pose := "wave", with_toby := true, toby_acc := "bandana", seed := 0) -> void:
	_clear()
	transparent_bg = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	var back := MK.node(_stage, "Back")
	MK.add(back, MK.rounded_box(Vector3(6, 3.2, 0.1), 0.05), MK.mat(bg.darkened(0.15), "soft"), Vector3(0, 1.4, -1.2))
	for i in 5:
		var x := -2.2 + i * 1.1
		MK.add(back, MK.rounded_box(Vector3(0.5, 0.9 + (seed + i * 7) % 4 * 0.35, 0.06), 0.04), MK.mat(bg.darkened(0.35), "soft"), Vector3(x, 0.5, -1.1))
	MK.add(back, MK.torus_mesh(0.34, 0.4, 32, 8), MK.mat(accent, "glow", 2.2), Vector3(1.0 if seed % 2 == 0 else -1.0, 1.75, -1.0), Vector3(90, 0, 0), Vector3.ONE, false)
	MK.add(back, MK.rounded_box(Vector3(3.6, 0.05, 0.05), 0.02), MK.mat(accent.lightened(0.2), "glow", 2.0), Vector3(0, 2.6, -1.1), Vector3.ZERO, Vector3.ONE, false)
	avatar = Avatar.new()
	_stage.add_child(avatar)
	avatar.build(av)
	avatar.position = Vector3(-0.25 if with_toby else 0.0, 0, 0)
	avatar.rotation_degrees.y = 12
	avatar.play(pose)
	if avatar.ap and avatar.ap.has_animation(pose):
		avatar.ap.seek(minf(0.45, avatar.ap.get_animation(pose).length * 0.4), true)
	if with_toby:
		toby = Toby.new()
		_stage.add_child(toby)
		toby.build(toby_acc, accent)
		toby.position = Vector3(0.5, 0.0, 0.75)
		toby.rotation_degrees.y = -20
		toby.scale = Vector3.ONE * 1.15
		toby.play("wag")
	cam.fov = 34
	cam.position = Vector3(0.15, 1.2, 3.4)
	cam.look_at(Vector3(0.1, 0.92, 0))
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Rend et renvoie une copie figée (la scène peut ensuite resservir).
func snapshot() -> ImageTexture:
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_texture().get_image()
	return ImageTexture.create_from_image(img)
