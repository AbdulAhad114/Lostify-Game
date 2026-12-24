class_name Ch2Land
extends RefCounted
## Chapter 2's landscape beyond the gully: the sea loch between steep
## mountainsides, the deep lock, the canal along the mountain, the stream
## tumbling down the hills in steps (round its island), and the dry side of
## the range: rock and sand, a wadi out on to the plain, the town on the coast.
##
## One height field covers it all (TerrainKit), carved round the water; the
## paint goes from grass, scree and snow in the mountains to warm rock and
## sand in the desert.

var ch: Chapter2
var course: WaterCourse
var rng := RandomNumberGenerator.new()
var n_detail := FastNoiseLite.new()
var n_hills := FastNoiseLite.new()
var n_dunes := FastNoiseLite.new()
var _edge := {}            # Vector2 -> distance from the water's edge (filled by height())

const RECT := Rect2(-20.0, -300.0, 250.0, 268.0)
const TOWN_Y := 1.25       # the town's ground, above the canal and the creek
const LOCH_WIDE := 22.0    # the loch's water beyond its channel, each side
# (x, z, height, radius): the peaks of the range, then the desert's jebels
const PEAKS := [
	[40.0, -56.0, 16.0, 30.0], [62.0, -70.0, 26.0, 30.0],
	[80.0, -80.0, 34.0, 26.0], [102.0, -90.0, 50.0, 34.0], [132.0, -98.0, 42.0, 36.0],
	[28.0, -108.0, 44.0, 38.0], [52.0, -124.0, 64.0, 40.0], [12.0, -140.0, 46.0, 38.0], [68.0, -146.0, 38.0, 24.0],
	[118.0, -118.0, 40.0, 28.0], [150.0, -128.0, 34.0, 34.0],
	[60.0, -186.0, 26.0, 34.0], [84.0, -212.0, 16.0, 26.0], [178.0, -168.0, 22.0, 34.0], [204.0, -206.0, 15.0, 30.0],
]


static func build(chapter: Chapter2, b: WorldBuilder, world: Node3D) -> void:
	var land := Ch2Land.new()
	land.ch = chapter
	land.course = chapter.course
	land._build(b, world)


## Life on the loch: a fisherman rowing slowly along the far shore.
func _boats() -> void:
	if ch.traffic == null:
		return
	var lr: WaterCourse.Reach = course.reaches[Chapter2.R_LOCH]
	var row := BoatKit.rowing_boat(Color(0.2, 0.36, 0.5), Color(0.92, 0.88, 0.76), 61, true)
	ch.traffic.add_shuttle(row, [lr.point(8.0, 9.0, 0.0), lr.point(26.0, 10.5, 0.0)], 0.5, 6.0, 3.0)


func _water_idxs() -> Array:
	return [Chapter2.R_GULLY, Chapter2.R_LOCH, Chapter2.R_LOCK, Chapter2.R_SUMMIT, Chapter2.R_BURN, Chapter2.R_FORK,
		Chapter2.R_FALLS, Chapter2.R_WADI, Chapter2.R_FALAJ, Chapter2.R_CANAL, Chapter2.R_CREEK]


