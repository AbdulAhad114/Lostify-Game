class_name Chapter4
extends Chapter2
## Chapter 4 — The Regatta.
## Midsummer. Every year the valley races its toy boats from the
## reservoir in the hills down the river to the town, and this year the
## paper boat that found the Kestrel is entered. Five rivals: Leo's
## clockwork tin steamer, Sami's bath-toy tug, the twins' cork raft, Ines's
## racing yacht and Max's RC speedboat.
##
## The new idea: a race. Places count, rivals bump you, and every split is a
## choice: the mill race or the weir, the Gut or the rapids. Down the dam's
## spillway, across the water meadows, past the old mill, through the
## limestone gorge and the Needle's Eye, into the town at sunset, where the
## lanterns are being lit along the river and the finish is under the
## Regatta Bridge.

const C4_START_S := 4.0
const R4_RES := 0
const R4_TAIL := 1
const R4_MEAD := 2
const R4_MILL := 3
const R4_GORGE := 4
const R4_BEND := 5
const R4_TOWN := 6
const R4_FIN := 7
const WY_RES := 6.0
const FINISH_S := 5.0           # the finish line, under the Regatta Bridge
const DAM_Z := -31.6             # the spillway lip
const TAIL_TUNNEL := [12.0, 19.0]
const NEEDLE := [34.5, 41.0]    # the Needle's Eye: the river under a rock arch
const MILL_HOUSE := [11.0, 17.0]
const WEIR := [13.5, 18.5]
const PILLAR := [14.0, 28.0, -0.5, 0.28]   # s0, s1, d, half width: splits the gorge
const GORGE_ROCKS := [[5.0, 0.6, 0.18], [8.0, -0.7, 0.2], [11.0, 0.5, 0.18], [17.0, 0.95, 0.16], [20.5, 0.2, 0.15], [24.5, 1.0, 0.16], [31.0, -0.6, 0.2]]
const QUAY4 := 1.6              # the town quays stand this far above the water
const BRIDGES4 := [52.0, 68.0]
const PLACES := ["1st", "2nd", "3rd", "4th", "5th", "6th"]
const PRIZES := [150, 90, 60, 40, 30, 20]
const EPILOGUE := "At the prize-giving Old Nell takes Mira aside. The great lamp in the lighthouse is failing, and the only spare glass is on the old light out on the island, past the tide race. \"Small boats go where big ones can't,\" she says.\n\nNext: Chapter 5 — The Lamp"
## What each skipper calls out the first time the paper boat gets past them.
const PASSED := {
	"Leo": "Leo, winding his steamer's key on the bank: \"It just needs more turns!\"",
	"Sami": "Sami cheers anyway: \"Go on, paper boat!\" The tug bobs along, unbothered.",
	"the twins": "The twins argue about whose fault it is. The cork raft drifts on regardless.",
	"Ines": "Ines frowns at her yacht's sail. \"The wind dropped. It's not fair.\"",
	"Max": "Max jabs at his controller. \"No way. NO WAY. Beaten by paper?\"",
}
var _passed: Dictionary = {}

var race: Regatta
var race_t := 0.0                # the countdown runs up to 0, then the race clock
var _go := false
var _count_shown := 99
var _place_shown := 0
var _finish_place := 0
var _dusk := 0.0                 # 0 afternoon .. 1 sunset in the town
var _lanterns: Array = []        # paper lanterns along the quays: [MeshInstance3D, OmniLight3D]
var _wheel: Node3D               # the mill wheel
var _crowd: Array = []           # spectators [{node, pose_t}]
var mira: Node3D
var _nell4: Node3D


