class_name Ch5Land
extends RefCounted
## Chapter 5's sea and island, at night: buoys off the harbour, the tide
## race (foam on the standing waves, the mainland's cliffs to port), the
## reef with its spine of rock, the Teeth and the Back Door, and the island:
## a cove under black cliffs, the sea cave right through, and the old stone
## boathouse under the dark island light, its roof half fallen in.

const ISLAND := Vector2(8.0, -212.0)
const ISLAND_R := 36.0
const RECT := Rect2(-34.0, -254.0, 84.0, 90.0)

var ch: Chapter5
var course: WaterCourse
var rng := RandomNumberGenerator.new()
var n_hills := FastNoiseLite.new()
var n_detail := FastNoiseLite.new()
var _edge := {}
var _rock_mat: Material


static func build(chapter: Chapter5, b: WorldBuilder, world: Node3D) -> void:
	var land := Ch5Land.new()
	land.ch = chapter
	land.course = chapter.course
	land._build(b, world)


func _build(b: WorldBuilder, world: Node3D) -> void:
	rng.seed = 5505
	n_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_hills.frequency = 0.05
	n_hills.fractal_octaves = 3
	n_hills.seed = 91
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.frequency = 0.15
	n_detail.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_detail.fractal_octaves = 3
	n_detail.seed = 93
	_rock_mat = Mats.pbr("rock", 1.4, {"wetness": 0.7, "streaks": 0.3, "tint": Color(0.5, 0.52, 0.55)})
	var root := Node3D.new()
	root.name = "Land5"
	world.add_child(root)
	var t0 := Time.get_ticks_msec()
	var mat := TerrainKit.material({"grass": "grass_rock", "rock": "rock", "snow": "rock", "sand": "black_sand", "floor": "forest_floor"},
		{"snow_line": 200.0, "snow_fade": 0.5, "rock_slope": 0.5, "grass_tile": 7.0, "rock_tile": 5.0, "sand_tile": 3.0,
		"grass_tint": Color(0.62, 0.72, 0.5), "rock_tint": Color(0.52, 0.55, 0.6), "sand_tint": Color(0.6, 0.6, 0.62)})
	TerrainKit.build(root, RECT, {"height": height, "paint": paint, "spacing": spacing, "min_y": -0.6}, mat, 16.0, 4, "Land5")
	print("  land5: terrain %d ms" % (Time.get_ticks_msec() - t0))
	_edge.clear()
	b.define("c5_stone", Mats.pbr("stone_wall", 1.2, {"wetness": 0.6, "streaks": 0.5, "tint": Color(0.7, 0.7, 0.72)}))
	b.define("c5_tower", Mats.pbr("plaster", 1.5, {"wetness": 0.3, "streaks": 0.7, "tint": Color(0.82, 0.82, 0.8)}))
	b.define("c5_timber", Mats.pbr("wood", 1.0, {"wetness": 0.6, "tint": Color(0.45, 0.38, 0.32)}))
	b.define("c5_slip", Mats.pbr("concrete", 0.9, {"wetness": 0.95, "streaks": 0.4, "tint": Color(0.55, 0.57, 0.55)}))
	b.define("c5_iron", Mats.std(Color(0.12, 0.13, 0.13), 0.5))
	b.define("c5_glass", Mats.std(Color(0.08, 0.1, 0.12), 0.1))
	_bay(b, root)
	_race(root)
	_reef(root)
	_cove(root)
	TunnelKit.build(root, course.reaches[Chapter5.R5_CAVE], Chapter5.CAVE5[0], Chapter5.CAVE5[1], 1.6, 2.0, "rock", ch.colliders, true)
	_cave_glow(root)
	_boathouse(b, root)
	_old_light(b, root)
	b.xf = Transform3D.IDENTITY
	b.flush(root)
	print("  land5: all %d ms" % (Time.get_ticks_msec() - t0))


# ------------------------------------------------------------ the shape

func near(x: float, z: float) -> Vector4:
	return TerrainKit.near_course(course, [Chapter5.R5_COVE, Chapter5.R5_CAVE, Chapter5.R5_HOUSE], x, z)


