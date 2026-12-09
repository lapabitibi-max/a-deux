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
		"herringbone":
			# vrai parquet à chevrons : lames 4:1 alternées à angle droit (pavage en escalier)
			img.fill(base.darkened(0.3))
			var w := 16
			var k := 4
			# domaine fondamental du pavage sur l'image 256 px (raccord parfait, aucun recouvrement)
			for b in 2:
				for t in 16:
					var ox := (t + b * k) * w
					var oy := (t - b * k) * w
					var sh1 := (_h(b * 31 + t, 7, 3) - 0.5) * 0.2
					var sh2 := (_h(b * 31 + t, 11, 5) - 0.5) * 0.2
					_plank(img, ox, oy, k * w, w, base, sh1, true)
					_plank(img, ox + k * w, oy + w - k * w, w, k * w, base, sh2, false)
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


## Vue par la fenêtre, propre à la ville : ciel selon l'heure, relief
## (mer, montagnes), bâtiments aux couleurs de la ville, monument et météo.
const WIN_STYLE := {
	"nova_bay": ["low", "sea"], "chambly": ["low", "river"], "montreal": ["mid", "mount"],
	"toronto": ["tower", "sea"], "paris": ["haus", ""], "seoul": ["tower", "mount"],
	"new_york": ["tower", ""], "sydney": ["mid", "sea"], "miami": ["mid", "sea"],
	"london": ["mid", ""], "dubai": ["tower", ""], "tokyo": ["tower", ""],
	"los_angeles": ["low", "mount"],
}


