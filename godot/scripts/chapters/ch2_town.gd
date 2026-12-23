class_name Ch2Town
extends RefCounted
## The desert town on the coast beyond the mountains. The stream comes in by
## the falaj, the old stone channel that waters the palm grove under its
## mud-brick watchtower; then a canal through the new town, split by a long
## island of palms: on the left the souk's arcade roofs the water in shade
## (wind towers on the old houses behind), on the right the promenade, a
## busy road and a handful of glass towers. Under the road bridge, down a
## step into the creek, where the wooden water taxis cross between the
## moored trading boats, and out to sea.

var ch: Chapter2
var course: WaterCourse
var rng := RandomNumberGenerator.new()
var traffic: CarKit.Traffic
const ARC_S0 := 9.5
const ARC_S1 := 25.5
const QUAY := 1.25          # the town's quays and streets
const CREEK_BERTH := 3.0    # water beyond the creek's channel, where boats moor
const ROAD_D := 6.5         # the road's near kerb, out from the canal's edge
const ROAD_W := 13.0


func build(chapter: Chapter2, b: WorldBuilder, world: Node3D) -> void:
	ch = chapter
	course = ch.course
	rng.seed = 7311
	var root := Node3D.new()
	root.name = "Town"
	world.add_child(root)
	_materials(b)
	_falaj(b, root)
	_canal(b, root)
	_median(b, root)
	_souk(b, root)
	_promenade(b, root)
	_towers(b, root)
	_bridge(b, root)
	_creek(b, root)
	_water(root)
	_cars(root)
	b.xf = Transform3D.IDENTITY


func _materials(b: WorldBuilder) -> void:
	var dry := {"wetness": 0.0}
	b.define("t_quay", Mats.pbr("sandstone", 1.3, {"wetness": 0.0, "tint": Color(1.0, 0.93, 0.82)}))
	b.define("t_wet", Mats.pbr("sandstone", 1.3, {"wetness": 0.8, "tint": Color(0.82, 0.76, 0.66), "streaks": 0.6}))
	b.define("t_cope", Mats.pbr("paving", 1.0, {"wetness": 0.0, "tint": Color(1.0, 0.96, 0.9)}))
	b.define("t_stucco", Mats.pbr("stucco", 2.2, {"wetness": 0.0, "tint": Color(0.98, 0.9, 0.78)}))
	b.define("t_stucco2", Mats.pbr("stucco", 2.2, {"wetness": 0.0, "tint": Color(0.92, 0.86, 0.8)}))
	b.define("t_mud", Mats.pbr("stucco", 1.8, {"wetness": 0.0, "tint": Color(0.8, 0.64, 0.47)}))
	b.define("t_paving", Mats.pbr("paving", 1.6, dry))
	b.define("t_road", Mats.pbr("asphalt", 3.0, {"wetness": 0.0, "tint": Color(0.75, 0.74, 0.73)}))
	b.define("t_kerb", Mats.pbr("concrete", 1.0, {"wetness": 0.0, "tint": Color(0.95, 0.94, 0.9)}))
	b.define("t_timber", Mats.pbr("wood", 0.9, {"wetness": 0.0, "tint": Color(0.62, 0.48, 0.34)}))
	b.define("t_mat", Mats.pbr("wood", 0.5, {"wetness": 0.0, "tint": Color(0.86, 0.74, 0.5)}))
	b.define("t_grass", Mats.pbr("grass_rock", 3.0, {"wetness": 0.1, "tint": Color(0.75, 0.85, 0.6)}))
	b.define("t_dark", Mats.std(Color(0.05, 0.045, 0.04), 0.9))
	b.define("t_white", Mats.std(Color(0.92, 0.92, 0.9), 0.6))
	b.define("t_steel", Mats.std(Color(0.7, 0.72, 0.74), 0.35, 0.8))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.2, 0.33, 0.38)
	glass.metallic = 0.85
	glass.roughness = 0.06
	glass.metallic_specular = 1.0
	b.define("t_glass", glass)
	var glass2 := StandardMaterial3D.new()
	glass2.albedo_color = Color(0.32, 0.3, 0.26)
	glass2.metallic = 0.85
	glass2.roughness = 0.08
	b.define("t_glass2", glass2)


## A transform for building in a reach's frame: x = d, y = up, -z = s.
func _frame(r: WaterCourse.Reach) -> Transform3D:
	var o := r.point(0.0, 0.0, 0.0)
	o.y = 0.0
	return Transform3D(Basis(Vector3(r.right.x, 0, r.right.y), Vector3.UP, -Vector3(r.dir.x, 0, r.dir.y)), o)


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, QUAY, p.z)


# ----------------------------------------------------------------- the falaj

