// Landscape: photo-scanned ground layers blended by slope, height and the
// painted weights in the vertex colour:
//   COLOR.r  arid   (grass -> sand, grey rock -> warm sandstone)
//   COLOR.g  snow   (where snow may lie; it still needs height and a gentle slope)
//   COLOR.b  wet    (the damp margin along the water: darker, glossier)
//   COLOR.a  floor  (forest floor: needles and leaves instead of grass)
// Steep faces take the rock, projected from the side so it doesn't stretch.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform float grass_tile = 6.0;     // metres per repeat
uniform float rock_tile = 5.0;
uniform float snow_tile = 4.0;
uniform float sand_tile = 8.0;
uniform float floor_tile = 3.0;
uniform vec3 grass_tint : source_color = vec3(1.0);
uniform vec3 rock_tint : source_color = vec3(1.0);
uniform vec3 arid_rock_tint : source_color = vec3(1.0, 0.82, 0.62);
uniform vec3 sand_tint : source_color = vec3(1.0);
uniform float snow_line = 30.0;     // world height snow starts to lie
uniform float snow_fade = 10.0;
uniform float rock_slope = 0.36;    // 1 - normal.y where rock takes over
uniform float far_blend = 60.0;     // beyond this the detail normals fade out

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 unpack(vec4 n) {
	return n.xyz * 2.0 - 1.0;
}

void fragment() {
	float m = texture(macro, wpos.xz * 0.013).r;
	float m2 = texture(macro, wpos.xz * 0.071 + 0.3).r;
	float slope = 1.0 - wnrm.y;
	float dist = length(VERTEX);
	float detail = 1.0 - smoothstep(far_blend * 0.5, far_blend, dist);

	// ground: grass, or sand where it's arid, or forest floor
	vec2 uvg = wpos.xz / grass_tile;
	vec3 g_alb = texture(grass_alb, uvg).rgb * grass_tint * mix(0.85, 1.12, m);
	vec3 g_n = unpack(texture(grass_nrm, uvg));
	vec2 uvs = wpos.xz / sand_tile;
	vec3 s_alb = texture(sand_alb, uvs).rgb * sand_tint * mix(0.9, 1.08, m2);
	vec3 s_n = unpack(texture(sand_nrm, uvs));
	float arid = clamp(COLOR.r + (m2 - 0.5) * 0.3 * step(0.01, COLOR.r) * step(COLOR.r, 0.99), 0.0, 1.0);
	vec3 alb = mix(g_alb, s_alb, arid);
	vec3 nrm = mix(g_n, s_n, arid);
	// the mesh has no tangents: bend the normal in world space instead.
	// ground layers are projected from above (x, z); rock from the side.
	vec3 bend = vec3(nrm.x, 0.0, nrm.y);
	float rough = mix(0.92, 0.95, arid);
	if (COLOR.a > 0.001) {
		vec2 uvf = wpos.xz / floor_tile;
		vec3 f_alb = texture(floor_alb, uvf).rgb * mix(0.85, 1.1, m2);
		alb = mix(alb, f_alb, COLOR.a);
		vec3 f_n = unpack(texture(floor_nrm, uvf));
		bend = mix(bend, vec3(f_n.x, 0.0, f_n.y), COLOR.a);
	}

	// rock on the steep faces: projected along whichever side axis faces most
	float rk = smoothstep(rock_slope - 0.08, rock_slope + 0.08, slope + (m - 0.5) * 0.16);
	if (rk > 0.001) {
		bool xside = abs(wnrm.x) > abs(wnrm.z);
		vec2 uvr = (xside ? wpos.zy : wpos.xy) / rock_tile;
		vec3 r_alb = texture(rock_alb, uvr).rgb * mix(rock_tint, arid_rock_tint, COLOR.r) * mix(0.8, 1.15, m);
		vec3 r_n = unpack(texture(rock_nrm, uvr));
		alb = mix(alb, r_alb, rk);
		bend = mix(bend, xside ? vec3(0.0, r_n.y, r_n.x) : vec3(r_n.x, r_n.y, 0.0), rk);
		rough = mix(rough, 0.85, rk);
	}

	// snow: needs the height, a slope it can hold on, and leave to lie
	float sn = COLOR.g * smoothstep(snow_line - snow_fade, snow_line + snow_fade, wpos.y + (m - 0.5) * snow_fade * 1.6)
		* (1.0 - smoothstep(0.42, 0.62, slope + (m2 - 0.5) * 0.2));
	if (sn > 0.001) {
		vec2 uvn = wpos.xz / snow_tile;
		alb = mix(alb, texture(snow_alb, uvn).rgb * 1.05, sn);
		vec3 sn_n = unpack(texture(snow_nrm, uvn));
		bend = mix(bend, vec3(sn_n.x, 0.0, sn_n.y), sn);
		rough = mix(rough, 0.55, sn);
	}

	// the damp margin by the water
	float wet = COLOR.b;
	alb *= mix(1.0, 0.62, wet);
	rough = mix(rough, 0.62, wet);

	vec3 nw = normalize(wnrm + bend * (detail * 0.7 + 0.1));
	ALBEDO = alb;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
