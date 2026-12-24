class_name BoatController
extends Node
## A paper boat on a WaterCourse, moved by forces rather than scripted
## speeds: the current drags the hull, the keel resists sliding sideways,
## the wind pushes on the sail, the player's steering is a small paddle
## force, and animals' wakes push from outside.
##
##   water   drag on the hull relative to the moving water: weak along the
##           keel, strong across it (so the boat has to turn to change lanes)
##   air     drag on the hull above water relative to the wind: gusts shove
##           and heel the boat, and can drive it into a wall
##   walls   bounce with a little restitution; a hard strike creases the
##           hull, and a creased hull leaks
##   heel    a damped roll spring; wind across the boat and hard strikes
##           tip it; past the limit it capsizes and sinks
##
## Paper condition: `wet` 0 (crisp) .. 1 (gives way and sinks).
## Hull condition: `damage` 0 (sound) .. 1 (broken up, sinks).

signal bumped(strength: float, tag: String)
signal swamped(amount: float)         # a hard knock slopped water in over the side
signal went_over(height: float)        # left the water at a drop
signal landed(height: float)           # back on water after a fall
signal sank(reason: String)            # soaked through, wrecked, capsized, or down a drain
signal cover_changed(covered: bool)
signal reach_changed(idx: int)

const R := 0.03                 # hull radius on the water

# hull through water, per unit mass (the boat weighs about 4 g)
const FWD_LIN := 1.1            # 1/s   skin friction along the keel
const FWD_QUAD := 2.2           # 1/m   form drag along the keel
const LAT_LIN := 6.0            # 1/s   the keel resists sliding sideways...
const LAT_QUAD := 22.0          # 1/m   ...much more than going forwards
# hull in the air: 0.5 * rho_air * Cd * area / mass = 0.5*1.2*1.1*0.0009/0.004
const AIR_K := 0.15             # 1/m
const THRUST_ACC := 0.6        # m/s^2 the player's steering can add
# turning
const STEER_K := 9.0            # 1/s^2 per radian of steering error
const TRACK_K := 5.0            # the hull turns to follow its track
const VANE_K := 0.5             # the wind swings the stern downwind
const YAW_DAMP := 5.0
# heeling
const HEEL_SPRING := 26.0
const HEEL_DAMP := 3.2
const HEEL_WIND := 2.5          # rad/s^2 per m/s^2 of side wind force
const CAPSIZE := 1.05           # radians
# paper
const RAIN_SOAK := 0.0045       # wet per second in open rain
const DRY_RATE := 0.045         # wet per second under cover
const DRY_FLOOR := 0.06
const BUMP_SOAK := 0.035
const LEAK := 0.018              # wet per second at full hull damage
const CREASE_SPEED := 0.16       # strikes slower than this don't crease the hull
const CREASE := 0.5            # damage per m/s of strike above that
const SWAMP_SPEED := 0.25       # strikes faster than this ship water over the side
const SWAMP := 0.6              # wet per m/s of strike above that

## how much the world fights back
const DIFFICULTY := {
	"easy": {"wind": 0.55, "eddy": 0.4, "soak": 0.7, "damage": 0.5, "thrust": 1.25, "keep": 0.6, "capsize": 1.5},
	"normal": {"wind": 1.0, "eddy": 1.0, "soak": 1.0, "damage": 1.0, "thrust": 1.0, "keep": 0.0, "capsize": 1.0},
	"hard": {"wind": 1.35, "eddy": 1.6, "soak": 1.35, "damage": 1.7, "thrust": 0.9, "keep": 0.0, "capsize": 0.85},
}
const DIFFICULTY_NAMES := {"easy": "Gentle", "normal": "Normal", "hard": "Hard"}

