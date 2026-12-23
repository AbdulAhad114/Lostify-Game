class_name Chapter3
extends Chapter2
## Chapter 3 — Homecoming.
## Halfway home the fog comes down, thick as wool. The Kestrel's compass has
## been swinging since the storm and Papa can't see his own bow. So he sets
## Mira's paper boat back on the water: the ebb runs out of the lagoon
## and down the forest canal, the flood tide runs into the harbour, and he
## follows its yellow all the way.
##
## The new idea: you lead. The Kestrel follows your wake a few lengths
## behind, and she is a fishing boat, not a paper one. A gap between two
## rocks that the paper slips through will hole her. Three strikes and she
## is in trouble (back to the checkpoint). Kelp beds slow you both. Nell's
## foghorn and the bell buoy tell you where the harbour mouth is. Inside the
## breakwater the fog thins, and Mira is waiting at the slipway.

const C3_START_S := 8.0
## The stretches: up in the ice, through the forest canal, then the old
## fog-bound way home along the coast.
const W_LAGOON := 0
const W_OUTLET := 1
const W_CANAL := 2
const W_POND := 3
const W_WOODS := 4
const W_BASIN := 5
const W_FOG := 6
const W_SKERRY := 7
const W_KELP := 8
const W_MOUTH := 9
const W_HARB := 10
const W_SLIP := 11
## The iceberg rows splitting the lagoon (s, d, size, tabular): the wide
## lane to their left takes the Kestrel; the crack between the rows takes
## only paper.
const BERG_ROWS := [[12.0, 0.0, 1.2, false], [15.5, 0.1, 1.2, true], [19.0, -0.1, 1.25, false], [22.5, 0.0, 1.2, true], [26.0, 0.1, 1.15, false],
	[12.5, 4.1, 1.1, true], [16.0, 4.2, 1.1, false], [19.5, 4.0, 1.15, true], [23.0, 4.1, 1.1, false], [26.5, 4.2, 1.05, true]]
const CRACK_D := 2.1
## Ice floes drifting down the outlet (s, d, radius).
const FLOES := [[8.0, 1.5, 0.5], [13.0, -1.3, 0.55], [20.0, 0.9, 0.5], [27.0, -1.6, 0.5], [31.0, 1.8, 0.45]]
const GAP := 6.5                 # how far astern Papa keeps
const K_HALF := 1.3              # half the Kestrel's beam, plus a little
const K_MAX_HITS := 3
const FOGHORN_EVERY := 14.0
const HORN := Vector3(-4.6, 12.0, -36.5)

var k_hits := 0                  # strikes on the Kestrel's hull this stretch
var k_total := 0                 # and over the whole run
var _trail := PackedVector2Array()     # the paper boat's wake
var _trail_len := PackedFloat32Array() # distance along it
var _k_s := 0.0                  # the Kestrel's distance along the wake
var _k_pos := Vector2.ZERO
var _k_dir := Vector2(0, -1)
var _k_speed := 0.0
var _k_stop := 0.0               # she stops here, inside the harbour mouth
var _k_cool := 0.0               # after a strike
var _k_wait := 0.0
var _kelp: Array = []            # [{c: Vector2, r: float}]
var _kelp_mat: ShaderMaterial
var _search: SpotLight3D
var _horn_t := 4.0
var _bell_t := 2.0
var _bell_pos := Vector3.ZERO
var _fog_target := 0.07
var leading := true              # false once the Kestrel has stopped
var snow: GPUParticles3D
var _floes: Array = []           # [{node, s, d, r, ph}] ice drifting down the outlet


func _init() -> void:
	number = 3
	title_text = "Chapter 3 — Homecoming"
	checkpoints = [
		{"idx": W_LAGOON, "s": C3_START_S, "name": "The glacier lagoon"},
		{"idx": W_OUTLET, "s": 0.4, "name": "Black sand"},
		{"idx": W_CANAL, "s": 0.4, "name": "The forest canal"},
		{"idx": W_BASIN, "s": 0.4, "name": "The canal mouth"},
		{"idx": W_FOG, "s": 0.4, "name": "The fog bank"},
		{"idx": W_SKERRY, "s": 0.4, "name": "The Skerries"},
		{"idx": W_KELP, "s": 0.4, "name": "The kelp"},
		{"idx": W_MOUTH, "s": 0.4, "name": "The harbour mouth"},
	]
	pars = [70, 65, 150, 85, 50, 75, 61, 101]
	cp_beats = {1: ["ice", "follow", "bergs", "crack"], 2: ["sand", "basalt", "icecave"], 3: ["canal", "tunnel", "pond", "backwater", "woods"],
		4: ["basin"], 5: ["fog", "horn"], 6: ["skerries", "narrow"], 7: ["kelp"]}
	# the autopilot keeps to the Kestrel's gaps and the clear water between
	# the kelp
	_route = [
		# the wide lane round the bergs, keeping Papa clear of them
		[W_LAGOON, 0.0, 9.0, -1.0], [W_LAGOON, 9.0, 29.0, -2.9], [W_LAGOON, 29.0, 50.0, -0.6],
		[W_OUTLET, 0.0, 10.5, -0.5], [W_OUTLET, 10.5, 16.5, 0.9], [W_OUTLET, 16.5, 23.5, -1.0], [W_OUTLET, 23.5, 29.0, 0.5], [W_OUTLET, 29.0, 40.0, -0.4],
		[W_CANAL, 0.0, 30.0, 0.0], [W_POND, 0.0, 30.0, -2.6], [W_WOODS, 0.0, 30.0, 0.0], [W_BASIN, 0.0, 40.0, 0.0],
		[W_FOG, 0.0, 30.0, 0.0],
		[W_SKERRY, 0.0, 6.0, SKERRY_ROWS[0][1]], [W_SKERRY, 6.0, 13.5, SKERRY_ROWS[1][1]],
		[W_SKERRY, 13.5, 21.0, SKERRY_ROWS[2][1]], [W_SKERRY, 21.0, 28.5, SKERRY_ROWS[3][1]], [W_SKERRY, 28.5, 40.0, 0.0],
		[W_KELP, 0.0, 5.0, -1.3], [W_KELP, 5.0, 9.0, 1.4], [W_KELP, 9.0, 13.0, -1.4], [W_KELP, 13.0, 30.0, 1.2],
		[W_MOUTH, 0.0, 30.0, 0.0], [W_HARB, 0.0, 30.0, 0.0], [W_SLIP, 0.0, 30.0, 0.0],
	]


## The Skerries: rows of rocks across the way, each with one gap the
## Kestrel can take (s along the reach, centre of the wide gap, its width).
const SKERRY_ROWS := [[4.0, -1.6, 3.6], [11.5, 1.2, 3.5], [19.0, -1.0, 3.4], [26.5, 1.4, 3.4]]
## Kelp beds on the kelp reach: s, d, radius.
const KELP_BEDS := [[3.0, 1.5, 1.6], [7.0, -1.8, 1.5], [11.0, 1.3, 1.6], [15.0, -1.0, 1.4], [5.0, 3.6, 1.2], [13.5, -3.4, 1.2]]


