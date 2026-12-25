shader_type canvas_item;

// Turns a rendering into an oil painting or an old photograph. Only used by tools/paint_pictures.gd.

uniform sampler2D picture : filter_linear;
uniform bool photo = false;
uniform vec2 size = vec2(384.0, 512.0);
uniform vec4 faces[6];  // Middle and radius (in UV) of faces to wipe out; radius 0: none.
uniform int treatment = 0;  // 0: wiped with a cloth, 1: cut out, 2: scratched, 3: overexposed.
uniform float gain = 1.0;
uniform float gamma = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 take(vec2 uv) {
	vec4 c = texture(picture, uv);
	vec3 col = c.rgb;
	if (treatment == 0) {
		for (int i = 0; i < 6; i++) {
			if (faces[i].z <= 0.0) { continue; }
			vec2 d = (uv - faces[i].xy) / faces[i].zw;
			float r = length(d) + (mist(uv * 24.0) - 0.5) * 0.25;
			float wiped = 1.0 - smoothstep(0.66, 0.98, r);
			if (wiped > 0.0) {
				vec3 sum = vec3(0.0);
				for (int k = 0; k < 24; k++) {  // The brush went round and round.
					float a = float(k) / 24.0 * 6.2832 + r * 2.5;
					sum += texture(picture, faces[i].xy + vec2(cos(a), sin(a)) * faces[i].zw * (0.35 + 0.35 * float(k % 3) / 2.0)).rgb;
				}
				float swirl = sin(atan(d.y, d.x) * 3.0 + r * 9.0) * 0.5 + 0.5;
				col = mix(col, sum / 24.0 * (0.92 + 0.2 * swirl * smoothstep(0.0, 0.5, r)), wiped);
			}
		}
	}
	return col;
}

void fragment() {
	vec2 uv = UV;
	vec2 px = 1.0 / size;
	vec3 col;
	if (photo) {
		col = (take(uv) * 2.0 + take(uv + vec2(px.x, 0.0)) + take(uv - vec2(px.x, 0.0)) + take(uv + vec2(0.0, px.y)) + take(uv - vec2(0.0, px.y))) / 6.0;
	} else {  // Kuwahara: every spot takes the calmest of the four fields around it, which leaves strokes.
		float best = 1e9;
		for (int q = 0; q < 4; q++) {
			vec2 dir = vec2(q % 2 == 0 ? 1.0 : -1.0, q < 2 ? 1.0 : -1.0);
			vec3 sum = vec3(0.0);
			vec3 square = vec3(0.0);
			for (int x = 0; x < 5; x++) {
				for (int y = 0; y < 5; y++) {
					vec3 c = take(uv + dir * vec2(float(x), float(y)) * px * 0.9);
					sum += c;
					square += c * c;
				}
			}
			sum /= 25.0;
			float spread = dot(square / 25.0 - sum * sum, vec3(1.0));
			if (spread < best) {
				best = spread;
				col = sum;
			}
		}
	}
	col = pow(col * gain, vec3(gamma));
	for (int i = 0; i < 6; i++) {
		if (faces[i].z <= 0.0 || treatment == 0) { continue; }
		vec2 d = (uv - faces[i].xy) / faces[i].zw;
		if (treatment == 1) {  // Cut with nail scissors.
			float a = atan(d.y, d.x);
			float edge = length(d) - 1.12 - 0.05 * sin(floor(a * 3.2) * 2.4);
			col = mix(col, vec3(0.85), smoothstep(0.05, 0.02, edge));
			col = mix(col, vec3(0.012), smoothstep(0.02, -0.02, edge));
		} else if (treatment == 2) {
			float lines = 0.0;
			for (int k = 0; k < 14; k++) {
				float a = hash(vec2(float(k), 3.0)) * 3.14;
				vec2 n = vec2(cos(a), sin(a));
				float off = (hash(vec2(float(k), 9.0)) - 0.5) * 1.3;
				lines = max(lines, smoothstep(0.075, 0.03, abs(dot(d, n) - off)) * smoothstep(1.5, 1.1, length(d)));
			}
			col = mix(col, vec3(0.8), lines);
		} else {
			col = mix(col, vec3(0.92), smoothstep(1.5, 0.3, length(d)) * 0.96);
		}
	}
	vec2 v = (uv - 0.5) * 2.0;
	float corner = 1.0 - 0.55 * smoothstep(0.55, 1.45, length(v));
	float cloth = mist(uv * vec2(3.0, 4.0)) * 0.6 + mist(uv * vec2(9.0, 11.0)) * 0.4;
	if (photo) {
		float grey = dot(col, vec3(0.32, 0.5, 0.18));
		grey = smoothstep(-0.03, 0.98, grey) * mix(corner, 1.0, 0.35);
		grey += (hash(floor(uv * size)) - 0.5) * 0.07 + (cloth - 0.5) * 0.05;
		float speck = step(0.9985, hash(floor(uv * size * 0.5) + 7.0));
		grey = mix(grey, 0.85, speck * 0.6);
		col = mix(vec3(0.045, 0.03, 0.02), vec3(0.86, 0.77, 0.62), clamp(grey, 0.0, 1.0));
		// Paper left white all around.
		vec2 rim = min(uv, 1.0 - uv) * size;
		col = mix(vec3(0.72, 0.65, 0.52) * (0.92 + 0.1 * cloth), col, smoothstep(9.0, 11.0, min(rim.x, rim.y)));
	} else {
		col *= corner;
		col = mix(vec3(dot(col, vec3(0.33))), col, 0.92) * vec3(1.05, 0.97, 0.82);  // Old varnish.
		float strokes = mist(uv * size * vec2(0.09, 0.3)) * 0.5 + mist(uv.yx * size.yx * vec2(0.08, 0.27) + 4.0) * 0.5;
		col *= 0.9 + 0.22 * strokes;
		vec2 crack = uv * size * 0.055;
		float net = abs(mist(crack) - mist(crack * 1.9 + 3.0));
		col *= 1.0 - 0.22 * smoothstep(0.014, 0.0, net) * smoothstep(0.3, 0.8, mist(uv * 3.0 + 8.0));
	}
	COLOR = vec4(col, 1.0);
}
