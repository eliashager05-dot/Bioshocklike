shader_type sky;
render_mode use_half_res_pass;

// One sky for the whole journey: winter night below (dawn = 0), endless golden afternoon above (dawn = 1).

uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform float flash = 0.0;
uniform vec3 sun_direction = vec3(-0.75, 0.24, -0.62);
uniform vec3 moon_direction = vec3(0.32, 0.62, 0.78);
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
uniform sampler3D cloud_body : repeat_enable, filter_linear_mipmap;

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
	vec3 shade = mix(vec3(0.5, 0.56, 0.74), vec3(0.78, 0.56, 0.46), close);
	vec3 bright = mix(vec3(1.32, 1.12, 0.98), vec3(1.75, 1.3, 0.82), close);
	return vec4(mix(shade, bright, lit), density);
}

const float LOW = 1500.0;  // Height of the cloud layer above the city.
const float HIGH = 4300.0;
const float ROUND = 90000.0;  // Bends the layer down to the horizon.

float shell(vec3 dir, float h) {
	float b = dir.y * ROUND;
	return -b + sqrt(b * b + 2.0 * ROUND * h + h * h);
}

float density(vec3 p, bool fine) {
	float h = (p.y - LOW + dot(p.xz, p.xz) / (2.0 * ROUND)) / (HIGH - LOW);
	if (h < 0.0 || h > 1.0) {
		return 0.0;
	}
	vec2 wind = p.xz + vec2(TIME * 9.0, TIME * 4.0);
	float field = textureLod(cloud_noise, wind / 46000.0 + 0.21, 0.0).r * 0.72 + textureLod(cloud_noise, wind / 13000.0 + 0.6, 0.0).r * 0.28;
	float cover = smoothstep(0.47, 0.82, field);
	float d = cover * 1.35 - 0.06 - h * 0.95 - smoothstep(0.05, 0.0, h) * 0.6;
	if (cover < 0.01 || d < 0.0) {
		return 0.0;
	}
	vec3 q = vec3(wind.x, p.y * 1.15, wind.y) / 4600.0;
	d -= (1.0 - textureLod(cloud_body, q, 0.0).r) * 0.62;
	if (fine && d > -0.1) {
		d += (textureLod(cloud_body, q * 3.7, 0.0).r - 0.62) * 0.34 + (textureLod(cloud_body, q * 11.3, 0.0).r - 0.62) * 0.15;
	}
	return max(d, 0.0);
}

// Marches through the cumulus layer. Returns premultiplied light and coverage.
vec4 cumulus(vec3 dir, vec3 sun, float jitter, int steps) {
	if (dir.y < 0.004) {
		return vec4(0.0);
	}
	float from = shell(dir, LOW);
	float to = min(shell(dir, HIGH), from + 14000.0);
	float stride = (to - from) / float(steps);
	float close = dot(dir, sun);
	float forward = 0.55 + 1.3 * pow(max(close, 0.0), 6.0) + 2.2 * pow(max(close, 0.0), 40.0);
	vec3 bright = vec3(1.6, 1.08, 0.74) * forward + vec3(0.3, 0.25, 0.26);
	vec3 above = vec3(0.34, 0.4, 0.66);
	vec3 below = vec3(0.4, 0.28, 0.42);
	vec3 light = vec3(0.0);
	float clear = 1.0;
	float first = 0.0;
	for (int i = 0; i < steps; i++) {
		float t = from + (float(i) + jitter) * stride;
		vec3 p = dir * t;
		float d = density(p, true);
		if (d <= 0.0) {
			continue;
		}
		if (first == 0.0) {
			first = t;
		}
		float shadow = density(p + sun * 190.0, true) * 190.0 + density(p + sun * 520.0, false) * 420.0 + density(p + sun * 1300.0, false) * 700.0;
		float lit = exp(-shadow * 0.0075) * 0.75 + exp(-shadow * 0.0016) * 0.25;
		float h = clamp((p.y - LOW) / (HIGH - LOW), 0.0, 1.0);
		float powder = 0.45 + 0.55 * (1.0 - exp(-d * 9.0));
		vec3 glow = bright * lit * powder + mix(below, above, h) * (0.75 + 0.5 * h);
		float gone = exp(-d * stride * 0.05);
		light += glow * clear * (1.0 - gone);
		clear *= gone;
		if (clear < 0.02) {
			break;
		}
	}
	float a = 1.0 - clear;
	vec3 haze = mix(vec3(0.95, 0.8, 0.68), vec3(1.5, 1.05, 0.66), pow(max(close, 0.0), 5.0));
	light = mix(light, haze * a, 1.0 - exp(-max(first - 9000.0, 0.0) * 0.000032));
	return vec4(light, a) * smoothstep(0.004, 0.03, dir.y);
}

vec3 evening(vec3 dir, vec4 clouds) {
	vec3 sun = normalize(sun_direction);
	float up = max(dir.y, 0.0);
	float close = max(dot(dir, sun), 0.0);
	vec3 color = mix(vec3(0.98, 0.78, 0.6), vec3(0.42, 0.62, 0.86), smoothstep(0.0, 0.17, up));
	color = mix(color, vec3(0.03, 0.17, 0.55), smoothstep(0.08, 0.58, up));
	color += vec3(1.0, 0.55, 0.22) * pow(close, 6.0) * 0.5;
	color += vec3(1.0, 0.75, 0.45) * pow(close, 90.0) * 1.2;
	color += vec3(1.0, 0.86, 0.66) * smoothstep(0.99962, 0.9998, close) * 22.0;
	float veil = smoothstep(0.42, 0.8, fbm(dir.xz / (up + 0.25) * vec2(0.05, 0.16) + TIME * 0.0004)) * smoothstep(0.08, 0.4, up);
	color = mix(color, vec3(1.0, 0.9, 0.85) * (0.95 + close * 0.6), veil * 0.3);
	vec4 far = towers(dir, sun, 5.0, 0.11, 0.17);
	color = mix(color, mix(far.rgb, vec3(0.95, 0.83, 0.76), 0.4), far.a * 0.8);
	color = color * (1.0 - clouds.a) + clouds.rgb;
	color = mix(color, vec3(0.95, 0.8, 0.68), smoothstep(0.03, -0.03, dir.y));
	return color;
}

void sky() {
	if (AT_HALF_RES_PASS) {
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec4 clouds = dawn > 0.02 ? cumulus(EYEDIR, normalize(sun_direction), jitter, 40) : vec4(0.0);
		COLOR = clouds.rgb;
		ALPHA = clouds.a;
	} else {
		vec4 clouds = vec4(0.0);
		if (dawn > 0.02) {
			clouds = AT_CUBEMAP_PASS ? cumulus(EYEDIR, normalize(sun_direction), 0.5, 10) : HALF_RES_COLOR;
		}
		vec3 color = night(EYEDIR, max(EYEDIR.y, 0.0));
		if (dawn > 0.0) {
			color = mix(color, evening(EYEDIR, clouds), dawn);
		}
		COLOR = color + vec3(0.55, 0.62, 0.8) * flash * 0.7;
	}
}
