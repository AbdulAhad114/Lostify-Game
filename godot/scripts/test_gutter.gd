extends Node3D
## Realism test scene: ten metres of a rainy street gutter at true scale,
## seen from a 12 cm paper boat. Everything is in metres.
##
## Run with `-- --shots=<dir>` to render a fixed set of screenshots and quit.

const WATER_Y := -0.03
const CURB_X := 0.40
const CURB_TOP := 0.15
const WALK_X := 0.585
const WALL_X := 2.6
const Z_NEAR := 4.0
const Z_FAR := -14.0
const OUTLET_Z := -4.0
const DRAIN_Z0 := -9.0
const DRAIN_Z1 := -9.6
const START := Vector3(0.27, WATER_Y, 1.2)

const FALLBACK := {
	"asphalt": Color(0.22, 0.22, 0.23), "concrete": Color(0.55, 0.54, 0.52),
	"curb": Color(0.62, 0.61, 0.58), "paver": Color(0.6, 0.58, 0.55),
	"brick": Color(0.5, 0.27, 0.2), "metal": Color(0.25, 0.2, 0.16),
	"soil": Color(0.18, 0.14, 0.1), "rock": Color(0.45, 0.43, 0.4),
}

var wet_shader: Shader = preload("res://shaders/wet_surface.gdshader")
var puddle_noise: NoiseTexture2D
var rng := RandomNumberGenerator.new()

var boat: PaperBoat
var water_mat: ShaderMaterial
var camera: Camera3D
var cam_attr: CameraAttributesPractical
var rain_rig: Node3D
var floaters: Array[Node3D] = []

var bpos := START
var bvel := Vector3.ZERO
var bhead := PI
var falling := 0.0
var t := 0.0

var cam_pos := Vector3.ZERO
var cam_yaw_off := 0.0
var cam_pitch := 0.24
var cam_dist := 0.3

var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
var look_id := -1
var look_last := Vector2.ZERO
var look_idle := 10.0

var hud: Label
var fade: ColorRect
var stick_ui: Control
var shots_dir := ""


func _ready() -> void:
	rng.seed = 42
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
	puddle_noise = _noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.012, 256, false, 3)
	_build_environment()
	_build_street()
	_build_curb()
	_build_sidewalk_and_wall()
	_build_outlet()
	_build_drain()
	_build_water()
	_scatter_props()
	boat = PaperBoat.new()
	add_child(boat)
	_build_camera()
	_build_rain()
	_build_ui()
	cam_pos = bpos + Vector3(0, 0.1, 0.3)
	if shots_dir != "":
		_run_shots()


# ----------------------------------------------------------------- helpers

func _noise_tex(kind: int, freq: float, size: int, normal: bool, seed_value: int, bump := 8.0) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = kind
	n.frequency = freq
	n.seed = seed_value
	n.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.noise = n
	tex.generate_mipmaps = true
	if normal:
		tex.as_normal_map = true
		tex.bump_strength = bump
	return tex


func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


