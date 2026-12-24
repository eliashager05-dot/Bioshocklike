shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// Torn cloud racing past the rocket: a cylinder around the hull with two layers of scrolling noise.

uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float travel = 0.0;  // Metres climbed, so the wisps follow the real speed.
uniform float flash = 0.0;
uniform float dawn = 0.0;

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	vec2 near = vec2(UV.x * 3.0, (height + travel) * 0.012);
	vec2 far = vec2(UV.x * 5.0 + 0.4, (height + travel * 0.45) * 0.02);
	float body = texture(cloud_noise, near).r * 0.6 + texture(cloud_noise, near * vec2(3.0, 2.0) + 0.3).r * 0.4;
	float back = texture(cloud_noise, far).r;
	float torn = smoothstep(0.42, 0.72, body);
	float haze = smoothstep(0.35, 0.75, back);
	vec3 storm = mix(vec3(0.012, 0.016, 0.03), vec3(0.075, 0.09, 0.135), torn * 0.75 + haze * 0.25);
	storm += vec3(0.65, 0.75, 1.0) * flash * (0.15 + 0.9 * torn * haze + 0.25 * haze);
	vec3 evening = mix(vec3(0.95, 0.66, 0.46), vec3(1.35, 1.05, 0.8), torn);
	ALBEDO = mix(storm, evening, dawn);
	ALPHA = clamp(amount * (0.25 + torn * 0.75 + haze * 0.3) * 1.3, 0.0, 1.0) * smoothstep(60.0, 40.0, abs(height));
}
