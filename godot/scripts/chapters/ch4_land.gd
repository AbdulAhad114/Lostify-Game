class_name Ch4Land
extends RefCounted
## Chapter 4's valley, top to bottom: a reservoir in green hills held back
## by a concrete dam, the outfall channel under the valley road, the water
## meadows (willows, buttercups, picnics on the bank), the old stone mill on
## its island, a limestone gorge with rapids and a rock pillar, the Needle's
## Eye, and the river town at the bottom: stone quays, bridges, bunting,
## lanterns and the crowd.

const RECT := Rect2(-44.0, -206.0, 172.0, 236.0)
const QUAY_T := 0.45           # town quay walls: thickness

var ch: Chapter4
var course: WaterCourse
var rng := RandomNumberGenerator.new()
var n_hills := FastNoiseLite.new()
var n_detail := FastNoiseLite.new()
var _edge := {}
var _all: Array = []


static func build(chapter: Chapter4, b: WorldBuilder, world: Node3D) -> void:
	var land := Ch4Land.new()
	land.ch = chapter
	land.course = chapter.course
	land._build(b, world)


func _build(b: WorldBuilder, world: Node3D) -> void:
	rng.seed = 4404
	n_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_hills.frequency = 0.016
	n_hills.fractal_octaves = 3
	n_hills.seed = 71
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.frequency = 0.06
	n_detail.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_detail.fractal_octaves = 4
	n_detail.seed = 73
	for i in course.reaches.size():
		if i != Chapter4.R4_RES:
			_all.append(i)
	var root := Node3D.new()
	root.name = "Land4"
	world.add_child(root)
	var t0 := Time.get_ticks_msec()
	# summer grass; the "snow" layer is the town's cobbles, laid wherever paint says
	var mat := TerrainKit.material({"grass": "grass_rock", "rock": "rock", "snow": "cobble", "sand": "soil", "floor": "forest_floor"},
		{"snow_line": -20.0, "snow_fade": 0.5, "rock_slope": 0.42, "grass_tile": 8.0, "rock_tile": 6.0, "sand_tile": 4.0, "snow_tile": 2.5,
		"grass_tint": Color(0.78, 0.95, 0.55), "rock_tint": Color(0.58, 0.64, 0.72), "sand_tint": Color(0.85, 0.78, 0.66)})
	TerrainKit.build(root, RECT, {"height": height, "paint": paint, "spacing": spacing, "min_y": 0.0}, mat, 16.0, 4, "Land4")
	print("  land4: terrain %d ms" % (Time.get_ticks_msec() - t0))
	_edge.clear()
	b.define("c4_conc", Mats.pbr("concrete", 1.2, {"wetness": 0.3, "streaks": 0.7, "tint": Color(0.86, 0.85, 0.82)}))
	b.define("c4_stone", Mats.pbr("stone_wall", 1.2, {"wetness": 0.3, "streaks": 0.3, "tint": Color(0.92, 0.86, 0.74)}))
	b.define("c4_cope", Mats.pbr("concrete", 1.0, {"wetness": 0.1, "tint": Color(0.95, 0.92, 0.86)}))
	b.define("c4_timber", Mats.pbr("wood", 1.0, {"wetness": 0.3, "tint": Color(0.6, 0.5, 0.4)}))
	b.define("c4_road", Mats.pbr("asphalt", 1.5, {"wetness": 0.0}))
	b.define("c4_roof", Mats.pbr("roof", 1.0, {"wetness": 0.0, "tint": Color(0.7, 0.55, 0.5)}))
	b.define("c4_paint", Mats.pbr("metal", 1.0, {"wetness": 0.0, "tint": Color(0.18, 0.3, 0.24)}))
	_water(root)
	_dam(b, root)
	TunnelKit.build(root, course.reaches[Chapter4.R4_TAIL], Chapter4.TAIL_TUNNEL[0], Chapter4.TAIL_TUNNEL[1], 1.75, 1.85, "concrete", ch.colliders, true)
	_road(b, root)
	_mill(b, root)
	_gorge(root)
	TunnelKit.build(root, course.reaches[Chapter4.R4_GORGE], Chapter4.NEEDLE[0], Chapter4.NEEDLE[1], 1.9, 2.3, "rock", ch.colliders, true)
	_town(b, root)
	_trees(root)
	_flowers(root)
	_people(root)
	_jetty(b, root)
	var res: WaterCourse.Reach = course.reaches[Chapter4.R4_RES]
	var row := BoatKit.rowing_boat(Color(0.2, 0.36, 0.3), Color(0.92, 0.88, 0.76), 63, true)
	ch.traffic.add_shuttle(row, [res.point(-6.0, 8.0, 0.0), res.point(16.0, 7.5, 0.0)], 0.45, 7.0, 4.0)
	var row2 := BoatKit.rowing_boat(Color(0.85, 0.82, 0.7), Color(0.4, 0.2, 0.1), 64, true)
	ch.traffic.add_shuttle(row2, [res.point(15.0, -8.0, 0.0), res.point(-4.0, -9.5, 0.0)], 0.4, 8.0, 10.0)
	b.xf = Transform3D.IDENTITY
	b.flush(root)
	print("  land4: all %d ms" % (Time.get_ticks_msec() - t0))


# ------------------------------------------------------------ the shape

## Half width of the reservoir's water at s along it: a lake in a bowl of
## hills, narrowing to the spillway between concrete walls.
func _lake_w(s: float, side: float) -> float:
	var r: WaterCourse.Reach = course.reaches[Chapter4.R4_RES]
	var w := 13.0 + 3.0 * sin(s * 0.18 + side * 1.3)
	return lerpf(w, r.hw(r.length) + 0.1, smoothstep(14.0, 27.5, s))


## Vector4(edge (negative in the water), water y, d, reach idx) of the
## nearest water.
func near(x: float, z: float) -> Vector4:
	var best := TerrainKit.near_course(course, _all, x, z)
	if z > Chapter4.DAM_Z - 0.2:
		var r: WaterCourse.Reach = course.reaches[Chapter4.R4_RES]
		var q := Vector2(x, z) - r.a
		var s := q.dot(r.dir)
		var d := q.dot(r.right)
		var sc := clampf(s, -16.0, r.length)
		var lat := absf(d) - _lake_w(sc, signf(d) if d != 0.0 else 1.0)
		var past := absf(s - sc)
		var e := lat
		if past > 0.0 and s < sc:
			e = sqrt(past * past + maxf(lat, 0.0) * maxf(lat, 0.0)) if lat > 0.0 else past
		if e < best.x or z > Chapter4.DAM_Z + 0.6:
			best = Vector4(e, Chapter4.WY_RES, d, float(Chapter4.R4_RES))
	return best


