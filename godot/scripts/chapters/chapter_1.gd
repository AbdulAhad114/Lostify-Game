class_name Chapter1
extends Node3D
## Chapter 1 — The Gutters.
## Mira's paper boat runs from her front door down the street gutter, under
## the end pavement into the lane drain, through Papa's net shed, down the
## culvert under the harbour road, and over the quay wall into the canal.
##
## This script only describes the chapter: the course, what stands where,
## obstacles, collectibles, story beats, sound zones. The systems it uses
## (scripts/core, scripts/world) are shared by every chapter.

signal quit_to_title
## ask main to load another chapter: mode is "menu", "play" or "continue"
signal switch_chapter(number: int, mode: String)

## this chapter's number and names, for the menus and saves
var number := 1
var title_text := "Chapter 1 — The Gutters"

const START := Vector3(0.28, -0.014, 1.2)
const STREET_Z0 := 6.0
const STREET_Z1 := -26.3
## the storm has the gutter running full: about 5 cm deep at the kerb, the
## flood spreading out over the edge of the road
const STREET_WATER_Y := -0.014
const END_Z := -28.0
const GRATE := Rect2(0.03, -20.6, 0.22, 0.6)
const LANE_LIP := 0.085
const SHED_LIP := 0.035      # the shed deck sits low so the boat can see in

var rng := RandomNumberGenerator.new()
var course := WaterCourse.new()
var colliders := Colliders.new()
var debris: DebrisField
var boat: PaperBoat
var critters: Critters
var wildlife: Wildlife
var weather: Weather
var night := false
var lamp_lights: Array[Light3D] = []     # street, quay and shop lamps: brighter at night
var _history: Array = []                 # checkpoints reached this journey, in order
var pipe_lamps: Array[Light3D] = []
var ctl: BoatController
var cam: ChaseCamera
var rain: RainFX
var hud: GameHUD
var audio: AudioDirector
var env: Environment
var sun: DirectionalLight3D
var intro: Ch1Intro
var shed_lamp: OmniLight3D
var lighthouse_lamp: Node3D

var state := "menu"          # menu | intro | play | outro | end
var autopilot := false
var benchmark := false
var autotest := false
var play_time := 0.0
var sinks := 0                 # times the boat was lost this run
## Three-star score for each stretch between checkpoints: one for getting
## through, two for never sinking on the way, three for that and beating par.
## par: seconds per stretch, set from autopilot runs with some room to spare.
var pars: Array = [75, 25, 15, 30, 70, 40]
var _stretch_t0 := 0.0
var _stretch_sinks0 := 0
var stretch_stars := {}        # stretch index -> stars this run
var daily_run := false         # playing today's daily challenge
var _t := 0.0
var _menu_t := 0.0
var _cp := 0                 # current checkpoint index
var _cp_wet := 0.08
var _beats_done := {}
var _thunder_t := 18.0
var _flash := 0.0
var _respawning := false
var _bench_frames: Array[float] = []
const AMBIENT := 0.42
const FOG_COLOR := Color(0.5, 0.54, 0.58)
const SHAFT_S := 4.2       # the culvert lamp the mouse and bats live under
const PIPE_LAMPS := [1.4, 4.2, 7.0]
const CANAL_END_X := 34.0   # the canal meets the harbour here
const LIGHTHOUSE := Vector3(115, -1.9, -125)
const BRIDGES_X := [9.0, 21.5]
const HARBOUR_END := Vector2(52.0, -61.0)   # Papa's empty mooring
var dinghies: Array[Node3D] = []
var _base_sun := 1.5
var _base_fog := 0.045

# checkpoints: reach index, s along it, crossing this registers it
var checkpoints := [
	{"idx": 0, "s": 0.8, "name": "Mira's door"},
	{"idx": 2, "s": 0.5, "name": "The lane"},
	{"idx": 5, "s": 0.6, "name": "Papa's shed"},
	{"idx": 7, "s": 0.4, "name": "The culvert"},
	{"idx": 9, "s": 6.5, "name": "The town canal"},
	{"idx": 10, "s": 0.8, "name": "The harbour"},
]

var crayons := []            # [{node, pos, got, name, kind}] - crayons and lucky stars
var traffic: BoatTraffic
var nell: Node3D             # the lighthouse keeper, on the pier end
var _beam: Node3D            # the lighthouse beam, once it is lit
var tun := ChannelKit.TunnelSpec.new()

## Where the autopilot steers (reach idx, s from, s to, target d).
var _route := [
	[0, 7.0, 9.6, 0.075], [0, 10.5, 13.5, 0.06], [0, 15.5, 19.0, -0.08], [0, 19.2, 23.2, 0.065],
	[0, 24.6, 25.65, 0.075], [0, 25.65, 27.2, -0.075],
	[2, 1.0, 2.6, 0.04], [2, 3.6, 5.5, -0.04], [2, 5.6, 7.2, -0.04],
	[7, 0.0, 3.0, 0.0],
	[8, 1.5, 3.6, -0.06], [8, 4.2, 6.2, 0.06],
	[9, 3.5, 6.8, -0.5], [9, 7.0, 11.0, 0.02], [9, 11.5, 25.5, 0.85], [9, 26.0, 31.0, -0.3], [9, 31.5, 40.0, -0.2],
	[10, 0.0, 15.0, 0.95], [10, 16.0, 30.0, 0.0],
]


func _ready() -> void:
	rng.seed = 1931
	Swell.reset()
	for a in OS.get_cmdline_user_args():
		if a == "--autotest":
			autotest = true
	_build_course()
	_build_environment()
	_build_world()
	_build_gameplay()
	_build_cp_markers()
	_build_caps()
	_build_life()
	_build_systems()
	intro = _make_intro()
	intro.chapter = self
	add_child(intro)
	enter_menu()


func _make_intro() -> Ch1Intro:
	return Ch1Intro.new()


func start_pos() -> Vector3:
	return START


func start_heading() -> float:
	return PI


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	var street := c.add("street", Vector2(0.28, 2.0), Vector2(0.28, STREET_Z1), STREET_WATER_Y, STREET_WATER_Y, 0.12, 0.26)
	street.cam_right = 0.105
	street.cam_left = 2.5
	var slot := c.add("slot", Vector2(0.28, STREET_Z1), Vector2(0.28, END_Z), STREET_WATER_Y, -0.035, 0.12, 0.3)
	slot.half_w_end = 0.08
	slot.covered = true
	slot.ceiling = 0.122
	slot.cam_left = 0.09
	slot.cam_right = 0.09
	slot.drop = true
	var lane := c.add("lane", Vector2(0.28, END_Z), Vector2(0.28, -35.0), -0.09, -0.095, 0.08, 0.36)
	lane.cam_left = 0.24
	lane.cam_right = 1.22
	lane.bank = 0.1
	var bend := c.add("bend", Vector2(0.28, -35.0), Vector2(0.9, -38.0), -0.095, -0.1, 0.08, 0.34)
	bend.cam_left = 1.0
	bend.cam_right = 1.2
	bend.bank = 0.1
	var flare := c.add("flare", Vector2(0.9, -38.0), Vector2(0.9, -38.6), -0.1, -0.1, 0.08, 0.25)
	flare.half_w_end = 0.15
	flare.cam_left = 1.4
	flare.cam_right = 1.5
	flare.bank = 0.12
	var shed := c.add("shed", Vector2(0.9, -38.6), Vector2(0.9, -44.5), -0.1, -0.1, 0.15, 0.12)
	shed.covered = true
	shed.checkpoint = true
	shed.cam_left = 1.4
	shed.cam_right = 1.5
	shed.bank = 0.12
	shed.ceiling = 1.6
	var narrow := c.add("narrow", Vector2(0.9, -44.5), Vector2(0.9, -45.1), -0.1, -0.1, 0.15, 0.25)
	narrow.half_w_end = 0.08
	narrow.cam_left = 0.6
	narrow.cam_right = 0.6
	narrow.bank = 0.12
	var lane2 := c.add("lane2", Vector2(0.9, -45.1), Vector2(0.9, -48.0), -0.1, -0.11, 0.08, 0.38)
	lane2.cam_left = 1.6
	lane2.cam_right = 1.7
	lane2.bank = 0.1
	# the culvert: a brick tunnel with a deep channel down the middle and a
	# stone walkway along each side
	var pipe := c.add("pipe", Vector2(0.9, -48.0), Vector2(0.9, -56.3), -0.11, -0.12, 0.175, 0.42)
	pipe.covered = true
	pipe.pipe_r = tun.wall
	pipe.pipe_cy = -0.115 + tun.spring
	pipe.cam_left = 0.3
	pipe.cam_right = 0.3
	pipe.bank = 0.07
	pipe.drop = true
	# the town canal: out of the culvert, between the quays, under the bridges,
	# to the harbour mouth
	var canal := c.add("canal", Vector2(-4.0, -57.8), Vector2(CANAL_END_X, -57.8), -1.9, -1.9, 1.5, 0.34)
	canal.cam_left = 1.45
	canal.cam_right = 1.45
	canal.bank = 2.9
	canal.cam_scale = 2.2
	# out through the canal mouth into the harbour, between the stone pier and
	# the fishermen's pontoon, to Papa's mooring
	var harb := c.add("harbour", Vector2(CANAL_END_X, -57.8), HARBOUR_END, -1.9, -1.9, 2.4, 0.2)
	harb.cam_left = 2.3
	harb.cam_right = 2.3
	harb.bank = 3.0
	harb.cam_scale = 2.4
	# how open each stretch is to the wind, and how unsettled its water
	for r: WaterCourse.Reach in c.reaches:
		match r.name:
			"street": r.wind = 0.55
			"lane", "lane2": r.wind = 0.45
			"bend": r.wind = 0.55
			"flare", "narrow": r.wind = 0.5
			"canal":
				r.wind = 1.0
				r.eddy = 0.7
			"harbour":
				r.wind = 1.0
				r.eddy = 0.9
			"pipe": r.eddy = 0.6
	# the downpipe outlet shoves the boat towards the road
	c.add_force(Vector2(0.33, -4.0), 0.12, Vector2(-0.35, 0.0))
	# the gully grate sucks
	c.add_force(GRATE.get_center(), 0.3, Vector2.ZERO, 0.14)


# ------------------------------------------------------------------ world

func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr := Mats.tex("res://assets/hdri/sky.hdr")
	if hdr:
		var psm := PanoramaSkyMaterial.new()
		psm.panorama = hdr
		sky.sky_material = psm
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.5, 0.53, 0.56)
		proc.sky_horizon_color = Color(0.62, 0.64, 0.66)
		sky.sky_material = proc
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# the sky fills the shadows, it doesn't flatten them: the low evening
	# sun breaking under the cloud does the modelling
	env.ambient_light_energy = AMBIENT
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = FOG_COLOR
	env.fog_density = _base_fog
	env.fog_sky_affect = 0.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.9
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-27, -142, 0)
	sun.light_energy = _base_sun
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.6
	add_child(sun)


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
	StreetKit.define_materials(b)
	ShelterKit.define_materials(b)
	HarbourKit.define_materials(b)
	ViaductKit.define_materials(b)
	var am := StandardMaterial3D.new()
	am.albedo_texture = load("res://assets/gen/algae.png")
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.roughness = 0.16
	am.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	b.define("algae", am, false)
	b.define("chan", Mats.pbr("stone_wall", 0.7, {"wetness": 1.0, "tint": Color(0.7, 0.7, 0.66), "streaks": 0.5}))
	b.define("coping", Mats.pbr("concrete", 1.0, {"wetness": 0.45, "tint": Color(0.95, 0.94, 0.9), "streaks": 0.4}))
	b.define("yard_wall", Mats.pbr("stone_wall", 1.4, {"wetness": 0.75, "streaks": 1.0}))
	b.define("bridge", Mats.pbr("stone_wall", 1.2, {"wetness": 0.75, "streaks": 1.0, "tint": Color(0.92, 0.86, 0.78)}))
	b.define("bridge_ring", Mats.pbr("concrete", 0.9, {"wetness": 0.6, "streaks": 0.6, "tint": Color(0.82, 0.78, 0.7)}))
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	_build_street(b, world)
	b.flush(world)
	_build_lanes(b, world)
	b.flush(world)
	_build_harbour(b, world)
	b.flush(world)
	_build_water(world)
	_build_light_volumes(world)
	for n in get_tree().get_nodes_in_group("lamp_light"):
		var l := n as Light3D
		l.set_meta("day_energy", l.light_energy)
		lamp_lights.append(l)


func _build_street(b: WorldBuilder, world: Node3D) -> void:
	b.zone = "street"
	StreetKit.build(b, world, rng, {
		"z0": STREET_Z0, "z1": STREET_Z1, "end_z": END_Z, "road_x": -7.0, "far_x": -9.6,
		"wall_x": 2.6, "outlet_z": -4.0, "grate": GRATE, "slot": Vector2(0.155, 0.405)})
	StreetKit.downpipe(b, 2.6, -4.0)
	# Mira's house is the second on the right: door open, lights on
	Buildings.row(b, Vector3(2.6, StreetKit.CURB_TOP, STREET_Z0), Vector3(0, 0, -1), Vector3(1, 0, 0), [
		{"w": 4.0, "style": "brick"},
		{"w": 4.8, "style": "plaster", "tint": Color(0.93, 0.9, 0.8), "door": Color(0.15, 0.3, 0.45), "open": true, "door_left": true, "lit": [true, true, false]},
		{"w": 5.0, "style": "brick2", "shop": 5},
		{"w": 4.6, "style": "plaster", "tint": Color(0.8, 0.86, 0.88)},
		{"w": 5.4, "style": "brick", "shop": 6, "shutter": true},
		{"w": 4.7, "style": "plaster", "tint": Color(0.9, 0.85, 0.76), "shop": 7},
		{"w": 5.5, "style": "brick2"},
	], rng, world)
	b.zone = "street_far"
	# across the road: the railway viaduct, its arches let as shops and lock-ups
	ViaductKit.build(b, Vector3(-9.6, StreetKit.CURB_TOP, END_Z), Vector3(0, 0, 1), Vector3(-1, 0, 0), [
		{"sign": 4, "light": true, "blade": 3},
		{"shut": true},
		{"sign": 2, "light": true},
		{"sign": 1, "shut": true, "blade": 2},
		{"sign": 3, "lit": false},
		{"sign": 0, "light": true, "blade": 0},
		{"shut": true},
	], world)
	# the end of the street, with the lane between the two end houses
	Buildings.row(b, Vector3(-9.6, StreetKit.CURB_TOP, END_Z), Vector3(1, 0, 0), Vector3(0, 0, -1), [
		{"w": 4.8, "style": "brick2"}, {"w": 4.8, "style": "plaster", "tint": Color(0.92, 0.88, 0.8), "door_left": true},
	], rng, world)
	Buildings.row(b, Vector3(1.58, StreetKit.CURB_TOP, END_Z), Vector3(1, 0, 0), Vector3(0, 0, -1), [
		{"w": 5.2, "style": "brick", "door_left": false},
	], rng, world)
	b.zone = "street"
	Buildings.lamp_post(b, Vector3(0.75, StreetKit.CURB_TOP, -1.0), Vector3(-1, 0, 0), world)
	Buildings.lamp_post(b, Vector3(0.75, StreetKit.CURB_TOP, -18.0), Vector3(-1, 0, 0), world)
	# story: Mira's chalk drawing by her door, washed half away
	var chalk := Props.mi(_quad(0.9, 0.9), Vector3(1.55, StreetKit.CURB_TOP + 0.003, 1.9), Vector3(-PI * 0.5, 0.3, 0), Vector3.ONE, Mats.textured("res://assets/gen/chalk.png", 0.8, true))
	world.add_child(chalk)
	# story: the evening paper, soaked on the road edge
	var paper := Props.mi(Props.newspaper_mesh(0.42, 0.3), Vector3(-0.22, StreetKit.road_y(-0.22) + 0.002, -14.5), Vector3(0, 0.5, 0))
	world.add_child(paper)
	# the lane's street plate on the end house, by the lane mouth
	var plate := Props.mi(_quad(0.62, 0.155), Vector3(-0.45, 2.35, END_Z + 0.012), Vector3.ZERO, Vector3.ONE, Mats.textured("res://assets/gen/street_plate.png", 0.5))
	world.add_child(plate)
	# a bollard and bin give the street some clutter at gutter height
	b.k("metal_paint").cylinder(Vector3(1.0, 0.15, -9.0), Vector3(1.0, 1.0, -9.0), 0.07, 10)
	b.k("metal_paint").cylinder(Vector3(1.05, 0.15, -23.0), Vector3(1.05, 1.0, -23.0), 0.07, 10)
	StreetKit.dress(b, world, rng, {"road_x": -7.0, "wall_x": 2.6, "z0": STREET_Z0, "z1": STREET_Z1, "grate": GRATE})


