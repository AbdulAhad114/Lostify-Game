class_name TownKit
extends RefCounted
## The town the culvert opens into: a walled canal with stone footbridges,
## painted dinghies on their moorings, quay steps, bollards, bunting and
## lamp posts. Built in world space along a canal reach running +x.


## A single-span stone arch footbridge over the canal at x = cx, spanning
## z from z_n (north quay face) to z_s (south quay face).
static func footbridge(b: WorldBuilder, cx: float, z_n: float, z_s: float, spring_y: float, crown_y: float, deck_y: float, width := 2.4) -> void:
	b.xf = Transform3D.IDENTITY
	var x0 := cx - width * 0.5
	var x1 := cx + width * 0.5
	var span := z_n - z_s
	var n := 14
	var arch := func(t: float) -> float:
		# segmental arch: a circle through the springings and the crown
		var half := span * 0.5
		var rise := crown_y - spring_y
		var rad := (half * half + rise * rise) / (2.0 * rise)
		var x := (t - 0.5) * span
		return spring_y + rise - rad + sqrt(maxf(rad * rad - x * x, 0.0))
	var stone := b.k("bridge")
	var ring := b.k("bridge_ring")
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var za := z_s + span * t0
		var zb := z_s + span * t1
		var ya: float = arch.call(t0)
		var yb: float = arch.call(t1)
		# soffit
		stone.face([Vector3(x0, ya, za), Vector3(x1, ya, za), Vector3(x1, yb, zb), Vector3(x0, yb, zb)], Vector3.DOWN)
		# spandrel walls up to the deck
		stone.face([Vector3(x0, ya, za), Vector3(x0, yb, zb), Vector3(x0, deck_y, zb), Vector3(x0, deck_y, za)], Vector3.LEFT)
		stone.face([Vector3(x1, ya, za), Vector3(x1, yb, zb), Vector3(x1, deck_y, zb), Vector3(x1, deck_y, za)], Vector3.RIGHT)
		# the voussoir ring stands proud of the spandrel on both faces
		for sgn: float in [-1.0, 1.0]:
			var xf := (x0 if sgn < 0 else x1) + sgn * 0.035
			var na := Vector3(0, 1, 0)
			ring.face([Vector3(xf, ya, za), Vector3(xf, yb, zb), Vector3(xf, yb + 0.32, zb), Vector3(xf, ya + 0.32, za)], Vector3(sgn, 0, 0))
			ring.face([Vector3(xf - sgn * 0.035, ya, za), Vector3(xf - sgn * 0.035, yb, zb), Vector3(xf, yb, zb), Vector3(xf, ya, za)], Vector3.DOWN)
			ring.face([Vector3(xf - sgn * 0.035, ya + 0.32, za), Vector3(xf - sgn * 0.035, yb + 0.32, zb), Vector3(xf, yb + 0.32, zb), Vector3(xf, ya + 0.32, za)], na)
	# deck, parapets with copings, a string course
	b.k("cobble").face([Vector3(x0, deck_y, z_n + 0.3), Vector3(x1, deck_y, z_n + 0.3), Vector3(x1, deck_y, z_s - 0.3), Vector3(x0, deck_y, z_s - 0.3)], Vector3.UP)
	for xe: float in [x0, x1 - 0.28]:
		stone.box(Vector3(xe, deck_y, z_s - 0.3), Vector3(xe + 0.28, deck_y + 0.95, z_n + 0.3))
		b.k("coping").box(Vector3(xe - 0.04, deck_y + 0.95, z_s - 0.34), Vector3(xe + 0.32, deck_y + 1.06, z_n + 0.34), Color(0.86, 0.85, 0.82))
	b.k("coping").box(Vector3(x0 - 0.05, deck_y - 0.12, z_s), Vector3(x0, deck_y, z_n), Color(0.8, 0.8, 0.78))
	b.k("coping").box(Vector3(x1, deck_y - 0.12, z_s), Vector3(x1 + 0.05, deck_y, z_n), Color(0.8, 0.8, 0.78))
	# piers set into the quay walls, rising from the water
	for zq: float in [z_s, z_n]:
		var out := -1.0 if zq == z_n else 1.0
		stone.box(Vector3(x0 - 0.1, spring_y - 1.2, minf(zq, zq + out * 0.12)), Vector3(x1 + 0.1, spring_y + 0.05, maxf(zq, zq + out * 0.12)))


