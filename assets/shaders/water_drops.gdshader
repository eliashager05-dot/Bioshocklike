shader_type particles;

// Everything a fountain throws about. Three kinds: drops that tear off a jet, the crown where it lands, fine mist.

uniform float jets = 8.0;
uniform float jet_turn = 0.3927;
uniform vec2 nozzle = vec2(1.5, 0.6);  // Radius and height above the water.
uniform vec2 throw_speed = vec2(2.7, 2.9);  // Outwards and up, metres per second.
uniform float flight = 0.75;

float random(uint seed) {
	seed = (seed ^ 61u) ^ (seed >> 16u);
	seed *= 9u;
	seed = seed ^ (seed >> 4u);
	seed *= 0x27d4eb2du;
	seed = seed ^ (seed >> 15u);
	return float(seed) / 4294967296.0;
}

void start() {
	uint seed = (INDEX + 1u) * 1973u + NUMBER * 9277u + RANDOM_SEED;
	float a = float(INDEX % uint(jets)) * TAU / jets + jet_turn;
	vec3 out_way = vec3(sin(a), 0.0, cos(a));
	vec3 rnd = vec3(random(seed), random(seed + 11u), random(seed + 23u)) * 2.0 - 1.0;
	float pick = random(seed + 37u);
	float t = pick < 0.3 ? random(seed + 41u) * flight * 0.9 : flight;
	vec3 at = out_way * (nozzle.x + throw_speed.x * t) + vec3(0.0, nozzle.y + throw_speed.y * t - 4.905 * t * t, 0.0);
	vec3 speed = out_way * throw_speed.x + vec3(0.0, throw_speed.y - 9.81 * t, 0.0);
	float size;
	if (pick < 0.3) {
		at += rnd * 0.02;
		speed = speed * (0.93 + 0.07 * rnd.x) + rnd * 0.28;
		size = 0.004 + 0.007 * random(seed + 5u);
		CUSTOM.x = 0.0;
	} else if (pick < 0.86) {
		float b = random(seed + 51u) * TAU;
		at = vec3(at.x, 0.01, at.z) + vec3(sin(b), 0.0, cos(b)) * 0.05;
		speed = vec3(sin(b), 0.0, cos(b)) * (0.25 + 0.5 * random(seed + 5u)) + out_way * 0.25 + vec3(0.0, 0.7 + 1.35 * pow(random(seed + 7u), 2.0), 0.0);
		size = 0.004 + 0.008 * random(seed + 9u);
		CUSTOM.x = 0.0;
	} else {
		at = vec3(at.x, 0.05, at.z) + rnd * 0.06;
		speed = rnd * 0.18 + vec3(0.0, 0.35, 0.0) + out_way * 0.1;
		size = 0.1 + 0.08 * random(seed + 9u);
		CUSTOM.x = 1.0;
	}
	CUSTOM.y = 0.0;
	CUSTOM.z = size;
	TRANSFORM = EMISSION_TRANSFORM * mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(at, 1.0));
	VELOCITY = (EMISSION_TRANSFORM * vec4(speed, 0.0)).xyz;
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
	VELOCITY.y -= (CUSTOM.x > 0.5 ? 0.9 : 9.81) * DELTA;
	if (TRANSFORM[3].y < -0.01 && VELOCITY.y < 0.0) {
		ACTIVE = false;
	}
}
