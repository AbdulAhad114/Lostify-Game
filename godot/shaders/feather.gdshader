// Plumage for the birds: overlapping feather tips in staggered rows, fine
// barbs, darker gaps between feathers, an iridescent sheen where the vertex
// colour's alpha drops below 1 (a mallard drake's head), and a soft rim.
// UV is in metres: x along the body (head to tail), y around it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec2 tiles = vec2(90.0, 110.0);   // feathers per metre: along, around
uniform float relief = 0.12;
uniform float rough = 0.6;
uniform float sheen = 0.35;
uniform float mottle = 0.0;               // hen mallard: dark feather centres, buff edges
uniform float wet = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// x: height of the feather surface, y: how far into the feather (0 edge, 1 centre)
vec2 feather(vec2 uv) {
	vec2 g = uv * tiles;
	float row = floor(g.x);
	g.y += row * 0.5;
	vec2 f = fract(g);
	float r = hash(vec2(row, floor(g.y)));
	vec2 q = vec2(f.x, (f.y - 0.5) * 1.5);
	float body = 1.0 - length(vec2(max(q.x - 0.4, 0.0) * 1.7, q.y));
	float h = clamp(body, 0.0, 1.0);
	float barb = sin((abs(q.y) * 1.3 + f.x * 0.7) * 55.0) * 0.03 * h;
	return vec2(h * (0.85 + 0.15 * r) + f.x * 0.15 + barb, h);
}

void fragment() {
	vec2 fe = feather(UV);
	vec2 e = 0.12 / tiles;
	float hx = clamp(feather(UV + vec2(e.x, 0.0)).x - fe.x, -0.06, 0.06);
	float hy = clamp(feather(UV + vec2(0.0, e.y)).x - fe.x, -0.06, 0.06);
	// far away a feather is smaller than a pixel: let the pattern melt into
	// the base colour rather than shimmer
	vec2 px = fwidth(UV) * tiles;
	float detail = clamp(1.6 - max(px.x, px.y) * 2.2, 0.0, 1.0);
	fe.y = mix(0.6, fe.y, detail);
	NORMAL_MAP = normalize(vec3(-hx * relief * 6.0 * detail, -hy * relief * 6.0 * detail, 1.0)) * 0.5 + 0.5;

	vec3 base = pow(COLOR.rgb, vec3(2.2));   // vertex colours are sRGB
	float irid = 1.0 - COLOR.a;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 shimmer = mix(vec3(0.03, 0.3, 0.1), vec3(0.16, 0.08, 0.32), pow(1.0 - ndv, 1.6));
	vec3 col = mix(base, shimmer, irid);
	// hen plumage: each feather dark in the middle with a pale fringe
	float rr = hash(floor(UV * tiles * 0.5));
	col = mix(col, mix(col * 1.15, col * mix(0.55, 0.85, rr), smoothstep(0.35, 0.8, fe.y)), mottle);
	// the gaps between feather tips sit in a little shadow
	col *= 0.95 + 0.05 * smoothstep(0.0, 0.25, fe.y);
	ALBEDO = col;
	ROUGHNESS = clamp(mix(rough, 0.32, irid) - wet * 0.3, 0.05, 1.0);
	SPECULAR = 0.35 + irid * 0.25;
	RIM = sheen;
	RIM_TINT = 0.45;
}
