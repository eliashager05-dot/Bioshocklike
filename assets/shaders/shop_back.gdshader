shader_type spatial;

// Back wall of a shop window: lit shelves full of goods, drawn in perspective a hand's breadth behind the glass.

varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// Shelf wall `deep` metres behind the surface: rgb and how much light falls on it.
vec4 shelves(vec2 p, float shift) {
	float row = floor(p.y / 0.46);
	float y = fract(p.y / 0.46) * 0.46;
	float cell = floor(p.x / 0.27 + hash(vec2(row, shift)));
	float x = (fract(p.x / 0.27 + hash(vec2(row, shift))) - 0.5) * 0.27;
	float kind = hash(vec2(cell, row + shift));
	float tall = 0.14 + 0.2 * hash(vec2(cell + 7.0, row));
	float wide = 0.05 + 0.07 * hash(vec2(cell + 3.0, row));
	if (y < 0.035) {
		return vec4(0.2, 0.09, 0.04, 1.0);
	}
	float body = wide;
	if (kind < 0.35) {
		body *= sqrt(max(1.0 - pow((y - 0.035) / tall * 1.7 - 0.7, 2.0), 0.0)) + (y > tall * 0.8 ? 0.25 : 0.0);
	} else if (kind < 0.6) {
		body *= y > tall * 0.65 ? 0.4 : 1.0;
	}
	if (kind < 0.88 && y < tall + 0.035 && abs(x) < body) {
		vec3 tone = kind < 0.2 ? vec3(0.5, 0.08, 0.06) : kind < 0.35 ? vec3(0.75, 0.62, 0.42) : kind < 0.5 ? vec3(0.09, 0.22, 0.18) : kind < 0.65 ? vec3(0.13, 0.17, 0.32) : vec3(0.55, 0.36, 0.13);
		float round_side = 1.0 - pow(abs(x) / max(body, 0.01), 2.0) * 0.6;
		return vec4(tone * (0.55 + round_side * 0.6), 1.0);
	}
	return vec4(vec3(0.24, 0.12, 0.06) * (0.75 + 0.25 * step(0.12, fract(p.x * 6.0))), 0.75);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 look = normalize(place - CAMERA_POSITION_WORLD);
	float into = max(-dot(look, n), 0.12);
	vec2 p = vec2(dot(place, side), place.y) + vec2(dot(look, side), look.y) / into * 0.9;
	vec4 goods = shelves(p, floor(dot(place, abs(n)) * 3.0));
	float near = fract(p.x / 2.4) - 0.5;
	float lamp = exp(-(near * near * 9.0 + pow(p.y - 2.5, 2.0) * 0.55));
	ALBEDO = goods.rgb * 0.5;
	EMISSION = goods.rgb * goods.a * (0.22 + 1.1 * lamp) * vec3(1.0, 0.68, 0.38) + vec3(1.0, 0.6, 0.25) * pow(lamp, 14.0) * 0.4;
	ROUGHNESS = 0.7;
}
