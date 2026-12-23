// Two photographed skies (equirectangular HDRs), crossfaded as the journey
// moves from one place to the next.
shader_type sky;

uniform sampler2D sky_a : filter_linear, hint_default_black;
uniform sampler2D sky_b : filter_linear, hint_default_black;
uniform float mix_k : hint_range(0.0, 1.0) = 0.0;
uniform float energy_a = 1.0;
uniform float energy_b = 1.0;

void sky() {
	vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / (2.0 * PI) + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI);
	vec3 a = texture(sky_a, uv).rgb * energy_a;
	vec3 b = texture(sky_b, uv).rgb * energy_b;
	COLOR = mix(a, b, mix_k);
}
