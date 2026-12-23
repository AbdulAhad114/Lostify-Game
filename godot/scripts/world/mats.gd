class_name Mats
extends RefCounted
## Shared materials. Photo-scanned surfaces come from assets/pbr/<key>/
## (Poly Haven, CC0); everything is cached so chunks of the level that use
## the same surface share one material and batch together.

const FALLBACK := {
	"asphalt": Color(0.22, 0.22, 0.23), "concrete": Color(0.55, 0.54, 0.52),
	"curb": Color(0.62, 0.61, 0.58), "paver": Color(0.6, 0.58, 0.55),
	"brick": Color(0.5, 0.27, 0.2), "brick2": Color(0.45, 0.3, 0.24),
	"metal": Color(0.25, 0.2, 0.16), "soil": Color(0.18, 0.14, 0.1),
	"rock": Color(0.45, 0.43, 0.4), "plaster": Color(0.8, 0.78, 0.72),
	"roof": Color(0.35, 0.3, 0.3), "wood": Color(0.42, 0.36, 0.3),
	"corrugated": Color(0.5, 0.5, 0.5), "cobble": Color(0.45, 0.44, 0.42),
	"stone_wall": Color(0.5, 0.48, 0.45),
}

static var _cache := {}
static var waters: Array[ShaderMaterial] = []
static var puddle_noise: NoiseTexture2D
static var wet_shader: Shader


static func noise_tex(kind: int, freq: float, size: int, normal: bool, seed_value: int, bump := 8.0) -> NoiseTexture2D:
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


static func tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


## Photo-scanned material with a rain-wet response (see wet_surface.gdshader).
static func pbr(key: String, tile_m: float, opts := {}) -> ShaderMaterial:
	var id := "%s|%s|%s" % [key, tile_m, str(opts)]
	if _cache.has(id):
		return _cache[id]
	if wet_shader == null:
		wet_shader = load("res://shaders/wet_surface.gdshader")
		puddle_noise = noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.012, 256, false, 3)
	var m := ShaderMaterial.new()
	m.shader = wet_shader
	var dir := "res://assets/pbr/%s/" % key
	var alb := tex(dir + "diff.jpg")
	if alb:
		m.set_shader_parameter("albedo_tex", alb)
		m.set_shader_parameter("normal_tex", tex(dir + "nor.jpg"))
		m.set_shader_parameter("arm_tex", tex(dir + "arm.jpg"))
	else:
		m.set_shader_parameter("tint", FALLBACK.get(key, Color.GRAY))
		m.set_shader_parameter("rough_scale", 0.8)
	m.set_shader_parameter("tile_m", tile_m)
	m.set_shader_parameter("puddle_noise", puddle_noise)
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	_cache[id] = m
	return m


static func std(color: Color, rough := 0.5, metal := 0.0, vertex_color := false) -> StandardMaterial3D:
	var id := "std|%s|%s|%s|%s" % [color, rough, metal, vertex_color]
	if _cache.has(id):
		return _cache[id]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.vertex_color_use_as_albedo = vertex_color
	_cache[id] = m
	return m


static func textured(path: String, rough := 0.6, alpha_cut := false, double_sided := false) -> StandardMaterial3D:
	var id := "tex|%s|%s|%s|%s" % [path, rough, alpha_cut, double_sided]
	if _cache.has(id):
		return _cache[id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alpha_cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[id] = m
	return m


## Run-off water. Every water surface registers so the boat's wake and
## position reach all of them.
static func water(rain := 1.0, speed := Vector2(0, -0.28), murk := Color(0.26, 0.23, 0.17)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("wave_a", _shared("wave_a", func(): return noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.02, 256, true, 11, 6.0)))
	m.set_shader_parameter("wave_b", _shared("wave_b", func(): return noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.035, 256, true, 12, 4.0)))
	m.set_shader_parameter("foam_noise", _shared("foam", func(): return noise_tex(FastNoiseLite.TYPE_CELLULAR, 0.06, 256, false, 13)))
	m.set_shader_parameter("rain", rain)
	m.set_shader_parameter("flow", speed)
	m.set_shader_parameter("murk", murk)
	# a second pass lays the sun's shadows on the surface
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/water_shadow.gdshader")
	sh.render_priority = 1          # after the water itself, so it lands on top
	m.next_pass = sh
	waters.append(m)
	return m


static func _shared(key: String, make: Callable) -> Variant:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func set_water_param(param: String, value: Variant) -> void:
	for m in waters:
		m.set_shader_parameter(param, value)
		if m.next_pass is ShaderMaterial and (param == "swell" or param == "swell_t" or param == "shade"):
			(m.next_pass as ShaderMaterial).set_shader_parameter(param, value)


static func reset() -> void:
	waters.clear()
