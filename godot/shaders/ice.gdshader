// Glacier ice: weathered white on top and on the exposed faces, a clear
// cold blue in the shaded and undercut faces and at the waterline, glassy
// where it's fresh. COLOR.r: how weathered (white) the surface is;
// COLOR.g: darker ash banding.
shader_type spatial;
render_mode cull_back;

uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.16, 0.5, 0.68);
uniform vec3 pale : source_color = vec3(0.8, 0.9, 0.96);
uniform vec3 snow : source_color = vec3(0.94, 0.96, 0.98);
uniform float water_y = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = abs(wnrm.y) > 0.6 ? wpos.xz : (abs(wnrm.x) > abs(wnrm.z) ? wpos.zy : wpos.xy);
	float g = texture(grain, uv * 0.6).r;
	float g2 = texture(grain, uv * 3.1 + 0.37).r;
	float top = smoothstep(0.2, 0.75, wnrm.y);
	float under = smoothstep(0.0, -0.6, wnrm.y);
	// fresh faces (steep, recently calved) are clear blue; old ones go white
	float weather = clamp(COLOR.r * 0.6 + top * 0.7 + (g - 0.5) * 0.25, 0.0, 1.0);
	vec3 c = mix(pale, snow, weather);
	c = mix(c, deep * 1.25, (1.0 - weather) * 0.55 + under * 0.4);
	// faint streaks of old snow layers, and the grain of the surface
	c *= 1.0 - COLOR.g * 0.18 * smoothstep(0.45, 0.55, fract(wpos.y * 1.3 + g * 0.2));
	c *= 0.95 + g2 * 0.08;
	// worn smooth and blue at the waterline
	float wl = 1.0 - smoothstep(0.0, 0.3, wpos.y - water_y);
	c = mix(c, deep * 1.2, wl * 0.6);
	ALBEDO = c;
	ROUGHNESS = mix(0.12, 0.6, weather) + g2 * 0.06;
	SPECULAR = 0.5;
	BACKLIGHT = vec3(0.2, 0.42, 0.52) * (1.0 - weather * 0.8);
}
