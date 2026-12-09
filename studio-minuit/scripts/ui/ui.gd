class_name UI
extends RefCounted
## Design system de STUDIO MINUIT : palette, typographie et composants
## réutilisables (boutons, cartes, compteurs, barres, puces, icônes)
## avec leurs états (normal, pressé, sélectionné, désactivé, verrouillé).

const NIGHT := Color("#1A2341")
const DEEP := Color("#2A396A")
const VIOLET := Color("#746AD0")
const ELECTRIC := Color("#7D6FF7")
const LAVENDER := Color("#D7CDFF")
const PINK := Color("#FF8EBB")
const CREAM := Color("#FFF5E5")
const WHITE := Color("#FAF8FF")
const GOLD := Color("#FFD45C")
const GREEN := Color("#60D85B")
const TEAL := Color("#65DDE7")
const RED := Color("#FF5A6E")
const INK := Color("#1F294A")
const PANEL := Color("#232F57")
const PANEL_LIGHT := Color("#F3EEFF")

const XS := 20
const S := 24
const M := 28
const L := 34
const XL := 44
const XXL := 60

static var text_scale := 1.0
static var reduced_motion := false
static var _fonts := {}
static var _icons := {}
static var _theme: Theme


static func font(kind := "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path := {
		"body": "res://assets/fonts/nunito-latin-700-normal.woff2",
		"body_bold": "res://assets/fonts/nunito-latin-800-normal.woff2",
		"title": "res://assets/fonts/fredoka-latin-600-normal.woff2",
		"title_bold": "res://assets/fonts/fredoka-latin-700-normal.woff2",
	}.get(kind, "res://assets/fonts/nunito-latin-700-normal.woff2")
	var f: Font = load(path)
	_fonts[kind] = f
	return f


static func icon_tex(name: String) -> Texture2D:
	if _icons.has(name):
		return _icons[name]
	var p := "res://assets/icons/%s.svg" % name
	var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
	_icons[name] = t
	return t


