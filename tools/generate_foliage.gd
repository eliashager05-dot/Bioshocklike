extends Node
## Paints the leaf and flower atlas (4 x 4 pictures with transparency and normals) and the tiling hedge texture.
## Petals are painted grey; the foliage shader colours them per card.

const SIZE := 2048
const CELL := 512
const DIR := "res://assets/textures/"

enum Leaf { OVAL, IVY, ROUND, BLADE, PETAL, HEART }

var rng := RandomNumberGenerator.new()
var color_map := PackedByteArray()
var normal_map := PackedByteArray()
var width := SIZE
var origin := Vector2.ZERO
var limit := Rect2()
var wrap := false


func _ready() -> void:
	_cloud_body()
	if "cloud" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	if "fir" in OS.get_cmdline_user_args():
		_fir()
		get_tree().quit()
		return
	_blank(SIZE)
	var painters: Array[Callable] = [_twig, _cluster, _ivy, _box_leaves, _grass, _frond, _stem, _cypress,
			_rose, _daisy, _hydrangea, _pansy, _scattered, _posy, _laurel, _wisteria]
	for i in painters.size():
		origin = Vector2(i % 4, i / 4) * CELL
		limit = Rect2(origin + Vector2(3, 3), Vector2(CELL - 6, CELL - 6))
		rng.seed = 100 + i
		painters[i].call()
	_bleed()
	Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, color_map).save_png(DIR + "foliage_albedo.png")
	Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, normal_map).save_png(DIR + "foliage_normal.png")
	_hedge()
	_fir()
	get_tree().quit()


func _blank(size: int) -> void:
	width = size
	color_map = PackedByteArray()
	color_map.resize(size * size * 4)
	normal_map = PackedByteArray()
	normal_map.resize(size * size * 3)
	normal_map.fill(255)
	for i in size * size:
		normal_map[i * 3] = 128
		normal_map[i * 3 + 1] = 128


## Half the width of a leaf at `u` (0 stalk, 1 tip), as a share of its largest half width.
static func _outline(shape: Leaf, u: float) -> float:
	match shape:
		Leaf.OVAL:
			return pow(sin(PI * pow(u, 0.75)), 0.85)
		Leaf.ROUND:
			return sqrt(maxf(1.0 - pow(u * 2.0 - 1.0, 2.0), 0.0))
		Leaf.BLADE:
			return (1.0 - u * u) * minf(u * 8.0 + 0.6, 1.0)
		Leaf.PETAL:
			return pow(sin(PI * pow(u, 1.6) * 0.96 + 0.06), 0.7)
		Leaf.HEART:
			return pow(sin(PI * pow(u, 0.5)), 0.9)
	return 1.0


## Paints one leaf. `at` is the stalk end in pixels from the corner of the picture, `angle` 0 points upwards.
func _leaf(at: Vector2, angle: float, long: float, wide: float, shape: Leaf, color: Color, light := 1.0) -> void:
	var way := Vector2(sin(angle), -cos(angle))
	var across := Vector2(-way.y, way.x)
	var tilt := Vector2(rng.randf_range(-0.28, 0.28), rng.randf_range(-0.28, 0.28))
	var reach := maxf(wide, long) + 2.0
	var middle := origin + at + way * long * 0.5
	var shine := rng.randf_range(0.85, 1.12)
	for y in range(int(middle.y - reach), int(middle.y + reach) + 1):
		for x in range(int(middle.x - reach), int(middle.x + reach) + 1):
			if not wrap and not limit.has_point(Vector2(x, y)):
				continue
			var p := Vector2(x, y) - origin - at
			var u := p.dot(way) / long
			if u < 0.0 or u > 1.0:
				continue
			var v := p.dot(across) / wide
			var half := 0.0
			if shape == Leaf.IVY:  # Five lobes around the stalk.
				var q := Vector2(p.dot(across) / wide, (u - 0.3) * 1.45)
				var a := atan2(q.x, q.y)
				half = 0.52 + 0.4 * pow(absf(cos(a * 1.25)), 0.8) * (1.0 - absf(a) * 0.12)
				if q.length() > half:
					continue
				v = clampf(q.x / half, -1.0, 1.0)
				half = 1.0
			else:
				half = _outline(shape, u)
				if half <= 0.02 or absf(v) > half:
					continue
			var s := v / half
			var rib := smoothstep(0.0, 0.1, absf(v))
			var vein := 0.5 + 0.5 * sin((u * 9.0 - absf(v) * 3.4) * TAU * 0.75)
			var petal := shape == Leaf.PETAL
			var tone := light * shine * (0.86 + 0.14 * rib + vein * (0.05 if petal else 0.1)) * (1.0 - 0.25 * pow(absf(s), 6.0))
			tone *= (0.72 + 0.34 * u) if petal else (0.84 + 0.22 * u)
			var c := color * tone
			var i := posmod(y, width) * width + posmod(x, width)
			color_map[i * 4] = int(clampf(c.r, 0.0, 1.0) * 255.0)
			color_map[i * 4 + 1] = int(clampf(c.g, 0.0, 1.0) * 255.0)
			color_map[i * 4 + 2] = int(clampf(c.b, 0.0, 1.0) * 255.0)
			color_map[i * 4 + 3] = 255
			var n2 := across * (s * 0.42 - signf(v) * (1.0 - rib) * 0.5) + way * (u - 0.5) * 0.5 + tilt + way * (vein - 0.5) * 0.1
			var n := Vector3(n2.x, -n2.y, 1.0).normalized()
			normal_map[i * 3] = int(n.x * 127.0 + 128.0)
			normal_map[i * 3 + 1] = int(n.y * 127.0 + 128.0)
			normal_map[i * 3 + 2] = int(n.z * 127.0 + 128.0)


