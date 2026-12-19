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
	# Papa's oilskin on its hook, by the door, his sou'wester beside it
	var coat_xf := world * Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(xr - 0.004, 1.9, z0 + 1.95))
	oilskin(parent, coat_xf)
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


## A yellow fisherman's oilskin hanging by its hood loop from a hook, with a
## sou'wester on the next hook. Local frame: +z out of the wall, y up, x
## across; the origin is the hook.
static func oilskin(parent: Node3D, xf: Transform3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Oilskin"
	root.transform = xf
	parent.add_child(root)
	var om := StandardMaterial3D.new()
	# waxed cotton: a deep, saturated yellow with a soft sheen, not a mirror
	om.albedo_color = Color(0.78, 0.5, 0.02)
	om.roughness = 0.58
	om.metallic_specular = 0.3
	om.normal_enabled = true
	om.normal_texture = Mats.noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.03, 256, true, 41, 3.0)
	om.normal_scale = 0.5
	om.uv1_scale = Vector3(3, 4, 1)
	om.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lining := Mats.std(Color(0.22, 0.2, 0.17), 0.8)
	var dark := Mats.std(Color(0.08, 0.07, 0.06), 0.45)
	var brass := Mats.std(Color(0.72, 0.56, 0.26), 0.3, 0.9)

	# body: a loft of horizontal rings from collar to hem, flat against the
	# wall at the back, falling into soft vertical folds towards the hem
	var segs := 36
	var rings := 26
	var body_rows: Array = []
	for j in rings + 1:
		var t := float(j) / rings                  # 0 collar .. 1 hem
		var y := -0.13 - t * 0.98
		var shoulder := smoothstep(0.0, 0.1, t)
		var hw := lerpf(0.085, 0.235, shoulder) - 0.012 * sin(clampf((t - 0.3) / 0.3, 0.0, 1.0) * PI) + 0.06 * pow(clampf((t - 0.5) / 0.5, 0.0, 1.0), 1.5)
		var dp := lerpf(0.05, 0.12, smoothstep(0.0, 0.2, t)) - 0.015 * clampf((t - 0.25) / 0.3, 0.0, 1.0)
		var row: Array = []
		for i in segs + 1:
			var a := TAU * float(i) / segs
			var x := cos(a) * hw
			var z := sin(a) * dp
			if z < 0.0:
				z *= 0.18                              # flattened where it lies on the wall
			# folds: deeper and wider spaced towards the hem, mostly at the front
			var fold := sin(a * 9.0 + t * 1.3) * 0.5 + sin(a * 5.0 - t * 2.0) * 0.5
			var amp := 0.014 * pow(t, 1.4) * clampf(sin(a) * 1.5 + 0.3, 0.0, 1.0)
			var nrm := Vector3(cos(a), 0, sin(a) * 1.4).normalized()
			var p := Vector3(x, y, z + dp + 0.012) + nrm * fold * amp
			# shoulders drop away from the hook: the coat hangs from its loop
			p.y -= 0.05 * pow(absf(cos(a)), 2.0) * shoulder * (1.0 - t)
			row.append(p)
		body_rows.append(row)
	_loft(root, body_rows, om, true)
	# lining showing at the hem
	var hem: Array = body_rows[rings]
	var hem_in: Array = []
	for p: Vector3 in hem:
		hem_in.append(p.lerp(Vector3(0, p.y + 0.02, 0.06), 0.06))
	_loft(root, [hem, hem_in], lining, false)

	# sleeves hang down the sides, a little forward, cuffs turned
	for sx: float in [-1.0, 1.0]:
		var rows: Array = []
		var n := 14
		for j in n + 1:
			var t := float(j) / n
			var c := Vector3(sx * lerpf(0.2, 0.235, t), -0.2 - t * 0.56, lerpf(0.075, 0.115, t) + 0.02 * sin(t * PI))
			var rad := lerpf(0.055, 0.068, t) + 0.006 * sin(t * 9.0) * t
			var row: Array = []
			for i in 17:
				var a := TAU * i / 16.0
				row.append(c + Vector3(cos(a) * rad * 0.85, 0, sin(a) * rad))
			rows.append(row)
		_loft(root, rows, om, true)
		# turned cuff
		var cuff: Array = []
		var cuff2: Array = []
		var last: Array = rows[n]
		for p: Vector3 in last:
			cuff.append(p + Vector3(0, 0.05, 0) + (p - Vector3(sx * 0.235, p.y, 0.115)).normalized() * 0.006)
			cuff2.append(p + (p - Vector3(sx * 0.235, p.y, 0.115)).normalized() * 0.006)
		_loft(root, [cuff, cuff2], om, true)
		var hole: Array = []
		for p: Vector3 in last:
			hole.append(p.lerp(Vector3(sx * 0.235, p.y, 0.115), 0.85))
		_loft(root, [last, hole], lining, false)
		# flap pocket on the hip
		var px := sx * 0.12
		var py := -0.66
		var pz := _front_z(body_rows, px, py) + 0.004
		var pocket := MeshKit.new()
		pocket.face([Vector3(px - 0.075, py, pz + 0.002), Vector3(px + 0.075, py, pz + 0.002), Vector3(px + 0.078, py + 0.05, pz - 0.006), Vector3(px - 0.078, py + 0.05, pz - 0.006)], Vector3(0, 0.15, 1))
		pocket.face([Vector3(px - 0.075, py - 0.004, pz), Vector3(px + 0.075, py - 0.004, pz), Vector3(px + 0.075, py, pz + 0.004), Vector3(px - 0.075, py, pz + 0.004)], Vector3(0, -1, 0.3))
		var pmi := MeshInstance3D.new()
		pmi.mesh = pocket.build()
		pmi.material_override = om
		root.add_child(pmi)

	# placket down the front with wooden toggles on loops
	var pk := MeshKit.new()
	var tg := MeshKit.new()
	for j in 9:
		var y0 := -0.16 - j * 0.1
		var y1 := y0 - 0.1
		var z0b := _front_z(body_rows, 0.0, y0) + 0.003
		var z1b := _front_z(body_rows, 0.0, y1) + 0.003
		pk.face([Vector3(-0.022, y1, z1b), Vector3(0.022, y1, z1b), Vector3(0.022, y0, z0b), Vector3(-0.022, y0, z0b)], Vector3(0, 0, 1))
		pk.face([Vector3(0.022, y1, z1b), Vector3(0.022, y1, z1b - 0.006), Vector3(0.022, y0, z0b - 0.006), Vector3(0.022, y0, z0b)], Vector3(1, 0, 0))
		if j % 2 == 0 and j < 8:
			var ty := y0 - 0.05
			var tz := _front_z(body_rows, 0.0, ty) + 0.012
			tg.cylinder(Vector3(-0.018, ty, tz), Vector3(0.018, ty + 0.004, tz), 0.006, 6)
	var pmi2 := MeshInstance3D.new()
	pmi2.mesh = pk.build()
	pmi2.material_override = om
	root.add_child(pmi2)
	var tmi := MeshInstance3D.new()
	tmi.mesh = tg.build()
	tmi.material_override = Mats.std(Color(0.35, 0.22, 0.12), 0.6)
	root.add_child(tmi)

	# stand-up collar
	var col_rows: Array = []
	for j in 3:
		var y := -0.07 - j * 0.035
		var row: Array = []
		for i in 25:
			var a := TAU * i / 24.0
			var z := sin(a) * 0.06
			if z < 0.0:
				z *= 0.3
			row.append(Vector3(cos(a) * (0.095 - j * 0.004), y, z + 0.065))
		col_rows.append(row)
	_loft(root, col_rows, om, true)
	# the hood, bunched up over the hook loop: a soft crumpled bag
	var hood_rows: Array = []
	for j in 8:
		var t := float(j) / 7.0
		var row: Array = []
		var r := sin(t * PI) * 0.1 + 0.02
		for i in 21:
			var a := TAU * i / 20.0
			var crumple := 1.0 + 0.12 * sin(a * 4.0 + t * 7.0) * sin(t * PI)
			var z := sin(a) * r * 0.9 * crumple
			if z < 0.0:
				z *= 0.25
			row.append(Vector3(cos(a) * r * crumple, 0.02 - t * 0.1, z + 0.07))
		hood_rows.append(row)
	_loft(root, hood_rows, om, true)
	# hood drawcord ends
	var cord := MeshKit.new()
	cord.cylinder(Vector3(-0.03, -0.06, 0.155), Vector3(-0.035, -0.2, 0.16), 0.003, 4)
	cord.cylinder(Vector3(0.025, -0.06, 0.155), Vector3(0.03, -0.17, 0.158), 0.003, 4)
	var cmi := MeshInstance3D.new()
	cmi.mesh = cord.build()
	cmi.material_override = dark
	root.add_child(cmi)

	# the hooks: brass, screwed to the wall
	for hx: float in [0.0, 0.45]:
		var hk := MeshKit.new()
		hk.box(Vector3(hx - 0.02, 0.0, 0.0), Vector3(hx + 0.02, 0.07, 0.006))
		hk.cylinder(Vector3(hx, 0.035, 0.006), Vector3(hx, 0.03, 0.05), 0.005, 6)
		hk.cylinder(Vector3(hx, 0.03, 0.05), Vector3(hx, 0.06, 0.065), 0.005, 6)
		var hmi := MeshInstance3D.new()
		hmi.mesh = hk.build()
		hmi.material_override = brass
		root.add_child(hmi)

	# sou'wester: a dome crown and a wide brim, longer at the back
	var hat := Node3D.new()
	hat.position = Vector3(0.45, -0.07, 0.09)
	hat.rotation = Vector3(-1.2, 0.0, 0.15)
	root.add_child(hat)
	var crown_rows: Array = []
	for j in 7:
		var t := float(j) / 6.0
		var row: Array = []
		var r := cos(t * PI * 0.5) * 0.095 + 0.002
		for i in 25:
			var a := TAU * i / 24.0
			row.append(Vector3(cos(a) * r, sin(t * PI * 0.5) * 0.09, sin(a) * r * 1.12))
		crown_rows.append(row)
	_loft(hat, crown_rows, om, true)
	var brim_in: Array = crown_rows[0]
	var brim_out: Array = []
	for i in 25:
		var a := TAU * i / 24.0
		var back := 0.5 + 0.5 * sin(a)                 # the back brim is longer
		var w := 0.15 + 0.06 * back
		brim_out.append(Vector3(cos(a) * w, -0.02 - 0.03 * back, sin(a) * w * 1.08))
	_loft(hat, [brim_in, brim_out], om, true)
	return root


