class_name BoatKit
extends RefCounted
## Real boats for the canal and the harbour, built from code: smooth lofted
## hulls with painted, weathered vertex colour, cabins, wheelhouses, fittings
## and the people who work them. Every boat's bow points along -z, its
## waterline is y = 0, so a boat is placed by its waterline point and heading.

static var _cache := {}


static func paint_mat(rough := 0.5, spec := 0.5) -> StandardMaterial3D:
	var key := "paint_%s_%s" % [rough, spec]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = rough
		m.metallic_specular = spec
		# weathered paint: scratches, dents and grime from a scanned painted
		# steel plate (Poly Haven, CC0), projected so any shape picks it up
		var d := "res://assets/pbr/hullpaint/"
		if ResourceLoader.exists(d + "grime.jpg"):
			m.albedo_texture = load(d + "grime.jpg")
			m.normal_enabled = true
			m.normal_texture = load(d + "nor.jpg")
			m.normal_scale = 0.8
			m.roughness_texture = load(d + "rough.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
			m.roughness = minf(rough * 1.5, 1.0)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = false
			m.uv1_scale = Vector3(0.6, 0.6, 0.6)
		_cache[key] = m
	return _cache[key]


static func glass_mat() -> StandardMaterial3D:
	if not _cache.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.05, 0.07, 0.08)
		m.roughness = 0.05
		m.metallic = 0.3
		m.metallic_specular = 1.0
		_cache["glass"] = m
	return _cache["glass"]


static func _n(p: Vector3, f: float) -> float:
	return sin(p.x * f * 1.3 + sin(p.z * f * 0.7)) * cos(p.z * f * 1.1 + p.y * f * 2.0) * 0.5 + 0.5


## A smooth hull. shape(t) -> Vector4(half_beam, sheer_y, keel_y, boxiness),
## t = 0 at the stern, 1 at the bow; boxiness 0 is a round bilge, 1 a hard box.
## colour(t, u, p) paints it (u = 0 port gunwale .. 1 starboard gunwale).
static func hull(length: float, shape: Callable, colour: Callable, segs := 28, ring := 16, inside := Color(0.3, 0.27, 0.23), deck := -1.0) -> ArrayMesh:
	var P: Array = []
	for i in segs + 1:
		var t := float(i) / segs
		var z := (0.5 - t) * length
		var s: Vector4 = shape.call(t)
		var row: Array = []
		for j in ring + 1:
			var a := PI * float(j) / ring
			var c := cos(a)
			var sn := sin(a)
			var k := lerpf(1.0, 0.18, s.w)
			var x := -signf(c) * pow(absf(c), k) * s.x
			if i == segs:
				x = 0.0            # the two sides meet at the stem: no slit down the bow
			var y := lerpf(s.y, s.z, pow(sn, lerpf(1.0, 6.0, s.w)))
			row.append(Vector3(x, y, z))
		P.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N: Array = []
	for i in segs + 1:
		var nr: Array = []
		for j in ring + 1:
			var p: Vector3 = P[i][j]
			var du: Vector3 = (P[mini(i + 1, segs)][j] as Vector3) - (P[maxi(i - 1, 0)][j] as Vector3)
			var dv: Vector3 = (P[i][mini(j + 1, ring)] as Vector3) - (P[i][maxi(j - 1, 0)] as Vector3)
			var n := du.cross(dv)
			var out := Vector3(p.x, p.y - 0.2 * absf(p.y), 0.0)
			if n.dot(out) < 0.0:
				n = -n
			nr.append(n.normalized() if n.length_squared() > 1e-12 else Vector3.UP)
		N.append(nr)
	for i in segs:
		for j in ring:
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var pts: Array = []
			var nrm: Array = []
			var cols: Array = []
			for ij: Array in q:
				var p: Vector3 = P[ij[0]][ij[1]]
				pts.append(p)
				nrm.append(N[ij[0]][ij[1]])
				cols.append(colour.call(float(ij[0]) / segs, float(ij[1]) / ring, p))
			_quad(st, pts, nrm, cols, (nrm[0] as Vector3))
			# the inside: plain boards or the dark hold
			var inn: Array = []
			var inr: Array = []
			var inc: Array = []
			for k in 4:
				var p: Vector3 = pts[k]
				inn.append(Vector3(p.x * 0.96, p.y + 0.01, p.z * 0.99))
				inr.append(-(nrm[k] as Vector3))
				inc.append(inside.darkened(0.15 * _n(p, 9.0)))
			_quad(st, inn, inr, inc, -(nrm[0] as Vector3))
	# transom
	var tr: Array = P[0]
	for j in range(1, ring - 1):
		var a: Vector3 = tr[0]
		var b: Vector3 = tr[j]
		var c: Vector3 = tr[j + 1]
		var col: Color = colour.call(0.0, 0.5, (a + b + c) / 3.0)
		_tri(st, [a, b, c], Vector3.BACK, col)
	# a deck between the gunwales (decked boats)
	if deck >= 0.0:
		for i in segs:
			var t := float(i) / segs
			if t > deck:
				continue
			var a: Vector3 = P[i][0]
			var b: Vector3 = P[i][ring]
			var c: Vector3 = P[i + 1][ring]
			var d: Vector3 = P[i + 1][0]
			var dc := Color(0.42, 0.4, 0.36)
			for v: Array in [[a, b, c], [a, c, d]]:
				var vv: Array = []
				for p: Vector3 in v:
					vv.append(p + Vector3(0, -0.015, 0))
				_tri(st, vv, Vector3.UP, dc.darkened(0.15 * _n(a, 6.0)))
	var mesh := st.commit()
	mesh.surface_set_material(0, paint_mat(0.45, 0.5))
	return mesh


static func _quad(st: SurfaceTool, p: Array, n: Array, c: Array, out: Vector3) -> void:
	var fn: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	if fn.length_squared() < 1e-14:
		fn = ((p[2] as Vector3) - (p[0] as Vector3)).cross((p[3] as Vector3) - (p[0] as Vector3))
	var order := [0, 2, 1, 0, 3, 2] if fn.dot(out) >= 0.0 else [0, 1, 2, 0, 2, 3]
	for k: int in order:
		st.set_normal(n[k])
		st.set_color(c[k])
		st.add_vertex(p[k])