func _zone_town(x: float) -> float:
	return smoothstep(28.0, 40.0, x)


## The land before the water is cut in: green hills, higher round the
## reservoir and the gorge, falling to the town's plain.
func _land(x: float, z: float, wy: float, edge: float) -> float:
	var hills := 4.0 + 9.0 * (n_hills.get_noise_2d(x, z) * 0.5 + 0.5)
	var rough := n_detail.get_noise_2d(x, z) * 0.5 + 0.5
	# the valley sides climb away from the river
	var h := wy + 0.3 + maxf(edge, 0.0) * 0.12 + smoothstep(6.0, 45.0, edge) * (hills + rough * 2.0)
	# round the reservoir: a bowl of steeper hills, high enough to hold the water
	var bowl := smoothstep(-40.0, -26.0, z)
	h = lerpf(h, maxf(h, Chapter4.WY_RES + 1.2 + smoothstep(2.0, 24.0, edge) * (8.0 + hills)), bowl)
	# the town's plain: level, just above the quays
	var tw := _zone_town(x) * smoothstep(-150.0, -165.0, z)
	return lerpf(h, 1.35 + Chapter4.QUAY4 + 0.1 * (n_hills.get_noise_2d(x * 4.0, z * 4.0)) + smoothstep(30.0, 60.0, edge) * hills * 0.4, tw)


func height(x: float, z: float) -> float:
	var nc := near(x, z)
	var edge := nc.x
	var wy := nc.y
	var i := int(nc.w)
	_edge[Vector2(x, z)] = edge
	var land := _land(x, z, wy, edge)
	# hills over the tunnels: the road embankment and the Needle's crag
	land = maxf(land, _over_tunnel(x, z, Chapter4.R4_TAIL, Chapter4.TAIL_TUNNEL, 2.35, 9.0))
	land = maxf(land, _over_tunnel(x, z, Chapter4.R4_GORGE, Chapter4.NEEDLE, 4.6, 6.0))
	# the dam is an earth bank, grassed over: its crest level with the
	# spillway's parapets, its downstream face falling to the valley
	var dz := z - Chapter4.DAM_Z
	if dz > -14.0 and dz < 3.0 and edge > 0.35:
		var crest := Chapter4.WY_RES + 0.7
		var emb := crest - maxf(-dz - 1.0, 0.0) * 0.42
		emb = maxf(emb, -99.0)
		var g := height_raw(land, wy, edge, i, x, z)
		return lerpf(g, maxf(g, emb), smoothstep(0.35, 1.3, edge) * smoothstep(3.0, 1.0, dz))
	return height_raw(land, wy, edge, i, x, z)


func height_raw(land: float, wy: float, edge: float, i: int, x: float, z: float) -> float:
	var _xz := Vector2(x, z)
	match i:
		Chapter4.R4_RES:
			return TerrainKit.carve(land, wy, edge, 1.2, 0.35)
		Chapter4.R4_TAIL:
			# the stilling basin's concrete sides, then grass banks
			return TerrainKit.carve(land, wy, edge, 0.5, 0.4)
		Chapter4.R4_MEAD, Chapter4.R4_BEND:
			# low banks: the meadow floods in winter
			return TerrainKit.carve(lerpf(wy + 0.15 + maxf(edge, 0.0) * 0.08, land, smoothstep(3.0, 30.0, edge)), wy, edge, 0.35, 0.3)
		Chapter4.R4_MILL:
			var r: WaterCourse.Reach = course.reaches[Chapter4.R4_MILL]
			var q := Vector2(x, z) - r.a
			var g := TerrainKit.carve(lerpf(wy + 0.3 + maxf(edge, 0.0) * 0.1, land, smoothstep(4.0, 30.0, edge)), wy, edge, 0.4, 0.5)
			return maxf(g, _island_h(q.dot(r.dir), q.dot(r.right), wy))
		Chapter4.R4_GORGE:
			# limestone walls straight up out of the water
			var cliff := wy + minf(maxf(edge, 0.0) * 5.0, 7.5 + rough_at(x, z) * 2.5)
			return TerrainKit.carve(maxf(cliff, land), wy, edge, 0.35, 4.0)
		Chapter4.R4_TOWN, Chapter4.R4_FIN:
			# quay walls: keep the ground down until it's behind them
			if edge < QUAY_T:
				return wy - 0.6
			return maxf(land, wy + Chapter4.QUAY4)
	return land


func rough_at(x: float, z: float) -> float:
	return n_detail.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5


func _over_tunnel(x: float, z: float, idx: int, span: Array, rise: float, wide: float) -> float:
	var tr: WaterCourse.Reach = course.reaches[idx]
	var q := Vector2(x, z) - tr.a
	var ts := q.dot(tr.dir)
	var hill := smoothstep(float(span[0]) - 3.0, float(span[0]) + 0.3, ts) * (1.0 - smoothstep(float(span[1]) - 0.3, float(span[1]) + 3.0, ts))
	hill *= smoothstep(1.7, 2.6, absf(q.dot(tr.right))) * (1.0 - smoothstep(wide, wide + 14.0, absf(q.dot(tr.right))))
	if hill <= 0.0:
		return -99.0
	return tr.water_y(ts) + rise * hill + n_detail.get_noise_2d(x * 2.0, z * 2.0) * 0.3 * hill


## The mill island: a long low lens of grass between the race and the weir.
func _island_h(s: float, d: float, wy: float) -> float:
	var u := (s - 15.5) / 13.0
	var v := d / 0.95
	var r := u * u + v * v
	if r >= 1.25:
		return -99.0
	return lerpf(wy + 0.35, wy - 0.5, smoothstep(0.55, 1.25, r))


func paint(x: float, z: float, h: float, _slope: float) -> Color:
	var edge: float = _edge.get(Vector2(x, z), 99.0)
	var wet := 1.0 - smoothstep(0.0, 0.5, edge)
	# trodden earth along the banks where people stand to watch
	var path := (1.0 - smoothstep(0.6, 1.6, absf(edge - 2.2))) * smoothstep(-40.0, -60.0, z) * (1.0 - _zone_town(x))
	path *= smoothstep(-0.2, 0.2, n_hills.get_noise_2d(x * 3.0, z * 3.0))
	# cobbles over the town
	var town := _zone_town(x) * smoothstep(-152.0, -166.0, z) * (1.0 if h > 1.35 + Chapter4.QUAY4 - 0.3 else 0.0)
	# leaf litter under the woods on the higher slopes
	var fl := smoothstep(0.1, 0.4, n_hills.get_noise_2d(x * 2.0 + 40.0, z * 2.0)) * smoothstep(8.0, 20.0, edge) * (1.0 - town)
	return Color(path, town, wet, fl)


