class_name TreeKit
extends RefCounted
## Trees built in code, light enough to plant by the hundred on a phone.
##   conifer: a tapered trunk in scanned bark, ringed with whorls of branch
##            cards (a drawn spray of fir needles), drooping and shortening
##            towards the top, two cards a branch crossed for depth; a lighter
##            version for the far slopes; with snow lying on it if asked.
##   palm:    a date palm: a leaning, ringed trunk and a crown of fronds, each
##            a creased ribbon of leaflets arching out and down.
##   broadleaf: summer trees for the river valley: an oak or alder (a
##            forked trunk, limbs out to clumps of leafy twig cards) or a
##            weeping willow (a short leaning trunk, a dome of limbs, long
##            strands hanging to the water).
## Every mesh is one tree of height 1: scale it to size where it's planted.
## forest() plants them as MultiMeshes in chunks, near and far versions by
## distance.

static var _cache := {}


static func needles_material(snow := false) -> ShaderMaterial:
	var key := "needles%s" % snow
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://assets/gen/fir_branch_snow.png" if snow else "res://assets/gen/fir_branch.png"))
	m.set_shader_parameter("sway", 0.012)
	m.set_shader_parameter("tint", Color(1.0, 1.0, 1.0))
	_cache[key] = m
	return m


static func frond_material() -> ShaderMaterial:
	if _cache.has("frond"):
		return _cache["frond"]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://assets/gen/palm_frond.png"))
	m.set_shader_parameter("sway", 0.02)
	m.set_shader_parameter("sway_speed", 1.0)
	m.set_shader_parameter("backlight", Color(0.3, 0.32, 0.12))
	m.set_shader_parameter("roughness", 0.6)
	_cache["frond"] = m
	return m


static func _ring(st: SurfaceTool, c0: Vector3, c1: Vector3, r0: float, r1: float, sides: int, v0: float, v1: float) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var n0 := Vector3(cos(a0), 0.15, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.15, sin(a1)).normalized()
		var p00 := c0 + Vector3(cos(a0), 0, sin(a0)) * r0
		var p01 := c0 + Vector3(cos(a1), 0, sin(a1)) * r0
		var p10 := c1 + Vector3(cos(a0), 0, sin(a0)) * r1
		var p11 := c1 + Vector3(cos(a1), 0, sin(a1)) * r1
		var u0 := float(i) / sides
		var u1 := float(i + 1) / sides
		for v: Array in [[p00, n0, Vector2(u0, v0)], [p10, n0, Vector2(u0, v1)], [p11, n1, Vector2(u1, v1)],
				[p00, n0, Vector2(u0, v0)], [p11, n1, Vector2(u1, v1)], [p01, n1, Vector2(u1, v0)]]:
			st.set_normal(v[1])
			st.set_uv(v[2])
			st.add_vertex(v[0])


static func _card(st: SurfaceTool, p0: Vector3, p1: Vector3, side: Vector3, w0: float, w1: float, n: Vector3, col: Color, sway0: float, sway1: float) -> void:
	var a := p0 - side * w0 * 0.5
	var b := p0 + side * w0 * 0.5
	var c := p1 + side * w1 * 0.5
	var d := p1 - side * w1 * 0.5
	var c0 := Color(col.r, col.g, col.b, sway0)
	var c1 := Color(col.r, col.g, col.b, sway1)
	for v: Array in [[a, Vector2(0, 0), c0], [b, Vector2(0, 1), c0], [c, Vector2(1, 1), c1],
			[a, Vector2(0, 0), c0], [c, Vector2(1, 1), c1], [d, Vector2(1, 0), c1]]:
		st.set_normal(n)
		st.set_uv(v[1])
		st.set_color(v[2])
		st.add_vertex(v[0])


