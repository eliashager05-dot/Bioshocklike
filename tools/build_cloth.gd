extends SceneTree
## Weaves the pattern textures residents wear (grey, multiplied with the colour of the garment).
## Run: godot --headless --path . -s tools/build_cloth.gd

const SIZE := 256


func _init() -> void:
	_weave("herringbone", _herringbone)
	_weave("pinstripe", _pinstripe)
	_weave("check", _check)
	_weave("brocade", _brocade)
	quit()


func _weave(title: String, pattern: Callable) -> void:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(title)
	for y in SIZE:
		for x in SIZE:
			var thread := 0.03 * (1.0 if (x + y) % 2 else -1.0) + rng.randf_range(-0.035, 0.035)
			var v: float = clampf(pattern.call(x, y) + thread, 0.0, 1.0)
			image.set_pixel(x, y, Color(v, v, v))
	image.save_png("res://assets/textures/cloth_%s.png" % title)


func _herringbone(x: int, y: int) -> float:
	var column := x / 16
	var slope := x % 16 if column % 2 else 15 - x % 16
	return 0.92 if posmod(y + slope, 8) < 4 else 0.70


func _pinstripe(x: int, _y: int) -> float:
	return 1.0 if x % 32 < 3 else 0.76


func _check(x: int, y: int) -> float:
	var v := 0.86
	if x % 64 < 20:
		v -= 0.13
	if y % 64 < 20:
		v -= 0.13
	if x % 64 in [42, 43] or y % 64 in [42, 43]:
		v = 1.0
	return v


## Offset rows of small stylised blossoms.
func _brocade(x: int, y: int) -> float:
	var row := y / 64
	var p := Vector2(posmod(x + (32 if row % 2 else 0), 64) - 32, y % 64 - 32)
	var petal := 17.0 + 7.0 * cos(p.angle() * 6.0)
	var d := p.length()
	if d < 5.0:
		return 0.7
	return 1.0 if d < petal else 0.76
