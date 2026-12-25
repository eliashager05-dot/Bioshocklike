shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

// Heavy striped cloth of awnings and stall roofs. UV: metres, y down the slope; UV2 as in surface.gdshader (unused).

uniform sampler2DArray albedo_maps : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray normal_maps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray orm_maps : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.6, 0.1, 0.1);
uniform float through = 0.55;  // How much sun the cloth lets pass.

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = vec3(UV * 6.0, 6.0);  // The linen layer.
	vec3 weave = texture(albedo_maps, at).rgb;
	vec2 bump = texture(normal_maps, at).rg * 2.0 - 1.0;
	float fold = texture(noise, vec2(place.x + place.z, place.y * 0.35) * 0.55).r;
	float fold_x = texture(noise, vec2(place.x + place.z + 0.03, place.y * 0.35) * 0.55).r;
	float stain = texture(noise, vec2(place.x + place.z, place.y) * 0.21 + 0.4).r;
	vec3 n = NORMAL;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0) + n * 0.01, n));
	vec3 up = cross(n, side);
	NORMAL = normalize(n + side * (bump.x * 0.55 + (fold - fold_x) * 5.0) + up * bump.y * 0.55);
	vec3 color = tint * weave * 1.42;
	color *= 0.86 + fold * 0.28;
	color = mix(color, color * vec3(0.78, 0.72, 0.62) + 0.015, smoothstep(0.5, 0.8, stain) * 0.55);  // Faded and rained on.
	ALBEDO = color;
	BACKLIGHT = tint * through;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	AO = texture(orm_maps, at).r;
	AO_LIGHT_AFFECT = 0.3;
}
