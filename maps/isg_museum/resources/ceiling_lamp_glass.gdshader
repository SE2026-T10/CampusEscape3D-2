shader_type spatial;
render_mode cull_disabled;

varying float radius;

void vertex() {
	// Measure from the bulb axis in metres, independent of the fixture's location.
	radius = length((MODEL_MATRIX * vec4(VERTEX, 0.0)).xz);
}

void fragment() {
	float glow = 1.0 - smoothstep(0.15, 0.4, radius);
	ALBEDO = vec3(0.76, 0.64, 0.52);
	EMISSION = mix(vec3(0.40, 0.31, 0.22), vec3(1.2, 0.96, 0.7), glow);
	ROUGHNESS = 0.6;
}
