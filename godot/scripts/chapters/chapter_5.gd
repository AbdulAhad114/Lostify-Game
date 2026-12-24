class_name Chapter5
extends Chapter2
## Chapter 5 — The Lamp.
## The great lamp in the harbour lighthouse is failing, and the only spare
## glass is in the old boathouse under the island light, past the tide race.
## No boat with a keel can get in there, so the Kestrel takes Mira out to the
## edge of the race at night, and the paper boat goes the rest of the way,
## trailing the end of Mira's kite string. Hook the box, and Papa can pull it
## home.
##
## The new ideas: night (moonlight, the failing lighthouse flickering behind
## you, glowing plankton in the wake), whirlpools in the tide race, and the
## line: every metre the boat sails pays out string from Mira's reel, and if
## the reel runs out before the boathouse, it's back to the last checkpoint.
## Wander, spin in a whirlpool, go the long way, and you pay for it in string.

const C5_START_S := 2.5
const R5_BAY := 0
const R5_RACE := 1
const R5_REEF := 2
const R5_COVE := 3
const R5_CAVE := 4
const R5_HOUSE := 5
const KES5 := Vector3(8.0, 0.0, -42.4)          # the Kestrel at anchor, bow to the island
const WHIRLS := [[12.0, -1.8, 2.0], [24.0, 1.9, 2.2], [35.0, -1.3, 2.0]]   # the race: s, d, radius
const RIDGE := [5.0, 31.0, 0.0, 1.0]            # the reef's spine: s0, s1, d, half width
## The Teeth (the reef's left-hand channel): [s, d, radius]
const TEETH := [[7.0, -1.7, 0.3], [9.5, -4.1, 0.32], [11.0, -2.6, 0.22], [12.5, -1.8, 0.3], [15.0, -4.0, 0.3],
	[18.0, -1.7, 0.32], [20.5, -4.2, 0.3], [21.0, -3.2, 0.22], [23.5, -1.8, 0.3], [26.5, -4.0, 0.3], [29.0, -1.9, 0.28]]
const CAVE5 := [0.6, 15.0]                       # the sea cave, along its reach
const BOX_S := 5.2                               # the box of lamp glass, in the boathouse
const REEL := 250.0                              # metres of kite string on Mira's reel
const EPILOGUE := "By midnight the new glass is in, and the great lamp burns steady again. Wrapped in oilcloth at the bottom of the box Nell finds the old keeper's logbook. The last page is a chart in pencil: the coast north of the island, a bay nobody fishes, and a church spire drawn standing up out of the water. Underneath: \"The bell still rings at low tide.\"\n\nNext: Chapter 6 — The Drowned Village"

var mira: Node3D
var _box: Node3D                 # the box of glass on its cork float
var _box_pos := Vector3.ZERO
var _line_mi: MeshInstance3D
var _line_mesh: ImmediateMesh
var _trail := PackedVector3Array()   # the string, as it was paid out
var _trail_len := 0.0
var _cp_trail := {}                  # checkpoint -> [points, length] when it was reached
var _line_warned := 0
var _glow: GPUParticles3D            # plankton lighting up in the wake
var _lamp_light: OmniLight3D
var _lamp_fixed := false
var _flick_t := 0.0
var _flick_v := 1.0
var _whirls: Array = []              # [{c: Vector2, r: float, node: MeshInstance3D}]
var _whirl_t := 0.0
var _hooked := false