func _build_systems() -> void:
	super()
	# no rain, but the fog is wet: the paper takes it in slowly
	weather.cycle = [["clearing", 999.0]]
	if weather.kind == "changing":
		weather.set_kind("changing")
	ctl.rain_scale = 0.25
	ctl.air_dry = 0.0
	audio.add_bed("amb_engine")
	for bed: String in ["amb_ice", "amb_birds", "amb_brook", "amb_wind"]:
		audio.add_bed(bed)


func _make_intro() -> Ch1Intro:
	return Ch3Intro.new()


func start_pos() -> Vector3:
	return course.reaches[W_LAGOON].point(C3_START_S, 0.0)


# ------------------------------------------------------------------ course

func _build_course() -> void:
	var c := course
	# the glacier lagoon: bergs calved from the ice, the ebb running out
	var lg := c.add("lagoon", Vector2(20, -302), Vector2(27, -262), SEA_Y, SEA_Y, 4.6, 0.3)
	# the outlet: the glacier river across black sand to the coast
	var ol := c.add("outlet", Vector2(27, -262), Vector2(36, -228), SEA_Y, SEA_Y, 3.4, 0.42)
	# the old ship canal through the forest, a pond with an island halfway
	var cn := c.add("canal3", Vector2(36, -228), Vector2(37, -210), SEA_Y, SEA_Y, 3.0, 0.3)
	var pd := c.add("pond", Vector2(37, -210), Vector2(38, -184), SEA_Y, SEA_Y, 4.2, 0.26)
	var wd := c.add("woods", Vector2(38, -184), Vector2(36, -156), SEA_Y, SEA_Y, 3.0, 0.3)
	# the canal's mouth, opening out to the sea
	var bs := c.add("basin", Vector2(36, -156), Vector2(34, -118), SEA_Y, SEA_Y, 3.0, 0.3)
	bs.half_w_end = 3.6
	for r: WaterCourse.Reach in [lg, ol, cn, pd, wd, bs]:
		r.open = true
		r.cam_scale = 2.2
		r.wind = 0.5
		r.eddy = 0.6
	lg.cam_scale = 2.6
	for r: WaterCourse.Reach in [cn, pd, wd]:
		r.wind = 0.2
		r.eddy = 0.3
	# the tunnels: keep the camera under their vaults
	ol.ceiling = 5.0
	cn.ceiling = 5.0
	# out at sea, in the fog, the flood tide setting towards the harbour
	var fog := c.add("fog", Vector2(34, -118), Vector2(28, -92), SEA_Y, SEA_Y, 3.0, 0.34)
	# the Skerries: a reef of low rocks Papa knows by heart, and can't see
	var sk := c.add("skerries", Vector2(28, -92), Vector2(20, -63), SEA_Y, SEA_Y, 4.6, 0.3)
	# kelp beds in the lee of the reef
	var kp := c.add("kelp", Vector2(20, -63), Vector2(11, -48), SEA_Y, SEA_Y, 3.3, 0.3)
	# the harbour mouth: the bell buoy, the lighthouse, the breakwater end
	var mo := c.add("mouth3", Vector2(11, -48), Vector2(3, -35), SEA_Y, SEA_Y, 2.6, 0.36)
	# inside the breakwater: the fog thins
	var hb := c.add("harbour3", Vector2(3, -35), Vector2(0.3, -22), SEA_Y, SEA_Y, 1.6, 0.32)
	# up the harbour to the slipway, where Mira is waiting
	var sl := c.add("slip3", Vector2(0.3, -22), Vector2(0, -0.9), SEA_Y, SEA_Y, 1.3, 0.3)
	for r: WaterCourse.Reach in [fog, sk, kp, mo]:
		r.open = true
		r.cam_scale = 2.4
		r.wind = 0.5
		r.eddy = 1.0
	sk.cam_scale = 2.6
	for r: WaterCourse.Reach in [hb, sl]:
		r.open = true
		r.cam_scale = 2.0
		r.cam_left = 1.2
		r.cam_right = 2.5
		r.bank = 1.0
		r.wind = 0.4
		r.eddy = 0.6
	for r: WaterCourse.Reach in c.reaches:
		r.rain = 1.0
	_k_stop = hb.start_s + 3.0


func _swell_for(idx: int) -> Vector2:
	match idx:
		W_LAGOON: return Vector2(0.006, 1.6)
		W_OUTLET: return Vector2(0.004, 1.4)
		W_CANAL, W_POND, W_WOODS: return Vector2(0.0, 1.4)
		W_BASIN: return Vector2(0.014, 1.8)
		W_FOG: return Vector2(0.04, 2.4)
		W_SKERRY: return Vector2(0.035, 2.2)
		W_KELP: return Vector2(0.026, 1.9)
		W_MOUTH: return Vector2(0.022, 1.8)
		W_HARB: return Vector2(0.008, 1.5)
		_: return Vector2(0.005, 1.4)


# ------------------------------------------------------------- environment

func _build_environment() -> void:
	super()
	# sea fog: white, close, hiding the sky and the horizon
	_base_fog = 0.16
	# the ice and the forest under an open sky; at the coast the fog takes
	# the sky over (fog_sky_affect rises with it)
	if _sky_mat:
		_sky_mat.set_shader_parameter("sky_a", Mats.tex("res://assets/hdri/ice.hdr"))
		_sky_mat.set_shader_parameter("sky_b", Mats.tex("res://assets/hdri/forest.hdr"))
		_sky_mat.set_shader_parameter("mix_k", 0.0)
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_density = _base_fog
	env.fog_light_color = Color(0.74, 0.76, 0.77)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.12
	env.fog_sky_affect = 1.0
	env.fog_aerial_perspective = 0.3
	env.adjustment_saturation = 0.85
	_base_sun = 1.1
	sun.light_color = Color(0.95, 0.92, 0.86)


func _dawn_sun() -> void:
	# a white sun high behind the fog
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_color = Color(0.95, 0.92, 0.86)


func set_night(on: bool) -> void:
	super(on)
	if _beam and ctl and ctl.where:
		_beam.visible = ctl.where.idx >= W_MOUTH     # in fog it shows even by day, once you're near


func _menu_place() -> void:
	ctl.place(start_pos(), start_heading(), 0.08)