func _init() -> void:
	number = 4
	title_text = "Chapter 4 — The Regatta"
	checkpoints = [
		{"idx": R4_RES, "s": C4_START_S, "name": "The reservoir"},
		{"idx": R4_TAIL, "s": 0.6, "name": "Below the dam"},
		{"idx": R4_MEAD, "s": 0.4, "name": "The water meadows"},
		{"idx": R4_MILL, "s": 0.4, "name": "The mill"},
		{"idx": R4_GORGE, "s": 0.4, "name": "The gorge"},
		{"idx": R4_BEND, "s": 0.4, "name": "Below the gorge"},
		{"idx": R4_TOWN, "s": 0.4, "name": "The town"},
		{"idx": R4_FIN, "s": 0.4, "name": "The finish straight"},
	]
	pars = [70, 75, 90, 85, 60, 25, 75, 20]
	cp_beats = {1: ["start", "dam"], 2: ["tail", "road"], 3: ["meadow", "cows"], 4: ["mill", "millrace", "weir"],
		5: ["gorge", "gut", "rapids", "needle"], 6: ["town"], 7: ["lanterns"]}
	_route = [
		[R4_RES, 0.0, 40.0, 0.0],
		[R4_TAIL, 0.0, 40.0, 0.0],
		[R4_MEAD, 0.0, 12.0, 0.2], [R4_MEAD, 12.0, 26.0, -0.4], [R4_MEAD, 26.0, 50.0, 0.2],
		# the mill race: calm and sheltered, the long way
		[R4_MILL, 0.0, 0.6, -0.6], [R4_MILL, 0.6, 28.0, -1.75], [R4_MILL, 28.0, 40.0, -0.3],
		[R4_GORGE, 0.0, 3.5, 0.0], [R4_GORGE, 3.5, 6.5, -0.3], [R4_GORGE, 6.5, 9.5, 0.3], [R4_GORGE, 9.5, 11.8, -0.1],
		[R4_GORGE, 11.8, 18.3, 0.35], [R4_GORGE, 18.3, 22.0, 0.68], [R4_GORGE, 22.0, 26.5, 0.3], [R4_GORGE, 26.5, 29.5, 0.5],
		[R4_GORGE, 29.5, 33.0, 0.4], [R4_GORGE, 33.0, 50.0, 0.0],
		[R4_BEND, 0.0, 20.0, 0.0], [R4_TOWN, 0.0, 50.0, 0.3], [R4_FIN, 0.0, 30.0, 0.0],
	]


func _build_systems() -> void:
	super()
	# a hot afternoon: no rain, and the sun dries the paper
	weather.cycle = [["clearing", 999.0]]
	weather.set_kind("clearing")
	ctl.rain_scale = 0.0
	ctl.air_dry = 0.03
	for bed: String in ["amb_birds", "amb_brook", "amb_waterfall", "amb_city", "amb_wind", "amb_channel"]:
		audio.add_bed(bed)


## Midsummer: whatever the weather setting, it doesn't rain on the regatta.
func _apply_option(key: String, value: String, store := true) -> void:
	super(key, value, store)
	if key == "weather":
		weather.set_kind("clearing")


func _make_intro() -> Ch1Intro:
	return Ch4Intro.new()