func _init() -> void:
	number = 5
	title_text = "Chapter 5 — The Lamp"
	checkpoints = [
		{"idx": R5_BAY, "s": C5_START_S, "name": "Off the harbour"},
		{"idx": R5_RACE, "s": 0.4, "name": "The tide race"},
		{"idx": R5_REEF, "s": 0.4, "name": "The reef"},
		{"idx": R5_COVE, "s": 0.4, "name": "The island cove"},
		{"idx": R5_CAVE, "s": 0.3, "name": "The sea cave"},
	]
	pars = [90, 85, 70, 58, 50]
	cp_beats = {1: ["bay", "home_light", "glow"], 2: ["race", "whirl"], 3: ["reef", "teeth", "backdoor"], 4: ["cove", "birds"]}
	_route = [
		[R5_BAY, 0.0, 50.0, 0.0],
		[R5_RACE, 0.0, 8.0, 0.6], [R5_RACE, 8.0, 17.0, 1.1], [R5_RACE, 17.0, 20.0, -0.4], [R5_RACE, 20.0, 29.0, -2.0],
		[R5_RACE, 29.0, 31.0, 0.2], [R5_RACE, 31.0, 39.0, 1.9], [R5_RACE, 39.0, 50.0, 0.4],
		[R5_REEF, 0.0, 4.0, -1.6], [R5_REEF, 4.0, 9.0, -2.9], [R5_REEF, 9.0, 13.0, -3.4], [R5_REEF, 13.0, 19.5, -2.9],
		[R5_REEF, 19.5, 22.5, -2.4], [R5_REEF, 22.5, 32.0, -2.9], [R5_REEF, 32.0, 40.0, -0.6],
		[R5_COVE, 0.0, 30.0, 0.0], [R5_CAVE, 0.0, 20.0, 0.0], [R5_HOUSE, 0.0, 10.0, 0.0],
	]


func _build_systems() -> void:
	super()
	# a still, clear night: no rain, and the damp air hardly dries the paper
	weather.cycle = [["clearing", 999.0]]
	weather.set_kind("clearing")
	ctl.rain_scale = 0.0
	ctl.air_dry = 0.006
	for bed: String in ["amb_sea", "amb_wind", "amb_waterfall", "amb_channel"]:
		audio.add_bed(bed)


## It's always night out here, and always clear.
func _apply_option(key: String, value: String, store := true) -> void:
	super(key, value, store)
	if key == "weather":
		weather.set_kind("clearing")
	if key == "time" and not night:
		set_night(true)


func _make_intro() -> Ch1Intro:
	return Ch5Intro.new()


func start_pos() -> Vector3:
	return course.reaches[R5_BAY].point(C5_START_S, 0.0)


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	# off the harbour: open water, the island a dark lump on the horizon
	var bay := c.add("bay", Vector2(8, -46), Vector2(8, -90), SEA_Y, SEA_Y, 4.0, 0.22)
	bay.open = true
	bay.cam_scale = 2.4
	bay.wind = 0.7
	bay.eddy = 0.8
	# the tide race: the whole sea squeezing between the island and the
	# mainland, standing waves, a current across, and whirlpools
	var race := c.add("race", Vector2(8, -90), Vector2(22, -130), SEA_Y, SEA_Y, 4.6, 0.4)
	race.open = true
	race.cam_scale = 2.5
	race.wind = 1.0
	race.eddy = 1.8
	# the reef: a spine of rock splits it, the Teeth left, the Back Door right
	var reef := c.add("reef", Vector2(22, -130), Vector2(26, -164), SEA_Y, SEA_Y, 4.8, 0.3)
	reef.open = true
	reef.cam_scale = 2.4
	reef.wind = 0.8
	reef.eddy = 1.2
	# into the island's cove under the cliffs
	var cove := c.add("cove", Vector2(26, -164), Vector2(17, -188), SEA_Y, SEA_Y, 3.0, 0.2)
	cove.half_w_end = 1.5
	cove.open = true
	cove.cam_scale = 2.0
	cove.wind = 0.3
	cove.eddy = 0.6
	# the sea cave right under the island
	var cave := c.add("cave", Vector2(17, -188), Vector2(13, -203), SEA_Y, SEA_Y, 1.25, 0.2)
	cave.cam_scale = 1.4
	cave.wind = 0.0
	cave.eddy = 0.7
	cave.ceiling = SEA_Y + 1.8
	# and up into the old boathouse under the lighthouse
	var house := c.add("boathouse", Vector2(13, -203), Vector2(13, -211), SEA_Y, SEA_Y, 1.5, 0.08)
	house.cam_scale = 1.4
	house.wind = 0.0
	house.eddy = 0.3
	house.ceiling = SEA_Y + 3.2
	for r: WaterCourse.Reach in c.reaches:
		r.rain = 0.0
	# the race runs across as well as along: it sets you to starboard
	for s: float in [5.0, 15.0, 25.0, 35.0]:
		c.add_force(_xz(race.point(s, 0.0)), 7.0, race.right * 0.16)
	# whirlpools: a pull to the eye and a spin round it
	_whirls.clear()
	for w: Array in WHIRLS:
		var cen := _xz(race.point(w[0], w[1]))
		var f := c.add_force(cen, w[2], Vector2.ZERO, 0.11)
		f.swirl = 0.5
		_whirls.append({"c": cen, "r": float(w[2]), "node": null})
	# the tide pours through the Teeth
	for s: float in [6.0, 12.0, 18.0, 24.0, 30.0]:
		c.add_force(_xz(reef.point(s, -2.9)), 3.0, reef.dir * 0.18)


