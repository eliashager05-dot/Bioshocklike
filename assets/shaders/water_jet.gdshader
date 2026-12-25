shader_type spatial;
render_mode cull_back, depth_draw_never, diffuse_lambert_wrap, specular_schlick_ggx;

// Water in flight. UV.x runs around the jet, UV.y is the time since the nozzle in seconds, so everything that is
// carried along moves with the real speed of the water. UV2.x goes from 0 at the nozzle to 1 where it lands.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float thickness = 1.0;

varying float flown;
varying float since;
varying float own;

float lumps(float s, float a, float t) {
	float x = (s - t) * 1.0;
	return sin(x * 61.0 + a) * 0.5 + sin(x * 97.0 + a * 2.0 + 1.3) * 0.32 + sin(x * 151.0 - a + own) * 0.25;
}

void vertex() {
	flown = UV2.x;
	since = UV.y;
	own = UV2.y * 2.399;
	float loose = smoothstep(0.1, 1.0, flown);
	float beat = 1.0 + 0.05 * sin(TIME * 5.0 + own);  // The pump is not quite steady.
	VERTEX += NORMAL * lumps(since, UV.x * TAU, TIME) * mix(0.003, 0.017, loose) * thickness;
	VERTEX.y += (beat - 1.0) * flown * (1.0 - flown) * 0.9;
	VERTEX.xz += vec2(sin(TIME * 2.3 + own), cos(TIME * 1.9 + own)) * 0.012 * flown;
}

void fragment() {
	float s = since - TIME;
	float strands = texture(noise, vec2(UV.x * 0.55 + own, s * 0.42)).r;
	float fine = texture(noise, vec2(UV.x * 1.6 - own, s * 1.35 + 0.3)).r;
	float loose = smoothstep(0.15, 1.0, flown);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float skin = pow(1.0 - facing, 1.6);
	float white = smoothstep(0.46, 0.72, strands * 0.55 + fine * 0.5 + loose * 0.14);
	NORMAL = normalize(NORMAL + (vec3(fine, strands, 0.5) - 0.5) * 0.9);
	ALBEDO = mix(vec3(0.5, 0.62, 0.66), vec3(0.93, 0.96, 0.97), white);
	float holes = smoothstep(0.1, 0.34, fine * 0.7 + strands * 0.5 + (1.0 - loose) * 0.6 - loose * 0.16);
	ALPHA = clamp(0.1 + skin * 0.45 + white * mix(0.22, 0.6, loose), 0.0, 0.92) * holes * smoothstep(0.0, 0.05, facing + 0.03);
	ALPHA *= 1.0 - smoothstep(0.96, 1.0, flown) * 0.6;
	BACKLIGHT = vec3(0.35, 0.4, 0.42);
	SPECULAR = 0.6;
	ROUGHNESS = 0.08;
}
