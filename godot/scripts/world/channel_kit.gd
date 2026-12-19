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
	# "batter": the walls lean back this far at the top, a trapezoid channel
	var bat: float = cfg.get("batter", 0.0)
	if bed:
		strip(ck, r, s0, s1, Vector2(-hw0, -depth), Vector2(-hw0 - bat, lip), Vector2(1, bat / (lip + depth)), Color.WHITE, Vector2(-hw1, -depth), Vector2(-hw1 - bat, lip))
		strip(ck, r, s0, s1, Vector2(hw0, -depth), Vector2(hw0 + bat, lip), Vector2(-1, bat / (lip + depth)), Color.WHITE, Vector2(hw1, -depth), Vector2(hw1 + bat, lip))
	hw0 += bat
	hw1 += bat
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
## `hole` (s from, s to) leaves the two crown segments open there, for a
## shaft or gully connection coming down from above.
static func pipe(b: WorldBuilder, r: WaterCourse.Reach, cy: float, radius: float, key: String, segs := 20, s0 := 0.0, s1 := -1.0, hole := Vector2.ZERO) -> void:
	if s1 < 0.0:
		s1 = r.length
	if hole.y > hole.x:
		var top := [segs / 4 - 1, segs / 4]
		_pipe_part(b, r, cy, radius, key, segs, s0, hole.x, [])
		_pipe_part(b, r, cy, radius, key, segs, hole.x, hole.y, top)
		_pipe_part(b, r, cy, radius, key, segs, hole.y, s1, [])
		return
	_pipe_part(b, r, cy, radius, key, segs, s0, s1, [])


static func _pipe_part(b: WorldBuilder, r: WaterCourse.Reach, cy: float, radius: float, key: String, segs: int, s0: float, s1: float, skip: Array) -> void:
	var k := b.k(key)
	var sd := side(r)
	for i in segs:
		if i in skip:
			continue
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


## Cast joint rings inside a culvert every `spacing` metres: a raised band
## that catches the light, with a rust-brown weep stain under each joint.
static func pipe_ribs(b: WorldBuilder, r: WaterCourse.Reach, cy: float, radius: float, key: String, spacing := 1.1, segs := 20) -> void:
	var k := b.k(key)
	var sd := side(r)
	var f := fwd(r)
	var w := 0.035
	var t := 0.014
	var s := spacing
	while s < r.length - 0.3:
		var c := r.point(s, 0, 0)
		c.y = cy
		var wl := r.water_y(s)
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			if sin(a0) * radius + cy < wl - 0.01 and sin(a1) * radius + cy < wl - 0.01:
				continue
			var o0 := sd * cos(a0) + Vector3.UP * sin(a0)
			var o1 := sd * cos(a1) + Vector3.UP * sin(a1)
			var ri := radius - t
			var col := Color(0.86, 0.85, 0.82)
			k.face([c - f * w + o0 * ri, c - f * w + o1 * ri, c + f * w + o1 * ri, c + f * w + o0 * ri], -(o0 + o1).normalized(), col)
			k.face([c - f * w + o0 * radius, c - f * w + o1 * radius, c - f * w + o1 * ri, c - f * w + o0 * ri], -f, col.darkened(0.15))
			k.face([c + f * w + o0 * radius, c + f * w + o1 * radius, c + f * w + o1 * ri, c + f * w + o0 * ri], f, col.darkened(0.1))
			# rust weep running down the wall from the joint, on the lower sides
			var mid := (a0 + a1) * 0.5
			if absf(cos(mid)) > 0.75 and sin(mid) < 0.3:
				var rr := radius * cos(PI / segs) - 0.003
				k.face([c + f * (w + 0.002) + o0 * rr, c + f * (w + 0.002) + o1 * rr, c + f * (w + 0.09) + o1 * rr, c + f * (w + 0.09) + o0 * rr], -(o0 + o1).normalized(), Color(0.5, 0.33, 0.2))
		s += spacing