var course: WaterCourse
var colliders: Colliders
var boat: PaperBoat
var weather: Weather

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var heading := PI
var omega := 0.0                # yaw rate
var heel := 0.0                 # roll, radians, + to starboard
var heel_v := 0.0
var wet := 0.08
var damage := 0.0
var hint := 0
var where: WaterCourse.Where
var state := "float"            # float | fall | sinking | frozen
var input_dir := Vector3.ZERO   # world-space steering wish, length <= 1
var model := {"soak": 1.0, "thrust": 1.0, "damage": 1.0, "capsize": 1.0}   # the boat's own build (Rewards.BOATS)
var rain_scale := 1.0           # chapter can calm the rain
var air_dry := 0.0              # wet per second dried by sun and breeze when the rain stops
var time := 0.0
var invulnerable := false       # cinematics, benchmark
var sheltered := false          # set by the chapter: under a bridge, an arch
var difficulty := "normal"
var diff: Dictionary = DIFFICULTY["normal"]
var ext_accel := Vector3.ZERO   # pushes from animals and wakes, cleared every step
var wind_here := Vector2.ZERO   # the wind the boat feels, for the HUD and effects

var _fall_from := 0.0
var _covered := false
var _sink_t := 0.0
var _bump_cool := 0.0
var _tmp: Array = []
var _snag_t := 0.0
var _stuck_t := 0.0
var _contact := false
var _touch_t := 0.0
var _anchor := Vector3.ZERO
var _noise := FastNoiseLite.new()


func _init() -> void:
	_noise.seed = 4242
	_noise.frequency = 0.6


func _alive_for_stuck() -> bool:
	return state == "float"


func setup(c: WaterCourse, cols: Colliders, b: PaperBoat) -> void:
	course = c
	colliders = cols
	boat = b


func set_difficulty(d: String) -> void:
	difficulty = d if DIFFICULTY.has(d) else "normal"
	diff = DIFFICULTY[difficulty]
	if weather:
		weather.strength = diff.wind


func place(p: Vector3, head: float, wetness := -1.0, dmg := 0.0) -> void:
	pos = p
	vel = Vector3.ZERO
	heading = head
	omega = 0.0
	heel = 0.0
	heel_v = 0.0
	damage = dmg
	hint = -1
	where = course.locate(pos, -1)
	hint = where.idx
	pos.y = where.water_y
	state = "float"
	_sink_t = 0.0
	_stuck_t = 0.0
	_anchor = pos
	if wetness >= 0.0:
		wet = wetness
	_apply_visuals(0.0)


func step(dt: float) -> void:
	time += dt
	_bump_cool = maxf(_bump_cool - dt, 0.0)
	match state:
		"float":
			# sub-steps keep the stiff sideways drag stable at any frame rate
			var n := maxi(int(ceil(dt / 0.008)), 1)
			for i in n:
				if state != "float":
					break
				_float(dt / n)
		"fall":
			_fall(dt)
		"sinking":
			_sinking(dt)
		"frozen":
			pass
	ext_accel = Vector3.ZERO
	_apply_visuals(dt)


## Unsteady water: slow cross-currents that wander along the channel.
func _eddy(r: WaterCourse.Reach) -> Vector3:
	var k: float = r.eddy * diff.eddy
	if k <= 0.0:
		return Vector3.ZERO
	var s := where.s + r.start_s
	var lat: float = _noise.get_noise_2d(s * 1.3, time * 0.35) * r.speed * 0.9 * k
	var lon: float = _noise.get_noise_2d(s * 0.9 + 50.0, time * 0.25) * r.speed * 0.35 * k
	return Vector3(r.right.x, 0, r.right.y) * lat + Vector3(r.dir.x, 0, r.dir.y) * lon


