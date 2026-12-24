class_name HarbourKit
extends RefCounted
## The end of the drains: a stone retaining wall where the lane channel
## enters a concrete culvert under the harbour road, the quay wall where the
## culvert pours out as a small waterfall, the tidal canal below, and the
## harbour beyond with its unlit lighthouse.


static func define_materials(b: WorldBuilder) -> void:
	b.define("stone_wall", Mats.pbr("stone_wall", 1.6, {"wetness": 0.7, "streaks": 1.0}))
	b.define("quay", Mats.pbr("stone_wall", 2.0, {"wetness": 0.85, "streaks": 1.0, "tint": Color(0.8, 0.8, 0.78)}))
	b.define("culvert", Mats.pbr("concrete", 1.4, {"wetness": 0.5, "rough_scale": 1.25, "normal_depth": 0.6, "streaks": 0.8, "tint": Color(0.62, 0.58, 0.52)}))
	b.define("cobble", Mats.pbr("cobble", 1.5, {"wetness": 0.8, "puddles": 0.5, "puddle_scale": 0.6}))
	b.define("weed", Mats.std(Color(0.12, 0.16, 0.08), 0.6), false)
	b.define("rust", Mats.pbr("metal", 0.6, {"wetness": 0.9, "metal_scale": 0.8}))
	b.define("silhouette", Mats.std(Color(0.16, 0.17, 0.18), 0.9), false)


## Headwall (facing -dir of the pipe) around a round pipe mouth.
static func headwall(b: WorldBuilder, centre: Vector3, normal: Vector3, radius: float, x0: float, x1: float, y0: float, y1: float, key: String, collar := true) -> void:
	b.xf = Transform3D.IDENTITY
	var u := normal.cross(Vector3.UP).normalized()
	var half := radius + 0.08
	var k := b.k(key)
	# wall around the square hole
	var plane := func(a: float, c: float, ya: float, yc: float) -> void:
		if c - a < 0.005 or yc - ya < 0.005:
			return
		var p0 := centre + u * a
		var p1 := centre + u * c
		k.face([Vector3(p0.x, ya, p0.z), Vector3(p1.x, ya, p1.z), Vector3(p1.x, yc, p1.z), Vector3(p0.x, yc, p0.z)], normal)
	var cu := 0.0
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	plane.call(lo - cu, -half, y0, y1)
	plane.call(half, hi - cu, y0, y1)
	plane.call(-half, half, y0, centre.y - half)
	plane.call(-half, half, centre.y + half, y1)
	if collar:
		ChannelKit.pipe_collar(b.k("culvert"), centre, normal, radius, half, 20, Color(0.85, 0.85, 0.83))


## Thin pouring sheet from `lip` curving down to `y_end`, `w` wide.
static func waterfall(parent: Node3D, lip: Vector3, dir: Vector3, w: float, v0: float, y_end: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := dir.cross(Vector3.UP).normalized()
	var drop := lip.y - y_end
	var t_end := sqrt(2.0 * drop / 9.8)
	var n := 14
	var pts: Array[Vector3] = []
	for i in n + 1:
		var t := t_end * float(i) / n
		pts.append(lip + dir * v0 * t + Vector3.DOWN * 4.9 * t * t)
	for i in n:
		var a := pts[i]
		var c := pts[i + 1]
		var spread_a := 1.0 + float(i) / n * 0.35
		var spread_c := 1.0 + float(i + 1) / n * 0.35
		var v_a := float(i) / n
		var v_c := float(i + 1) / n
		var quad := [
			[a - side * w * 0.5 * spread_a, Vector2(0, v_a)], [a + side * w * 0.5 * spread_a, Vector2(1, v_a)],
			[c + side * w * 0.5 * spread_c, Vector2(1, v_c)], [c - side * w * 0.5 * spread_c, Vector2(0, v_c)]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(quad[k][1])
			st.set_normal(dir)
			st.add_vertex(quad[k][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/falling_water.gdshader")
	m.set_shader_parameter("noise", Mats.noise_tex(FastNoiseLite.TYPE_SIMPLEX, 0.03, 128, false, 9))
	m.set_shader_parameter("speed", 2.2)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Waterfall"
	parent.add_child(mi)
	# spray where it lands
	var spray := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(w * 0.6, 0.01, 0.06)
	pm.direction = Vector3.UP
	pm.spread = 45.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	spray.process_material = pm
	spray.amount = 160
	spray.lifetime = 0.45
	spray.draw_pass_1 = Props.drop_mesh(0.012)
	spray.position = pts[n]
	spray.visibility_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 1.2, 2))
	spray.name = "Spray"
	parent.add_child(spray)
	return mi


## The lighthouse on the far breakwater. It is dark tonight.
static func lighthouse(b: WorldBuilder, parent: Node3D, base: Vector3) -> Node3D:
	b.xf = Transform3D.IDENTITY
	var k := b.k("silhouette")
	var segs := 14
	var h := 14.0
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var r0 := 1.6
		var r1 := 1.05
		var p := [base + Vector3(cos(a0) * r0, 0, sin(a0) * r0), base + Vector3(cos(a1) * r0, 0, sin(a1) * r0),
			base + Vector3(cos(a1) * r1, h, sin(a1) * r1), base + Vector3(cos(a0) * r1, h, sin(a0) * r1)]
		var band := Color(0.95, 0.95, 0.95) if i % 2 == 0 else Color(0.9, 0.9, 0.9)
		k.face(p, Vector3(cos((a0 + a1) * 0.5), 0.1, sin((a0 + a1) * 0.5)), band)
	k.cylinder(base + Vector3(0, h, 0), base + Vector3(0, h + 0.25, 0), 1.5, 14)
	k.cylinder(base + Vector3(0, h + 0.25, 0), base + Vector3(0, h + 1.6, 0), 0.8, 14, Color(0.6, 0.6, 0.6))
	k.cylinder(base + Vector3(0, h + 1.6, 0), base + Vector3(0, h + 2.3, 0), 0.5, 10)
	# breakwater it stands on
	k.box(base + Vector3(-40, -2.5, -3), base + Vector3(4, 0.4, 3))
	var lamp_room := Node3D.new()
	lamp_room.position = base + Vector3(0, h + 0.9, 0)
	lamp_room.name = "LighthouseLamp"
	parent.add_child(lamp_room)
	return lamp_room
