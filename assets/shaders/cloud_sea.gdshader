shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The sea of clouds under Vesperine: a displaced plane, shaded as a soft volume lit by a low sun.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 drift = vec2(0.0);
uniform vec3 sun_direction = vec3(-0.75, 0.24, -0.62);
uniform vec3 lit : source_color = vec3(1.0, 0.83, 0.68);
uniform vec3 shade : source_color = vec3(0.56, 0.47, 0.62);
uniform vec3 horizon : source_color = vec3(0.98, 0.84, 0.73);
uniform float height = 130.0;

varying vec3 place;

float relief(vec2 p) {
	float a = textureLod(noise, p / 5200.0 + TIME * 0.0002, 0.0).r;
	float b = textureLod(noise, p / 1700.0 - TIME * 0.0003, 0.0).r;
	float c = textureLod(noise, p / 520.0 + TIME * 0.0006, 0.0).r;
	float d = textureLod(noise, p / 170.0, 0.0).r;
	return a * 0.6 + abs(b - 0.5) * 0.7 + c * 0.22 + d * 0.07;
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - drift;
	VERTEX.y += (relief(p) - 0.6) * height;
	place = vec3(p.x, VERTEX.y, p.y);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (length(world.xz) < 3.6 && world.y > -46.0) {
		discard;  // Never inside the rocket, which stands at the origin.
	}
	float distance_here = length(VERTEX);
	float e = 14.0 + distance_here * 0.012;
	float here = relief(place.xz);
	vec3 n = normalize(vec3(here - relief(place.xz + vec2(e, 0.0)), e / height * 0.75, here - relief(place.xz + vec2(0.0, e))));
	vec3 sun = normalize(sun_direction);
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(-normalize(VERTEX), 0.0)).xyz);
	float light = clamp(dot(n, sun) * 0.75 + 0.42, 0.0, 1.0);
	light = mix(light, 1.0, smoothstep(0.6, 1.0, here) * 0.35);
	float through = pow(max(dot(-look, sun), 0.0), 5.0);
	vec3 color = mix(shade, lit, light) + vec3(1.0, 0.5, 0.18) * through * (0.35 + 0.5 * light);
	ALBEDO = mix(color, horizon + vec3(0.5, 0.22, 0.04) * through, smoothstep(900.0, 6500.0, distance_here));
}