func _float(dt: float) -> void:
	where = course.locate(pos, hint)
	if where.idx != hint:
		hint = where.idx
		reach_changed.emit(hint)
	var r := where.reach
	var cur := course.flow(where, pos) + _eddy(r)
	var fwd := Vector3(sin(heading), 0, cos(heading))
	var side := Vector3(fwd.z, 0, -fwd.x)
	# water on the hull
	var rel := vel - cur
	var vf := rel.dot(fwd)
	var vl := rel.dot(side)
	var acc := -fwd * (FWD_LIN * vf + FWD_QUAD * vf * absf(vf)) - side * (LAT_LIN * vl + LAT_QUAD * vl * absf(vl))
	# air on the hull
	var exposure := 0.0 if r.covered else r.wind
	wind_here = weather.wind_at(pos, exposure) if weather else Vector2.ZERO
	var air := Vector3(wind_here.x, 0, wind_here.y) - vel
	var air_acc := air * air.length() * AIR_K
	acc += air_acc
	# the player
	var wish := input_dir.limit_length(1.0)
	acc += wish * THRUST_ACC * diff.thrust * float(model.thrust)
	# gentle mode: a soft hand back towards the middle
	if diff.keep > 0.0:
		var rr := Vector3(r.right.x, 0, r.right.y)
		acc -= rr * clampf(where.d / maxf(r.hw(where.s), 0.02), -1.0, 1.0) * diff.keep * 0.25
	acc += ext_accel
	# swell: the slope pushes the hull downhill (it surfs the faces)
	if Swell.amp > 0.0:
		var sw := Swell.at(pos.x, pos.z)
		acc += Vector3(-sw.y, 0, -sw.z) * 9.81 * 0.06
	vel += acc * dt
	vel.y = 0.0
	vel = vel.limit_length(2.5)
	pos += vel * dt
	# turning: steering, the hull following its track, the wind on the stern
	var torque := 0.0
	if wish.length() > 0.15:
		torque += STEER_K * wrapf(atan2(wish.x, wish.z) - heading, -PI, PI) * wish.length()
	# a keel weathervanes into its motion through the water (not over the
	# ground: a boat drifting with the current keeps whatever heading it has)
	if rel.length() > 0.01:
		torque += TRACK_K * wrapf(atan2(rel.x, rel.z) - heading, -PI, PI) * clampf(rel.length() * 6.0, 0.0, 1.0)
	if wind_here.length() > 0.3:
		torque += VANE_K * wrapf(atan2(wind_here.x, wind_here.y) - heading, -PI, PI) * clampf(wind_here.length() * 0.3, 0.0, 1.0)
	omega += (torque - YAW_DAMP * omega) * dt
	heading = wrapf(heading + omega * dt, -PI, PI)
	# heeling: the side wind tips the boat; a soggy boat is less stiff
	var stiff := HEEL_SPRING * (1.0 - 0.45 * wet) * (1.0 - 0.3 * damage)
	heel_v += (HEEL_WIND * air_acc.dot(side) - stiff * heel - HEEL_DAMP * heel_v) * dt
	heel += heel_v * dt
	if absf(heel) > CAPSIZE * diff.capsize * float(model.capsize) and not invulnerable:
		_start_sinking("capsized")
		return
	heel = clampf(heel, -CAPSIZE * 1.2, CAPSIZE * 1.2)

	where = course.locate(pos, hint)
	r = where.reach
	# over the edge?
	if r.drop and where.s > r.length:
		state = "fall"
		_fall_from = pos.y
		vel.y = 0.0
		went_over.emit(r.water_y(r.length) - _next_level())
		return
	# the channel walls
	var lim := r.hw(where.s) - R
	if r.open:
		# open water: past the edge the tide and wind set the boat back in,
		# firmly but without a knock
		var over := absf(where.d) - lim
		if over > 0.0:
			var inward := -Vector3(r.right.x, 0, r.right.y) * signf(where.d)
			vel += inward * minf(over * 4.0, 1.2) * dt
			var out_v := vel.dot(-inward)
			if out_v > 0.0:
				vel += inward * out_v * minf(over * 6.0, 1.0) * dt * 10.0
			if over > 0.6:
				pos += inward * (over - 0.6)
	elif absf(where.d) > lim:
		var push := (absf(where.d) - lim) * signf(where.d)
		pos -= Vector3(r.right.x, 0, r.right.y) * push
		var wall := Vector3(r.right.x, 0, r.right.y) * signf(where.d)
		var into := vel.dot(wall)
		if into > 0.0:
			_strike(wall, into, 0.5, "bank")
		_contact = true
	# no going back upstream past the start of the first reach
	if where.idx == 0 and where.s < 0.05:
		pos += Vector3(r.dir.x, 0, r.dir.y) * (0.05 - where.s)
		vel -= Vector3(r.dir.x, 0, r.dir.y) * minf(vel.dot(Vector3(r.dir.x, 0, r.dir.y)), 0.0)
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
			_strike(-n3, into2, hit.hard, hit.tag)
		# pinned on a snag: the water curls round it and works the boat free
		# towards the open side of the channel
		_snag_t += dt
		if _snag_t > 1.0:
			var tangent := Vector3(-n3.z, 0, n3.x)
			var open := -Vector3(r.right.x, 0, r.right.y) * signf(where.d)
			if tangent.dot(open) < 0.0:
				tangent = -tangent
			vel += (tangent * 0.5 + n3 * 0.15) * dt
		_contact = true
		if hit.owner and hit.owner.has_method("shove"):
			hit.owner.shove(-n3 * maxf(into2, 0.02))
	else:
		_snag_t = maxf(_snag_t - dt * 2.0, 0.0)
	# wedged (against a wall and a snag, say) and going nowhere: eddies
	# round the snag ease it back out into the stream
	# stuck = touching something and not getting anywhere (wind can keep it
	# jiggling in a pocket, so judge by distance made, not by speed)
	_touch_t = 0.6 if _contact else maxf(_touch_t - dt, 0.0)
	_contact = false
	if pos.distance_to(_anchor) > 0.12 or not _alive_for_stuck():
		_anchor = pos
		_stuck_t = maxf(_stuck_t - dt * 4.0, 0.0)
	elif _touch_t > 0.0:
		_stuck_t += dt
	if _stuck_t > 2.0:
		var centre := -Vector3(r.right.x, 0, r.right.y) * signf(where.d)
		var along := Vector3(r.dir.x, 0, r.dir.y)
		# back out towards the middle, then let the stream carry it along the
		# wall, then reverse up and out of the pocket; repeat
		var ph := fmod(_stuck_t - 2.0, 9.0)
		var push: Vector3
		if ph < 3.0:
			push = centre * 0.06 - along * 0.015
		elif ph < 6.0:
			push = along * 0.07 + centre * 0.015
		else:
			push = -along * 0.06 + centre * 0.05
		pos += push * dt
		omega += wrapf(atan2(centre.x, centre.z) - heading, -PI, PI) * 2.0 * dt
	where = course.locate(pos, hint)
	pos.y = where.water_y
	# rain, shelter and leaks
	var covered := where.reach.covered or sheltered
	if covered != _covered:
		_covered = covered
		cover_changed.emit(covered)
	var rain := weather.rain if weather else 1.0
	if covered:
		wet = maxf(wet - DRY_RATE * dt, DRY_FLOOR + damage * 0.2)
	else:
		wet += RAIN_SOAK * rain_scale * rain * diff.soak * float(model.soak) * dt
		if air_dry > 0.0 and rain < 0.25:
			wet = maxf(wet - air_dry * (1.0 - rain * 4.0) * dt, DRY_FLOOR + damage * 0.2)
	if not invulnerable:
		wet += LEAK * damage * float(model.soak) * dt
	wet = minf(wet, 1.0)
	if wet >= 1.0 and not invulnerable:
		wet = 1.0
		_start_sinking("soaked")
	elif damage >= 1.0 and not invulnerable:
		_start_sinking("wrecked")


