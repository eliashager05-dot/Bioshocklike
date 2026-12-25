extends Node
## Bakes the project's own tiling PBR textures (albedo, normal, ORM) into assets/textures.
## Everything here is original and can later be replaced file by file with scanned or painted maps.
## Run: godot --headless --path . res://tools/generate_textures.tscn [-- name name ...]

const SIZE := 1024
const DIR := "res://assets/textures/"

var _noises: Dictionary[String, PackedByteArray] = {}
var _albedo: PackedByteArray
var _height: PackedFloat32Array
var _orm: PackedByteArray


func _ready() -> void:
	_noise("large", 3, 0.004, 4)
	_noise("medium", 11, 0.013, 4)
	_noise("fine", 23, 0.05, 3)
	_noise("grain", 31, 0.22, 2)
	_noise("ridge", 47, 0.006, 5, FastNoiseLite.FRACTAL_RIDGED)
	_bake("stone", _stone, 7.0)
	_bake("plaster", _plaster, 3.5)
	_bake("wood", _wood, 5.0)
	_bake("floorboards", _floorboards, 5.0)
	_bake("tiles", _tiles, 4.0)
	_bake("iron", _iron, 3.0)
	_bake("brass", _brass, 1.6)
	_bake("snow", _snow, 9.0)
	_bake("rock", _rock, 12.0)
	_bake("concrete", _concrete, 4.0)
	_bake("wallpaper", _wallpaper, 2.0)
	_bake("wool", _wool, 3.0)
	_bake("leather", _leather, 2.5)
	_bake("ashlar", _ashlar, 2.0)
	_bake("stucco", _stucco, 1.2)
	_bake("mosaic", _mosaic, 2.0)
	_bake("patina", _patina, 1.4)
	_bake("grass", _grass, 6.0)
	_bake("gravel", _gravel, 5.0)
	_bake("brick", _brick, 5.0)
	_bake("flagstone", _flagstone, 6.0)
	_bake("damask", _damask, 1.5)
	_bake("parquet", _parquet, 2.5)
	_bake("carpet", _carpet, 2.0)
	_bake("slate", _slate, 5.0)
	_bake("rooftile", _rooftile, 6.0)
	get_tree().quit()


func _noise(key: String, noise_seed: int, frequency: float, octaves: int,
		fractal := FastNoiseLite.FRACTAL_FBM) -> void:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.frequency = frequency
	n.fractal_octaves = octaves
	n.fractal_type = fractal
	var image := n.get_seamless_image(SIZE, SIZE, false, false, 0.15)
	image.convert(Image.FORMAT_L8)
	_noises[key] = image.get_data()


func _n(key: String, x: int, y: int) -> float:
	return _noises[key][(y & (SIZE - 1)) * SIZE + (x & (SIZE - 1))] / 255.0


func _bake(texture_name: String, painter: Callable, bump: float) -> void:
	if not OS.get_cmdline_user_args().is_empty() and texture_name not in OS.get_cmdline_user_args():
		return
	var started := Time.get_ticks_msec()
	_albedo.resize(SIZE * SIZE * 3)
	_orm.resize(SIZE * SIZE * 3)
	_height.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			painter.call(x, y)
	Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, _albedo) \
			.save_png(DIR + texture_name + "_albedo.png")
	Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, _orm) \
			.save_png(DIR + texture_name + "_orm.png")
	var normal := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF, _height.to_byte_array())
	normal.bump_map_to_normal_map(bump)
	normal.convert(Image.FORMAT_RGB8)
	normal.save_png(DIR + texture_name + "_normal.png")
	print("%s: %d ms" % [texture_name, Time.get_ticks_msec() - started])


func _put(x: int, y: int, color: Color, height: float, ao: float, rough: float, metal := 0.0) -> void:
	var i := y * SIZE + x
	_albedo[i * 3] = int(clampf(color.r, 0.0, 1.0) * 255.0)
	_albedo[i * 3 + 1] = int(clampf(color.g, 0.0, 1.0) * 255.0)
	_albedo[i * 3 + 2] = int(clampf(color.b, 0.0, 1.0) * 255.0)
	_orm[i * 3] = int(clampf(ao, 0.0, 1.0) * 255.0)
	_orm[i * 3 + 1] = int(clampf(rough, 0.04, 1.0) * 255.0)
	_orm[i * 3 + 2] = int(clampf(metal, 0.0, 1.0) * 255.0)
	_height[i] = height


