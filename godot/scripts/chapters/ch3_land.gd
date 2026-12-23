class_name Ch3Land
extends RefCounted
## Chapter 3's new country, north of home: a glacier lagoon full of
## icebergs, the glacier's black-sand outlet to the coast, then an old ship
## canal through a forest (snowy firs giving way to green), a forest pond
## with an island in it, and the canal's mouth out to the sea, where the fog
## lies.

const RECT := Rect2(-40.0, -334.0, 150.0, 222.0)
const WALL_T := 0.5               # canal walls: thickness
const QUAY := 0.75                # canal towpath height
const ISLAND := [5.0, 21.0, 0.8, 1.6]   # pond island: s0, s1, d, half width
const OUTLET_CAVE := [0.5, 9.5]         # the ice arch at the head of the outlet
const CANAL_TUNNEL := [0.5, 12.0]       # the canal tunnel into the forest

var ch: Chapter3
var course: WaterCourse
var rng := RandomNumberGenerator.new()
var n_hills := FastNoiseLite.new()
var n_detail := FastNoiseLite.new()
var _edge := {}
var _reaches: Array = []


static func build(chapter: Chapter3, b: WorldBuilder, world: Node3D) -> void:
	var land := Ch3Land.new()
	land.ch = chapter
	land.course = chapter.course
	land._build(b, world)


func _build(b: WorldBuilder, world: Node3D) -> void:
	rng.seed = 3301
	n_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_hills.frequency = 0.014
	n_hills.fractal_octaves = 3
	n_hills.seed = 41
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.frequency = 0.05
	n_detail.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_detail.fractal_octaves = 4
	n_detail.seed = 43
	for i: int in [Chapter3.W_LAGOON, Chapter3.W_OUTLET, Chapter3.W_CANAL, Chapter3.W_POND, Chapter3.W_WOODS, Chapter3.W_BASIN]:
		_reaches.append(i)
	var root := Node3D.new()
	root.name = "Land3"
	world.add_child(root)
	var t0 := Time.get_ticks_msec()
	var mat := TerrainKit.material({"grass": "grass_rock", "rock": "rock", "snow": "snow", "sand": "black_sand", "floor": "forest_floor"},
		{"snow_line": 1.3, "snow_fade": 0.9, "rock_slope": 0.4, "grass_tile": 9.0, "rock_tile": 7.0, "sand_tile": 5.0,
		"grass_tint": Color(0.72, 0.85, 0.62), "rock_tint": Color(0.62, 0.62, 0.64), "sand_tint": Color(0.9, 0.9, 0.92)})
	TerrainKit.build(root, RECT, {"height": height, "paint": paint, "spacing": spacing, "min_y": -0.9}, mat, 16.0, 4, "Land3")
	print("  land3: terrain %d ms" % (Time.get_ticks_msec() - t0))
	_edge.clear()
	b.define("c3_wall", Mats.pbr("stone_wall", 1.4, {"wetness": 0.4, "streaks": 0.3, "tint": Color(0.72, 0.74, 0.72)}))
	b.define("c3_cope", Mats.pbr("concrete", 1.0, {"wetness": 0.3, "tint": Color(0.8, 0.8, 0.78)}))
	b.define("c3_timber", Mats.pbr("wood", 1.0, {"wetness": 0.5, "tint": Color(0.55, 0.48, 0.4)}))
	# into the glacier and out the other side: a meltwater arch under the ice
	TunnelKit.build(root, course.reaches[Chapter3.W_OUTLET], OUTLET_CAVE[0], OUTLET_CAVE[1], 5.6, 6.0, "ice", ch.colliders, true)
	# under the ridge into the forest: an old brick canal tunnel
	TunnelKit.build(root, course.reaches[Chapter3.W_CANAL], CANAL_TUNNEL[0], CANAL_TUNNEL[1], 4.9, 6.0, "brick", ch.colliders, false)
	_glacier(root)
	_bergs(root)
	_basalt(root)
	_canal_walls(b, root)
	_island(root)
	_rocks(root)
	_trees(root)
	_moorings(root)
	print("  land3: all %d ms" % (Time.get_ticks_msec() - t0))


# ------------------------------------------------------------ the water