func _build(b: WorldBuilder, world: Node3D) -> void:
	rng.seed = 2207
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.frequency = 0.045
	n_detail.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_detail.fractal_octaves = 4
	n_detail.seed = 5
	n_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_hills.frequency = 0.012
	n_hills.fractal_octaves = 3
	n_hills.seed = 9
	n_dunes.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_dunes.frequency = 0.03
	n_dunes.fractal_octaves = 2
	n_dunes.seed = 13
	var root := Node3D.new()
	root.name = "Land"
	world.add_child(root)
	var t0 := Time.get_ticks_msec()
	var mat := TerrainKit.material({"grass": "grass_rock", "rock": "rock", "snow": "snow", "sand": "sand", "floor": "forest_floor"},
		{"snow_line": 30.0, "snow_fade": 6.0, "rock_slope": 0.42, "grass_tile": 10.0, "rock_tile": 7.0, "sand_tile": 9.0,
		"grass_tint": Color(0.85, 0.92, 0.8), "arid_rock_tint": Color(1.0, 0.8, 0.6), "sand_tint": Color(1.02, 0.95, 0.85)})
	TerrainKit.build(root, RECT, {"height": height, "paint": paint, "spacing": spacing, "min_y": -0.6}, mat, 16.0, 4, "Land")
	print("  land: terrain %d ms" % (Time.get_ticks_msec() - t0))
	_edge.clear()
	LockKit.define_materials(b)
	ch.lock = LockKit.build(b, root, course.reaches[Chapter2.R_LOCK], Chapter2.LOCK_S0, Chapter2.LOCK_S1, Chapter2.LOCK_RISE, ch.colliders)
	_lock_side(b, root)
	var wr: WaterCourse.Reach = course.reaches[Chapter2.R_WADI]
	TunnelKit.build(root, wr, Chapter2.WADI_CAVE[0], Chapter2.WADI_CAVE[1], 2.3, 2.9, "sandstone", ch.colliders, false)
	_rivers(root)
	_island(b, root)
	_rocks(root)
	_trees(root)
	_boats()
	print("  land: all %d ms" % (Time.get_ticks_msec() - t0))


# ------------------------------------------------------------- the ground

## How far inland (x, z) is from the open sea: negative out at sea.
func _inland(x: float, z: float) -> float:
	var hd: WaterCourse.Reach = course.reaches[Chapter2.R_HEAD]
	# east of the headland: the land starts behind the cliff
	var d_hd := (Vector2(x, z) - hd.a).dot(hd.right) - 8.0
	var west := x - 8.0 + maxf(0.0, -150.0 - z) * 3.0
	var w := d_hd if z > -70.0 else lerpf(d_hd, west, smoothstep(-70.0, -80.0, z))
	# the coast south of the desert, and the rect's far edges
	var south := z - (-244.0 + 3.0 * sin(x * 0.06))
	var east := RECT.end.x - 12.0 - x
	return minf(minf(w, south), east)


func _arid(z: float) -> float:
	return smoothstep(-128.0, -160.0, z)


## The land before the water is cut into it.
func _land(x: float, z: float) -> float:
	var arid := _arid(z)
	var peak := 0.0
	for p: Array in PEAKS:
		var dd := Vector2(x - p[0], z - p[1]).length() / float(p[3])
		if dd < 1.0:
			peak = maxf(peak, float(p[2]) * pow(1.0 - dd, 1.4))
	var rough := n_detail.get_noise_2d(x, z) * 0.5 + 0.5
	var hills := lerpf(3.0 + 7.0 * (n_hills.get_noise_2d(x, z) * 0.5 + 0.5), 1.7 + 1.4 * (n_dunes.get_noise_2d(x, z) * 0.5 + 0.5), arid)
	var h := maxf(hills, peak + rough * (3.0 + peak * 0.18))
	var inl := _inland(x, z)
	return -2.5 + (h + 2.5) * smoothstep(-14.0, 18.0, inl)


