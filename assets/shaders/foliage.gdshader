shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

// Leaf and flower cards. COLOR.rgb tints them (grey petals fully, green leaves a little), COLOR.a is how far they sway.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec3 through : source_color = vec3(0.55, 0.62, 0.2);

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 0.7 + p.x * 0.13 + p.z * 0.17) * 0.5 + 0.5;
	vec3 sway = vec3(sin(TIME * 1.9 + p.x * 1.7 + p.y), sin(TIME * 2.7 + p.z * 2.1) * 0.4, cos(TIME * 1.6 + p.z * 1.9 + p.y * 0.7));
	VERTEX += sway * COLOR.a * (0.35 + gust) * 0.05;
}

void fragment() {
	vec4 leaf = texture(albedo_map, UV);
	float top = max(leaf.r, max(leaf.g, leaf.b));
	float grey = 1.0 - smoothstep(0.02, 0.12, (top - min(leaf.r, min(leaf.g, leaf.b))) / max(top, 0.01));
	vec3 color = mix(leaf.rgb * mix(vec3(1.0), COLOR.rgb * 1.6, 0.45), leaf.rgb * COLOR.rgb, grey);
	vec2 lod = textureQueryLod(albedo_map, UV);
	ALPHA = clamp(leaf.a * (1.0 + max(lod.x, 0.0) * 0.28), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	vec2 bump = texture(normal_map, UV).rg * 2.0 - 1.0;
	NORMAL = normalize(n + vec3(bump * vec2(1.0, 1.0), 0.0) * 0.55);
	ALBEDO = color;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
	BACKLIGHT = mix(through * leaf.rgb * 1.6, color * 0.35, grey);
	AO = 1.0;
}