## How far the water reaches each side of reach i's centre line at s
## (side -1 left, +1 right). Wider than the course: the paper boat is kept
## to the middle, but there is room for the Kestrel and the lagoon is big.
func _ext(i: int, s: float, side: float) -> float:
	match i:
		Chapter3.W_LAGOON:
			return lerpf(17.0 + 3.0 * sin(s * 0.2 + side), 5.0, smoothstep(26.0, 41.0, s))
		Chapter3.W_OUTLET:
			return 4.7 + 0.5 * sin(s * 0.27 + side * 2.0) + 0.3 * smoothstep(0.0, 3.0, -s)
		Chapter3.W_CANAL, Chapter3.W_WOODS:
			return 4.4
		Chapter3.W_POND:
			var widen := smoothstep(0.0, 3.0, s) * (1.0 - smoothstep(23.0, 26.0, s))
			if side > 0.0:
				# the backwater: narrow, between the island and the bank
				return lerpf(4.4, 4.5, widen)
			return lerpf(4.4, 9.0 + 1.5 * sin(s * 0.3), widen)
		Chapter3.W_BASIN:
			return lerpf(4.4, 16.0, smoothstep(6.0, 34.0, s))
	return 4.0


## Vector4(edge distance (negative in the water), reach index, s, d) of the
## nearest water among the new reaches.
func near(x: float, z: float) -> Vector4:
	var best := Vector4(INF, -1.0, 0.0, 0.0)
	var p := Vector2(x, z)
	for i: int in _reaches:
		var r: WaterCourse.Reach = course.reaches[i]
		var q := p - r.a
		var s := q.dot(r.dir)
		var d := q.dot(r.right)
		var lo := -7.0 if i == Chapter3.W_LAGOON else 0.0
		var hi := r.length + (30.0 if i == Chapter3.W_BASIN else 0.0)
		var sc := clampf(s, lo, hi)
		var lat := absf(d) - _ext(i, sc, signf(d) if d != 0.0 else 1.0)
		var past := absf(s - sc)
		var e := lat
		if past > 0.0:
			e = sqrt(past * past + maxf(lat, 0.0) * maxf(lat, 0.0)) if lat > 0.0 else past
		if e < best.x:
			best = Vector4(e, float(i), s, d)
	return best


func _ice(z: float) -> float:
	return 1.0 - smoothstep(-232.0, -205.0, z)


## Land before the water is cut in: glacier mountains in the north, rolling
## forest hills, falling to the coast in the south.
func _land(x: float, z: float) -> float:
	var ice := _ice(z)
	var hills := 2.0 + 6.0 * (n_hills.get_noise_2d(x, z) * 0.5 + 0.5)
	var rough := n_detail.get_noise_2d(x, z) * 0.5 + 0.5
	# the valley the glacier carved: mountains either side of the lagoon
	var lg: WaterCourse.Reach = course.reaches[Chapter3.W_LAGOON]
	var q := Vector2(x, z) - lg.a
	var across := absf(q.dot(lg.right))
	var mtn := ice * smoothstep(24.0, 60.0, across) * (14.0 + 16.0 * rough)
	var h := maxf(hills, mtn + rough * 3.0)
	# the coast: the land falls into the sea south of the basin
	var coast := smoothstep(-122.0, -132.0, z + 3.0 * sin(x * 0.08))
	return -2.0 + (h + 2.0) * coast


func height(x: float, z: float) -> float:
	var h := _ground(x, z)
	# hills over the tunnels: ice over the arch, a wooded ridge over the canal
	for spec: Array in [[Chapter3.W_OUTLET, OUTLET_CAVE], [Chapter3.W_CANAL, CANAL_TUNNEL]]:
		var tr: WaterCourse.Reach = course.reaches[spec[0]]
		var span: Array = spec[1]
		var q := Vector2(x, z) - tr.a
		var ts := q.dot(tr.dir)
		var hill := smoothstep(float(span[0]) - 6.0, float(span[0]) + 0.5, ts) * (1.0 - smoothstep(float(span[1]) - 0.5, float(span[1]) + 6.0, ts))
		hill *= smoothstep(5.4, 7.5, absf(q.dot(tr.right)))
		if hill > 0.0:
			h = lerpf(h, maxf(h, 7.0 + n_detail.get_noise_2d(x * 2.0, z * 2.0) * 1.5), hill)
	return h


