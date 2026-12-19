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

const START := Vector3(0.28, -0.03, 1.2)
const STREET_Z0 := 6.0
const STREET_Z1 := -26.3
const END_Z := -28.0
const GRATE := Rect2(0.03, -20.6, 0.22, 0.6)
const LANE_LIP := 0.085
const SHED_LIP := 0.035      # the shed deck sits low so the boat can see in

var rng := RandomNumberGenerator.new()
var course := WaterCourse.new()
var colliders := Colliders.new()
var debris: DebrisField
var boat: PaperBoat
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
var _t := 0.0
var _menu_t := 0.0
var _cp := 0                 # current checkpoint index
var _cp_wet := 0.08
var _beats_done := {}
var _thunder_t := 18.0
var _flash := 0.0
var _respawning := false
var _bench_frames: Array[float] = []
var _base_sun := 0.55
var _base_fog := 0.07

# checkpoints: reach index, s along it, crossing this registers it
var checkpoints := [
	{"idx": 0, "s": 0.8, "name": "Mira's door"},
	{"idx": 2, "s": 0.5, "name": "The lane"},
	{"idx": 5, "s": 0.6, "name": "Papa's shed"},
	{"idx": 7, "s": 0.4, "name": "The culvert"},
]

var crayons := []            # [{node, pos, got, name}]

## Where the autopilot steers (reach idx, s from, s to, target d).
var _route := [
	[0, 6.5, 10.0, -0.06], [0, 10.5, 13.5, 0.06], [0, 15.5, 19.0, -0.06], [0, 19.2, 23.2, 0.065],
	[0, 25.0, 25.9, 0.06], [0, 26.0, 27.2, -0.065],
	[2, 1.0, 2.6, 0.04], [2, 3.6, 5.5, -0.04], [2, 5.6, 7.2, -0.04],
	[7, 0.0, 3.0, 0.0],
	[8, 1.5, 3.6, -0.07], [8, 4.2, 6.2, 0.06],
]


