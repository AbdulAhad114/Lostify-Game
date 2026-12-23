class_name Regatta
extends Node3D
## The other boats in the race (Chapter 4). Each is a toy some child made
## or was given, and sails its own way: the clockwork steamer is steady, the
## yacht is quick in open water, the cork raft is slow but nothing stops it,
## the RC boat flies on the straights and stalls in rough water.
##
## Rivals are not physics bodies: each rides the course at its own pace
## (the current plus its own push, eased so the race stays close), keeps to
## a lane, takes its own side at each split, falls over the dam with
## everyone else, and shoves the paper boat if they meet. The chapter asks
## it for places and who's just ahead.

signal finished(rival: Dictionary)

const R_BOAT := 0.085            # collision radius of a toy boat

var ch: Chapter1
var rivals: Array = []          # dictionaries, see add()
var running := false
var clock := 0.0
var finish_prog := INF
var lane_cb: Callable           # (rival, idx, s) -> d
var rough_cb: Callable          # (idx, s, d) -> 0..1 how rough the water is here
var _bump_cool := 0.0
var _rng := RandomNumberGenerator.new()


func setup(chapter: Chapter1, lanes: Callable, rough: Callable, finish_at: float) -> void:
	ch = chapter
	lane_cb = lanes
	rough_cb = rough
	finish_prog = finish_at
	_rng.seed = 404


## A rival: its model, its skipper's name, and how it sails.
##   push:   its own speed over the current (m/s)
##   rough:  how much rough water slows it (0 none .. 1 stops)
##   mass:   how hard it shoves when boats meet
##   picks:  {split name: "left"/"right"}
func add(node: Node3D, boat_name: String, kid: String, push: float, rough: float, mass: float, picks: Dictionary, lane: float) -> Dictionary:
	add_child(node)
	var r := {"node": node, "name": boat_name, "kid": kid, "push": push, "rough": rough, "mass": mass, "picks": picks,
		"lane": lane, "idx": 0, "s": 0.0, "d": lane, "prog": 0.0, "fall_t": -1.0, "fall_from": 0.0, "stun": 0.0,
		"spin": 0.0, "done": false, "time": 0.0, "ph": _rng.randf() * TAU, "y": 0.0, "heading": 0.0, "vd": 0.0}
	rivals.append(r)
	return r


## Put every rival on the course at a progress (distance along it) and lane.
func place(r: Dictionary, prog: float, d: float) -> void:
	var idx := 0
	for i in ch.course.reaches.size():
		var rr: WaterCourse.Reach = ch.course.reaches[i]
		if prog >= rr.start_s and prog <= rr.start_s + rr.length:
			idx = i
			break
	var reach: WaterCourse.Reach = ch.course.reaches[idx]
	r.idx = idx
	r.s = prog - reach.start_s
	r.d = d
	r.prog = prog
	r.fall_t = -1.0
	r.stun = 0.0
	r.spin = 0.0
	r.done = false
	r.y = reach.water_y(r.s)
	_pose(r, 0.0)


func player_prog() -> float:
	if ch.ctl == null or ch.ctl.where == null:
		return 0.0
	return ch.ctl.where.progress


## 1 for first. A finished rival counts ahead of a player still racing.
func place_of_player() -> int:
	var p := player_prog()
	var n := 1
	for r: Dictionary in rivals:
		if r.done or float(r.prog) > p:
			n += 1
	return n


## The rival just ahead of the player (or {} if leading).
func just_ahead() -> Dictionary:
	var p := player_prog()
	var best := {}
	var gap := INF
	for r: Dictionary in rivals:
		var g: float = float(r.prog) - p
		if g > 0.0 and g < gap and not r.done:
			gap = g
			best = r
	return best


func _physics_process(dt: float) -> void:
	if ch == null:
		return
	_bump_cool = maxf(_bump_cool - dt, 0.0)
	if not running:
		for r: Dictionary in rivals:
			_pose(r, dt)
		return
	clock += dt
	var pp := player_prog()
	for r: Dictionary in rivals:
		_step(r, dt, pp)
		_pose(r, dt)
	_meet_player()
	_keep_apart()


func _step(r: Dictionary, dt: float, pp: float) -> void:
	var reaches := ch.course.reaches
	var reach: WaterCourse.Reach = reaches[r.idx]
	var s: float = r.s
	var d: float = r.d
	# the current, slower near the banks
	var hw := reach.hw(clampf(s, 0.0, reach.length))
	var cur := reach.speed * (1.0 - 0.45 * pow(clampf(absf(d) / maxf(hw, 0.1), 0.0, 1.0), 2.0))
	var push: float = r.push
	if r.done:
		push = 0.0
		cur *= 0.4
	# keep it a race: ease off well ahead, dig in well behind
	var gap: float = float(r.prog) - pp
	var band := 1.0
	if gap > 4.0:
		band = lerpf(1.0, 0.55, clampf((gap - 4.0) / 8.0, 0.0, 1.0))
	elif gap < -6.0:
		band = lerpf(1.0, 1.6, clampf((-gap - 6.0) / 10.0, 0.0, 1.0))
	# rough water slows the boats that don't like it
	var rough: float = rough_cb.call(int(r.idx), s, d) if rough_cb.is_valid() else 0.0
	var v := cur + push * band * (1.0 - rough * float(r.rough))
	if float(r.stun) > 0.0:
		r.stun = float(r.stun) - dt
		v *= 0.15
		r.spin = float(r.spin) + dt * 6.0
	else:
		r.spin = lerp_angle(float(r.spin), 0.0, 1.0 - exp(-dt * 3.0))
	s += maxf(v, 0.02) * dt
	# steer for its lane
	var want: float = lane_cb.call(r, int(r.idx), s) if lane_cb.is_valid() else float(r.lane)
	var vd := clampf((want - d) * 1.2, -0.45, 0.45)
	r.vd = lerpf(float(r.vd), vd, 1.0 - exp(-dt * 3.0))
	d += float(r.vd) * dt
	d = clampf(d, -hw + 0.08, hw - 0.08)
	# into the next reach (over the edge if it's a drop)
	if s > reach.length and int(r.idx) < reaches.size() - 1:
		if reach.drop:
			r.fall_t = 0.0
			r.fall_from = reach.water_y(reach.length)
		s -= reach.length
		r.idx = int(r.idx) + 1
		reach = reaches[r.idx]
		var nd := reach.right.dot((reaches[int(r.idx) - 1] as WaterCourse.Reach).right)
		d *= signf(nd) if nd != 0.0 else 1.0
	r.s = s
	r.d = d
	r.prog = reach.start_s + clampf(s, 0.0, reach.length)
	if not r.done and float(r.prog) >= finish_prog:
		r.done = true
		r.time = clock
		finished.emit(r)