## The island: a whaleback of rough grass, cliffs all round.
func _island(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var r := p.distance_to(ISLAND) + n_hills.get_noise_2d(x * 0.6, z * 0.6) * 6.0
	# a whaleback: highest in the middle, falling towards the cliff tops
	var dome := 1.0 - clampf(r / ISLAND_R, 0.0, 1.0)
	var top := 4.5 + 7.0 * dome * dome * (2.0 - dome) + 2.5 * (n_hills.get_noise_2d(x, z) * 0.5 + 0.5) + n_detail.get_noise_2d(x, z) * 0.8
	# cliffs of different heights and steepness all round: here a sheer
	# face, there a tumble of rock down to the water
	var band := 2.5 + 6.0 * (n_hills.get_noise_2d(x * 0.4 + 50.0, z * 0.4) * 0.5 + 0.5)
	var cliff := smoothstep(ISLAND_R, ISLAND_R - band, r)
	var ledges := n_detail.get_noise_2d(x * 1.5, z * 1.5) * 1.6 * cliff * (1.0 - cliff) * 4.0
	return lerpf(-3.0, top, cliff) + ledges


func height(x: float, z: float) -> float:
	var nc := near(x, z)
	var edge := nc.x
	_edge[Vector2(x, z)] = edge
	var h := _island(x, z)
	var i := int(nc.w)
	if i == Chapter5.R5_COVE:
		# the cove: sheer black walls out of the water
		return minf(h, -1.2 + maxf(edge, 0.0) * 4.5 + n_detail.get_noise_2d(x * 3.0, z * 3.0) * 0.6 * smoothstep(0.0, 1.0, edge))
	# the cave and the boathouse: cut down to the water; the cave's own
	# rock and the boathouse roof close over them
	if edge < 0.6:
		return -1.2
	return minf(h, -1.2 + (edge - 0.6) * 3.0 + 2.5)


func paint(x: float, z: float, h: float, _slope: float) -> Color:
	var edge: float = _edge.get(Vector2(x, z), 99.0)
	var wet := 1.0 - smoothstep(0.0, 0.6, h + 0.2)
	# black sand and shingle where the island meets the sea
	var shore := 1.0 - smoothstep(0.4, 1.6, h)
	var _e := edge
	return Color(shore, 0.0, wet, 0.0)


func spacing(cx: float, cz: float, half: float) -> float:
	var nc := near(cx, cz)
	var d := nc.x - half * 1.42
	if d < 3.0:
		return 0.5
	if d < 14.0:
		return 1.0
	if d < 40.0:
		return 2.0
	return 4.0


# ------------------------------------------------------------ the sea

func _rock(parent: Node3D, p: Vector3, r: float, tall := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.rock_mesh(rng.randi())
	mi.material_override = _rock_mat
	var sxz := r / 1.9
	mi.scale = Vector3(sxz, 0.55 * tall, sxz)
	mi.position = p + Vector3(0, -0.15, 0)
	mi.rotation.y = rng.randf() * TAU
	parent.add_child(mi)
	return mi


## Off the harbour: a pair of channel buoys and a few pot floats.
func _bay(b: WorldBuilder, root: Node3D) -> void:
	var bay: WaterCourse.Reach = course.reaches[Chapter5.R5_BAY]
	for spec: Array in [[18.0, -5.6], [34.0, 5.6]]:
		var p := bay.point(spec[0], spec[1], 0.0)
		var bm := Scans.make("ocean_buoy", 0.55)
		root.add_child(bm)
		bm.position = p + Vector3(0, -0.3, 0)
		ch.colliders.circle(Vector2(p.x, p.z), 0.6, 1.0, "buoy")
		# its light, winking
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.5)
		l.light_energy = 0.8
		l.omni_range = 4.0
		l.position = p + Vector3(0, 1.6, 0)
		root.add_child(l)
	for k in 5:
		var s := 6.0 + k * 8.0
		var side := -1.0 if k % 2 == 0 else 1.0
		ch._pot_float(b, root, bay.point(s, side * (bay.hw(s) + 0.6), 0.0), s + k)


## The race: foam on the standing waves, and the mainland's cliffs to port.
func _race(root: Node3D) -> void:
	var rc: WaterCourse.Reach = course.reaches[Chapter5.R5_RACE]
	var foam := _foam_mat()
	for k in 26:
		var s := rng.randf_range(1.0, rc.length - 1.0)
		var d := rng.randf_range(-rc.hw(s) - 3.0, rc.hw(s) + 3.0)
		var clear := true
		for w: Array in Chapter5.WHIRLS:
			if Vector2(s - float(w[0]), d - float(w[1])).length() < float(w[2]) + 0.4:
				clear = false
		if not clear:
			continue
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(rng.randf_range(1.5, 3.5), rng.randf_range(0.5, 1.1))
		mi.mesh = pm
		mi.material_override = foam
		mi.position = rc.point(s, d, 0.014)
		mi.rotation.y = atan2(-rc.right.y, rc.right.x) + rng.randf_range(-0.3, 0.3)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	# the mainland, far to port: dark cliffs
	for spec: Array in [[-22.0, -100.0, 1.6], [-18.0, -132.0, 1.9], [-28.0, -70.0, 1.4]]:
		var cl := Scans.place(root, "coastal_cliff_01", Vector3(spec[0], -1.0, spec[1]), spec[2], 0.6)
		cl.name = "Mainland"
	# a few rocks breaking the surface along the race's edges
	for k in 8:
		var s := 4.0 + k * 5.0
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := rc.point(s, side * (rc.hw(s) + 1.0 + rng.randf() * 1.2), 0.0)
		_rock(root, p, 0.6)
		ch.colliders.circle(Vector2(p.x, p.z), 0.6, 1.0, "rock")


## The reef: its spine, the Teeth to port, open water to starboard.
func _reef(root: Node3D) -> void:
	var rf: WaterCourse.Reach = course.reaches[Chapter5.R5_REEF]
	var foam := _foam_mat()
	# the spine: a long hump of rock, white water all along it
	var s: float = Chapter5.RIDGE[0]
	var yaw := atan2(-rf.dir.y, rf.dir.x)
	while s <= Chapter5.RIDGE[1]:
		var p := rf.point(s, float(Chapter5.RIDGE[2]) + rng.randf_range(-0.15, 0.15), 0.0)
		# photo-scanned shore rock, its long side along the reef
		var sc := rng.randf_range(0.24, 0.3)
		var n := Scans.place(root, "coast_land_rocks_03", p, yaw + rng.randf_range(-0.2, 0.2) + (PI if rng.randf() < 0.5 else 0.0), sc, 0.38)
		n.scale.y *= rng.randf_range(1.6, 2.2)
		n.name = "ReefSpine"
		s += rng.randf_range(2.2, 3.0)
	ch.colliders.capsule(_v2(rf.point(Chapter5.RIDGE[0], Chapter5.RIDGE[2])), _v2(rf.point(Chapter5.RIDGE[1], Chapter5.RIDGE[2])),
		float(Chapter5.RIDGE[3]), 1.0, "rock")
	var fm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(float(Chapter5.RIDGE[3]) * 2.0 + 1.4, float(Chapter5.RIDGE[1]) - float(Chapter5.RIDGE[0]) + 2.0)
	fm.mesh = pm
	fm.material_override = foam
	fm.position = rf.point((float(Chapter5.RIDGE[0]) + float(Chapter5.RIDGE[1])) * 0.5, Chapter5.RIDGE[2], 0.013)
	fm.rotation.y = atan2(-rf.dir.x, -rf.dir.y)
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fm)
	# the Teeth
	for t: Array in Chapter5.TEETH:
		var p := rf.point(t[0], t[1], 0.0)
		_rock(root, p, float(t[2]) * 1.1, rng.randf_range(0.9, 1.4))
		ch.colliders.circle(Vector2(p.x, p.z), float(t[2]), 1.0, "rock")
		var f2 := MeshInstance3D.new()
		var p2 := PlaneMesh.new()
		p2.size = Vector2.ONE * (float(t[2]) * 2.0 + 0.6)
		f2.mesh = p2
		f2.material_override = foam
		f2.position = p + Vector3(0, 0.013, 0)
		f2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(f2)
	# the flanks: rocks so nobody goes round the outside
	s = 2.0
	while s < rf.length - 1.0:
		for side: float in [-1.0, 1.0]:
			var p := rf.point(s, side * (rf.hw(s) + 0.7 + rng.randf() * 0.5), 0.0)
			_rock(root, p, 0.75, rng.randf_range(0.8, 1.6))
			ch.colliders.circle(Vector2(p.x, p.z), 0.7, 1.0, "rock")
		s += rng.randf_range(2.6, 3.4)


