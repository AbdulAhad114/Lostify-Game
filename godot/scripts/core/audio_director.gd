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


func play_music(name: String, vol := 0.8) -> void:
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
	var mv := move_toward(db_to_linear(music.volume_db), _music_target, dt * 0.35)
	music.volume_db = linear_to_db(maxf(mv, 0.0001))
	if mv <= 0.0002 and music.playing and _music_target == 0.0:
		music.stop()
