// Second pass over the water: darkens it where the sun's shadow falls, so
// the boat, walls, houses and hulls cast shadows on the surface. The water's
// own pass draws what's under the surface as emission, which a shadow can't
// touch; this pass multiplies over it. Where the sun reaches it is 1 (no
// change), in full shadow it is 1 - shade.
shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_back, ambient_light_disabled, specular_disabled, fog_disabled;

uniform vec4 swell = vec4(0.0, 2.0, 0.0, -1.0);
uniform float swell_t = 0.0;
uniform float shade = 0.45;

// keep in step with water.gdshader's swell_at
float swell_h(vec2 p) {
	float o = 0.0;
	if (swell.x <= 0.0) return o;
	for (int i = 0; i < 2; i++) {
		float an = i == 0 ? 0.0 : 0.6;
		vec2 d = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * swell.zw;
		float L = i == 0 ? swell.y : swell.y * 0.63;
		float a = i == 0 ? swell.x : swell.x * 0.4;
		float k = 6.2831853 / L;
		float c = sqrt(9.81 / k);
		o += a * sin(k * dot(d, p) - k * c * swell_t);
	}
	return o;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// a hair above the water's own surface, so it always wins the depth test
	VERTEX.y += swell_h(wp.xz) + 0.0008;
}

void fragment() {
	ALBEDO = vec3(1.0);
	EMISSION = vec3(1.0);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(-shade * (1.0 - ATTENUATION));
	}
}
