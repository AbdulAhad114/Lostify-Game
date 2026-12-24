class_name StreetKit
extends RefCounted
## A residential street at true scale, seen from a paper boat in the gutter:
## cambered asphalt, a cast concrete gutter pan, granite kerbs, a kerb
## outlet that a downpipe pours through, a gully grate, paving slabs and a
## cross pavement at the end the gutter runs under.
## Street runs along -z; the gutter is at x = 0..CURB_X on the right.

const CURB_X := 0.40
const CURB_TOP := 0.15
const WALK_X := 0.585


static func pan_y(x: float) -> float:
	return -0.015 - 0.05 * clampf(x / CURB_X, 0.0, 1.0)


static func road_y(x: float) -> float:
	return -0.015 + (-x) * 0.012


static func define_materials(b: WorldBuilder) -> void:
	b.define("asphalt", Mats.pbr("asphalt", 2.0, {"wetness": 0.75, "puddles": 0.6, "puddle_scale": 0.4}))
	b.define("pan", Mats.pbr("concrete", 1.5, {"wetness": 0.9}))
	b.define("curb", Mats.pbr("curb", 1.0, {"wetness": 0.55, "streaks": 0.6}))
	b.define("paver", Mats.pbr("paver", 0.8, {"wetness": 0.6, "puddles": 0.35, "puddle_scale": 0.8}))
	b.define("paver_far", Mats.pbr("paver", 0.8, {"wetness": 0.65, "puddles": 0.4, "puddle_scale": 0.8}), false)
	b.define("pit", Mats.pbr("concrete", 1.5, {"wetness": 1.0, "tint": Color(0.3, 0.3, 0.3)}), false)
	b.define("iron", Mats.pbr("metal", 0.5, {"wetness": 0.8, "metal_scale": 1.0}))
	b.define("void", Mats.std(Color(0.02, 0.02, 0.02), 1.0, 0.0, true), false)
	b.define("outlet", Mats.std(Color(0.55, 0.55, 0.52), 0.4, 0.0, true))
	b.define("lines", Mats.std(Color.WHITE, 0.55, 0.0, true), false)
	b.define("tower", Mats.pbr("concrete", 3.0, {"wetness": 0.4, "streaks": 1.0, "tint": Color(0.78, 0.78, 0.8)}), false)