static func theme() -> Theme:
	if _theme:
		return _theme
	var th := Theme.new()
	th.default_font = font("body")
	th.default_font_size = int(M * text_scale)
	th.set_color("font_color", "Label", WHITE)
	th.set_color("font_color", "Button", WHITE)
	th.set_color("font_pressed_color", "Button", WHITE)
	th.set_color("font_hover_color", "Button", WHITE)
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.55))
	th.set_color("font_focus_color", "Button", WHITE)
	th.set_font("font", "Button", font("title"))
	th.set_font_size("font_size", "Button", int(M * text_scale))
	# champ de texte
	var le := flat(Color("#FFFFFF"), 22, Color("#CCC1F5"), 3)
	le.content_margin_left = 22
	le.content_margin_right = 22
	le.content_margin_top = 14
	le.content_margin_bottom = 14
	th.set_stylebox("normal", "LineEdit", le)
	var lef := le.duplicate()
	lef.border_color = PINK
	th.set_stylebox("focus", "LineEdit", lef)
	th.set_color("font_color", "LineEdit", INK)
	th.set_color("font_placeholder_color", "LineEdit", Color("#9A96BC"))
	th.set_color("caret_color", "LineEdit", VIOLET)
	th.set_color("selection_color", "LineEdit", Color(LAVENDER, 0.8))
	th.set_font("font", "LineEdit", font("title"))
	th.set_font_size("font_size", "LineEdit", int(L * text_scale))
	# barres de défilement discrètes
	var sb := flat(Color(1, 1, 1, 0.18), 6)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	th.set_stylebox("grabber", "VScrollBar", sb)
	th.set_stylebox("grabber_highlight", "VScrollBar", sb)
	th.set_stylebox("grabber_pressed", "VScrollBar", sb)
	th.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	th.set_stylebox("scroll", "HScrollBar", StyleBoxEmpty.new())
	th.set_stylebox("grabber", "HScrollBar", StyleBoxEmpty.new())
	# curseur (slider)
	var track := flat(Color(1, 1, 1, 0.22), 10)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	th.set_stylebox("slider", "HSlider", track)
	var fill := flat(PINK, 10)
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	th.set_stylebox("grabber_area", "HSlider", fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := _knob()
	th.set_icon("grabber", "HSlider", knob)
	th.set_icon("grabber_highlight", "HSlider", knob)
	# info-bulles
	var tip := flat(INK, 14)
	tip.content_margin_left = 14
	tip.content_margin_right = 14
	tip.content_margin_top = 8
	tip.content_margin_bottom = 8
	th.set_stylebox("panel", "TooltipPanel", tip)
	_theme = th
	return th


static func _knob() -> Texture2D:
	var img := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 44:
		for x in 44:
			var d := Vector2(x - 21.5, y - 21.5).length()
			if d <= 21.0:
				var c := WHITE if d < 16.5 else PINK
				c.a = clampf(21.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func reset_theme() -> void:
	_theme = null


static func flat(bg: Color, radius := 24, border := Color.TRANSPARENT, border_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.anti_aliasing = true
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	return s


# ------------------------------------------------------------- conteneurs
static func vbox(sep := 16) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


## Grille qui choisit son nombre de colonnes selon sa largeur réelle :
## une colonne sur téléphone (ou Fold 7 plié), plusieurs sur l'écran déplié.
## Se réajuste aussi quand on plie/déplie pendant la partie.
static func responsive_grid(min_col_w: float, max_cols := 2, sep := 16) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 1
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	g.resized.connect(func():
		var c := clampi(int(g.size.x / min_col_w), 1, max_cols)
		if c != g.columns:
			g.columns = c)
	return g


static func hbox(sep := 16) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func margin(l := 24, t := 24, r := 24, b := 24) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	return m


static func spacer(h := 0, v := 0, expand := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(h, v)
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func card(bg := PANEL, radius := 30, pad := 22, border := Color.TRANSPARENT, border_w := 0) -> PanelContainer:
	var p := PanelContainer.new()
	var s := flat(bg, radius, border, border_w)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	s.shadow_color = Color(0.03, 0.05, 0.12, 0.35)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 6)
	p.add_theme_stylebox_override("panel", s)
	return p


# ---------------------------------------------------------------- textes
static func label(text: String, size := M, color := WHITE, kind := "body", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", int(size * text_scale))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, size := XL, color := WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := label(text, size, color, "title_bold", align)
	l.add_theme_color_override("font_outline_color", Color(INK, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	l.add_theme_color_override("font_shadow_color", Color(0.04, 0.08, 0.20, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


static func para(text: String, size := S, color := Color(WHITE, 0.85), align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, size, color, "body", align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func icon(name: String, size := 48) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon_tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# --------------------------------------------------------------- boutons
const STYLES := {
	"primary": [Color("#8C81E9"), Color("#6057B2"), WHITE],
	"gold": [Color("#FFD45C"), Color("#E09A1E"), INK],
	"green": [Color("#6FE06A"), Color("#2F9E3A"), WHITE],
	"pink": [Color("#FF9FC6"), Color("#C9628B"), WHITE],
	"teal": [Color("#73E6EF"), Color("#2A9FB8"), INK],
	"ghost": [Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.05), WHITE],
	"light": [Color("#FFFFFF"), Color("#CAC3E6"), INK],
	"danger": [Color("#FF6F80"), Color("#C23A50"), WHITE],
	"dark": [Color("#314072"), Color("#192447"), WHITE],
}


static func button(text: String, style := "primary", icon_name := "", size := M, min_h := 84) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, style, size)
	if icon_name != "":
		b.icon = icon_tex(icon_name)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(size * 1.35))
		b.add_theme_constant_override("h_separation", 12)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	press_fx(b)
	return b


static func style_button(b: Button, style: String, size := M) -> void:
	var c: Array = STYLES.get(style, STYLES.primary)
	var top: Color = c[0]
	var bottom: Color = c[1]
	var normal := flat(top, 26, bottom, 0)
	normal.border_width_bottom = 8
	normal.border_color = bottom
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	normal.content_margin_top = 10
	normal.content_margin_bottom = 14
	normal.shadow_color = Color(0.03, 0.05, 0.12, 0.35)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)
	var pressed := normal.duplicate()
	pressed.border_width_bottom = 3
	pressed.content_margin_top = 15
	pressed.content_margin_bottom = 9
	pressed.bg_color = top.darkened(0.06)
	var hover := normal.duplicate()
	hover.bg_color = top.lightened(0.06)
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#565D77")
	disabled.border_color = Color("#373F56")
	b.add_theme_stylebox_override("normal", GlossBox.wrap(normal))
	b.add_theme_stylebox_override("hover", GlossBox.wrap(hover))
	b.add_theme_stylebox_override("pressed", GlossBox.wrap(pressed, 0.1))
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var fc: Color = c[2]
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fc)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.add_theme_font_override("font", font("title"))
	b.add_theme_font_size_override("font_size", int(size * text_scale))


## Retour visuel, sonore et haptique quand on appuie.
static func press_fx(b: Control, snd := "tap") -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	if b is BaseButton:
		b.button_down.connect(func():
			if not reduced_motion:
				var tw := b.create_tween()
				tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06)
			Sfx.haptic(12, 0.35))
		b.button_up.connect(func():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
		b.pressed.connect(func(): Sfx.play(snd))


## Bouton-icône rond (retour, fermer, réglages).
static func icon_button(icon_name: String, style := "dark", sz := 78) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(sz, sz)
	style_button(b, style)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st)
		var s: StyleBoxFlat = sb.base if sb is GlossBox else sb
		s.set_corner_radius_all(sz / 2)
		for x in [s, sb]:
			x.content_margin_left = 14
			x.content_margin_right = 14
	b.icon = icon_tex(icon_name)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	press_fx(b, "back" if icon_name in ["back", "close"] else "tap")
	return b


## Carte sélectionnable (choix illustré) : icône + titre + description.
## Hauteur d'une carte = max(hauteur de base, contenu réel) — recalculée après
## chaque redimensionnement (un libellé mesuré à largeur nulle ne la gonfle plus).
static func _fit_card(b: Control, box: Control, base: float) -> void:
	if not is_instance_valid(b) or b.size.x < 40.0:
		return
	var h := maxf(base, box.get_combined_minimum_size().y + 20.0)
	if absf(b.custom_minimum_size.y - h) > 1.0:
		b.custom_minimum_size.y = h


static func choice_card(icon_name: String, title_text: String, desc := "", accent := VIOLET) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 150)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var normal := flat(Color("#2E3E70"), 28, Color("#615B9B"), 3)
	normal.border_width_bottom = 8
	normal.shadow_color = Color(0.03, 0.05, 0.12, 0.3)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)
	var sel := normal.duplicate()
	sel.bg_color = accent.darkened(0.15)
	sel.border_color = GOLD
	sel.set_border_width_all(5)
	sel.border_width_bottom = 9
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var dis := normal.duplicate()
	dis.bg_color = Color("#232A40")
	b.add_theme_stylebox_override("disabled", dis)
	var box := vbox(4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := icon(icon_name, 64)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	var t := label(title_text, S, WHITE, "title", HORIZONTAL_ALIGNMENT_CENTER)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(t)
	if desc != "":
		var d := label(desc, XS, Color(WHITE, 0.7), "body", HORIZONTAL_ALIGNMENT_CENTER)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(d)
	b.add_child(box)
	b.resized.connect(UI._fit_card.bind(b, box, 150.0), CONNECT_DEFERRED)
	press_fx(b, "select")
	b.toggled.connect(func(on):
		if on and not reduced_motion:
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.08)
			tw.tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK))
	return b