## A small clinker-ish rowing dinghy, bow toward +z in its own frame.
static func dinghy_mesh(paint: Color, trim: Color, length := 2.8, beam := 1.15, depth := 0.48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var secs := 14
	var ring := 10
	var pts: Array = []
	for i in secs + 1:
		var t := float(i) / secs                 # 0 stern .. 1 bow
		var z := (t - 0.5) * length
		var w := beam * 0.5 * (0.72 + 0.28 * sin(t * PI * 0.9)) * (1.0 - pow(maxf(t - 0.55, 0.0) / 0.45, 1.6))
		var sheer := depth * (0.5 + 0.18 * pow(absf(t - 0.45) * 2.0, 2.0))
		var keel := -depth * 0.5 * (1.0 - pow(maxf(t - 0.7, 0.0) / 0.3, 2.0) * 0.8)
		var row: Array = []
		for j in ring + 1:
			var a := PI * float(j) / ring          # 0 port gunwale .. PI starboard gunwale
			var x := -cos(a) * w
			var y := lerpf(sheer, keel, pow(sin(a), 0.7))
			row.append(Vector3(x, y, z))
		pts.append(row)
	for i in secs:
		for j in ring:
			var a: Vector3 = pts[i][j]
			var b2: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			# planks: a band of trim colour at the top strake, a dark waterline
			var col := paint
			if j == 0 or j == ring - 1:
				col = trim
			elif j == 1 or j == ring - 2:
				col = paint.darkened(0.08)
			# outside
			for v: Vector3 in [a, c, b2, a, d, c]:
				st.set_color(col)
				st.add_vertex(v)
			# inside, varnished boards
			for v: Vector3 in [a, b2, c, a, c, d]:
				st.set_color(Color(0.55, 0.38, 0.22))
				st.add_vertex(v * Vector3(0.97, 1.0, 0.98) + Vector3(0, 0.005, 0))
	st.generate_normals()
	var mesh := st.commit()
	var k := MeshKit.new()
	# transom, thwarts, gunwale rubbing strakes
	var st_row: Array = pts[0]
	var tr: Array = []
	for v: Vector3 in st_row:
		tr.append(v)
	for i in range(1, tr.size() - 1):
		k.face([tr[0], tr[i], tr[i + 1]], Vector3(0, 0, -1), paint)
	for zt: float in [-0.35, 0.25, 0.85]:
		var i := int(clampf((zt / length + 0.5) * secs, 0, secs))
		var w: float = absf(pts[i][0].x) * 0.95
		k.box(Vector3(-w, depth * 0.22, zt * 1.0 - 0.1), Vector3(w, depth * 0.27, zt * 1.0 + 0.1), Color(0.6, 0.42, 0.25))
	var extra := k.build()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, extra.surface_get_arrays(0))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.42
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.surface_set_material(0, m)
	out.surface_set_material(1, m)
	return out


## A string of triangular flags between two points, sagging in the middle.
static func bunting(parent: Node3D, a: Vector3, c: Vector3, sag: float, rng: RandomNumberGenerator) -> void:
	var cols := [Color(0.8, 0.15, 0.12), Color(0.95, 0.8, 0.2), Color(0.15, 0.35, 0.7), Color(0.95, 0.95, 0.92), Color(0.2, 0.55, 0.3)]
	var k := MeshKit.new()
	var n := int(a.distance_to(c) / 0.45)
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(c, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		k.cylinder(prev, p, 0.006, 3, Color(0.2, 0.2, 0.2), false)
		var mid := prev.lerp(p, 0.5)
		var col: Color = cols[rng.randi_range(0, cols.size() - 1)]
		var side := (p - prev).normalized()
		k.face([prev + side * 0.04, p - side * 0.04, mid + Vector3.DOWN * 0.26], side.cross(Vector3.UP).normalized(), col)
		prev = p
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	m.backlight_enabled = true
	m.backlight = Color(0.5, 0.5, 0.5)
	mi.material_override = m
	parent.add_child(mi)


## Stone steps down the face of a quay wall, running along +x from x0.
static func quay_steps(b: WorldBuilder, x0: float, z_face: float, out: float, top_y: float, bot_y: float, width := 0.75) -> void:
	var n := int((top_y - bot_y) / 0.2)
	var run := 0.28
	for i in n:
		var y := top_y - (i + 1) * 0.2
		var xa := x0 + i * run
		var z1 := z_face + out * width
		b.k("coping").box(Vector3(xa, bot_y - 0.3, minf(z_face, z1)), Vector3(xa + run + 0.02, y + 0.2, maxf(z_face, z1)), Color(0.78, 0.77, 0.74))
	# an iron handrail on the open side
	var z_r := z_face + out * (width - 0.04)
	b.k("rust").cylinder(Vector3(x0, top_y + 0.9, z_r), Vector3(x0 + n * run, bot_y + 0.95, z_r), 0.02, 6)


static func bollard(b: WorldBuilder, p: Vector3) -> void:
	b.k("metal_paint").cylinder(p, p + Vector3(0, 0.45, 0), 0.11, 10)
	b.k("metal_paint").cylinder(p + Vector3(0, 0.45, 0), p + Vector3(0, 0.52, 0), 0.15, 10)
