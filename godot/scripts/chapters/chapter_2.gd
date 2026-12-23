class_name Chapter2
extends Chapter1
## Chapter 2 — The Kestrel.
## Dawn after the storm. Old Nell kept the lighthouse burning all night and
## no boat came in. At first light she sets Mira's paper boat on the ebbing
## tide at the harbour slipway: out past the breakwater and the lighthouse,
## along the rocks under the headland, through the gully between the stacks
## and across the open swell, to find the Kestrel drifting with a dead engine.
##
## It is Chapter 1's machinery (the same boat physics, camera, weather, HUD,
## saves) with its own course, world, story beats and ending.

const C2_START_S := 0.7
const SEA_Y := 0.0
const LIGHT2 := Vector3(-4.6, 0.0, -36.5)     # the lighthouse on the breakwater end
const SHIP := Vector3(78.0, 0.0, -96.0)       # a tall ship riding out the night at anchor
const QUAY_TOP := 1.4
const ARCH_S := 6.2                           # the sea arch over the gully

var kestrel: Node3D
var papa: Node3D
var _floating: Array = []                     # [{node, pos, yaw, ph}] storm wreckage riding the swell
var _swell_target := 0.0


func _init() -> void:
	number = 2
	title_text = "Chapter 2 — The Kestrel"
	checkpoints = [
		{"idx": 0, "s": C2_START_S, "name": "The slipway"},
		{"idx": 1, "s": 0.5, "name": "The lighthouse"},
		{"idx": 3, "s": 0.4, "name": "The gully"},
		{"idx": 4, "s": 1.0, "name": "Open water"},
	]
	pars = [45, 105, 25, 115]
	cp_beats = {1: ["tide", "light"], 2: ["rocks", "seal_rock", "gully"], 3: ["open", "ship"]}
	_route = [
		[0, 0.0, 22.0, 0.0],
		[1, 0.0, 16.0, -0.3],
		[2, 0.0, 10.0, 0.6], [2, 10.0, 17.0, -0.5], [2, 17.0, 24.0, 0.6], [2, 24.0, 33.0, -0.4],
		[3, 0.0, 13.0, 0.0],
		[4, 0.0, 12.0, -0.8], [4, 12.0, 26.0, 0.8], [4, 26.0, 40.0, 0.0],
		[5, 0.0, 20.0, 0.0],
	]


func _build_systems() -> void:
	super()
	# the morning after: the storm has passed; showers come and go
	weather.cycle = [["clearing", 70.0], ["drizzle", 40.0], ["clearing", 60.0], ["rain", 30.0]]
	if weather.kind == "changing":
		weather.set_kind("changing")
	ctl.rain_scale = 0.45
	audio.add_bed("amb_sea")
	ctl.air_dry = 0.012


func _make_intro() -> Ch1Intro:
	return Ch2Intro.new()


func start_pos() -> Vector3:
	return course.reaches[0].point(C2_START_S, 0.0)


func start_heading() -> float:
	var r: WaterCourse.Reach = course.reaches[0]
	return atan2(r.dir.x, r.dir.y)


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	# out of the harbour on the ebb, inside the breakwater
	var harb := c.add("harbour2", Vector2(0, 0), Vector2(0, -22), SEA_Y, SEA_Y, 1.3, 0.3)
	harb.cam_left = 1.2
	harb.cam_right = 2.5
	harb.bank = 1.0
	harb.cam_scale = 2.0
	harb.wind = 0.5
	harb.eddy = 0.6
	harb.open = true
	# round the breakwater end, under the lighthouse, where the tide races
	var mouth := c.add("mouth", Vector2(0, -22), Vector2(5, -36), SEA_Y, SEA_Y, 1.7, 0.42)
	mouth.cam_scale = 2.3
	mouth.wind = 1.0
	mouth.eddy = 1.4
	mouth.open = true
	# along the foot of the headland: rock ledges to starboard, the sea to port
	var head := c.add("headland", Vector2(5, -36), Vector2(16, -66), SEA_Y, SEA_Y, 2.4, 0.32)
	head.cam_scale = 2.4
	head.wind = 0.9
	head.eddy = 1.1
	head.open = true
	# the gully between the stacks: narrow, sheltered, the swell funnelled
	var gully := c.add("gully", Vector2(16, -66), Vector2(19, -78), SEA_Y, SEA_Y, 0.85, 0.5)
	gully.cam_scale = 1.6
	gully.wind = 0.4
	gully.eddy = 1.5
	gully.bank = 0.6
	gully.ceiling = 0.95           # under the sea arch
	# open water: the lobster-pot floats mark where the tide sets you back
	var open := c.add("open", Vector2(19, -78), Vector2(36, -112), SEA_Y, SEA_Y, 3.2, 0.2)
	open.cam_scale = 2.6
	open.wind = 1.15
	open.eddy = 1.0
	open.open = true
	# the Kestrel, drifting
	var kes := c.add("kestrel", Vector2(36, -112), Vector2(40, -124), SEA_Y, SEA_Y, 2.4, 0.12)
	kes.cam_scale = 2.4
	kes.wind = 1.0
	kes.open = true
	for r: WaterCourse.Reach in c.reaches:
		r.rain = 1.0