static func window_view(phase: String, seed := 1, city := "") -> ImageTexture:
	var key := "win|%s|%d|%s" % [phase, seed, city]
	if _cache.has(key):
		return _cache[key]
	var W := 192
	var H := 192
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var th: Dictionary = CityEnv.T.get(city, {})
	var ws: Array = WIN_STYLE.get(city, ["mid", ""])
	var top: Color
	var bot: Color
	var shade: Color
	var lit: float
	match phase:
		"day":
			top = Color("#6FB6FF"); bot = Color("#D6ECFF"); shade = Color("#B9D4F0"); lit = 0.0
		"sunset":
			top = Color("#4A5AA8"); bot = Color("#FFAE7A"); shade = Color("#7A5A86"); lit = 0.3
		_:
			top = Color("#0C1636"); bot = Color("#2A3A72"); shade = Color("#141E44"); lit = 0.55
	for y in H:
		var c := top.lerp(bot, float(y) / H)
		for x in W:
			img.set_pixel(x, y, c)
	# astres et nuages
	if phase == "night":
		for i in 60:
			img.set_pixel(int(_h(i, 1, seed) * W), int(_h(i, 2, seed) * H * 0.5), Color(1, 1, 1).lerp(Color("#FFE9A8"), _h(i, 3, seed)))
		_disc(img, 150, 30, 10, Color("#FFF3D0"))
	elif phase == "sunset":
		_disc(img, 60, 112, 16, Color("#FFC07A"))
	else:
		for i in 4:
			var cx := int(_h(i, 4, seed) * W)
			var cy := 18 + int(_h(i, 5, seed) * 40)
			for y in range(-7, 8):
				for x in range(-24, 25):
					if (x * x) / 576.0 + (y * y) / 49.0 <= 1.0:
						img.set_pixel(posmod(cx + x, W), clampi(cy + y, 0, H - 1), Color(1, 1, 1).lerp(top, 0.12))
	var ground := H - 8
	# relief : montagnes ou mer
	if ws[1] == "mount":
		var mc := Color(str(th.get("mountains", "#7E9A8E"))).lerp(shade, 0.45 if phase == "day" else 0.7)
		for k in 4:
			var px := int(_h(k, 11, seed) * W)
			var ph := 50 + int(_h(k, 12, seed) * 35)
			_tri(img, px, 150 - ph, 60 + int(_h(k, 13, seed) * 30), 150, mc.lightened(0.04 * k))
			if city == "montreal" or city == "seoul":
				_tri(img, px, 150 - ph, 14, 150 - ph + 12, Color(1, 1, 1).lerp(mc, 0.25 if phase == "day" else 0.6))
	if ws[1] in ["sea", "river"]:
		var sea := Color("#4FA7D9") if phase == "day" else (Color("#C9796A") if phase == "sunset" else Color("#1A2A5C"))
		var y0 := 150 if ws[1] == "sea" else 168
		for y in range(y0, H):
			for x in W:
				var c := sea.lerp(sea.darkened(0.25), float(y - y0) / maxf(1.0, H - y0))
				if (x + y * 3 + seed) % 23 == 0:
					c = c.lightened(0.35)
				img.set_pixel(x, y, c)
		ground = y0
	# monument (une fenêtre sur deux)
	var lm := str(th.get("lm", ""))
	if seed % 2 == 0 and lm != "":
		_landmark(img, lm, 120 + int(_h(seed, 14, 3) * 40), ground, phase, shade)
	# bâtiments aux couleurs de la ville
	var pal: Array = th.get("pal", ["#8C9BC8", "#A9B4D6", "#7C88B5"])
	var style := str(ws[0])
	var fade := 0.12 if phase == "day" else (0.4 if phase == "sunset" else 0.68)
	var x := -int(_h(seed, 15, 1) * 12)
	var b := 0
	var leave: bool = str(ws[1]) == "sea" and city != "toronto"
	while x < W:
		var bw := 16 + int(_h(b, 6, seed) * 22)
		var bh := 0
		match style:
			"tower": bh = 70 + int(_h(b, 8, seed) * 80)
			"low": bh = 22 + int(_h(b, 8, seed) * 26)
			"haus": bh = 44 + int(_h(b, 8, seed) * 14)
			_: bh = 40 + int(_h(b, 8, seed) * 45)
		if leave and _h(b, 9, seed) < 0.45:
			x += bw + 6
			b += 1
			continue
		var col := Color(str(pal[(b + seed) % pal.size()])).lerp(shade, fade)
		var y0 := ground - bh
		for y in range(maxi(y0, 0), ground):
			for xx in range(maxi(x, 0), mini(x + bw, W)):
				var c := col
				var wx := (xx - x) % 6
				var wy := (y - y0) % 9
				if wx >= 2 and wx <= 3 and wy >= 3 and wy <= 6 and xx - x > 1 and xx - x < bw - 2 and y > y0 + 4:
					c = Color("#FFD88A") if _h(xx / 6 + b * 3, y / 9, seed) < lit else col.darkened(0.18)
				img.set_pixel(xx, y, c)
		# toits : pentes (maisons), zinc gris (Paris), antennes (tours)
		var roof := Color(str(th.get("roof", "#9A5A4A"))).lerp(shade, fade)
		if style == "low":
			_tri(img, x + bw / 2, y0 - 10, bw + 4, y0, roof)
		elif style == "haus":
			for y in range(y0 - 7, y0):
				for xx in range(maxi(x + (y0 - y) / 2, 0), mini(x + bw - (y0 - y) / 2, W)):
					img.set_pixel(xx, y, Color("#7D8696").lerp(shade, fade))
		elif style == "tower" and _h(b, 10, seed) < 0.4:
			for y in range(y0 - 10, y0):
				if x + bw / 2 >= 0 and x + bw / 2 < W and y >= 0:
					img.set_pixel(x + bw / 2, y, col.darkened(0.3))
		x += bw + 2
		b += 1
	# sol
	for y in range(ground, H):
		if ws[1] in ["sea", "river"] and y >= ground:
			break
		for xx in W:
			img.set_pixel(xx, y, Color(str(th.get("g", "#7A9A6A"))).lerp(shade, fade))
	# météo
	var weather := str(th.get("wx", ""))
	if weather == "rain":
		for i in 140:
			var rx := int(_h(i, 21, seed) * W)
			var ry := int(_h(i, 22, seed) * H)
			for k in 7:
				var px := rx + k / 3
				if px < W and ry + k < H:
					img.set_pixel(px, ry + k, img.get_pixel(px, ry + k).lerp(Color(0.85, 0.9, 1.0), 0.45))
	elif weather == "snow":
		for i in 120:
			var sx := int(_h(i, 23, seed) * (W - 2))
			var sy := int(_h(i, 24, seed) * (H - 2))
			for k in 4:
				img.set_pixel(sx + k % 2, sy + k / 2, Color(1, 1, 1, 1))
	return _done(key, img)