func height(x: float, z: float) -> float:
	var land := _land(x, z)
	var nc := TerrainKit.near_course(course, _water_idxs(), x, z)
	var edge := nc.x
	var wy := nc.y
	var i := int(nc.w)
	_edge[Vector2(x, z)] = edge
	# the town: level ground round the falaj, the canal and the creek
	var town := 0.0
	if z < -150.0:
		var nt := TerrainKit.near_course(course, [Chapter2.R_FALAJ, Chapter2.R_CANAL, Chapter2.R_CREEK], x, z)
		town = 1.0 - smoothstep(48.0, 85.0, nt.x)
		land = lerpf(land, TOWN_Y + 0.15 * n_dunes.get_noise_2d(x * 3.0, z * 3.0) * smoothstep(50.0, 70.0, nt.x), town)
	# the loch is wide: its water runs well out past the channel the tide keeps the boat in
	var lr: WaterCourse.Reach = course.reaches[Chapter2.R_LOCH]
	var ql := Vector2(x, z) - lr.a
	var ls := ql.dot(lr.dir)
	if ls > -2.0 and ls < lr.length + 30.0 and (i != Chapter2.R_LOCK or edge > 2.5):
		var nl := TerrainKit.near_course(course, [Chapter2.R_LOCH], x, z)
		var wide := LOCH_WIDE * smoothstep(0.0, 10.0, ls) * (1.0 - smoothstep(lr.length - 2.0, lr.length + 4.0, ls))
		var el := nl.x - wide
		if el < 12.0 or i == Chapter2.R_LOCH:
			var fl := lerpf(0.4 + maxf(el, 0.0) * 0.15, land, smoothstep(2.0, 30.0, el))
			return TerrainKit.carve(fl, 0.0, el, 1.6, 0.6)
	match i:
		Chapter2.R_GULLY:
			return TerrainKit.carve(lerpf(0.5 + edge * 0.1, land, smoothstep(4.0, 30.0, edge)), wy, edge, 0.8, 0.45)
		Chapter2.R_LOCH:
			return TerrainKit.carve(land, wy, edge, 1.5, 0.6)
		Chapter2.R_LOCK:
			return _lock_ground(land, x, z, edge)
		Chapter2.R_SUMMIT:
			# cut along the hillside: the hill rising on the left, the towpath
			# on the right and the land falling away beyond it to the loch
			var e2 := maxf(edge, 0.0)
			var g: float
			if nc.z < 0.0:
				g = lerpf(wy + 0.4 + maxf(e2 - 1.2, 0.0) * 0.55, land, smoothstep(10.0, 34.0, e2))
			else:
				g = lerpf(wy + 0.4 - maxf(e2 - 2.6, 0.0) * 0.32, land, smoothstep(22.0, 48.0, e2))
			return TerrainKit.carve(g, wy, edge, 0.5, 2.0)
		Chapter2.R_BURN, Chapter2.R_FORK, Chapter2.R_FALLS:
			# a valley floor along the stream, the mountains standing back
			var e3 := maxf(edge, 0.0)
			var v := lerpf(wy + 0.22 + e3 * 0.14, land, smoothstep(5.0, 30.0, e3))
			var bed := TerrainKit.carve(v, wy, edge, 0.22, 0.6)
			if i == Chapter2.R_FORK:
				bed = maxf(bed, _island_h(x, z, wy))
			return bed
		Chapter2.R_WADI:
			var e4 := maxf(edge, 0.0)
			var v2 := lerpf(wy + 0.18 + e4 * 0.05, land, smoothstep(8.0, 45.0, e4))
			# the ridge the river cave runs through
			var wr: WaterCourse.Reach = course.reaches[Chapter2.R_WADI]
			var ws := (Vector2(x, z) - wr.a).dot(wr.dir)
			var ridge := smoothstep(-4.0, 1.0, ws) * (1.0 - smoothstep(8.0, 13.0, ws))
			if ridge > 0.0 and edge > 1.0:
				v2 = maxf(v2, lerpf(v2, wy + 6.0 + n_detail.get_noise_2d(x * 2.0, z * 2.0) * 1.2, ridge * smoothstep(1.0, 3.0, edge)))
			return TerrainKit.carve(v2, wy, edge, 0.12, 0.25)
		Chapter2.R_FALAJ, Chapter2.R_CANAL:
			# stone-walled: the town builds the walls; the ground stands at quay height
			# the step up to the quay hides behind the walls (0.35 and 0.6 thick)
			if edge < (0.28 if i == Chapter2.R_FALAJ else 0.52):
				return wy - (0.25 if i == Chapter2.R_FALAJ else 0.6)
			return maxf(land, TOWN_Y) if town > 0.5 else land
		Chapter2.R_CREEK:
			if edge < Ch2Town.CREEK_BERTH + 0.7:
				return wy - 1.2
			return land
	return land


