shader_type spatial;
render_mode depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap;

// One drop or puff of mist of water_drops.gdshader: a card towards the eye, drawn out along its flight.

varying float mist;
varying float age;

void vertex() {
	mist = INSTANCE_CUSTOM.x;
	age = INSTANCE_CUSTOM.y;
	float size = INSTANCE_CUSTOM.z * (mist > 0.5 ? 0.6 + age * 1.2 : 1.0);
	vec4 middle = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec2 along = vec2(0.0, 1.0);
	float stretch = mist > 0.5 ? 1.0 : 1.9;
	POSITION = PROJECTION_MATRIX * (middle + vec4(VERTEX.xy * size * vec2(1.0, stretch), 0.0, 0.0));
	VERTEX = vec3(0.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float soft = mist > 0.5 ? pow(max(1.0 - d, 0.0), 1.5) * 0.055 * (1.0 - age) : smoothstep(1.0, 0.55, d) * (0.45 + 0.5 * smoothstep(0.25, 0.7, d - UV.y * 0.3 + 0.3));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.8));
	ALBEDO = vec3(0.9, 0.95, 0.97);
	ALPHA = soft;
	BACKLIGHT = vec3(0.5);
	ROUGHNESS = 0.15;
}
