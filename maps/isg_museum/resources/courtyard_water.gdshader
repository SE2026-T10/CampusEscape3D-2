shader_type spatial;
render_mode depth_draw_opaque;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float ring = sin(length(p) * 85.0 - TIME * 2.5);
	float cross_wave = sin(dot(p, vec2(32.0, 56.0)) + TIME * 1.8);
	ALBEDO = mix(vec3(0.09, 0.23, 0.26), vec3(0.22, 0.42, 0.43),
		0.5 + ring * 0.25 + cross_wave * 0.15);
	ROUGHNESS = 0.25 + ring * 0.08;
	SPECULAR = 0.55;
}
