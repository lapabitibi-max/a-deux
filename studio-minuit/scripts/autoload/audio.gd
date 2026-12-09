extends Node
## Audio : effets, musiques en fondu enchaîné, ambiance et vibrations.
## Bus séparés (Music, SFX, Ambience) réglables depuis le Profil.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const AMB_DIR := "res://assets/audio/ambience/"
## Paysage sonore par ville : [couche principale, couche d'ambiance].
## « birds » devient « night » (grillons) la nuit ; la ville reste la ville.
const CITY_AMB := {
	"nova_bay": ["birds", "waves"], "chambly": ["birds", ""], "montreal": ["city", ""],
	"toronto": ["city", ""], "paris": ["city", ""], "seoul": ["city", ""],
	"new_york": ["city", ""], "sydney": ["birds", "waves"], "miami": ["birds", "waves"],
	"london": ["city", "rain"], "dubai": ["city", ""], "tokyo": ["city", ""],
	"los_angeles": ["birds", ""],
}
const POOL := 8

var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _current_music := ""
var vibration := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_ambience = _make_player("Ambience")
	_amb_b = _make_player("Ambience")
	var dir := DirAccess.open(SFX_DIR)
	if dir:
		for f in dir.get_files():
			var base := f.trim_suffix(".import").trim_suffix(".remap")
			if base.ends_with(".wav") and not _sfx.has(base.get_basename()):
				var s = load(SFX_DIR + base)
				if s:
					_sfx[base.get_basename()] = s


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func apply_settings(settings: Dictionary) -> void:
	_set_bus("Music", float(settings.get("music", 0.6)))
	_set_bus("SFX", float(settings.get("sfx", 0.9)))
	_set_bus("Ambience", float(settings.get("ambience", 0.4)))
	vibration = bool(settings.get("vibration", true))


func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(clampf(v, 0.001, 1.0)))


func play(name: String, pitch_jitter := 0.04, volume_db := 0.0) -> void:
	var s = _sfx.get(name)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db
	p.play()


func music(name: String, fade := 1.2) -> void:
	if name == _current_music:
		return
	_current_music = name
	var stream = load(MUSIC_DIR + name + ".ogg") if name != "" else null
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	var from := _music_a if _music_a.playing else _music_b
	var to := _music_b if from == _music_a else _music_a
	var tw := create_tween().set_parallel(true)
	if from.playing:
		tw.tween_property(from, "volume_db", -40.0, fade)
		tw.chain().tween_callback(from.stop)
	if stream:
		to.stream = stream
		to.volume_db = -40.0
		to.play()
		var tw2 := create_tween()
		tw2.tween_property(to, "volume_db", 0.0, fade)


## Paysage sonore de la ville et du moment (circulation, pluie, vagues,
## oiseaux le jour, grillons la nuit), en fondu enchaîné.
func soundscape(city: String, phase: String) -> void:
	var spec: Array = CITY_AMB.get(city, ["birds", ""])
	var main_layer := str(spec[0])
	if phase == "night" and main_layer == "birds":
		main_layer = "night"
	var vol := -3.0 if (phase == "night" and main_layer == "city") else 0.0
	_layer(_ambience, main_layer, vol)
	_layer(_amb_b, str(spec[1]), -4.0)


## Couche actuelle (tests et diagnostic).
func soundscape_layers() -> Array:
	return [str(_ambience.get_meta("amb", "")), str(_amb_b.get_meta("amb", ""))]


func _layer(p: AudioStreamPlayer, name: String, vol: float) -> void:
	if str(p.get_meta("amb", "")) == name and (p.playing or name == ""):
		return
	p.set_meta("amb", name)
	var tw := create_tween()
	if p.playing:
		tw.tween_property(p, "volume_db", -40.0, 0.8)
		tw.tween_callback(p.stop)
	if name == "":
		return
	var path := AMB_DIR + "amb_%s.ogg" % name
	if not ResourceLoader.exists(path):
		return
	var s = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = true
	tw.tween_callback(func():
		p.stream = s
		p.volume_db = -40.0
		p.play())
	tw.tween_property(p, "volume_db", vol, 1.4)


func haptic(ms := 18, amplitude := 0.5) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)


func _notification(what: int) -> void:
	# Le son est suspendu quand le jeu passe en arrière-plan.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)
