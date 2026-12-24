class_name Chapter6
extends Chapter2
## Chapter 6 — The Drowned Village.
## The old keeper's chart leads up the coast to Saltmere, the fishing village
## the sea took fifty years ago when the sea wall broke. At low tide its
## streets are a few hand-spans deep, its rooftops and its church tower stand
## out of the water, and in the tower, tied to the end of the bell rope, is a
## little tin. Papa anchors outside the wall; the paper boat goes in.
##
## The new idea: the tide. On the way in the water is low: cobbles, kerbs,
## pews and walls stand out of it, and the way through is narrow. Take the
## tin and the tide turns: the water climbs, the flood pushes back against
## you, the low lychgate in the churchyard will close if you dawdle, and the
## garden walls and the sea wall itself go under, so the boat can sail out
## over the top of them to the Kestrel.

const C6_START_S := 3.0
const R6_SEA := 0
const R6_HIGH := 1
const R6_LANES := 2
const R6_SQUARE := 3
const R6_NAVE := 4
const R6_TOWER := 5
const R6_YARD := 6
const R6_GATE := 7
const R6_BACK := 8
const R6_GARDENS := 9
const R6_OUT := 10
const TIDE_LOW := -0.6           # low water (absolute y)
const TIDE_HIGH := 0.75
const TIDE_RATE := 0.011         # metres a second, once the tide has turned
const FLOOR := -1.0              # the village streets
const WALL_Z := -19.5            # the old sea wall, along x
const BREACH := 1.3              # half width of the gap the sea made in it
const WALL_TOP := 0.5            # the tide covers it near the top of the flood
const GATE_TOP := 0.12           # underside of the lychgate's beam
const GATE_SHUT := 0.12          # it's shut once the water is this close to the beam
const BELL_S := 1.2              # the bell rope, along the tower reach
const KES6 := Vector3(4.2, 0.0, 3.4)
const NAVE_HW := 4.0             # inside half width of the church
const BELL_Y := 10.4
const BLOCK := [3.0, 28.0, 1.2]  # the old ropewalk down the middle of the lanes: s0, s1, half width
## Cobble humps and kerbs that stand out of the water at low tide: [idx, s0, s1, d0, d1, top]
const SHOALS := [[R6_HIGH, 8.0, 12.5, -1.7, -0.75, -0.45], [R6_HIGH, 19.0, 24.0, 0.7, 1.7, -0.45],
	[R6_LANES, 7.0, 10.0, -3.4, -2.35, -0.42], [R6_LANES, 13.0, 16.0, -2.25, -1.2, -0.42],
	[R6_LANES, 19.0, 22.0, -3.4, -2.35, -0.42], [R6_LANES, 24.5, 27.0, -2.25, -1.2, -0.42]]
## Sunken rowing boats in Chapel Row: [s, d, yaw off]
const WRECKS := [[9.0, 2.5, 0.08], [18.5, 1.95, -0.1], [25.0, 2.7, 0.05]]
const PEW_S := [2.2, 3.4, 4.6, 5.8, 7.0, 8.2, 9.4]
const PEW_TOP := TIDE_LOW + 0.16
## Garden walls across the way out: [s, top]
const GARDEN_WALLS := [[6.0, 0.45], [13.0, 0.55]]
## Where the tide stands, by checkpoint, after it has turned: seconds since.
const CP_RISE := {5: 8.0, 6: 35.0, 7: 90.0}
const EPILOGUE := "That evening Mira climbs the lighthouse steps with the tin. Inside, folded small, is a letter in faded pencil:\n\n\"My Nell — the light has failed and the wall won't hold. I'm going to ring the bell. If this finds you, you'll know why I didn't come home. Keep the light. Love, Dad.\"\n\nOld Nell reads it twice. Then she sits a long time looking out at the sea, and behind her, on the wall, the barometer falls faster than she has ever seen it fall.\n\nNext: Chapter 7 — The Last Light"