func spacing(cx: float, cz: float, half: float) -> float:
	var nc := near(cx, cz)
	var d := nc.x - half * 1.42
	if d < 3.0:
		return 0.5
	if d < 12.0:
		return 1.0
	if d < 35.0:
		return 2.0
	if d < 80.0:
		return 4.0
	return 8.0


# ------------------------------------------------------------ the water

func _water(root: Node3D) -> void:
	var R := course.reaches
	# the reservoir: deep, still, the hills in it
	var res: WaterCourse.Reach = R[Chapter4.R4_RES]
	var lake := Mats.water(0.0, Vector2(0.0, -0.03), Color(0.04, 0.09, 0.1))
	lake.set_shader_parameter("wave_tile", 0.8)
	lake.set_shader_parameter("wave_strength", 0.3)
	lake.set_shader_parameter("absorb", Vector3(3.0, 1.4, 1.1))
	var s := -18.0
	while s < res.length - 0.01:
		var s2 := minf(s + 2.0, res.length)
		ChannelKit.water(root, res, -_lake_w(maxf(s, -16.0), -1.0) - 0.6, _lake_w(maxf(s, -16.0), 1.0) + 0.6, lake, s, s2,
			-_lake_w(s2, -1.0) - 0.6, _lake_w(s2, 1.0) + 0.6)
		s = s2
	# the river: clear and green-brown, quick in the gorge
	for i: int in _all:
		var r: WaterCourse.Reach = R[i]
		var m := Mats.water(0.0, r.dir * r.speed * 1.5, Color(0.1, 0.12, 0.08))
		var fast := i == Chapter4.R4_GORGE or i == Chapter4.R4_TAIL
		m.set_shader_parameter("wave_tile", 0.4 if fast else 0.6)
		m.set_shader_parameter("wave_strength", 0.85 if fast else 0.45)
		m.set_shader_parameter("streaks", 0.8 if fast else 0.35)
		m.set_shader_parameter("absorb", Vector3(4.5, 2.2, 2.0))
		var wide := 0.8
		if i == Chapter4.R4_MEAD or i == Chapter4.R4_MILL:
			wide = 1.6
		ChannelKit.water(root, r, -r.hw(0.0) - wide, r.hw(0.0) + wide, m, -0.05 if i != Chapter4.R4_TAIL else 0.0, r.length + 0.05,
			-r.hw(r.length) - wide, r.hw(r.length) + wide)
	# the spillway: a sheet of water off the lip into the basin
	var lip := res.point(res.length, 0.0, 0.0)
	var wf := HarbourKit.waterfall(root, lip, Vector3(res.dir.x, 0, res.dir.y), res.hw(res.length) * 2.0 + 0.2, 0.9, R[Chapter4.R4_TAIL].water_y(0.0))
	wf.name = "Spillway"
	_spray(root, R[Chapter4.R4_TAIL].point(0.6, 0.0, 0.05), 2.0, 160)
	# white water: the weir and the rapids
	var ml: WaterCourse.Reach = R[Chapter4.R4_MILL]
	_spray(root, ml.point(Chapter4.WEIR[0] + 0.3, 1.75, 0.03), 0.8, 70)
	var gg: WaterCourse.Reach = R[Chapter4.R4_GORGE]
	for rk: Array in Chapter4.GORGE_ROCKS:
		_spray(root, gg.point(float(rk[0]) - 0.25, float(rk[1]), 0.02), 0.25, 18)


