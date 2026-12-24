class_name LockKit
extends RefCounted
## A deep canal lock in a reach: a stone chamber between two pairs of timber
## mitre gates, each leaf with its balance beam reaching back over the
## lockside, paddle gear, coping stones and bollards. The chamber holds its
## own water, which the chapter raises with the boat inside: Lock.set_level()
## and Lock.set_gates() animate it.
##
## Reach space: the chamber runs from s0 to s1 of `r`; the lower water is the
## reach's own level, the upper is `rise` above it.

class Lock:
	var r: WaterCourse.Reach
	var s0 := 0.0
	var s1 := 0.0
	var rise := 0.0
	var lower: Array[Node3D] = []     # gate leaf pivots (left, right)
	var upper: Array[Node3D] = []
	var water: MeshInstance3D
	var boil: GPUParticles3D
	var level := 0.0

	## 0 = lower water, 1 = full
	func set_level(k: float) -> void:
		level = k
		var y := r.water_y(s0) + rise * k
		water.global_position.y = y
		boil.global_position.y = y

	## 0 = shut, 1 = open, for each pair
	func set_gates(lo: float, up: float) -> void:
		for i in 2:
			var sgn := -1.0 if i == 0 else 1.0
			# shut: the leaves meet in a shallow V pointing upstream; open: folded back into the wall recess
			lower[i].rotation.y = sgn * lerpf(-0.35, -(PI * 0.5 - 0.06), lo)
			upper[i].rotation.y = sgn * lerpf(-0.35, -(PI * 0.5 - 0.06), up)


