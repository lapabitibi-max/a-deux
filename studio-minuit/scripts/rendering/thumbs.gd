class_name Thumbs
extends Node
## Miniatures de vidéos rendues à partir de vraies scènes 3D du jeu (avatar + Toby),
## une à la fois, puis mises en cache. Titre stylisé par-dessus (texte du joueur).

const POSES := {"gaming": "game", "music": "sing", "cooking": "eat", "humor": "surprise", "tech": "type", "travel": "wave",
	"animals": "play_pet", "fashion": "dance", "sport": "celebrate", "challenge": "celebrate", "tutorial": "talk",
	"podcast": "talk", "vlog": "talk", "lifestyle": "phone", "decor": "think"}

static var _inst: Thumbs
static var cache := {}
var _q: Array = []
var _p: Portrait
var _running := false


static func key_for(v: Dictionary) -> String:
	return "%s|%s|%d" % [str(v.get("title", "")), str(v.get("category", "")), int(v.get("published_at", 0))]


static func spec_for(v: Dictionary) -> Dictionary:
	var cat := str(v.get("category", "vlog"))
	var c := DB.cat(cat)
	var col := Color(str(c.get("color", "#7045D6")))
	var seed := absi(str(v.get("title", "")).hash())
	var prof: Dictionary = Game.state.get("profile", {})
	var adopted: bool = prof.get("toby_adopted", false)
	return {"av": prof.get("avatar", {}), "bg": col.darkened(0.25), "accent": Color(str(prof.get("color_accent", "#FF62D0"))),
		"pose": POSES.get(cat, "wave"), "toby": adopted and (cat == "animals" or seed % 3 != 0),
		"acc": str(Game.state.get("toby", {}).get("accessory", "bandana")), "seed": seed % 97}


static func request(v: Dictionary, target: Object) -> void:
	var k := key_for(v)
	if cache.has(k):
		target.set("texture", cache[k])
		return
	if _inst == null or not is_instance_valid(_inst):
		_inst = Thumbs.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_inst)
	_inst._q.append([k, spec_for(v), weakref(target)])
	_inst._run()


func _run() -> void:
	if _running:
		return
	_running = true
	if _p == null:
		_p = Portrait.new(Vector2i(384, 216))
		add_child(_p)
		await get_tree().process_frame
	while _q.size() > 0:
		var it: Array = _q.pop_front()
		var tgt = (it[2] as WeakRef).get_ref()
		if tgt == null:
			continue
		if not cache.has(it[0]):
			var sp: Dictionary = it[1]
			_p.scene(sp.av, sp.bg, sp.accent, sp.pose, sp.toby, sp.acc, sp.seed)
			var tex: ImageTexture = await _p.snapshot()
			if cache.size() > 48:
				cache.clear()
			cache[it[0]] = tex
		tgt = (it[2] as WeakRef).get_ref()
		if tgt != null:
			tgt.set("texture", cache[it[0]])
	_running = false


## Vignette 16:9 prête à l'emploi : scène 3D + titre stylisé + durée.
static func widget(v: Dictionary, w := 260.0, show_title := true) -> Control:
	var cat := str(v.get("category", "vlog"))
	var c := DB.cat(cat)
	var col := Color(str(c.get("color", "#7045D6")))
	var p := Panel.new()
	p.custom_minimum_size = Vector2(w, w * 9.0 / 16.0)
	p.add_theme_stylebox_override("panel", UI.flat(col.darkened(0.3), int(w * 0.07), Color(1, 1, 1, 0.9), 3))
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tr)
	request(v, tr)
	if show_title:
		var words := str(v.get("title", "")).to_upper().split(" ", false)
		var short := " ".join(words.slice(0, mini(3, words.size())))
		var l := UI.label(short, int(w * 0.1), UI.WHITE, "title_bold")
		l.add_theme_constant_override("outline_size", int(w * 0.04))
		l.add_theme_color_override("font_outline_color", col.darkened(0.55))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.max_lines_visible = 2
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
		l.anchor_right = 0.62
		l.offset_left = w * 0.04
		l.offset_top = -w * 0.3
		l.offset_bottom = -w * 0.03
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.rotation_degrees = -4.0
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
	var secs := 180 + absi(str(v.get("title", "")).hash()) % 900
	var d := UI.label("%d:%02d" % [secs / 60, secs % 60], int(w * 0.065), UI.WHITE, "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	var ds := UI.flat(Color(0.05, 0.02, 0.12, 0.8), 8)
	ds.content_margin_left = 6
	ds.content_margin_right = 6
	d.add_theme_stylebox_override("normal", ds)
	d.anchor_left = 1.0
	d.anchor_top = 1.0
	d.anchor_right = 1.0
	d.anchor_bottom = 1.0
	d.offset_left = -w * 0.24
	d.offset_top = -w * 0.12
	d.offset_right = -w * 0.03
	d.offset_bottom = -w * 0.03
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(d)
	return p