## A fir of height 1. `far`: fewer whorls and cards, for the distant slopes.
static func conifer_mesh(seed_: int, snow := false, far := false) -> ArrayMesh:
	var key := "conifer%d%s%s" % [seed_, snow, far]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 5 if far else 7
	var segs := 4
	for i in segs:
		var y0 := float(i) / segs
		var y1 := float(i + 1) / segs
		_ring(trunk, Vector3(0, y0, 0), Vector3(0, y1, 0), lerpf(0.02, 0.003, y0), lerpf(0.02, 0.003, y1), sides, y0 * 8.0, y1 * 8.0)
	# root flare: the trunk widens where it meets the ground
	_ring(trunk, Vector3(0, -0.02, 0), Vector3(0, 0.0, 0), 0.03, 0.02, sides, -0.16, 0.0)
	var cards := SurfaceTool.new()
	cards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var whorl_dy := 0.1 if far else 0.045
	var per := 4 if far else 6
	var y := 0.14 + rng.randf() * 0.03
	var turn := rng.randf() * TAU
	while y < 0.95:
		var up := y
		var length := (0.36 * pow(1.0 - up, 0.85) + 0.035) * rng.randf_range(0.88, 1.1)
		var droop := 0.15 + 0.4 * (1.0 - up)
		turn += 0.9
		for i in per:
			var a := turn + TAU * i / per + rng.randf_range(-0.25, 0.25)
			var out := Vector3(cos(a), 0, sin(a))
			var dir := (out + Vector3(0, -droop * rng.randf_range(0.7, 1.2), 0)).normalized()
			var p0 := Vector3(0, y, 0) + out * 0.006
			var p1 := p0 + dir * length
			var side := Vector3(-sin(a), 0, cos(a))
			var g := rng.randf_range(0.85, 1.1)
			var col := Color(g, g, g * rng.randf_range(0.95, 1.05))
			var n := (out * 0.55 + Vector3(0, 1, 0)).normalized()
			_card(cards, p0, p1, side, length * 0.25, length * 0.75, n, col, 0.0, 1.0)
			if not far:
				# a second card through the same branch, tipped up: depth from any angle
				var side2 := (side * 0.55 + Vector3(0, 0.84, 0)).normalized()
				_card(cards, p0, p1, side2, length * 0.2, length * 0.6, n, col * 0.92, 0.0, 1.0)
		y += whorl_dy * rng.randf_range(0.85, 1.15) * (1.0 - up * 0.35)
	# the leader: a vertical spray at the very top
	for a: float in [0.0, PI * 0.5]:
		var side := Vector3(cos(a), 0, sin(a))
		_card(cards, Vector3(0, 0.9, 0), Vector3(0, 1.03, 0), side, 0.02, 0.07, Vector3.UP, Color.WHITE, 0.3, 1.0)
	var m := ArrayMesh.new()
	trunk.commit(m)
	m.surface_set_material(0, Mats.pbr("pine_bark", 0.6, {"wetness": 0.1}))
	cards.commit(m)
	m.surface_set_material(1, needles_material(snow))
	_cache[key] = m
	return m


## A date palm of height 1 (to the crown). `lean`: how far the crown sits off
## the root, as a fraction of the height.
static func palm_mesh(seed_: int, lean := 0.08) -> ArrayMesh:
	var key := "palm%d%s" % [seed_, lean]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var la := rng.randf() * TAU
	var ld := Vector3(cos(la), 0, sin(la)) * lean
	var segs := 7
	var top := Vector3.ZERO
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var c0 := Vector3(0, t0, 0) + ld * t0 * t0
		var c1 := Vector3(0, t1, 0) + ld * t1 * t1
		top = c1
		_ring(trunk, c0, c1, lerpf(0.026, 0.02, t0), lerpf(0.026, 0.02, t1), 8, t0 * 7.0, t1 * 7.0)
	# the boot of old leaf bases just under the crown, a little wider
	_ring(trunk, top - Vector3(0, 0.06, 0), top + Vector3(0, 0.01, 0), 0.03, 0.026, 8, 7.0, 7.4)
	var fr := SurfaceTool.new()
	fr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.12, 0.12)
		# young fronds stand up in the middle, old ones arch out and hang
		var tier := float(i % 3)
		var rise := lerpf(0.9, -0.15, tier / 2.0) + rng.randf_range(-0.15, 0.15)
		var length := rng.randf_range(0.32, 0.42) * (0.85 if tier == 0.0 else 1.0)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var g := rng.randf_range(0.85, 1.08)
		var col := Color(g, g, g * 0.95)
		if tier == 2.0 and rng.randf() < 0.3:
			col = Color(1.25, 1.05, 0.6)     # an old frond going brown
		var steps := 7
		var prev_c := top
		var prev_w := 0.0
		for k in range(1, steps + 1):
			var t := float(k) / steps
			var c := top + out * length * t + Vector3(0, length * (rise * t - 0.9 * t * t), 0)
			var w := length * 0.42 * sin(clampf(t * 1.25, 0.0, 1.0) * PI * 0.5) * (1.0 - t * 0.55)
			var nrm := (Vector3(0, 1, 0) + out * 0.3).normalized()
			# creased along the midrib: each half tipped up a little
			for sgn: float in [-1.0, 1.0]:
				var s0 := prev_c + side * sgn * prev_w * 0.5 + Vector3(0, prev_w * 0.18, 0)
				var s1 := c + side * sgn * w * 0.5 + Vector3(0, w * 0.18, 0)
				var v0a := 0.5 + sgn * 0.5
				var cc0 := Color(col.r, col.g, col.b, t - 1.0 / steps)
				var cc1 := Color(col.r, col.g, col.b, t)
				for v: Array in [[prev_c, Vector2(t - 1.0 / steps, 0.5), cc0], [s0, Vector2(t - 1.0 / steps, v0a), cc0], [s1, Vector2(t, v0a), cc1],
						[prev_c, Vector2(t - 1.0 / steps, 0.5), cc0], [s1, Vector2(t, v0a), cc1], [c, Vector2(t, 0.5), cc1]]:
					fr.set_normal(nrm)
					fr.set_uv(v[1])
					fr.set_color(v[2])
					fr.add_vertex(v[0])
			prev_c = c
			prev_w = w
	var m := ArrayMesh.new()
	trunk.commit(m)
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = Mats.tex("res://assets/gen/palm_bark.png")
	bark.uv1_scale = Vector3(2, 1, 1)
	bark.roughness = 0.9
	if ResourceLoader.exists("res://assets/pbr/palm_bark/nor.jpg"):
		bark.normal_enabled = true
		bark.normal_texture = load("res://assets/pbr/palm_bark/nor.jpg")
	m.surface_set_material(0, bark)
	fr.commit(m)
	m.surface_set_material(1, frond_material())
	_cache[key] = m
	return m