## Photo-scanned material from assets/pbr/<key>/ with a rain-wet response.
func pbr(key: String, tile_m: float, opts := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = wet_shader
	var dir := "res://assets/pbr/%s/" % key
	var alb := _tex(dir + "diff.jpg")
	if alb:
		m.set_shader_parameter("albedo_tex", alb)
		m.set_shader_parameter("normal_tex", _tex(dir + "nor.jpg"))
		m.set_shader_parameter("arm_tex", _tex(dir + "arm.jpg"))
	else:
		m.set_shader_parameter("tint", FALLBACK.get(key, Color.GRAY))
		m.set_shader_parameter("rough_scale", 0.8)
	m.set_shader_parameter("tile_m", tile_m)
	m.set_shader_parameter("puddle_noise", puddle_noise)
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return m


func _add_mesh(mesh: Mesh, mat: Material = null, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat:
		mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func pan_y(x: float) -> float:
	return -0.015 - 0.05 * clampf(x / CURB_X, 0.0, 1.0)


static func road_y(x: float) -> float:
	return -0.015 + (-x) * 0.012


func surface_y(x: float, z: float) -> float:
	if x < 0.0:
		return road_y(x)
	if x < CURB_X:
		if z < DRAIN_Z0 and z > DRAIN_Z1:
			return -0.045
		return pan_y(x)
	return CURB_TOP


# ----------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr := _tex("res://assets/hdri/sky.hdr")
	if hdr:
		var psm := PanoramaSkyMaterial.new()
		psm.panorama = hdr
		psm.energy_multiplier = 1.0
		sky.sky_material = psm
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.5, 0.53, 0.56)
		proc.sky_horizon_color = Color(0.62, 0.64, 0.66)
		proc.ground_bottom_color = Color(0.2, 0.2, 0.2)
		proc.ground_horizon_color = Color(0.5, 0.52, 0.54)
		proc.sun_angle_max = 0.0
		sky.sky_material = proc
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.56, 0.6, 0.64)
	env.fog_density = 0.07
	env.fog_sky_affect = 0.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 35, 0)
	sun.light_energy = 0.55
	sun.light_color = Color(0.92, 0.95, 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 5.0
	add_child(sun)

	var probe := ReflectionProbe.new()
	probe.size = Vector3(5.5, 3.0, 16.0)
	probe.position = Vector3(0.6, 0.6, -4.0)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.max_distance = 30.0
	add_child(probe)


func _build_street() -> void:
	# road, sloping down to the gutter
	var k := MeshKit.new()
	k.face([Vector3(-7, road_y(-7), Z_FAR), Vector3(0, road_y(0), Z_FAR), Vector3(0, road_y(0), Z_NEAR), Vector3(-7, road_y(-7), Z_NEAR)], Vector3.UP)
	_add_mesh(k.build(), pbr("asphalt", 2.0, {"wetness": 0.75, "puddles": 0.6, "puddle_scale": 0.4}))
	# concrete gutter pan in cast sections with joints
	var pan := MeshKit.new()
	var z := Z_NEAR
	while z > Z_FAR:
		var z1 := maxf(z - 1.5, Z_FAR)
		var segs: Array = [[z, z1]]
		if z > DRAIN_Z1 and z1 < DRAIN_Z0:
			segs = [[z, DRAIN_Z0], [DRAIN_Z1, z1]]
		for sg: Array in segs:
			var a: float = sg[0]
			var b: float = sg[1]
			if a - b < 0.02:
				continue
			var tone := rng.randf_range(0.88, 1.04)
			var prof := PackedVector2Array([Vector2(0.0, pan_y(0.0)), Vector2(CURB_X, pan_y(CURB_X)), Vector2(CURB_X, -0.25), Vector2(0.0, -0.25)])
			pan.extrude(prof, a - 0.004, b + 0.004, Color(tone, tone, tone))
		z = z1
	_add_mesh(pan.build(), pbr("concrete", 1.5, {"wetness": 0.9}))
	# a far kerb and facade so the street feels enclosed
	var far := MeshKit.new()
	far.box(Vector3(-7.6, 0, Z_FAR), Vector3(-7.0, 0.15, Z_NEAR), Color(0.9, 0.9, 0.9))
	_add_mesh(far.build(), pbr("curb", 1.0, {"wetness": 0.7}))
	var fw := MeshKit.new()
	fw.box(Vector3(-9.0, 0.15, Z_FAR), Vector3(-8.6, 6.0, Z_NEAR + 2.0))
	_add_mesh(fw.build(), pbr("brick", 1.2, {"wetness": 0.6, "streaks": 1.0}))


var inlet_z := Vector2(INF, -INF)

func _build_curb() -> void:
	var k := MeshKit.new()
	# 1 m kerb stones; one special inlet stone sits over the drain
	var cuts: Array[float] = []
	var z := Z_NEAR
	while z > DRAIN_Z0 + 0.1 + 0.3:
		cuts.append(z)
		z -= 1.0
	cuts.append(DRAIN_Z0 + 0.1)
	z = DRAIN_Z1 - 0.1
	while z > Z_FAR:
		cuts.append(z)
		z -= 1.0
	cuts.append(Z_FAR)
	for i in cuts.size() - 1:
		var za := cuts[i]
		var zb := cuts[i + 1]
		if za - zb < 0.05:
			continue
		var dx := rng.randf_range(-0.002, 0.002)
		var dy := rng.randf_range(-0.003, 0.002)
		var tone := rng.randf_range(0.85, 1.05)
		var col := Color(tone, tone, tone * 0.98)
		var inlet := absf(za - (DRAIN_Z0 + 0.1)) < 1e-3
		var y0 := 0.075 if inlet else -0.08
		var prof := PackedVector2Array([
			Vector2(CURB_X + dx, y0), Vector2(CURB_X + dx, 0.134 + dy), Vector2(CURB_X + dx + 0.005, 0.146 + dy),
			Vector2(CURB_X + dx + 0.016, CURB_TOP + dy), Vector2(WALK_X, CURB_TOP + dy), Vector2(WALK_X, y0)])
		k.extrude(prof, za - 0.003, zb + 0.003, col)
		if inlet:
			inlet_z = Vector2(zb, za)
	_add_mesh(k.build(), pbr("curb", 1.0, {"wetness": 0.55, "streaks": 0.6}))


func _build_sidewalk_and_wall() -> void:
	var k := MeshKit.new()
	var x := WALK_X + 0.006
	while x < WALL_X - 0.01:
		var x1 := minf(x + 0.4, WALL_X)
		var z := Z_NEAR
		while z > Z_FAR:
			var z1 := z - 0.4
			var top := CURB_TOP + rng.randf_range(-0.004, 0.003)
			var tone := rng.randf_range(0.82, 1.05)
			k.box(Vector3(x + 0.003, top - 0.06, z1 + 0.003), Vector3(x1 - 0.003, top, z - 0.003), Color(tone, tone * 0.99, tone * 0.97))
			z = z1
		x = x1
	_add_mesh(k.build(), pbr("paver", 0.8, {"wetness": 0.6, "puddles": 0.35, "puddle_scale": 0.8}))
	var soil := MeshKit.new()
	soil.face([Vector3(WALK_X, CURB_TOP - 0.012, Z_FAR), Vector3(WALL_X, CURB_TOP - 0.012, Z_FAR), Vector3(WALL_X, CURB_TOP - 0.012, Z_NEAR), Vector3(WALK_X, CURB_TOP - 0.012, Z_NEAR)], Vector3.UP)
	_add_mesh(soil.build(), pbr("soil", 1.0, {"wetness": 0.9}))
	# building
	var w := MeshKit.new()
	w.box(Vector3(WALL_X, CURB_TOP, Z_FAR), Vector3(WALL_X + 0.3, 5.0, Z_NEAR + 2.0))
	_add_mesh(w.build(), pbr("brick", 1.2, {"wetness": 0.5, "streaks": 1.0}))
	var plinth := MeshKit.new()
	plinth.box(Vector3(WALL_X - 0.04, CURB_TOP - 0.01, Z_FAR), Vector3(WALL_X, 0.5, Z_NEAR + 2.0))
	_add_mesh(plinth.build(), pbr("concrete", 1.5, {"wetness": 0.7, "streaks": 0.8}))
	# downpipe that feeds the kerb outlet below the pavement
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.045
	pipe.bottom_radius = 0.045
	pipe.height = 4.9
	pipe.radial_segments = 20
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.2, 0.22, 0.21)
	pm.metallic = 0.5
	pm.roughness = 0.35
	var pi := _add_mesh(pipe, pm)
	pi.position = Vector3(WALL_X - 0.07, CURB_TOP + 2.45, OUTLET_Z)
	for y: float in [0.6, 1.6, 2.6, 3.6]:
		var b := MeshKit.new()
		b.box(Vector3(WALL_X - 0.12, y, OUTLET_Z - 0.012), Vector3(WALL_X, y + 0.025, OUTLET_Z + 0.012))
		_add_mesh(b.build(), pm)


