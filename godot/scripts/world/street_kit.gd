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
