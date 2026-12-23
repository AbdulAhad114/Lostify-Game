class_name Ch6Land
extends RefCounted
## Chapter 6's drowned village, Saltmere: the old sea wall with the gap the
## storm broke in it, the high street of stone cottages and shops, the old
## ropewalk splitting Fish Lane from Chapel Row, the square with its market
## cross, the church and its tower with the bell, the churchyard and the
## lychgate, the back lanes, the gardens down to the wall, and the green
## hills the village sits under. The streets lie a hand-span under the low
## tide; the cobbles, the kerbs and the sunken boats stand out of it.

const RECT := Rect2(-70.0, -172.0, 160.0, 162.0)
const VX0 := -14.0
const VX1 := 46.0
const VZ0 := -112.0
const PAVE_TOP := -0.42          # the footways: a hand above low water, the doors open onto them

var ch: Chapter6
var course: WaterCourse
var rng := RandomNumberGenerator.new()
var n_hills := FastNoiseLite.new()
var _weed_mat: Material


static func build(chapter: Chapter6, b: WorldBuilder, world: Node3D) -> void:
	var land := Ch6Land.new()
	land.ch = chapter
	land.course = chapter.course
	land._build(b, world)


func _build(b: WorldBuilder, world: Node3D) -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 6606
	n_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_hills.frequency = 0.03
	n_hills.fractal_octaves = 4
	n_hills.seed = 61
	b.define("cottage", Mats.pbr("stone_wall", 1.3, {"wetness": 0.55, "streaks": 0.8, "tint": Color(0.86, 0.84, 0.8)}))
	b.define("c6_wall", Mats.pbr("stone_wall", 1.1, {"wetness": 0.75, "streaks": 0.6, "tint": Color(0.7, 0.7, 0.68)}))
	b.define("c6_church", Mats.pbr("sandstone", 1.6, {"wetness": 0.5, "streaks": 0.9, "tint": Color(0.78, 0.74, 0.68)}))
	b.define("c6_paving", Mats.pbr("paving", 1.0, {"wetness": 0.6, "tint": Color(0.92, 0.9, 0.86)}))
	b.define("c6_cobble", Mats.pbr("cobble", 0.9, {"wetness": 0.6, "tint": Color(0.78, 0.77, 0.72)}))
	b.define("c6_timber", Mats.pbr("wood", 1.0, {"wetness": 0.7, "tint": Color(0.42, 0.36, 0.3)}))
	b.define("c6_slate", Mats.pbr("roof", 1.2, {"wetness": 0.5, "tint": Color(0.62, 0.66, 0.7)}))
	b.define("c6_weed", Mats.std(Color(0.13, 0.17, 0.07), 0.3), false)
	b.define("c6_iron", Mats.std(Color(0.2, 0.14, 0.1), 0.65, 0.3))
	b.define("c6_bronze", Mats.std(Color(0.36, 0.3, 0.17), 0.35, 0.85))
	b.define("c6_rope", Mats.std(Color(0.55, 0.47, 0.34), 0.9))
	b.define("c6_tin", Mats.std(Color(0.42, 0.24, 0.12), 0.55, 0.5))
	_weed_mat = Mats.std(Color(0.13, 0.17, 0.07), 0.3)
	var root := Node3D.new()
	root.name = "Saltmere"
	world.add_child(root)
	var mat := TerrainKit.material({"grass": "grass_rock", "rock": "rock", "snow": "rock", "sand": "sand", "floor": "forest_floor"},
		{"rock_tint": Color(0.62, 0.62, 0.6)})
	TerrainKit.build(root, RECT, {"height": height, "paint": paint, "spacing": spacing, "min_y": -3.0}, mat, 16.0, 4, "Land6")
	_floor(b)
	_sea_wall(b, root)
	_streets(b, root)
	_ropewalk(b)
	_shoals(b)
	_wrecks(root)
	_square(b, root)
	_church(b, root)
	_churchyard(b)
	_gardens(b, root)
	_props(root)
	b.xf = Transform3D.IDENTITY
	b.flush(root)
	print("  land6: all %d ms" % (Time.get_ticks_msec() - t0))


# ------------------------------------------------------------ the shape

## How far (x, z) is outside the drowned village, towards the hills.
func _out(x: float, z: float) -> float:
	var dx := maxf(maxf(VX0 - x, x - VX1), 0.0)
	var dz := maxf(VZ0 - z, 0.0)
	return sqrt(dx * dx + dz * dz)


func height(x: float, z: float) -> float:
	var o := _out(x, z)
	var hills := 7.0 * (1.0 - exp(-o / 9.0)) + o * 0.12 + n_hills.get_noise_2d(x, z) * 3.0 * smoothstep(0.0, 8.0, o)
	var h := Chapter6.FLOOR - 0.12 + hills
	if z > Chapter6.WALL_Z:
		# beyond the wall: the sea bed falls away; the headlands run out into it
		h -= (z - Chapter6.WALL_Z) * 0.18 + 0.6 * smoothstep(0.0, 3.0, z - Chapter6.WALL_Z)
	return h


func paint(x: float, z: float, h: float, _slope: float) -> Color:
	var wet := 1.0 - smoothstep(0.0, 1.4, h - Chapter6.TIDE_HIGH)
	var shore := 1.0 - smoothstep(0.2, 1.5, h - Chapter6.TIDE_HIGH)
	var _o := _out(x, z)
	return Color(shore * 0.8, 0.0, wet, 0.0)


func spacing(cx: float, cz: float, half: float) -> float:
	var o := _out(cx, cz) - half * 1.42
	if o < 4.0:
		return 2.0
	if o < 30.0:
		return 2.0
	return 4.0


## The cobbled streets under the water, and sand beyond the wall.
func _floor(b: WorldBuilder) -> void:
	var y := Chapter6.FLOOR
	b.xf = Transform3D.IDENTITY
	var z := VZ0
	while z < Chapter6.WALL_Z - 0.01:
		var z1 := minf(z + 12.0, Chapter6.WALL_Z)
		var x := VX0
		while x < VX1 - 0.01:
			var x1 := minf(x + 12.0, VX1)
			b.k("c6_cobble").face([Vector3(x, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z), Vector3(x, y, z)], Vector3.UP)
			x = x1
		z = z1


# ------------------------------------------------------------ the sea wall

