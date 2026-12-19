class_name AnimalKit
## Lifelike small animals, built procedurally so they cost nothing to ship:
## smooth lofted bodies (one continuous skin from tail to head, no stuck-on
## spheres), proper silhouettes, and feather, fur, silk and chitin shaders.
##
## Every model faces -z with its origin at the waterline (swimmers) or under
## its feet (walkers). Node names the animation code relies on: "Head",
## "Tail", "WingL"/"WingR", "Leg0".."LegN".

static var _cache := {}


# ---------------------------------------------------------------- materials

static func feather_mat(tiles := Vector2(90, 110), mottle := 0.0, sheen := 0.35, rough := 0.6) -> ShaderMaterial:
	var key := "feather_%s_%s_%s_%s" % [tiles, mottle, sheen, rough]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/feather.gdshader")
		m.set_shader_parameter("tiles", tiles)
		m.set_shader_parameter("mottle", mottle)
		m.set_shader_parameter("sheen", sheen)
		m.set_shader_parameter("rough", rough)
		_cache[key] = m
	return _cache[key]


static func fur_mat(density := 900.0, strand := 0.006, fuzz := 0.45) -> ShaderMaterial:
	var key := "fur_%s_%s_%s" % [density, strand, fuzz]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fur.gdshader")
		m.set_shader_parameter("density", density)
		m.set_shader_parameter("strand_len", strand)
		m.set_shader_parameter("fuzz", fuzz)
		_cache[key] = m
	return _cache[key]


## Bare skin: ears, noses, feet, tails. Thin parts glow when backlit.
static func skin_mat(col: Color, rough := 0.55, backlit := true) -> StandardMaterial3D:
	var key := "skin_%s_%s_%s" % [col, rough, backlit]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.vertex_color_use_as_albedo = false
		if backlit:
			m.backlight_enabled = true
			m.backlight = Color(col.r * 0.9, col.g * 0.4, col.b * 0.35)
		m.rim_enabled = true
		m.rim = 0.3
		m.rim_tint = 0.6
		_cache[key] = m
	return _cache[key]


## Vertex-coloured skin (mottled frog, scaly tail), glossy when wet.
static func vskin_mat(rough := 0.35, clear := 0.6) -> StandardMaterial3D:
	var key := "vskin_%s_%s" % [rough, clear]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = rough
		m.clearcoat_enabled = clear > 0.0
		m.clearcoat = clear
		m.clearcoat_roughness = 0.2
		m.rim_enabled = true
		m.rim = 0.25
		_cache[key] = m
	return _cache[key]


## A beady eye: near-black, a sharp highlight from the clear coat.
static func eye_mat(col := Color(0.015, 0.012, 0.01)) -> StandardMaterial3D:
	var key := "eye_%s" % col
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.08
		m.metallic_specular = 0.9
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.02
		_cache[key] = m
	return _cache[key]


## Insect shell: hard, glossy, a little translucent at the edges.
static func chitin_mat(col: Color, rough := 0.28) -> StandardMaterial3D:
	var key := "chitin_%s_%s" % [col, rough]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.clearcoat_enabled = true
		m.clearcoat = 0.8
		m.clearcoat_roughness = 0.15
		m.backlight_enabled = true
		m.backlight = col.lightened(0.25)
		m.rim_enabled = true
		m.rim = 0.2
		_cache[key] = m
	return _cache[key]


# ---------------------------------------------------------------- the loft