func _green(warm := 0.5) -> Color:
	var c := Color(0.2, 0.34, 0.09).lerp(Color(0.42, 0.53, 0.14), rng.randf() * warm + rng.randf() * 0.35)
	return c.lerp(Color(0.62, 0.5, 0.14), 0.5) if rng.randf() < 0.035 else c


func _twig_line(from: Vector2, to: Vector2, thick: float, color := Color(0.3, 0.22, 0.12)) -> void:
	_leaf(from, atan2(to.x - from.x, from.y - to.y), from.distance_to(to), thick, Leaf.BLADE, color)


func _twig() -> void:
	for branch: Vector2 in [Vector2(-1.0, 250), Vector2(0.95, 230), Vector2(-0.5, 330), Vector2(0.5, 340), Vector2(0.0, 420)]:
		var foot := Vector2(256, 500 - (60 if absf(branch.x) > 0.7 else 0))
		var way := Vector2(sin(branch.x), -cos(branch.x))
		_twig_line(foot, foot + way * branch.y, 5.0)
		for i in 13:
			var u := 0.22 + i * 0.062
			var side := -1.0 if i % 2 else 1.0
			_leaf(foot + way * branch.y * u, branch.x + side * rng.randf_range(0.6, 1.15), rng.randf_range(74, 104), rng.randf_range(19, 27), Leaf.OVAL, _green(), 0.62 + 0.42 * u)
		_leaf(foot + way * branch.y * 0.95, branch.x, 90, 24, Leaf.OVAL, _green(1.0), 1.05)


func _cluster() -> void:
	for i in 95:
		var ring := 1.0 - i / 95.0
		var a := i * 2.39996
		var foot := Vector2(256, 262) + Vector2(sin(a), -cos(a)) * ring * 165.0
		_leaf(foot, a + rng.randf_range(-0.5, 0.5), rng.randf_range(58, 86), rng.randf_range(17, 25), Leaf.OVAL, _green(), 0.5 + 0.55 * (i / 95.0))


func _ivy() -> void:
	for vine in 5:
		var p := Vector2(90 + vine * 84, 30)
		for i in 15:
			var q := p + Vector2(rng.randf_range(-24, 24), 31)
			_twig_line(p, q, 3.0)
			p = q
			_leaf(p, PI + rng.randf_range(-1.1, 1.1), rng.randf_range(58, 88), rng.randf_range(30, 42), Leaf.IVY, _green(0.25).lerp(Color(0.12, 0.27, 0.1), 0.45), 0.6 + 0.035 * i)


func _box_leaves() -> void:
	for i in 420:
		var ring := sqrt(rng.randf()) * (1.0 - i / 1300.0)
		var a := rng.randf() * TAU
		_leaf(Vector2(256, 262) + Vector2(sin(a), -cos(a)) * ring * 222.0, a + rng.randf_range(-1.2, 1.2), rng.randf_range(24, 34), rng.randf_range(8, 12), Leaf.OVAL, _green(0.4), 0.45 + 0.6 * i / 420.0)