func _build_lanes(b: WorldBuilder, world: Node3D) -> void:
	b.zone = "lane"
	b.xf = Transform3D.IDENTITY
	var R := course.reaches
	# the covered slot under the end pavement
	ChannelKit.channel(b, R[1], {"s0": 0.0, "s1": R[1].length, "lip": 0.08, "d_l": -0.13, "d_r": 0.13, "coping": false})
	ChannelKit.lid(b, R[1], 0.0, R[1].length, 0.122 - R[1].water_y(0), 0.15, 0.2, "coping")
	# alley between the end houses: tall brick walls
	ChannelKit.channel(b, R[2], {"s0": -0.02, "s1": R[2].length + 0.1, "d_l": -0.28, "d_r": 1.3, "wall_h": 5.4, "wall": "brick2", "wall_cap": false})
	_weir(b, R[2], 0.0, R[1].water_y(R[1].length) - 0.05, R[2].water_y(0) - 0.05)
	# backyards: stone yard walls
	ChannelKit.channel(b, R[3], {"s0": -0.1, "s1": R[3].length + 0.1, "d_l": -1.1, "d_r": 1.3, "wall_h": 1.6, "wall": "yard_wall"})
	for i in [4, 5, 6, 7]:
		var lip := SHED_LIP if i == 5 else (0.06 if i == 4 or i == 6 else LANE_LIP)
		var cfg := {"s0": -0.05, "s1": R[i].length + 0.05, "lip": lip, "d_l": -1.8, "d_r": 1.9, "wall_h": 1.6, "wall": "yard_wall"}
		if i == 7:
			cfg["s1"] = R[i].length - 0.01   # stop at the headwall, not inside the culvert
			# last yard: a cast concrete trapezoid channel, walls leaning back
			cfg["batter"] = 0.07
			cfg["chan"] = "pan"
			cfg["bed_mat"] = "pan"
		if i == 5:
			cfg["d_l"] = -R[i].half_w - 0.07
			cfg["d_r"] = R[i].half_w + 0.07
			cfg["wall_h"] = 0.0
		ChannelKit.channel(b, R[i], cfg)
	# yard walls continue past the shed
	ChannelKit.channel(b, R[5], {"s0": -0.4, "s1": R[5].length + 0.4, "lip": SHED_LIP - 0.045, "d_l": -1.8, "d_r": 1.9, "wall_h": 1.65, "wall": "yard_wall", "bed": false, "coping": false})
	# ground beyond the walls
	b.k("cobble").face([Vector3(-12, -0.17, END_Z), Vector3(14, -0.17, END_Z), Vector3(14, -0.17, -48.0), Vector3(-12, -0.17, -48.0)], Vector3.UP)
	# Papa's shed over the basin
	b.zone = "shed"
	shed_lamp = ShelterKit.build(b, world, R[5], rng, SHED_LIP)
	# a mouse at the deck edge, after crumbs from Papa's lunch; it runs for
	# the crates when the boat floats in
	var sv := ChannelKit.side(R[5])
	critters.add_mouse(R[5].point(2.1, -0.32, SHED_LIP), atan2(-sv.x, -sv.z), [
		R[5].point(1.85, -0.62, SHED_LIP), R[5].point(1.5, -0.95, SHED_LIP), R[5].point(1.38, -1.1, SHED_LIP)], 0.6)
	# backs of houses either side of the yards
	b.zone = "yards"
	Buildings.row(b, Vector3(-3.2, 0.0, -35.5), Vector3(0, 0, -1), Vector3(-1, 0, 0), [
		{"w": 4.2, "style": "brick"}, {"w": 4.6, "style": "plaster", "tint": Color(0.85, 0.85, 0.8)}, {"w": 3.7, "style": "brick2"}], rng, world)
	Buildings.row(b, Vector3(5.0, 0.0, -35.5), Vector3(0, 0, -1), Vector3(1, 0, 0), [
		{"w": 4.0, "style": "brick2"}, {"w": 4.5, "style": "brick"}, {"w": 4.0, "style": "plaster"}], rng, world)
	_lane_dressing(world)
	# slime on the channel walls at the waterline, and a thin line in the gutter
	ChannelKit.algae_band(b, R[0], 6.0, 28.0, 0.12, -1.0, -0.012, 0.028)
	ChannelKit.algae_walls(b, R[1], 0.0, R[1].length, 0.08, 0.06)
	for i in [2, 3, 4, 5, 6, 7]:
		var lip := SHED_LIP if i == 5 else (0.06 if i == 4 or i == 6 else LANE_LIP)
		ChannelKit.algae_walls(b, R[i], 0.0, R[i].length - (0.01 if i == 7 else 0.0), lip, 0.06 if i != 5 else 0.035, 0.07 if i == 7 else 0.0)


## Grass, ferns and weeds as real blades, and wet river pebbles gathered at
## the wall feet and channel edges, so the backyards feel old and overgrown.
## Sizes are true scale: the boat is 12 cm long.
func _lane_dressing(world: Node3D) -> void:
	var R := course.reaches
	var grass: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	var peb_p: Array = []
	var peb_s: Array = []
	for i in [2, 3, 4, 6, 7]:
		var r: WaterCourse.Reach = R[i]
		var lip := 0.06 if i == 4 or i == 6 else LANE_LIP
		var feet: Array = [-1.0, 1.2] if i == 3 else ([] if i == 2 else [-1.72, 1.82])
		var s := rng.randf() * 0.2
		while s < r.length:
			# a fringe just beyond the coping: short, so the boat can see over it
			for sg: float in [-1.0, 1.0]:
				if rng.randf() < 0.6:
					var d := sg * (r.hw(s) + rng.randf_range(0.085, 0.16))
					var h := rng.randf_range(0.035, 0.09)
					grass.append(_tuft_xf(r.point(s, d, lip), h))
				if rng.randf() < 0.35:
					_pebble_cluster(peb_p, peb_s, r.point(s, sg * (r.hw(s) + rng.randf_range(0.08, 0.2)), lip), rng.randi_range(2, 5), 0.004, 0.012)
			# taller growth and ferns along the wall feet, stones gathered there
			for d: float in feet:
				var inward := -signf(d)
				if rng.randf() < 0.7:
					var dd: float = d + inward * rng.randf_range(0.03, 0.12)
					var h := rng.randf_range(0.12, 0.32)
					if rng.randf() < 0.35:
						ferns.append(_tuft_xf(r.point(s, dd, lip), h * 1.2))
					else:
						grass.append(_tuft_xf(r.point(s, dd, lip), h))
				if rng.randf() < 0.4:
					_pebble_cluster(peb_p, peb_s, r.point(s, d + inward * rng.randf_range(0.05, 0.2), lip), rng.randi_range(3, 7), 0.006, 0.022)
			s += rng.randf_range(0.18, 0.4)
	# weeds in the joint behind the kerb and at the foot of the house walls
	var z := STREET_Z0 - 0.5
	while z > STREET_Z1 + 0.5:
		if rng.randf() < 0.5:
			grass.append(_tuft_xf(Vector3(StreetKit.CURB_X + rng.randf_range(0.01, 0.04), StreetKit.CURB_TOP, z), rng.randf_range(0.03, 0.08)))
		if rng.randf() < 0.4:
			grass.append(_tuft_xf(Vector3(2.6 - rng.randf_range(0.02, 0.06), StreetKit.CURB_TOP, z), rng.randf_range(0.08, 0.22)))
		z -= rng.randf_range(0.6, 1.6)
	# the culvert: gravel and stones washed against both sides
	var pr: WaterCourse.Reach = R[8]
	var ps := 0.3
	while ps < pr.length - 0.3:
		for sg: float in [-1.0, 1.0]:
			if rng.randf() < 0.45:
				_pebble_cluster(peb_p, peb_s, pr.point(ps, sg * rng.randf_range(0.14, 0.16), -0.004), rng.randi_range(2, 5), 0.004, 0.012)
		ps += rng.randf_range(0.2, 0.45)
	world.add_child(_tufts(grass, Props.grass_tuft_mesh(11), "LaneGrass"))
	world.add_child(_tufts(ferns, Props.grass_tuft_mesh(12, 12, true), "LaneFerns"))
	var pm := Props.pebble_multimesh(peb_p, peb_s, 5)
	pm.name = "Pebbles"
	world.add_child(pm)


func _tuft_xf(p: Vector3, h: float) -> Transform3D:
	var spread := rng.randf_range(0.8, 1.4)
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * spread, h, h * spread)), p)


func _pebble_cluster(pts: Array, sizes: Array, at: Vector3, n: int, r0: float, r1: float) -> void:
	for j in n:
		var r := rng.randf_range(r0, r1)
		var off := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * r1 * 2.5
		pts.append(at + off + Vector3.UP * r * 0.25)
		sizes.append(r)


func _tufts(xfs: Array[Transform3D], mesh: Mesh, name_: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for j in xfs.size():
		mm.set_instance_transform(j, xfs[j])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Props.grass_material()
	mmi.name = name_
	return mmi


## The culvert is lit like an old storm drain: caged lamps hang from the
## crown of the arch, each throwing a warm pool down and ahead on the water,
## the walkways and the brick, with darkness between them and daylight at
## the far mouth. A conduit runs along the upper wall between the fittings.
## Things live here: moths and midges at the lamps, spiders in the corners,
## roaches on the walls, a mouse, a frog and a rat on the walkways - and
## some of them come for the boat.
func _culvert_lamps(b: WorldBuilder, world: Node3D, r: WaterCourse.Reach) -> void:
	var t := tun
	var sd := ChannelKit.side(r)
	var fw := ChannelKit.fwd(r)
	var P := func(s: float, d: float, y: float) -> Vector3:
		return r.point(s, d, y)
	var crown := t.crown() - 0.003
	var mk := b.k("metal_paint")
	var cd := 0.24
	var cyy := t.top(cd) - 0.022
	mk.cylinder(P.call(-0.05, cd, cyy), P.call(r.length + 0.05, cd, cyy), 0.008, 6)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.86, 0.62)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.7, 0.38)
	bulb_mat.emission_energy_multiplier = 7.0
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.albedo_texture = Props.round_tex()
	halo_mat.albedo_color = Color(1.0, 0.66, 0.34, 0.5)
	halo_mat.disable_fog = true
	for ls: float in PIPE_LAMPS:
		var mount: Vector3 = P.call(ls, 0, crown)
		# a short drop rod from the crown, so the lamp hangs into the tunnel
		var top: Vector3 = mount + Vector3(0, -0.08, 0)
		mk.cylinder(mount, top, 0.004, 5)
		mk.cylinder(P.call(ls, cd, cyy), mount + Vector3(0, -0.01, 0), 0.004, 5)
		mk.box(top + Vector3(-0.03, -0.008, -0.03), top + Vector3(0.03, 0.006, 0.03), Color.WHITE, false)
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.022
		sm.height = 0.044
		sm.is_hemisphere = true
		sm.radial_segments = 12
		sm.rings = 4
		dome.mesh = sm
		dome.rotation = Vector3(PI, 0, 0)
		dome.position = top + Vector3(0, -0.008, 0)
		dome.material_override = bulb_mat
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(dome)
		var ring_y := top.y - 0.024
		var prev := Vector3.ZERO
		for i in 9:
			var a := TAU * i / 8.0
			var p := Vector3(top.x + cos(a) * 0.025, ring_y, top.z + sin(a) * 0.025)
			if i > 0:
				mk.cylinder(prev, p, 0.0015, 3, Color.WHITE, false)
			if i % 2 == 0 and i < 8:
				mk.cylinder(p, top + Vector3(cos(a) * 0.027, -0.004, sin(a) * 0.027), 0.0015, 3, Color.WHITE, false)
				mk.cylinder(p, top + Vector3(0, -0.038, 0), 0.0015, 3, Color.WHITE, false)
			prev = p
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.24, 0.24)
		halo.mesh = q
		halo.material_override = halo_mat
		halo.position = top + Vector3(0, -0.025, 0)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(halo)
		# the lamp throws its light one way: down and ahead, a raking pool on
		# the water, the walkways and the far wall, the brick between left dark
		var light := SpotLight3D.new()
		var aim := (fw * 0.7 + Vector3.DOWN).normalized()
		light.transform = Transform3D(Basis.looking_at(aim, fw), top + Vector3(0, -0.03, 0))
		light.light_color = Color(1.0, 0.68, 0.38)
		light.light_energy = 5.0
		light.spot_range = 2.6
		light.spot_angle = 58.0
		light.spot_angle_attenuation = 1.5
		light.spot_attenuation = 1.15
		light.light_specular = 1.4
		light.shadow_bias = 0.02
		light.shadow_normal_bias = 0.5
		light.name = "PipeLamp"
		light.set_meta("shadow_ok", ls == SHAFT_S)
		light.set_meta("energy", light.light_energy)
		world.add_child(light)
		pipe_lamps.append(light)
		var glow := OmniLight3D.new()
		glow.position = top + Vector3(0, -0.03, 0)
		glow.light_color = Color(1.0, 0.7, 0.42)
		glow.light_energy = 0.4
		glow.omni_range = 0.7
		glow.omni_attenuation = 1.5
		world.add_child(glow)
		# moths round the lamp, midges in its light
		for m in 3:
			wildlife.add_moth(top + Vector3(0, -0.07, 0) + fw * 0.03, 0.07)
		wildlife.add_flies(top + Vector3(0, -0.2, 0) + fw * 0.15, Vector3(0.1, 0.07, 0.14), 26)
	# water drips from the crown by the middle lamp, caught in its light
	var drips := GPUParticles3D.new()
	drips.amount = 10
	drips.lifetime = 0.8
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.05, 0.002, 0.25)
	pm.direction = Vector3.DOWN
	pm.spread = 1.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.1
	pm.gravity = Vector3(0, -9.8, 0)
	drips.process_material = pm
	drips.draw_pass_1 = Props.drop_mesh(0.005)
	drips.position = P.call(SHAFT_S + 0.25, -0.06, crown - 0.01)
	drips.visibility_aabb = AABB(Vector3(-0.3, -0.9, -0.4), Vector3(0.6, 1.0, 0.8))
	world.add_child(drips)
	var ly := t.ledge
	# a broken brick fallen into the channel under the middle lamp
	var brick_at: Vector3 = P.call(SHAFT_S + 0.14, -0.12, -0.03)
	world.add_child(Props.mi(Props.brick_chunk(), brick_at, Vector3(0, 0.35, 0.12)))
	colliders.circle(Vector2(brick_at.x, brick_at.z), 0.045, 1.0, "stone")
	# side drains in the walls at walkway level, where small things bolt
	for inl: Array in [[SHAFT_S + 0.95, -1.0], [2.1, 1.0], [6.5, -1.0]]:
		var ip: Vector3 = P.call(inl[0], (t.wall - 0.002) * float(inl[1]), ly + 0.045)
		var inn: Vector3 = -sd * float(inl[1])
		for ring: Array in [[0.045, Color(0.3, 0.29, 0.27)], [0.034, Color(0.015, 0.015, 0.015)]]:
			var disc := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = ring[0]
			cm.bottom_radius = ring[0]
			cm.height = 0.004
			cm.radial_segments = 16
			disc.mesh = cm
			disc.material_override = Mats.std(ring[1], 0.6)
			disc.transform = Transform3D(Basis.looking_at(fw, inn), ip + inn * (0.001 if ring[0] > 0.04 else 0.003))
			world.add_child(disc)
	# a mouse on the left walkway in the pool of light: it bolts along the
	# walkway and into the side drain when the boat comes
	var inlet_s := SHAFT_S + 0.95
	critters.add_mouse(P.call(SHAFT_S + 0.1, -0.3, ly), PI * 0.8, [
		P.call(SHAFT_S + 0.4, -0.32, ly),
		P.call(inlet_s - 0.1, -0.38, ly),
		P.call(inlet_s, -t.wall + 0.02, ly + 0.02),
		P.call(inlet_s, -t.wall - 0.06, ly + 0.02)], 0.55)
	# bats roosting on the crown; the boat disturbs them and they stream out
	var out := r.point(r.length + 0.6, 0, 0.3)
	var away := r.point(r.length + 3.0, 1.0, 2.2)
	var trig := r.point(SHAFT_S - 0.3, 0, 0)
	critters.add_bat(P.call(SHAFT_S - 0.12, 0.05, crown - 0.004), [P.call(SHAFT_S + 0.35, 0.0, t.spring + 0.15), P.call(r.length - 0.5, 0.02, t.spring + 0.2), out, away], 0.6, trig)
	critters.add_bat(P.call(SHAFT_S + 0.12, -0.06, crown - 0.006), [P.call(SHAFT_S + 0.45, -0.03, t.spring + 0.1), P.call(r.length - 0.4, -0.04, t.spring + 0.18), out + Vector3(0.2, 0.1, 0), away + Vector3(-1.5, 0.5, 0)], 0.6, trig, 0.35)
	# spider webs: low in the corners where walkway meets wall, high where
	# the arch springs, and across the lamp drops
	var wi := 0
	for ws: float in [0.5, 1.15, 2.4, 2.9, 3.7, 4.6, 5.3, 5.9, 6.9, 7.6, 8.0]:
		var sx := 1.0 if wi % 2 == 0 else -1.0
		var high := wi % 3 == 1
		var wpos: Vector3 = P.call(ws, sx * (t.wall - 0.05), (t.spring + 0.06) if high else (ly + 0.05))
		var nrm: Vector3 = (fw * 0.55 - sd * sx * 0.8 + (Vector3.DOWN * 0.3 if high else Vector3.UP * 0.2)).normalized()
		wildlife.add_web(wpos, nrm, 0.13 if high else 0.1)
		wi += 1
	# cockroaches working the walls and walkways
	for rr: Array in [[0.7, -1.0, 0.09], [2.9, 1.0, 0.16], [5.0, -1.0, 0.22], [6.8, 1.0, 0.12], [3.3, -1.0, 0.0], [7.3, 1.0, 0.0]]:
		var pts: Array = []
		var on_wall: bool = float(rr[2]) > 0.0
		for j in 5:
			var ss: float = rr[0] + j * 0.15
			if on_wall:
				pts.append(P.call(ss, (t.wall - 0.002) * float(rr[1]), ly + float(rr[2]) + sin(j * 1.3) * 0.03))
			else:
				pts.append(P.call(ss, (t.chan_hw + 0.08 + sin(j * 1.7) * 0.06) * float(rr[1]), ly + 0.001))
		wildlife.add_roach(pts, (-sd * float(rr[1])) if on_wall else Vector3.UP)
	# the rat: it runs along the right walkway beside the boat, then leaps at
	# it, swims across and scrambles out on the far side
	wildlife.add_ledge_rat(r, 5.0, 1.0, tun, 5.1, 6.4)
	# a spider lets itself down on a thread from the arch; if the boat passes
	# beneath, it lands aboard and rides for a while
	wildlife.add_dropper(r, 2.3, 0.0, tun, 1.6)
	# a frog on the left walkway jumps in ahead of the boat
	wildlife.add_frog(r, 7.15, -1.0, tun, 6.4)


