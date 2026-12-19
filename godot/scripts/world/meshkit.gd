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