func _pose(r: Dictionary, dt: float) -> void:
	var reach: WaterCourse.Reach = ch.course.reaches[r.idx]
	var s: float = r.s
	var p := reach.point(s, float(r.d), 0.0)
	var y := p.y
	if float(r.fall_t) >= 0.0:
		r.fall_t = float(r.fall_t) + dt
		var t := clampf(float(r.fall_t) / 0.75, 0.0, 1.0)
		y = lerpf(float(r.fall_from), p.y, t * t)
		if t >= 1.0:
			r.fall_t = -1.0
	var tt := Time.get_ticks_msec() / 1000.0 + float(r.ph)
	var rough: float = rough_cb.call(int(r.idx), s, float(r.d)) if rough_cb.is_valid() else 0.0
	var bob := sin(tt * 2.1) * 0.004 + sin(tt * 7.0) * 0.006 * rough
	var n: Node3D = r.node
	n.position = Vector3(p.x, y + bob, p.z)
	var yaw := atan2(reach.dir.x, reach.dir.y) + atan2(float(r.vd), 0.5) * 0.8 + float(r.spin)
	r.heading = yaw
	n.rotation = Vector3(sin(tt * 1.7) * 0.03 + sin(tt * 9.0) * 0.08 * rough, yaw, sin(tt * 1.3 + 1.0) * 0.04 + sin(tt * 8.0) * 0.1 * rough)
	if float(r.fall_t) >= 0.0:
		n.rotation.x = 0.5 * sin(PI * clampf(float(r.fall_t) / 0.75, 0.0, 1.0))
	# the clockwork key turns, the RC prop spins
	var key := n.get_node_or_null("Key") as Node3D
	if key:
		key.rotation.z = tt * 3.0
	var prop := n.get_node_or_null("Prop") as Node3D
	if prop:
		prop.rotation.y = tt * 40.0


## Two toy boats meeting: they shove each other apart, the heavier one less.
func _meet_player() -> void:
	if ch.state != "play" or ch.ctl == null or ch.ctl.state != "float":
		return
	var bp := ch.ctl.pos
	for r: Dictionary in rivals:
		var n: Node3D = r.node
		var off := Vector2(bp.x - n.position.x, bp.z - n.position.z)
		var dist := off.length()
		if dist > R_BOAT * 2.0 or absf(bp.y - n.position.y) > 0.3 or dist < 0.0001:
			continue
		var nrm := off / dist
		var overlap := R_BOAT * 2.0 - dist
		var m: float = r.mass
		ch.ctl.pos += Vector3(nrm.x, 0, nrm.y) * overlap * m / (m + 1.0)
		var rel := ch.ctl.vel.dot(Vector3(-nrm.x, 0, -nrm.y))
		ch.ctl.vel += Vector3(nrm.x, 0, nrm.y) * (maxf(rel, 0.0) + 0.12) * m / (m + 1.0)
		# the rival is nudged across too
		var reach: WaterCourse.Reach = ch.course.reaches[r.idx]
		r.d = float(r.d) - reach.right.dot(nrm) * overlap / (m + 1.0)
		r.vd = float(r.vd) - reach.right.dot(nrm) * 0.2
		if _bump_cool <= 0.0:
			_bump_cool = 0.6
			ch.audio.sfx_at("sfx_bump", bp, -6.0)
			ch.cam.shake = maxf(ch.cam.shake, 0.15)
			if not ch.ctl.invulnerable:
				ch.ctl.wet = minf(ch.ctl.wet + 0.01, 1.0)


func _keep_apart() -> void:
	for i in rivals.size():
		var a: Dictionary = rivals[i]
		for j in range(i + 1, rivals.size()):
			var b: Dictionary = rivals[j]
			if a.idx != b.idx or absf(float(a.s) - float(b.s)) > R_BOAT * 2.5:
				continue
			var dd := float(a.d) - float(b.d)
			if absf(dd) < R_BOAT * 2.2:
				var push := (R_BOAT * 2.2 - absf(dd)) * 0.5 * (1.0 if dd >= 0.0 else -1.0)
				a.d = float(a.d) + push
				b.d = float(b.d) - push


## Knock a rival back (a wave broke over it): it spins and loses way.
func swamp(r: Dictionary) -> void:
	r.stun = 2.2
	r.prog = float(r.prog) - 0.0