## The town along the canal: terraces on both quays, two stone footbridges,
## dinghies on their moorings, steps, bollards, lamps, bunting.
func _build_town(b: WorldBuilder, world: Node3D, top: float) -> void:
	var cr: WaterCourse.Reach = course.reaches[9]
	var XE := CANAL_END_X
	var wy := cr.y0
	# the terraces stand right on the quay edges, so from the water the town
	# rises straight up out of the canal; gaps where the bridges land
	var b0: float = BRIDGES_X[0]
	var b1: float = BRIDGES_X[1]
	for seg: Array in [[-12.0, b0 - 1.35, -59.32, -1.0], [b0 + 1.35, b1 - 1.35, -59.32, -1.0], [b1 + 1.35, XE - 0.4, -59.32, -1.0],
			[13.4, b1 - 1.35, -56.28, 1.0], [b1 + 1.35, XE - 0.4, -56.28, 1.0]]:
		b.zone = "town_%d" % int(seg[0])
		_town_row(b, world, seg[0], seg[1], seg[2], seg[3], top)
	b.zone = "harbour"
	# footbridges
	for bx: float in BRIDGES_X:
		TownKit.footbridge(b, bx, -56.3, -59.3, wy + 0.75, top - 0.35, top)
	# a lamp on the open quay by the culvert, lamps at both ends of each bridge
	Buildings.lamp_post(b, Vector3(4.0, top, -55.95), Vector3(0, 0, -1), world)
	for bx: float in BRIDGES_X:
		Buildings.lamp_post(b, Vector3(bx - 1.25, top + 1.06, -56.45), Vector3(0, 0, -1), world, 2.2)
		Buildings.lamp_post(b, Vector3(bx + 1.25, top + 1.06, -59.15), Vector3(0, 0, 1), world, 2.2)
	b.xf = Transform3D.IDENTITY
	# steps down to the water on the north quay
	TownKit.quay_steps(b, 26.0, -56.3, -1.0, top, wy - 0.05, 0.7)
	colliders.capsule(Vector2(26.0, -56.65), Vector2(26.0 + 14 * 0.28, -56.65), 0.36, 1.0, "steps")
	# boats on their moorings: the paper boat has to pick a way between them
	var moored := [[6.0, -1.0, Color(0.16, 0.3, 0.52), Color(0.92, 0.9, 0.84), 0.06],
		[30.5, -1.0, Color(0.18, 0.4, 0.3), Color(0.9, 0.76, 0.3), 0.1]]
	for m: Array in moored:
		var p := cr.point(m[0] - (-4.0), m[1], 0)
		var hull := BoatKit.rowing_boat(m[2], m[3], int(m[0]), false)
		hull.name = "Dinghy"
		traffic.add_moored(hull, p, PI * 0.5 + m[4], 0.6)
		dinghies.append(hull)
		# painter rope to a ring on the quay
		var qz := -56.3 if m[1] > 0 else -59.3
		b.k("rust").cylinder(Vector3(p.x + 1.3, wy + 0.25, p.z), Vector3(p.x + 1.9, wy + 1.4, qz), 0.012, 4)
	# a narrowboat moored against the south quay between the bridges, its
	# fenders on the stones: the way past is the narrow water on the north side
	var nb := BoatKit.narrowboat(9.0, Color(0.12, 0.3, 0.2), Color(0.58, 0.1, 0.08), 5)
	traffic.add_moored(nb, cr.point(15.8 + 4.0, -0.42, 0.0), -PI * 0.5, 0.25)
	for mx: float in [12.2, 19.6]:
		b.k("rust").cylinder(Vector3(mx, wy + 0.4, -59.15), Vector3(mx - 0.3 * signf(mx - 16.0), top, -59.45), 0.015, 4)
	# a rower who goes down to the harbour mouth and back, keeping to the
	# north side; their wash rocks the paper boat
	var rower := BoatKit.rowing_boat(Color(0.62, 0.16, 0.1), Color(0.92, 0.88, 0.76), 7)
	traffic.add_shuttle(rower, [cr.point(27.5 + 4.0, 0.55, 0.0), cr.point(CANAL_END_X + 4.0 + 1.5, 0.55, 0.0)], 0.55, 5.0, 2.0)
	# a mallard and her ducklings, another pair further down
	var loop1: Array = []
	for a in 8:
		var t := TAU * a / 8.0
		loop1.append(cr.point(7.5 + cos(t) * 1.2, -0.6 + sin(t) * 0.28, 0.0))
	var mum := wildlife.add_duck(loop1, -1, 0.0, "hen")
	for dl in 3:
		wildlife.add_duck([], mum, dl * 0.22)
	var loop2: Array = []
	for a in 8:
		var t := TAU * a / 8.0
		loop2.append(course.reaches[10].point(3.0 - cos(t) * 1.5, -1.5 + sin(t) * 0.4, 0.0))
	var drake := wildlife.add_duck(loop2, -1, 3.0, "drake")
	wildlife.add_duck([], drake, 0.15, "hen")
	# gulls on the bridge parapets and a bollard
	wildlife.add_gull(Vector3(BRIDGES_X[0] - 1.06, top + 1.07, -56.55), PI * 0.5, Vector3(BRIDGES_X[0] + 7.0, top + 4.5, -52.0), 2.6)
	wildlife.add_gull(Vector3(BRIDGES_X[1] + 1.06, top + 1.07, -58.6), -PI * 0.4, Vector3(BRIDGES_X[1] + 9.0, top + 5.0, -64.0), 2.4)
	wildlife.add_gull(Vector3(BRIDGES_X[1] - 1.06, top + 1.07, -57.0), PI * 0.6, Vector3(BRIDGES_X[1] + 6.0, top + 6.0, -66.0), 3.2)
	_canal_flotsam(cr)
	# bunting across the canal by the first bridge and the steps
	TownKit.bunting(world, Vector3(11.5, top + 3.6, -55.6), Vector3(11.5, top + 3.4, -60.2), 0.6, rng)
	TownKit.bunting(world, Vector3(20.0, top + 3.2, -55.6), Vector3(20.5, top + 3.6, -60.2), 0.5, rng)


## Things adrift in the canal, each one riding the water and solid to the
## paper boat, set so the way down weaves from side to side: a baulk of
## timber off the north quay, a lifebuoy lost off a boat, a jerrycan and a
## crate washed out of a yard, a half-sunk oil drum past the steps. Rafts of
## duckweed gather in the still corners under the quays.
func _canal_flotsam(cr: WaterCourse.Reach) -> void:
	var wood := Mats.pbr("wood", 0.6, {"wetness": 0.7, "tint": Color(0.82, 0.7, 0.54)})
	var baulk := Node3D.new()
	baulk.name = "Baulk"
	var bm := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.16, 0.1, 1.15)
	bm.mesh = bx
	bm.material_override = wood
	bm.position.y = -0.03
	bm.rotation.z = 0.06
	baulk.add_child(bm)
	_set_adrift(baulk, cr.point(6.0, 0.92, 0.0), 0.12, 1.15, 0.17)
	_set_adrift(_scan_float("lifebuoy", 0.62, true), cr.point(9.4, -0.55, 0.0), 0.9, 0.56, 0.56)
	_set_adrift(_scan_float("plastic_jerrycan", 0.42, false, 0.55), cr.point(16.2, 1.27, 0.0), 2.2, 0.36, 0.2)
	_set_adrift(_scan_float("plastic_crate_01", 0.5, false, 0.6), cr.point(14.6, -0.55, 0.0), 0.5, 0.46, 0.34)
	_set_adrift(_scan_float("Barrel_01", 0.62, false, 0.62), cr.point(28.6, 0.5, 0.0), 0.0, 0.5, 0.5)
	# duckweed under the quays, out of the current
	var weed := StandardMaterial3D.new()
	weed.albedo_texture = Props.round_tex()
	weed.albedo_color = Color(0.32, 0.42, 0.14)
	weed.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	weed.roughness = 0.55
	for spot: Array in [[2.5, -1.35, 1.6], [11.0, 1.3, 2.2], [17.5, 1.35, 1.2], [26.5, -1.3, 2.6], [33.0, 1.3, 1.4]]:
		for i in 7:
			var q := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			var sz := rng.randf_range(0.35, 0.8) * float(spot[2]) * 0.5
			pm.size = Vector2(sz, sz * rng.randf_range(0.5, 0.9))
			q.mesh = pm
			q.material_override = weed
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var dd := clampf(float(spot[1]) - signf(spot[1]) * rng.randf_range(0.0, 0.45), -1.46, 1.46)
			q.position = cr.point(float(spot[0]) + rng.randf_range(-1.0, 1.0) * float(spot[2]), dd, 0.0) + Vector3(0, 0.004 + i * 0.0004, 0)
			q.rotation.y = rng.randf() * TAU
			traffic.add_child(q)


## A scanned prop to set adrift, fitted to `size` across and laid flat if
## `flat`; `sink` is how much of its height rides under the water.
func _scan_float(id: String, size: float, flat := false, sink := 0.3) -> Node3D:
	var holder := Node3D.new()
	holder.name = id
	var n := Scans.make(id)
	holder.add_child(n)
	var b0 := Scans.bounds(n)
	if flat and b0.size.y > minf(b0.size.x, b0.size.z):
		# a ring stood on edge: lay it down on the water
		if b0.size.z < b0.size.x:
			n.rotation.x = PI * 0.5
		else:
			n.rotation.z = PI * 0.5
	var rb := Transform3D(n.basis, Vector3.ZERO) * b0
	n.scale = Vector3.ONE * (size / maxf(maxf(rb.size.x, rb.size.z), 0.01))
	var lo := n.transform * b0
	n.position.y = -(lo.position.y + lo.size.y * sink)
	return holder


func _set_adrift(n: Node3D, wl: Vector3, yaw: float, length: float, beam: float) -> void:
	n.set_meta("length", length)
	n.set_meta("beam", beam)
	traffic.add_moored(n, wl, yaw, 0.5)


## Houses shoulder to shoulder from x0 to x1 with their fronts on the quay
## edge at z, facing the canal (side = -1: south quay, +1: north quay), each
## with a bracket lamp over the water.
func _town_row(b: WorldBuilder, world: Node3D, x0: float, x1: float, z: float, side: float, top: float) -> void:
	var styles := ["brick", "brick2", "plaster", "brick", "plaster", "brick2"]
	var tints := [Color(0.95, 0.88, 0.76), Color(0.82, 0.88, 0.9), Color(0.8, 0.86, 0.8), Color(0.96, 0.92, 0.84), Color(0.9, 0.8, 0.8)]
	var houses := []
	var left := x1 - x0
	var i := int(absf(x0) * 3.0)
	while left > 0.5:
		var w := rng.randf_range(4.8, 6.6)
		if left - w < 4.2:
			w = left
		var st: String = styles[i % styles.size()]
		var h := {"w": w, "style": st, "lit": [rng.randf() < 0.6, rng.randf() < 0.5, rng.randf() < 0.35]}
		if st == "plaster":
			h["tint"] = tints[i % tints.size()]
		if i % 3 == 1:
			h["shop"] = i % 8
		houses.append(h)
		left -= w
		i += 1
	var into := Vector3(0, 0, -1) if side < 0 else Vector3(0, 0, 1)
	var origin := Vector3(x0, top, z) if side < 0 else Vector3(x1, top, z)
	var along := Vector3(1, 0, 0) if side < 0 else Vector3(-1, 0, 0)
	Buildings.row(b, origin, along, into, houses, rng, world)
	# bracket lamps on the fronts, leaning out over the water
	var x := x0 + 2.2
	while x < x1 - 1.0:
		Buildings.lamp_post(b, Vector3(x, top + 2.45, z - into.z * 0.06), -into, world, 0.55)
		x += 6.5
	b.xf = Transform3D.IDENTITY


## A small step down where one channel spills into the next.
## A slab of stone or timber along a reach: s0..s1 along, d0..d1 across,
## y0..y1 high (water-relative); top and all four sides.
func _reach_slab(k: MeshKit, r: WaterCourse.Reach, s0: float, s1: float, d0: float, d1: float, y0: float, y1: float, col := Color.WHITE) -> void:
	var c := [r.point(s0, d0, y0), r.point(s1, d0, y0), r.point(s1, d1, y0), r.point(s0, d1, y0)]
	var up := Vector3(0, y1 - y0, 0)
	var fw := Vector3(r.dir.x, 0, r.dir.y)
	var rt := Vector3(r.right.x, 0, r.right.y)
	k.face([c[0] + up, c[1] + up, c[2] + up, c[3] + up], Vector3.UP, col)
	k.face([c[0], c[1], c[1] + up, c[0] + up], -rt, col)
	k.face([c[3], c[2], c[2] + up, c[3] + up], rt, col)
	k.face([c[0], c[3], c[3] + up, c[0] + up], -fw, col)
	k.face([c[1], c[2], c[2] + up, c[1] + up], fw, col)