func _ready() -> void:
	rng.seed = 1931
	for a in OS.get_cmdline_user_args():
		if a == "--autotest":
			autotest = true
	_build_course()
	_build_environment()
	_build_world()
	_build_gameplay()
	_build_systems()
	intro = Ch1Intro.new()
	intro.chapter = self
	add_child(intro)
	enter_menu()


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	var street := c.add("street", Vector2(0.28, 2.0), Vector2(0.28, STREET_Z1), -0.03, -0.03, 0.12, 0.26)
	street.cam_right = 0.105
	street.cam_left = 2.5
	var slot := c.add("slot", Vector2(0.28, STREET_Z1), Vector2(0.28, END_Z), -0.03, -0.035, 0.12, 0.3)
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
	var pipe := c.add("pipe", Vector2(0.9, -48.0), Vector2(0.9, -56.3), -0.11, -0.12, 0.15, 0.45)
	pipe.covered = true
	pipe.pipe_r = 0.3
	pipe.pipe_cy = 0.14
	pipe.cam_left = 0.2
	pipe.cam_right = 0.2
	pipe.drop = true
	var canal := c.add("canal", Vector2(-4.0, -57.8), Vector2(14.0, -57.8), -1.9, -1.9, 1.5, 0.2)
	canal.cam_left = 1.45
	canal.cam_right = 1.45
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
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.5, 0.54, 0.58)
	env.fog_density = _base_fog
	env.fog_sky_affect = 0.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.9
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 35, 0)
	sun.light_energy = _base_sun
	sun.light_color = Color(0.9, 0.94, 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	add_child(sun)


func _build_world() -> void:
	var b := WorldBuilder.new()
	Buildings.define_materials(b)
	StreetKit.define_materials(b)
	ShelterKit.define_materials(b)
	HarbourKit.define_materials(b)
	b.define("chan", Mats.pbr("stone_wall", 0.7, {"wetness": 1.0, "tint": Color(0.7, 0.7, 0.66), "streaks": 0.5}))
	b.define("coping", Mats.pbr("concrete", 1.0, {"wetness": 0.45, "tint": Color(0.95, 0.94, 0.9), "streaks": 0.4}))
	b.define("yard_wall", Mats.pbr("stone_wall", 1.4, {"wetness": 0.75, "streaks": 1.0}))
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
		{"w": 5.0, "style": "brick2"},
		{"w": 4.6, "style": "plaster", "tint": Color(0.8, 0.86, 0.88)},
		{"w": 5.4, "style": "brick"},
		{"w": 4.7, "style": "plaster", "tint": Color(0.9, 0.85, 0.76)},
		{"w": 5.5, "style": "brick2"},
	], rng, world)
	b.zone = "street_far"
	Buildings.row(b, Vector3(-9.6, StreetKit.CURB_TOP, END_Z), Vector3(0, 0, 1), Vector3(-1, 0, 0), [
		{"w": 5.0, "style": "brick"}, {"w": 4.6, "style": "plaster"}, {"w": 5.2, "style": "brick2"},
		{"w": 4.4, "style": "plaster", "tint": Color(0.82, 0.88, 0.8)}, {"w": 5.0, "style": "brick"},
		{"w": 4.8, "style": "plaster", "tint": Color(0.95, 0.9, 0.82)}, {"w": 5.0, "style": "brick2"},
	], rng, world)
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
	# backs of houses either side of the yards
	b.zone = "yards"
	Buildings.row(b, Vector3(-3.2, 0.0, -35.5), Vector3(0, 0, -1), Vector3(-1, 0, 0), [
		{"w": 4.2, "style": "brick"}, {"w": 4.6, "style": "plaster", "tint": Color(0.85, 0.85, 0.8)}, {"w": 3.7, "style": "brick2"}], rng, world)
	Buildings.row(b, Vector3(5.0, 0.0, -35.5), Vector3(0, 0, -1), Vector3(1, 0, 0), [
		{"w": 4.0, "style": "brick2"}, {"w": 4.5, "style": "brick"}, {"w": 4.0, "style": "plaster"}], rng, world)


