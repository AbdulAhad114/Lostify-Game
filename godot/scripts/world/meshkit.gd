class_name MeshKit
extends RefCounted
## Builds static geometry with flat normals and world-space UVs in metres,
## so photo-scanned textures land at their real-world size.

var st := SurfaceTool.new()
var count := 0
## Applied to every point handed to face()/box()/extrude(); lets builders
## work in a local frame (a facade, a reach of channel) and land in the world.
var xf := Transform3D.IDENTITY


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


static func project_uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z)
	if a.x >= a.z:
		return Vector2(p.z * signf(n.x), -p.y)
	return Vector2(-p.x * signf(n.z), -p.y)


func _v(p: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.add_vertex(p)
	count += 1


## Convex polygon, any winding; it is oriented to face `outward`.
func face(pts_in: Array, outward_in: Vector3, col := Color.WHITE, uvs: Array = []) -> void:
	var pts: Array = pts_in
	var outward := outward_in
	if xf != Transform3D.IDENTITY:
		pts = []
		for q: Vector3 in pts_in:
			pts.append(xf * q)
		outward = xf.basis * outward_in
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0])
	if n.length_squared() < 1e-14:
		return
	var p := pts
	var u := uvs
	if n.dot(outward) < 0.0:
		p = pts.duplicate()
		p.reverse()
		if not uvs.is_empty():
			u = uvs.duplicate()
			u.reverse()
		n = -n
	n = n.normalized()
	for i in range(1, p.size() - 1):
		for k: int in [0, i + 1, i]:
			var uv: Vector2 = u[k] if not u.is_empty() else project_uv(p[k], n)
			_v(p[k], n, col, uv)


func box(mn: Vector3, mx: Vector3, col := Color.WHITE, skip_bottom := true) -> void:
	var c := [
		Vector3(mn.x, mn.y, mn.z), Vector3(mx.x, mn.y, mn.z), Vector3(mx.x, mn.y, mx.z), Vector3(mn.x, mn.y, mx.z),
		Vector3(mn.x, mx.y, mn.z), Vector3(mx.x, mx.y, mn.z), Vector3(mx.x, mx.y, mx.z), Vector3(mn.x, mx.y, mx.z),
	]
	face([c[4], c[5], c[6], c[7]], Vector3.UP, col)
	if not skip_bottom:
		face([c[0], c[1], c[2], c[3]], Vector3.DOWN, col)
	face([c[0], c[1], c[5], c[4]], Vector3.FORWARD, col)
	face([c[3], c[2], c[6], c[7]], Vector3.BACK, col)
	face([c[0], c[3], c[7], c[4]], Vector3.LEFT, col)
	face([c[1], c[2], c[6], c[5]], Vector3.RIGHT, col)


## Extrudes a convex (x, y) profile along z from z0 to z1.
func extrude(profile: PackedVector2Array, z0: float, z1: float, col := Color.WHITE, caps := true) -> void:
	var centre := Vector2.ZERO
	for q in profile:
		centre += q
	centre /= profile.size()
	for i in profile.size():
		var a := profile[i]
		var b := profile[(i + 1) % profile.size()]
		var mid := (a + b) * 0.5 - centre
		face([Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)],
			Vector3(mid.x, mid.y, 0.0), col)
	if caps:
		var p0: Array = []
		var p1: Array = []
		for q in profile:
			p0.append(Vector3(q.x, q.y, z0))
			p1.append(Vector3(q.x, q.y, z1))
		face(p0, Vector3(0, 0, signf(z0 - z1)), col)
		face(p1, Vector3(0, 0, signf(z1 - z0)), col)


## Open tube along +x, for pipes. Inner wall faces inwards.
func tube_x(centre: Vector3, length: float, r_out: float, r_in: float, segs := 20, col := Color.WHITE, inner_col := Color(0.15, 0.15, 0.15)) -> void:
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var o0 := Vector3(0, cos(a0), sin(a0))
		var o1 := Vector3(0, cos(a1), sin(a1))
		var x0 := centre.x
		var x1 := centre.x + length
		var c := Vector3(0, centre.y, centre.z)
		var mid := (o0 + o1).normalized()
		face([Vector3(x0, 0, 0) + c + o0 * r_out, Vector3(x1, 0, 0) + c + o0 * r_out, Vector3(x1, 0, 0) + c + o1 * r_out, Vector3(x0, 0, 0) + c + o1 * r_out], mid, col)
		face([Vector3(x0, 0, 0) + c + o0 * r_in, Vector3(x1, 0, 0) + c + o0 * r_in, Vector3(x1, 0, 0) + c + o1 * r_in, Vector3(x0, 0, 0) + c + o1 * r_in], -mid, inner_col)
		face([Vector3(x0, 0, 0) + c + o0 * r_in, Vector3(x0, 0, 0) + c + o0 * r_out, Vector3(x0, 0, 0) + c + o1 * r_out, Vector3(x0, 0, 0) + c + o1 * r_in], Vector3.LEFT, col)