static func _disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x * x + y * y <= r * r and cx + x >= 0 and cx + x < img.get_width() and cy + y >= 0 and cy + y < img.get_height():
				img.set_pixel(cx + x, cy + y, c)


## Triangle isocèle plein : sommet (cx, ty), base de largeur w à la ligne by.
static func _tri(img: Image, cx: int, ty: int, w: int, by: int, c: Color) -> void:
	var h := maxi(1, by - ty)
	for y in range(maxi(ty, 0), mini(by, img.get_height())):
		var hw := int(float(y - ty) / h * w / 2.0)
		for x in range(maxi(cx - hw, 0), mini(cx + hw + 1, img.get_width())):
			img.set_pixel(x, y, c)


static func _rect(img: Image, x0: int, y0: int, w: int, h: int, c: Color) -> void:
	for y in range(maxi(y0, 0), mini(y0 + h, img.get_height())):
		for x in range(maxi(x0, 0), mini(x0 + w, img.get_width())):
			img.set_pixel(x, y, c)


## Silhouette simplifiée du monument de la ville (vue lointaine).
static func _landmark(img: Image, lm: String, cx: int, g: int, phase: String, shade: Color) -> void:
	var f := 0.1 if phase == "day" else (0.4 if phase == "sunset" else 0.65)
	var dark := Color("#3B4256").lerp(shade, f * 0.5)
	var glow := Color("#FFE08A")
	match lm:
		"lighthouse":
			for y in range(g - 62, g):
				var hw := 3 + int(float(y - (g - 62)) / 62.0 * 3.0)
				var band := ((y - g) / 9) % 2 == 0
				_rect(img, cx - hw, y, hw * 2, 1, (Color("#E8434F") if band else Color("#F7F2EA")).lerp(shade, f))
			_rect(img, cx - 5, g - 70, 10, 8, dark)
			_disc(img, cx, g - 66, 3, glow if phase != "day" else Color("#FFF3C4"))
		"fort":
			_rect(img, cx - 30, g - 22, 60, 22, Color("#B9A68A").lerp(shade, f))
			for k in 7:
				_rect(img, cx - 30 + k * 9, g - 27, 5, 5, Color("#B9A68A").lerp(shade, f))
			_rect(img, cx - 36, g - 34, 12, 34, Color("#A8957A").lerp(shade, f))
			_tri(img, cx - 30, g - 46, 16, g - 34, Color("#7A4A3A").lerp(shade, f))
		"dome":
			var dc := Color("#D9E2EE").lerp(shade, f)
			for y in range(-26, 1):
				for x in range(-26, 27):
					if x * x + y * y <= 676:
						var line := (x + 26) % 7 == 0 or (y + 26) % 7 == 0
						img.set_pixel(clampi(cx + x, 0, 191), clampi(g + y, 0, 191), dark if line else dc)
		"tower", "namsan":
			_rect(img, cx - 2, g - 120, 4, 120, Color("#C9CCD8").lerp(shade, f))
			_rect(img, cx - 8, g - 92, 16, 8, Color("#B0B4C4").lerp(shade, f))
			_rect(img, cx - 1, g - 140, 2, 20, dark)
			if phase != "day":
				_disc(img, cx, g - 140, 2, Color("#FF5A6E"))
		"iron_tower", "tokyo_tower":
			var ic := Color("#6B4A3A").lerp(shade, f)
			for y in range(g - 104, g):
				var t := float(g - y) / 104.0
				var hw := int(lerpf(24.0, 1.5, pow(t, 0.55)))
				img.set_pixel(clampi(cx - hw, 0, 191), y, ic)
				img.set_pixel(clampi(cx - hw + 1, 0, 191), y, ic)
				img.set_pixel(clampi(cx + hw, 0, 191), y, ic)
				img.set_pixel(clampi(cx + hw - 1, 0, 191), y, ic)
				if y == g - 30 or y == g - 62 or (y > g - 12 and abs(y - (g - 6)) < 1):
					_rect(img, cx - hw, y, hw * 2, 3, ic)
		"skyline":
			var sc := Color("#8E8A86").lerp(shade, f)
			_rect(img, cx - 13, g - 96, 26, 96, sc)
			_rect(img, cx - 8, g - 116, 16, 20, sc)
			_rect(img, cx - 4, g - 130, 8, 14, sc)
			_rect(img, cx - 1, g - 146, 2, 16, dark)
		"sails":
			for k in 3:
				var bx := cx - 26 + k * 18
				for y in range(g - 38 + k * 4, g):
					var t := float(y - (g - 38 + k * 4)) / 38.0
					_rect(img, bx, y, int(6 + t * 16), 1, Color("#F7F4EE").lerp(shade, f * 0.6))
		"palm", "hills":
			for k in 2:
				var px := cx - 20 + k * 34
				for y in range(g - 56, g):
					img.set_pixel(clampi(px + int(sin(float(y) * 0.05) * 3), 0, 191), y, Color("#7A5A3A").lerp(shade, f))
				for a in 6:
					var ang := -PI + a * PI / 5.0
					for r in 16:
						var xx := px + int(cos(ang) * r)
						var yy := g - 56 + int(sin(ang) * r * 0.5 + r * r * 0.02)
						if xx >= 0 and xx < 192 and yy >= 0 and yy < 192:
							img.set_pixel(xx, yy, Color("#3E8A4E").lerp(shade, f))
		"clock":
			var cc := Color("#C9B07A").lerp(shade, f)
			_rect(img, cx - 8, g - 96, 16, 96, cc)
			_tri(img, cx, g - 122, 18, g - 96, Color("#5A5A6A").lerp(shade, f))
			_disc(img, cx, g - 84, 5, Color("#FFF5E5") if phase == "day" else glow)
		"spire":
			for k in 6:
				var w := 22 - k * 3
				_rect(img, cx - w / 2, g - (k + 1) * 26, w, 26, Color("#C9D3E0").lerp(shade, f))
			_rect(img, cx - 1, g - 176, 2, 20, Color("#C9D3E0").lerp(shade, f))
		"pagoda":
			var pc := Color("#C8413A").lerp(shade, f)
			for k in 5:
				var w := 40 - k * 6
				var yb := g - k * 16
				_rect(img, cx - w / 2 + 4, yb - 12, w - 8, 12, pc)
				_rect(img, cx - w / 2 - 2, yb - 15, w + 4, 3, Color("#3A2E3A").lerp(shade, f))
			_rect(img, cx - 1, g - 96, 2, 16, dark)
		_:
			pass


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


