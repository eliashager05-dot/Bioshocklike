extends Node
## Synthesizes the project's own sound set into assets/audio (AudioStreamWAV resources).
## Run: godot --headless --path . res://tools/generate_audio.tscn [-- city]

const RATE := 32000
const DIR := "res://assets/audio/"

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1931
	if OS.get_cmdline_user_args().has("systems"):  # Only the sounds of milestone 6.
		_system_sounds()
		print("audio done")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("city"):  # Only the sky city: leaves every other file untouched.
		_city_sounds()
		print("audio done")
		get_tree().quit()
		return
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
	_ascent_sounds()
	_combat_sounds()
	_city_sounds()
	_system_sounds()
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


# --- combat -------------------------------------------------------------------------------------

func _combat_sounds() -> void:
	for i in 3:
		_save("revolver_fire_%d" % i, _gunshot())
		_save("impact_bullet_%d" % i, _add(_burst(0.25, 500.0, 5000.0, 26.0), _thump(0.12, 240.0, 120.0), 0.7))
		_save("impact_bullet_metal_%d" % i, _add(_burst(0.08, 2000.0, 9000.0, 70.0), _metal(0.7, [1430.0 + i * 180.0, 2710.0, 4120.0], 8.0), 0.7))
		_save("collector_step_%d" % i, _add(_step(0.24, 180.0, 1500.0, 0.5, 70.0, 4.0), _metal(0.3, [890.0, 1610.0], 20.0), 0.12))
		_save("collector_hurt_%d" % i, _voice(0.42, [118.0 - i * 9.0, 88.0], 0.9))
		_save("collector_voice_%d" % i, _voice(1.5, [[92.0, 108.0, 84.0], [101.0, 86.0, 95.0], [80.0, 98.0, 76.0]][i], 0.45))
		_save("arc_%d" % i, _electric(0.45, 0.6))
	_save("dry_fire", _add(_burst(0.05, 2000.0, 8000.0, 100.0), _metal(0.12, [2300.0, 3900.0], 40.0), 0.5))
	_save("cylinder_open", _clicks([0.0, 0.09], 1700.0))
	_save("cylinder_close", _add(_clicks([0.0, 0.05], 1200.0), _thump(0.1, 230.0, 130.0), 0.8))
	_save("round_insert", _clicks([0.0, 0.035], 2900.0))
	_save("weapon_raise", _add(_burst(0.3, 300.0, 2600.0, 12.0), _clicks([0.16], 1500.0), 0.6))
	_save("swing", _swing())
	_save("shock_cast", _add(_electric(0.9, 1.0), _thump(0.6, 150.0, 45.0), 1.6))
	_save("cast_empty", _electric(0.18, 0.3))
	_save("collector_attack", _voice(0.6, [96.0, 150.0, 120.0], 1.0))
	_save("collector_death", _voice(2.2, [130.0, 90.0, 52.0, 38.0], 0.6))
	_save("player_hurt", _add(_thump(0.3, 130.0, 55.0), _burst(0.2, 200.0, 1800.0, 20.0), 0.8))
	_save("player_death", _add(_thump(2.4, 90.0, 24.0), _rumble(2.4, 40.0, 260.0, 0.3), 1.2))
	_save("pickup", _add(_burst(0.14, 600.0, 4200.0, 28.0), _metal(0.25, [1250.0, 2080.0], 22.0), 0.4))
	_save("vessel_open", _vessel())
	_save("door_burst", _add(_add(_thump(1.0, 105.0, 36.0), _burst(0.5, 200.0, 4200.0, 11.0), 1.0), _metal(1.0, [204.0, 511.0, 938.0], 6.0), 0.6))
	_save("pump", _pump(4.0), true)
	_save("combat", _combat_loop(), true)
	_arsenal_sounds()


func _gunshot() -> PackedFloat32Array:
	var out := _add(_burst(0.9, 60.0, 9000.0, 42.0), _burst(0.9, 60.0, 1400.0, 9.0), 0.8)
	out = _add(out, _thump(0.5, 190.0, 42.0), 1.5)
	for i in out.size():
		out[i] = tanh(out[i] * 1.8)
	return _add(out, _metal(0.25, [1900.0, 3350.0], 30.0), 0.08)