## The lock is cut into the hillside: the lower approach between quay walls,
## the chamber's walls standing to the full height, the hill behind level
## with the coping.
func _lock_ground(land: float, x: float, z: float, edge: float) -> float:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_LOCK]
	var s := (Vector2(x, z) - r.a).dot(r.dir)
	var y0 := r.water_y(0.0)
	# the walls are 1.4 thick: keep the ground down until it's behind them
	if edge < 1.3 and s > -0.5 and s < r.length + 0.6:
		return y0 - (0.9 if s < Chapter2.LOCK_S0 - 0.6 else 1.4)
	if edge < 0.0:
		return y0 - 0.9
	var top := y0 + Chapter2.LOCK_RISE + 0.58
	var lower := y0 + 1.3
	var want := lerpf(lower, top, smoothstep(Chapter2.LOCK_S0 - 0.8, Chapter2.LOCK_S0 + 0.9, s))
	# a level lockside, then the hill
	var shelf := want - maxf(edge - 4.5, 0.0) * 0.05
	return maxf(minf(land, want + maxf(edge - 4.5, 0.0) * 1.2), shelf) if edge < 4.5 else maxf(land, shelf)


## The rocky island splitting the stream: a lens down the middle of the fork.
func _island_w(s: float, length: float) -> float:
	var t := clampf((s - 3.0) / (length - 6.0), 0.0, 1.0)
	return 1.0 * pow(sin(PI * t), 0.7) if t > 0.0 and t < 1.0 else 0.0


func _island_h(x: float, z: float, wy: float) -> float:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_FORK]
	var q := Vector2(x, z) - r.a
	var s := q.dot(r.dir)
	var d := q.dot(r.right)
	var w := _island_w(s, r.length)
	if w <= 0.0:
		return -INF
	var k := 1.0 - absf(d) / (w + 0.15)
	if k <= 0.0:
		return -INF
	return r.water_y(clampf(s, 0.0, r.length)) - 0.2 + 0.9 * sqrt(k) * minf(w * 1.6, 1.0)


func paint(x: float, z: float, h: float, slope: float) -> Color:
	var arid := _arid(z)
	var edge: float = _edge.get(Vector2(x, z), 99.0)
	var wet := 1.0 - smoothstep(0.0, 0.7, edge)
	if z < -150.0:
		wet *= 0.4                 # the desert dries fast
	# needles under the trees on the lower slopes of the range
	var fl := 0.0
	if arid < 0.5 and h > 2.0 and h < 24.0 and slope < 0.45:
		fl = smoothstep(0.1, 0.45, n_hills.get_noise_2d(x * 2.5, z * 2.5)) * (1.0 - arid * 2.0) * smoothstep(1.2, 3.0, edge)
	return Color(arid, 1.0 - arid, wet, fl)


func spacing(cx: float, cz: float, half: float) -> float:
	var nc := TerrainKit.near_course(course, _water_idxs(), cx, cz)
	var d := nc.x - half * 1.42
	if d < 3.0:
		return 0.5
	if d < 14.0:
		return 1.0
	if d < 40.0:
		return 2.0
	if d < 90.0:
		return 4.0
	return 8.0


# ---------------------------------------------------------------- the lock