## One smooth skin through `rings`: each ring is [centre, rx, ry_up, ry_down]
## (ry_down defaults to ry_up), in order from one end to the other. The
## ring's sideways axis is `side`; its up axis turns with the path, so a
## neck can rise and a head lean forward without a seam. `colour` is called
## as colour(i / (n - 1), angle, point) where angle 0 is the +side flank and
## PI/2 the top; leave it empty for white. UV is in metres (x along the path,
## y around), so feather and fur patterns stay true to size.
static func loft(rings: Array, segs: int, mat: Material, colour := Callable(), side := Vector3.RIGHT) -> MeshInstance3D:
	var n := rings.size()
	var P: Array = []
	var along: Array[float] = []
	var acc := 0.0
	for i in n:
		var c: Vector3 = rings[i][0]
		if i > 0:
			acc += c.distance_to(rings[i - 1][0])
		along.append(acc)
		var t: Vector3 = ((rings[mini(i + 1, n - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var up := side.cross(t).normalized()
		if up.length_squared() < 0.5:
			up = Vector3.UP
		var x := t.cross(up).normalized()
		var rx: float = rings[i][1]
		var ru: float = rings[i][2]
		var rd: float = rings[i][3] if (rings[i] as Array).size() > 3 else ru
		var row: Array = []
		for j in segs + 1:
			var a := TAU * j / segs
			var ca := cos(a)
			var sa := sin(a)
			row.append(c + x * ca * rx + up * sa * (ru if sa >= 0.0 else rd))
		P.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var V := func(i: int, j: int) -> Array:
		var p: Vector3 = P[i][j]
		var di: Vector3 = (P[mini(i + 1, n - 1)][j] as Vector3) - (P[maxi(i - 1, 0)][j] as Vector3)
		var dj: Vector3 = (P[i][(j + 1) % segs] as Vector3) - (P[i][(j - 1 + segs) % segs] as Vector3)
		var nrm := di.cross(dj)
		var c: Vector3 = rings[i][0]
		if nrm.length_squared() < 1e-14:
			nrm = p - c
		if nrm.length_squared() < 1e-14:
			nrm = (rings[mini(i + 1, n - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)
			if i == 0:
				nrm = -nrm
		nrm = nrm.normalized()
		var a := TAU * j / segs
		var circ: float = (float(rings[i][1]) + float(rings[i][2])) * PI
		var col := Color.WHITE
		if colour.is_valid():
			col = colour.call(float(i) / maxf(n - 1, 1), a, p)
		return [p, nrm, Vector2(along[i], circ * float(j) / segs), col, di.normalized() if di.length_squared() > 1e-12 else Vector3.FORWARD]
	var grid: Array = []
	for i in n:
		var row: Array = []
		for j in segs + 1:
			row.append(V.call(i, j % segs if j < segs else 0))
			if j == segs:
				# the seam vertex: same point, UV carried round
				var v: Array = (row[j] as Array).duplicate()
				v[2] = Vector2(along[i], (float(rings[i][1]) + float(rings[i][2])) * PI)
				row[j] = v
		grid.append(row)
	for i in n - 1:
		for j in segs:
			var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: Array = q[tri[0]]
				var b: Array = q[tri[1]]
				var c: Array = q[tri[2]]
				var gn := ((b[0] as Vector3) - (a[0] as Vector3)).cross((c[0] as Vector3) - (a[0] as Vector3))
				var avg: Vector3 = (a[1] as Vector3) + (b[1] as Vector3) + (c[1] as Vector3)
				var order := [a, c, b] if gn.dot(avg) > 0.0 else [a, b, c]
				for v: Array in order:
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.set_color(v[3])
					var tg: Vector3 = v[4]
					tg = (tg - (v[1] as Vector3) * tg.dot(v[1])).normalized()
					st.set_tangent(Plane(tg, 1.0))
					st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## A tapering limb or tail through `pts`, radius r0 -> r1.
static func tube(pts: Array, r0: float, r1: float, mat: Material, segs := 6, colour := Callable()) -> MeshInstance3D:
	var rings: Array = []
	for i in pts.size():
		var r := lerpf(r0, r1, float(i) / maxf(pts.size() - 1, 1))
		rings.append([pts[i], r, r, r])
	var side := Vector3.RIGHT
	var d: Vector3 = (pts[pts.size() - 1] as Vector3) - (pts[0] as Vector3)
	if absf(d.normalized().dot(side)) > 0.9:
		side = Vector3.FORWARD
	return loft(rings, segs, mat, colour, side)


static func ball(parent: Node3D, pos: Vector3, r: float, mat: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.position = pos
	mi.scale = scale
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add(parent: Node3D, mi: MeshInstance3D, shadow := true) -> MeshInstance3D:
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _n(p: Vector3, k := 40.0) -> float:
	# cheap value noise for colour variation
	return fract(sin(p.x * k * 12.9898 + p.y * k * 78.233 + p.z * k * 37.719) * 43758.5453)


static func fract(x: float) -> float:
	return x - floor(x)


# ---------------------------------------------------------------- ducks

## A mallard: drake (green head, white collar, chestnut breast, grey flanks,
## black curled tail) or hen (mottled brown). ~55 cm long, floats with its
## origin on the waterline.
static func mallard(drake := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Mallard"
	var rings := [
		[Vector3(0, 0.13, 0.275), 0.003, 0.003],
		[Vector3(0, 0.122, 0.25), 0.024, 0.018, 0.02],
		[Vector3(0, 0.108, 0.215), 0.05, 0.038, 0.05],
		[Vector3(0, 0.095, 0.165), 0.08, 0.058, 0.075],
		[Vector3(0, 0.088, 0.1), 0.104, 0.066, 0.085],
		[Vector3(0, 0.088, 0.02), 0.115, 0.072, 0.09],
		[Vector3(0, 0.092, -0.07), 0.112, 0.074, 0.09],
		[Vector3(0, 0.1, -0.145), 0.097, 0.07, 0.088],
		[Vector3(0, 0.118, -0.2), 0.072, 0.062, 0.075],
		[Vector3(0, 0.15, -0.228), 0.05, 0.05, 0.05],
	]
	var body_col := func(_t: float, a: float, p: Vector3) -> Color:
		var top := sin(a)
		var nz := _n(p, 60.0) * 0.06
		if not drake:
			var c := Color(0.5, 0.38, 0.24).lerp(Color(0.33, 0.25, 0.16), clampf(top, 0.0, 1.0))
			return c.lightened(nz)
		if p.z > 0.235:
			return Color(0.88, 0.88, 0.86)
		if p.z > 0.16:
			return Color(0.03, 0.03, 0.035) if top > -0.3 else Color(0.85, 0.85, 0.83)
		if p.z < -0.14 and p.y > 0.04:
			return Color(0.38, 0.19, 0.1).lightened(nz)
		if top > 0.55:
			return Color(0.47, 0.43, 0.38).lightened(nz)
		if p.y < 0.03:
			return Color(0.8, 0.8, 0.78)
		return Color(0.64, 0.64, 0.61).darkened(nz)
	var body := loft(rings, 20, feather_mat(Vector2(80, 95), 0.0 if drake else 1.0, 0.18 if drake else 0.3, 0.7), body_col)
	_add(root, body)
	# the head and neck move together
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.15, -0.228)
	root.add_child(head)
	var hr := [
		[Vector3(0, -0.02, 0.004), 0.047, 0.047],
		[Vector3(0, 0.03, -0.004), 0.034, 0.034],
		[Vector3(0, 0.065, 0.0), 0.036, 0.036],
		[Vector3(0, 0.1, -0.008), 0.041, 0.036, 0.04],
		[Vector3(0, 0.122, -0.03), 0.04, 0.032, 0.036],
		[Vector3(0, 0.118, -0.058), 0.032, 0.026, 0.03],
		[Vector3(0, 0.106, -0.07), 0.02, 0.016, 0.018],
		[Vector3(0, 0.104, -0.074), 0.003, 0.003],
	]
	var head_col := func(_t: float, a: float, p: Vector3) -> Color:
		if not drake:
			# buff face, dark crown and eye stripe
			if sin(a) > 0.55:
				return Color(0.3, 0.22, 0.14)
			if absf(p.y - 0.104) < 0.006 and absf(cos(a)) > 0.6:
				return Color(0.25, 0.18, 0.12)
			return Color(0.56, 0.44, 0.3)
		if p.y < 0.012:
			return Color(0.38, 0.19, 0.1)
		if p.y < 0.026:
			return Color(0.95, 0.95, 0.93)
		return Color(0.05, 0.22, 0.09, 0.3)
	_add(head, loft(hr, 18, feather_mat(Vector2(150, 160), 0.0 if drake else 0.6, 0.45), head_col))
	# the bill: broad and flat, a dark nail at the tip
	var br := [
		[Vector3(0, 0.104, -0.066), 0.019, 0.012, 0.009],
		[Vector3(0, 0.099, -0.09), 0.019, 0.007, 0.006],
		[Vector3(0, 0.094, -0.112), 0.018, 0.005, 0.005],
		[Vector3(0, 0.091, -0.122), 0.012, 0.004, 0.004],
		[Vector3(0, 0.09, -0.125), 0.002, 0.002],
	]
	var bill_col := func(_t: float, _a: float, p: Vector3) -> Color:
		if p.z < -0.117:
			return Color(0.12, 0.1, 0.06)
		return Color(0.78, 0.72, 0.2) if drake else Color(0.75, 0.45, 0.15).lerp(Color(0.25, 0.18, 0.1), clampf((p.y - 0.094) * 120.0, 0.0, 1.0))
	_add(head, loft(br, 12, vskin_mat(0.4, 0.3), bill_col))
	for sx: float in [-1.0, 1.0]:
		ball(head, Vector3(sx * 0.031, 0.108, -0.038), 0.0055, eye_mat(Color(0.05, 0.03, 0.02)))
	# folded wings lying along the back, speculum showing at the rear
	for sx: float in [-1.0, 1.0]:
		var wr := []
		for i in 7:
			var t := i / 6.0
			var z := lerpf(-0.13, 0.2, t)
			var w := sin(clampf(t * 1.2, 0.0, 1.0) * PI) * 0.045 + 0.004
			wr.append([Vector3(sx * lerpf(0.08, 0.05, t), 0.135 + 0.01 * sin(t * PI), z), w, 0.01, 0.008])
		var wing_col := func(t: float, a: float, _p: Vector3) -> Color:
			if not drake:
				if t > 0.55 and t < 0.75 and cos(a) * sx > 0.2:
					return Color(0.15, 0.18, 0.55, 0.4)
				return Color(0.4, 0.3, 0.2)
			if t > 0.55 and t < 0.72 and cos(a) * sx > 0.2:
				return Color(0.14, 0.17, 0.6, 0.4) if t > 0.58 and t < 0.69 else Color(0.92, 0.92, 0.9)
			return Color(0.42, 0.38, 0.33).darkened(t * 0.25)
		var wmi := loft(wr, 10, feather_mat(Vector2(55, 120), 0.0 if drake else 1.0, 0.3), wing_col, Vector3(sx, 0, 0))
		wmi.rotation = Vector3(0, 0, -sx * 0.35)
		_add(root, wmi)
	return root


## A mallard duckling: a ball of down, dark brown above, yellow below, with a
## dark stripe through the eye. ~12 cm long.
static func duckling() -> Node3D:
	var root := Node3D.new()
	var rings := [
		[Vector3(0, 0.03, 0.06), 0.004, 0.004],
		[Vector3(0, 0.035, 0.05), 0.03, 0.025, 0.028],
		[Vector3(0, 0.035, 0.02), 0.045, 0.038, 0.035],
		[Vector3(0, 0.036, -0.015), 0.044, 0.038, 0.035],
		[Vector3(0, 0.045, -0.04), 0.032, 0.03, 0.03],
		[Vector3(0, 0.06, -0.05), 0.002, 0.002],
	]
	var down := func(_t: float, a: float, p: Vector3) -> Color:
		var s := sin(a)
		var c := Color(0.86, 0.74, 0.32).lerp(Color(0.32, 0.24, 0.11), smoothstep(0.1, 0.6, s))
		# the yellow spots on the back
		if s > 0.5 and absf(p.z) < 0.03 and _n(p, 30.0) > 0.85:
			c = Color(0.85, 0.74, 0.35)
		return c
	_add(root, loft(rings, 16, fur_mat(2500.0, 0.004, 0.7), down))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.07, -0.04)
	root.add_child(head)
	var hr := [
		[Vector3(0, -0.02, 0.01), 0.02, 0.02],
		[Vector3(0, 0.0, 0.005), 0.026, 0.027, 0.024],
		[Vector3(0, 0.008, -0.012), 0.026, 0.026, 0.022],
		[Vector3(0, 0.004, -0.028), 0.016, 0.015, 0.014],
		[Vector3(0, 0.002, -0.032), 0.002, 0.002],
	]
	var face := func(_t: float, a: float, p: Vector3) -> Color:
		if sin(a) > 0.55:
			return Color(0.3, 0.22, 0.1)
		if absf(p.y - 0.006) < 0.003 and absf(cos(a)) > 0.7 and p.z < -0.004:
			return Color(0.25, 0.18, 0.08)
		return Color(0.9, 0.78, 0.36)
	_add(head, loft(hr, 14, fur_mat(3000.0, 0.003, 0.7), face))
	_add(head, tube([Vector3(0, 0.001, -0.028), Vector3(0, -0.001, -0.042)], 0.006, 0.004, skin_mat(Color(0.3, 0.24, 0.14), 0.4, false), 6))
	for sx: float in [-1.0, 1.0]:
		ball(head, Vector3(sx * 0.018, 0.007, -0.017), 0.004, eye_mat())
	return root


# ---------------------------------------------------------------- gull

## A herring gull: white body and head, silver-grey back and wings with
## black tips and white "mirrors", yellow bill with a red spot, pink legs.
## Wings hinge at the shoulders ("WingL"/"WingR"), spreading along x.
static func gull() -> Node3D:
	var root := Node3D.new()
	var rings := [
		[Vector3(0, 0.0, 0.3), 0.004, 0.003],
		[Vector3(0, 0.0, 0.26), 0.04, 0.012, 0.012],
		[Vector3(0, 0.005, 0.18), 0.055, 0.04, 0.045],
		[Vector3(0, 0.01, 0.06), 0.075, 0.07, 0.07],
		[Vector3(0, 0.02, -0.06), 0.072, 0.075, 0.07],
		[Vector3(0, 0.045, -0.15), 0.05, 0.055, 0.05],
		[Vector3(0, 0.075, -0.2), 0.04, 0.042, 0.04],
		[Vector3(0, 0.09, -0.24), 0.043, 0.045, 0.04],
		[Vector3(0, 0.09, -0.28), 0.03, 0.03, 0.028],
		[Vector3(0, 0.084, -0.298), 0.004, 0.004],
	]
	var col := func(_t: float, a: float, p: Vector3) -> Color:
		if sin(a) > 0.45 and p.z > -0.14 and p.z < 0.2:
			return Color(0.6, 0.64, 0.68)
		return Color(0.95, 0.95, 0.93).darkened(_n(p, 50.0) * 0.03)
	_add(root, loft(rings, 18, feather_mat(Vector2(70, 80), 0.0, 0.4, 0.65), col))
	var br := [
		[Vector3(0, 0.086, -0.29), 0.012, 0.012, 0.014],
		[Vector3(0, 0.084, -0.33), 0.008, 0.008, 0.011],
		[Vector3(0, 0.08, -0.355), 0.005, 0.006, 0.01],
		[Vector3(0, 0.074, -0.37), 0.002, 0.002],
	]
	var bill := func(_t: float, _a: float, p: Vector3) -> Color:
		if p.z < -0.345 and p.y < 0.078:
			return Color(0.8, 0.12, 0.08)
		return Color(0.95, 0.78, 0.2)
	_add(root, loft(br, 10, vskin_mat(0.35, 0.4), bill))
	for sx: float in [-1.0, 1.0]:
		var e := ball(root, Vector3(sx * 0.03, 0.1, -0.26), 0.006, eye_mat(Color(0.75, 0.7, 0.45)))
		ball(e, Vector3(sx * 0.002, 0, -0.001), 0.003, eye_mat())
		# legs and webbed feet, tucked or standing
		var leg := tube([Vector3(sx * 0.03, -0.04, 0.03), Vector3(sx * 0.032, -0.11, 0.035), Vector3(sx * 0.032, -0.14, 0.02)], 0.006, 0.004, skin_mat(Color(0.85, 0.6, 0.55), 0.5, false))
		leg.name = "Leg%d" % (0 if sx < 0 else 1)
		root.add_child(leg)
		var w := _gull_wing(sx)
		w.position = Vector3(sx * 0.05, 0.05, -0.06)
		root.add_child(w)
	return root


static func _gull_wing(sx: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "WingR" if sx > 0 else "WingL"
	var span := 0.66
	# planform: chord from leading (-) to trailing (+) edge along the span,
	# primaries fanned out past the wrist with gaps between them
	var nu := 18
	var nv := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(u: float, v: float, top: bool) -> Array:
		var lead := -0.05 - 0.04 * smoothstep(0.0, 0.45, u) + 0.06 * smoothstep(0.55, 1.0, u)
		var chord := lerpf(0.21, 0.07, smoothstep(0.35, 1.0, u)) * (1.0 - 0.85 * smoothstep(0.92, 1.0, u))
		var trail := lead + chord
		# separated primaries: a sawtooth on the trailing edge beyond the wrist
		if u > 0.55:
			var k := fract(u * 22.0)
			trail -= 0.025 * smoothstep(0.55, 0.75, u) * (1.0 - absf(k - 0.5) * 2.0)
		var z := lerpf(lead, trail, v)
		var x := u * span
		var thick := 0.012 * (1.0 - u) * sin(v * PI)
		var y := 0.018 * sin(v * PI) * (1.0 - u * 0.6) + (thick if top else -thick * 0.3)
		var c := Color(0.62, 0.66, 0.7)
		if v > 0.86 and u < 0.62:
			c = Color(0.95, 0.95, 0.93)
		if u > 0.72:
			c = Color(0.06, 0.06, 0.07)
			if u > 0.88 and u < 0.95 and v > 0.3 and v < 0.75:
				c = Color(0.95, 0.95, 0.93)
		if not top:
			c = c.lightened(0.25) if u < 0.72 else c
		return [Vector3(x * sx, y, z), Vector2(x, z), c]
	for top: bool in [true, false]:
		for i in nu:
			for j in nv:
				var q := [pt.call(float(i) / nu, float(j) / nv, top), pt.call(float(i + 1) / nu, float(j) / nv, top), pt.call(float(i + 1) / nu, float(j + 1) / nv, top), pt.call(float(i) / nu, float(j + 1) / nv, top)]
				var n := ((q[1][0] as Vector3) - (q[0][0] as Vector3)).cross((q[3][0] as Vector3) - (q[0][0] as Vector3)).normalized()
				var want := Vector3.UP if top else Vector3.DOWN
				if n.dot(want) < 0.0:
					n = -n
				for tri: Array in [[0, 1, 2], [0, 2, 3]]:
					var a: Array = q[tri[0]]
					var b: Array = q[tri[1]]
					var c: Array = q[tri[2]]
					var gn := ((b[0] as Vector3) - (a[0] as Vector3)).cross((c[0] as Vector3) - (a[0] as Vector3))
					var order := [a, c, b] if gn.dot(want) > 0.0 else [a, b, c]
					for v: Array in order:
						st.set_normal(n)
						st.set_uv(v[1])
						st.set_color(v[2])
						st.set_tangent(Plane(Vector3(sx, 0, 0), 1.0))
						st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = feather_mat(Vector2(40, 60), 0.0, 0.3, 0.6)
	pivot.add_child(mi)
	return pivot


# ---------------------------------------------------------------- rodents

## A rat ("rat", ~20 cm body + tail) or a house mouse ("mouse", ~8 cm).
## Sits with its origin under its middle; "Head" and "Tail" are separate so
## they can move. Fur greyer on the back, pale on the belly.
static func rodent(kind := "rat", seed_value := 1) -> Node3D:
	var k := 2.5 if kind == "rat" else 1.0
	var root := Node3D.new()
	var back := Color(0.27, 0.23, 0.19) if kind == "rat" else Color(0.42, 0.37, 0.31)
	var belly := Color(0.55, 0.5, 0.44) if kind == "rat" else Color(0.66, 0.6, 0.52)
	var furc := func(_t: float, a: float, p: Vector3) -> Color:
		var s := sin(a)
		var c := belly.lerp(back, smoothstep(-0.55, 0.2, s))
		return c.darkened(_n(p + Vector3(seed_value, 0, 0), 300.0 / k) * 0.12)
	var fm := fur_mat(1400.0 / k, 0.004 * k, 0.5)
	var rings := [
		[Vector3(0, 0.012, 0.034) * k, 0.004 * k, 0.004 * k],
		[Vector3(0, 0.014, 0.03) * k, 0.012 * k, 0.012 * k, 0.01 * k],
		[Vector3(0, 0.016, 0.02) * k, 0.018 * k, 0.016 * k, 0.014 * k],
		[Vector3(0, 0.017, 0.005) * k, 0.018 * k, 0.017 * k, 0.015 * k],
		[Vector3(0, 0.016, -0.01) * k, 0.016 * k, 0.015 * k, 0.014 * k],
		[Vector3(0, 0.017, -0.022) * k, 0.012 * k, 0.012 * k, 0.012 * k],
	]
	_add(root, loft(rings, 16, fm, furc))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.02, -0.028) * k
	root.add_child(head)
	var hr := [
		[Vector3(0, -0.004, 0.012) * k, 0.012 * k, 0.012 * k],
		[Vector3(0, -0.001, 0.0) * k, 0.012 * k, 0.012 * k, 0.011 * k],
		[Vector3(0, -0.001, -0.01) * k, 0.01 * k, 0.009 * k, 0.009 * k],
		[Vector3(0, -0.003, -0.02) * k, 0.0062 * k, 0.0055 * k, 0.006 * k],
		[Vector3(0, -0.005, -0.028) * k, 0.0032 * k, 0.003 * k],
		[Vector3(0, -0.005, -0.031) * k, 0.0005 * k, 0.0005 * k],
	]
	_add(head, loft(hr, 14, fm, furc))
	var pink := skin_mat(Color(0.82, 0.58, 0.55))
	ball(head, Vector3(0, -0.005, -0.031) * k, 0.0024 * k, skin_mat(Color(0.7, 0.42, 0.42), 0.3, false))
	var ear_r := (0.0042 if kind == "rat" else 0.0068) * k
	for sx: float in [-1.0, 1.0]:
		ball(head, Vector3(sx * 0.0072, 0.0025, -0.011) * k, 0.0026 * k, eye_mat())
		# ears: thin cupped discs that glow pink against the light
		var ear := ball(head, Vector3(sx * 0.0082, 0.0085, -0.001) * k, ear_r, pink, Vector3(1.0, 1.0, 0.28))
		ear.rotation = Vector3(0.35, sx * 0.55, sx * 0.2)
		# whiskers
		for w in 3:
			var a := (w - 1) * 0.25
			_add(head, tube([Vector3(sx * 0.003, -0.004, -0.026) * k, Vector3(sx * (0.018 + w * 0.002), -0.004 + a * 0.01, -0.02 - a * 0.01) * k], 0.00018 * k, 0.00008 * k, skin_mat(Color(0.12, 0.1, 0.09), 0.5, false), 3), false)
	# feet: pink paws under the body
	for f: Array in [[-1.0, -0.016], [1.0, -0.016], [-1.0, 0.022], [1.0, 0.022]]:
		var paw := ball(root, Vector3(f[0] * 0.011, 0.002, f[1]) * k, 0.0035 * k, pink, Vector3(1.0, 0.45, 1.6))
		paw.name = "Leg%d" % (0 if f[1] < 0 else 2) + ("" if f[0] < 0 else "b")
	# the tail: long, tapering, scaly
	var tail := Node3D.new()
	tail.name = "Tail"
	tail.position = Vector3(0, 0.008, 0.032) * k
	root.add_child(tail)
	var tp: Array = []
	var tl := (0.075 if kind == "rat" else 0.07) * k
	for i in 10:
		var t := i / 9.0
		tp.append(Vector3(sin(t * 2.4) * 0.016 * k, 0.004 * k * (1.0 - t) - 0.006 * k * t, t * tl))
	var scales := func(t: float, a: float, p: Vector3) -> Color:
		var ring := absf(sin(p.z / k * 900.0))
		return Color(0.62, 0.5, 0.48).darkened(0.12 * ring + t * 0.1 + 0.08 * sin(a * 6.0))
	_add(tail, tube(tp, 0.0026 * k, 0.0006 * k, vskin_mat(0.6, 0.0), 6, scales))
	return root


# ---------------------------------------------------------------- insects

## A garden moth: furry body, broad patterned wings that let the light through.
static func moth() -> Node3D:
	var root := Node3D.new()
	var rings := [
		[Vector3(0, 0, 0.011), 0.0008, 0.0008],
		[Vector3(0, 0, 0.006), 0.0026, 0.0026],
		[Vector3(0, 0, -0.002), 0.003, 0.003],
		[Vector3(0, 0.0003, -0.007), 0.0026, 0.0026],
		[Vector3(0, 0.0002, -0.009), 0.001, 0.001],
	]
	var bc := func(_t: float, _a: float, p: Vector3) -> Color:
		return Color(0.5, 0.42, 0.32).darkened(absf(sin(p.z * 1400.0)) * 0.25)
	_add(root, loft(rings, 8, fur_mat(9000.0, 0.0008, 0.8), bc), false)
	var wm := StandardMaterial3D.new()
	wm.albedo_texture = _moth_wing_tex()
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	wm.alpha_scissor_threshold = 0.4
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wm.roughness = 0.85
	wm.backlight_enabled = true
	wm.backlight = Color(0.5, 0.42, 0.3)
	wm.rim_enabled = true
	wm.rim = 0.5
	for sx: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "WingR" if sx > 0 else "WingL"
		pivot.position = Vector3(sx * 0.0015, 0.0012, -0.003)
		root.add_child(pivot)
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.018, 0.016)
		q.mesh = pm
		q.position = Vector3(sx * 0.009, 0, 0.004)
		q.scale = Vector3(sx, 1, 1)
		q.material_override = wm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(q)
		# feathery antennae
		_add(root, tube([Vector3(sx * 0.0006, 0.001, -0.009), Vector3(sx * 0.003, 0.004, -0.016)], 0.0003, 0.0002, skin_mat(Color(0.4, 0.33, 0.25), 0.8, false), 3), false)
	return root


static func _moth_wing_tex() -> ImageTexture:
	if _cache.has("moth_tex"):
		return _cache["moth_tex"]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fore := PackedVector2Array([Vector2(0.02, 0.1), Vector2(0.4, 0.05), Vector2(0.8, 0.12), Vector2(0.97, 0.2), Vector2(0.94, 0.3), Vector2(0.7, 0.42), Vector2(0.4, 0.52), Vector2(0.02, 0.5)])
	for y in n:
		for x in n:
			var u := float(x) / n
			var v := float(y) / n
			# forewing (front, long, pointed) and hindwing (rear, rounder)
			var in_fore := Geometry2D.is_point_in_polygon(Vector2(u, v), fore)
			var in_hind := Vector2((u - 0.28) / 0.3, (v - 0.62) / 0.26).length() < 1.0 and u > 0.02
			if not (in_fore or in_hind):
				continue
			var c := Color(0.62, 0.53, 0.4)
			# cross lines and a kidney spot
			var lines := absf(sin(u * 14.0 + v * 3.0))
			c = c.darkened(0.25 * (1.0 - smoothstep(0.0, 0.25, lines)))
			if Vector2(u - 0.5, v - 0.28).length() < 0.06:
				c = c.darkened(0.35)
			if in_hind and not in_fore:
				c = Color(0.66, 0.6, 0.5)
			c = c.darkened(fract(sin(x * 12.9 + y * 78.2) * 43758.5) * 0.08)
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_cache["moth_tex"] = t
	return t


## A cockroach: flat glossy body, shield over the head, six jointed legs,
## long antennae. ~3 cm.
static func roach() -> Node3D:
	var root := Node3D.new()
	var rings := [
		[Vector3(0, 0.003, 0.02), 0.002, 0.001],
		[Vector3(0, 0.0035, 0.015), 0.0075, 0.0025, 0.0015],
		[Vector3(0, 0.004, 0.0), 0.0085, 0.0033, 0.0018],
		[Vector3(0, 0.004, -0.008), 0.0085, 0.003, 0.0018],
		[Vector3(0, 0.0038, -0.013), 0.0068, 0.0026, 0.0016],
		[Vector3(0, 0.0034, -0.016), 0.002, 0.001],
	]
	var shell := func(_t: float, _a: float, p: Vector3) -> Color:
		# wing cases: a seam down the middle, paler shield at the front
		var c := Color(0.42, 0.2, 0.08)
		if p.z < -0.008:
			c = Color(0.6, 0.4, 0.2)
		if absf(p.x) < 0.0004:
			c = c.darkened(0.4)
		return c
	_add(root, loft(rings, 12, vskin_mat(0.55, 0.12), shell), false)
	var leg := chitin_mat(Color(0.3, 0.16, 0.08), 0.4)
	var i := 0
	for z: float in [-0.009, -0.002, 0.006]:
		for sx: float in [-1.0, 1.0]:
			var knee := Vector3(sx * 0.011, 0.006, z + z * 0.3)
			var foot := Vector3(sx * 0.017, 0.0, z + (z + 0.004) * 0.9)
			var lg := Node3D.new()
			lg.name = "Leg%d" % i
			root.add_child(lg)
			_add(lg, tube([Vector3(sx * 0.003, 0.003, z), knee, foot], 0.0006, 0.0003, leg, 4), false)
			i += 1
		pass
	for sx: float in [-1.0, 1.0]:
		var pts: Array = []
		for j in 6:
			var t := j / 5.0
			pts.append(Vector3(sx * (0.0015 + t * 0.012), 0.004 + t * 0.006 - t * t * 0.004, -0.016 - t * 0.028))
		_add(root, tube(pts, 0.0003, 0.00012, leg, 3), false)
	return root


## A house spider: hairy round abdomen, eight long kneed legs. ~1 cm body.
static func spider() -> Node3D:
	var root := Node3D.new()
	var fm := fur_mat(12000.0, 0.0008, 0.5)
	var abd := func(_t: float, a: float, p: Vector3) -> Color:
		# chevrons down the back
		var c := Color(0.2, 0.15, 0.1)
		if sin(a) > 0.6 and absf(sin((p.z - absf(p.x) * 1.5) * 900.0)) > 0.7:
			c = Color(0.38, 0.3, 0.2)
		return c
	_add(root, loft([
		[Vector3(0, 0.004, 0.012), 0.0005, 0.0005],
		[Vector3(0, 0.0045, 0.009), 0.0035, 0.0035],
		[Vector3(0, 0.0045, 0.004), 0.0045, 0.0042],
		[Vector3(0, 0.0042, 0.0), 0.0035, 0.0035],
		[Vector3(0, 0.004, -0.001), 0.0008, 0.0008],
	], 12, fm, abd), false)
	_add(root, loft([
		[Vector3(0, 0.0035, -0.0005), 0.0006, 0.0006],
		[Vector3(0, 0.0036, -0.002), 0.0028, 0.002],
		[Vector3(0, 0.0036, -0.0055), 0.0026, 0.0019],
		[Vector3(0, 0.0034, -0.0075), 0.0006, 0.0006],
	], 10, fm, func(_t: float, _a: float, _p: Vector3) -> Color: return Color(0.28, 0.2, 0.13)), false)
	var leg := fur_mat(20000.0, 0.0005, 0.4)
	var i := 0
	for a: float in [-1.0, -0.35, 0.35, 1.0]:
		for sx: float in [-1.0, 1.0]:
			var dir := Vector3(sx * cos(a * 0.9), 0, sin(a * 0.9) - 0.15)
			var hip := Vector3(sx * 0.0018, 0.0034, -0.004 + a * 0.0015)
			var knee := hip + dir * 0.008 + Vector3(0, 0.007, 0)
			var foot := hip + dir * 0.02 + Vector3(0, -0.0035, 0)
			var lg := Node3D.new()
			lg.name = "Leg%d" % i
			root.add_child(lg)
			_add(lg, tube([hip, knee, knee + dir * 0.006 + Vector3(0, -0.002, 0), foot], 0.0005, 0.00025, leg, 4, func(_t: float, _b: float, _p: Vector3) -> Color: return Color(0.25, 0.18, 0.12)), false)
			i += 1
	for sx: float in [-1.0, 1.0]:
		ball(root, Vector3(sx * 0.0007, 0.0045, -0.0072), 0.00045, eye_mat())
	return root


## A common frog: wet, mottled olive-brown, dark mask behind the eye, folded
## hind legs, bulging eyes. ~7 cm. Origin under its belly.
static func frog() -> Node3D:
	var root := Node3D.new()
	var skin := func(_t: float, a: float, p: Vector3) -> Color:
		var s := sin(a)
		var c := Color(0.82, 0.74, 0.55).lerp(Color(0.4, 0.38, 0.2), smoothstep(-0.4, 0.3, s))
		if s > -0.2 and _n(p, 220.0) > 0.78:
			c = c.darkened(0.55)
		# the dark mask
		if p.z < -0.012 and p.z > -0.024 and absf(cos(a)) > 0.75 and s > -0.2:
			c = Color(0.22, 0.17, 0.1)
		return c
	_add(root, loft([
		[Vector3(0, 0.012, 0.03), 0.003, 0.003],
		[Vector3(0, 0.014, 0.025), 0.013, 0.01, 0.008],
		[Vector3(0, 0.016, 0.01), 0.018, 0.013, 0.01],
		[Vector3(0, 0.016, -0.006), 0.017, 0.011, 0.01],
		[Vector3(0, 0.015, -0.02), 0.014, 0.008, 0.008],
		[Vector3(0, 0.012, -0.03), 0.008, 0.005, 0.005],
		[Vector3(0, 0.011, -0.034), 0.001, 0.001],
	], 16, vskin_mat(0.25, 0.9), skin))
	for sx: float in [-1.0, 1.0]:
		ball(root, Vector3(sx * 0.008, 0.024, -0.018), 0.0042, skin_mat(Color(0.45, 0.4, 0.22), 0.3, false))
		ball(root, Vector3(sx * 0.0095, 0.0255, -0.019), 0.0028, eye_mat(Color(0.03, 0.025, 0.01)))
		# folded hind legs and the front legs
		var hl := Node3D.new()
		hl.name = "Leg%d" % (0 if sx < 0 else 1)
		root.add_child(hl)
		_add(hl, tube([Vector3(sx * 0.012, 0.012, 0.018), Vector3(sx * 0.025, 0.006, 0.008), Vector3(sx * 0.018, 0.003, 0.03), Vector3(sx * 0.026, 0.001, 0.04)], 0.006, 0.0022, vskin_mat(0.25, 0.9), 8, skin))
		_add(root, tube([Vector3(sx * 0.01, 0.01, -0.012), Vector3(sx * 0.016, 0.003, -0.018), Vector3(sx * 0.017, 0.0, -0.024)], 0.0026, 0.0015, vskin_mat(0.25, 0.9), 6, skin))
	return root


## A pipistrelle body for the bats (the wings stay in Critters).
static func bat_body(parent: Node3D) -> void:
	var fur := func(_t: float, a: float, _p: Vector3) -> Color:
		return Color(0.2, 0.14, 0.11).lerp(Color(0.32, 0.24, 0.18), smoothstep(0.0, -0.8, sin(a)))
	_add(parent, loft([
		[Vector3(0, 0, 0.024), 0.002, 0.002],
		[Vector3(0, 0, 0.016), 0.008, 0.007],
		[Vector3(0, 0.001, 0.0), 0.01, 0.009],
		[Vector3(0, 0.002, -0.016), 0.0085, 0.008],
		[Vector3(0, 0.003, -0.026), 0.0075, 0.007],
		[Vector3(0, 0.002, -0.034), 0.0035, 0.003],
		[Vector3(0, 0.0015, -0.037), 0.0006, 0.0006],
	], 12, fur_mat(6000.0, 0.0015, 0.5), fur), false)


# ---------------------------------------------------------------- silk

## An orb web texture: radial spokes, the sticky spiral sagging between them,
## and beads of dew (blue channel) strung along the threads.
static func web_tex(seed_value := 1) -> ImageTexture:
	var key := "web_%d" % seed_value
	if _cache.has(key):
		return _cache[key]
	var n := 384
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var c := Vector2(n * 0.5 + rng.randf_range(-12, 12), n * 0.46)
	var plot := func(p: Vector2, a: float, dew := false) -> void:
		for oy in 2:
			for ox in 2:
				var x := int(p.x) + ox
				var y := int(p.y) + oy
				if x >= 0 and y >= 0 and x < n and y < n:
					var w := (1.0 - absf(p.x - x)) * (1.0 - absf(p.y - y))
					var old := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(1, 1, maxf(old.b, 1.0 if dew else 0.0), maxf(old.a, a * clampf(w * 1.6, 0.0, 1.0))))
	var spokes := rng.randi_range(18, 24)
	var ends: Array[float] = []
	for i in spokes:
		var a := TAU * i / spokes + rng.randf_range(-0.06, 0.06)
		var l := n * rng.randf_range(0.38, 0.49)
		ends.append(l)
		for t in int(l):
			plot.call(c + Vector2(cos(a), sin(a)) * t, 0.9)
	var r := 9.0
	var ang := 0.0
	while r < n * 0.4:
		var sp := int(fposmod(ang / TAU * spokes, spokes))
		if r < ends[sp] - 4.0:
			var p := c + Vector2(cos(ang), sin(ang)) * r * (1.0 - 0.05 * absf(sin(ang * spokes * 0.5)))
			var dew := rng.randf() < 0.018
			plot.call(p, 0.75, dew)
		ang += 0.55 / r
		r += 0.55 / r * 7.0
	# a few broken strands
	for i in 4:
		var a := rng.randf() * TAU
		var p0 := c + Vector2(cos(a), sin(a)) * rng.randf_range(40, 140)
		var p1 := p0 + Vector2(rng.randf_range(-40, 40), rng.randf_range(10, 60))
		for t in 60:
			plot.call(p0.lerp(p1, t / 60.0) + Vector2(0, sin(t / 60.0 * PI) * 8.0), 0.5)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func web_mat(seed_value := 1) -> ShaderMaterial:
	var key := "webm_%d" % seed_value
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/web.gdshader")
		m.set_shader_parameter("web", web_tex(seed_value))
		_cache[key] = m
	return _cache[key]
