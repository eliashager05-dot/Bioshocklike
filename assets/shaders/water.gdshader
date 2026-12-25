shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;

// Open water in a basin. Lives on a disc around the local origin, so jets and rings are known in local metres.
// Reflection: rays through the screen's depth first; what they miss comes from the reflection probe or the sky.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 absorb = vec3(1.5, 0.42, 0.5);  // Per metre: red goes first.
uniform vec3 body : source_color = vec3(0.05, 0.16, 0.17);  // What scatters back out of deep water.
uniform float murk = 0.9;
uniform float chop = 0.16;  // Strength of the fine ripples.
uniform float swell = 0.006;  // Height of the waves in metres.
uniform float bend = 0.034;
uniform float caustic = 1.0;
uniform float rim = 4.3;  // Radius of the basin.
uniform float column = 0.0;  // Radius of what stands in the middle.
uniform float jets = 0.0;
uniform float jet_reach = 3.5;  // Where the jets come down.
uniform float jet_turn = 0.3927;
uniform int steps = 28;  // Of a reflected ray; 0 leaves everything to the probe.

varying vec3 local;
varying vec3 world;

float rings(vec2 p, float t) {
	float h = 0.0;
	if (jets > 0.5) {
		float part = TAU / jets;
		float near = round((atan(p.x, p.y) - jet_turn) / part);
		for (int k = -1; k <= 1; k++) {
			float a = (near + float(k)) * part + jet_turn;
			float d = distance(p, vec2(sin(a), cos(a)) * jet_reach);
			float own = sin(a * 7.0) * 3.0;
			h += (sin(d * 31.0 - t * 11.0 + own) + 0.6 * sin(d * 19.0 - t * 8.0 + own)) * exp(-d * 2.6) * smoothstep(0.0, 0.07, d);
		}
	}
	return h * 0.0105;
}

float waves(vec2 p, float t) {
	float h = sin(p.x * 2.1 + t * 1.3) + sin(p.y * 2.7 - t * 1.1 + 1.0) + 0.6 * sin((p.x + p.y) * 4.3 + t * 2.1) + 0.5 * sin((p.x - p.y * 1.4) * 5.9 - t * 2.6);
	float r = length(p);
	h += 0.5 * sin((rim - r) * 9.0 - t * 2.4) * smoothstep(rim - 1.3, rim, r);  // Thrown back by the wall.
	return h * swell * 0.33 + rings(p, t);
}