func _swell_for(idx: int) -> Vector2:
	match idx:
		R5_BAY: return Vector2(0.03, 2.2)
		R5_RACE: return Vector2(0.05, 1.7)       # short, steep standing waves
		R5_REEF: return Vector2(0.035, 2.0)
		R5_COVE: return Vector2(0.012, 1.8)
		_: return Vector2(0.004, 1.4)


# ------------------------------------------------------------- environment

func _build_environment() -> void:
	super()
	_base_fog = 0.006
	env.fog_density = _base_fog
	env.fog_light_color = Color(0.12, 0.15, 0.22)
	env.fog_sun_scatter = 0.1
	env.adjustment_saturation = 0.9
	# the moon, low over the island: its path lies across the water ahead
	var moon := MeshInstance3D.new()
	moon.name = "Moon"
	var sm := SphereMesh.new()
	sm.radius = 9.0
	sm.height = 18.0
	sm.radial_segments = 24
	sm.rings = 12
	moon.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1.0, 0.97, 0.88)
	mm.set("disable_fog", true)
	moon.material_override = mm
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.position = Vector3(60.0, 150.0, -520.0)
	add_child(moon)


func set_night(on: bool) -> void:
	super(on)
	# moonlight from low over the island, glittering on the water ahead
	sun.rotation_degrees = Vector3(-17, 174, 0)
	sun.light_color = Color(0.66, 0.75, 1.0)
	sun.light_energy = _sun_energy()
	env.ambient_light_energy = 0.32
	env.tonemap_exposure = 1.7


func _dawn_sun() -> void:
	sun.rotation_degrees = Vector3(-17, 174, 0)


func _journey_sky() -> float:
	return 0.0


func _sun_energy() -> float:
	return 0.42


func _menu_place() -> void:
	ctl.place(start_pos(), start_heading(), 0.05)


func _menu_audio() -> void:
	audio.play_music("music_lamp", 0.45)
	_set_beds({"amb_sea": 0.6, "amb_wind": 0.25})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.04
	var k := KES5
	cam.shot(k + Vector3(3.6 + sin(a) * 1.2, 2.2, -6.0), k + Vector3(-2.0, 2.4, 8.0), 0.0, 52.0)


func _harbour_marker() -> Vector3:
	return Vector3(15.0, SEA_Y, -36.0)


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
	# home, behind: the harbour and its lighthouse, the lamp failing
	_build_harbour2(b, world)
	b.flush(world)
	Ch5Land.build(self, b, world)
	b.flush(world)
	_build_kestrel5()
	_build_whirls(world)
	_build_water(world)
	_light_lighthouse()
	for n in lighthouse_lamp.get_children():
		if n is OmniLight3D:
			_lamp_light = n
	# a big set rolls in off the ocean across the Back Door
	flood = Tsunami.new()
	flood.name = "OceanSet"
	add_child(flood)
	flood.d_center = 2.9
	flood.gap = 9.0
	flood.setup(self, R5_REEF, func(w: WaterCourse.Where) -> bool: return w.d > RIDGE[2] + RIDGE[3] and w.s > RIDGE[0] and w.s < RIDGE[1],
		RIDGE[0] + 1.0, RIDGE[1] + 0.5, 0.85, 0.45, 3.4, "A big set rolling in off the ocean — it's breaking right across the Back Door! Get through before it does!")
	_build_line()
	_glow = _make_glow()
	add_child(_glow)
	for n in get_tree().get_nodes_in_group("lamp_light"):
		var l := n as Light3D
		l.set_meta("day_energy", l.light_energy)
		lamp_lights.append(l)


func _sea_patches() -> Array:
	return [[16.0, -110.0, 60.0, 150.0], [16.0, -200.0, 36.0, 30.0]]


