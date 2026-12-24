extends Node
## Synthesizes the project's own sound set into assets/audio (AudioStreamWAV resources).
## Run: godot --headless --path . res://tools/generate_audio.tscn

const RATE := 32000
const DIR := "res://assets/audio/"

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1931
	for i in 4:
		_save("step_snow_%d" % i, _step(0.26, 900.0, 3600.0, 0.55, 0.0, 34.0))
		_save("step_stone_%d" % i, _step(0.16, 500.0, 2600.0, 0.5, 110.0, 5.0))
		_save("step_wood_%d" % i, _step(0.2, 200.0, 1100.0, 0.5, 92.0, 3.0))
		_save("step_metal_%d" % i, _add(_step(0.16, 700.0, 4200.0, 0.3, 120.0, 4.0),
				_metal(0.5, [311.0, 547.0, 822.0, 1290.0], 11.0), 0.25))
	_save("land", _add(_thump(0.35, 85.0, 42.0), _burst(0.3, 100.0, 700.0, 16.0), 0.5))
	_save("switch", _add(_burst(0.06, 1500.0, 7000.0, 90.0), _thump(0.06, 400.0, 200.0), 0.5))
	_save("paper", _paper())
	_save("lever", _add(_add(_thump(0.9, 120.0, 45.0), _metal(0.9, [180.0, 402.0, 655.0, 1190.0], 5.0), 0.6),
			_burst(0.2, 800.0, 6000.0, 30.0), 0.7))
	_save("locked", _locked())
	_save("door", _door())
	_save("stone_slide", _rumble(2.8, 60.0, 700.0, 0.35))
	_save("blast_door", _blast_door())
	_save("alarm", _alarm())
	_save("lamp_on", _add(_burst(0.12, 2000.0, 9000.0, 60.0), _metal(0.3, [2100.0, 3170.0], 16.0), 0.3))
	_save("breaker", _add(_thump(1.4, 75.0, 34.0), _metal(1.4, [96.0, 233.0, 371.0], 3.0), 0.5))
	_save("power_up", _power_up())
	for i in 3:
		_save("impact_wood_%d" % i, _add(_thump(0.22, 210.0 - i * 25.0, 110.0), _burst(0.12, 300.0, 2400.0, 45.0), 0.6))
		_save("impact_metal_%d" % i, _add(_thump(0.2, 160.0, 90.0), _metal(0.7, [430.0 + i * 40.0, 918.0, 1532.0, 2410.0], 8.0), 0.7))
	_save("wind", _wind(16.0), true)
	_save("drone", _drone(16.0), true)
	_save("generator", _generator(4.0), true)
	_save("orrery", _orrery(6.0), true)
	_save("tape", _tape(6.0), true)
	_save("reveal", _reveal(38.0))
	print("audio done")
	get_tree().quit()