func _lock_side(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_LOCK]
	var top := r.water_y(0.0) + Chapter2.LOCK_RISE + 0.6
	var right := Vector3(r.right.x, 0, r.right.y)
	var fwd := Vector3(r.dir.x, 0, r.dir.y)
	# the lock-keeper's cottage on the lockside, stone with a slate roof
	var c0 := r.point(Chapter2.LOCK_S0 + 6.0, 0.0, 0.0) + right * 5.6
	c0.y = top
	var yaw := atan2(r.dir.x, r.dir.y)
	var basis := Basis(Vector3.UP, yaw)
	b.xf = Transform3D(basis, c0)
	var stone := b.k("lock_wall")
	var cope := b.k("lock_cope")
	stone.box(Vector3(-2.2, -0.6, -3.2), Vector3(2.2, 2.6, 3.2))
	cope.box(Vector3(-2.3, 2.6, -3.3), Vector3(2.3, 2.75, 3.3))
	# a gable roof
	b.define("slate", Mats.pbr("roof", 1.5, {"wetness": 0.3, "tint": Color(0.55, 0.58, 0.62)}))
	var roof := b.k("slate")
	roof.face([Vector3(-2.5, 2.7, 3.5), Vector3(0.0, 4.3, 3.5), Vector3(0.0, 4.3, -3.5), Vector3(-2.5, 2.7, -3.5)], Vector3(-0.54, 0.84, 0))
	roof.face([Vector3(2.5, 2.7, -3.5), Vector3(0.0, 4.3, -3.5), Vector3(0.0, 4.3, 3.5), Vector3(2.5, 2.7, 3.5)], Vector3(0.54, 0.84, 0))
	stone.face([Vector3(-2.2, 2.7, 3.2), Vector3(2.2, 2.7, 3.2), Vector3(0.0, 4.2, 3.2)], Vector3(0, 0, 1))
	stone.face([Vector3(2.2, 2.7, -3.2), Vector3(-2.2, 2.7, -3.2), Vector3(0.0, 4.2, -3.2)], Vector3(0, 0, -1))
	# chimney
	stone.box(Vector3(-0.35, 3.4, 2.4), Vector3(0.35, 5.0, 3.0))
	b.xf = Transform3D.IDENTITY
	# its windows and door, lit warm
	var glass := Mats.std(Color(0.12, 0.13, 0.14), 0.15, 0.0)
	var frame := Mats.std(Color(0.86, 0.85, 0.8), 0.6)
	for wz: float in [-1.6, 1.6]:
		var wk := MeshKit.new()
		wk.box(Vector3(-2.25, 0.9, wz - 0.45), Vector3(-2.18, 1.9, wz + 0.45))
		var wmi := MeshInstance3D.new()
		wmi.mesh = wk.build(frame)
		root.add_child(wmi)
		wmi.global_transform = Transform3D(basis, c0)
		var gk := MeshKit.new()
		gk.box(Vector3(-2.27, 1.0, wz - 0.36), Vector3(-2.24, 1.8, wz + 0.36))
		var gmi := MeshInstance3D.new()
		gmi.mesh = gk.build(glass)
		root.add_child(gmi)
		gmi.global_transform = Transform3D(basis, c0)
	# the lock-keeper, windlass in hand, by the top gates
	var kp := r.point(Chapter2.LOCK_S1 - 1.2, 0.0, 0.0) + right * 2.4
	kp.y = top
	ch.keeper = PersonKit.make("deckhand")
	root.add_child(ch.keeper)
	ch.keeper.global_position = kp
	ch.keeper.rotation.y = yaw + PI * 0.5
	PersonKit.pose(ch.keeper, "stand")
	# bollards along the lockside
	var iron := Mats.std(Color(0.1, 0.1, 0.11), 0.55, 0.4)
	for s: float in [Chapter2.LOCK_S0 + 2.0, Chapter2.LOCK_S1 - 3.0]:
		for sgn: float in [-1.0, 1.0]:
			var bp := r.point(s, sgn * (r.hw(s) + 0.5), 0.0)
			bp.y = top
			var bm := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.13
			cy.bottom_radius = 0.16
			cy.height = 0.5
			bm.mesh = cy
			bm.material_override = iron
			root.add_child(bm)
			bm.global_position = bp + Vector3(0, 0.25, 0)
	# the hillside above, cut back in rock behind the lock
	var face := r.point(Chapter2.LOCK_S0 + 9.0, 0.0, 0.0) - right * 8.5
	face.y = top - 0.4
	Scans.place(root, "rock_face_01", face, yaw + PI * 0.5, 2.2, 0.0)
	var face2 := r.point(Chapter2.LOCK_S0 - 2.5, 0.0, 0.0) - right * 6.0
	face2.y = r.water_y(0.0) + 0.6
	Scans.place(root, "rock_face_02", face2, yaw - PI * 0.5, 2.6, 0.0)
	# the lower approach: the water at the foot of the gates
	var _unused := fwd