## Spray and foam where the water breaks.
func _spray(root: Node3D, at: Vector3, size: float, amount: int) -> void:
	var sp := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(size * 0.5, 0.02, size * 0.25)
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, -4.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	sp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Props.round_tex()
	m.albedo_color = Color(1, 1, 1, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	sp.draw_pass_1 = q
	sp.amount = amount
	sp.lifetime = 0.7
	sp.position = at
	sp.visibility_aabb = AABB(Vector3(-size, -0.5, -size), Vector3(size * 2.0, 2.0, size * 2.0))
	root.add_child(sp)


# -------------------------------------------------------------- the dam

func _dam(b: WorldBuilder, root: Node3D) -> void:
	var res: WaterCourse.Reach = course.reaches[Chapter4.R4_RES]
	var tl: WaterCourse.Reach = course.reaches[Chapter4.R4_TAIL]
	var lip_w := res.hw(res.length) + 0.1
	var top := Chapter4.WY_RES + 0.7
	var z := Chapter4.DAM_Z
	var base := tl.water_y(0.0) - 0.6
	b.xf = Transform3D.IDENTITY
	# the dam wall either side of the spillway, its downstream face battered
	for side: float in [-1.0, 1.0]:
		# the spillway's training walls, down to the basin, their tops
		# following the bank
		var wx := side * (lip_w + 0.2)
		b.k("c4_conc").box(Vector3(wx - 0.18, base, z - 0.6), Vector3(wx + 0.18, top, z + 4.0))
		b.k("c4_conc").face([Vector3(wx - side * 0.18, base, z - 9.0), Vector3(wx - side * 0.18, base, z - 0.6), Vector3(wx - side * 0.18, top, z - 0.6), Vector3(wx - side * 0.18, tl.water_y(0.0) + 0.4, z - 9.0)], Vector3(-side, 0, 0))
		b.k("c4_cope").box(Vector3(wx - 0.22, top, z - 0.6), Vector3(wx + 0.22, top + 0.12, z + 4.0))
		var a := res.point(res.length - 4.0, side * lip_w, 0.0)
		var c := tl.point(3.5, side * lip_w, 0.0)
		ch.colliders.capsule(Vector2(a.x, a.z), Vector2(c.x, c.z), 0.05, 1.0, "wall")
	# the spillway sill the water slides over, and the stepped chute below
	b.k("c4_conc").box(Vector3(-lip_w, base, z - 0.1), Vector3(lip_w, Chapter4.WY_RES - 0.06, z + 1.2))
	var steps := 6
	for k in steps:
		var t := float(k) / steps
		var y := lerpf(Chapter4.WY_RES - 0.06, tl.water_y(0.0) - 0.1, t + 1.0 / steps)
		b.k("c4_conc").box(Vector3(-lip_w, base, z - 0.1 - (t + 1.0 / steps) * 2.2), Vector3(lip_w, y, z - 0.1 - t * 2.2))
	# a footbridge over the spillway, the crest road's railings either side
	b.k("c4_cope").box(Vector3(-lip_w - 0.4, top - 0.05, z + 0.1), Vector3(lip_w + 0.4, top + 0.12, z + 0.75))
	b.xf = Transform3D.IDENTITY
	var rail := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var zz := z + (0.15 if side < 0.0 else 0.7)
		rail.cylinder(Vector3(-lip_w - 0.4, top + 0.95, zz), Vector3(lip_w + 0.4, top + 0.95, zz), 0.025, 6, Color(0.2, 0.32, 0.25))
		var x := -lip_w - 0.4
		while x <= lip_w + 0.41:
			rail.cylinder(Vector3(x, top + 0.12, zz), Vector3(x, top + 0.95, zz), 0.02, 5, Color(0.2, 0.32, 0.25))
			x += 0.6
	var rmi := MeshInstance3D.new()
	rmi.mesh = rail.build()
	var rm := StandardMaterial3D.new()
	rm.vertex_color_use_as_albedo = true
	rm.metallic = 0.6
	rm.roughness = 0.4
	rmi.material_override = rm
	root.add_child(rmi)
	# the valve house on the crest, by the left abutment
	b.k("c4_stone").box(Vector3(-9.0, top, z - 0.1), Vector3(-6.0, top + 2.6, z + 2.4))
	b.k("c4_roof").face([Vector3(-9.2, top + 2.6, z - 0.3), Vector3(-5.8, top + 2.6, z - 0.3), Vector3(-5.8, top + 3.5, z + 1.15), Vector3(-9.2, top + 3.5, z + 1.15)], Vector3(0, 1, -0.6).normalized())
	b.k("c4_roof").face([Vector3(-5.8, top + 2.6, z + 2.6), Vector3(-9.2, top + 2.6, z + 2.6), Vector3(-9.2, top + 3.5, z + 1.15), Vector3(-5.8, top + 3.5, z + 1.15)], Vector3(0, 1, 0.6).normalized())


## The valley road crossing the outfall on its embankment.
func _road(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter4.R4_TAIL]
	var mid := (float(Chapter4.TAIL_TUNNEL[0]) + float(Chapter4.TAIL_TUNNEL[1])) * 0.5
	var c := r.point(mid, 0.0, 0.0)
	var y := r.water_y(mid) + 2.35
	var yaw := atan2(r.dir.x, r.dir.y)
	b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, y, c.z))
	b.k("c4_road").box(Vector3(-16.0, -0.3, -2.2), Vector3(16.0, 0.04, 2.2))
	# low parapets over the culvert mouths
	for e: float in [-1.0, 1.0]:
		b.k("c4_stone").box(Vector3(-3.0, 0.0, e * 3.5 - 0.15), Vector3(3.0, 0.55, e * 3.5 + 0.15))
	b.xf = Transform3D.IDENTITY
	# a car parked on the road to watch the race go under
	var car := CarKit.car("saloon", Color(0.75, 0.12, 0.1), 4)
	root.add_child(car)
	var cp := c + Vector3(r.right.x, 0, r.right.y) * 0.0 + Vector3(r.dir.x, 0, r.dir.y) * 1.0
	car.position = Vector3(cp.x, y + 0.04, cp.z) + Vector3(-r.dir.y, 0, r.dir.x) * -5.5
	car.rotation.y = yaw + PI * 0.5


# ------------------------------------------------------------- the mill

func _mill(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter4.R4_MILL]
	var yaw := atan2(r.dir.x, r.dir.y)
	var s0: float = Chapter4.MILL_HOUSE[0]
	var s1: float = Chapter4.MILL_HOUSE[1]
	var wy := r.water_y((s0 + s1) * 0.5)
	var c := r.point((s0 + s1) * 0.5, -1.75, 0.0)
	# its local frame: x across (right), z along the river
	var basis := Basis(Vector3.UP, yaw + PI)
	b.xf = Transform3D(basis, Vector3(c.x, 0.0, c.z))
	var half := (s1 - s0) * 0.5
	var floor_y := wy + 2.0
	# the walls stand on the race's banks: piers either side of the race
	for side: float in [-1.0, 1.0]:
		var x0 := side * 0.95
		var x1 := side * 1.6 if side > 0.0 else side * 3.4
		b.k("c4_stone").box(Vector3(minf(x0, x1), wy - 0.8, -half), Vector3(maxf(x0, x1), floor_y + 4.2, half))
	# arched floor over the race
	b.k("c4_stone").box(Vector3(-0.95, floor_y, -half), Vector3(0.95, floor_y + 4.2, half))
	b.k("c4_timber").box(Vector3(-0.95, floor_y - 0.12, -half - 0.05), Vector3(0.95, floor_y, half + 0.05))
	# the roof
	var rt := floor_y + 4.2
	b.k("c4_roof").face([Vector3(-3.6, rt, -half - 0.3), Vector3(-3.6, rt, half + 0.3), Vector3(-0.9, rt + 2.0, half + 0.3), Vector3(-0.9, rt + 2.0, -half - 0.3)], Vector3(-1, 1.3, 0).normalized())
	b.k("c4_roof").face([Vector3(1.8, rt, half + 0.3), Vector3(1.8, rt, -half - 0.3), Vector3(-0.9, rt + 2.0, -half - 0.3), Vector3(-0.9, rt + 2.0, half + 0.3)], Vector3(1, 1.3, 0).normalized())
	for e: float in [-1.0, 1.0]:
		b.k("c4_stone").face([Vector3(-3.4, rt, e * half), Vector3(1.6, rt, e * half), Vector3(-0.9, rt + 2.0, e * half)], Vector3(0, 0, e))
	# windows: dark panes in pale stone frames
	for wz: float in [-half * 0.5, 0.0, half * 0.5]:
		for wy2: float in [floor_y + 0.9, floor_y + 2.7]:
			b.k("c4_paint").box(Vector3(-3.45, wy2, wz - 0.35), Vector3(-3.38, wy2 + 0.9, wz + 0.35))
			b.k("c4_paint").box(Vector3(1.6, wy2, wz - 0.35), Vector3(1.67, wy2 + 0.9, wz + 0.35))
	b.xf = Transform3D.IDENTITY
	# the race under the mill: walls the boat bumps, dark inside
	for d: float in [-2.55, -0.95]:
		var a := r.point(s0 - 0.5, d, 0.0)
		var bb := r.point(s1 + 0.5, d, 0.0)
		ch.colliders.capsule(Vector2(a.x, a.z), Vector2(bb.x, bb.z), 0.06, 1.0, "wall")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.55)
	l.light_energy = 0.5
	l.omni_range = 4.0
	l.position = r.point((s0 + s1) * 0.5, -1.75, 1.2)
	root.add_child(l)
	# the island: colliders all along, so the two ways stay apart
	var ia := r.point(3.0, 0.0, 0.0)
	var ib := r.point(28.0, 0.0, 0.0)
	ch.colliders.capsule(Vector2(ia.x, ia.z), Vector2(ib.x, ib.z), 0.8, 1.0, "rock")
	# the wheel: an undershot wheel on the island side of the tail race
	_wheel(root, r.point(s1 + 1.2, -0.55, 0.0), yaw)
	# the weir: a line of dressed stone the water pours over, on the right
	b.xf = Transform3D(Basis(Vector3.UP, yaw), r.point(float(Chapter4.WEIR[0]), 1.75, 0.0))
	b.k("c4_stone").box(Vector3(-0.85, -0.5, -0.25), Vector3(0.85, -0.035, 0.25))
	b.xf = Transform3D.IDENTITY
	# a few stepping stones below it, for the paper boat to dodge
	for spec: Array in [[16.0, 1.3], [17.2, 2.1], [18.3, 1.5]]:
		var p := r.point(spec[0], spec[1], 0.0)
		var rk := Scans.make("boulder_01", 0.11)
		root.add_child(rk)
		rk.position = p + Vector3(0, -0.06, 0)
		rk.rotation.y = rng.randf() * TAU
		ch.colliders.circle(Vector2(p.x, p.z), 0.13, 1.0, "rock")
	# a punt tied up below the mill
	var punt := BoatKit.rowing_boat(Color(0.25, 0.3, 0.22), Color(0.8, 0.75, 0.62), 41, false)
	root.add_child(punt)
	var pp := r.point(26.0, -2.4, 0.0)
	punt.position = pp
	punt.rotation.y = yaw + 0.15
	punt.scale = Vector3.ONE * 0.8