var tide := TIDE_LOW
var rising := false
var rise_t := 0.0
var _tide_shown := -99.0
var _tidewalls: Array = []       # [{shape, a, b, top}] colliders that go under as the tide comes in
var _sea_meshes: Array = []      # the sea's meshes, which rise and fall
var _flood: Array = []           # forces that push back against the way out once the tide turns
var mira: Node3D
var _kes_yaw := 0.0
var _tin: Node3D
var _tin_hooked := false
var _rope: Node3D
var _bell: Node3D
var _bell_swing := 0.0
var _bell_next := 14.0
var _gate_warned := false
var _blocked_t := 0.0


func _init() -> void:
	number = 6
	title_text = "Chapter 6 — The Drowned Village"
	checkpoints = [
		{"idx": R6_SEA, "s": C6_START_S, "name": "The sea wall"},
		{"idx": R6_HIGH, "s": 0.4, "name": "The high street"},
		{"idx": R6_LANES, "s": 0.4, "name": "The lanes"},
		{"idx": R6_SQUARE, "s": 0.4, "name": "The square"},
		{"idx": R6_NAVE, "s": 0.4, "name": "The church"},
		{"idx": R6_YARD, "s": 1.2, "name": "The churchyard"},
		{"idx": R6_BACK, "s": 0.4, "name": "The back lanes"},
		{"idx": R6_GARDENS, "s": 0.4, "name": "The gardens"},
	]
	pars = [45, 75, 80, 45, 40, 35, 85, 130]
	cp_beats = {1: ["wall"], 2: ["street", "shoal"], 3: ["lanes"], 4: ["square"], 5: ["church", "tower"], 6: ["yard", "gate"], 7: ["back"]}
	_route = [
		[R6_SEA, 0.0, 30.0, 0.0],
		[R6_HIGH, 0.0, 7.0, 0.0], [R6_HIGH, 7.0, 13.5, 0.55], [R6_HIGH, 13.5, 18.0, 0.0], [R6_HIGH, 18.0, 25.0, -0.55], [R6_HIGH, 25.0, 40.0, 0.0],
		# Fish Lane, weaving between the humps
		[R6_LANES, 0.0, 2.5, -1.2], [R6_LANES, 2.5, 6.0, -2.3], [R6_LANES, 6.0, 10.5, -1.75], [R6_LANES, 10.5, 12.5, -2.3],
		[R6_LANES, 12.5, 16.5, -2.85], [R6_LANES, 16.5, 18.5, -2.3], [R6_LANES, 18.5, 22.5, -1.75], [R6_LANES, 22.5, 24.0, -2.3],
		[R6_LANES, 24.0, 27.5, -2.85], [R6_LANES, 27.5, 29.5, -2.0], [R6_LANES, 29.5, 40.0, -0.6],
		[R6_SQUARE, 0.0, 3.0, 0.0], [R6_SQUARE, 3.0, 10.5, 1.6], [R6_SQUARE, 10.5, 20.0, 0.0],
		[R6_NAVE, 0.0, 20.0, 0.0], [R6_TOWER, 0.0, 10.0, 0.0],
		[R6_YARD, 0.0, 30.0, 0.0], [R6_GATE, 0.0, 10.0, 0.0], [R6_BACK, 0.0, 40.0, 0.0],
		[R6_GARDENS, 0.0, 40.0, 0.0], [R6_OUT, 0.0, 30.0, 0.0],
	]


func _build_systems() -> void:
	super()
	# a still grey-gold morning, no rain
	weather.cycle = [["clearing", 999.0]]
	weather.set_kind("clearing")
	ctl.rain_scale = 0.0
	ctl.air_dry = 0.01
	for bed: String in ["amb_sea", "amb_wind", "amb_channel", "amb_birds", "amb_brook"]:
		audio.add_bed(bed)


func _apply_option(key: String, value: String, store := true) -> void:
	super(key, value, store)
	if key == "weather":
		weather.set_kind("clearing")