# --------------------------------------------------------------- the water

func _rivers(root: Node3D) -> void:
	var R := course.reaches
	# the summit canal: still, peaty and dark, with the sky in it
	var canal := Mats.water(0.6, Vector2(R[Chapter2.R_SUMMIT].dir.x, R[Chapter2.R_SUMMIT].dir.y) * 0.04, Color(0.06, 0.08, 0.07))
	canal.set_shader_parameter("wave_tile", 0.6)
	canal.set_shader_parameter("wave_strength", 0.25)
	ChannelKit.water(root, R[Chapter2.R_SUMMIT], -1.6, 1.6, canal, -0.05, R[Chapter2.R_SUMMIT].length + 0.05)
	# the stream: clear over stones, broken white where it's steep
	for i: int in [Chapter2.R_BURN, Chapter2.R_FORK, Chapter2.R_FALLS]:
		var r: WaterCourse.Reach = R[i]
		var m := Mats.water(1.0, r.dir * r.speed * 1.6, Color(0.1, 0.13, 0.1))
		m.set_shader_parameter("wave_tile", 0.35)
		m.set_shader_parameter("wave_strength", 0.9)
		m.set_shader_parameter("streaks", 0.85)
		m.set_shader_parameter("absorb", Vector3(5.0, 2.4, 2.0))
		ChannelKit.water(root, r, -r.hw(0.0) - 0.5, r.hw(0.0) + 0.5, m, 0.0, r.length)
	# the wadi: a shallow, milky braid over the gravel
	var wr: WaterCourse.Reach = R[Chapter2.R_WADI]
	var wm := Mats.water(1.0, wr.dir * wr.speed, Color(0.22, 0.2, 0.15))
	wm.set_shader_parameter("wave_tile", 0.5)
	wm.set_shader_parameter("wave_strength", 0.5)
	wm.set_shader_parameter("absorb", Vector3(7.0, 5.0, 4.0))
	ChannelKit.water(root, wr, -wr.hw(0.0) - 0.6, wr.hw(0.0) + 0.6, wm, 0.0, wr.length)
	# the weir at the end of the canal, and the steps of the stream
	for i: int in [Chapter2.R_SUMMIT, Chapter2.R_BURN, Chapter2.R_FORK, Chapter2.R_FALLS]:
		var r: WaterCourse.Reach = R[i]
		var nx: WaterCourse.Reach = R[i + 1]
		var lip := r.point(r.length, 0.0, 0.0)
		var wf := HarbourKit.waterfall(root, lip, Vector3(r.dir.x, 0, r.dir.y), r.hw(r.length) * 2.0 + 0.3, r.speed + 0.4, nx.water_y(0.0))
		wf.name = "Cascade_" + r.name
		# a lip of rock (or the weir's stone sill) the water breaks over
		var sill := r.point(r.length + 0.15, 0.0, 0.0)
		sill.y = nx.water_y(0.0) - 0.1
		if i == Chapter2.R_SUMMIT:
			var k := MeshKit.new()
			var yaw := atan2(r.dir.x, r.dir.y)
			k.box(Vector3(-r.hw(r.length) - 0.6, nx.water_y(0.0) - 0.3, -0.35), Vector3(r.hw(r.length) + 0.6, r.water_y(r.length) - 0.04, 0.05))
			var mi := MeshInstance3D.new()
			mi.mesh = k.build(Mats.pbr("mossy_wall", 1.2, {"wetness": 0.9, "streaks": 0.8}))
			root.add_child(mi)
			mi.global_transform = Transform3D(Basis(Vector3.UP, yaw + PI), r.point(r.length, 0.0, 0.0) * Vector3(1, 0, 1))
		else:
			for sgn: float in [-1.0, 1.0]:
				var rp := r.point(r.length + 0.2, sgn * (r.hw(r.length) + 0.5), 0.0)
				rp.y = nx.water_y(0.0) - 0.15
				Scans.place(root, "coast_rocks_02", rp, rng.randf() * TAU, rng.randf_range(0.08, 0.11), 0.1)