## A lumpy pebble around the origin, radius ~1.
static func rock_mesh(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sphere := SphereMesh.new()
	sphere.radial_segments = 9
	sphere.rings = 5
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var squash := Vector3(rng.randf_range(0.8, 1.4), rng.randf_range(0.35, 0.6), rng.randf_range(0.7, 1.2))
	var bumps: Array[Vector3] = []
	for i in 4:
		bumps.append(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized())
	for i in verts.size():
		var v := verts[i].normalized()
		var r := 1.0
		for b in bumps:
			r -= maxf(v.dot(b) - 0.55, 0.0) * 0.8
		verts[i] = v * r * squash * 2.0
	arrays[Mesh.ARRAY_VERTEX] = verts
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k in idx.size():
		var p := verts[idx[k]]
		st2.set_uv(Vector2(p.x + p.y, p.z + p.y) * 0.5)
		st2.add_vertex(p)
	st2.generate_normals()  # faceted: grit is angular
	st2.generate_tangents()
	return st2.commit()


func build(material: Material = null) -> ArrayMesh:
	st.generate_tangents()
	var m := st.commit()
	if material:
		m.surface_set_material(0, material)
	return m


## Closed cylinder between two points (posts, pipes, bars).
func cylinder(a: Vector3, b: Vector3, r: float, sides := 8, col := Color.WHITE, caps := true) -> void:
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var o0 := u * cos(a0) + v * sin(a0)
		var o1 := u * cos(a1) + v * sin(a1)
		face([a + o0 * r, a + o1 * r, b + o1 * r, b + o0 * r], (o0 + o1).normalized(), col)
	if caps:
		var c0: Array = []
		var c1: Array = []
		for i in sides:
			var an := TAU * i / sides
			var o := u * cos(an) + v * sin(an)
			c0.append(a + o * r)
			c1.append(b + o * r)
		face(c0, -ax, col)
		face(c1, ax, col)


## Wall face in the local x = 0 plane (facing -x) with rectangular holes
## (Rect2 in (z, y)); each hole gets reveals `depth` deep.
func wall_with_holes(z0: float, z1: float, y0: float, y1: float, holes: Array, depth: float, col := Color.WHITE) -> void:
	var zs := [z0, z1]
	var ys := [y0, y1]
	for h: Rect2 in holes:
		zs.append_array([h.position.x, h.end.x])
		ys.append_array([h.position.y, h.end.y])
	zs.sort()
	ys.sort()
	for i in zs.size() - 1:
		for j in ys.size() - 1:
			var za: float = zs[i]
			var zb: float = zs[i + 1]
			var ya: float = ys[j]
			var yb: float = ys[j + 1]
			if zb - za < 1e-4 or yb - ya < 1e-4:
				continue
			var c := Vector2((za + zb) * 0.5, (ya + yb) * 0.5)
			var inside := false
			for h: Rect2 in holes:
				if h.has_point(c):
					inside = true
					break
			if not inside:
				face([Vector3(0, ya, za), Vector3(0, ya, zb), Vector3(0, yb, zb), Vector3(0, yb, za)], Vector3.LEFT, col)
	for h: Rect2 in holes:
		var a := h.position
		var b := h.end
		face([Vector3(0, a.y, a.x), Vector3(depth, a.y, a.x), Vector3(depth, b.y, a.x), Vector3(0, b.y, a.x)], Vector3.BACK, col)
		face([Vector3(0, a.y, b.x), Vector3(depth, a.y, b.x), Vector3(depth, b.y, b.x), Vector3(0, b.y, b.x)], Vector3.FORWARD, col)
		face([Vector3(0, b.y, a.x), Vector3(depth, b.y, a.x), Vector3(depth, b.y, b.x), Vector3(0, b.y, b.x)], Vector3.DOWN, col)
		face([Vector3(0, a.y, a.x), Vector3(depth, a.y, a.x), Vector3(depth, a.y, b.x), Vector3(0, a.y, b.x)], Vector3.UP, col)


## Box with rounded edges and corners (radius r) and smooth normals: the
## shape of anything moulded, welded or sanded, rather than a raw block.
func rbox(mn: Vector3, mx: Vector3, r: float, col := Color.WHITE, seg := 3, skip_bottom := true) -> void:
	r = minf(r, minf(mx.x - mn.x, minf(mx.y - mn.y, mx.z - mn.z)) * 0.5 - 0.0001)
	var lo := mn + Vector3.ONE * r
	var hi := mx - Vector3.ONE * r
	var ax: Array = []
	for i in 3:
		var c := PackedFloat32Array()
		for k in seg + 1:
			c.append(mn[i] + r * (1.0 - cos(float(k) / seg * PI * 0.5)))
		for k in range(seg, -1, -1):
			c.append(mx[i] - r * (1.0 - cos(float(k) / seg * PI * 0.5)))
		ax.append(c)
	# each face: the axis it faces along, its sign, and the two axes across it
	for f: Array in [[1, 1.0, 0, 2], [1, -1.0, 2, 0], [0, 1.0, 2, 1], [0, -1.0, 1, 2], [2, 1.0, 1, 0], [2, -1.0, 0, 1]]:
		var a: int = f[0]
		if skip_bottom and a == 1 and f[1] < 0.0:
			continue
		var ua: PackedFloat32Array = ax[f[2]]
		var va: PackedFloat32Array = ax[f[3]]
		var grid: Array = []
		for i in ua.size():
			var row: Array = []
			for j in va.size():
				var p := Vector3.ZERO
				p[a] = mx[a] if f[1] > 0.0 else mn[a]
				p[f[2]] = ua[i]
				p[f[3]] = va[j]
				var inner := p.clamp(lo, hi)
				var d := (p - inner).normalized()
				row.append([inner + d * r, d])
			grid.append(row)
		for i in ua.size() - 1:
			for j in va.size() - 1:
				var q: Array = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
				_stri(q[0], q[1], q[2], col)
				_stri(q[0], q[2], q[3], col)


## One smooth triangle from [point, normal] pairs, wound to face its normals.
func _stri(a: Array, b: Array, c: Array, col: Color) -> void:
	var pa: Vector3 = xf * (a[0] as Vector3)
	var pb: Vector3 = xf * (b[0] as Vector3)
	var pc: Vector3 = xf * (c[0] as Vector3)
	var g := (pb - pa).cross(pc - pa)
	if g.length_squared() < 1e-16:
		return
	var na: Vector3 = (xf.basis * (a[1] as Vector3)).normalized()
	var nb: Vector3 = (xf.basis * (b[1] as Vector3)).normalized()
	var nc: Vector3 = (xf.basis * (c[1] as Vector3)).normalized()
	var vs := [[pa, na], [pc, nc], [pb, nb]] if g.dot(na + nb + nc) > 0.0 else [[pa, na], [pb, nb], [pc, nc]]
	for v: Array in vs:
		_v(v[0], v[1], col, project_uv(v[0], v[1]))


## Round bar between two points with smooth shading (masts, rails, oars).
func pipe(a: Vector3, b: Vector3, r: float, sides := 12, col := Color.WHITE, caps := true) -> void:
	pipe_path([a, b], r, sides, col, caps)


## A smooth round tube along a polyline (rubbing strakes, gunwale rails,
## hoses, bent tiller arms).
func pipe_path(pts: Array, r: float, sides := 12, col := Color.WHITE, caps := false) -> void:
	sides = maxi(sides, 10)
	var rings: Array = []
	var prev_u := Vector3.ZERO
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t: Vector3
		if i == 0:
			t = (pts[1] as Vector3) - p
		elif i == pts.size() - 1:
			t = p - (pts[i - 1] as Vector3)
		else:
			t = (pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)
		t = t.normalized()
		var u := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		if i > 0 and u.dot(prev_u) < 0.0:
			u = -u
		prev_u = u
		var v := t.cross(u)
		var ring: Array = []
		for s in sides + 1:
			var an := TAU * float(s) / sides
			var o := u * cos(an) + v * sin(an)
			ring.append([p + o * r, o])
		rings.append(ring)
	for i in pts.size() - 1:
		for s in sides:
			var q: Array = [rings[i][s], rings[i + 1][s], rings[i + 1][s + 1], rings[i][s + 1]]
			_stri(q[0], q[1], q[2], col)
			_stri(q[0], q[2], q[3], col)
	if caps:
		for e: int in [0, pts.size() - 1]:
			var ring: Array = rings[e]
			var cp: Array = []
			for s in sides:
				cp.append(ring[s][0])
			var out: Vector3 = ((pts[0] as Vector3) - (pts[1] as Vector3)) if e == 0 else ((pts[e] as Vector3) - (pts[e - 1] as Vector3))
			face(cp, out, col)