## Hitting something: bounce, crease the hull, rock the boat.
func _strike(normal: Vector3, into: float, hard: float, tag: String) -> void:
	const RESTITUTION := 0.3
	vel -= normal * into * (1.0 + RESTITUTION)
	# glancing blows scrub speed along the wall too
	var along := vel - normal * vel.dot(normal)
	vel -= along * clampf(into * 1.5, 0.0, 0.5)
	var side := Vector3(cos(heading), 0, -sin(heading))
	heel_v += -normal.dot(side) * into * 9.0 * hard
	omega += normal.cross(vel).y * 6.0
	if not invulnerable and into > CREASE_SPEED:
		damage = minf(damage + (into - CREASE_SPEED) * CREASE * hard * 2.0 * diff.damage * float(model.damage), 1.0)
	# a hard knock rocks the boat over and the water comes in over the
	# side: a few of those and paper is done for. A wall's edge or a solid
	# object in the water (hard >= 0.9) throws it over much further.
	if not invulnerable and into > SWAMP_SPEED and _bump_cool <= 0.0:
		var slop: float = (into - SWAMP_SPEED) * SWAMP * hard * diff.soak * float(model.soak)
		wet = minf(wet + slop, 1.0)
		if hard >= 0.9:
			heel_v += -normal.dot(side) * into * 4.5 + signf(heel_v) * into * 2.0
		if slop > 0.02:
			swamped.emit(slop)
	_bump(into, hard, tag)


