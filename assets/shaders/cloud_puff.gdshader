shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Soft billboard cloud for a MultiMesh. Shaded like a lit ball; fades near the camera and at geometry.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 sun_direction = vec3(-0.75, 0.24, -0.62);
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.72);
uniform vec3 shade : source_color = vec3(0.6, 0.5, 0.63);
uniform float opacity = 0.55;

varying float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.6180339);
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 view = (VIEW_MATRIX * vec4(centre, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(view, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(noise, UV * 0.4 + seed * 7.0 + TIME * 0.0015).r * 0.6 + texture(noise, UV * 1.3 + seed * 3.0).r * 0.4;
	float alpha = smoothstep(1.0, 0.15, r + (0.5 - n) * 1.1);
	vec3 ball = normalize(vec3(p.x, -p.y, sqrt(max(1.0 - r * r, 0.02)))) + vec3(n - 0.5, 0.5 - n, 0.0) * 0.9;
	vec3 sun = normalize((VIEW_MATRIX * vec4(normalize(sun_direction), 0.0)).xyz);
	float light = clamp(dot(normalize(ball), sun) * 0.5 + 0.5, 0.0, 1.0);
	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = mix(shade, lit, light) + vec3(0.5, 0.24, 0.08) * pow(max(-sun.z, 0.0), 3.0) * light;
	ALPHA = alpha * opacity * smoothstep(0.0, 18.0, gap) * smoothstep(6.0, 60.0, -VERTEX.z);
}