func _clicks(times: Array, pitch: float) -> PackedFloat32Array:
	var out := _empty(0.35)
	for t: float in times:
		var hit := _add(_burst(0.05, 1500.0, 8000.0, 110.0), _metal(0.12, [pitch, pitch * 1.71, pitch * 2.6], 45.0), 0.5)
		var start := int(t * RATE)
		for i in mini(hit.size(), out.size() - start):
			out[start + i] += hit[i]
	return out


func _swing() -> PackedFloat32Array:
	var out := _band(int(0.35 * RATE), 250.0, 2200.0)
	for i in out.size():
		out[i] *= pow(sin(PI * float(i) / out.size()), 3.0)
	return out


func _electric(seconds: float, body: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), 900.0, 12000.0)
	var gate := 1.0
	for i in out.size():
		var t := float(i) / RATE
		if i % 130 == 0:
			gate = pow(_rng.randf(), 2.0) * 1.8
		var buzz := signf(sin(TAU * 100.0 * t + sin(TAU * 37.0 * t) * 2.0))
		out[i] = (out[i] * gate * 3.0 + buzz * 0.16 * body * gate) * exp(-t * 3.6 / seconds)
	return out


## Hollow, breathy growl: a pulse wave through two gliding resonances, like a voice inside a mask.
func _voice(seconds: float, pitches: Array, rasp: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), 200.0, 2600.0)
	var phase := 0.0
	var a1 := 0.0
	var b1 := 0.0
	var a2 := 0.0
	var b2 := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		var at := t * (pitches.size() - 1)
		var f := lerpf(pitches[int(at)], pitches[mini(int(at) + 1, pitches.size() - 1)], fposmod(at, 1.0))
		phase = fposmod(phase + f * (1.0 + 0.03 * sin(i * 0.004)) / RATE, 1.0)
		var source := (phase * 2.0 - 1.0) * 0.5 + out[i] * rasp * 1.6
		var f1 := 2.0 * sin(PI * (420.0 + 160.0 * sin(t * 9.0)) / RATE)
		var f2 := 2.0 * sin(PI * (1050.0 + 300.0 * sin(t * 6.0 + 1.0)) / RATE)
		a1 += f1 * b1
		b1 += f1 * (source - a1 - 0.22 * b1)
		a2 += f2 * b2
		b2 += f2 * (source - a2 - 0.18 * b2)
		out[i] = (b1 + b2 * 0.6) * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.65, 1.0, t))
	return out


func _vessel() -> PackedFloat32Array:
	var out := _add(_metal(3.0, [523.0, 784.0, 1174.0, 1568.0], 1.6), _electric(1.6, 0.5), 0.6)
	var breath := _band(out.size(), 300.0, 1800.0)
	for i in out.size():
		out[i] += breath[i] * 2.0 * sin(PI * float(i) / out.size())
	return out


func _pump(seconds: float) -> PackedFloat32Array:
	var out := _seamless(_band(int((seconds + 0.5) * RATE), 60.0, 900.0), 0.5)
	for i in out.size():
		var t := float(i) / RATE
		var stroke := fposmod(t * 1.5, 1.0)
		out[i] = out[i] * (0.3 + 1.6 * pow(sin(PI * stroke), 4.0)) + sin(TAU * 62.0 * t) * exp(-stroke * 9.0) * 0.8 + sin(TAU * 50.0 * t) * 0.1
	return out


## Eight seconds of low, uneasy pulse. Loops while enemies hunt the player.
func _combat_loop() -> PackedFloat32Array:
	const BEAT := 0.5
	var out := _empty(16 * BEAT)
	for beat in 16:
		var hit := _thump(0.6, 82.0 if beat % 4 == 0 else 62.0, 36.0)
		var tick := _burst(0.08, 2500.0, 9000.0, 60.0)
		var start := int(beat * BEAT * RATE)
		var level := [1.0, 0.0, 0.55, 0.35][beat % 4] as float
		for i in hit.size():
			out[(start + i) % out.size()] += hit[i] * level
		for i in tick.size():
			out[(start + RATE / 4 + i) % out.size()] += tick[i] * 0.12
	for note in 8:
		var f: float = [73.42, 73.42, 77.78, 73.42, 87.31, 77.78, 73.42, 69.3][note]
		var start := note * RATE
		for i in RATE:
			var t := float(i) / RATE
			var env := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.75, 1.0, t))
			out[start + i] += env * 0.32 * (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.01 * t) + 0.35 * sin(TAU * f * 3.0 * t + sin(TAU * 5.0 * t)))
	return out


