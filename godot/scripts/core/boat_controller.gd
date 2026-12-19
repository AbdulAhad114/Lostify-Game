class_name BoatController
extends Node
## Moves the paper boat on a WaterCourse: current, steering, banks,
## obstacles, drops and falls, and the paper's condition.
## Paper condition: `wet` 0 (crisp) .. 1 (gives way and sinks).

signal bumped(strength: float, tag: String)
signal went_over(height: float)        # left the water at a drop
signal landed(height: float)           # back on water after a fall
signal sank(reason: String)            # soaked through, or lost down a drain
signal cover_changed(covered: bool)
signal reach_changed(idx: int)

const R := 0.03                 # hull radius on the water
const THRUST := 0.22            # m/s the player can add to the current
const RAIN_SOAK := 0.0055       # wet per second in open rain
const DRY_RATE := 0.045         # wet per second under cover
const DRY_FLOOR := 0.06
const BUMP_SOAK := 0.035

var course: WaterCourse
var colliders: Colliders
var boat: PaperBoat

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var heading := PI
var wet := 0.08
var hint := 0
var where: WaterCourse.Where
var state := "float"            # float | fall | sinking | frozen
var input_dir := Vector3.ZERO   # world-space steering wish, length <= 1
var rain_scale := 1.0           # chapter can calm the rain
var time := 0.0
var invulnerable := false       # cinematics, benchmark

var _fall_from := 0.0
var _covered := false
var _sink_t := 0.0
var _bump_cool := 0.0
var _tmp: Array = []


func setup(c: WaterCourse, cols: Colliders, b: PaperBoat) -> void:
	course = c
	colliders = cols
	boat = b


func place(p: Vector3, head: float, wetness := -1.0) -> void:
	pos = p
	vel = Vector3.ZERO
	heading = head
	hint = -1
	where = course.locate(pos, -1)
	hint = where.idx
	pos.y = where.water_y
	state = "float"
	_sink_t = 0.0
	if wetness >= 0.0:
		wet = wetness
	_apply_visuals(0.0)


func step(dt: float) -> void:
	time += dt
	_bump_cool = maxf(_bump_cool - dt, 0.0)
	match state:
		"float":
			_float(dt)
		"fall":
			_fall(dt)
		"sinking":
			_sinking(dt)
		"frozen":
			pass
	_apply_visuals(dt)


func _float(dt: float) -> void:
	where = course.locate(pos, hint)
	if where.idx != hint:
		hint = where.idx
		reach_changed.emit(hint)
	var r := where.reach
	var cur := course.flow(where, pos)
	var target := cur + input_dir * THRUST
	vel = vel.lerp(target, 1.0 - exp(-dt * 1.8))
	pos += vel * dt
	where = course.locate(pos, hint)
	r = where.reach
	# over the edge?
	if r.drop and where.s > r.length:
		state = "fall"
		_fall_from = pos.y
		vel.y = 0.0
		went_over.emit(r.water_y(r.length) - _next_level())
		return
	# keep off the banks
	var lim := r.hw(where.s) - R
	if absf(where.d) > lim:
		var push := (absf(where.d) - lim) * signf(where.d)
		pos -= Vector3(r.right.x, 0, r.right.y) * push
		var side := Vector3(r.right.x, 0, r.right.y) * signf(where.d)
		var into := vel.dot(side)
		if into > 0.0:
			vel -= side * into * 1.3
			_bump(into, 0.5, "bank")
	# no going back upstream past the start of the first reach
	if where.idx == 0 and where.s < 0.05:
		pos += Vector3(r.dir.x, 0, r.dir.y) * (0.05 - where.s)
	# obstacles
	var hit := colliders.resolve(Vector2(pos.x, pos.z), R, _tmp)
	if hit:
		var np: Vector2 = _tmp[0]
		var n := (np - Vector2(pos.x, pos.z)).normalized()
		pos.x = np.x
		pos.z = np.y
		var n3 := Vector3(n.x, 0, n.y)
		var into2 := -vel.dot(n3)
		if into2 > 0.0:
			vel += n3 * into2 * 1.4
			_bump(into2, hit.hard, hit.tag)
		if hit.owner and hit.owner.has_method("shove"):
			hit.owner.shove(-n3 * maxf(into2, 0.02))
	where = course.locate(pos, hint)
	pos.y = where.water_y
	# face where we're going
	var face := input_dir if input_dir.length() > 0.15 else vel
	if Vector2(face.x, face.z).length() > 0.02:
		heading = lerp_angle(heading, atan2(face.x, face.z), 1.0 - exp(-dt * 2.4))
	# rain and shelter
	var covered := where.reach.covered
	if covered != _covered:
		_covered = covered
		cover_changed.emit(covered)
	if covered:
		wet = maxf(wet - DRY_RATE * dt, DRY_FLOOR)
	else:
		wet += RAIN_SOAK * rain_scale * dt
	if wet >= 1.0 and not invulnerable:
		wet = 1.0
		_start_sinking("soaked")


func _next_level() -> float:
	var n := mini(hint + 1, course.reaches.size() - 1)
	return course.reaches[n].y0


func _fall(dt: float) -> void:
	vel.y -= 9.8 * dt
	vel.x *= 1.0 - dt * 0.5
	vel.z *= 1.0 - dt * 0.5
	pos += vel * dt
	var n := mini(hint + 1, course.reaches.size() - 1)
	var nr := course.reaches[n]
	var w := course.locate(pos, n)
	if pos.y <= w.water_y and w.idx == n:
		var h := _fall_from - w.water_y
		pos.y = w.water_y
		vel.y = 0.0
		vel *= 0.4
		hint = n
		where = w
		state = "float"
		reach_changed.emit(hint)
		landed.emit(h)
		if h > 0.12:
			_bump(0.6, 0.6, "fall")


func _bump(speed: float, hard: float, tag: String) -> void:
	if speed < 0.06 or _bump_cool > 0.0:
		return
	_bump_cool = 0.35
	var strength := clampf(speed * hard * 3.0, 0.0, 1.0)
	if not invulnerable:
		wet = minf(wet + BUMP_SOAK * strength, 1.0)
	bumped.emit(strength, tag)


func _start_sinking(reason: String) -> void:
	if state == "sinking":
		return
	state = "sinking"
	_sink_t = 0.0
	sank.emit(reason)


## Lost down a drain or similar: the level calls this.
func swallow(reason: String) -> void:
	_start_sinking(reason)


func _sinking(dt: float) -> void:
	_sink_t += dt
	vel = vel.lerp(Vector3.ZERO, dt * 2.0)
	pos += vel * dt
	pos.y -= dt * 0.02


func _apply_visuals(_dt: float) -> void:
	if boat == null:
		return
	boat.wet = wet
	var bob := sin(time * 2.3) * 0.0012
	var sag := wet * 0.004                          # soggy paper rides lower
	boat.position = pos + Vector3(0, -0.0065 - sag + bob, 0)
	var lat := Vector3.ZERO
	if where and where.reach:
		lat = Vector3(where.reach.right.x, 0, where.reach.right.y)
	var roll := sin(time * 2.1 + 1.0) * 0.045 + clampf(vel.dot(lat) * 0.4, -0.1, 0.1)
	var pitch := sin(time * 1.7) * 0.035
	if state == "fall":
		pitch = clampf(-vel.y * 0.25, -0.9, 0.9)
	if state == "sinking":
		roll += _sink_t * 0.5
		pitch += _sink_t * 0.3
	boat.rotation = Vector3(pitch, heading, roll)


func speed_through_water() -> float:
	if where == null:
		return 0.0
	return (vel - course.flow(where, pos)).length()