static func _rand(a: int, b: int) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


## Hewn granite blocks in offset courses of uneven width.
func _stone(x: int, y: int) -> void:
	var wx := x + int((_n("medium", x, y) - 0.5) * 14.0)
	var wy := y + int((_n("medium", x + 300, y) - 0.5) * 12.0)
	var row := (wy & 1023) >> 8
	var shifted := (wx + row * 171 + (row & 1) * 90) & 1023
	var split := 400 + int(_rand(row, 7) * 180.0)
	var column := 0 if shifted < split else 1
	var left := shifted if column == 0 else shifted - split
	var width := split if column == 0 else SIZE - split
	var edge := minf(minf(left, width - left), minf(wy & 255, 255 - (wy & 255)))
	var block := smoothstep(4.0, 17.0, edge)
	var tone := 0.8 + _rand(row, column) * 0.32
	var rough_noise := _n("fine", x, y)
	var color := Color(0.33, 0.335, 0.35) * tone * (0.72 + rough_noise * 0.55)
	color = color.lerp(Color(0.2, 0.19, 0.17), (1.0 - block) * 0.85)
	color = color.lerp(Color(0.21, 0.23, 0.17), smoothstep(0.58, 0.8, _n("large", x, y)) * 0.45)
	var h := block * (0.55 + _n("medium", x + 77, y) * 0.3) + rough_noise * 0.14
	_put(x, y, color, h, 0.45 + block * 0.55, 0.82 + rough_noise * 0.15)


## Old limewash: soft stains, hairline cracks, flaked patches.
func _plaster(x: int, y: int) -> void:
	var stain := _n("large", x, y)
	var fine := _n("fine", x, y)
	var crack := smoothstep(0.93, 0.985, _n("ridge", x, y))
	var flake := smoothstep(0.76, 0.785, _n("medium", x, y) * 0.65 + stain * 0.35)
	var color := Color(0.56, 0.54, 0.47) * (0.8 + stain * 0.35) * (0.94 + fine * 0.12)
	color = color.lerp(Color(0.33, 0.29, 0.23), smoothstep(0.55, 0.85, 1.0 - stain) * 0.5)
	color = color.lerp(Color(0.4, 0.37, 0.33) * (0.8 + fine * 0.4), flake)
	color = color.lerp(Color(0.14, 0.13, 0.11), crack * 0.7)
	_put(x, y, color, 0.6 - flake * 0.18 - crack * 0.25 + fine * 0.06, 1.0 - crack * 0.5,
			0.86 + fine * 0.1)


func _planks(x: int, y: int, count: int, dark: Color, light: Color, along_x: bool, wear: float) -> void:
	var u := y if along_x else x
	var v := x if along_x else y
	var width := SIZE / count
	var plank := u / width
	var local := u % width
	var offset := int(_rand(plank, 3) * 1024.0)
	var grain_a := _noises["medium"][((u * 6 + plank * 131) & 1023) * SIZE + (((v + offset) >> 1) & 1023)] / 255.0
	var grain_b := _noises["fine"][((u * 5 + plank * 67) & 1023) * SIZE + (((v + offset) >> 2) & 1023)] / 255.0
	var edge := minf(local, width - 1 - local)
	var gap := smoothstep(1.0, 5.0, edge)
	var seam := absf(((v + offset) & 1023) - 512.0)
	if along_x:
		gap = minf(gap, smoothstep(1.0, 4.0, seam))
	var tone := 0.78 + _rand(plank, 11) * 0.4
	var color := dark.lerp(light, clampf(grain_a * 0.7 + grain_b * 0.45 - 0.1, 0.0, 1.0)) * tone
	var scuff := smoothstep(0.5, 0.8, _n("large", x, y)) * wear
	color = color.lerp(Color(0.3, 0.25, 0.19), scuff * 0.5) * (0.25 + gap * 0.75)
	_put(x, y, color, gap * 0.6 + grain_b * 0.16, 0.35 + gap * 0.65,
			0.42 + grain_b * 0.2 + scuff * 0.3)


func _wood(x: int, y: int) -> void:
	_planks(x, y, 8, Color(0.09, 0.05, 0.028), Color(0.28, 0.16, 0.085), false, 0.25)


func _floorboards(x: int, y: int) -> void:
	_planks(x, y, 8, Color(0.12, 0.075, 0.042), Color(0.31, 0.2, 0.115), true, 1.0)


