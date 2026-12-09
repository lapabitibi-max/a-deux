extends Node
## Outil de mise au point : carte ASCII de la navigation d'un logement (HOME=...).

func _ready() -> void:
	var home := OS.get_environment("HOME_ID")
	Game.state.properties.active = home
	Game.state.profile.creator_types = ["gaming", "music", "vlog"]
	Game.state.profile.toby_adopted = true
	Game.state.profile.channel_name = "Studio Minuit"
	var room := Room.new()
	add_child(room)
	room.build(Game.state)
	var sz := room.astar.region.size
	var marks := {}
	var k := 0
	for z in room.zones:
		marks[room._cell(room.nearest_free(z.center))] = "ABCDEFGHIJKLMNOP"[k]
		print("%s = %s" % ["ABCDEFGHIJKLMNOP"[k], z.id])
		k += 1
	marks[room._cell(room.nearest_free(room.spot("center").pos))] = "@"
	marks[room._cell(room.spot("door").pos)] = "D"
	var hdr := "    "
	for x in sz.x:
		hdr += str(int(x * 0.25) % 10) if x % 4 == 0 else " "
	print(hdr)
	for y in sz.y:
		var line := "%4.1f" % (y * 0.25)
		for x in sz.x:
			var c := Vector2i(x, y)
			if marks.has(c):
				line += marks[c]
			else:
				line += "#" if room.astar.is_point_solid(c) else "."
		print(line)
	get_tree().quit()