## A small step down where one channel spills into the next.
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
	# culvert
	ChannelKit.pipe(b, pipe, pipe.pipe_cy, pipe.pipe_r, "culvert", 20, -0.05, pipe.length + 0.05)
	HarbourKit.headwall(b, Vector3(0.9, pipe.pipe_cy, -48.0), Vector3(0, 0, 1), pipe.pipe_r, -12.9, 13.1, -0.3, top, "stone_wall")
	HarbourKit.headwall(b, Vector3(0.9, pipe.pipe_cy, -56.3), Vector3(0, 0, -1), pipe.pipe_r, -12.9, 13.1, -2.6, top, "quay")
	# harbour road on the embankment
	b.k("cobble").face([Vector3(-12, top, -48.0), Vector3(14, top, -48.0), Vector3(14, top, -56.3), Vector3(-12, top, -56.3)], Vector3.UP)
	b.k("coping").box(Vector3(-12, top - 0.2, -48.25), Vector3(14, top + 0.08, -47.95), Color(0.85, 0.85, 0.83))
	b.k("coping").box(Vector3(-12, top - 0.2, -56.3), Vector3(14, top + 0.06, -56.0), Color(0.85, 0.85, 0.83))
	# the quay turns along the harbour edge at both canal mouths
	b.k("quay").face([Vector3(14, -2.6, -56.3), Vector3(14, -2.6, -45.0), Vector3(14, top, -45.0), Vector3(14, top, -56.3)], Vector3.RIGHT)
	b.k("quay").face([Vector3(30, -2.6, -59.3), Vector3(30, -2.6, -66.0), Vector3(30, top, -66.0), Vector3(30, top, -59.3)], Vector3.RIGHT)
	b.k("cobble").face([Vector3(14, top, -45.0), Vector3(14, top, -48.0), Vector3(-12, top, -48.0), Vector3(-12, top, -45.0)], Vector3.UP)
	# quay railing
	var x := -12.0
	while x <= 14.0:
		b.k("metal_paint").cylinder(Vector3(x, top + 0.06, -56.15), Vector3(x, top + 1.05, -56.15), 0.025, 6)
		x += 1.6
	b.k("metal_paint").cylinder(Vector3(-12, top + 1.05, -56.15), Vector3(14, top + 1.05, -56.15), 0.03, 6)
	b.k("metal_paint").cylinder(Vector3(-12, top + 0.55, -56.15), Vector3(14, top + 0.55, -56.15), 0.02, 6)
	# canal: weedy tide line, far quay, bed
	var canal := course.reaches[9]
	b.k("weed").face([Vector3(-12, canal.y0 - 0.02, -56.31), Vector3(14, canal.y0 - 0.02, -56.31), Vector3(14, canal.y0 + 0.35, -56.31), Vector3(-12, canal.y0 + 0.35, -56.31)], Vector3(0, 0, -1))
	b.k("quay").face([Vector3(-12, -2.6, -59.3), Vector3(30, -2.6, -59.3), Vector3(30, top, -59.3), Vector3(-12, top, -59.3)], Vector3(0, 0, 1))
	b.k("weed").face([Vector3(-12, canal.y0 - 0.02, -59.29), Vector3(30, canal.y0 - 0.02, -59.29), Vector3(30, canal.y0 + 0.4, -59.29), Vector3(-12, canal.y0 + 0.4, -59.29)], Vector3(0, 0, 1))
	b.k("coping").box(Vector3(-12, top - 0.2, -59.6), Vector3(30, top + 0.06, -59.3), Color(0.85, 0.85, 0.83))
	b.k("cobble").face([Vector3(-12, top, -59.6), Vector3(30, top, -59.6), Vector3(30, top, -66), Vector3(-12, top, -66)], Vector3.UP)
	b.k("void").face([Vector3(-12, -2.6, -56.3), Vector3(30, -2.6, -56.3), Vector3(30, -2.6, -59.3), Vector3(-12, -2.6, -59.3)], Vector3.UP)
	# iron ladder and mooring rings on the near quay
	for lx: float in [4.5]:
		b.k("rust").cylinder(Vector3(lx - 0.2, -2.4, -56.36), Vector3(lx - 0.2, top, -56.36), 0.02, 6)
		b.k("rust").cylinder(Vector3(lx + 0.2, -2.4, -56.36), Vector3(lx + 0.2, top, -56.36), 0.02, 6)
		var ry := -2.3
		while ry < top:
			b.k("rust").cylinder(Vector3(lx - 0.2, ry, -56.4), Vector3(lx + 0.2, ry, -56.4), 0.015, 6)
			ry += 0.3
	# warehouses across the canal
	Buildings.row(b, Vector3(-12, top, -61.0), Vector3(1, 0, 0), Vector3(0, 0, -1), [
		{"w": 7.0, "style": "brick2"}, {"w": 6.0, "style": "brick"}, {"w": 7.5, "style": "plaster", "tint": Color(0.75, 0.78, 0.8)}, {"w": 6.5, "style": "brick2"}, {"w": 8.0, "style": "brick"}], rng, world)
	# the harbour opens to the east; the lighthouse stands on the breakwater
	lighthouse_lamp = HarbourKit.lighthouse(b, world, Vector3(95, -1.9, -125))


