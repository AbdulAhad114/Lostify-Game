class_name IceKit
extends RefCounted
## Ice and black rock: icebergs calved from a glacier (lumpy or tabular,
## weathered white above, glassy blue in the hollows), the thin floes that
## drift between them, hexagonal basalt columns, and falling snow.

static var _cache := {}


static func ice_material() -> ShaderMaterial:
	if _cache.has("ice"):
		return _cache["ice"]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ice.gdshader")
	m.set_shader_parameter("grain", Mats.noise_tex(FastNoiseLite.TYPE_CELLULAR, 0.05, 256, false, 31))
	_cache["ice"] = m
	return m


## An iceberg about `size` (half extents), its waterline at y = 0. Mostly
## the part above water: the rest is cut flat a little below.
static func berg_mesh(seed_: int, size: Vector3, tabular := false) -> ArrayMesh:
	var key := "berg%d%s%s" % [seed_, size, tabular]
	if _cache.has(key):
		return _cache[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seed_
	n.frequency = 0.9
	n.fractal_octaves = 3
	var sm := SphereMesh.new()
	sm.radial_segments = 11
	sm.rings = 7
	sm.radius = 1.0
	sm.height = 2.0
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(verts.size())
	var band := 1.0 if seed_ % 3 == 0 else 0.0
	for i in verts.size():
		var d := verts[i].normalized() if verts[i].length() > 0.0001 else Vector3.UP
		# calved ice: big flat planes and sharp edges, not a blob
		var r := 1.0 + 0.4 * n.get_noise_3dv(d * 1.1) + 0.12 * n.get_noise_3dv(d * 3.0 + Vector3(7, 0, 0))
		d.y = d.y * 0.9 + 0.12 * sign(d.y) * absf(n.get_noise_3dv(d * 2.0))
		var p := d * r * size
		if tabular:
			p.y = minf(p.y, size.y * (0.45 + 0.04 * n.get_noise_3dv(d * 3.0)))
		p.y = maxf(p.y, -size.y * 0.5)
		verts[i] = p
		cols[i] = Color(smoothstep(0.1, 0.8, d.y) * 0.9, band, 0.0)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.deindex()
	# flat facets: calved ice breaks in planes (generate_normals would smooth)
	var flat := st.commit_to_arrays()
	var fv: PackedVector3Array = flat[Mesh.ARRAY_VERTEX]
	var fn := PackedVector3Array()
	fn.resize(fv.size())
	for t in range(0, fv.size() - 2, 3):
		var nrm := (fv[t + 2] - fv[t]).cross(fv[t + 1] - fv[t]).normalized()
		fn[t] = nrm
		fn[t + 1] = nrm
		fn[t + 2] = nrm
	flat[Mesh.ARRAY_NORMAL] = fn
	flat[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flat)
	m.surface_set_material(0, ice_material())
	_cache[key] = m
	return m


## A floe: a thin, ragged plate, snow on top.
static func floe_mesh(seed_: int, radius: float) -> ArrayMesh:
	var key := "floe%d%s" % [seed_, radius]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var k := 9
	var top: Array = []
	var bot: Array = []
	for i in k:
		var a := TAU * i / k + rng.randf_range(-0.2, 0.2)
		var r := radius * rng.randf_range(0.6, 1.1)
		top.append(Vector3(cos(a) * r, rng.randf_range(0.03, 0.07) * radius * 2.0, sin(a) * r))
		bot.append(Vector3(cos(a) * r * 0.9, -0.12 * radius * 2.0, sin(a) * r * 0.9))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(0, 0.06 * radius * 2.0, 0)
	for i in k:
		var a: Vector3 = top[i]
		var b: Vector3 = top[(i + 1) % k]
		for v: Vector3 in [c, b, a]:
			st.set_color(Color(1.0, 0.0, 0.0))
			st.add_vertex(v)
		var a2: Vector3 = bot[i]
		var b2: Vector3 = bot[(i + 1) % k]
		for v: Vector3 in [a, b, b2, a, b2, a2]:
			st.set_color(Color(0.15, 0.0, 0.0))
			st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, ice_material())
	_cache[key] = m
	return m


## Basalt columns: hexagonal prisms standing close-packed, their tops at
## stepped heights, as a lava flow cooled and cracked.
static func basalt(parent: Node3D, origin: Vector3, along: Vector3, length: float, depth: float, height: Callable, base_y: Callable, name_ := "Basalt") -> void:
	var cy := CylinderMesh.new()
	cy.radial_segments = 6
	cy.rings = 1
	cy.top_radius = 0.36
	cy.bottom_radius = 0.36
	cy.height = 1.0
	var mat := Mats.pbr("rock", 1.4, {"wetness": 0.3, "tint": Color(0.36, 0.37, 0.38)})
	cy.material = mat
	var side := Vector3(-along.z, 0, along.x).normalized()
	var xforms: Array = []
	var pitch := 0.36 * sqrt(3.0)
	var row := 0
	var dd := 0.0
	while dd < depth:
		var off := (pitch * 0.5) if row % 2 == 1 else 0.0
		var s := off
		while s < length:
			var p := origin + along.normalized() * s + side * dd
			var top: float = height.call(s, dd)
			var bot: float = base_y.call(p)
			if top > bot + 0.1:
				var h := top - bot
				xforms.append(Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3(1.0, h, 1.0)), Vector3(p.x, bot + h * 0.5, p.z)))
			s += pitch
		dd += 0.36 * 1.5
		row += 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cy
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = name_
	parent.add_child(mmi)


## Falling snow round the camera.
static func snowfall(parent: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Snow"
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 0.5, 14)
	pm.direction = Vector3(0.3, -1, 0.1)
	pm.spread = 15.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.15, -0.35, 0.05)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Props.round_tex()
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.draw_pass_1 = q
	p.amount = 900
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 30, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p
