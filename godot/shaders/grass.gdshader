shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Grass and weed blades built as real geometry (vertex colour = base to tip
// gradient). Tips sway in the wind; wet blades are glossy and let light
// through from behind.

uniform float sway = 0.05;
uniform float wetness = 0.7;

varying float tip;

void vertex() {
	tip = UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 1.7 + wp.x * 3.1 + wp.z * 2.3;
	float gust = sin(t) * 0.6 + sin(t * 2.7 + 1.3) * 0.25;
	VERTEX.xz += vec2(gust, gust * 0.5) * sway * tip * tip;
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c * (0.85 + 0.15 * tip);
	ROUGHNESS = mix(0.65, 0.25, wetness);
	SPECULAR = 0.5;
	BACKLIGHT = c * 0.45;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
