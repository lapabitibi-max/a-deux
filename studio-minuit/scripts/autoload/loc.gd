extends Node
## Localisation : textes externalisés (data/i18n/strings.json), formats de
## nombres, durées et pluriels. Langues : fr (référence), en.

signal locale_changed

const LANGS := ["fr", "en"]
var lang := "fr"
var strings: Dictionary = {}


func _init() -> void:
	var txt := FileAccess.get_file_as_string("res://data/i18n/strings.json")
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		strings = parsed
	else:
		push_error("[Loc] strings.json invalide")
	var sys := OS.get_locale_language()
	lang = sys if sys in LANGS else "fr"


func set_lang(l: String) -> void:
	if l in LANGS and l != lang:
		lang = l
		locale_changed.emit()


## Texte traduit pour une clé, avec paramètres {nom}.
func t(key: String, params: Dictionary = {}) -> String:
	var entry = strings.get(key)
	var s: String = key
	if typeof(entry) == TYPE_DICTIONARY:
		s = str(entry.get(lang, entry.get("fr", key)))
	for k in params:
		s = s.replace("{" + str(k) + "}", str(params[k]))
	return s


## Choisit la langue dans un dictionnaire {"fr": ..., "en": ...} des données.
func n(d) -> String:
	if typeof(d) == TYPE_DICTIONARY:
		return str(d.get(lang, d.get("fr", "")))
	return str(d)


## Liste localisée (ex. bibliothèque de commentaires).
func list(d) -> Array:
	if typeof(d) == TYPE_DICTIONARY:
		return d.get(lang, d.get("fr", []))
	return d if typeof(d) == TYPE_ARRAY else []


func plural(count: float, key_one: String, key_many: String, params: Dictionary = {}) -> String:
	var p := params.duplicate()
	p["n"] = num(count)
	var one := absf(count) < 2.0 if lang == "fr" else is_equal_approx(absf(count), 1.0)
	return t(key_one if one else key_many, p)


## Nombre compact : 1,24 M / 125,4 k (fr) — 1.24M / 125.4K (en).
func num(v: float) -> String:
	if is_nan(v) or is_inf(v):
		v = 0.0
	var a := minf(absf(v), 999.9e12)   # plafond d'affichage sûr (jamais de débordement 64 bits)
	var sign := "-" if v < 0 else ""
	var dec := "," if lang == "fr" else "."
	var units := [[1e12, " T" if lang == "fr" else "T"], [1e9, " G" if lang == "fr" else "B"],
		[1e6, " M" if lang == "fr" else "M"], [1e3, " k" if lang == "fr" else "K"]]
	for u in units:
		if a >= u[0]:
			var x: float = a / u[0]
			var s: String
			if x >= 100.0:
				s = String.num(floor(x), 0)
			elif x >= 10.0:
				s = String.num(floor(x * 10.0 + 1e-6) / 10.0, 1)
			else:
				s = String.num(floor(x * 100.0 + 1e-6) / 100.0, 2)
			if s.contains("."):
				s = s.rstrip("0").rstrip(".")
			return sign + s.replace(".", dec) + u[1]
	return sign + group(int(floor(a)))


## Entier avec séparateur de milliers : 42 580 (fr) — 42,580 (en).
func group(v: int) -> String:
	var s := str(absi(v))
	var sep := " " if lang == "fr" else ","
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = sep + out
	return ("-" if v < 0 else "") + out


func percent(v: float) -> String:
	var p := int(round(v * 100.0))
	return ("+" if p > 0 else "") + str(p) + (" %" if lang == "fr" else "%")


## Durée lisible : « 3 h 25 », « 12 min », « 45 s ».
func duration(seconds: float) -> String:
	var s := int(max(0.0, seconds))
	if s >= 86400:
		return t("dur_days", {"d": s / 86400, "h": (s % 86400) / 3600})
	if s >= 3600:
		return t("dur_hours", {"h": s / 3600, "m": "%02d" % ((s % 3600) / 60)})
	if s >= 60:
		return t("dur_minutes", {"m": s / 60})
	return t("dur_seconds", {"s": s})


## Date courte locale (« 9 déc. 2026 » / « Dec 9, 2026 ») d'un horodatage UTC.
func date(ts: float) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var d := Time.get_date_dict_from_unix_time(int(ts) + bias * 60)
	var m := clampi(int(d.month), 1, 12) - 1
	if lang == "fr":
		var mfr := ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
		return "%d %s %d" % [int(d.day), mfr[m], int(d.year)]
	var men := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%s %d, %d" % [men[m], int(d.day), int(d.year)]


## « il y a 3 min » à partir d'un horodatage UTC.
func ago(ts: float, now: float) -> String:
	var d := now - ts
	if d < 60:
		return t("ago_now")
	return t("ago", {"d": duration(d)})
