class_name ShelterKit
extends RefCounted
## Papa's net shed: a timber lean-to with a corrugated iron roof built over
## the drainage channel, where the paper boat drifts slowly and dries.
## Built in the frame of one reach: x = right of the channel, z = downstream.
## Holds the chapter's quiet story beat: the Kestrel's spare lifebuoy, his
## oilskin on its hook, nets, floats, and the harbour master's notice.

const H_LOW := 1.95      # eave height on the open (left) side
const H_HIGH := 2.45     # at the back wall


static func define_materials(b: WorldBuilder) -> void:
	b.define("wood", Mats.pbr("wood", 1.2, {"wetness": 0.35}))
	b.define("wood_wet", Mats.pbr("wood", 1.2, {"wetness": 0.8, "streaks": 0.8}))
	b.define("tin", Mats.pbr("corrugated", 1.0, {"wetness": 0.85, "metal_scale": 0.7, "streaks": 0.6}))
	b.define("net", Mats.textured("res://assets/gen/net.png", 0.8, true, true), false)
	b.define("rubber", Mats.std(Color(0.85, 0.62, 0.08), 0.3, 0.0, true))
	b.define("float", Mats.std(Color.WHITE, 0.35, 0.0, true))


## r: the basin reach. Shed spans s = -0.4 .. r.length + 0.4.
## Returns the lamp light so the chapter can flicker it with the thunder.
static func build(b: WorldBuilder, parent: Node3D, r: WaterCourse.Reach, rng: RandomNumberGenerator, lip: float) -> OmniLight3D:
	var o := r.point(0, 0, 0)
	o.y = r.water_y(0) + lip
	var sd := ChannelKit.side(r)
	var fw := ChannelKit.fwd(r)
	b.xf = Transform3D(Basis(sd, Vector3.UP, fw), o)
	var z0 := -0.4
	var z1 := r.length + 0.4
	var xl := -1.6         # open side (posts)
	var xr := 1.7          # back wall
	var hw := r.half_w + 0.065
	# deck either side of the channel
	var wk := b.k("wood")
	for side: Array in [[xl - 0.1, -hw], [hw, xr]]:
		var x := float(side[0])
		while x < float(side[1]) - 0.01:
			var x1 := minf(x + 0.14, side[1])
			var tone := rng.randf_range(0.8, 1.05)
			wk.box(Vector3(x + 0.004, -0.04, z0), Vector3(x1 - 0.004, 0.0, z1), Color(tone, tone * 0.97, tone * 0.93))
			x = x1
	# posts and the eave beam on the open side
	var z := z0
	while z <= z1 + 0.01:
		wk.box(Vector3(xl - 0.06, -0.3, z - 0.06), Vector3(xl + 0.06, H_LOW, z + 0.06), Color(0.8, 0.78, 0.74))
		z += (z1 - z0) / 3.0
	wk.box(Vector3(xl - 0.07, H_LOW - 0.14, z0), Vector3(xl + 0.07, H_LOW, z1), Color(0.75, 0.73, 0.7))
	# rafters
	z = z0 + 0.3
	while z < z1:
		var a := Vector3(xl - 0.3, H_LOW + 0.02, z)
		var c := Vector3(xr, H_HIGH, z)
		var k2 := b.k("wood")
		k2.face([a + Vector3(0, 0, -0.03), c + Vector3(0, 0, -0.03), c + Vector3(0, -0.1, -0.03), a + Vector3(0, -0.1, -0.03)], Vector3.FORWARD, Color(0.7, 0.68, 0.64))
		k2.face([a + Vector3(0, 0, 0.03), c + Vector3(0, 0, 0.03), c + Vector3(0, -0.1, 0.03), a + Vector3(0, -0.1, 0.03)], Vector3.BACK, Color(0.7, 0.68, 0.64))
		k2.face([a + Vector3(0, -0.1, -0.03), c + Vector3(0, -0.1, -0.03), c + Vector3(0, -0.1, 0.03), a + Vector3(0, -0.1, 0.03)], Vector3.DOWN, Color(0.7, 0.68, 0.64))
		z += 0.9
	# corrugated roof (both faces: the underside is what the boat sees)
	var rf := b.k("tin")
	var p0 := Vector3(xl - 0.45, H_LOW + 0.03, z0 - 0.25)
	var p1 := Vector3(xr + 0.15, H_HIGH + 0.03, z0 - 0.25)
	var p2 := Vector3(xr + 0.15, H_HIGH + 0.03, z1 + 0.25)
	var p3 := Vector3(xl - 0.45, H_LOW + 0.03, z1 + 0.25)
	rf.face([p0, p1, p2, p3], Vector3(-0.15, 1, 0), Color(0.85, 0.82, 0.78))
	rf.face([p0, p1, p2, p3], Vector3(0.15, -1, 0), Color(0.55, 0.52, 0.5))
	# back wall of vertical boards, with a door and a lit window
	var door := Rect2(z0 + 0.9, 0.0, 0.85, 1.95)
	var win := Rect2(z0 + 3.0, 0.95, 0.7, 0.55)
	var bw := b.k("wood_wet")
	_boards(bw, xr, z0, z1, 0.0, H_HIGH, [door, win], rng)
	# door: darker, slightly ajar, warm light behind it
	var dk := b.k("wood")
	dk.box(Vector3(xr - 0.04, 0.0, door.position.x), Vector3(xr - 0.0, door.end.y, door.end.x), Color(0.35, 0.42, 0.48))
	dk.box(Vector3(xr - 0.06, 0.9, door.end.x - 0.12), Vector3(xr - 0.04, 0.96, door.end.x - 0.06), Color(0.2, 0.2, 0.2))
	# window: frame, glass glow
	var wf := b.k("wood")
	wf.box(Vector3(xr - 0.05, win.position.y - 0.05, win.position.x - 0.05), Vector3(xr, win.position.y, win.end.x + 0.05), Color(0.9, 0.9, 0.88))
	wf.box(Vector3(xr - 0.05, win.end.y, win.position.x - 0.05), Vector3(xr, win.end.y + 0.05, win.end.x + 0.05), Color(0.9, 0.9, 0.88))
	wf.box(Vector3(xr - 0.05, win.position.y, (win.position.x + win.end.x) * 0.5 - 0.02), Vector3(xr, win.end.y, (win.position.x + win.end.x) * 0.5 + 0.02), Color(0.9, 0.9, 0.88))
	var uv := [Vector2(0.02, 0.48), Vector2(0.48, 0.48), Vector2(0.48, 0.02), Vector2(0.02, 0.02)]
	b.k("interior").face([Vector3(xr + 0.06, win.position.y, win.position.x), Vector3(xr + 0.06, win.position.y, win.end.x), Vector3(xr + 0.06, win.end.y, win.end.x), Vector3(xr + 0.06, win.end.y, win.position.x)], Vector3.LEFT, Color.WHITE, uv)
	# far end wall above the channel exit
	_end_wall(b, z1, xl, xr, hw, rng)
	# net draped along the back wall
	var nk := b.k("net")
	nk.face([Vector3(xr - 0.08, 0.6, z0 + 2.0), Vector3(xr - 0.08, 0.6, z0 + 2.9), Vector3(xr - 0.12, 1.9, z0 + 3.1), Vector3(xr - 0.12, 1.9, z0 + 1.85)], Vector3.LEFT, Color.WHITE, [Vector2(0, 2), Vector2(2.2, 2), Vector2(2.4, 0), Vector2(-0.2, 0)])
	nk.face([Vector3(xr - 0.3, 0.02, z0 + 4.2), Vector3(xr - 0.02, 0.02, z0 + 5.4), Vector3(xr - 0.05, 0.5, z0 + 5.3), Vector3(xr - 0.35, 0.3, z0 + 4.25)], Vector3(-1, 1, 0), Color.WHITE)
	# crates
	for c: Array in [[Vector3(xr - 0.65, 0.0, z0 + 4.4), 0.45, 0.32], [Vector3(xr - 0.6, 0.32, z0 + 4.45), 0.4, 0.3], [Vector3(xl + 0.25, 0.0, z0 + 1.6), 0.5, 0.35]]:
		var at: Vector3 = c[0]
		var s: float = c[1]
		var h: float = c[2]
		var tone := rng.randf_range(0.7, 0.9)
		wk.box(at, at + Vector3(s, h, s * 0.7), Color(tone, tone * 0.95, tone * 0.85))
	# floats on a line along the eave
	var fk := b.k("float")
	z = z0 + 0.6
	var i := 0
	while z < z1 - 0.4:
		var col := Color(0.95, 0.45, 0.1) if i % 2 == 0 else Color(0.92, 0.9, 0.85)
		var c3 := Vector3(xl + 0.1, H_LOW - 0.3 - 0.05 * sin(z * 2.0), z)
		fk.cylinder(c3 - Vector3(0, 0.06, 0), c3 + Vector3(0, 0.06, 0), 0.055, 10, col)
		z += 0.75
		i += 1
	b.xf = Transform3D.IDENTITY
	var world := Transform3D(Basis(sd, Vector3.UP, fw), o)
	# the Kestrel's lifebuoy on the back wall
	var buoy := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.17
	tm.outer_radius = 0.28
	tm.rings = 32
	tm.ring_segments = 12
	buoy.mesh = tm
	buoy.material_override = Mats.textured("res://assets/gen/lifebuoy.png", 0.45)
	buoy.transform = world * Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.UP, 0.4), Vector3(xr - 0.07, 1.15, z0 + 2.75))
	buoy.name = "KestrelBuoy"
	parent.add_child(buoy)
	# Papa's oilskin on its hook, by the door
	var coat := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 0.11
	cm2.bottom_radius = 0.21
	cm2.height = 0.92
	cm2.radial_segments = 20
	coat.mesh = cm2
	var om := StandardMaterial3D.new()
	om.albedo_color = Color(0.8, 0.58, 0.1)
	om.roughness = 0.38
	om.normal_enabled = true
	om.normal_texture = Mats.noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.025, 256, true, 41, 4.0)
	om.uv1_scale = Vector3(2, 3, 1)
	coat.material_override = om
	coat.transform = world * Transform3D(Basis.IDENTITY.scaled(Vector3(0.42, 1.0, 1.0)) * Basis(Vector3.FORWARD, 0.04), Vector3(xr - 0.1, 1.28, z0 + 1.95))
	coat.name = "Oilskin"
	parent.add_child(coat)
	var hood := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.1
	hs.height = 0.16
	hood.mesh = hs
	hood.material_override = om
	hood.transform = world * Transform3D(Basis.IDENTITY.scaled(Vector3(0.6, 1.0, 1.0)), Vector3(xr - 0.08, 1.78, z0 + 1.95))
	parent.add_child(hood)
	# harbour master's notice, pinned to the first post at boat height
	var notice := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.21, 0.28)
	notice.mesh = q
	notice.material_override = Mats.textured("res://assets/gen/notice.png", 0.75)
	notice.transform = world * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.FORWARD, 0.03), Vector3(hw + 0.2, 0.42, z0 - 0.07))
	notice.name = "HarbourNotice"
	parent.add_child(notice)
	b.xf = world
	b.k("wood").box(Vector3(hw + 0.12, -0.3, z0 - 0.06), Vector3(hw + 0.26, 0.75, z0 + 0.06), Color(0.78, 0.76, 0.72))
	b.xf = Transform3D.IDENTITY
	# bare bulb under an enamel shade
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.74, 0.46)
	lamp.light_energy = 1.4
	lamp.omni_range = 4.0
	lamp.omni_attenuation = 1.2
	lamp.position = world * Vector3(0.4, 1.75, (z0 + z1) * 0.5)
	parent.add_child(lamp)
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.03
	sm.height = 0.06
	bulb.mesh = sm
	var em := StandardMaterial3D.new()
	em.emission_enabled = true
	em.emission = Color(1.0, 0.8, 0.55)
	em.emission_energy_multiplier = 6.0
	bulb.material_override = em
	bulb.position = lamp.position
	parent.add_child(bulb)
	var shade := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.16
	cm.height = 0.09
	cm.cap_bottom = false
	shade.mesh = cm
	var shm := Mats.std(Color(0.2, 0.28, 0.25), 0.4, 0.3)
	shm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.material_override = shm
	shade.position = lamp.position + Vector3(0, 0.04, 0)
	parent.add_child(shade)
	var cord := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.004
	cc.bottom_radius = 0.004
	var top_y := lerpf(H_LOW, H_HIGH, (0.4 - xl) / (xr - xl))
	cc.height = top_y - lamp.position.y + o.y
	cord.mesh = cc
	cord.material_override = Mats.std(Color(0.05, 0.05, 0.05), 0.6)
	cord.position = lamp.position + Vector3(0, cc.height * 0.5 + 0.08, 0)
	parent.add_child(cord)
	# drips off the open eave
	var drips := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.02, 0.0, (z1 - z0) * 0.5)
	pm.gravity = Vector3(0, -9.8, 0)
	pm.direction = Vector3.DOWN
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.1
	drips.process_material = pm
	drips.amount = 60
	drips.lifetime = 0.7
	drips.draw_pass_1 = Props.drop_mesh(0.008)
	drips.transform = world * Transform3D(Basis.IDENTITY, Vector3(xl - 0.45, H_LOW, (z0 + z1) * 0.5))
	drips.visibility_aabb = AABB(Vector3(-0.5, -3, -4), Vector3(1, 3.2, 8))
	drips.name = "EaveDrips"
	parent.add_child(drips)
	return lamp