func _grass() -> void:
	for i in 75:
		var x := rng.randf_range(60, 452)
		_leaf(Vector2(x, 508), (x - 256.0) / 420.0 + rng.randf_range(-0.3, 0.3), rng.randf_range(210, 480), rng.randf_range(5, 9), Leaf.BLADE, _green(0.9), rng.randf_range(0.6, 1.1))


## Palm frond seen from above, stalk at the bottom.
func _frond() -> void:
	for i in 44:
		var u := i / 44.0
		for s: float in [-1.0, 1.0]:
			_leaf(Vector2(256, 500 - u * 440.0), s * lerpf(1.25, 0.35, u), 235.0 * sin(PI * (0.14 + u * 0.72)), 7.5, Leaf.BLADE, _green(0.45), rng.randf_range(0.75, 1.05))
	_twig_line(Vector2(256, 508), Vector2(256, 30), 6.0, Color(0.5, 0.55, 0.22))


func _stem() -> void:
	for i in 9:
		var x := 256.0 + (i - 4) * 26.0
		var top := Vector2(256.0 + (i - 4) * 48.0, rng.randf_range(40, 150))
		_twig_line(Vector2(x, 508), top, 5.0, Color(0.27, 0.42, 0.13))
		for j in 9:
			var u := 0.05 + j * 0.095
			_leaf(Vector2(x, 508).lerp(top, u), (i - 4) * 0.08 + (-1.0 if j % 2 else 1.0) * rng.randf_range(0.5, 1.0), rng.randf_range(75, 120), rng.randf_range(13, 20), Leaf.OVAL, _green(), 0.55 + 0.5 * u)


func _cypress() -> void:
	for i in 260:
		var u := i / 260.0
		var y := 500.0 - u * 420.0
		var span := 175.0 * (1.0 - u * 0.75)
		_leaf(Vector2(256.0 + rng.randf_range(-1, 1) * span, y), rng.randf_range(-0.55, 0.55), rng.randf_range(48, 80), rng.randf_range(6, 10), Leaf.BLADE, _green(0.2).lerp(Color(0.1, 0.22, 0.11), 0.5), rng.randf_range(0.6, 1.05))


func _flower(at: Vector2, r: float, petals: int, layers: int, eye: float, wide := 0.42) -> void:
	for layer in layers:
		var scale := 1.0 - layer * 0.74 / layers
		for i in petals:
			var a := TAU * (i + layer * 0.5) / petals + rng.randf_range(-0.08, 0.08)
			_leaf(at, a, r * scale * rng.randf_range(0.93, 1.04), r * scale * wide, Leaf.PETAL, Color(0.93, 0.93, 0.93), 0.8 + 0.2 * layer / layers + rng.randf_range(-0.07, 0.07))
	if eye > 0.0:
		for i in 30:
			var a := i * 2.4
			_leaf(at + Vector2(sin(a), -cos(a)) * eye * sqrt(i / 30.0), a, eye * 0.35, eye * 0.14, Leaf.ROUND, Color(0.95, 0.68, 0.14), rng.randf_range(0.65, 1.1))


func _rose() -> void:
	for i in 7:
		_leaf(Vector2(256, 256), i * 0.9, 245, 48, Leaf.OVAL, _green(), 0.75)
	_flower(Vector2(256, 256), 205, 6, 7, 0.0, 0.62)


func _daisy() -> void:
	_flower(Vector2(256, 256), 240, 17, 2, 58.0, 0.15)


func _hydrangea() -> void:
	for i in 9:
		_leaf(Vector2(256, 256), i * 0.7, 246, 52, Leaf.OVAL, _green(), 0.6)
	for i in 46:
		var a := i * 2.39996
		var ring := sqrt(1.0 - i / 46.0)
		_flower(Vector2(256, 250) + Vector2(sin(a), -cos(a)) * ring * 165.0, rng.randf_range(38, 47), 4, 1, 5.0, 0.6)