func _arsenal_sounds() -> void:
	for i in 3:
		var shot := _add(_add(_burst(1.3, 45.0, 7000.0, 30.0), _burst(1.3, 45.0, 900.0, 6.0), 1.1), _thump(0.8, 150.0, 32.0), 2.0)
		for s in shot.size():
			shot[s] = tanh(shot[s] * 2.0)
		_save("shotgun_fire_%d" % i, shot)
	_save("break_open", _add(_clicks([0.0, 0.14], 900.0), _burst(0.2, 200.0, 1800.0, 20.0), 0.3))
	_save("break_close", _add(_clicks([0.0], 800.0), _thump(0.16, 180.0, 90.0), 1.0))
	_save("flare_fire", _add(_add(_thump(0.4, 260.0, 70.0), _burst(0.9, 400.0, 5000.0, 9.0), 0.8), _burst(0.9, 2500.0, 11000.0, 4.0), 0.35))
	_save("flare_hit", _add(_burst(1.2, 700.0, 9000.0, 4.0), _thump(0.3, 160.0, 60.0), 0.8))
	_save("bolt_charge", _tone_rise(0.85, 180.0, 760.0))
	_save("bolt_fire", _add(_electric(0.4, 0.8), _thump(0.35, 420.0, 90.0), 1.2))
	_save("bolt_hit", _add(_electric(0.35, 0.5), _metal(0.5, [660.0, 1190.0], 12.0), 0.5))
	var blast := _add(_add(_thump(2.6, 95.0, 22.0), _burst(2.6, 40.0, 3800.0, 5.5), 1.2), _rumble(2.6, 30.0, 300.0, 0.6), 0.6)
	for s in blast.size():
		blast[s] = tanh(blast[s] * 2.2) * exp(-1.1 * s / RATE)
	_save("explosion", blast)
	_save("steam", _swell(2.4, 1800.0, 11000.0, 0.1))
	_save("fire_cast", _add(_swell(1.1, 90.0, 2400.0, 0.12), _thump(0.6, 120.0, 40.0), 0.9))
	_save("pull", _add(_swell(0.7, 200.0, 1600.0, 0.75), _tone_rise(0.7, 90.0, 240.0), 0.5))
	_save("push", _add(_swell(0.6, 120.0, 2600.0, 0.08), _thump(0.6, 170.0, 40.0), 1.6))
	_save("ability_switch", _metal(0.6, [880.0, 1320.0], 9.0))


## Filtered noise that peaks at `peak` (0..1) of its length.
func _swell(seconds: float, low: float, high: float, peak: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), low, high)
	for i in out.size():
		var t := float(i) / out.size()
		out[i] *= 4.0 * (smoothstep(0.0, peak, t) * pow(1.0 - maxf(t - peak, 0.0) / (1.0 - peak), 2.0))
	return out


