shader_type spatial;

// Every built surface of the game. Projects its maps along the axes, so nothing needs unwrapping, and adds what
// makes a block look built: rounded worn edges, dirt that runs down from ledges, stains, colour drift.
// UV holds the position on a face in metres from its middle, UV2 half the size of that face (0 = unknown).

uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float metres = 2.0;  // Size of one repeat of the maps.
uniform float paint : hint_range(0.0, 1.0) = 0.0;  // 1 = the tint covers the map's own colour.
uniform float relief = 1.0;
uniform float fine = 0.0;  // Up close: how much a second, much finer layer of the same map takes over from the enlarged photograph.
uniform float shine = 0.0;  // Added to the roughness.
uniform float metal = -1.0;  // Below 0: from the map.
uniform float bevel = 0.022;
uniform vec4 worn : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float wear = 0.35;
uniform vec4 dirt : source_color = vec4(0.2, 0.15, 0.1, 1.0);
uniform float grime = 0.5;
uniform float drift = 0.16;
uniform bool local_space = false;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = local_space ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = local_space ? NORMAL : normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void project(vec2 uv, vec2 dx, vec2 dy, vec3 t, vec3 b, float weight, float close, inout vec3 color, inout vec3 orm, inout vec3 lean) {
	// Enlarged grains turn into gravel: blur them away and put real grains on top.
	float soft = 1.0 + close * 5.0;
	vec3 base = textureGrad(albedo_map, uv, dx * soft, dy * soft).rgb;
	orm += textureGrad(orm_map, uv, dx * soft, dy * soft).rgb * weight;
	vec2 n = textureGrad(normal_map, uv, dx * soft, dy * soft).rg * 2.0 - 1.0;
	n *= 1.0 - close * 0.55;
	if (close > 0.01) {
		vec2 uv2 = uv.yx * vec2(5.3, -5.3) + 0.37;
		vec2 dx2 = dx.yx * vec2(5.3, -5.3);
		vec2 dy2 = dy.yx * vec2(5.3, -5.3);
		vec3 grain = textureGrad(albedo_map, uv2, dx2, dy2).rgb;
		float even = textureLod(albedo_map, uv2, 7.0).g;
		base *= mix(1.0, clamp(grain.g / max(even, 0.05), 0.6, 1.4), close * 0.45);
		vec2 m = textureGrad(normal_map, uv2, dx2, dy2).rg * 2.0 - 1.0;
		n += vec2(-m.y, m.x) * close * 0.45;
	}
	color += base * weight;
	lean += (t * n.x + b * n.y) * weight;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 p = place / metres;
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec3 share = pow(abs(n), vec3(8.0));
	share /= share.x + share.y + share.z;
	vec3 color = vec3(0.0);
	vec3 orm = vec3(0.0);
	vec3 lean = vec3(0.0);
	float close = 0.0;
	if (fine > 0.0) {
		float texel = 1.0 / float(textureSize(albedo_map, 0).x);
		close = fine * (1.0 - smoothstep(0.35, 1.3, max(length(px), length(py)) / texel));
	}
	if (share.x > 0.03) {
		project(vec2(p.z, -p.y), vec2(px.z, -px.y), vec2(py.z, -py.y), vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0), share.x, close, color, orm, lean);
	}
	if (share.y > 0.03) {
		project(p.xz, px.xz, py.xz, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, -1.0), share.y, close, color, orm, lean);
	}
	if (share.z > 0.03) {
		project(vec2(p.x, -p.y), vec2(px.x, -px.y), vec2(py.x, -py.y), vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), share.z, close, color, orm, lean);
	}
	float light = dot(color, vec3(0.3, 0.55, 0.15));
	color = mix(color * tint, tint * (0.45 + light * 1.1), paint);

	// Large stains and small spots.
	vec2 flat_place = abs(n.y) > 0.7 ? place.xz : vec2(place.x + place.z, place.y);
	float wide = texture(noise, flat_place * 0.027 + 0.13).r;
	float small = texture(noise, flat_place * 0.31).r;
	color *= 1.0 + (wide - 0.5) * drift * 2.2 + (small - 0.5) * drift;
	color = mix(color, color * vec3(1.05, 0.98, 0.88), clamp((wide - 0.45) * 3.0, 0.0, 1.0) * drift * 2.0);

	float soil = 0.0;
	float edge = 0.0;
	vec3 tilt = vec3(0.0);
	float upright = 1.0 - smoothstep(0.3, 0.75, abs(n.y));
	float streak = texture(noise, vec2((place.x + place.z) * 0.83, place.y * 0.035)).r * 0.65 + texture(noise, vec2((place.x - place.z) * 2.3, place.y * 0.09)).r * 0.35;
	if (UV2.x > 0.0) {
		vec3 wx = dFdx(place);
		vec3 wy = dFdy(place);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		float area = ux.x * uy.y - uy.x * ux.y;
		if (abs(area) > 1e-12) {
			vec3 t = (wx * uy.y - wy * ux.y) / area;
			vec3 b = (wy * ux.x - wx * uy.x) / area;
			vec2 gap = UV2 - abs(UV);
			float width = min(bevel, min(UV2.x, UV2.y) * 0.45);
			width *= 0.75 + small * 0.6;
			float blur = max(length(ux), length(uy));
			float near = 1.0 - smoothstep(width * 0.5, width * 2.5, blur);
			vec2 round_off = smoothstep(vec2(width), vec2(0.0), gap) * near;
			tilt = t * sign(UV.x) * round_off.x + b * sign(UV.y) * round_off.y;
			edge = max(round_off.x, round_off.y) * smoothstep(0.38, 0.62, small);
			// Distance to the lower and the upper rim of this face.
			vec2 rise = vec2(t.y, b.y);
			float along = dot(UV, sign(rise) * step(vec2(0.7), abs(rise)));
			float half_height = dot(UV2, step(vec2(0.7), abs(rise)));
			float foot = half_height + along;
			float head = half_height - along;
			float reach = min(half_height * 1.6, 1.5);
			soil = (1.0 - smoothstep(0.0, reach * 0.5, foot * (0.7 + small * 0.6))) * 0.55;
			soil += (1.0 - smoothstep(0.0, reach, head)) * smoothstep(0.45, 0.7, streak) * 0.6;
			soil *= upright * step(0.02, half_height);
		}
	}
	soil += smoothstep(0.55, 0.85, streak) * upright * 0.18 + smoothstep(0.55, 0.8, wide) * 0.22;
	soil = clamp(soil * grime, 0.0, 0.85);
	color = mix(color, dirt.rgb * (0.5 + light), soil);
	color = mix(color, worn.rgb * (0.55 + light * 0.6), edge * wear);

	vec3 bent = normalize(n + lean * relief + tilt * 0.85);
	NORMAL = normalize((VIEW_MATRIX * vec4(local_space ? (MODEL_MATRIX * vec4(bent, 0.0)).xyz : bent, 0.0)).xyz);
	ALBEDO = color;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(orm.g + shine + soil * 0.25 - edge * wear * 0.15 + (small - 0.5) * 0.14, 0.05, 1.0);
	METALLIC = (metal < 0.0 ? orm.b : metal) * (1.0 - soil * 0.7);
}