func _ground(x: float, z: float) -> float:
	var land := _land(x, z)
	var nc := near(x, z)
	var edge := nc.x
	var i := int(nc.y)
	_edge[Vector2(x, z)] = edge
	# the glacier itself: an ice field rising behind the lagoon
	var lg: WaterCourse.Reach = course.reaches[Chapter3.W_LAGOON]
	var gs := (Vector2(x, z) - lg.a).dot(lg.dir)
	if gs < -7.0:
		var ice_h := 2.5 + (-7.0 - gs) * 0.45 + n_hills.get_noise_2d(x * 2.0, z * 2.0) * 0.8
		land = maxf(land, ice_h)
	match i:
		Chapter3.W_CANAL, Chapter3.W_WOODS:
			# stone walls: the ground stays low until it's behind them
			if edge < WALL_T - 0.05:
				return -1.2
			return lerpf(QUAY, maxf(land, QUAY), smoothstep(3.0, 24.0, edge))
		Chapter3.W_POND:
			var s := nc.z
			var d := nc.w
			if edge < 0.0:
				return maxf(maxf(-1.0, edge * 0.8 - 0.05), _island_h(s, d))
	# natural banks: black sand beaches in the north, mossy banks in the forest
	var shore := lerpf(0.35, 0.5, 1.0 - _ice(z)) + maxf(edge, 0.0) * 0.06
	var fl := lerpf(shore, land, smoothstep(3.0, 26.0, edge))
	return TerrainKit.carve(fl, 0.0, edge, 1.3, 0.4)


## The pond island: a low mound, long and narrow, in the middle of the pond.
func _island_h(s: float, d: float) -> float:
	var s0: float = ISLAND[0]
	var s1: float = ISLAND[1]
	var dc: float = ISLAND[2]
	var hw: float = ISLAND[3]
	var u := (s - (s0 + s1) * 0.5) / ((s1 - s0) * 0.5)
	var v := (d - dc) / hw
	var r := u * u + v * v
	if r >= 1.3:
		return -2.0
	return lerpf(1.0, -1.0, smoothstep(0.35, 1.3, r))


func paint(x: float, z: float, h: float, _slope: float) -> Color:
	var ice := _ice(z)
	var edge: float = _edge.get(Vector2(x, z), 99.0)
	var wet := 1.0 - smoothstep(0.0, 0.8, edge)
	# black sand: the lagoon's beaches and the outlet plain
	var sand := ice * (1.0 - smoothstep(4.0, 16.0, edge)) * (1.0 - smoothstep(2.0, 4.0, h))
	# snow lies all over the ice country, thinning out into the forest
	var snow := ice * (0.75 + 0.25 * (n_hills.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5))
	# needles under the forest
	var fl := 0.0
	if ice < 0.8 and edge > 2.0:
		fl = smoothstep(-0.2, 0.3, n_hills.get_noise_2d(x * 2.2, z * 2.2)) * (1.0 - ice) * smoothstep(2.0, 5.0, edge) * smoothstep(-128.0, -140.0, z)
	return Color(sand, snow, wet, fl)


func spacing(cx: float, cz: float, half: float) -> float:
	var nc := near(cx, cz)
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


# ---------------------------------------------------------------- the ice

## The glacier's face: a wall of old ice where it meets the lagoon.
func _glacier(root: Node3D) -> void:
	var lg: WaterCourse.Reach = course.reaches[Chapter3.W_LAGOON]
	var yaw := atan2(lg.dir.x, lg.dir.y)
	for k in 5:
		var d := -16.0 + k * 8.0 + rng.randf_range(-1.0, 1.0)
		var p := lg.point(-9.0 - rng.randf_range(0.0, 2.0), d, 0.0)
		var m := IceKit.berg_mesh(900 + k, Vector3(5.5, 4.5 + rng.randf_range(0.0, 2.0), 3.5), true)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = p + Vector3(0, -0.4, 0)
		mi.rotation.y = yaw + rng.randf_range(-0.3, 0.3)
		mi.name = "GlacierFace"
		root.add_child(mi)


