class_name ChannelKit
extends RefCounted
## Geometry that follows a WaterCourse reach: the water surface itself,
## stone-lined drainage channels, the lane floor either side, lane walls,
## slab lids and round culvert pipes. Everything is built in reach space
## (s = along, d = right of centre, y relative to the water there) so a
## future chapter only has to describe its course to get its channels.


## World point at (s, d) with y measured from the water surface there.
static func wp(r: WaterCourse.Reach, s: float, d: float, y: float) -> Vector3:
	return r.point(s, d, y)


static func side(r: WaterCourse.Reach) -> Vector3:
	return Vector3(r.right.x, 0, r.right.y)


static func fwd(r: WaterCourse.Reach) -> Vector3:
	return Vector3(r.dir.x, 0, r.dir.y)


## Quad from s0 to s1 between two (d, y) points, facing `out` (in d/y space).
static func strip(k: MeshKit, r: WaterCourse.Reach, s0: float, s1: float, p0: Vector2, p1: Vector2, out: Vector2, col := Color.WHITE, p0_end := Vector2.INF, p1_end := Vector2.INF) -> void:
	var q0 := p0 if p0_end == Vector2.INF else p0_end
	var q1 := p1 if p1_end == Vector2.INF else p1_end
	var o := side(r) * out.x + Vector3.UP * out.y
	k.face([wp(r, s0, p0.x, p0.y), wp(r, s0, p1.x, p1.y), wp(r, s1, q1.x, q1.y), wp(r, s1, q0.x, q0.y)], o, col)


