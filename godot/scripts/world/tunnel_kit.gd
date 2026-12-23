class_name TunnelKit
extends RefCounted
## Tunnels between one landscape and the next: the water runs into a hill
## and comes out somewhere else. A vault following a stretch of the course,
## its walls going down into the water, a thick outer shell for the hill
## above and a portal face at each end.
##
## Styles:
##   "rock"       a sea cave through dark granite, rough and dripping
##   "sandstone"  a river cave through warm desert sandstone, wind-scoured
##   "ice"        a meltwater arch under the glacier: blue ice, glowing
##   "concrete"   a culvert under a road: cast concrete, rust streaks
##   "brick"      a canal tunnel: a brick barrel vault, stone portals with a
##                keystone ring, lamps along the towpath

static func build(parent: Node3D, r: WaterCourse.Reach, s0: float, s1: float, half_w: float, height: float, style: String,
		colliders: Colliders = null, walls := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Tunnel_" + style
	parent.add_child(root)
	var rough := 0.0
	var mat: Material
	var outer_mat: Material
	match style:
		"rock":
			rough = 0.22
			mat = Mats.pbr("rock", 1.6, {"wetness": 0.8, "streaks": 0.5, "tint": Color(0.5, 0.5, 0.52)})
			outer_mat = Mats.pbr("rock", 2.5, {"wetness": 0.3, "tint": Color(0.6, 0.6, 0.6)})
		"sandstone":
			rough = 0.18
			mat = Mats.pbr("sandstone", 1.8, {"wetness": 0.25, "tint": Color(0.95, 0.78, 0.6)})
			outer_mat = Mats.pbr("sandstone", 3.0, {"wetness": 0.0, "tint": Color(1.0, 0.85, 0.66)})
		"ice":
			rough = 0.3
			mat = IceKit.ice_material()
			outer_mat = IceKit.ice_material()
		"concrete":
			mat = Mats.pbr("concrete", 1.4, {"wetness": 0.6, "streaks": 0.8, "tint": Color(0.7, 0.7, 0.68)})
			outer_mat = Mats.pbr("grass_rock", 3.0, {"wetness": 0.1, "tint": Color(0.85, 0.95, 0.75)})
		_:
			mat = Mats.pbr("brick2", 1.2, {"wetness": 0.55, "streaks": 0.6, "tint": Color(0.75, 0.6, 0.52)})
			outer_mat = Mats.pbr("grass_rock", 3.0, {"wetness": 0.2})
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.6
	n.fractal_octaves = 3
	n.seed = int(s0 * 13.0 + half_w * 7.0)
	var step := 0.5 if rough > 0.0 else 1.0
	var segs := 24
	var thick := 1.6 if style != "brick" and style != "concrete" else 0.6
	var inner := MeshKit.new()
	var outer := MeshKit.new()
	var rings_in: Array = []
	var rings_out: Array = []
	var s := s0
	while s <= s1 + 0.001:
		var ri: Array = []
		var ro: Array = []
		for k in segs + 1:
			var a := PI * k / segs          # 0 right .. PI left
			var d := cos(a) * half_w
			var h := sin(a) * height
			# walls carry on straight down into the water
			var below := 0.0
			if k == 0 or k == segs:
				below = 1.2
			var wob := 0.0
			if rough > 0.0:
				wob = n.get_noise_2d(s * 1.3, a * 4.0) * rough + n.get_noise_2d(s * 4.0, a * 12.0) * rough * 0.35
			var nrm := Vector2(cos(a) / half_w, sin(a) / height).normalized()
			var dd := d + nrm.x * wob
			var hh := h + nrm.y * wob - below
			ri.append(r.point(s, dd, hh))
			var wo := thick * (1.0 + (n.get_noise_2d(s * 0.5 + 40.0, a * 2.0) * 0.6 if rough > 0.0 else 0.0))
			ro.append(r.point(s, d + nrm.x * wo, h + nrm.y * wo - below))
		rings_in.append(ri)
		rings_out.append(ro)
		s += step
	var arc_len := PI * (half_w + height) * 0.5
	for i in rings_in.size() - 1:
		var a: Array = rings_in[i]
		var b: Array = rings_in[i + 1]
		var oa: Array = rings_out[i]
		var ob: Array = rings_out[i + 1]
		var u0 := s0 + i * step
		var u1 := u0 + step
		for k in segs:
			var v0 := arc_len * k / segs
			var v1 := arc_len * (k + 1) / segs
			var mid: Vector3 = (a[k] + b[k + 1]) * 0.5
			var inward := r.point(u0 + step * 0.5, 0.0, height * 0.3) - mid
			inward -= Vector3(r.dir.x, 0, r.dir.y) * inward.dot(Vector3(r.dir.x, 0, r.dir.y))
			inner.face([a[k], b[k], b[k + 1], a[k + 1]], inward.normalized(), Color.WHITE,
				[Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
			outer.face([oa[k], ob[k], ob[k + 1], oa[k + 1]], -inward.normalized(), Color.WHITE,
				[Vector2(u0 * 0.5, v0 * 0.5), Vector2(u1 * 0.5, v0 * 0.5), Vector2(u1 * 0.5, v1 * 0.5), Vector2(u0 * 0.5, v1 * 0.5)])
	# the portals: inner arch to outer shell at each end, plus a face wall
	for e: int in [0, rings_in.size() - 1]:
		var ri: Array = rings_in[e]
		var ro: Array = rings_out[e]
		var ss := s0 + e * step
		var outward := Vector3(r.dir.x, 0, r.dir.y) * (-1.0 if e == 0 else 1.0)
		for k in segs:
			outer.face([ri[k], ri[k + 1], ro[k + 1], ro[k]], outward, Color.WHITE,
				[Vector2(float(k) * 0.3, 0.0), Vector2(float(k + 1) * 0.3, 0.0), Vector2(float(k + 1) * 0.3, thick), Vector2(float(k) * 0.3, thick)])
		if style == "brick":
			_portal(root, r, ss, half_w, height, outward, e == 0)
	var mi := MeshInstance3D.new()
	mi.mesh = inner.build()
	mi.material_override = mat
	mi.name = "Vault"
	root.add_child(mi)
	var mo := MeshInstance3D.new()
	mo.mesh = outer.build()
	mo.material_override = outer_mat
	mo.name = "Shell"
	root.add_child(mo)
	# inside light: lamps on the canal tunnel, the glow of ice, daylight at the ends
	var len := s1 - s0
	if style == "brick":
		var t := s0 + 2.0
		while t < s1 - 1.0:
			var lp := r.point(t, -(half_w - 0.15), 1.6)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.72, 0.42)
			l.light_energy = 1.4
			l.omni_range = 5.0
			l.position = lp
			l.add_to_group("lamp_light")
			root.add_child(l)
			var lamp := Scans.make("Lantern_01", 0.6, false)
			lamp.position = lp + Vector3(0, -0.25, 0) + Vector3(-r.right.x, 0, -r.right.y) * -0.08
			root.add_child(lamp)
			t += 5.0
	elif style == "ice":
		for k in 2:
			var l := OmniLight3D.new()
			l.light_color = Color(0.45, 0.75, 1.0)
			l.light_energy = 1.2
			l.omni_range = half_w * 2.2
			l.position = r.point(s0 + len * (0.3 + 0.4 * k), 0.0, height * 0.6)
			root.add_child(l)
	else:
		var l := OmniLight3D.new()
		l.light_color = Color(0.9, 0.85, 0.75) if style == "rock" else Color(1.0, 0.75, 0.5)
		l.light_energy = 0.5
		l.omni_range = len * 0.7
		l.position = r.point(s0 + len * 0.5, 0.0, height * 0.7)
		root.add_child(l)
	if colliders and walls:
		for side: float in [-1.0, 1.0]:
			var a := r.point(s0, side * (half_w - 0.05), 0.0)
			var b := r.point(s1, side * (half_w - 0.05), 0.0)
			colliders.capsule(Vector2(a.x, a.z), Vector2(b.x, b.z), 0.05, 1.0, "wall")
	return root


## A canal tunnel's portal: a dressed-stone face with a ring of voussoirs
## and a keystone, a parapet along the top.
static func _portal(root: Node3D, r: WaterCourse.Reach, s: float, half_w: float, height: float, outward: Vector3, _entry: bool) -> void:
	var stone := Mats.pbr("stone_wall", 1.4, {"wetness": 0.4, "streaks": 0.5, "tint": Color(0.78, 0.76, 0.72)})
	var k := MeshKit.new()
	var base := r.point(s, 0.0, 0.0)
	var right := Vector3(r.right.x, 0, r.right.y)
	var wide := half_w + 3.5
	var top := height + 1.6
	var off := outward * 0.02
	# face: the area between the arch and the rectangle, in strips
	var segs := 16
	for i in segs:
		var a0 := PI * i / segs
		var a1 := PI * (i + 1) / segs
		var p0 := base + right * cos(a0) * half_w + Vector3(0, sin(a0) * height, 0) + off
		var p1 := base + right * cos(a1) * half_w + Vector3(0, sin(a1) * height, 0) + off
		var q0 := base + right * clampf(cos(a0) * wide * 1.4, -wide, wide) + Vector3(0, top, 0) + off
		var q1 := base + right * clampf(cos(a1) * wide * 1.4, -wide, wide) + Vector3(0, top, 0) + off
		if i == 0:
			q0 = base + right * wide + Vector3(0, top, 0) + off
		if i == segs - 1:
			q1 = base - right * wide + Vector3(0, top, 0) + off
		k.face([p0, p1, q1, q0], outward, Color.WHITE, [Vector2(p0.dot(right), p0.y), Vector2(p1.dot(right), p1.y), Vector2(q1.dot(right), q1.y), Vector2(q0.dot(right), q0.y)])
	# the side walls of the face, down to the water
	for side: float in [-1.0, 1.0]:
		var p0 := base + right * side * half_w + Vector3(0, -1.2, 0) + off
		var p1 := base + right * side * wide + Vector3(0, -1.2, 0) + off
		var p2 := base + right * side * wide + Vector3(0, top, 0) + off
		var p3 := base + right * side * half_w + Vector3(0, 0.0, 0) + off
		k.face([p0, p1, p2, p3], outward, Color.WHITE, [Vector2(0, -1.2), Vector2(3.5, -1.2), Vector2(3.5, top), Vector2(0, 0)])
	# voussoirs: a raised ring of blocks round the arch, the keystone proud
	for i in 13:
		var a0 := PI * (i + 0.06) / 13.0
		var a1 := PI * (i + 0.94) / 13.0
		var depth := 0.16 if i != 6 else 0.28
		var ring := 0.55 if i != 6 else 0.8
		var c := outward * depth
		var p0 := base + right * cos(a0) * half_w + Vector3(0, sin(a0) * height, 0)
		var p1 := base + right * cos(a1) * half_w + Vector3(0, sin(a1) * height, 0)
		var n0 := Vector3(cos(a0) * right.x, sin(a0), cos(a0) * right.z).normalized() * ring
		var n1 := Vector3(cos(a1) * right.x, sin(a1), cos(a1) * right.z).normalized() * ring
		k.face([p0 + c, p1 + c, p1 + n1 + c, p0 + n0 + c], outward)
		k.face([p0 + n0, p0 + n0 + c, p1 + n1 + c, p1 + n1], (n0 + n1).normalized())
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = stone
	mi.name = "Portal"
	root.add_child(mi)