func _menu_audio() -> void:
	audio.play_music("music_ice", 0.5)
	_set_beds({"amb_ice": 0.7, "amb_wind": 0.3, "amb_engine": 0.25})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.05
	var p := start_pos()
	cam.shot(p + Vector3(4.0 + sin(a) * 1.5, 2.0, 4.0), p + Vector3(0, 1.2, 5.5), 0.0, 50.0)
	_place_kestrel_behind()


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
	Ch3Land.build(self, b, world)
	snow = IceKit.snowfall(self)
	# the glacier calves behind you: the wave funnels into the crack
	flood = Tsunami.new()
	flood.name = "CalvingWave"
	add_child(flood)
	flood.gap = 9.0
	flood.d_center = CRACK_D
	flood.setup(self, W_LAGOON, func(w: WaterCourse.Where) -> bool: return w.d > 1.25 and w.d < 3.4 and w.s > 11.0 and w.s < 28.0,
		11.5, 28.3, 1.0, 0.7, 2.6, "A crack like a gunshot — the glacier is CALVING! The wave is funnelling into the crack: go, go!")
	_build_skerries(world)
	_build_mouth(b, world)
	b.flush(world)
	_build_kestrel3()
	_build_water(world)
	_light_lighthouse()
	if _beam:
		_beam.visible = false
	for n in get_tree().get_nodes_in_group("lamp_light"):
		var l := n as Light3D
		l.set_meta("day_energy", l.light_energy)
		lamp_lights.append(l)


func _sea_patches() -> Array:
	return [[30.0, -60.0, 100.0, 160.0], [30.0, -222.0, 70.0, 164.0]]


## Ice floes on the outlet: they ride the current slowly and the Kestrel
## must steer round them too.
func _build_floes(parent: Node3D) -> void:
	var r: WaterCourse.Reach = course.reaches[W_OUTLET]
	for i in FLOES.size():
		var f: Array = FLOES[i]
		var mi := MeshInstance3D.new()
		mi.mesh = IceKit.floe_mesh(700 + i, float(f[2]))
		mi.name = "Floe"
		parent.add_child(mi)
		var p := r.point(f[0], f[1], 0.0)
		_floating.append({"node": mi, "pos": p + Vector3(0, -0.02, 0), "yaw": rng.randf() * TAU, "ph": rng.randf() * 10.0})
		colliders.circle(_xz(p), float(f[2]) * 0.95, 1.0, "rock")
	# brash ice: small lumps all over the lagoon
	var lg: WaterCourse.Reach = course.reaches[W_LAGOON]
	for k in 40:
		var s := rng.randf_range(0.0, lg.length)
		var d := rng.randf_range(-14.0, 14.0)
		if absf(d) < 5.5:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = IceKit.floe_mesh(760 + k % 6, rng.randf_range(0.12, 0.3))
		parent.add_child(mi)
		_floating.append({"node": mi, "pos": lg.point(s, d, -0.01), "yaw": rng.randf() * TAU, "ph": rng.randf() * 10.0})


## Where the journey has got to, for the sky: 0 the ice, 1 the forest.
func _c3_sky() -> float:
	if ctl == null or ctl.where == null:
		return 0.0
	var w := ctl.where
	var t := clampf(w.s / w.reach.length, 0.0, 1.0)
	match w.idx:
		W_LAGOON, W_OUTLET: return 0.0
		W_CANAL: return smoothstep(0.0, 1.0, t) * 0.6
		W_POND: return 0.6 + 0.4 * t
	return 1.0


func in_tunnel() -> bool:
	if ctl == null or ctl.where == null:
		return false
	var w := ctl.where
	return (w.idx == W_OUTLET and w.s > Ch3Land.OUTLET_CAVE[0] and w.s < Ch3Land.OUTLET_CAVE[1]) \
		or (w.idx == W_CANAL and w.s > Ch3Land.CANAL_TUNNEL[0] and w.s < Ch3Land.CANAL_TUNNEL[1])


func _harbour_marker() -> Vector3:
	var mo: WaterCourse.Reach = course.reaches[W_MOUTH]
	return mo.point(9.0, -(mo.hw(9.0) + 1.0), 0.0)


## The Skerries: each row of rocks has one gap wide enough for the Kestrel
## and some that only a paper boat could take. Big stacks loom beyond.
func _build_skerries(world: Node3D) -> void:
	var sk: WaterCourse.Reach = course.reaches[W_SKERRY]
	var edge := sk.hw(0.0) + 1.6
	for row: Array in SKERRY_ROWS:
		var s: float = row[0]
		var g0: float = float(row[1]) - float(row[2]) * 0.5
		var g1: float = float(row[1]) + float(row[2]) * 0.5
		# from the wide gap outwards on both sides, rock, narrow gap, rock...
		for side: float in [-1.0, 1.0]:
			var d: float = g0 if side < 0.0 else g1
			while absf(d) < edge:
				var sc := rng.randf_range(0.1, 0.135)
				var half := 3.4 * sc
				var rad := 2.2 * sc
				var span := 2.0 * (half + rad)
				var c := d + side * span * 0.5
				_skerry(world, sk, s + rng.randf_range(-0.6, 0.6), c, sc, half, rad)
				d += side * (span + rng.randf_range(0.45, 0.8))   # a paper boat's gap
		# a marker of weed and white water on the wide gap's edges, as Papa
		# would know them: two cans
	# stacks standing off the reef, dark in the fog
	for spec: Array in [[W_SKERRY, 8.0, -9.0, 0.5], [W_SKERRY, 21.0, 9.5, 0.6], [W_FOG, 12.0, -8.0, 0.45], [W_KELP, 6.0, 8.0, 0.5], [W_FOG, 22.0, 9.0, 0.4]]:
		var rr: WaterCourse.Reach = course.reaches[spec[0]]
		var st := Scans.place(world, "rock_moss_set_01", rr.point(spec[1], spec[2], 0.0), rng.randf() * TAU, spec[3], 0.2)
		st.name = "Stack"
	# low rocks along the reef's flanks, so nobody goes round it
	for k in 8:
		for side: float in [-1.0, 1.0]:
			var p := sk.point(2.0 + k * 3.6, side * (edge + 1.2 + rng.randf() * 1.5), 0.0)
			Scans.place(world, "coast_land_rocks_03", p, rng.randf() * TAU, rng.randf_range(0.14, 0.2), 0.4)
			colliders.circle(_xz(p), 0.7, 1.0, "rock")


func _skerry(world: Node3D, r: WaterCourse.Reach, s: float, d: float, sc: float, half: float, rad: float) -> void:
	var p := r.point(s, d, 0.0)
	# its long axis across the way, so the gaps between are true to the eye
	var ax := Vector2(r.right.x, r.right.y)
	var yaw := atan2(-ax.y, ax.x) + rng.randf_range(-0.15, 0.15)
	var n := Scans.place(world, "coast_land_rocks_03", p, yaw, sc, 0.38)
	n.name = "Skerry"
	n.scale.y *= 2.4      # stood up out of the water, so the rows read at sea level
	var a2 := Vector2(cos(yaw), -sin(yaw))
	colliders.capsule(_xz(p) - a2 * half, _xz(p) + a2 * half, rad, 1.0, "rock")
	# white water round its foot
	var foam := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0 * (half + rad) + 0.5, 2.0 * rad + 0.6)
	foam.mesh = pm
	foam.material_override = _foam_mat()
	foam.position = p + Vector3(0, 0.012, 0)
	foam.rotation.y = yaw
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(foam)