## Puce (petit bouton arrondi) pour suggestions et filtres.
static func chip(text: String, selected := false, style_on := "pink") -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = selected
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 64)
	var off := flat(Color(1, 1, 1, 0.12), 32, Color(1, 1, 1, 0.25), 2)
	off.content_margin_left = 22
	off.content_margin_right = 22
	var on := flat(STYLES[style_on][0], 32, GOLD, 3)
	on.content_margin_left = 22
	on.content_margin_right = 22
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", off)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", font("title"))
	b.add_theme_font_size_override("font_size", int(S * text_scale))
	press_fx(b, "select")
	return b


# ----------------------------------------------------------- indicateurs
## Barre de progression arrondie et colorée.
static func bar(value := 0.0, color := PINK, h := 22, bg := Color(0, 0, 0, 0.35)) -> ProgressBar:
	var p := ProgressBar.new()
	p.min_value = 0.0
	p.max_value = 1.0
	p.step = 0.0001
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, h)
	var b := flat(bg, h / 2)
	var f := flat(color, h / 2)
	f.border_width_top = 3
	f.border_color = color.lightened(0.35)
	p.add_theme_stylebox_override("background", b)
	p.add_theme_stylebox_override("fill", f)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Compteur de ressource : pastille icône + valeur (+ bouton facultatif).