func _falaj(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_FALAJ]
	b.xf = _frame(r)
	var hw := r.hw(0.0)
	var bed := r.water_y(r.length) - 0.3
	# the channel: dressed stone sides, a cope level with the grove
	for sgn: float in [-1.0, 1.0]:
		var x0 := sgn * hw
		var x1 := sgn * (hw + 0.35)
		b.k("t_wet").box(Vector3(minf(x0, x1), bed, -r.length - 0.3), Vector3(maxf(x0, x1), QUAY - 0.05, 0.6))
		b.k("t_cope").box(Vector3(minf(x0, x1) - 0.02, QUAY - 0.05, -r.length - 0.3), Vector3(maxf(x0, x1) + 0.02, QUAY + 0.06, 0.6))
	b.k("t_wet").box(Vector3(-hw, bed - 0.05, -r.length - 0.3), Vector3(hw, bed, 0.6))
	# the headworks where it takes the wadi's water: a low sluice frame
	b.k("t_quay").box(Vector3(-hw - 0.9, QUAY - 0.3, 0.3), Vector3(-hw - 0.2, QUAY + 0.6, 0.9))
	b.k("t_quay").box(Vector3(hw + 0.2, QUAY - 0.3, 0.3), Vector3(hw + 0.9, QUAY + 0.6, 0.9))
	b.k("t_timber").box(Vector3(-hw - 0.5, QUAY + 0.55, 0.45), Vector3(hw + 0.5, QUAY + 0.7, 0.75))
	# mud-brick garden walls along the grove, with gaps
	for sgn: float in [-1.0, 1.0]:
		var s := 2.0
		while s < r.length - 1.0:
			var l := rng.randf_range(4.0, 7.0)
			var d0 := sgn * 3.2
			b.k("t_mud").box(Vector3(d0 - 0.22, QUAY - 0.4, -s - l), Vector3(d0 + 0.22, QUAY + 1.6, -s))
			b.k("t_mud").box(Vector3(d0 - 0.26, QUAY + 1.6, -s - l), Vector3(d0 + 0.26, QUAY + 1.7, -s))
			s += l + rng.randf_range(1.0, 2.5)
	# the old watchtower over the grove
	var tc := Vector3(-8.0, QUAY - 0.5, -r.length * 0.45)
	b.k("t_mud").cylinder(tc, tc + Vector3(0, 9.0, 0), 2.1, 20)
	b.k("t_mud").cylinder(tc + Vector3(0, 9.0, 0), tc + Vector3(0, 9.4, 0), 2.3, 20)
	for k in 10:
		var a := TAU * k / 10.0
		var mp := tc + Vector3(cos(a) * 2.05, 9.4, sin(a) * 2.05)
		b.k("t_mud").box(mp + Vector3(-0.3, 0, -0.3), mp + Vector3(0.3, 0.6, 0.3))
	for k in 3:
		var a2 := 0.6 + k * 2.1
		var wp := tc + Vector3(cos(a2) * 2.12, 5.0 + k * 1.2, sin(a2) * 2.12)
		b.k("t_dark").box(wp + Vector3(-0.12, 0, -0.12), wp + Vector3(0.12, 0.6, 0.12))
	b.xf = Transform3D.IDENTITY
	# the palm grove: thick both sides of the channel, on round the wadi's end
	var palms: Array = []
	var fr := _frame(r)
	for i in 140:
		var s2 := rng.randf_range(-14.0, r.length + 2.0)
		var d2 := rng.randf_range(1.4, 26.0) * (-1.0 if rng.randf() < 0.5 else 1.0)
		if absf(d2) < 3.6 and absf(d2) > 2.8:
			continue
		var p := fr * Vector3(d2, 0, -s2)
		var near := TerrainKit.near_course(course, [Chapter2.R_WADI, Chapter2.R_FALAJ, Chapter2.R_CANAL], p.x, p.z)
		if near.x < 1.2:
			continue
		var tall := rng.randf_range(6.0, 11.0)
		palms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(p.x, _ground_y(p) - 0.1, p.z)))
	TreeKit.forest(root, TreeKit.palm_mesh(3, 0.06), null, palms, 0.0, 40.0, true, "Grove")


func _ground_y(p: Vector3) -> float:
	# the land's height under p: town level where it's been levelled
	return QUAY if TerrainKit.near_course(course, [Chapter2.R_FALAJ, Chapter2.R_CANAL, Chapter2.R_CREEK], p.x, p.z).x < 26.0 else QUAY - 0.2


# ------------------------------------------------------------------ the canal

