// Glacier ice: white and granular where it's weathered, glassy blue in the
// crevices and below the waterline, with a faint glow through thin edges.
// COLOR.r: how weathered (white) the surface is; COLOR.g: darker banding
// (old ash layers in the ice).
shader_type spatial;
render_mode cull_back;

uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.12, 0.42, 0.62);
uniform vec3 pale : source_color = vec3(0.78, 0.9, 0.96);
uniform vec3 snow : source_color = vec3(0.95, 0.97, 1.0);
uniform float water_y = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = abs(wnrm.y) > 0.6 ? wpos.xz : (abs(wnrm.x) > abs(wnrm.z) ? wpos.zy : wpos.xy);
	float g = texture(grain, uv * 0.35).r;
	float g2 = texture(grain, uv * 1.7 + 0.37).r;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float top = smoothstep(0.35, 0.85, wnrm.y);
	float weather = clamp(COLOR.r * 0.8 + top * 0.6 + (g - 0.5) * 0.5, 0.0, 1.0);
	vec3 c = mix(deep, pale, smoothstep(0.1, 0.7, g + fres * 0.3));
	c = mix(c, snow, weather);
	// ash bands, and the water-worn blue at the waterline
	c *= 1.0 - COLOR.g * 0.35 * smoothstep(0.45, 0.55, fract(wpos.y * 0.9 + g * 0.3));
	float wl = 1.0 - smoothstep(0.0, 0.35, wpos.y - water_y);
	c = mix(c, deep * 1.15, wl * 0.7);
	ALBEDO = c;
	ROUGHNESS = mix(0.08, 0.55, weather) + g2 * 0.08;
	SPECULAR = 0.6;
	// light through the thin, clear ice
	EMISSION = deep * 0.12 * (1.0 - weather) * (0.5 + fres);
	BACKLIGHT = vec3(0.25, 0.45, 0.55) * (1.0 - weather * 0.7);
}
