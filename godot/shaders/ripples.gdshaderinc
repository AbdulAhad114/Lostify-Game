// Raindrop rings for puddles and running water.
// Returns a surface slope (xz) to bend a normal with; p is in metres.

vec2 rr_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec2 rain_ripples(vec2 p, float t, float density) {
	vec2 cp = p * density;
	vec2 cell = floor(cp);
	vec2 slope = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 h = rr_hash(c);
			vec2 h2 = rr_hash(c + 19.7);
			float cyc = t * (0.7 + 0.5 * h2.x) + h2.y;
			float life = fract(cyc);
			// not every cell gets a drop every cycle, and drops land off-grid
			float alive = step(0.45, rr_hash(c + floor(cyc) * 7.31).x);
			h = fract(h + rr_hash(c + floor(cyc) * 3.17) * 0.8);
			vec2 d = cp - (c + h);
			float r = length(d);
			float x = (r - life * 1.1) * 14.0;
			float ring = sin(x * 2.5) * exp(-x * x);
			float fade = (1.0 - life) * (1.0 - life) * alive;
			slope += (d / max(r, 1e-4)) * ring * fade;
		}
	}
	return slope * 0.5;
}