## Bone and ink checker with a small brass inlay at every fourth corner.
func _tiles(x: int, y: int) -> void:
	var cx := x >> 7
	var cy := y >> 7
	var lx := x & 127
	var ly := y & 127
	var edge := minf(minf(lx, 127 - lx), minf(ly, 127 - ly))
	var face := smoothstep(1.0, 4.0, edge)
	var corner := absf(((x + 128) & 255) - 128.0) + absf(((y + 128) & 255) - 128.0)
	var vein := smoothstep(0.86, 0.97, _n("ridge", x + cx * 211, y + cy * 97))
	var tone := 0.85 + _rand(cx, cy) * 0.22
	var light := (cx + cy) & 1 == 0
	var color := (Color(0.56, 0.52, 0.44) if light else Color(0.06, 0.068, 0.075)) * tone
	color = color.lerp(Color(0.32, 0.29, 0.25) if light else Color(0.26, 0.27, 0.27), vein * 0.6)
	var dirt := smoothstep(0.42, 0.75, _n("large", x, y))
	color = color.lerp(Color(0.17, 0.15, 0.12), dirt * 0.45)
	color = color.lerp(Color(0.12, 0.11, 0.1), 1.0 - face)
	var metal := 0.0
	if corner < 26.0:
		color = Color(0.62, 0.45, 0.2) * (0.7 + _n("fine", x, y) * 0.4)
		metal = 1.0
	_put(x, y, color, face * 0.5 + _rand(cx, cy + 9) * 0.06, 0.5 + face * 0.5,
			0.2 + dirt * 0.45 + _n("fine", x, y) * 0.12 + (1.0 - face) * 0.3, metal)


## Painted machine steel: chipped green-black enamel over rust and bare metal.
func _iron(x: int, y: int) -> void:
	var fine := _n("fine", x, y)
	var wear := _n("medium", x, y) * 0.6 + _n("large", x, y) * 0.3 + fine * 0.22
	var chip := smoothstep(0.73, 0.77, wear)
	var bare := smoothstep(0.78, 0.84, wear)
	var paint := Color(0.105, 0.14, 0.135) * (0.8 + _n("large", x, y + 200) * 0.4)
	var rust := Color(0.3, 0.14, 0.06) * (0.55 + fine * 0.9)
	var color := paint.lerp(rust, chip).lerp(Color(0.38, 0.37, 0.35), bare * 0.5)
	var streak := smoothstep(0.62, 0.9, _noises["fine"][((y >> 3) & 1023) * SIZE + x] / 255.0)
	color = color.lerp(rust * 0.8, streak * 0.35)
	_put(x, y, color, 0.6 - chip * 0.25 + fine * 0.08, 1.0,
			0.42 + chip * 0.35 + fine * 0.1, 0.55 + bare * 0.4 - chip * 0.35)


func _brass(x: int, y: int) -> void:
	var brush := _noises["grain"][((y * 3) & 1023) * SIZE + ((x >> 5) & 1023)] / 255.0
	var patina := smoothstep(0.5, 1.0, _n("large", x, y) * 0.6 + _n("medium", x, y) * 0.45)
	var color := Color(0.7, 0.57, 0.33) * (0.85 + brush * 0.25)
	color = color.lerp(Color(0.2, 0.17, 0.1), patina * 0.5)
	_put(x, y, color, 0.5 + brush * 0.08 - patina * 0.05, 1.0,
			0.24 + brush * 0.14 + patina * 0.32, 1.0 - patina * 0.35)


func _snow(x: int, y: int) -> void:
	var soft := _n("large", x, y) * 0.6 + _n("medium", x, y) * 0.3
	var grain := _n("grain", x, y)
	var color := Color(0.8, 0.85, 0.92) * (0.86 + soft * 0.14 + grain * 0.04)
	_put(x, y, color, soft + grain * 0.045, 0.85 + soft * 0.15, 0.62 + grain * 0.3)


func _rock(x: int, y: int) -> void:
	var ridge := _n("ridge", x, y)
	var strata := _noises["medium"][((y * 3) & 1023) * SIZE + ((x >> 1) & 1023)] / 255.0
	var fine := _n("fine", x, y)
	var h := (1.0 - ridge) * 0.45 + strata * 0.4 + fine * 0.15
	_put(x, y, Color(0.2, 0.205, 0.225) * (0.45 + h * 0.95), h, 0.5 + h * 0.5, 0.85 + fine * 0.1)