func _sea_wall(b: WorldBuilder, root: Node3D) -> void:
	var z0 := Chapter6.WALL_Z - 0.6
	var z1 := Chapter6.WALL_Z + 0.6
	var top := Chapter6.WALL_TOP
	var gap := Chapter6.BREACH
	b.xf = Transform3D.IDENTITY
	for seg: Vector2 in [Vector2(VX0 - 8.0, -gap - 0.4), Vector2(gap + 0.4, VX1 + 8.0)]:
		# a battered face of big blocks, a capping course, weed below the tide line
		b.k("c6_wall").face([Vector3(seg.x, -3.2, z1 + 0.5), Vector3(seg.y, -3.2, z1 + 0.5), Vector3(seg.y, top, z1), Vector3(seg.x, top, z1)], Vector3(0, 0.3, 1))
		b.k("c6_wall").face([Vector3(seg.y, -1.2, z0), Vector3(seg.x, -1.2, z0), Vector3(seg.x, top, z0), Vector3(seg.y, top, z0)], Vector3.FORWARD)
		b.k("c6_wall").box(Vector3(seg.x, top, z0 - 0.08), Vector3(seg.y, top + 0.18, z1 + 0.08))
		b.k("c6_weed").face([Vector3(seg.x, -1.6, z1 + 0.27), Vector3(seg.y, -1.6, z1 + 0.27), Vector3(seg.y, -0.25, z1 + 0.06), Vector3(seg.x, -0.25, z1 + 0.06)], Vector3(0, 0.3, 1))
	# the ends of the breach, broken and tumbled
	for sx: float in [-1.0, 1.0]:
		var ex := sx * (gap + 0.4)
		b.k("c6_wall").face([Vector3(ex, -1.2, z0), Vector3(ex, -1.2, z1 + 0.3), Vector3(ex, top, z1), Vector3(ex, top, z0)], Vector3(-sx, 0, 0))
		for i in 4:
			var r := rng.randf_range(0.35, 0.6)
			var p := Vector3(sx * (gap + 0.7 + rng.randf_range(0.0, 1.6)), Chapter6.FLOOR - 0.1 + r * 0.3, Chapter6.WALL_Z + rng.randf_range(0.2, 1.8))
			var mi := MeshInstance3D.new()
			mi.mesh = MeshKit.rock_mesh(rng.randi())
			mi.material_override = Mats.pbr("stone_wall", 1.0, {"wetness": 0.8, "tint": Color(0.66, 0.66, 0.62)})
			mi.scale = Vector3(r, r * 0.6, r) / 1.9 * 2.0
			mi.position = p
			mi.rotation.y = rng.randf() * TAU
			root.add_child(mi)
	# the wall on the garden side is low enough for the flood to go over:
	# a tide wall the chapter takes away once the water covers it
	var sh := ch.colliders.capsule(Vector2(gap + 0.4, Chapter6.WALL_Z), Vector2(VX1 + 8.0, Chapter6.WALL_Z), 0.62, 1.0, "wall_low")
	ch.add_tidewall(sh, top + 0.18)
	var sh2 := ch.colliders.capsule(Vector2(VX0 - 8.0, Chapter6.WALL_Z), Vector2(-gap - 0.4, Chapter6.WALL_Z), 0.62, 1.0, "wall")
	ch.add_tidewall(sh2, top + 0.18)
	# the street sign, on the first house: HARBOUR ROAD


# ------------------------------------------------------------ streets

func _row(b: WorldBuilder, world: Node3D, idx: int, s0: float, s1: float, side: float, off: float) -> void:
	var r: WaterCourse.Reach = course.reaches[idx]
	var styles := ["cottage", "plaster", "cottage", "brick", "plaster", "cottage"]
	var tints := [Color(0.96, 0.94, 0.88), Color(0.82, 0.9, 0.92), Color(0.95, 0.88, 0.8), Color(0.88, 0.92, 0.84), Color(0.96, 0.9, 0.9)]
	var houses := []
	var left := s1 - s0
	var i := idx * 7 + int(s0)
	while left > 0.5:
		var w := rng.randf_range(4.4, 6.2)
		if left - w < 4.0:
			w = left
		var st: String = styles[i % styles.size()]
		var h := {"w": w, "style": st, "lit": [false, false, false]}
		if st == "plaster" or st == "cottage":
			h["tint"] = tints[i % tints.size()] if st == "plaster" else Color(0.9, 0.88, 0.84).lerp(tints[i % tints.size()], 0.3)
		if idx == Chapter6.R6_HIGH and i % 2 == 0:
			h["shop"] = i % 8
			h["shutter"] = i % 4 == 0
		houses.append(h)
		left -= w
		i += 1
	var dir3 := Vector3(r.dir.x, 0, r.dir.y)
	var right3 := Vector3(r.right.x, 0, r.right.y)
	var y := PAVE_TOP
	# the footway in front of the row (and under it), kerbed at the street
	var edge := minf(r.hw(s0), r.hw(s1)) + 0.03
	b.xf = Transform3D(Basis(right3, Vector3.UP, -dir3) if side > 0.0 else Basis(-right3, Vector3.UP, dir3), r.point(s0 if side < 0.0 else s1, 0.0) * Vector3(1, 0, 1))
	_footway(b, edge, off + 3.7, s1 - s0)
	b.xf = Transform3D.IDENTITY
	if side < 0.0:
		Buildings.row(b, r.point(s0, -off) * Vector3(1, 0, 1) + Vector3(0, y, 0), dir3, -right3, houses, rng, world)
	else:
		Buildings.row(b, r.point(s1, off) * Vector3(1, 0, 1) + Vector3(0, y, 0), -dir3, right3, houses, rng, world)
	b.xf = Transform3D.IDENTITY


## A straight row of houses by its front corner, running `along`, backs `into`.
func _row_at(b: WorldBuilder, world: Node3D, origin: Vector2, along: Vector3, into: Vector3, length: float) -> void:
	var houses := []
	var left := length
	var styles := ["plaster", "cottage", "brick2", "cottage", "plaster"]
	var i := int(absf(origin.x + origin.y))
	while left > 0.5:
		var w := rng.randf_range(4.6, 6.0)
		if left - w < 4.0:
			w = left
		var st: String = styles[i % styles.size()]
		var h := {"w": w, "style": st, "lit": [false, false, false]}
		if st == "plaster":
			h["tint"] = [Color(0.95, 0.93, 0.86), Color(0.85, 0.9, 0.94), Color(0.94, 0.86, 0.82)][i % 3]
		houses.append(h)
		left -= w
		i += 1
	b.xf = Transform3D(Basis(into, Vector3.UP, along), Vector3(origin.x, 0.0, origin.y))
	_footway(b, -1.0, 3.7, length)
	b.xf = Transform3D.IDENTITY
	Buildings.row(b, Vector3(origin.x, PAVE_TOP, origin.y), along, into, houses, rng, world)
	b.xf = Transform3D.IDENTITY


