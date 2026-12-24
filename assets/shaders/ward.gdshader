shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// The second face: thin glaze with hairline cracks, visible mostly towards the edges of the view.
uniform float strength = 1.0;
uniform float flash = 0.0;

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float cracks(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + cell(g + o) - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return 1.0 - smoothstep(0.0, 0.05 + 0.05 * flash, b - a);
}

void fragment() {
	vec2 s = SCREEN_UV - 0.5;
	float edge = smoothstep(0.28, 0.72, length(s * vec2(1.25, 1.0)));
	float net = cracks(UV * vec2(26.0, 13.0)) * (1.0 - strength * 0.8);
	vec3 glaze = mix(vec3(0.55, 0.78, 1.0), vec3(1.0, 0.8, 0.55), flash);
	ALBEDO = glaze * (edge * (0.22 + 0.5 * flash) + net * (0.05 + 0.3 * flash)) * step(0.001, strength);
	ALPHA = 1.0;
}