## Board-marked concrete with form ties and water runs.
func _concrete(x: int, y: int) -> void:
	var board := y >> 7
	var ly := y & 127
	var seam := smoothstep(0.0, 4.0, minf(ly, 127 - ly))
	var fine := _n("fine", x, y)
	var run := smoothstep(0.55, 0.9, _noises["medium"][((y >> 4) & 1023) * SIZE + ((x * 2) & 1023)] / 255.0)
	var color := Color(0.32, 0.315, 0.3) * (0.86 + _rand(board, 5) * 0.2) * (0.8 + fine * 0.35)
	color = color.lerp(Color(0.13, 0.12, 0.1), run * 0.5 + (1.0 - seam) * 0.45)
	var hx := (x & 511) - 256
	var hy := (y & 511) - 192
	var hole := 1.0 - smoothstep(9.0, 13.0, sqrt(hx * hx + hy * hy))
	color = color.lerp(Color(0.05, 0.05, 0.05), hole)
	var pit := smoothstep(0.74, 0.8, _n("grain", x, y)) * 0.12
	_put(x, y, color, 0.5 * seam + _rand(board, 9) * 0.12 + fine * 0.1 - hole * 0.6 - pit,
			(0.6 + seam * 0.4) * (1.0 - hole * 0.7), 0.8 + fine * 0.15 - run * 0.2)


## Fan pattern, gold on deep petrol: the first quiet trace of the city's ornament.
func _wallpaper(x: int, y: int) -> void:
	var row := y >> 7
	var best := 0.0
	for r in [row + 1, row]:
		var cx := fposmod(x + (128 if r & 1 else 0), 256.0) - 128.0
		var dy: float = r * 128.0 + 128.0 - y
		var radius := sqrt(cx * cx + dy * dy)
		if dy >= 0.0 and radius < 128.0:
			var ring := absf(fposmod(radius, 32.0) - 16.0)
			best = smoothstep(12.5, 14.5, ring)
			if radius > 64.0 and radius < 112.0:
				var ray := absf(fposmod(atan2(dy, cx) / PI * 9.0, 1.0) - 0.5)
				best = maxf(best, smoothstep(0.43, 0.47, ray))
			break
	var age := _n("large", x, y)
	var fine := _n("fine", x, y)
	var gold := best * (0.55 + smoothstep(0.7, 0.35, _n("medium", x, y)) * 0.45)
	var color := Color(0.045, 0.115, 0.125) * (0.75 + age * 0.5) * (0.9 + fine * 0.2)
	color = color.lerp(Color(0.5, 0.37, 0.17), gold * 0.85)
	color = color.lerp(Color(0.15, 0.12, 0.08), smoothstep(0.6, 0.85, age) * 0.5)
	_put(x, y, color, gold * 0.3 + fine * 0.1, 1.0, 0.82 - gold * 0.42, gold * 0.6)


## Heavy twill: diagonal ribs over fuzzy fibre noise. Neutral, tinted per material.
func _wool(x: int, y: int) -> void:
	var fuzz := _n("grain", x, y)
	var rib := 0.5 + 0.5 * sin((x + y) * TAU / 16.0 + (fuzz - 0.5) * 2.0)
	var weft := 0.5 + 0.5 * sin((x - y) * TAU / 32.0)
	var worn := _n("medium", x, y)
	var tone := (0.62 + rib * 0.2 + weft * 0.06 + (fuzz - 0.5) * 0.3) * (0.82 + worn * 0.36)
	_put(x, y, Color(tone, tone, tone), rib * 0.5 + fuzz * 0.4, 0.75 + rib * 0.25, 0.93)


## Creased leather: pebbled grain with long folds and lighter scuffs.
func _leather(x: int, y: int) -> void:
	var pebble := _n("grain", x, y)
	var crease := smoothstep(0.78, 0.95, _n("ridge", x, y))
	var scuff := smoothstep(0.6, 0.85, _n("fine", x, y) * 0.6 + _n("large", x, y) * 0.4)
	var tone := 0.62 + pebble * 0.18 - crease * 0.25 + scuff * 0.35
	_put(x, y, Color(tone, tone * 0.98, tone * 0.95), 0.5 + pebble * 0.35 - crease * 0.4, 1.0 - crease * 0.4, 0.64 + scuff * 0.2 + pebble * 0.1)


