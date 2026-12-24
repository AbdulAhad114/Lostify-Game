shader_type spatial;
render_mode cull_disabled;
// Hair and beards on a shell: fine strands running down the head (in model
// space), Kajiya-Kay style highlights, darker at the roots and in clumps.
uniform vec3 col : source_color = vec3(0.3, 0.2, 0.12);
uniform float strands = 900.0;   // per metre across
uniform float clump = 0.35;
uniform float shine = 0.25;
varying vec3 mp;
varying vec3 mn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	mp = VERTEX;
	mn = NORMAL;
}

void fragment() {
	// strands fall downwards: across-strand coordinate is the angle round
	// the head, along-strand is height
	float around = atan(mp.x, mp.z) * 0.1;
	vec2 sp = vec2(around * strands, mp.y * 25.0);
	float s = vnoise(sp) * 0.6 + vnoise(sp * vec2(2.3, 0.7)) * 0.4;
	float cl = vnoise(vec2(around * 60.0, mp.y * 6.0));
	vec3 c = col * mix(0.55, 1.15, s) * mix(1.0 - clump, 1.0, cl);
	ALBEDO = c;
	// a soft fringe of strands where the hair meets the skin (vertex alpha
	// falls to 0 on the shell's edge): the strands thin out, not a cut edge
	float fringe = COLOR.a + (s - 0.5) * 0.7 + (cl - 0.5) * 0.25;
	ALPHA = smoothstep(0.42, 0.58, fringe);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = mix(0.7, 0.45, shine);
	SPECULAR = 0.35 * shine + 0.1;
	ANISOTROPY = 0.6;
	ANISOTROPY_FLOW = vec2(0.0, 1.0);
	NORMAL_MAP = normalize(vec3((s - 0.5) * 0.6, 0.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.6;
	BACKLIGHT = col * 0.3;
}
