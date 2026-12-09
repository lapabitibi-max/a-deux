extends Node
## Planche des 9 trophées 3D (mur des trophées / déblocage).
## SHOT=chemin.png godot --rendering-method mobile res://tests/trophy_check.tscn

func _ready() -> void:
	Game.paused_sim = true
	Game.state = Game.default_state()
	await get_tree().process_frame
	var list: Array = []
	for t in DB.progression.trophies:
		var tr := TextureRect.new()
		list.append(tr)
		GearShot.request("trophy", str(t.id), tr)
	for i in 600:
		await get_tree().process_frame
		var done := true
		for tr in list:
			if tr.texture == null:
				done = false
		if done:
			break
	var cw := 240
	var ch := 280
	var img := Image.create(cw * 9, ch, false, Image.FORMAT_RGBA8)
	img.fill(Color("#2E3E70"))
	for x in list.size():
		var t: Texture2D = list[x].texture
		if t:
			var im := t.get_image()
			im.convert(Image.FORMAT_RGBA8)
			img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(x * cw, 0))
	var p := OS.get_environment("SHOT")
	img.save_png(p if p != "" else "user://trophies.png")
	print("TROPHY_CHECK ok")
	get_tree().quit()