func _tone_rise(seconds: float, from: float, to: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		phase += TAU * from * pow(to / from, t) / RATE
		out[i] = (sin(phase) + 0.4 * sin(phase * 2.01) + 0.2 * sin(phase * 3.03)) * t * smoothstep(1.0, 0.94, t) * 0.6
	return out


# --- ascent and arrival -------------------------------------------------------------------------

func _ascent_sounds() -> void:
	_save("buckle", _add(_clicks([0.0, 0.11], 1500.0), _burst(0.2, 200.0, 1200.0, 18.0), 0.5))
	_save("clamp", _add(_add(_thump(2.2, 88.0, 26.0), _metal(2.2, [71.0, 163.0, 341.0, 622.0], 2.4), 0.6), _burst(0.5, 300.0, 6000.0, 12.0), 0.8))
	_save("engine", _engine_loop(6.0), true)
	_save("engine_start", _engine_start())
	_save("engine_cough", _add(_add(_thump(1.8, 60.0, 24.0), _burst(0.9, 50.0, 1600.0, 7.0), 1.4), _rumble(1.8, 40.0, 500.0, 0.8), 1.0))
	_save("cutoff", _add(_thump(3.0, 70.0, 20.0), _swell(3.0, 300.0, 5000.0, 0.04), 0.5))
	for i in 2:
		_save("thunder_%d" % i, _add(_rumble(4.5, 25.0, 260.0 + i * 160.0, 0.7), _burst(4.5, 60.0, 2400.0, 3.5 + i), 0.5))
	_save("chime", _add(_metal(1.6, [659.3, 1318.5], 3.0), _shifted(_metal(1.4, [523.3, 1046.5], 3.0), 0.22, 1.6), 0.9))
	for i in 4:
		_save("citizen_voice_%d" % i, _murmur([[215.0, 240.0, 205.0, 190.0], [240.0, 262.0, 250.0, 215.0, 200.0], [205.0, 228.0, 218.0], [250.0, 225.0, 236.0, 198.0]][i]))
	_save("city", _city_loop(24.0), true)
	_save("arrival", _arrival())


func _shifted(samples: PackedFloat32Array, by: float, seconds: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	var start := int(by * RATE)
	for i in mini(samples.size(), out.size() - start):
		out[start + i] = samples[i]
	return out


func _engine_loop(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 1.0) * RATE)
	var low := _band(count, 22.0, 170.0)
	var roar := _band(count, 150.0, 1500.0)
	var hiss := _band(count, 1500.0, 7000.0)
	var flutter := 1.0
	for i in count:
		if i % 900 == 0:
			flutter = lerpf(flutter, _rng.randf_range(0.6, 1.3), 0.6)
		low[i] = tanh((low[i] * 4.2 + roar[i] * 1.7 * flutter + hiss[i] * 0.35) * 1.5)
	return _seamless(low, 1.0)


func _engine_start() -> PackedFloat32Array:
	var out := _empty(8.0)
	var whine := 0.0
	var gas := _band(out.size(), 500.0, 6000.0)
	var roar := _band(out.size(), 25.0, 700.0)
	for i in out.size():
		var t := float(i) / RATE
		whine += TAU * (40.0 + 520.0 * pow(smoothstep(0.0, 5.0, t), 2.0)) / RATE
		out[i] = sin(whine) * 0.16 * smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(5.0, 7.0, t)) \
				+ gas[i] * 1.2 * smoothstep(0.5, 3.8, t) * (1.0 - smoothstep(4.4, 6.0, t)) \
				+ tanh(roar[i] * 5.0) * smoothstep(4.2, 4.5, t) * (1.0 - smoothstep(6.5, 8.0, t))
	var boom := _shifted(_thump(3.0, 85.0, 20.0), 4.3, 8.0)
	return _add(out, boom, 1.3)


## Soft wordless speech: syllables through two vowel resonances.
func _murmur(pitches: Array) -> PackedFloat32Array:
	var out := _empty(pitches.size() * 0.21 + 0.15)
	var phase := 0.0
	var s := [0.0, 0.0, 0.0, 0.0]
	for i in out.size():
		var t := float(i) / RATE
		var at := minf(t / 0.21, pitches.size() - 1.001)
		var step := int(at)
		var f := lerpf(pitches[step], pitches[mini(step + 1, pitches.size() - 1)], smoothstep(0.5, 1.0, at - step))
		phase = fposmod(phase + f * (1.0 + 0.012 * sin(TAU * 5.2 * t)) / RATE, 1.0)
		var source := (phase * 2.0 - 1.0) * 0.4 + _rng.randf_range(-0.05, 0.05)
		var vowel: Vector2 = [Vector2(520, 1150), Vector2(400, 1700), Vector2(620, 1050), Vector2(380, 900)][(step + pitches.size()) % 4]
		for k in 2:
			var c := 2.0 * sin(PI * vowel[k] / RATE)
			s[k * 2] += c * s[k * 2 + 1]
			s[k * 2 + 1] += c * (source - s[k * 2] - 0.16 * s[k * 2 + 1])
		var syllable := pow(sin(PI * clampf(fposmod(t / 0.21, 1.0) * 1.1, 0.0, 1.0)), 0.6)
		out[i] = (s[1] + s[3] * 0.5) * syllable * (1.0 - smoothstep(out.size() / float(RATE) - 0.2, out.size() / float(RATE), t))
	return out