## How big the swell runs on each stretch (metres) and its wavelength.
func _swell_for(idx: int) -> Vector2:
	match idx:
		0: return Vector2(0.006, 1.4)
		1: return Vector2(0.022, 1.8)
		2: return Vector2(0.03, 2.1)
		3: return Vector2(0.026, 1.5)
		4: return Vector2(0.045, 2.4)
		_: return Vector2(0.04, 2.4)


# ------------------------------------------------------------- environment

func _build_environment() -> void:
	super()
	var hdr := Mats.tex("res://assets/hdri/dawn.hdr")
	if hdr:
		var psm := PanoramaSkyMaterial.new()
		psm.panorama = hdr
		env.sky.sky_material = psm
	_base_fog = 0.012
	env.fog_density = _base_fog
	env.fog_light_color = Color(0.78, 0.68, 0.6)
	env.fog_sun_scatter = 0.25
	env.adjustment_saturation = 1.0
	_base_sun = 1.8
	_dawn_sun()


func _dawn_sun() -> void:
	# low in the east, ahead and to the right of the boat: the sea shines
	sun.rotation_degrees = Vector3(-9, 155, 0)
	sun.light_color = Color(1.0, 0.78, 0.55)


func set_night(on: bool) -> void:
	super(on)
	if _beam:
		_beam.visible = on     # the beam only shows against a dark sky
	if not on:
		_dawn_sun()
		env.tonemap_exposure = 1.0
	else:
		# before dawn: only the lighthouse and the harbour lamps
		sun.rotation_degrees = Vector3(-30, 120, 0)


func _sun_energy() -> float:
	if night:
		return 0.2
	return _base_sun * lerpf(1.0, 0.55, weather.storminess)


func _menu_place() -> void:
	ctl.place(course.reaches[0].point(C2_START_S, 0.0), start_heading(), 0.08)


func _menu_audio() -> void:
	audio.play_music("music_dawn", 0.5)
	_set_beds({"amb_sea": 0.5, "amb_channel": 0.3})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.04
	cam.shot(Vector3(0.6 + sin(a) * 0.8, 2.3, 4.6), Vector3(-3.0, 3.5, -34.0), 0.0, 55.0)


# ------------------------------------------------------------------ world

func _build_world() -> void:
	critters = Critters.new()
	critters.name = "Critters"
	add_child(critters)
	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	wildlife.course = course
	add_child(wildlife)
	traffic = BoatTraffic.new()
	traffic.name = "Boats"
	traffic.colliders = colliders
	traffic.wildlife = wildlife
	add_child(traffic)
	var b := WorldBuilder.new()
	Buildings.define_materials(b)
	HarbourKit.define_materials(b)
	b.define("coping", Mats.pbr("concrete", 1.0, {"wetness": 0.45, "tint": Color(0.95, 0.94, 0.9), "streaks": 0.4}))
	b.define("slip", Mats.pbr("concrete", 0.8, {"wetness": 0.95, "streaks": 0.3, "tint": Color(0.7, 0.72, 0.68)}))
	b.define("weed_band", Mats.std(Color(0.16, 0.2, 0.09), 0.35), false)
	b.define("float_paint", Mats.std(Color(0.95, 0.45, 0.08), 0.45))
	b.define("pole", Mats.std(Color(0.25, 0.22, 0.18), 0.8))
	b.define("flag", Mats.std(Color(0.85, 0.12, 0.08), 0.7))
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	_build_harbour2(b, world)
	b.flush(world)
	_build_coast(world)
	_build_open_sea(b, world)
	b.flush(world)
	_build_kestrel(world)
	_build_water(world)
	_light_lighthouse()
	if _beam:
		_beam.visible = night
	for n in get_tree().get_nodes_in_group("lamp_light"):
		var l := n as Light3D
		l.set_meta("day_energy", l.light_energy)
		lamp_lights.append(l)