func _build_outlet() -> void:
	var k := MeshKit.new()
	k.tube_x(Vector3(CURB_X - 0.035, 0.03, OUTLET_Z), 0.04, 0.034, 0.029, 24, Color(0.75, 0.74, 0.7))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.55, 0.52)
	m.roughness = 0.4
	m.vertex_color_use_as_albedo = true
	_add_mesh(k.build(), m)
	var hole := MeshKit.new()
	hole.face(_disc(Vector3(CURB_X - 0.004, 0.03, OUTLET_Z), 0.029, 16), Vector3.LEFT, Color(0.02, 0.02, 0.02))
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.02, 0.02, 0.02)
	hm.roughness = 1.0
	_add_mesh(hole.build(), hm)
	# the gushing stream
	var p := GPUParticles3D.new()
	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(-1, 0.1, 0)
	pmat.spread = 9.0
	pmat.initial_velocity_min = 0.45
	pmat.initial_velocity_max = 0.75
	pmat.gravity = Vector3(0, -9.8, 0)
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.014
	pmat.scale_min = 0.6
	pmat.scale_max = 1.4
	p.process_material = pmat
	p.amount = 420
	p.lifetime = 0.16
	p.position = Vector3(CURB_X - 0.04, 0.025, OUTLET_Z)
	p.draw_pass_1 = _drop_mesh(0.006)
	p.visibility_aabb = AABB(Vector3(-0.3, -0.2, -0.2), Vector3(0.6, 0.4, 0.4))
	add_child(p)


func _disc(c: Vector3, r: float, segs: int) -> Array:
	var pts: Array = []
	for i in segs:
		var a := TAU * i / segs
		pts.append(c + Vector3(0, cos(a), sin(a)) * r)
	return pts


