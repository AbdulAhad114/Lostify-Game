// Thin sheet of water pouring over an edge.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley;

uniform sampler2D noise : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float speed = 1.2;

void fragment() {
	float n = texture(noise, vec2(UV.x * 2.0, UV.y * 0.6 - TIME * speed)).r;
	float streak = smoothstep(0.35, 0.75, n);
	ALBEDO = mix(vec3(0.3, 0.32, 0.3), vec3(0.8, 0.82, 0.8), streak);
	ROUGHNESS = 0.08;
	SPECULAR = 0.5;
	ALPHA = (0.25 + 0.55 * streak) * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.7, UV.y);
}