func start_pos() -> Vector3:
	return course.reaches[R4_RES].point(C4_START_S, 0.0)


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	# the reservoir: still water in a bowl of hills, narrowing to the spillway
	var rs := c.add("reservoir", Vector2(0, 0), Vector2(0, DAM_Z), WY_RES, WY_RES, 3.2, 0.2)
	rs.half_w_end = 1.25
	rs.open = true
	rs.cam_scale = 2.4
	rs.drop = true
	rs.wind = 0.8
	rs.eddy = 0.5
	# below the dam: the stilling basin and the concrete outfall channel
	var tl := c.add("tailrace", Vector2(0, DAM_Z), Vector2(4, -57), 3.0, 2.85, 1.3, 0.5)
	tl.cam_scale = 1.7
	tl.eddy = 1.4
	tl.wind = 0.4
	tl.ceiling = 3.0 + 2.0       # under the road
	# the water meadows: a slow river between willows and buttercups
	var md := c.add("meadow", Vector2(4, -57), Vector2(16, -98), 2.85, 2.6, 1.8, 0.34)
	md.open = true
	md.cam_scale = 2.0
	md.wind = 0.6
	md.eddy = 0.8
	# the mill: an island splits it, the mill race left, the weir right
	var ml := c.add("mill", Vector2(16, -98), Vector2(25, -128), 2.6, 2.3, 2.55, 0.32)
	ml.open = true
	ml.cam_scale = 2.0
	ml.wind = 0.5
	ml.eddy = 0.9
	ml.ceiling = 2.6 + 2.2       # under the mill's floor
	# the gorge: cliffs, rapids, a rock pillar and the Needle's Eye
	var gg := c.add("gorge", Vector2(25, -128), Vector2(33, -170), 2.3, 1.4, 1.55, 0.6)
	gg.cam_scale = 1.6
	gg.wind = 0.3
	gg.eddy = 1.7
	gg.bank = 0.3
	gg.ceiling = 1.4 + 2.2
	# out of the hills into the edge of town
	var bd := c.add("bend", Vector2(33, -170), Vector2(42, -178), 1.4, 1.35, 1.7, 0.35)
	bd.cam_scale = 1.8
	bd.wind = 0.5
	# the town: stone quays, bridges, lanterns, the crowd
	var tw := c.add("town", Vector2(42, -178), Vector2(82, -178), 1.35, 1.35, 2.0, 0.28)
	tw.cam_scale = 1.8
	tw.bank = 0.8
	tw.wind = 0.4
	tw.eddy = 0.6
	tw.ceiling = 1.35 + 1.15     # under the bridges
	var fn := c.add("finish", Vector2(82, -178), Vector2(98, -178), 1.35, 1.35, 2.2, 0.2)
	fn.open = true
	fn.cam_scale = 1.9
	fn.wind = 0.4
	fn.ceiling = 1.35 + 1.15
	for r: WaterCourse.Reach in c.reaches:
		r.rain = 0.0
	# the weir run: the right-hand channel at the mill pours over the sill fast
	var wm := ml.point((WEIR[0] + WEIR[1]) * 0.5, 1.75)
	c.add_force(Vector2(wm.x, wm.z), 3.2, ml.dir * 0.35)
	# the Gut runs fast and smooth; the main channel tumbles
	var gm := gg.point((PILLAR[0] + PILLAR[1]) * 0.5, -1.15)
	c.add_force(Vector2(gm.x, gm.z), 7.5, gg.dir * 0.25)


func _swell_for(_idx: int) -> Vector2:
	return Vector2(0.0, 1.4)


## The river's rough water (rapids, the weir, the spillway's foot), 0..1,
## for the rivals and the spray.
func _rough(idx: int, s: float, d: float) -> float:
	match idx:
		R4_TAIL:
			return 1.0 - smoothstep(2.0, 7.0, s)
		R4_MILL:
			if d > 0.8 and s > WEIR[0] and s < WEIR[1]:
				return 1.0
		R4_GORGE:
			if s > PILLAR[0] and s < PILLAR[1] and d < PILLAR[2]:
				return 0.15
			return 0.75 if s < NEEDLE[0] else 0.2
	return 0.0


## Where a rival steers: its lane, but at each split the side it picked.
func _rival_lane(r: Dictionary, idx: int, s: float) -> float:
	var lane: float = r.lane
	var picks: Dictionary = r.picks
	match idx:
		R4_RES:
			return lerpf(lane, lane * 0.3, smoothstep(14.0, 28.0, s))
		R4_TAIL:
			return clampf(lane * 0.6, -0.9, 0.9)
		R4_MEAD:
			return _route_d(idx, s) + lane * 0.8
		R4_MILL:
			if s < 28.5:
				var side := -1.75 if picks.get("mill", "left") == "left" else 1.75
				return lerpf(lane * 0.6, side + lane * 0.25, smoothstep(-0.5, 1.8, s))
			return lane * 0.6
		R4_GORGE:
			if s > PILLAR[0] - 1.5 and s < PILLAR[1] and picks.get("gorge", "right") == "left":
				return -1.15
			return _route_d(idx, s) + lane * 0.12
	return clampf(lane, -1.2, 1.2)


# ------------------------------------------------------------- environment

func _build_environment() -> void:
	super()
	if _sky_mat:
		_sky_mat.set_shader_parameter("sky_a", Mats.tex("res://assets/hdri/mountain.hdr"))
		_sky_mat.set_shader_parameter("sky_b", Mats.tex("res://assets/hdri/dawn.hdr"))
		_sky_mat.set_shader_parameter("mix_k", 0.0)
	_base_fog = 0.004
	env.fog_density = _base_fog
	env.fog_light_color = Color(0.8, 0.84, 0.9)
	env.fog_sun_scatter = 0.3
	env.adjustment_saturation = 1.08
	_base_sun = 2.2
	_dawn_sun()


