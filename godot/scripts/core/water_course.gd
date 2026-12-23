class_name WaterCourse
extends RefCounted
## The path water takes through a level: a chain of straight reaches.
## Anything that floats asks the course where it is, which way the water
## runs, how wide the channel is, and whether it is under cover.
## Reach-local coordinates: s = metres along the reach, d = metres to the
## right of the centre line (looking downstream).


class Reach:
	var name := ""
	var a := Vector2.ZERO        # start, world (x, z)
	var b := Vector2.ZERO        # end
	var y0 := 0.0                # water level at the start
	var y1 := 0.0                # and at the end
	var half_w := 0.1            # half the water width the hull may use
	var half_w_end := -1.0       # half width at the end (-1: same as start)
	var speed := 0.25            # surface current at the centre, m/s
	var covered := false         # no rain falls here
	var rain := 1.0              # 0..1, rain on the water surface
	var cam_left := 3.0          # how far the camera may stray left of the centre line
	var cam_right := 3.0
	var bank := 0.02             # camera floor above water beyond the channel edge
	var ceiling := INF           # absolute y the camera must stay below
	var pipe_r := 0.0            # >0: round pipe of this radius
	var pipe_cy := 0.0           # pipe axis height
	var drop := false            # water pours off the end of this reach
	var checkpoint := false
	var wind := 1.0              # 0..1 how open to the wind the water is here
	var cam_scale := 1.0         # wide water: the chase camera stands further back
	var eddy := 1.0              # how restless the current is (cross-currents)
	var open := false            # open water: no walls, the tide eases the boat back in
	var dir := Vector2.ZERO
	var right := Vector2.ZERO
	var length := 0.0
	var start_s := 0.0           # distance along the whole course

	func setup() -> void:
		length = a.distance_to(b)
		dir = (b - a) / length
		right = Vector2(-dir.y, dir.x)

	func hw(s: float) -> float:
		if half_w_end < 0.0:
			return half_w
		return lerpf(half_w, half_w_end, clampf(s / length, 0.0, 1.0))

	func water_y(s: float) -> float:
		return lerpf(y0, y1, clampf(s / length, 0.0, 1.0))

	func point(s: float, d: float, y_off := 0.0) -> Vector3:
		var p := a + dir * s + right * d
		return Vector3(p.x, water_y(s) + y_off, p.y)

	func cam_ceiling(d: float) -> float:
		if pipe_r > 0.0:
			return pipe_cy + sqrt(maxf(pipe_r * pipe_r - d * d, 0.0)) - 0.035
		return ceiling


class Where:
	var idx := 0
	var reach: Reach
	var s := 0.0
	var d := 0.0
	var t := 0.0
	var water_y := 0.0
	var progress := 0.0          # metres from the start of the course


## Pushes and pulls the level adds to the current: outlets, drain suction.
class Force:
	var centre := Vector2.ZERO
	var radius := 0.1
	var push := Vector2.ZERO     # constant push inside the radius (fades to the edge)
	var pull := 0.0              # m/s towards the centre
	var swirl := 0.0             # m/s round the centre (a whirlpool), anticlockwise seen from above

var reaches: Array[Reach] = []
var forces: Array[Force] = []
var total_length := 0.0


func add(name: String, a: Vector2, b: Vector2, y0: float, y1: float, half_w: float, speed: float) -> Reach:
	var r := Reach.new()
	r.name = name
	r.a = a
	r.b = b
	r.y0 = y0
	r.y1 = y1
	r.half_w = half_w
	r.speed = speed
	r.setup()
	r.start_s = total_length
	total_length += r.length
	reaches.append(r)
	return r


func add_force(centre: Vector2, radius: float, push := Vector2.ZERO, pull := 0.0) -> Force:
	var f := Force.new()
	f.centre = centre
	f.radius = radius
	f.push = push
	f.pull = pull
	forces.append(f)
	return f


func _project(r: Reach, p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z) - r.a
	return Vector3(q.dot(r.dir), q.dot(r.right), 0.0)


## Finds the reach a point belongs to. `hint` (the last known reach) keeps
## things stable at bends and stops a falling boat snapping to the wrong level.
func locate(p: Vector3, hint := -1) -> Where:
	var best := -1
	var best_score := INF
	var lo := 0
	var hi := reaches.size() - 1
	if hint >= 0:
		lo = maxi(hint - 1, 0)
		hi = mini(hint + 1, reaches.size() - 1)
	for i in range(lo, hi + 1):
		var r := reaches[i]
		var sd := _project(r, p)
		var outside := maxf(-sd.x, sd.x - r.length)
		var lateral := maxf(absf(sd.y) - r.hw(sd.x), 0.0)
		var dy := p.y - r.water_y(sd.x)
		var score := maxf(outside, 0.0) * 2.0 + lateral + absf(dy) * 0.5
		if i == hint:
			score -= 0.01
		if score < best_score:
			best_score = score
			best = i
	var w := Where.new()
	w.idx = best
	w.reach = reaches[best]
	var sd2 := _project(w.reach, p)
	w.s = sd2.x
	w.d = sd2.y
	w.t = sd2.x / w.reach.length
	w.water_y = w.reach.water_y(sd2.x)
	w.progress = w.reach.start_s + clampf(sd2.x, 0.0, w.reach.length)
	return w


## Surface current at a point: fastest mid-channel, slower near the walls.
func flow(w: Where, p: Vector3) -> Vector3:
	var r := w.reach
	var across := clampf(absf(w.d) / maxf(r.hw(w.s) + 0.03, 0.01), 0.0, 1.0)
	var v := r.dir * r.speed * (1.0 - 0.55 * across * across)
	var p2 := Vector2(p.x, p.z)
	for f in forces:
		var off := p2 - f.centre
		var dist := off.length()
		if dist < f.radius:
			var k := 1.0 - dist / f.radius
			v += f.push * k
			if dist > 0.001:
				v -= off / dist * f.pull * k
				if f.swirl != 0.0:
					# fastest near the eye, nothing at the rim
					v += Vector2(off.y, -off.x) / dist * f.swirl * sqrt(k)
	return Vector3(v.x, 0.0, v.y)


func point(idx: int, s: float, d: float, y_off := 0.0) -> Vector3:
	return reaches[idx].point(s, d, y_off)
