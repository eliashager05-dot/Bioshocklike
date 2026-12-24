shader_type canvas_item;
// The evening face from inside: soft dark rims around two eye openings, hairline cracks when it breaks.
uniform float worn = 0.0;
uniform float cracked = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float crack(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = cell + vec2(float(x), float(y));
			float d = distance(p, o + vec2(hash(o), hash(o + 7.3)));
			if (d < first) { second = first; first = d; } else if (d < second) { second = d; }
		}
	}
	return 1.0 - smoothstep(0.0, 0.035, second - first);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float brow = p.y * 0.9 + 0.12 * cos(p.x * 3.1);
	float eyes = pow(abs(p.x) / 1.08, 4.0) + pow(abs(brow) / 1.12, 4.0);
	float nose = (1.0 - smoothstep(0.03, 0.2, abs(p.x))) * smoothstep(0.62, 1.1, p.y);
	float rim = max(smoothstep(0.62, 1.25, eyes), nose);
	float line = crack(p * vec2(3.4, 2.0)) * cracked;
	vec3 color = mix(vec3(0.025, 0.02, 0.018), vec3(0.95, 0.88, 0.75), line * 0.8);
	COLOR = vec4(color, clamp(max(rim * 0.94, line * 0.75) * worn, 0.0, 1.0));
}