## The harbour finale: a stone pier on the south side of the fairway, the
## fishermen's pontoon on the north, fishing boats moored on both, a launch
## crossing the fairway, Papa's empty mooring buoy at the end and Old Nell
## waiting on the pier end with her lantern.
func _build_harbour_finale(b: WorldBuilder, world: Node3D) -> void:
	var hr: WaterCourse.Reach = course.reaches[10]
	var L := hr.length
	b.zone = "harbour_finale"
	b.xf = Transform3D.IDENTITY
	# the stone pier: wall faces down into the water, a coping and iron rings
	_reach_slab(b.k("quay"), hr, -0.6, L - 3.6, -4.2, -2.45, -2.5, 1.25)
	_reach_slab(b.k("coping"), hr, -0.6, L - 3.5, -2.5, -2.4, 1.15, 1.32, Color(0.85, 0.85, 0.83))
	var s := 1.5
	while s < L - 4.0:
		var bp := hr.point(s, -2.62, 1.25)
		TownKit.bollard(b, bp)
		b.k("rust").cylinder(hr.point(s + 0.6, -2.41, 0.55), hr.point(s + 0.6, -2.38, 0.42), 0.07, 8)
		s += 3.0
	# a ladder down the pier face
	for dz: float in [-0.2, 0.2]:
		b.k("rust").cylinder(hr.point(6.0 + dz, -2.42, -0.6), hr.point(6.0 + dz, -2.42, 1.25), 0.02, 6)
	var ry := -0.5
	while ry < 1.2:
		b.k("rust").cylinder(hr.point(5.8, -2.4, ry), hr.point(6.2, -2.4, ry), 0.015, 6)
		ry += 0.3
	# the pontoon: timber deck on floats, held by piles
	_reach_slab(b.k("wood_wet"), hr, 0.8, L - 5.0, 2.45, 3.4, -0.05, 0.22, Color(0.75, 0.7, 0.62))
	_reach_slab(b.k("float"), hr, 0.9, L - 5.1, 2.5, 3.35, -0.2, -0.05, Color(0.3, 0.3, 0.32))
	s = 1.5
	while s < L - 5.0:
		b.k("wood_wet").cylinder(hr.point(s, 3.55, -2.4), hr.point(s, 3.55, 1.8), 0.14, 8, Color(0.5, 0.42, 0.32))
		b.k("wood_wet").cylinder(hr.point(s, 2.42, 0.22), hr.point(s, 2.42, 0.55), 0.04, 6, Color(0.55, 0.46, 0.36))
		s += 3.2
	# fishing boats: one alongside the pier, narrowing the fairway; the rest
	# on the far sides of the pier and pontoon, and out at anchor
	var yaw := atan2(-hr.dir.x, -hr.dir.y) + PI
	traffic.add_moored(BoatKit.fishing_boat(7.5, Color(0.12, 0.28, 0.5), 3, true), hr.point(9.0, -1.15, 0.0), yaw, 1.0)
	traffic.add_moored(_named(BoatKit.fishing_boat(8.5, Color(0.55, 0.12, 0.1), 4), "mary_ann", 8.5, Color(0.55, 0.12, 0.1)), hr.point(5.0, 4.95, 0.0), yaw + 0.05, 1.0)
	traffic.add_moored(_named(BoatKit.fishing_boat(7.0, Color(0.15, 0.35, 0.25), 6), "puffin", 7.0, Color(0.15, 0.35, 0.25)), hr.point(12.5, 4.9, 0.0), yaw - PI, 1.0)
	traffic.add_moored(_named(BoatKit.fishing_boat(8.0, Color(0.2, 0.22, 0.25), 8), "sea_holly", 8.0, Color(0.2, 0.22, 0.25)), hr.point(7.0, -6.0, 0.0), yaw + 0.1, 1.2)
	traffic.add_moored(BoatKit.launch(Color(0.85, 0.82, 0.74), Color(0.4, 0.2, 0.1), 9, false), hr.point(14.5, -5.6, 0.0), yaw - 0.3, 1.2)
	traffic.add_moored(_named(BoatKit.fishing_boat(9.0, Color(0.5, 0.45, 0.2), 10), "harvest_moon", 9.0, Color(0.5, 0.45, 0.2)), hr.point(26.0, 8.0, 0.0), yaw + 0.8, 1.4)
	traffic.add_moored(_named(BoatKit.fishing_boat(7.5, Color(0.12, 0.2, 0.4), 11), "bonny_lass", 7.5, Color(0.12, 0.2, 0.4)), hr.point(30.0, -9.0, 0.0), yaw - 0.5, 1.4)
	# the harbour launch crosses the fairway between the pier end and the mooring
	var ln := BoatKit.launch(Color(0.82, 0.8, 0.72), Color(0.12, 0.25, 0.45), 12)
	traffic.add_shuttle(ln, [hr.point(L - 2.6, -14.0, 0.0), hr.point(L - 2.6, 14.0, 0.0)], 2.0, 3.5, 4.0)
	# Papa's mooring buoy - the Kestrel isn't on it
	var buoy := Node3D.new()
	buoy.name = "MooringBuoy"
	world.add_child(buoy)
	buoy.position = hr.point(L - 0.35, 0.0, 0.0)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.75, 0.12, 0.08)
	red.roughness = 0.5
	# sun-faded, scuffed and streaked: the boats' weathered-paint texture
	if ResourceLoader.exists("res://assets/pbr/hullpaint/grime.jpg"):
		red.albedo_texture = load("res://assets/pbr/hullpaint/grime.jpg")
		red.normal_enabled = true
		red.normal_texture = load("res://assets/pbr/hullpaint/nor.jpg")
		red.uv1_triplanar = true
		red.uv1_scale = Vector3(1.2, 1.2, 1.2)
	var sp := SphereMesh.new()
	sp.radius = 0.32
	sp.height = 0.55
	var bm := MeshInstance3D.new()
	bm.mesh = sp
	bm.material_override = red
	bm.position.y = 0.08
	buoy.add_child(bm)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.05
	tm.outer_radius = 0.08
	ring.mesh = tm
	ring.material_override = Mats.pbr("metal", 0.3, {"wetness": 0.8})
	ring.position.y = 0.38
	ring.rotation.x = PI * 0.5
	buoy.add_child(ring)
	# a lit navigation buoy (photo-scanned) marks the edge of the fairway
	Scans.place(world, "ocean_buoy", hr.point(24.0, -7.5, 0.0), 0.0, 1.0, 0.3)
	# the boat's name painted on the buoy, facing up the harbour
	bm.layers |= 1 << 11
	var back := -Vector3(hr.dir.x, 0, hr.dir.y)
	BoatKit.painted_name(buoy, "res://assets/gen/name_kestrel.png", Vector3(0, 0.17, 0) + back * 0.25,
		back, back.cross(Vector3.UP), 0.4, 0.4, 1 << 11)
	colliders.circle(Vector2(buoy.position.x, buoy.position.z), 0.3, 0.3, "buoy")
	# tyres hung on the pier face as fenders, a lifebuoy, gear on the pier
	var rt := atan2(hr.right.x, hr.right.y)
	for fs: float in [3.0, 7.5, 11.0, 15.5]:
		var ty := Scans.make("old_tyre", 0.8)
		world.add_child(ty)
		ty.position = hr.point(fs, -2.47, 0.15)
		ty.rotation.y = rt
	var lb := Scans.make("lifebuoy", 0.8)
	world.add_child(lb)
	lb.position = hr.point(8.6, -2.44, 0.95)
	lb.rotation.y = rt
	Scans.place(world, "wooden_crate_01", hr.point(L - 6.5, -3.5, 1.25), 0.3, 0.9)
	Scans.place(world, "wooden_crate_01", hr.point(L - 6.4, -3.55, 1.25 + 0.31), 0.1, 0.9)
	Scans.place(world, "Barrel_01", hr.point(L - 7.6, -3.7, 1.25), 0.0, 0.85)
	Scans.place(world, "wooden_barrels_01", hr.point(12.0, -3.6, 1.25), rt, 0.55)
	Scans.place(world, "plastic_crate_01", hr.point(L - 5.2, 2.9, 0.22), 0.4)
	Scans.place(world, "lateral_sea_marker", hr.point(20.0, 7.5, 0.0), 0.0, 0.6, 0.12)
	# Old Nell on the pier end, lantern in hand
	nell = BoatKit.keeper()
	world.add_child(nell)
	nell.position = hr.point(L - 4.0, -3.0, 1.25)
	var to := hr.point(L - 0.35, 0.0, 1.32) - nell.position
	nell.rotation.y = atan2(-to.x, -to.z)
	# the far shore across the bay: low hills and a headland, softened by the
	# rain haze, with a scatter of cottages along the water
	b.zone = "far_shore"
	var ks := b.k("silhouette")
	var o := Vector3(70.0, -2.6, -70.0)
	var steps := 48
	var prev := Vector3.ZERO
	var prev_h := 0.0
	for i in steps + 1:
		var a := deg_to_rad(lerpf(-75.0, 35.0, float(i) / steps))
		var rad := 165.0 + 20.0 * sin(i * 0.7)
		var p := o + Vector3(cos(a) * rad, 0, sin(a) * rad)
		var h := 6.0 + 4.0 * sin(i * 0.37 + 1.0) + 2.5 * sin(i * 1.3) + (6.0 if i > 30 and i < 38 else 0.0)
		if i > 0:
			ks.face([prev, p, p + Vector3(0, h, 0), prev + Vector3(0, prev_h, 0)], o - p, Color(0.55, 0.58, 0.6))
			if i % 3 == 0 and i < 28:
				var c := prev.lerp(p, 0.5) + (o - p).normalized() * 6.0
				ks.box(c + Vector3(-3, 0, -2), c + Vector3(3, 4.5, 2), Color(0.75, 0.74, 0.72))
		prev = p
		prev_h = h
	b.zone = "harbour"


## Lucky stars: little folded paper stars Mira made, lost along the way.
func _lucky_star(parent: Node3D, p: Vector3, col: Color, name_: String) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.6
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.35
	m.rim_enabled = true
	m.rim = 0.4
	var mi := MeshInstance3D.new()
	mi.mesh = _star_mesh()
	mi.material_override = m
	mi.position = p + Vector3(0, 0.004, 0)
	mi.rotation = Vector3(0, rng.randf() * TAU, 0)
	mi.name = "Star_" + name_
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	crayons.append({"node": mi, "pos": p, "got": false, "name": name_, "base_y": p.y + 0.004, "kind": "star"})


static var _star: ArrayMesh
static func _star_mesh() -> ArrayMesh:
	if _star:
		return _star
	# a puffed five-point star, 2 cm across, creased along each point
	var k := MeshKit.new()
	var ro := 0.011
	var ri := 0.0048
	var h := 0.0042
	var pts: Array = []
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		var rr := ro if i % 2 == 0 else ri
		pts.append(Vector3(cos(a) * rr, 0, sin(a) * rr))
	for sy: float in [1.0, -1.0]:
		var c := Vector3(0, h * sy, 0)
		for i in 10:
			var a: Vector3 = pts[i]
			var bb: Vector3 = pts[(i + 1) % 10]
			var n := (a - c).cross(bb - c)
			if n.y * sy < 0.0:
				n = -n
			k.face([c, a, bb], n)
	_star = k.build()
	return _star


func _weir(b: WorldBuilder, r: WaterCourse.Reach, s: float, y_top: float, y_bot: float) -> void:
	var hw := r.hw(s) + 0.005
	var p0 := r.point(s, -hw, 0)
	var p1 := r.point(s, hw, 0)
	b.k("chan").face([Vector3(p0.x, y_bot, p0.z), Vector3(p1.x, y_bot, p1.z), Vector3(p1.x, y_top, p1.z), Vector3(p0.x, y_top, p0.z)], -ChannelKit.fwd(r))


func _build_harbour(b: WorldBuilder, world: Node3D) -> void:
	b.zone = "harbour"
	b.xf = Transform3D.IDENTITY
	var pipe := course.reaches[8]
	var top := 0.9
	# culvert: a brick tunnel - lighter, finer brick than the street walls -
	# with a channel down the middle, stone walkways and a brick arch, and
	# projecting brick rings at every lamp and at both mouths
	var brick := Mats.pbr("brick2", 1.3, {"wetness": 0.7, "streaks": 0.7, "rough_scale": 0.95, "normal_depth": 0.55, "tint": Color(0.9, 0.78, 0.68)})
	var ring_mat := Mats.pbr("brick2", 0.9, {"wetness": 0.7, "streaks": 0.5, "normal_depth": 0.6, "tint": Color(0.78, 0.66, 0.58)})
	var flags := Mats.pbr("paver", 0.7, {"wetness": 0.9, "puddles": 0.5, "puddle_scale": 3.0, "tint": Color(0.72, 0.7, 0.66)})
	var silt := Mats.pbr("soil", 0.8, {"wetness": 1.0, "tint": Color(0.35, 0.32, 0.26)})
	var cope := Mats.pbr("curb", 0.5, {"wetness": 0.9, "streaks": 0.4, "tint": Color(0.7, 0.68, 0.63)})
	ChannelKit.tunnel(world, pipe, tun, {"bed": silt, "chan": ring_mat, "ledge": flags, "brick": brick, "cope": cope}, -0.02, pipe.length + 0.02, 24)
	for rs: float in [0.04] + PIPE_LAMPS + [pipe.length - 0.04]:
		ChannelKit.tunnel_ring(world, pipe, tun, rs, ring_mat, 0.09 if rs < 0.1 or rs > pipe.length - 0.1 else 0.06)
	# slime on the channel walls at the waterline
	ChannelKit.algae_band(b, pipe, 0.0, pipe.length, tun.chan_hw, -1.0, -0.03, 0.035, "algae", 0.5)
	ChannelKit.algae_band(b, pipe, 0.0, pipe.length, -tun.chan_hw, 1.0, -0.03, 0.03, "algae", 0.6)
	_culvert_lamps(b, world, pipe)
	# slime at the canal waterline along both quays
	var cl: float = course.reaches[9].length
	ChannelKit.algae_band(b, course.reaches[9], -8.0, cl + 1.0, 1.5, -1.0, -0.06, 0.13, "algae", 0.9)
	ChannelKit.algae_band(b, course.reaches[9], -8.0, cl + 1.0, -1.5, 1.0, -0.06, 0.11, "algae", 0.8)
	var XE := CANAL_END_X
	HarbourKit.headwall(b, Vector3(0.9, pipe.pipe_cy, -48.0), Vector3(0, 0, 1), pipe.pipe_r, -12.9, 13.1, -0.3, top, "stone_wall", false)
	HarbourKit.headwall(b, Vector3(0.9, pipe.pipe_cy, -56.3), Vector3(0, 0, -1), pipe.pipe_r, -12.9, 13.1, -2.6, top, "quay", false)
	# the faces round the horseshoe mouths
	var hh := pipe.pipe_r + 0.08
	ChannelKit.portal(b, pipe, tun, 0.0, Vector3(0, 0, 1), hh, pipe.pipe_cy - hh - pipe.water_y(0.0), pipe.pipe_cy + hh - pipe.water_y(0.0), "stone_wall")
	ChannelKit.portal(b, pipe, tun, pipe.length, Vector3(0, 0, -1), hh, pipe.pipe_cy - hh - pipe.water_y(pipe.length), pipe.pipe_cy + hh - pipe.water_y(pipe.length), "quay")
	b.k("quay").face([Vector3(13.1, -2.6, -56.3), Vector3(XE, -2.6, -56.3), Vector3(XE, top, -56.3), Vector3(13.1, top, -56.3)], Vector3(0, 0, -1))
	# harbour road on the embankment
	b.k("cobble").face([Vector3(-12, top, -48.0), Vector3(XE, top, -48.0), Vector3(XE, top, -56.3), Vector3(-12, top, -56.3)], Vector3.UP)
	b.k("coping").box(Vector3(-12, top - 0.2, -48.25), Vector3(13.1, top + 0.08, -47.95), Color(0.85, 0.85, 0.83))
	b.k("coping").box(Vector3(-12, top - 0.2, -56.3), Vector3(XE, top + 0.06, -56.0), Color(0.85, 0.85, 0.83))
	# the quay turns along the harbour edge at both canal mouths
	b.k("quay").face([Vector3(XE, -2.6, -56.3), Vector3(XE, -2.6, -40.0), Vector3(XE, top, -40.0), Vector3(XE, top, -56.3)], Vector3.RIGHT)
	b.k("quay").face([Vector3(XE, -2.6, -59.3), Vector3(XE, -2.6, -70.0), Vector3(XE, top, -70.0), Vector3(XE, top, -59.3)], Vector3.RIGHT)
	b.k("cobble").face([Vector3(13.1, top, -40.0), Vector3(XE, top, -40.0), Vector3(XE, top, -48.0), Vector3(13.1, top, -48.0)], Vector3.UP)
	b.k("cobble").face([Vector3(13.1, top, -45.0), Vector3(13.1, top, -48.0), Vector3(-12, top, -48.0), Vector3(-12, top, -45.0)], Vector3.UP)
	# quay railing
	var x := -12.0
	while x <= 3.0:
		b.k("metal_paint").cylinder(Vector3(x, top + 0.06, -56.15), Vector3(x, top + 1.05, -56.15), 0.025, 6)
		x += 1.6
	b.k("metal_paint").cylinder(Vector3(-12, top + 1.05, -56.15), Vector3(3.0, top + 1.05, -56.15), 0.03, 6)
	b.k("metal_paint").cylinder(Vector3(-12, top + 0.55, -56.15), Vector3(3.0, top + 0.55, -56.15), 0.02, 6)
	# canal: far quay, bed (the slimy tide line is the algae band)
	var canal := course.reaches[9]
	b.k("quay").face([Vector3(-12, -2.6, -59.3), Vector3(XE, -2.6, -59.3), Vector3(XE, top, -59.3), Vector3(-12, top, -59.3)], Vector3(0, 0, 1))
	b.k("coping").box(Vector3(-12, top - 0.2, -59.6), Vector3(XE, top + 0.06, -59.3), Color(0.85, 0.85, 0.83))
	b.k("cobble").face([Vector3(-12, top, -59.6), Vector3(XE, top, -59.6), Vector3(XE, top, -70), Vector3(-12, top, -70)], Vector3.UP)
	b.k("void").face([Vector3(-12, -2.6, -56.3), Vector3(XE, -2.6, -56.3), Vector3(XE, -2.6, -59.3), Vector3(-12, -2.6, -59.3)], Vector3.UP)
	# iron ladder and mooring rings on the near quay
	for lx: float in [4.5]:
		b.k("rust").cylinder(Vector3(lx - 0.2, -2.4, -56.36), Vector3(lx - 0.2, top, -56.36), 0.02, 6)
		b.k("rust").cylinder(Vector3(lx + 0.2, -2.4, -56.36), Vector3(lx + 0.2, top, -56.36), 0.02, 6)
		var ry := -2.3
		while ry < top:
			b.k("rust").cylinder(Vector3(lx - 0.2, ry, -56.4), Vector3(lx + 0.2, ry, -56.4), 0.015, 6)
			ry += 0.3
	_build_town(b, world, top)
	# the harbour opens to the east; the lighthouse stands on the breakwater
	lighthouse_lamp = HarbourKit.lighthouse(b, world, LIGHTHOUSE)
	_build_harbour_finale(b, world)