func _next_level() -> float:
	var n := mini(hint + 1, course.reaches.size() - 1)
	return course.reaches[n].y0


func _fall(dt: float) -> void:
	vel.y -= 9.8 * dt
	# a paper boat is mostly drag: the air slows it as it falls
	var air := Vector3(wind_here.x, 0, wind_here.y) - vel
	vel += air * air.length() * AIR_K * 0.6 * dt
	pos += vel * dt
	var n := mini(hint + 1, course.reaches.size() - 1)
	var w := course.locate(pos, n)
	if pos.y <= w.water_y and w.idx == n:
		var h := _fall_from - w.water_y
		pos.y = w.water_y
		vel.y = 0.0
		vel *= 0.4
		heel_v += 2.0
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


## A one-off shove (a duck's wake, a rat surfacing): velocity change in m/s.
func impulse(dv: Vector3, rock := 0.0) -> void:
	if state != "float":
		return
	vel += Vector3(dv.x, 0, dv.z)
	heel_v += rock


func _sinking(dt: float) -> void:
	_sink_t += dt
	vel = vel.lerp(Vector3.ZERO, dt * 2.0)
	pos += vel * dt
	pos.y -= dt * 0.02


func _apply_visuals(_dt: float) -> void:
	if boat == null:
		return
	boat.wet = maxf(wet, damage * 0.6)
	var bob := sin(time * 2.3) * 0.0012
	var sag := wet * 0.004 + damage * 0.003      # soggy, leaking paper rides lower
	var sw := Swell.at(pos.x, pos.z)
	boat.position = pos + Vector3(0, -0.0065 - sag + bob + sw.x, 0)
	var roll := sin(time * 2.1 + 1.0) * 0.03 + heel
	var pitch := sin(time * 1.7) * 0.035 + clampf((vel - (course.flow(where, pos) if where else Vector3.ZERO)).length() * 0.15, 0.0, 0.08)
	if state == "fall":
		pitch = clampf(-vel.y * 0.25, -0.9, 0.9)
	if state == "sinking":
		roll += _sink_t * 0.5 * (signf(heel) if absf(heel) > 0.1 else 1.0)
		pitch += _sink_t * 0.3
	if Swell.amp > 0.0:
		# ride the wave faces: tilt with the water's slope under the hull
		var fw := Vector2(sin(heading), cos(heading))
		var sl := Vector2(sw.y, sw.z)
		pitch -= atan(sl.dot(fw)) * 0.9
		roll += atan(sl.dot(Vector2(fw.y, -fw.x))) * 0.9
	boat.rotation = Vector3(pitch, heading, roll)


func speed_through_water() -> float:
	if where == null:
		return 0.0
	return (vel - course.flow(where, pos)).length()