## Icebergs: calved from the glacier, aground or drifting slowly in the
## lagoon. Two rows split the way: a wide lane for the Kestrel, and a crack
## between them only a paper boat fits through.
func _bergs(root: Node3D) -> void:
	var lg: WaterCourse.Reach = course.reaches[Chapter3.W_LAGOON]
	var specs: Array = []
	# the dividing rows (d, s, size): inner row and outer row of the crack
	for row: Array in Chapter3.BERG_ROWS:
		specs.append(row)
	# bergs all round the lagoon, out of the way
	for k in 26:
		var s := rng.randf_range(-4.0, 34.0)
		var side := -1.0 if k % 2 == 0 else 1.0
		var d := side * rng.randf_range(8.0, 16.0)
		# never into the Kestrel's lane: she may swing out to the course edge
		var sz := minf(rng.randf_range(0.6, 2.4), (absf(d) - 6.4) / 1.1)
		specs.append([s, d, sz, k % 4 == 0])
	for sp: Array in specs:
		var s: float = sp[0]
		var d: float = sp[1]
		var sz: float = sp[2]
		var tab: bool = sp[3]
		var p := lg.point(s, d, 0.0)
		if near(p.x, p.z).x > -0.5 and absf(d) > 5.0:
			continue
		var m := IceKit.berg_mesh(int(s * 37.0 + d * 11.0) & 0xffff, Vector3(sz, sz * (0.6 if tab else 0.9), sz * 0.85), tab)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = p + Vector3(0, -0.05, 0)
		mi.rotation.y = rng.randf() * TAU
		mi.name = "Berg"
		root.add_child(mi)
		ch.colliders.circle(Vector2(p.x, p.z), sz * 1.1, 1.0, "rock")
		# a gull or two resting on the bigger ones
		if sz > 1.5 and rng.randf() < 0.35 and ch.wildlife:
			var top := p + Vector3(0, sz * (0.5 if tab else 0.75), 0)
			ch.wildlife.add_gull(top, rng.randf() * TAU, top + Vector3(rng.randf_range(-8, 8), 7.0, rng.randf_range(-8, 8)), 2.0)


## Basalt columns along the outlet's left bank: an old lava flow, cracked
## into hexagons as it cooled, the sea and the river cutting it back.
func _basalt(root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter3.W_OUTLET]
	# laid out from the downstream end backwards, so the rows step out to the left
	var along := -Vector3(r.dir.x, 0, r.dir.y)
	var s0 := 12.0
	var s1 := 30.0
	var origin := r.point(s1, -(_ext(Chapter3.W_OUTLET, s1, -1.0) + 0.25), 0.0)
	var nb := n_hills
	var tops := func(s: float, dd: float) -> float:
		var steps := floorf((dd * 1.6 + nb.get_noise_2d(s * 3.0, dd * 3.0) * 1.2)) * 0.45
		return 0.9 + steps + 1.6 * smoothstep(0.0, 4.0, dd) + 0.4 * sin(s * 0.7) * smoothstep(0.0, 0.5, s) * smoothstep(s1 - s0, s1 - s0 - 0.5, s)
	var bases := func(_p: Vector3) -> float:
		return -1.0
	IceKit.basalt(root, origin, along, s1 - s0, 5.0, tops, bases, "Basalt")
	# the paper boat can't climb a cliff
	var a := r.point(s0, -(_ext(Chapter3.W_OUTLET, s0, -1.0) + 0.1), 0.0)
	var b := r.point(s1, -(_ext(Chapter3.W_OUTLET, s1, -1.0) + 0.1), 0.0)
	ch.colliders.capsule(Vector2(a.x, a.z), Vector2(b.x, b.z), 0.2, 1.0, "wall")


# -------------------------------------------------------------- the canal

