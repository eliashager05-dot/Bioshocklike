class_name PaintPaper
extends RefCounted
## Aged printing paper with a double line around it and hollowed corners. Used by the menu board and by letters.

const INK := Color(0.2, 0.125, 0.07)


static func sheet(w: int, h: int, seed_value: int, border := true) -> Image:
	var fibre := FastNoiseLite.new()
	fibre.seed = seed_value
	fibre.frequency = 0.35
	fibre.fractal_octaves = 2
	var cloud := FastNoiseLite.new()
	cloud.seed = seed_value + 1
	cloud.frequency = 0.006
	cloud.fractal_octaves = 5
	var stain := FastNoiseLite.new()
	stain.seed = seed_value + 2
	stain.frequency = 0.004
	stain.fractal_octaves = 4
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var c := Vector2(minf(x + 0.5, w - x - 0.5), minf(y + 0.5, h - y - 0.5))  # Distance to the nearest corner's edges.
			var tone := Color(0.86, 0.765, 0.565)
			tone = tone.lerp(Color(0.77, 0.63, 0.4), clampf(0.35 + cloud.get_noise_2d(x, y) * 0.9, 0.0, 1.0))
			var spot := stain.get_noise_2d(x, y)
			tone = tone.lerp(Color(0.6, 0.44, 0.24), smoothstep(0.1, 0.6, spot) * 0.22)
			var rim := minf(c.x, c.y) + cloud.get_noise_2d(x * 3.0, y * 3.0) * 26.0
			tone = tone.lerp(Color(0.44, 0.3, 0.15), (1.0 - smoothstep(-6.0, 60.0, rim)) * 0.62)
			tone = tone * (1.0 + fibre.get_noise_2d(x, y * 0.4) * 0.05)
			if border:
				var worn := 0.82 + clampf(fibre.get_noise_2d(x * 0.5, y * 0.5) + cloud.get_noise_2d(x * 2.0, y * 2.0) * 0.6, -0.5, 0.18)
				var line := maxf(_line(c, 26.0, 40.0, 2.1), _line(c, 35.0, 40.0, 0.75))
				var jewel := absf(c.x - 44.0) + absf(c.y - 44.0)
				line = maxf(line, clampf(9.0 - jewel, 0.0, 1.0))
				tone = tone.lerp(INK, line * worn)
			image.set_pixel(x, y, tone)
	return image


## How much ink lies at `c` for a line `inset` from the edge, hollowed out with radius `r` at the corners.
static func _line(c: Vector2, inset: float, r: float, half: float) -> float:
	var q := c - Vector2(inset, inset)
	var d := 1e6
	if q.x >= 0.0 and q.y >= 0.0:
		d = absf(q.length() - r)
	if q.y > r:
		d = minf(d, absf(q.x))
	if q.x > r:
		d = minf(d, absf(q.y))
	return clampf(half + 0.5 - d, 0.0, 1.0)
