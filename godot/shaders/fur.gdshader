// Short fur for rodents, bats, ducklings and moth bodies: fine strands
// lying along the body (head to tail), darker at the roots, a velvet sheen at
// grazing angles and a soft rim. UV is in metres: x along the body, y around.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float density = 900.0;      // strands per metre across the lie of the fur
uniform float strand_len = 0.006;   // metres
uniform float relief = 0.6;
uniform float fuzz = 0.45;
uniform float rough = 0.82;
uniform float wet = 0.0;            // wet fur clumps and darkens

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float strands(vec2 uv) {
	float clump = mix(1.0, 0.35, wet);
	float a = noise(vec2(uv.x / strand_len, uv.y * density * clump));
	float b = noise(vec2(uv.x / (strand_len * 2.3) + 7.1, uv.y * density * 0.45 * clump));
	return a * 0.6 + b * 0.4;
}

void fragment() {
	float s = strands(UV);
	float ds = strands(UV + vec2(0.0, 0.25 / density)) - s;
	NORMAL_MAP = normalize(vec3(0.0, -ds * relief * 5.0, 1.0)) * 0.5 + 0.5;
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * mix(1.0, 0.7, wet);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 col = base * (0.7 + 0.45 * s);
	col += base * pow(1.0 - ndv, 3.0) * fuzz * 0.6;
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.45, wet);
	SPECULAR = mix(0.25, 0.5, wet);
	RIM = 0.35;
	RIM_TINT = 0.8;
}