## A raised flagstone footway in the current frame: local x from `x0`
## (the kerb, at the street) back to `x1`, z along 0..`length`.
func _footway(b: WorldBuilder, x0: float, x1: float, length: float) -> void:
	if b.xf.basis.determinant() < 0.0:
		# a mirrored frame would turn the boxes inside out: flip z instead
		b.xf = Transform3D(Basis(b.xf.basis.x, b.xf.basis.y, -b.xf.basis.z), b.xf.origin + b.xf.basis.z * length)
	var lo := Chapter6.FLOOR
	b.k("c6_paving").box(Vector3(x0 + 0.22, lo, 0.0), Vector3(x1, PAVE_TOP, length))
	# the kerb: dressed granite, a shade higher than the flags
	b.k("stone").box(Vector3(x0, lo, 0.0), Vector3(x0 + 0.22, PAVE_TOP + 0.02, length))
	# a dark band of weed and wet where the tide washes it
	b.k("c6_weed").box(Vector3(x0 - 0.01, lo, -0.01), Vector3(x0 + 0.005, Chapter6.TIDE_LOW + 0.04, length + 0.01))


func _streets(b: WorldBuilder, world: Node3D) -> void:
	var R := course.reaches
	_row(b, world, Chapter6.R6_HIGH, 2.6, R[Chapter6.R6_HIGH].length, -1.0, 2.45)
	_row(b, world, Chapter6.R6_HIGH, 2.6, R[Chapter6.R6_HIGH].length, 1.0, 2.45)
	_row(b, world, Chapter6.R6_LANES, 0.0, 27.5, -1.0, 4.0)
	_row(b, world, Chapter6.R6_LANES, 0.0, 27.5, 1.0, 4.0)
	_row(b, world, Chapter6.R6_BACK, 1.0, R[Chapter6.R6_BACK].length - 0.5, -1.0, 2.45)
	_row(b, world, Chapter6.R6_BACK, 1.0, R[Chapter6.R6_BACK].length - 0.5, 1.0, 2.45)
	# along the sea front, either side of the breach, backs to the village
	_row_at(b, world, Vector2(-14.0, -21.0), Vector3(1, 0, 0), Vector3(0, 0, -1), 11.0)
	# more cottages filling in between the streets, seen over the roofs
	_row_at(b, world, Vector2(16.0, -30.0), Vector3(0, 0, -1), Vector3(-1, 0, 0), 22.0)
	_row_at(b, world, Vector2(22.0, -52.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 22.0)
	_row_at(b, world, Vector2(18.0, -60.0), Vector3(0, 0, -1), Vector3(-1, 0, 0), 22.0)
	_row_at(b, world, Vector2(24.0, -82.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 20.0)
	_row_at(b, world, Vector2(-12.0, -40.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 16.0)
	_row_at(b, world, Vector2(-8.0, -84.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 22.0)


## The old ropewalk down the middle of the lanes: a long, low stone shed.
func _ropewalk(b: WorldBuilder) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter6.R6_LANES]
	var bl: Array = Chapter6.BLOCK
	var s0: float = bl[0]
	var s1: float = bl[1]
	var hw: float = bl[2]
	var dir3 := Vector3(r.dir.x, 0, r.dir.y)
	var basis := Basis(Vector3(r.right.x, 0, r.right.y), Vector3.UP, dir3)
	b.xf = Transform3D(basis, r.point(s0, 0.0) * Vector3(1, 0, 1))
	var y0 := Chapter6.FLOOR
	var len := s1 - s0
	var wh := 2.6
	var c := b.k("cottage")
	c.face([Vector3(-hw, y0, 0), Vector3(-hw, y0, len), Vector3(-hw, y0 + wh, len), Vector3(-hw, y0 + wh, 0)], Vector3.LEFT)
	c.face([Vector3(hw, y0, len), Vector3(hw, y0, 0), Vector3(hw, y0 + wh, 0), Vector3(hw, y0 + wh, len)], Vector3.RIGHT)
	for zz: float in [0.0, len]:
		var n := Vector3.FORWARD if zz == 0.0 else Vector3.BACK
		c.face([Vector3(-hw, y0, zz), Vector3(hw, y0, zz), Vector3(hw, y0 + wh, zz), Vector3(0, y0 + wh + 1.0, zz), Vector3(-hw, y0 + wh, zz)], n)
	b.k("c6_slate").face([Vector3(-hw - 0.2, y0 + wh - 0.1, 0), Vector3(-hw - 0.2, y0 + wh - 0.1, len), Vector3(0, y0 + wh + 1.05, len), Vector3(0, y0 + wh + 1.05, 0)], Vector3(-0.6, 0.8, 0))
	b.k("c6_slate").face([Vector3(hw + 0.2, y0 + wh - 0.1, len), Vector3(hw + 0.2, y0 + wh - 0.1, 0), Vector3(0, y0 + wh + 1.05, 0), Vector3(0, y0 + wh + 1.05, len)], Vector3(0.6, 0.8, 0))
	# each end: a wide loading door, a window over it, a name board
	for zz: float in [0.0, len]:
		var o := -0.03 if zz == 0.0 else 0.03
		b.k("c6_timber").box(Vector3(-0.7, y0, zz + o - 0.02), Vector3(0.7, y0 + 2.0, zz + o + 0.02))
		b.k("stone").box(Vector3(-0.85, y0 + 2.0, zz + o * 2.0 - 0.04), Vector3(0.85, y0 + 2.15, zz + o * 2.0 + 0.04))
		b.k("interior").box(Vector3(-0.35, y0 + 2.45, zz + o - 0.02), Vector3(0.35, y0 + 3.15, zz + o + 0.02))
		b.k("paint").box(Vector3(-0.32, y0 + 2.48, zz + o * 1.6 - 0.01), Vector3(-0.3, y0 + 3.12, zz + o * 1.6 + 0.01))
		b.k("paint").box(Vector3(0.3, y0 + 2.48, zz + o * 1.6 - 0.01), Vector3(0.32, y0 + 3.12, zz + o * 1.6 + 0.01))
		b.k("paint").box(Vector3(-0.32, y0 + 2.79, zz + o * 1.6 - 0.01), Vector3(0.32, y0 + 2.81, zz + o * 1.6 + 0.01))
		b.k("c6_iron").box(Vector3(-0.04, y0 + 1.95, zz + o * 1.5 - 0.02), Vector3(0.04, y0 + 2.4, zz + o * 1.5 + 0.02))
	# small square windows along both sides, dark inside
	var z := 2.0
	while z < len - 1.5:
		for sx: float in [-1.0, 1.0]:
			b.k("interior").box(Vector3(sx * hw - 0.02, y0 + 1.4, z), Vector3(sx * hw + 0.02, y0 + 2.1, z + 0.6))
			b.k("stone").box(Vector3(sx * (hw + 0.05) - 0.06, y0 + 1.32, z - 0.06), Vector3(sx * (hw + 0.05) + 0.06, y0 + 1.4, z + 0.66))
		z += 3.0
	b.xf = Transform3D.IDENTITY
	ch.colliders.capsule(_v2(r.point(s0 + hw * 0.6, 0.0)), _v2(r.point(s1 - hw * 0.6, 0.0)), hw + 0.03, 1.0, "wall")


## Humps of cobbles and old kerbs: out of the water at low tide.
func _shoals(b: WorldBuilder) -> void:
	for sp: Array in Chapter6.SHOALS:
		var r: WaterCourse.Reach = course.reaches[sp[0]]
		var s0: float = sp[1]
		var s1: float = sp[2]
		var d0: float = sp[3]
		var d1: float = sp[4]
		var top: float = sp[5]
		var basis := Basis(Vector3(r.right.x, 0, r.right.y), Vector3.UP, Vector3(r.dir.x, 0, r.dir.y))
		b.xf = Transform3D(basis, r.point(s0, 0.0) * Vector3(1, 0, 1))
		# a kerbed hump: setts on top, a dressed kerb round it, weed below the waterline
		b.k("c6_cobble").box(Vector3(d0 + 0.12, Chapter6.FLOOR, 0.12), Vector3(d1 - 0.12, top, s1 - s0 - 0.12))
		b.k("stone").box(Vector3(d0, Chapter6.FLOOR, 0.0), Vector3(d1, top - 0.03, s1 - s0))
		b.k("c6_weed").box(Vector3(d0 - 0.01, Chapter6.FLOOR, -0.01), Vector3(d1 + 0.01, Chapter6.TIDE_LOW - 0.02, s1 - s0 + 0.01))
		b.xf = Transform3D.IDENTITY
		var dm := (d0 + d1) * 0.5
		var rr := (d1 - d0) * 0.5
		var sh := ch.colliders.capsule(_v2(r.point(s0 + rr, dm)), _v2(r.point(s1 - rr, dm)), rr, 0.4, "shoal")
		ch.add_tidewall(sh, top)


## Rowing boats sunk at their moorings in Chapel Row.
func _wrecks(root: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[Chapter6.R6_LANES]
	var yaw := atan2(r.dir.x, r.dir.y)
	var paints := [Color(0.2, 0.36, 0.3), Color(0.55, 0.18, 0.12), Color(0.2, 0.3, 0.45)]
	for i in Chapter6.WRECKS.size():
		var w: Array = Chapter6.WRECKS[i]
		var boat := BoatKit.rowing_boat(paints[i % paints.size()], Color(0.85, 0.82, 0.72), i + 3, false)
		root.add_child(boat)
		var p := r.point(w[0], w[1], 0.0)
		boat.position = Vector3(p.x, Chapter6.TIDE_LOW - 0.48, p.z)
		boat.rotation = Vector3(0.04, yaw + float(w[2]), 0.12 * (1.0 if i % 2 == 0 else -1.0))
		var c := _v2(p)
		var a := c + r.dir * 1.25
		var e := c - r.dir * 1.25
		ch.colliders.capsule(a, e, 0.5, 0.7, "wreck")


# ------------------------------------------------------------ the square

func _square(b: WorldBuilder, world: Node3D) -> void:
	_row_at(b, world, Vector2(-1.5, -88.5), Vector3(0, 0, -1), Vector3(-1, 0, 0), 18.5)
	_row_at(b, world, Vector2(-1.5, -107.5), Vector3(1, 0, 0), Vector3(0, 0, -1), 18.9)
	_row_at(b, world, Vector2(17.5, -87.5), Vector3(-1, 0, 0), Vector3(0, 0, 1), 7.9)
	_row_at(b, world, Vector2(18.5, -95.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 7.5)
	# the market cross: three steps, a shaft, a worn head
	var sq: WaterCourse.Reach = course.reaches[Chapter6.R6_SQUARE]
	var c := sq.point(7.0, 0.0, 0.0)
	var base := Vector3(c.x, Chapter6.FLOOR, c.z)
	b.xf = Transform3D(Basis(Vector3.UP, 0.785), base)
	for i in 3:
		var hw := 0.95 - i * 0.24
		b.k("c6_wall").box(Vector3(-hw, i * 0.24, -hw), Vector3(hw, (i + 1) * 0.24, hw))
	b.k("c6_church").box(Vector3(-0.3, 0.72, -0.3), Vector3(0.3, 1.1, 0.3))
	b.k("c6_church").cylinder(Vector3(0, 1.1, 0), Vector3(0, 3.6, 0), 0.13, 8)
	b.k("c6_church").box(Vector3(-0.09, 3.5, -0.09), Vector3(0.09, 4.3, 0.09))
	b.k("c6_church").box(Vector3(-0.35, 3.85, -0.08), Vector3(0.35, 4.0, 0.08))
	b.k("c6_weed").box(Vector3(-0.97, 0.0, -0.97), Vector3(0.97, 0.3, 0.97))
	b.xf = Transform3D.IDENTITY
	ch.colliders.circle(_v2(c), 1.0, 1.0, "cross")
	ch.wildlife.add_gull(Vector3(c.x, Chapter6.FLOOR + 4.3, c.z), 2.4, Vector3(-6, 6, 4))
	# a drowned market: barrels, crates, an old lamp post or two
	for sp: Array in [[2.0, -3.6, "wooden_barrels_01"], [10.0, 3.8, "wooden_crate_01"], [12.5, -3.0, "Barrel_01"], [4.5, 4.0, "wooden_crate_01"]]:
		var p := sq.point(sp[0], sp[1], 0.0)
		Scans.place(world, sp[2], Vector3(p.x, Chapter6.FLOOR, p.z), rng.randf() * TAU, 1.0)
		ch.colliders.circle(_v2(p), 0.45, 0.7, "barrel")


# ------------------------------------------------------------ the church

func _church(b: WorldBuilder, root: Node3D) -> void:
	var y0 := Chapter6.FLOOR
	var hw := Chapter6.NAVE_HW
	var x0 := 18.0
	var x1 := 30.0
	var zc := -100.0
	var t := 0.6
	var eave := y0 + 6.0
	var ridge := eave + 4.0
	b.xf = Transform3D.IDENTITY
	var st := b.k("c6_church")
	# long walls with tall windows, the light coming in through them
	var wins := []
	var wx := x0 + 2.0
	while wx < x1 - 1.5:
		wins.append(Rect2(wx, y0 + 2.2, 1.1, 2.8))
		wx += 3.0
	for side: float in [-1.0, 1.0]:
		var za := minf(zc + side * hw, zc + side * (hw + t))
		var zb := maxf(zc + side * hw, zc + side * (hw + t))
		var w0 := y0 + 2.2
		var w1 := y0 + 5.0
		st.box(Vector3(x0 - t, y0, za), Vector3(x1, w0, zb), Color.WHITE, false)
		st.box(Vector3(x0 - t, w1, za), Vector3(x1, eave, zb), Color.WHITE, false)
		var px := x0 - t
		for w: Rect2 in wins:
			st.box(Vector3(px, w0, za), Vector3(w.position.x, w1, zb), Color.WHITE, false)
			px = w.position.x + w.size.x
		st.box(Vector3(px, w0, za), Vector3(x1, w1, zb), Color.WHITE, false)
		# a buttress between each pair of windows
		var zo := zc + side * (hw + t)
		for i in wins.size() + 1:
			var bx := x0 + 0.6 + i * 3.0
			if bx > x1 - 0.3:
				bx = x1 - 0.3
			st.box(Vector3(bx - 0.25, y0, minf(zo, zo + side * 0.7)), Vector3(bx + 0.25, eave - 1.2, maxf(zo, zo + side * 0.7)))
	# the west front: a big doorway, the gable over it
	st.box(Vector3(x0 - t, y0, zc - hw - t), Vector3(x0, eave, zc - 1.3), Color.WHITE, false)
	st.box(Vector3(x0 - t, y0, zc + 1.3), Vector3(x0, eave, zc + hw + t), Color.WHITE, false)
	st.box(Vector3(x0 - t, y0 + 3.0, zc - 1.3), Vector3(x0, eave, zc + 1.3), Color.WHITE, false)
	for xx: float in [x0 - t, x0]:
		var n := Vector3.LEFT if xx < x0 else Vector3.RIGHT
		st.face([Vector3(xx, eave, zc - hw - t), Vector3(xx, eave, zc + hw + t), Vector3(xx, ridge, zc)], n)
	# the east wall, open into the tower through a tall arch
	for xx: float in [x1, x1 + t]:
		var n := Vector3.LEFT if xx == x1 else Vector3.RIGHT
		st.face([Vector3(xx, y0, zc - hw - t), Vector3(xx, y0, zc - 1.4), Vector3(xx, eave, zc - 1.4), Vector3(xx, eave, zc - hw - t)], n)
		st.face([Vector3(xx, y0, zc + 1.4), Vector3(xx, y0, zc + hw + t), Vector3(xx, eave, zc + hw + t), Vector3(xx, eave, zc + 1.4)], n)
		st.face([Vector3(xx, y0 + 4.0, zc - 1.4), Vector3(xx, y0 + 4.0, zc + 1.4), Vector3(xx, eave, zc + 1.4), Vector3(xx, eave, zc - 1.4)], n)
		st.face([Vector3(xx, eave, zc - hw - t), Vector3(xx, eave, zc + hw + t), Vector3(xx, ridge, zc)], n)
	st.box(Vector3(x1, y0, zc - 1.4), Vector3(x1 + t, y0 + 4.0, zc - 1.38))
	st.box(Vector3(x1, y0, zc + 1.38), Vector3(x1 + t, y0 + 4.0, zc + 1.4))
	st.box(Vector3(x1, y0 + 3.98, zc - 1.4), Vector3(x1 + t, y0 + 4.0, zc + 1.4))
	# slate roof, both slopes, and the timber underneath seen from inside
	for side: float in [-1.0, 1.0]:
		var a := Vector3(x0 - t - 0.3, eave - 0.25, zc + side * (hw + t + 0.4))
		var bb := Vector3(x1 + t + 0.3, eave - 0.25, zc + side * (hw + t + 0.4))
		var c := Vector3(x1 + t + 0.3, ridge + 0.1, zc)
		var d := Vector3(x0 - t - 0.3, ridge + 0.1, zc)
		var n := Vector3(0, 1, side * 1.0).normalized()
		b.k("c6_slate").face([a, bb, c, d] if side < 0.0 else [bb, a, d, c], n)
		b.k("c6_timber").face([bb, a, d, c] if side < 0.0 else [a, bb, c, d], -n)
	var rx := x0 + 1.0
	while rx < x1:
		b.k("c6_timber").box(Vector3(rx - 0.08, eave - 0.2, zc - hw), Vector3(rx + 0.08, eave + 0.05, zc + hw))
		rx += 2.0
	# pews down both sides of the aisle, their backs just out of the water
	for s: float in Chapter6.PEW_S:
		for side: float in [-1.0, 1.0]:
			var za := zc + side * 1.6
			var zb := zc + side * (hw - 0.25)
			var px := x0 + s
			var mn := Vector3(px - 0.22, y0, minf(za, zb))
			var mx := Vector3(px + 0.22, Chapter6.PEW_TOP - 0.25, maxf(za, zb))
			b.k("c6_timber").box(mn, mx)
			b.k("c6_timber").box(Vector3(px + 0.18, y0, minf(za, zb)), Vector3(px + 0.26, Chapter6.PEW_TOP, maxf(za, zb)))
			b.k("c6_timber").box(Vector3(px - 0.24, y0, minf(za, zb) - 0.02), Vector3(px + 0.26, Chapter6.PEW_TOP + 0.05, minf(za, zb) + 0.06))
	# the tower: square, plain, a belfry with louvred openings, a short spire
	var tx0 := x1 + t
	var tx1 := x1 + t + 2.7
	var thw := 1.35
	var ttop := y0 + 16.0
	var bel0 := Chapter6.BELL_Y + 0.2
	var bel1 := Chapter6.BELL_Y + 2.8
	# west wall above the nave roof
	b.k("c6_church").box(Vector3(x1, eave, zc - thw - t), Vector3(tx0, ttop, zc + thw + t))
	# north and south walls
	for side: float in [-1.0, 1.0]:
		var zi := zc + side * thw
		var zo := zi + side * t
		var mn_z := minf(zi, zo)
		var mx_z := maxf(zi, zo)
		b.k("c6_church").box(Vector3(x1, y0, mn_z), Vector3(tx1 + t, bel0, mx_z))
		b.k("c6_church").box(Vector3(x1, bel1, mn_z), Vector3(tx1 + t, ttop, mx_z))
		b.k("c6_church").box(Vector3(x1, bel0, mn_z), Vector3(x1 + 0.9, bel1, mx_z))
		b.k("c6_church").box(Vector3(tx1 + t - 0.9, bel0, mn_z), Vector3(tx1 + t, bel1, mx_z))
		var lz := zo
		for k in 6:
			var ly := bel0 + 0.3 + k * 0.4
			b.k("c6_timber").face([Vector3(x1 + 0.9, ly, lz), Vector3(tx1 + t - 0.9, ly, lz), Vector3(tx1 + t - 0.9, ly + 0.22, lz - side * 0.3), Vector3(x1 + 0.9, ly + 0.22, lz - side * 0.3)], Vector3(0, -0.6, side))
	# east wall, with the little door the boat goes out by
	b.k("c6_church").box(Vector3(tx1, y0, zc - thw), Vector3(tx1 + t, bel0, zc - 0.9))
	b.k("c6_church").box(Vector3(tx1, y0, zc + 0.9), Vector3(tx1 + t, bel0, zc + thw))
	b.k("c6_church").box(Vector3(tx1, y0 + 2.3, zc - 0.9), Vector3(tx1 + t, bel0, zc + 0.9))
	b.k("c6_church").box(Vector3(tx1, bel1, zc - thw), Vector3(tx1 + t, ttop, zc + thw))
	b.k("c6_church").box(Vector3(tx1, bel0, zc - thw), Vector3(tx1 + t, bel1, zc - 0.5))
	b.k("c6_church").box(Vector3(tx1, bel0, zc + 0.5), Vector3(tx1 + t, bel1, zc + thw))
	# a parapet and the spire
	var cx := (x1 + tx1 + t) * 0.5
	var sh := (tx1 + t - x1) * 0.5
	b.k("c6_church").box(Vector3(x1 - 0.1, ttop, zc - sh - 0.1), Vector3(tx1 + t + 0.1, ttop + 0.3, zc + sh + 0.1))
	var apex := Vector3(cx, ttop + 7.0, zc)
	var corners := [Vector3(x1 + 0.1, ttop + 0.3, zc - sh + 0.1), Vector3(tx1 + t - 0.1, ttop + 0.3, zc - sh + 0.1), Vector3(tx1 + t - 0.1, ttop + 0.3, zc + sh - 0.1), Vector3(x1 + 0.1, ttop + 0.3, zc + sh - 0.1)]
	for i in 4:
		var p: Vector3 = corners[i]
		var q: Vector3 = corners[(i + 1) % 4]
		var mid := (p + q) * 0.5
		b.k("c6_slate").face([p, q, apex], (mid - Vector3(cx, mid.y, zc)).normalized() + Vector3(0, 0.25, 0))
	b.k("c6_iron").cylinder(apex, apex + Vector3(0, 1.4, 0), 0.04, 6)
	b.k("c6_iron").box(apex + Vector3(-0.35, 0.9, -0.02), apex + Vector3(0.35, 0.95, 0.02))
	# the bell, hung on its headstock, its rope down to the water
	var bell := Node3D.new()
	bell.name = "Bell"
	root.add_child(bell)
	bell.position = Vector3(cx, Chapter6.BELL_Y, zc)
	var bk := MeshKit.new()
	var prof := PackedVector2Array()
	for i in 13:
		var tt := float(i) / 12.0
		var rr := 0.18 + 0.38 * pow(tt, 2.2) + (0.05 * smoothstep(0.85, 1.0, tt))
		prof.append(Vector2(rr, -tt * 0.85))
	var segs := 16
	for i in prof.size() - 1:
		for k in segs:
			var a0 := TAU * k / segs
			var a1 := TAU * (k + 1) / segs
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var mid := (v00 + v11) * 0.5
			bk.face([v00, v01, v11, v10], Vector3(mid.x, 0.3, mid.z))
			bk.face([v00, v10, v11, v01], -Vector3(mid.x, 0.3, mid.z))
	bk.box(Vector3(-0.08, 0.0, -0.08), Vector3(0.08, 0.14, 0.08))
	var bmi := MeshInstance3D.new()
	bmi.mesh = bk.build(Mats.std(Color(0.36, 0.3, 0.17), 0.35, 0.85))
	bell.add_child(bmi)
	var hk := MeshKit.new()
	hk.box(Vector3(-0.15, 0.12, -1.1), Vector3(0.15, 0.32, 1.1))
	hk.cylinder(Vector3(0, 0.22, -0.95), Vector3(0, 0.22, 0.95), 0.05, 8)
	var hmi := MeshInstance3D.new()
	hmi.mesh = hk.build(Mats.pbr("wood", 1.0, {"tint": Color(0.4, 0.33, 0.27)}))
	bell.add_child(hmi)
	# the frame it hangs in
	for sz: float in [-1.15, 1.15]:
		b.k("c6_timber").box(Vector3(cx - 0.15, Chapter6.BELL_Y - 2.0, zc + sz - 0.1), Vector3(cx + 0.15, Chapter6.BELL_Y + 0.3, zc + sz + 0.1))
	for sz: float in [-1.15, 1.15]:
		b.k("c6_timber").box(Vector3(x1 + t, Chapter6.BELL_Y - 2.1, zc + sz - 0.1), Vector3(tx1, Chapter6.BELL_Y - 1.9, zc + sz + 0.1))
	# the rope: from the wheel at the bell's side down the dark shaft
	var tr: WaterCourse.Reach = course.reaches[Chapter6.R6_TOWER]
	var rope_end := tr.point(Chapter6.BELL_S, 0.0, 0.55)
	var rope := MeshInstance3D.new()
	var rk := MeshKit.new()
	var top_l := Vector3(rope_end.x - cx, 0.0, 0.0)
	rk.cylinder(top_l, Vector3(top_l.x, rope_end.y - Chapter6.BELL_Y, 0.0), 0.022, 6)
	rk.cylinder(Vector3(top_l.x, rope_end.y - Chapter6.BELL_Y + 0.9, 0.0), Vector3(top_l.x, rope_end.y - Chapter6.BELL_Y + 1.6, 0.0), 0.04, 8)
	rope.mesh = rk.build(Mats.std(Color(0.55, 0.47, 0.34), 0.9))
	rope.name = "Rope"
	bell.add_child(rope)
	# the tin, tied below the rope's tail on a bit of twine
	var tin := Node3D.new()
	tin.name = "Tin"
	root.add_child(tin)
	var tk := MeshKit.new()
	tk.rbox(Vector3(-0.022, 0.0, -0.015), Vector3(0.022, 0.013, 0.015), 0.003, Color(0.42, 0.26, 0.14), 2, false)
	tk.box(Vector3(-0.023, 0.012, -0.016), Vector3(0.023, 0.015, 0.016), Color(0.36, 0.22, 0.12))
	tk.cylinder(Vector3(0, 0.015, 0), Vector3(0, 0.02, 0), 0.0035, 6, Color(0.3, 0.3, 0.3))
	var tmi := MeshInstance3D.new()
	tmi.mesh = tk.build(Mats.std(Color.WHITE, 0.55, 0.5, true))
	tin.add_child(tmi)
	var twine := MeshInstance3D.new()
	var wk := MeshKit.new()
	wk.cylinder(Vector3(0, 0.02, 0), Vector3(0, rope_end.y - (Chapter6.TIDE_LOW + 0.07), 0), 0.002, 4)
	twine.mesh = wk.build(Mats.std(Color(0.7, 0.66, 0.55), 0.9))
	tin.add_child(twine)
	ch.set_tin(tin, twine, bell)
	# light: a little from the belfry down the shaft, warm window light in the nave
	var bl := OmniLight3D.new()
	bl.position = Vector3(cx, Chapter6.BELL_Y - 0.6, zc)
	bl.light_color = Color(1.0, 0.86, 0.66)
	bl.light_energy = 1.6
	bl.omni_range = 9.0
	root.add_child(bl)
	var low := OmniLight3D.new()
	low.position = Vector3(cx, y0 + 3.0, zc)
	low.light_color = Color(0.95, 0.85, 0.7)
	low.light_energy = 0.8
	low.omni_range = 4.5
	root.add_child(low)
	for lx: float in [x0 + 3.0, x0 + 8.0]:
		var nl := OmniLight3D.new()
		nl.position = Vector3(lx, y0 + 3.6, zc)
		nl.light_color = Color(1.0, 0.88, 0.7)
		nl.light_energy = 0.9
		nl.omni_range = 7.0
		root.add_child(nl)
	b.xf = Transform3D.IDENTITY


# ------------------------------------------------------------ churchyard

func _churchyard(b: WorldBuilder) -> void:
	var yd: WaterCourse.Reach = course.reaches[Chapter6.R6_YARD]
	var gt: WaterCourse.Reach = course.reaches[Chapter6.R6_GATE]
	b.xf = Transform3D.IDENTITY
	# headstones, leaning, some just showing
	for i in 22:
		var s := rng.randf_range(-1.5, yd.length + 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var d := side * rng.randf_range(yd.hw(s) + 0.6, yd.hw(s) + 4.5)
		var p := yd.point(s, d, 0.0)
		var h := rng.randf_range(0.5, 1.1)
		var yaw := atan2(yd.dir.x, yd.dir.y) + rng.randf_range(-0.2, 0.2)
		b.xf = Transform3D(Basis(Vector3.UP, yaw).rotated(Vector3(yd.dir.x, 0, yd.dir.y), rng.randf_range(-0.15, 0.15)), Vector3(p.x, Chapter6.FLOOR, p.z))
		b.k("c6_wall").rbox(Vector3(-0.3, 0.0, -0.06), Vector3(0.3, h, 0.06), 0.05)
		b.xf = Transform3D.IDENTITY
	# the churchyard wall, with the lychgate in it
	var gs := 2.5
	var gc := gt.point(gs, 0.0, 0.0)
	var along := Vector3(gt.right.x, 0, gt.right.y)
	var wall_top := 0.25
	b.xf = Transform3D(Basis(along, Vector3.UP, Vector3(gt.dir.x, 0, gt.dir.y)).orthonormalized(), Vector3(gc.x, 0, gc.z))
	b.k("c6_wall").box(Vector3(-14.0, Chapter6.FLOOR, -0.3), Vector3(-1.05, wall_top, 0.3))
	b.k("c6_wall").box(Vector3(1.05, Chapter6.FLOOR, -0.3), Vector3(14.0, wall_top, 0.3))
	# the lychgate: two oak posts each side, a beam, a little roof
	var beam := Chapter6.GATE_TOP
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.45, 0.45]:
			b.k("c6_timber").box(Vector3(sx * 0.95 - 0.08, Chapter6.FLOOR, sz - 0.08), Vector3(sx * 0.95 + 0.08, beam + 0.55, sz + 0.08))
	for sz: float in [-0.45, 0.45]:
		b.k("c6_timber").box(Vector3(-1.1, beam, sz - 0.09), Vector3(1.1, beam + 0.2, sz + 0.09))
	b.k("c6_timber").box(Vector3(-1.1, beam + 0.2, -0.55), Vector3(1.1, beam + 0.55, 0.55))
	for sz: float in [-1.0, 1.0]:
		b.k("c6_slate").face([Vector3(-1.3, beam + 0.5, sz * 0.9), Vector3(1.3, beam + 0.5, sz * 0.9), Vector3(1.3, beam + 1.3, 0), Vector3(-1.3, beam + 1.3, 0)], Vector3(0, 0.8, sz))
		b.k("c6_timber").face([Vector3(sx_e(sz) * 1.3, beam + 0.5, -0.9), Vector3(sx_e(sz) * 1.3, beam + 0.5, 0.9), Vector3(sx_e(sz) * 1.3, beam + 1.3, 0)], Vector3(sx_e(sz), 0, 0))
	b.xf = Transform3D.IDENTITY
	for sx: float in [-1.0, 1.0]:
		ch.colliders.circle(_v2(gt.point(gs, sx * 0.95, 0.0)), 0.12, 0.8, "post")
	# the yard's yew tree, dark against the tower
	var yp := yd.point(3.0, -4.5, 0.0)
	b.k("c6_timber").cylinder(Vector3(yp.x, Chapter6.FLOOR, yp.z), Vector3(yp.x, Chapter6.FLOOR + 2.2, yp.z), 0.25, 8)


static func sx_e(v: float) -> float:
	return 1.0 if v > 0.0 else -1.0


# ------------------------------------------------------------ gardens

func _gardens(b: WorldBuilder, world: Node3D) -> void:
	var gd: WaterCourse.Reach = course.reaches[Chapter6.R6_GARDENS]
	# cottages along the edge of the gardens, set well back
	_row(b, world, Chapter6.R6_GARDENS, 0.5, 22.0, -1.0, 6.0)
	_row(b, world, Chapter6.R6_GARDENS, 2.0, 24.0, 1.0, 6.0)
	# the walls between the gardens: just under the water at high tide
	for gw: Array in Chapter6.GARDEN_WALLS:
		var s: float = gw[0]
		var top: float = gw[1]
		var basis := Basis(Vector3(gd.right.x, 0, gd.right.y), Vector3.UP, Vector3(gd.dir.x, 0, gd.dir.y))
		b.xf = Transform3D(basis, gd.point(s, 0.0) * Vector3(1, 0, 1))
		b.k("c6_wall").box(Vector3(-6.0, Chapter6.FLOOR, -0.18), Vector3(6.0, top, 0.18))
		b.k("c6_wall").box(Vector3(-6.0, top, -0.22), Vector3(6.0, top + 0.06, 0.22))
		b.xf = Transform3D.IDENTITY
		var sh := ch.colliders.capsule(_v2(gd.point(s, -gd.hw(s) - 0.5)), _v2(gd.point(s, gd.hw(s) + 0.5)), 0.2, 0.7, "wall_low")
		ch.add_tidewall(sh, top + 0.06)
	# sheds, washing posts and a garden bench, half drowned
	for sp: Array in [[3.0, -4.2], [9.5, 4.3], [17.0, -4.6], [20.0, 4.4]]:
		var p := gd.point(sp[0], sp[1], 0.0)
		var yaw := atan2(gd.dir.x, gd.dir.y) + rng.randf_range(-0.3, 0.3)
		b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, Chapter6.FLOOR, p.z))
		b.k("c6_timber").box(Vector3(-0.8, 0.0, -1.0), Vector3(0.8, 2.0, 1.0))
		b.k("c6_slate").face([Vector3(-1.0, 2.15, -1.15), Vector3(-1.0, 2.15, 1.15), Vector3(1.0, 1.85, 1.15), Vector3(1.0, 1.85, -1.15)], Vector3(0.15, 1, 0))
		b.xf = Transform3D.IDENTITY
	for s: float in [5.0, 11.0, 15.5]:
		for side: float in [-1.0, 1.0]:
			var p := gd.point(s, side * (gd.hw(s) + 0.3), 0.0)
			b.k("c6_timber").box(Vector3(p.x - 0.05, Chapter6.FLOOR, p.z - 0.05), Vector3(p.x + 0.05, Chapter6.FLOOR + 2.4, p.z + 0.05))


# ------------------------------------------------------------ props

func _props(world: Node3D) -> void:
	var R := course.reaches
	# lamp posts along the high street, standing up out of the water
	var hi: WaterCourse.Reach = R[Chapter6.R6_HIGH]
	var s := 4.0
	var side := -1.0
	while s < hi.length - 2.0:
		var p := hi.point(s, side * (hi.half_w + 0.35), 0.0)
		Scans.place(world, "street_lamp_01", Vector3(p.x, Chapter6.FLOOR, p.z), atan2(hi.right.x * -side, hi.right.y * -side), 0.9)
		ch.colliders.circle(_v2(p), 0.12, 0.9, "lamp")
		s += 9.0
		side = -side
	# barrels and crates caught against the walls
	for sp: Array in [[Chapter6.R6_HIGH, 14.0, 1.45, "Barrel_01"], [Chapter6.R6_LANES, 5.0, 3.0, "wooden_crate_01"],
			[Chapter6.R6_BACK, 9.0, -1.45, "wooden_barrels_01"], [Chapter6.R6_BACK, 24.0, 1.4, "Barrel_01"]]:
		var r: WaterCourse.Reach = R[sp[0]]
		var p := r.point(sp[1], sp[2], 0.0)
		Scans.place(world, sp[3], Vector3(p.x, Chapter6.FLOOR, p.z), rng.randf() * TAU, 1.0)
		ch.colliders.circle(_v2(p), 0.4, 0.7, "barrel")
	# gulls on the rooftops and the wall
	for g: Array in [[Chapter6.R6_HIGH, 10.0, -5.0, 6.5], [Chapter6.R6_LANES, 15.0, 5.5, 6.6], [Chapter6.R6_BACK, 20.0, 4.5, 6.4]]:
		var r: WaterCourse.Reach = R[g[0]]
		var p := r.point(g[1], g[2], 0.0)
		ch.wildlife.add_gull(Vector3(p.x, Chapter6.FLOOR + g[3], p.z), rng.randf() * TAU, Vector3(rng.randf_range(-4, 4), 6, rng.randf_range(-4, 4)))
	for x: float in [-6.0, 8.0, 14.0]:
		ch.wildlife.add_gull(Vector3(x, Chapter6.WALL_TOP + 0.18, Chapter6.WALL_Z), PI + rng.randf_range(-0.5, 0.5), Vector3(0, 5, 6))
	# seaweed on the sea wall's foot
	var _w := _weed_mat


static func _v2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
