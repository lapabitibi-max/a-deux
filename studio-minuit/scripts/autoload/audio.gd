extends Node
## Audio : effets, musiques en fondu enchaîné, ambiance et vibrations.
## Bus séparés (Music, SFX, Ambience) réglables depuis le Profil.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL := 8

var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _ambience: AudioStreamPlayer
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


func ambience(on: bool) -> void:
	if on and not _ambience.playing:
		var s = load(MUSIC_DIR + "ambience_night.ogg")
		if s is AudioStreamOggVorbis:
			s.loop = true
		_ambience.stream = s
		_ambience.play()
	elif not on:
		_ambience.stop()


func haptic(ms := 18, amplitude := 0.5) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)


func _notification(what: int) -> void:
	# Le son est suspendu quand le jeu passe en arrière-plan.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)