func _build_water(world: Node3D) -> void:
	var R := course.reaches
	for i in R.size():
		var r: WaterCourse.Reach = R[i]
		var rain_k := 0.0 if r.covered else 1.0
		var murk := Color(0.3, 0.26, 0.19)
		if r.name == "canal":
			murk = Color(0.26, 0.3, 0.23)
		elif r.name == "pipe":
			murk = Color(0.05, 0.045, 0.035)
		var m := Mats.water(rain_k, r.dir * r.speed, murk)
		if r.name != "street" and r.name != "canal":
			m.set_shader_parameter("absorb", Vector3(22.0, 26.0, 34.0))
		match r.name:
			"street":
				m.set_shader_parameter("absorb", Vector3(30.0, 36.0, 50.0))
				m.set_shader_parameter("streaks", 0.9)
				ChannelKit.water(world, r, -0.55, 0.124, m, -(STREET_Z0 - 2.0), r.length)
			"canal":
				ChannelKit.water(world, r, -1.52, 1.52, m, -8.0, r.length + 0.5)
			"harbour":
				pass    # the open harbour plane below
			"pipe":
				ChannelKit.water(world, r, -tun.chan_hw - 0.004, tun.chan_hw + 0.004, m, -0.02, r.length)
			_:
				var e := 0.0 if r.drop else 0.02
				ChannelKit.water(world, r, -r.half_w - 0.006, r.half_w + 0.006, m, -0.02, r.length + e, -r.hw(r.length) - 0.006, r.hw(r.length) + 0.006)
	# the open harbour
	var hm := Mats.water(1.0, Vector2(0.05, 0.0), Color(0.09, 0.12, 0.12))
	hm.set_shader_parameter("wave_tile", 1.2)
	var k := MeshKit.new()
	k.face([Vector3(CANAL_END_X, -1.9, -59.3), Vector3(400, -1.9, -59.3), Vector3(400, -1.9, -400), Vector3(CANAL_END_X, -1.9, -400)], Vector3.UP)
	k.face([Vector3(CANAL_END_X, -1.9, -40), Vector3(400, -1.9, -40), Vector3(400, -1.9, -59.3), Vector3(CANAL_END_X, -1.9, -59.3)], Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = hm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	# the culvert pours into the canal
	var pipe: WaterCourse.Reach = R[8]
	HarbourKit.waterfall(world, pipe.point(pipe.length, 0, 0.002), Vector3(0, 0, -1), tun.chan_hw * 2.0 - 0.02, pipe.speed + 0.1, R[9].y0)


## Dark interiors: the slot and the culvert don't see the sky.
func _build_light_volumes(world: Node3D) -> void:
	for spec: Array in [[Vector3(0.28, 0.05, -27.15), Vector3(0.5, 0.35, 1.8)], [Vector3(0.9, 0.24, -52.15), Vector3(0.95, 0.9, 8.4)]]:
		var p := ReflectionProbe.new()
		p.position = spec[0]
		p.size = spec[1]
		p.interior = true
		p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		p.ambient_color = Color(0.05, 0.055, 0.06) if spec[0].z > -40.0 else Color(0.018, 0.016, 0.014)
		p.ambient_color_energy = 1.0
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.intensity = 0.4 if spec[0].z > -40.0 else 0.12
		world.add_child(p)
	var outside := ReflectionProbe.new()
	outside.size = Vector3(6.0, 3.0, 36.0)
	outside.position = Vector3(0.5, 1.0, -10.0)
	outside.box_projection = true
	outside.update_mode = ReflectionProbe.UPDATE_ONCE
	outside.max_distance = 40.0
	world.add_child(outside)


func _quad(w: float, h: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	return q


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	# street: a stick wedged in the gutter, a crushed can, a lost brick
	_twig(props, Vector2(0.12, -6.8), Vector2(0.31, -7.25), 0.011)
	var can := Props.mi(Props.can_mesh(), Vector3(0.2, -0.035, -10.0), Vector3(0.1, 0.4, 0.15))
	can.material_override = Mats.textured("res://assets/gen/can_label.png", 0.3)
	props.add_child(can)
	colliders.capsule(Vector2(0.16, -9.95), Vector2(0.25, -10.05), 0.03, 0.8, "can")
	var brick := Props.mi(Props.brick_chunk(), Vector3(0.29, -0.06, -16.5), Vector3(0.05, 0.7, 0.1), Vector3(1.1, 1.1, 1.1))
	brick.material_override = Mats.pbr("brick", 0.3, {"wetness": 1.0})
	props.add_child(brick)
	colliders.circle(Vector2(0.29, -16.5), 0.05, 1.0, "brick")
	# a bath duck washed out of somebody's yard, caught against the kerb
	var duck := Scans.make("rubber_duck_toy", 0.3)
	props.add_child(duck)
	duck.position = Vector3(0.355, STREET_WATER_Y - 0.012, -14.0)
	duck.rotation.y = 2.4
	colliders.circle(Vector2(0.355, -14.0), 0.045, 0.6, "duck")
	# street furniture, photo-scanned: a hydrant, bins, a manhole in the road
	var hy := Scans.place(props, "fire_hydrant", Vector3(1.9, StreetKit.CURB_TOP, -15.0), -PI * 0.5, 0.8)
	hy.name = "Hydrant"
	Scans.place(props, "metal_trash_can", Vector3(2.25, StreetKit.CURB_TOP, -19.3), PI * 0.5, 0.9)
	Scans.place(props, "trashbag", Vector3(0.85, StreetKit.CURB_TOP, -6.6), 0.6, 0.8)
	Scans.place(props, "trashbag", Vector3(1.1, StreetKit.CURB_TOP, -6.9), 2.1, 0.7)
	Scans.place(props, "cardboard_box_01", Vector3(1.6, StreetKit.CURB_TOP, -19.6), 0.4, 0.9)
	Scans.place(props, "water_manhole_cover", Vector3(-2.4, StreetKit.road_y(-2.4) + 0.004, -9.0), 0.3, 0.9)
	# a jam of twigs just before the end
	_twig(props, Vector2(0.13, -23.45), Vector2(0.3, -23.58), 0.01)
	_twig(props, Vector2(0.41, -24.5), Vector2(0.27, -24.4), 0.01)
	# pebbles along the street edge, under water and on the asphalt
	var pts := []
	var sizes := []
	for i in 260:
		var z := rng.randf_range(STREET_Z1, STREET_Z0)
		var x := rng.randf_range(-0.6, 0.38)
		if absf(z - GRATE.get_center().y) < 0.4 and x > 0.0:
			continue
		var y := StreetKit.pan_y(x) if x > 0.0 else StreetKit.road_y(x)
		pts.append(Vector3(x, y, z))
		sizes.append(rng.randf_range(0.003, 0.009))
	props.add_child(Props.rock_multimesh(pts, sizes, 7))
	# lane: sticks and a stone to weave between
	_twig_reach(props, R[2], 2.0, -0.085, 2.05, 0.0)
	_stone(props, R[2], 4.5, 0.035, 0.032)
	_twig_reach(props, R[2], 6.0, 0.085, 6.1, 0.0)
	# a trash screen across the second lane, its middle bars bent out
	_screen(props, R[7], 1.4)
	# silt and bricks washed into the culvert
	_stone(props, R[8], 3.0, 0.05, 0.045)
	_stone(props, R[8], 5.5, -0.08, 0.045)
	# crayons the boat can rescue: Mira's own, from her pocket
	_crayon(props, Vector3(0.36, R[0].y0, -12.5), Color(0.12, 0.3, 0.75), "blue")
	_crayon(props, R[2].point(3.5, -0.045, 0), Color(0.75, 0.12, 0.1), "red")
	_crayon(props, Vector3(1.0, R[5].y0, -43.6), Color(0.9, 0.7, 0.1), "yellow")
	# lucky stars, folded from coloured paper; one or two on every stretch
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[0, 5.0, 0.0], [0, 16.0, -0.06], [0, 22.5, 0.06], [2, 5.5, 0.02], [5, 2.6, 0.03], [7, 1.6, 0.0],
		[8, 3.0, 0.0], [8, 6.6, -0.05], [9, 11.0, 0.35], [9, 21.0, 0.85], [9, 31.0, -0.3], [10, 7.5, 1.1]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "star%d" % (i + 1))
	# floating things
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 5)
	debris.add_leaves(90, 0, 0)
	debris.add_leaves(40, 2, 7)
	debris.add_leaves(30, 9, 9)
	var tw := Props.twig_mesh()
	debris.add_floater(tw, 0.04, 0.006, 0, 0, 0.002, Vector3(0.4, 0.4, 0.08))
	debris.add_floater(tw, 0.05, 0.007, 0, 0, 0.002, Vector3(0.5, 0.5, 0.1))
	debris.add_floater(tw, 0.035, 0.006, 2, 3, 0.002, Vector3(0.4, 0.4, 0.07))
	debris.add_floater(Props.bottle_mesh(), 0.1, 0.033, 9, 9, 0.02)


func _twig(parent: Node3D, a: Vector2, c: Vector2, r: float) -> void:
	var len := a.distance_to(c)
	var mid := (a + c) * 0.5
	var w := course.locate(Vector3(mid.x, 0, mid.y), -1)
	var mi := Props.mi(Props.twig_mesh(), Vector3(mid.x, w.water_y - 0.004, mid.y), Vector3(0, atan2(c.x - a.x, c.y - a.y), 0), Vector3(r * 45.0, r * 45.0, len))
	mi.position -= Basis(Vector3.UP, mi.rotation.y) * Vector3(0, 0, len * 0.5)
	parent.add_child(mi)
	colliders.capsule(a, c, r + 0.004, 0.7, "twig")


func _twig_reach(parent: Node3D, r: WaterCourse.Reach, s0: float, d0: float, s1: float, d1: float) -> void:
	var p0 := r.point(s0, d0)
	var p1 := r.point(s1, d1)
	_twig(parent, Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), 0.009)


func _stone(parent: Node3D, r: WaterCourse.Reach, s: float, d: float, size: float) -> void:
	var p := r.point(s, d, -0.03)
	var mm := Props.rock_multimesh([p], [size * 0.55], 11 + int(s * 10.0), Color(0.55, 0.53, 0.5))
	parent.add_child(mm)
	colliders.circle(Vector2(p.x, p.z), size, 1.0, "stone")


func _screen(parent: Node3D, r: WaterCourse.Reach, s: float) -> void:
	var k := MeshKit.new()
	var hw := r.hw(s) + 0.005
	var d := -hw + 0.008
	while d < hw:
		var bent := absf(d) < 0.045
		var p := r.point(s, d, -0.05)
		var top := r.point(s, d, LANE_LIP + 0.05)
		if bent:
			# bars bent forward and down: no longer in the way
			top = r.point(s + 0.09, d * 1.6, -0.01)
		else:
			colliders.circle(Vector2(p.x, p.z), 0.006, 0.9, "screen")
		k.cylinder(p, top, 0.004, 6)
		d += 0.016
	var a := r.point(s, -hw - 0.02, LANE_LIP + 0.05)
	var c := r.point(s, hw + 0.02, LANE_LIP + 0.05)
	k.cylinder(a, c, 0.008, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Mats.pbr("metal", 0.3, {"wetness": 0.9, "metal_scale": 0.9})
	parent.add_child(mi)


func _crayon(parent: Node3D, p: Vector3, col: Color, name_: String) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crayon.gdshader")
	m.set_shader_parameter("wax", col)
	m.set_shader_parameter("wrap_tex", load("res://assets/gen/crayon_wrap.png"))
	m.set_shader_parameter("glow", 0.35)
	var mi := Props.mi(Props.crayon_mesh(col), p + Vector3(0, -0.002, 0), Vector3(0, rng.randf() * TAU, PI * 0.5), Vector3.ONE, m)
	parent.add_child(mi)
	crayons.append({"node": mi, "pos": p, "got": false, "name": name_, "base_y": p.y, "kind": "crayon"})


# ---------------------------------------------------------------- systems

func _build_systems() -> void:
	boat = PaperBoat.new()
	Rewards.apply_paper(boat)
	boat.name = "Boat"
	add_child(boat)
	ctl = BoatController.new()
	ctl.name = "BoatController"
	add_child(ctl)
	ctl.setup(course, colliders, boat)
	Rewards.apply_boat(boat, ctl)
	weather = Weather.new()
	weather.name = "Weather"
	add_child(weather)
	ctl.weather = weather
	critters.boat = boat
	if wildlife:
		wildlife.ctl = ctl
		wildlife.boarded.connect(_on_boarded)
	traffic.ctl = ctl
	ctl.bumped.connect(_on_bumped)
	ctl.swamped.connect(_on_swamped)
	ctl.went_over.connect(_on_went_over)
	ctl.landed.connect(_on_landed)
	ctl.sank.connect(_on_sank)
	ctl.reach_changed.connect(_on_reach_changed)
	cam = ChaseCamera.new()
	cam.course = course
	add_child(cam)
	cam.current = true
	rain = RainFX.new()
	add_child(rain)
	audio = AudioDirector.new()
	add_child(audio)
	critters.audio = audio
	if wildlife:
		wildlife.audio = audio
	traffic.audio = audio
	for bed in ["amb_rain_open", "amb_rain_roof", "amb_gutter", "amb_channel", "amb_waterfall", "amb_pipe"]:
		audio.add_bed(bed)
	hud = GameHUD.new()
	add_child(hud)
	hud.controls.look.connect(func(dx: float, dy: float): cam.orbit(dx, dy))
	hud.play_pressed.connect(start_intro)
	hud.skip_pressed.connect(func(): intro.skip())
	hud.restart_pressed.connect(func(): _respawn(true))
	hud.quit_pressed.connect(enter_menu)
	hud.replay_pressed.connect(func(): start_play(0, true))
	hud.benchmark_pressed.connect(start_benchmark)
	hud.quality_changed.connect(apply_quality)
	hud.sound_toggled.connect(func(on: bool): audio.set_enabled(on); SaveGame.set_value("settings", "sound", on))
	hud.music_toggled.connect(func(on: bool):
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not on)
		SaveGame.set_value("settings", "music", on))
	hud.controls_changed.connect(func(m: String): SaveGame.set_value("settings", "controls", m))
	var mus: bool = SaveGame.get_value("settings", "music", true)
	hud.set_music(mus, false)
	if AudioServer.get_bus_index("Music") >= 0:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not mus)
	hud.set_controls(String(SaveGame.get_value("settings", "controls", "stick")), false)
	hud.continue_pressed.connect(continue_journey)
	hud.set_chapter(number, title_text)
	hud.chapter_pressed.connect(func(n: int): switch_chapter.emit(n, "menu"))
	hud.next_pressed.connect(_on_next)
	hud.run_pressed.connect(func(): switch_chapter.emit(0, "play"))
	hud.daily_pressed.connect(func():
		var c := Rewards.daily()
		if int(c.chapter) == number:
			start_daily()
		else:
			switch_chapter.emit(int(c.chapter), "daily"))
	hud.boat_changed.connect(func(): Rewards.apply_boat(boat, ctl))
	hud.paper_pressed.connect(func():
		Rewards.apply_paper(boat, Rewards.cycle_paper())
		hud.refresh_rewards())
	hud.camera_pressed.connect(func():
		hud.flash("Camera: " + cam.next_mode(), 1.5)
		SaveGame.set_value("settings", "camera", cam.mode))
	hud.option_changed.connect(_apply_option)
	var q: int = SaveGame.get_value("settings", "quality", Quality.default_level())
	hud.set_quality(q, false)
	apply_quality(q)
	hud.quality_changed.connect(func(l: int): SaveGame.set_value("settings", "quality", l))
	var snd: bool = SaveGame.get_value("settings", "sound", true)
	hud.set_sound(snd, false)
	audio.set_enabled(snd)
	# the player's choices, as they left them
	for key: String in ["difficulty", "weather", "time"]:
		var v: String = SaveGame.get_value("settings", key, hud.options[key])
		if autotest:
			v = {"difficulty": "normal", "weather": "rain", "time": "evening"}[key]
		hud.set_option(key, v)
		_apply_option(key, v, false)
	cam.set_mode(SaveGame.get_value("settings", "camera", "chase") if not autotest else "chase")
	ctl.place(start_pos(), start_heading(), 0.08)
	ctl.state = "frozen"


func apply_quality(level: int) -> void:
	Quality.apply(level, get_viewport(), env, cam, rain, sun)
	_quality = level
	_light_shadows()


var _quality := 1


## Today's daily challenge: this chapter with the challenge's settings.
func start_daily() -> void:
	var c := Rewards.daily()
	daily_run = true
	for k: String in ["weather", "difficulty", "time"]:
		if c.has(k):
			_apply_option(k, c[k], false)
	hud.flash("Daily challenge: " + String(c.text), 4.0)
	start_intro()


## Star string for a rating: ★★☆
static func stars_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(3 - n)


## Score the stretch that starts at checkpoint `i` (the boat just finished
## it). Keeps the best, banks a lucky star for each new star, and returns
## "★★☆" for the HUD.
func _rate_stretch(i: int) -> String:
	if i < 0 or i >= checkpoints.size() or stretch_stars.has(i):
		return ""
	var t := play_time - _stretch_t0
	var clean := sinks == _stretch_sinks0
	var par := float(pars[i]) if i < pars.size() else INF
	var n := 1 + (1 if clean else 0) + (1 if clean and t <= par else 0)
	stretch_stars[i] = n
	if autotest:
		print("  STRETCH %d %s: %.1f s, %d sinks, par %.0f -> %d stars" % [i, checkpoints[i].name, t, sinks - _stretch_sinks0, par, n])
	_stretch_t0 = play_time
	_stretch_sinks0 = sinks
	var key := "c%d_%d" % [number, i]
	var best := int(SaveGame.get_value("stretches", key, 0))
	if n > best and not benchmark and not autotest:
		SaveGame.set_value("stretches", key, n)
		Rewards.add_bank(n - best)
	return stretch_stars_text(n, t, par)