func _pansy() -> void:
	for spot: Vector3 in [Vector3(150, 160, 118), Vector3(360, 175, 122), Vector3(250, 345, 130)]:
		for i in 4:
			_leaf(Vector2(spot.x, spot.y), i * 1.6 + spot.x, spot.z * 1.15, 30, Leaf.OVAL, _green(), 0.7)
	for spot: Vector3 in [Vector3(150, 160, 118), Vector3(360, 175, 122), Vector3(250, 345, 130)]:
		_flower(Vector2(spot.x, spot.y), spot.z, 5, 1, 14.0, 0.62)


## Loose petals lying on the ground.
func _scattered() -> void:
	for i in 34:
		_leaf(Vector2(rng.randf_range(40, 470), rng.randf_range(40, 470)), rng.randf() * TAU, rng.randf_range(24, 38), rng.randf_range(11, 17), Leaf.PETAL, Color(0.93, 0.93, 0.93), rng.randf_range(0.75, 1.05))


func _posy() -> void:
	for i in 60:
		var a := rng.randf() * TAU
		_leaf(Vector2(256, 262) + Vector2(sin(a), -cos(a)) * rng.randf() * 160.0, a, rng.randf_range(60, 90), rng.randf_range(12, 20), Leaf.OVAL, _green(), rng.randf_range(0.55, 0.95))
	for i in 15:
		var a := i * 2.39996
		_flower(Vector2(256, 256) + Vector2(sin(a), -cos(a)) * sqrt(i / 15.0) * 185.0, rng.randf_range(44, 58), 6, 2, 9.0, 0.42)


func _laurel() -> void:
	for i in 15:
		for s: float in [-1.0, 1.0]:
			_leaf(Vector2(256, 480 - i * 29), s * (0.95 - i * 0.03), 185.0 - absf(i - 5) * 7.0, 27, Leaf.OVAL, _green(0.2), 0.7 + i * 0.02)
	_leaf(Vector2(256, 100), 0.0, 90, 24, Leaf.OVAL, _green())


## Hanging bunch of blossoms, thin at the bottom.
func _wisteria() -> void:
	for i in 120:
		var u := i / 120.0
		var span := 130.0 * (1.0 - u * 0.85)
		_flower(Vector2(256.0 + rng.randf_range(-1, 1) * span, 60 + u * 400.0), rng.randf_range(22, 32), 4, 1, 3.0, 0.6)


func _hedge() -> void:
	const TILE := 1024
	_blank(TILE)
	wrap = true
	origin = Vector2.ZERO
	rng.seed = 9
	for i in TILE * TILE:
		color_map[i * 4] = 18
		color_map[i * 4 + 1] = 30
		color_map[i * 4 + 2] = 10
	for i in 5200:
		_leaf(Vector2(rng.randf(), rng.randf()) * TILE, rng.randf() * TAU, rng.randf_range(34, 52), rng.randf_range(10, 16), Leaf.OVAL, _green(0.35), 0.3 + 0.7 * i / 5200.0)
	var albedo := Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, color_map)
	albedo.convert(Image.FORMAT_RGB8)
	albedo.save_png(DIR + "hedge_albedo.png")
	Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGB8, normal_map).save_png(DIR + "hedge_normal.png")
	var orm := Image.create(TILE, TILE, false, Image.FORMAT_RGB8)
	for y in TILE:
		for x in TILE:
			var g := albedo.get_pixel(x, y).g
			orm.set_pixel(x, y, Color(clampf(g * 2.6, 0.25, 1.0), 0.68, 0.0))
	orm.save_png(DIR + "hedge_orm.png")


