class_name Props
extends RefCounted
## Small real-world things at true scale, built in code: leaves, twigs,
## grit, bottle caps, a crushed can, a plastic bottle, wax crayons,
## a soggy newspaper. Meshes are cached and shared.

static var _cache := {}


static func _cached(key: String, make: Callable) -> Variant:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func round_tex() -> GradientTexture2D:
	return _cached("round", func():
		var t := GradientTexture2D.new()
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		t.gradient = g
		t.width = 32
		t.height = 32
		return t)


static func drop_mesh(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.82, 0.86, 0.88, 0.45)
	m.albedo_texture = round_tex()
	q.material = m
	return q


static func leaf_material() -> StandardMaterial3D:
	return _cached("leaf_mat", func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/gen/leaves_atlas.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.32
		m.backlight_enabled = true
		m.backlight = Color(0.25, 0.18, 0.08)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		return m)


static func leaf_mesh(variant: int) -> ArrayMesh:
	return _cached("leaf%d" % variant, func():
		var rng := RandomNumberGenerator.new()
		rng.seed = 500 + variant
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var w := 0.032
		var h := 0.05
		var nx := 4
		var nz := 6
		var u0 := (variant % 2) * 0.5
		var v0 := (variant / 2) * 0.5
		var curl := rng.randf_range(4.0, 12.0)
		var pts := {}
		for i in nx + 1:
			for j in nz + 1:
				var fx := float(i) / nx - 0.5
				var fz := float(j) / nz - 0.5
				var p := Vector3(fx * w, curl * (fx * w) * (fx * w) + 0.0012 * sin(fz * 3.0), fz * h)
				pts[Vector2i(i, j)] = [p, Vector2(u0 + (fx + 0.5) * 0.5, v0 + (fz + 0.5) * 0.5)]
		for i in nx:
			for j in nz:
				var q := [pts[Vector2i(i, j)], pts[Vector2i(i + 1, j)], pts[Vector2i(i + 1, j + 1)], pts[Vector2i(i, j + 1)]]
				for idx: int in [0, 2, 1, 0, 3, 2]:
					st.set_uv(q[idx][1])
					st.add_vertex(q[idx][0])
		st.index()
		st.generate_normals()
		st.generate_tangents()
		var m := st.commit()
		m.surface_set_material(0, leaf_material())
		return m)


static func cap_mesh() -> ArrayMesh:
	return _cached("cap", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 63
		var h := 0.006
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var r0 := 0.0135 + 0.0009 * cos(a0 * 21.0)
			var r1 := 0.0135 + 0.0009 * cos(a1 * 21.0)
			var top0 := Vector3(cos(a0) * 0.0125, h, sin(a0) * 0.0125)
			var top1 := Vector3(cos(a1) * 0.0125, h, sin(a1) * 0.0125)
			var b0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
			var b1 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
			var c := Vector3(0, h + 0.0004, 0)
			for p: Vector3 in [c, top1, top0, top0, top1, b1, top0, b1, b0]:
				st.set_uv(Vector2(p.x, p.z) * 30.0)
				st.add_vertex(p)
		st.index()
		st.generate_normals()
		return st.commit())


static func twig_mesh() -> ArrayMesh:
	return _cached("twig", func():
		# a crooked stick, 1 m long along +z; scale it per use
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var segs := 5
		var sides := 6
		var rings: Array = []
		var off := Vector3.ZERO
		for i in segs + 1:
			var z := float(i) / segs - 0.5
			if i > 0:
				off += Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.01, 0.01), 0)
			var r := lerpf(0.022, 0.013, float(i) / segs)
			var ring: Array = []
			for k in sides:
				var a := TAU * k / sides
				ring.append(Vector3(cos(a) * r, sin(a) * r, z) + off)
			rings.append(ring)
		for i in segs:
			for k in sides:
				var a: Vector3 = rings[i][k]
				var b: Vector3 = rings[i][(k + 1) % sides]
				var c: Vector3 = rings[i + 1][(k + 1) % sides]
				var d: Vector3 = rings[i + 1][k]
				var ua := Vector2(float(k) / sides, a.z * 4.0)
				var ub := Vector2(float(k + 1) / sides, b.z * 4.0)
				var uc := Vector2(float(k + 1) / sides, c.z * 4.0)
				var ud := Vector2(float(k) / sides, d.z * 4.0)
				for v: Array in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]:
					st.set_uv(v[1])
					st.add_vertex(v[0])
		st.index()
		st.generate_normals()
		st.generate_tangents()
		var m := st.commit()
		m.surface_set_material(0, Mats.pbr("wood", 0.3, {"tint": Color(0.55, 0.42, 0.3), "wetness": 0.8}))
		return m)