## The afternoon sun goes down the sky as the race goes down the valley.
func _dawn_sun() -> void:
	var k := _dusk
	sun.rotation_degrees = Vector3(-55, 200, 0).lerp(Vector3(-9, 255, 0), k)
	sun.light_color = Color(1.0, 0.96, 0.9).lerp(Color(1.0, 0.66, 0.38), smoothstep(0.3, 1.0, k))


func _journey_sky() -> float:
	return 0.0


func _sun_energy() -> float:
	if night:
		return 0.2
	return _base_sun * lerpf(1.0, 0.7, _dusk)


func _menu_place() -> void:
	ctl.place(start_pos(), start_heading(), 0.05)


func _menu_audio() -> void:
	audio.play_music("music_regatta", 0.45)
	_set_beds({"amb_birds": 0.7, "amb_wind": 0.25, "amb_city": 0.2})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.05
	var p := start_pos()
	cam.shot(p + Vector3(3.5 + sin(a) * 1.5, 1.4, 2.5), p + Vector3(-0.5, 0.4, -3.0), 0.0, 50.0)


func _harbour_marker() -> Vector3:
	return course.reaches[R4_FIN].point(FINISH_S, 0.0, 0.0)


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
	b.define("coping", Mats.pbr("concrete", 1.0, {"wetness": 0.2, "tint": Color(0.95, 0.94, 0.9)}))
	b.define("cobble", Mats.pbr("cobble", 1.2, {"wetness": 0.1}))
	b.define("bridge", Mats.pbr("stone_wall", 1.3, {"wetness": 0.2, "tint": Color(0.85, 0.82, 0.76)}))
	b.define("bridge_ring", Mats.pbr("stone_wall", 0.9, {"wetness": 0.2, "tint": Color(0.95, 0.9, 0.82)}))
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	Ch4Land.build(self, b, world)
	b.flush(world)
	_build_racers()
	# a surge from the dam's sluice comes down the Gut
	flood = Tsunami.new()
	flood.name = "SluiceSurge"
	add_child(flood)
	flood.d_center = -1.15
	flood.gap = 9.0
	flood.setup(self, R4_GORGE, func(w: WaterCourse.Where) -> bool: return w.d < PILLAR[2] - PILLAR[3] + 0.05 and w.s > PILLAR[0] and w.s < PILLAR[1] + 0.3,
		PILLAR[0] + 0.5, PILLAR[1] + 0.4, 0.95, 0.42, 1.0, "The dam's sluice gates are open — a SURGE is coming down the Gut! Out the far end, quick!")
	flood.swamped.connect(func(): pass)
	for n in get_tree().get_nodes_in_group("lamp_light"):
		var l := n as Light3D
		l.set_meta("day_energy", l.light_energy)
		lamp_lights.append(l)


func _sea_patches() -> Array:
	return []


func _build_racers() -> void:
	race = Regatta.new()
	race.name = "Regatta"
	add_child(race)
	var fin: WaterCourse.Reach = course.reaches[R4_FIN]
	race.setup(self, _rival_lane, _rough, fin.start_s + FINISH_S)
	race.add(ToyBoats.steamer(), "the tin steamer", "Leo", 0.2, 0.5, 1.6, {"mill": "left", "gorge": "right"}, -0.55)
	race.add(ToyBoats.tug(), "the toy tug", "Sami", 0.18, 0.35, 1.8, {"mill": "right", "gorge": "right"}, 0.55)
	race.add(ToyBoats.raft(), "the cork raft", "the twins", 0.14, 0.05, 1.2, {"mill": "right", "gorge": "left"}, -1.1)
	race.add(ToyBoats.yacht(Color(0.12, 0.3, 0.8)), "the racing yacht", "Ines", 0.23, 0.6, 0.9, {"mill": "left", "gorge": "right"}, 1.1)
	var rc := ToyBoats.rc()
	race.add(rc, "the RC boat", "Max", 0.3, 0.9, 1.4, {"mill": "right", "gorge": "left"}, 0.0)
	race.finished.connect(_on_rival_finished)
	_grid()