## The cove: seabirds asleep on the ledges, boulders at the cliff foot.
func _cove(root: Node3D) -> void:
	var cv: WaterCourse.Reach = course.reaches[Chapter5.R5_COVE]
	var s := 2.0
	while s < cv.length - 1.0:
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.55:
				var p := cv.point(s, side * (cv.hw(s) + 0.35 + rng.randf() * 0.3), 0.0)
				_rock(root, p, rng.randf_range(0.3, 0.5), 0.8)
		s += rng.randf_range(2.0, 3.0)
	for k in 4:
		var ss := 8.0 + k * 4.0
		var side := -1.0 if k % 2 == 0 else 1.0
		var perch := cv.point(ss, side * (cv.hw(ss) + 0.45), 0.12)
		ch.wildlife.add_gull(perch, rng.randf() * TAU, perch + Vector3(side * 6.0, 6.0, -4.0), 1.2, cv.point(ss, side * 0.3, 0.0))
	# cliff walls either side of the cove, for collisions
	for side: float in [-1.0, 1.0]:
		ch.colliders.capsule(_v2(cv.point(cv.length * 0.45, side * (cv.hw(cv.length * 0.45) + 0.25))),
			_v2(cv.point(cv.length, side * (cv.hw(cv.length) + 0.25))), 0.2, 1.0, "rock")


