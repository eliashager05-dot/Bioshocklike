extends Node
## Draws the lettering of Aurelia and writes it as a real TrueType font: assets/fonts/aurelia.ttf.
## Every letter is a handful of pen strokes in a box one unit high. Capitals only, small letters look the same.
## Run: godot --headless --path . res://tools/generate_font.tscn, then import.

const EM := 1000.0
const CAP := 720.0
const THICK := 0.142
const THIN := 0.058
const GAP := 0.098  ## Air on both sides of a letter.
const W := 0.4

var _paths: Array[PackedVector2Array] = []  ## Closed outlines of the letter being drawn.
var _glyphs: Array[Dictionary] = []
var _codes: Dictionary[int, int] = {}


func _ready() -> void:
	_glyph("", 0.4, func() -> void: _stroke([Vector2(0, 0), Vector2(0, 1)], 0.06))
	_glyph(" ", 0.13, func() -> void: pass)
	_letters()
	DirAccess.make_dir_recursive_absolute("res://assets/fonts")
	var file := FileAccess.open("res://assets/fonts/aurelia.ttf", FileAccess.WRITE)
	file.store_buffer(_font())
	file.close()
	print("%d letters" % _glyphs.size())
	get_tree().quit()



## Adds one letter. `draw` puts strokes into a box from (0, 0) to (width, 1).
func _glyph(letters: String, width: float, draw: Callable, side := GAP) -> void:
	_paths = []
	draw.call()
	var index := _glyphs.size()
	var outlines: Array[PackedVector2Array] = []
	for path in _paths:
		var moved := PackedVector2Array()
		for p in path:
			moved.append(Vector2((p.x + side) * CAP, p.y * CAP).round())
		if Geometry2D.is_polygon_clockwise(moved):  # Godot counts with y pointing down.
			moved.reverse()
		outlines.append(moved)
	_glyphs.append({"advance": roundi((width + side * 2.0) * CAP), "outlines": outlines})
	for i in letters.length():
		_codes[letters.unicode_at(i)] = index
		var small := letters[i].to_lower()
		if small != letters[i]:
			_codes[small.unicode_at(0)] = index


# --- pen strokes --------------------------------------------------------------------------------

## A line of one thickness that swells slightly at both ends, cut flat along the ground.
func _stroke(points: Array, wide := THICK, flare := 0.0) -> void:
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	var along := (b - a).normalized()
	var flat := absf(along.y) > 0.5
	var side := Vector2(wide * 0.5 / absf(along.y), 0) if flat else Vector2(0, wide * 0.5 / absf(along.x))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var swell := 1.0 + absf(flare) * pow(maxf(2.0 * t - 1.0, 0.0 if flare < 0.0 else 1.0 - 2.0 * t), 5.0)
		left.append(a.lerp(b, t) - side * swell)
		right.append(a.lerp(b, t) + side * swell)
	right.reverse()
	left.append_array(right)
	_paths.append(left)


func _stem(x: float, from := 0.0, to := 1.0, wide := THICK) -> void:
	_stroke([Vector2(x, from), Vector2(x, to)], wide, 0.22 if from == 0.0 else -0.22)  # A stem that runs into a bow swells at the top only.


## A soft line through all points, thick where it runs upright.
func _pen(points: Array, thick := THICK, thin := THIN) -> void:
	var curve := Curve2D.new()
	for i in points.size():
		var way: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i] * 100.0, -way * 100.0, way * 100.0)
	curve.bake_interval = 2.5
	var line := curve.get_baked_points()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := way.orthogonal() * lerpf(thin, thick, pow(absf(way.y), 1.6)) * 0.5
		left.append(line[i] * 0.01 + side)
		right.append(line[i] * 0.01 - side)
	right.reverse()
	left.append_array(right)
	_paths.append(left)


## A thin crossbar with a small wedge at its free end.
func _bar(x0: float, x1: float, y: float, wedge := 0) -> void:
	_stroke([Vector2(x0, y), Vector2(x1, y)], THIN)
	if wedge != 0:
		var h := 0.075 * wedge
		_paths.append(PackedVector2Array([Vector2(x1, y - THIN * 0.5 * signf(wedge)), Vector2(x1, y + h + THIN * 0.5 * signf(wedge)), Vector2(x1 - 0.075, y)]))