## The Kestrel at anchor where the race begins: Papa in the wheelhouse door,
## Mira kneeling up in the bow with her kite reel.
func _build_kestrel5() -> void:
	kestrel = make_kestrel()
	traffic.add_moored(kestrel, KES5, 0.0, 1.0)
	papa = kestrel.get_node("Papa")
	papa.position = Vector3(0.55, 0.74, 0.6)
	papa.rotation.y = PI
	PersonKit.pose(papa, "stand")
	mira = PersonKit.make("mira")
	mira.name = "Mira"
	kestrel.add_child(mira)
	mira.position = Vector3(0.0, 0.86, -1.95)
	mira.rotation.y = PI
	PersonKit.pose(mira, "kneel")
	# her reel: a cotton reel of kite string in her hands
	var reel := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.05
	cy.bottom_radius = 0.05
	cy.height = 0.07
	reel.mesh = cy
	reel.material_override = Mats.std(Color(0.85, 0.2, 0.15), 0.6)
	reel.position = Vector3(0.0, 0.42, 0.3)
	reel.rotation.z = PI * 0.5
	mira.add_child(reel)
	# riding lights and the deck lamp
	for spec: Array in [[Vector3(-1.32, 1.12, -0.6), Color(1.0, 0.1, 0.05)], [Vector3(1.32, 1.12, -0.6), Color(0.1, 1.0, 0.3)], [Vector3(0, 4.15, -0.96), Color(1, 0.96, 0.85)]]:
		var bulb := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = 0.05
		bs.height = 0.1
		bulb.mesh = bs
		var m := StandardMaterial3D.new()
		m.albedo_color = spec[1]
		m.emission_enabled = true
		m.emission = spec[1]
		m.emission_energy_multiplier = 4.0
		bulb.material_override = m
		bulb.position = spec[0]
		kestrel.add_child(bulb)
	var deck := OmniLight3D.new()
	deck.light_color = Color(1.0, 0.78, 0.5)
	deck.light_energy = 1.4
	deck.omni_range = 5.0
	deck.position = Vector3(0, 2.4, -0.6)
	kestrel.add_child(deck)
	colliders.capsule(_xz(KES5) + Vector2(0, 2.2), _xz(KES5) + Vector2(0, -2.0), 1.25, 0.6, "kestrel")


