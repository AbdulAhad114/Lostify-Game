class_name RunScenery
extends RefCounted
## Landmarks from the story that turn up beside Paper Run's endless sea, one
## set for each chapter you have finished: the harbour wall at home, the
## Kestrel at anchor, ice floes, regatta buoys, a sea stack, Saltmere's
## drowned church and the island lighthouse. Each set is built into one node
## (or a moored boat) so the run can clear it away behind the boat.

## [chapter that unlocks it, id, what the HUD says as you pass]
const SETS := [
	[1, "pier", "The end of the harbour wall at home"],
	[2, "kestrel", "The Kestrel at anchor, and Papa waving"],
	[3, "ice", "Ice floes, a long way south of home"],
	[4, "regatta", "A regatta mark, left behind after the race"],
	[5, "stack", "A sea stack, like the island's"],
	[6, "spire", "A drowned church, like Saltmere's"],
	[7, "light", "The island light"],
]


## The sets you have earned: one per chapter finished (all of them in tests).
static func unlocked(all := false) -> Array:
	var done := 7 if all else int(SaveGame.get_value("record", "chapters", 0))
	return SETS.filter(func(s: Array) -> bool: return int(s[0]) <= done)


## Build one set with its centre at `at` (on the water), its front facing
## the run along `face`. Adds nodes, colliders and boats to the run's chunk.
static func build(run: PaperRun, id: String, at: Vector3, face: float, ch: Dictionary) -> Node3D:
	var c2 := Vector2(at.x, at.z)
	# `face` turns local Z along the run; sets are laid out with local X along
	# the run (their length) and Z across it
	var yaw := face - PI * 0.5
	match id:
		"kestrel":
			var k := Chapter2.make_kestrel()
			var pp: Node3D = k.get_node("Papa")
			pp.position = Vector3(0.55, 0.74, 0.6)
			pp.rotation.y = PI
			PersonKit.pose(pp, "wave")
			ch.boats.append(run.traffic.add_moored(k, at, face, 1.2))
			return k
		"regatta":
			var l := BoatKit.launch(Color(0.85, 0.83, 0.76), Color(0.45, 0.22, 0.1), 7, true)
			ch.boats.append(run.traffic.add_moored(l, at + Vector3(cos(yaw), 0, -sin(yaw)) * 3.0, face, 1.2))
	var root := Node3D.new()
	root.name = "Landmark_" + id
	run.add_child(root)
	root.position = at
	root.rotation.y = yaw
	ch.nodes.append(root)
	var b := WorldBuilder.new()
	b.define("rs_stone", Mats.pbr("stone_wall", 1.6, {"wetness": 0.7, "streaks": 0.5}))
	b.define("rs_coping", Mats.pbr("concrete", 1.0, {"wetness": 0.6, "tint": Color(0.86, 0.85, 0.8)}))
	b.define("rs_white", Mats.pbr("plaster", 1.4, {"wetness": 0.5, "tint": Color(0.97, 0.96, 0.94)}))
	b.define("rs_slate", Mats.pbr("roof", 1.4, {"wetness": 0.8, "tint": Color(0.45, 0.47, 0.52)}))
	b.define("rs_iron", Mats.std(Color(0.06, 0.065, 0.07), 0.45, 0.6))
	b.define("rs_dark", Mats.std(Color(0.03, 0.03, 0.035), 0.6))
	b.define("rs_paint", Mats.std(Color(0.95, 0.45, 0.08), 0.45))
	b.define("rs_weed", Mats.std(Color(0.16, 0.2, 0.09), 0.35), false)
	b.define("rs_rock", Mats.pbr("rock", 2.0, {"wetness": 0.8, "streaks": 0.5, "tint": Color(0.55, 0.53, 0.5)}))
	match id:
		"pier":
			# the pier end: big dressed blocks, a coping, bollards and a lamp
			b.k("rs_stone").box(Vector3(-3.0, -2.5, -2.0), Vector3(3.0, 1.2, 2.0))
			b.k("rs_coping").box(Vector3(-3.1, 1.2, -2.1), Vector3(3.1, 1.35, 2.1))
			b.k("rs_weed").box(Vector3(-3.02, -0.1, -2.02), Vector3(3.02, 0.25, 2.02))
			for bx: float in [-2.3, 2.3]:
				b.k("rs_iron").cylinder(Vector3(bx, 1.35, -1.6), Vector3(bx, 1.75, -1.6), 0.14, 10)
			b.flush(root)
			Scans.place(root, "street_lamp_01", Vector3(2.4, 1.35, 1.4), 0.0, 1.0)
			ch.shapes.append(run.colliders.capsule(c2 - _ax(yaw) * 2.6, c2 + _ax(yaw) * 2.6, 2.1, 1.0, "pier"))
		"ice":
			var im := IceKit.ice_material()
			for spec: Array in [[Vector3(0, 0, 0), 2.4, 5], [Vector3(3.6, 0, 1.6), 1.5, 6], [Vector3(-3.2, 0, -1.2), 1.2, 7]]:
				var f := MeshInstance3D.new()
				f.mesh = IceKit.floe_mesh(int(spec[2]) * 13, float(spec[1]))
				f.material_override = im
				f.position = spec[0]
				root.add_child(f)
			var berg := MeshInstance3D.new()
			berg.mesh = IceKit.berg_mesh(91, Vector3(1.6, 2.4, 1.4))
			berg.material_override = im
			berg.position = Vector3(6.4, 0, 0.3)
			root.add_child(berg)
			b.flush(root)
			ch.shapes.append(run.colliders.circle(c2, 3.0, 1.0, "ice"))
			ch.shapes.append(run.colliders.circle(c2 + _ax(yaw) * 3.6, 1.6, 1.0, "ice"))
			ch.shapes.append(run.colliders.circle(c2 - _ax(yaw) * 3.2, 1.3, 1.0, "ice"))
			ch.shapes.append(run.colliders.circle(c2 + _ax(yaw) * 6.4, 1.7, 1.0, "ice"))
		"regatta":
			# a big orange mark with its flag, on a mooring
			var p := b.k("rs_paint")
			p.cylinder(Vector3(0, -0.4, 0), Vector3(0, 0.9, 0), 0.75, 16)
			p.cylinder(Vector3(0, 0.9, 0), Vector3(0, 1.15, 0), 0.5, 16)
			b.k("rs_iron").cylinder(Vector3(0, 1.15, 0), Vector3(0, 3.2, 0), 0.04, 6)
			b.flush(root)
			var flag := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.8, 0.55)
			flag.mesh = qm
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color(0.9, 0.15, 0.1)
			fm.cull_mode = BaseMaterial3D.CULL_DISABLED
			flag.material_override = fm
			flag.position = Vector3(0.42, 2.85, 0)
			root.add_child(flag)
			ch.shapes.append(run.colliders.circle(c2, 0.85, 1.0, "mark"))
		"stack":
			# a sea stack: a column of rock, ledged and leaning, boulders at its foot
			_crag(b, Vector3.ZERO, [[-1.5, 2.2], [2.0, 1.9], [4.2, 1.6], [6.0, 1.2], [7.2, 0.8]], 3)
			b.k("rs_weed").cylinder(Vector3(0, -0.1, 0), Vector3(0, 0.35, 0), 2.24, 9)
			b.flush(root)
			for a: float in [0.4, 2.3, 4.1]:
				Scans.place(root, "coast_land_rocks_03", Vector3(cos(a) * 2.4, 0, sin(a) * 2.4), a * 1.7, 0.22, 0.45)
			ch.shapes.append(run.colliders.circle(c2, 2.4, 1.0, "rock"))
			var gp := at + Vector3(0, 0.3, 3.0)
			ch.gulls.append(run.wildlife.add_gull(gp, randf() * TAU, gp + Vector3(4, 6, -8), 1.4, gp))
		"spire":
			# the church tower and its slate spire, standing out of the sea,
			# and the ridge of a cottage roof beside it
			var s := b.k("rs_stone")
			s.box(Vector3(-1.6, -2.0, -1.6), Vector3(1.6, 5.5, 1.6))
			var top := Vector3(0, 5.5, 0)
			var apex := Vector3(0, 10.0, 0)
			var cs := [Vector3(-1.7, 5.5, -1.7), Vector3(1.7, 5.5, -1.7), Vector3(1.7, 5.5, 1.7), Vector3(-1.7, 5.5, 1.7)]
			for i in 4:
				var q0: Vector3 = cs[i]
				var q1: Vector3 = cs[(i + 1) % 4]
				var mid := (q0 + q1) * 0.5
				b.k("rs_slate").face([q0, q1, apex], Vector3(mid.x, 0.4, mid.z).normalized())
			for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				var cc := side * 1.61 + Vector3(0, 4.3, 0)
				var t := Vector3(side.z, 0, side.x)
				b.k("rs_dark").face([cc - t * 0.35, cc + t * 0.35, cc + t * 0.35 + Vector3(0, 0.9, 0), cc - t * 0.35 + Vector3(0, 0.9, 0)], side)
			b.k("rs_iron").cylinder(apex, apex + Vector3(0, 0.9, 0), 0.04, 6)
			b.k("rs_iron").box(apex + Vector3(-0.3, 0.6, -0.02), apex + Vector3(0.3, 0.65, 0.02))
			b.k("rs_weed").box(Vector3(-1.62, -0.1, -1.62), Vector3(1.62, 0.3, 1.62))
			# the cottage roof, just its ridge and a chimney out of the water
			var r0 := Vector3(3.0, 0.0, -1.5)
			b.k("rs_slate").face([r0 + Vector3(0, -0.2, -1.4), r0 + Vector3(4, -0.2, -1.4), r0 + Vector3(4, 0.9, 0), r0 + Vector3(0, 0.9, 0)], Vector3(0, 0.8, -0.6))
			b.k("rs_slate").face([r0 + Vector3(0, 0.9, 0), r0 + Vector3(4, 0.9, 0), r0 + Vector3(4, -0.2, 1.4), r0 + Vector3(0, -0.2, 1.4)], Vector3(0, 0.8, 0.6))
			b.k("rs_stone").box(r0 + Vector3(3.3, 0.5, -0.3), r0 + Vector3(3.8, 1.6, 0.3))
			b.flush(root)
			ch.shapes.append(run.colliders.circle(c2, 2.3, 1.0, "tower"))
			var rw := at + Basis(Vector3.UP, yaw) * Vector3(5.0, 0, -1.5)
			var rc := Vector2(rw.x, rw.z)
			ch.shapes.append(run.colliders.capsule(rc - _ax(yaw) * 2.0, rc + _ax(yaw) * 2.0, 1.4, 1.0, "roof"))
		"light":
			# a little lighthouse on its rock, its lamp lit
			_crag(b, Vector3.ZERO, [[-1.5, 2.3], [0.5, 2.0], [0.95, 1.5]], 11)
			b.k("rs_weed").cylinder(Vector3(0, -0.1, 0), Vector3(0, 0.3, 0), 2.34, 9)
			for a: float in [0.9, 2.8, 4.6]:
				Scans.place(root, "coast_land_rocks_03", Vector3(cos(a) * 2.5, 0, sin(a) * 2.5), a * 1.3, 0.2, 0.45)
			var w := b.k("rs_white")
			var segs := 16
			for i in segs:
				var a0 := TAU * i / segs
				var a1 := TAU * (i + 1) / segs
				w.face([Vector3(cos(a0) * 1.3, 0.7, sin(a0) * 1.3), Vector3(cos(a1) * 1.3, 0.7, sin(a1) * 1.3),
					Vector3(cos(a1) * 0.95, 9.0, sin(a1) * 0.95), Vector3(cos(a0) * 0.95, 9.0, sin(a0) * 0.95)],
					Vector3(cos((a0 + a1) * 0.5), 0.04, sin((a0 + a1) * 0.5)))
			b.k("rs_iron").cylinder(Vector3(0, 9.0, 0), Vector3(0, 9.15, 0), 1.35, 16)
			b.k("rs_iron").cylinder(Vector3(0, 10.6, 0), Vector3(0, 10.75, 0), 0.95, 16)
			b.flush(root)
			var lamp := MeshInstance3D.new()
			var lc := CylinderMesh.new()
			lc.top_radius = 0.75
			lc.bottom_radius = 0.75
			lc.height = 1.45
			lamp.mesh = lc
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(0.7, 0.72, 0.68)
			lm.emission_enabled = true
			lm.emission = Color(1.0, 0.9, 0.68)
			lm.emission_energy_multiplier = 4.0
			lamp.material_override = lm
			lamp.position = Vector3(0, 9.88, 0)
			root.add_child(lamp)
			var roof := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.08
			rm.bottom_radius = 1.05
			rm.height = 0.7
			roof.mesh = rm
			roof.material_override = Mats.std(Color(0.2, 0.36, 0.3), 0.5, 0.4)
			roof.position = Vector3(0, 11.1, 0)
			root.add_child(roof)
			var ol := OmniLight3D.new()
			ol.position = Vector3(0, 9.9, 0)
			ol.light_color = Color(1.0, 0.88, 0.66)
			ol.light_energy = 2.0
			ol.omni_range = 16.0
			root.add_child(ol)
			ch.shapes.append(run.colliders.circle(c2, 2.2, 1.0, "rock"))
	return root