## Stone walls along the canal cuts, capped with dressed stone, the towpath
## behind them.
func _canal_walls(b: WorldBuilder, root: Node3D) -> void:
	for i: int in [Chapter3.W_CANAL, Chapter3.W_WOODS]:
		var r: WaterCourse.Reach = course.reaches[i]
		var yaw := atan2(r.dir.x, r.dir.y)
		for side: float in [-1.0, 1.0]:
			var e := _ext(i, 0.0, side)
			var s := -0.3
			var seg := 4.0
			while s < r.length + 0.3:
				var len := minf(seg, r.length + 0.3 - s)
				var c := r.point(s + len * 0.5, side * (e + WALL_T * 0.5), 0.0)
				b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, 0.0, c.z))
				b.k("c3_wall").box(Vector3(-WALL_T * 0.5, -1.25, -len * 0.5), Vector3(WALL_T * 0.5, QUAY - 0.04, len * 0.5))
				b.k("c3_cope").box(Vector3(-WALL_T * 0.5 - 0.04, QUAY - 0.04, -len * 0.5), Vector3(WALL_T * 0.5 + 0.04, QUAY + 0.06, len * 0.5))
				s += len
			var a := r.point(-0.5, side * e, 0.0)
			var bb := r.point(r.length + 0.5, side * e, 0.0)
			ch.colliders.capsule(Vector2(a.x, a.z), Vector2(bb.x, bb.z), 0.05, 1.0, "wall")
	b.xf = Transform3D.IDENTITY
	b.flush(root)


## The island in the pond: colliders round it (the Kestrel can't pass the
## backwater side), and old willows and alders on it.
func _island(root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter3.W_POND]
	var s0: float = ISLAND[0]
	var s1: float = ISLAND[1]
	var dc: float = ISLAND[2]
	var hw: float = ISLAND[3]
	var a := r.point(s0 + hw, dc, 0.0)
	var b := r.point(s1 - hw, dc, 0.0)
	ch.colliders.capsule(Vector2(a.x, a.z), Vector2(b.x, b.z), hw * 0.95, 1.0, "rock")
	# the backwater's far bank: alder roots and stones the Kestrel would ground on
	var s := s0 + 1.0
	while s < s1 - 0.5:
		var p := r.point(s, _ext(Chapter3.W_POND, s, 1.0) - 0.1, 0.0)
		ch.colliders.circle(Vector2(p.x, p.z), 0.55, 1.0, "rock")
		var rk := Scans.make("rock_moss_set_01" if int(s) % 2 == 0 else "rock_moss_set_02", rng.randf_range(0.35, 0.55))
		root.add_child(rk)
		rk.position = p + Vector3(0, -0.15, 0)
		rk.rotation.y = rng.randf() * TAU
		s += 2.6
	# a fallen trunk half across the backwater mouth, a paper boat's gap beside it
	var log := Scans.make("dead_tree_trunk", 0.7)
	root.add_child(log)
	var lp := r.point(s0 + 1.5, dc + hw + 1.6, 0.0)
	log.position = lp + Vector3(0, -0.12, 0)
	log.rotation = Vector3(0.0, atan2(r.right.x, r.right.y) + 0.5, 0.06)


func _rocks(root: Node3D) -> void:
	# lagoon and outlet shores: dark rock, wet at the waterline
	for i: int in [Chapter3.W_LAGOON, Chapter3.W_OUTLET, Chapter3.W_BASIN]:
		var r: WaterCourse.Reach = course.reaches[i]
		var s := 1.0
		while s < r.length:
			for side: float in [-1.0, 1.0]:
				if rng.randf() < 0.45:
					var e := _ext(i, s, side)
					var p := r.point(s, side * (e + rng.randf_range(0.2, 1.4)), 0.0)
					if i == Chapter3.W_OUTLET and side < 0.0 and s > 11.0 and s < 31.0:
						continue
					var rk := Scans.make(["coast_rocks_01", "coast_rocks_02", "coast_land_rocks_03"][rng.randi() % 3], rng.randf_range(0.05, 0.12))
					root.add_child(rk)
					rk.position = Vector3(p.x, -0.1, p.z)
					rk.rotation.y = rng.randf() * TAU
			s += rng.randf_range(2.5, 5.0)
	# mossy boulders on the forest banks
	for i: int in [Chapter3.W_POND, Chapter3.W_BASIN]:
		var r: WaterCourse.Reach = course.reaches[i]
		var s := 2.0
		while s < r.length:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			if not (i == Chapter3.W_POND and side > 0.0):
				var p := r.point(s, side * (_ext(i, s, side) + rng.randf_range(0.6, 2.5)), 0.0)
				var rk := Scans.make("rock_moss_set_0%d" % (1 + rng.randi() % 2), rng.randf_range(0.4, 0.9))
				root.add_child(rk)
				rk.position = Vector3(p.x, height(p.x, p.z) - 0.1, p.z)
				rk.rotation.y = rng.randf() * TAU
			s += rng.randf_range(3.0, 6.0)
	_edge.clear()