## cfg: z0, z1 (gutter end), end_z (facade of the end row), road_x,
##      far_x (left facade), wall_x (right facade), outlet_z,
##      grate: Rect2 (x, z) of the gully grate in the pan, slot: Vector2(x0, x1)
static func build(b: WorldBuilder, parent: Node3D, rng: RandomNumberGenerator, cfg: Dictionary) -> void:
	var z0: float = cfg.z0
	var z1: float = cfg.z1
	var end_z: float = cfg.end_z
	var road_x: float = cfg.road_x
	var far_x: float = cfg.far_x
	var wall_x: float = cfg.wall_x
	var grate: Rect2 = cfg.grate
	var slot: Vector2 = cfg.slot
	b.xf = Transform3D.IDENTITY
	# road, cambered down towards the gutter
	b.k("asphalt").face([Vector3(road_x, road_y(road_x), z1), Vector3(0, road_y(0), z1), Vector3(0, road_y(0), z0), Vector3(road_x, road_y(road_x), z0)], Vector3.UP)
	# gutter pan in cast sections; the grate makes a hole in one
	var z := z0
	while z > z1 + 0.01:
		var zb := maxf(z - 1.5, z1)
		var tone := rng.randf_range(0.88, 1.04)
		var col := Color(tone, tone, tone)
		var gz0 := grate.position.y
		var gz1 := grate.end.y
		if zb < gz1 and z > gz0:
			_pan(b, 0.0, CURB_X, z, gz1, col)
			_pan(b, 0.0, grate.position.x, gz1, gz0, col)
			_pan(b, grate.end.x, CURB_X, gz1, gz0, col)
			_pan(b, 0.0, CURB_X, gz0, zb, col)
		else:
			_pan(b, 0.0, CURB_X, z, zb, col)
		z = zb
	_kerb(b, rng, z0, z1)
	_grate(b, grate)
	_outlet(b, parent, cfg.outlet_z)
	# right pavement: individual slabs, the closest thing to the camera
	var pk := b.k("paver")
	var x := WALK_X + 0.006
	while x < wall_x - 0.01:
		var x1 := minf(x + 0.6, wall_x)
		z = z0
		while z > end_z + 0.01:
			var zz := maxf(z - 0.6, end_z)
			var top := CURB_TOP + rng.randf_range(-0.004, 0.003)
			var tn := rng.randf_range(0.82, 1.05)
			pk.box(Vector3(x + 0.003, top - 0.05, zz + 0.003), Vector3(x1 - 0.003, top, z - 0.003), Color(tn, tn * 0.99, tn * 0.97))
			z = zz
		x = x1
	b.k("pit").face([Vector3(WALK_X, CURB_TOP - 0.012, end_z), Vector3(wall_x, CURB_TOP - 0.012, end_z), Vector3(wall_x, CURB_TOP - 0.012, z0), Vector3(WALK_X, CURB_TOP - 0.012, z0)], Vector3.UP)
	# cross pavement at the end: slabs over the gutter slot
	var ek := b.k("paver")
	x = road_x - 0.6
	while x < WALK_X:
		var x1 := minf(x + 0.6, WALK_X)
		z = z1 - 0.18
		while z > end_z + 0.01:
			var zz := maxf(z - 0.6, end_z)
			var tn := rng.randf_range(0.82, 1.05)
			var top := CURB_TOP + rng.randf_range(-0.003, 0.002)
			ek.box(Vector3(x + 0.003, top - 0.03, zz + 0.003), Vector3(x1 - 0.003, top, z - 0.003), Color(tn, tn, tn * 0.97))
			z = zz
		x = x1
	# cross kerb, broken by the slot the gutter runs into
	var ck := b.k("curb")
	for seg: Vector2 in [Vector2(road_x, slot.x), Vector2(slot.y, WALK_X)]:
		if seg.y - seg.x < 0.01:
			continue
		var top := CURB_TOP
		var bottom := road_y(0) - 0.08
		ck.box(Vector3(seg.x, bottom, z1 - 0.18), Vector3(seg.y, top, z1), Color(0.95, 0.95, 0.93))
	# lintel over the slot
	ck.box(Vector3(slot.x, 0.13, z1 - 0.18), Vector3(slot.y, CURB_TOP, z1), Color(0.9, 0.9, 0.88))
	# the far side: kerb, pavement, and the road's end
	b.k("curb").box(Vector3(road_x - 0.6, road_y(road_x) - 0.05, end_z), Vector3(road_x, CURB_TOP, z0), Color(0.9, 0.9, 0.9))
	b.k("paver_far").face([Vector3(far_x, CURB_TOP, end_z), Vector3(road_x - 0.6, CURB_TOP, end_z), Vector3(road_x - 0.6, CURB_TOP, z0), Vector3(far_x, CURB_TOP, z0)], Vector3.UP)


static func _pan(b: WorldBuilder, x0: float, x1: float, za: float, zb: float, col: Color) -> void:
	if za - zb < 0.01 or x1 - x0 < 0.005:
		return
	var prof := PackedVector2Array([Vector2(x0, pan_y(x0)), Vector2(x1, pan_y(x1)), Vector2(x1, -0.25), Vector2(x0, -0.25)])
	b.k("pan").extrude(prof, za - 0.003, zb + 0.003, col)


static func _kerb(b: WorldBuilder, rng: RandomNumberGenerator, z0: float, z1: float) -> void:
	var k := b.k("curb")
	var z := z0
	while z > z1 + 0.01:
		var zb := maxf(z - 1.0, z1)
		var dx := rng.randf_range(-0.002, 0.002)
		var dy := rng.randf_range(-0.003, 0.002)
		var tone := rng.randf_range(0.85, 1.05)
		var prof := PackedVector2Array([
			Vector2(CURB_X + dx, -0.08), Vector2(CURB_X + dx, 0.134 + dy), Vector2(CURB_X + dx + 0.005, 0.146 + dy),
			Vector2(CURB_X + dx + 0.016, CURB_TOP + dy), Vector2(WALK_X, CURB_TOP + dy), Vector2(WALK_X, -0.08)])
		k.extrude(prof, z - 0.003, zb + 0.003, Color(tone, tone, tone * 0.98))
		z = zb


