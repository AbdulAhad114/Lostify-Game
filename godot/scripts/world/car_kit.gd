class_name CarKit
extends RefCounted
## Cars: a body lofted from its side profile (low nose, raked screen, roof,
## falling back to the boot), a glasshouse on top, four wheels in dark
## arches, lamps front and back. Saloon, estate-like SUV and pick-up
## proportions; metallic paint with a clear coat.
## Car frame: -z forward (the way it drives), x to the right, y up, wheels on y = 0.

const KINDS := {
	# length, width, belt, roof, screen base/roof start/roof end/back glass base (fractions of length from the nose)
	"saloon": [4.75, 1.84, 0.95, 1.44, 0.30, 0.43, 0.70, 0.82],
	"suv": [4.85, 1.95, 1.08, 1.76, 0.26, 0.36, 0.86, 0.92],
	"pickup": [5.3, 1.9, 1.06, 1.8, 0.24, 0.33, 0.52, 0.53],
}

static var _cache := {}


static func paint(col: Color) -> StandardMaterial3D:
	var key := "paint%s" % col
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.55
	m.roughness = 0.3
	m.clearcoat_enabled = true
	m.clearcoat = 0.8
	m.clearcoat_roughness = 0.1
	m.vertex_color_use_as_albedo = true
	_cache[key] = m
	return m


static func _mat(key: String, make: Callable) -> Material:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func car(kind: String, col: Color, seed_ := 1) -> Node3D:
	var spec: Array = KINDS[kind]
	var L: float = spec[0]
	var W: float = spec[1]
	var belt: float = spec[2]
	var roof: float = spec[3]
	var root := Node3D.new()
	root.name = "Car_" + kind
	var body := _body(L, W, belt, roof, spec, kind == "pickup")
	var mi := MeshInstance3D.new()
	mi.mesh = body
	mi.set_surface_override_material(0, paint(col))
	mi.set_surface_override_material(1, _mat("glass", func() -> Material:
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.05, 0.07, 0.08)
		g.metallic = 0.2
		g.roughness = 0.04
		g.metallic_specular = 1.0
		return g))
	mi.set_surface_override_material(2, _mat("trim", func() -> Material: return Mats.std(Color(0.05, 0.05, 0.055), 0.6)))
	root.add_child(mi)
	# wheels: tyre, alloy face, in the arches
	var tyre := _mat("tyre", func() -> Material: return Mats.std(Color(0.035, 0.035, 0.04), 0.85))
	var alloy := _mat("alloy", func() -> Material: return Mats.std(Color(0.62, 0.63, 0.65), 0.3, 0.9))
	var r := 0.34 if kind == "saloon" else 0.39
	for fx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(fx * (W * 0.5 - 0.13), r, sz * (L * 0.5 - (0.85 if sz < 0 else 0.95)))
			var t := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = r
			cy.bottom_radius = r
			cy.height = 0.23
			cy.radial_segments = 18
			t.mesh = cy
			t.material_override = tyre
			t.position = c
			t.rotation.z = PI * 0.5
			root.add_child(t)
			var face := MeshInstance3D.new()
			var fc := CylinderMesh.new()
			fc.top_radius = r * 0.62
			fc.bottom_radius = r * 0.62
			fc.height = 0.02
			fc.radial_segments = 14
			face.mesh = fc
			face.material_override = alloy
			face.position = c + Vector3(fx * 0.115, 0, 0)
			face.rotation.z = PI * 0.5
			root.add_child(face)
	# lamps
	var head := _mat("head", func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.92, 0.95)
		m.emission_enabled = true
		m.emission = Color(0.9, 0.95, 1.0)
		m.emission_energy_multiplier = 0.6
		m.roughness = 0.1
		return m)
	var tail := _mat("tail", func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.5, 0.02, 0.02)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.05, 0.03)
		m.emission_energy_multiplier = 0.5
		m.roughness = 0.2
		return m)
	for fx: float in [-1.0, 1.0]:
		var hk := MeshKit.new()
		hk.box(Vector3(fx * W * 0.36 - 0.18, belt - 0.24, -L * 0.5 + 0.02), Vector3(fx * W * 0.36 + 0.18, belt - 0.12, -L * 0.5 + 0.12))
		var hm := MeshInstance3D.new()
		hm.mesh = hk.build(head)
		root.add_child(hm)
		var tk := MeshKit.new()
		tk.box(Vector3(fx * W * 0.38 - 0.16, belt - 0.16, L * 0.5 - 0.1), Vector3(fx * W * 0.38 + 0.16, belt - 0.04, L * 0.5 - 0.01))
		var tm := MeshInstance3D.new()
		tm.mesh = tk.build(tail)
		root.add_child(tm)
	var _s := seed_
	return root