func _make_intro() -> Ch1Intro:
	return Ch6Intro.new()


func start_pos() -> Vector3:
	return course.reaches[R6_SEA].point(C6_START_S, 0.0)


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	var sea := c.add("sea", Vector2(0, 0), Vector2(0, -22), TIDE_LOW, TIDE_LOW, 2.6, 0.25)
	sea.half_w_end = BREACH - 0.15
	sea.cam_scale = 2.2
	sea.wind = 0.7
	sea.eddy = 0.6
	var hi := c.add("highstreet", Vector2(0, -22), Vector2(3, -56), TIDE_LOW, TIDE_LOW, 1.7, 0.26)
	hi.cam_scale = 1.8
	hi.wind = 0.4
	hi.eddy = 0.5
	var ln := c.add("lanes", Vector2(3, -56), Vector2(6, -88), TIDE_LOW, TIDE_LOW, 3.4, 0.26)
	ln.cam_scale = 1.7
	ln.wind = 0.3
	ln.eddy = 0.6
	var sq := c.add("square", Vector2(6, -88), Vector2(18, -100), TIDE_LOW, TIDE_LOW, 4.2, 0.22)
	sq.cam_scale = 2.1
	sq.half_w_end = 1.5
	sq.wind = 0.5
	sq.eddy = 0.4
	var nv := c.add("nave", Vector2(18, -100), Vector2(30, -100), TIDE_LOW, TIDE_LOW, 1.5, 0.2)
	nv.cam_scale = 1.5
	nv.wind = 0.0
	nv.eddy = 0.3
	nv.ceiling = 4.2
	var tw := c.add("tower", Vector2(30, -100), Vector2(33.5, -100), TIDE_LOW, TIDE_LOW, 1.1, 0.15)
	tw.cam_scale = 1.3
	tw.wind = 0.0
	tw.eddy = 0.2
	tw.ceiling = 7.5
	var yd := c.add("churchyard", Vector2(33.5, -100), Vector2(38, -94), TIDE_LOW, TIDE_LOW, 1.0, 0.32)
	yd.half_w_end = 2.0
	yd.cam_scale = 1.7
	yd.wind = 0.4
	yd.eddy = 0.8
	var gt := c.add("lychgate", Vector2(38, -94), Vector2(39.5, -89), TIDE_LOW, TIDE_LOW, 0.75, 0.32)
	gt.cam_scale = 1.3
	gt.wind = 0.2
	gt.ceiling = GATE_TOP - 0.03
	var bk := c.add("backlanes", Vector2(39.5, -89), Vector2(36, -50), TIDE_LOW, TIDE_LOW, 1.7, 0.32)
	bk.cam_scale = 1.8
	bk.wind = 0.3
	bk.eddy = 0.9
	var gd := c.add("gardens", Vector2(36, -50), Vector2(20, -14), TIDE_LOW, TIDE_LOW, 3.4, 0.3)
	gd.cam_scale = 2.0
	gd.wind = 0.6
	gd.eddy = 0.8
	var ot := c.add("out", Vector2(20, -14), Vector2(KES6.x + 0.6, KES6.z - 3.0), TIDE_LOW, TIDE_LOW, 3.0, 0.22)
	ot.open = true
	ot.cam_scale = 2.2
	ot.wind = 0.8
	for r: WaterCourse.Reach in c.reaches:
		r.rain = 0.0
	# Fish Lane is quicker: the water drains down it towards the square
	for s: float in [6.0, 14.0, 22.0]:
		c.add_force(_xz(ln.point(s, -2.3)), 3.5, ln.dir * 0.12)
	# once the tide turns, the flood pours in against the way out
	_flood.clear()
	for spec: Array in [[yd, 4.0], [gt, 2.5], [bk, 6.0], [bk, 16.0], [bk, 26.0], [bk, 34.0], [gd, 8.0], [gd, 18.0], [gd, 27.0]]:
		var rr: WaterCourse.Reach = spec[0]
		var f := c.add_force(_xz(rr.point(spec[1], 0.0)), 6.0, Vector2.ZERO)
		f.set_meta("push", -rr.dir * 0.1)
		_flood.append(f)