## Part of a rounded box, thick where it runs upright and thin at the top and bottom. Degrees count from the right, upwards.
func _bow(center: Vector2, radius: Vector2, from: float, to: float, thick := THICK, thin := THIN) -> void:
	var outside := PackedVector2Array()
	var inside := PackedVector2Array()
	var steps := maxi(roundi(absf(to - from) / 7.0), 2)
	for i in steps + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / steps))
		var way := Vector2(cos(a), sin(a))
		var p := Vector2(signf(way.x) * pow(absf(way.x), 0.8), signf(way.y) * pow(absf(way.y), 0.8))
		outside.append(center + p * radius)
		inside.append(center + p * (radius - Vector2(thick, thin)))
	inside.reverse()
	outside.append_array(inside)
	_paths.append(outside)


func _dot(center: Vector2, r := 0.082) -> void:
	_paths.append(PackedVector2Array([center + Vector2(0, r * 1.15), center + Vector2(r, 0), center - Vector2(0, r * 1.15), center - Vector2(r, 0)]))


# --- the alphabet -------------------------------------------------------------------------------

func _letters() -> void:
	var t := THICK * 0.5
	var u := THIN * 0.5
	var l := t  # Middle of the left stem.
	var r := W - t
	var waist := 0.6
	var full := Vector2(W * 0.5, 0.5)
	var half := Vector2(W * 0.5, 0.5 + 0.012)
	var a := func() -> void:
		_stroke([Vector2(0.035, 0), Vector2(0.2, 1)], THIN * 1.15)
		_stroke([Vector2(0.375, 0), Vector2(0.235, 1)], THICK * 1.05)
		_bar(0.07, 0.34, 0.27)
	var o := func() -> void:
		_bow(full, half, 88, 272)
		_bow(full, half, -92, 92)
	var u_shape := func() -> void:
		_stem(l, 0.25)
		_stem(r, 0.25, 1.0, THIN * 1.3)
		_bow(Vector2(W * 0.5, 0.3), Vector2(W * 0.5, 0.312), 178, 272)
		_bow(Vector2(W * 0.5, 0.3), Vector2(W * 0.5 - THICK * 0.5 + THIN * 0.65, 0.312), 268, 362, THIN * 1.3)
	_glyph("A", 0.41, a, 0.065)
	_glyph("Ä", 0.41, func() -> void:
		a.call()
		_dot(Vector2(0.12, 1.14), 0.064)
		_dot(Vector2(0.32, 1.14), 0.064), 0.065)
	_glyph("O", W, o, 0.085)
	_glyph("Ö", W, func() -> void:
		o.call()
		_dot(Vector2(0.1, 1.14), 0.064)
		_dot(Vector2(0.3, 1.14), 0.064), 0.085)
	_glyph("U", W, u_shape)
	_glyph("Ü", W, func() -> void:
		u_shape.call()
		_dot(Vector2(0.1, 1.14), 0.064)
		_dot(Vector2(0.3, 1.14), 0.064))
	_glyph("B", 0.39, func() -> void:
		_stem(l)
		_bar(l, 0.19, 1.0 - u)
		_bar(l, 0.2, 0.56)
		_bar(l, 0.2, u)
		_bow(Vector2(0.18, 0.765), Vector2(0.18, 0.235), -92, 92, THICK * 0.92)
		_bow(Vector2(0.19, 0.295), Vector2(0.2, 0.295), -92, 92))
	_glyph("C", 0.37, func() -> void:
		_bow(Vector2(0.2, 0.5), half, 50, 310)
		_stroke([Vector2(0.325, 0.7), Vector2(0.325, 0.93)], THIN)
		_stroke([Vector2(0.325, 0.07), Vector2(0.325, 0.28)], THIN * 0.8), 0.085)
	_glyph("D", W, func() -> void:
		_stem(l)
		_bar(l, 0.17, 1.0 - u)
		_bar(l, 0.17, u)
		_bow(Vector2(0.16, 0.5), Vector2(0.24, 0.5), -92, 92))
	_glyph("E", 0.34, func() -> void:
		_stem(l)
		_bar(l, 0.34, 1.0 - u, -1)
		_bar(l, 0.27, waist)
		_bar(l, 0.35, u, 1))
	_glyph("F", 0.32, func() -> void:
		_stem(l)
		_bar(l, 0.33, 1.0 - u, -1)
		_bar(l, 0.27, waist), 0.095)
	_glyph("G", 0.39, func() -> void:
		_bow(Vector2(0.2, 0.5), half, 50, 272)
		_bow(Vector2(0.2, 0.3), Vector2(0.19, 0.312), 266, 362, THICK * 0.9)
		_stem(0.39 - THICK * 0.52, 0.2, 0.42, THICK * 0.9)
		_bar(0.2, 0.42, 0.42)
		_stroke([Vector2(0.325, 0.7), Vector2(0.325, 0.93)], THIN), 0.085)
	_glyph("H", W, func() -> void:
		_stem(l)
		_stem(r)
		_bar(l, r, waist))
	_glyph("I", THICK, func() -> void: _stem(t))
	_glyph("J", 0.3, func() -> void:
		_stem(0.3 - t, 0.25)
		_bow(Vector2(0.13, 0.26), Vector2(0.17, 0.272), 232, 362), 0.08)
	_glyph("K", 0.4, func() -> void:
		_stem(l)
		_stroke([Vector2(l, 0.42), Vector2(0.35, 1)], THIN * 1.1)
		_stroke([Vector2(0.345, 0), Vector2(0.18, 0.62)], THICK * 1.05), 0.09)
	_glyph("L", 0.32, func() -> void:
		_stem(l)
		_bar(l, 0.33, u, 1), 0.09)
	_glyph("M", 0.52, func() -> void:
		_stem(0.035, 0, 1, THIN * 1.25)
		_stem(0.52 - t)
		_stroke([Vector2(0.245, 0.0), Vector2(0.075, 1)], THICK)
		_stroke([Vector2(0.245, 0.0), Vector2(0.43, 1)], THIN))
	_glyph("N", 0.41, func() -> void:
		_stem(0.035, 0, 1, THIN * 1.25)
		_stem(0.375, 0, 1, THIN * 1.25)
		_stroke([Vector2(0.33, 0), Vector2(0.08, 1)], THICK))
	_glyph("P", 0.37, func() -> void:
		_stem(l)
		_bar(l, 0.18, 1.0 - u)
		_bar(l, 0.18, 0.44)
		_bow(Vector2(0.17, 0.705), Vector2(0.2, 0.295), -92, 92), 0.09)
	_glyph("Q", W, func() -> void:
		o.call()
		_stroke([Vector2(0.36, -0.13), Vector2(0.25, 0.12)], THICK * 0.8), 0.085)
	_glyph("R", 0.39, func() -> void:
		_stem(l)
		_bar(l, 0.18, 1.0 - u)
		_bar(l, 0.18, 0.48)
		_bow(Vector2(0.17, 0.725), Vector2(0.2, 0.275), -92, 92)
		_stroke([Vector2(0.335, 0), Vector2(0.2, 0.5)], THICK * 1.05), 0.09)
	_glyph("S", 0.36, _s, 0.085)
	_glyph("ß", 0.36 * 2.0 + 0.17, func() -> void:  # Capitals: written as a double S.
		_s()
		var first := _paths.duplicate()
		_paths = []
		_s()
		for path in _paths:
			for i in path.size():
				path[i].x += 0.36 + 0.17
			first.append(path)
		_paths = first, 0.085)
	_glyph("T", 0.38, func() -> void:
		_stem(0.19)
		_bar(0.19, 0.38, 1.0 - u, -1)
		_bar(0.19, 0.0, 1.0 - u)
		_paths.append(PackedVector2Array([Vector2(0, 1.0), Vector2(0, 0.875), Vector2(0.075, 0.97)])), 0.07)
	_glyph("V", 0.41, func() -> void:
		_stroke([Vector2(0.19, 0), Vector2(0.045, 1)], THICK * 1.05)
		_stroke([Vector2(0.215, 0), Vector2(0.375, 1)], THIN * 1.15), 0.065)
	_glyph("W", 0.6, func() -> void:
		_stroke([Vector2(0.17, 0), Vector2(0.045, 1)], THICK)
		_stroke([Vector2(0.18, 0), Vector2(0.3, 1)], THIN)
		_stroke([Vector2(0.4, 0), Vector2(0.28, 1)], THICK)
		_stroke([Vector2(0.415, 0), Vector2(0.565, 1)], THIN * 1.15), 0.065)
	_glyph("X", 0.4, func() -> void:
		_stroke([Vector2(0.35, 0), Vector2(0.05, 1)], THICK * 1.05)
		_stroke([Vector2(0.03, 0), Vector2(0.365, 1)], THIN * 1.15), 0.07)
	_glyph("Y", 0.4, func() -> void:
		_stem(0.2, 0, 0.5)
		_stroke([Vector2(0.2, 0.4), Vector2(0.05, 1)], THICK)
		_stroke([Vector2(0.21, 0.4), Vector2(0.37, 1)], THIN * 1.15), 0.065)
	_glyph("Z", 0.36, func() -> void:
		_bar(0.36, 0.01, 1.0 - u)
		_paths.append(PackedVector2Array([Vector2(0.01, 1.0), Vector2(0.01, 0.875), Vector2(0.085, 0.97)]))
		_bar(0.0, 0.36, u, 1)
		_stroke([Vector2(0.075, 0), Vector2(0.285, 1)], THICK * 1.05), 0.08)
	_figures(l, t, u)
	_marks()


