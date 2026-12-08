class_name SaveManager
extends RefCounted
## Sauvegarde locale robuste :
## - écriture atomique (fichier temporaire puis renommage),
## - copie de secours de la version précédente (.bak),
## - somme de contrôle SHA-256 pour détecter la corruption,
## - version du format et migrations successives testées,
## - un fichier illisible n'est jamais supprimé : il est mis de côté.

const FORMAT := "studio-minuit-save"
const VERSION := 1
const DEFAULT_DIR := "user://save"


static func path(dir: String) -> String:
	return dir.path_join("game.json")


## Écrit l'état. Retourne OK ou un code d'erreur.
static func save(state: Dictionary, dir: String = DEFAULT_DIR) -> Error:
	DirAccess.make_dir_recursive_absolute(dir)
	var payload := JSON.stringify(state)
	var envelope := {
		"format": FORMAT,
		"version": VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"checksum": payload.sha256_text(),
		"payload": payload,
	}
	var main := path(dir)
	var tmp := main + ".tmp"
	var bak := main + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(envelope))
	f.flush()
	f.close()
	# Vérifie la relecture du fichier temporaire avant de remplacer l'original.
	var check := _read_envelope(tmp)
	if not check.ok:
		return ERR_FILE_CORRUPT
	if FileAccess.file_exists(main):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(main, bak)
	return DirAccess.rename_absolute(tmp, main)


## Charge l'état. Retourne {"state": Dictionary|null, "status": String, "source": String}.
## status : "ok", "none" (aucune partie), "restored_backup", "corrupt".
static func load_state(dir: String = DEFAULT_DIR) -> Dictionary:
	var main := path(dir)
	var bak := main + ".bak"
	if not FileAccess.file_exists(main) and not FileAccess.file_exists(bak):
		return {"state": null, "status": "none", "source": ""}
	var r := _read_envelope(main)
	if r.ok:
		return {"state": migrate(r.data, r.version), "status": "ok", "source": main}
	# Fichier principal illisible : on le met de côté, puis on tente la copie.
	if FileAccess.file_exists(main):
		var aside := dir.path_join("game.corrupt.%d.json" % int(Time.get_unix_time_from_system()))
		DirAccess.rename_absolute(main, aside)
	var rb := _read_envelope(bak)
	if rb.ok:
		return {"state": migrate(rb.data, rb.version), "status": "restored_backup", "source": bak}
	return {"state": null, "status": "corrupt", "source": ""}


static func _read_envelope(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {"ok": false}
	var txt := FileAccess.get_file_as_string(p)
	var env = _parse(txt)
	if typeof(env) != TYPE_DICTIONARY:
		return {"ok": false}
	# Ancien format de prototype (v0) : l'état brut, sans enveloppe.
	if not env.has("format") and env.has("money"):
		return {"ok": true, "data": env, "version": 0}
	if env.get("format", "") != FORMAT or typeof(env.get("payload")) != TYPE_STRING:
		return {"ok": false}
	var payload: String = env.payload
	if payload.sha256_text() != str(env.get("checksum", "")):
		return {"ok": false}
	var data = JSON.parse_string(payload)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false}
	return {"ok": true, "data": data, "version": int(env.get("version", 1))}


## Applique les migrations successives jusqu'à la version courante.
static func migrate(data: Dictionary, from_version: int) -> Dictionary:
	var v := from_version
	while v < VERSION:
		match v:
			0:
				data = _migrate_0_to_1(data)
		v += 1
	data["version"] = VERSION
	return data


## v0 (prototype) : {"money", "followers", "views", "name"} -> format v1.
static func _migrate_0_to_1(old: Dictionary) -> Dictionary:
	return {
		"profile": {"channel_name": str(old.get("name", "")), "onboarding_done": false},
		"res": {
			"coins": float(old.get("money", 0)),
			"subs": float(old.get("followers", 0)),
			"views_total": float(old.get("views", 0)),
		},
		"migrated_from": 0,
	}


## Exporte l'état en texte JSON lisible (partage / sauvegarde manuelle).
static func export_text(state: Dictionary) -> String:
	var payload := JSON.stringify(state)
	return JSON.stringify({"format": FORMAT, "version": VERSION, "checksum": payload.sha256_text(), "payload": payload})


## Importe un texte exporté. Retourne l'état migré ou null si invalide.
static func import_text(txt: String):
	var env = _parse(txt)
	if typeof(env) != TYPE_DICTIONARY or env.get("format", "") != FORMAT:
		return null
	var payload := str(env.get("payload", ""))
	if payload.sha256_text() != str(env.get("checksum", "")):
		return null
	var data = JSON.parse_string(payload)
	if typeof(data) != TYPE_DICTIONARY:
		return null
	return migrate(data, int(env.get("version", 1)))


## Analyse JSON silencieuse (un texte invalide renvoie null sans erreur moteur).
static func _parse(txt: String):
	var j := JSON.new()
	if j.parse(txt) != OK:
		return null
	return j.data
