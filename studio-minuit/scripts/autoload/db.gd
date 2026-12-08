extends Node
## Base de contenu du jeu : charge les fichiers JSON de res://data,
## indexe les éléments par identifiant stable et valide les références.

var categories: Array = []
var formats: Array = []
var slots: Array = []
var equipment: Dictionary = {}
var properties: Array = []
var cities: Array = []
var options: Dictionary = {}
var progression: Dictionary = {}
var economy: Dictionary = {}
var community: Dictionary = {}
var errors: PackedStringArray = []

var _idx: Dictionary = {}


func _init() -> void:
	load_all()


func load_all() -> void:
	errors.clear()
	_idx.clear()
	var c: Dictionary = _load_json("res://data/categories.json")
	categories = c.get("categories", [])
	formats = c.get("formats", [])
	equipment = _load_json("res://data/equipment.json")
	slots = equipment.get("slots", [])
	var w: Dictionary = _load_json("res://data/world.json")
	properties = w.get("properties", [])
	cities = w.get("cities", [])
	options = _load_json("res://data/profile_options.json")
	progression = _load_json("res://data/progression.json")
	economy = progression.get("economy", {})
	community = _load_json("res://data/community.json")
	_index_all()
	validate()
	if not errors.is_empty():
		for e in errors:
			push_error("[DB] " + e)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("Fichier manquant : " + path)
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("JSON invalide : " + path)
		return {}
	return parsed


func _put(kind: String, list: Array) -> void:
	for item in list:
		if typeof(item) != TYPE_DICTIONARY or not item.has("id"):
			errors.append("%s sans identifiant" % kind)
			continue
		var key: String = kind + ":" + str(item.id)
		if _idx.has(key):
			errors.append("Identifiant dupliqué : " + key)
		_idx[key] = item


func _index_all() -> void:
	_put("category", categories)
	_put("format", formats)
	_put("slot", slots)
	for s in slots:
		for t in s.get("tiers", []):
			t["slot"] = s.id
		_put("tier", s.get("tiers", []))
	_put("property", properties)
	_put("city", cities)
	_put("creator_type", options.get("creator_types", []))
	_put("personality", options.get("personalities", []))
	_put("dream", options.get("dreams", []))
	_put("room_style", options.get("room_styles", []))
	_put("palette", options.get("palettes", []))
	_put("trophy", progression.get("trophies", []))
	_put("mission", progression.get("tutorial", []))
	_put("mission", progression.get("career", []))
	_put("daily", progression.get("daily_pool", []))
	_put("creator", community.get("creators", []))
	for c in categories:
		var seen := {}
		for tp in c.get("topics", []):
			if seen.has(tp.id):
				errors.append("Sujet dupliqué : " + tp.id)
			seen[tp.id] = true
			_idx["topic:" + str(tp.id)] = tp
			tp["category"] = c.id


## Vérifie les références croisées et les valeurs invalides.
func validate() -> PackedStringArray:
	for p in properties:
		if not _idx.has("city:" + str(p.get("city", ""))):
			errors.append("Propriété %s : ville inconnue %s" % [p.id, p.get("city", "")])
		if float(p.get("price", -1)) < 0:
			errors.append("Propriété %s : prix invalide" % p.id)
	for c in categories:
		if c.get("topics", []).size() < 3:
			errors.append("Catégorie %s : moins de 3 sujets" % c.id)
		if float(c.get("rpm", 0)) <= 0:
			errors.append("Catégorie %s : rpm invalide" % c.id)
	for city in cities:
		for tr in city.get("trends", []):
			if not _idx.has("category:" + str(tr)):
				errors.append("Ville %s : tendance inconnue %s" % [city.id, tr])
	for ct in options.get("creator_types", []):
		if not _idx.has("category:" + str(ct.id)):
			errors.append("Type de créateur %s sans catégorie" % ct.id)
	for s in slots:
		var last := -1.0
		for t in s.get("tiers", []):
			if float(t.price) < last:
				errors.append("Palier %s : prix non croissant" % t.id)
			last = float(t.price)
	for key in ["start_coins", "base_audience", "tau_fast_s", "xp_base"]:
		if not economy.has(key):
			errors.append("Économie : clé manquante " + key)
	return errors


func get_item(kind: String, id: String) -> Dictionary:
	return _idx.get(kind + ":" + id, {})


func has_item(kind: String, id: String) -> bool:
	return _idx.has(kind + ":" + id)


func cat(id: String) -> Dictionary: return get_item("category", id)
func fmt(id: String) -> Dictionary: return get_item("format", id)
func slot(id: String) -> Dictionary: return get_item("slot", id)
func tier(id: String) -> Dictionary: return get_item("tier", id)
func prop(id: String) -> Dictionary: return get_item("property", id)
func city(id: String) -> Dictionary: return get_item("city", id)
func topic(id: String) -> Dictionary: return get_item("topic", id)
func style(id: String) -> Dictionary: return get_item("room_style", id)
func personality(id: String) -> Dictionary: return get_item("personality", id)
func dream(id: String) -> Dictionary: return get_item("dream", id)
func creator_type(id: String) -> Dictionary: return get_item("creator_type", id)
func trophy(id: String) -> Dictionary: return get_item("trophy", id)
func mission(id: String) -> Dictionary: return get_item("mission", id)
func daily(id: String) -> Dictionary: return get_item("daily", id)
func creator(id: String) -> Dictionary: return get_item("creator", id)


func tier_index(slot_id: String, tier_id: String) -> int:
	var s := slot(slot_id)
	var tiers: Array = s.get("tiers", [])
	for i in tiers.size():
		if tiers[i].id == tier_id:
			return i
	return -1


func next_tier(slot_id: String, tier_id: String) -> Dictionary:
	var s := slot(slot_id)
	var tiers: Array = s.get("tiers", [])
	var i := tier_index(slot_id, tier_id)
	if i >= 0 and i + 1 < tiers.size():
		return tiers[i + 1]
	return {}


func chapter_for(level: int) -> Dictionary:
	var best: Dictionary = {}
	for ch in progression.get("chapters", []):
		if level >= int(ch.from):
			best = ch
	return best


func age_bracket(age: int) -> Dictionary:
	for b in options.get("age", {}).get("brackets", []):
		if age <= int(b.max):
			return b
	return {}