## Plants `xforms` as MultiMeshes in square chunks: the near mesh up close,
## the far mesh beyond `near_range`.
static func forest(parent: Node3D, near_mesh: Mesh, far_mesh: Mesh, xforms: Array, near_range := 55.0, chunk := 40.0, shadows := true, name_ := "Trees") -> void:
	var groups := {}
	for t: Transform3D in xforms:
		var key := Vector2i(floori(t.origin.x / chunk), floori(t.origin.z / chunk))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	var n := 0
	for key: Vector2i in groups:
		var list: Array = groups[key]
		for far: bool in ([false, true] if far_mesh else [false]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = far_mesh if far else near_mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.name = "%s_%d%s" % [name_, n, "_far" if far else ""]
			if far_mesh:
				if far:
					mmi.visibility_range_begin = near_range
					mmi.visibility_range_begin_margin = 6.0
				else:
					mmi.visibility_range_end = near_range
					mmi.visibility_range_end_margin = 6.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (shadows and not far) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mmi)
		n += 1



static func leaves_material(willow := false) -> ShaderMaterial:
	var key := "leaves%s" % willow
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://assets/gen/willow_spray.png" if willow else "res://assets/gen/leaf_cluster.png"))
	m.set_shader_parameter("sway", 0.03 if willow else 0.015)
	m.set_shader_parameter("sway_speed", 0.9 if willow else 1.2)
	m.set_shader_parameter("backlight", Color(0.32, 0.4, 0.14))
	m.set_shader_parameter("alpha_cut", 0.4)
	m.set_shader_parameter("roughness", 0.65)
	_cache[key] = m
	return m