static func _tri(st: SurfaceTool, p: Array, out: Vector3, col: Color) -> void:
	var fn: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	var order := [0, 2, 1] if fn.dot(out) >= 0.0 else [0, 1, 2]
	for k: int in order:
		st.set_normal(out.normalized())
		st.set_color(col)
		st.add_vertex(p[k])


static func _mi(parent: Node3D, mesh: Mesh, name_ := "", mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat:
		mi.material_override = mat
	if name_ != "":
		mi.name = name_
	parent.add_child(mi)
	return mi


## A box with rounded vertical edges isn't worth it at this size; bevel the
## top instead by stacking a thinner box.
static func _cabin(k: MeshKit, mn: Vector3, mx: Vector3, col: Color, roof: Color, camber := 0.04) -> void:
	k.rbox(mn, Vector3(mx.x, mx.y - camber, mx.z), 0.05, col, 3)
	# the roof: a slab with a radiused edge, overhanging the sides a little
	k.rbox(Vector3(mn.x - 0.035, mx.y - camber - 0.03, mn.z - 0.035), Vector3(mx.x + 0.035, mx.y, mx.z + 0.035), 0.022, roof, 2, false)
	# a drip rail just under the overhang
	for sx: float in [-1.0, 1.0]:
		var x := (mn.x if sx < 0 else mx.x) + sx * 0.012
		k.pipe(Vector3(x, mx.y - camber - 0.045, mn.z + 0.04), Vector3(x, mx.y - camber - 0.045, mx.z - 0.04), 0.008, 10, roof.darkened(0.2))


## A box with its edges eased: nothing on a real boat has a knife edge.
static func _bx(k: MeshKit, mn: Vector3, mx: Vector3, col: Color, skip_bottom := true) -> void:
	var m := mx - mn
	var r := clampf(minf(m.x, minf(m.y, m.z)) * 0.3, 0.003, 0.04)
	k.rbox(mn, mx, r, col, 2, skip_bottom)


## A smooth rail along the hull's sheer line, port side stern to bow and back
## down the starboard side: rubbing strakes, gunwale cappings, bulwark rails.
static func _sheer_rail(k: MeshKit, length: float, shape: Callable, dy: float, out: float, r: float, col: Color, t0 := 0.0, t1 := 0.985, segs := 30) -> void:
	var pts: Array = []
	for side: float in [-1.0, 1.0]:
		var row: Array = []
		for i in segs + 1:
			var t := lerpf(t0, t1, float(i) / segs)
			var sv: Vector4 = shape.call(t)
			row.append(Vector3(side * (sv.x + out), sv.y + dy, (0.5 - t) * length))
		if side > 0.0:
			row.reverse()
		pts.append_array(row)
	k.pipe_path(pts, r, 10, col)


## Bulwarks: the low wall round a working deck, painted outside, plain
## inside, with a capping rail; leaves the stern open for the net drum.
static func _bulwark(k: MeshKit, length: float, shape: Callable, h: float, outside: Color, inside: Color, t0 := 0.08, segs := 30) -> void:
	for side: float in [-1.0, 1.0]:
		for i in segs:
			var ta := lerpf(t0, 0.985, float(i) / segs)
			var tb := lerpf(t0, 0.985, float(i + 1) / segs)
			var sa: Vector4 = shape.call(ta)
			var sb: Vector4 = shape.call(tb)
			var a0 := Vector3(side * sa.x, sa.y - 0.02, (0.5 - ta) * length)
			var b0 := Vector3(side * sb.x, sb.y - 0.02, (0.5 - tb) * length)
			var a1 := Vector3(side * sa.x * 0.985, sa.y + h, a0.z)
			var b1 := Vector3(side * sb.x * 0.985, sb.y + h, b0.z)
			var nrm := (b0 - a0).cross(Vector3.UP).normalized() * side * -1.0
			if nrm.x * side < 0.0:
				nrm = -nrm
			k.face([a0, b0, b1, a1], nrm, outside)
			var ins := Vector3(-side * 0.04, 0, 0)
			k.face([a0 + ins, b0 + ins, b1 + ins, a1 + ins], -nrm, inside)
	_sheer_rail(k, length, shape, h + 0.02, -0.005, 0.035, inside.darkened(0.08), t0, 0.985)


# ------------------------------------------------------------------ narrowboat

## A long steel canal narrowboat: black hull, a painted cabin with coach
## lines, brass portholes, a chimney, plant pots and a coiled rope on the
## roof, tyre fenders and a tiller at the stern.
static func narrowboat(length := 9.0, cabin_col := Color(0.12, 0.3, 0.2), trim := Color(0.55, 0.1, 0.08), seed_ := 1) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var root := Node3D.new()
	root.name = "Narrowboat"
	var beam := 2.0
	var shape := func(t: float) -> Vector4:
		var w := beam * 0.5
		if t > 0.82:
			w *= sqrt(maxf(1.0 - (t - 0.82) / 0.18, 0.0)) * 0.97 + 0.03
		if t < 0.06:
			w *= 0.8 + 0.2 * t / 0.06
		var sheer := 0.36 + (0.12 * pow((t - 0.82) / 0.18, 2.0) if t > 0.82 else 0.0)
		return Vector4(w, sheer, -0.5, 0.92)
	var col := func(t: float, _u: float, p: Vector3) -> Color:
		var nz := _n(p, 3.0)
		if p.y > 0.3:
			return trim.lerp(Color(0.1, 0.09, 0.08), 0.2)
		if p.y < 0.04 and p.y > -0.06:
			return Color(0.16, 0.14, 0.1).lerp(Color(0.2, 0.22, 0.12), nz)   # weed at the waterline
		var c := Color(0.045, 0.045, 0.05).lerp(Color(0.13, 0.08, 0.05), pow(nz, 3.0) * 0.6)
		return c if t > 0.02 else c.lightened(0.05)
	_mi(root, hull(length, shape, col, 36, 16, Color(0.25, 0.23, 0.2), 1.0), "Hull")
	var k := MeshKit.new()
	for dy: float in [-0.14, -0.3]:
		_sheer_rail(k, length, shape, dy, 0.012, 0.022, Color(0.03, 0.03, 0.03), 0.01, 0.97)
	var z0 := length * 0.5 - 1.1     # cabin from just ahead of the stern deck
	var z1 := -length * 0.5 + 1.6    # to the front well deck
	var hw := beam * 0.5 - 0.06
	var cream := Color(0.86, 0.8, 0.66)
	_cabin(k, Vector3(-hw, 0.36, z1), Vector3(hw, 1.18, z0), cabin_col, Color(0.2, 0.2, 0.19), 0.05)
	# coach lines: a red band and a cream line under the roof, a red panel border
	for sx: float in [-1.0, 1.0]:
		var x := sx * (hw + 0.004)
		var x2 := sx * (hw + 0.008)
		k.face([Vector3(x, 1.02, z1 + 0.05), Vector3(x, 1.02, z0 - 0.05), Vector3(x, 1.11, z0 - 0.05), Vector3(x, 1.11, z1 + 0.05)], Vector3(sx, 0, 0), trim)
		k.face([Vector3(x2, 1.0, z1 + 0.05), Vector3(x2, 1.0, z0 - 0.05), Vector3(x2, 1.016, z0 - 0.05), Vector3(x2, 1.016, z1 + 0.05)], Vector3(sx, 0, 0), cream)
		k.face([Vector3(x, 0.4, z1 + 0.05), Vector3(x, 0.4, z0 - 0.05), Vector3(x, 0.46, z0 - 0.05), Vector3(x, 0.46, z1 + 0.05)], Vector3(sx, 0, 0), trim)
		# portholes and a pair of side doors
		var z := z1 + 0.6
		while z < z0 - 0.5:
			k.pipe(Vector3(sx * hw, 0.76, z), Vector3(sx * (hw + 0.025), 0.76, z), 0.1, 14, Color(0.72, 0.56, 0.24))
			z += 0.95
		var xa := sx * hw
		var xb := sx * (hw + 0.012)
		_bx(k, Vector3(minf(xa, xb), 0.46, z0 - 2.4), Vector3(maxf(xa, xb), 0.98, z0 - 1.9), trim.darkened(0.2))
	# stern doors and the cabin front
	_bx(k, Vector3(-0.3, 0.4, z0 - 0.01), Vector3(0.3, 1.05, z0 + 0.012), trim.darkened(0.15))
	_bx(k, Vector3(-0.3, 0.4, z1 - 0.012), Vector3(0.3, 1.0, z1 + 0.01), trim.darkened(0.15))
	# roof: chimney with a brass band, a water can, pots, rope, a plank and a pole
	var rz := z1 + 0.9
	k.pipe(Vector3(0.1, 1.17, rz), Vector3(0.1, 1.55, rz), 0.06, 10, Color(0.06, 0.06, 0.06))
	k.pipe(Vector3(0.1, 1.42, rz), Vector3(0.1, 1.46, rz), 0.064, 10, Color(0.75, 0.6, 0.25))
	_bx(k, Vector3(-0.35, 1.17, z1 + 1.6), Vector3(-0.15, 1.42, z1 + 1.95), Color(0.12, 0.25, 0.4))
	for i in 3:
		var pz := z1 + 2.6 + i * 0.35
		k.pipe(Vector3(0.15, 1.17, pz), Vector3(0.15, 1.33, pz), 0.08, 8, Color(0.55, 0.3, 0.18))
		for leaf in 6:
			var a := TAU * leaf / 6.0 + rng.randf()
			k.pipe(Vector3(0.15, 1.3, pz), Vector3(0.15 + cos(a) * 0.12, 1.45 + rng.randf() * 0.08, pz + sin(a) * 0.12), 0.02, 4, Color(0.2, 0.36, 0.12))
	for i in 5:
		var a0 := TAU * i / 5.0
		var a1 := TAU * (i + 1) / 5.0
		var c := Vector3(-0.2, 1.2, z0 - 1.2)
		k.pipe(c + Vector3(cos(a0), 0, sin(a0)) * 0.16, c + Vector3(cos(a1), 0, sin(a1)) * 0.16, 0.025, 5, Color(0.72, 0.64, 0.48))
	_bx(k, Vector3(0.05, 1.18, z0 - 4.6), Vector3(0.33, 1.22, z0 - 1.7), Color(0.45, 0.33, 0.2))
	k.pipe(Vector3(-0.38, 1.2, z1 + 2.3), Vector3(-0.38, 1.2, z0 - 0.4), 0.018, 5, Color(0.5, 0.38, 0.22))
	# tiller, swan-neck and rudder; tyre fenders on the side
	k.pipe(Vector3(0, 0.45, length * 0.5 - 0.05), Vector3(0, 0.95, length * 0.5 + 0.12), 0.02, 6, Color(0.08, 0.08, 0.08))
	k.pipe(Vector3(0, 0.95, length * 0.5 + 0.12), Vector3(0, 1.0, length * 0.5 - 0.7), 0.018, 6, Color(0.75, 0.6, 0.25))
	_bx(k, Vector3(-0.02, -0.45, length * 0.5 + 0.05), Vector3(0.02, 0.2, length * 0.5 + 0.45), Color(0.05, 0.05, 0.05), false)
	for sx: float in [-1.0, 1.0]:
		for fz: float in [-length * 0.3, 0.0, length * 0.3]:
			k.pipe(Vector3(sx * (beam * 0.5 + 0.08), 0.12, fz - 0.03), Vector3(sx * (beam * 0.5 + 0.08), 0.12, fz + 0.12), 0.16, 10, Color(0.06, 0.06, 0.06))
	_mi(root, k.build(paint_mat(0.4, 0.5)), "Cabin")
	# window glass in the portholes
	var g := MeshKit.new()
	for sx: float in [-1.0, 1.0]:
		var z := z1 + 0.6
		while z < z0 - 0.5:
			g.cylinder(Vector3(sx * (hw + 0.026), 0.76, z), Vector3(sx * (hw + 0.028), 0.76, z), 0.075, 14)
			z += 0.95
	_mi(root, g.build(), "Glass", glass_mat())
	root.set_meta("beam", beam)
	root.set_meta("length", length)
	return root


# ------------------------------------------------------------- fishing boat

## A harbour fishing boat: a beamy V hull, a wheelhouse aft, a mast and boom,
## a net drum, fish boxes and orange buoys.
## A name sign-written on a surface: a decal projected inward along -`out`
## (the outward normal of the surface), the letters running along `along`,
## so it lies on the hull's curve like paint. Only meshes on `mask`'s render
## layers take it, so nothing else nearby gets lettered.
static func painted_name(parent: Node3D, tex_path: String, centre: Vector3, out: Vector3, along: Vector3, width: float, depth: float, mask: int) -> Decal:
	var dc := Decal.new()
	dc.name = "Name"
	dc.texture_albedo = load(tex_path)
	var tex := dc.texture_albedo
	var h := width * float(tex.get_height()) / float(tex.get_width())
	dc.size = Vector3(width, depth, h)
	var y := out.normalized()
	var x := along.normalized()
	var z := x.cross(y).normalized()
	dc.transform = Transform3D(Basis(x, y, z), centre)
	dc.cull_mask = mask
	dc.normal_fade = 0.35
	dc.upper_fade = 0.0
	dc.lower_fade = 0.0
	dc.albedo_mix = 1.0
	dc.modulate = Color(1, 1, 1, 0.95)
	parent.add_child(dc)
	return dc


## A fishing boat's hull at t (0 stern .. 1 stem): half-beam at the deck,
## sheer height, keel depth, and the bulwark flare. fishing_boat builds from
## it; name_boat follows it.
static func fb_shape(t: float, beam := 2.6) -> Vector4:
	var w := beam * 0.5 * (0.82 + 0.18 * sin(clampf(t * 1.1, 0.0, 1.0) * PI)) * (1.0 - pow(maxf(t - 0.6, 0.0) / 0.4, 1.8) * 0.97)
	var sheer := 0.75 + 0.35 * pow(maxf(t - 0.4, 0.0) / 0.6, 2.0)
	return Vector4(w, sheer, -0.75 * (1.0 - pow(maxf(t - 0.75, 0.0) / 0.25, 2.0) * 0.7), 0.25)


## Sign-writes `text` on both bows of a fishing boat `length` long, the way
## a sign-writer does it: each letter painted on its own, standing a hand
## above the sheer line on the bulwark, so the name sweeps up with the bow
## and turns round the hull's curve with it. Reads left to right from
## outside on both sides. Cream on a dark hull, near-black on a pale one,
## a little worn; the chapter darkens them as rain wets the hull (group
## "boat_names").
static func name_boat(boat: Node3D, text: String, length: float, hull: Color) -> void:
	tag_layer(boat, 11)
	var lum := hull.r * 0.3 + hull.g * 0.59 + hull.b * 0.11
	var ink := Color(0.12, 0.1, 0.09, 0.9) if lum > 0.33 else Color(0.9, 0.87, 0.78, 0.9)
	const CAP := 0.16          # letter height on the hull, m
	const GAP := 0.008
	const LIFT := 0.05         # baseline above the sheer line
	const T_MID := 0.74
	# the letters and how wide each stands
	var texs: Array = []
	var widths: Array = []
	var total := 0.0
	for ch in text.to_upper():
		if ch == " ":
			texs.append(null)
			widths.append(CAP * 0.45)
		else:
			var tx: Texture2D = load("res://assets/gen/letters/letter_%s.png" % ch)
			texs.append(tx)
			widths.append(CAP * 1.25 * float(tx.get_width()) / float(tx.get_height()))
		total += float(widths.back()) + GAP
	total -= GAP
	# the hull's top edge as a polyline, measured along its length
	var N := 120
	var pts: Array = []
	var arc: Array = [0.0]
	for i in N + 1:
		var t := lerpf(0.4, 0.97, float(i) / N)
		var sh := fb_shape(t)
		pts.append(Vector3(sh.x, sh.y + LIFT, (0.5 - t) * length))
		if i > 0:
			var a: Vector3 = pts[i - 1]
			var b: Vector3 = pts[i]
			arc.append(float(arc[i - 1]) + Vector2(a.x - b.x, a.z - b.z).length())
	var mid := 0.0
	for i in N + 1:
		if lerpf(0.4, 0.97, float(i) / N) <= T_MID:
			mid = arc[i]
	const PPM := 1000.0        # texture pixels per metre (letters are 200 px for CAP * 1.25)
	for side: float in [-1.0, 1.0]:
		# from outside, starboard reads towards the bow, port towards the stern
		var sgn := 1.0 if side > 0.0 else -1.0
		var u := -total * 0.5
		var spots: Array = []     # [texture, hull point (letter centre, on its baseline), width]
		for k in texs.size():
			var wk: float = widths[k]
			var a_here := mid + sgn * (u + wk * 0.5)
			u += wk + GAP
			if texs[k] == null:
				continue
			var i := 0
			while i < N - 1 and float(arc[i + 1]) < a_here:
				i += 1
			var f := clampf((a_here - float(arc[i])) / maxf(float(arc[i + 1]) - float(arc[i]), 1e-5), 0.0, 1.0)
			var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], f)
			p.x *= side
			spots.append([texs[k], p, wk])
		# one decal a side (phones draw only a few decals on any one mesh):
		# the letters are laid into its image where they fall on the hull,
		# each standing on the sheer line, so the name steps up with the bow
		var p0: Vector3 = spots[0][1]
		var p1: Vector3 = spots.back()[1]
		var along := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z).normalized()
		var out := Vector3.UP.cross(along).normalized()
		if out.x * side < 0.0:
			out = -out
		var o := (p0 + p1) * 0.5
		var umin := INF
		var umax := -INF
		var vmin := INF
		var vmax := -INF
		var dmin := INF
		var dmax := -INF
		for sp: Array in spots:
			var q: Vector3 = sp[1] - o
			var uu := q.dot(along)
			var hw := float(sp[2]) * 0.5
			umin = minf(umin, uu - hw)
			umax = maxf(umax, uu + hw)
			vmin = minf(vmin, q.y)
			vmax = maxf(vmax, q.y + CAP * 1.25)
			dmin = minf(dmin, q.dot(out))
			dmax = maxf(dmax, q.dot(out))
		var iw := int(ceil((umax - umin) * PPM)) + 4
		var ih := int(ceil((vmax - vmin) * PPM)) + 4
		var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)
		for sp: Array in spots:
			var q: Vector3 = sp[1] - o
			var li: Image = (sp[0] as Texture2D).get_image()
			if li.is_compressed():
				li.decompress()
			li.convert(Image.FORMAT_RGBA8)
			var want := Vector2i(int(float(sp[2]) * PPM), int(CAP * 1.25 * PPM))
			if li.get_size() != want:
				li.resize(want.x, want.y, Image.INTERPOLATE_BILINEAR)
			var x0 := int((q.dot(along) - float(sp[2]) * 0.5 - umin) * PPM) + 2
			var y0 := int((vmax - (q.y + CAP * 1.25)) * PPM) + 2
			img.blend_rect(li, Rect2i(Vector2i.ZERO, li.get_size()), Vector2i(x0, y0))
		var dc := Decal.new()
		dc.name = "Name"
		dc.texture_albedo = ImageTexture.create_from_image(img)
		dc.size = Vector3(float(iw) / PPM, 0.3 + (dmax - dmin), float(ih) / PPM)
		var centre := o + along * (umin + umax) * 0.5 + Vector3.UP * (vmin + vmax) * 0.5 + out * (dmin + dmax) * 0.5
		# image rows run down the hull: the decal's z axis points down
		dc.transform = Transform3D(Basis(along, out, along.cross(out)), centre)
		dc.cull_mask = 1 << 11
		dc.normal_fade = 0.2
		dc.upper_fade = 0.0
		dc.lower_fade = 0.0
		dc.albedo_mix = 1.0
		dc.modulate = ink
		dc.set_meta("base", ink)
		dc.add_to_group("boat_names")
		boat.add_child(dc)