## The start: everyone in a line abreast just behind the start buoys.
func _grid() -> void:
	var lanes := [-0.55, 0.55, -1.1, 1.1, 0.0]
	for i in race.rivals.size():
		var r: Dictionary = race.rivals[i]
		var row := 0.0 if absf(float(lanes[i])) > 0.1 else -0.45
		race.place(r, C4_START_S + row, lanes[i] if absf(float(lanes[i])) > 0.1 else 1.65)
		r.lane = float(lanes[i]) if absf(float(lanes[i])) > 0.1 else 1.65
	race.running = false
	race.clock = 0.0


## Starting from a checkpoint partway: the field strung out round you.
func _spread(prog: float) -> void:
	var offs := [3.0, 1.2, -1.5, 5.0, -3.0]
	for i in race.rivals.size():
		var r: Dictionary = race.rivals[i]
		race.place(r, prog + float(offs[i]), float(r.lane))


func _on_rival_finished(r: Dictionary) -> void:
	if state == "play" and not benchmark:
		var n := 0
		for o: Dictionary in race.rivals:
			if o.done:
				n += 1
		hud.flash("%s crosses the line — %s" % [String(r.name).capitalize(), PLACES[n - 1]], 2.0)


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[R4_RES, 12.0, 1.4], [R4_RES, 20.0, -1.0], [R4_RES, 26.0, 0.6],
		[R4_TAIL, 9.0, 0.4], [R4_TAIL, 21.0, -0.5],
		[R4_MEAD, 8.0, -0.9], [R4_MEAD, 18.0, 0.9], [R4_MEAD, 30.0, -0.7], [R4_MEAD, 38.0, 1.0],
		[R4_MILL, 8.0, -1.75], [R4_MILL, 14.0, -1.75], [R4_MILL, 16.0, 1.75], [R4_MILL, 21.0, 1.8],
		[R4_GORGE, 7.0, -0.3], [R4_GORGE, 18.0, -1.15], [R4_GORGE, 23.0, -1.15], [R4_GORGE, 20.0, 0.85], [R4_GORGE, 38.0, 0.0],
		[R4_BEND, 5.0, 0.3], [R4_TOWN, 8.0, -0.9], [R4_TOWN, 17.0, 1.2], [R4_TOWN, 26.0, -1.1], [R4_TOWN, 34.0, 0.8]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "c4star%d" % (i + 1))
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 9)
	debris.add_leaves(26, R4_MEAD, R4_FIN)
	debris.add_floater(Props.twig_mesh(), 0.05, 0.007, R4_MEAD, R4_GORGE, 0.002, Vector3(0.5, 0.5, 0.1))


func _duck_spec() -> Array:
	return [["meadow", 8.0, 1.1], ["mill", 5.0, -0.9], ["town", 12.0, 1.2], ["reservoir", 10.0, -1.5]]


func _life_spec() -> Array:
	return [["meadow", "mill", "town"], ["reservoir", "meadow", "gorge"]]


# ----------------------------------------------------------------- the race

func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	super(cp, reset_run, keep_pos)
	_place_shown = 0
	_finish_place = 0
	if reset_run:
		_passed.clear()
	if cp == 0:
		_grid()
		race_t = -3.6
		_go = false
		_count_shown = 99
		ctl.state = "frozen"
	else:
		_spread(course.reaches[checkpoints[cp].idx].start_s + float(checkpoints[cp].s))
		race.running = true
		_go = true
		race_t = maxf(race_t, 0.0)
	_update_crayon_label()


func _physics_process(dt: float) -> void:
	super(dt)
	if state != "play":
		return
	race_t += dt
	if not _go:
		# 3, 2, 1, GO
		var n := int(ceil(-race_t))
		if n != _count_shown and n >= 1 and n <= 3:
			_count_shown = n
			hud.title(str(n), "", 0.8)
			audio.sfx("sfx_bell", -6.0 if n > 1 else -3.0, 0.0)
		ctl.state = "frozen"
		if race_t >= 0.0:
			_go = true
			ctl.state = "float"
			race.running = true
			hud.title("GO!", "", 1.2)
			audio.sfx("sfx_bell", 0.0, 0.0)
			audio.zone_music("regatta", 0.32)
	# the mill wheel turns
	if _wheel:
		_wheel.rotate_object_local(Vector3.RIGHT, -dt * 0.9)
	# rough water splashes the paper
	if ctl.where and not ctl.invulnerable and ctl.state == "float":
		var rough := _rough(ctl.where.idx, ctl.where.s, ctl.where.d)
		if rough > 0.5:
			ctl.wet = minf(ctl.wet + 0.004 * rough * dt * float(ctl.model.soak), 1.0)


