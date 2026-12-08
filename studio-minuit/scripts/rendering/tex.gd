class_name Tex
extends RefCounted
## Textures procédurales (générées au lancement, mises en cache) : sols, murs,
## vue par la fenêtre (jour / coucher / nuit), écrans d'ordinateur.
## Aucune image externe : tout est calculé ici, donc libre de droits.

static var _cache := {}


static func _done(key: String, img: Image) -> ImageTexture:
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func _h(x: int, y: int, s: int) -> float:
	# bruit déterministe simple (0..1)
	var n := (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 1000) / 1000.0


## Sol : "wood", "wood_light", "wood_dark", "tile", "concrete", "marble", "glow".
static func floor_tex(kind: String, base: Color, accent := Color("#A83CFF")) -> ImageTexture:
	var key := "floor|%s|%s|%s" % [kind, base.to_html(), accent.to_html()]
	if _cache.has(key):
		return _cache[key]
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	match kind:
		"wood", "wood_light", "wood_dark":
			var ph := 32
			for row in S / ph:
				var shade := (_h(row, 1, 7) - 0.5) * 0.12
				var off := int(_h(row, 2, 7) * S)
				for y in ph:
					for x in S:
						var c := base.lightened(shade) if shade > 0 else base.darkened(-shade)
						var grain := sin((x + off) * 0.09 + y * 0.6 + row) * 0.025
						c = c.darkened(0.04 + grain)
						if y == 0 or y == ph - 1:
							c = base.darkened(0.32)
						if (x + off) % 192 == 0:
							c = base.darkened(0.28)
						img.set_pixel(x, row * ph + y, c)
		"tile":
			var tsz := 64
			for y in S:
				for x in S:
					var c := base
					var tx := x / tsz
					var ty := y / tsz
					c = c.lightened((_h(tx, ty, 3) - 0.5) * 0.08)
					if x % tsz < 2 or y % tsz < 2:
						c = base.darkened(0.22)
					img.set_pixel(x, y, c)
		"marble":
			var nz := FastNoiseLite.new()
			nz.seed = 11
			nz.frequency = 0.012
			nz.fractal_octaves = 4
			for y in S:
				for x in S:
					var v := nz.get_noise_2d(x, y)
					var vein := 1.0 - clampf(abs(sin((x * 0.6 + y * 0.35) * 0.05 + v * 6.0)) * 4.0, 0.0, 1.0)
					var c := base.lerp(base.darkened(0.25), vein * 0.6)
					if x % 128 < 1 or y % 128 < 1:
						c = c.darkened(0.12)
					img.set_pixel(x, y, c)
		"concrete":
			var nz := FastNoiseLite.new()
			nz.seed = 5
			nz.frequency = 0.05
			for y in S:
				for x in S:
					var v := nz.get_noise_2d(x, y) * 0.07 + (_h(x, y, 9) - 0.5) * 0.05
					img.set_pixel(x, y, base.lightened(v) if v > 0 else base.darkened(-v))
		"glow":
			for y in S:
				for x in S:
					var c := base
					var gx: int = min(x % 64, 64 - x % 64)
					var gy: int = min(y % 64, 64 - y % 64)
					var g: int = min(gx, gy)
					if g < 3:
						c = c.lerp(accent, 0.85 - g * 0.22)
					img.set_pixel(x, y, c)
		_:
			img.fill(base)
	return _done(key, img)


## Mur : "paint" (uni léger), "stripes", "bricks", "panels".
static func wall_tex(kind: String, base: Color) -> ImageTexture:
	var key := "wall|%s|%s" % [kind, base.to_html()]
	if _cache.has(key):
		return _cache[key]
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	match kind:
		"stripes":
			for y in S:
				for x in S:
					img.set_pixel(x, y, base.lightened(0.05) if (x / 16) % 2 == 0 else base)
		"bricks":
			for y in S:
				for x in S:
					var row := y / 16
					var off := 16 if row % 2 == 1 else 0
					var bx := (x + off) / 32
					var c := base.lightened((_h(bx, row, 4) - 0.5) * 0.14)
					if y % 16 < 2 or (x + off) % 32 < 2:
						c = base.darkened(0.35)
					img.set_pixel(x, y, c)
		"panels":
			for y in S:
				for x in S:
					var c := base
					if x % 64 < 2:
						c = base.darkened(0.15)
					img.set_pixel(x, y, c)
		_:
			for y in S:
				for x in S:
					img.set_pixel(x, y, base.lightened((_h(x, y, 2) - 0.5) * 0.03))
	return _done(key, img)