# --- Vesperine: everything up there is polished, pale and suspiciously clean -----------------------

## Cream limestone in thin regular courses.
func _ashlar(x: int, y: int) -> void:
	var row := y >> 7
	var shifted := (x + (row & 1) * 128) & 1023
	var column := shifted >> 8
	var lx := shifted & 255
	var ly := y & 127
	var joint := smoothstep(0.5, 3.0, minf(minf(lx, 255 - lx), minf(ly, 127 - ly)))
	var tone := 0.93 + _rand(row, column) * 0.12
	var vein := smoothstep(0.8, 0.98, _n("ridge", x + column * 173, y + row * 61)) * 0.12
	var fine := _n("fine", x, y)
	var color := Color(0.7, 0.655, 0.575) * tone * (0.96 + fine * 0.08) * (0.97 + _n("large", x, y) * 0.07)
	color = color.lerp(Color(0.62, 0.52, 0.42), vein)
	color = color.lerp(Color(0.4, 0.35, 0.29), (1.0 - joint) * 0.75)
	_put(x, y, color, joint * 0.5 + fine * 0.03, 0.7 + joint * 0.3, 0.5 + fine * 0.12 + (1.0 - joint) * 0.3)


func _stucco(x: int, y: int) -> void:
	var fine := _n("fine", x, y)
	var grain := _n("grain", x, y)
	var tone := 0.72 * (0.95 + _n("large", x, y) * 0.09) * (0.97 + grain * 0.06)
	_put(x, y, Color(tone, tone * 0.985, tone * 0.96), fine * 0.3 + grain * 0.2, 1.0, 0.72 + grain * 0.1)


## Pale paving with slim dark bands and gilded corners.
func _mosaic(x: int, y: int) -> void:
	var lx := x & 255
	var ly := y & 255
	var edge := minf(minf(lx, 255 - lx), minf(ly, 255 - ly))
	var cell := _rand(x >> 8, y >> 8)
	var fine := _n("fine", x, y)
	var vein := smoothstep(0.84, 0.98, _n("ridge", x + int(cell * 900.0), y))
	var color := Color(0.6, 0.555, 0.485) * (0.93 + cell * 0.12) * (0.95 + fine * 0.1)
	color = color.lerp(Color(0.46, 0.38, 0.32), vein * 0.4)
	var band := smoothstep(26.0, 24.0, edge) * smoothstep(9.0, 11.0, edge)
	color = color.lerp(Color(0.13, 0.17, 0.19) * (0.9 + fine * 0.3), band)
	var corner := minf(lx, 255 - lx) + minf(ly, 255 - ly)
	var metal := 0.0
	if corner < 30.0:
		color = Color(0.72, 0.53, 0.26) * (0.8 + fine * 0.3)
		metal = 1.0
	var joint := smoothstep(0.5, 2.5, edge) * smoothstep(0.5, 2.0, absf(edge - 25.5)) * smoothstep(0.5, 2.0, absf(edge - 9.5))
	color = color.lerp(Color(0.24, 0.21, 0.18), (1.0 - joint) * 0.7)
	_put(x, y, color, joint * 0.4, 0.7 + joint * 0.3, 0.27 + fine * 0.16 + (1.0 - joint) * 0.3, metal)


## Verdigris: blue-green copper skin with bare streaks at the seams.
func _patina(x: int, y: int) -> void:
	var fine := _n("fine", x, y)
	var run := _noises["medium"][((y >> 3) & 1023) * SIZE + x] / 255.0
	var seam := smoothstep(1.0, 5.0, minf(x & 255, 255 - (x & 255)))
	var color := Color(0.17, 0.38, 0.335).lerp(Color(0.32, 0.54, 0.46), run * 0.9 + (fine - 0.5) * 0.4)
	var bare := smoothstep(0.7, 0.86, run * 0.55 + _n("large", x, y) * 0.5) * 0.7 + (1.0 - seam) * 0.35
	color = color.lerp(Color(0.32, 0.17, 0.09), clampf(bare, 0.0, 1.0) * 0.7)
	_put(x, y, color, seam * 0.4 + fine * 0.06, 0.6 + seam * 0.4, 0.55 + fine * 0.15 - bare * 0.15, bare * 0.6)