func stretch_stars_text(n: int, t: float, par: float) -> String:
	return "%s  %d:%02d  (par %d:%02d)" % [stars_text(n), int(t) / 60, int(t) % 60, int(par) / 60, int(par) % 60]


## One line for the end card: every stretch's stars, and the best kept.
func _stretch_summary() -> String:
	var parts: Array[String] = []
	var got := 0
	for i in checkpoints.size():
		var n := int(stretch_stars.get(i, 0))
		got += n
		parts.append(stars_text(n))
	var best := 0
	for i in checkpoints.size():
		best += int(SaveGame.get_value("stretches", "c%d_%d" % [number, i], 0))
	return "Stretches  %s    %d / %d   (best %d)" % ["  ".join(parts), got, checkpoints.size() * 3, maxi(best, got)]


## The result of a finished run, banked; returns lines for the end card.
func _bank_run() -> String:
	_rate_stretch(_cp)
	var head := _stretch_summary()
	if benchmark or autopilot and not OS.get_cmdline_user_args().has("--autotest"):
		return head
	return head + "\n" + Rewards.finish({"chapter": number, "stars": _star_count(), "sinks": sinks,
		"time": play_time, "paper": 1.0 - ctl.wet, "weather": weather.kind,
		"difficulty": ctl.difficulty, "night": night, "daily": daily_run})


## The end card's first button: on to the next chapter.
func _on_next() -> void:
	switch_chapter.emit(number + 1, "play")


func _apply_option(key: String, value: String, store := true) -> void:
	match key:
		"difficulty":
			ctl.set_difficulty(value)
		"weather":
			weather.set_kind(value)
		"time":
			set_night(value == "night")
	if store:
		SaveGame.set_value("settings", key, value)


# ------------------------------------------------------------ flow states

func enter_menu() -> void:
	state = "menu"
	if _caps_unsaved > 0:
		_caps_unsaved = 0
		SaveGame.flush()
	if daily_run:
		# put the player's own settings back after a daily challenge
		daily_run = false
		for k: String in ["difficulty", "weather", "time"]:
			_apply_option(k, String(hud.options[k]), false)
	hud.refresh_rewards()
	Engine.time_scale = 1.0
	get_tree().paused = false
	autopilot = false
	benchmark = false
	hud.set_play_ui(false)
	hud.menu_panel.visible = true
	hud.continue_btn.visible = SaveGame.has_progress()
	if hud.continue_btn.visible:
		var cpn: int = SaveGame.get_value("progress", "checkpoint", 0)
		var saved_ch: int = SaveGame.get_value("progress", "chapter", 1)
		var cp_name: String = SaveGame.get_value("progress", "cp_name", "")
		if saved_ch == number:
			cp_name = checkpoints[mini(cpn, checkpoints.size() - 1)].name
		hud.continue_btn.text = "Continue  —  %s" % cp_name
	hud.end_panel.visible = false
	hud.skip_btn.visible = false
	hud.title("PAPER SEA", "", 1e9)
	hud.fade_to(0.0, 1.2)
	intro.clear()
	set_indoor(false)
	env.fog_density = _base_fog
	boat.visible = true
	_menu_place()
	ctl.state = "frozen"
	_menu_t = 0.0
	_menu_audio()


func _menu_place() -> void:
	ctl.place(START + Vector3(0, 0, -3.0), PI, 0.08)


func _menu_audio() -> void:
	audio.play_music("music_mira", 0.55)
	_set_beds({"amb_rain_open": 1.0, "amb_gutter": 0.6})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.05
	var at := Vector3(0.1, 0.25, -6.0 - sin(a) * 2.0)
	cam.shot(Vector3(0.05 + sin(a * 1.3) * 0.15, 0.12 + sin(a) * 0.04, -1.5 - sin(a) * 2.0), at, 0.0, 50.0)


## Back to the last checkpoint the player reached, with what they'd found.
func continue_journey() -> void:
	var saved_ch: int = SaveGame.get_value("progress", "chapter", 1)
	if saved_ch != number:
		switch_chapter.emit(saved_ch, "continue")
		return
	hud.menu_panel.visible = false
	hud.title("", "", 0.0)
	var cp: int = mini(SaveGame.get_value("progress", "checkpoint", 0), checkpoints.size() - 1)
	start_play(cp, true)
	var got: Array = SaveGame.get_value("progress", "crayons", [])
	for c: Dictionary in crayons:
		if got.has(c.name):
			c.got = true
			c.node.visible = false
	_update_crayon_label()
	play_time = SaveGame.get_value("progress", "time", 0.0)
	_stretch_t0 = play_time
	_stretch_sinks0 = sinks
	_history = SaveGame.get_value("progress", "history", [])
	_cp_wet = SaveGame.get_value("progress", "wet", 0.1)
	ctl.wet = _cp_wet
	for i in cp + 1:
		# the story so far is already told
		for id: String in cp_beats.get(i, []):
			_beats_done[id] = true
	hud.flash("Continuing — %s" % checkpoints[cp].name, 2.5)


## Story beats already behind the player at each checkpoint.
var cp_beats := {1: ["outlet", "paper", "grate", "slot"], 2: ["lane", "shed", "dry_tip"], 3: ["shed2"], 4: ["pipe", "falls"], 5: ["bridge", "mouth"]}


func start_intro() -> void:
	SaveGame.clear_progress()
	_history.clear()
	hud.menu_panel.visible = false
	hud.title("", "", 0.0)
	state = "intro"
	intro.play()


## Called by the intro when it hands over (or is skipped).
func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	state = "play"
	_frees = 0
	_stuck_t = 0.0
	critters.reset()
	wildlife.reset()
	if reset_run:
		play_time = 0.0
		sinks = 0
		stretch_stars.clear()
		_stretch_t0 = 0.0
		_stretch_sinks0 = 0
		env.fog_density = _base_fog
		Engine.time_scale = 1.0
		_beats_done.clear()
		for c: Dictionary in crayons:
			c.got = false
			c.node.visible = true
		_reset_caps()
		if life:
			life.reset()
		hud.end_panel.visible = false
		weather.reset()
	_cp = cp
	_update_cp_flags()
	if keep_pos:
		ctl.state = "float"
		cam.release(1.8)
	else:
		var p := _cp_pos(cp)
		ctl.place(p[0], p[1], 0.08 if cp == 0 else _cp_wet, 0.0)
		cam.release(0.0)
		cam.snap_behind(ctl.pos, ctl.heading)
	ctl.invulnerable = benchmark and not autotest
	cam.yaw_off = 0.0
	hud.set_play_ui(not benchmark)
	hud.skip_btn.visible = false
	hud.fade_to(0.0, 0.8)
	_update_crayon_label()
	audio.stop_music()
	if cp == 0 and not benchmark:
		hud.flash("Steer: left side of the screen  ·  Look: drag on the right  ·  ◎ changes the camera", 5.0)


func start_benchmark() -> void:
	benchmark = true
	autopilot = true
	_bench_frames.clear()
	hud.set_perf(true)
	start_play(0, true)


var _cp_flags: Array = []      # [[checkpoint index, pennant material]]


## A pair of little marker floats at every checkpoint, one each side of the
## water, with a pennant that turns from white to gold once it's saved.
func _build_cp_markers() -> void:
	var root := Node3D.new()
	root.name = "CheckpointFloats"
	add_child(root)
	_cp_flags.clear()
	var post_m := StandardMaterial3D.new()
	post_m.vertex_color_use_as_albedo = true
	post_m.roughness = 0.5
	for i in range(1, checkpoints.size()):
		var c: Dictionary = checkpoints[i]
		var r: WaterCourse.Reach = course.reaches[c.idx]
		var s: float = c.s
		var k := MeshKit.new()
		var pen := MeshKit.new()
		for side: float in [-1.0, 1.0]:
			var p := r.point(s, side * maxf(r.hw(s) - 0.06, 0.08), 0.0)
			k.cylinder(p + Vector3(0, -0.04, 0), p + Vector3(0, 0.035, 0), 0.04, 10, Color(0.95, 0.45, 0.1))
			k.cylinder(p + Vector3(0, 0.035, 0), p + Vector3(0, 0.26, 0), 0.005, 4, Color(0.9, 0.9, 0.88))
			var out := Vector3(r.dir.x, 0, r.dir.y) * -0.1
			pen.face([p + Vector3(0, 0.26, 0), p + Vector3(0, 0.17, 0) + out * 0.2, p + Vector3(0, 0.215, 0) + out], Vector3(r.right.x, 0, r.right.y))
		var mi := MeshInstance3D.new()
		mi.mesh = k.build()
		mi.material_override = post_m
		root.add_child(mi)
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.95, 0.95, 0.92)
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		pm.emission_enabled = true
		pm.emission = Color(0, 0, 0)
		var pmi := MeshInstance3D.new()
		pmi.mesh = pen.build()
		pmi.material_override = pm
		root.add_child(pmi)
		_cp_flags.append([i, pm])
	_update_cp_flags()


func _update_cp_flags() -> void:
	for f: Array in _cp_flags:
		var pm: StandardMaterial3D = f[1]
		var got: bool = int(f[0]) <= _cp
		pm.albedo_color = Color(1.0, 0.78, 0.15) if got else Color(0.95, 0.95, 0.92)
		pm.emission = Color(0.5, 0.35, 0.05) if got else Color(0, 0, 0)


func _cp_pos(i: int) -> Array:
	var c: Dictionary = checkpoints[i]
	var r: WaterCourse.Reach = course.reaches[c.idx]
	var p := r.point(c.s, 0.0)
	return [p, atan2(r.dir.x, r.dir.y)]


func _respawn(from_menu := false) -> void:
	if _respawning or state != "play":
		return
	_respawning = true
	if not from_menu:
		sinks += 1
		await get_tree().create_timer(1.6).timeout
	hud.fade_to(1.0, 0.6)
	await get_tree().create_timer(0.7).timeout
	if state != "play":
		_respawning = false
		return
	start_play(_cp)
	hud.say(["A fresh page… no — the same brave boat, dried off.", "Try again, little boat.", "Back to the last shelter."][rng.randi_range(0, 2)], 3.0)
	_respawning = false


# ----------------------------------------------------------------- events

func _on_boarded(kind: String) -> void:
	var lines := {
		"rat": "A rat! It leapt right at the boat — keep to the middle of the channel.",
		"spider": "A spider dropped aboard. It's only hitching a ride.",
		"frog": "Plop! A frog — the ripple rocks the boat.",
	}
	if hud and lines.has(kind):
		hud.say(String(lines[kind]), 3.5)


func _named(boat: Node3D, id: String, length: float, hull: Color) -> Node3D:
	BoatKit.name_boat(boat, id.replace("_", " "), length, hull)
	return boat


## Painted names look darker and glossier while the rain is on them.
func _wet_names() -> void:
	var rain_k: float = weather.rain if weather else 0.0
	for n in get_tree().get_nodes_in_group("boat_names"):
		var dc := n as Decal
		var base: Color = dc.get_meta("base", Color.WHITE)
		dc.modulate = Color(base.r * (1.0 - 0.22 * rain_k), base.g * (1.0 - 0.22 * rain_k), base.b * (1.0 - 0.2 * rain_k), base.a)


func _on_swamped(amount: float) -> void:
	audio.sfx_at("sfx_splash_small", ctl.pos, linear_to_db(0.5 + amount * 4.0))
	if state == "play" and not benchmark:
		hud.flash("Water over the side!" if ctl.wet < 0.75 else "Water over the side — she's sinking!", 1.6)


func _on_bumped(strength: float, tag: String) -> void:
	var name_ := "sfx_bump"
	if tag == "fall":
		name_ = "sfx_splash_small"
	audio.sfx_at(name_, ctl.pos, linear_to_db(0.4 + strength * 0.6))
	cam.shake = maxf(cam.shake, strength * 0.6)
	if strength > 0.6:
		audio.sfx_at("sfx_tear", ctl.pos, -10.0)
	if OS.has_feature("mobile") and strength > 0.3:
		Input.vibrate_handheld(int(20 + strength * 40))


## Over the culvert lip: a slow-motion look at the fall, then on into town.
func _on_went_over(height: float) -> void:
	if height > 1.0 and state == "play" and not benchmark:
		Engine.time_scale = 0.45
		var lip := course.reaches[8].point(course.reaches[8].length, 0, 0)
		cam.shot(Vector3(2.2, -1.6, -58.6), lip + Vector3(0, -0.6, -0.2), 0.0, 48.0)
		audio.set_bed("amb_waterfall", 1.2)


func _on_landed(height: float) -> void:
	audio.sfx_at("sfx_splash_big" if height > 0.5 else "sfx_splash_small", ctl.pos, 0.0)
	if height > 1.0 and state == "play" and not benchmark:
		Engine.time_scale = 1.0
		cam.release(1.4)
		cam.snap_behind(ctl.pos, ctl.heading)
		await get_tree().create_timer(1.6).timeout
		if state != "play":
			return
		# a look up from the first bridge: the houses stand right on the quay
		# tops, too high to see from down on the water
		cam.shot(Vector3(BRIDGES_X[0] - 1.6, 0.1, -57.1), Vector3(ctl.pos.x + 0.5, ctl.pos.y + 0.6, -57.4), 1.2, 58.0)
		hud.title("The Town Canal", "", 2.6)
		hud.say("Out into the town. The harbour is past the bridges — keep off the quay walls.", 5.0)
		await get_tree().create_timer(3.2).timeout
		if state == "play":
			cam.release(1.6)


func _on_sank(reason: String) -> void:
	if state != "play":
		return
	match reason:
		"drain":
			hud.say("The drain took it. Keep to the kerb, away from the grate.", 3.5)
		"capsized":
			hud.say("A gust rolled it over. Keep the stern to the wind and off the walls.", 4.0)
		"wrecked":
			hud.say("Too many knocks — the folds split. Steer clear of the walls when the wind pushes.", 4.0)
		_:
			hud.say("Soaked through. Shelter dries paper — and so does going gently.", 3.5)
	audio.sfx_at("sfx_tear", ctl.pos, -4.0)
	_respawn()


func _on_reach_changed(idx: int) -> void:
	for i in checkpoints.size():
		var c: Dictionary = checkpoints[i]
		if c.idx == idx and i > _cp:
			var rated := _rate_stretch(_cp)
			_cp = i
			_cp_wet = minf(ctl.wet, 0.35)
			if not _history.has(c.name):
				_history.append(c.name)
			_update_cp_flags()
			if i > 0 and not benchmark:
				audio.sfx("sfx_pickup", -4.0, 0.0)
				hud.flash("Checkpoint — %s  ·  saved      %s" % [c.name, rated], 3.0)
				_save_progress()


var _view_h := PI
var _view_pos := Vector3.ZERO


## Which way the camera looks: down the water, not along the bow, so that
## "left" on the stick stays left while the boat turns. On board it's the bow.
func view_heading(dt: float) -> float:
	if cam.mode == "bow":
		return ctl.heading
	var w := ctl.where
	var target := ctl.heading
	if w and w.reach:
		target = atan2(w.reach.dir.x, w.reach.dir.y)
		# in a bend look a little ahead round it
		var nxt := mini(w.idx + 1, course.reaches.size() - 1)
		var r2: WaterCourse.Reach = course.reaches[nxt]
		var k := clampf((w.s - (w.reach.length - 0.6)) / 0.6, 0.0, 1.0)
		target = lerp_angle(target, atan2(r2.dir.x, r2.dir.y), k * 0.5)
	if _view_pos.distance_to(ctl.pos) > 0.5:
		_view_h = target
	else:
		_view_h = lerp_angle(_view_h, target, 1.0 - exp(-dt * 1.6))
	_view_pos = ctl.pos
	return _view_h


func _save_progress() -> void:
	var got := []
	for c: Dictionary in crayons:
		if c.got:
			got.append(c.name)
	SaveGame.save_progress(_cp, got, _cp_wet, play_time, _history)
	SaveGame.set_value("progress", "chapter", number, false)
	SaveGame.set_value("progress", "cp_name", String(checkpoints[_cp].name))


## Progress along the middle of the water, 0..1 of the whole journey.
func journey() -> float:
	if ctl.where == null:
		return 0.0
	return clampf(ctl.where.progress / course.total_length, 0.0, 1.0)


func _cp_journey() -> float:
	var c: Dictionary = checkpoints[_cp]
	var r: WaterCourse.Reach = course.reaches[c.idx]
	return clampf((r.start_s + c.s) / course.total_length, 0.0, 1.0)


# ------------------------------------------------------------------ frame

# ------------------------------------------------------------------ tide