static func rock_multimesh(points: Array, sizes: Array, seed_value: int, tint := Color(0.62, 0.62, 0.64)) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _cached("rock%d" % (seed_value % 3), func(): return MeshKit.rock_mesh(100 + seed_value % 3))
	mm.instance_count = points.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in points.size():
		var s: float = sizes[i]
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(basis, points[i] + Vector3(0, s * 0.05, 0)))
		var tone := rng.randf_range(0.5, 1.4)
		var warm := rng.randf_range(-0.05, 0.03)
		mm.set_instance_color(i, Color(tone * (1.0 + warm), tone, tone * (1.0 - warm)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Mats.pbr("rock", 0.05, {"wetness": 0.85, "tint": tint})
	return mi


## Crushed soda can lying on its side, 12 cm long, along +z.
static func can_mesh() -> ArrayMesh:
	return _cached("can", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides := 24
		var rings := 10
		var pts := []
		for i in rings + 1:
			var z := (float(i) / rings - 0.5) * 0.122
			var ring := []
			var crush := 1.0 - 0.45 * exp(-pow((z - 0.01) / 0.025, 2.0))
			for k in sides + 1:
				var a := TAU * k / sides
				var r := 0.033
				if absf(z) > 0.055:
					r = 0.03
				var y := sin(a) * r * crush
				var x := cos(a) * r * (2.0 - crush)
				ring.append([Vector3(x, y + 0.033 * crush, z), Vector2(float(k) / sides, float(i) / rings)])
			pts.append(ring)
		for i in rings:
			for k in sides:
				var q := [pts[i][k], pts[i][k + 1], pts[i + 1][k + 1], pts[i + 1][k]]
				for idx: int in [0, 2, 1, 0, 3, 2]:
					st.set_uv(q[idx][1])
					st.add_vertex(q[idx][0])
		st.index()
		st.generate_normals()
		var m := st.commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/gen/can_label.png")
		mat.metallic = 0.75
		mat.roughness = 0.32
		m.surface_set_material(0, mat)
		return m)


## Clear plastic bottle, 20 cm, lying along +z.
static func bottle_mesh() -> ArrayMesh:
	return _cached("bottle", func():
		var prof := [[0.0, 0.0], [0.03, 0.0], [0.033, 0.01], [0.033, 0.12], [0.028, 0.15], [0.014, 0.175], [0.013, 0.2], [0.0, 0.2]]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides := 18
		for i in prof.size() - 1:
			for k in sides:
				var a0 := TAU * k / sides
				var a1 := TAU * (k + 1) / sides
				var p := []
				for v: Array in [[prof[i], a0], [prof[i], a1], [prof[i + 1], a1], [prof[i + 1], a0]]:
					var rz: Array = v[0]
					var a: float = v[1]
					p.append(Vector3(cos(a) * rz[0], sin(a) * rz[0] + 0.033, rz[1] - 0.1))
				for idx: int in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(p[idx])
		st.index()
		st.generate_normals()
		var m := st.commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.92, 0.95, 0.28)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.08
		mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, mat)
		return m)


## Wax crayon: 9 cm, paper wrapper with the brand stripe, cone tip. Along +z.
static func crayon_mesh(color: Color) -> ArrayMesh:
	return _cached("crayon%s" % color, func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides := 10
		var r := 0.0045
		var prof := [[0.0, -0.045], [r, -0.045], [r, 0.03], [r * 0.9, 0.033], [0.0012, 0.045], [0.0, 0.046]]
		for i in prof.size() - 1:
			for k in sides:
				var a0 := TAU * k / sides
				var a1 := TAU * (k + 1) / sides
				var p := []
				var uvs := []
				for v: Array in [[prof[i], a0], [prof[i], a1], [prof[i + 1], a1], [prof[i + 1], a0]]:
					var rz: Array = v[0]
					var a: float = v[1]
					p.append(Vector3(cos(a) * rz[0], sin(a) * rz[0], rz[1]))
					uvs.append(Vector2(a / TAU, (rz[1] + 0.046) / 0.092))
				for idx: int in [0, 2, 1, 0, 3, 2]:
					st.set_uv(uvs[idx])
					st.add_vertex(p[idx])
		st.index()
		st.generate_normals()
		var m := st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/crayon.gdshader")
		mat.set_shader_parameter("wax", color)
		mat.set_shader_parameter("wrap_tex", load("res://assets/gen/crayon_wrap.png"))
		m.surface_set_material(0, mat)
		return m)


## A soggy sheet of newspaper, slightly crumpled, lying flat (x, z).
static func newspaper_mesh(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 10
	var nz := 14
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var pts := {}
	for i in nx + 1:
		for j in nz + 1:
			var fx := float(i) / nx
			var fz := float(j) / nz
			var y := 0.002 * sin(fx * 9.0 + fz * 4.0) + rng.randf_range(0.0, 0.0015)
			pts[Vector2i(i, j)] = [Vector3((fx - 0.5) * w, y, (fz - 0.5) * h), Vector2(fx, fz)]
	for i in nx:
		for j in nz:
			var q := [pts[Vector2i(i, j)], pts[Vector2i(i + 1, j)], pts[Vector2i(i + 1, j + 1)], pts[Vector2i(i, j + 1)]]
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[idx][1])
				st.add_vertex(q[idx][0])
	st.index()
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/gen/newspaper.png")
	mat.roughness = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.78, 0.76, 0.72)
	m.surface_set_material(0, mat)
	return m


