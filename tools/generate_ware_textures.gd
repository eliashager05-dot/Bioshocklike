extends Node
## Bakes the materials of the shop goods: eight tiling surfaces in one texture array each for albedo, normal and
## occlusion/roughness/metal, so a whole shelf is drawn with a single material. Also the ripples of open water.
## Everything is computed here, nothing comes from outside.
## Run: godot --headless --path . res://tools/generate_ware_textures.tscn

const SIZE := 512
const DIR := "res://assets/textures/"
## Order of the layers; build_wares.gd and ware.gdshader use the same numbers.
const LAYERS: PackedStringArray = ["wood", "paint", "brass", "porcelain", "tin", "paper", "cloth", "straw"]

var _noises: Dictionary[String, PackedByteArray] = {}
var _albedo := PackedByteArray()
var _orm := PackedByteArray()
var _height := PackedFloat32Array()


func _ready() -> void:
	_noise("large", 5, 0.008, 4)
	_noise("medium", 17, 0.03, 4)
	_noise("fine", 29, 0.12, 3)
	_noise("grain", 41, 0.4, 2)
	_noise("ridge", 53, 0.012, 4, FastNoiseLite.FRACTAL_RIDGED)
	_noise("cell", 61, 0.045, 1, FastNoiseLite.FRACTAL_NONE, FastNoiseLite.TYPE_CELLULAR)
	var sheets: Array[Image] = []
	for m in 3:
		sheets.append(Image.create_empty(SIZE, SIZE * LAYERS.size(), false, Image.FORMAT_RGB8))
	const BUMP: PackedFloat32Array = [2.2, 1.8, 1.2, 0.5, 1.4, 1.2, 3.2, 5.0]
	for i in LAYERS.size():
		_albedo.resize(SIZE * SIZE * 3)
		_orm.resize(SIZE * SIZE * 3)
		_height.resize(SIZE * SIZE)
		var painter := Callable(self, "_" + LAYERS[i])
		for y in SIZE:
			for x in SIZE:
				painter.call(x, y)
		var normal := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF, _height.to_byte_array())
		normal.bump_map_to_normal_map(BUMP[i])
		normal.convert(Image.FORMAT_RGB8)
		var pictures: Array[Image] = [Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, _albedo), normal, Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, _orm)]
		for m in 3:
			var picture := pictures[m]
			sheets[m].blit_rect(picture, Rect2i(0, 0, SIZE, SIZE), Vector2i(0, i * SIZE))
			if LAYERS[i] == "cloth":  # Also on its own, for sails and cushions.
				picture.save_png(DIR + "linen_%s.png" % ["albedo", "normal", "orm"][m])
		print(LAYERS[i])
	for m in 3:
		sheets[m].save_png(DIR + "wares_%s.png" % ["albedo", "normal", "orm"][m])  # Imported as an array, one layer below the other.
	_water()
	get_tree().quit()