## Wind in awnings, far bells, water, a square full of quiet people.
func _city_loop(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 2.0) * RATE)
	var out := _band(count, 90.0, 500.0)
	var water := _band(count, 1200.0, 6000.0)
	for i in count:
		var t := float(i) / RATE
		out[i] = out[i] * (0.9 + 0.4 * sin(TAU * t / seconds * 2.0)) + water[i] * 0.2 * (0.8 + 0.2 * sin(TAU * 0.5 * t))
	out = _seamless(out, 2.0)
	for note: Array in [[1.0, 392.0], [2.4, 523.3], [3.8, 440.0], [5.2, 349.2], [12.5, 392.0], [13.9, 440.0], [15.3, 523.3], [18.1, 293.7]]:
		var bell := _metal(5.0, [note[1], note[1] * 2.01, note[1] * 2.76, note[1] * 5.4], 0.9)
		var start := int(note[0] * RATE)
		for i in bell.size():
			out[(start + i) % out.size()] += bell[i] * 0.07
	for k in 14:
		var voice := _murmur([_rng.randf_range(130, 240), _rng.randf_range(130, 240), _rng.randf_range(130, 220)])
		var start := _rng.randi_range(0, out.size() - 1)
		for i in voice.size():
			out[(start + i) % out.size()] += voice[i] * 0.09
	return out


## The first sight of the city: a slow waltz of glass and strings in D that never quite resolves.
func _arrival() -> PackedFloat32Array:
	const SPAN := 5.4
	var chords := [[73.42, 146.83, 220.0, 293.66, 369.99], [69.3, 138.59, 220.0, 277.18, 329.63], [61.74, 123.47, 185.0, 293.66, 369.99], [49.0, 98.0, 196.0, 293.66, 392.0],
			[92.5, 146.83, 220.0, 293.66, 440.0], [98.0, 146.83, 246.94, 392.0, 493.88], [55.0, 110.0, 220.0, 329.63, 554.37], [73.42, 146.83, 220.0, 369.99, 587.33],
			[58.27, 116.54, 233.08, 293.66, 349.23], [73.42, 146.83, 220.0, 293.66, 440.0]]
	var out := _empty(chords.size() * SPAN + 5.0)
	for c in chords.size():
		var start := int(c * SPAN * RATE)
		var strength: float = [0.75, 0.8, 0.9, 1.0, 1.0, 0.95, 0.9, 0.8, 0.55, 0.45][c]
		for v in 5:
			var f: float = chords[c][v]
			var level := strength * 0.5 / (1.0 + v * 0.3)
			var count := mini(int((SPAN + 3.0) * RATE), out.size() - start)
			for i in count:
				var t := float(i) / RATE
				var env := smoothstep(0.0, 0.5 if c == 0 else 2.2, t) * (1.0 - smoothstep(SPAN - 0.4, SPAN + 3.0, t))
				var x := TAU * f * t + 0.22 * sin(TAU * 4.7 * t + v * 1.3)
				out[start + i] += env * level * (sin(x) + 0.42 * sin(x * 2.002) + 0.24 * sin(x * 2.997) + 0.45 * sin(x * 1.004) + 0.1 * sin(x * 4.01))
		for beat in 9:  # Glass plucks in three.
			var pick: int = [1, 3, 4, 2, 4, 3, 1, 4, 3][beat]
			var f: float = chords[c][pick] * (2.0 if beat % 3 else 4.0)
			var pluck := _metal(2.4, [f, f * 2.0, f * 3.01], 2.6)
			var at := start + int(beat * SPAN / 9.0 * RATE)
			for i in mini(pluck.size(), out.size() - at):
				out[at + i] += pluck[i] * 0.12 * strength
	return out


# --- sky city -----------------------------------------------------------------------------------

func _city_sounds() -> void:
	_save("toll", _toll())
	for i in 4:
		_save("step_grass_%d" % i, _step(0.22, 350.0, 2400.0, 0.5, 0.0, 14.0))
	_save("porcelain", _add(_metal(0.9, [1870.0, 3120.0, 4710.0], 7.0), _burst(0.3, 900.0, 5000.0, 16.0), 0.35))
	_save("porcelain_break", _shatter())
	_save("dial_click", _clicks([0.0, 0.05], 1050.0))
	_save("crane", _crane())
	_save("memory", _memory())
	_save("organ", _organ(), true)
	_save("cable", _cable(4.0), true)
	_save("gardens", _garden_loop(24.0), true)
	_save("archive", _archive_loop(26.0), true)


