// Wax crayon: waxy colour under a paper wrapper whose print is in the texture.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 wax : source_color = vec4(0.8, 0.1, 0.1, 1.0);
uniform sampler2D wrap_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float glow = 0.0;    // gentle pulse so a collectible reads in the gloom

void fragment() {
	vec4 w = texture(wrap_tex, vec2(UV.x * 2.0, 1.0 - UV.y));
	vec3 paper = mix(wax.rgb * 0.85 + 0.1, vec3(0.05), 1.0 - w.r);
	ALBEDO = mix(wax.rgb, paper, w.a);
	ROUGHNESS = mix(0.38, 0.7, w.a);
	SPECULAR = 0.4;
	EMISSION = wax.rgb * glow * (0.5 + 0.5 * sin(TIME * 3.0));
}