func _swell_for(idx: int) -> Vector2:
	match idx:
		R6_SEA, R6_OUT: return Vector2(0.02, 2.0)
		R6_SQUARE, R6_GARDENS: return Vector2(0.006, 1.6)
		_: return Vector2(0.002, 1.4)


# ------------------------------------------------------------- environment

func _build_environment() -> void:
	super()
	# a grey-gold morning, a little haze over the water
	_base_fog = 0.011
	env.fog_density = _base_fog
	env.fog_light_color = Color(0.78, 0.74, 0.68)
	env.adjustment_saturation = 0.92
	_base_sun = 1.6
	_dawn_sun()


func _dawn_sun() -> void:
	# low over the sea behind the boat: light straight down the streets, shadows thrown ahead
	sun.rotation_degrees = Vector3(-30, -17, 0)
	sun.light_color = Color(1.0, 0.84, 0.64)


func _journey_sky() -> float:
	return 0.0


func _menu_place() -> void:
	ctl.place(start_pos(), start_heading(), 0.05)


func _menu_audio() -> void:
	audio.play_music("music_saltmere", 0.45)
	_set_beds({"amb_sea": 0.6, "amb_birds": 0.3})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.04
	cam.shot(Vector3(-6.0 + sin(a) * 2.0, 3.2, 10.0), Vector3(8.0, 2.0, -60.0), 0.0, 50.0)


func _harbour_marker() -> Vector3:
	return Vector3(-6.0, TIDE_LOW, 4.0)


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
	b.define("pole", Mats.std(Color(0.25, 0.22, 0.18), 0.8))
	b.define("flag", Mats.std(Color(0.85, 0.12, 0.08), 0.7))
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	Ch6Land.build(self, b, world)
	b.flush(world)
	_build_kestrel6(world)
	_build_water(world)
	# every piece of the sea rises and falls with the tide (the patches share
	# one material; their names get made unique, so go by the material)
	var wm: Material = Mats.waters.back()
	for n in world.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).material_override == wm:
			_sea_meshes.append(n)
	_set_tide(TIDE_LOW)


func _sea_patches() -> Array:
	# lined up with the far sea's 20 m squares, so the two never overlap
	return [[20.0, -60.0, 80.0, 120.0], [0.0, 10.0, 40.0, 20.0]]


func _build_kestrel6(world: Node3D) -> void:
	kestrel = make_kestrel()
	world.add_child(kestrel)
	_kes_yaw = 0.35
	kestrel.position = KES6
	kestrel.rotation.y = _kes_yaw
	papa = kestrel.get_node("Papa")
	papa.position = Vector3(0.55, 0.74, -0.8)
	papa.rotation.y = PI
	PersonKit.pose(papa, "stand")
	mira = PersonKit.make("mira")
	mira.name = "Mira"
	kestrel.add_child(mira)
	mira.position = Vector3(0.0, 0.86, -1.95)
	mira.rotation.y = PI
	PersonKit.pose(mira, "kneel")
	colliders.capsule(_xz(KES6) + Vector2(sin(_kes_yaw), cos(_kes_yaw)) * 2.2, _xz(KES6) - Vector2(sin(_kes_yaw), cos(_kes_yaw)) * 2.0, 1.25, 0.6, "kestrel")


## A wall, a headstone or a pew that stands out of the water until the
## tide covers it: its collider goes with it.
func add_tidewall(shape: Colliders.Shape, top: float) -> void:
	_tidewalls.append({"shape": shape, "a": shape.a, "b": shape.b, "top": top})