## The old boathouse: stone walls on the rock, its roof half fallen in so
## the moon shines down on the water; the slipway at the back, and the box.
func _boathouse(b: WorldBuilder, root: Node3D) -> void:
	var hs: WaterCourse.Reach = course.reaches[Chapter5.R5_HOUSE]
	var x0 := hs.a.x - hs.half_w
	var x1 := hs.a.x + hs.half_w
	var z0 := hs.a.y + 0.4
	var z1 := hs.b.y - 1.0
	var st := b.k("c5_stone")
	# side walls, standing in the water
	st.box(Vector3(x0 - 0.55, -1.2, z1), Vector3(x0 - 0.02, 3.4, z0))
	st.box(Vector3(x1 + 0.02, -1.2, z1), Vector3(x1 + 0.55, 3.4, z0))
	# the back wall and the front wall over the cave mouth
	st.box(Vector3(x0 - 0.55, -1.2, z1 - 0.5), Vector3(x1 + 0.55, 3.4, z1))
	st.box(Vector3(x0 - 0.55, 2.05, z0), Vector3(x1 + 0.55, 3.4, z0 + 0.45))
	# the slipway, up out of the water at the back
	var sz := hs.b.y + 0.9
	b.k("c5_slip").face([Vector3(x0, -0.5, sz), Vector3(x1, -0.5, sz), Vector3(x1, 0.55, z1), Vector3(x0, 0.55, z1)], Vector3(0, 0.9, 0.4))
	# what's left of the roof: rafters, and boards at each end
	var tm := b.k("c5_timber")
	var z := z0
	while z > z1:
		tm.box(Vector3(x0 - 0.55, 3.4, z - 0.08), Vector3(x1 + 0.55, 3.55, z + 0.08))
		z -= 1.2
	tm.box(Vector3(x0 - 0.55, 3.55, z0 - 2.2), Vector3(x1 + 0.55, 3.62, z0 + 0.45))
	tm.box(Vector3(x0 - 0.55, 3.55, z1 - 0.5), Vector3(x1 + 0.55, 3.62, z1 + 2.4))
	for side: float in [-1.0, 1.0]:
		var xw := x0 - 0.02 if side < 0.0 else x1 + 0.02
		ch.colliders.capsule(Vector2(xw, z0), Vector2(xw, z1), 0.05, 1.0, "wall")
	ch.colliders.capsule(Vector2(x0, z1 + 0.6), Vector2(x1, z1 + 0.6), 0.05, 1.0, "wall")
	# moonlight down through the fallen roof
	var moon := SpotLight3D.new()
	moon.light_color = Color(0.7, 0.8, 1.0)
	moon.light_energy = 9.0
	moon.spot_range = 10.0
	moon.spot_angle = 34.0
	moon.position = Vector3(hs.a.x - 0.6, 6.0, (z0 + z1) * 0.5 + 0.5)
	moon.rotation_degrees = Vector3(-80, 0, 8)
	root.add_child(moon)
	# a storm lantern left on the slipway, long out
	Scans.place(root, "Lantern_01", Vector3(x1 - 0.5, 0.48, z1 + 0.35), 0.4, 0.9)
	Scans.place(root, "wooden_barrels_01", Vector3(x0 + 0.5, 0.3, z1 + 0.5), 1.0, 0.55)
	# the box of glass, on its cork float, tied to a ring in the wall
	var box := Node3D.new()
	box.name = "LampGlassBox"
	root.add_child(box)
	var cork := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.62, 0.1, 0.62)
	cork.mesh = cb
	cork.material_override = Mats.pbr("wood", 0.5, {"wetness": 0.4, "tint": Color(0.78, 0.6, 0.42)})
	box.add_child(cork)
	var crate := Scans.make("wooden_crate_01", 0.42)
	box.add_child(crate)
	crate.position = Vector3(0, 0.05, 0)
	var at := hs.point(Chapter5.BOX_S + 0.45, 0.0, 0.0)
	box.position = at
	ch.place_box(box, at)
	ch.colliders.circle(Vector2(at.x, at.z), 0.34, 0.4, "box")