static func counter(icon_name: String, value_text: String, min_w := 200) -> PanelContainer:
	var p := PanelContainer.new()
	var s := flat(Color(0.04, 0.08, 0.18, 0.6), 30, Color(1, 1, 1, 0.12), 2)
	s.content_margin_left = 8
	s.content_margin_right = 20
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(min_w, 0)
	var h := hbox(10)
	h.add_child(icon(icon_name, 46))
	var l := label(value_text, M, WHITE, "title_bold")
	l.name = "Value"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	p.add_child(h)
	return p


## Badge de notification (pastille rouge).
static func badge(text := "!") -> Label:
	var l := label(text, XS, WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	var s := flat(RED, 16, WHITE, 3)
	s.content_margin_left = 8
	s.content_margin_right = 8
	l.add_theme_stylebox_override("normal", s)
	l.custom_minimum_size = Vector2(34, 34)
	return l


# -------------------------------------------------------------- animations
static func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size / 2.0
	if reduced_motion:
		c.modulate.a = 1.0
		return
	c.scale = Vector2(0.85, 0.85)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)


static func slide_in(c: Control, from_x := 60.0, delay := 0.0) -> void:
	if reduced_motion:
		return
	var target := c.position
	c.position.x += from_x
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "position:x", target.x, 0.35).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.25).set_delay(delay)


static func pulse(c: Control, amount := 1.06, period := 1.2) -> Tween:
	if reduced_motion:
		return null
	c.pivot_offset = c.size / 2.0
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(amount, amount), period / 2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, period / 2).set_trans(Tween.TRANS_SINE)
	return tw


static func bob(c: Control, dy := 8.0, period := 2.0) -> void:
	if reduced_motion:
		return
	var base := c.position.y
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "position:y", base - dy, period / 2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "position:y", base, period / 2).set_trans(Tween.TRANS_SINE)


## Dégradé vertical (fonds d'écran, bannières).
static func gradient_rect(top: Color, bottom: Color) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, top)
	g.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


## Grille fluide : nombre de colonnes selon la largeur disponible.
static func grid(cols := 2, hsep := 16, vsep := 16) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", hsep)
	g.add_theme_constant_override("v_separation", vsep)
	return g


## Fond de bouton « bonbon » : boîte arrondie en relief + reflet brillant sur le haut.
class GlossBox extends StyleBox:
	var base: StyleBoxFlat
	var gloss: StyleBoxFlat

	static func wrap(sb: StyleBoxFlat, alpha := 0.2) -> GlossBox:
		var g := GlossBox.new()
		g.base = sb
		g.gloss = StyleBoxFlat.new()
		g.gloss.bg_color = Color(1, 1, 1, alpha)
		var r := maxi(4, sb.corner_radius_top_left - 6)
		g.gloss.corner_radius_top_left = r
		g.gloss.corner_radius_top_right = r
		g.gloss.corner_radius_bottom_left = maxi(4, r / 3)
		g.gloss.corner_radius_bottom_right = maxi(4, r / 3)
		g.gloss.corner_detail = 8
		g.gloss.anti_aliasing = true
		for side in 4:
			g.set_content_margin(side, sb.get_content_margin(side))
		return g

	func _draw(ci: RID, rect: Rect2) -> void:
		base.draw(ci, rect)
		var h := (rect.size.y - base.border_width_bottom) * 0.42
		if rect.size.x > 24.0 and h > 6.0:
			gloss.draw(ci, Rect2(rect.position + Vector2(7, 4), Vector2(rect.size.x - 14, h)))