## The harbour at first light: the slipway, the breakwater running out to the
## lighthouse, moored boats, and the town along the quay behind.
func _build_harbour2(b: WorldBuilder, world: Node3D) -> void:
	b.zone = "harbour2"
	# the breakwater, along the port side all the way out
	var bw0 := Vector3(-4.8, -3.0, 6.0)
	var bw1 := Vector3(-1.45, QUAY_TOP, -35.0)
	b.k("quay").box(bw0, bw1)
	b.k("coping").box(Vector3(-4.9, QUAY_TOP - 0.15, -35.1), Vector3(-1.35, QUAY_TOP + 0.08, 6.0), Color(0.86, 0.85, 0.82))
	# weed and barnacles at the tide line
	b.k("weed_band").face([Vector3(-1.44, -0.12, 6.0), Vector3(-1.44, -0.12, -35.0), Vector3(-1.44, 0.22, -35.0), Vector3(-1.44, 0.22, 6.0)], Vector3.RIGHT)
	# big rocks piled against its seaward face (armour)
	var arm := 0
	var z := 2.0
	while z > -36.0:
		var rk := Scans.place(world, "coast_land_rocks_03", Vector3(-6.4 + rng.randf_range(-0.6, 0.4), -0.25, z), rng.randf() * TAU, rng.randf_range(0.2, 0.28), 0.3)
		rk.name = "Armour%d" % arm
		arm += 1
		z -= rng.randf_range(4.0, 6.0)
	# bollards and iron rings along the breakwater top
	z = 3.0
	while z > -33.0:
		TownKit.bollard(b, Vector3(-1.75, QUAY_TOP, z))
		z -= 5.0
	# the lighthouse, already lit: Nell kept it burning
	lighthouse_lamp = HarbourKit.lighthouse(b, world, LIGHT2)
	b.k("quay").cylinder(LIGHT2 + Vector3(0, -3.0, 0), LIGHT2 + Vector3(0, QUAY_TOP, 0), 3.4, 18)
	# the slipway the boat is launched from, and the quay along the town
	b.k("slip").face([Vector3(-1.4, -0.6, -1.5), Vector3(1.6, -0.6, -1.5), Vector3(1.6, QUAY_TOP, 4.0), Vector3(-1.4, QUAY_TOP, 4.0)], Vector3(0, 0.9, -0.4))
	b.k("quay").box(Vector3(1.6, -3.0, 2.2), Vector3(30.0, QUAY_TOP, 7.0))
	b.k("coping").box(Vector3(1.6, QUAY_TOP - 0.15, 2.05), Vector3(30.0, QUAY_TOP + 0.08, 2.4), Color(0.86, 0.85, 0.82))
	b.k("cobble").face([Vector3(-4.8, QUAY_TOP, 4.0), Vector3(30.0, QUAY_TOP, 4.0), Vector3(30.0, QUAY_TOP, 9.0), Vector3(-4.8, QUAY_TOP, 9.0)], Vector3.UP)
	# the harbour-front houses, their backs to the hill
	b.zone = "town2"
	Buildings.row(b, Vector3(-4.0, QUAY_TOP, 9.0), Vector3(1, 0, 0), Vector3(0, 0, 1), [
		{"w": 5.0, "style": "plaster", "tint": Color(0.93, 0.9, 0.82)},
		{"w": 4.6, "style": "brick2", "shop": 2},
		{"w": 5.2, "style": "plaster", "tint": Color(0.78, 0.86, 0.9), "lit": [true, false, false]},
		{"w": 4.8, "style": "brick"},
		{"w": 5.0, "style": "plaster", "tint": Color(0.94, 0.84, 0.72), "shop": 6},
		{"w": 5.4, "style": "plaster", "tint": Color(0.86, 0.9, 0.8)},
	], rng, world)
	b.zone = "harbour2"
	# harbour clutter on the quay: scanned crates, barrels, a lamp, a lifebuoy
	Scans.place(world, "wooden_barrels_01", Vector3(6.0, QUAY_TOP, 5.2), 0.3, 0.6)
	Scans.place(world, "wooden_crate_01", Vector3(3.2, QUAY_TOP, 3.4), 0.2)
	Scans.place(world, "wooden_crate_01", Vector3(3.3, QUAY_TOP + 0.35, 3.45), -0.1)
	Scans.place(world, "Barrel_01", Vector3(9.5, QUAY_TOP, 3.2), 0.0, 0.8)
	Scans.place(world, "plastic_crate_01", Vector3(4.4, QUAY_TOP, 3.0), 0.6)
	Scans.place(world, "trashbag", Vector3(12.0, QUAY_TOP, 4.8), 0.0)
	for lx: float in [-3.0, 8.0, 19.0]:
		var lamp := Scans.place(world, "street_lamp_01", Vector3(lx, QUAY_TOP, 3.0), PI, 1.0)
		var ll := OmniLight3D.new()
		ll.light_color = Color(1.0, 0.74, 0.45)
		ll.light_energy = 0.6
		ll.omni_range = 6.0
		ll.position = Vector3(0, 3.6, 0)
		ll.add_to_group("lamp_light")
		lamp.add_child(ll)
	var lb := Scans.place(world, "lifebuoy", Vector3(-1.38, QUAY_TOP - 0.55, -6.0), PI * 0.5, 0.9)
	lb.rotation.z = 0.0
	# fishing boats on their moorings inside the harbour, a launch alongside
	var yaw := 0.0
	traffic.add_moored(BoatKit.fishing_boat(7.5, Color(0.55, 0.12, 0.1), 21), Vector3(6.0, SEA_Y, -6.0), yaw + 0.1, 1.0)
	traffic.add_moored(BoatKit.fishing_boat(8.0, Color(0.15, 0.35, 0.25), 22), Vector3(9.5, SEA_Y, -14.0), yaw - 0.15, 1.0)
	traffic.add_moored(BoatKit.fishing_boat(7.0, Color(0.2, 0.22, 0.28), 23, true), Vector3(5.2, SEA_Y, -19.0), yaw + 0.05, 1.0)
	traffic.add_moored(BoatKit.launch(Color(0.85, 0.82, 0.74), Color(0.4, 0.2, 0.1), 24, false), Vector3(3.6, SEA_Y, -1.0), yaw, 0.8)
	traffic.add_moored(BoatKit.rowing_boat(Color(0.2, 0.36, 0.5), Color(0.92, 0.88, 0.76), 25), Vector3(3.0, SEA_Y, -9.0), yaw + 0.4, 0.8)
	# the channel marker off the breakwater end
	var mk := _harbour_marker()
	Scans.place(world, "lateral_sea_marker", mk, 0.0, 0.8, 0.12)
	colliders.circle(_xz(mk), 1.2, 1.0, "buoy")
	# gulls on the breakwater
	wildlife.add_gull(Vector3(-1.8, QUAY_TOP + 0.55, -12.0), PI * 0.5, Vector3(10.0, 6.0, -20.0), 2.4, Vector3(0.0, 0, -12.5))
	wildlife.add_gull(Vector3(-1.8, QUAY_TOP + 0.55, -26.0), PI * 0.4, Vector3(14.0, 7.0, -30.0), 2.6, Vector3(0.5, 0, -26.5))


