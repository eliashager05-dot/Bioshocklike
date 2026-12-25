extends CityParlours
## Renders the study behind the menus of Aurelia and the framed board that carries their text.
## Room, frame and enamel plate are modelled with the same kit and materials as the levels; the game only shows the finished pictures.
## Out: assets/textures/ui/{room,board,sheet}.webp. One metre at the paper is 400 pixels, the middle of the pictures is the middle of the screen.
## Run: godot --path . res://tools/build_menu_room.tscn   (needs a window), then --import.

const OUT := "res://assets/textures/ui/"
const SIZE := Vector2i(2560, 1200)
const FINER := 2  ## Rendered larger, then shrunk.
const SCALE := 400.0
const EYE := Vector3(0, 1.5, 5.0)
const DEPTH := 0.12  ## Of the paper in front of the wall.

var stage: SubViewport
var room: Node3D
var board: Node3D


func _ready() -> void:
	for file in ResourceLoader.list_directory("res://assets/materials"):
		if file.ends_with(".tres") and file != "cloud_noise.tres":
			mats[file.get_basename()] = load("res://assets/materials/" + file)
	_own_materials()
	stage = SubViewport.new()
	stage.size = SIZE * FINER
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.mesh_lod_threshold = 0.0
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.positional_shadow_atlas_size = 8192
	add_child(stage)
	level = Node3D.new()
	stage.add_child(level)
	room = _add(Node3D.new(), "Room")
	board = _add(Node3D.new(), "Board")
	kit = MeshKit.new(room, mats)
	_walls()
	_left_side()
	_right_side()
	kit.flush()
	kit = MeshKit.new(board, mats)
	_board()
	kit.flush()
	_light()
	await _seconds(2.0)
	DirAccess.make_dir_recursive_absolute(OUT)
	await _save("room", Rect2i(Vector2i.ZERO, SIZE))
	room.visible = false
	stage.transparent_bg = true
	await _seconds(0.5)
	await _save("board", Rect2i(860, 60, 1300, 1080))
	PaintPaper.sheet(512, 512, 5).save_webp(OUT + "sheet.webp", true, 0.9)
	get_tree().quit()


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(title: String, part: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	image = image.get_region(part)
	if title == "room":
		image.convert(Image.FORMAT_RGB8)
	image.save_webp(OUT + title + ".webp", true, 0.93)
	image.save_png("user://capture/menu_%s.png" % title)


## Where a point of the 1920 x 1080 screen lies in the room, `z` metres in front of the wall.
func _on_screen(pixel: Vector2, z := DEPTH) -> Vector3:
	var flat := (pixel - Vector2(960, 540)) / SCALE * (EYE.z - z) / EYE.z
	return Vector3(flat.x, EYE.y - flat.y, z)


func _own_materials() -> void:
	mats["paperhanging"] = _mapped(_wallpaper(), 0.62, 0.8)
	mats["burl"] = _mapped(_burl(), 0.9, 0.3)
	(mats["burl"] as StandardMaterial3D).clearcoat_enabled = true
	(mats["burl"] as StandardMaterial3D).clearcoat = 0.5
	var plush := StandardMaterial3D.new()
	plush.albedo_color = Color(0.15, 0.007, 0.014)
	plush.roughness = 0.85
	plush.rim_enabled = true
	plush.rim = 0.35
	plush.rim_tint = 0.6
	plush.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["plush"] = plush
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(0.2, 0.012, 0.02)
	enamel.roughness = 0.22
	enamel.clearcoat_enabled = true
	mats["enamel"] = enamel
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = ImageTexture.create_from_image(PaintPaper.sheet(1560, 1335, 11))
	paper.albedo_color = Color(0.74, 0.76, 0.8)
	paper.roughness = 0.95
	paper.metallic_specular = 0.2
	mats["sheet"] = paper


func _walls() -> void:
	kit.box("paperhanging", MeshKit.at(Vector3(0, 1.8, -0.05)), Vector3(9.0, 3.8, 0.1))
	kit.panelling(X, 0.0, 1.0, -4.0, 4.0, [], 0.92, "burl")
	kit.box("gold", MeshKit.at(Vector3(0, 0.975, 0.035)), Vector3(8.0, 0.014, 0.05), 0.004)
	kit.box("parquet", MeshKit.at(Vector3(0, -0.02, 2.0)), Vector3(9.0, 0.04, 5.0))
	kit.box("burl", MeshKit.at(Vector3(0, 3.15, 0.08)), Vector3(9.0, 0.16, 0.16), 0.05)
	kit.box("gold", MeshKit.at(Vector3(0, 3.045, 0.05)), Vector3(9.0, 0.03, 0.1), 0.01)


## The reading corner: armchair, small table with a balance, a portrait and a lamp.
func _left_side() -> void:
	_picture(MeshKit.at(Vector3(-2.02, 2.05, 0.0)), 0.52, 0.68, "family_0")
	_picture(MeshKit.at(Vector3(-2.72, 2.2, 0.0)), 0.36, 0.46, "clouds")
	_sconce(MeshKit.at(Vector3(-1.32, 2.2, 0.0)))
	kit.sphere("vessel", Vector3(-1.32, 2.34, 0.24), 0.108, 40)
	_chair_of_velvet(MeshKit.at(Vector3(-1.72, 0.0, 1.05), Vector3(0, 32, 0)))
	var table := Vector3(-1.02, 0.0, 0.62)
	kit.lathe("burl", MeshKit.at(table), [Vector2(0.2, 0), Vector2(0.17, 0.03), Vector2(0.05, 0.07), Vector2(0.035, 0.2), Vector2(0.06, 0.3), Vector2(0.03, 0.42), Vector2(0.035, 0.62), Vector2(0.09, 0.68), Vector2(0.27, 0.7), Vector2(0.285, 0.715), Vector2(0.27, 0.73), Vector2(0, 0.73)], 36)
	_balance(MeshKit.at(table + Vector3(0.0, 0.73, 0.0), Vector3(0, -14, 0)), 0.62)


## Brass beam scale. On the left a weight, on the right a feather; the feather is heavier.
func _balance(xf: Transform3D, size: float) -> void:
	kit.lathe("gold", xf, [Vector2(0.17 * size, 0), Vector2(0.16 * size, 0.03 * size), Vector2(0.05 * size, 0.06 * size), Vector2(0.022 * size, 0.12 * size), Vector2(0.02 * size, 0.5 * size), Vector2(0.032 * size, 0.53 * size), Vector2(0.018 * size, 0.56 * size), Vector2(0.018 * size, 0.92 * size), Vector2(0.04 * size, 0.95 * size), Vector2(0.0, 1.02 * size)], 24)
	var beam := xf * MeshKit.at(Vector3(0, 0.9 * size, 0), Vector3(0, 0, -7))
	kit.tube("gold", [beam * Vector3(-0.36 * size, 0, 0), beam * Vector3(-0.18 * size, 0.035 * size, 0), beam * Vector3(0, 0.02 * size, 0), beam * Vector3(0.18 * size, 0.035 * size, 0), beam * Vector3(0.36 * size, 0, 0)], 0.012 * size, 10)
	for s: float in [-1.0, 1.0]:
		var hook := beam * Vector3(s * 0.36 * size, 0, 0)
		var pan := hook + Vector3.DOWN * 0.42 * size
		for i in 3:
			kit.tube("gold", [hook, pan + _polar(i * 120.0 + 30.0, 0.13 * size, 0.0)], 0.0025, 5)
		kit.lathe("gold", MeshKit.at(pan), [Vector2(0, -0.035 * size), Vector2(0.08 * size, -0.025 * size), Vector2(0.135 * size, 0.0), Vector2(0.128 * size, 0.002), Vector2(0.075 * size, -0.018 * size), Vector2(0, -0.027 * size)], 28)
		if s < 0.0:
			kit.lathe("iron", MeshKit.at(pan + Vector3.DOWN * 0.02 * size), [Vector2(0.055 * size, 0), Vector2(0.058 * size, 0.09 * size), Vector2(0.03 * size, 0.11 * size), Vector2(0.016 * size, 0.125 * size), Vector2(0.028 * size, 0.15 * size), Vector2(0, 0.165 * size)], 20)
		else:
			_feather(MeshKit.at(pan + Vector3(-0.05 * size, 0.0, 0.0), Vector3(0, 0, -62)), 0.34 * size)


## A white quill standing on its tip.
func _feather(xf: Transform3D, long: float) -> void:
	const PARTS := 16
	var spine := func(t: float) -> Vector3: return Vector3(0.12 * long * t * t, long * t, 0)
	var wide := func(t: float) -> float: return long * 0.13 * sqrt(clampf((t - 0.16) * 4.0, 0.0, 1.0)) * sqrt(maxf(1.0 - pow(t, 5.0), 0.0))
	for i in PARTS:
		var a := float(i) / PARTS
		var b := float(i + 1) / PARTS
		for s: float in [-1.0, 1.0]:
			var lift := Vector3(s * 0.9, -0.35, 0.25)
			var p: Vector3 = spine.call(a)
			var q: Vector3 = spine.call(b)
			for t: float in [-1.0, 1.0]:
				kit.quad("linen_flat", xf * p, xf * q, xf * (q + lift * float(wide.call(b))), xf * (p + lift * float(wide.call(a))), xf.basis * Vector3(-s * 0.25, 0, 1).normalized() * t)
	kit.tube("cream_flat", [xf * Vector3.ZERO, xf * (spine.call(0.4) as Vector3), xf * (spine.call(0.8) as Vector3)], long * 0.008, 5)


## Button-backed armchair, facing +Z.
func _chair_of_velvet(xf: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.32]:
			kit.lathe("burl", xf * MeshKit.at(Vector3(s * 0.36, 0, z)), [Vector2(0.018, 0), Vector2(0.03, 0.03), Vector2(0.022, 0.06), Vector2(0.045, 0.14), Vector2(0.045, 0.2)], 14)
		_pillow("plush", xf * MeshKit.at(Vector3(s * 0.39, 0.42, 0.02)), Vector3(0.19, 0.5, 0.8), 0.3)
		kit.lathe("plush", xf * MeshKit.at(Vector3(s * 0.4, 0.63, -0.36), Vector3(90, 0, 0)), [Vector2(0.07, 0), Vector2(0.09, 0.012), Vector2(0.1, 0.05), Vector2(0.1, 0.4), Vector2(0.102, 0.72), Vector2(0.095, 0.765), Vector2(0.075, 0.785)], 48)
		kit.cylinder("burl", xf * MeshKit.at(Vector3(s * 0.4, 0.63, 0.425), Vector3(90, 0, 0)), 0.07, 0.03, 20)
		kit.cylinder("gold", xf * MeshKit.at(Vector3(s * 0.4, 0.63, 0.445), Vector3(90, 0, 0)), 0.025, 0.02, 14)
	kit.box("burl", xf * MeshKit.at(Vector3(0, 0.22, 0.02)), Vector3(0.84, 0.06, 0.78), 0.02)
	_pillow("plush", xf * MeshKit.at(Vector3(0, 0.37, 0.06)), Vector3(0.64, 0.27, 0.78), 0.32)
	var back := xf * MeshKit.at(Vector3(0, 0.86, -0.34), Vector3(-9, 0, 0))
	var crest := func(x: float) -> float: return 0.47 + 0.09 * cos(clampf(x / 0.43, -1.0, 1.0) * PI * 0.5) + 0.025 * cos(x * 26.0) * (1.0 - absf(x) / 0.43)
	var buttons := PackedVector2Array()
	for j in 5:
		for i in 4 - j % 2:
			buttons.append(Vector2((i - (3 - j % 2) * 0.5) * 0.2, -0.3 + j * 0.165))
	_patch("plush", back, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.84
		var y := lerpf(-0.45, crest.call(x), v)
		var pillow := 1.0
		var near := 9.0
		var next := 9.0
		for b in buttons:
			var d := Vector2(x, y).distance_to(b)
			next = minf(next, maxf(d, near))
			near = minf(near, d)
			pillow -= 0.75 * exp(-d * d / 0.0011)
		pillow -= 0.28 * exp(-pow((absf(fposmod((x + y * 1.212) / 0.2 - 0.136, 1.0) - 0.5) - 0.5) * 9.0, 2.0)) + 0.28 * exp(-pow((absf(fposmod((x - y * 1.212) / 0.2 + 0.136, 1.0) - 0.5) - 0.5) * 9.0, 2.0))
		var rim := smoothstep(0.0, 0.09, minf(0.43 - absf(x), float(crest.call(x)) - y))
		return Vector3(x, y, 0.03 + 0.1 * sqrt(rim) * (0.62 + 0.38 * pillow)), 72, 84)
	kit.box("plush", back * MeshKit.at(Vector3(0, -0.03, -0.03)), Vector3(0.8, 0.94, 0.1), 0.04)
	var path := PackedVector2Array([Vector2(-0.43, -0.45)])
	for i in 41:
		var x := lerpf(-0.43, 0.43, i / 40.0)
		path.append(Vector2(x, crest.call(x)))
	path.append(Vector2(0.43, -0.45))
	kit.surround("burl", back, path, [Vector2(-0.018, 0.05), Vector2(-0.012, 0.085), Vector2(0.006, 0.1), Vector2(0.026, 0.092), Vector2(0.036, 0.07), Vector2(0.036, -0.06)])
	kit.lathe("gold", back * MeshKit.at(Vector3(0, float(crest.call(0.0)) + 0.012, 0.1), Vector3(90, 0, 0)), [Vector2(0.035, 0), Vector2(0.033, 0.008), Vector2(0.02, 0.01), Vector2(0.0, 0.022)], 24)
	for b in buttons:
		if b.y < 0.42:
			kit.sphere("gold", back * Vector3(b.x, b.y, 0.095), 0.012, 12)


## A window niche with its curtain, and a vessel that still holds somebody's evening.
func _right_side() -> void:
	_patch("plush", MeshKit.at(Vector3(2.75, 3.1, 0.16)), func(u: float, v: float) -> Vector3:
		var waist := 1.0 - 0.62 * exp(-pow((v - 0.62) * 4.2, 2.0)) - 0.12 * v
		var fold := sin(u * 38.0 + sin(v * 3.0) * 0.8) * (0.6 + 0.4 * sin(u * 11.0))
		return Vector3(0.575 - 1.15 * u * waist, -v * 3.1, 0.08 + 0.055 * fold * (0.45 + 0.55 * waist)), 180, 60)
	kit.torus("gold", MeshKit.at(Vector3(3.1, 1.2, 0.24)), 0.2, 0.022, 32, 8)
	var foot := Vector3(2.02, 0.0, 0.5)
	kit.lathe("burl", MeshKit.at(foot), [Vector2(0.21, 0), Vector2(0.21, 0.06), Vector2(0.15, 0.1), Vector2(0.09, 0.16), Vector2(0.075, 0.5), Vector2(0.09, 0.9), Vector2(0.13, 0.98), Vector2(0.2, 1.02), Vector2(0.21, 1.06), Vector2(0, 1.06)], 32)
	for i in 12:
		var way := _polar(i * 30.0, 1.0, 0.0)
		kit.tube("burl", [foot + way * 0.078 + Vector3.UP * 0.2, foot + way * 0.08 + Vector3.UP * 0.86], 0.011, 6)
	kit.torus("gold", MeshKit.at(foot + Vector3.UP * 0.94), 0.115, 0.012, 32, 8)
	_vessel_lamp(kit, foot + Vector3.UP * 1.06, 0.19, false)


## A material that lays its picture over everything in world space, one repeat every `metres`.
func _mapped(image: Image, metres: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	image.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metres
	m.roughness = roughness
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Petrol wallpaper: pointed ovals of twin feathers, a small pair of scales in each.
func _wallpaper() -> Image:
	const N := 768
	var grain := FastNoiseLite.new()
	grain.frequency = 0.2
	var image := Image.create_empty(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var ink := 0.0
			for shift: Vector2 in [Vector2.ZERO, Vector2(0.5, 0.5)]:  # Every second column half a step lower.
				var p := Vector2(fposmod(float(x) / N + shift.x, 1.0) - 0.5, 0.5 - fposmod(float(y) / N + shift.y, 1.0))
				var side := absf(p.x)
				# Outline: two curves that meet above and below.
				var belly := 0.25 * (0.5 + 0.5 * cos(TAU * p.y))
				ink = maxf(ink, smoothstep(0.012, 0.006, absf(side - belly) * (0.45 + absf(p.y))))
				# Two feathers bending outwards.
				var t := (p.y + 0.24) / 0.46
				if t > 0.0 and t < 1.0:
					var spine := 0.02 + 0.11 * sin(t * 2.4) * t
					var off := side - spine
					var wide := 0.052 * sqrt(sin(PI * pow(t, 0.75)))
					if absf(off) < wide and absf(off) > 0.004:
						ink = maxf(ink, 0.45 + 0.55 * smoothstep(0.25, 0.6, absf(fposmod(t * 15.0 + absf(off) * 26.0, 1.0) - 0.5) * 2.0))
				# Beam, column and pans.
				var q := Vector2(side, p.y - 0.29)
				if q.x < 0.075 and absf(q.y - 0.02 + q.x * 0.15) < 0.005 or q.x < 0.005 and q.y > -0.08 and q.y < 0.045:
					ink = 1.0
				if Vector2(q.x - 0.07, q.y + 0.03).length() < 0.026 and q.y < -0.03:
					ink = 1.0
				if Vector2(q.x, q.y - 0.055).length() < 0.012 or Vector2(p.x, p.y + 0.3).length() < 0.018:
					ink = 1.0
			var ground := Color(0.016, 0.105, 0.135) * (1.0 + grain.get_noise_2d(x, y * 3) * 0.16)
			image.set_pixel(x, y, ground.lerp(Color(0.2, 0.235, 0.15), ink * 0.8))
	return image


## Polished root wood: grain that runs around knots.
func _burl() -> Image:
	var flow := FastNoiseLite.new()
	flow.frequency = 0.005
	flow.fractal_octaves = 4
	var pores := FastNoiseLite.new()
	pores.frequency = 0.16
	var tile := flow.get_seamless_image(512, 512)
	var fine := pores.get_seamless_image(512, 512)
	var image := Image.create_empty(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var rings := 0.5 + 0.5 * sin(tile.get_pixel(x, y).r * 46.0)
			var tone := Color(0.115, 0.03, 0.016).lerp(Color(0.27, 0.085, 0.035), rings * 0.42 + fine.get_pixel(x, y).r * 0.25)
			image.set_pixel(x, y, tone)
	return image


## Smooth surface from a function of (u, v) in 0..1. `f` returns points in the space of `xf`, whose +Z is the front.
func _patch(mat: String, xf: Transform3D, f: Callable, cols: int, rows: int) -> void:
	var normal := func(u: float, v: float) -> Vector3:
		const E := 0.004
		var n := ((f.call(u + E, v) as Vector3) - (f.call(u - E, v) as Vector3)).cross((f.call(u, v + E) as Vector3) - (f.call(u, v - E) as Vector3)).normalized()
		return xf.basis * (n if n.z >= 0.0 else -n)
	for i in cols:
		for j in rows:
			var corners: Array[Vector2] = [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for c: Vector2 in corners:
				p.append(xf * (f.call(c.x / cols, c.y / rows) as Vector3))
				n.append(normal.call(c.x / cols, c.y / rows))
			kit.triangle(mat, p[0], p[1], p[2], n[0], n[1], n[2])
			kit.triangle(mat, p[0], p[2], p[3], n[0], n[2], n[3])


## Stuffed block with round edges; the smaller `soft`, the squarer.
func _pillow(mat: String, xf: Transform3D, size: Vector3, soft: float) -> void:
	var bend := func(v: float) -> float: return signf(v) * pow(absf(v), soft)
	var at_angle := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := (v - 0.5) * PI
		return Vector3(float(bend.call(cos(a))) * float(bend.call(cos(b))), bend.call(sin(b)), float(bend.call(sin(a))) * float(bend.call(cos(b)))) * size * 0.5
	var normal := func(p: Vector3) -> Vector3:
		var q := p / (size * 0.5)
		var power := 2.0 / soft - 1.0
		return xf.basis * (Vector3(signf(q.x) * pow(absf(q.x), power), signf(q.y) * pow(absf(q.y), power), signf(q.z) * pow(absf(q.z), power)) / size).normalized()
	for i in 64:
		for j in 32:
			var p: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(at_angle.call(c.x / 64.0, clampf(c.y / 32.0, 1e-7, 1.0 - 1e-7)))
			kit.triangle(mat, xf * p[0], xf * p[1], xf * p[2], normal.call(p[0]), normal.call(p[1]), normal.call(p[2]))
			kit.triangle(mat, xf * p[0], xf * p[2], xf * p[3], normal.call(p[0]), normal.call(p[2]), normal.call(p[3]))


# --- the board -
# --- the board -
# --- the board ----------------------------------------------------------------------------------

func _board() -> void:
	var middle := _on_screen(Vector2(1130, 555))
	var per_pixel := (EYE.z - DEPTH) / EYE.z / SCALE
	var size := Vector2(1040, 890) * per_pixel
	var xf := MeshKit.at(Vector3(middle.x, middle.y, 0.05))
	kit.box("burl", xf * MeshKit.at(Vector3(0, 0, 0.0)), Vector3(size.x + 0.14, size.y + 0.14, 0.12), 0.01)
	var h := size * 0.5
	kit.quad("sheet", xf * Vector3(-h.x, -h.y, 0.07), xf * Vector3(h.x, -h.y, 0.07), xf * Vector3(h.x, h.y, 0.07), xf * Vector3(-h.x, h.y, 0.07), Vector3.BACK, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	_picture_frame(xf, size.x, size.y, "burl", 0.15, 0.15)
	_picture_frame(xf * MeshKit.at(Vector3(0, 0, 0.055)), size.x, size.y, "gold", 0.022, 0.03)
	# Beads in the hollow and a carved leaf at every corner.
	for s: float in [-1.0, 1.0]:
		for i in 46:
			kit.sphere("gold", xf * Vector3(lerpf(-h.x, h.x, (i + 0.5) / 46.0), s * (h.y + 0.044), 0.082), 0.0105, 10)
		for i in 39:
			kit.sphere("gold", xf * Vector3(s * (h.x + 0.044), lerpf(-h.y, h.y, (i + 0.5) / 39.0), 0.082), 0.0105, 10)
		for t: float in [-1.0, 1.0]:
			var corner := xf * MeshKit.at(Vector3(s * (h.x + 0.07), t * (h.y + 0.07), 0.13))
			kit.box("burl", corner * MeshKit.at(Vector3(0, 0, -0.02)), Vector3(0.17, 0.17, 0.08), 0.02)
			kit.lathe("gold", corner * MeshKit.at(Vector3(0, 0, 0.02), Vector3(90, 0, 0)), [Vector2(0.068, 0), Vector2(0.066, 0.012), Vector2(0.05, 0.016), Vector2(0.046, 0.006), Vector2(0.026, 0.008), Vector2(0.022, 0.024), Vector2(0, 0.032)], 32)
			for i in 8:
				var a := i * TAU / 8.0
				kit.sphere("gold", corner * Vector3(cos(a) * 0.036, sin(a) * 0.036, 0.028), 0.009, 10)
	_plate(_on_screen(Vector2(1130, 92), 0.2), per_pixel)


## Enamel plate for the title: it hangs in the middle of a balance beam whose pans rest on the frame.
func _plate(at: Vector3, px: float) -> void:
	var xf := MeshKit.at(at)
	var outline := func(w: float, h: float, notch: float) -> PackedVector2Array:  # Hollowed corners, as (-x, y) for extrude.
		var points := PackedVector2Array()
		for corner: Array in [[Vector2(1, 1), 180.0], [Vector2(-1, 1), 270.0], [Vector2(-1, -1), 0.0], [Vector2(1, -1), 90.0]]:
			for i in 9:
				var a := deg_to_rad(float(corner[1]) + 90.0 - i * 11.25)
				points.append((corner[0] as Vector2) * Vector2(w, h) * 0.5 + Vector2.from_angle(a) * notch)
		return points
	var turn := xf * MeshKit.at(Vector3.ZERO, Vector3(0, -90, 0))
	kit.extrude("burl", turn * MeshKit.at(Vector3(-0.03, 0, 0)), outline.call(620 * px, 116 * px, 22 * px), 0.05)
	kit.extrude("gold", turn, outline.call(596 * px, 96 * px, 19 * px), 0.03)
	kit.extrude("enamel", turn * MeshKit.at(Vector3(0.006, 0, 0)), outline.call(578 * px, 80 * px, 17 * px), 0.03)
	for s: float in [-1.0, 1.0]:
		kit.lathe("gold", xf * MeshKit.at(Vector3(s * 262 * px, 0, 0.02), Vector3(90, 0, 0)), [Vector2(0.018, 0), Vector2(0.016, 0.006), Vector2(0, 0.01)], 18)
		# The beam comes out from behind the plate and carries a pan at each end.
		var tip := xf * Vector3(s * 452 * px, -8 * px, 0.0)
		kit.tube("gold", [xf * Vector3(s * 300 * px, 0, 0), xf * Vector3(s * 350 * px, 16 * px, 0), xf * Vector3(s * 410 * px, 12 * px, 0), tip], 0.013, 12)
		kit.sphere("gold", tip, 0.02, 14)
		kit.torus("gold", MeshKit.at(xf * Vector3(s * 330 * px, 0, 0), Vector3(90, 0, 0)), 0.03, 0.007, 28, 8)
		var pan := tip + Vector3.DOWN * 62 * px
		for i in 3:
			kit.tube("gold", [tip, pan + _polar(i * 120.0 + 60.0, 0.062, 0.0)], 0.003, 6)
		kit.lathe("gold", MeshKit.at(pan), [Vector2(0, -0.026), Vector2(0.04, -0.018), Vector2(0.066, 0.0), Vector2(0.062, 0.002), Vector2(0.0, -0.015)], 28)
	kit.lathe("gold", xf * MeshKit.at(Vector3(0, 40 * px, 0.0)), [Vector2(0.07, 0), Vector2(0.06, 0.02), Vector2(0.02, 0.032), Vector2(0.014, 0.05), Vector2(0.026, 0.064), Vector2(0, 0.085)], 24)


# --- light --------------------------------------------------------------------------------------

func _light() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.01, 0.012)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.8)
	e.ambient_light_energy = 0.5
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color(0.5, 0.34, 0.2)
	gradient.sky_horizon_color = Color(0.22, 0.14, 0.09)
	gradient.ground_bottom_color = Color(0.02, 0.015, 0.015)
	gradient.ground_horizon_color = Color(0.14, 0.08, 0.05)
	gradient.sun_angle_max = 0.0
	e.sky = Sky.new()
	e.sky.sky_material = gradient
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.ssao_radius = 0.35
	e.ssao_intensity = 2.2
	var world := WorldEnvironment.new()
	world.environment = e
	level.add_child(world)
	var camera := Camera3D.new()
	camera.position = EYE
	camera.fov = rad_to_deg(2.0 * atan(SIZE.y * 0.5 / SCALE / EYE.z))
	level.add_child(camera)
	camera.make_current()
	# Evening sun through a high window on the left; its glazing bars fall across the paper.
	var sun := SpotLight3D.new()
	sun.light_color = Color(1.0, 0.76, 0.46)
	sun.light_energy = 7.0
	sun.spot_range = 14.0
	sun.spot_angle = 30.0
	sun.spot_attenuation = 0.4
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.light_size = 0.03
	sun.shadow_bias = 0.01
	sun.shadow_normal_bias = 0.4
	level.add_child(sun)
	sun.look_at_from_position(Vector3(-3.6, 5.2, 5.4), Vector3(0.4, 1.45, 0))
	var bars := _add(Node3D.new(), "Window", Transform3D(sun.basis, sun.position + (Vector3(0.4, 1.45, 0) - sun.position) * 0.34)) as Node3D
	for bar: Array in [[Vector3(-0.42, 0, 0), Vector3(0.07, 4, 0.02)], [Vector3(0.42, 0, 0), Vector3(0.07, 4, 0.02)], [Vector3(0, 0.45, 0), Vector3(4, 0.06, 0.02)], [Vector3(0, -0.45, 0), Vector3(4, 0.06, 0.02)],
			[Vector3(-1.9, 0, 0), Vector3(1.5, 5, 0.02)], [Vector3(1.9, 0, 0), Vector3(1.5, 5, 0.02)]]:
		var shade := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = bar[1]
		shade.mesh = box
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_add(shade, "Bar", MeshKit.at(bar[0]), bars)
	for lamp: Array in [[Vector3(-1.32, 2.36, 0.42), Color(1.0, 0.62, 0.3), 1.0, 3.4], [Vector3(2.02, 1.4, 0.95), Color(1.0, 0.55, 0.24), 0.9, 2.6], [Vector3(0.3, 1.7, 4.4), Color(1.0, 0.8, 0.6), 1.5, 9.0]]:
		var light := OmniLight3D.new()
		light.position = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		light.omni_range = lamp[3]
		light.shadow_enabled = true
		light.shadow_bias = 0.02
		level.add_child(light)