## Phosphorescent weed on the cave walls: patches of cold green light at
## the waterline, just enough to see the way by.
func _cave_glow(root: Node3D) -> void:
	var cv: WaterCourse.Reach = course.reaches[Chapter5.R5_CAVE]
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.2, 0.6, 0.5)
	gm.emission_enabled = true
	gm.emission = Color(0.25, 0.95, 0.75)
	gm.emission_energy_multiplier = 2.2
	var s: float = Chapter5.CAVE5[0] + 1.5
	var side := -1.0
	while s < Chapter5.CAVE5[1] - 0.5:
		var p := cv.point(s, side * (cv.hw(s) + 0.28), 0.12)
		for k in 5:
			var dab := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rng.randf_range(0.03, 0.07)
			sm.height = sm.radius * 0.8
			dab.mesh = sm
			dab.material_override = gm
			dab.position = p + Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.05, 0.3), rng.randf_range(-0.25, 0.25))
			dab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(dab)
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 1.0, 0.8)
		l.light_energy = 0.7
		l.omni_range = 3.2
		l.position = p + Vector3(0, 0.2, 0) - Vector3(cv.right.x, 0, cv.right.y) * side * 0.3
		root.add_child(l)
		s += 2.6
		side = -side


## The old island light, dark for fifty years: a white tower on the top.
func _old_light(b: WorldBuilder, root: Node3D) -> void:
	var p := Vector3(10.5, 0.0, -217.0)
	p.y = _island(p.x, p.z) - 0.2
	var tw := b.k("c5_tower")
	var segs := 16
	var h := 8.5
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var r0 := 1.35
		var r1 := 0.95
		tw.face([p + Vector3(cos(a0) * r0, 0, sin(a0) * r0), p + Vector3(cos(a1) * r0, 0, sin(a1) * r0),
			p + Vector3(cos(a1) * r1, h, sin(a1) * r1), p + Vector3(cos(a0) * r1, h, sin(a0) * r1)], Vector3(cos((a0 + a1) * 0.5), 0.1, sin((a0 + a1) * 0.5)))
	b.k("c5_iron").cylinder(p + Vector3(0, h, 0), p + Vector3(0, h + 0.18, 0), 1.3, 16)
	b.k("c5_glass").cylinder(p + Vector3(0, h + 0.18, 0), p + Vector3(0, h + 1.3, 0), 0.75, 12)
	b.k("c5_iron").cylinder(p + Vector3(0, h + 1.3, 0), p + Vector3(0, h + 1.8, 0), 0.8, 12)
	b.k("c5_iron").cylinder(p + Vector3(0, h + 1.8, 0), p + Vector3(0, h + 2.1, 0), 0.12, 6)
	# the keeper's cottage beside it, roofless
	var c := p + Vector3(-4.5, 0.0, 1.0)
	c.y = _island(c.x, c.z) - 0.3
	var st := b.k("c5_stone")
	st.box(c + Vector3(-2.0, 0, -1.5), c + Vector3(2.0, 2.2, -1.1))
	st.box(c + Vector3(-2.0, 0, 1.1), c + Vector3(2.0, 2.2, 1.5))
	st.box(c + Vector3(-2.0, 0, -1.1), c + Vector3(-1.6, 2.2, 1.1))
	st.box(c + Vector3(1.6, 0, -1.1), c + Vector3(2.0, 1.4, 1.1))


var _foam: ShaderMaterial
func _foam_mat() -> ShaderMaterial:
	if _foam:
		return _foam
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
varying vec2 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float edge = 1.0 - smoothstep(0.45, 1.0, max(abs(q.x), abs(q.y)));
	float f = n2(wp * 7.0 + TIME * 0.7) * n2(wp * 2.5 - TIME * 0.35);
	ALBEDO = vec3(0.55, 0.62, 0.68);
	ALPHA = clamp(smoothstep(0.16, 0.5, f) * edge * 0.6, 0.0, 1.0);
}
"""
	_foam = ShaderMaterial.new()
	_foam.shader = sh
	return _foam


static func _v2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