## Whirlpools: a spiral of foam round a dark eye, turning.
func _build_whirls(world: Node3D) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix;
uniform float spin = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	// spiral arms wound tighter towards the eye, turning faster there
	float arm = sin(a * 3.0 + log(max(r, 0.02)) * 7.0 + TIME * spin * (1.5 + 2.5 / (r + 0.3)));
	float streak = smoothstep(0.35, 0.95, arm) * n2(vec2(a * 4.0, r * 12.0 - TIME * 0.8));
	float rim = 1.0 - smoothstep(0.7, 1.0, r);
	float eye = 1.0 - smoothstep(0.0, 0.22, r);
	vec3 foam = vec3(0.75, 0.82, 0.86);
	vec3 dark = vec3(0.0, 0.015, 0.02);
	ALBEDO = mix(foam, dark, eye);
	ALPHA = clamp(streak * rim * 0.55 + eye * 0.85, 0.0, 1.0);
}
"""
	for w: Dictionary in _whirls:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * float(w.r) * 2.0
		mi.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("spin", 1.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(w.c.x, SEA_Y + 0.015, w.c.y)
		mi.name = "Whirlpool"
		world.add_child(mi)
		w.node = mi


## The string: a thin pale line from Mira's reel along the way the boat came.
func _build_line() -> void:
	_line_mesh = ImmediateMesh.new()
	_line_mi = MeshInstance3D.new()
	_line_mi.name = "KiteString"
	_line_mi.mesh = _line_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.62, 0.6, 0.55)
	_line_mi.material_override = m
	_line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line_mi)


func _make_glow() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Plankton"
	p.amount = 70
	p.lifetime = 2.6
	p.local_coords = false
	p.interpolate = false
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.08
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.03
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 1.0, 0.95, 1.0))
	g.set_color(1, Color(0.1, 0.45, 0.9, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.016, 0.016)
	var dot := GradientTexture2D.new()
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = dg
	var m := StandardMaterial3D.new()
	m.albedo_texture = dot
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	return p


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[R5_BAY, 10.0, 1.2], [R5_BAY, 20.0, -1.4], [R5_BAY, 32.0, 0.8],
		[R5_RACE, 6.0, -0.8], [R5_RACE, 18.0, 0.4], [R5_RACE, 30.0, 3.2], [R5_RACE, 40.0, -2.6],
		[R5_REEF, 10.0, -3.4], [R5_REEF, 22.0, -2.4], [R5_REEF, 14.0, 3.0], [R5_REEF, 26.0, 2.6],
		[R5_COVE, 6.0, 1.2], [R5_COVE, 16.0, -0.8], [R5_CAVE, 7.0, 0.3], [R5_HOUSE, 2.5, -0.6]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "c5star%d" % (i + 1))
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 11)
	debris.add_floater(Props.twig_mesh(), 0.05, 0.007, R5_BAY, R5_REEF, 0.002, Vector3(0.5, 0.5, 0.1))


func _life_spec() -> Array:
	return [["bay", "cove"], []]


# ------------------------------------------------------------- the line

func _hand() -> Vector3:
	if mira:
		return mira.to_global(Vector3(0.0, 0.42, 0.34))
	return KES5 + Vector3(0, 1.3, -2.2)


## The string laid along the stretches before a checkpoint, when the run
## starts there without having sailed them (a saved game).
func _laid_trail(cp: int) -> Array:
	var pts := PackedVector3Array()
	var length := 0.0
	pts.append(_hand())
	var last := _hand()
	var target: float = course.reaches[checkpoints[cp].idx].start_s + float(checkpoints[cp].s)
	var prog := course.reaches[R5_BAY].start_s + C5_START_S
	while prog < target:
		var p := _course_point_d(prog)
		length += last.distance_to(p)
		pts.append(p)
		last = p
		prog += 0.5
	return [pts, length * 1.08]


func _course_point_d(prog: float) -> Vector3:
	for i in course.reaches.size():
		var r: WaterCourse.Reach = course.reaches[i]
		if prog <= r.start_s + r.length:
			var s := prog - r.start_s
			return r.point(s, _route_d(i, s), 0.0)
	var last: WaterCourse.Reach = course.reaches[course.reaches.size() - 1]
	return last.point(last.length, 0.0)


func _line_left() -> float:
	return REEL - _trail_len


func _pay_out() -> void:
	if ctl.state != "float" or _hooked:
		return
	var p := Vector3(ctl.pos.x, SEA_Y, ctl.pos.z)
	if _trail.is_empty():
		_trail.append(_hand())
	var last := _trail[_trail.size() - 1]
	var dd := Vector2(p.x - last.x, p.z - last.z).length()
	if dd > 0.35:
		_trail.append(p)
		_trail_len += dd
	var left := _line_left()
	if state == "play" and not benchmark:
		if left < 60.0 and _line_warned < 1:
			_line_warned = 1
			hud.flash("Only %d m of string left on the reel — no more wandering!" % int(left), 3.0)
		elif left < 25.0 and _line_warned < 2:
			_line_warned = 2
			hud.flash("Mira's nearly at the end of the reel! %d m left" % int(left), 3.0)
	if left <= 0.0 and state == "play" and not ctl.invulnerable:
		hud.say("The reel's empty — the string goes tight and the boat stops dead. Mira winds it back to try a straighter way.", 4.5)
		ctl.state = "frozen"
		_respawn()


func _draw_line() -> void:
	_line_mesh.clear_surfaces()
	if _trail.size() < 1 or (_hooked and state == "end"):
		return
	var cp := cam.global_position if cam else Vector3.ZERO
	var fwd := -cam.global_transform.basis.z if cam else Vector3.FORWARD
	var pts := PackedVector3Array()
	pts.append(_hand())
	for i in range(1, _trail.size()):
		var q := _trail[i]
		var y := SEA_Y + 0.012
		if absf(q.x - cp.x) < 30.0 and absf(q.z - cp.z) < 30.0:
			y += Swell.at(q.x, q.z).x
		pts.append(Vector3(q.x, y, q.z))
	# up to the boat's stern, where the paperclip is hooked in
	pts.append(boat.global_transform * Vector3(0, 0.02, 0.09) if boat else ctl.pos)
	# segments by pairs, leaving out any that pass behind or right by the
	# camera (lines through the near plane rasterise badly on some GPUs)
	var n := 0
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b2 := pts[i]
		if (a - cp).dot(fwd) < 0.4 or (b2 - cp).dot(fwd) < 0.4:
			continue
		_line_mesh.surface_add_vertex(a)
		_line_mesh.surface_add_vertex(b2)
		n += 1
	if n == 0:
		_line_mesh.surface_add_vertex(pts[0])
		_line_mesh.surface_add_vertex(pts[0])
	_line_mesh.surface_end()


# ------------------------------------------------------------------ frame

func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	super(cp, reset_run, keep_pos)
	if not night:
		set_night(true)
	_hooked = false
	_lamp_fixed = false
	_whirl_t = 0.0
	if reset_run:
		_cp_trail.clear()
	if not keep_pos:
		_line_warned = 0
		var snap: Array = _cp_trail.get(cp, []) if cp > 0 else []
		if cp == 0:
			_trail = PackedVector3Array([_hand()])
			_trail_len = 0.0
		elif not snap.is_empty():
			_trail = (snap[0] as PackedVector3Array).duplicate()
			_trail_len = float(snap[1])
		else:
			var lt := _laid_trail(cp)
			_trail = lt[0]
			_trail_len = float(lt[1])
		_cp_trail[cp] = [_trail.duplicate(), _trail_len]
	_update_crayon_label()


func _on_reach_changed(idx: int) -> void:
	var before := _cp
	super(idx)
	if _cp != before:
		_cp_trail[_cp] = [_trail.duplicate(), _trail_len]


func _on_sank(reason: String) -> void:
	if reason == "whirlpool" and state == "play":
		hud.say("The whirlpool spun it round and round and pulled it under. Keep to the smooth water between them.", 4.0)
		audio.sfx_at("sfx_tear", ctl.pos, -4.0)
		_respawn()
		return
	super(reason)


func _physics_process(dt: float) -> void:
	super(dt)
	if state != "play" or ctl.where == null:
		return
	_pay_out()
	# the whirlpools spin the boat, and the eye takes it under
	var p := Vector2(ctl.pos.x, ctl.pos.z)
	var in_eye := false
	for w: Dictionary in _whirls:
		var off: Vector2 = p - w.c
		var k := 1.0 - off.length() / float(w.r)
		if k > 0.0 and ctl.state == "float":
			ctl.heading -= dt * 1.6 * k * k
			if off.length() < 0.32:
				in_eye = true
	if in_eye:
		_whirl_t += dt
		if _whirl_t > 1.4 and not ctl.invulnerable:
			_whirl_t = 0.0
			ctl.swallow("whirlpool")
	else:
		_whirl_t = maxf(_whirl_t - dt, 0.0)
	# the race throws spray over the bow
	if ctl.where.idx == R5_RACE and not ctl.invulnerable and ctl.state == "float":
		ctl.wet = minf(ctl.wet + 0.0015 * dt * float(ctl.model.soak), 1.0)


func _process(dt: float) -> void:
	super(dt)
	# the old lamp: flickering, dying, catching again
	if _lamp_light:
		var f := 1.0
		if _lamp_fixed:
			f = 1.5
		else:
			_flick_t -= dt
			if _flick_t <= 0.0:
				_flick_t = rng.randf_range(0.06, 0.7)
				_flick_v = 1.0 if rng.randf() < 0.55 else rng.randf_range(0.0, 0.3)
			f = _flick_v * 0.55
		_lamp_light.light_energy = lerpf(_lamp_light.light_energy, 6.0 * f, 1.0 - exp(-dt * 25.0))
		if _beam:
			_beam.visible = f > 0.2
	if _line_mesh and state != "menu" and state != "intro":
		_draw_line()
	elif _line_mesh:
		_line_mesh.clear_surfaces()
	# plankton glow wherever the hull disturbs the water
	if _glow and ctl:
		var gp := Vector3(ctl.pos.x, ctl.pos.y + 0.005, ctl.pos.z)
		if gp.distance_to(_glow.global_position) > 1.0:
			# a jump (a respawn): don't smear sparks along it
			_glow.global_position = gp
			_glow.restart()
		_glow.global_position = gp
		var sp := Vector2(ctl.vel.x, ctl.vel.z).length()
		_glow.emitting = (state == "play" or state == "outro") and ctl.state == "float" and sp > 0.05
		_glow.amount_ratio = clampf(sp * 1.6, 0.2, 1.0)
	if _box:
		var s3 := Swell.at(_box_pos.x, _box_pos.z)
		_box.position = _box_pos + Vector3(0, s3.x + sin(_t * 1.1) * 0.006, 0)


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
	_beat("bay", w.idx == R5_BAY and w.s > C5_START_S + 1.5, "Out into the dark. Every metre you sail, Mira pays out a metre of string. The reel won't last for ever: keep it straight.")
	_beat("home_light", w.idx == R5_BAY and w.s > 14.0, "Look back: the harbour light is flickering. Dark… light… dark. Old Nell is up there, coaxing it along.")
	_beat("glow", w.idx == R5_BAY and w.s > 26.0, "The water glows where the boat pushes it — tiny sea creatures, lighting up like sparks.")
	_beat("race", w.idx == R5_RACE and w.s > 1.0, "The tide race! The current runs across, the waves stand up, and there are whirlpools. Keep off the dark eyes.")
	_beat("whirl", w.idx == R5_RACE and w.s > 9.0, "A whirlpool — feel it pulling. Steer for the smooth water round it.")
	_beat("reef", w.idx == R5_REEF and w.s > 1.0, "The reef. Left: the Teeth — rocks, but the tide carries you through. Right: the Back Door — open water, open to the ocean swell.")
	_beat("teeth", w.idx == R5_REEF and w.d < -1.2 and w.s > 6.0, "The Teeth. Weave between them — the current's quick here.")
	_beat("backdoor", w.idx == R5_REEF and w.d > 1.2 and w.s > 4.0, "The Back Door. Quiet… a bit too quiet. Listen for the ocean.")
	_beat("cove", w.idx == R5_COVE and w.s > 2.0, "The island. Cliffs straight up, and right at the top, the old light — dark for fifty years.")
	_beat("birds", w.idx == R5_COVE and w.s > 12.0, "Seabirds asleep on the ledges. And there — a black hole in the cliff at the end of the cove. The sea cave.")
	_beat("cave", w.idx == R5_CAVE and w.s > 1.0, "Into the cave. Drips, echoes, the string paying out behind into the dark.")
	_beat("house", w.idx == R5_HOUSE and w.s > 0.5, "The old boathouse! Moonlight through the roof… and there, on its float, a wooden box.")
	if not _hooked and state == "play" and w.idx == R5_HOUSE and (w.s > BOX_S - 0.45 or Vector2(ctl.pos.x, ctl.pos.z).distance_to(_xz(_box_pos)) < 0.55):
		_begin_outro()


func in_tunnel() -> bool:
	if ctl == null or ctl.where == null:
		return false
	var w := ctl.where
	return (w.idx == R5_CAVE and w.s > CAVE5[0] and w.s < CAVE5[1]) or w.idx == R5_HOUSE


func _update_crayon_label() -> void:
	hud.crayon_label.text = "Stars  %d / %d     String  %d m" % [_star_count(), _star_total(), maxi(int(_line_left()), 0)]


func _on_went_over(_height: float) -> void:
	pass


func _on_landed(height: float) -> void:
	audio.sfx_at("sfx_splash_big" if height > 0.5 else "sfx_splash_small", ctl.pos, 0.0)


func _audio_zones() -> void:
	if state == "menu":
		return
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "bay"
	var v := {}
	match n:
		"bay":
			v = {"amb_sea": 0.8, "amb_wind": 0.35}
		"race":
			v = {"amb_sea": 1.0, "amb_wind": 0.5, "amb_waterfall": 0.45}
		"reef":
			v = {"amb_sea": 1.0, "amb_wind": 0.4, "amb_waterfall": 0.3}
		"cove":
			v = {"amb_sea": 0.6, "amb_wind": 0.2}
		"cave", "boathouse":
			v = {"amb_sea": 0.3, "amb_channel": 0.8}
	_set_beds(v)
	if state == "play" and not benchmark:
		audio.zone_music("lamp", 0.3)
	audio.echo(in_tunnel())


# ------------------------------------------------------------------ ending

## The box of glass in the boathouse, on its cork float.
func place_box(node: Node3D, at: Vector3) -> void:
	_box = node
	_box_pos = at


func _begin_outro() -> void:
	_rate_stretch(_cp)
	_hooked = true
	state = "outro"
	ctl.invulnerable = true
	ctl.state = "frozen"
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	if benchmark:
		print("  lamp: hooked the box with %d m of string to spare" % int(_line_left()))
	audio.play_music("music_home", 0.6)
	var hs: WaterCourse.Reach = course.reaches[R5_HOUSE]
	var bp := _box_pos
	cam.shot(bp + Vector3(1.3, 0.7, 1.9), bp + Vector3(0, 0.15, 0), 1.5, 45.0)
	hud.title("The glass!", "In the old boathouse", 3.5)
	hud.say("A wooden box on an old cork float, stencilled LAMP GLASS — SPARE. The paperclip on the end of the string catches its rope handle. Click.", 5.0)
	# the boat settles against the box
	var tw := create_tween()
	tw.tween_property(boat, "global_position", bp + Vector3(0, 0.2, 0.18), 1.2).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(5.2).timeout
	if state != "outro":
		return
	# far away on the Kestrel, Mira feels the tug; the string goes tight, and
	# the box comes out of the boathouse, out of the cave, into the moonlight
	var path: Array = []
	var cv: WaterCourse.Reach = course.reaches[R5_CAVE]
	var co: WaterCourse.Reach = course.reaches[R5_COVE]
	path.append(bp)
	path.append(hs.point(0.5, 0.0, 0.0))
	path.append(cv.point(cv.length - 0.5, 0.0, 0.0))
	path.append(cv.point(0.0, 0.0, 0.0))
	path.append(co.point(co.length - 3.0, 0.0, 0.0))
	path.append(co.point(co.length - 9.0, 0.2, 0.0))
	var mouth := cv.point(0.0, 0.0, 0.0)
	cam.shot(co.point(co.length - 11.0, 1.4, 1.2), mouth + Vector3(0, 0.6, 0), 2.0, 48.0)
	hud.say("Far out on the Kestrel, Mira feels the string twitch. \"Got it! Papa — pull, gently!\"", 5.0)
	var mv := create_tween()
	mv.tween_method(func(t: float) -> void:
		var q := _along(path, t)
		_box_pos = q
		boat.global_position = q + Vector3(0, 0.26, 0.05), 0.0, 1.0, 9.0)
	await get_tree().create_timer(9.2).timeout
	if state != "outro":
		return
	# home: Nell fits the glass, and the great lamp burns steady
	_lamp_fixed = true
	var lh := LIGHT2 + Vector3(0, 11.0, 0)
	cam.shot(KES5 + Vector3(7.0, 1.6, -12.0), lh, 2.5, 50.0)
	hud.say("By midnight the box is aboard, and by one o'clock Old Nell has the new glass in. The great lamp blazes, and the beam swings out steady over the bay.", 6.0)
	await get_tree().create_timer(6.5).timeout
	if state != "outro":
		return
	cam.shot(KES5 + Vector3(2.5, 1.6, -4.0), KES5 + Vector3(0, 1.2, 0), 2.0, 42.0)
	hud.say("Mira holds the paper boat up to the light. It's soft as a tissue now, and it smells of the sea. \"You did it,\" she says. \"You fetched the light.\"", 5.5)
	await get_tree().create_timer(6.0).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best: float = SaveGame.get_value("record", "best_time_5", 0.0)
	var new_best := best <= 0.0 or play_time < best
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_time_5", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 5), false)
	SaveGame.set_value("record", "stars_best_5", maxi(int(SaveGame.get_value("record", "stars_best_5", 0)), _star_count()))
	hud.show_end("The lamp is lit!%s\n\nTime  %d:%02d     Paper  %d%%     String to spare  %d m     Lucky stars  %d / %d\n\n%s\n\n%s" % [
		"  (best time)" if new_best else "", mins, secs, int((1.0 - ctl.wet) * 100.0), maxi(int(_line_left()), 0), _star_count(), _star_total(), _bank_run(), EPILOGUE])
	if benchmark:
		_show_bench()


## A point t (0..1) of the way along a polyline.
func _along(pts: Array, t: float) -> Vector3:
	var total := 0.0
	for i in range(1, pts.size()):
		total += (pts[i] as Vector3).distance_to(pts[i - 1])
	var want := clampf(t, 0.0, 1.0) * total
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var b2: Vector3 = pts[i]
		var l := a.distance_to(b2)
		if want <= l and l > 0.0:
			return a.lerp(b2, want / l)
		want -= l
	return pts[pts.size() - 1]