## Short lawn: blades as stretched noise, with darker and yellower patches.
func _grass(x: int, y: int) -> void:
	var blade := _noises["grain"][((y >> 2) & 1023) * SIZE + ((x + (y >> 3)) & 1023)] / 255.0
	var fine := _n("fine", x, y)
	var patch := _n("medium", x, y)
	var h := blade * 0.6 + fine * 0.4
	var color := Color(0.11, 0.18, 0.05).lerp(Color(0.32, 0.45, 0.13), h).lerp(Color(0.3, 0.29, 0.11), smoothstep(0.55, 0.8, patch) * 0.45)
	_put(x, y, color, h, 0.45 + h * 0.55, 0.9)


## Raked garden gravel: rounded pebbles from a jittered grid.
func _gravel(x: int, y: int) -> void:
	const CELL := 16
	var cx := x / CELL
	var cy := y / CELL
	var best := 99.0
	var id := 0.0
	for j in range(-1, 2):
		for i in range(-1, 2):
			var a := (cx + i) & 63
			var b := (cy + j) & 63
			var p := Vector2((cx + i + 0.2 + 0.6 * _rand(a, b)) * CELL, (cy + j + 0.2 + 0.6 * _rand(b + 91, a)) * CELL)
			var d := p.distance_to(Vector2(x, y))
			if d < best:
				best = d
				id = _rand(a * 3 + 5, b * 7)
	var h := sqrt(maxf(1.0 - pow(best / 10.5, 2.0), 0.0))
	var color := Color(0.6, 0.5, 0.36).lerp(Color(0.78, 0.7, 0.56), id) * (0.45 + 0.55 * h)
	color = color.lerp(Color(0.42, 0.38, 0.36), smoothstep(0.8, 1.0, id) * 0.6)
	_put(x, y, color, h * 0.7, 0.4 + 0.6 * h, 0.85)


## Fired brick in running bond, some headers burnt dark, pale lime joints.
func _brick(x: int, y: int) -> void:
	var row := y >> 6
	var shifted := (x + (row & 1) * 64) & 1023
	var column := shifted >> 7
	var lx := shifted & 127
	var ly := y & 63
	var fine := _n("fine", x, y)
	var edge := minf(minf(lx, 127 - lx), minf(ly, 63 - ly)) + (_n("medium", x, y) - 0.5) * 3.0
	var body := smoothstep(2.5, 6.5, edge)
	var kind := _rand(row * 7 + 3, column)
	var color := Color(0.47, 0.185, 0.115).lerp(Color(0.6, 0.29, 0.17), kind) * (0.86 + _rand(row, column + 40) * 0.26)
	if kind > 0.9:
		color = Color(0.25, 0.12, 0.1)
	color *= 0.82 + fine * 0.36
	color = color.lerp(Color(0.62, 0.54, 0.43) * (0.85 + fine * 0.2), 1.0 - body)
	color = color.lerp(Color(0.7, 0.6, 0.5), smoothstep(0.62, 0.85, _n("large", x, y)) * 0.18)
	_put(x, y, color, body * (0.6 + kind * 0.12) + fine * 0.14, 0.55 + body * 0.45, 0.82 + fine * 0.12)


## Big sun-bleached street slabs in uneven courses, worn round at the edges.
func _flagstone(x: int, y: int) -> void:
	var wx := (x + int((_n("medium", x, y) - 0.5) * 10.0)) & 1023
	var wy := (y + int((_n("medium", x + 400, y) - 0.5) * 10.0)) & 1023
	var row := wy >> 8
	var shifted := (wx + int(_rand(row, 19) * 900.0)) & 1023
	var cuts: Array[int] = [0, 250 + int(_rand(row, 5) * 110.0), 610 + int(_rand(row, 6) * 130.0), 1024]
	var column := 0 if shifted < cuts[1] else (1 if shifted < cuts[2] else 2)
	var ly := wy & 255
	var edge := minf(minf(shifted - cuts[column], cuts[column + 1] - shifted), minf(ly, 255 - ly))
	var slab := smoothstep(2.0, 13.0, edge)
	var fine := _n("fine", x, y)
	var worn := _n("large", x + column * 211, y + row * 97)
	var tone := 0.84 + _rand(row, column + 60) * 0.3
	var color := Color(0.56, 0.44, 0.3).lerp(Color(0.68, 0.57, 0.43), worn) * tone * (0.85 + fine * 0.3)
	color = color.lerp(Color(0.36, 0.26, 0.18), smoothstep(0.62, 0.9, _n("ridge", x + row * 77, y)) * 0.35)
	color = color.lerp(Color(0.2, 0.165, 0.12), (1.0 - slab) * 0.85)
	color = color.lerp(Color(0.24, 0.26, 0.13), (1.0 - smoothstep(4.0, 26.0, edge)) * smoothstep(0.52, 0.72, _n("medium", x + 90, y + 40)) * 0.6)
	_put(x, y, color, slab * (0.6 + _rand(row, column) * 0.14) + fine * 0.12 + worn * 0.1, 0.4 + slab * 0.6, 0.62 + fine * 0.2 + (1.0 - slab) * 0.15 - worn * 0.14)


