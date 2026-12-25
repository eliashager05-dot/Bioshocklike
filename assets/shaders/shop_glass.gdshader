shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, shadows_disabled;

// Pane of a shop window. Only adds what a pane adds: the mirrored sky and street at a flat angle, a glint, some dust.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 look = normalize(place - CAMERA_POSITION_WORLD);
	vec2 flat_place = vec2(place.x + place.z, place.y);
	// Rolled glass is never quite even.
	float a = texture(noise, flat_place * 0.21).r;
	float b = texture(noise, flat_place * 0.21 + 0.37).r;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 bent = normalize(n + side * (a - 0.5) * 0.06 + vec3(0.0, (b - 0.5) * 0.05, 0.0));
	vec3 way = reflect(look, bent);
	float mirror = 0.055 + 0.85 * pow(1.0 - clamp(-dot(look, bent), 0.0, 1.0), 5.0);
	// The houses across the street hide the sky up to their roofs.
	float roof = 0.52 + 0.1 * step(0.5, fract((way.x + way.z) * 1.7)) + 0.05 * step(0.5, fract((way.x - way.z) * 4.1));
	vec3 street = mix(vec3(0.16, 0.13, 0.11), vec3(0.34, 0.27, 0.2), smoothstep(-0.2, 0.4, way.y));
	float sky = smoothstep(roof - 0.02, roof + 0.02, way.y);
	float dust = texture(noise, flat_place * 1.3).r * texture(noise, flat_place * 0.6 + 0.5).r;
	ALBEDO = vec3(0.5, 0.46, 0.4) * dust * 0.035;
	EMISSION = street * mirror * (1.0 - sky) * 1.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	SPECULAR = mix(0.12, 0.55, sky);
	ROUGHNESS = 0.06;
}