func _build_drain() -> void:
	var dark := pbr("concrete", 1.5, {"wetness": 1.0, "tint": Color(0.35, 0.35, 0.35)})
	var pit := MeshKit.new()
	var x0 := 0.0
	var x1 := CURB_X + 0.15
	var y0 := -0.7
	var yt := -0.045
	pit.face([Vector3(x0, y0, DRAIN_Z1), Vector3(x1, y0, DRAIN_Z1), Vector3(x1, yt, DRAIN_Z1), Vector3(x0, yt, DRAIN_Z1)], Vector3.BACK)
	pit.face([Vector3(x0, y0, DRAIN_Z0), Vector3(x1, y0, DRAIN_Z0), Vector3(x1, -0.02, DRAIN_Z0), Vector3(x0, -0.02, DRAIN_Z0)], Vector3.FORWARD)
	pit.face([Vector3(x0, y0, DRAIN_Z1), Vector3(x0, y0, DRAIN_Z0), Vector3(x0, yt, DRAIN_Z0), Vector3(x0, yt, DRAIN_Z1)], Vector3.RIGHT)
	pit.face([Vector3(x1, y0, DRAIN_Z1), Vector3(x1, y0, DRAIN_Z0), Vector3(x1, 0.08, DRAIN_Z0), Vector3(x1, 0.08, DRAIN_Z1)], Vector3.LEFT)
	pit.face([Vector3(x0, y0, DRAIN_Z1), Vector3(x1, y0, DRAIN_Z1), Vector3(x1, y0, DRAIN_Z0), Vector3(x0, y0, DRAIN_Z0)], Vector3.UP, Color(0.1, 0.1, 0.1))
	_add_mesh(pit.build(), dark)
	# cast-iron grate
	var g := MeshKit.new()
	var top := -0.04
	g.box(Vector3(0.0, top - 0.03, DRAIN_Z1), Vector3(0.02, top, DRAIN_Z0))
	g.box(Vector3(CURB_X - 0.02, top - 0.03, DRAIN_Z1), Vector3(CURB_X, top, DRAIN_Z0))
	g.box(Vector3(0.0, top - 0.03, DRAIN_Z1), Vector3(CURB_X, top, DRAIN_Z1 + 0.02))
	g.box(Vector3(0.0, top - 0.03, DRAIN_Z0 - 0.02), Vector3(CURB_X, top, DRAIN_Z0))
	var x := 0.045
	while x < CURB_X - 0.03:
		g.box(Vector3(x - 0.007, top - 0.03, DRAIN_Z1 + 0.02), Vector3(x + 0.007, top - 0.002, DRAIN_Z0 - 0.02))
		x += 0.04
	g.box(Vector3(0.02, top - 0.03, (DRAIN_Z0 + DRAIN_Z1) * 0.5 - 0.008), Vector3(CURB_X - 0.02, top - 0.004, (DRAIN_Z0 + DRAIN_Z1) * 0.5 + 0.008))
	_add_mesh(g.build(), pbr("metal", 0.5, {"wetness": 0.8, "metal_scale": 1.0}))
	# kerb inlet: a dark slot under the lintel
	var slot := MeshKit.new()
	var za := inlet_z.x
	var zb := inlet_z.y
	slot.face([Vector3(CURB_X + 0.03, -0.08, za), Vector3(CURB_X + 0.03, -0.08, zb), Vector3(CURB_X + 0.03, 0.076, zb), Vector3(CURB_X + 0.03, 0.076, za)], Vector3.LEFT, Color(0.03, 0.03, 0.03))
	# floor of the inlet throat, sloping into the dark
	slot.face([Vector3(CURB_X - 0.002, pan_y(CURB_X), za), Vector3(CURB_X - 0.002, pan_y(CURB_X), zb), Vector3(CURB_X + 0.03, -0.08, zb), Vector3(CURB_X + 0.03, -0.08, za)], Vector3.UP, Color(0.12, 0.12, 0.12))
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.02, 0.02, 0.02)
	sm.vertex_color_use_as_albedo = true
	_add_mesh(slot.build(), sm)
	# water pouring over the lip
	var fall := MeshKit.new()
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	fall.face([Vector3(0.1, WATER_Y + 0.002, DRAIN_Z0 + 0.002), Vector3(CURB_X, WATER_Y + 0.002, DRAIN_Z0 + 0.002), Vector3(CURB_X, -0.3, DRAIN_Z0 - 0.05), Vector3(0.1, -0.3, DRAIN_Z0 - 0.05)], Vector3(0, 0.3, -1), Color.WHITE, uvs)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/falling_water.gdshader")
	fm.set_shader_parameter("noise", _noise_tex(FastNoiseLite.TYPE_SIMPLEX, 0.03, 128, false, 9))
	_add_mesh(fall.build(), fm, false)


func _build_water() -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("wave_a", _noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.02, 256, true, 11, 6.0))
	water_mat.set_shader_parameter("wave_b", _noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.035, 256, true, 12, 4.0))
	water_mat.set_shader_parameter("foam_noise", _noise_tex(FastNoiseLite.TYPE_CELLULAR, 0.06, 256, false, 13))
	water_mat.set_shader_parameter("jet_pos", Vector3(CURB_X - 0.11, WATER_Y, OUTLET_Z))
	var k := MeshKit.new()
	k.face([Vector3(0.09, WATER_Y, DRAIN_Z0), Vector3(CURB_X + 0.004, WATER_Y, DRAIN_Z0), Vector3(CURB_X + 0.004, WATER_Y, Z_NEAR), Vector3(0.09, WATER_Y, Z_NEAR)], Vector3.UP)
	_add_mesh(k.build(), water_mat, false)
	var k2 := MeshKit.new()
	k2.face([Vector3(0.09, WATER_Y, Z_FAR), Vector3(CURB_X + 0.004, WATER_Y, Z_FAR), Vector3(CURB_X + 0.004, WATER_Y, DRAIN_Z1), Vector3(0.09, WATER_Y, DRAIN_Z1)], Vector3.UP)
	_add_mesh(k2.build(), water_mat, false)