func _median_w(s: float, length: float) -> float:
	var t := clampf((s - 4.0) / (length - 8.0), 0.0, 1.0)
	return 0.78 * pow(sin(PI * t), 0.6) if t > 0.0 and t < 1.0 else 0.0


func _canal(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	b.xf = _frame(r)
	var hw := r.hw(0.0)
	var bed := r.water_y(0.0) - 0.6
	for sgn: float in [-1.0, 1.0]:
		var x0 := sgn * hw
		var x1 := sgn * (hw + 0.6)
		b.k("t_quay").box(Vector3(minf(x0, x1), bed, -r.length - 0.5), Vector3(maxf(x0, x1), QUAY - 0.06, 0.5))
		b.k("t_cope").box(Vector3(minf(x0, x1) - (0.06 if sgn < 0 else 0.0), QUAY - 0.06, -r.length - 0.5), Vector3(maxf(x0, x1) + (0.06 if sgn > 0 else 0.0), QUAY + 0.04, 0.5))
		# the tide-line stain on the stone
		b.k("t_wet").box(Vector3(minf(x0, x1) - 0.005, bed, -r.length - 0.5), Vector3(maxf(x0, x1) + 0.005, r.water_y(0.0) + 0.12, 0.5))
	b.k("t_quay").box(Vector3(-hw, bed - 0.05, -r.length - 0.5), Vector3(hw, bed, 0.5))
	# the step down to the creek: a stone sill
	b.k("t_wet").box(Vector3(-hw, course.reaches[Chapter2.R_CREEK].water_y(0.0) - 1.2, -r.length - 0.3), Vector3(hw, r.water_y(r.length) - 0.04, -r.length + 0.05))
	b.xf = Transform3D.IDENTITY
	var _r := root


func _median(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	b.xf = _frame(r)
	var top := r.water_y(0.0) + 0.42
	var bed := r.water_y(0.0) - 0.6
	var s := 4.0
	var step := 0.5
	var palms: Array = []
	var fr := _frame(r)
	while s < r.length - 4.0:
		var w0 := _median_w(s, r.length)
		var w1 := _median_w(s + step, r.length)
		var p0l := Vector3(-w0, top, -s)
		var p1l := Vector3(-w1, top, -s - step)
		var p0r := Vector3(w0, top, -s)
		var p1r := Vector3(w1, top, -s - step)
		# kerb walls
		b.k("t_quay").face([Vector3(-w0, bed, -s), Vector3(-w1, bed, -s - step), p1l, p0l], Vector3(-1, 0, 0))
		b.k("t_quay").face([Vector3(w1, bed, -s - step), Vector3(w0, bed, -s), p0r, p1r], Vector3(1, 0, 0))
		# a cope round the edge, then the planted bed inside
		var c0 := maxf(w0 - 0.14, 0.0)
		var c1 := maxf(w1 - 0.14, 0.0)
		b.k("t_cope").face([p0l, p1l, Vector3(-c1, top, -s - step), Vector3(-c0, top, -s)], Vector3.UP)
		b.k("t_cope").face([Vector3(c0, top, -s), Vector3(c1, top, -s - step), p1r, p0r], Vector3.UP)
		b.k("t_grass").face([Vector3(-c0, top - 0.02, -s), Vector3(-c1, top - 0.02, -s - step), Vector3(c1, top - 0.02, -s - step), Vector3(c0, top - 0.02, -s)], Vector3.UP)
		var c := r.point(s, 0.0)
		if w0 > 0.12:
			ch.colliders.circle(Vector2(c.x, c.z), w0 * 0.97, 1.0, "wall")
		s += step
	b.xf = Transform3D.IDENTITY
	# palms down the island
	var ps := 6.0
	while ps < r.length - 6.0:
		var p := fr * Vector3(0, 0, -ps)
		var tall := rng.randf_range(6.5, 8.5)
		palms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(p.x, top - 0.05, p.z)))
		ps += 4.0
	TreeKit.forest(root, TreeKit.palm_mesh(5, 0.03), null, palms, 0.0, 40.0, true, "MedianPalms")


## The left passage, under the souk's roof: dry, in the shade.
func in_arcade(p: Vector3) -> bool:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	var q := Vector2(p.x, p.z) - r.a
	var s := q.dot(r.dir)
	var d := q.dot(r.right)
	return s > ARC_S0 and s < ARC_S1 and d < -0.25 and d > -r.hw(s) - 0.1