## The bell of the Crown: struck low, answered by its own overtones for a long time.
func _toll() -> PackedFloat32Array:
	var out := _empty(11.0)
	for strike: Array in [[0.0, 1.0], [3.4, 0.7]]:
		var start := int(strike[0] * RATE)
		for i in out.size() - start:
			var t := float(i) / RATE
			var wave := 0.0
			for p: Array in [[43.6, 1.0, 0.28], [87.3, 0.8, 0.4], [104.0, 0.55, 0.55], [130.8, 0.5, 0.7], [174.6, 0.42, 0.9], [262.4, 0.2, 1.5], [351.0, 0.13, 2.2], [523.0, 0.07, 3.4]]:
				wave += p[1] * exp(-p[2] * t) * sin(TAU * p[0] * t + 0.6 * sin(TAU * 0.7 * t))
			out[start + i] += wave * strike[1] * smoothstep(0.0, 0.006, t) * (1.0 - smoothstep(9.0, 11.0, t + strike[0]))
	return out


func _shatter() -> PackedFloat32Array:
	var out := _add(_empty(2.2), _burst(0.25, 1200.0, 9000.0, 24.0), 1.2)
	for i in 26:
		var at := pow(_rng.randf(), 1.8) * 1.5
		var f := _rng.randf_range(1700.0, 5200.0)
		out = _add(out, _shifted(_metal(0.35, [f, f * 1.53, f * 2.2], 16.0), at, 2.2), 0.5 * (1.0 - at * 0.5))
	return out


func _crane() -> PackedFloat32Array:
	var out := _empty(9.0)
	var hiss := _band(out.size(), 300.0, 2600.0)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var speed := smoothstep(0.0, 1.0, t) * (1.0 - 0.75 * smoothstep(4.3, 5.0, t) * (1.0 - smoothstep(5.0, 5.8, t))) * (1.0 - smoothstep(8.0, 8.8, t))
		phase += TAU * (34.0 + 60.0 * speed) / RATE
		out[i] = (tanh(sin(phase) * 2.0) * 0.4 + sin(phase * 3.01) * 0.2 + hiss[i] * 0.35 * (0.5 + 0.5 * sin(phase * 0.25))) * speed
	for i in 22:
		out = _add(out, _shifted(_clicks([0.0], 700.0), 0.4 + i * 0.37, 9.0), 0.25)
	return out


## The returned memory: surf, a storm far out, a child's laugh of a melody played backwards.
func _memory() -> PackedFloat32Array:
	var out := _empty(29.0)
	var surf := _band(out.size(), 120.0, 2200.0)
	var deep := _band(out.size(), 25.0, 140.0)
	for i in out.size():
		var t := float(i) / RATE
		var wave := pow(0.5 + 0.5 * sin(TAU * t / 6.8 - 1.4), 2.0)
		out[i] = (surf[i] * 0.55 * wave + deep[i] * 1.6 * (0.4 + 0.6 * wave)) * smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(25.0, 29.0, t))
	var tune := [587.3, 554.4, 440.0, 493.9, 392.0, 440.0, 293.7, 349.2, 293.7]
	for n in tune.size():
		var note := _metal(2.2, [tune[n], tune[n] * 2.0, tune[n] * 3.0], 2.0)
		note.reverse()
		out = _add(out, _shifted(note, 2.0 + n * 2.5, 29.0), 0.32)
	return out


## Street organ: a waltz with one wheezing pipe. Sixteen bars, loops.
func _organ() -> PackedFloat32Array:
	const BEAT := 0.42
	var bass := [146.8, 110.0, 146.8, 110.0, 98.0, 98.0, 146.8, 146.8, 164.8, 110.0, 146.8, 123.5, 98.0, 110.0, 146.8, 146.8]
	var tune := [587.3, 740.0, 880.0, 784.0, 659.3, 554.4, 587.3, 740.0, 587.3, 659.3, 554.4, 440.0, 493.9, 587.3, 784.0, 740.0, 659.3, 587.3, 554.4, 587.3, 659.3, 587.3, 440.0, 0.0,
			659.3, 784.0, 987.8, 880.0, 784.0, 659.3, 740.0, 880.0, 1174.7, 987.8, 880.0, 740.0, 784.0, 740.0, 659.3, 554.4, 659.3, 784.0, 740.0, 659.3, 554.4, 587.3, 0.0, 0.0]
	var out := _empty(48 * BEAT)
	var pipe := func(at: float, seconds: float, f: float, level: float) -> void:
		var start := int(at * RATE)
		for i in int(seconds * RATE):
			var t := float(i) / RATE
			var env := smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(seconds - 0.05, seconds, t))
			var x := TAU * f * t + 0.12 * sin(TAU * 6.1 * t)
			out[(start + i) % out.size()] += env * level * (sin(x) + 0.5 * sin(2.0 * x) + 0.33 * sin(3.0 * x) + 0.16 * sin(5.0 * x))
	for b in 48:
		if tune[b] > 0.0:
			pipe.call(b * BEAT, BEAT * 0.92, tune[b] * (0.985 if b % 11 == 4 else 1.0), 0.5)
		var root: float = bass[b / 3]
		if b % 3 == 0:
			pipe.call(b * BEAT, BEAT * 0.8, root, 0.55)
		else:
			for f: float in [2.0, 2.52, 3.0]:
				pipe.call(b * BEAT, BEAT * 0.4, root * f, 0.13)
	return out


