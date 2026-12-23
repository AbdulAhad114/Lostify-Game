class_name BoatTraffic
extends Node3D
## The working boats of the canal and harbour: moored ones riding the swell,
## a rower going up and down the canal, a launch crossing the harbour. Moving
## hulls shove the paper boat with their bow waves and wakes, block it like
## any wall, and stir the water shader.

var ctl: BoatController
var audio: AudioDirector
var colliders: Colliders
var wildlife: Wildlife

var _boats: Array[Dictionary] = []
var _t := 0.0


## A boat on its mooring: rides the swell and swings a little on its line.
func add_moored(n: Node3D, wl: Vector3, yaw: float, swell := 1.0) -> Dictionary:
	add_child(n)
	n.position = wl
	n.rotation.y = yaw
	var c := {"kind": "moored", "node": n, "pos": wl, "yaw": yaw, "swell": swell, "ph": randf() * 10.0}
	_hull_collider(c, n, wl, yaw)
	_boats.append(c)
	return c


## A boat going to and fro along pts (waterline points), pausing `wait`
## seconds at each end. Rowing boats animate their oars.
func add_shuttle(n: Node3D, pts: Array, speed: float, wait := 4.0, start := 0.0) -> Dictionary:
	add_child(n)
	var c := {"kind": "shuttle", "node": n, "pts": pts, "speed": speed, "wait": wait, "dist": start, "dir": 1.0,
		"hold": 0.0, "v": Vector3.ZERO, "pos": pts[0], "yaw": 0.0, "ph": randf() * 10.0, "stroke": 0.0, "rowing": n.has_node("OarL")}
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	c.total = total
	_hull_collider(c, n, pts[0], 0.0)
	_boats.append(c)
	_place(c, 0.0)
	return c


func _hull_collider(c: Dictionary, n: Node3D, wl: Vector3, yaw: float) -> void:
	var L: float = float(n.get_meta("length", 3.0))
	var B: float = float(n.get_meta("beam", 1.2))
	c.L = L
	c.B = B
	if colliders:
		var f := Vector2(-sin(yaw), -cos(yaw)) * maxf(L * 0.5 - B * 0.5, 0.05)
		c.shape = colliders.capsule(Vector2(wl.x, wl.z) - f, Vector2(wl.x, wl.z) + f, B * 0.5 + 0.02, 0.8, "boat")


## Take a boat away again (the Paper Run clears what is behind the boat).
func remove(c: Dictionary) -> void:
	_boats.erase(c)
	if colliders and c.has("shape"):
		colliders.shapes.erase(c.shape)
	(c.node as Node3D).queue_free()


func clear() -> void:
	for c: Dictionary in _boats.duplicate():
		remove(c)


func set_night(on: bool) -> void:
	for c: Dictionary in _boats:
		var l := (c.node as Node3D).get_node_or_null("CabinLight") as OmniLight3D
		if l:
			l.light_energy = 1.6 if on else 0.0


func _pos_on(pts: Array, d: float) -> Array:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var l := a.distance_to(b)
		if d <= l:
			return [a.lerp(b, d / maxf(l, 1e-4)), (b - a).normalized()]
		d -= l
	var n := pts.size()
	return [pts[n - 1], ((pts[n - 1] as Vector3) - (pts[n - 2] as Vector3)).normalized()]


func _place(c: Dictionary, dt: float) -> void:
	var at := _pos_on(c.pts, c.dist)
	var p: Vector3 = at[0]
	var fw: Vector3 = (at[1] as Vector3) * float(c.dir)
	var yaw := atan2(-fw.x, -fw.z)
	var old: Vector3 = c.pos
	c.v = (p - old) / dt if dt > 0.0 else Vector3.ZERO
	c.pos = p
	# turn round smoothly at the ends
	c.yaw = lerp_angle(float(c.yaw), yaw, 1.0 - exp(-dt * 1.5)) if dt > 0.0 else yaw
	var n: Node3D = c.node
	n.position = p
	n.rotation.y = c.yaw


func _physics_process(dt: float) -> void:
	_t += dt
	var bp := ctl.pos if ctl else Vector3(0, -100, 0)
	var floating := ctl != null and ctl.state == "float"
	var stir: Array = []
	for c: Dictionary in _boats:
		var n: Node3D = c.node
		var near := Vector2(bp.x - n.position.x, bp.z - n.position.z).length() < 40.0
		match c.kind:
			"moored":
				if not near:
					continue
				var s: float = c.swell
				var sw := Swell.at((c.pos as Vector3).x, (c.pos as Vector3).z)
				n.position = (c.pos as Vector3) + Vector3(0, sin(_t * 1.1 + c.ph) * 0.025 * s + sw.x * 0.85, 0)
				# a long hull bridges the short swell: it pitches and rolls with the slope, damped
				var fwm := Vector2(-sin(float(c.yaw)), -cos(float(c.yaw)))
				var slm := Vector2(sw.y, sw.z) * 0.6
				n.rotation = Vector3(sin(_t * 0.8 + c.ph) * 0.012 * s + atan(slm.dot(fwm)), float(c.yaw) + sin(_t * 0.13 + c.ph) * 0.04, sin(_t * 0.95 + c.ph * 1.3) * 0.025 * s - atan(slm.dot(Vector2(fwm.y, -fwm.x))))
				_idle_oars(c)
			"shuttle":
				_shuttle(c, dt, bp, floating)
				var sp: float = (c.v as Vector3).length()
				if sp > 0.05:
					stir.append(Vector4(n.position.x, n.position.y, n.position.z, clampf(sp * 0.8, 0.0, 1.5)))
					if floating:
						_wake(c, dt, bp, sp)
		if c.has("shape"):
			var sh: Colliders.Shape = c.shape
			var y: float = n.rotation.y
			var f := Vector2(-sin(y), -cos(y)) * maxf(float(c.L) * 0.5 - float(c.B) * 0.5, 0.05)
			sh.a = Vector2(n.position.x, n.position.z) - f
			sh.b = Vector2(n.position.x, n.position.z) + f
	if wildlife:
		wildlife.extra_stirrers = stir