## A summer broadleaf of height 1: kind "oak" (a broad crown in clumps),
## "alder" (narrower, taller) or "willow" (weeping). `far`: fewer cards.
static func broadleaf_mesh(seed_: int, kind := "oak", far := false) -> ArrayMesh:
	var key := "broad%d%s%s" % [seed_, kind, far]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var willow := kind == "willow"
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 5 if far else 7
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * (0.12 if willow else 0.04)
	var fork_y := 0.32 if willow else (0.38 if kind == "oak" else 0.5)
	var base_r := 0.045 if willow else (0.035 if kind == "oak" else 0.022)
	var top := Vector3(0, fork_y, 0) + lean
	_ring(trunk, Vector3(0, -0.03, 0), Vector3(0, 0.0, 0), base_r * 1.5, base_r, sides, -0.2, 0.0)
	_ring(trunk, Vector3.ZERO, top, base_r, base_r * 0.8, sides, 0.0, 3.0)
	# the crown: a cloud of clumps round a centre
	var crown_c := Vector3(0, 0.66 if kind != "alder" else 0.7, 0) + lean * 1.3
	var crown_r := Vector3(0.42, 0.28, 0.42) if kind == "oak" else (Vector3(0.24, 0.32, 0.24) if kind == "alder" else Vector3(0.45, 0.2, 0.45))
	var clumps: Array = []
	var nclump := 7 if far else (14 if kind == "oak" else 10)
	for i in nclump:
		var a := TAU * i / nclump + rng.randf_range(-0.3, 0.3)
		var up := rng.randf_range(-0.5, 1.0)
		var dir := Vector3(cos(a) * sqrt(1.0 - up * up * 0.6), up, sin(a) * sqrt(1.0 - up * up * 0.6))
		var c := crown_c + dir * crown_r * rng.randf_range(0.55, 0.95)
		clumps.append(c)
		# a limb out to it from the fork
		var mid := top.lerp(c, 0.5) + Vector3(0, 0.04, 0)
		_ring(trunk, top, mid, base_r * 0.55, base_r * 0.32, 5, 3.0, 4.0)
		if not far:
			_ring(trunk, mid, c, base_r * 0.32, base_r * 0.1, 4, 4.0, 5.0)
	var cards := SurfaceTool.new()
	cards.begin(Mesh.PRIMITIVE_TRIANGLES)
	if willow:
		var wcards := SurfaceTool.new()
		wcards.begin(Mesh.PRIMITIVE_TRIANGLES)
		# a dome of short leafy sprays on top...
		for c: Vector3 in clumps:
			for k in (3 if far else 5):
				var a := rng.randf() * TAU
				var out := Vector3(cos(a), rng.randf_range(0.2, 0.7), sin(a)).normalized()
				var side := Vector3(-sin(a), 0, cos(a))
				var len := rng.randf_range(0.14, 0.2)
				_card(cards, c - out * 0.03, c + out * len, side, len * 0.5, len * 0.9, (out + Vector3.UP).normalized(), Color(0.95, 1.0, 0.85), 0.5, 1.0)
		# ...and the long strands hanging from all round the rim
		var n := 26 if far else 48
		for k in n:
			var a := TAU * k / n + rng.randf_range(-0.08, 0.08)
			var out := Vector3(cos(a), 0, sin(a))
			var rim := crown_c + Vector3(out.x * crown_r.x, 0.0, out.z * crown_r.z) * rng.randf_range(0.55, 1.05) + Vector3(0, rng.randf_range(-0.05, 0.12), 0)
			var hang := rng.randf_range(0.4, 0.62)
			var p1 := rim + Vector3(0, -hang, 0) + out * 0.08
			var side := Vector3(-out.z, 0, out.x)
			_card(wcards, rim, p1, side, 0.12, 0.16, (out + Vector3(0, 0.3, 0)).normalized(), Color(1, 1, 1), 0.3, 1.0)
			if not far:
				var side2 := (side + out * 0.9).normalized()
				_card(wcards, rim, p1, side2, 0.1, 0.13, out, Color(0.92, 0.95, 0.9), 0.3, 1.0)
		var m := ArrayMesh.new()
		trunk.commit(m)
		m.surface_set_material(0, Mats.pbr("pine_bark", 0.8, {"tint": Color(0.75, 0.72, 0.66)}))
		cards.commit(m)
		m.surface_set_material(1, leaves_material(false))
		wcards.commit(m)
		m.surface_set_material(2, leaves_material(true))
		_cache[key] = m
		return m
	# oak and alder: each clump a ball of twig cards pointing out from it
	var per := 5 if far else 9
	for c: Vector3 in clumps:
		var csize := rng.randf_range(0.16, 0.22) * (1.1 if kind == "oak" else 0.85)
		var g := rng.randf_range(0.85, 1.1)
		for k in per:
			var u := rng.randf_range(-0.6, 1.0)
			var a := rng.randf() * TAU
			var out := Vector3(cos(a) * sqrt(1.0 - u * u), u, sin(a) * sqrt(1.0 - u * u))
			# outward from the tree's centre too: the clumps face the light
			out = (out + (c - crown_c).normalized() * 0.6).normalized()
			var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
			side = side.rotated(out, rng.randf() * PI)
			var p0 := c - out * csize * 0.35
			var p1 := c + out * csize
			# darker inside the crown, sunlit outside
			var lit := clampf(0.75 + 0.35 * out.dot(Vector3(0.3, 0.8, 0.2).normalized()), 0.6, 1.1) * g
			_card(cards, p0, p1, side, csize * 0.7, csize * 1.3, (out + Vector3(0, 0.5, 0)).normalized(), Color(lit, lit, lit * 0.95), 0.4, 1.0)
	var m := ArrayMesh.new()
	trunk.commit(m)
	m.surface_set_material(0, Mats.pbr("pine_bark", 0.8, {"tint": Color(0.7, 0.68, 0.62)}))
	cards.commit(m)
	m.surface_set_material(1, leaves_material(false))
	_cache[key] = m
	return m