## Water that meets the sea rises and falls with the tide, a hand's breadth
## over a few minutes: the open water, the boats on their moorings and the
## stars and caps afloat on it all ride up and down together, and the weed
## line on the quays shows where it has been.
var sea_tide_now := 0.0
var _sea_tide_spec: Array = []
var _sea_tide_ready := false
var _sea_tide_reaches: Array = []
var _sea_tide_meshes: Array = []
var _sea_tide_floats: Array = []
var _sea_tide_boats: Array = []
var _sea_tide_t := 0.0


## [sea level, amplitude in metres, period in seconds], or [] for no tide.
func _sea_tide() -> Array:
	return [-1.9, 0.1, 300.0] if number == 1 else []


func _sea_tide_setup() -> void:
	_sea_tide_ready = true
	_sea_tide_spec = _sea_tide()
	if _sea_tide_spec.is_empty():
		return
	var lvl: float = _sea_tide_spec[0]
	for r: WaterCourse.Reach in course.reaches:
		if absf(r.y0 - lvl) < 0.01 and absf(r.y1 - lvl) < 0.01:
			_sea_tide_reaches.append(r)
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override == null or not Mats.waters.has(mi.material_override):
			continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.size.y < 0.08 and absf(bb.get_center().y - lvl) < 0.06:
			_sea_tide_meshes.append(mi)
	for c: Dictionary in crayons:
		if absf((c.pos as Vector3).y - lvl) < 0.15:
			_sea_tide_floats.append(c)
	for c: Dictionary in caps:
		if absf((c.pos as Vector3).y - lvl) < 0.15:
			_sea_tide_floats.append(c)
	if traffic:
		for c: Dictionary in traffic._boats:
			var y: float = (c.pos as Vector3).y
			if absf(y - lvl) < 0.5:
				_sea_tide_boats.append(c)
	if wildlife:
		for c: Dictionary in wildlife._list:
			if c.kind == "duck" and not (c.loop as Array).is_empty() and absf(((c.loop as Array)[0] as Vector3).y - lvl) < 0.15:
				c.tidal = true
	# start somewhere on the cycle, the same each time for a chapter
	_sea_tide_t = float(_sea_tide_spec[2]) * fmod(number * 0.37, 1.0)


func _step_sea_tide(dt: float) -> void:
	if not _sea_tide_ready:
		_sea_tide_setup()
	if _sea_tide_spec.is_empty():
		return
	_sea_tide_t += dt
	var h: float = float(_sea_tide_spec[1]) * sin(TAU * _sea_tide_t / float(_sea_tide_spec[2]))
	var dy := h - sea_tide_now
	if absf(dy) < 0.001:
		return
	sea_tide_now = h
	if wildlife:
		wildlife.water_lift = h
	for r: WaterCourse.Reach in _sea_tide_reaches:
		r.y0 += dy
		r.y1 += dy
	for mi: MeshInstance3D in _sea_tide_meshes:
		mi.position.y += dy
	for c: Dictionary in _sea_tide_floats:
		c.pos = (c.pos as Vector3) + Vector3(0, dy, 0)
		if c.has("base_y"):
			c.base_y = float(c.base_y) + dy
	for c: Dictionary in _sea_tide_boats:
		c.pos = (c.pos as Vector3) + Vector3(0, dy, 0)
		if c.has("pts"):
			var pts: Array = c.pts
			for i in pts.size():
				pts[i] = (pts[i] as Vector3) + Vector3(0, dy, 0)


func _physics_process(dt: float) -> void:
	if state != "menu":
		_step_sea_tide(dt)
	if state in ["play", "outro", "menu", "release"]:
		if state == "play":
			if autopilot:
				ctl.input_dir = _autopilot_dir()
			else:
				ctl.input_dir = hud.controls.move_dir(cam)
		else:
			ctl.input_dir = Vector3.ZERO
		if state != "menu":
			_boat_perks(dt)
			ctl.step(dt)
		debris.step(dt, _t)
	weather.step(dt)
	Swell.step(dt)
	_step_caps()


func _process(dt: float) -> void:
	_t += dt
	match state:
		"menu":
			_menu_t += dt
			_menu_camera(dt)
			cam.follow(dt, ctl.pos, ctl.heading, 0)
		"intro":
			pass
		"play", "outro", "release":
			if state == "play":
				play_time += dt
				_check_world_events(dt)
			cam.follow(dt, ctl.pos, view_heading(dt), ctl.hint)
			hud.set_paper(ctl.wet)
			hud.set_hull(ctl.damage)
			hud.set_progress(journey(), _cp_journey())
			var cb := cam.global_basis
			var wv := Vector3(ctl.wind_here.x, 0, ctl.wind_here.y)
			hud.set_wind(Vector2(wv.dot(cb.x), -wv.dot(Vector3(-cb.z.x, 0, -cb.z.z).normalized())))
			if benchmark:
				_bench_frames.append(dt)
	if cam.current:
		var look := -cam.global_transform.basis.z
		var w := course.locate(cam.global_position, ctl.hint)
		rain.track(cam.global_position, look, w.water_y)
		rain.density = weather.rain
		if state == "intro":
			rain.set_covered(intro.indoors)
		else:
			rain.set_covered(w.reach.covered and absf(w.d) < 1.2)
	Mats.set_water_param("boat_pos", boat.global_position if boat.visible else Vector3(0, -100, 0))
	Mats.set_water_param("boat_speed", ctl.speed_through_water() + ctl.vel.length() * 0.3)
	if Engine.get_process_frames() % 30 == 0:
		_wet_names()
	Mats.set_water_param("boat_dir", Vector2(sin(ctl.heading), cos(ctl.heading)))
	Mats.set_water_param("boat_size", boat.waterline)
	# shadows on the water: full in clear sun, gentle under moonlight or cloud
	Mats.set_water_param("shade", 0.36 * clampf(sun.light_energy / 1.3, 0.0, 1.0) if sun.visible else 0.0)
	Mats.set_water_param("jet_pos", Vector3(StreetKit.CURB_X - 0.11, -0.03, -4.0))
	Mats.set_water_param("stir", PackedVector4Array(wildlife.stirrers()))
	if _beam:
		_beam.rotation.y += dt * 0.9
	for c: Dictionary in crayons:
		if not c.got:
			var n: Node3D = c.node
			n.position.y = c.base_y - 0.002 + sin(_t * 2.0 + c.pos.z) * 0.0012
			n.rotation.y += dt * 0.15
	_thunder(dt)
	if state != "intro":
		_audio_zones()


func _check_world_events(dt: float) -> void:
	var w := ctl.where
	if w == null:
		return
	# the gully grate swallows a boat that floats over it
	if w.idx == 0 and GRATE.grow(-0.01).has_point(Vector2(ctl.pos.x + 0.01, ctl.pos.z)) and not ctl.invulnerable and ctl.state == "float":
		ctl.swallow("drain")
	# standing under the outlet jet soaks the paper
	if Vector2(ctl.pos.x, ctl.pos.z).distance_to(Vector2(0.3, -4.0)) < 0.06:
		ctl.wet = minf(ctl.wet + 0.18 * dt, 1.0) if not ctl.invulnerable else ctl.wet
	# crayons
	for c: Dictionary in crayons:
		var grab := 0.065 if c.kind == "crayon" else 0.075 + (0.07 if w.idx >= 9 else 0.0)
		if not c.got and Vector2(ctl.pos.x, ctl.pos.z).distance_to(Vector2(c.pos.x, c.pos.z)) < grab:
			c.got = true
			c.node.visible = false
			audio.sfx("sfx_pickup", -4.0 if c.kind == "crayon" else -7.0, 0.02)
			_update_crayon_label()
			if not benchmark:
				if c.kind == "crayon":
					hud.flash("Mira's %s crayon — %d of 3" % [c.name, _crayon_count()], 2.5)
				else:
					hud.flash("A lucky star — %d of %d" % [_star_count(), _star_total()], 2.0)
	# story beats by distance down the course
	var prog := w.progress
	_beat("outlet", prog > 4.5, "")
	_beat("paper", w.idx == 0 and ctl.pos.z < -12.8, "The evening paper. Mum read it twice and then hid it from me.")
	_beat("grate", w.idx == 0 and ctl.pos.z < -17.0, "Papa says drains are hungry in a storm. Stay by the kerb.")
	_beat("slot", w.idx == 0 and ctl.pos.z < -25.0, "Under the pavement… the lane is on the other side.")
	_beat("lane", w.idx == 2 and w.s > 1.0, "Harbour Steps. Papa's shed is at the bottom.")
	if w.idx == 5 and w.s > 1.0 and not _beats_done.has("shed"):
		_glance("KestrelBuoy", Vector3(-0.05, 0.16, 0.45), 4.0)
	_beat("shed", w.idx == 5 and w.s > 1.0, "His shed. That's the Kestrel's lifebuoy — Papa's boat — in his careful letters.")
	_beat("shed2", w.idx == 5 and w.s > 3.6, "Rest here and dry off. The big pipe is next.")
	_beat("pipe", w.idx == 8 and w.s > 0.8, "")
	_beat("bridge", w.idx == 9 and w.s > 13.0, "Gulls on the bridge. Papa says they'll take anything that floats.")
	_beat("mouth", w.idx == 9 and w.s > 28.0, "The harbour mouth — I can smell the sea.")
	# the bridge arches keep the rain off: a moment to dry out
	var under := false
	if w.idx == 9:
		for bx: float in BRIDGES_X:
			if absf(ctl.pos.x - bx) < 1.25:
				under = true
	ctl.sheltered = under
	_beat("harbour", w.idx == 10 and w.s > 1.0, "The open harbour. Keep clear of the big boats and their wash.")
	_beat("launch", w.idx == 10 and w.s > 10.5, "A launch crossing — let it pass, then ride its wake.")
	if w.idx == 10 and w.s > w.reach.length - 1.3 and state == "play":
		_begin_outro()
	if w.idx == 5 and not _beats_done.has("dry_tip") and not benchmark:
		_beats_done["dry_tip"] = true
		hud.flash("Shelter — the paper dries out under cover", 3.0)


## A short look at something the player shouldn't miss, then back to steering.
func _glance(node_name: String, offset: Vector3, secs: float) -> void:
	if benchmark:
		return
	var n := find_child(node_name, true, false) as Node3D
	if n == null:
		return
	cam.shot(ctl.pos + offset, n.global_position, 1.2, 46.0)
	await get_tree().create_timer(secs).timeout
	if state == "play":
		cam.release(1.2)


func set_indoor(on: bool) -> void:
	sun.visible = not on
	if on:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.55, 0.6, 0.7)
		env.ambient_light_energy = 0.28
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.fog_density = 0.03
		env.tonemap_exposure = 1.0
	else:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = AMBIENT
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.fog_density = _base_fog
		env.tonemap_exposure = 1.05


func _beat(id: String, cond: bool, line: String) -> void:
	if cond and not _beats_done.has(id):
		_beats_done[id] = true
		if line != "" and not benchmark:
			hud.say(line, 4.5)


func _crayon_count() -> int:
	var n := 0
	for c: Dictionary in crayons:
		if c.got and c.kind == "crayon":
			n += 1
	return n


func _star_count() -> int:
	var n := 0
	for c: Dictionary in crayons:
		if c.got and c.kind == "star":
			n += 1
	return n


func _star_total() -> int:
	var n := 0
	for c: Dictionary in crayons:
		if c.kind == "star":
			n += 1
	return n


func _update_crayon_label() -> void:
	hud.crayon_label.text = "Crayons  %d / 3     Stars  %d / %d" % [_crayon_count(), _star_count(), _star_total()]


func _autopilot_dir() -> Vector3:
	var w := ctl.where
	if w == null:
		return Vector3.ZERO
	var target := 0.0
	for seg: Array in _route:
		if seg[0] == w.idx and w.s >= seg[1] and w.s <= seg[2]:
			target = seg[3]
	var r := w.reach
	var lat := clampf((target - w.d) * 14.0, -1.0, 1.0)
	# a long way off its line: ease off and let the hull come round
	var ahead := 0.85 - 0.8 * maxf(absf(lat) - 0.5, 0.0)
	var v := Vector3(r.right.x, 0, r.right.y) * lat + Vector3(r.dir.x, 0, r.dir.y) * ahead
	return v.limit_length(1.0)


func _set_beds(vols: Dictionary) -> void:
	for name_: String in audio.beds:
		audio.set_bed(name_, vols.get(name_, 0.0))


func _audio_zones() -> void:
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "street"
	if state == "menu":
		return
	var v := {}
	match n:
		"street":
			v = {"amb_rain_open": 1.0, "amb_gutter": 0.85}
		"slot":
			v = {"amb_rain_open": 0.35, "amb_pipe": 0.6, "amb_channel": 0.5}
		"lane", "bend", "flare", "narrow", "lane2":
			v = {"amb_rain_open": 0.85, "amb_channel": 0.9, "amb_waterfall": 0.15 if n == "lane2" else 0.0}
		"shed":
			v = {"amb_rain_roof": 1.0, "amb_rain_open": 0.25, "amb_channel": 0.5}
		"pipe":
			v = {"amb_pipe": 1.0, "amb_waterfall": 0.35 + 0.5 * ctl.where.t if ctl.where else 0.4}
		"canal":
			v = {"amb_rain_open": 1.0, "amb_waterfall": 0.9}
		"harbour":
			v = {"amb_rain_open": 0.9, "amb_channel": 0.3}
	_set_beds(v)
	# music follows the journey; the storm takes over when it's raging
	if state == "play" and not benchmark:
		var track := ""
		match n:
			"street", "slot":
				track = "street"
			"lane", "bend", "flare", "shed", "narrow", "lane2":
				track = "lane"
			"pipe":
				track = "tunnel"
			"canal":
				track = "town"
			"harbour":
				track = "harbour"
		if weather.storminess > 0.75 and n != "pipe" and n != "shed":
			track = "storm"
		audio.zone_music(track, 0.3 if track != "tunnel" else 0.38)
	audio.echo(n == "pipe" or n == "slot")
	# underground the haze only shows where the lamps light it: keep it dark
	var inside := n == "pipe" or n == "slot"
	var fc := Color(0.07, 0.055, 0.04) if inside else (Color(0.05, 0.06, 0.08) if night else FOG_COLOR)
	env.fog_light_color = env.fog_light_color.lerp(fc, 0.06)
	# one tired lamp in the culvert flickers
	if pipe_lamps.size() > 2:
		var fl := sin(_t * 23.0) * sin(_t * 3.1) + sin(_t * 41.0) * 0.3
		pipe_lamps[2].light_energy = 4.2 if fl < 0.75 else 0.5


func _thunder(dt: float) -> void:
	_thunder_t -= dt
	if _thunder_t <= 0.0 and (state == "play" or state == "menu" or state == "outro"):
		# the storm brings it closer and more often; no rain, no thunder
		var rate := maxf(weather.thunder_rate, 0.0)
		_thunder_t = rng.randf_range(0.6, 1.4) * 60.0 / maxf(rate, 0.05)
		if rate < 0.1:
			return
		_flash = 1.0
		var delay := rng.randf_range(0.8, 2.6)
		get_tree().create_timer(delay).timeout.connect(func(): audio.sfx("sfx_thunder_%d" % rng.randi_range(1, 2), -2.0 - delay * 2.0, 0.05))
	if _flash > 0.0:
		_flash = maxf(_flash - dt * 3.5, 0.0)
		var f := _flash * (0.6 + 0.4 * sin(_t * 70.0))
		sun.light_energy = _sun_energy() + f * (2.5 if not night else 1.2) * (1.0 - _underground())
		env.background_energy_multiplier = _sky_energy() + f * 1.5
		if shed_lamp:
			shed_lamp.light_energy = 1.4 * (1.0 - _flash * 0.6)
	elif state != "intro":
		var ka := 1.0 - exp(-dt * 3.0)
		sun.light_energy = lerpf(sun.light_energy, _sun_energy(), ka)
		var amb := (0.14 if night else AMBIENT) * (1.0 - 0.6 * _underground())
		env.ambient_light_energy = lerpf(env.ambient_light_energy, amb, ka)
		env.background_energy_multiplier = lerpf(env.background_energy_multiplier, _sky_energy(), ka)
		if state == "play":
			env.fog_density = lerpf(env.fog_density, _base_fog * weather.fog_scale * (1.25 if night else 1.0), 1.0 - exp(-dt * 1.2))


## The sun breaks through more as the rain stops, less in a storm.
func _sun_energy() -> float:
	var k := 1.0 - 0.92 * _underground()
	if night:
		return 0.22 * k
	return _base_sun * lerpf(1.15, 0.75, weather.storminess) * (1.0 + (0.25 if weather.rain < 0.2 else 0.0)) * k


## 0 in the open, 1 deep in the culvert: the vault's own shadow can't be
## trusted at phone shadow distances, so down there the sun is simply faded
## and the lamps do all the work, from above, as in the real thing.
func _underground() -> float:
	if ctl == null or ctl.where == null or state != "play" or ctl.where.idx != 8:
		return 0.0
	var l: float = ctl.where.reach.length
	var s: float = ctl.where.s
	return clampf(minf(s, l - s) / 0.9, 0.0, 1.0)


func _sky_energy() -> float:
	var k := 1.0 - 0.7 * _underground()
	if night:
		return 0.2 * k
	return lerpf(1.05, 0.8, weather.storminess) * k


