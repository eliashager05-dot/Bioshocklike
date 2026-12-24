shader_type canvas_item;
// Red vignette: a flash from the side the hit came from, and a slow pulse at low health.
uniform float flash = 0.0;
uniform float low = 0.0;
uniform vec2 side = vec2(0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.55, 1.45, length(p));
	float toward = side == vec2(0.0) ? 1.0 : 0.25 + 1.1 * max(dot(normalize(p + 1e-4), side), 0.0);
	float pulse = low * (0.45 + 0.2 * sin(TIME * 5.0));
	COLOR = vec4(0.32, 0.015, 0.01, clamp(edge * (flash * toward * 1.3 + pulse), 0.0, 0.85));
}