## Gully grate: a dark pit with a cast-iron grid over it.
static func _grate(b: WorldBuilder, g: Rect2) -> void:
	var x0 := g.position.x
	var x1 := g.end.x
	var za := g.position.y
	var zb := g.end.y
	var y0 := -0.6
	var pit := b.k("pit")
	pit.face([Vector3(x0, y0, za), Vector3(x1, y0, za), Vector3(x1, pan_y(x1), za), Vector3(x0, pan_y(x0), za)], Vector3.BACK)
	pit.face([Vector3(x0, y0, zb), Vector3(x1, y0, zb), Vector3(x1, pan_y(x1), zb), Vector3(x0, pan_y(x0), zb)], Vector3.FORWARD)
	pit.face([Vector3(x0, y0, za), Vector3(x0, y0, zb), Vector3(x0, pan_y(x0), zb), Vector3(x0, pan_y(x0), za)], Vector3.RIGHT)
	pit.face([Vector3(x1, y0, za), Vector3(x1, y0, zb), Vector3(x1, pan_y(x1), zb), Vector3(x1, pan_y(x1), za)], Vector3.LEFT)
	b.k("void").face([Vector3(x0, -0.25, za), Vector3(x1, -0.25, za), Vector3(x1, -0.25, zb), Vector3(x0, -0.25, zb)], Vector3.UP, Color(0.03, 0.03, 0.03))
	var k := b.k("iron")
	var top := -0.021   # proud of the run-off: the bars break the surface
	var t := 0.04
	k.box(Vector3(x0, top - t, za), Vector3(x0 + 0.02, top, zb))
	k.box(Vector3(x1 - 0.02, top - t, za), Vector3(x1, top, zb))
	k.box(Vector3(x0, top - t, za), Vector3(x1, top, za + 0.02))
	k.box(Vector3(x0, top - t, zb - 0.02), Vector3(x1, top, zb))
	var z := za + 0.045
	while z < zb - 0.03:
		k.box(Vector3(x0 + 0.02, top - t, z - 0.007), Vector3(x1 - 0.02, top - 0.002, z + 0.007))
		z += 0.04
	var mx := (x0 + x1) * 0.5
	k.box(Vector3(mx - 0.008, top - t, za + 0.02), Vector3(mx + 0.008, top - 0.004, zb - 0.02))