## A rough rock column: rings of [height, radius], each a little off-centre
## and turned, joined by sloping faces.
static func _crag(b: WorldBuilder, base: Vector3, rings: Array, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var sides := 9
	var prev: Array = []
	var mk := b.k("rs_rock")
	for ri in rings.size():
		var ring: Array = rings[ri]
		var c := base + Vector3(rng.randf_range(-0.25, 0.25), float(ring[0]), rng.randf_range(-0.25, 0.25))
		var pts: Array = []
		for i in sides:
			var a := TAU * i / sides
			var rr := float(ring[1]) * rng.randf_range(0.82, 1.12)
			pts.append(c + Vector3(cos(a) * rr, rng.randf_range(-0.15, 0.15), sin(a) * rr))
		if not prev.is_empty():
			for i in sides:
				var j := (i + 1) % sides
				var p0: Vector3 = prev[i]
				var p1: Vector3 = prev[j]
				var q0: Vector3 = pts[i]
				var q1: Vector3 = pts[j]
				var mid := (p0 + p1 + q0 + q1) * 0.25
				mk.face([p0, p1, q1, q0], Vector3(mid.x - c.x, 0.3, mid.z - c.z).normalized())
		prev = pts
	# the top, a rough cap
	var top := Vector3.ZERO
	for p: Vector3 in prev:
		top += p
	top = top / prev.size() + Vector3(0, 0.25, 0)
	for i in sides:
		mk.face([prev[i], prev[(i + 1) % sides], top], Vector3.UP)


## The run's "along" direction for a set facing `yaw`.
static func _ax(yaw: float) -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))