func _wheel(root: Node3D, at: Vector3, yaw: float) -> void:
	var w := Node3D.new()
	w.name = "MillWheel"
	root.add_child(w)
	w.position = at + Vector3(0, 0.75, 0)
	w.rotation.y = yaw + PI * 0.5
	var k := MeshKit.new()
	var rad := 1.0
	var n := 12
	for side: float in [-0.22, 0.22]:
		for i in 24:
			var a0 := TAU * i / 24.0
			var a1 := TAU * (i + 1) / 24.0
			k.cylinder(Vector3(side, sin(a0) * rad, cos(a0) * rad), Vector3(side, sin(a1) * rad, cos(a1) * rad), 0.04, 5, Color(0.36, 0.28, 0.2))
		for i in n:
			var a := TAU * i / n
			k.cylinder(Vector3(side, 0, 0), Vector3(side, sin(a) * rad, cos(a) * rad), 0.03, 5, Color(0.36, 0.28, 0.2))
	for i in n:
		var a := TAU * i / n + 0.1
		var p := Vector3(0, sin(a), cos(a))
		var t := Vector3(0, cos(a), -sin(a))
		k.face([Vector3(-0.24, 0, 0) + p * (rad + 0.02), Vector3(0.24, 0, 0) + p * (rad + 0.02), Vector3(0.24, 0, 0) + p * (rad - 0.3), Vector3(-0.24, 0, 0) + p * (rad - 0.3)], t, Color(0.42, 0.33, 0.24))
	k.cylinder(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 0.08, 8, Color(0.2, 0.2, 0.22))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	mi.material_override = m
	w.add_child(mi)
	ch._wheel = w
	_spray(root, at + Vector3(0, 0.02, 0), 0.5, 30)


# ------------------------------------------------------------ the gorge