func _process(dt: float) -> void:
	super(dt)
	# the sun sets as the race comes down into the town
	var k := 0.0
	if ctl and ctl.where:
		k = clampf((ctl.where.progress - course.reaches[R4_BEND].start_s) / (course.reaches[R4_FIN].start_s + FINISH_S - course.reaches[R4_BEND].start_s), 0.0, 1.0)
	if state == "menu":
		k = 0.0
	if state == "outro" or state == "end":
		k = 1.0
	_dusk = lerpf(_dusk, k, 1.0 - exp(-dt * 0.5))
	if not night:
		_dawn_sun()
	if _sky_mat:
		_sky_mat.set_shader_parameter("mix_k", smoothstep(0.2, 1.0, _dusk))
	env.fog_light_color = Color(0.8, 0.84, 0.9).lerp(Color(0.95, 0.7, 0.5), _dusk)
	# lanterns come on along the quays as the light goes
	var glow := smoothstep(0.45, 1.0, _dusk) if not night else 1.0
	for l: Array in _lanterns:
		var mi: MeshInstance3D = l[0]
		var om: OmniLight3D = l[1]
		(mi.material_override as StandardMaterial3D).emission_energy_multiplier = 0.3 + 2.2 * glow
		if om:
			om.light_energy = 0.9 * glow
			om.visible = glow > 0.05


func _check_world_events(dt: float) -> void:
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
	# overtaking and being overtaken
	if _go and race.running:
		var pl := race.place_of_player()
		if _place_shown != 0 and pl != _place_shown and not benchmark:
			var ahead := race.just_ahead()
			if pl < _place_shown:
				hud.flash("Up to %s!" % PLACES[pl - 1], 1.4)
				# who did we just pass? the nearest rival behind
				var behind := {}
				var gap := INF
				for rv: Dictionary in race.rivals:
					var g: float = race.player_prog() - float(rv.prog)
					if g > 0.0 and g < gap and not rv.done:
						gap = g
						behind = rv
				if not behind.is_empty() and not _passed.has(behind.kid):
					_passed[behind.kid] = true
					hud.say(String(PASSED.get(behind.kid, "")), 3.5)
			elif not ahead.is_empty():
				hud.flash("%s gets past — %s" % [String(ahead.kid), PLACES[pl - 1]], 1.4)
		_place_shown = pl
	_beat("start", _go and w.idx == R4_RES and w.s > C4_START_S + 1.0, "They're off! Six boats on the reservoir — and the spillway is that way.")
	_beat("dam", w.idx == R4_RES and w.s > 22.0, "The dam! The water slides over the lip and drops. Hold on…")
	_beat("tail", w.idx == R4_TAIL and w.s > 3.0, "Down! The stilling basin boils — out into the channel before the others.")
	_beat("road", w.idx == R4_TAIL and ctl.sheltered, "Under the valley road. Every boat's echo at once.")
	_beat("meadow", w.idx == R4_MEAD and w.s > 3.0, "The water meadows. Buttercups, willows, and people on the bank shouting names.")
	_beat("cows", w.idx == R4_MEAD and w.s > 22.0, "Fish jumping in the shallows — watch for the swirl before they leap.")
	_beat("mill", w.idx == R4_MILL and w.s > 1.5, "The old mill. Left: the mill race, under the floor — calm. Right: over the weir — fast and rough.")
	_beat("millrace", w.idx == R4_MILL and ctl.sheltered, "Under the mill. Dark, dry, the wheel thumping through the wall.")
	_beat("weir", w.idx == R4_MILL and w.d > 0.9 and w.s > WEIR[0], "Over the weir! White water everywhere — the paper won't like this.")
	_beat("gorge", w.idx == R4_GORGE and w.s > 1.0, "The gorge. Cliffs both sides, rapids all the way down.")
	_beat("gut", w.idx == R4_GORGE and w.s > PILLAR[0] - 2.0, "A rock pillar: the Gut on the left is smooth and quick… the right is all rocks.")
	_beat("rapids", w.idx == R4_GORGE and w.s > PILLAR[0] + 1.0 and w.d > 0.0, "Rocks left, rocks right — pick the dark water between them.")
	_beat("needle", w.idx == R4_GORGE and ctl.sheltered, "The Needle's Eye! Right through the mountain.")
	_beat("town", w.idx == R4_BEND and w.s > 2.0, "Roofs! The town — and the whole town's out on the quays.")
	_beat("lanterns", w.idx == R4_TOWN and w.s > 6.0, "They're lighting the lanterns. Somewhere up ahead is the Regatta Bridge.")
	_beat("bridge", w.idx == R4_FIN and w.s > 0.5, "There's the finish — under the bridge! Paddle!")
	if w.idx == R4_FIN and w.s > FINISH_S and state == "play":
		_begin_outro()


