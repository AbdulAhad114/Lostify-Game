// Spider silk: thin threads that only show where they catch the light, with
// beads of water along them that glint, and a slow sway in the draught.
shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled;

uniform sampler2D web : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.85, 0.86, 0.84);
uniform float bright = 0.6;
uniform float sway = 0.004;

void vertex() {
	float w = sin(TIME * 1.1 + VERTEX.x * 30.0) * sin(TIME * 0.7 + VERTEX.y * 20.0);
	VERTEX.z += w * sway * (1.0 - abs(UV.x - 0.5) * 2.0) * (1.0 - abs(UV.y - 0.5) * 2.0);
}

void fragment() {
	vec4 t = texture(web, UV);
	// silk is seen best edge-on to the light: brighten towards grazing views
	float ndv = abs(dot(NORMAL, VIEW));
	float glint = 0.6 + 0.8 * pow(1.0 - ndv, 2.0);
	// dew drops live in the blue channel: they sparkle as the view moves
	float sparkle = t.b * (0.6 + 0.4 * sin(TIME * 3.0 + UV.x * 80.0 + UV.y * 60.0));
	ALBEDO = tint * (t.a * glint * bright + sparkle * 1.6);
}