func _shuttle(c: Dictionary, dt: float, bp: Vector3, floating: bool) -> void:
	var n: Node3D = c.node
	if c.hold > 0.0:
		c.hold = float(c.hold) - dt
		c.v = Vector3.ZERO
	else:
		# give way: wait while the paper boat is right ahead
		var fw := Vector3(-sin(float(c.yaw)), 0, -cos(float(c.yaw)))
		var rel := Vector3(bp.x - n.position.x, 0, bp.z - n.position.z)
		var ahead := rel.dot(fw)
		var side := absf(rel.dot(Vector3(fw.z, 0, -fw.x)))
		var blocked := floating and ahead > 0.0 and ahead < float(c.L) * 0.5 + 1.0 and side < float(c.B) * 0.5 + 0.25
		var sp: float = c.speed
		if c.rowing:
			sp *= 0.55 + 0.45 * maxf(sin(float(c.stroke) * TAU), 0.0) * 1.6
		if not blocked:
			c.dist = float(c.dist) + float(c.dir) * sp * dt
			c.stroke = float(c.stroke) + dt * 0.4
		if c.dist >= c.total:
			c.dist = c.total
			c.dir = -1.0
			c.hold = c.wait
		elif c.dist <= 0.0:
			c.dist = 0.0
			c.dir = 1.0
			c.hold = c.wait
	_place(c, dt)
	# swell, and a little squat by the stern when under way
	var sp2: float = (c.v as Vector3).length()
	n.position.y += sin(_t * 1.2 + c.ph) * 0.02
	n.rotation.x = -sp2 * 0.02 + sin(_t * 0.9 + c.ph) * 0.01
	n.rotation.z = sin(_t * 1.05 + c.ph) * 0.02
	if c.rowing:
		var ph: float = fmod(float(c.stroke), 1.0)
		var moving := sp2 > 0.05
		for nm: String in ["OarL", "OarR"]:
			var o := n.get_node(nm) as Node3D
			var sx := -1.0 if nm == "OarL" else 1.0
			if moving:
				# pull (blade in, sweeping aft) then recover (blade up, forward)
				var sweep := cos(ph * TAU) * 0.55
				var lift := -0.12 if ph < 0.5 else 0.12
				o.rotation = Vector3(lift, sx * sweep, 0)
			else:
				o.rotation = Vector3(0.1, sx * 0.3, 0)
		var sailor := n.get_node_or_null("Sailor") as Node3D
		if sailor:
			# lean back through the pull, forward on the recovery
			var t := 0.5 - 0.5 * cos(ph * TAU) if moving else 0.4
			PersonKit.blend(sailor, "row_catch", "row_finish", t)
		if moving and audio and ph < 0.05 and float(c.get("last_ph", 1.0)) > 0.5 and n.position.distance_to(bp) < 8.0:
			audio.sfx_at("sfx_splash_small", n.position, -14.0)
		c.last_ph = ph


## A rower holding the boat against the stream: slow, short strokes, the
## blades just dipping, about one every five seconds.
func _idle_oars(c: Dictionary) -> void:
	var n: Node3D = c.node
	var sailor := n.get_node_or_null("Sailor") as Node3D
	if sailor == null or not n.has_node("OarL"):
		return
	var ph := fmod(_t * 0.2 + float(c.ph), 1.0)
	for nm: String in ["OarL", "OarR"]:
		var o := n.get_node(nm) as Node3D
		var sx := -1.0 if nm == "OarL" else 1.0
		o.rotation = Vector3(-0.06 if ph < 0.5 else 0.1, sx * (0.15 + cos(ph * TAU) * 0.25), 0)
	PersonKit.blend(sailor, "row_catch", "row_finish", 0.35 + 0.25 * (0.5 - 0.5 * cos(ph * TAU)))


## Bow wave and wake: push the paper boat away from the hull and along with it,
## and rock it. Strongest close in, at speed.
func _wake(c: Dictionary, dt: float, bp: Vector3, sp: float) -> void:
	var n: Node3D = c.node
	var fw := Vector3(-sin(float(c.yaw)), 0, -cos(float(c.yaw)))
	var rel := Vector3(bp.x - n.position.x, 0, bp.z - n.position.z)
	var along := rel.dot(fw)
	var lat_v := rel - fw * along
	var half: float = c.L * 0.5
	var clamped := clampf(along, -half, half)
	var off := rel - fw * clamped
	var dist := maxf(off.length() - float(c.B) * 0.5, 0.0)
	var reach := 2.2 + sp
	if dist > reach:
		return
	var k := 1.0 - dist / reach
	var away := off.normalized() if off.length() > 1e-4 else lat_v.normalized()
	# the wake spreads out behind; the bow wave pushes ahead and aside
	var behind := clampf(-(along + half) / 3.0, 0.0, 1.0)
	ctl.ext_accel += (away * (0.6 + 0.3 * behind) + fw * 0.25 * (1.0 - behind)) * sp * k * k * 1.4
	ctl.heel_v += sin(_t * 7.0 + dist * 9.0) * sp * k * 10.0 * dt