void vertex() {
	local = VERTEX;
	VERTEX.y += waves(VERTEX.xz, TIME) * smoothstep(rim, rim - 0.12, length(VERTEX.xz));
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float net(vec2 p, float t) {
	// Two sheets of cells sliding over each other; their borders are the bright lines.
	float a = texture(noise, p * 0.9 + vec2(t * 0.021, t * 0.013)).r;
	float b = texture(noise, p * 1.15 + vec2(-t * 0.017, t * 0.019) + 0.4).r;
	float line = 1.0 - smoothstep(0.0, 0.055, abs(a - b));
	float a2 = texture(noise, p * 1.7 + vec2(-t * 0.026, 0.3)).r;
	float b2 = texture(noise, p * 1.45 + vec2(0.7, t * 0.024)).r;
	return line * line + 0.6 * pow(1.0 - smoothstep(0.0, 0.05, abs(a2 - b2)), 2.0);
}

vec3 behind(vec2 uv, mat4 inverse_projection) {
	vec4 p = inverse_projection * vec4(uv * 2.0 - 1.0, max(textureLod(depths, uv, 0.0).r, 1e-6), 1.0);
	return p.xyz / p.w;
}

void fragment() {
	vec2 p = local.xz;
	float t = TIME;
	const float GAP = 0.012;
	float h = waves(p, t);
	vec2 slope = vec2(waves(p + vec2(GAP, 0.0), t) - h, waves(p + vec2(0.0, GAP), t) - h) / GAP;
	vec2 fine = texture(ripple_map, p * 0.55 + t * vec2(0.03, 0.021)).rg + texture(ripple_map, p.yx * 0.83 + t * vec2(-0.026, 0.034)).rg
			+ texture(ripple_map, p * 1.9 + t * vec2(0.05, -0.045)).rg * 0.6 - 1.3;
	float away = length(VERTEX);
	fine *= mix(0.65, 1.0, smoothstep(1.5, 6.0, away));  // Up close the large waves do the work.
	vec3 n = normalize(vec3(-slope.x - fine.x * chop, 1.0, -slope.y - fine.y * chop));
	vec3 wn = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 v = normalize(-VERTEX);

	// Ground seen through the surface, bent the more the deeper it lies.
	vec3 ground = behind(SCREEN_UV, INV_PROJECTION_MATRIX);
	float path = max(VERTEX.z - ground.z, 0.0) * length(VERTEX) / max(-VERTEX.z, 0.01);
	vec2 uv = SCREEN_UV + vec2(vn.x, -vn.y + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).y) * vec2(1.0, -1.0) * bend * clamp(path * 3.0, 0.0, 1.0) / max(away * 0.35, 0.7);
	vec3 bent = behind(uv, INV_PROJECTION_MATRIX);
	if (bent.z > VERTEX.z) {  // That is something in front of the water.
		uv = SCREEN_UV;
		bent = ground;
	}
	path = max(VERTEX.z - bent.z, 0.0) * length(VERTEX) / max(-VERTEX.z, 0.01);
	vec3 floor_at = (INV_VIEW_MATRIX * vec4(bent, 1.0)).xyz;
	float deep = max(world.y - floor_at.y, 0.0);
	vec3 below = textureLod(screen, uv, 0.0).rgb;
	float bright = dot(below, vec3(0.3, 0.55, 0.15));
	vec2 spot = (floor_at - world).xz + p;
	below *= 1.0 + net(spot * 0.8 + slope * 0.1, t) * caustic * smoothstep(0.02, 0.16, deep) * smoothstep(0.05, 0.6, bright) * (1.0 - smoothstep(8.0, 20.0, away));
	vec3 through = exp(-absorb * (path + deep) * 0.6);
	float light = clamp(bright * 1.6, 0.05, 1.2);
	below = below * through + body * light * (1.0 - exp(-murk * path));

	float facing = clamp(dot(vn, v), 0.0, 1.0);
	float mirror = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	float edge = smoothstep(0.0, 0.045, path);

	// Reflection from what is on screen.
	vec4 seen = vec4(0.0);
	if (steps > 0 && away < 45.0) {
		vec3 way = reflect(-v, vn);
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + fract(TIME * 7.0));
		float stride = 0.07 * (1.0 + away * 0.08);
		float gone = stride * (0.3 + jitter * 0.7);
		float before = 0.0;
		for (int i = 0; i < steps; i++) {
			vec3 q = VERTEX + way * gone;
			vec4 clip = PROJECTION_MATRIX * vec4(q, 1.0);
			vec2 at = clip.xy / clip.w * 0.5 + 0.5;
			if (clip.w <= 0.0 || at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
				break;
			}
			float gap = behind(at, INV_PROJECTION_MATRIX).z - q.z;
			if (gap > 0.0 && gap < (gone - before) * 1.6 + 0.12) {
				float low = before;
				float high = gone;
				for (int k = 0; k < 5; k++) {
					float mid = (low + high) * 0.5;
					q = VERTEX + way * mid;
					clip = PROJECTION_MATRIX * vec4(q, 1.0);
					at = clip.xy / clip.w * 0.5 + 0.5;
					if (behind(at, INV_PROJECTION_MATRIX).z - q.z > 0.0) {
						high = mid;
					} else {
						low = mid;
					}
				}
				vec2 border = smoothstep(vec2(0.0), vec2(0.08), at) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - at);
				seen = vec4(min(textureLod(screen, at, clamp(high * 0.12, 0.0, 2.0)).rgb, vec3(6.0)), border.x * border.y * (1.0 - smoothstep(0.75, 1.0, float(i) / float(steps))));
				break;
			}
			before = gone;
			stride *= 1.17;
			gone += stride;
		}
	}

	// Foam: where the jets hit, in a thin line along stone, and torn off by the waves.
	float froth = texture(noise, p * 1.7 + t * vec2(0.04, -0.03)).r * 0.6 + texture(noise, p * 4.3 - t * vec2(0.06, 0.05)).r * 0.55;
	float foam = 0.0;
	float around = length(p);
	if (jets > 0.5) {
		float part = TAU / jets;
		float a = round((atan(p.x, p.y) - jet_turn) / part) * part + jet_turn;
		float d = distance(p, vec2(sin(a), cos(a)) * jet_reach);
		float pulse = 0.5 + 0.5 * sin(d * 26.0 - t * 9.0 + sin(a * 7.0) * 3.0);
		foam = smoothstep(0.58, 1.25, froth * 0.75 + texture(noise, p * 9.0 + t * vec2(0.11, 0.07)).r * 0.25 + exp(-d * 6.5) * 1.05 - d * 0.42 + pulse * 0.16 * exp(-d * 2.4));
	}
	float shore = min(rim - around, column > 0.0 ? around - column : 10.0);
	foam = max(foam, smoothstep(0.62, 0.95, froth + 0.12 - shore * 9.0) * 0.4);
	foam = clamp(foam, 0.0, 1.0) * 0.85;

	NORMAL = vn;
	ALBEDO = vec3(0.86, 0.9, 0.9) * foam;
	EMISSION = (below * (1.0 - mirror * edge) + seen.rgb * seen.a * mirror * edge) * (1.0 - foam);
	SPECULAR = 0.36 * (1.0 - seen.a) * edge * (1.0 - foam * 0.7);
	ROUGHNESS = mix(0.035, 0.6, foam) + smoothstep(6.0, 40.0, away) * 0.08;
	METALLIC = 0.0;
}