## Vue par la fenêtre : ville fictive (silhouettes, fenêtres allumées).
## phase : "day", "sunset", "night".
static func window_view(phase: String, seed := 1) -> ImageTexture:
	var key := "win|%s|%d" % [phase, seed]
	if _cache.has(key):
		return _cache[key]
	var W := 192
	var H := 192
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var top: Color
	var bot: Color
	var bld: Color
	var lit: float
	match phase:
		"day":
			top = Color("#6FB6FF"); bot = Color("#CFE8FF"); bld = Color("#8C9BC8"); lit = 0.05
		"sunset":
			top = Color("#5B3FA8"); bot = Color("#FF9E6E"); bld = Color("#4B2F7A"); lit = 0.35
		_:
			top = Color("#120A2E"); bot = Color("#3A1F6B"); bld = Color("#1C1240"); lit = 0.55
	for y in H:
		var c := top.lerp(bot, float(y) / H)
		for x in W:
			img.set_pixel(x, y, c)
	# étoiles ou nuages
	if phase == "night":
		for i in 60:
			var sx := int(_h(i, 1, seed) * W)
			var sy := int(_h(i, 2, seed) * H * 0.55)
			img.set_pixel(sx, sy, Color(1, 1, 1, 1).lerp(Color("#FFE9A8"), _h(i, 3, seed)))
		# lune
		for y in range(-10, 11):
			for x in range(-10, 11):
				if x * x + y * y <= 100:
					img.set_pixel(150 + x, 30 + y, Color("#FFF3D0"))
	elif phase == "day":
		for i in 5:
			var cx := int(_h(i, 4, seed) * W)
			var cy := 20 + int(_h(i, 5, seed) * 50)
			for y in range(-8, 9):
				for x in range(-26, 27):
					if (x * x) / 676.0 + (y * y) / 64.0 <= 1.0:
						var px := posmod(cx + x, W)
						img.set_pixel(px, clampi(cy + y, 0, H - 1), Color(1, 1, 1, 1).lerp(top, 0.15))
	else:
		for y in range(-16, 17):
			for x in range(-16, 17):
				if x * x + y * y <= 256:
					img.set_pixel(60 + x, 120 + y, Color("#FFC07A"))
	# deux rangées de bâtiments (arrière, avant)
	for layer in 2:
		var x := 0
		var b := 0
		var col := bld.lightened(0.12) if layer == 0 else bld
		while x < W:
			var bw := 14 + int(_h(b, 6 + layer, seed) * 26)
			var bh := 50 + int(_h(b, 8 + layer, seed) * (70 if layer == 0 else 60)) - layer * 18
			var y0 := H - bh
			for y in range(y0, H):
				for xx in range(x, min(x + bw, W)):
					var c := col
					var wx := (xx - x) % 6
					var wy := (y - y0) % 8
					if wx >= 2 and wx <= 3 and wy >= 3 and wy <= 5 and xx - x > 1 and xx - x < bw - 2 and y > y0 + 3:
						if _h(xx / 6 + b * 3, y / 8, seed + layer) < lit:
							c = Color("#FFD88A") if phase != "day" else col.lightened(0.25)
						else:
							c = col.darkened(0.15) if phase != "day" else col.lightened(0.12)
					img.set_pixel(xx, y, c)
			x += bw + 2
			b += 1
	return _done(key, img)


## Écran d'ordinateur : interface de montage fictive (timeline colorée).
static func screen_tex(accent: Color, kind := "edit") -> ImageTexture:
	var key := "screen|%s|%s" % [accent.to_html(), kind]
	if _cache.has(key):
		return _cache[key]
	var W := 128
	var H := 80
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color("#141024"))
	# barre du haut
	for x in W:
		for y in 6:
			img.set_pixel(x, y, Color("#2A2148"))
	if kind == "edit":
		# aperçu vidéo
		for y in range(10, 44):
			for x in range(30, 98):
				img.set_pixel(x, y, accent.darkened(0.3).lerp(Color("#FF62D0"), float(y - 10) / 34.0 * 0.5))
		# timeline
		var cols := [accent, Color("#4FE3C1"), Color("#FFD45C"), Color("#FF62D0")]
		for t in 4:
			var y0 := 50 + t * 7
			var x := 6
			var i := 0
			while x < W - 6:
				var w := 10 + int(_h(i, t, 3) * 22)
				for y in range(y0, y0 + 5):
					for xx in range(x, min(x + w, W - 6)):
						img.set_pixel(xx, y, cols[(t + i) % 4])
				x += w + 3
				i += 1
		for y in range(48, H - 2):
			img.set_pixel(64, y, Color.WHITE)
	elif kind == "stats":
		var prev := 70
		for x in range(6, W - 6):
			var v := 70 - int((x - 6) * 0.45 + sin(x * 0.2) * 4.0)
			for y in range(min(prev, v), max(prev, v) + 1):
				img.set_pixel(x, clampi(y, 8, H - 2), Color("#4FE3C1"))
			prev = v
	else:
		for y in range(12, H - 8, 8):
			for x in range(8, 8 + int(_h(y, 1, 2) * 100)):
				img.set_pixel(x, y, Color("#B9A6F0"))
	return _done(key, img)


## Tissu à motif (couverture, tapis) : carreaux doux.
static func fabric_tex(a: Color, b: Color) -> ImageTexture:
	var key := "fab|%s|%s" % [a.to_html(), b.to_html()]
	if _cache.has(key):
		return _cache[key]
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var c := a
			if (x / 8 + y / 8) % 2 == 0:
				c = a.lerp(b, 0.35)
			if x % 16 == 0 or y % 16 == 0:
				c = c.lerp(b, 0.5)
			img.set_pixel(x, y, c)
	return _done(key, img)


## Matériau texturé en projection triplanaire (pas besoin d'UV sur les maillages).
static func tri_mat(tex: Texture2D, scale := 1.0, kind := "matte", emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = 0.75 if kind != "gloss" else 0.3
	m.metallic_specular = 0.25
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if kind == "toon":
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	if emission > 0.0:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = emission
	return m


## Matériau d'image plane (fenêtre, écran) : non éclairé, lumineux.
static func panel_mat(tex: Texture2D, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(energy, energy, energy)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m