func _cable(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 1.0) * RATE)
	var out := _band(count, 60.0, 420.0)
	for i in count:
		var t := float(i) / RATE
		out[i] = out[i] * 0.8 + sin(TAU * 58.0 * t) * 0.28 + sin(TAU * 117.0 * t) * 0.1
	out = _seamless(out, 1.0)
	for i in 8:
		var click := _clicks([0.0], 520.0)
		var start := int(i * seconds / 8.0 * RATE)
		for j in click.size():
			out[(start + j) % out.size()] += click[j] * 0.3
	return out


## Water, leaves, glass drops, and very quietly somebody humming.
func _garden_loop(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 2.0) * RATE)
	var out := _band(count, 1500.0, 7000.0)
	var leaves := _band(count, 250.0, 1400.0)
	for i in count:
		var t := float(i) / RATE
		out[i] = out[i] * 0.22 + leaves[i] * 0.4 * pow(0.5 + 0.5 * sin(TAU * t / seconds * 3.0), 2.0)
	out = _seamless(out, 2.0)
	for k in 34:
		var f := _rng.randf_range(900.0, 2600.0)
		var drop := _metal(0.6, [f, f * 1.5], 9.0)
		var start := _rng.randi_range(0, out.size() - 1)
		for i in drop.size():
			out[(start + i) % out.size()] += drop[i] * _rng.randf_range(0.04, 0.05)
	for n: Array in [[3.0, 293.7], [4.6, 349.2], [6.0, 329.6], [8.0, 293.7], [15.0, 220.0], [16.4, 261.6], [18.0, 246.9], [20.0, 220.0]]:
		var start := int(n[0] * RATE)
		for i in int(1.9 * RATE):
			var t := float(i) / RATE
			out[(start + i) % out.size()] += 0.05 * pow(sin(PI * t / 1.9), 1.4) * sin(TAU * n[1] * t + 0.5 * sin(TAU * 5.0 * t))
	return out


## A hundred thousand vessels in one room: a chord that never moves, and whispers inside it.
func _archive_loop(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 2.0) * RATE)
	var out := _band(count, 30.0, 160.0)
	for i in count:
		var t := float(i) / RATE
		var tone := 0.0
		for p: Array in [[55.0, 0.5, 0.05], [82.5, 0.3, 0.07], [110.6, 0.24, 0.043], [131.2, 0.2, 0.031], [164.1, 0.12, 0.061], [329.0, 0.035, 0.11]]:
			tone += p[1] * sin(TAU * p[0] * t) * (0.6 + 0.4 * sin(TAU * p[2] * t))
		out[i] = out[i] * 0.7 + tone * 0.6
	out = _seamless(out, 2.0)
	for k in 20:
		var words := _band(int(_rng.randf_range(0.8, 1.7) * RATE), 1400.0, 5200.0)
		var start := _rng.randi_range(0, out.size() - 1)
		var rate := _rng.randf_range(3.0, 5.0)
		for i in words.size():
			var t := float(i) / RATE
			out[(start + i) % out.size()] += words[i] * 0.16 * pow(absf(sin(PI * rate * t)), 1.5) * sin(PI * float(i) / words.size())
	return out


# --- milestone 6: new enemies, ward, borrowed will, the Crown ------------------------------------