## Where the channel marker stands, off the breakwater end.
func _harbour_marker() -> Vector3:
	return course.reaches[1].point(9.0, 3.6, 0.0)


## The headland: a long cliff to starboard with rock shelves at its foot,
## stacks out in the water, and the gully between two of them.
func _build_coast(world: Node3D) -> void:
	var R := course.reaches
	var hd: WaterCourse.Reach = R[2]
	var gy: WaterCourse.Reach = R[3]
	# the cliff, parallel to the shore, standing back from the ledges
	var cyaw := atan2(-hd.dir.y, hd.dir.x)      # its long side (x) along the shore
	var cl := Scans.place(world, "coastal_cliff_01", hd.point(hd.length * 0.5, 9.5, -0.6), cyaw, 0.55)
	cl.name = "Cliff"
	# grassy top of the headland behind the cliff
	var top := MeshKit.new()
	var tops := [hd.point(-6.0, 11.0, 5.0), hd.point(hd.length + 20.0, 11.0, 5.0), hd.point(hd.length + 20.0, 60.0, 9.0), hd.point(-6.0, 60.0, 9.0)]
	top.face(tops, Vector3.UP, Color(0.36, 0.4, 0.22))
	var tm := MeshInstance3D.new()
	tm.mesh = top.build(Mats.pbr("soil", 3.0, {"tint": Color(0.55, 0.62, 0.38)}))
	world.add_child(tm)
	# rock shelves along the starboard edge, waves breaking on them
	var s := 1.0
	var i := 0
	while s < hd.length:
		var p := hd.point(s, hd.hw(s) + 1.6 + rng.randf_range(-0.3, 0.6), 0.0)
		Scans.place(world, "coast_rocks_01" if i % 2 == 0 else "coast_rocks_02", p, rng.randf() * TAU, rng.randf_range(0.07, 0.1), 0.55)
		# their seaward edges: a line of hard knocks
		colliders.circle(_xz(hd.point(s, hd.hw(s) + 0.3)), 0.5, 1.0, "rock")
		s += rng.randf_range(4.0, 6.0)
		i += 1
	# stacks out in the water to steer round
	for spec: Array in [[2, 6.0, -0.9, 0.16], [2, 13.5, 1.1, 0.14], [2, 20.0, -1.4, 0.18], [2, 27.5, 0.9, 0.15]]:
		var rr: WaterCourse.Reach = R[spec[0]]
		var p: Vector3 = rr.point(spec[1], spec[2], 0.0)
		var st := Scans.place(world, "rock_moss_set_01", p, rng.randf() * TAU, spec[3], 0.25)
		st.name = "Stack"
		colliders.circle(_xz(p), 0.55 * float(spec[3]) / 0.16, 1.0, "rock")
	# the gully: rock walls both sides
	s = -1.0
	while s < gy.length + 1.5:
		for side: float in [-1.0, 1.0]:
			# the scanned set is ~8 m across: keep its inner edge at the channel side
			var sc := rng.randf_range(0.34, 0.42)
			var p2 := gy.point(s, side * (gy.hw(s) + 0.1 + 4.0 * sc), 0.0)
			Scans.place(world, "rock_moss_set_01", p2, rng.randf() * TAU, sc, 0.12)
		s += 2.6
	# a sea arch over the middle of the gully: shelter to dry out under
	var a0 := gy.point(ARCH_S, 0.0, 0.0)
	var lintel := Scans.place(world, "coast_land_rocks_03", a0 + Vector3(0, 1.1, 0), atan2(gy.dir.x, gy.dir.y), 0.55, 0.0)
	lintel.name = "SeaArch"
	for side: float in [-1.0, 1.0]:
		var pier := Scans.place(world, "rock_moss_set_01", gy.point(ARCH_S, side * (gy.hw(ARCH_S) + 0.15 + 4.0 * 0.3), 0.0), rng.randf() * TAU, 0.3, 0.0)
		pier.scale.y = 0.66      # tall enough to carry the lintel
	# a scattering of low rocks off the port side of the headland reach
	for k in 6:
		var p3 := hd.point(3.0 + k * 5.0, -hd.hw(0.0) - 2.0 - rng.randf() * 2.0, 0.0)
		Scans.place(world, "coast_land_rocks_03", p3, rng.randf() * TAU, rng.randf_range(0.12, 0.2), 0.45)
	# gulls on the stacks
	var st0: WaterCourse.Reach = R[2]
	wildlife.add_gull(st0.point(13.5, 1.1, 0.35), PI, st0.point(30.0, -8.0, 6.0), 2.2, st0.point(12.0, 0.6, 0.0))


