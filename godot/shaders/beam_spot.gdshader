shader_type spatial;
// Where the beam lands on the underside of the low cloud: a soft pool of
// light, and in it, when the beam passes the lamp-room window, the shadow of a
// little paper boat.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float energy = 0.5;
uniform float boat = 0.0;      // 0..1: how squarely the beam is passing the boat

float paper_boat(vec2 p) {
	// hull: a trapezoid, wide at the gunwale, narrow at the keel
	float hy = smoothstep(-0.47, -0.43, p.y) * smoothstep(-0.08, -0.12, p.y);
	float hw = mix(0.3, 0.62, clamp((p.y + 0.45) / 0.35, 0.0, 1.0));
	float hull = hy * smoothstep(hw + 0.025, hw - 0.025, abs(p.x));
	// the sail: a triangle standing up from the middle of the hull
	float ty = clamp((p.y + 0.12) / 0.56, 0.0, 1.0);
	float sw = 0.3 * (1.0 - ty);
	float sail = smoothstep(sw + 0.025, sw - 0.025, abs(p.x)) * smoothstep(-0.14, -0.1, p.y) * smoothstep(0.46, 0.42, p.y);
	return max(hull, sail);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float r = length(p);
	float disc = smoothstep(1.0, 0.55, r);
	float shade = paper_boat(p * 0.85) * boat;
	ALBEDO = tint.rgb;
	ALPHA = clamp(energy * disc * (1.0 - 0.92 * shade), 0.0, 1.0);
}