func _s() -> void:
	_pen([Vector2(0.325, 0.79), Vector2(0.285, 0.945), Vector2(0.18, 0.98), Vector2(0.085, 0.9), Vector2(0.075, 0.75), Vector2(0.17, 0.56), Vector2(0.275, 0.38),
			Vector2(0.28, 0.13), Vector2(0.18, 0.02), Vector2(0.075, 0.055), Vector2(0.035, 0.22)], THICK * 1.04)


func _figures(l: float, t: float, u: float) -> void:
	_glyph("0", 0.38, func() -> void:
		_bow(Vector2(0.19, 0.5), Vector2(0.19, 0.512), 88, 272)
		_bow(Vector2(0.19, 0.5), Vector2(0.19, 0.512), -92, 92), 0.08)
	_glyph("1", 0.22, func() -> void:
		_stem(0.22 - t)
		_stroke([Vector2(0.0, 0.8), Vector2(0.16, 0.985)], THIN * 1.3), 0.08)
	_glyph("2", 0.36, func() -> void:
		_pen([Vector2(0.035, 0.77), Vector2(0.075, 0.94), Vector2(0.18, 0.98), Vector2(0.275, 0.88), Vector2(0.28, 0.7), Vector2(0.19, 0.42), Vector2(0.09, 0.2), Vector2(0.055, 0.02)])
		_bar(0.0, 0.36, u, 1), 0.08)
	_glyph("3", 0.36, func() -> void:
		_bow(Vector2(0.17, 0.765), Vector2(0.17, 0.247), -92, 150, THICK * 0.92)
		_bow(Vector2(0.17, 0.28), Vector2(0.19, 0.292), -155, 92)
		_bar(0.11, 0.2, 0.545), 0.08)
	_glyph("4", 0.4, func() -> void:
		_stem(0.4 - t - 0.06)
		_stroke([Vector2(0.03, 0.28), Vector2(0.25, 1)], THIN * 1.1)
		_bar(0.0, 0.4, 0.27), 0.07)
	_glyph("5", 0.36, func() -> void:
		_stroke([Vector2(0.06, 0.5), Vector2(0.06, 1)], THIN * 1.2)
		_bar(0.04, 0.33, 1.0 - u, -1)
		_bow(Vector2(0.17, 0.3), Vector2(0.19, 0.312), -155, 140), 0.08)
	_glyph("6", 0.38, func() -> void:
		_bow(Vector2(0.19, 0.5), Vector2(0.19, 0.512), 60, 272)
		_bow(Vector2(0.19, 0.3), Vector2(0.19, 0.312), -92, 130), 0.08)
	_glyph("7", 0.36, func() -> void:
		_bar(0.36, 0.0, 1.0 - u)
		_paths.append(PackedVector2Array([Vector2(0.0, 1.0), Vector2(0.0, 0.86), Vector2(0.08, 0.97)]))
		_stroke([Vector2(0.12, 0), Vector2(0.3, 1)], THICK * 0.95), 0.07)
	_glyph("8", 0.38, func() -> void:
		for side: Array in [[88, 272], [-92, 92]]:
			_bow(Vector2(0.19, 0.765), Vector2(0.17, 0.247), side[0], side[1], THICK * 0.9)
			_bow(Vector2(0.19, 0.28), Vector2(0.19, 0.292), side[0], side[1]), 0.08)
	_glyph("9", 0.38, func() -> void:
		_bow(Vector2(0.19, 0.5), Vector2(0.19, 0.512), -120, 92)
		_bow(Vector2(0.19, 0.7), Vector2(0.19, 0.312), 88, 310), 0.08)