## Crimson damask with a gilded palmette, every second row shifted.
func _damask(x: int, y: int) -> void:
	var row := y >> 8
	var u := absf(fposmod(x + (128 if row & 1 else 0), 256.0) - 128.0) / 128.0
	var v := ((y & 255) - 128.0) / 128.0
	var leaf := func(cx: float, cy: float, angle: float, length: float, width: float) -> float:
		var dx := u - cx
		var dy := v - cy
		var a := (dx * cos(angle) + dy * sin(angle)) / length
		var b := (-dx * sin(angle) + dy * cos(angle)) / (width * (1.0 - 0.45 * clampf(a, -1.0, 1.0)))
		return 1.0 - sqrt(a * a + b * b)
	var shape: float = leaf.call(0.0, -0.36, -PI * 0.5, 0.4, 0.13)
	for petal: Array in [[0.17, -0.27, -1.05, 0.29, 0.085], [0.27, -0.08, -0.5, 0.27, 0.08], [0.24, 0.12, 0.15, 0.24, 0.07], [0.13, 0.42, 1.0, 0.24, 0.075], [0.3, 0.33, 0.35, 0.17, 0.06]]:
		shape = maxf(shape, leaf.call(petal[0], petal[1], petal[2], petal[3], petal[4]))
	shape = maxf(shape, leaf.call(0.0, 0.42, PI * 0.5, 0.36, 0.075))
	shape = maxf(shape, 1.0 - Vector2(u, v - 0.05).length() / 0.1)
	var gold := smoothstep(0.0, 0.09, shape) * (1.0 - 0.75 * smoothstep(0.42, 0.55, shape) * smoothstep(0.75, 0.62, shape))
	var stripe := 0.94 + 0.06 * signf(sin(x * TAU / 128.0))
	var age := _n("large", x, y)
	var fine := _n("fine", x, y)
	var thread := 0.94 + 0.06 * sin((x + y) * TAU / 8.0)
	var color := Color(0.36, 0.032, 0.028) * stripe * thread * (0.78 + age * 0.45) * (0.92 + fine * 0.16)
	color = color.lerp(Color(0.74, 0.5, 0.2) * (0.8 + fine * 0.35), gold * 0.9)
	_put(x, y, color, gold * 0.3 + fine * 0.05, 1.0, 0.72 - gold * 0.32, gold * 0.35)


## Panelled parquet: diagonal boards in framed squares, a dark inlay at the crossings.
func _parquet(x: int, y: int) -> void:
	var lx := x & 511
	var ly := y & 511
	var edge := minf(minf(lx, 511 - lx), minf(ly, 511 - ly))
	var flip := ((x >> 9) + (y >> 9)) & 1
	var u := 0
	var v := 0
	var plank := 0
	var gap := 1.0
	if edge < 46.0:  # Frame around each panel.
		var along := lx if minf(ly, 511 - ly) < minf(lx, 511 - lx) else ly
		u = int(edge)
		v = along
		plank = 90 + (1 if along == lx else 0) + flip * 2
		gap = smoothstep(0.5, 2.5, minf(edge, 46.0 - edge)) * smoothstep(0.5, 2.5, absf(lx - ly) if absf(lx - ly) < absf(511 - lx - ly) else absf(511.0 - lx - ly))
	else:
		var d := (lx + ly) if flip else (lx - ly + 1024)
		v = (lx - ly + 1024) if flip else (lx + ly)
		u = d % 64
		plank = d / 64 + flip * 30
		gap = smoothstep(0.5, 3.0, minf(u, 63 - u)) * smoothstep(0.5, 2.5, edge - 46.0)
	var grain := _noises["medium"][((u * 7 + plank * 131) & 1023) * SIZE + (((v + plank * 211) >> 1) & 1023)] / 255.0
	var fine := _noises["fine"][((u * 5 + plank * 67) & 1023) * SIZE + (((v + plank * 97) >> 2) & 1023)] / 255.0
	var color := Color(0.3, 0.155, 0.065).lerp(Color(0.58, 0.35, 0.16), clampf(grain * 0.7 + fine * 0.4 - 0.05, 0.0, 1.0)) * (0.8 + _rand(plank, 13) * 0.36)
	var cross := minf(lx, 511 - lx) + minf(ly, 511 - ly)
	if cross < 60.0:
		color = Color(0.09, 0.045, 0.025) * (0.8 + fine * 0.5)
		gap = smoothstep(1.0, 4.0, absf(cross - 60.0))
	var scuff := smoothstep(0.55, 0.85, _n("large", x, y))
	color = color * (0.35 + gap * 0.65)
	color = color.lerp(Color(0.34, 0.24, 0.15), scuff * 0.25)
	_put(x, y, color, gap * 0.5 + fine * 0.08, 0.5 + gap * 0.5, 0.26 + scuff * 0.26 + fine * 0.12 + (1.0 - gap) * 0.3)