## Night: a moon behind the cloud, street lamps and lit windows do the work.
func set_night(on: bool) -> void:
	night = on
	if on:
		sun.rotation_degrees = Vector3(-48, -100, 0)
		sun.light_color = Color(0.62, 0.72, 1.0)
		env.ambient_light_energy = 0.14
		env.tonemap_exposure = 1.55
		env.glow_intensity = 0.55
		env.glow_bloom = 0.08
	else:
		sun.rotation_degrees = Vector3(-27, -142, 0)
		sun.light_color = Color(1.0, 0.9, 0.78)
		env.ambient_light_energy = AMBIENT
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.3
		env.glow_bloom = 0.04
	sun.light_energy = _sun_energy()
	env.background_energy_multiplier = _sky_energy()
	for l: Light3D in lamp_lights:
		if is_instance_valid(l):
			l.light_energy = l.get_meta("day_energy", l.light_energy) * (l.get_meta("night_k", 2.2) if on else 1.0)
	Buildings.set_night(on)
	if traffic:
		traffic.set_night(on)
	_light_shadows()


## Lamps cast shadows only when they matter (night) and the phone can afford it.
func _light_shadows() -> void:
	for l: Light3D in lamp_lights:
		if is_instance_valid(l):
			l.shadow_enabled = night and _quality >= 1 and l.get_meta("shadow_ok", false)
	for l: Light3D in pipe_lamps:
		if is_instance_valid(l):
			l.shadow_enabled = _quality >= 1 and l.get_meta("shadow_ok", false)


# ------------------------------------------------------------------ ending

func _begin_outro() -> void:
	_rate_stretch(_cp)
	state = "outro"
	ctl.invulnerable = true
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	var hr: WaterCourse.Reach = course.reaches[10]
	var buoy := hr.point(hr.length - 0.35, 0.0, 0.0)
	audio.play_music("music_mira", 0.7)
	var tw := create_tween()
	tw.tween_property(env, "fog_density", 0.012, 6.0)
	# the boat comes to rest by Papa's empty mooring
	cam.shot(buoy + Vector3(-1.6, 0.35, 1.4), buoy + Vector3(0, 0.1, 0), 2.0, 45.0)
	await get_tree().create_timer(2.2).timeout
	hud.say("Papa's mooring. The Kestrel's buoy — and no Kestrel.", 4.0)
	await get_tree().create_timer(4.2).timeout
	# a lantern on the pier end
	var lant := nell.find_child("Lantern", true, false) as Node3D
	(lant.get_node("LanternLight") as OmniLight3D).light_energy = 3.0
	var fw3 := Vector3(hr.dir.x, 0, hr.dir.y)
	var rt3 := Vector3(hr.right.x, 0, hr.right.y)
	cam.shot(buoy - fw3 * 2.5 + rt3 * 1.2 + Vector3(0, 0.25, 0), nell.position + Vector3(0, 1.0, 0), 2.5, 40.0)
	hud.say("A lantern on the pier. Old Nell, the lighthouse keeper, has seen the little yellow boat.", 4.5)
	await get_tree().create_timer(4.8).timeout
	# she fishes it out with her boathook and reads what is written inside
	ctl.state = "frozen"
	var lift := create_tween()
	lift.tween_property(boat, "global_position", nell.position + Vector3(0, 1.15, 0) + (buoy - nell.position).normalized() * 0.35, 2.2).set_trans(Tween.TRANS_SINE)
	cam.shot(buoy - fw3 * 4.5 + rt3 * 2.5 + Vector3(0, 0.6, 0), nell.position + Vector3(0, 1.1, 0), 2.0, 34.0)
	await get_tree().create_timer(2.4).timeout
	hud.say("Inside, in crayon: \"PAPA — COME HOME. THE LIGHT IS FOR YOU.\"", 5.0)
	await get_tree().create_timer(5.2).timeout
	hud.say("Nell looks out at the dark tower on the breakwater, and buttons her coat.", 4.0)
	await get_tree().create_timer(3.0).timeout
	# the lighthouse, lit at last
	cam.shot(Vector3(CANAL_END_X + 22.0, 2.4, -55.5), LIGHTHOUSE + Vector3(0, 8.0, 0), 4.0, 40.0)
	await get_tree().create_timer(4.5).timeout
	_light_lighthouse()
	audio.sfx("sfx_pickup", -2.0, 0.0)
	hud.say("For the first time in weeks, the lighthouse is lit.", 4.5)
	await get_tree().create_timer(5.0).timeout
	hud.say("Somewhere out past the breakwater, a boat called the Kestrel turns for home.", 5.0)
	await get_tree().create_timer(5.5).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best: float = SaveGame.get_value("record", "best_time", 0.0)
	var new_best := best <= 0.0 or play_time < best
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_time", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 1), false)
	SaveGame.set_value("record", "stars_best", maxi(int(SaveGame.get_value("record", "stars_best", 0)), _star_count()))
	var best_txt := "New best time!" if new_best else "Best  %d:%02d" % [int(best) / 60, int(best) % 60]
	hud.show_end("Complete!\n\nTime  %d:%02d   (%s)     Paper  %d%%\nCrayons  %d / 3     Lucky stars  %d / %d\n\n%s\n\nThat evening the Kestrel doesn't come back from the fishing grounds. The storm is coming in, and Papa's radio is silent.\nIn the morning Mira carries the paper boat down to the harbour wall…\n\nNext: Chapter 2 — The Kestrel" % [mins, secs, best_txt, int((1.0 - ctl.wet) * 100.0), _crayon_count(), _star_count(), _star_total(), _bank_run()])
	if benchmark:
		_show_bench()


## Light the lighthouse: a lamp in the lantern room and a turning beam.
func _light_lighthouse() -> void:
	if _beam or lighthouse_lamp == null:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.92, 0.75)
	l.light_energy = 6.0
	l.omni_range = 30.0
	lighthouse_lamp.add_child(l)
	var glow := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.7
	sm.height = 1.4
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.0, 0.95, 0.8)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.9, 0.7)
	gm.emission_energy_multiplier = 6.0
	glow.material_override = gm
	lighthouse_lamp.add_child(glow)
	_beam = Node3D.new()
	lighthouse_lamp.add_child(_beam)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.92, 0.7, 0.16)
	bm.proximity_fade_enabled = true
	bm.proximity_fade_distance = 2.0
	bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	bm.distance_fade_min_distance = 2.0
	bm.distance_fade_max_distance = 12.0
	for sx: float in [-1.0, 1.0]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.4
		cm.bottom_radius = 7.0
		cm.height = 70.0
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		cone.material_override = bm
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.rotation = Vector3(0, 0, sx * PI * 0.5)
		cone.position = Vector3(sx * 35.0, 0, 0)
		_beam.add_child(cone)


func _show_bench() -> void:
	if _bench_frames.is_empty():
		return
	var sorted := _bench_frames.duplicate()
	sorted.sort()
	var total := 0.0
	for f: float in _bench_frames:
		total += f
	var avg := total / _bench_frames.size()
	var p99: float = sorted[int(sorted.size() * 0.99)]
	var txt := "Performance test (%s)\naverage %.1f fps   1%% low %.1f fps   %d frames" % [GameHUD.QUALITY_NAMES[hud.quality], 1.0 / avg, 1.0 / p99, _bench_frames.size()]
	print(txt)
	hud.end_body.text += "\n\n" + txt
	benchmark = false
	autopilot = false


# ------------------------------------------------------------ bottle caps

## Bottle caps: Mira's pocket money, washed into the water along every
## route. They float, they glint, and they buy new boats (Rewards.BOATS).
## Laid in short trails on and off the easy line; collected ones stay
## collected until the run starts over.
var caps: Array = []             # [{pos: Vector3, idx, got}]
var caps_run := 0
var _caps_mm: MultiMesh
var _caps_unsaved := 0


func _cap_mesh() -> Mesh:
	var cy := CylinderMesh.new()
	cy.top_radius = 0.0145
	cy.bottom_radius = 0.0152
	cy.height = 0.006
	cy.radial_segments = 21
	cy.rings = 1
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.metallic = 0.7
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = Color(1.0, 0.85, 0.5)
	m.emission_energy_multiplier = 0.25
	cy.material = m
	return cy


func _route_d(idx: int, s: float) -> float:
	for seg: Array in _route:
		if seg[0] == idx and s >= seg[1] and s <= seg[2]:
			return seg[3]
	return 0.0


func _cap_clear(p: Vector2) -> bool:
	for shp in colliders.shapes:
		if shp.owner != null:
			continue
		var c: Vector2 = Colliders.closest_on_segment(p, shp.a, shp.b)
		if p.distance_to(c) < shp.r + 0.08:
			return false
	return true


func _build_caps() -> void:
	if self is PaperRun:
		return
	var crng := RandomNumberGenerator.new()
	crng.seed = 4400 + number
	var cols := [Color(0.85, 0.1, 0.08), Color(0.1, 0.35, 0.8), Color(0.15, 0.55, 0.2), Color(0.95, 0.75, 0.2), Color(0.9, 0.9, 0.88)]
	var list: Array = []
	var next_trail := 4.0
	for i in course.reaches.size():
		var r: WaterCourse.Reach = course.reaches[i]
		if r.name.begins_with("lock") or r.pipe_r > 0.0 and r.pipe_r < 0.05:
			continue
		var s := 0.5
		while s < r.length - (0.8 if r.drop else 0.3):
			var prog := r.start_s + s
			if prog < next_trail:
				s += 0.5
				continue
			# a trail of five: on the easy line, or swung out to one side
			var hw := r.hw(s)
			var off := 0.0
			if crng.randf() < 0.4:
				off = (hw * 0.6) * (-1.0 if crng.randf() < 0.5 else 1.0)
			var col: Color = cols[crng.randi() % cols.size()]
			for k in 5:
				var ss := s + k * 0.45
				if ss > r.length - 0.3:
					break
				var d := clampf(_route_d(i, ss) + off * sin(PI * (k + 0.5) / 5.0), -hw * 0.8, hw * 0.8)
				var p := r.point(ss, d, 0.0)
				if not _cap_clear(Vector2(p.x, p.z)):
					continue
				list.append({"pos": p + Vector3(0, 0.003, 0), "idx": i, "got": false, "col": col, "open": r.open})
			next_trail = prog + crng.randf_range(6.0, 9.0)
			s += 2.5
	caps = list
	_caps_mm = MultiMesh.new()
	_caps_mm.transform_format = MultiMesh.TRANSFORM_3D
	_caps_mm.use_colors = true
	_caps_mm.mesh = _cap_mesh()
	_caps_mm.instance_count = caps.size()
	for j in caps.size():
		var c: Dictionary = caps[j]
		_caps_mm.set_instance_color(j, c.col)
		_caps_mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, crng.randf() * TAU), c.pos))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _caps_mm
	mmi.name = "Caps"
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _reset_caps() -> void:
	caps_run = 0
	for j in caps.size():
		var c: Dictionary = caps[j]
		if c.got:
			c.got = false
			_caps_mm.set_instance_transform(j, Transform3D(Basis(), c.pos))
	_update_caps_label()


func _step_caps() -> void:
	if caps.is_empty() or ctl == null:
		return
	var bp := ctl.pos
	for j in caps.size():
		var c: Dictionary = caps[j]
		if c.got:
			continue
		var p: Vector3 = c.pos
		var dx := p.x - bp.x
		var dz := p.z - bp.z
		var dd := dx * dx + dz * dz
		if dd > 144.0:
			continue
		# ride the swell out on open water
		var y := p.y
		var tilt := Basis()
		if c.open:
			var sw := Swell.at(p.x, p.z)
			y += sw.x
			tilt = Basis(Vector3(1, 0, 0), sw.y * 0.5)
		_caps_mm.set_instance_transform(j, Transform3D(tilt.rotated(Vector3.UP, float(j) * 1.7 + _t * 0.15), Vector3(p.x, y, p.z)))
		if state == "play" and dd < 0.014 and absf(p.y - bp.y) < 0.3:
			c.got = true
			_caps_mm.set_instance_transform(j, Transform3D(Basis().scaled(Vector3.ZERO), p))
			caps_run += 1
			Rewards.add_caps(1, false)
			_caps_unsaved += 1
			if _caps_unsaved >= 10:
				_caps_unsaved = 0
				SaveGame.flush()
			audio.sfx("sfx_pickup", -15.0, 0.15)
			_update_caps_label()


func _update_caps_label() -> void:
	if hud and hud.caps_label:
		hud.caps_label.text = "◉ %d caps   (%d banked)" % [caps_run, Rewards.caps()]


# ------------------------------------------------------------- boat perks

var _boost := 1.0                # RC battery, 0..1
var _stuck_t := 0.0
## How many times each sturdy boat can force itself free before its hull gives
## out; counted per life (a respawn or checkpoint gives a fresh boat).
const FREES := {"wooden": 3, "rc": 5}
var _frees := 0


## What the bought boats can do: the RC boat boosts (a jet of water off the
## stern, the battery drains and recharges); the wooden boat is heavy
## enough to shoulder itself free when it's stuck against something.
func _boat_perks(dt: float) -> void:
	var id := boat.model_id
	hud.controls.boost_on = id == "rc" and state == "play"
	var fwd := Vector3(sin(ctl.heading), 0, cos(ctl.heading))
	var boosting := false
	if id == "rc" and state == "play":
		var want := hud.controls.boost_pressed or Input.is_key_pressed(KEY_SPACE) or (autopilot and _boost > 0.9)
		if want and _boost > 0.02:
			boosting = true
			_boost = maxf(_boost - dt / 3.0, 0.0)
			ctl.ext_accel += fwd * 0.9
			boat.throttle = 1.0
		else:
			_boost = minf(_boost + dt / 7.0, 1.0)
			boat.throttle = ctl.input_dir.length()
		hud.controls.boost_charge = _boost
	if boat.boosting != boosting:
		boat.boosting = boosting
	# stuck: pushing, but going nowhere
	if state == "play" and ctl.input_dir.length() > 0.4 and ctl.vel.length() < 0.03:
		_stuck_t += dt
	else:
		_stuck_t = maxf(_stuck_t - dt * 2.0, 0.0)
	var limit := 0.8 if id == "wooden" else (1.2 if id == "rc" else 99.0)
	if _stuck_t > limit and ctl.where and ctl.state == "float":
		_stuck_t = 0.0
		var nm := "wooden boat" if id == "wooden" else "RC boat"
		var most := FREES.get(id, 0) as int
		if _frees >= most:
			# it has strained itself free once too often: the hull gives way
			if not benchmark:
				hud.flash("The %s has nothing left — the hull cracks" % nm, 2.0)
			if not ctl.invulnerable:
				ctl.damage = 1.0
				ctl._start_sinking("wrecked")
			return
		_frees += 1
		var r := ctl.where.reach
		var centre := -Vector3(r.right.x, 0, r.right.y) * signf(ctl.where.d)
		ctl.vel += Vector3(r.dir.x, 0, r.dir.y) * 0.22 + centre * 0.12
		ctl.damage = minf(ctl.damage + 0.6 / float(most), 0.95)
		if not benchmark:
			var left := most - _frees
			hud.flash("The %s shoulders itself free  ·  %s" % [nm, ("%d more and it breaks" % left) if left > 0 else "it can't take another"], 1.8)


# ------------------------------------------------------------- life

var life: LifeKit


## [reaches fish leap in, reaches birds wheel over].
func _life_spec() -> Array:
	return [["canal", "harbour"], ["canal", "harbour"]]


func _build_life() -> void:
	var spec := _life_spec()
	life = LifeKit.new()
	life.name = "Life"
	add_child(life)
	life.setup(self, spec[0])
	var names: Array = spec[1]
	for r: WaterCourse.Reach in course.reaches:
		if names.has(r.name):
			var c := r.point(r.length * 0.5, 0.0, 0.0)
			life.add_flock(c, clampf(r.length * 0.3, 5.0, 14.0), 7.0 + r.length * 0.08, 4 + (r.name.length() % 3))
	# ducks paddling about off the course line, out of the current
	for i in _duck_spec().size():
		var ds: Array = _duck_spec()[i]
		var dr: WaterCourse.Reach = null
		for r: WaterCourse.Reach in course.reaches:
			if r.name == ds[0]:
				dr = r
		if dr == null or wildlife == null:
			continue
		var s0: float = ds[1]
		var d0: float = ds[2]
		var room := maxf(minf(dr.hw(s0) - absf(d0) - 0.15, 0.6), 0.12)
		var loop: Array = []
		for a in 8:
			var t := TAU * a / 8.0 * (1.0 if i % 2 == 0 else -1.0)
			loop.append(dr.point(s0 + cos(t) * room * 2.5, d0 + sin(t) * room, 0.0))
		if i % 2 == 0:
			var mum := wildlife.add_duck(loop, -1, float(i), "hen")
			for dl in 2 + i % 3:
				wildlife.add_duck([], mum, dl * 0.22)
		else:
			var drake := wildlife.add_duck(loop, -1, float(i), "drake")
			wildlife.add_duck([], drake, 0.15, "hen")


## [reach name, s, d] for each family of ducks.
func _duck_spec() -> Array:
	return []