# -------------------------------------------------------------- the island

func _island(b: WorldBuilder, root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter2.R_FORK]
	# the island's edge is hard: a chain of circles down the lens
	var s := 3.0
	while s <= r.length - 3.0:
		var w := _island_w(s, r.length)
		if w > 0.12:
			var c := r.point(s, 0.0)
			ch.colliders.circle(Vector2(c.x, c.z), w * 0.95, 1.0, "rock")
		s += 0.5
	# boulders round its head and tail, a few small firs on top
	for sp: Array in [[3.4, 0.0, 0.55], [4.5, 0.4, 0.4], [r.length - 3.6, -0.2, 0.5], [r.length * 0.5, 0.6, 0.45], [r.length * 0.35, -0.55, 0.4]]:
		var p := r.point(sp[0], sp[1], 0.0)
		p.y = r.water_y(sp[0]) - 0.15
		Scans.place(root, "coast_rocks_01", p, rng.randf() * TAU, sp[2] * 0.16, 0.1)
	var firs: Array = []
	for k in 6:
		var ss := r.length * (0.3 + 0.08 * k)
		var p := r.point(ss, rng.randf_range(-0.25, 0.25), 0.0)
		p.y = _island_h(p.x, p.z, r.water_y(ss)) - 0.05
		var hgt := rng.randf_range(2.2, 4.0)
		firs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(hgt, hgt, hgt)), p))
	TreeKit.forest(root, TreeKit.conifer_mesh(41, false), null, firs, 0.0, 40.0, true, "IslandFirs")
	# rocks in the chute: not too many, it's the fast way
	for sp: Array in [[7.0, -1.65], [12.5, -0.95], [17.0, -1.7]]:
		var p2 := r.point(sp[0], sp[1], 0.0)
		p2.y = r.water_y(sp[0]) - 0.12
		Scans.place(root, "rock_moss_set_02", p2, rng.randf() * TAU, 0.06, 0.05)
		ch.colliders.circle(Vector2(p2.x, p2.z), 0.16, 1.0, "rock")
	var _b := b


# --------------------------------------------------------- rocks and trees

func _rocks(root: Node3D) -> void:
	var R := course.reaches
	# boulders along the stream: in the water's edge, some out in the flow
	for i: int in [Chapter2.R_BURN, Chapter2.R_FORK, Chapter2.R_FALLS]:
		var r: WaterCourse.Reach = R[i]
		var s := 1.0
		while s < r.length - 1.0:
			for sgn: float in [-1.0, 1.0]:
				var p := r.point(s, sgn * (r.hw(s) + rng.randf_range(0.3, 0.9)), 0.0)
				p.y = r.water_y(s) - 0.1
				Scans.place(root, "coast_rocks_01" if rng.randf() < 0.5 else "coast_rocks_02", p, rng.randf() * TAU, rng.randf_range(0.05, 0.1), 0.2)
			s += rng.randf_range(1.6, 3.0)
		if i != Chapter2.R_FORK:
			# two rocks in the flow, one each side: weave between them
			for k in 2:
				var ss := r.length * (0.32 + 0.36 * k)
				var dd := 0.3 if k == 0 else -0.3
				var p2 := r.point(ss, dd, 0.0)
				p2.y = r.water_y(ss) - 0.08
				Scans.place(root, "coast_land_rocks_03", p2, rng.randf() * TAU, 0.09, 0.05)
				ch.colliders.circle(Vector2(p2.x, p2.z), 0.11, 1.0, "rock")
	# the fjord: cliffs dropping into the loch
	var lc: WaterCourse.Reach = R[Chapter2.R_LOCH]
	for sp: Array in [[6.0, -1.0, 0.0], [20.0, -1.0, 0.3], [14.0, 1.0, -0.2]]:
		var p3 := lc.point(sp[0], float(sp[1]) * (lc.hw(sp[0]) + LOCH_WIDE + 3.0), 0.0)
		p3.y = -0.6
		var yaw := atan2(lc.dir.x, lc.dir.y) + (PI * 0.5 if sp[1] < 0 else -PI * 0.5) + float(sp[2])
		Scans.place(root, "mountainside", p3, yaw, 2.2, 0.0)
	# the far side: dry cliffs and boulders where the mountains meet the sand
	for sp: Array in [[96.0, -160.0, 0.4, 0.9], [72.0, -168.0, 2.1, 1.1], [132.0, -150.0, -0.6, 0.8]]:
		var p4 := Vector3(sp[0], 0.0, sp[1])
		p4.y = height(p4.x, p4.z) - 0.8
		Scans.place(root, "namaqualand_cliff_02", p4, sp[2], sp[3], 0.0)
	var wd: WaterCourse.Reach = R[Chapter2.R_WADI]
	var s2 := 1.0
	while s2 < wd.length:
		var sgn := -1.0 if rng.randf() < 0.5 else 1.0
		var p5 := wd.point(s2, sgn * (wd.hw(s2) + rng.randf_range(0.4, 3.0)), 0.0)
		p5.y = height(p5.x, p5.z) - 0.05
		Scans.place(root, "namaqualand_boulder_02", p5, rng.randf() * TAU, rng.randf_range(0.3, 0.8), 0.1)
		if rng.randf() < 0.35:
			var p6 := wd.point(s2 + 1.0, -sgn * (wd.hw(s2) + rng.randf_range(1.5, 5.0)), 0.0)
			p6.y = height(p6.x, p6.z)
			Scans.place(root, "quiver_tree_01" if rng.randf() < 0.5 else "shrub_02", p6, rng.randf() * TAU, rng.randf_range(0.6, 1.1), 0.05)
		s2 += rng.randf_range(2.0, 3.5)
	_edge.clear()