func _gorge(root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter4.R4_GORGE]
	var rock := Mats.pbr("rock", 0.8, {"wetness": 0.5, "streaks": 0.5, "tint": Color(0.62, 0.66, 0.72)})
	# rapids: boulders in the stream
	for rk: Array in Chapter4.GORGE_ROCKS:
		var p := r.point(rk[0], rk[1], 0.0)
		var size: float = rk[2]
		var mi := MeshInstance3D.new()
		mi.mesh = MeshKit.rock_mesh(int(float(rk[0]) * 10.0))
		mi.material_override = rock
		mi.scale = Vector3(size * 1.3, size * 0.9, size * 1.1)
		mi.position = p + Vector3(0, -size * 0.25, 0)
		mi.rotation.y = rng.randf() * TAU
		root.add_child(mi)
		ch.colliders.circle(Vector2(p.x, p.z), size * 1.05, 1.0, "rock")
	# the pillar: a fin of limestone that splits the river in two
	var s0: float = Chapter4.PILLAR[0]
	var s1: float = Chapter4.PILLAR[1]
	var pd: float = Chapter4.PILLAR[2]
	var phw: float = Chapter4.PILLAR[3]
	var k := 0
	var s := s0 + phw
	while s < s1 - phw + 0.01:
		var p := r.point(s, pd, 0.0)
		var tall := 1.4 + 1.2 * smoothstep(0.0, 3.0, minf(s - s0, s1 - s)) + 0.6 * sin(float(k) * 1.7)
		var y := -0.3
		var j := 0
		while y < tall:
			var mi := MeshInstance3D.new()
			mi.mesh = MeshKit.rock_mesh(300 + k * 7 + j)
			mi.material_override = rock
			var sz := lerpf(0.42, 0.3, y / maxf(tall, 0.1)) * rng.randf_range(0.85, 1.15)
			mi.scale = Vector3(sz * 1.05, sz * 0.9, sz * 1.5)
			mi.position = p + Vector3(0, y, 0) + Vector3(r.right.x, 0, r.right.y) * rng.randf_range(-0.05, 0.05)
			mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), atan2(r.dir.x, r.dir.y) + rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.2))
			root.add_child(mi)
			y += sz * 0.75
			j += 1
		s += 0.8
		k += 1
	var a := r.point(s0 + phw, pd, 0.0)
	var b2 := r.point(s1 - phw, pd, 0.0)
	ch.colliders.capsule(Vector2(a.x, a.z), Vector2(b2.x, b2.z), phw, 1.0, "rock")
	# the cliffs: the boat can't climb them
	for side: float in [-1.0, 1.0]:
		var ca := r.point(0.0, side * (r.hw(0.0) + 0.05), 0.0)
		var cb := r.point(r.length, side * (r.hw(r.length) + 0.05), 0.0)
		ch.colliders.capsule(Vector2(ca.x, ca.z), Vector2(cb.x, cb.z), 0.05, 1.0, "wall")
	# ferns and moss on the shady walls
	for i in 14:
		var fs := rng.randf_range(2.0, r.length - 2.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var fp := r.point(fs, side * (r.hw(fs) + 0.35), 0.0)
		var fern := Scans.make("fern_02", rng.randf_range(0.5, 0.8), false)
		root.add_child(fern)
		fern.position = Vector3(fp.x, height(fp.x, fp.z) - 0.05, fp.z)
		fern.rotation.y = rng.randf() * TAU


# ------------------------------------------------------------- the town

func _town(b: WorldBuilder, root: Node3D) -> void:
	var tw: WaterCourse.Reach = course.reaches[Chapter4.R4_TOWN]
	var fn: WaterCourse.Reach = course.reaches[Chapter4.R4_FIN]
	var zc := tw.a.y
	var wy := tw.water_y(0.0)
	var top := wy + Chapter4.QUAY4
	var x0 := tw.a.x - 1.0
	var x1 := fn.b.x + 6.0
	# quay walls both sides, the coping just above the walk
	for side: float in [-1.0, 1.0]:
		var e := tw.hw(0.0) + 0.05 if side < 0.0 else tw.hw(0.0) + 0.05
		var zw := zc + side * (e + QUAY_T * 0.5)
		b.k("c4_stone").box(Vector3(x0, wy - 1.0, zw - QUAY_T * 0.5), Vector3(x1, top - 0.06, zw + QUAY_T * 0.5))
		b.k("c4_cope").box(Vector3(x0, top - 0.06, zw - QUAY_T * 0.5 - 0.05), Vector3(x1, top + 0.08, zw + QUAY_T * 0.5 + 0.05))
		var ca := Vector2(x0, zc + side * e)
		var cb := Vector2(x1, zc + side * e)
		ch.colliders.capsule(ca, cb, 0.05, 1.0, "wall")
	# houses along both quays, a walk in front of them
	var walk := 2.2
	ch._town_row(b, root, x0 + 2.0, Chapter4.BRIDGES4[0] - 2.0, zc - (tw.hw(0.0) + walk), -1.0, top)
	ch._town_row(b, root, Chapter4.BRIDGES4[0] + 2.0, Chapter4.BRIDGES4[1] - 2.0, zc - (tw.hw(0.0) + walk), -1.0, top)
	ch._town_row(b, root, Chapter4.BRIDGES4[1] + 2.0, fn.a.x + 2.0, zc - (tw.hw(0.0) + walk), -1.0, top)
	ch._town_row(b, root, x0 + 4.0, Chapter4.BRIDGES4[0] - 2.0, zc + (tw.hw(0.0) + walk), 1.0, top)
	ch._town_row(b, root, Chapter4.BRIDGES4[0] + 2.0, Chapter4.BRIDGES4[1] - 2.0, zc + (tw.hw(0.0) + walk), 1.0, top)
	ch._town_row(b, root, Chapter4.BRIDGES4[1] + 2.0, fn.a.x + 2.0, zc + (tw.hw(0.0) + walk), 1.0, top)
	# bridges: two footbridges and the Regatta Bridge at the finish
	var span := tw.hw(0.0) + 0.05
	for bx: float in Chapter4.BRIDGES4:
		TownKit.footbridge(b, bx, zc + span + 0.2, zc - span - 0.2, wy + 0.2, wy + 1.3, top + 0.15, 2.2)
	var fx := fn.a.x + Chapter4.FINISH_S
	TownKit.footbridge(b, fx, zc + span + 0.2, zc - span - 0.2, wy + 0.2, wy + 1.3, top + 0.15, 3.0)
	b.xf = Transform3D.IDENTITY
	_finish_banner(root, fx, zc, span, top)
	# bunting across the river between the lamp posts
	var x := tw.a.x + 6.0
	while x < fn.b.x:
		if absf(x - Chapter4.BRIDGES4[0]) > 2.5 and absf(x - Chapter4.BRIDGES4[1]) > 2.5 and absf(x - fx) > 3.0:
			TownKit.bunting(root, Vector3(x, top + 3.3, zc + span + 1.2), Vector3(x + 1.5, top + 3.3, zc - span - 1.2), 0.5, rng)
		x += 7.0
	# lanterns on posts along the quay edges, lit as the sun goes down
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.55, 0.25)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.5, 0.2)
	lmat.emission_energy_multiplier = 0.3
	lmat.roughness = 0.6
	lmat.backlight_enabled = true
	lmat.backlight = Color(1.0, 0.6, 0.3)
	var post := MeshKit.new()
	var lx := tw.a.x + 3.0
	var n := 0
	while lx < fn.b.x + 2.0:
		for side: float in [-1.0, 1.0]:
			var base := Vector3(lx + (1.7 if side > 0.0 else 0.0), top + 0.08, zc + side * (span + QUAY_T + 0.35))
			post.cylinder(base, base + Vector3(0, 1.5, 0), 0.03, 6, Color(0.12, 0.12, 0.13))
			post.cylinder(base + Vector3(0, 1.45, 0), base + Vector3(0, 1.45, -side * 0.28), 0.015, 4, Color(0.12, 0.12, 0.13))
			post.cylinder(base + Vector3(0, 1.45, -side * 0.28), base + Vector3(0, 1.32, -side * 0.28), 0.006, 3, Color(0.1, 0.1, 0.1))
			var lm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.13
			sm.height = 0.3
			sm.radial_segments = 10
			sm.rings = 6
			lm.mesh = sm
			var mm := lmat.duplicate() as StandardMaterial3D
			var hue: Color = [Color(1.0, 0.5, 0.2), Color(1.0, 0.3, 0.25), Color(1.0, 0.75, 0.3)][n % 3]
			mm.albedo_color = hue
			mm.emission = hue
			lm.material_override = mm
			lm.position = base + Vector3(0, 1.17, -side * 0.28)
			root.add_child(lm)
			var om: OmniLight3D = null
			if n % 3 == 0:
				om = OmniLight3D.new()
				om.light_color = Color(1.0, 0.6, 0.3)
				om.light_energy = 0.0
				om.omni_range = 4.5
				om.position = lm.position + Vector3(0, -0.2, 0)
				om.visible = false
				root.add_child(om)
			ch._lanterns.append([lm, om])
			n += 1
		lx += 4.5
	var pmi := MeshInstance3D.new()
	pmi.mesh = post.build()
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.metallic = 0.5
	pm.roughness = 0.5
	pmi.material_override = pm
	root.add_child(pmi)
	# moored boats along the quay
	for spec: Array in [[48.0, -1.0, Color(0.55, 0.16, 0.12)], [60.0, 1.0, Color(0.2, 0.36, 0.3)], [74.0, -1.0, Color(0.85, 0.82, 0.7)]]:
		var bt := BoatKit.rowing_boat(spec[2], Color(0.9, 0.86, 0.74), int(spec[0]), false)
		root.add_child(bt)
		var bp := Vector3(float(spec[0]), wy, zc + float(spec[1]) * (span - 0.55))
		bt.position = bp
		bt.rotation.y = PI * 0.5
		bt.scale = Vector3.ONE * 0.62
		ch.colliders.capsule(Vector2(bp.x - 1.0, bp.z), Vector2(bp.x + 1.0, bp.z), 0.38, 1.0, "wall")
	# the bend into town: a stone revetment on the outside of the turn
	var bd: WaterCourse.Reach = course.reaches[Chapter4.R4_BEND]
	for side: float in [-1.0, 1.0]:
		var ca := bd.point(0.0, side * (bd.hw(0.0) + 0.05), 0.0)
		var cb := bd.point(bd.length, side * (bd.hw(0.0) + 0.05), 0.0)
		ch.colliders.capsule(Vector2(ca.x, ca.z), Vector2(cb.x, cb.z), 0.05, 0.6, "wall")