func _system_sounds() -> void:
	for i in 3:
		_save("light_voice_%d" % i, _voice(0.8, [[330.0, 410.0, 370.0], [390.0, 350.0, 440.0], [300.0, 420.0, 300.0]][i], 0.7))
		_save("light_hurt_%d" % i, _voice(0.3, [430.0 + i * 30.0, 300.0], 0.9))
		_save("light_step_%d" % i, _burst(0.1, 900.0, 4200.0, 40.0))
		_save("bearer_voice_%d" % i, _voice(1.7, [[52.0, 74.0, 46.0], [60.0, 50.0, 66.0], [48.0, 62.0, 40.0]][i], 0.8))
		_save("bearer_hurt_%d" % i, _add(_voice(0.4, [70.0, 50.0], 0.9), _metal(0.4, [310.0 + i * 20.0, 720.0], 9.0), 0.5))
		_save("bearer_step_%d" % i, _add(_thump(0.4, 80.0, 34.0), _metal(0.4, [210.0, 480.0 + i * 30.0], 12.0), 0.35))
	_save("light_death", _add(_voice(1.4, [420.0, 520.0, 700.0], 0.8), _burst(1.4, 700.0, 5000.0, 4.0), 0.6))
	_save("bearer_death", _add(_voice(3.0, [70.0, 46.0, 30.0], 0.7), _shifted(_thump(1.2, 70.0, 28.0), 1.3, 3.0), 1.2))
	_save("slam", _add(_add(_thump(1.3, 95.0, 26.0), _burst(0.9, 60.0, 1100.0, 7.0), 1.2), _metal(1.0, [141.0, 322.0, 610.0], 6.0), 0.3))
	_save("whisper", _whisper(1.6))
	_save("ward", _add(_metal(1.2, [1240.0, 1870.0, 2490.0, 3730.0], 4.0), _burst(0.5, 1800.0, 7000.0, 9.0), 0.3))
	_save("melt", _add(_vessel(), _burst(2.4, 200.0, 2400.0, 3.0), 0.6))
	for i in 5:
		var f: float = [293.7, 349.2, 440.0, 523.3, 587.3][i]
		_save("bell%d" % (i + 1), _metal(3.2, [f, f * 2.0, f * 2.76, f * 5.4, f * 0.5], 1.6))
	_save("crown", _crown_loop(28.0), true)
	_save("landing", _landing(24.0))


func _whisper(seconds: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), 1300.0, 5600.0)
	for i in out.size():
		var t := float(i) / RATE
		out[i] *= pow(absf(sin(PI * 4.3 * t)), 1.4) * sin(PI * t / seconds) * 1.3
	return _add(out, _metal(seconds, [392.0, 466.2, 587.3], 1.5), 0.3)


## Under the great bell: slow low chords and a clockwork that has lost a tooth.
func _crown_loop(seconds: float) -> PackedFloat32Array:
	var count := int((seconds + 2.0) * RATE)
	var out := _band(count, 25.0, 120.0)
	var chords := [[73.4, 110.0, 146.8, 174.6], [58.3, 116.5, 146.8, 174.6], [65.4, 98.0, 130.8, 155.6], [55.0, 110.0, 138.6, 164.8]]
	for i in count:
		var t := float(i) / RATE
		var place := fposmod(t / (seconds / 4.0), 4.0)
		var chord: Array = chords[int(place)]
		var swell := pow(sin(PI * fposmod(place, 1.0)), 0.7)
		var tone := 0.0
		for f: float in chord:
			tone += sin(TAU * f * t + 0.6 * sin(TAU * 0.23 * t)) + 0.3 * sin(TAU * f * 2.0 * t)
		out[i] = out[i] * 0.6 + tone * 0.16 * swell
	out = _seamless(out, 2.0)
	for k in int(seconds):
		if k % 7 == 5:
			continue
		var tick := _clicks([0.0], 700.0 if k % 2 else 560.0)
		var start := int(k * RATE)
		for i in tick.size():
			out[(start + i) % out.size()] += tick[i] * 0.16
	return out


## The end: the first vessel's tune once more, but this time forwards.
func _landing(seconds: float) -> PackedFloat32Array:
	var out := _band(int(seconds * RATE), 40.0, 300.0)
	for i in out.size():
		var t := float(i) / RATE
		out[i] *= 0.7 * sin(PI * t / seconds)
	var tune := [293.7, 349.2, 293.7, 440.0, 392.0, 493.9, 440.0, 554.4, 587.3]
	for n in tune.size():
		out = _add(out, _shifted(_metal(4.0, [tune[n], tune[n] * 2.0, tune[n] * 3.0, tune[n] * 0.5], 1.2), 1.0 + n * 2.0, seconds), 0.4)
	return out