func in_tunnel() -> bool:
	if ctl == null or ctl.where == null:
		return false
	var w := ctl.where
	return (w.idx == R4_TAIL and w.s > TAIL_TUNNEL[0] and w.s < TAIL_TUNNEL[1]) \
		or (w.idx == R4_MILL and w.d < -0.8 and w.s > MILL_HOUSE[0] and w.s < MILL_HOUSE[1]) \
		or (w.idx == R4_GORGE and w.s > NEEDLE[0] and w.s < NEEDLE[1])


func _update_crayon_label() -> void:
	var place := ""
	if race and race.running:
		place = "     Place  %s of %d" % [PLACES[race.place_of_player() - 1], race.rivals.size() + 1]
	hud.crayon_label.text = "Stars  %d / %d%s" % [_star_count(), _star_total(), place]


func _on_went_over(height: float) -> void:
	if height > 1.0 and state == "play" and not benchmark:
		Engine.time_scale = 0.5
		var lip := course.reaches[R4_RES].point(course.reaches[R4_RES].length, 0.0, 0.0)
		cam.shot(lip + Vector3(2.4, -1.6, -3.4), lip + Vector3(0, -1.0, 0), 0.0, 50.0)
		audio.set_bed("amb_waterfall", 1.2)


func _on_landed(height: float) -> void:
	audio.sfx_at("sfx_splash_big" if height > 0.5 else "sfx_splash_small", ctl.pos, 0.0)
	if height > 1.0 and state == "play":
		Engine.time_scale = 1.0 if not benchmark else Engine.time_scale
		cam.release(1.0)
		cam.snap_behind(ctl.pos, ctl.heading)


func _audio_zones() -> void:
	if state == "menu":
		return
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "reservoir"
	var v := {}
	var track := "regatta"
	match n:
		"reservoir":
			var near_lip := smoothstep(16.0, 30.0, ctl.where.s if ctl.where else 0.0)
			v = {"amb_birds": 0.6, "amb_wind": 0.35, "amb_waterfall": 0.8 * near_lip}
		"tailrace":
			v = {"amb_waterfall": lerpf(1.0, 0.2, ctl.where.t if ctl.where else 0.0), "amb_channel": 0.6}
		"meadow":
			v = {"amb_birds": 0.9, "amb_brook": 0.35, "amb_wind": 0.25}
		"mill":
			v = {"amb_birds": 0.5, "amb_brook": 0.6, "amb_waterfall": 0.45}
		"gorge":
			v = {"amb_brook": 1.0, "amb_waterfall": 0.5, "amb_wind": 0.3}
		"bend":
			v = {"amb_brook": 0.4, "amb_birds": 0.4, "amb_city": 0.4}
		"town", "finish":
			v = {"amb_city": 1.0, "amb_channel": 0.3}
			track = "festival"
	_set_beds(v)
	if state == "play" and not benchmark and _go:
		audio.zone_music(track, 0.3)
	audio.echo(in_tunnel())


# ------------------------------------------------------------------ ending