## The body: rows of cross-sections from nose to tail. Surface 0 paint,
## 1 glass, 2 black trim (sills, bumpers' lower lips).
static func _body(L: float, W: float, belt: float, roof: float, spec: Array, pickup: bool) -> ArrayMesh:
	var paint_st := SurfaceTool.new()
	paint_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim_st := SurfaceTool.new()
	trim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var sill := 0.2
	var a_base: float = spec[4]
	var a_top: float = spec[5]
	var c_top: float = spec[6]
	var c_base: float = spec[7]
	var prev: Array = []
	var prev_g: Array = []
	for i in n + 1:
		var u := float(i) / n                       # 0 nose .. 1 tail
		var z := -L * 0.5 + u * L
		# plan: rounded corners
		var e := absf(u - 0.5) * 2.0
		var hw := W * 0.5 * pow(1.0 - pow(e, 8.0), 0.25)
		hw = maxf(hw, W * 0.5 * 0.82)
		# side profile: bonnet rising to the belt, boot dropping a little
		var top := belt
		if u < a_base:
			top = lerpf(belt - 0.2, belt - 0.02, smoothstep(0.0, a_base, u))
		elif u > c_base:
			top = lerpf(belt, belt - 0.1, smoothstep(c_base, 1.0, u))
		var bot := sill + 0.12 * (smoothstep(0.12, 0.0, u) + smoothstep(0.88, 1.0, u))
		# the cross-section, right side then mirrored: sill, door, shoulder, top
		var sec: Array = []
		for p: Vector2 in [Vector2(hw * 0.86, bot), Vector2(hw, bot + 0.12), Vector2(hw, top - 0.14), Vector2(hw * 0.96, top - 0.03), Vector2(hw * 0.86, top)]:
			sec.append(p)
		var ring: Array = []
		for p: Vector2 in sec:
			ring.append(Vector3(p.x, p.y, z))
		for k in range(sec.size() - 1, -1, -1):
			var p2: Vector2 = sec[k]
			ring.append(Vector3(-p2.x, p2.y, z))
		if not prev.is_empty():
			for k in ring.size() - 1:
				_quad(paint_st, prev[k], prev[k + 1], ring[k + 1], ring[k])
			# underside, dark
			_quad(trim_st, prev[ring.size() - 1], prev[0], ring[0], ring[ring.size() - 1])
		else:
			_cap(paint_st, ring, Vector3(0, 0, -1))
		prev = ring
		# the glasshouse
		if u >= a_base - 0.001 and u <= c_base + 0.001 and not (pickup and u > c_top + 0.01):
			var gt := roof
			if u < a_top:
				gt = lerpf(top, roof, smoothstep(a_base, a_top, u))
			elif u > c_top:
				gt = lerpf(roof, top, smoothstep(c_top, c_base, u))
			var gw0 := hw * 0.86
			var gw1 := hw * 0.68
			var g := [Vector3(gw0, top, z), Vector3(gw1, gt, z), Vector3(-gw1, gt, z), Vector3(-gw0, top, z)]
			if not prev_g.is_empty():
				var roof_part := u > a_top + 0.01 and u < c_top - 0.01
				_quad(glass_st, prev_g[0], prev_g[1], g[1], g[0])
				_quad(glass_st, prev_g[2], prev_g[3], g[3], g[2])
				_quad(paint_st if roof_part else glass_st, prev_g[1], prev_g[2], g[2], g[1])
			prev_g = g
	_cap(paint_st, prev, Vector3(0, 0, 1))
	# (a pick-up's bed wears a hard cover, level with its sides)
	var m := ArrayMesh.new()
	paint_st.generate_normals()
	paint_st.commit(m)
	glass_st.generate_normals()
	glass_st.commit(m)
	trim_st.generate_normals()
	trim_st.commit(m)
	return m


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# outward winding for Godot (clockwise seen from outside)
	for v: Vector3 in [a, c, b, a, d, c]:
		st.set_color(Color.WHITE)
		st.add_vertex(v)


static func _cap(st: SurfaceTool, ring: Array, out: Vector3) -> void:
	var c := Vector3.ZERO
	for v: Vector3 in ring:
		c += v
	c /= ring.size()
	for k in ring.size():
		var a: Vector3 = ring[k]
		var b: Vector3 = ring[(k + 1) % ring.size()]
		var tri := [c, a, b] if out.z > 0.0 else [c, b, a]
		for v: Vector3 in tri:
			st.set_color(Color.WHITE)
			st.add_vertex(v)


## Cars driving along lanes, looping: each lane a polyline of road points.
class Traffic extends Node3D:
	var lanes: Array = []      # {pts, len, speed, cars: [{node, dist}]}

	func add_lane(pts: Array, speed: float, cars: Array, gap: float) -> void:
		var total := 0.0
		for i in pts.size() - 1:
			total += (pts[i] as Vector3).distance_to(pts[i + 1])
		var lane := {"pts": pts, "len": total, "speed": speed, "cars": []}
		var d := randf() * gap
		for c: Node3D in cars:
			add_child(c)
			lane.cars.append({"node": c, "dist": fmod(d, total), "v": speed * randf_range(0.85, 1.1)})
			d += gap * randf_range(0.7, 1.4)
		lanes.append(lane)
		_place_all(0.0)

	func _process(dt: float) -> void:
		_place_all(dt)

	func _place_all(dt: float) -> void:
		for lane: Dictionary in lanes:
			for c: Dictionary in lane.cars:
				c.dist = fmod(c.dist + c.v * dt, lane.len)
				var p := _at(lane.pts, c.dist)
				var q := _at(lane.pts, minf(c.dist + 1.0, lane.len - 0.01))
				var n: Node3D = c.node
				n.position = p
				var dir := q - p
				if dir.length() > 0.01:
					n.rotation.y = atan2(-dir.x, -dir.z)

	func _at(pts: Array, d: float) -> Vector3:
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var l := a.distance_to(b)
			if d <= l:
				return a.lerp(b, d / maxf(l, 0.001))
			d -= l
		return pts[pts.size() - 1]
