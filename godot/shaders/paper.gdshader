// School-notebook paper: fibre bumps, light passing through thin sheets,
// and water creeping up from the waterline (darker, glossier, see-through).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D paper_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paper_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet : hint_range(0.0, 1.0) = 0.1;
// Mira's page is bright yellow craft paper, so the boat reads in dark drains.
uniform vec3 paper_color : source_color = vec3(1.0, 0.8, 0.16);
uniform float glow = 0.16;           // keeps the hull readable in the gloom
uniform float soak_height = 0.011;   // local height water has wicked up to (m)

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec3 page = texture(paper_tex, UV).rgb;
	// white paper takes the colour; ink and crayon marks stay dark and saturated
	float ink = 1.0 - smoothstep(0.55, 0.85, dot(page, vec3(0.333)));
	vec3 c = mix(paper_color * page.r, page * 0.85, ink * 0.8);
	float jag = (texture(paper_nrm, UV * 3.0).r - 0.5) * 0.012;
	float soak = smoothstep(soak_height + 0.004, soak_height - 0.002, lpos.y + jag);
	float w = clamp(max(wet, soak), 0.0, 1.0);
	c *= mix(1.0, 0.72, w);
	c = mix(c, c * vec3(0.88, 0.92, 0.98), w);
	ALBEDO = c * COLOR.rgb;
	NORMAL_MAP = texture(paper_nrm, UV * 2.0).rgb;
	NORMAL_MAP_DEPTH = mix(0.7, 0.3, w);
	ROUGHNESS = mix(0.86, 0.3, w);
	SPECULAR = mix(0.3, 0.5, w);
	BACKLIGHT = c * mix(0.4, 0.75, w);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = c * glow * (0.6 + rim * 1.4);
}