## Water surface between d_l and d_r (wider than the hull limit: the wetted
## look reaches the walls).
static func water(parent: Node3D, r: WaterCourse.Reach, d_l: float, d_r: float, mat: Material, s0 := 0.0, s1 := -1.0, d_l_end := INF, d_r_end := INF) -> MeshInstance3D:
	if s1 < 0.0:
		s1 = r.length
	var k := MeshKit.new()
	var e_l := d_l if d_l_end == INF else d_l_end
	var e_r := d_r if d_r_end == INF else d_r_end
	k.face([wp(r, s0, d_l, 0), wp(r, s0, d_r, 0), wp(r, s1, e_r, 0), wp(r, s1, e_l, 0)], Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Water_" + r.name
	parent.add_child(mi)
	return mi


## A stone-lined channel: bed, two inner walls, and the lane floor out to
## the lane walls. `cfg`:
##   s0, s1      extent along the reach (overlap bends a little)
##   depth       bed below the water (0.05)
##   lip         lane floor above the water (0.085)
##   d_l, d_r    lane walls, measured from the centre (negative = left)
##   wall_h      height of the lane walls above the lane floor (0 = none)
##   chan, floor, wall: WorldBuilder material keys
static func channel(b: WorldBuilder, r: WaterCourse.Reach, cfg: Dictionary) -> void:
	var s0: float = cfg.get("s0", 0.0)
	var s1: float = cfg.get("s1", r.length)
	var depth: float = cfg.get("depth", 0.035)
	var lip: float = cfg.get("lip", 0.085)
	var gap := 0.005
	var hw0 := r.hw(s0) + gap
	var hw1 := r.hw(s1) + gap
	var chan: String = cfg.get("chan", "chan")
	var flr: String = cfg.get("floor", "cobble")
	var ck := b.k(chan)
	var bed: bool = cfg.get("bed", true)
	# bed (dark, silted)
	if bed:
		strip(b.k(cfg.get("bed_mat", "pan")), r, s0, s1, Vector2(-hw0, -depth), Vector2(hw0, -depth), Vector2.UP, Color(0.9, 0.86, 0.78), Vector2(-hw1, -depth), Vector2(hw1, -depth))
	# inner walls, with a coping block on top
	if bed:
		strip(ck, r, s0, s1, Vector2(-hw0, -depth), Vector2(-hw0, lip), Vector2.RIGHT, Color.WHITE, Vector2(-hw1, -depth), Vector2(-hw1, lip))
		strip(ck, r, s0, s1, Vector2(hw0, -depth), Vector2(hw0, lip), Vector2.LEFT, Color.WHITE, Vector2(hw1, -depth), Vector2(hw1, lip))
	var cope := 0.06
	if cfg.get("coping", true):
		var cpk := b.k(cfg.get("coping_mat", "coping"))
		for sgn: float in [-1.0, 1.0]:
			strip(cpk, r, s0, s1, Vector2(sgn * hw0, lip + 0.012), Vector2(sgn * (hw0 + cope), lip + 0.012), Vector2.UP, Color.WHITE, Vector2(sgn * hw1, lip + 0.012), Vector2(sgn * (hw1 + cope), lip + 0.012))
			strip(cpk, r, s0, s1, Vector2(sgn * hw0, lip), Vector2(sgn * hw0, lip + 0.012), Vector2(-sgn, 0), Color.WHITE, Vector2(sgn * hw1, lip), Vector2(sgn * hw1, lip + 0.012))
			strip(cpk, r, s0, s1, Vector2(sgn * (hw0 + cope), lip), Vector2(sgn * (hw0 + cope), lip + 0.012), Vector2(sgn, 0), Color.WHITE, Vector2(sgn * (hw1 + cope), lip), Vector2(sgn * (hw1 + cope), lip + 0.012))
	else:
		cope = 0.0
	# lane floor
	var d_l: float = cfg.get("d_l", -0.6)
	var d_r: float = cfg.get("d_r", 0.6)
	var fk := b.k(flr)
	if d_l < -hw0 - cope:
		strip(fk, r, s0, s1, Vector2(d_l, lip), Vector2(-hw0 - cope, lip), Vector2.UP, Color.WHITE, Vector2(d_l, lip), Vector2(-hw1 - cope, lip))
	if d_r > hw0 + cope:
		strip(fk, r, s0, s1, Vector2(hw0 + cope, lip), Vector2(d_r, lip), Vector2.UP, Color.WHITE, Vector2(hw1 + cope, lip), Vector2(d_r, lip))
	# lane walls
	var wall_h: float = cfg.get("wall_h", 0.0)
	if wall_h > 0.0:
		var wk := b.k(cfg.get("wall", "lane_wall"))
		var wl: float = cfg.get("wall_h_l", wall_h)
		var wr: float = cfg.get("wall_h_r", wall_h)
		if wl > 0.0:
			strip(wk, r, s0, s1, Vector2(d_l, lip - 0.05), Vector2(d_l, lip + wl), Vector2.RIGHT)
			_wall_cap(b, r, s0, s1, d_l, -1.0, lip + wl, cfg)
		if wr > 0.0:
			strip(wk, r, s0, s1, Vector2(d_r, lip - 0.05), Vector2(d_r, lip + wr), Vector2.LEFT)
			_wall_cap(b, r, s0, s1, d_r, 1.0, lip + wr, cfg)


static func _wall_cap(b: WorldBuilder, r: WaterCourse.Reach, s0: float, s1: float, d: float, sgn: float, top: float, cfg: Dictionary) -> void:
	if not cfg.get("wall_cap", true):
		return
	var t := 0.24
	var ck := b.k(cfg.get("coping_mat", "coping"))
	strip(ck, r, s0, s1, Vector2(d - sgn * 0.02, top + 0.05), Vector2(d + sgn * t, top + 0.05), Vector2.UP)
	strip(ck, r, s0, s1, Vector2(d - sgn * 0.02, top), Vector2(d - sgn * 0.02, top + 0.05), Vector2(-sgn, 0))
	# back of the wall, for anything seen from above
	strip(b.k(cfg.get("wall", "lane_wall")), r, s0, s1, Vector2(d + sgn * t, top), Vector2(d + sgn * t, top - 1.2), Vector2(sgn, 0))


## A slab lid over the channel (a covered slot), with a lintel face at s0.
static func lid(b: WorldBuilder, r: WaterCourse.Reach, s0: float, s1: float, under: float, top: float, half: float, key: String) -> void:
	var k := b.k(key)
	strip(k, r, s0, s1, Vector2(-half, under), Vector2(half, under), Vector2.DOWN, Color(0.6, 0.6, 0.6))
	k.face([wp(r, s0, -half, under), wp(r, s0, half, under), wp(r, s0, half, top), wp(r, s0, -half, top)], -fwd(r))


## Round culvert pipe along the reach, axis at absolute height `cy`.
## Only the inside is built (the outside is buried).
static func pipe(b: WorldBuilder, r: WaterCourse.Reach, cy: float, radius: float, key: String, segs := 20, s0 := 0.0, s1 := -1.0) -> void:
	if s1 < 0.0:
		s1 = r.length
	var k := b.k(key)
	var sd := side(r)
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var o0 := sd * cos(a0) + Vector3.UP * sin(a0)
		var o1 := sd * cos(a1) + Vector3.UP * sin(a1)
		var c0 := r.point(s0, 0, 0)
		c0.y = cy
		var c1 := r.point(s1, 0, 0)
		c1.y = cy
		var shade := 0.75 + 0.25 * clampf(-sin((a0 + a1) * 0.5) * 0.5 + 0.5, 0.0, 1.0)
		var col := Color(shade, shade, shade)
		# silt line: darker below the waterline
		if sin((a0 + a1) * 0.5) * radius + cy < r.water_y(0) + 0.02:
			col = Color(0.45, 0.42, 0.36)
		k.face([c0 + o0 * radius, c0 + o1 * radius, c1 + o1 * radius, c1 + o0 * radius], -(o0 + o1).normalized(), col)


## Square-to-round headwall face around a pipe mouth, in a wall facing
## `normal` (horizontal). Fills the gap between a round pipe and a square hole.
static func pipe_collar(k: MeshKit, centre: Vector3, normal: Vector3, radius: float, half: float, segs := 20, col := Color.WHITE) -> void:
	var u := normal.cross(Vector3.UP).normalized()
	for i in segs:
		var a0 := TAU * (i + 0.5) / segs
		var a1 := TAU * (i + 1.5) / segs
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var q0 := d0 / maxf(absf(d0.x), absf(d0.y)) * half
		var q1 := d1 / maxf(absf(d1.x), absf(d1.y)) * half
		var c0 := centre + u * d0.x * radius + Vector3.UP * d0.y * radius
		var c1 := centre + u * d1.x * radius + Vector3.UP * d1.y * radius
		var s0 := centre + u * q0.x + Vector3.UP * q0.y
		var s1 := centre + u * q1.x + Vector3.UP * q1.y
		# corners of the square need their own triangle
		k.face([c0, c1, s1, s0], normal, col)
		var corner := Vector2(signf(d0.x + d1.x), signf(d0.y + d1.y)) * half
		if absf(q0.x) > half - 1e-4 and absf(q1.y) > half - 1e-4 or absf(q0.y) > half - 1e-4 and absf(q1.x) > half - 1e-4:
			k.face([s0, s1, centre + u * corner.x + Vector3.UP * corner.y], normal, col)
		# pipe wall thickness ring
		k.face([c0, c1, c1 - normal * 0.06, c0 - normal * 0.06], -(c0 + c1 - centre * 2.0).normalized(), col.darkened(0.2))