func _save(sound: String, samples: PackedFloat32Array, loop := false) -> void:
	var peak := 0.0001
	for s in samples:
		peak = maxf(peak, absf(s))
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	var fade := mini(200, samples.size() / 4)
	for i in samples.size():
		var gain := 0.85 / peak
		if not loop:
			gain *= minf(1.0, minf((i + 1) / 24.0, float(samples.size() - 1 - i) / fade))
		bytes.encode_s16(i * 2, int(samples[i] * gain * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	var err := ResourceSaver.save(wav, DIR + sound + ".res", ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("%s: %s" % [sound, error_string(err)])


# --- building blocks ----------------------------------------------------------------------------

func _empty(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


func _add(a: PackedFloat32Array, b: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	if b.size() > a.size():
		a.resize(b.size())
	for i in b.size():
		a[i] += b[i] * gain
	return a


## White noise through one-pole high- and low-pass filters.
func _band(count: int, low: float, high: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	var kl := 1.0 - exp(-TAU * high / RATE)
	var kh := 1.0 - exp(-TAU * low / RATE)
	var a := 0.0
	var b := 0.0
	var c := 0.0
	for i in count:
		a += (_rng.randf_range(-1.0, 1.0) - a) * kl
		b += (a - b) * kl
		c += (b - c) * kh
		out[i] = b - c
	return out


## Crossfades the tail into the head so the result loops without a seam.
func _seamless(samples: PackedFloat32Array, overlap_seconds: float) -> PackedFloat32Array:
	var overlap := int(overlap_seconds * RATE)
	var count := samples.size() - overlap
	for i in overlap:
		var t := float(i) / overlap
		samples[i] = samples[i] * sqrt(t) + samples[count + i] * sqrt(1.0 - t)
	return samples.slice(0, count)


func _burst(seconds: float, low: float, high: float, decay: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), low, high)
	for i in out.size():
		out[i] *= exp(-decay * i / RATE) * 4.0
	return out


func _thump(seconds: float, from: float, to: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(to, from, exp(-t * 18.0)) / RATE
		out[i] = sin(phase) * exp(-t * 5.0 / seconds)
	return out


func _metal(seconds: float, partials: Array, decay: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	for p in partials.size():
		var f: float = partials[p] * _rng.randf_range(0.97, 1.03)
		var d := decay * (1.0 + p * 0.45)
		for i in out.size():
			var t := float(i) / RATE
			out[i] += sin(TAU * f * t) * exp(-d * t) / (1.0 + p * 0.5)
	return out


# --- sounds -------------------------------------------------------------------------------------

func _step(seconds: float, low: float, high: float, scrape: float, body: float, crunch: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), low * _rng.randf_range(0.9, 1.1), high * _rng.randf_range(0.85, 1.15))
	var gate := 1.0
	for i in out.size():
		var t := float(i) / RATE
		if crunch > 10.0 and i % 90 == 0:
			gate = _rng.randf_range(0.15, 1.0)  # Granular gating reads as compressing snow.
		var envelope := exp(-t * 16.0) if crunch < 10.0 else sin(PI * minf(t / seconds, 1.0)) * gate
		var toe := exp(-absf(t - seconds * 0.45) * 60.0) * 0.45
		out[i] = out[i] * (envelope + toe) * scrape * 5.0
		if body > 0.0:
			out[i] += sin(TAU * body * t) * exp(-t * 38.0) * 0.8
	return out


func _paper() -> PackedFloat32Array:
	var out := _band(int(0.5 * RATE), 1800.0, 9000.0)
	var gate := 0.0
	for i in out.size():
		if i % 220 == 0:
			gate = pow(_rng.randf(), 2.5)
		out[i] *= gate * sin(PI * float(i) / out.size())
	return out


func _locked() -> PackedFloat32Array:
	var out := _empty(0.55)
	for k in 2:
		var hit := _add(_thump(0.18, 190.0, 95.0), _metal(0.22, [640.0, 1130.0, 1980.0], 26.0), 0.5)
		var start := int(k * 0.17 * RATE)
		for i in hit.size():
			out[start + i] += hit[i] * (1.0 - k * 0.3)
	return out


func _door() -> PackedFloat32Array:
	var out := _empty(1.4)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var pitch := 210.0 + 90.0 * sin(t * 3.1) + 26.0 * sin(t * 23.0)
		phase += pitch / RATE
		var saw := fposmod(phase, 1.0) * 2.0 - 1.0
		var stick := pow(maxf(sin(t * 31.0 + sin(t * 9.0) * 3.0), 0.0), 3.0)
		out[i] = saw * stick * 0.16 * sin(PI * clampf(t / 1.2, 0.0, 1.0))
	out = _add(out, _burst(0.1, 800.0, 5000.0, 50.0), 0.5)
	return _add(out, _thump(0.25, 140.0, 70.0), 0.5)


func _rumble(seconds: float, low: float, high: float, grit: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), low, high)
	var gate := 1.0
	for i in out.size():
		var t := float(i) / RATE
		if i % 400 == 0:
			gate = lerpf(gate, _rng.randf_range(1.0 - grit * 2.0, 1.0), 0.5)
		out[i] *= gate * minf(1.0, t * 5.0) * minf(1.0, (seconds - t) * 4.0)
	return out


func _blast_door() -> PackedFloat32Array:
	var out := _add(_thump(7.0, 70.0, 31.0), _rumble(6.3, 30.0, 380.0, 0.4), 2.2)
	for i in int(6.0 * RATE):
		var t := float(i) / RATE
		var tooth := fposmod(t * 7.0, 1.0)
		out[i] += (sin(TAU * 46.0 * t) * 0.25 + sin(TAU * 1240.0 * t) * exp(-tooth * 30.0) * 0.05) * minf(1.0, t * 2.0)
	var slam := _add(_thump(1.0, 90.0, 30.0), _metal(1.0, [88.0, 197.0, 415.0], 4.0), 0.6)
	var start := int(6.0 * RATE)
	for i in mini(slam.size(), out.size() - start):
		out[start + i] += slam[i] * 1.2
	return out


func _alarm() -> PackedFloat32Array:
	var out := _empty(5.4)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var cycle := fposmod(t, 1.8)
		var gate := smoothstep(0.0, 0.08, cycle) * (1.0 - smoothstep(1.0, 1.25, cycle))
		var f := 233.0 * (1.0 + 0.02 * sin(TAU * 6.0 * t))
		var horn := signf(sin(TAU * f * t)) * 0.5 + signf(sin(TAU * f * 1.4983 * t)) * 0.35
		low += (horn - low) * 0.22
		out[i] = low * gate
	return out


func _power_up() -> PackedFloat32Array:
	var out := _empty(6.0)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += TAU * (18.0 + 82.0 * smoothstep(0.0, 4.5, t)) / RATE
		var env := smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(4.0, 6.0, t))
		out[i] = (sin(phase) + sin(phase * 2.01) * 0.5 + sin(phase * 3.02) * 0.22) * env
	return _add(out, _thump(1.2, 100.0, 34.0), 1.4)


func _wind(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 2.0) * RATE)
	var out := _band(count, 60.0, 420.0)
	var howl := _band(count, 200.0, 2000.0)
	var a := 0.0
	var b := 0.0
	for i in count:
		var t := float(i) / RATE
		var gust := 0.55 + 0.25 * sin(TAU * t * 2.0 / seconds) + 0.2 * sin(TAU * t * 5.0 / seconds + 1.0)
		var f := 2.0 * sin(PI * (430.0 + 210.0 * gust) / RATE)  # Resonant filter = whistling edges.
		a += f * b
		b += f * (howl[i] - a - 0.05 * b)
		out[i] = out[i] * gust * 2.2 + b * 0.22 * gust * gust
	return _seamless(out, 2.0)


func _drone(seconds: float) -> PackedFloat32Array:
	var out := _band(int((seconds + 1.0) * RATE), 25.0, 130.0)
	for i in out.size():
		out[i] *= 1.4
	out = _seamless(out, 1.0)
	for i in out.size():
		var t := float(i) / RATE  # Whole cycles per loop keep the sines seamless.
		var swell := 0.6 + 0.4 * sin(TAU * t / seconds)
		out[i] += (sin(TAU * 36.75 * t) * 0.09 + sin(TAU * 55.0 * t) * 0.05 * swell
				+ sin(TAU * 73.625 * t) * 0.03 * (1.0 - swell))
	return out


func _generator(seconds: float) -> PackedFloat32Array:
	var out := _seamless(_band(int((seconds + 0.5) * RATE), 80.0, 1500.0), 0.5)
	for i in out.size():
		var t := float(i) / RATE
		var beat := pow(0.5 + 0.5 * sin(TAU * 12.5 * t), 3.0)
		out[i] = out[i] * (0.35 + beat) + sin(TAU * 50.0 * t) * 0.3 + sin(TAU * 100.0 * t) * 0.22 \
				+ sin(TAU * 150.0 * t) * 0.08
	return out


func _orrery(seconds: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	for tick in 12:
		var strike := _metal(0.35, [1150.0 if tick % 2 else 980.0, 2310.0, 3705.0], 24.0)
		var start := int(tick * 0.5 * RATE)
		for i in strike.size():
			out[(start + i) % out.size()] += strike[i] * (0.5 if tick % 4 else 0.9)
	for i in out.size():
		out[i] += sin(TAU * 110.0 * i / RATE) * 0.05
	return out


func _tape(seconds: float) -> PackedFloat32Array:
	var out := _seamless(_band(int((seconds + 0.5) * RATE), 900.0, 5000.0), 0.5)
	for i in out.size():
		var t := float(i) / RATE
		out[i] = out[i] * (0.5 + 0.12 * sin(TAU * 2.0 * t)) + sin(TAU * 100.0 * t) * 0.03
	for k in 40:
		var at := _rng.randi_range(0, out.size() - 80)
		for i in 60:
			out[at + i] += _rng.randf_range(-0.5, 0.5) * exp(-i * 0.1)
	return out


## Slow swelling chord (D minor opening to F major) for the first look into the silo.
func _reveal(seconds: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	var chords := [[73.42, 110.0, 146.83, 220.0, 349.23], [58.27, 116.54, 174.61, 233.08, 349.23],
			[87.31, 130.81, 174.61, 261.63, 440.0], [65.41, 130.81, 196.0, 329.63, 523.25]]
	var span := 9.0
	for c in chords.size():
		var start := int(c * span * RATE)
		var count := mini(int((span + 3.5) * RATE), out.size() - start)
		for v in 5:
			var f: float = chords[c][v]
			var level := (0.3 + c * 0.18) / (1.0 + v * 0.55)
			for i in count:
				var t := float(i) / RATE
				var env := smoothstep(0.0, 3.5, t) * (1.0 - smoothstep(span, span + 3.5, t))
				var vibrato := 0.8 * sin(t * 4.4 + v)
				var x := TAU * f * t + vibrato * 0.25
				out[start + i] += env * level * (sin(x) + 0.4 * sin(x * 2.003) + 0.2 * sin(x * 2.996)
						+ 0.5 * sin(x * 1.0035))
	for i in out.size():
		out[i] *= 1.0 - smoothstep(seconds - 4.0, seconds, float(i) / RATE)
	return out