func _marks() -> void:
	_glyph(".", 0.15, func() -> void: _dot(Vector2(0.075, 0.09)), 0.05)
	_glyph("·", 0.15, func() -> void: _dot(Vector2(0.075, 0.5)), 0.06)
	_glyph("…", 0.55, func() -> void:
		for i in 3:
			_dot(Vector2(0.075 + i * 0.2, 0.09)), 0.05)
	_glyph(":", 0.15, func() -> void:
		_dot(Vector2(0.075, 0.09))
		_dot(Vector2(0.075, 0.6)), 0.06)
	_glyph(",", 0.15, func() -> void:
		_dot(Vector2(0.075, 0.09))
		_stroke([Vector2(0.02, -0.13), Vector2(0.1, 0.08)], THIN), 0.05)
	_glyph("!", 0.15, func() -> void:
		_dot(Vector2(0.075, 0.09))
		_paths.append(PackedVector2Array([Vector2(0.005, 1), Vector2(0.145, 1), Vector2(0.095, 0.28), Vector2(0.055, 0.28)])), 0.08)
	_glyph("?", 0.34, func() -> void:
		_dot(Vector2(0.16, 0.09))
		_pen([Vector2(0.035, 0.77), Vector2(0.075, 0.94), Vector2(0.18, 0.98), Vector2(0.265, 0.88), Vector2(0.265, 0.7), Vector2(0.185, 0.5), Vector2(0.16, 0.27)]), 0.08)
	_glyph("-–", 0.24, func() -> void: _bar(0, 0.24, 0.45), 0.07)
	_glyph("+", 0.28, func() -> void:
		_bar(0, 0.28, 0.45)
		_stroke([Vector2(0.14, 0.28), Vector2(0.14, 0.62)], THIN), 0.08)
	_glyph("/", 0.3, func() -> void: _stroke([Vector2(0.03, -0.05), Vector2(0.27, 1.05)], THIN * 1.1), 0.05)
	_glyph("|", THIN, func() -> void: _stroke([Vector2(THIN * 0.5, -0.05), Vector2(THIN * 0.5, 1.05)], THIN * 0.8), 0.12)
	_glyph("'’", 0.1, func() -> void: _paths.append(PackedVector2Array([Vector2(0, 1), Vector2(0.1, 1), Vector2(0.04, 0.74)])), 0.05)
	_glyph("(", 0.16, func() -> void: _bow(Vector2(0.2, 0.5), Vector2(0.2, 0.58), 115, 245, THICK * 0.7, 0.04), 0.07)
	_glyph(")", 0.16, func() -> void: _bow(Vector2(-0.04, 0.5), Vector2(0.2, 0.58), -65, 65, THICK * 0.7, 0.04), 0.07)
	_glyph("[", 0.17, func() -> void:
		_stroke([Vector2(0.03, -0.06), Vector2(0.03, 1.06)], THIN)
		_bar(0, 0.16, 1.04)
		_bar(0, 0.16, -0.04), 0.07)
	_glyph("]", 0.17, func() -> void:
		_stroke([Vector2(0.14, -0.06), Vector2(0.14, 1.06)], THIN)
		_bar(0.01, 0.17, 1.04)
		_bar(0.01, 0.17, -0.04), 0.07)
	_glyph(">", 0.24, func() -> void: _paths.append(PackedVector2Array([Vector2(0, 0.2), Vector2(0.24, 0.47), Vector2(0, 0.74), Vector2(0.07, 0.47)])), 0.06)
	for mirrored: bool in [true, false]:
		_glyph("«" if mirrored else "»", 0.36, func() -> void:
			for x: float in [0.0, 0.18]:
				var tip := PackedVector2Array([Vector2(x, 0.2), Vector2(x + 0.18, 0.45), Vector2(x, 0.7), Vector2(x + 0.06, 0.45)])
				for i in 4:
					tip[i].x = 0.36 - tip[i].x if mirrored else tip[i].x
				_paths.append(tip), 0.06)
	_glyph("%", 0.62, func() -> void:
		_stroke([Vector2(0.16, 0), Vector2(0.46, 1)], THIN)
		for c: Vector2 in [Vector2(0.12, 0.76), Vector2(0.5, 0.24)]:
			_bow(c, Vector2(0.12, 0.24), 88, 272, 0.07, 0.04)
			_bow(c, Vector2(0.12, 0.24), -92, 92, 0.07, 0.04), 0.07)
	_glyph("●", 0.36, func() -> void: _paths.append(_circle(Vector2(0.18, 0.4), 0.18)), 0.05)
	_glyph("○", 0.36, func() -> void:
		for side: Array in [[88, 272], [-92, 92]]:
			var ring := _circle(Vector2(0.18, 0.4), 0.18, side[0], side[1])
			var inner := _circle(Vector2(0.18, 0.4), 0.135, side[0], side[1])
			inner.reverse()
			ring.append_array(inner)
			_paths.append(ring), 0.05)