func set_tin(tin: Node3D, rope: Node3D, bell: Node3D) -> void:
	_tin = tin
	_rope = rope
	_bell = bell


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[R6_SEA, 12.0, 0.8], [R6_HIGH, 5.0, -0.8], [R6_HIGH, 16.0, 0.9], [R6_HIGH, 28.0, -0.9],
		[R6_LANES, 11.5, -2.3], [R6_LANES, 23.0, -2.3], [R6_LANES, 13.0, 2.0], [R6_LANES, 22.0, 2.8],
		[R6_SQUARE, 6.0, 3.0], [R6_SQUARE, 13.0, -2.6], [R6_NAVE, 5.0, 0.0], [R6_NAVE, 10.5, 0.9],
		[R6_YARD, 8.0, -0.4], [R6_BACK, 12.0, 0.8], [R6_BACK, 28.0, -0.8], [R6_GARDENS, 10.0, 2.0], [R6_GARDENS, 20.0, -2.0]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "c6star%d" % (i + 1))
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 13)
	debris.add_floater(Props.twig_mesh(), 0.05, 0.007, R6_HIGH, R6_SQUARE, 0.002, Vector3(0.5, 0.5, 0.1))


func _duck_spec() -> Array:
	return [["square", 6.0, 2.6], ["gardens", 15.0, -2.2], ["sea", 8.0, 1.4]]


func _life_spec() -> Array:
	return [["square", "gardens"], ["sea", "square"]]


# ------------------------------------------------------------------ the tide

func _set_tide(y: float) -> void:
	tide = y
	for r: WaterCourse.Reach in course.reaches:
		r.y0 = y
		r.y1 = y
	for n: Node3D in _sea_meshes:
		n.position.y = y
	if wildlife:
		wildlife.water_lift = y - TIDE_LOW
		for c: Dictionary in wildlife._list:
			if c.kind == "duck":
				c.tidal = true
	# walls, headstones and pews go under
	for t: Dictionary in _tidewalls:
		var sh: Colliders.Shape = t.shape
		if y > float(t.top) + 0.06:
			sh.a = Vector2(1e5, 1e5)
			sh.b = Vector2(1e5, 1e5)
		else:
			sh.a = t.a
			sh.b = t.b
	# everything afloat rides up with it
	if absf(y - _tide_shown) > 0.002:
		_tide_shown = y
		for c: Dictionary in caps:
			var p: Vector3 = c.pos
			c.pos = Vector3(p.x, y + 0.003, p.z)
		for c: Dictionary in crayons:
			c.base_y = y + 0.004
			var pp: Vector3 = c.pos
			c.pos = Vector3(pp.x, y, pp.z)
		if kestrel:
			kestrel.position.y = y


func _tide_for_cp(cp: int) -> void:
	if cp >= 5:
		rising = true
		rise_t = float(CP_RISE.get(cp, 8.0))
		_tin_hooked = true
	else:
		rising = false
		rise_t = 0.0
		_tin_hooked = false
	_apply_rise()


func _apply_rise() -> void:
	var y := TIDE_LOW
	if rising:
		y = minf(TIDE_LOW + TIDE_RATE * rise_t, TIDE_HIGH)
	_set_tide(y)
	for f: WaterCourse.Force in _flood:
		f.push = f.get_meta("push") if rising else Vector2.ZERO
	_place_tin()


func _place_tin() -> void:
	if _tin == null:
		return
	if not _tin_hooked:
		var tr: WaterCourse.Reach = course.reaches[R6_TOWER]
		_tin.position = tr.point(BELL_S, 0.0, 0.07)
		_tin.rotation = Vector3.ZERO
	if _rope:
		_rope.visible = not _tin_hooked


func _gate_end() -> float:
	var g: WaterCourse.Reach = course.reaches[R6_GATE]
	return g.start_s + g.length


func _gate_left() -> float:
	# seconds until the water's too close to the lychgate's beam
	return (GATE_TOP - GATE_SHUT - TIDE_LOW) / TIDE_RATE - rise_t


# ------------------------------------------------------------------ frame