## Open water: lobster-pot floats along the edges, storm wreckage riding the
## swell, a launch crossing, and a tall ship at anchor on the horizon.
func _build_open_sea(b: WorldBuilder, world: Node3D) -> void:
	b.zone = "open"
	var R := course.reaches
	for idx: int in [1, 2, 4, 5]:
		var rr: WaterCourse.Reach = R[idx]
		var s := 1.5
		while s < rr.length:
			for side: float in ([-1.0] if idx == 2 else [-1.0, 1.0]):
				_pot_float(b, world, rr.point(s, side * (rr.hw(s) + 0.4), 0.0), s * 1.7 + side)
			s += 4.5
	# wreckage from the night's storm
	var wreck := [[4, 6.0, 1.2, "wooden_crate_01", 0.5], [4, 15.0, -1.6, "Barrel_01", 0.35], [4, 22.0, 0.3, "cardboard_box_01", 0.6],
		[4, 30.0, -0.6, "plastic_crate_01", 0.7], [2, 17.0, -1.4, "wooden_crate_01", 0.45], [5, 4.0, 1.1, "trashbag", 0.5],
		[1, 13.0, -0.9, "can_rusted", 0.6], [4, 9.0, -2.2, "rubber_duck_toy", 0.35]]
	for w: Array in wreck:
		var rr: WaterCourse.Reach = R[w[0]]
		var p: Vector3 = rr.point(w[1], w[2], 0.0)
		var n := Scans.make(w[3])
		world.add_child(n)
		var bx := Scans.bounds(n)
		var sink: float = w[4]
		_floating.append({"node": n, "pos": p - Vector3(0, bx.position.y + bx.size.y * sink, 0), "yaw": rng.randf() * TAU, "ph": rng.randf() * 10.0})
		colliders.circle(_xz(p), maxf(bx.size.x, bx.size.z) * 0.5 + 0.03, 0.9, "wreck")
	# a launch crossing the open water, its wake to ride
	var ow: WaterCourse.Reach = R[4]
	var ln := BoatKit.launch(Color(0.8, 0.8, 0.76), Color(0.5, 0.12, 0.1), 31)
	traffic.add_shuttle(ln, [ow.point(20.0, -16.0, 0.0), ow.point(20.0, 16.0, 0.0)], 2.2, 5.0, 6.0)
	# the tall ship on the horizon
	var ship := Scans.place(world, "ship_pinnace", SHIP, 2.2, 1.0, 0.07)
	ship.name = "TallShip"
	var ship2 := BoatKit.fishing_boat(8.0, Color(0.5, 0.45, 0.2), 32)
	traffic.add_moored(ship2, Vector3(58.0, SEA_Y, -70.0), 1.2, 1.4)
	# a gull riding the swell out here, lifting off as the boat comes by
	wildlife.add_gull(ow.point(25.0, 0.9, 0.02), 0.0, ow.point(40.0, 8.0, 6.0), 1.6, ow.point(24.0, 0.6, 0.0))