func _noise(key: String, noise_seed: int, frequency: float, octaves: int, fractal := FastNoiseLite.FRACTAL_FBM, type := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> void:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.noise_type = type
	n.frequency = frequency
	n.fractal_octaves = octaves
	n.fractal_type = fractal
	if type == FastNoiseLite.TYPE_CELLULAR:
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var image := n.get_seamless_image(SIZE, SIZE, false, false, 0.18)
	image.convert(Image.FORMAT_L8)
	_noises[key] = image.get_data()


func _n(key: String, x: int, y: int) -> float:
	return _noises[key][(y & (SIZE - 1)) * SIZE + (x & (SIZE - 1))] / 255.0


func _put(x: int, y: int, color: Color, height: float, ao: float, rough: float, metal := 0.0) -> void:
	var i := (y * SIZE + x) * 3
	_albedo[i] = int(clampf(color.r, 0.0, 1.0) * 255.0)
	_albedo[i + 1] = int(clampf(color.g, 0.0, 1.0) * 255.0)
	_albedo[i + 2] = int(clampf(color.b, 0.0, 1.0) * 255.0)
	_orm[i] = int(clampf(ao, 0.0, 1.0) * 255.0)
	_orm[i + 1] = int(clampf(rough, 0.03, 1.0) * 255.0)
	_orm[i + 2] = int(clampf(metal, 0.0, 1.0) * 255.0)
	_height[y * SIZE + x] = height


# All colours are close to white: the goods bring their own tint.

## Straight grain along y with darker late wood and open pores.
func _wood(x: int, y: int) -> void:
	var bend := (_n("large", x, y >> 1) - 0.5) * 70.0
	var ring := 0.5 + 0.5 * sin((x + bend) * TAU / SIZE * 16.0)
	var fibre := _n("grain", x, y >> 4) * 0.6 + _n("fine", x, y >> 3) * 0.4
	var pore := smoothstep(0.66, 0.74, _n("fine", x * 2, y >> 3))
	var tone := 0.62 + ring * 0.2 + (fibre - 0.5) * 0.35 - pore * 0.22
	_put(x, y, Color(tone, tone * 0.93, tone * 0.84), ring * 0.12 + fibre * 0.25 - pore * 0.5, 1.0 - pore * 0.35, 0.42 + fibre * 0.16 + pore * 0.2)


## Oil paint: brush marks along x, small chips down to the wood.
func _paint(x: int, y: int) -> void:
	var brush := _n("fine", x >> 4, y) * 0.65 + _n("grain", x >> 5, y) * 0.35
	var chip := smoothstep(0.77, 0.8, _n("medium", x, y) * 0.75 + _n("fine", x, y) * 0.32)
	var tone := 0.86 + (brush - 0.5) * 0.16 + (_n("large", x, y) - 0.5) * 0.14
	_put(x, y, Color(tone, tone, tone).lerp(Color(0.5, 0.38, 0.26), chip), brush * 0.3 - chip * 0.7, 1.0 - chip * 0.3, 0.36 + brush * 0.14 + chip * 0.35)


## Polished brass with fine scratches and tarnish in the hollows.
func _brass(x: int, y: int) -> void:
	var scratch := _n("grain", x >> 4, y)
	var tarnish := smoothstep(0.48, 0.74, _n("medium", x, y) * 0.6 + _n("large", x + 90, y) * 0.45)
	var tone := 0.93 + (scratch - 0.5) * 0.08
	_put(x, y, Color(tone, tone, tone).lerp(Color(0.52, 0.42, 0.34), tarnish * 0.7), scratch * 0.25 - tarnish * 0.12, 1.0 - tarnish * 0.2, 0.2 + scratch * 0.1 + tarnish * 0.34, 1.0 - tarnish * 0.25)


## Glazed porcelain: almost even, the glaze pools a little, hairline crackle.
func _porcelain(x: int, y: int) -> void:
	var crack := 1.0 - smoothstep(0.02, 0.055, _n("cell", x, y))
	var cloud := _n("large", x, y)
	crack *= smoothstep(0.5, 0.75, cloud)
	var tone := 0.95 + (cloud - 0.5) * 0.08
	_put(x, y, Color(tone, tone * 0.99, tone * 0.965).lerp(Color(0.66, 0.58, 0.47), crack * 0.45), _n("medium", x, y) * 0.5, 1.0, 0.1 + _n("medium", x, y) * 0.07 + crack * 0.1)


## Printed sheet metal: smooth lacquer, rubbed through to the tin, a few dents.
func _tin(x: int, y: int) -> void:
	var dent := _n("large", x, y)
	var rub := smoothstep(0.62, 0.8, _n("medium", x, y) * 0.72 + _n("fine", x, y) * 0.24)
	var scratch := smoothstep(0.84, 0.9, _n("grain", x >> 6, y)) * 0.35
	var bare := maxf(rub, scratch)
	var tone := 0.88 + (dent - 0.5) * 0.16
	_put(x, y, Color(tone, tone, tone).lerp(Color(0.72, 0.7, 0.66), bare * 0.7), dent * 1.2 - bare * 0.08, 1.0, 0.27 + bare * 0.16 + _n("fine", x, y) * 0.08, bare * 0.85 + 0.12)


## Old paper: fibres, yellowed clouds, brown spots.
func _paper(x: int, y: int) -> void:
	var fibre := _n("grain", x, y) * 0.5 + _n("fine", x >> 1, y) * 0.5
	var spot := smoothstep(0.74, 0.82, _n("medium", x + 40, y))
	var cloud := _n("large", x, y)
	var color := Color(0.97, 0.94, 0.86) * (0.9 + fibre * 0.12)
	color = color.lerp(Color(0.8, 0.66, 0.44), smoothstep(0.45, 0.85, cloud) * 0.35 + spot * 0.4)
	_put(x, y, color, fibre * 0.6 + cloud * 0.8, 1.0, 0.84 + fibre * 0.1)


## Linen in plain weave: threads over and under each other.
func _cloth(x: int, y: int) -> void:
	const THREAD := 8  # Pixels.
	var warp := sin(PI * float(x % THREAD) / THREAD)
	var weft := sin(PI * float(y % THREAD) / THREAD)
	var over := ((x / THREAD) + (y / THREAD)) % 2 == 0
	var h := (warp if over else weft) * 0.75 + (weft if over else warp) * 0.25
	var slub := _n("grain", x >> 4, y) if not over else _n("grain", x, y >> 4)
	var tone := 0.66 + h * 0.24 + (slub - 0.5) * 0.22 + (_n("large", x, y) - 0.5) * 0.1
	_put(x, y, Color(tone, tone * 0.985, tone * 0.95), h + slub * 0.35, 0.62 + h * 0.38, 0.9)


## Plaited straw in herringbone bands.
func _straw(x: int, y: int) -> void:
	var band := x / 32
	var lean := y + (x if band % 2 == 0 else -x)
	var strand := (lean % 16 + 16) % 16
	var h := sin(PI * strand / 16.0) * (0.55 + 0.45 * sin(PI * float(x % 32) / 32.0))
	var id := posmod(floori(lean / 16.0), 32) + band * 37
	var tone := 0.62 + h * 0.3 + (fposmod(sin(id * 127.1) * 43758.5, 1.0) - 0.5) * 0.24
	_put(x, y, Color(tone, tone * 0.94, tone * 0.82), h, 0.45 + h * 0.55, 0.72)


## Small wind ripples for water.gdshader.
func _water() -> void:
	_height.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			_height[y * SIZE + x] = _n("large", x, y) * 2.4 + _n("medium", x, y) * 0.55 + (1.0 - _n("ridge", x, y)) * 0.5
	var normal := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF, _height.to_byte_array())
	normal.bump_map_to_normal_map(9.0)
	normal.convert(Image.FORMAT_RGB8)
	normal.save_png(DIR + "water_normal.png")