func _scatter_props() -> void:
	# gravel and grit: collects along the gutter edges and the kerb line
	var rock_mat := pbr("rock", 0.05, {"wetness": 0.85, "tint": Color(0.62, 0.62, 0.64)})
	for variant in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = MeshKit.rock_mesh(100 + variant)
		mm.instance_count = 650
		for i in mm.instance_count:
			var x: float
			var r := rng.randf()
			if r < 0.4:
				x = rng.randf_range(-0.25, 0.14)
			elif r < 0.75:
				x = CURB_X - absf(rng.randfn(0.0, 0.025))
			else:
				x = rng.randf_range(-2.0, CURB_X)
			var z := rng.randf_range(Z_FAR, Z_NEAR)
			if z < DRAIN_Z0 + 0.02 and z > DRAIN_Z1 - 0.02 and x > 0.0 and x < CURB_X:
				z += 0.7
			var s := 0.0009 * pow(rng.randf_range(1.0, 3.2), 1.7)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
			mm.set_instance_transform(i, Transform3D(basis, Vector3(x, surface_y(x, z) + s * 0.05, z)))
			var tone := rng.randf_range(0.5, 1.4)
			var warm := rng.randf_range(-0.05, 0.03)
			mm.set_instance_color(i, Color(tone * (1.0 + warm), tone, tone * (1.0 - warm)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = rock_mat
		add_child(mi)

	# fallen leaves
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_texture = load("res://assets/gen/leaves_atlas.png")
	leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf_mat.alpha_scissor_threshold = 0.5
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_mat.roughness = 0.32
	leaf_mat.backlight_enabled = true
	leaf_mat.backlight = Color(0.25, 0.18, 0.08)
	leaf_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for v in 4:
		var mesh := _leaf_mesh(v)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 45
		for i in mm.instance_count:
			var x := rng.randf_range(-1.8, 0.1) if rng.randf() < 0.55 else rng.randf_range(WALK_X, WALL_X)
			if rng.randf() < 0.2:
				x = CURB_X - 0.02  # pinned against the kerb in the water
			var z := rng.randf_range(Z_FAR, Z_NEAR)
			var s := rng.randf_range(0.7, 1.4)
			var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.15, 0.15))
			var y := surface_y(x, z)
			if x > 0.09 and x < CURB_X:
				y = WATER_Y
			mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3(s, s, s)), Vector3(x, y + 0.001, z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = leaf_mat
		add_child(mi)
		# a few drifting ones
		for j in 2:
			var f := MeshInstance3D.new()
			f.mesh = mesh
			f.material_override = leaf_mat
			f.position = Vector3(rng.randf_range(0.18, 0.37), WATER_Y + 0.001, rng.randf_range(DRAIN_Z0 + 0.5, Z_NEAR - 1.0))
			f.rotation.y = rng.randf() * TAU
			f.set_meta("spin", rng.randf_range(-0.4, 0.4))
			add_child(f)
			floaters.append(f)

	# bottle caps
	var cap := _cap_mesh()
	for c: Array in [[Color(0.65, 0.08, 0.06), Vector3(0.36, pan_y(0.36) + 0.001, -1.6), false],
			[Color(0.1, 0.35, 0.18), Vector3(-0.35, road_y(-0.35), -2.4), true],
			[Color(0.75, 0.62, 0.15), Vector3(0.33, pan_y(0.33) + 0.001, -6.3), false]]:
		var cm := StandardMaterial3D.new()
		cm.albedo_color = c[0]
		cm.metallic = 0.7
		cm.roughness = 0.3
		var ci := _add_mesh(cap, cm)
		ci.position = c[1]
		ci.rotation = Vector3(PI if c[2] else 0.08, rng.randf() * TAU, 0.05)
		if c[2]:
			ci.position.y += 0.007

	# cigarette butts
	var butt := CylinderMesh.new()
	butt.top_radius = 0.0038
	butt.bottom_radius = 0.0038
	butt.height = 0.026
	butt.radial_segments = 10
	var bm := StandardMaterial3D.new()
	bm.albedo_texture = load("res://assets/gen/cigarette.png")
	bm.roughness = 0.6
	for p: Vector3 in [Vector3(-0.15, 0, -0.6), Vector3(0.05, 0, -3.1), Vector3(-0.6, 0, -5.2), Vector3(0.7, 0, -2.0)]:
		var bi := _add_mesh(butt, bm)
		bi.position = Vector3(p.x, surface_y(p.x, p.z) + 0.0036, p.z)
		bi.rotation = Vector3(0, rng.randf() * TAU, PI * 0.5)

	# twigs
	var twig := CylinderMesh.new()
	twig.top_radius = 0.0012
	twig.bottom_radius = 0.002
	twig.height = 0.09
	twig.radial_segments = 6
	var tm := pbr("soil", 0.2, {"tint": Color(0.7, 0.55, 0.4), "wetness": 0.6})
	for i in 16:
		var x := rng.randf_range(-1.0, 0.12) if i % 2 == 0 else CURB_X - 0.01
		var z := rng.randf_range(Z_FAR + 2, Z_NEAR)
		var ti := _add_mesh(twig, tm)
		ti.position = Vector3(x, surface_y(x, z) + 0.002, z)
		ti.rotation = Vector3(0, rng.randf() * TAU, PI * 0.5 + rng.randf_range(-0.1, 0.1))
		ti.scale = Vector3.ONE * rng.randf_range(0.5, 1.4)


func _leaf_mesh(variant: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.032
	var h := 0.05
	var nx := 4
	var nz := 6
	var u0 := (variant % 2) * 0.5
	var v0 := (variant / 2) * 0.5
	var curl := rng.randf_range(4.0, 12.0)
	var pts := {}
	for i in nx + 1:
		for j in nz + 1:
			var fx := float(i) / nx - 0.5
			var fz := float(j) / nz - 0.5
			var p := Vector3(fx * w, curl * (fx * w) * (fx * w) + 0.3 * sin(fz * 3.0) * 0.004, fz * h)
			pts[Vector2i(i, j)] = [p, Vector2(u0 + (fx + 0.5) * 0.5, v0 + (fz + 0.5) * 0.5)]
	for i in nx:
		for j in nz:
			var q := [pts[Vector2i(i, j)], pts[Vector2i(i + 1, j)], pts[Vector2i(i + 1, j + 1)], pts[Vector2i(i, j + 1)]]
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[idx][1])
				st.add_vertex(q[idx][0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func _cap_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 63
	var h := 0.006
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var r0 := 0.0135 + 0.0009 * cos(a0 * 21.0)
		var r1 := 0.0135 + 0.0009 * cos(a1 * 21.0)
		var top0 := Vector3(cos(a0) * 0.0125, h, sin(a0) * 0.0125)
		var top1 := Vector3(cos(a1) * 0.0125, h, sin(a1) * 0.0125)
		var b0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var b1 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
		var c := Vector3(0, h + 0.0004, 0)
		for p: Vector3 in [c, top1, top0, top0, top1, b1, top0, b1, b0]:
			st.set_uv(Vector2(p.x, p.z) * 30.0)
			st.add_vertex(p)
	st.index()
	st.generate_normals()
	return st.commit()


func _drop_mesh(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.82, 0.86, 0.88, 0.45)
	m.albedo_texture = _round_tex()
	q.material = m
	return q


var _round: GradientTexture2D
func _round_tex() -> GradientTexture2D:
	if _round == null:
		_round = GradientTexture2D.new()
		_round.fill = GradientTexture2D.FILL_RADIAL
		_round.fill_from = Vector2(0.5, 0.5)
		_round.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_round.gradient = g
		_round.width = 32
		_round.height = 32
	return _round


func _build_rain() -> void:
	rain_rig = Node3D.new()
	add_child(rain_rig)
	# falling streaks (motion-blurred drops), two crossed quads each
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.0005
	var l := 0.04
	for rot: float in [0.0, PI * 0.5]:
		var ax := Vector3(cos(rot), 0, sin(rot)) * w
		var quad := [[-ax + Vector3(0, -l, 0), Vector2(0, 1)], [ax + Vector3(0, -l, 0), Vector2(1, 1)], [ax, Vector2(1, 0)], [-ax, Vector2(0, 0)]]
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.set_uv(quad[idx][1])
			st.add_vertex(quad[idx][0])
	var streak := st.commit()
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.albedo_color = Color(0.8, 0.84, 0.88, 0.22)
	# drops right at the lens are out of focus and nearly invisible
	sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	sm.distance_fade_min_distance = 0.12
	sm.distance_fade_max_distance = 0.45
	streak.surface_set_material(0, sm)
	var rain := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 0.02, 1.3)
	pm.direction = Vector3(0.05, -1, 0.03)
	pm.spread = 3.0
	pm.initial_velocity_min = 6.5
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	rain.process_material = pm
	rain.amount = 1500
	rain.lifetime = 0.26
	rain.position = Vector3(0, 1.75, 0)
	rain.draw_pass_1 = streak
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 4, 4))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_rig.add_child(rain)
	# splashes where drops land
	var sp := GPUParticles3D.new()
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(0.7, 0.0, 0.9)
	spm.direction = Vector3.UP
	spm.spread = 35.0
	spm.initial_velocity_min = 0.35
	spm.initial_velocity_max = 0.8
	spm.gravity = Vector3(0, -9.8, 0)
	spm.scale_min = 0.4
	spm.scale_max = 1.0
	sp.process_material = spm
	sp.amount = 700
	sp.lifetime = 0.16
	sp.position = Vector3(0, 0.002, 0)
	sp.draw_pass_1 = _drop_mesh(0.0028)
	sp.local_coords = false
	sp.visibility_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 0.5, 2))
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.name = "Splashes"
	rain_rig.add_child(sp)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 52.0
	camera.near = 0.005
	camera.far = 60.0
	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = true
	cam_attr.dof_blur_far_distance = 0.6
	cam_attr.dof_blur_far_transition = 1.2
	cam_attr.dof_blur_near_enabled = true
	cam_attr.dof_blur_near_distance = 0.12
	cam_attr.dof_blur_near_transition = 0.1
	cam_attr.dof_blur_amount = 0.1
	camera.attributes = cam_attr
	add_child(camera)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	hud.add_theme_font_size_override("font_size", 15)
	layer.add_child(hud)
	stick_ui = StickUI.new()
	stick_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	stick_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stick_ui)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	if shots_dir != "":
		hud.visible = false


