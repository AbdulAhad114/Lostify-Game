// Leaf and needle cards: cut out of their texture, lit softly through
// (light comes through needles and fronds), swaying in the wind. The sway
// grows with height above the root (vertex colour alpha: 0 at the trunk,
// 1 at a branch tip) so the trunks stay put.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float alpha_cut = 0.42;
uniform float sway = 0.04;          // metres at a branch tip
uniform float sway_speed = 1.3;
uniform vec3 backlight : source_color = vec3(0.22, 0.28, 0.12);
uniform float roughness = 0.75;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = dot(MODEL_MATRIX[3].xyz, vec3(0.37, 0.0, 0.61));
	float k = COLOR.a;
	float s = sin(TIME * sway_speed + ph) * 0.7 + sin(TIME * sway_speed * 2.3 + ph * 1.7 + wp.y) * 0.3;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(s, 0.0, s * 0.6)) * sway * k;
	VERTEX.y += sin(TIME * sway_speed * 3.1 + wp.x * 2.0 + wp.z) * sway * 0.25 * k;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < alpha_cut) {
		discard;
	}
	// shade the inside of the crown a little: the cards nearer the trunk are darker
	float inner = mix(0.62, 1.0, COLOR.a);
	ALBEDO = t.rgb * tint * COLOR.rgb * inner;
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
	BACKLIGHT = backlight * inner;
}