## Puts every mesh under `n` on render layer `bit` as well as its own, so a
## decal can single it out.
static func tag_layer(n: Node, bit: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers |= 1 << bit
	for c in n.get_children():
		tag_layer(c, bit)


static func fishing_boat(length := 7.5, paint := Color(0.12, 0.28, 0.5), seed_ := 3, hand := false) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var root := Node3D.new()
	root.name = "FishingBoat"
	var beam := 2.6
	var shape := func(t: float) -> Vector4:
		return fb_shape(t, beam)
	var col := func(_t: float, _u: float, p: Vector3) -> Color:
		var nz := _n(p, 4.0)
		if p.y > 0.68 + 0.35 * pow(maxf(_t - 0.4, 0.0) / 0.6, 2.0) - 0.0:
			return Color(0.88, 0.86, 0.8)
		if p.y < 0.0:
			return Color(0.45, 0.12, 0.08).lerp(Color(0.2, 0.18, 0.1), nz * 0.5)
		if p.y < 0.07:
			return Color(0.9, 0.9, 0.86)
		var c := paint.lerp(paint.darkened(0.35), pow(nz, 2.0) * 0.5)
		# rust weeping from the scuppers
		if fmod(absf(p.z) + 0.3, 1.4) < 0.08 and p.y > 0.3:
			c = c.lerp(Color(0.4, 0.2, 0.08), 0.6)
		return c
	_mi(root, hull(length, shape, col, 30, 16, Color(0.4, 0.38, 0.34), 1.0), "Hull")
	var k := MeshKit.new()
	var white := Color(0.9, 0.9, 0.86)
	_bulwark(k, length, shape, 0.3, paint.darkened(0.05), white)
	# a rubbing strake down each side and a stem band at the bow
	_sheer_rail(k, length, shape, -0.3, 0.015, 0.035, Color(0.12, 0.12, 0.12), 0.02, 0.97)
	var bow: Vector4 = shape.call(1.0)
	var stem_z := -length * 0.5
	k.pipe(Vector3(0, bow.z, stem_z - 0.01), Vector3(0, bow.y + 0.3, stem_z - 0.01), 0.035, 6, paint.darkened(0.25))
	# wheelhouse
	var wz0 := length * 0.5 - 1.0
	var wz1 := wz0 - 1.5
	_cabin(k, Vector3(-0.75, 0.74, wz1), Vector3(0.75, 2.05, wz0), white, Color(0.75, 0.74, 0.7), 0.06)
	_bx(k, Vector3(-0.8, 0.74, wz1 - 0.01), Vector3(0.8, 0.9, wz0 + 0.01), paint)
	# mast, cross-tree, boom and stays
	var mz := -length * 0.12
	k.pipe(Vector3(0, 0.74, mz), Vector3(0, 4.2, mz), 0.06, 8, Color(0.85, 0.83, 0.78))
	k.pipe(Vector3(-0.6, 3.6, mz), Vector3(0.6, 3.6, mz), 0.035, 6, Color(0.85, 0.83, 0.78))
	k.pipe(Vector3(0, 1.8, mz), Vector3(0.25, 2.6, mz + 2.0), 0.04, 6, Color(0.8, 0.5, 0.1))
	for e: Vector3 in [Vector3(-1.1, 0.9, mz + 0.2), Vector3(1.1, 0.9, mz + 0.2), Vector3(0, 1.2, -length * 0.5 + 0.2)]:
		k.pipe(Vector3(0, 4.1, mz), e, 0.008, 3, Color(0.3, 0.3, 0.3))
	# net drum on the stern, fish boxes, buoys
	var dz := length * 0.5 - 0.45
	for fx: float in [-0.7, 0.62]:
		k.pipe(Vector3(fx, 1.3, dz), Vector3(fx + 0.08, 1.3, dz), 0.47, 16, paint.darkened(0.45))
	k.pipe(Vector3(-0.62, 1.3, dz), Vector3(0.62, 1.3, dz), 0.18, 10, Color(0.3, 0.3, 0.3))
	root.add_child(_net_roll(Vector3(0, 1.3, dz), 1.24, 0.43))
	for sx: float in [-0.72, 0.72]:
		k.pipe(Vector3(sx, 0.8, length * 0.5 - 0.45), Vector3(sx, 1.3, length * 0.5 - 0.45), 0.04, 6, paint.darkened(0.3))
	# fish boxes: stacked plastic crates (photo-scanned)
	for i in 4:
		var cr := Scans.make("plastic_crate_01", 1.3)
		root.add_child(cr)
		cr.position = Vector3(-0.35 + (i % 2) * 0.7, 0.74 + (i / 2) * 0.34, -0.9 + rng.randf_range(-0.05, 0.05))
		cr.rotation.y = rng.randf_range(-0.3, 0.3) + (PI * 0.5 if i % 2 else 0.0)
	# old tyres hung over the side as fenders, as working boats use
	for i in 6:
		var a := float(i) / 6.0
		var bz := lerpf(-length * 0.3, length * 0.3, a)
		var sx := -1.0 if i % 2 == 0 else 1.0
		k.pipe(Vector3(sx * beam * 0.5 * 0.95, 0.85, bz), Vector3(sx * beam * 0.5 * 1.02, 0.5, bz), 0.012, 3, Color(0.3, 0.3, 0.3))
		var ty := Scans.make("old_tyre", 0.75, false)
		root.add_child(ty)
		ty.position = Vector3(sx * beam * 0.5 * 1.06, 0.2, bz)
		ty.rotation = Vector3(0, PI * 0.5, sx * 0.12)
	# wheelhouse kit: radar scanner, whip aerial, searchlight, horn, life ring
	var top := 2.1
	var wzc := (wz0 + wz1) * 0.5
	k.pipe(Vector3(0, top, wzc + 0.3), Vector3(0, top + 0.35, wzc + 0.3), 0.05, 8, white)
	_bx(k, Vector3(-0.55, top + 0.35, wzc + 0.24), Vector3(0.55, top + 0.42, wzc + 0.36), Color(0.92, 0.92, 0.9))
	k.pipe(Vector3(0.55, top, wzc - 0.4), Vector3(0.6, top + 1.6, wzc - 0.4), 0.012, 4, Color(0.2, 0.2, 0.2))
	k.pipe(Vector3(-0.45, top, wz1 + 0.2), Vector3(-0.45, top + 0.18, wz1 + 0.2), 0.03, 6, Color(0.15, 0.15, 0.15))
	k.pipe(Vector3(-0.45, top + 0.24, wz1 + 0.28), Vector3(-0.45, top + 0.24, wz1 + 0.06), 0.09, 10, Color(0.15, 0.15, 0.15))
	k.pipe(Vector3(0.3, top, wz1 + 0.15), Vector3(0.3, top + 0.12, wz1 + 0.15), 0.025, 6, Color(0.7, 0.7, 0.72))
	var lb := Scans.make("lifebuoy", 0.75, false)
	root.add_child(lb)
	lb.position = Vector3(0, 1.1, wz0 + 0.06)
	lb.rotation.x = PI * 0.5
	# window frames: dark mullions over the glass
	for x: float in [-0.62, -0.2, 0.2, 0.62]:
		_bx(k, Vector3(x - 0.03, 1.42, wz1 - 0.03), Vector3(x + 0.03, 1.88, wz1 - 0.012), Color(0.2, 0.22, 0.24))
	_bx(k, Vector3(-0.66, 1.86, wz1 - 0.03), Vector3(0.66, 1.9, wz1 - 0.012), Color(0.2, 0.22, 0.24))
	_bx(k, Vector3(-0.66, 1.4, wz1 - 0.03), Vector3(0.66, 1.45, wz1 - 0.012), Color(0.2, 0.22, 0.24))
	# bollards and coiled mooring line on the deck
	for zb: float in [-length * 0.32, length * 0.38]:
		for sx: float in [-1.0, 1.0]:
			k.pipe(Vector3(sx * beam * 0.36, 0.74, zb), Vector3(sx * beam * 0.36, 0.96, zb), 0.06, 8, Color(0.12, 0.12, 0.12))
			k.pipe(Vector3(sx * beam * 0.36, 0.96, zb), Vector3(sx * beam * 0.36, 0.99, zb), 0.08, 8, Color(0.12, 0.12, 0.12))
	for i in 4:
		_ring(k, Vector3(0.55, 0.77 + i * 0.03, length * 0.38 - 0.9), 0.2 - i * 0.015, 0.018, Color(0.75, 0.68, 0.45), Color(0.6, 0.52, 0.32), true)
	_mi(root, k.build(paint_mat(0.5, 0.5)), "Fittings")
	if hand:
		# a deckhand bent over the fish boxes
		root.add_child(crew("deckhand", "work", Vector3(-0.55, 0.74, -0.15), PI + 0.3))
	var g := MeshKit.new()
	g.box(Vector3(-0.62, 1.45, wz1 - 0.012), Vector3(0.62, 1.85, wz1 - 0.005), Color.WHITE)
	for sx: float in [-1.0, 1.0]:
		g.box(Vector3(sx * 0.752 - 0.004, 1.45, wz1 + 0.15), Vector3(sx * 0.752 + 0.004, 1.85, wz0 - 0.2), Color.WHITE)
	_mi(root, g.build(), "Glass", glass_mat())
	# a lit wheelhouse lamp the player can steer by at night
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.7, (wz0 + wz1) * 0.5)
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 0.0
	l.omni_range = 3.0
	l.name = "CabinLight"
	root.add_child(l)
	root.set_meta("beam", beam)
	root.set_meta("length", length)
	return root


