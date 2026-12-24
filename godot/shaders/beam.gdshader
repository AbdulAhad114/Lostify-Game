shader_type spatial;
// A lighthouse beam: a soft additive cone, brightest along its edges where you
// look through the most lit air, fading out with distance from the lamp.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float energy = 0.2;
uniform float half_len = 22.0;

varying float along;

void vertex() {
	along = clamp((half_len - VERTEX.y) / (2.0 * half_len), 0.0, 1.0);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fade = (1.0 - along) * (1.0 - along * 0.5);
	ALBEDO = tint.rgb;
	ALPHA = clamp(energy * (0.35 + 0.65 * facing) * fade, 0.0, 1.0);
}
