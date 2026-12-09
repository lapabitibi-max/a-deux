extends Node
## Planche des vues par la fenêtre : 13 villes × jour / coucher / nuit.
## SHOT=chemin.png godot --headless res://tests/window_check.tscn

func _ready() -> void:
	var cities: Array = []
	for c in DB.cities:
		cities.append(str(c.id))
	var phases := ["day", "sunset", "night"]
	var img := Image.create(192 * cities.size(), 192 * phases.size(), false, Image.FORMAT_RGBA8)
	for x in cities.size():
		for y in phases.size():
			var t := Tex.window_view(phases[y], 2 + (x % 2) * 0, cities[x])
			var im := t.get_image()
			im.convert(Image.FORMAT_RGBA8)
			img.blit_rect(im, Rect2i(0, 0, 192, 192), Vector2i(x * 192, y * 192))
	var p := OS.get_environment("SHOT")
	img.save_png(p if p != "" else "user://windows.png")
	print("WINDOW_CHECK ok ", cities.size())
	get_tree().quit()
