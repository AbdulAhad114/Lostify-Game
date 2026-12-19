class_name ChaseCamera
extends Camera3D
## Low macro chase camera. Follows the boat from behind, lets the player
## orbit, stays inside the channel / pipe it's in, keeps focus on the boat.
## Cinematics can take over with `shot()` and hand back with `release()`.

var course: WaterCourse
var attr := CameraAttributesPractical.new()

var yaw_off := 0.0
var pitch := 0.24
var dist := 0.3
var look_idle := 10.0
var shake := 0.0
var dof_enabled := true
var mode := "chase"

## The views the player can pick: distance, pitch, yaw offset, fov.
const MODES := {
	"chase": {"dist": 0.3, "pitch": 0.24, "yaw": 0.0, "fov": 52.0, "label": "Chase"},
	"close": {"dist": 0.13, "pitch": 0.1, "yaw": 0.0, "fov": 60.0, "label": "Waterline"},
	"high": {"dist": 0.7, "pitch": 0.95, "yaw": 0.0, "fov": 50.0, "label": "Overhead"},
	"side": {"dist": 0.34, "pitch": 0.2, "yaw": 1.35, "fov": 50.0, "label": "Alongside"},
	"bow": {"dist": 0.0, "pitch": 0.0, "yaw": 0.0, "fov": 68.0, "label": "On board"},
	"wide": {"dist": 1.5, "pitch": 0.55, "yaw": 0.25, "fov": 46.0, "label": "Grown-up's eye"},
}
const MODE_ORDER := ["chase", "close", "high", "side", "bow", "wide"]
var _mode_yaw := 0.0
var _scale := 1.0
var _base_fov := 52.0

var _pos := Vector3.ZERO
var _cine := false
var _cine_from := Vector3.ZERO
var _cine_at := Vector3.ZERO
var _blend := 1.0
var _blend_speed := 1.0
var _blend_from_pos := Vector3.ZERO
var _blend_from_at := Vector3.ZERO
var _last_at := Vector3.ZERO
var _hint := 0


func _init() -> void:
	fov = 52.0
	near = 0.005
	far = 220.0
	attr.dof_blur_far_enabled = true
	attr.dof_blur_near_enabled = true
	attr.dof_blur_amount = 0.1
	attributes = attr


func set_mode(m: String) -> void:
	if not MODES.has(m):
		m = "chase"
	mode = m
	var c: Dictionary = MODES[m]
	dist = c.dist
	pitch = c.pitch
	_mode_yaw = c.yaw
	yaw_off = c.yaw
	_base_fov = c.fov
	if not _cine:
		fov = _base_fov


func next_mode() -> String:
	set_mode(MODE_ORDER[(MODE_ORDER.find(mode) + 1) % MODE_ORDER.size()])
	return MODES[mode].label


func orbit(dx: float, dy: float) -> void:
	yaw_off -= dx * 0.006
	pitch = clampf(pitch + dy * 0.004, 0.02, 1.1)
	look_idle = 0.0


## Cinematic framing. blend_time 0 = cut.
func shot(from: Vector3, at: Vector3, blend_time := 0.0, fov_deg := -1.0) -> void:
	_start_blend(blend_time)
	_cine = true
	_cine_from = from
	_cine_at = at
	if fov_deg > 0.0:
		fov = fov_deg
	if blend_time <= 0.0 and from.distance_to(at) > 0.001:
		look_at_from_position(from, at, Vector3.UP)
		_last_at = at


func release(blend_time := 1.0) -> void:
	_start_blend(blend_time)
	_cine = false
	fov = _base_fov


func _start_blend(t: float) -> void:
	_blend_from_pos = global_position
	_blend_from_at = _last_at
	_blend = 0.0 if t > 0.0 else 1.0
	_blend_speed = 1.0 / maxf(t, 0.001)


func snap_behind(boat_pos: Vector3, heading: float) -> void:
	var dir := Vector3(sin(heading + _mode_yaw), 0, cos(heading + _mode_yaw))
	_pos = boat_pos - dir * dist + Vector3(0, dist * sin(pitch), 0)
	_last_at = boat_pos


func follow(dt: float, boat_pos: Vector3, heading: float, hint: int) -> void:
	var target := boat_pos + Vector3(0, 0.024, 0)
	var at := target
	var from: Vector3
	if _cine:
		from = _cine_from
		at = _cine_at
	else:
		look_idle += dt
		if look_idle > 2.0:
			yaw_off = lerp_angle(yaw_off, _mode_yaw, 1.0 - exp(-dt * 1.2))
		var dir := Vector3(sin(heading + yaw_off), 0, cos(heading + yaw_off))
		if mode == "bow":
			# riding in the boat: just behind the bow, eyes at the gunwale
			var desired_b := boat_pos + Vector3(0, 0.036, 0) + dir * 0.05
			_pos = _pos.lerp(desired_b, 1.0 - exp(-dt * 14.0))
			_pos = _constrain(_pos, hint)
			from = _pos
			at = _pos + dir * 0.6 + Vector3(0, -0.012, 0)
		else:
			if course and hint >= 0 and hint < course.reaches.size():
				_scale = lerpf(_scale, course.reaches[hint].cam_scale, 1.0 - exp(-dt * 0.8))
			var dd := dist * _scale
			var desired := target - dir * dd * cos(pitch) + Vector3(0, dd * sin(pitch) + 0.03 * (_scale - 1.0), 0)
			desired = _constrain(desired, hint)
			_pos = _pos.lerp(desired, 1.0 - exp(-dt * 4.0))
			_pos = _constrain(_pos, hint)
			from = _pos
			# in wide open water look further up the way, so the town above
			# the quay walls stays in frame with the boat low in the shot
			var lift := maxf(_scale - 1.0, 0.0)
			at = target + dir * 0.45 * lift + Vector3(0, 0.11 * lift, 0)
	if _blend < 1.0:
		_blend = minf(_blend + dt * _blend_speed, 1.0)
		var k := _blend * _blend * (3.0 - 2.0 * _blend)
		from = _blend_from_pos.lerp(from, k)
		at = _blend_from_at.lerp(at, k)
	if shake > 0.0:
		shake = maxf(shake - dt * 2.5, 0.0)
		from += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake * 0.01
	if from.distance_to(at) > 0.001:
		look_at_from_position(from, at, Vector3.UP)
	_last_at = at
	_focus(from.distance_to(at))


func _constrain(p: Vector3, hint: int) -> Vector3:
	if course == null:
		return p
	var w := course.locate(p, hint)
	var r := w.reach
	var d := clampf(w.d, -r.cam_left, r.cam_right)
	var q := p + Vector3(r.right.x, 0, r.right.y) * (d - w.d)
	var floor_y := w.water_y + (0.015 if absf(d) < r.hw(w.s) + 0.02 else r.bank)
	q.y = maxf(q.y, floor_y)
	q.y = minf(q.y, r.cam_ceiling(d))
	return q


func _focus(d: float) -> void:
	attr.dof_blur_far_enabled = dof_enabled
	attr.dof_blur_near_enabled = dof_enabled
	attr.dof_blur_far_distance = d + 0.25
	attr.dof_blur_far_transition = maxf(d * 3.0, 0.6)
	attr.dof_blur_near_distance = maxf(d * 0.45, 0.02)
	attr.dof_blur_near_transition = d * 0.3
