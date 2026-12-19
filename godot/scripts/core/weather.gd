class_name Weather
extends Node
## The sky's mood over the chapter: how hard it rains, how the wind blows,
## and how often it thunders. The boat reads `wind_at()`; the chapter reads
## `rain`, `storminess` and `thunder_rate` to drive rain, fog, light and sound.
##
## Kinds:
##   drizzle   fine rain, light airs
##   rain      steady rain, a breeze with the odd gust
##   storm     heavy rain, strong gusty wind, thunder
##   clearing  the rain stops, the wind drops
##   changing  moves between the others over time (the default)

signal changed(kind: String)

const KINDS := ["changing", "drizzle", "rain", "storm", "clearing"]
const NAMES := {"changing": "Changing", "drizzle": "Drizzle", "rain": "Steady rain", "storm": "Storm", "clearing": "Rain stopping"}

## per kind: rain density 0..1, mean wind m/s, gust m/s on top, thunder per minute, fog scale
const PRESETS := {
	"drizzle": {"rain": 0.35, "wind": 0.6, "gust": 0.8, "thunder": 0.0, "fog": 1.15},
	"rain": {"rain": 0.8, "wind": 1.4, "gust": 1.6, "thunder": 0.6, "fog": 1.0},
	"storm": {"rain": 1.0, "wind": 2.6, "gust": 3.2, "thunder": 2.4, "fog": 1.2},
	"clearing": {"rain": 0.0, "wind": 0.5, "gust": 0.5, "thunder": 0.0, "fog": 0.7},
}
## the order the sky goes through when the weather is "changing"
const CYCLE := [["rain", 45.0], ["storm", 50.0], ["rain", 35.0], ["clearing", 40.0], ["drizzle", 40.0]]

var kind := "changing"
var current := "rain"          # the preset in force (or being blended to)
var rain := 0.8
var wind_mean := 1.4
var gust_max := 1.6
var thunder_rate := 0.6
var fog_scale := 1.0
var storminess := 0.3          # 0 calm .. 1 full storm, for the chapter's light and sound
var wind_dir := Vector2(0.8, -0.6).normalized()   # where the wind blows towards
var gust := 0.0                # 0..1 current gust envelope
var strength := 1.0            # difficulty scales the wind

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _cycle_i := 0
var _cycle_t := 0.0
var _gust_t := 3.0
var _gust_phase := 0.0         # >0 while a gust is running
var _gust_len := 1.5
var _gust_peak := 1.0
var _gust_dir_off := 0.0


func _ready() -> void:
	_rng.seed = 7741
	set_kind(kind)


func set_kind(k: String) -> void:
	kind = k
	if k == "changing":
		_cycle_i = 0
		_cycle_t = 0.0
		_go(CYCLE[0][0], true)
	else:
		_go(k, true)
	changed.emit(k)


func _go(preset: String, instant := false) -> void:
	current = preset
	if instant:
		var p: Dictionary = PRESETS[preset]
		rain = p.rain
		wind_mean = p.wind
		gust_max = p.gust
		thunder_rate = p.thunder
		fog_scale = p.fog


## Restarts the cycle so a replay meets the same sky.
func reset() -> void:
	_t = 0.0
	gust = 0.0
	_gust_phase = 0.0
	_gust_t = 3.0
	set_kind(kind)


func step(dt: float) -> void:
	_t += dt
	if kind == "changing":
		_cycle_t += dt
		if _cycle_t > CYCLE[_cycle_i][1]:
			_cycle_t = 0.0
			_cycle_i = (_cycle_i + 1) % CYCLE.size()
			_go(CYCLE[_cycle_i][0])
	# ease towards the preset: the sky takes a while to change its mind
	var p: Dictionary = PRESETS[current]
	var k := 1.0 - exp(-dt / 7.0)
	rain = lerpf(rain, p.rain, k)
	wind_mean = lerpf(wind_mean, p.wind, k)
	gust_max = lerpf(gust_max, p.gust, k)
	thunder_rate = lerpf(thunder_rate, p.thunder, k)
	fog_scale = lerpf(fog_scale, p.fog, k)
	storminess = clampf((wind_mean - 0.5) / 2.1, 0.0, 1.0)
	# the wind veers slowly
	var ang := sin(_t * 0.031) * 0.7 + sin(_t * 0.007 + 1.3) * 0.5
	wind_dir = Vector2(0.8, -0.6).normalized().rotated(ang)
	# gusts: a quick rise, a hold, a slower fall
	_gust_t -= dt
	if _gust_t <= 0.0 and _gust_phase <= 0.0:
		_gust_phase = 0.001
		_gust_len = _rng.randf_range(1.2, 3.0)
		_gust_peak = _rng.randf_range(0.5, 1.0)
		_gust_dir_off = _rng.randf_range(-0.9, 0.9)
		_gust_t = _rng.randf_range(4.0, 11.0) / (0.6 + storminess)
	if _gust_phase > 0.0:
		_gust_phase += dt
		var x := _gust_phase / _gust_len
		var env := clampf(x * 4.0, 0.0, 1.0) * clampf((1.0 - x) * 2.0, 0.0, 1.0)
		gust = env * _gust_peak
		if x >= 1.0:
			_gust_phase = 0.0
			gust = 0.0
	# a little restless flutter all the time
	gust = maxf(gust, 0.08 + 0.06 * sin(_t * 3.7) * sin(_t * 1.3))


## Wind velocity (m/s, world xz) at a place that is `exposure` 0..1 open.
func wind_at(p: Vector3, exposure: float) -> Vector2:
	if exposure <= 0.0:
		return Vector2.ZERO
	var flutter := sin(_t * 2.3 + p.x * 3.1) * sin(_t * 1.7 + p.z * 2.3) * 0.25
	var dir := wind_dir.rotated(_gust_dir_off * gust + flutter * 0.4)
	var speed := (wind_mean * (1.0 + flutter) + gust_max * gust) * strength
	return dir * speed * exposure


func label() -> String:
	return NAMES.get(kind, kind)