## Lame de parquet (avec joint, nuance et fil du bois), dessinée en boucle sur l'image.
static func _plank(img: Image, x0: int, y0: int, w: int, h: int, base: Color, shade: float, horiz: bool) -> void:
	var S := img.get_width()
	var c0 := base.lightened(shade) if shade > 0.0 else base.darkened(-shade)
	for yy in h:
		for xx in w:
			var c := c0
			var along := xx if horiz else yy
			var across := yy if horiz else xx
			c = c.darkened(0.035 + sin(along * 0.21 + across * 1.7 + shade * 40.0) * 0.03)
			if xx == 0 or yy == 0:
				c = base.darkened(0.34)
			elif xx == w - 1 or yy == h - 1:
				c = c.lightened(0.06)
			img.set_pixel(posmod(x0 + xx, S), posmod(y0 + yy, S), c)


## Fil du bois continu (mobilier), sans joints de lames.
static func grain_tex(base: Color) -> ImageTexture:
	var key := "grain|%s" % base.to_html()
	if _cache.has(key):
		return _cache[key]
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var nz := FastNoiseLite.new()
	nz.seed = 3
	nz.frequency = 0.03
	for y in S:
		for x in S:
			var v := nz.get_noise_2d(x * 0.25, y * 2.0)
			var ring := sin((y + v * 22.0) * 0.45) * 0.5 + 0.5
			var c := base.darkened(0.02 + ring * 0.07)
			img.set_pixel(x, y, c)
	return _done(key, img)


