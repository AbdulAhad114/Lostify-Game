shader_type spatial;
// Fishing net wound on a drum: diamond mesh of green twine over darker
// layers beneath, with lumps where the net has bunched.
render_mode cull_back;
uniform vec3 twine : source_color = vec3(0.16, 0.32, 0.18);
uniform vec3 deep : source_color = vec3(0.03, 0.07, 0.04);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float lump = noise(UV * vec2(9.0, 5.0)) * 0.06 + noise(UV * vec2(23.0, 11.0)) * 0.025;
	VERTEX += NORMAL * lump * step(0.01, abs(NORMAL.x) + abs(NORMAL.z));
}

void fragment() {
	vec2 uv = UV * vec2(90.0, 40.0);
	vec2 d = vec2(uv.x + uv.y, uv.x - uv.y);
	vec2 g = abs(fract(d) - 0.5);
	float line = smoothstep(0.36, 0.48, max(g.x, g.y));
	float knot = smoothstep(0.4, 0.5, min(g.x, g.y) + 0.12);
	float n = noise(UV * vec2(30.0, 12.0));
	vec3 tw = twine * (0.7 + 0.5 * n);
	ALBEDO = mix(deep * (0.6 + 0.6 * n), tw, max(line, knot));
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	NORMAL_MAP = vec3(0.5 + (g.x - 0.25) * line * 0.6, 0.5 + (g.y - 0.25) * line * 0.6, 1.0);
}