func _souk(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	var hw := r.hw(0.0)
	var fr := _frame(r)
	b.xf = fr
	var roof_y := QUAY + 2.9
	var face_d := -(hw + 4.2)
	# columns on the quay edge and down the island, carrying the roof over the water
	var s := ARC_S0
	while s <= ARC_S1 + 0.01:
		for cd: float in [-(hw + 0.3), -0.38, face_d + 0.3]:
			var base := r.water_y(0.0) + 0.4 if cd == -0.38 else QUAY
			b.k("t_quay").box(Vector3(cd - 0.17, base - 0.02, -s - 0.17), Vector3(cd + 0.17, roof_y, -s + 0.17))
			b.k("t_quay").box(Vector3(cd - 0.22, roof_y - 0.25, -s - 0.22), Vector3(cd + 0.22, roof_y - 0.1, -s + 0.22))
		# a pointed arch between columns, across the water: drawn as a shallow spandrel
		b.k("t_stucco").box(Vector3(-(hw + 0.3), roof_y - 0.5, -s - 0.12), Vector3(-0.38, roof_y, -s + 0.12))
		s += 2.0
	# the beams along, the timber joists across, the palm-rib mat on top
	for bd: float in [-(hw + 0.3), -0.38, face_d + 0.3]:
		b.k("t_timber").box(Vector3(bd - 0.14, roof_y, -ARC_S1 - 0.3), Vector3(bd + 0.14, roof_y + 0.22, -ARC_S0 + 0.3))
	var j := ARC_S0
	while j <= ARC_S1:
		b.k("t_timber").box(Vector3(face_d, roof_y + 0.22, -j - 0.07), Vector3(-0.2, roof_y + 0.34, -j + 0.07))
		j += 0.7
	var slat := ARC_S0 - 0.3
	while slat <= ARC_S1 + 0.3:
		b.k("t_mat").box(Vector3(face_d - 0.2, roof_y + 0.34, -slat - 0.09), Vector3(-0.1, roof_y + 0.38, -slat + 0.09))
		slat += 0.24
	# the souk behind: old houses, stuccoed, wind towers on the roofs
	var hs := -3.0
	var i := 0
	var street := r.length - 3.2
	while hs < r.length + 6.0:
		var w := rng.randf_range(4.5, 7.0)
		var h := rng.randf_range(5.5, 7.5)
		if hs + w > street - 4.5 and hs < street + 4.5:
			# leave the street to the bridge clear
			hs = street + 4.5
			continue
		var key := "t_stucco" if i % 3 != 1 else "t_stucco2"
		b.k(key).box(Vector3(face_d - 9.0, QUAY - 0.3, -hs - w), Vector3(face_d, QUAY + h, -hs))
		# parapet with a little stepped crenellation
		b.k(key).box(Vector3(face_d - 0.3, QUAY + h, -hs - w), Vector3(face_d, QUAY + h + 0.5, -hs))
		# shop openings and windows: dark recesses framed in stone
		var o := 0.6
		while o < w - 1.0:
			b.k("t_dark").box(Vector3(face_d + 0.0, QUAY, -hs - o - 1.3), Vector3(face_d + 0.02, QUAY + 2.3, -hs - o))
			b.k("t_quay").box(Vector3(face_d, QUAY + 2.3, -hs - o - 1.4), Vector3(face_d + 0.08, QUAY + 2.55, -hs - o + 0.1))
			b.k("t_dark").box(Vector3(face_d + 0.0, QUAY + 3.8, -hs - o - 0.9), Vector3(face_d + 0.02, QUAY + 5.0, -hs - o - 0.3))
			b.k("t_timber").box(Vector3(face_d + 0.0, QUAY + 3.75, -hs - o - 1.0), Vector3(face_d + 0.06, QUAY + 3.82, -hs - o - 0.2))
			o += 1.9
		if i % 2 == 0:
			_wind_tower(b, Vector3(face_d - 2.5, QUAY + h, -hs - w * 0.5), key)
		hs += w
		i += 1
	b.xf = Transform3D.IDENTITY
	# lanterns hung from the joists over the walkway
	var ls := ARC_S0 + 1.0
	while ls < ARC_S1:
		var lp := fr * Vector3(-(hw + 2.2), roof_y + 0.22, -ls)
		var chain := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.008
		cm.bottom_radius = 0.008
		cm.height = 0.5
		chain.mesh = cm
		chain.material_override = Mats.std(Color(0.12, 0.1, 0.08), 0.5, 0.7)
		root.add_child(chain)
		chain.global_position = lp - Vector3(0, 0.25, 0)
		Scans.place(root, "Lantern_01", lp - Vector3(0, 0.5 + 0.38, 0), rng.randf() * TAU, 1.0, 0.0)
		ls += 4.0
	# rugs and baskets on the quay outside the shops
	for k in 6:
		var bs := ARC_S0 + 1.5 + k * 2.6
		Scans.place(root, "wooden_barrels_01" if k % 3 == 0 else "wooden_crate_01", fr * Vector3(face_d + 0.7, QUAY + 0.04, -bs), rng.randf() * TAU, 0.8, 0.0)


func _wind_tower(b: WorldBuilder, base: Vector3, key: String) -> void:
	var w := 0.85
	var h := 3.4
	b.k(key).box(base + Vector3(-w, -0.2, -w), base + Vector3(w, h, w))
	# the tall slots that catch the wind on every side
	for k in 4:
		var a := PI * 0.5 * k
		var nrm := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		for j in 3:
			var c := base + nrm * (w + 0.005) + side * ((j - 1) * 0.5) + Vector3(0, 1.4, 0)
			var p0 := c - side * 0.17
			var p1 := c + side * 0.17 + Vector3(0, 1.8, 0)
			b.k("t_dark").box(Vector3(minf(p0.x, p1.x) - 0.01, p0.y, minf(p0.z, p1.z) - 0.01), Vector3(maxf(p0.x, p1.x) + 0.01, p1.y, maxf(p0.z, p1.z) + 0.01))
	b.k(key).box(base + Vector3(-w - 0.08, h, -w - 0.08), base + Vector3(w + 0.08, h + 0.14, w + 0.08))
	for cx: float in [-w, w]:
		for cz: float in [-w, w]:
			b.k(key).box(base + Vector3(cx - 0.12, h + 0.14, cz - 0.12), base + Vector3(cx + 0.12, h + 0.55, cz + 0.12))


# ---------------------------------------------------- promenade, road, towers

func _promenade(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	var hw := r.hw(0.0)
	var fr := _frame(r)
	b.xf = fr
	var p0 := hw + 0.6
	var s0 := -16.0
	var s1 := r.length + 16.0
	b.k("t_paving").box(Vector3(p0, QUAY - 0.2, -s1), Vector3(hw + ROAD_D, QUAY + 0.04, -s0))
	# the road: kerbs, four lanes, dashes, a planted central reservation
	var rd0 := hw + ROAD_D
	var rd1 := rd0 + ROAD_W
	b.k("t_kerb").box(Vector3(rd0 - 0.2, QUAY - 0.2, -s1), Vector3(rd0, QUAY + 0.12, -s0))
	b.k("t_road").box(Vector3(rd0, QUAY - 0.2, -s1), Vector3(rd1, QUAY - 0.02, -s0))
	b.k("t_kerb").box(Vector3(rd1, QUAY - 0.2, -s1), Vector3(rd1 + 0.2, QUAY + 0.12, -s0))
	b.k("t_paving").box(Vector3(rd1 + 0.2, QUAY - 0.2, -s1), Vector3(rd1 + 9.0, QUAY + 0.04, -s0))
	var mid := (rd0 + rd1) * 0.5
	b.k("t_kerb").box(Vector3(mid - 0.6, QUAY - 0.1, -s1), Vector3(mid + 0.6, QUAY + 0.14, -s0))
	b.k("t_grass").box(Vector3(mid - 0.48, QUAY + 0.1, -s1), Vector3(mid + 0.48, QUAY + 0.16, -s0))
	for ld: float in [rd0 + 3.1, rd1 - 3.1]:
		var s := s0
		while s < s1:
			b.k("t_white").box(Vector3(ld - 0.06, QUAY - 0.019, -s - 3.0), Vector3(ld + 0.06, QUAY - 0.012, -s))
			s += 9.0
	for ed: float in [rd0 + 0.35, rd1 - 0.35, mid - 0.85, mid + 0.85]:
		b.k("t_white").box(Vector3(ed - 0.05, QUAY - 0.019, -s1), Vector3(ed + 0.05, QUAY - 0.012, -s0))
	b.xf = Transform3D.IDENTITY
	# palms along the promenade and down the reservation, lamps, benches
	var palms: Array = []
	var s2 := s0 + 2.0
	while s2 < s1:
		for pd: float in [hw + 3.0, mid]:
			var p := fr * Vector3(pd, 0, -s2)
			var tall := rng.randf_range(7.0, 9.5)
			palms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(p.x, QUAY, p.z)))
		var lp := fr * Vector3(hw + 1.1, QUAY + 0.04, -s2 - 3.0)
		Scans.place(root, "street_lamp_01", lp, atan2(r.dir.x, r.dir.y) + PI * 0.5, 1.15, 0.0)
		if int(s2) % 2 == 0:
			Scans.place(root, "modular_street_seating", fr * Vector3(hw + 4.6, QUAY + 0.04, -s2 - 1.5), atan2(r.dir.x, r.dir.y) - PI * 0.5, 0.8, 0.0)
		s2 += 7.0
	TreeKit.forest(root, TreeKit.palm_mesh(7, 0.02), null, palms, 0.0, 40.0, true, "AvenuePalms")