func _begin_outro() -> void:
	_rate_stretch(_cp)
	_finish_place = race.place_of_player()
	if benchmark:
		print("  race: finished %s of %d in %.1f s" % [PLACES[_finish_place - 1], race.rivals.size() + 1, race.clock])
	state = "outro"
	ctl.invulnerable = true
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	audio.play_music("music_festival", 0.75)
	var bp := ctl.pos
	var place_txt: String = PLACES[_finish_place - 1]
	var fin: WaterCourse.Reach = course.reaches[R4_FIN]
	var steps := fin.point(FINISH_S + 2.6, -(fin.hw(0.0) + Ch4Land.QUAY_T + 0.3), 0.0)
	# Mira on the quay steps below the bridge, Papa and Nell above her
	mira.position = Vector3(steps.x, fin.water_y(0.0) + QUAY4 + 0.08, steps.z)
	mira.rotation.y = 0.0
	PersonKit.pose(mira, "kneel")
	if _nell4:
		_nell4.position = Vector3(fin.point(FINISH_S, 0.0).x - 0.6, fin.water_y(0.0) + QUAY4 + 0.35, fin.a.y + 0.9)
		_nell4.rotation.y = -PI * 0.5
		PersonKit.pose(_nell4, "wave")
	cam.shot(bp + Vector3(1.4, 0.8, 1.8), bp + Vector3(0, 0.3, 0), 1.5, 42.0)
	hud.title(place_txt + "!", "The paper boat crosses the line", 3.5)
	if _finish_place == 1:
		hud.say("FIRST! The bridge erupts. Somebody's ringing a bell. Mira is jumping up and down on the steps.", 4.5)
	elif _finish_place <= 3:
		hud.say("%s place — a ribbon! The crowd on the bridge cheers for a paper boat." % place_txt, 4.5)
	else:
		hud.say("%s — but it made it, every metre, paper and all. The crowd cheers anyway." % place_txt, 4.5)
	await get_tree().create_timer(4.6).timeout
	if state != "outro":
		return
	ctl.state = "frozen"
	var lift := create_tween()
	lift.tween_property(boat, "global_position", mira.global_position + Vector3(0, 0.6, 0.45), 2.0).set_trans(Tween.TRANS_SINE)
	cam.shot(mira.global_position + Vector3(2.4, 0.9, 2.6), mira.global_position + Vector3(0, 0.55, 0.3), 2.0, 42.0)
	hud.say("Mira lifts it out of the river. Soft at the corners, a bit of meadow on the bow. \"You raced the whole valley.\"", 5.0)
	await get_tree().create_timer(5.2).timeout
	if state != "outro":
		return
	PersonKit.pose(mira, "wave")
	var br := fin.point(FINISH_S, 0.0, 0.0)
	cam.shot(br + Vector3(-7.0, 1.2, 0.6), br + Vector3(0, 1.9, 0), 3.0, 45.0)
	hud.say("Up on the Regatta Bridge Papa and Old Nell are waving. The lanterns are all lit now, and the river is gold.", 5.5)
	await get_tree().create_timer(6.0).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var prize: int = PRIZES[_finish_place - 1]
	if not benchmark:
		Rewards.add_caps(prize, true)
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best_place: int = SaveGame.get_value("record", "best_place_4", 99)
	var new_best := _finish_place < best_place
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_place_4", _finish_place, false)
	var best: float = SaveGame.get_value("record", "best_time_4", 0.0)
	if (best <= 0.0 or play_time < best) and not benchmark:
		SaveGame.set_value("record", "best_time_4", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 4), false)
	SaveGame.set_value("record", "stars_best_4", maxi(int(SaveGame.get_value("record", "stars_best_4", 0)), _star_count()))
	var order: Array = []
	for r: Dictionary in race.rivals:
		order.append([float(r.time) if r.done else 9999.0 + (1000.0 - float(r.prog)), "%s (%s)" % [String(r.name).capitalize(), r.kid]])
	order.append([race.clock if race.running else play_time, "Mira's paper boat"])
	order.sort_custom(func(a: Array, b2: Array) -> bool: return float(a[0]) < float(b2[0]))
	var table := ""
	for i in order.size():
		table += "%s  %s\n" % [PLACES[i], order[i][1]]
	hud.show_end("%s place!%s\n\n%s\nTime  %d:%02d     Paper  %d%%     Lucky stars  %d / %d\nPrize  %d bottle caps\n\n%s\n\n%s" % [place_txt,
		"  (best ever)" if new_best else "", table, mins, secs, int((1.0 - ctl.wet) * 100.0), _star_count(), _star_total(), prize, _bank_run(), EPILOGUE])
	if benchmark:
		_show_bench()
