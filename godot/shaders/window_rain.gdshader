// Rain-streaked window glass: the view through it is softened and bent by
// beads of water that slide down in fits and starts.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D drops : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float scale = 16.0;      // repeats per metre
uniform vec3 tint : source_color = vec3(0.86, 0.9, 0.95);

float beads(vec2 uv, float speed, float t) {
	vec2 cell = floor(uv);
	float rnd = fract(sin(dot(cell.x, 12.9898)) * 43758.5453);
	vec2 p = uv;
	p.y += t * speed * (0.4 + rnd) + rnd * 7.0;
	return texture(drops, p * 0.25).r;
}

void fragment() {
	vec2 uv = UV * scale;
	float a = beads(uv * vec2(1.0, 0.5), 0.0, TIME);
	float b = beads(uv * vec2(2.0, 0.7) + 3.1, 0.35, TIME);
	float wet = smoothstep(0.7, 0.8, a) + smoothstep(0.72, 0.8, b);
	vec2 bend = vec2(dFdx(wet), dFdy(wet)) * 1.5 + (vec2(a, b) - 0.5) * 0.004 * wet;
	vec3 bg = textureLod(screen_tex, SCREEN_UV + bend, 1.5 - wet).rgb;
	ALBEDO = bg * tint * (1.0 + wet * 0.08);
	ALPHA = 1.0;
}
