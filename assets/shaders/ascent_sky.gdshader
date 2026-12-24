shader_type sky;
render_mode use_half_res_pass;

// One sky for the whole journey: winter night below (dawn = 0), endless evening above (dawn = 1).

uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform float flash = 0.0;
uniform vec3 sun_direction = vec3(-0.75, 0.24, -0.62);
uniform vec3 moon_direction = vec3(0.32, 0.62, 0.78);
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float fbm(vec2 uv) {
	return textureLod(cloud_noise, uv, 0.0).r * 0.55 + textureLod(cloud_noise, uv * 2.7 + 0.31, 0.0).r * 0.28
			+ textureLod(cloud_noise, uv * 7.1 + 0.77, 0.0).r * 0.17;
}

vec3 night(vec3 dir, float up) {
	vec3 color = mix(vec3(0.045, 0.065, 0.11), vec3(0.008, 0.014, 0.034), pow(up, 0.45));
	float cloud = smoothstep(0.42, 0.66, fbm(dir.xz / (up + 0.22) * 0.11 + TIME * 0.0007)) * smoothstep(0.0, 0.18, up);
	if (!AT_CUBEMAP_PASS) {
		vec3 cell = floor(dir * 190.0);
		color += step(0.9975, hash(cell)) * smoothstep(0.55, 0.1, length(fract(dir * 190.0) - 0.5)) * (1.0 - cloud) * smoothstep(0.02, 0.3, up);
	}
	float moon = max(dot(dir, normalize(moon_direction)), 0.0);
	color += vec3(0.85, 0.9, 1.0) * smoothstep(0.99955, 0.99965, moon) * 1.6 * (1.0 - cloud);
	color += vec3(0.1, 0.13, 0.19) * cloud * (0.35 + 1.1 * pow(moon, 6.0));
	float overhead = pow(max(dir.y, 0.0), 18.0);  // The light of the city, straight above.
	color += vec3(1.0, 0.62, 0.3) * overhead * 0.3 * (0.4 + cloud);
	return color;
}

// Towering cumulus standing on the horizon, lit from the side of the sun.
vec4 towers(vec3 dir, vec3 sun, float scale, float height, float seed) {
	float angle = atan(dir.x, -dir.z) / TAU;
	vec2 uv = vec2(angle * scale + seed, dir.y * scale * 0.16);
	float crest = height * (0.25 + 1.5 * smoothstep(0.3, 0.75, textureLod(cloud_noise, vec2(angle * scale * 0.25 + seed, seed), 0.0).r));
	float body = fbm(uv);
	float density = smoothstep(0.0, 0.055, (crest - dir.y) + (body - 0.5) * height * 1.5);
	float side = sign(dir.z * sun.x - dir.x * sun.z);
	vec2 toward = vec2(side * 0.018, 0.02);
	float lit = clamp((body - fbm(uv + toward)) * 5.0 + 0.45 + dir.y * 0.8, 0.0, 1.0);
	float close = pow(max(dot(dir, sun), 0.0), 5.0);
	vec3 shade = mix(vec3(0.36, 0.3, 0.42), vec3(0.75, 0.46, 0.36), close);
	vec3 bright = mix(vec3(1.0, 0.8, 0.64), vec3(1.7, 1.15, 0.62), close);
	return vec4(mix(shade, bright, lit), density);
}

vec3 evening(vec3 dir) {
	vec3 sun = normalize(sun_direction);
	float up = max(dir.y, 0.0);
	float close = max(dot(dir, sun), 0.0);
	vec3 color = mix(vec3(1.0, 0.66, 0.42), vec3(0.62, 0.6, 0.68), smoothstep(0.0, 0.22, up));
	color = mix(color, vec3(0.16, 0.3, 0.52), smoothstep(0.12, 0.85, up));
	color += vec3(1.0, 0.55, 0.22) * pow(close, 6.0) * 0.55;
	color += vec3(1.0, 0.75, 0.45) * pow(close, 90.0) * 1.2;
	color += vec3(1.0, 0.86, 0.66) * smoothstep(0.99962, 0.9998, close) * 22.0;
	float veil = smoothstep(0.45, 0.8, fbm(dir.xz / (up + 0.25) * vec2(0.05, 0.16) + TIME * 0.0004)) * smoothstep(0.08, 0.4, up);
	color = mix(color, vec3(1.0, 0.76, 0.66) * (1.0 + close * 0.6), veil * 0.55);
	vec4 far = towers(dir, sun, 5.0, 0.13, 0.17);
	color = mix(color, mix(far.rgb, vec3(1.0, 0.7, 0.5), 0.35), far.a * 0.85);
	vec4 near = towers(dir, sun, 3.0, 0.2, 0.61);
	color = mix(color, near.rgb, near.a * 0.92);
	color = mix(color, vec3(0.95, 0.66, 0.48), smoothstep(0.03, -0.03, dir.y));
	return color;
}

void sky() {
	vec3 color = mix(night(EYEDIR, max(EYEDIR.y, 0.0)), evening(EYEDIR), dawn);
	COLOR = color + vec3(0.55, 0.62, 0.8) * flash * 0.7;
}