func _trees(root: Node3D) -> void:
	var near: Array = []
	var snowy: Array = []
	var cell := 3.2
	var x := RECT.position.x
	while x < RECT.end.x:
		var z := -40.0
		while z > -160.0:
			var px := x + rng.randf_range(0.0, cell)
			var pz := z - rng.randf_range(0.0, cell)
			z -= cell
			if _arid(pz) > 0.35:
				continue
			var nc := TerrainKit.near_course(course, _water_idxs(), px, pz)
			if nc.x < 2.6 or nc.x > 85.0:
				continue
			# sparser further off; clumps and clearings
			var clump := n_hills.get_noise_2d(px * 2.5, pz * 2.5)
			if clump < -0.05 or rng.randf() > lerpf(0.9, 0.25, nc.x / 85.0) * (1.0 - _arid(pz) * 2.0):
				continue
			var h := height(px, pz)
			if h < 1.0 or h > 31.0:
				continue
			# not on cliffs
			var sl := absf(height(px + 1.0, pz) - h) + absf(height(px, pz + 1.0) - h)
			if sl > 1.6:
				continue
			# keep the lock and its cottage clear
			var lk: WaterCourse.Reach = course.reaches[Chapter2.R_LOCK]
			var ql := Vector2(px, pz) - lk.a
			if absf(ql.dot(lk.right)) < 12.0 and ql.dot(lk.dir) > -4.0 and ql.dot(lk.dir) < lk.length + 3.0:
				continue
			var tall := rng.randf_range(5.0, 13.0) * lerpf(1.0, 0.6, smoothstep(14.0, 30.0, h))
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(px, h - 0.15, pz))
			if h > 20.0:
				snowy.append(t)
			else:
				near.append(t)
		x += cell
	_edge.clear()
	TreeKit.forest(root, TreeKit.conifer_mesh(7, false), TreeKit.conifer_mesh(7, false, true), near, 60.0, 40.0, true, "Firs")
	TreeKit.forest(root, TreeKit.conifer_mesh(8, true), TreeKit.conifer_mesh(8, true, true), snowy, 60.0, 40.0, true, "SnowFirs")
	print("  land: %d firs, %d snowy" % [near.size(), snowy.size()])