## The finish: a chequered banner along the Regatta Bridge's parapet, and
## a pair of flag posts on the quay ends of the line.
func _finish_banner(root: Node3D, fx: float, zc: float, span: float, top: float) -> void:
	var img := Image.create(16, 4, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 4:
			img.set_pixel(x, y, Color(0.95, 0.95, 0.92) if (x + y) % 2 == 0 else Color(0.08, 0.08, 0.1))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	for e: float in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(span * 2.0 + 1.0, 0.5)
		q.mesh = qm
		q.material_override = m
		q.position = Vector3(fx + e * 1.56, top - 0.05, zc)
		q.rotation.y = PI * 0.5
		root.add_child(q)
	var k := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var base := Vector3(fx, top + 0.08, zc + side * (span + 0.6))
		k.cylinder(base, base + Vector3(0, 2.6, 0), 0.035, 6, Color(0.9, 0.9, 0.88))
		k.face([base + Vector3(0.04, 2.55, 0), base + Vector3(0.75, 2.4, 0), base + Vector3(0.04, 2.05, 0)], Vector3(0, 0, 1), Color(0.85, 0.12, 0.1))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = fm
	root.add_child(mi)


# --------------------------------------------------------- trees, flowers

func _trees(root: Node3D) -> void:
	var oaks: Array = []
	var alders: Array = []
	var willows: Array = []
	var firs: Array = []
	var cell := 3.2
	var x := RECT.position.x
	while x < RECT.end.x:
		var z := RECT.position.y
		while z < RECT.end.y:
			var px := x + rng.randf_range(0.0, cell)
			var pz := z + rng.randf_range(0.0, cell)
			z += cell
			if _zone_town(px) > 0.3 and pz < -150.0:
				continue
			var nc := near(px, pz)
			var i := int(nc.w)
			if nc.x < 1.6 or nc.x > 65.0:
				continue
			if i == Chapter4.R4_GORGE and nc.x < 6.0:
				continue
			var clump := n_hills.get_noise_2d(px * 2.0 + 9.0, pz * 2.0)
			if clump < -0.05 or rng.randf() > lerpf(0.8, 0.25, nc.x / 65.0):
				continue
			var h := height(px, pz)
			var sl := absf(height(px + 1.0, pz) - h) + absf(height(px, pz + 1.0) - h)
			if sl > 1.2:
				continue
			var tall := rng.randf_range(5.0, 10.0)
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(px, h - 0.1, pz))
			if nc.x < 5.0 and (i == Chapter4.R4_MEAD or i == Chapter4.R4_MILL or i == Chapter4.R4_BEND):
				if nc.x > 2.4 and rng.randf() < 0.35:
					var wt := rng.randf_range(3.2, 4.6)
					willows.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wt, wt, wt)), Vector3(px, h - 0.1, pz)))
			elif nc.x < 9.0:
				alders.append(t)
			elif pz > -45.0 and nc.x > 18.0:
				firs.append(t)
			else:
				oaks.append(t)
		x += cell
	_edge.clear()
	TreeKit.forest(root, TreeKit.broadleaf_mesh(41, "oak"), TreeKit.broadleaf_mesh(41, "oak", true), oaks, 55.0, 40.0, true, "Oaks4")
	TreeKit.forest(root, TreeKit.broadleaf_mesh(42, "alder"), TreeKit.broadleaf_mesh(42, "alder", true), alders, 55.0, 40.0, true, "Alders4")
	TreeKit.forest(root, TreeKit.broadleaf_mesh(43, "willow"), TreeKit.broadleaf_mesh(43, "willow", true), willows, 55.0, 40.0, true, "Willows4")
	TreeKit.forest(root, TreeKit.conifer_mesh(44, false), TreeKit.conifer_mesh(44, false, true), firs, 55.0, 40.0, true, "Firs4")
	print("  land4: %d oaks, %d alders, %d willows, %d firs" % [oaks.size(), alders.size(), willows.size(), firs.size()])


