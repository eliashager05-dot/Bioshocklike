shader_type sky;
render_mode use_half_res_pass;

// Winter night with a moon, broken cloud and one wrong thing: a patch of warm evening light
// straight overhead, where the city hangs above the clouds.

uniform vec3 zenith_color : source_color = vec3(0.012, 0.022, 0.05);
uniform vec3 horizon_color : source_color = vec3(0.07, 0.1, 0.16);
uniform vec3 cloud_color : source_color = vec3(0.13, 0.17, 0.25);
uniform vec3 city_glow : source_color = vec3(1.0, 0.66, 0.32);
uniform float city_glow_strength = 0.16;
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	vec3 dir = EYEDIR;
	float up = max(dir.y, 0.0);
	vec3 color = mix(horizon_color, zenith_color, pow(up, 0.45));

	vec2 uv = dir.xz / (up + 0.22);
	float cloud = texture(cloud_noise, uv * 0.11 + TIME * 0.0007).r * 0.65
			+ texture(cloud_noise, uv * 0.31 - TIME * 0.0011).r * 0.35;
	cloud = smoothstep(0.42, 0.72, cloud) * smoothstep(0.0, 0.18, up);

	if (!AT_CUBEMAP_PASS) {
		vec3 cell = floor(dir * 190.0);
		float star = step(0.9975, hash(cell)) * smoothstep(0.55, 0.1, length(fract(dir * 190.0) - 0.5));
		color += star * hash(cell + 3.0) * 1.3 * (1.0 - cloud) * smoothstep(0.02, 0.3, up);
	}

	if (LIGHT0_ENABLED) {
		float moon = dot(dir, LIGHT0_DIRECTION);
		float crater = texture(cloud_noise, dir.xy * 9.0).r;
		color += vec3(0.85, 0.9, 1.0) * smoothstep(0.99955, 0.99965, moon) * (1.4 + crater) * (1.0 - cloud * 0.85);
		color += vec3(0.35, 0.45, 0.65) * pow(max(moon, 0.0), 90.0) * 0.35;
		color += cloud_color * cloud * (0.35 + 1.1 * pow(max(moon, 0.0), 6.0));
	} else {
		color += cloud_color * cloud * 0.4;
	}

	float overhead = pow(max(dot(dir, normalize(vec3(0.05, 1.0, -0.32))), 0.0), 26.0);
	color += city_glow * overhead * city_glow_strength * (0.35 + cloud);
	COLOR = color;
}
