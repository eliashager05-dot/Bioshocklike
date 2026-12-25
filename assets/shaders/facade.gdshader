shader_type spatial;

// A whole house front on one flat face: storeys, arched and straight windows with surrounds, string courses,
// pilasters, curtains, lamps behind some panes. For everything the player only sees from afar.
// UV: metres from the middle of the face, UV2: half its size. Round towers unroll their mantle.

uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 trim : source_color = vec3(0.78, 0.7, 0.57);
uniform float metres = 3.0;
uniform float pitch = 2.7;  // Wished distance of the windows.
uniform float storey = 3.9;
uniform float lit_share = 0.3;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

varying flat vec3 origin;

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + round(NORMAL * 3.0) * 7.0;
}

void fragment() {
	vec2 size = UV2 * 2.0;
	vec2 p = UV + UV2;  // From the lower left corner.
	vec3 wall = texture(albedo_map, UV / metres * vec2(1.0, -1.0)).rgb * tint;
	float wide = texture(noise, UV * 0.021 + origin.xz * 0.01).r;
	float streak = texture(noise, vec2(UV.x * 0.4, UV.y * 0.02) + origin.zx * 0.013).r;
	wall *= 0.86 + wide * 0.3;
	vec3 color = wall;
	vec2 lean = vec2(0.0);
	float rough = 0.85;
	vec3 glow = vec3(0.0);
	float ao = 1.0;
	if (size.x > 2.2 && size.y > 2.6) {
		float columns = max(floor(size.x / pitch + 0.35), 1.0);
		float floors = max(floor((size.y - 0.5) / storey + 0.25), 1.0);
		vec2 cell = vec2(size.x / columns, (size.y - 0.5) / floors);
		vec2 id = vec2(floor(p.x / cell.x), min(floor(p.y / cell.y), floors - 1.0));
		vec2 q = vec2((fract(p.x / cell.x) - 0.5) * cell.x, p.y - id.y * cell.y);  // Metres in the cell, x from its middle.
		float blur = max(fwidth(UV.y), fwidth(UV.x)) * 0.7 + 0.008;
		bool ground = id.y < 0.5;
		bool noble = id.y == 1.0 && floors > 2.0;
		float half_w = min(cell.x * (ground ? 0.33 : 0.235), ground ? 1.25 : 0.72);
		float sill = ground ? 0.55 : cell.y * 0.25;
		float head = cell.y * (ground ? 0.8 : (noble ? 0.86 : 0.8));
		bool arch = ground || (hash(vec2(columns, floors) + floor(origin.xz)) > 0.5 && noble);
		float spring = arch ? head - half_w : head;
		vec2 d = vec2(abs(q.x) - half_w, max(sill - q.y, q.y - spring));
		float hole = arch && q.y > spring ? length(vec2(q.x, q.y - spring)) - half_w : max(d.x, d.y);
		float frame = 0.2;
		float in_frame = smoothstep(frame + blur, frame - blur, hole);
		float open = smoothstep(blur, -blur, hole);
		// Pilasters between every window, string course above every storey.
		float pil = smoothstep(cell.x * 0.5 - 0.2 - blur, cell.x * 0.5 - 0.2 + blur, abs(q.x)) * (ground ? 0.0 : 1.0);
		float course = smoothstep(cell.y - 0.34 - blur, cell.y - 0.34 + blur, q.y);
		float hood = noble || ground ? 0.0 : smoothstep(half_w + 0.32 + blur, half_w + 0.32 - blur, abs(q.x)) * smoothstep(0.11 + blur, 0.11 - blur, abs(q.y - head - 0.32));
		float ledge = smoothstep(half_w + 0.3 + blur, half_w + 0.3 - blur, abs(q.x)) * smoothstep(0.1 + blur, 0.1 - blur, abs(q.y - sill + 0.12));
		float deco = max(max(in_frame, max(course, pil * 0.9)), max(hood, ledge));
		// Rustication on the ground floor.
		if (ground) {
			float joint = smoothstep(0.05, 0.02, abs(fract(p.y / 0.55) - 0.5) * 0.55);
			color *= 1.0 - joint * 0.45;
		}
		color = mix(color, trim * (0.85 + wide * 0.25), deco * 0.92);
		// Relief: light from above on ledges, shade below them.
		lean.x += pil * smoothstep(0.0, 0.2, abs(abs(q.x) - cell.x * 0.5 + 0.1)) * -sign(q.x) * 0.5;
		lean.y += course * smoothstep(cell.y - 0.12, cell.y, q.y) * 0.8 - course * smoothstep(cell.y - 0.24, cell.y - 0.34, q.y) * 0.7;
		ao *= 1.0 - 0.45 * smoothstep(0.55, 0.0, cell.y - 0.34 - q.y) * (1.0 - course) * (1.0 - in_frame);
		ao *= 1.0 - 0.5 * smoothstep(0.5, 0.0, sill - 0.22 - q.y) * step(q.y, sill - 0.22) * step(abs(q.x), half_w + 0.3);
		if (open > 0.001) {
			float seed = hash(id + floor(origin.xz) * 0.37 + columns);
			float bars = max(smoothstep(0.045 + blur, 0.045 - blur, abs(q.x)), smoothstep(0.045 + blur, 0.045 - blur, abs(q.y - mix(sill, spring, 0.55))));
			float x = abs(q.x) / half_w;
			float y = clamp((q.y - sill) / (head - sill), 0.0, 1.0);
			float drape = smoothstep(0.02, -0.02, mix(0.45 + 0.3 * hash(id + 3.0), 0.95, 1.0 - y) - x) * step(0.35, hash(id + 5.0));
			vec3 cloth = mix(vec3(0.75, 0.66, 0.52), vec3(0.4, 0.09, 0.07), step(0.6, hash(id + 9.0)));
			vec3 pane = mix(vec3(0.03, 0.04, 0.055), cloth * 0.5, drape);
			float recess = smoothstep(0.3, 0.0, spring - q.y) * 0.6 + smoothstep(0.2, 0.0, half_w - q.x) * 0.3;
			float burning = step(1.0 - lit_share, seed);
			vec3 inner = mix(pane, trim * 0.7, bars);
			color = mix(color, inner, open);
			glow = vec3(1.0, 0.52, 0.18) * burning * open * (1.0 - bars) * mix(1.0, 0.45, drape) * (0.7 + 0.4 * y);
			rough = mix(rough, mix(0.12, 0.8, max(bars, drape * 0.6)), open);
			ao *= 1.0 - recess * open * 0.7;
			lean += vec2(seed - 0.5, hash(id + 13.0) - 0.5) * 0.05 * open * (1.0 - bars);
		}
	}
	color = mix(color, color * vec3(0.5, 0.42, 0.36), smoothstep(0.5, 0.85, streak) * 0.45 + smoothstep(1.6, 0.0, p.y) * 0.3);
	vec3 t = normalize(dFdx(VERTEX) * dFdy(UV.y) - dFdy(VERTEX) * dFdx(UV.y));
	vec3 b = normalize(dFdy(VERTEX) * dFdx(UV.x) - dFdx(VERTEX) * dFdy(UV.x));
	float flip = sign(dFdx(UV.x) * dFdy(UV.y) - dFdy(UV.x) * dFdx(UV.y));
	NORMAL = normalize(NORMAL + (t * lean.x + b * lean.y) * flip);
	ALBEDO = color * ao;
	AO = ao;
	ROUGHNESS = rough;
	EMISSION = glow;
}