class StickUI extends Control:
	var active := false
	var origin := Vector2.ZERO
	var knob := Vector2.ZERO

	func _draw() -> void:
		if not active:
			return
		draw_circle(origin, 60.0, Color(1, 1, 1, 0.12))
		draw_arc(origin, 60.0, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
		draw_circle(origin + knob * 60.0, 24.0, Color(1, 1, 1, 0.45))


# ----------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if e.position.x < half and stick_id == -1:
				stick_id = e.index
				stick_origin = e.position
				stick_vec = Vector2.ZERO
			elif e.position.x >= half and look_id == -1:
				look_id = e.index
				look_last = e.position
		else:
			if e.index == stick_id:
				stick_id = -1
				stick_vec = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == stick_id:
			stick_vec = ((d.position - stick_origin) / 60.0).limit_length(1.0)
		elif d.index == look_id:
			var delta := d.position - look_last
			look_last = d.position
			cam_yaw_off -= delta.x * 0.006
			cam_pitch = clampf(cam_pitch + delta.y * 0.004, 0.05, 1.1)
			look_idle = 0.0
	elif event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_R:
		_reset_boat()
	var ui := stick_ui as StickUI
	ui.active = stick_id != -1
	ui.origin = stick_origin
	ui.knob = stick_vec
	ui.queue_redraw()


func _move_input() -> Vector3:
	var v := stick_vec
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	v = v.limit_length(1.0)
	var fwd := -camera.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := Vector3(-fwd.z, 0, fwd.x)
	return fwd * -v.y + right * v.x


# ----------------------------------------------------------------- simulation

func flow_at(p: Vector3) -> Vector3:
	var across := clampf((p.x - 0.12) / 0.28, 0.0, 1.0)
	var f := Vector3(0, 0, -0.24 * (0.45 + 0.55 * sin(across * PI)))
	var dz := absf(p.z - OUTLET_Z)
	if dz < 0.14:
		f.x -= 0.45 * (1.0 - dz / 0.14) * smoothstep(0.22, 0.36, p.x)
	if p.z < DRAIN_Z0 + 0.7:
		f.z -= 0.3 * clampf(1.0 - (p.z - DRAIN_Z0) / 0.7, 0.0, 1.0)
	return f


func _reset_boat() -> void:
	bpos = START
	bvel = Vector3.ZERO
	bhead = PI
	falling = 0.0
	boat.wet = 0.08
	boat.rotation = Vector3(0, bhead, 0)


func _physics_process(dt: float) -> void:
	if shots_dir != "":
		return
	t += dt
	if falling > 0.0:
		falling += dt
		bvel.y -= 9.8 * dt
		bpos += bvel * dt
		fade.color.a = clampf((falling - 0.4) * 2.0, 0.0, 1.0)
		if falling > 1.2:
			_reset_boat()
			fade.color.a = 0.0
	else:
		var input := _move_input()
		var target := flow_at(bpos) + input * 0.22
		bvel = bvel.lerp(target, 1.0 - exp(-dt * 1.8))
		bpos += bvel * dt
		if bpos.x < 0.19:
			bpos.x = 0.19
			bvel.x = absf(bvel.x) * 0.3
		if bpos.x > CURB_X - 0.03:
			bpos.x = CURB_X - 0.03
			bvel.x = -absf(bvel.x) * 0.3
		bpos.z = minf(bpos.z, Z_NEAR - 0.3)
		var face := input if input.length() > 0.1 else bvel
		if Vector2(face.x, face.z).length() > 0.02:
			bhead = lerp_angle(bhead, atan2(face.x, face.z), 1.0 - exp(-dt * 2.2))
		bpos.y = WATER_Y
		if bpos.z < DRAIN_Z0 - 0.04:
			falling = 0.001
			bvel = Vector3(bvel.x, -0.2, bvel.z)
		boat.wet = boat.wet + dt * 0.004
	_place_boat()
	for f in floaters:
		f.position += flow_at(f.position) * dt * 0.9
		f.rotation.y += float(f.get_meta("spin")) * dt
		if f.position.z < DRAIN_Z0 + 0.05:
			f.position.z = Z_NEAR - 0.5


func _place_boat() -> void:
	var bob := sin(t * 2.3) * 0.0012
	boat.position = bpos + Vector3(0, -0.0065 + bob, 0)
	var roll := sin(t * 2.1 + 1.0) * 0.045 + clampf(bvel.x * 0.4, -0.1, 0.1)
	boat.rotation = Vector3(sin(t * 1.7) * 0.035, bhead, roll)
	water_mat.set_shader_parameter("boat_pos", bpos)
	water_mat.set_shader_parameter("boat_speed", (bvel - flow_at(bpos)).length() + 0.05)


func _process(dt: float) -> void:
	if shots_dir != "":
		return
	look_idle += dt
	if look_idle > 2.0:
		cam_yaw_off = lerp_angle(cam_yaw_off, 0.0, 1.0 - exp(-dt * 1.2))
	var dir := Vector3(sin(bhead + cam_yaw_off), 0, cos(bhead + cam_yaw_off))
	var target := bpos + Vector3(0, 0.024, 0)
	var desired := target - dir * cam_dist * cos(cam_pitch) + Vector3(0, cam_dist * sin(cam_pitch), 0)
	desired.x = minf(desired.x, CURB_X - 0.012)
	desired.y = maxf(desired.y, surface_y(desired.x, desired.z) + 0.02)
	cam_pos = cam_pos.lerp(desired, 1.0 - exp(-dt * 4.0))
	_aim(cam_pos, target)
	hud.text = "%d fps   ·   left: steer   right: look   R: reset" % Engine.get_frames_per_second()


func _aim(from: Vector3, at: Vector3) -> void:
	camera.look_at_from_position(from, at, Vector3.UP)
	var d := from.distance_to(at)
	cam_attr.dof_blur_far_distance = d + 0.25
	cam_attr.dof_blur_far_transition = maxf(d * 3.0, 0.6)
	cam_attr.dof_blur_near_distance = maxf(d * 0.45, 0.02)
	cam_attr.dof_blur_near_transition = d * 0.3
	rain_rig.global_position = Vector3(from.x, 0.0, from.z) + (at - from).normalized() * Vector3(0.6, 0, 0.6)
	rain_rig.get_node("Splashes").global_position.y = WATER_Y + 0.002


# ----------------------------------------------------------------- screenshots

func _run_shots() -> void:
	var shots := [
		{"name": "01_chase", "boat": Vector3(0.27, 0, 0.8), "head": PI, "cam": Vector3(0.3, 0.07, 1.1), "at": Vector3(0.27, 0.0, 0.75)},
		{"name": "02_boat_closeup", "boat": Vector3(0.28, 0, -1.2), "head": PI * 0.82, "cam": Vector3(0.18, 0.0, -1.38), "at": Vector3(0.28, -0.005, -1.2)},
		{"name": "03_low_water", "boat": Vector3(0.3, 0, -2.8), "head": PI, "cam": Vector3(0.24, -0.018, -2.35), "at": Vector3(0.3, -0.01, -2.85)},
		{"name": "04_outlet", "boat": Vector3(0.24, 0, -3.65), "head": PI * 1.1, "cam": Vector3(0.22, 0.03, -3.3), "at": Vector3(0.33, 0.0, -4.0)},
		{"name": "05_drain", "boat": Vector3(0.26, 0, -8.5), "head": PI, "cam": Vector3(0.25, 0.08, -8.05), "at": Vector3(0.24, -0.05, -9.2)},
		{"name": "06_street_wide", "boat": Vector3(0.27, 0, -1.0), "head": PI, "cam": Vector3(-0.6, 0.45, 0.6), "at": Vector3(0.3, 0.0, -1.2)},
	]
	var size := get_viewport().get_visible_rect().size
	print("shots at ", size)
	await get_tree().create_timer(1.5).timeout
	for s: Dictionary in shots:
		bpos = Vector3(s.boat.x, WATER_Y, s.boat.z)
		bhead = s.head
		t = 1.3
		_place_boat()
		_aim(s.cam, s.at)
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shots_dir.path_join(s.name + ".png"))
		print("saved ", s.name)
	get_tree().quit()