func _build_water(world: Node3D) -> void:
	var R := course.reaches
	for i in R.size():
		var r: WaterCourse.Reach = R[i]
		var rain_k := 0.0 if r.covered else 1.0
		var murk := Color(0.26, 0.23, 0.17)
		if r.name == "canal":
			murk = Color(0.1, 0.13, 0.12)
		var m := Mats.water(rain_k, r.dir * r.speed, murk)
		if r.name != "street" and r.name != "canal":
			m.set_shader_parameter("absorb", Vector3(22.0, 26.0, 34.0))
		match r.name:
			"street":
				ChannelKit.water(world, r, -0.19, 0.124, m, -(STREET_Z0 - 2.0), r.length)
			"canal":
				ChannelKit.water(world, r, -1.52, 1.52, m, -8.0, 34.0)
			"pipe":
				ChannelKit.water(world, r, -0.165, 0.165, m, -0.02, r.length)
			_:
				var e := 0.0 if r.drop else 0.02
				ChannelKit.water(world, r, -r.half_w - 0.006, r.half_w + 0.006, m, -0.02, r.length + e, -r.hw(r.length) - 0.006, r.hw(r.length) + 0.006)
	# the open harbour
	var hm := Mats.water(1.0, Vector2(0.05, 0.0), Color(0.09, 0.12, 0.12))
	hm.set_shader_parameter("wave_tile", 1.2)
	var k := MeshKit.new()
	k.face([Vector3(30, -1.92, -59.3), Vector3(400, -1.92, -59.3), Vector3(400, -1.92, -400), Vector3(30, -1.92, -400)], Vector3.UP)
	k.face([Vector3(14, -1.92, -45), Vector3(400, -1.92, -45), Vector3(400, -1.92, -59.3), Vector3(14, -1.92, -59.3)], Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = hm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	# the culvert pours into the canal
	var pipe: WaterCourse.Reach = R[8]
	HarbourKit.waterfall(world, pipe.point(pipe.length, 0, 0.002), Vector3(0, 0, -1), 0.26, pipe.speed + 0.1, R[9].y0)


## Dark interiors: the slot and the culvert don't see the sky.
func _build_light_volumes(world: Node3D) -> void:
	for spec: Array in [[Vector3(0.28, 0.05, -27.15), Vector3(0.5, 0.35, 1.8)], [Vector3(0.9, 0.14, -52.15), Vector3(0.75, 0.75, 8.4)]]:
		var p := ReflectionProbe.new()
		p.position = spec[0]
		p.size = spec[1]
		p.interior = true
		p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		p.ambient_color = Color(0.05, 0.055, 0.06)
		p.ambient_color_energy = 1.0
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.intensity = 0.4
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
	colliders.circle(Vector2(0.29, -16.5), 0.06, 1.0, "brick")
	# a jam of twigs just before the end
	_twig(props, Vector2(0.13, -23.45), Vector2(0.33, -23.6), 0.01)
	_twig(props, Vector2(0.41, -24.5), Vector2(0.23, -24.35), 0.01)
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
	crayons.append({"node": mi, "pos": p, "got": false, "name": name_, "base_y": p.y})


# ---------------------------------------------------------------- systems

func _build_systems() -> void:
	boat = PaperBoat.new()
	boat.name = "Boat"
	add_child(boat)
	ctl = BoatController.new()
	ctl.name = "BoatController"
	add_child(ctl)
	ctl.setup(course, colliders, boat)
	ctl.bumped.connect(_on_bumped)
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
	hud.sound_toggled.connect(func(on: bool): audio.set_enabled(on))
	var q := Quality.default_level()
	hud.set_quality(q, false)
	apply_quality(q)
	ctl.place(START, PI, 0.08)
	ctl.state = "frozen"


func apply_quality(level: int) -> void:
	Quality.apply(level, get_viewport(), env, cam, rain, sun)


# ------------------------------------------------------------ flow states

func enter_menu() -> void:
	state = "menu"
	Engine.time_scale = 1.0
	get_tree().paused = false
	autopilot = false
	benchmark = false
	hud.set_play_ui(false)
	hud.menu_panel.visible = true
	hud.end_panel.visible = false
	hud.skip_btn.visible = false
	hud.title("PAPER SEA", "", 1e9)
	hud.fade_to(0.0, 1.2)
	intro.clear()
	set_indoor(false)
	env.fog_density = _base_fog
	boat.visible = true
	ctl.place(START + Vector3(0, 0, -3.0), PI, 0.08)
	ctl.state = "frozen"
	audio.play_music("music_mira", 0.55)
	_menu_t = 0.0
	_set_beds({"amb_rain_open": 1.0, "amb_gutter": 0.6})


func start_intro() -> void:
	hud.menu_panel.visible = false
	hud.title("", "", 0.0)
	state = "intro"
	intro.play()


## Called by the intro when it hands over (or is skipped).
func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	state = "play"
	if reset_run:
		play_time = 0.0
		env.fog_density = _base_fog
		Engine.time_scale = 1.0
		_beats_done.clear()
		for c: Dictionary in crayons:
			c.got = false
			c.node.visible = true
		hud.end_panel.visible = false
	_cp = cp
	if keep_pos:
		ctl.state = "float"
		cam.release(1.8)
	else:
		var p := _cp_pos(cp)
		ctl.place(p[0], p[1], 0.08 if cp == 0 else _cp_wet)
		cam.release(0.0)
		cam.snap_behind(ctl.pos, ctl.heading)
	ctl.invulnerable = benchmark
	cam.yaw_off = 0.0
	hud.set_play_ui(not benchmark)
	hud.skip_btn.visible = false
	hud.fade_to(0.0, 0.8)
	_update_crayon_label()
	audio.stop_music()
	if cp == 0 and not benchmark:
		hud.flash("Steer: left side of the screen  ·  Look: drag on the right", 5.0)


func start_benchmark() -> void:
	benchmark = true
	autopilot = true
	_bench_frames.clear()
	hud.set_perf(true)
	start_play(0, true)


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


func _on_went_over(height: float) -> void:
	if height > 1.0 and state == "play":
		_begin_outro()


func _on_landed(height: float) -> void:
	audio.sfx_at("sfx_splash_big" if height > 0.5 else "sfx_splash_small", ctl.pos, 0.0)


func _on_sank(reason: String) -> void:
	if state != "play":
		return
	if reason == "drain":
		hud.say("The drain took it. Keep to the kerb, away from the grate.", 3.5)
	else:
		hud.say("Soaked through. Shelter dries paper — and so does going gently.", 3.5)
	audio.sfx_at("sfx_tear", ctl.pos, -4.0)
	_respawn()


func _on_reach_changed(idx: int) -> void:
	for i in checkpoints.size():
		var c: Dictionary = checkpoints[i]
		if c.idx == idx and i > _cp:
			_cp = i
			_cp_wet = minf(ctl.wet, 0.35)
			if i > 0 and not benchmark:
				hud.flash("Checkpoint — %s" % c.name, 2.2)


# ------------------------------------------------------------------ frame

func _physics_process(dt: float) -> void:
	if state in ["play", "outro", "menu", "release"]:
		if state == "play":
			if autopilot:
				ctl.input_dir = _autopilot_dir()
			else:
				ctl.input_dir = hud.controls.move_dir(cam)
		else:
			ctl.input_dir = Vector3.ZERO
		if state != "menu":
			ctl.step(dt)
		debris.step(dt, _t)


func _process(dt: float) -> void:
	_t += dt
	match state:
		"menu":
			_menu_t += dt
			var a := _menu_t * 0.05
			var at := Vector3(0.1, 0.25, -6.0 - sin(a) * 2.0)
			cam.shot(Vector3(0.05 + sin(a * 1.3) * 0.15, 0.12 + sin(a) * 0.04, -1.5 - sin(a) * 2.0), at, 0.0, 50.0)
			cam.follow(dt, ctl.pos, ctl.heading, 0)
		"intro":
			pass
		"play", "outro", "release":
			if state == "play":
				play_time += dt
				_check_world_events(dt)
			cam.follow(dt, ctl.pos, ctl.heading, ctl.hint)
			hud.set_paper(ctl.wet)
			if benchmark:
				_bench_frames.append(dt)
	if cam.current:
		var look := -cam.global_transform.basis.z
		var w := course.locate(cam.global_position, ctl.hint)
		rain.track(cam.global_position, look, w.water_y)
		if state == "intro":
			rain.set_covered(intro.indoors)
		else:
			rain.set_covered(w.reach.covered and absf(w.d) < 1.2)
	Mats.set_water_param("boat_pos", boat.global_position if boat.visible else Vector3(0, -100, 0))
	Mats.set_water_param("boat_speed", ctl.speed_through_water() + ctl.vel.length() * 0.3)
	Mats.set_water_param("jet_pos", Vector3(StreetKit.CURB_X - 0.11, -0.03, -4.0))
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
		if not c.got and Vector2(ctl.pos.x, ctl.pos.z).distance_to(Vector2(c.pos.x, c.pos.z)) < 0.065:
			c.got = true
			c.node.visible = false
			audio.sfx("sfx_pickup", -4.0, 0.02)
			_update_crayon_label()
			if not benchmark:
				hud.flash("Mira's %s crayon — %d of 3" % [c.name, _crayon_count()], 2.5)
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
		env.ambient_light_energy = 1.0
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
		if c.got:
			n += 1
	return n


func _update_crayon_label() -> void:
	hud.crayon_label.text = "Crayons  %d / 3" % _crayon_count()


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
	var v := Vector3(r.right.x, 0, r.right.y) * lat + Vector3(r.dir.x, 0, r.dir.y) * 0.35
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
	_set_beds(v)
	audio.echo(n == "pipe" or n == "slot")


func _thunder(dt: float) -> void:
	_thunder_t -= dt
	if _thunder_t <= 0.0 and (state == "play" or state == "menu" or state == "outro"):
		_thunder_t = rng.randf_range(28.0, 55.0)
		_flash = 1.0
		var delay := rng.randf_range(0.8, 2.6)
		get_tree().create_timer(delay).timeout.connect(func(): audio.sfx("sfx_thunder_%d" % rng.randi_range(1, 2), -2.0 - delay * 2.0, 0.05))
	if _flash > 0.0:
		_flash = maxf(_flash - dt * 3.5, 0.0)
		var f := _flash * (0.6 + 0.4 * sin(_t * 70.0))
		sun.light_energy = _base_sun + f * 2.5
		env.background_energy_multiplier = 1.0 + f * 1.5
		if shed_lamp:
			shed_lamp.light_energy = 1.4 * (1.0 - _flash * 0.6)


# ------------------------------------------------------------------ ending

func _begin_outro() -> void:
	state = "outro"
	ctl.invulnerable = true
	hud.set_play_ui(false)
	Engine.time_scale = 0.45
	var lip := course.reaches[8].point(course.reaches[8].length, 0, 0)
	cam.shot(Vector3(2.2, -1.6, -58.6), lip + Vector3(0, -0.6, -0.2), 0.0, 48.0)
	audio.set_bed("amb_waterfall", 1.2)
	await get_tree().create_timer(1.0 * 0.45).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.4).timeout
	# rise from the water to the harbour
	audio.play_music("music_mira", 0.7)
	var tw := create_tween()
	tw.tween_property(env, "fog_density", 0.012, 6.0)
	cam.shot(Vector3(ctl.pos.x - 1.2, -1.75, -57.5), ctl.pos + Vector3(1.0, 0.0, 0.0), 2.0, 50.0)
	await get_tree().create_timer(3.0).timeout
	hud.say("The harbour. Somewhere past the breakwater is the Kestrel.", 4.5)
	cam.shot(Vector3(36.0, 2.4, -55.5), Vector3(95.0, 6.0, -125.0), 6.0, 40.0)
	await get_tree().create_timer(5.0).timeout
	hud.say("But the lighthouse is dark. How will Papa find his way home?", 5.0)
	await get_tree().create_timer(5.5).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	hud.show_end("Mira's boat reached the harbour.\n\nTime  %d:%02d     Paper  %d%%     Crayons  %d / 3\n\nNext: Chapter 2 — The Storm Canal (in development)" % [mins, secs, int((1.0 - ctl.wet) * 100.0), _crayon_count()])
	if benchmark:
		_show_bench()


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
