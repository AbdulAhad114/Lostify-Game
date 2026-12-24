shader_type spatial;
// An eyeball whose UV.y runs from the front pole (0) to the back (1): a
// wet cornea over an iris with radial fibres, a dark limbal ring and pupil.
uniform vec3 iris_col : source_color = vec3(0.32, 0.42, 0.5);
uniform float iris_size = 0.145;
uniform float pupil = 0.05;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float th = UV.y;                       // 0 at the front
	float ang = UV.x * 6.2831853;
	vec3 sclera = vec3(0.8, 0.77, 0.73) * mix(1.0, 0.85, smoothstep(0.25, 0.5, th));
	// a few red veins towards the corners
	float vein = smoothstep(0.93, 1.0, sin(ang * 23.0 + th * 40.0) * 0.5 + 0.5) * smoothstep(0.2, 0.45, th);
	sclera = mix(sclera, vec3(0.7, 0.35, 0.32), vein * 0.25);
	float r = th / iris_size;
	float fib = hash(vec2(floor(ang * 40.0), 0.0)) * 0.35 + 0.65;
	vec3 iris = iris_col * fib * mix(1.25, 0.7, r);
	iris = mix(iris, iris_col * 0.35, smoothstep(0.78, 1.0, r));     // limbal ring
	vec3 c = mix(iris, sclera, smoothstep(0.95, 1.05, r));
	c = mix(vec3(0.02), c, smoothstep(pupil * 0.9, pupil * 1.1, th));
	ALBEDO = c;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.02;
}
