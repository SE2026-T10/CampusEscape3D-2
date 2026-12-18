shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float fill : hint_range(0.0, 1.0);
uniform vec4 tint : source_color;

float rounded_box(vec2 point, vec2 half_size, float radius) {
	vec2 edge = abs(point) - half_size + vec2(radius);
	return length(max(edge, vec2(0.0))) + min(max(edge.x, edge.y), 0.0) - radius;
}

void fragment() {
	vec2 point = (UV - vec2(0.5)) * vec2(104.0, 10.0);
	float outline = rounded_box(point, vec2(52.0, 5.0), 4.0);
	if (outline > 0.0) {
		discard;
	}
	float track = rounded_box(point, vec2(50.0, 3.0), 2.0);
	vec3 color = vec3(0.015);
	if (track <= 0.0) {
		color = mix(vec3(0.075), tint.rgb, step(point.x, -50.0 + fill * 100.0));
	}
	ALBEDO = color;
	ALPHA = track <= 0.0 && point.x > -50.0 + fill * 100.0 ? 0.85 : 1.0;
}
