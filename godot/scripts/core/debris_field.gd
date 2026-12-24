class_name DebrisField
extends Node3D
## Things the current carries: leaves (many, visual, one MultiMesh per
## variant) and solid floaters (twigs, a bottle) that the boat bumps and
## shoves. Each item lives in a stretch of the course and is recycled to the
## top of that stretch when it drifts out, so the water never runs empty.

var course: WaterCourse
var colliders: Colliders
var rng := RandomNumberGenerator.new()


class Leaf:
	var pos := Vector3.ZERO
	var yaw := 0.0
	var spin := 0.0
	var hint := 0
	var lo := 0          # reach range it lives in
	var hi := 0
	var mm: MultiMesh
	var slot := 0


class Floater:
	var node: Node3D
	var shape: Colliders.Shape
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var yaw := 0.0
	var spin := 0.0
	var half_len := 0.05
	var r := 0.01
	var hint := 0
	var lo := 0
	var hi := 0
	var sink := 0.0      # how low it rides

	func shove(v: Vector3) -> void:
		vel += v * 0.8
		spin += randf_range(-1.5, 1.5) * v.length() * 10.0


var leaves: Array[Leaf] = []
var floaters: Array[Floater] = []
var _mms: Array[MultiMesh] = []
var _tmp: Array = []


func setup(c: WaterCourse, cols: Colliders, seed_value := 1) -> void:
	course = c
	colliders = cols
	rng.seed = seed_value


## n leaves drifting in reaches lo..hi.
func add_leaves(n: int, lo: int, hi: int) -> void:
	var per := ceili(n / 4.0)
	var start_mm := _mms.size()
	for v in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Props.leaf_mesh(v)
		mm.instance_count = per
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_mms.append(mm)
	for i in per * 4:
		var l := Leaf.new()
		l.lo = lo
		l.hi = hi
		l.mm = _mms[start_mm + i % 4]
		l.slot = i / 4
		_respawn_leaf(l, true)
		leaves.append(l)


func _random_spot(lo: int, hi: int, anywhere: bool) -> Array:
	var idx := rng.randi_range(lo, hi) if anywhere else lo
	var r := course.reaches[idx]
	var s := rng.randf_range(0.0, r.length) if anywhere else rng.randf_range(0.0, minf(0.5, r.length))
	var hw := r.hw(s)
	var d := rng.randf_range(-hw * 0.8, hw * 0.8)
	return [idx, r.point(s, d)]


func _respawn_leaf(l: Leaf, anywhere: bool) -> void:
	var spot := _random_spot(l.lo, l.hi, anywhere)
	l.hint = spot[0]
	l.pos = spot[1]
	l.yaw = rng.randf() * TAU
	l.spin = rng.randf_range(-0.6, 0.6)


func add_floater(mesh: Mesh, half_len: float, r: float, lo: int, hi: int, sink := 0.0, scale := Vector3.ONE) -> Floater:
	var f := Floater.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = scale
	f.node = Node3D.new()
	f.node.add_child(mi)
	add_child(f.node)
	f.half_len = half_len
	f.r = r
	f.lo = lo
	f.hi = hi
	f.sink = sink
	f.shape = colliders.capsule(Vector2.ZERO, Vector2.ZERO, r, 0.5, "floater")
	f.shape.owner = f
	_respawn_floater(f, true)
	floaters.append(f)
	return f


func _respawn_floater(f: Floater, anywhere: bool) -> void:
	var spot := _random_spot(f.lo, f.hi, anywhere)
	f.hint = spot[0]
	f.pos = spot[1]
	f.vel = Vector3.ZERO
	f.yaw = rng.randf() * TAU
	f.spin = rng.randf_range(-0.3, 0.3)


func step(dt: float, t: float) -> void:
	for l in leaves:
		var w := course.locate(l.pos, l.hint)
		l.hint = w.idx
		if w.idx > l.hi or (w.reach.drop and w.s > w.reach.length - 0.02) or w.s > w.reach.length + 0.3:
			_respawn_leaf(l, false)
			continue
		var v := course.flow(w, l.pos)
		l.pos += v * dt
		var lim := w.reach.hw(w.s) - 0.012
		if absf(w.d) > lim:
			l.pos -= Vector3(w.reach.right.x, 0, w.reach.right.y) * (absf(w.d) - lim) * signf(w.d)
		l.pos.y = w.water_y + 0.0015 + sin(t * 2.0 + l.yaw * 3.0) * 0.0006
		l.yaw += l.spin * dt
		var b := Basis(Vector3.UP, l.yaw) * Basis(Vector3.RIGHT, sin(t * 1.3 + l.yaw) * 0.05)
		l.mm.set_instance_transform(l.slot, Transform3D(b, l.pos))
	for f in floaters:
		var w := course.locate(f.pos, f.hint)
		f.hint = w.idx
		if w.idx > f.hi or (w.reach.drop and w.s > w.reach.length - 0.02) or w.s > w.reach.length + 0.3:
			_respawn_floater(f, false)
			continue
		var cur := course.flow(w, f.pos)
		f.vel = f.vel.lerp(cur, 1.0 - exp(-dt * 1.2))
		f.pos += f.vel * dt
		var dir := Vector2(sin(f.yaw), cos(f.yaw))
		var reach := f.r + absf(dir.dot(w.reach.right)) * f.half_len
		var lim := w.reach.hw(w.s) - reach
		if absf(w.d) > lim:
			f.pos -= Vector3(w.reach.right.x, 0, w.reach.right.y) * (absf(w.d) - lim) * signf(w.d)
			f.spin += 0.5 * signf(w.d) * dt * 10.0
		# rocks and the like stop floaters too (but they don't hurt them)
		colliders.resolve(Vector2(f.pos.x, f.pos.z), f.r + f.half_len * 0.5, _tmp, f)
		var q: Vector2 = _tmp[0]
		f.pos.x = q.x
		f.pos.z = q.y
		f.spin *= 1.0 - dt * 0.8
		f.yaw += f.spin * dt
		f.pos.y = w.water_y - f.sink
		var c := Vector2(f.pos.x, f.pos.z)
		f.shape.a = c - dir * f.half_len
		f.shape.b = c + dir * f.half_len
		f.node.position = f.pos + Vector3(0, sin(t * 1.9 + f.yaw) * 0.0008, 0)
		f.node.rotation = Vector3(0, f.yaw, sin(t * 1.4 + f.yaw) * 0.04)