## Square-ish chunk of brick, broken off.
static func brick_chunk() -> ArrayMesh:
	return _cached("brick_chunk", func():
		var k := MeshKit.new()
		k.box(Vector3(-0.05, 0, -0.035), Vector3(0.05, 0.065, 0.035))
		return k.build(Mats.pbr("brick", 0.6, {"wetness": 0.9})))


static func mi(mesh: Mesh, pos: Vector3, rot := Vector3.ZERO, scale := Vector3.ONE, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = rot
	m.scale = scale
	if mat:
		m.material_override = mat
	return m


## A tuft of real grass blades, 1 unit tall: tapered, curved, leaning out.
## Scale the instance to the height you want (5 cm to 40 cm).
static func grass_tuft_mesh(seed_value: int, blades := 16, fern := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_col := Color(0.16, 0.22, 0.07)
	for i in blades:
		var yaw := rng.randf() * TAU
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var side := Vector3(-out.z, 0, out.x)
		var h := rng.randf_range(0.55, 1.0)
		var lean := rng.randf_range(0.15, 0.55)
		var w := rng.randf_range(0.03, 0.05)
		var root := out * rng.randf_range(0.0, 0.08)
		var tip_col := Color(0.45, 0.55, 0.18).lerp(Color(0.62, 0.6, 0.28), rng.randf() * 0.6)
		if rng.randf() < 0.15:
			tip_col = Color(0.55, 0.48, 0.25)   # a dead blade or two
		var segs := 4
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for k in segs + 1:
			var t := float(k) / segs
			var centre := root + out * lean * t * t + Vector3.UP * h * (t - 0.25 * lean * t * t)
			var half := w * (1.0 - t) * 0.5 + 0.0005
			var l := centre - side * half
			var r := centre + side * half
			if k > 0:
				var col0 := base_col.lerp(tip_col, float(k - 1) / segs)
				var col1 := base_col.lerp(tip_col, t)
				var n := (r - l).cross(centre - (prev_l + prev_r) * 0.5).normalized()
				for v: Array in [[prev_l, col0, float(k - 1) / segs], [prev_r, col0, float(k - 1) / segs], [r, col1, t],
						[prev_l, col0, float(k - 1) / segs], [r, col1, t], [l, col1, t]]:
					st.set_normal(n)
					st.set_color(v[1])
					st.set_uv(Vector2(0, v[2]))
					st.add_vertex(v[0])
			prev_l = l
			prev_r = r
		if fern and i % 3 == 0:
			# fern frond: little leaflets along an arching stem
			for j in range(1, 8):
				var t := j / 8.0
				var c := root + out * lean * t * t + Vector3.UP * h * (t - 0.25 * lean * t * t)
				for sg: float in [-1.0, 1.0]:
					var a := c + side * sg * 0.09 * (1.0 - t) + Vector3.DOWN * 0.03
					var bpt := c + out * 0.03
					var n2 := (a - c).cross(bpt - c).normalized()
					for p: Vector3 in [c, a, bpt]:
						st.set_normal(n2)
						st.set_color(tip_col.darkened(0.15))
						st.set_uv(Vector2(0, t))
						st.add_vertex(p)
	return st.commit()


static func grass_material() -> ShaderMaterial:
	return _cached("grass_mat", func():
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/grass.gdshader")
		return m)


## A smooth, water-worn pebble (indexed sphere, so normals stay soft).
static func pebble_mesh(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 7
	sphere.radius = 1.0
	sphere.height = 2.0
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var squash := Vector3(rng.randf_range(0.9, 1.3), rng.randf_range(0.45, 0.7), rng.randf_range(0.7, 1.0))
	var lump := Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1)).normalized()
	for i in verts.size():
		var v := verts[i]
		verts[i] = v * squash * (1.0 + 0.12 * v.normalized().dot(lump))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_normals()
	return st.commit()


## Scattered pebbles: `points` world positions, `sizes` radii in metres.
static func pebble_multimesh(points: Array, sizes: Array, seed_value: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _cached("pebble%d" % (seed_value % 4), func(): return pebble_mesh(300 + seed_value % 4))
	mm.instance_count = points.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in points.size():
		var s: float = sizes[i]
		var basis := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)).scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(basis, points[i]))
		# river stone colours: grey, buff, a rusty one now and then
		var c := Color(0.55, 0.54, 0.52).lerp(Color(0.7, 0.62, 0.5), rng.randf())
		if rng.randf() < 0.12:
			c = Color(0.55, 0.38, 0.28)
		mm.set_instance_color(i, c * rng.randf_range(0.45, 0.75))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.42
	mat.albedo_texture = load("res://assets/gen/pebble.png")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.5, 1.5, 1.5)
	mi.material_override = mat
	return mi