func _pot_float(b: WorldBuilder, world: Node3D, p: Vector3, yaw: float) -> void:
	# fishermen mark their pots with old plastic cans (photo-scanned), lying
	# half under, a cane and a rag of flag lashed on
	var can := Scans.make("plastic_jerrycan", 0.8, false)
	world.add_child(can)
	can.position = p + Vector3(0, -0.1, 0)
	can.rotation = Vector3(0, yaw, PI * 0.5)
	b.k("pole").cylinder(p + Vector3(0, 0.0, 0), p + Vector3(0, 0.95, 0), 0.015, 5)
	b.k("flag").box(p + Vector3(0.0, 0.78, -0.005), p + Vector3(0.22, 0.94, 0.005))


## The Kestrel, broadside on and drifting, Papa on deck.
func _build_kestrel(world: Node3D) -> void:
	var kr: WaterCourse.Reach = course.reaches[5]
	var at := kr.point(kr.length + 3.2, 0.6, 0.0)
	var yaw := atan2(-kr.dir.x, -kr.dir.y) + PI * 0.5
	kestrel = make_kestrel()
	traffic.add_moored(kestrel, at, yaw, 1.5)
	papa = kestrel.get_node("Papa")
	papa.position = Vector3(1.0, 0.74, -0.6)
	papa.rotation.y = PI * 0.5
	# his deck lamp, still burning from the night
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.position = Vector3(0, 2.4, 1.0)
	kestrel.add_child(l)
	colliders.circle(_xz(kr.point(kr.length + 1.0, 0.6)), 0.4, 0.5, "kestrel")


## Papa's boat: a blue fishing boat with her name on the bow, Papa aboard.
static func make_kestrel() -> Node3D:
	var k := BoatKit.fishing_boat(8.0, Color(0.1, 0.3, 0.45), 40)
	k.name = "Kestrel"
	for sx: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "KESTREL"
		lbl.font_size = 96
		lbl.pixel_size = 0.004
		lbl.modulate = Color(0.95, 0.94, 0.9)
		lbl.outline_size = 0
		lbl.position = Vector3(sx * 1.33, 0.55, -2.4)
		lbl.rotation.y = sx * PI * 0.5
		k.add_child(lbl)
	var pp := PersonKit.make("papa")
	pp.name = "Papa"
	k.add_child(pp)
	PersonKit.pose(pp, "stand")
	return k


func _build_water(world: Node3D) -> void:
	# one sea: a big plane, finely divided near the course so the swell shows
	var m := Mats.water(1.0, Vector2(0.06, -0.12), Color(0.05, 0.1, 0.12))
	m.set_shader_parameter("wave_tile", 0.9)
	m.set_shader_parameter("wave_strength", 0.35)
	m.set_shader_parameter("absorb", Vector3(3.0, 1.6, 1.2))
	m.set_shader_parameter("streaks", 0.15)
	var near := PlaneMesh.new()
	near.size = Vector2(110, 160)
	near.subdivide_width = 180
	near.subdivide_depth = 260
	var mi := MeshInstance3D.new()
	mi.mesh = near
	mi.material_override = m
	mi.position = Vector3(25, SEA_Y, -62)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Water_sea"
	world.add_child(mi)
	# the far sea, flat, to the horizon
	var k := MeshKit.new()
	var y := SEA_Y - 0.002
	k.face([Vector3(-30, y, -142), Vector3(-30, y, 18), Vector3(-400, y, 18), Vector3(-400, y, -142)], Vector3.UP)
	k.face([Vector3(80, y, -142), Vector3(80, y, 18), Vector3(400, y, 18), Vector3(400, y, -142)], Vector3.UP)
	k.face([Vector3(-400, y, -142), Vector3(400, y, -142), Vector3(400, y, -500), Vector3(-400, y, -500)], Vector3.UP)
	var far := MeshInstance3D.new()
	far.mesh = k.build()
	far.material_override = m
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.name = "Water_far"
	world.add_child(far)