## Net wound on a drum: a lumpy roll in a netting shader, not a smooth tube.
static func _net_roll(c: Vector3, width: float, r: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = width
	cm.radial_segments = 20
	cm.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.name = "NetRoll"
	mi.position = c
	mi.rotation.z = PI * 0.5
	if not _cache.has("net"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/net.gdshader")
		_cache["net"] = m
	mi.material_override = _cache["net"]
	return mi


## A ring of short cylinders (life ring, rope coil). Upright in the xy plane,
## or lying flat when flat is set; colours alternate in quarters.
static func _ring(k: MeshKit, c: Vector3, R: float, r: float, c1: Color, c2: Color, flat := false) -> void:
	var n := 16
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0) * R, sin(a0) * R, 0)
		var p1 := Vector3(cos(a1) * R, sin(a1) * R, 0)
		if flat:
			p0 = Vector3(p0.x, 0, p0.y)
			p1 = Vector3(p1.x, 0, p1.y)
		k.pipe(c + p0, c + p1, r, 6, c1 if (i / 2) % 2 == 0 else c2)


# ---------------------------------------------------------------- people

## A crew member (PersonKit) named "Sailor" so traffic can animate them.
## seat_y: height of the seat top in the boat; the person's hips rest on it.
static func crew(who: String, pose: String, at: Vector3, yaw := 0.0) -> Node3D:
	var p := PersonKit.make(who)
	p.name = "Sailor"
	PersonKit.pose(p, pose)
	p.position = at - Vector3(0, PersonKit.HIP_Y if PersonKit.POSES.get(pose, {}).get("seat", false) else 0.0, 0)
	p.rotation.y = yaw
	return p