## Joins rows of points (each a closed or open ring, same length) into a
## smooth-shaded surface.
static func _loft(parent: Node3D, rows: Array, mat: Material, smooth: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if smooth:
		st.set_smooth_group(0)
	for j in rows.size() - 1:
		var r0: Array = rows[j]
		var r1: Array = rows[j + 1]
		for i in r0.size() - 1:
			var a: Vector3 = r0[i]
			var b: Vector3 = r0[i + 1]
			var c: Vector3 = r1[i + 1]
			var d: Vector3 = r1[i]
			var u0 := float(i) / (r0.size() - 1)
			var u1 := float(i + 1) / (r0.size() - 1)
			var v0 := float(j) / (rows.size() - 1)
			var v1 := float(j + 1) / (rows.size() - 1)
			for q: Array in [[a, Vector2(u0, v0)], [b, Vector2(u1, v0)], [c, Vector2(u1, v1)], [a, Vector2(u0, v0)], [c, Vector2(u1, v1)], [d, Vector2(u0, v1)]]:
				st.set_uv(q[1])
				st.add_vertex(q[0])
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## How far out of the wall the coat's front is at (x, y), from its rings.
static func _front_z(rows: Array, x: float, y: float) -> float:
	var best := 0.0
	var best_d := INF
	for row: Array in rows:
		for p: Vector3 in row:
			if p.z > 0.03:
				var d := Vector2(p.x - x, p.y - y).length()
				if d < best_d:
					best_d = d
					best = p.z
	return best