func _build_light_volumes(_world: Node3D) -> void:
	pass


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	# lucky stars, blown out to sea in the storm
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[0, 8.0, 0.4], [0, 17.0, -0.5], [1, 7.0, 0.6], [2, 4.0, 0.5], [2, 16.5, -0.2], [2, 29.0, 1.2],
		[3, 6.0, 0.0], [4, 7.0, -1.8], [4, 18.0, 1.6], [4, 33.0, -0.4], [5, 6.0, 0.8]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "c2star%d" % (i + 1))
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 7)
	debris.add_leaves(20, 0, 1)
	var tw := Props.twig_mesh()
	debris.add_floater(tw, 0.05, 0.007, 0, 1, 0.002, Vector3(0.5, 0.5, 0.1))
	debris.add_floater(Props.bottle_mesh(), 0.1, 0.033, 2, 4, 0.02)


# ----------------------------------------------------------------- frame

func _physics_process(dt: float) -> void:
	super(dt)
	# the swell builds as the boat leaves the harbour
	var idx := ctl.hint if ctl and ctl.hint >= 0 else 0
	var sw := _swell_for(idx)
	if ctl and ctl.where and idx < course.reaches.size() - 1:
		# ease into the next stretch's sea over its last few metres
		var r := ctl.where.reach
		var k := clampf((ctl.where.s - (r.length - 4.0)) / 4.0, 0.0, 1.0)
		var nx := _swell_for(idx + 1)
		sw = sw.lerp(nx, k)
	Swell.amp = lerpf(Swell.amp, sw.x, 1.0 - exp(-dt * 0.5))
	Swell.length = lerpf(Swell.length, sw.y, 1.0 - exp(-dt * 0.5))
	Swell.dir = Vector2(-0.35, 1.0).normalized()
	for f: Dictionary in _floating:
		var n: Node3D = f.node
		var p: Vector3 = f.pos
		var s3 := Swell.at(p.x, p.z)
		n.position = p + Vector3(0, s3.x + sin(_t * 1.3 + float(f.ph)) * 0.01, 0)
		n.rotation = Vector3(atan(s3.z) * 0.8, float(f.yaw) + sin(_t * 0.2 + float(f.ph)) * 0.3, -atan(s3.y) * 0.8)


func _check_world_events(_dt: float) -> void:
	var w := ctl.where
	if w == null:
		return
	for c: Dictionary in crayons:
		if not c.got and Vector2(ctl.pos.x, ctl.pos.z).distance_to(Vector2(c.pos.x, c.pos.z)) < 0.16:
			c.got = true
			c.node.visible = false
			audio.sfx("sfx_pickup", -7.0, 0.02)
			_update_crayon_label()
			if not benchmark:
				hud.flash("A lucky star — %d of %d" % [_star_count(), _star_total()], 2.0)
	_beat("tide", w.idx == 0 and w.s > 3.0, "The tide is going out. It will carry me — just keep off the wall.")
	_beat("light", w.idx == 1 and w.s > 2.0, "Nell's lighthouse. It burned all night, and still no Kestrel.")
	_beat("rocks", w.idx == 2 and w.s > 2.0, "Rocks under the headland. The waves break white on them — stay out in the swell.")
	_beat("seal_rock", w.idx == 2 and w.s > 18.0, "Papa calls these the Teeth. He always goes round the outside.")
	_beat("gully", w.idx == 3 and w.s > 0.5, "The gully — narrow, but the sea is calmer in here.")
	_beat("open", w.idx == 4 and w.s > 1.5, "Open sea. The swell is bigger out here: let it lift you, don't fight it.")
	_beat("ship", w.idx == 4 and w.s > 8.0, "A tall ship riding at anchor. Even she waited out the storm.")
	_beat("launch2", w.idx == 4 and w.s > 15.0, "A launch — ride its wake, but not too close.")
	_beat("see", w.idx == 5 and w.s > 1.0, "There — a blue hull, low in the water. KESTREL.")
	if w.idx == 5 and w.s > w.reach.length - 1.2 and state == "play":
		_begin_outro()
	ctl.sheltered = w.idx == 3 and absf(w.s - ARCH_S) < 2.2
	_beat("arch", ctl.sheltered, "Under the rock arch — out of the wind and the showers. The paper can dry a little.")


func _update_crayon_label() -> void:
	hud.crayon_label.text = "Stars  %d / %d" % [_star_count(), _star_total()]


func _on_went_over(_height: float) -> void:
	pass


func _on_landed(height: float) -> void:
	audio.sfx_at("sfx_splash_big" if height > 0.5 else "sfx_splash_small", ctl.pos, 0.0)