static func build(b: WorldBuilder, parent: Node3D, r: WaterCourse.Reach, s0: float, s1: float, rise: float, colliders: Colliders) -> Lock:
	var L := Lock.new()
	L.r = r
	L.s0 = s0
	L.s1 = s1
	L.rise = rise
	var hw := r.hw(s0) + 0.06
	var y0 := r.water_y(s0)
	var top := y0 + rise + 0.6
	var bed := y0 - 0.8
	var basis := Basis(Vector3(r.right.x, 0, r.right.y), Vector3.UP, -Vector3(r.dir.x, 0, r.dir.y))
	var origin := r.point(0.0, 0.0, 0.0)
	origin.y = 0.0
	b.xf = Transform3D(basis, origin)
	# reach frame: x = d (right), y = up, -z = s (downstream)
	var wall := b.k("lock_wall")
	var cope := b.k("lock_cope")
	for sgn: float in [-1.0, 1.0]:
		var x0 := sgn * hw
		var x1 := sgn * (hw + 1.4)
		# chamber side walls, full height
		wall.box(Vector3(minf(x0, x1), bed, -s1 - 0.6), Vector3(maxf(x0, x1), top - 0.12, -s0 + 0.6))
		cope.box(Vector3(minf(x0, x1) - (0.06 if sgn < 0 else 0.0), top - 0.12, -s1 - 0.6), Vector3(maxf(x0, x1) + (0.06 if sgn > 0 else 0.0), top, -s0 + 0.6))
		# the lower approach: lower quay walls down to the lower basin
		wall.box(Vector3(minf(x0, x1), bed, -s0 + 0.6), Vector3(maxf(x0, x1), y0 + 1.25, 0.5))
		cope.box(Vector3(minf(x0, x1) - (0.06 if sgn < 0 else 0.0), y0 + 1.25, -s0 + 0.6), Vector3(maxf(x0, x1) + (0.06 if sgn > 0 else 0.0), y0 + 1.37, 0.5))
		# the wing wall stepping the lower quay up to the lockside
		wall.box(Vector3(minf(x0, x1) + sgn * 0.3, y0 + 1.2, -s0 + 0.6), Vector3(maxf(x0, x1) + sgn * 0.3, top - 0.12, -s0 + 1.4))
	# the breast wall under the upper gates: the upper level stands behind it
	wall.box(Vector3(-hw, bed, -s1 - 0.25), Vector3(hw, y0 + rise - 0.35, -s1))
	cope.box(Vector3(-hw, y0 + rise - 0.35, -s1 - 0.3), Vector3(hw, y0 + rise - 0.27, -s1 + 0.04))
	# the chamber floor
	wall.box(Vector3(-hw, bed - 0.05, -s1), Vector3(hw, bed, -s0 + 0.6))
	b.xf = Transform3D.IDENTITY
	# gates: two leaves a pair, hinged at the walls
	var root := Node3D.new()
	root.name = "Lock"
	root.transform = Transform3D(basis, origin)
	parent.add_child(root)
	var timber := Mats.pbr("wood", 0.8, {"wetness": 0.7, "tint": Color(0.55, 0.45, 0.36)})
	var iron := Mats.std(Color(0.08, 0.08, 0.09), 0.6, 0.5)
	var white := Mats.std(Color(0.9, 0.88, 0.82), 0.55)
	for pair: int in 2:
		var gs := s0 if pair == 0 else s1
		var gy0 := bed if pair == 0 else y0 + rise - 0.35
		var gy1 := top + 0.25
		for i in 2:
			var sgn := -1.0 if i == 0 else 1.0
			var pivot := Node3D.new()
			pivot.position = Vector3(sgn * hw, 0, -gs)
			root.add_child(pivot)
			var leaf_w := hw * 1.06
			var k := MeshKit.new()
			# the leaf: heel post at the hinge, mitre post at the far end, planked face, cross rails
			k.box(Vector3(-sgn * leaf_w if sgn > 0 else 0.0, gy0, -0.11), Vector3(0.0 if sgn > 0 else leaf_w, gy1 - 0.2, 0.11))
			for ry: float in [gy0 + 0.5, (gy0 + gy1) * 0.5, gy1 - 0.55]:
				k.box(Vector3(-sgn * leaf_w if sgn > 0 else 0.0, ry, 0.11), Vector3(0.0 if sgn > 0 else leaf_w, ry + 0.16, 0.17))
			var mi := MeshInstance3D.new()
			mi.mesh = k.build(timber)
			pivot.add_child(mi)
			# the balance beam over the lockside, painted white at its end
			var bk := MeshKit.new()
			var beam_y := gy1 - 0.05
			# in line with the leaf, carried on past the hinge out over the lockside
			bk.box(Vector3(minf(0.0, sgn * 3.4) - 0.1, beam_y - 0.13, -0.12), Vector3(maxf(0.0, sgn * 3.4) + 0.1, beam_y + 0.13, 0.12))
			var bmi := MeshInstance3D.new()
			bmi.mesh = bk.build(timber)
			pivot.add_child(bmi)
			var tip := MeshInstance3D.new()
			var tk := MeshKit.new()
			tk.box(Vector3(minf(sgn * 2.8, sgn * 3.52), beam_y - 0.135, -0.125), Vector3(maxf(sgn * 2.8, sgn * 3.52), beam_y + 0.135, 0.125))
			tip.mesh = tk.build(white)
			pivot.add_child(tip)
			# paddle gear on the gate: a rack post and its cog box
			var pg := MeshKit.new()
			pg.box(Vector3(-sgn * leaf_w * 0.5 - 0.1, gy1 - 0.2, -0.1), Vector3(-sgn * leaf_w * 0.5 + 0.1, gy1 + 0.22, 0.1))
			pg.box(Vector3(-sgn * leaf_w * 0.5 - 0.03, gy1 + 0.22, -0.03), Vector3(-sgn * leaf_w * 0.5 + 0.03, gy1 + 0.36, 0.03))
			var pmi := MeshInstance3D.new()
			pmi.mesh = pg.build(iron)
			pivot.add_child(pmi)
			if pair == 0:
				L.lower.append(pivot)
			else:
				L.upper.append(pivot)
	# the chamber's water, raised with the boat
	var wm := Mats.water(0.3, Vector2(r.dir.x, r.dir.y) * 0.02, Color(0.07, 0.1, 0.09))
	var pm := PlaneMesh.new()
	pm.size = Vector2(hw * 2.0 + 0.1, s1 - s0 + 0.3)
	L.water = MeshInstance3D.new()
	L.water.mesh = pm
	L.water.material_override = wm
	L.water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.water.name = "LockWater"
	parent.add_child(L.water)
	var mid := r.point((s0 + s1) * 0.5, 0.0, 0.0)
	L.water.global_transform = Transform3D(Basis(Vector3.UP, atan2(r.dir.x, r.dir.y)), mid)
	# the water boiling up from the ground paddles while it fills
	L.boil = GPUParticles3D.new()
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ppm.emission_box_extents = Vector3(hw * 0.9, 0.01, 0.8)
	ppm.direction = Vector3.UP
	ppm.spread = 25.0
	ppm.initial_velocity_min = 0.3
	ppm.initial_velocity_max = 0.9
	ppm.gravity = Vector3(0, -6.0, 0)
	ppm.scale_min = 1.0
	ppm.scale_max = 3.0
	L.boil.process_material = ppm
	L.boil.amount = 220
	L.boil.lifetime = 0.6
	L.boil.draw_pass_1 = Props.drop_mesh(0.02)
	L.boil.emitting = false
	L.boil.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 3, 6))
	parent.add_child(L.boil)
	L.boil.global_position = r.point(s1 - 1.0, 0.0, 0.0)
	L.boil.rotation.y = atan2(r.dir.x, r.dir.y)
	L.set_level(0.0)
	L.set_gates(1.0, 0.0)
	return L


static func define_materials(b: WorldBuilder) -> void:
	b.define("lock_wall", Mats.pbr("stone_wall", 1.6, {"wetness": 0.35, "streaks": 0.3, "tint": Color(0.78, 0.78, 0.74)}))
	b.define("lock_cope", Mats.pbr("sandstone", 1.2, {"wetness": 0.3, "tint": Color(0.82, 0.8, 0.76)}))