# ------------------------------------------------------------- small boats

## A clinker rowing boat with a rower and a pair of oars (OarL/OarR pivots).
static func rowing_boat(paint := Color(0.2, 0.36, 0.3), trim := Color(0.9, 0.86, 0.74), _seed := 2, crewed := true) -> Node3D:
	var root := Node3D.new()
	root.name = "RowingBoat"
	var length := 3.2
	var beam := 1.25
	var shape := func(t: float) -> Vector4:
		var w := beam * 0.5 * (0.7 + 0.3 * sin(t * PI * 0.92)) * (1.0 - pow(maxf(t - 0.55, 0.0) / 0.45, 1.6))
		return Vector4(w, 0.3 + 0.1 * pow(absf(t - 0.45) * 2.0, 2.0), -0.22 * (1.0 - pow(maxf(t - 0.7, 0.0) / 0.3, 2.0) * 0.8), 0.1)
	var col := func(_t: float, u: float, p: Vector3) -> Color:
		var band := fmod(u * 8.0, 1.0)
		var c := paint
		if u < 0.07 or u > 0.93:
			c = trim
		if band < 0.08:
			c = c.darkened(0.25)  # clinker plank laps
		if p.y < 0.02:
			c = c.lerp(Color(0.25, 0.22, 0.14), 0.5)
		return c.darkened(0.12 * _n(p, 7.0))
	_mi(root, hull(length, shape, col, 20, 16, Color(0.55, 0.4, 0.24)), "Hull")
	var k := MeshKit.new()
	_sheer_rail(k, length, shape, 0.0, 0.004, 0.024, Color(0.58, 0.4, 0.22), 0.0, 0.99, 24)
	_sheer_rail(k, length, shape, -0.1, 0.006, 0.014, trim.darkened(0.1), 0.02, 0.97, 24)
	for zt: float in [-0.9, 0.05, 0.95]:
		_bx(k, Vector3(-beam * 0.42, 0.16, zt - 0.11), Vector3(beam * 0.42, 0.2, zt + 0.11), Color(0.6, 0.44, 0.26))
	_mi(root, k.build(paint_mat(0.45, 0.4)), "Thwarts")
	# the rower sits on the middle thwart facing the stern (+z)
	if crewed:
		root.add_child(crew("rower", "row_catch", Vector3(0, 0.2, 0.02)))
	var oar_m := MeshKit.new()
	oar_m.pipe(Vector3(0, 0, 0.5), Vector3(0, 0, -1.6), 0.022, 6, Color(0.72, 0.58, 0.38))
	_bx(oar_m, Vector3(-0.01, -0.07, -2.05), Vector3(0.01, 0.07, -1.5), Color(0.72, 0.58, 0.38))
	var om := oar_m.build(paint_mat(0.5, 0.3))
	for sx: float in [-1.0, 1.0]:
		var piv := Node3D.new()
		piv.name = "OarL" if sx < 0 else "OarR"
		piv.position = Vector3(sx * beam * 0.48, 0.32, -0.2)
		root.add_child(piv)
		var o := _mi(piv, om)
		o.rotation = Vector3(0, -sx * PI * 0.5, 0)
		if not crewed:
			# moored: the oars shipped, lying along the thwarts
			piv.position = Vector3(sx * 0.22, 0.24, 0.55)
			o.rotation = Vector3(0, 0, sx * 0.08)
	root.set_meta("beam", beam)
	root.set_meta("length", length)
	return root