## Vertical boards in the plane x = xw, facing -x, with rectangular openings.
static func _boards(k: MeshKit, xw: float, z0: float, z1: float, y0: float, y1: float, holes: Array, rng: RandomNumberGenerator) -> void:
	var z := z0
	while z < z1 - 0.01:
		var zb := minf(z + 0.16, z1)
		var tone := rng.randf_range(0.72, 1.0)
		var col := Color(tone, tone * 0.98, tone * 0.95)
		var ys: Array[float] = [y0, y1]
		var cz := (z + zb) * 0.5
		for h: Rect2 in holes:
			if cz > h.position.x and cz < h.end.x:
				ys = [y0, h.position.y, h.end.y, y1]
		for i in range(0, ys.size(), 2):
			if ys[i + 1] - ys[i] > 0.01:
				var dx := rng.randf_range(-0.004, 0.004)
				k.box(Vector3(xw + dx, ys[i], z + 0.003), Vector3(xw + 0.025 + dx, ys[i + 1], zb - 0.003), col)
		z = zb


static func _end_wall(b: WorldBuilder, z1: float, xl: float, xr: float, hw: float, rng: RandomNumberGenerator) -> void:
	var k := b.k("wood_wet")
	var x := xl + 0.1
	while x < xr - 0.01:
		var x1 := minf(x + 0.16, xr)
		var cx := (x + x1) * 0.5
		var y0 := 0.0
		if absf(cx) < hw + 0.02:
			y0 = 0.22   # opening over the channel
		var top := lerpf(H_LOW, H_HIGH, (cx - xl) / (xr - xl))
		var tone := rng.randf_range(0.72, 1.0)
		k.box(Vector3(x + 0.003, y0, z1), Vector3(x1 - 0.003, top, z1 + 0.025), Color(tone, tone * 0.98, tone * 0.95))
		x = x1
