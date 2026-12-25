shader_type spatial;
render_mode cull_back;

// Goods on the shelves of the shops. One material for all of them: every vertex says which surface of the arrays it
// shows and in which colour, every piece brings its own shade and the number of its label.
// COLOR.rgb: tint, COLOR.a: how much of the piece's own colour it takes. UV: metres on the surface, or 0..1 on a label.
// UV2.x: layer (8 = lit glass, 9 = printed label, 10 = dark paint).
// INSTANCE_CUSTOM.rgb: colour of the piece, .a: number of its label.

uniform sampler2DArray albedo_maps : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray normal_maps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray orm_maps : repeat_enable, filter_linear_mipmap;
uniform sampler2D labels : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float glow = 1.0;

varying flat vec4 own;
varying flat vec2 shift;
varying vec3 local;

const float METRES[8] = {0.32, 0.3, 0.14, 0.24, 0.2, 0.22, 0.085, 0.13};  // Size of one repeat.

void vertex() {
	own = INSTANCE_CUSTOM;
	shift = fract(MODEL_MATRIX[3].xz * 7.31);  // No two pieces show the same scratches.
	local = VERTEX;
}

void fragment() {
	int layer = int(UV2.x + 0.5);
	vec3 tint = mix(COLOR.rgb, COLOR.rgb * own.rgb, COLOR.a);
	float ground = 1.0 - smoothstep(0.0, 0.045, local.y);
	float shade = mix(1.0, 0.34, ground * ground);  // Dark where it touches the board.
	if (layer == 8) {
		float swirl = texture(noise, local.xz * 1.4 + local.y * 1.1 + shift + TIME * 0.012).r;
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 warm = mix(vec3(1.0, 0.3, 0.05), vec3(1.0, 0.6, 0.24), swirl) * own.rgb;
		ALBEDO = warm * 0.2;
		EMISSION = warm * (0.16 + 0.75 * pow(facing, 1.6) * (0.3 + swirl)) * glow;
		ROUGHNESS = 0.05;
		SPECULAR = 0.7;
	} else if (layer == 9) {
		float cell = floor(own.a * 15.99);
		vec2 at = (clamp(UV, 0.004, 0.996) + vec2(mod(cell, 4.0), floor(cell / 4.0))) * 0.25;
		vec3 print = texture(labels, at).rgb;
		vec3 fibre = texture(albedo_maps, vec3(UV * 0.4 + shift, 5.0)).rgb;
		ALBEDO = print * mix(vec3(1.0), fibre, 0.55);
		ROUGHNESS = 0.72;
		AO = shade;
	} else {
		vec3 at = vec3(UV / METRES[layer] + shift, float(layer));
		vec3 orm = texture(orm_maps, at).rgb;
		ALBEDO = texture(albedo_maps, at).rgb * tint;
		vec2 bump = texture(normal_maps, at).rg;
		NORMAL_MAP = vec3(bump, 1.0);
		NORMAL_MAP_DEPTH = 1.0;
		ROUGHNESS = orm.g;
		METALLIC = orm.b;
		AO = orm.r * shade;
		if (layer == 3) {  // The glaze lies on top of the clay.
			CLEARCOAT = 0.6;
			CLEARCOAT_ROUGHNESS = 0.06;
		}
	}
	AO_LIGHT_AFFECT = 0.75;
}
