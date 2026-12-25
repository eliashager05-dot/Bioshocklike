shader_type spatial;

// A window with somebody living behind it: old wavy glass, curtains, and a room drawn by perspective only.
// UV: metres from the middle of the sill. UV2.x: half width + 8 * number of the window, UV2.y: height.

uniform float lit = 0.0;
uniform float night = 0.0;

varying vec3 place;
varying vec3 facing;

const vec3 WALLS[5] = {vec3(0.34, 0.12, 0.09), vec3(0.12, 0.2, 0.17), vec3(0.4, 0.3, 0.16), vec3(0.14, 0.17, 0.27), vec3(0.36, 0.25, 0.2)};
const vec3 DRAPES[6] = {vec3(0.86, 0.78, 0.62), vec3(0.45, 0.07, 0.06), vec3(0.8, 0.72, 0.6), vec3(0.16, 0.27, 0.2), vec3(0.68, 0.45, 0.18), vec3(0.88, 0.82, 0.72)};

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float id = floor(UV2.x / 8.0);
	float w = UV2.x - id * 8.0;
	float h = UV2.y;
	vec3 n = normalize(facing);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 side = normalize(cross(up, n));
	vec3 look = normalize(place - CAMERA_POSITION_WORLD);
	vec3 ray = vec3(dot(look, side), dot(look, up), -dot(look, n));  // Into the room: +z.
	ray.z = max(ray.z, 0.05);

	// The room: a box a little larger than the window.
	vec2 room = vec2(w + 0.9, h + 0.7);
	float deep = 2.6 + hash(id + 3.0) * 1.6;
	vec3 from = vec3(UV.x, UV.y - h * 0.5, 0.0);
	vec3 far = vec3(ray.x < 0.0 ? -room.x : room.x, ray.y < 0.0 ? -room.y * 0.5 - 0.5 : room.y * 0.5, deep);
	vec3 step_size = max(abs(ray), vec3(0.002));
	vec3 reach = max(abs(far - from) / step_size, vec3(0.0));
	float hit = min(reach.x, min(reach.y, reach.z));
	vec3 spot = from + ray * hit;
	vec3 wall = WALLS[int(hash(id + 1.0) * 4.99)];
	vec3 inside = wall * (0.75 + 0.25 * step(0.5, fract(spot.x * 2.5 + spot.z * 2.5)));
	if (hit == reach.y) {
		inside = ray.y > 0.0 ? vec3(0.5, 0.45, 0.38) : vec3(0.16, 0.08, 0.04);
	} else if (hit == reach.z) {
		vec2 frame = abs(spot.xy - vec2((hash(id + 7.0) - 0.5) * w, 0.25)) - vec2(0.32, 0.26);
		inside = mix(inside, vec3(0.42, 0.3, 0.12), step(max(frame.x, frame.y), 0.05));
		inside = mix(inside, vec3(0.08, 0.1, 0.09) + 0.12 * hash(floor(spot.y * 9.0) + id), step(max(frame.x, frame.y), 0.0));
		inside = mix(inside, vec3(0.12, 0.055, 0.03), step(spot.y, -room.y * 0.5 + 0.35));
	}
	vec3 lamp = vec3((hash(id + 5.0) - 0.5) * w, room.y * 0.22, deep * 0.55);
	float glow = 1.0 / (1.0 + 1.6 * dot(spot - lamp, spot - lamp));
	float bulb = smoothstep(0.17, 0.08, length(cross(lamp - from, ray)));
	float daylight = exp(-spot.z * 0.75) * 0.5;
	float burning = max(lit, step(1.0 - night * 0.55, hash(id + 11.0)) * step(0.01, night));
	vec3 room_light = inside * daylight * (1.0 - night) * vec3(0.55, 0.62, 0.7) + (inside * glow * 1.9 + vec3(1.3, 0.75, 0.35) * bulb) * vec3(1.0, 0.68, 0.38) * mix(0.18, 1.5, burning);

	// Curtains, tied back at their own height, or a blind.
	float drape = 0.0;
	float kind = hash(id + 13.0);
	vec3 cloth = DRAPES[int(hash(id + 17.0) * 5.99)];
	float fold = 0.0;
	float y = clamp(UV.y / h, 0.0, 1.0);
	float x = abs(UV.x) / w;
	if (kind < 0.72) {
		float open = 0.3 + 0.5 * hash(id + 19.0 + step(0.0, UV.x));
		float tie = 0.32 + 0.1 * hash(id + 23.0);
		float rim = mix(1.0, open, smoothstep(tie, 1.0, y) * 0.9 + 0.1) + (y < tie ? (tie - y) * -0.35 : 0.0);
		rim = kind > 0.55 ? open + 0.15 : rim;
		drape = smoothstep(rim - 0.02, rim, x);
		fold = sin((x - rim) * w * 46.0 / max(1.15 - rim, 0.12) * 0.55 + sin(y * 5.0 + id) * 0.6);
	}
	if (kind > 0.62) {
		float low = 0.45 + 0.35 * hash(id + 29.0);
		float blind = smoothstep(low - 0.008, low, y);
		if (blind > drape) {
			drape = blind;
			cloth = vec3(0.78, 0.68, 0.48);
			fold = step(0.96, fract((y - low) * h * 3.0)) * -1.5 + 0.35;
		}
	}
	if (hash(id + 31.0) < 0.45 && y < 0.42) {  // Net curtain across the lower half.
		vec2 net = fract(UV * vec2(26.0, 26.0)) - 0.5;
		float lace = 0.5 + 0.35 * step(0.18, length(net)) + 0.15 * sin(UV.x * 60.0);
		lace *= step(y, 0.4 + 0.012 * sin(UV.x * 34.0));
		room_light *= 1.0 - lace * 0.75 * (1.0 - drape);
		cloth = mix(vec3(0.82, 0.8, 0.74), cloth, drape);
		fold = mix(sin(UV.x * 30.0) * 0.5, fold, drape);
		drape = max(drape, lace * 0.75);
	}
	vec3 weave = cloth * (0.62 + 0.3 * fold);
	vec3 ripple = vec3(sin(place.y * 3.1 + id), sin(place.x * 2.3 + place.z * 2.9 + id * 2.0), 0.0) * 0.012 + vec3(hash(id + 37.0) - 0.5, hash(id + 41.0) - 0.5, 0.0) * 0.03;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + side * ripple.x + up * ripple.y), 0.0)).xyz);
	ALBEDO = weave * drape * 0.62;
	EMISSION = clamp(room_light * (1.0 - drape) * 0.55 + weave * drape * burning * vec3(1.0, 0.62, 0.3) * 0.55, vec3(0.0), vec3(8.0)) * (1.0 + burning * night * 3.5);
	ROUGHNESS = 0.1;
	SPECULAR = 0.85;
	METALLIC = 0.0;
}