var _foam: ShaderMaterial
func _foam_mat() -> ShaderMaterial:
	if _foam:
		return _foam
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform vec4 swell = vec4(0.0, 2.0, 0.0, -1.0);
uniform float swell_t = 0.0;
varying vec2 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float a = swell.x;
	vec2 d = swell.zw;
	float k = 6.2832 / max(swell.y, 0.1);
	VERTEX.y += a * sin(k * dot(d, wp) - k * sqrt(9.81 / k) * swell_t);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float edge = 1.0 - smoothstep(0.55, 1.0, max(abs(q.x), abs(q.y)));
	float f = n2(wp * 9.0 + TIME * 0.6) * n2(wp * 3.0 - TIME * 0.3);
	ALBEDO = vec3(0.9, 0.93, 0.95);
	ALPHA = clamp(smoothstep(0.18, 0.5, f) * edge * 0.75, 0.0, 1.0);
}
"""
	_foam = ShaderMaterial.new()
	_foam.shader = sh
	return _foam


## The harbour mouth: the bell buoy that rings with the swell, a few pot
## floats, and wreckage the night left behind.
func _build_mouth(b: WorldBuilder, world: Node3D) -> void:
	var mo: WaterCourse.Reach = course.reaches[W_MOUTH]
	_bell_pos = mo.point(3.0, mo.hw(3.0) + 1.4, 0.0)
	var buoy := Node3D.new()
	world.add_child(buoy)
	var bm := Scans.make("ocean_buoy", 0.6)
	buoy.add_child(bm)
	bm.position.y = -0.35
	_floating.append({"node": buoy, "pos": _bell_pos, "yaw": 0.4, "ph": 1.0})
	colliders.circle(_xz(_bell_pos), 0.7, 1.0, "buoy")
	for k in 4:
		var rr: WaterCourse.Reach = course.reaches[[W_FOG, W_FOG, W_KELP, W_MOUTH][k]]
		var s := [8.0, 20.0, 9.0, 11.0][k] as float
		var side := [-1.0, 1.0, 1.0, 1.0][k] as float
		_pot_float(b, world, rr.point(s, side * (rr.hw(s) + 0.4), 0.0), s + k)
	# wreckage drifting in the fog: steer round it, and so must Papa
	var wreck := [[W_FOG, 9.0, 1.4, "wooden_crate_01", 0.5], [W_FOG, 16.0, -1.2, "Barrel_01", 0.35], [W_FOG, 24.0, 0.8, "cardboard_box_01", 0.6],
		[W_MOUTH, 7.0, -0.9, "plastic_crate_01", 0.7], [W_KELP, 17.0, -2.6, "wooden_crate_01", 0.45]]
	for w: Array in wreck:
		var rr: WaterCourse.Reach = course.reaches[w[0]]
		var p: Vector3 = rr.point(w[1], w[2], 0.0)
		var n := Scans.make(w[3])
		world.add_child(n)
		var bx := Scans.bounds(n)
		var sink: float = w[4]
		_floating.append({"node": n, "pos": p - Vector3(0, bx.position.y + bx.size.y * sink, 0), "yaw": rng.randf() * TAU, "ph": rng.randf() * 10.0})
		colliders.circle(_xz(p), maxf(bx.size.x, bx.size.z) * 0.5 + 0.03, 0.9, "wreck")
	# gulls sitting out the fog on the water and on the breakwater end
	var fr: WaterCourse.Reach = course.reaches[W_FOG]
	wildlife.add_gull(fr.point(14.0, -0.6, 0.02), 0.0, fr.point(30.0, 8.0, 6.0), 1.6, fr.point(13.0, -0.4, 0.0))
	var kr: WaterCourse.Reach = course.reaches[W_KELP]
	wildlife.add_gull(kr.point(10.0, 0.0, 0.02), 1.0, kr.point(20.0, -8.0, 6.0), 1.6, kr.point(9.0, 0.0, 0.0))


## The Kestrel, under way at slow ahead behind the paper boat: Papa forward
## at the rail, watching for a speck of yellow; her searchlight on it.
func _build_kestrel3() -> void:
	kestrel = make_kestrel()
	add_child(kestrel)
	papa = kestrel.get_node("Papa")
	papa.position = Vector3(0.55, 0.74, -1.9)
	papa.rotation.y = PI
	PersonKit.pose(papa, "stand")
	_search = SpotLight3D.new()
	_search.name = "Searchlight"
	_search.light_color = Color(1.0, 0.93, 0.8)
	_search.light_energy = 5.0
	_search.spot_range = 18.0
	_search.spot_angle = 9.0
	_search.spot_attenuation = 0.6
	_search.shadow_enabled = false
	kestrel.add_child(_search)
	_search.position = Vector3(-0.45, 2.34, 1.5)
	# navigation lights: red to port, green to starboard, white at the masthead
	for spec: Array in [[Vector3(-1.32, 1.12, -0.6), Color(1.0, 0.1, 0.05)], [Vector3(1.32, 1.12, -0.6), Color(0.1, 1.0, 0.3)], [Vector3(0, 4.15, -0.96), Color(1, 0.96, 0.85)]]:
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.1
		bulb.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = spec[1]
		m.emission_enabled = true
		m.emission = spec[1]
		m.emission_energy_multiplier = 4.0
		bulb.material_override = m
		bulb.position = spec[0]
		kestrel.add_child(bulb)
		var ol := OmniLight3D.new()
		ol.light_color = spec[1]
		ol.light_energy = 0.6
		ol.omni_range = 1.6
		ol.position = spec[0]
		kestrel.add_child(ol)
	var deck := OmniLight3D.new()
	deck.light_color = Color(1.0, 0.78, 0.5)
	deck.light_energy = 1.0
	deck.omni_range = 4.0
	deck.position = Vector3(0, 2.4, 1.0)
	kestrel.add_child(deck)


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	# lucky stars: the brave ones lie in the paper boat's gaps
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[W_LAGOON, 5.0, -0.6], [W_LAGOON, 15.0, CRACK_D], [W_LAGOON, 21.0, CRACK_D], [W_LAGOON, 31.0, 0.6],
		[W_OUTLET, 6.0, -1.0], [W_OUTLET, 17.5, 1.2], [W_OUTLET, 30.0, 0.5],
		[W_CANAL, 9.0, 1.6], [W_POND, 9.0, 3.4], [W_POND, 15.0, 3.5], [W_POND, 19.5, -3.2], [W_WOODS, 10.0, -1.5], [W_WOODS, 22.0, 1.4],
		[W_BASIN, 14.0, 0.4], [W_BASIN, 30.0, -1.4],
		[W_FOG, 7.0, 0.5], [W_FOG, 13.0, -0.8], [W_FOG, 20.0, 0.6], [W_SKERRY, 8.0, -1.2], [W_SKERRY, 15.0, 1.4], [W_SKERRY, 22.0, -0.8],
		[W_KELP, 3.0, -1.0], [W_KELP, 9.5, 0.6], [W_KELP, 15.5, 1.2], [W_MOUTH, 6.0, 0.4], [W_HARB, 6.0, 0.2], [W_SLIP, 10.0, -0.2]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "c3star%d" % (i + 1))
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 7)
	debris.add_floater(Props.twig_mesh(), 0.05, 0.007, W_CANAL, W_WOODS, 0.002, Vector3(0.5, 0.5, 0.1))
	debris.add_floater(Props.twig_mesh(), 0.05, 0.007, W_FOG, W_KELP, 0.002, Vector3(0.5, 0.5, 0.1))
	debris.add_floater(Props.bottle_mesh(), 0.1, 0.033, W_MOUTH, W_SLIP, 0.02)
	_build_floes(props)
	_build_kelp(props)


## Kelp beds: brown fronds lying on the surface, riding the swell. They drag
## at anything that goes through them.
func _build_kelp(parent: Node3D) -> void:
	var kr: WaterCourse.Reach = course.reaches[W_KELP]
	var k := MeshKit.new()
	var krng := RandomNumberGenerator.new()
	krng.seed = 303
	for bed: Array in KELP_BEDS:
		var c := kr.point(bed[0], bed[1], 0.0)
		var rad: float = bed[2]
		_kelp.append({"c": _xz(c), "r": rad})
		var n := int(rad * rad * 26.0)
		for i in n:
			var a := krng.randf() * TAU
			var rr := sqrt(krng.randf()) * rad * 0.9
			var root := c + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			var head := krng.randf() * TAU
			var L := krng.randf_range(0.5, 1.3)
			var w := krng.randf_range(0.035, 0.07)
			var col := Color(0.24, 0.19, 0.06).lerp(Color(0.33, 0.27, 0.08), krng.randf())
			var prev_l := Vector3.ZERO
			var prev_r := Vector3.ZERO
			var segs := 7
			for j in segs + 1:
				var t := float(j) / segs
				var hh := head + sin(t * 4.0 + i) * 0.5
				var p := root + Vector3(sin(hh), 0.0, cos(hh)) * L * t
				var side := Vector3(cos(hh), 0.0, -sin(hh)) * w * (0.4 + 0.6 * sin(t * PI * 0.95 + 0.15))
				var lft := p - side
				var rgt := p + side
				if j > 0:
					k.face([prev_l, prev_r, rgt, lft], Vector3.UP, col)
				prev_l = lft
				prev_r = rgt
			# the gas bladders along the stipe
			if i % 3 == 0:
				k.cylinder(root + Vector3(0, 0.0, 0), root + Vector3(0, 0.025, 0), 0.025, 6, col.lightened(0.15))
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 swell = vec4(0.0, 2.0, 0.0, -1.0);
uniform float swell_t = 0.0;
varying vec3 wp;
vec3 swell_at(vec2 p) {
	vec3 o = vec3(0.0);
	if (swell.x <= 0.0) return o;
	for (int i = 0; i < 2; i++) {
		float an = i == 0 ? 0.0 : 0.6;
		vec2 d = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * swell.zw;
		float L = i == 0 ? swell.y : swell.y * 0.63;
		float a = i == 0 ? swell.x : swell.x * 0.4;
		float k = 6.2832 / L;
		float c = sqrt(9.81 / k);
		float ph = k * dot(d, p) - k * c * swell_t;
		o.x += a * sin(ph);
	}
	return o;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell_at(wp.xz).x + 0.004 + sin(TIME * 1.3 + wp.x * 3.0) * 0.002;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 0.8;
	ROUGHNESS = 0.3;
	SPECULAR = 0.6;
	BACKLIGHT = vec3(0.12, 0.09, 0.02);
}
"""
	_kelp_mat = ShaderMaterial.new()
	_kelp_mat.shader = sh
	var mi := MeshInstance3D.new()
	mi.name = "Kelp"
	mi.mesh = k.build(_kelp_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ------------------------------------------------------------ the Kestrel

## Where a distance along the whole course lies on its centre line.
func _course_point(progress: float) -> Vector3:
	for r: WaterCourse.Reach in course.reaches:
		if progress <= r.start_s + r.length or r == course.reaches[course.reaches.size() - 1]:
			return r.point(clampf(progress - r.start_s, 0.0, r.length), 0.0)
	return Vector3.ZERO


## Put the Kestrel GAP astern of the paper boat, on the course centre line,
## and lay her a wake to follow from there.
func _place_kestrel_behind(gap := GAP) -> void:
	_trail.clear()
	_trail_len.clear()
	var w := course.locate(ctl.pos, ctl.hint)
	var prog: float = w.progress if w else 0.0
	var from := minf(prog - gap, _k_stop)
	var step := 0.4
	var t := from - 4.0
	while t < prog - 0.2:
		_trail_push(_xz(_course_point(t)))
		t += step
	_trail_push(_xz(ctl.pos))
	_k_s = _trail_find(from)
	_k_pos = _trail_at(_k_s)
	_k_dir = (_trail_at(_k_s + 1.0) - _trail_at(_k_s - 1.0)).normalized()
	_k_speed = 0.4
	_pose_kestrel(0.0)


func _trail_push(p: Vector2) -> void:
	if _trail.size() > 0:
		var d := _trail[_trail.size() - 1].distance_to(p)
		if d < 0.001:
			return
		_trail_len.append(_trail_len[_trail_len.size() - 1] + d)
	else:
		_trail_len.append(0.0)
	_trail.append(p)


func _trail_total() -> float:
	return _trail_len[_trail_len.size() - 1] if _trail_len.size() > 0 else 0.0


## Trail distance at which the centre-line progress `prog` was laid (the
## seeded part of the trail is laid along the centre line).
func _trail_find(prog: float) -> float:
	var target := _xz(_course_point(prog))
	var best := 0.0
	var bd := INF
	for i in _trail.size():
		var d := _trail[i].distance_to(target)
		if d < bd:
			bd = d
			best = _trail_len[i]
	return best


func _trail_at(s: float) -> Vector2:
	var n := _trail.size()
	if n == 0:
		return Vector2.ZERO
	if s <= 0.0 or n == 1:
		return _trail[0]
	var lo := 0
	var hi := n - 1
	if s >= _trail_len[hi]:
		return _trail[hi]
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if _trail_len[mid] <= s:
			lo = mid
		else:
			hi = mid
	var t := (s - _trail_len[lo]) / maxf(_trail_len[hi] - _trail_len[lo], 0.0001)
	return _trail[lo].lerp(_trail[hi], t)


## Rocks, buoys and wreckage near a point: what the Kestrel's hull can hit.
func _k_obstacles(p: Vector2, reach_r: float) -> Array:
	var out: Array = []
	for shp in colliders.shapes:
		if shp.tag != "rock" and shp.tag != "buoy":
			continue
		var c: Vector2 = Colliders.closest_on_segment(p, shp.a, shp.b)
		if p.distance_to(c) < reach_r + shp.r:
			out.append(shp)
	return out


func _step_kestrel(dt: float) -> void:
	if kestrel == null or _trail.size() < 2:
		return
	if state == "play":
		if _trail[_trail.size() - 1].distance_to(_xz(ctl.pos)) > 0.3:
			_trail_push(_xz(ctl.pos))
	var gap := _trail_total() - _k_s
	var kw := course.locate(Vector3(_k_pos.x, SEA_Y, _k_pos.y), -1)
	var kprog: float = kw.progress if kw else 0.0
	# slow ahead, keeping her distance; she stops just inside the mouth
	var want := clampf((gap - GAP) * 0.45, 0.0, 0.95)
	if kprog > _k_stop - 0.5:
		want = 0.0
		if leading and state == "play":
			leading = false
			_beat("moor", true, "Inside the breakwater, Papa throttles back. \"Go on — tell her I'm coming.\"")
	if _k_wait > 0.0:
		_k_wait -= dt
		want = 0.0
	if _in_kelp(_k_pos, 1.0):
		want *= 0.45
	_k_speed = lerpf(_k_speed, want, 1.0 - exp(-dt * 0.8))
	_k_s = minf(_k_s + _k_speed * dt, _trail_total())
	# her course: the wake, eased round anything close
	var q := _trail_at(_k_s)
	var ahead := (_trail_at(_k_s + 2.6) - _trail_at(_k_s - 2.4))
	if ahead.length() > 0.05:
		_k_dir = _k_dir.lerp(ahead.normalized(), 1.0 - exp(-dt * 1.2)).normalized()
	for it in 3:
		for shp in _k_obstacles(q, K_HALF + 0.6):
			var c: Vector2 = Colliders.closest_on_segment(q, shp.a, shp.b)
			var off := q - c
			var dist := off.length()
			var need: float = K_HALF + 0.15 + shp.r
			if dist < need and dist > 0.0001:
				q += off / dist * (need - dist) * 0.5
	_k_pos = _k_pos.lerp(q, 1.0 - exp(-dt * 2.0))
	# does her hull touch anything? bow, middle and quarter
	_k_cool = maxf(_k_cool - dt, 0.0)
	if state == "play" and _k_cool <= 0.0:
		var worst := 0.0
		var hit_at := Vector2.ZERO
		var off := _k_pos - _trail_at(_k_s)
		for spec: Array in [[0.0, 1.25], [2.6, 0.8], [-2.4, 1.1]]:
			var hp: Vector2 = _trail_at(_k_s + float(spec[0])) + off
			for shp in _k_obstacles(hp, float(spec[1])):
				var c: Vector2 = Colliders.closest_on_segment(hp, shp.a, shp.b)
				var pen: float = float(spec[1]) + shp.r - hp.distance_to(c)
				if pen > worst:
					worst = pen
					hit_at = c
		if worst > 0.32:
			_kestrel_struck(hit_at)
	_pose_kestrel(dt)


func _pose_kestrel(_dt: float) -> void:
	var s3 := Swell.at(_k_pos.x, _k_pos.y)
	var s_bow := Swell.at(_k_pos.x + _k_dir.x * 3.0, _k_pos.y + _k_dir.y * 3.0)
	var s_st := Swell.at(_k_pos.x - _k_dir.x * 3.0, _k_pos.y - _k_dir.y * 3.0)
	kestrel.position = Vector3(_k_pos.x, SEA_Y + s3.x * 0.8 - 0.02, _k_pos.y)
	# bow along -z: yaw so that -z points along her heading
	var yaw := atan2(-_k_dir.x, -_k_dir.y)
	var pitch := atan2(s_bow.x - s_st.x, 6.0) * 0.8
	var roll := sin(_t * 0.9) * 0.025 + s3.y * 0.3
	kestrel.rotation = Vector3(pitch, yaw, roll)
	if _search and state in ["play", "menu"]:
		var tgt := ctl.pos + Vector3(0, 0.05, 0)
		if _search.global_position.distance_to(tgt) > 0.5:
			_search.look_at(tgt, Vector3.UP)


func _kestrel_struck(at: Vector2) -> void:
	k_hits += 1
	k_total += 1
	_k_cool = 4.0
	_k_wait = 1.4
	_k_speed *= 0.2
	var p3 := Vector3(at.x, SEA_Y, at.y)
	audio.sfx_at("sfx_bump", p3, 6.0, 6.0)
	audio.sfx_at("sfx_splash_big", p3, -2.0, 6.0)
	cam.shake = maxf(cam.shake, 0.5)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(120)
	_update_crayon_label()
	if autotest:
		print("  KESTREL STRUCK at %.1f m (%d)" % [ctl.where.progress if ctl.where else 0.0, k_hits])
	if k_hits >= K_MAX_HITS:
		if autotest:
			print("AUTOTEST FAIL: the Kestrel was holed at %.1f m" % (ctl.where.progress if ctl.where else 0.0))
			get_tree().quit(1)
			return
		hud.say("A long grinding crunch. The Kestrel is holed — Papa has to stop and bail. Find him a wider way.", 4.5)
		_respawn()
		return
	var lines := ["CRUNCH. The Kestrel's keel on rock. A paper boat fits where a fishing boat can't — find Papa a wider gap.",
		"Another scrape. Papa shouts into the fog — keep him in deep water.",]
	if not benchmark:
		hud.say(lines[mini(k_hits - 1, lines.size() - 1)], 4.5)


func _in_kelp(p: Vector2, pad := 0.0) -> bool:
	for k: Dictionary in _kelp:
		if p.distance_to(k.c) < float(k.r) + pad:
			return true
	return false


# ----------------------------------------------------------------- flow

func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	super(cp, reset_run, keep_pos)
	if reset_run:
		k_total = 0
	# Papa bails and patches whenever he gets the chance
	k_hits = 0
	leading = true
	_k_wait = 0.0
	_k_cool = 2.0
	_horn_t = 3.0
	_fog_target = _fog_for(course.reaches[checkpoints[cp].idx].name, 0.0)
	env.fog_density = _fog_target
	if not keep_pos or _trail.size() < 2:
		_place_kestrel_behind()
	_update_crayon_label()


func _on_reach_changed(idx: int) -> void:
	var before := _cp
	super(idx)
	if _cp != before and k_hits > 0:
		k_hits = 0
		_update_crayon_label()
		if not benchmark:
			hud.say("In clear water Papa stuffs a rag in the leak and bails. The Kestrel will do.", 3.5)


func _fog_for(reach_name: String, t := 1.0) -> float:
	match reach_name:
		"lagoon": return 0.004
		"outlet": return 0.006
		"canal3", "pond": return 0.009
		"woods": return 0.013
		"basin": return lerpf(0.02, 0.11, smoothstep(0.2, 1.0, t))
		"mouth3": return 0.1
		"harbour3": return 0.05
		"slip3": return 0.025
	return _base_fog


func _process(dt: float) -> void:
	# the weather code eases the fog towards _base_fog: here that's whatever
	# this stretch wants (clear in the ice, thick at sea)
	_base_fog = _fog_target
	super(dt)
	# sea fog is its own weather: it sits close whatever the rain does
	if state in ["play", "menu", "intro", "outro"]:
		env.fog_density = lerpf(env.fog_density, _fog_target, 1.0 - exp(-dt * (0.15 if state == "outro" else 0.3)))
	# the fog hides the sky as it thickens
	env.fog_sky_affect = clampf((env.fog_density - 0.012) / 0.07, 0.12, 1.0)
	if _sky_mat and state != "menu":
		_sky_mat.set_shader_parameter("mix_k", _c3_sky())
	# snow falls over the ice, round the camera
	if snow:
		var in_ice := ctl != null and ctl.where != null and ctl.where.idx <= W_CANAL and (ctl.where.idx < W_CANAL or ctl.where.s < 8.0)
		if state == "menu":
			in_ice = true
		snow.emitting = in_ice and not night
		snow.global_position = cam.global_position + Vector3(0, 5.0, 0)


func _physics_process(dt: float) -> void:
	super(dt)
	if state == "play" and kestrel:
		_step_kestrel(dt)
	if _kelp_mat:
		_kelp_mat.set_shader_parameter("swell", Vector4(Swell.amp, Swell.length, Swell.dir.x, Swell.dir.y))
		_kelp_mat.set_shader_parameter("swell_t", Swell.t)
	if _foam:
		_foam.set_shader_parameter("swell", Vector4(Swell.amp, Swell.length, Swell.dir.x, Swell.dir.y))
		_foam.set_shader_parameter("swell_t", Swell.t)
	# kelp drags at the paper boat
	if state == "play" and _in_kelp(_xz(ctl.pos)):
		ctl.ext_accel += -ctl.vel * 2.6
		if not _beats_done.has("kelp_in"):
			_beat("kelp_in", true, "Kelp! It wraps round the hull and holds on — keep to the clear water.")


func _check_world_events(dt: float) -> void:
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
	# the fog is wet: paper takes it in, slowly; so does the snow
	if not ctl.invulnerable:
		if w.idx >= W_FOG and w.idx <= W_MOUTH:
			ctl.wet = minf(ctl.wet + 0.0011 * dt, 1.0)
	# the tunnels are dry: the paper gets a rest
	ctl.sheltered = in_tunnel()
	_beat("icecave", w.idx == W_OUTLET and ctl.sheltered, "Under the glacier! The ice glows blue all round, dripping. Out of the snow for a moment.")
	_beat("tunnel", w.idx == W_CANAL and ctl.sheltered, "A canal tunnel, lamps along the towpath. Papa's engine booms off the bricks.")
	# the fog comes in at the coast, and thins as the harbour opens up
	_fog_target = _fog_for(w.reach.name, clampf(w.s / w.reach.length, 0.0, 1.0))
	if _beam:
		_beam.visible = w.idx >= W_MOUTH
	# Nell's foghorn, and the bell buoy
	_horn_t -= dt
	if _horn_t <= 0.0:
		_horn_t = FOGHORN_EVERY
		audio.sfx_at("sfx_foghorn", HORN, 10.0, 30.0)
	_bell_t -= dt
	if _bell_t <= 0.0:
		_bell_t = 4.5 + rng.randf() * 3.0
		audio.sfx_at("sfx_bell", _bell_pos + Vector3(0, 1.2, 0), 2.0, 8.0)
	_beat("ice", w.idx == W_LAGOON and w.s > C3_START_S + 0.5, "Ice everywhere — blue and white, creaking. Papa's voice behind me: \"I'll follow your yellow.\"")
	_beat("follow", w.idx == W_LAGOON and w.s > C3_START_S + 3.5, "He goes where I go — wherever I go. So I'd better go where a fishing boat fits.")
	_beat("bergs", w.idx == W_LAGOON and w.s > 9.0, "The bergs split the lagoon. Wide water on the left for the Kestrel… and a crack between them, just my size.")
	_beat("crack", w.idx == W_LAGOON and w.s > 12.0 and w.d > 1.3 and w.d < 3.2, "Into the crack! Walls of blue ice either side. Papa can't follow me here — he'll have to stop.")
	_beat("sand", w.idx == W_OUTLET and w.s > 1.0, "The lagoon runs out to sea across black sand. Floes are riding the current — steer us both round them.")
	_beat("basalt", w.idx == W_OUTLET and w.s > 13.0, "Stone columns on the bank, all six-sided, like a giant's pencils.")
	_beat("canal", w.idx == W_CANAL and w.s > 1.0, "An old ship canal, cut straight through the forest. The snow thins out under the trees.")
	_beat("pond", w.idx == W_POND and w.s > 1.0, "A pond with an island in it. The open water's on the left — the right is a narrow backwater.")
	_beat("backwater", w.idx == W_POND and w.s > 5.0 and w.d > 2.0, "The backwater: roots and stones. Fine for paper, not for a keel — Papa must go round.")
	_beat("woods", w.idx == W_WOODS and w.s > 2.0, "Green forest now. Birds, and the smell of pine. Somewhere ahead is the sea.")
	_beat("basin", w.idx == W_BASIN and w.s > 6.0, "The canal mouth. Out there the sea is white with fog…")
	_beat("fog", w.idx == W_FOG and w.s > 1.0, "The fog. Thick as wool. Papa's searchlight finds me again — \"Keep me off the rocks.\"")
	_beat("horn", w.idx == W_FOG and w.s > 14.0, "Far off, a deep note: Nell's foghorn. Home is that way.")
	_beat("skerries", w.idx == W_SKERRY and w.s > 0.8, "The Skerries. Rocks in rows, white water between. One gap in each row is wide enough for the Kestrel.")
	_beat("kelp", w.idx == W_KELP and w.s > 0.6, "Kelp beds — they'd tangle Papa's propeller. Thread the clear water.")
	_beat("bell", w.idx == W_MOUTH and w.s > 1.0, "The bell buoy! It rings with every swell. The harbour mouth is just past it.")
	_beat("light3", w.idx == W_MOUTH and w.s > 8.0, "And there — the lighthouse beam, sweeping through the fog. Nell is still up there.")
	_beat("inside", w.idx == W_HARB and w.s > 3.0, "Inside the breakwater. The fog is thinning. I can see the town.")
	_beat("mira", w.idx == W_SLIP and w.s > 6.0, "Someone small in a yellow coat, at the bottom of the slipway…")
	if w.idx == W_SLIP and w.s > w.reach.length - 1.5 and state == "play":
		_begin_outro()
	# the engine: louder as she comes up astern
	var kd := Vector2(ctl.pos.x, ctl.pos.z).distance_to(_k_pos)
	audio.set_bed("amb_engine", clampf(1.4 - kd / 14.0, 0.0, 1.0) * (1.0 if _k_speed > 0.05 or state == "menu" else 0.35))
	# how far astern is she?
	if leading and state == "play":
		var gap := _trail_total() - _k_s
		if gap > GAP + 7.0:
			_beat("toofar", true, "Papa is falling behind in the fog. Ease off and let him catch up.")


func _update_crayon_label() -> void:
	var hull := ""
	for i in K_MAX_HITS:
		hull += "■" if i >= k_hits else "□"
	hud.crayon_label.text = "Stars  %d / %d     Kestrel  %s" % [_star_count(), _star_total(), hull]


func _audio_zones() -> void:
	if state == "menu":
		return
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "fog"
	var v := {"amb_sea": 1.0}
	var track := "fog"
	match n:
		"lagoon", "outlet":
			v = {"amb_ice": 0.9, "amb_sea": 0.25, "amb_wind": 0.4}
			track = "ice"
		"canal3", "pond", "woods":
			v = {"amb_birds": 0.8, "amb_brook": 0.15, "amb_wind": 0.15}
			track = "forest"
		"basin":
			v = {"amb_birds": 0.4, "amb_sea": 0.7}
			track = "forest"
		"harbour3", "slip3":
			v = {"amb_sea": 0.4, "amb_channel": 0.4}
		"mouth3":
			v = {"amb_sea": 0.9, "amb_waterfall": 0.15}
	v["amb_engine"] = audio.targets.get("amb_engine", 0.0)
	_set_beds(v)
	if state == "play" and not benchmark:
		audio.zone_music("home" if n == "harbour3" or n == "slip3" else track, 0.3)
	audio.echo(in_tunnel())
	env.fog_light_color = env.fog_light_color.lerp(Color(0.74, 0.76, 0.77) if not night else Color(0.08, 0.09, 0.1), 0.05)


# ------------------------------------------------------------------ ending

## Height of the slipway's concrete at z (it runs up from under the water).
func _slip_y(z: float) -> float:
	return -0.6 + (z + 1.5) * 2.0 / 5.5


## The slipway: Mira, the boat she made, and the Kestrel coming in out of
## the fog.
var mira: Node3D
var _nell3: Node3D

func _begin_outro() -> void:
	_rate_stretch(_cp)
	state = "outro"
	ctl.invulnerable = true
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	audio.play_music("music_home", 0.75)
	_fog_target = 0.006       # and the fog lifts
	var bp := ctl.pos
	# Mira crouches at the water's edge on the slipway; Nell behind her
	mira = PersonKit.make("mira")
	mira.name = "Mira"
	add_child(mira)
	mira.position = Vector3(bp.x + 0.05, 0.0, maxf(bp.z + 0.9, 0.25))
	mira.position.y = _slip_y(mira.position.z)
	mira.rotation.y = PI
	PersonKit.pose(mira, "kneel")
	_nell3 = BoatKit.keeper()
	add_child(_nell3)
	_nell3.position = Vector3(bp.x - 0.9, 0.0, mira.position.z + 1.8)
	_nell3.position.y = _slip_y(_nell3.position.z)
	_nell3.rotation.y = PI + 0.3
	PersonKit.pose(_nell3, "lantern")
	cam.shot(bp + Vector3(1.6, 0.7, -1.9), bp + Vector3(0, 0.45, 0.6), 2.0, 40.0)
	hud.say("Mira has been at the slipway since the foghorn started. She kneels at the water's edge.", 4.5)
	await get_tree().create_timer(4.6).timeout
	if state != "outro":
		return
	ctl.state = "frozen"
	var lift := create_tween()
	lift.tween_property(boat, "global_position", mira.global_position + Vector3(0, 0.75, -0.25), 2.0).set_trans(Tween.TRANS_SINE)
	hud.say("\"You came back.\" The paper is soft and grey with the sea. Inside, her own drawing, and under it, in Papa's pencil: \"I'M COMING.\"", 5.5)
	await get_tree().create_timer(5.6).timeout
	if state != "outro":
		return
	# the Kestrel comes up the harbour out of the last of the fog
	var k0 := kestrel.position
	var k1 := Vector3(0.2, SEA_Y, -6.5)
	var yaw1 := atan2(-(k1.x - k0.x), -(k1.z - k0.z))
	kestrel.rotation = Vector3(0, yaw1, 0)
	var tw := create_tween()
	tw.tween_property(kestrel, "position", k1, 9.0).set_trans(Tween.TRANS_SINE)
	audio.set_bed("amb_engine", 0.9)
	PersonKit.pose(papa, "wave")
	PersonKit.pose(mira, "stand")
	cam.shot(mira.global_position + Vector3(-0.6, 2.6, 2.6), k1 + Vector3(0, 1.2, 0), 3.0, 40.0)
	hud.say("A blue hull, a white wheelhouse, a man at the rail with one arm up. The Kestrel.", 5.0)
	await get_tree().create_timer(5.0).timeout
	if state != "outro":
		return
	PersonKit.pose(mira, "wave")
	# over her shoulder: Mira waving, the Kestrel coming alongside
	var mp := mira.global_position
	cam.shot(mp + Vector3(0.9, 1.3, 1.5), mp + Vector3(-0.2, 1.0, -5.0), 2.0, 45.0)
	hud.say("\"PAPA!\"", 3.0)
	await get_tree().create_timer(4.2).timeout
	if state != "outro":
		return
	audio.set_bed("amb_engine", 0.0)
	var lh := LIGHT2 + Vector3(0, 15.0, 0)
	cam.shot(Vector3(6.0, 3.5, 4.0), lh, 4.0, 45.0)
	hud.say("Up on the breakwater the lighthouse lamp goes out. The fog has lifted. Everyone is home.", 5.5)
	await get_tree().create_timer(6.0).timeout
	hud.fade_to(0.7, 1.5)
	await get_tree().create_timer(1.5).timeout
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best: float = SaveGame.get_value("record", "best_time_3", 0.0)
	var new_best := best <= 0.0 or play_time < best
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_time_3", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 3), false)
	SaveGame.set_value("record", "stars_best_3", maxi(int(SaveGame.get_value("record", "stars_best_3", 0)), _star_count()))
	var best_txt := "New best time!" if new_best else "Best  %d:%02d" % [int(best) / 60, int(best) % 60]
	var hull := "not a scratch" if k_total == 0 else "%d scrape%s" % [k_total, "" if k_total == 1 else "s"]
	hud.show_end("Home!\n\nTime  %d:%02d   (%s)     Paper  %d%%\nLucky stars  %d / %d     Kestrel: %s\n\n%s\n\nThat summer the whole harbour knows the story of the paper boat. Old Nell pins a poster on the lighthouse door: the Midsummer Regatta, toy boats only, reservoir to town.\nMira already knows which boat she'll enter.\n\nNext: Chapter 4 — The Regatta" % [mins, secs, best_txt, int((1.0 - ctl.wet) * 100.0), _star_count(), _star_total(), hull, _bank_run()])
	if benchmark:
		_show_bench()



func _life_spec() -> Array:
	return [["pond", "woods", "basin", "canal3"], ["lagoon", "pond", "basin", "skerries", "harbour3"]]