## A wooden motor launch with a cuddy cabin, a windscreen, an outboard and
## someone at the wheel.
static func launch(paint := Color(0.82, 0.8, 0.72), trim := Color(0.45, 0.22, 0.1), _seed := 4, crewed := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Launch"
	var length := 5.6
	var beam := 1.8
	var shape := func(t: float) -> Vector4:
		var w := beam * 0.5 * (0.86 + 0.14 * sin(t * PI)) * (1.0 - pow(maxf(t - 0.6, 0.0) / 0.4, 1.7) * 0.98)
		return Vector4(w, 0.45 + 0.15 * pow(maxf(t - 0.5, 0.0) * 2.0, 2.0), -0.38, 0.35)
	var col := func(_t: float, _u: float, p: Vector3) -> Color:
		if p.y > 0.4 + 0.15 * pow(maxf(_t - 0.5, 0.0) * 2.0, 2.0) - 0.06:
			return trim
		if p.y < 0.02:
			return Color(0.12, 0.22, 0.28)
		return paint.darkened(0.08 * _n(p, 5.0))
	_mi(root, hull(length, shape, col, 26, 16, Color(0.5, 0.36, 0.22), 0.0), "Hull")
	var k := MeshKit.new()
	_sheer_rail(k, length, shape, 0.0, 0.004, 0.03, Color(0.42, 0.2, 0.09), 0.0, 0.99, 28)
	_sheer_rail(k, length, shape, -0.09, 0.008, 0.02, trim.darkened(0.1), 0.02, 0.97, 28)
	# foredeck, cuddy, windscreen frame, seats, outboard motor
	# a low varnished cuddy with a cambered white roof and brass portholes
	var wood := Color(0.42, 0.2, 0.09)
	var brass := Color(0.75, 0.58, 0.25)
	var cz0 := -length * 0.5 + 1.1
	var prof := PackedVector2Array([Vector2(0.6, 0.42), Vector2(0.6, 0.7), Vector2(0.56, 0.76),
		Vector2(0.3, 0.81), Vector2(0.0, 0.83), Vector2(-0.3, 0.81), Vector2(-0.56, 0.76), Vector2(-0.6, 0.7), Vector2(-0.6, 0.42)])
	k.extrude(prof, cz0, -0.4, wood)
	var roofp := PackedVector2Array([Vector2(0.62, 0.74), Vector2(0.3, 0.83), Vector2(0.0, 0.855), Vector2(-0.3, 0.83), Vector2(-0.62, 0.74), Vector2(-0.3, 0.8), Vector2(0.0, 0.825), Vector2(0.3, 0.8)])
	k.extrude(roofp, cz0 - 0.04, -0.37, Color(0.92, 0.9, 0.84))
	for sx: float in [-1.0, 1.0]:
		for zp: float in [cz0 + 0.35, cz0 + 0.9, cz0 + 1.45]:
			k.pipe(Vector3(sx * 0.59, 0.6, zp), Vector3(sx * 0.625, 0.6, zp), 0.055, 10, brass)
			k.pipe(Vector3(sx * 0.6, 0.6, zp), Vector3(sx * 0.63, 0.6, zp), 0.038, 10, Color(0.05, 0.07, 0.09))
		# grab rail on the roof and a rubbing strake along the sheer
		k.pipe(Vector3(sx * 0.42, 0.86, cz0 + 0.2), Vector3(sx * 0.42, 0.86, -0.6), 0.012, 5, brass)
	# raked windscreen in a varnished frame
	_bx(k, Vector3(-0.64, 0.82, -0.44), Vector3(-0.58, 1.18, -0.36), wood)
	_bx(k, Vector3(0.58, 0.82, -0.44), Vector3(0.64, 1.18, -0.36), wood)
	_bx(k, Vector3(-0.64, 1.16, -0.46), Vector3(0.64, 1.2, -0.38), wood)
	# a cushioned bench across the cockpit
	_bx(k, Vector3(-0.72, 0.2, 0.9), Vector3(0.72, 0.36, 1.4), wood)
	_bx(k, Vector3(-0.68, 0.36, 0.92), Vector3(0.68, 0.42, 1.38), Color(0.2, 0.3, 0.45))
	_bx(k, Vector3(-0.68, 0.42, 1.34), Vector3(0.68, 0.78, 1.42), Color(0.2, 0.3, 0.45))
	# foredeck cleat and a navigation light
	_bx(k, Vector3(-0.1, 0.62, -length * 0.5 + 0.5), Vector3(0.1, 0.66, -length * 0.5 + 0.56), brass)
	# outboard: a moulded cowling on a clamp bracket, the leg and cavitation
	# plate down into the water, a skeg and a three-blade prop
	var oz := length * 0.5 + 0.1
	var cowl := Color(0.1, 0.1, 0.11)
	k.rbox(Vector3(-0.08, 0.36, oz - 0.12), Vector3(0.08, 0.5, oz + 0.02), 0.02, Color(0.25, 0.25, 0.26), 2)
	k.rbox(Vector3(-0.16, 0.5, oz - 0.08), Vector3(0.16, 0.9, oz + 0.38), 0.08, cowl, 3, false)
	k.rbox(Vector3(-0.165, 0.68, oz - 0.085), Vector3(0.165, 0.71, oz + 0.385), 0.012, Color(0.75, 0.75, 0.72), 2)
	k.rbox(Vector3(-0.055, -0.3, oz + 0.04), Vector3(0.055, 0.5, oz + 0.24), 0.04, cowl.lightened(0.05), 2, false)
	k.rbox(Vector3(-0.12, -0.12, oz + 0.0), Vector3(0.12, -0.1, oz + 0.3), 0.008, cowl.lightened(0.05), 2, false)
	k.pipe(Vector3(0, -0.32, oz + 0.0), Vector3(0, -0.32, oz + 0.3), 0.05, 12, cowl.lightened(0.05))
	k.rbox(Vector3(-0.012, -0.45, oz + 0.12), Vector3(0.012, -0.3, oz + 0.26), 0.006, cowl, 2, false)
	for i in 3:
		var a := TAU * i / 3.0
		k.rbox(Vector3(-0.012, -0.335, oz - 0.03) + Vector3(cos(a), sin(a), 0) * 0.07, Vector3(0.012, -0.305, oz - 0.01) + Vector3(cos(a), sin(a), 0) * 0.07, 0.006, Color(0.3, 0.3, 0.32), 1, false)
	k.pipe(Vector3(0.1, 0.62, oz - 0.06), Vector3(0.12, 0.62, oz - 0.5), 0.016, 10, cowl)
	_mi(root, k.build(paint_mat(0.35, 0.5)), "Fittings")
	var g := MeshKit.new()
	g.box(Vector3(-0.58, 0.83, -0.42), Vector3(0.58, 1.16, -0.4), Color.WHITE)
	_mi(root, g.build(), "Glass", glass_mat())
	# wheel on a pedestal behind the cuddy, the skipper on the bench facing it
	var wk := MeshKit.new()
	_bx(wk, Vector3(-0.12, 0.2, -0.2), Vector3(0.12, 0.62, 0.0), trim)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.15
	wheel.outer_radius = 0.18
	_mi(root, wk.build(paint_mat(0.4, 0.4)), "Pedestal")
	var wm := _mi(root, wheel, "Wheel", paint_mat(0.3, 0.5))
	(wm.material_override as StandardMaterial3D).albedo_color = Color(0.32, 0.18, 0.08)
	wm.position = Vector3(0, 0.72, 0.05)
	wm.rotation.x = PI * 0.5 - 0.35
	if crewed:
		root.add_child(crew("skipper", "helm", Vector3(0, 0.42, 1.12), PI))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.2, -length * 0.5 + 0.3)
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 0.0
	l.omni_range = 2.5
	l.name = "CabinLight"
	root.add_child(l)
	root.set_meta("beam", beam)
	root.set_meta("length", length)
	return root