func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	super(cp, reset_run, keep_pos)
	_gate_warned = false
	_blocked_t = 0.0
	if not keep_pos:
		_tide_for_cp(cp)
	_update_crayon_label()


func _physics_process(dt: float) -> void:
	super(dt)
	if state != "play" or ctl.where == null:
		return
	var w := ctl.where
	# the tin, on the end of the bell rope
	if not _tin_hooked and w.idx == R6_TOWER and absf(w.s - BELL_S) < 0.35 and absf(w.d) < 0.5:
		_take_tin()
	if rising:
		rise_t += dt
		_apply_rise()
		# the lychgate: once the water's up to its beam, there's no way under
		if w.progress < _gate_end() - 0.3 and tide > GATE_TOP - GATE_SHUT and not ctl.invulnerable:
			hud.say("Too late — the water's up to the lychgate's beam and there's no way under. Back to the churchyard, and quicker this time.", 4.5)
			ctl.state = "frozen"
			_respawn()
		elif w.progress < _gate_end() and _gate_left() < 15.0 and not _gate_warned and not benchmark:
			_gate_warned = true
			hud.flash("The lychgate's nearly under — %d seconds!" % int(_gate_left()), 2.5)
	# a wall still standing out of the water: wait for the tide to lift you over
	var blocked := false
	for t: Dictionary in _tidewalls:
		var sh: Colliders.Shape = t.shape
		if sh.a.x > 1e4:
			continue
		var c := Colliders.closest_on_segment(_xz(ctl.pos), sh.a, sh.b)
		if c.distance_to(_xz(ctl.pos)) < sh.r + 0.2 and String(sh.tag) == "wall_low":
			blocked = true
	_blocked_t = _blocked_t + dt if blocked else 0.0
	if _blocked_t > 1.5 and rising and not benchmark:
		_blocked_t = -6.0
		hud.flash("The wall's still out of the water — hold on, the tide will lift you over it", 2.5)
	# the tin bobs along behind, on its bit of string
	if _tin_hooked and _tin:
		var want := ctl.pos - Vector3(sin(ctl.heading), 0.0, cos(ctl.heading)) * 0.12
		var s3 := Swell.at(want.x, want.z)
		_tin.position = _tin.position.lerp(Vector3(want.x, tide + s3.x + 0.02, want.z), 1.0 - exp(-dt * 6.0))
		_tin.rotation.y = ctl.heading


func _process(dt: float) -> void:
	super(dt)
	if kestrel:
		var s3 := Swell.at(KES6.x, KES6.z)
		kestrel.position = Vector3(KES6.x, tide + s3.x * 0.6, KES6.z)
		kestrel.rotation = Vector3(atan(s3.z) * 0.3, _kes_yaw + sin(_t * 0.2) * 0.04, -atan(s3.y) * 0.3)
	if _bell:
		# the swell sets it going on its own now and then, very softly
		_bell_next -= dt
		if _bell_next < 0.0 and not rising:
			_bell_next = randf_range(18.0, 30.0)
			_bell_swing = maxf(_bell_swing, 0.05)
			if state == "play" or state == "menu":
				audio.sfx_at("sfx_bell", _bell.global_position, -6.0, 12.0)
		_bell_swing = lerpf(_bell_swing, 0.0, 1.0 - exp(-dt * 0.35))
		_bell.rotation.x = sin(_t * 2.4) * _bell_swing


func _take_tin() -> void:
	_tin_hooked = true
	rising = true
	rise_t = 0.0
	_rope.visible = false
	_bell_swing = 0.45
	audio.sfx("sfx_bell", -2.0, 0.0)
	get_tree().create_timer(1.3).timeout.connect(func(): audio.sfx("sfx_bell", -5.0, 0.0))
	get_tree().create_timer(2.6).timeout.connect(func(): audio.sfx("sfx_bell", -9.0, 0.0))
	if benchmark:
		return
	hud.title("The tin!", "On the end of the bell rope", 3.0)
	hud.say("The paperclip catches the tin's ring. The rope jerks — and high in the dark the old bell rings out over the water. Far off, the sea answers: the tide has turned. Get out before it fills the village!", 6.0)
	audio.zone_music("storm", 0.4)


