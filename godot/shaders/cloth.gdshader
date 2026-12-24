shader_type spatial;
render_mode cull_disabled;
// Fabric on the garment shells, procedural in model space (the shells have
// no UVs): knitted wool, waxed oilskin, canvas and rubber, with soft folds.
uniform vec3 col : source_color = vec3(0.2, 0.25, 0.3);
uniform int kind = 0;            // 0 knit, 1 oilskin, 2 canvas, 3 rubber
uniform float folds = 1.0;
uniform float wet = 0.0;
varying vec3 mp;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { mp = VERTEX; }

void fragment() {
	// folds: low-frequency creases running mostly horizontally on sleeves and coats
	float f1 = vn(mp * vec3(9.0, 26.0, 9.0));
	float f2 = vn(mp * vec3(20.0, 55.0, 20.0));
	float fold = (f1 - 0.5) * 0.8 + (f2 - 0.5) * 0.3;
	vec3 c = col;
	float rough = 0.8;
	float spec = 0.3;
	vec2 nm = vec2(0.0, fold * folds);
	if (kind == 0) {
		// knit: columns of V stitches round the body, rows up it
		float a = atan(mp.x, mp.z) * 0.12 * 220.0;
		float row = mp.y * 260.0;
		float v = abs(fract(a) - 0.5) * 2.0;
		float st = sin((row + v * 0.8) * 6.2831853) * 0.5 + 0.5;
		c *= mix(0.72, 1.08, st) * mix(0.92, 1.05, vn(mp * 300.0));
		nm += vec2((fract(a) - 0.5) * 0.6, (st - 0.5) * 0.6);
		rough = 0.95;
		spec = 0.15;
	} else if (kind == 1) {
		// waxed cotton / PVC oilskin: glossy, creased, scuffed paler on the creases
		c *= mix(0.85, 1.1, f1);
		c = mix(c, c * 1.35 + 0.04, smoothstep(0.62, 0.8, f2) * 0.4);
		rough = mix(0.42, 0.65, f2);
		spec = 0.42;
		nm *= 1.0;
	} else if (kind == 4) {
		// melton wool: a dense felted cloth, matt, faint twill
		float tw = sin((mp.y * 900.0 + atan(mp.x, mp.z) * 140.0));
		c *= mix(0.9, 1.04, tw * 0.5 + 0.5) * mix(0.88, 1.06, vn(mp * 180.0));
		rough = 0.97;
		spec = 0.12;
		nm *= 0.6;
	} else if (kind == 2) {
		float w = sin(mp.y * 1800.0) * sin(atan(mp.x, mp.z) * 280.0);
		c *= mix(0.88, 1.05, w * 0.5 + 0.5) * mix(0.9, 1.05, f2);
		rough = 0.85;
		nm += vec2(w * 0.1, 0.0);
	} else {
		c *= mix(0.9, 1.05, f2);
		rough = 0.3;
		spec = 0.5;
		nm *= 0.5;
	}
	ALBEDO = c * (1.0 - wet * 0.3);
	ROUGHNESS = clamp(rough - wet * 0.3, 0.05, 1.0);
	SPECULAR = spec;
	NORMAL_MAP = normalize(vec3(nm, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
