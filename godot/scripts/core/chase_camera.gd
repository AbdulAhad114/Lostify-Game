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
	fov = 52.0


func _start_blend(t: float) -> void:
	_blend_from_pos = global_position
	_blend_from_at = _last_at
	_blend = 0.0 if t > 0.0 else 1.0
	_blend_speed = 1.0 / maxf(t, 0.001)


func snap_behind(boat_pos: Vector3, heading: float) -> void:
	var dir := Vector3(sin(heading), 0, cos(heading))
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
			yaw_off = lerp_angle(yaw_off, 0.0, 1.0 - exp(-dt * 1.2))
		var dir := Vector3(sin(heading + yaw_off), 0, cos(heading + yaw_off))
		var desired := target - dir * dist * cos(pitch) + Vector3(0, dist * sin(pitch), 0)
		desired = _constrain(desired, hint)
		_pos = _pos.lerp(desired, 1.0 - exp(-dt * 4.0))
		_pos = _constrain(_pos, hint)
		from = _pos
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