func _check_world_events(_dt: float) -> void:
	var w := ctl.where
	if w == null:
		return
	for c: Dictionary in crayons:
		if not c.got and Vector2(ctl.pos.x, ctl.pos.z).distance_to(Vector2(c.pos.x, c.pos.z)) < 0.16:
			c.got = true
			c.node.visible = false
			audio.sfx("sfx_pickup", -7.0, 0.02)
			if not benchmark:
				hud.flash("A lucky star — %d of %d" % [_star_count(), _star_total()], 2.0)
	ctl.sheltered = in_tunnel()
	_update_crayon_label()
	_beat("wall", w.idx == R6_SEA and w.s > 14.0, "Saltmere. Through the gap the sea broke in the old wall — seaweed, barnacles, and a street sign: HARBOUR ROAD.")
	_beat("street", w.idx == R6_HIGH and w.s > 3.0, "The high street. Shop signs just above the water — a baker's, a chemist's, the post office.")
	_beat("shoal", w.idx == R6_HIGH and w.s > 6.5, "At low tide the cobbles come up close. Keep to the deep water, or you'll scrape bottom.")
	_beat("lanes", w.idx == R6_LANES and w.s > 1.0, "The old ropewalk splits the lanes. Fish Lane on the left, all humps and cobbles but quick; Chapel Row on the right, full of sunken boats.")
	_beat("square", w.idx == R6_SQUARE and w.s > 1.5, "The harbour square. The market cross still stands, and a gull on top of it, minding it.")
	_beat("church", w.idx == R6_NAVE and w.s > 1.0, "Inside the church. Light through the windows, the pews just out of the water. Down the aisle.")
	_beat("tower", w.idx == R6_TOWER and w.s > 0.1, "The tower. Way up in the dark: the bell. And on the end of its rope, just above the water — a little tin.")
	_beat("yard", _tin_hooked and w.idx == R6_YARD and w.s > 2.0, "The churchyard — the water's climbing the gravestones already. The lychgate's low: get under it before the tide does!")
	_beat("gate", w.idx == R6_BACK and w.s > 0.5, "Under the lychgate — just! The flood's pouring in against you now. Keep paddling.")
	_beat("back", w.idx == R6_BACK and w.s > 14.0, "Doorsteps going under, windowsills going under. The whole village is filling up again.")
	_beat("gardens", w.idx == R6_GARDENS and w.s > 1.5, "The back gardens. The walls are going under — the tide will lift you right over them.")
	_beat("over", w.idx == R6_GARDENS and w.s > 24.0, "Over the top of the sea wall itself! And there's the Kestrel.")
	if state == "play" and w.idx == R6_OUT and w.s > w.reach.length - 1.0:
		_begin_outro()


## Nothing in Saltmere is underground (the base chapter darkens its reach 8,
## the culvert in Chapter 1, which here is the open back lanes).
func _underground() -> float:
	return 0.0


func in_tunnel() -> bool:
	if ctl == null or ctl.where == null:
		return false
	var i := ctl.where.idx
	return i == R6_NAVE or i == R6_TOWER or i == R6_GATE


func _update_crayon_label() -> void:
	var t := "Tide  low"
	if rising:
		t = "Tide  rising  ▲ %d%%" % int(clampf((tide - TIDE_LOW) / (TIDE_HIGH - TIDE_LOW), 0.0, 1.0) * 100.0)
		if ctl and ctl.where and ctl.where.progress < _gate_end():
			t += "     Lychgate  %d s" % maxi(int(_gate_left()), 0)
	hud.crayon_label.text = "Stars  %d / %d     %s" % [_star_count(), _star_total(), t]