## Two boughs of a fir side by side, the right one under snow.
func _fir() -> void:
	const TILE := 1024
	_blank(TILE)
	wrap = false
	for snowy in 2:
		rng.seed = 31
		origin = Vector2(snowy * 512, 0)
		limit = Rect2(origin + Vector2(3, 3), Vector2(506, 1018))
		var foot := Vector2(256, 1016)
		var twigs: Array[Array] = [[foot, 0.0, 980.0]]
		for i in 26:
			var u := i / 26.0
			var s := -1.0 if i % 2 else 1.0
			twigs.append([foot + Vector2(0, -60.0 - u * 860.0), s * rng.randf_range(0.7, 0.95), 285.0 * pow(1.0 - u, 0.6) + 40.0])
		for twig: Array in twigs:
			var way := Vector2(sin(twig[1]), -cos(twig[1]))
			_twig_line(twig[0], (twig[0] as Vector2) + way * (twig[2] as float), 5.0, Color(0.2, 0.14, 0.09))
		for twig: Array in twigs:
			var way := Vector2(sin(twig[1]), -cos(twig[1]))
			var long: float = twig[2]
			for i in int(long / 3.2):
				var at := (twig[0] as Vector2) + way * i * 3.2
				var s := -1.0 if i % 2 else 1.0
				var tone := Color(0.07, 0.15, 0.09).lerp(Color(0.16, 0.27, 0.13), rng.randf())
				_leaf(at, (twig[1] as float) + s * rng.randf_range(0.45, 0.95), rng.randf_range(30, 46), 3.4, Leaf.BLADE, tone, rng.randf_range(0.7, 1.2))
		if snowy:
			for twig: Array in twigs:
				var way := Vector2(sin(twig[1]), -cos(twig[1]))
				var long: float = twig[2]
				for i in int(long / 2.2):
					var u := i * 2.2 / long
					if sin(u * 21.0 + float(twig[1]) * 9.0) + rng.randf() * 0.9 < -0.25:  # Gaps where it has slid off.
						continue
					var reach := 15.0 * (1.0 - u * 0.6)
					var spot := (twig[0] as Vector2) + way * u * long + Vector2(-way.y, way.x) * (rng.randf() - rng.randf()) * reach
					_leaf(spot, (twig[1] as float) + rng.randf_range(-0.8, 0.8), rng.randf_range(9, 20), rng.randf_range(3.5, 7), Leaf.OVAL, Color(0.93, 0.94, 0.95), rng.randf_range(0.93, 1.0))
	Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, color_map).save_png(DIR + "fir_albedo.png")
	Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGB8, normal_map).save_png(DIR + "fir_normal.png")


## Gives transparent pixels the average colour of their picture, so distant leaves get no dark rims.
func _bleed() -> void:
	for cell in 16:
		var corner := Vector2i(cell % 4, cell / 4) * CELL
		var sum := Vector3.ZERO
		var count := 0
		for y in range(0, CELL, 4):
			for x in range(0, CELL, 4):
				var i := ((corner.y + y) * SIZE + corner.x + x) * 4
				if color_map[i + 3]:
					sum += Vector3(color_map[i], color_map[i + 1], color_map[i + 2])
					count += 1
		sum /= maxf(count, 1.0)
		for y in CELL:
			for x in CELL:
				var i := ((corner.y + y) * SIZE + corner.x + x) * 4
				if color_map[i + 3] == 0:
					color_map[i] = int(sum.x)
					color_map[i + 1] = int(sum.y)
					color_map[i + 2] = int(sum.z)


## Billowing noise that the sky marches through: round lumps upon lumps, tileable in every direction.
## Saved as 8 x 8 slices, imported as a 3D texture.
func _cloud_body() -> void:
	const N := 64
	const CELLS: Array[int] = [4, 8, 16]
	const SHARE: Array[float] = [0.6, 0.27, 0.13]
	rng.seed = 77
	var points: Array[PackedVector3Array] = []
	for count in CELLS:
		var list := PackedVector3Array()
		for i in count * count * count:
			list.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
		points.append(list)
	var bytes := PackedByteArray()
	bytes.resize(N * N * N)
	for z in N:
		for y in N:
			for x in N:
				var value := 0.0
				for k in 3:
					var count := CELLS[k]
					var p := Vector3(x, y, z) * count / N
					var base := Vector3i(p)
					var near := 1.0
					for i in 27:
						var cell := base + Vector3i(i % 3 - 1, i / 3 % 3 - 1, i / 9 - 1)
						var offset := points[k][posmod(cell.x, count) + posmod(cell.y, count) * count + posmod(cell.z, count) * count * count]
						near = minf(near, p.distance_squared_to(Vector3(cell) + offset))
					value += (1.0 - sqrt(near)) * SHARE[k]
				bytes[(z / 8 * N + y) * N * 8 + z % 8 * N + x] = int(clampf(value * 1.35, 0.0, 1.0) * 255.0)
	Image.create_from_data(N * 8, N * 8, false, Image.FORMAT_L8, bytes).save_png(DIR + "cloud_body.png")