## Slime and algae at the waterline on a channel wall: a band from y0 to y1
## (relative to the water) on the wall at offset d, facing `face` (+1 toward
## +d, -1 toward -d). Texture v = 1 sits on the waterline.
static func algae_band(b: WorldBuilder, r: WaterCourse.Reach, s0: float, s1: float, d: float, face: float, y0 := -0.02, y1 := 0.06, key := "algae", u_len := 0.45) -> void:
	var k := b.k(key)
	var u1 := (s1 - s0) / u_len
	var off := d + face * 0.003
	k.face([wp(r, s0, off, y0), wp(r, s1, off, y0), wp(r, s1, off, y1), wp(r, s0, off, y1)], side(r) * face, Color.WHITE,
		[Vector2(0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(0, 0)])


## The same band inside a round culvert, on both sides at the waterline.
static func pipe_algae(b: WorldBuilder, r: WaterCourse.Reach, cy: float, radius: float, s0: float, s1: float, height := 0.07, key := "algae", segs := 20) -> void:
	var k := b.k(key)
	var ri := radius * cos(PI / segs) - 0.006
	var sd := side(r)
	for sgn: float in [-1.0, 1.0]:
		var pts: Array = []
		var uvs: Array = []
		var steps := 3
		for j in steps + 1:
			var yy := r.water_y(s0) - 0.012 + height * j / steps - cy
			var xx := sqrt(maxf(ri * ri - yy * yy, 0.0)) * sgn
			pts.append(Vector2(xx, yy))
			uvs.append(1.0 - float(j) / steps)
		var u1 := (s1 - s0) / 0.45
		for j in steps:
			var a: Vector2 = pts[j]
			var c: Vector2 = pts[j + 1]
			var p0 := r.point(s0, 0, 0)
			var p1 := r.point(s1, 0, 0)
			p0.y = cy
			p1.y = cy
			var n := -(sd * (a.x + c.x) + Vector3.UP * (a.y + c.y)).normalized()
			k.face([p0 + sd * a.x + Vector3.UP * a.y, p1 + sd * a.x + Vector3.UP * a.y, p1 + sd * c.x + Vector3.UP * c.y, p0 + sd * c.x + Vector3.UP * c.y], n, Color.WHITE,
				[Vector2(0, uvs[j]), Vector2(u1, uvs[j]), Vector2(u1, uvs[j + 1]), Vector2(0, uvs[j + 1])])



## Algae on both inner walls of a channel built by channel(), following its
## taper and batter: from just under the water up to `h` (capped at the lip).
static func algae_walls(b: WorldBuilder, r: WaterCourse.Reach, s0: float, s1: float, lip: float, h := 0.05, bat := 0.0, depth := 0.035, key := "algae") -> void:
	var k := b.k(key)
	var y0 := -0.015
	var y1 := minf(h, lip)
	var u1 := (s1 - s0) / 0.45
	for sg: float in [-1.0, 1.0]:
		var q: Array = []
		for sv: float in [s0, s1]:
			for yy: float in [y0, y1]:
				var dd := r.hw(sv) + 0.005 + bat * (yy + depth) / (lip + depth) - 0.003
				q.append(wp(r, sv, sg * dd, yy))
		k.face([q[0], q[2], q[3], q[1]], -side(r) * sg, Color.WHITE,
			[Vector2(0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(0, 0)])


## A smooth-shaded barrel vault (round culvert) as its own mesh, with UVs in
## metres: u along the tunnel, v round the arc, so brick courses run true.
## Vertex colour darkens the wetted band below the waterline.
static func vault(parent: Node3D, r: WaterCourse.Reach, cy: float, radius: float, mat: Material, segs := 48, s0 := -0.05, s1 := -1.0, steps := 24) -> MeshInstance3D:
	if s1 < 0.0:
		s1 = r.length + 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sd := side(r)
	var rows: Array = []
	for j in steps + 1:
		var s := lerpf(s0, s1, float(j) / steps)
		var c := r.point(s, 0, 0)
		c.y = cy
		var wl := r.water_y(clampf(s, 0.0, r.length))
		var row: Array = []
		for i in segs + 1:
			var a := TAU * i / segs - PI * 0.5
			var o := sd * cos(a) + Vector3.UP * sin(a)
			var p := c + o * radius
			var y_rel := p.y - wl
			var k := clampf(y_rel / 0.06, 0.0, 1.0)
			var col := Color(0.42, 0.4, 0.34).lerp(Color.WHITE, k)
			row.append([p, -o, Vector2(s, radius * a), col])
		rows.append(row)
	for j in steps:
		for i in segs:
			var q := [rows[j][i], rows[j + 1][i], rows[j + 1][i + 1], rows[j][i + 1]]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				var v: Array = q[idx]
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.set_color(v[3])
				st.add_vertex(v[0])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = "Vault"
	parent.add_child(mi)
	return mi


## A brick arch ring standing proud inside a vault at s: a band `w` wide,
## `t` deep, smooth-shaded, with chamfered edges so it catches the light.
static func vault_ring(parent: Node3D, r: WaterCourse.Reach, s: float, cy: float, radius: float, mat: Material, w := 0.07, t := 0.018, segs := 48) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sd := side(r)
	var f := fwd(r)
	var c := r.point(s, 0, 0)
	c.y = cy
	var wl := r.water_y(s) - 0.03
	# profile across the band: (along, inset, normal-along, normal-in)
	var prof := [[-w * 0.5, 0.0, -1.0, 0.0], [-w * 0.5 + t * 0.6, t, -0.5, 1.0], [w * 0.5 - t * 0.6, t, 0.5, 1.0], [w * 0.5, 0.0, 1.0, 0.0]]
	for i in segs:
		var a0 := TAU * i / segs - PI * 0.5
		var a1 := TAU * (i + 1) / segs - PI * 0.5
		var o0 := sd * cos(a0) + Vector3.UP * sin(a0)
		var o1 := sd * cos(a1) + Vector3.UP * sin(a1)
		if (c + o0 * radius).y < wl and (c + o1 * radius).y < wl:
			continue
		for k in prof.size() - 1:
			var pa: Array = prof[k]
			var pb: Array = prof[k + 1]
			var quad := []
			for pr: Array in [[pa, o0, a0], [pb, o0, a0], [pb, o1, a1], [pa, o1, a1]]:
				var pp: Array = pr[0]
				var o: Vector3 = pr[1]
				var pos: Vector3 = c + f * pp[0] + o * (radius - pp[1])
				var nrm: Vector3 = (f * pp[2] - o * pp[3]).normalized()
				quad.append([pos, nrm, Vector2(pp[0] + s, radius * pr[2])])
			for idx: int in [0, 1, 2, 0, 2, 3]:
				var v: Array = quad[idx]
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- the tunnel

## Cross-section of the walk-through culvert, in (d, y above the water):
## a channel in the middle, a stone walkway along each side, upright brick
## walls and a semicircular brick arch.
class TunnelSpec:
	var chan_hw := 0.2      # half width of the water channel
	var bed := -0.09        # channel bed, below the water
	var ledge := 0.045      # walkway top, above the water
	var wall := 0.42        # side walls, from the centre
	var spring := 0.3       # where the arch springs from the walls
	var arch_segs := 24

	func crown() -> float:
		return spring + wall

	## y of the tunnel's inside top at offset d (arch or wall top)
	func top(d: float) -> float:
		var a := absf(d)
		if a >= wall:
			return spring
		return spring + sqrt(maxf(wall * wall - a * a, 0.0))

	## y of the floor at d: channel bed, or walkway
	func floor_y(d: float) -> float:
		return bed if absf(d) <= chan_hw else ledge

	## the inner outline from left walkway foot round the arch to the right
	func shell() -> PackedVector2Array:
		var pts := PackedVector2Array([Vector2(-wall, ledge)])
		for i in arch_segs + 1:
			var a := PI - PI * i / arch_segs
			pts.append(Vector2(cos(a) * wall, spring + sin(a) * wall))
		pts.append(Vector2(wall, ledge))
		return pts


## Sweep a profile polyline (d, y above water) along a reach. Normals point
## towards `inside` (a point in profile space) and are smoothed between
## segments when `smooth`. UV is in metres (x along, y round the profile).
## `colour(d, y)` gives the vertex colour (wet bands, grime).
static func sweep(parent: Node3D, r: WaterCourse.Reach, prof: PackedVector2Array, inside: Vector2, mat: Material, s0: float, s1: float, steps: int, smooth := true, colour := Callable(), name_ := "Sweep") -> MeshInstance3D:
	var sd := side(r)
	var m := prof.size()
	var seg_n: Array[Vector2] = []
	for i in m - 1:
		var t := (prof[i + 1] - prof[i]).normalized()
		var n := Vector2(-t.y, t.x)
		var mid := (prof[i] + prof[i + 1]) * 0.5
		if n.dot(inside - mid) < 0.0:
			n = -n
		seg_n.append(n)
	var vn: Array[Vector2] = []
	var per: Array[float] = []
	var acc := 0.0
	for i in m:
		if i > 0:
			acc += prof[i].distance_to(prof[i - 1])
		per.append(acc)
		if not smooth:
			vn.append(Vector2.ZERO)
		elif i == 0:
			vn.append(seg_n[0])
		elif i == m - 1:
			vn.append(seg_n[m - 2])
		else:
			vn.append((seg_n[i - 1] + seg_n[i]).normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var V := func(s: float, i: int, n2: Vector2) -> void:
		var q := r.point(s, prof[i].x, prof[i].y)
		var n := (sd * n2.x + Vector3.UP * n2.y).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(s, per[i]))
		st.set_color(colour.call(prof[i].x, prof[i].y) if colour.is_valid() else Color.WHITE)
		st.add_vertex(q)
	for j in steps:
		var sa := lerpf(s0, s1, float(j) / steps)
		var sb := lerpf(s0, s1, float(j + 1) / steps)
		for i in m - 1:
			var na := vn[i] if smooth else seg_n[i]
			var nb := vn[i + 1] if smooth else seg_n[i]
			# winding: faces must look along their normal
			var p0 := r.point(sa, prof[i].x, prof[i].y)
			var p1 := r.point(sb, prof[i].x, prof[i].y)
			var p2 := r.point(sb, prof[i + 1].x, prof[i + 1].y)
			var face_n := (p1 - p0).cross(p2 - p0)
			var want := sd * seg_n[i].x + Vector3.UP * seg_n[i].y
			var quad := [[sa, i, na], [sb, i, na], [sb, i + 1, nb], [sa, i + 1, nb]]
			var order := [0, 2, 1, 0, 3, 2] if face_n.dot(want) > 0.0 else [0, 1, 2, 0, 2, 3]
			for k: int in order:
				var v: Array = quad[k]
				V.call(v[0], v[1], v[2])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = name_
	parent.add_child(mi)
	return mi


## The whole tunnel shell between s0 and s1: bed, channel walls, walkways with
## a rounded stone coping, brick walls and arch. mats: bed, chan, ledge, brick.
static func tunnel(parent: Node3D, r: WaterCourse.Reach, t: TunnelSpec, mats: Dictionary, s0: float, s1: float, steps := 16) -> void:
	var dark := func(_d: float, y: float) -> Color:
		# wet and slimy low down, cleaner brick higher up
		var k := clampf((y - t.ledge) / 0.12, 0.0, 1.0)
		return Color(0.55, 0.52, 0.45).lerp(Color.WHITE, k)
	var chan_col := func(_d: float, y: float) -> Color:
		return Color(0.5, 0.5, 0.44).lerp(Color(0.8, 0.8, 0.76), clampf(y / 0.04, 0.0, 1.0))
	sweep(parent, r, PackedVector2Array([Vector2(-t.chan_hw - 0.01, t.bed), Vector2(t.chan_hw + 0.01, t.bed)]), Vector2(0, 1), mats.bed, s0, s1, steps, false, Callable(), "TunnelBed")
	for sx: float in [-1.0, 1.0]:
		var c := t.chan_hw
		sweep(parent, r, PackedVector2Array([Vector2(sx * c, t.bed - 0.01), Vector2(sx * c, t.ledge - 0.018)]), Vector2(0, 0), mats.chan, s0, s1, steps, false, chan_col, "ChannelWall")
		# walkway flags, and the rounded coping stone along the channel edge
		sweep(parent, r, PackedVector2Array([Vector2(sx * (t.wall + 0.01), t.ledge), Vector2(sx * (c + 0.045), t.ledge)]), Vector2(0, 1), mats.ledge, s0, s1, steps, false, Callable(), "Walkway")
		var prof := PackedVector2Array([Vector2(sx * (c + 0.05), t.ledge + 0.004)])
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			prof.append(Vector2(sx * (c + 0.01 - sin(a) * 0.016), t.ledge + 0.004 - (1.0 - cos(a)) * 0.016))
		prof.append(Vector2(sx * (c - 0.006), t.ledge - 0.03))
		sweep(parent, r, prof, Vector2(0, t.ledge + 0.3), mats.get("cope", mats.ledge), s0, s1, steps, true, func(_d: float, y: float) -> Color: return Color(0.62, 0.6, 0.55).lerp(Color.WHITE, clampf((y - t.ledge + 0.02) / 0.025, 0.0, 1.0)), "Coping")
	sweep(parent, r, t.shell(), Vector2(0, t.spring), mats.brick, s0, s1, steps, true, dark, "Vault")


## A projecting brick arch ring inside the tunnel at s (and at the mouths):
## a band of radial bricks following the shell.
static func tunnel_ring(parent: Node3D, r: WaterCourse.Reach, t: TunnelSpec, s: float, mat: Material, w := 0.06, depth := 0.014) -> void:
	var inner := t.shell()
	var prof := PackedVector2Array()
	# inset copy of the shell: the ring stands proud of the vault by `depth`
	for i in inner.size():
		var p := inner[i]
		var c := Vector2(0, t.spring)
		var dirv := (c - p)
		if p.y <= t.spring + 1e-4:
			dirv = Vector2(-signf(p.x), 0)
		prof.append(p + dirv.normalized() * depth)
	sweep(parent, r, prof, Vector2(0, t.spring), mat, s - w * 0.5, s + w * 0.5, 1, true, Callable(), "TunnelRing")
	# its two faces
	for e: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sw := s + e * w * 0.5
		var nrm := fwd(r) * e
		for i in inner.size() - 1:
			var p2: Array[Vector2] = [inner[i], prof[i], prof[i + 1], inner[i + 1]]
			var q: Array[Vector3] = []
			for p in p2:
				q.append(r.point(sw, p.x, p.y))
			var fn := (q[1] - q[0]).cross(q[2] - q[0])
			var order := [0, 2, 1, 0, 3, 2] if fn.dot(nrm) > 0.0 else [0, 1, 2, 0, 2, 3]
			for k: int in order:
				st.set_normal(nrm)
				st.set_uv(p2[k])
				st.add_vertex(q[k])
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		parent.add_child(mi)


## The face of a headwall round the tunnel mouth at s: fills the square hole
## [-half, half] x [y0, y1] (y above water) everywhere outside the tunnel's
## opening, so the opening is exactly the tunnel's horseshoe.
static func portal(b: WorldBuilder, r: WaterCourse.Reach, t: TunnelSpec, s: float, normal: Vector3, half: float, y0: float, y1: float, key: String) -> void:
	var k := b.k(key)
	var n := 28
	var xs: Array[float] = []
	for i in n + 1:
		xs.append(lerpf(-half, half, float(i) / n))
	for w in [-t.wall, -t.chan_hw, t.chan_hw, t.wall]:
		xs.append(w)
	xs.sort()
	for i in xs.size() - 1:
		var xa := xs[i]
		var xb := xs[i + 1]
		if xb - xa < 1e-4:
			continue
		var xm := (xa + xb) * 0.5
		var inside := absf(xm) < t.wall
		var ta := t.top(xa) if inside else y0
		var tb := t.top(xb) if inside else y0
		# above the opening
		k.face([r.point(s, xa, maxf(ta, y0)), r.point(s, xb, maxf(tb, y0)), r.point(s, xb, y1), r.point(s, xa, y1)], normal)
		if inside:
			# below the floor of the opening
			var fy := t.floor_y(xm)
			if fy > y0 + 1e-3:
				k.face([r.point(s, xa, y0), r.point(s, xb, y0), r.point(s, xb, fy), r.point(s, xa, fy)], normal)