func _on_went_over(_height: float) -> void:
	pass


func _on_landed(height: float) -> void:
	audio.sfx_at("sfx_splash_big" if height > 0.5 else "sfx_splash_small", ctl.pos, 0.0)


func _audio_zones() -> void:
	if state == "menu":
		return
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "sea"
	var v := {}
	match n:
		"sea", "out":
			v = {"amb_sea": 0.9, "amb_wind": 0.3, "amb_birds": 0.3}
		"highstreet", "lanes", "backlanes":
			v = {"amb_sea": 0.35, "amb_birds": 0.35, "amb_brook": 0.2 if rising else 0.0}
		"square", "gardens", "churchyard":
			v = {"amb_sea": 0.5, "amb_birds": 0.45, "amb_wind": 0.25, "amb_brook": 0.3 if rising else 0.0}
		"nave", "tower", "lychgate":
			v = {"amb_channel": 0.7, "amb_sea": 0.2}
	_set_beds(v)
	if state == "play" and not benchmark:
		audio.zone_music("storm" if rising else "saltmere", 0.3)
	audio.echo(in_tunnel())


# ------------------------------------------------------------------ ending

func _begin_outro() -> void:
	_rate_stretch(_cp)
	state = "outro"
	ctl.invulnerable = true
	ctl.state = "frozen"
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	if benchmark:
		print("  tide: out to the Kestrel with the tide at %.2f m" % tide)
	audio.play_music("music_home", 0.6)
	var mp := mira.global_position
	cam.shot(mp + Vector3(2.2, 0.7, -2.6), mp + Vector3(0, 0.5, 0), 1.5, 44.0)
	hud.title("Home free", "Over the sea wall on the flood", 3.5)
	hud.say("Mira leans right over the bow and scoops them up together: the paper boat, and the little tin on its string.", 4.5)
	var lift := create_tween()
	lift.tween_property(boat, "global_position", mp + Vector3(0, 0.6, 0.0), 2.0).set_trans(Tween.TRANS_SINE)
	if _tin:
		var lt := create_tween()
		lt.tween_property(_tin, "global_position", mp + Vector3(0.12, 0.55, 0.05), 2.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(4.8).timeout
	if state != "outro":
		return
	cam.shot(mp + Vector3(1.5, 0.85, -2.1), mp + Vector3(0, 0.6, 0), 2.0, 30.0)
	hud.say("A tobacco tin, rusted shut. Scratched in the lid, very small: FOR NELL. Papa doesn't open it. \"That's not ours to open,\" he says. \"We'll take it to her.\"", 6.0)
	await get_tree().create_timer(6.4).timeout
	if state != "outro":
		return
	var tw: WaterCourse.Reach = course.reaches[R6_NAVE]
	var spire := tw.point(tw.length + 1.0, 0.0, 0.0)
	cam.shot(KES6 + Vector3(-5.0, 3.4, 6.0), Vector3(spire.x, 9.0, spire.z), 3.0, 40.0)
	hud.say("Behind them the tide comes flooding back into Saltmere: over the doorsteps, over the windowsills, street by street. High in the tower, the bell is still swinging.", 5.5)
	_bell_swing = 0.3
	create_tween().tween_method(_set_tide, tide, 1.7, 7.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(6.0).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best: float = SaveGame.get_value("record", "best_time_6", 0.0)
	var new_best := best <= 0.0 or play_time < best
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_time_6", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 6), false)
	SaveGame.set_value("record", "stars_best_6", maxi(int(SaveGame.get_value("record", "stars_best_6", 0)), _star_count()))
	hud.show_end("The tin, for Nell%s\n\nTime  %d:%02d     Paper  %d%%     Lucky stars  %d / %d\n\n%s\n\n%s" % [
		"  (best time)" if new_best else "", mins, secs, int((1.0 - ctl.wet) * 100.0), _star_count(), _star_total(), _bank_run(), EPILOGUE])
	if benchmark:
		_show_bench()