func _towers(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	var hw := r.hw(0.0)
	var fr := _frame(r)
	var d0 := hw + ROAD_D + ROAD_W + 10.0
	# a handful, not a forest: (s, d, width, depth, height, glass)
	for t: Array in [[-6.0, d0 + 4.0, 16.0, 16.0, 30.0, 0], [14.0, d0 + 2.0, 14.0, 18.0, 22.0, 1], [32.0, d0 + 6.0, 18.0, 18.0, 46.0, 0],
			[64.0, d0 + 3.0, 14.0, 14.0, 18.0, 1], [20.0, d0 + 32.0, 18.0, 18.0, 36.0, 0]]:
		_tower(b, fr, t[0], t[1], t[2], t[3], t[4], "t_glass" if t[5] == 0 else "t_glass2")
	var _r := root


func _tower(b: WorldBuilder, fr: Transform3D, s: float, d: float, w: float, dp: float, h: float, glass: String) -> void:
	b.xf = fr * Transform3D(Basis.IDENTITY, Vector3(d, 0, -s))
	var y0 := QUAY - 0.4
	# a stone podium, then the glass shaft, floor bands and fins, a crown
	b.k("t_kerb").box(Vector3(-w * 0.5 - 1.5, y0, -dp * 0.5 - 1.5), Vector3(w * 0.5 + 1.5, QUAY + 4.2, dp * 0.5 + 1.5))
	b.k(glass).box(Vector3(-w * 0.5, QUAY + 4.2, -dp * 0.5), Vector3(w * 0.5, QUAY + h, dp * 0.5))
	var y := QUAY + 4.2 + 3.6
	while y < QUAY + h - 0.5:
		b.k("t_kerb").box(Vector3(-w * 0.5 - 0.06, y - 0.18, -dp * 0.5 - 0.06), Vector3(w * 0.5 + 0.06, y + 0.12, dp * 0.5 + 0.06))
		y += 3.6
	var f := -w * 0.5 + 1.5
	while f < w * 0.5:
		for sz: float in [-1.0, 1.0]:
			b.k("t_steel").box(Vector3(f - 0.05, QUAY + 4.2, sz * dp * 0.5 - 0.12), Vector3(f + 0.05, QUAY + h, sz * dp * 0.5 + 0.12))
		f += 1.5
	var g := -dp * 0.5 + 1.5
	while g < dp * 0.5:
		for sx: float in [-1.0, 1.0]:
			b.k("t_steel").box(Vector3(sx * w * 0.5 - 0.12, QUAY + 4.2, g - 0.05), Vector3(sx * w * 0.5 + 0.12, QUAY + h, g + 0.05))
		g += 1.5
	b.k("t_kerb").box(Vector3(-w * 0.5 - 0.3, QUAY + h, -dp * 0.5 - 0.3), Vector3(w * 0.5 + 0.3, QUAY + h + 1.4, dp * 0.5 + 0.3))
	b.k("t_steel").box(Vector3(-w * 0.3, QUAY + h + 1.4, -dp * 0.3), Vector3(w * 0.3, QUAY + h + 3.2, dp * 0.3))
	b.xf = Transform3D.IDENTITY


func _bridge(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	var hw := r.hw(0.0)
	b.xf = _frame(r)
	var s := r.length - 3.2
	var deck := QUAY + 0.18
	var half := 3.6
	# the deck rests on the quays and on the island's tail: a shallow arch over each passage
	b.k("t_quay").box(Vector3(-hw - 6.0, deck - 0.36, -s - half), Vector3(hw + ROAD_D, deck, -s + half))
	b.k("t_road").box(Vector3(-hw - 6.0, deck, -s - half + 0.6), Vector3(hw + ROAD_D, deck + 0.04, -s + half - 0.6))
	for sz: float in [-1.0, 1.0]:
		b.k("t_kerb").box(Vector3(-hw - 6.0, deck, sz * half - 0.3 - s), Vector3(hw + ROAD_D, deck + 0.9, sz * half + 0.0 - s))
	# the street on through the souk
	b.k("t_paving").box(Vector3(-hw - 31.0, QUAY - 0.2, -s - half), Vector3(-hw - 6.0, QUAY + 0.0, -s + half))
	var pier_w := maxf(_median_w(s, r.length), 0.3)
	b.k("t_quay").box(Vector3(-pier_w * 0.7, r.water_y(0.0) - 0.6, -s - half + 0.2), Vector3(pier_w * 0.7, deck - 0.3, -s + half - 0.2))
	var c := r.point(s, 0.0)
	ch.colliders.capsule(Vector2(c.x, c.z) - r.dir * (half - 0.4), Vector2(c.x, c.z) + r.dir * (half - 0.4), pier_w * 0.7, 1.0, "wall")
	b.xf = Transform3D.IDENTITY
	var _r := root


# -------------------------------------------------------------- the creek

func _creek(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CREEK]
	var hw := r.hw(0.0)
	var fr := _frame(r)
	b.xf = fr
	var qd := hw + CREEK_BERTH
	for sgn: float in [-1.0, 1.0]:
		b.k("t_quay").box(Vector3(minf(sgn * qd, sgn * (qd + 0.8)), -1.3, -r.length - 4.0), Vector3(maxf(sgn * qd, sgn * (qd + 0.8)), QUAY - 0.06, 0.8))
		b.k("t_cope").box(Vector3(minf(sgn * qd, sgn * (qd + 0.8)) - 0.05, QUAY - 0.06, -r.length - 4.0), Vector3(maxf(sgn * qd, sgn * (qd + 0.8)) + 0.05, QUAY + 0.05, 0.8))
		b.k("t_wet").box(Vector3(minf(sgn * qd, sgn * (qd + 0.8)) - 0.006, -1.3, -r.length - 4.0), Vector3(maxf(sgn * qd, sgn * (qd + 0.8)) + 0.006, 0.35, 0.8))
		# timber fenders down the quay face
		var f := 0.0
		while f < r.length + 3.0:
			b.k("t_timber").box(Vector3(sgn * qd - sgn * 0.1 - 0.08, -0.4, -f - 0.1), Vector3(sgn * qd - sgn * 0.1 + 0.08, QUAY, -f + 0.1))
			f += 2.5
	# the end of the canal: its quay walls round to the creek's
	for sgn: float in [-1.0, 1.0]:
		b.k("t_quay").box(Vector3(minf(sgn * 2.9, sgn * qd), -1.3, -0.2), Vector3(maxf(sgn * 2.9, sgn * qd), QUAY - 0.06, 0.8))
		b.k("t_cope").box(Vector3(minf(sgn * 2.9, sgn * qd), QUAY - 0.06, -0.2), Vector3(maxf(sgn * 2.9, sgn * qd), QUAY + 0.05, 0.8))
	# low old houses with wind towers on the left, warehouses on the right
	var hs := 0.0
	var i := 0
	while hs < r.length + 2.0:
		var w := rng.randf_range(5.0, 8.0)
		var hh := rng.randf_range(4.5, 6.5)
		b.k("t_stucco" if i % 2 == 0 else "t_stucco2").box(Vector3(-qd - 0.8 - 2.5 - 8.0, QUAY - 0.3, -hs - w), Vector3(-qd - 0.8 - 2.5, QUAY + hh, -hs))
		if i % 2 == 1:
			_wind_tower(b, Vector3(-qd - 0.8 - 2.5 - 3.0, QUAY + hh, -hs - w * 0.5), "t_stucco")
		b.k("t_stucco2").box(Vector3(qd + 0.8 + 3.0, QUAY - 0.3, -hs - w), Vector3(qd + 0.8 + 3.0 + 10.0, QUAY + hh + 1.0, -hs))
		for o: float in [1.2, 3.2, 5.2]:
			if o < w - 1.0:
				b.k("t_dark").box(Vector3(-qd - 3.3 - 0.02, QUAY, -hs - o - 1.2), Vector3(-qd - 3.3, QUAY + 2.2, -hs - o))
				b.k("t_dark").box(Vector3(qd + 3.8, QUAY, -hs - o - 1.6), Vector3(qd + 3.82, QUAY + 3.0, -hs - o))
		hs += w
		i += 1
	b.xf = Transform3D.IDENTITY
	# wooden trading boats along the wharves
	var traffic_b: BoatTraffic = ch.traffic
	for spec: Array in [[5.0, -1.0, Color(0.42, 0.28, 0.16)], [16.5, -1.0, Color(0.5, 0.36, 0.2)], [5.5, 1.0, Color(0.38, 0.26, 0.15)], [16.5, 1.0, Color(0.46, 0.32, 0.18)]]:
		var hull := BoatKit.fishing_boat(8.5, spec[2], 60 + int(spec[0]))
		var wl := r.point(spec[0], float(spec[1]) * (hw + CREEK_BERTH * 0.55), 0.0)
		traffic_b.add_moored(hull, wl, atan2(r.dir.x, r.dir.y) + (0.03 if spec[1] > 0 else -0.03), 0.3)
	# the water taxis: open wooden launches crossing back and forth
	for spec2: Array in [[10.75, 0.0], [22.6, 9.0]]:
		var abra := BoatKit.launch(Color(0.48, 0.32, 0.18), Color(0.9, 0.85, 0.72), 70 + int(spec2[0]), true)
		var a := r.point(spec2[0], -(hw + CREEK_BERTH - 1.3), 0.0)
		var c := r.point(spec2[0], hw + CREEK_BERTH - 1.3, 0.0)
		traffic_b.add_shuttle(abra, [a, c], 0.9, 6.0, spec2[1])
	var _r := root


# --------------------------------------------------------------- the water

func _water(root: Node3D) -> void:
	var R := course.reaches
	# the falaj and the canal: clear, green over pale stone
	for i: int in [Chapter2.R_FALAJ, Chapter2.R_CANAL]:
		var r: WaterCourse.Reach = R[i]
		var m := Mats.water(0.4, r.dir * r.speed, Color(0.05, 0.16, 0.14))
		m.set_shader_parameter("wave_tile", 0.5 if i == Chapter2.R_CANAL else 0.3)
		m.set_shader_parameter("wave_strength", 0.3 if i == Chapter2.R_CANAL else 0.6)
		m.set_shader_parameter("absorb", Vector3(2.2, 0.9, 0.9))
		m.set_shader_parameter("streaks", 0.4 if i == Chapter2.R_FALAJ else 0.1)
		ChannelKit.water(root, r, -r.hw(0.0) - 0.05, r.hw(0.0) + 0.05, m, -0.05, r.length + 0.05)
		var nx: WaterCourse.Reach = R[i + 1]
		var wf := HarbourKit.waterfall(root, r.point(r.length, 0.0, 0.0), Vector3(r.dir.x, 0, r.dir.y), r.hw(r.length) * 2.0, r.speed + 0.3, nx.water_y(0.0))
		wf.name = "Step_" + r.name


# ---------------------------------------------------------------- the cars

func _cars(root: Node3D) -> void:
	traffic = CarKit.Traffic.new()
	traffic.name = "Cars"
	root.add_child(traffic)
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_CANAL]
	var hw := r.hw(0.0)
	var fr := _frame(r)
	var rd0 := hw + ROAD_D
	var rd1 := rd0 + ROAD_W
	var cols := [Color(0.94, 0.94, 0.92), Color(0.75, 0.76, 0.78), Color(0.08, 0.08, 0.09), Color(0.85, 0.82, 0.74), Color(0.94, 0.94, 0.92),
		Color(0.4, 0.42, 0.45), Color(0.6, 0.08, 0.06), Color(0.9, 0.9, 0.88), Color(0.15, 0.2, 0.3)]
	var kinds := ["saloon", "suv", "saloon", "pickup", "suv", "saloon"]
	var n := 0
	# two lanes each way along the canal; they turn in from and out to the tower district
	for lane: Array in [[rd0 + 1.75, 1.0], [rd0 + 4.75, 1.0], [rd1 - 1.75, -1.0], [rd1 - 4.75, -1.0]]:
		var ld: float = lane[0]
		var pts: Array = []
		for sp: Vector2 in [Vector2(rd1 + 22.0, -22.0), Vector2(ld, -14.0), Vector2(ld, r.length + 14.0), Vector2(rd1 + 22.0, r.length + 22.0)]:
			pts.append(fr * Vector3(sp.x, QUAY - 0.02, -sp.y))
		if lane[1] < 0.0:
			pts.reverse()
		var cars: Array = []
		for k in 3:
			cars.append(CarKit.car(kinds[n % kinds.size()], cols[n % cols.size()], n))
			n += 1
		traffic.add_lane(pts, rng.randf_range(7.0, 10.0), cars, 22.0)
	# and across the bridge
	var bs := r.length - 3.2
	for dir: float in [1.0, -1.0]:
		var pts2: Array = []
		for sp2: Vector3 in [Vector3(rd1 + 22.0, QUAY - 0.02, 0), Vector3(hw + ROAD_D + 1.5, QUAY - 0.02, 0), Vector3(hw + ROAD_D - 0.6, QUAY + 0.22, 0),
				Vector3(-hw - 5.4, QUAY + 0.22, 0), Vector3(-hw - 7.5, QUAY - 0.02, 0), Vector3(-hw - 30.0, QUAY - 0.02, 0)]:
			pts2.append(fr * Vector3(sp2.x, sp2.y, -(bs + dir * 1.6)))
		if dir < 0.0:
			pts2.reverse()
		var cars2: Array = [CarKit.car(kinds[n % kinds.size()], cols[n % cols.size()], n), CarKit.car(kinds[(n + 1) % kinds.size()], cols[(n + 1) % cols.size()], n + 1)]
		n += 2
		traffic.add_lane(pts2, 6.0, cars2, 30.0)
