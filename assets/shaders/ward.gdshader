shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Corvin's iron: a hum at the edges of the view that flares whenever the scrap catches something.
uniform float strength = 1.0;
uniform float flash = 0.0;

void fragment() {
	vec2 s = SCREEN_UV - 0.5;
	float edge = smoothstep(0.34, 0.75, length(s * vec2(1.25, 1.0)));
	float field = 0.6 + 0.4 * sin(atan(s.y, s.x) * 9.0 + TIME * 3.0) * sin(length(s) * 60.0 - TIME * 5.0);
	vec3 tint = mix(vec3(0.55, 0.66, 0.8), vec3(1.0, 0.62, 0.3), flash);
	ALBEDO = tint * edge * field * (0.12 + 0.4 * flash) * step(0.001, strength);
	ALPHA = 1.0;
}
