shader_type spatial;
// Tiles laid on the world axes, so neighbouring pieces line up.
uniform vec3 colour_a : source_color = vec3(0.8);
uniform vec3 colour_b : source_color = vec3(0.8);
uniform vec3 grout : source_color = vec3(0.6);
uniform vec2 tile = vec2(0.6, 0.6);
uniform float brick = 0.0;
uniform float joint = 0.012;
uniform float shine = 0.35;
varying vec3 w;
varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = abs(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 q = n.y > 0.5 ? w.xz : (n.x > 0.5 ? w.zy : w.xy);
	q /= tile;
	q.x += brick * 0.5 * mod(floor(q.y), 2.0);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	vec2 aa = fwidth(q);
	vec2 edge = joint / tile;
	vec2 line = smoothstep(edge + aa, edge, min(f, 1.0 - f));
	float far = clamp(1.0 - max(aa.x, aa.y) * 2.0, 0.0, 1.0);
	vec3 c = mix(colour_a, colour_b, mix(0.5, mod(cell.x + cell.y, 2.0), far));
	c *= 1.0 + (fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5) - 0.5) * 0.06 * far;
	ALBEDO = mix(c, grout, max(line.x, line.y) * far);
	ROUGHNESS = 1.0 - shine;
	SPECULAR = 0.4;
}