## Tissage fin (lin, coton, velours) : texture douce sans damier.
static func weave_tex(base: Color, strength := 1.0) -> ImageTexture:
	var key := "weave|%s|%.2f" % [base.to_html(), strength]
	if _cache.has(key):
		return _cache[key]
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var t := ((x % 4) < 2) != ((y % 4) < 2)
			var v := (0.025 if t else -0.02) * strength + (_h(x, y, 13) - 0.5) * 0.04 * strength
			img.set_pixel(x, y, base.lightened(v) if v > 0 else base.darkened(-v))
	return _done(key, img)


## Tapis : "persian" (bordure + médaillon), "stripes", "jute" (tressé), "geo" (motif art déco).
static func rug_tex(kind: String, a: Color, b: Color, c: Color, round := false) -> ImageTexture:
	var key := "rug|%s|%s|%s|%s|%s" % [kind, a.to_html(), b.to_html(), c.to_html(), round]
	if _cache.has(key):
		return _cache[key]
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var col := a
			var u := float(x) / S - 0.5
			var v := float(y) / S - 0.5
			match kind:
				"persian":
					var e := minf(minf(x, S - 1 - x), minf(y, S - 1 - y))
					if e < 6:
						col = b
					elif e < 9:
						col = c
					elif e < 16:
						col = b.lerp(a, 0.35) if (x + y) % 8 < 4 else b
					elif e < 18:
						col = c
					else:
						var d := absf(u) + absf(v)
						if d < 0.16:
							col = c
						elif d < 0.2:
							col = b
						elif int((u * 6.0 + 10.0)) % 2 == int((v * 6.0 + 10.0)) % 2 and d > 0.24:
							col = a.lerp(b, 0.25)
				"stripes":
					col = a
					if (y / 10) % 3 == 0:
						col = b
					if y % 30 < 2:
						col = c
					if x < 4 or x > S - 5:
						col = col.darkened(0.15)
				"jute":
					var r := sqrt(u * u + v * v)
					col = a.darkened(0.04 + 0.06 * (0.5 + 0.5 * sin(r * 140.0)))
					if r > 0.46:
						col = b
				"geo":
					var e2 := minf(minf(x, S - 1 - x), minf(y, S - 1 - y))
					col = a
					if e2 < 5:
						col = b
					elif e2 < 7:
						col = c
					elif (int(absf(u) * 40.0) + int(absf(v) * 40.0)) % 6 == 0:
						col = c
			col = col.darkened((_h(x, y, 29) - 0.5) * 0.05)
			if round:
				var rr := sqrt(u * u + v * v)
				if rr > 0.495:
					col.a = 0.0
				elif rr > 0.46:
					col = b
			img.set_pixel(x, y, col)
	return _done(key, img)


## Carrelage : "checker" (noir et blanc), "subway" (métro), "square" (grands carreaux), "hex".
static func tile_tex(kind: String, a: Color, b: Color) -> ImageTexture:
	var key := "tile2|%s|%s|%s" % [kind, a.to_html(), b.to_html()]
	if _cache.has(key):
		return _cache[key]
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var col := a
			match kind:
				"checker":
					col = a if ((x / 16) + (y / 16)) % 2 == 0 else b
					if x % 16 == 0 or y % 16 == 0:
						col = col.lerp(Color(0.6, 0.6, 0.6), 0.4)
				"subway":
					var row := y / 16
					var off := 16 if row % 2 == 1 else 0
					col = a.lightened((_h((x + off) / 32, row, 4) - 0.5) * 0.06)
					if y % 16 == 0 or (x + off) % 32 == 0:
						col = b
				"square":
					col = a.lightened((_h(x / 32, y / 32, 6) - 0.5) * 0.05)
					if x % 32 == 0 or y % 32 == 0:
						col = b
				"hex":
					var row2 := y / 14
					var off2 := 8 if row2 % 2 == 1 else 0
					col = a.lightened((_h((x + off2) / 16, row2, 8) - 0.5) * 0.1)
					if y % 14 == 0 or (x + off2) % 16 == 0:
						col = b
			img.set_pixel(x, y, col)
	return _done(key, img)