## A downpipe outlet through the kerb face, with the gushing stream.
static func _outlet(b: WorldBuilder, parent: Node3D, oz: float) -> void:
	b.k("outlet").tube_x(Vector3(CURB_X - 0.035, 0.03, oz), 0.04, 0.034, 0.029, 24, Color(0.75, 0.74, 0.7))
	var disc: Array = []
	for i in 16:
		var a := TAU * i / 16
		disc.append(Vector3(CURB_X - 0.004, 0.03, oz) + Vector3(0, cos(a), sin(a)) * 0.029)
	b.k("void").face(disc, Vector3.LEFT, Color(0.02, 0.02, 0.02))
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(-1, 0.1, 0)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 0.75
	pm.gravity = Vector3(0, -9.8, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.014
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	p.amount = 300
	p.lifetime = 0.16
	p.position = Vector3(CURB_X - 0.04, 0.025, oz)
	p.draw_pass_1 = Props.drop_mesh(0.006)
	p.visibility_aabb = AABB(Vector3(-0.3, -0.2, -0.2), Vector3(0.6, 0.4, 0.4))
	p.name = "OutletStream"
	parent.add_child(p)


## The downpipe on the facade that feeds the kerb outlet.
static func downpipe(b: WorldBuilder, wall_x: float, oz: float) -> void:
	b.xf = Transform3D.IDENTITY
	var k := b.k("metal_paint")
	k.cylinder(Vector3(wall_x - 0.07, CURB_TOP, oz), Vector3(wall_x - 0.07, 5.5, oz), 0.045, 12)
	for y: float in [0.6, 1.6, 2.6, 3.6, 4.6]:
		k.box(Vector3(wall_x - 0.12, y, oz - 0.012), Vector3(wall_x, y + 0.025, oz + 0.012))
	# shoe, and the channel under the slabs to the kerb
	k.cylinder(Vector3(wall_x - 0.07, CURB_TOP + 0.12, oz), Vector3(wall_x - 0.2, CURB_TOP + 0.005, oz), 0.045, 12)


# ------------------------------------------------------------- dressing

## Telegraph poles and the wires sagging across the street, road markings,
## cones round the gully, bikes, a guard rail and the town's tower blocks.
static func dress(b: WorldBuilder, parent: Node3D, rng: RandomNumberGenerator, cfg: Dictionary) -> void:
	b.xf = Transform3D.IDENTITY
	var road_x: float = cfg.road_x
	var z0: float = cfg.z0
	var z1: float = cfg.z1
	# double yellow lines just off the gutter, and the centre line
	var yk := b.k("lines")
	for lx: float in [-0.08, -0.19]:
		yk.face([Vector3(lx - 0.05, road_y(lx) + 0.003, z1), Vector3(lx + 0.0, road_y(lx) + 0.003, z1), Vector3(lx, road_y(lx) + 0.003, z0), Vector3(lx - 0.05, road_y(lx) + 0.003, z0)], Vector3.UP, Color(0.95, 0.75, 0.1))
	var cx := road_x * 0.5
	var z := z0 - 1.0
	while z > z1 + 1.0:
		yk.face([Vector3(cx - 0.05, road_y(cx) + 0.002, z - 3.0), Vector3(cx + 0.05, road_y(cx) + 0.002, z - 3.0), Vector3(cx + 0.05, road_y(cx) + 0.002, z), Vector3(cx - 0.05, road_y(cx) + 0.002, z)], Vector3.UP, Color(0.92, 0.92, 0.88))
		z -= 6.0
	# SLOW in the near lane, for traffic coming up the street (+z, driving
	# on the left): letters run from +x to -x, their tops toward +z
	var sk := MeshKit.new()
	var sx := cx * 0.5
	var sy := road_y(sx) + 0.004
	sk.face([Vector3(sx + 0.75, sy, -7.6), Vector3(sx - 0.75, sy, -7.6), Vector3(sx - 0.75, sy, -10.0), Vector3(sx + 0.75, sy, -10.0)], Vector3.UP, Color.WHITE,
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var slow := MeshInstance3D.new()
	slow.mesh = sk.build()
	slow.material_override = Mats.textured("res://assets/gen/road_slow.png", 0.6, true)
	slow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(slow)
	# telegraph poles, alternating sides, with sagging wires
	var poles: Array[Vector3] = []
	var wall_x: float = cfg.wall_x
	for spec: Array in [[wall_x - 0.4, 3.0], [road_x - 1.0, -4.5], [wall_x - 0.4, -13.0], [road_x - 1.0, -20.5], [wall_x - 0.4, -26.0]]:
		var base := Vector3(spec[0], CURB_TOP, spec[1])
		var top := base + Vector3(rng.randf_range(-0.05, 0.05), 8.2, 0)
		b.k("wood").cylinder(base, top, 0.12, 9, Color(0.55, 0.5, 0.45))
		b.k("wood").box(top + Vector3(-0.8, -0.5, -0.06), top + Vector3(0.8, -0.38, 0.06), Color(0.55, 0.5, 0.45))
		for ix: float in [-0.65, -0.25, 0.25, 0.65]:
			b.k("float").cylinder(top + Vector3(ix, -0.38, 0), top + Vector3(ix, -0.24, 0), 0.03, 6, Color(0.9, 0.9, 0.88))
		poles.append(top + Vector3(0, -0.24, 0))
	for i in poles.size() - 1:
		for ix: float in [-0.65, 0.25, 0.65]:
			_wire(b, poles[i] + Vector3(ix, 0, 0), poles[i + 1] + Vector3(-ix, 0, 0), 0.45 + rng.randf() * 0.2)
	# service drops to the houses
	for i in [0, 2, 4]:
		_wire(b, poles[i], Vector3(wall_x - 0.05, 4.8, poles[i].z - 2.0), 0.25)
	# cones round the gully, and one by the slot
	var g: Rect2 = cfg.grate
	for c: Vector3 in [Vector3(-0.22, 0, g.end.y + 0.5), Vector3(-0.3, 0, g.position.y - 0.5), Vector3(-0.45, 0, cfg.z1 + 1.2)]:
		var cn := cone_node(int(c.z * 7.0))
		parent.add_child(cn)
		cn.position = Vector3(c.x, road_y(c.x), c.z)
		cn.rotation.y = c.z * 1.7
	# bikes leaning on the guard rail and against the viaduct
	for spec: Array in [[Vector3(1.0, CURB_TOP, -23.7), 0.08, Color(0.12, 0.3, 0.55)], [Vector3(1.0, CURB_TOP, -24.8), -0.05, Color(0.55, 0.12, 0.1)],
			[Vector3(road_x - 1.75, CURB_TOP, -11.0), 0.1, Color(0.2, 0.2, 0.2)], [Vector3(road_x - 1.75, CURB_TOP, -12.1), -0.12, Color(0.85, 0.85, 0.8)]]:
		bicycle(b, spec[0], spec[1], spec[2])
	# pedestrian guard rail along the kerb near the end of the street
	var gk := b.k("metal_paint")
	z = -22.4
	while z > z1 + 0.2:
		gk.cylinder(Vector3(0.66, CURB_TOP, z), Vector3(0.66, 1.1, z), 0.022, 6)
		z -= 1.0
	gk.cylinder(Vector3(0.66, 1.08, -22.4), Vector3(0.66, 1.08, z1 + 0.2), 0.025, 6)
	gk.cylinder(Vector3(0.66, 0.4, -22.4), Vector3(0.66, 0.4, z1 + 0.2), 0.018, 6)
	# tower blocks over the rooftops, grey in the rain
	b.xf = Transform3D.IDENTITY
	for tw: Array in [[Vector3(-46, 0, -95), Vector3(16, 46, 16)], [Vector3(-22, 0, -125), Vector3(20, 62, 18)], [Vector3(-70, 0, -70), Vector3(14, 34, 14)]]:
		var p: Vector3 = tw[0]
		var s: Vector3 = tw[1]
		b.k("tower").box(p - Vector3(s.x * 0.5, 0, s.z * 0.5), p + Vector3(s.x * 0.5, s.y, s.z * 0.5), Color(0.9, 0.9, 0.92))
		b.k("tower").box(p + Vector3(-2, s.y, -2), p + Vector3(2, s.y + 3, 2), Color(0.8, 0.8, 0.82))
		# ribbon windows, one band a floor, on all four sides
		var fy := 3.0
		while fy < s.y - 1.5:
			for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var half := (s.x if side.z != 0.0 else s.z) * 0.5 - 0.8
				var t := Vector3(side.z, 0, side.x)
				var c := p + Vector3(side.x * (s.x * 0.5 + 0.02), fy, side.z * (s.z * 0.5 + 0.02))
				var lit := rng.randf() < 0.12
				b.k("tower").face([c - t * half, c + t * half, c + t * half + Vector3(0, 1.3, 0), c - t * half + Vector3(0, 1.3, 0)], side,
					Color(0.55, 0.48, 0.3) if lit else Color(0.12, 0.13, 0.15))
			fy += 2.8


static func _wire(b: WorldBuilder, a: Vector3, c: Vector3, sag: float) -> void:
	var n := 8
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(c, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		b.k("steel").cylinder(prev, p, 0.012, 3, Color.WHITE, false)
		prev = p


## A 50 cm road cone: a turned, slightly glossy orange PVC shell with a
## rolled lip at the top, a white retro-reflective sleeve, and a heavy
## rounded-square rubber base with a raised collar. Lathed with smooth normals;
## road grime darkens it towards the foot. All cones share one mesh.
static var _cone_mesh: ArrayMesh
static var _cone_mats: Array = []

static func cone_node(seed_ := 0) -> Node3D:
	if _cone_mesh == null:
		_build_cone()
	var mi := MeshInstance3D.new()
	mi.name = "Cone"
	mi.mesh = _cone_mesh
	# each cone weathered a little differently
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	mi.set_instance_shader_parameter("dirt", rng.randf_range(0.15, 0.6))
	var root := Node3D.new()
	root.name = "TrafficCone"
	root.add_child(mi)
	return root


static func _build_cone() -> void:
	const SEG := 40
	# the shell's profile (radius, height), foot to tip; the sleeve between
	var shell := [Vector2(0.142, 0.045), Vector2(0.136, 0.06), Vector2(0.104, 0.215), Vector2(0.084, 0.315), Vector2(0.052, 0.445), Vector2(0.036, 0.482), Vector2(0.03, 0.49), Vector2(0.022, 0.488)]
	var mesh := ArrayMesh.new()
	# 0: orange shell, as three bands so the sleeve sits in its own surface
	_lathe(mesh, [shell[0], shell[1], shell[2], Vector2(0.1005, 0.232)], SEG, 0.0, 0.003)
	_lathe(mesh, [Vector2(0.1008, 0.232), Vector2(0.0848, 0.312)], SEG, 0.0, 0.0018)
	_lathe(mesh, [Vector2(0.084, 0.315)] + shell.slice(3), SEG, 0.0, 0.003)
	# 1: the reflective sleeve, standing just proud of the shell
	_lathe(mesh, [Vector2(0.1028, 0.229), Vector2(0.1032, 0.232), Vector2(0.0872, 0.312), Vector2(0.0866, 0.315)], SEG, 0.0, 0.0)
	# 2: the rubber base: a rounded square slab with a chamfered top and a collar
	_lathe(mesh, [Vector2(0.0, 0.0), Vector2(0.188, 0.0), Vector2(0.192, 0.006), Vector2(0.19, 0.022), Vector2(0.178, 0.03),
		Vector2(0.16, 0.032), Vector2(0.155, 0.04), Vector2(0.15, 0.058), Vector2(0.143, 0.062)], SEG * 2, 0.32, 0.0)
	var orange := ShaderMaterial.new()
	orange.shader = _cone_shader()
	orange.set_shader_parameter("base", Color(0.96, 0.33, 0.04))
	orange.set_shader_parameter("rough", 0.38)
	var sleeve := ShaderMaterial.new()
	sleeve.shader = orange.shader
	sleeve.set_shader_parameter("base", Color(0.86, 0.87, 0.86))
	sleeve.set_shader_parameter("rough", 0.22)
	sleeve.set_shader_parameter("prism", 1.0)
	var rubber := ShaderMaterial.new()
	rubber.shader = orange.shader
	rubber.set_shader_parameter("base", Color(0.045, 0.045, 0.045))
	rubber.set_shader_parameter("rough", 0.82)
	for i in 3:
		mesh.surface_set_material(i, orange)
	mesh.surface_set_material(3, sleeve)
	mesh.surface_set_material(4, rubber)
	_cone_mesh = mesh


## A surface of revolution about +y with smooth normals. squircle > 0 turns
## the circle into a rounded square (the base slab); dent dimples the shell
## where it has been knocked about.
static func _lathe(mesh: ArrayMesh, prof: Array, seg: int, squircle: float, dent: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for j in prof.size():
		var p: Vector2 = prof[j]
		var row: Array = []
		for i in seg + 1:
			var a := TAU * float(i) / seg
			var c := cos(a)
			var s := sin(a)
			var k := 1.0
			if squircle > 0.0 and p.y <= 0.031:
				# superellipse |x|^n + |z|^n = 1, n = 5: a square with round corners
				k = pow(pow(absf(c), 5.0) + pow(absf(s), 5.0), -0.2)
			var r := p.x * k * (1.0 - dent * (sin(a * 3.0 + p.y * 40.0) * 0.5 + 0.5) * 8.0)
			row.append(Vector3(c * r, p.y, -s * r))
		rows.append(row)
	for j in prof.size() - 1:
		for i in seg:
			var v00: Vector3 = rows[j][i]
			var v01: Vector3 = rows[j][i + 1]
			var v10: Vector3 = rows[j + 1][i]
			var v11: Vector3 = rows[j + 1][i + 1]
			for v: Vector3 in [v00, v10, v11, v00, v11, v01]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	st.commit(mesh)


static func _cone_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 base : source_color;
uniform float rough = 0.4;
uniform float prism = 0.0;
instance uniform float dirt = 0.3;
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { lp = VERTEX; }
void fragment() {
	float ang = atan(lp.z, lp.x);
	vec2 q = vec2(ang * 6.0, lp.y * 40.0);
	float grime = smoothstep(0.32, 0.0, lp.y) * dirt;                 // road spray up the foot
	grime += smoothstep(0.55, 0.9, n2(q * vec2(1.0, 0.25))) * 0.35 * dirt; // drips down the shell
	float scuff = smoothstep(0.72, 0.95, n2(q * 3.0 + 7.0));
	vec3 c = base.rgb;
	c = mix(c, c * vec3(0.55, 0.5, 0.45), clamp(grime, 0.0, 0.85));
	c = mix(c, c * 0.8 + 0.06, scuff * 0.5);
	ALBEDO = c;
	ROUGHNESS = clamp(rough + grime * 0.35 + scuff * 0.2, 0.0, 1.0);
	SPECULAR = 0.5;
	if (prism > 0.5) {
		// micro-prism sheeting: a fine diamond grid and a bright return to the viewer
		vec2 g = fract(vec2(ang * 60.0, lp.y * 260.0));
		float line = step(0.94, max(g.x, g.y));
		ALBEDO = mix(c, c * 0.8, line);
		float back = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 6.0);
		EMISSION = vec3(0.12) * back * (1.0 - grime);
		METALLIC = 0.35;
	}
}
"""
	return sh


static func _frustum(k: MeshKit, base: Vector3, h: float, r0: float, r1: float, col: Color) -> void:
	var n := 14
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		k.face([base + d0 * r0, base + d1 * r0, base + d1 * r1 + Vector3(0, h, 0), base + d0 * r1 + Vector3(0, h, 0)], (d0 + d1).normalized() + Vector3(0, (r0 - r1) / h, 0), col)


## A plain town bike, leaning a little.
static func bicycle(b: WorldBuilder, pos: Vector3, lean: float, col: Color) -> void:
	b.xf = Transform3D(Basis(Vector3.FORWARD, lean), pos)
	var k := b.k("paint")
	var rw := 0.33
	var back := Vector3(0, rw, 0.5)
	var front := Vector3(0, rw, -0.52)
	for c: Vector3 in [back, front]:
		var n := 16
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			k.cylinder(c + Vector3(0, cos(a0), sin(a0)) * rw, c + Vector3(0, cos(a1), sin(a1)) * rw, 0.018, 5, Color(0.05, 0.05, 0.05), false)
		k.cylinder(c - Vector3(0.03, 0, 0), c + Vector3(0.03, 0, 0), 0.03, 6, Color(0.6, 0.6, 0.6))
	var crank := Vector3(0, 0.3, 0.08)
	var seat := Vector3(0, 0.85, 0.22)
	var head := Vector3(0, 0.82, -0.38)
	for seg: Array in [[back, crank], [back, seat], [crank, seat], [crank, head], [seat - Vector3(0, 0.05, 0.03), head], [head, front], [head, head + Vector3(0, 0.18, 0.04)]]:
		k.cylinder(seg[0], seg[1], 0.016, 6, col)
	k.cylinder(head + Vector3(-0.28, 0.18, 0.06), head + Vector3(0.28, 0.18, 0.06), 0.012, 6, Color(0.2, 0.2, 0.2))
	k.box(seat + Vector3(-0.05, 0.0, -0.12), seat + Vector3(0.05, 0.05, 0.06), Color(0.08, 0.07, 0.06))
	# a basket on the front, like half the bikes in town
	k.box(front + Vector3(-0.17, 0.42, -0.12), front + Vector3(0.17, 0.62, 0.15), Color(0.3, 0.3, 0.3))
	b.xf = Transform3D.IDENTITY