func _circle(center: Vector2, r: float, from := 0.0, to := 350.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 25:
		points.append(center + Vector2.from_angle(deg_to_rad(lerpf(from, to, i / 24.0))) * r)
	return points


# --- the file -----------------------------------------------------------------------------------

func _buffer() -> StreamPeerBuffer:
	var out := StreamPeerBuffer.new()
	out.big_endian = true
	return out


func _font() -> PackedByteArray:
	var glyf := _buffer()
	var loca := _buffer()
	var hmtx := _buffer()
	var most_points := 0
	var most_outlines := 0
	var widest := 0
	var bounds := Rect2(0, 0, 1, 1)
	for glyph in _glyphs:
		loca.put_u32(glyf.get_position())
		var outlines: Array[PackedVector2Array] = glyph.outlines
		var box := Rect2()
		if not outlines.is_empty():
			box = Rect2(outlines[0][0], Vector2.ZERO)
			var count := 0
			for path in outlines:
				count += path.size()
				for p in path:
					box = box.expand(p)
			most_points = maxi(most_points, count)
			most_outlines = maxi(most_outlines, outlines.size())
			bounds = bounds.merge(box)
			glyf.put_16(outlines.size())
			for v: float in [box.position.x, box.position.y, box.end.x, box.end.y]:
				glyf.put_16(int(v))
			var last := -1
			for path in outlines:
				last += path.size()
				glyf.put_u16(last)
			glyf.put_u16(0)
			for i in count:
				glyf.put_u8(1)  # On the curve, both coordinates as words.
			for axis in 2:
				var before := 0
				for path in outlines:
					for p in path:
						glyf.put_16(int(p[axis]) - before)
						before = int(p[axis])
			while glyf.get_position() % 4:
				glyf.put_u8(0)
		hmtx.put_u16(glyph.advance)
		hmtx.put_16(int(box.position.x))
		widest = maxi(widest, glyph.advance)
	loca.put_u32(glyf.get_position())

	var head := _buffer()
	head.put_u32(0x00010000)
	head.put_u32(0x00010000)
	head.put_u32(0)
	head.put_u32(0x5F0F3CF5)
	head.put_u16(0x000B)
	head.put_u16(int(EM))
	head.put_64(0)
	head.put_64(0)
	for v: float in [bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y]:
		head.put_16(int(v))
	for v: int in [0, 8, 2, 1, 0]:
		head.put_16(v)
	var ascent := 900
	var descent := -200
	var hhea := _buffer()
	hhea.put_u32(0x00010000)
	for v: int in [ascent, descent, 0, widest, 0, 0, int(bounds.end.x), 1, 0, 0, 0, 0, 0, 0, 0, _glyphs.size()]:
		hhea.put_16(v)
	var maxp := _buffer()
	maxp.put_u32(0x00010000)
	for v: int in [_glyphs.size(), most_points, most_outlines, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0]:
		maxp.put_u16(v)
	var os2 := _buffer()
	for v: int in [3, 500, 400, 3, 0, 300, 300, 0, 0, 300, 300, 0, 300, 50, 300, 0]:
		os2.put_u16(v)
	for i in 10 + 16:  # Panose, unicode ranges.
		os2.put_u8(0)
	os2.put_data("AURL".to_ascii_buffer())
	for v: int in [0x40, 32, 0xFFFF, ascent, descent, 0, 1000, 250]:
		os2.put_u16(v & 0xFFFF)
	os2.put_u64(1)
	for v: int in [int(CAP), int(CAP), 0, 32, 0]:
		os2.put_u16(v)

	var codes := _codes.keys()
	codes.sort()
	var cmap := _buffer()
	for v: int in [0, 1, 3, 1]:
		cmap.put_u16(v)
	cmap.put_u32(12)
	var segments := codes.size() + 1
	var power := int(pow(2, floorf(log(segments) / log(2))))
	for v: int in [4, 16 + segments * 8, 0, segments * 2, power * 2, int(log(power) / log(2) + 0.5), segments * 2 - power * 2]:
		cmap.put_u16(v)
	for code: int in codes:
		cmap.put_u16(code)
	cmap.put_u16(0xFFFF)
	cmap.put_u16(0)
	for code: int in codes:
		cmap.put_u16(code)
	cmap.put_u16(0xFFFF)
	for code: int in codes:
		cmap.put_u16((_codes[code] - code) & 0xFFFF)
	cmap.put_u16(1)
	for i in segments:
		cmap.put_u16(0)

	var names := {1: "Aurelia", 2: "Regular", 4: "Aurelia Regular", 6: "Aurelia-Regular"}
	var name_table := _buffer()
	name_table.put_u16(0)
	name_table.put_u16(names.size())
	name_table.put_u16(6 + names.size() * 12)
	var texts := _buffer()
	for id: int in names:
		var from := texts.get_position()
		for i in (names[id] as String).length():
			texts.put_u16((names[id] as String).unicode_at(i))
		for v: int in [3, 1, 0x409, id, texts.get_position() - from, from]:
			name_table.put_u16(v)
	name_table.put_data(texts.data_array)
	var post := _buffer()
	post.put_u32(0x00030000)
	for i in 7:
		post.put_u32(0)

	var tables := {"OS/2": os2, "cmap": cmap, "glyf": glyf, "head": head, "hhea": hhea, "hmtx": hmtx, "loca": loca, "maxp": maxp, "name": name_table, "post": post}
	var out := _buffer()
	out.put_u32(0x00010000)
	for v: int in [tables.size(), 128, 3, tables.size() * 16 - 128]:
		out.put_u16(v)
	var body := _buffer()
	for tag: String in tables:
		var bytes: PackedByteArray = (tables[tag] as StreamPeerBuffer).data_array
		var length := bytes.size()
		while bytes.size() % 4:
			bytes.append(0)
		var sum := 0
		for i in range(0, bytes.size(), 4):
			sum = (sum + (bytes[i] << 24 | bytes[i + 1] << 16 | bytes[i + 2] << 8 | bytes[i + 3])) & 0xFFFFFFFF
		out.put_data(tag.to_ascii_buffer())
		out.put_u32(sum)
		out.put_u32(12 + tables.size() * 16 + body.get_position())
		out.put_u32(length)
		body.put_data(bytes)
	out.put_data(body.data_array)
	return out.data_array
