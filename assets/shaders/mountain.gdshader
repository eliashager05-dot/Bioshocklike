shader_type spatial;

// Snow on gentle slopes, bare rock on steep ones. World-space triplanar.

uniform sampler2D snow_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float snow_scale = 0.22;
uniform float rock_scale = 0.09;
uniform bool local_space = false;  // For terrain that moves.

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = local_space ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

vec4 sides(sampler2D map, vec3 p, vec3 w) {
	return (texture(map, p.zy) * w.x + texture(map, p.xy) * w.z) / max(w.x + w.z, 0.001);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 w = pow(abs(n), vec3(4.0));
	vec3 rock_p = world_position * rock_scale;
	vec3 rock = sides(rock_albedo, rock_p, w).rgb * mix(0.7, 1.25, sides(rock_albedo, rock_p * 0.23, w).b * 3.0);
	vec3 rock_n = sides(rock_normal, rock_p, w).xyz;
	vec2 snow_uv = world_position.xz * snow_scale;
	vec3 snow = texture(snow_albedo, snow_uv).rgb * 0.78;
	vec3 snow_n = texture(snow_normal, snow_uv).xyz;
	float cover = smoothstep(0.56, 0.72, n.y + (rock.g - 0.12) * 0.9 + (rock_n.y - 0.5) * 0.45);
	ALBEDO = mix(rock, snow, cover);
	ROUGHNESS = mix(0.88, 0.7, cover);
	// Perturb in world space so one path serves every projection.
	vec3 bump = mix(vec3(rock_n.x - 0.5, rock_n.y - 0.5, rock_n.x - 0.5) * 1.5,
			vec3(snow_n.x - 0.5, 0.0, 0.5 - snow_n.y) * 0.8, cover);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bump), 0.0)).xyz);
}
