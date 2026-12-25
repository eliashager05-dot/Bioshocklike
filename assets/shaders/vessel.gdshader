shader_type spatial;

// Glass vessel with a memory in it: a bright core that drifts like smoke, darker rims, a hard gleam on the glass.

uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.2);
uniform float energy = 2.4;
uniform float grain = 3.0;  // Swirls per metre.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 place;
varying vec3 facing;

void vertex() {
	mat4 to_world = MODEL_MATRIX;
	place = (to_world * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(to_world) * NORMAL);
}

void fragment() {
	float front = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 way = normalize(place - CAMERA_POSITION_WORLD);
	// Two veils at different depths behind the glass.
	vec3 deep = place + way * 0.12;
	vec2 a = vec2(place.x + place.z * 0.7, place.y) * grain * 0.13 + vec2(0.004, -0.013) * TIME;
	vec2 b = vec2(deep.z - deep.x * 0.6, deep.y) * grain * 0.21 + vec2(-0.007, -0.009) * TIME;
	float veil = texture(noise, a).r * 0.6 + texture(noise, b).r * 0.4;
	veil = smoothstep(0.18, 0.86, veil);
	float far = smoothstep(18.0, 60.0, length(place - CAMERA_POSITION_WORLD));
	float light = mix(0.32 + 0.78 * front * front + 0.55 * veil * front, 1.0, far);
	vec3 hot = mix(glow, vec3(1.0, 0.88, 0.7), 0.22 * veil * front * (1.0 - far));
	ALBEDO = glow * 0.35;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	EMISSION = hot * energy * light;
}