## Runner with a ring border: wine, gold and night blue.
func _carpet(x: int, y: int) -> void:
	var lx := x & 255
	var ly := y & 255
	var p := Vector2(lx - 127.5, ly - 127.5)
	var r := p.length()
	var star := r * (1.0 + 0.16 * cos(atan2(p.y, p.x) * 8.0))
	var fuzz := _n("grain", x, y)
	var color := Color(0.27, 0.028, 0.03)
	if star < 26.0:
		color = Color(0.7, 0.49, 0.22)
	elif star < 58.0:
		color = Color(0.05, 0.07, 0.16)
	elif star < 66.0:
		color = Color(0.7, 0.49, 0.22)
	elif absf(p.x) + absf(p.y) > 190.0:
		color = Color(0.05, 0.07, 0.16) if absf(p.x) + absf(p.y) > 204.0 else Color(0.66, 0.46, 0.2)
	color *= (0.62 + fuzz * 0.62) * (0.8 + _n("medium", x, y) * 0.35)
	_put(x, y, color, fuzz * 0.6, 0.8 + fuzz * 0.2, 0.96)


## Roof slates with rounded ends in overlapping rows; `hue` decides between slate and fired clay.
func _scales(x: int, y: int, base: Color, other: Color, gloss: float) -> void:
	const HIGH := 64
	const WIDE := 64
	var best := -1.0
	var tone := 0.0
	var lift := 0.0
	for r: int in [1, 0]:
		var row: int = y / HIGH - r
		var cx := x + (WIDE / 2 if posmod(row, 2) else 0)
		var column := posmod(cx / WIDE, 16)
		var lx := (cx % WIDE) - WIDE * 0.5
		var ly := float(y - row * HIGH)
		var limit := HIGH * 1.32 - (WIDE * 0.5 - sqrt(maxf(WIDE * WIDE * 0.25 - lx * lx, 0.0))) * 0.75
		if ly < limit and absf(lx) < WIDE * 0.5 - 1.0:
			best = minf(limit - ly, WIDE * 0.5 - absf(lx))
			tone = _rand(posmod(row, 16), column)
			lift = ly / (HIGH * 1.32)
			break
	var fine := _n("fine", x, y)
	var streak := _noises["medium"][((y >> 2) & 1023) * SIZE + ((x * 2) & 1023)] / 255.0
	var body := smoothstep(0.0, 3.5, best)
	var color := base.lerp(other, tone) * (0.72 + fine * 0.3 + streak * 0.25)
	if tone > 0.93:
		color = color.lerp(Color(0.5, 0.42, 0.34), 0.35)
	color = color.lerp(Color(0.3, 0.33, 0.2), smoothstep(0.62, 0.85, _n("large", x, y)) * 0.35)
	color *= 0.25 + 0.75 * body
	_put(x, y, color, body * (0.25 + lift * 0.6) + tone * 0.06 + fine * 0.05, 0.4 + 0.6 * body, gloss + fine * 0.2)


func _slate(x: int, y: int) -> void:
	_scales(x, y, Color(0.2, 0.23, 0.29), Color(0.34, 0.35, 0.4), 0.46)


func _rooftile(x: int, y: int) -> void:
	_scales(x, y, Color(0.45, 0.17, 0.1), Color(0.62, 0.3, 0.18), 0.62)
