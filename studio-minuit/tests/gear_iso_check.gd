extends Node
## Planche de tous les rendus isolés du matériel (page Matériel).
## SHOT=chemin.png godot --rendering-method mobile res://tests/gear_iso_check.tscn

func _ready() -> void:
	Game.paused_sim = true
	Game.state = Game.default_state()
	await get_tree().process_frame
	var rows: Array = []
	for s in DB.slots:
		var row: Array = []
		for t in s.tiers:
			var tr := TextureRect.new()
			row.append(tr)
			GearShot.request("iso:" + str(s.id), str(t.id), tr)
		rows.append(row)
	for i in 600:
		await get_tree().process_frame
		var done := true
		for row in rows:
			for tr in row:
				if tr.texture == null:
					done = false
		if done:
			break
	var cw := 340
	var ch := 280
	var img := Image.create(cw * 9, ch * rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color("#FFF5E5"))
	for y in rows.size():
		for x in (rows[y] as Array).size():
			var t: Texture2D = rows[y][x].texture
			if t:
				var im := t.get_image()
				im.convert(Image.FORMAT_RGBA8)
				img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(x * cw, y * ch))
	var p := OS.get_environment("SHOT")
	img.save_png(p if p != "" else "user://gear_iso.png")
	print("GEAR_ISO ok")
	get_tree().quit()