func _trees(root: Node3D) -> void:
	var green: Array = []
	var snowy: Array = []
	var cell := 3.0
	var x := RECT.position.x
	while x < RECT.end.x:
		var z := -238.0
		while z < -128.0:
			var px := x + rng.randf_range(0.0, cell)
			var pz := z + rng.randf_range(0.0, cell)
			z += cell
			var nc := near(px, pz)
			var i := int(nc.y)
			var clear := 2.8 if i == Chapter3.W_CANAL or i == Chapter3.W_WOODS else 2.2
			if nc.x < clear or nc.x > 70.0:
				continue
			var clump := n_hills.get_noise_2d(px * 2.4, pz * 2.4)
			var ice := _ice(pz)
			if clump < -0.15 or rng.randf() > lerpf(0.95, 0.3, nc.x / 70.0) * (1.0 - ice * 0.75):
				continue
			var h := height(px, pz)
			if h < 0.5:
				continue
			var sl := absf(height(px + 1.0, pz) - h) + absf(height(px, pz + 1.0) - h)
			if sl > 1.4:
				continue
			var tall := rng.randf_range(6.0, 14.0)
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(px, h - 0.15, pz))
			if rng.randf() < ice * 1.2:
				snowy.append(t)
			else:
				green.append(t)
		x += cell
	# trees on the pond island
	var r: WaterCourse.Reach = course.reaches[Chapter3.W_POND]
	for k in 5:
		var s: float = lerpf(ISLAND[0] + 3.0, ISLAND[1] - 3.0, k / 4.0)
		var p := r.point(s, float(ISLAND[2]) + rng.randf_range(-0.4, 0.4), 0.0)
		var tall := rng.randf_range(5.0, 8.0)
		green.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(p.x, 0.75, p.z)))
	_edge.clear()
	TreeKit.forest(root, TreeKit.conifer_mesh(17, false), TreeKit.conifer_mesh(17, false, true), green, 60.0, 40.0, true, "Firs3")
	TreeKit.forest(root, TreeKit.conifer_mesh(18, true), TreeKit.conifer_mesh(18, true, true), snowy, 60.0, 40.0, true, "SnowFirs3")
	print("  land3: %d firs, %d snowy" % [green.size(), snowy.size()])


## Life on the canal: rowing boats tied up below the towpath, and ducks.
func _moorings(root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter3.W_BASIN]
	var yaw := atan2(r.dir.x, r.dir.y)
	for spec: Array in [[22.0, -1.0, Color(0.2, 0.36, 0.3)], [27.0, 1.0, Color(0.55, 0.16, 0.12)], [29.5, 1.0, Color(0.85, 0.82, 0.7)]]:
		var bt := BoatKit.rowing_boat(spec[2], Color(0.9, 0.86, 0.74), int(spec[0]), false)
		root.add_child(bt)
		var s: float = spec[0]
		var p := r.point(s, float(spec[1]) * (_ext(Chapter3.W_BASIN, s, 1.0) - 1.6), 0.0)
		bt.position = p
		bt.rotation.y = yaw + rng.randf_range(-0.4, 0.4)
		ch.colliders.capsule(Vector2(p.x, p.z) - r.dir * 1.4, Vector2(p.x, p.z) + r.dir * 1.4, 0.55, 1.0, "wall")
	if ch.traffic:
		var row := BoatKit.rowing_boat(Color(0.55, 0.16, 0.12), Color(0.9, 0.86, 0.74), 62, true)
		ch.traffic.add_shuttle(row, [r.point(18.0, 7.0, 0.0), r.point(33.0, 8.5, 0.0)], 0.45, 6.0, 5.0)
	if ch.wildlife:
		var pr: WaterCourse.Reach = course.reaches[Chapter3.W_POND]
		var loop: Array = []
		for k in 8:
			var a := TAU * k / 8.0
			loop.append(pr.point(14.0 + cos(a) * 4.0, -5.5 + sin(a) * 1.6, 0.0))
		var mum := ch.wildlife.add_duck(loop, -1, 0.0, "hen")
		ch.wildlife.add_duck(loop, mum, 0.25)
		ch.wildlife.add_duck(loop, mum, 0.45)