## Old Nell, the lighthouse keeper: oilskin coat, knitted hat, a storm
## lantern held in her right hand (node Lantern, light LanternLight).
static func keeper() -> Node3D:
	var root := PersonKit.make("nell")
	root.name = "Nell"
	PersonKit.pose(root, "lantern")
	var lant := Node3D.new()
	lant.name = "Lantern"
	# a photo-scanned storm lantern (Poly Haven), with a small flame inside
	lant.add_child(Scans.make("Lantern_01", 1.0, false))
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.75, 0.4)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.7, 0.35)
	flame.emission_energy_multiplier = 3.0
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fl := SphereMesh.new()
	fl.radius = 0.012
	fl.height = 0.04
	var gm := _mi(lant, fl, "Glow", flame)
	gm.position.y = 0.1
	var l := OmniLight3D.new()
	l.name = "LanternLight"
	l.position.y = 0.12
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 1.8
	l.omni_range = 5.0
	l.shadow_enabled = false
	lant.add_child(l)
	# hang it from the hand, upright: undo the arm's turn so it hangs plumb
	var lp: Dictionary = PersonKit.POSES["lantern"]
	var q := Quaternion.from_euler((lp["upperarm01_R"] as Vector3) * (PI / 180.0)) * Quaternion.from_euler((lp["lowerarm01_R"] as Vector3) * (PI / 180.0))
	PersonKit.attach(root, "wrist_R", lant, Vector3(-0.327, -0.671, 0.666) * 0.085 + q.inverse() * Vector3(0, -0.31, 0))
	lant.quaternion = q.inverse()
	return root