## Buttercups, daisies, clover, poppies and cornflowers along the banks:
## crossed cards from the flower atlas, one MultiMesh per kind.
func _flowers(root: Node3D) -> void:
	var tex := Mats.tex("res://assets/gen/flowers.png")
	var per: Array = [[], [], [], [], []]
	for i: int in [Chapter4.R4_RES, Chapter4.R4_TAIL, Chapter4.R4_MEAD, Chapter4.R4_MILL, Chapter4.R4_BEND]:
		var r: WaterCourse.Reach = course.reaches[i]
		var s := 0.5
		while s < r.length:
			for side: float in [-1.0, 1.0]:
				for _k in 3:
					var w := _lake_w(s, side) if i == Chapter4.R4_RES else r.hw(s)
					var p := r.point(s + rng.randf_range(-0.4, 0.4), side * (w + rng.randf_range(0.25, 4.0)), 0.0)
					var h := height(p.x, p.z)
					if h < r.water_y(s) + 0.03:
						continue
					var kind := rng.randi() % 5
					if i == Chapter4.R4_MEAD and rng.randf() < 0.4:
						kind = 0
					var sz := rng.randf_range(0.22, 0.4)
					per[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sz, sz, sz)), Vector3(p.x, h - 0.02, p.z)))
			s += 0.7
	_edge.clear()
	var card := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a: float in [0.0, PI * 0.5]:
		var dx := Vector3(cos(a), 0, sin(a)) * 0.5
		var n := Vector3(-sin(a), 0, cos(a))
		var pts := [-dx, dx, dx + Vector3.UP, -dx + Vector3.UP]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for idx: int in [0, 1, 2, 0, 2, 3]:
			var _n := n
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[idx])
			st.add_vertex(pts[idx])
	st.commit(card)
	for kind in 5:
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.albedo_color = Color(1.35, 1.35, 1.3)
		m.uv1_scale = Vector3(0.2, 1, 1)
		m.uv1_offset = Vector3(0.2 * kind, 0, 0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.8
		m.backlight_enabled = true
		m.backlight = Color(0.4, 0.4, 0.3)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = card
		var xs: Array = per[kind]
		mm.instance_count = xs.size()
		for j in xs.size():
			mm.set_instance_transform(j, xs[j])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = m
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 40.0
		mmi.name = "Flowers%d" % kind
		root.add_child(mmi)


# ------------------------------------------------------------ the people

## Spectators: on the dam crest, on the meadow banks, by the mill, and
## lining the town's quays and bridges.
func _people(root: Node3D) -> void:
	var R := course.reaches
	var ids := ["deckhand", "rower", "skipper", "nell", "papa"]
	var spots: Array = []
	# [position, facing point, pose]
	var dz := Chapter4.DAM_Z
	for x: float in [-4.5, -3.6, 3.4, 4.6]:
		spots.append([Vector3(x, Chapter4.WY_RES + 0.7, dz + 0.45), Vector3(x * 0.3, Chapter4.WY_RES, dz + 10.0), "wave"])
	var md: WaterCourse.Reach = R[Chapter4.R4_MEAD]
	for spec: Array in [[9.0, -1.0], [10.0, -1.0], [24.0, 1.0], [33.0, -1.0], [34.2, -1.0]]:
		var p := md.point(spec[0], float(spec[1]) * (md.hw(spec[0]) + 1.6), 0.0)
		spots.append([Vector3(p.x, height(p.x, p.z), p.z), md.point(spec[0] - 3.0, 0.0, 0.0), "wave" if int(spec[0]) % 2 == 0 else "stand"])
	var tw: WaterCourse.Reach = R[Chapter4.R4_TOWN]
	var fn: WaterCourse.Reach = R[Chapter4.R4_FIN]
	var top := tw.water_y(0.0) + Chapter4.QUAY4
	var zc := tw.a.y
	var x := tw.a.x + 4.0
	var k := 0
	while x < fn.a.x + 10.0:
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(x, top + 0.08, zc + side * (tw.hw(0.0) + QUAY_T + 0.9))
		if absf(x - Chapter4.BRIDGES4[0]) > 1.8 and absf(x - Chapter4.BRIDGES4[1]) > 1.8:
			spots.append([p, Vector3(x - 3.0, top, zc), "wave" if k % 3 == 0 else "stand"])
		x += rng.randf_range(2.4, 4.2)
		k += 1
	# on the Regatta Bridge
	var fx := fn.a.x + Chapter4.FINISH_S
	for zo: float in [-1.4, 0.4]:
		spots.append([Vector3(fx - 0.6, top + 0.15 + 0.2, zc + zo), Vector3(fx - 8.0, top, zc), "wave"])
	_edge.clear()
	for i in spots.size():
		var sp: Array = spots[i]
		var who: String = ids[i % ids.size()]
		var p2 := PersonKit.make(who)
		root.add_child(p2)
		var at: Vector3 = sp[0]
		var look: Vector3 = sp[1]
		p2.position = at
		p2.rotation.y = atan2(look.x - at.x, look.z - at.z)
		PersonKit.pose(p2, sp[2])
		ch._crowd.append({"node": p2, "t": rng.randf() * 3.0})


## The start: a little wooden jetty on the reservoir where the boats are
## launched, and a line of red floats.
func _jetty(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter4.R4_RES]
	var yaw := atan2(r.dir.x, r.dir.y)
	var s0 := Chapter4.C4_START_S
	var wy := Chapter4.WY_RES
	# the jetty runs out from the left bank to just short of the start line
	var p := r.point(s0 - 0.9, -3.0, 0.0)
	b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0, p.z))
	b.k("c4_timber").box(Vector3(-11.0, wy + 0.32, -0.6), Vector3(1.5, wy + 0.42, 0.6))
	var x := -11.0
	while x <= 1.6:
		for e: float in [-0.55, 0.55]:
			b.k("c4_timber").box(Vector3(x - 0.06, wy - 0.8, e - 0.06), Vector3(x + 0.06, wy + 0.32, e + 0.06))
		x += 1.8
	b.xf = Transform3D.IDENTITY
	var a := r.point(s0 - 0.9, -12.6, 0.0)
	var c := r.point(s0 - 0.9, -1.4, 0.0)
	ch.colliders.capsule(Vector2(a.x, a.z), Vector2(c.x, c.z), 0.62, 1.0, "wall")
	# start floats either end of the line
	var fk := MeshKit.new()
	for d: float in [-2.2, 2.4]:
		var fp := r.point(s0 + 0.5, d, 0.0)
		fk.cylinder(fp + Vector3(0, -0.05, 0), fp + Vector3(0, 0.07, 0), 0.07, 10, Color(0.9, 0.15, 0.1))
		fk.cylinder(fp + Vector3(0, 0.07, 0), fp + Vector3(0, 0.3, 0), 0.008, 4, Color(0.9, 0.9, 0.9))
		fk.face([fp + Vector3(0, 0.3, 0), fp + Vector3(0.14, 0.26, 0), fp + Vector3(0, 0.2, 0)], Vector3(0, 0, 1), Color(1.0, 0.85, 0.1))
		ch.colliders.circle(Vector2(fp.x, fp.z), 0.08, 1.0, "rock")
	var fmi := MeshInstance3D.new()
	fmi.mesh = fk.build()
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 0.4
	fmi.material_override = fm
	root.add_child(fmi)
	# Mira kneeling at the jetty end, the other children's parents behind
	var mira := PersonKit.make("mira")
	root.add_child(mira)
	var mp := r.point(s0 - 0.9, -1.75, 0.0)
	mira.position = Vector3(mp.x, wy + 0.42, mp.z)
	mira.rotation.y = yaw + PI * 0.5
	PersonKit.pose(mira, "kneel")
	ch.mira = mira
	for spec: Array in [[-2.6, "papa", "wave"], [-3.4, "nell", "stand"]]:
		var pp := r.point(s0 - 1.2, float(spec[0]), 0.0)
		var pn := PersonKit.make(spec[1])
		root.add_child(pn)
		pn.position = Vector3(pp.x, wy + 0.42, pp.z)
		pn.rotation.y = yaw + PI * 0.6
		PersonKit.pose(pn, spec[2])
		if spec[1] == "nell":
			ch._nell4 = pn
