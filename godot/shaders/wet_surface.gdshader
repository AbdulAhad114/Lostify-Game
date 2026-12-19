// Photo-scanned PBR surface that reacts to rain: porous darkening, glossy
// wet film, puddles that collect in low spots, ripples in the puddles.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/ripples.gdshaderinc"

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; // AO, rough, metal
uniform sampler2D puddle_noise : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile_m = 1.0;            // metres per texture repeat
uniform vec2 uv_offset = vec2(0.0);
uniform float normal_depth = 1.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.6;
uniform float puddles : hint_range(0.0, 1.0) = 0.0;
uniform float puddle_scale = 0.35;     // noise repeats per metre
uniform float streaks : hint_range(0.0, 1.0) = 0.0; // run-off streaks on walls
uniform float metal_scale = 0.0;
uniform float rough_scale = 1.0;
uniform float rain = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV / tile_m + uv_offset;
	vec3 alb = texture(albedo_tex, uv).rgb * tint.rgb * COLOR.rgb;
	vec3 arm = texture(arm_tex, uv).rgb;
	vec3 nm = texture(normal_tex, uv).rgb * 2.0 - 1.0;

	float up = smoothstep(0.75, 0.95, wnrm.y);
	float cavity = 1.0 - arm.r;
	float pn = texture(puddle_noise, wpos.xz * puddle_scale).r;
	float pud = smoothstep(0.66, 0.70, pn + cavity * 0.2 + puddles * 0.3) * up * step(0.001, puddles);

	float streak = streaks * (1.0 - up)
		* smoothstep(0.45, 0.8, texture(puddle_noise, vec2((wpos.x + wpos.z) * 4.0, wpos.y * 0.2)).r);
	float wet = clamp(max(wetness + streak * 0.6, pud), 0.0, 1.0);

	alb *= mix(1.0, 0.52, wet);
	float rough = arm.g * rough_scale;
	rough = mix(rough, rough * 0.38, wet);
	rough = mix(rough, 0.03, pud);

	vec2 rip = rain_ripples(wpos.xz, TIME, 14.0) * rain;
	nm.xy *= normal_depth * (1.0 - pud * 0.95);
	nm.xy += rip * pud * 0.3;
	nm = normalize(vec3(nm.xy, max(nm.z, 0.2)));

	ALBEDO = alb;
	NORMAL_MAP = nm * 0.5 + 0.5;
	ROUGHNESS = clamp(rough, 0.02, 1.0);
	METALLIC = arm.b * metal_scale;
	SPECULAR = 0.5;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.35;
}
