// Shallow street run-off: refraction of the gutter bed, depth-based murk,
// flowing ripples, raindrop rings, bow waves and foam.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/ripples.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D wave_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 murk : source_color = vec3(0.26, 0.23, 0.17);
uniform vec3 absorb = vec3(42.0, 48.0, 64.0);   // per metre
uniform vec2 flow = vec2(0.0, -0.28);           // m/s
uniform float wave_tile = 0.22;                 // metres per normal-map repeat
uniform float wave_strength = 0.45;
uniform float refract_strength = 0.025;
uniform float rain = 1.0;
uniform vec3 boat_pos = vec3(0.0, -100.0, 0.0);
uniform float boat_speed = 0.0;
uniform vec2 boat_dir = vec2(0.0, 1.0);          // the hull's heading on the water (x, z)
uniform vec2 boat_size = vec2(0.06, 0.03);       // half length, half beam at the waterline
uniform vec3 jet_pos = vec3(0.0, -100.0, 0.0);
uniform float streaks = 0.5;                    // current lines drawn out along the flow
// up to four other things stirring the water (ducks, boats, rats): xyz + strength
uniform vec4 stir[4];

uniform vec4 swell = vec4(0.0, 2.0, 0.0, -1.0);   // amp, length, direction (x, z)
uniform float swell_t = 0.0;

varying vec3 wpos;

// the same two waves as scripts/core/swell.gd: height and slope
vec3 swell_at(vec2 p) {
	vec3 o = vec3(0.0);
	if (swell.x <= 0.0) return o;
	for (int i = 0; i < 2; i++) {
		float an = i == 0 ? 0.0 : 0.6;
		vec2 d = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * swell.zw;
		float L = i == 0 ? swell.y : swell.y * 0.63;
		float a = i == 0 ? swell.x : swell.x * 0.4;
		float k = 6.2831853 / L;
		float c = sqrt(9.81 / k);
		float ph = k * dot(d, p) - k * c * swell_t;
		o += vec3(a * sin(ph), a * k * cos(ph) * d.x, a * k * cos(ph) * d.y);
	}
	return o;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 sw = swell_at(wpos.xz);
	VERTEX.y += sw.x;
	wpos.y += sw.x;
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = textureLod(depth_tex, uv, 0.0).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 uva = (p - flow * TIME) / wave_tile;
	vec2 uvb = (p - flow * TIME * 1.4) / (wave_tile * 0.53) + vec2(0.37, 0.71);
	vec2 s = (texture(wave_a, uva).rg * 2.0 - 1.0) + (texture(wave_b, uvb).rg * 2.0 - 1.0) * 0.6;
	s *= wave_strength;
	vec3 sw = swell_at(p);
	s += sw.yz;
	s += rain_ripples(p, TIME, 16.0) * 0.55 * rain;
	s += rain_ripples(p + 3.7, TIME * 1.3, 9.0) * 0.35 * rain;

	vec2 bd = p - boat_pos.xz;
	float br = length(bd);
	s += (bd / max(br, 1e-4)) * sin(br * 260.0 - TIME * 16.0) * exp(-br * 28.0) * (0.04 + boat_speed * 0.6);

	vec2 jd = p - jet_pos.xz;
	float jr = length(jd);
	s += (jd / max(jr, 1e-4)) * sin(jr * 170.0 - TIME * 24.0) * exp(-jr * 16.0) * 0.5;

	// wakes: a V of ripples behind each stirrer
	for (int i = 0; i < 4; i++) {
		vec2 sd = p - stir[i].xz;
		float sr = length(sd);
		s += (sd / max(sr, 1e-4)) * sin(sr * 60.0 - TIME * 9.0) * exp(-sr * 3.5) * stir[i].w * 0.35;
	}

	vec3 n_world = normalize(vec3(-s.x, 1.0, -s.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	float surf = -VERTEX.z;
	float scene = lin_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float thick = max(scene - surf, 0.0);
	vec2 ruv = SCREEN_UV + s * refract_strength * clamp(thick * 40.0, 0.0, 1.0);
	float scene_r = lin_depth(ruv, INV_PROJECTION_MATRIX);
	if (scene_r < surf) {
		ruv = SCREEN_UV;
		scene_r = scene;
	}
	float thick_r = max(scene_r - surf, 0.0);
	vec3 trans = exp(-absorb * thick_r);
	vec3 under = textureLod(screen_tex, ruv, 0.0).rgb;

	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);

	float fn = texture(foam_noise, (p - flow * TIME) * 7.0).r;
	float edge = 1.0 - smoothstep(0.0, 0.01, thick);
	float crest = swell.x > 0.0 ? smoothstep(0.55, 1.0, sw.x / swell.x) * 0.55 : 0.0;
	float foam = smoothstep(0.5, 0.8, fn * (crest + edge * 1.1 + exp(-jr * 10.0) * 1.6 + exp(-br * 40.0) * boat_speed * 5.0));
	// current lines: foam noise stretched along the flow, drifting with it
	float fl = length(flow);
	if (fl > 0.01 && streaks > 0.0) {
		vec2 fd = flow / fl;
		vec2 q = vec2(dot(p, fd), dot(p, vec2(-fd.y, fd.x)));
		float ln = texture(foam_noise, vec2((q.x - fl * TIME * 1.1) * 1.2, q.y * 22.0)).r;
		foam = max(foam, smoothstep(0.62, 0.9, ln) * 0.55 * streaks * clamp(thick * 60.0, 0.0, 1.0));
	}

	// where the hull sits in the water: an ellipse the shape of its
	// waterline. Darker under and right round it (the hull shades it and the
	// paper soaks it), with a thin bright meniscus where the water climbs the
	// hull, so it reads as sitting in the water, not hovering over it.
	vec2 bl = vec2(dot(bd, boat_dir), dot(bd, vec2(-boat_dir.y, boat_dir.x))) / boat_size;
	float be = length(bl);
	float hull = 1.0 - 0.6 * exp(-max(be - 0.75, 0.0) * max(be - 0.75, 0.0) * 9.0) * step(0.0, boat_pos.y + 50.0);
	foam = max(foam, exp(-(be - 1.02) * (be - 1.02) * 220.0) * 0.45 * step(0.0, boat_pos.y + 50.0));
	ALBEDO = mix(murk * (1.0 - trans), vec3(0.72, 0.71, 0.67), foam) * hull;
	EMISSION = under * trans * (1.0 - fres) * (1.0 - foam) * hull;
	ROUGHNESS = mix(0.035, 0.55, foam);
	SPECULAR = 0.5;
	METALLIC = 0.0;
	ALPHA = clamp(thick * 350.0, 0.0, 1.0);
}