func _audio_zones() -> void:
	if state == "menu":
		return
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "harbour2"
	var v := {}
	match n:
		"harbour2":
			v = {"amb_sea": 0.35, "amb_channel": 0.4, "amb_rain_open": 0.6 * weather.rain}
		"gully":
			v = {"amb_sea": 0.6, "amb_waterfall": 0.45, "amb_channel": 0.6, "amb_rain_open": 0.6 * weather.rain}
		"headland":
			v = {"amb_sea": 0.85, "amb_waterfall": 0.3, "amb_rain_open": 0.7 * weather.rain}
		_:
			v = {"amb_sea": 1.0, "amb_rain_open": 0.8 * weather.rain}
	_set_beds(v)
	if state == "play" and not benchmark:
		var track := "harbour"
		match n:
			"gully": track = "tunnel"
			"open", "kestrel": track = "dawn"
		if weather.storminess > 0.75:
			track = "storm"
		audio.zone_music(track, 0.3)
	audio.echo(n == "gully")
	env.fog_light_color = env.fog_light_color.lerp(Color(0.05, 0.06, 0.08) if night else Color(0.78, 0.68, 0.6), 0.05)


# ------------------------------------------------------------------ ending

func _begin_outro() -> void:
	_rate_stretch(_cp)
	state = "outro"
	ctl.invulnerable = true
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	audio.play_music("music_mira", 0.7)
	var kp := kestrel.global_position
	var bp := ctl.pos
	var side := (bp - kp).normalized()
	cam.shot(bp + side * 2.0 + Vector3(0, 0.5, 0), kp + Vector3(0, 1.2, 0), 2.0, 45.0)
	hud.say("The Kestrel. Her engine is silent; she rolls in the swell, drifting.", 4.0)
	await get_tree().create_timer(4.2).timeout
	if state != "outro":
		return
	# Papa sees it, and comes to the rail on that side
	var loc := kestrel.to_local(bp)
	var sx := signf(loc.x) if absf(loc.x) > 0.01 else 1.0
	papa.position = Vector3(sx * 0.95, 0.74, 0.45)
	papa.rotation.y = sx * PI * 0.5
	PersonKit.pose(papa, "work")
	cam.shot(kp + side * 5.0 + Vector3(0, 2.0, 0), papa.global_position + Vector3(0, 1.4, 0), 2.0, 32.0)
	hud.say("A man on deck, grey with tiredness, leans over the rail. Something small and yellow on the water.", 4.5)
	await get_tree().create_timer(4.6).timeout
	ctl.state = "frozen"
	var hand := papa.global_position + Vector3(0, 1.1, 0) + (bp - papa.global_position).normalized() * 0.4
	var lift := create_tween()
	lift.tween_property(boat, "global_position", hand, 2.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.2).timeout
	PersonKit.pose(papa, "stand")
	cam.shot(papa.global_position + papa.global_basis.z * 1.6 + Vector3(0, 1.6, 0), papa.global_position + Vector3(0, 1.45, 0), 1.5, 35.0)
	hud.say("Inside, in his daughter's crayon: \"PAPA — COME HOME. THE LIGHT IS FOR YOU.\"", 5.0)
	await get_tree().create_timer(5.2).timeout
	# he turns, and sees the lighthouse beam sweeping the dawn
	var lh := LIGHT2 + Vector3(0, 15.0, 0)
	cam.shot(kp + (kp - lh).normalized() * 6.0 + Vector3(0, 3.0, 0), lh, 3.0, 40.0)
	hud.say("Far behind, the lighthouse is still turning. Nell kept it lit all night — so he could find his way.", 5.0)
	await get_tree().create_timer(5.4).timeout
	hud.say("He goes below. A cough, a splutter… the engine catches.", 4.0)
	audio.sfx("sfx_engine", -3.0, 0.0)
	await get_tree().create_timer(4.0).timeout
	PersonKit.pose(papa, "wave")
	var home := create_tween()
	home.tween_property(kestrel, "rotation:y", kestrel.rotation.y + PI * 0.6, 6.0).set_trans(Tween.TRANS_SINE)
	cam.shot(kp + Vector3(-9.0, 4.0, 6.0), kp + Vector3(0, 1.0, 0), 4.0, 40.0)
	hud.say("The Kestrel turns for home, a paper boat on her wheelhouse sill.", 5.0)
	await get_tree().create_timer(6.0).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best: float = SaveGame.get_value("record", "best_time_2", 0.0)
	var new_best := best <= 0.0 or play_time < best
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_time_2", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 2), false)
	SaveGame.set_value("record", "stars_best_2", maxi(int(SaveGame.get_value("record", "stars_best_2", 0)), _star_count()))
	var best_txt := "New best time!" if new_best else "Best  %d:%02d" % [int(best) / 60, int(best) % 60]
	hud.show_end("Complete!\n\nTime  %d:%02d   (%s)     Paper  %d%%\nLucky stars  %d / %d\n\n%s\n\nNext: Chapter 3 — Homecoming" % [mins, secs, best_txt, int((1.0 - ctl.wet) * 100.0), _star_count(), _star_total(), _bank_run()])
	if benchmark:
		_show_bench()


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
