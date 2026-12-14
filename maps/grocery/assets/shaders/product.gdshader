shader_type spatial;
// COLOR: the instance's main colour. INSTANCE_CUSTOM: rgb = second colour, a = pattern / 10.
varying vec4 second;
varying vec3 at;
// Softer than the sRGB curve (2.2): the filmic tonemap deepens colours again.
vec3 lin(vec3 c) { return pow(c, vec3(1.45)); }
float inside(float v, float a, float b) { return step(a, v) * step(v, b); }
void vertex() { second = INSTANCE_CUSTOM; at = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	vec3 s = second.rgb;
	int p = int(second.a * 10.0 + 0.5);
	float u = UV.x;
	float v = UV.y;
	if (v >= 0.0) {
		if (p == 1) {            // box or bag: a printed panel with lines of text, a stripe below
			float panel = inside(u, 0.1, 0.9) * inside(v, 0.16, 0.6);
			c = mix(c, s, panel);
			float text = inside(u, 0.2, 0.8) * inside(v, 0.25, 0.36) + inside(u, 0.2, 0.62) * inside(v, 0.43, 0.48);
			c = mix(c, COLOR.rgb * 0.55, clamp(text, 0.0, 1.0));
			c = mix(c, s, inside(v, 0.82, 0.9));
		} else if (p == 2) {     // can: a label all round between bare metal rims
			c = mix(vec3(0.72, 0.73, 0.75), c, inside(v, 0.08, 0.92));
			c = mix(c, s, inside(v, 0.3, 0.66));
			c = mix(c, COLOR.rgb * 0.6, inside(v, 0.42, 0.52) * step(0.35, fract(u * 4.0)));
		} else if (p == 3) {     // bottle or jar: a cap and a label
			c = mix(c, s, step(v, 0.14));
			c = mix(c, s, inside(v, 0.46, 0.8));
			c = mix(c, COLOR.rgb * 0.5, inside(v, 0.56, 0.66) * step(0.3, fract(u * 4.0)));
		}
	}
	if (p == 4) {                // meat cut: a fat rim and marbling
		float r = length(at.xz) * 2.0;
		float vein = sin(at.x * 21.0 + sin(at.z * 17.0) * 2.5) * sin(at.z * 13.0 + at.x * 6.0);
		c = mix(c, s, max(smoothstep(0.8, 0.88, r), smoothstep(0.72, 0.9, vein) * 0.6));
	} else if (p == 5) {         // stripes along x: fillets, sausages, melons
		c = mix(c, s, smoothstep(0.55, 0.8, sin(at.x * 34.0 + abs(at.z) * 9.0)));
	} else if (p == 6) {         // fish: dark back, pale belly
		c = mix(s, c, smoothstep(0.35, 0.6, at.y));
	} else if (p == 7) {         // speckled: bread crust, potatoes, mince
		c = mix(c, s, step(0.62, fract(sin(dot(floor(at * 11.0), vec3(12.99, 78.23, 37.7))) * 43758.5)) * 0.55);
	}
	ALBEDO = lin(c);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
