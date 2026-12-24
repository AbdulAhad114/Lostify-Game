class_name AudioDirector
extends Node
## Ambience beds that cross-fade by zone, one-shot effects (optionally in
## 3D), and music. Buses: Music, Ambience, SFX, and Echo (a reverb send used
## inside pipes and tunnels).

const DIR := "res://assets/audio/"

var beds := {}          # name -> AudioStreamPlayer
var targets := {}       # name -> linear volume 0..1
var _streams := {}
var music: AudioStreamPlayer
var _music_target := 0.0
var _echo_target := 0.0
## Zone music: two looping players crossfading (street, lane, tunnel, ...)
var _zone_players: Array[AudioStreamPlayer] = []
var _zone_names := ["", ""]
var _zone_targets := [0.0, 0.0]
var _zone_cur := 0
var zone_level := 1.0     # the music setting scales this
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus("Ambience")
	_bus("SFX")
	_bus("Music")
	var echo := _bus("Echo")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.55
	rv.damping = 0.6
	rv.wet = 0.5
	rv.dry = 0.8
	AudioServer.add_bus_effect(echo, rv)
	AudioServer.set_bus_send(AudioServer.get_bus_index("SFX"), "Echo")
	AudioServer.set_bus_send(AudioServer.get_bus_index("Ambience"), "Echo")
	AudioServer.set_bus_effect_enabled(echo, 0, false)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.volume_db = -80.0
	add_child(music)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_zone_players.append(p)


func _bus(name: String) -> int:
	var i := AudioServer.get_bus_index(name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
	return i


func stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var s: AudioStream = load(DIR + name + ".ogg")
		_streams[name] = s
	return _streams[name]


## Start a looping bed silently; drive it with set_bed().
func add_bed(name: String) -> void:
	if beds.has(name):
		return
	var s := stream(name).duplicate() as AudioStreamOggVorbis
	s.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Ambience"
	p.volume_db = -80.0
	add_child(p)
	p.play(randf() * 4.0)
	beds[name] = p
	targets[name] = 0.0


func set_bed(name: String, vol: float) -> void:
	if not beds.has(name):
		add_bed(name)
	targets[name] = clampf(vol, 0.0, 1.5)


func echo(on: bool) -> void:
	_echo_target = 1.0 if on else 0.0
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Echo"), 0, on)


func sfx(name: String, vol_db := 0.0, pitch_var := 0.08) -> void:
	if not enabled:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream(name)
	p.bus = "SFX"
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func sfx_at(name: String, pos: Vector3, vol_db := 0.0, unit_size := 1.0) -> void:
	if not enabled:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(name)
	p.bus = "SFX"
	p.volume_db = vol_db
	p.unit_size = unit_size
	p.pitch_scale = 1.0 + randf_range(-0.08, 0.08)
	add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


## Crossfade to a zone's looping track ("" for silence). Picks up where
## the track left off if it was playing a moment ago.
func zone_music(name: String, vol := 0.32) -> void:
	if _zone_names[_zone_cur] == name:
		_zone_targets[_zone_cur] = vol * zone_level if name != "" else 0.0
		return
	var nxt := 1 - _zone_cur
	_zone_targets[_zone_cur] = 0.0
	_zone_cur = nxt
	_zone_names[nxt] = name
	_zone_targets[nxt] = vol * zone_level if name != "" else 0.0
	if name == "":
		return
	var p := _zone_players[nxt]
	if not (p.stream and p.stream.resource_name == name and p.playing):
		var s := stream("music_" + name).duplicate() as AudioStreamOggVorbis
		s.loop = true
		s.resource_name = name
		p.stream = s
		p.volume_db = -60.0
		p.play()


func play_music(name: String, vol := 0.8) -> void:
	zone_music("")
	music.stream = stream(name)
	music.play()
	_music_target = vol


func stop_music() -> void:
	_music_target = 0.0


func set_enabled(on: bool) -> void:
	enabled = on
	AudioServer.set_bus_mute(0, not on)


func _process(dt: float) -> void:
	for name: String in beds:
		var p: AudioStreamPlayer = beds[name]
		var cur := db_to_linear(p.volume_db)
		var nv := move_toward(cur, targets[name], dt * 0.8)
		p.volume_db = linear_to_db(maxf(nv, 0.0001))
	for i in 2:
		var zp := _zone_players[i]
		if not zp.playing:
			continue
		var zv := move_toward(db_to_linear(zp.volume_db), _zone_targets[i], dt * 0.12)
		zp.volume_db = linear_to_db(maxf(zv, 0.0001))
		if zv <= 0.0002 and _zone_targets[i] == 0.0:
			zp.stop()
	var mv := move_toward(db_to_linear(music.volume_db), _music_target, dt * 0.35)
	music.volume_db = linear_to_db(maxf(mv, 0.0001))
	if mv <= 0.0002 and music.playing and _music_target == 0.0:
		music.stop()
