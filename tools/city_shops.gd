class_name CityShops
extends SkylineBuilder
## The shops of Vesperine: fronts, awnings, shelves and what stands on them.
## The goods are meshes from tools/build_wares.gd, placed by the hundred through MultiMeshes (Scatter) with one material.

const SEEN := 42.0  ## Up to this distance the shelves are really full; further away the back wall is painted with goods.
const ROWS: PackedFloat32Array = [1.13, 1.54, 1.94, 2.33]  ## Heights of the shelf boards.
const CANVAS := {"cloth_wine": Color(0.46, 0.07, 0.08), "sail_red": Color(0.66, 0.13, 0.1), "copper": Color(0.17, 0.43, 0.36), "velvet": Color(0.19, 0.15, 0.42), "ochre": Color(0.76, 0.47, 0.18),
		"board_blue": Color(0.14, 0.25, 0.43), "violet": Color(0.38, 0.25, 0.58), "bluegrey": Color(0.4, 0.49, 0.6), "cream": Color(0.9, 0.82, 0.66), "red": Color(0.66, 0.13, 0.1)}

const RED := Color(0.5, 0.08, 0.07)
const GREEN := Color(0.1, 0.29, 0.22)
const BLUE := Color(0.12, 0.19, 0.38)
const OCHRE := Color(0.8, 0.52, 0.19)
const CREAM := Color(0.9, 0.82, 0.65)
const TEAL := Color(0.18, 0.42, 0.4)
const PLUM := Color(0.3, 0.13, 0.24)
const WHITE := Color(1, 1, 1)

## What a trade sells: mesh, space it takes on the shelf, colours to choose from, labels to choose from.
const STOCK := {
	"tea": [["tin_square", 0.145, [RED, GREEN, BLUE, OCHRE], [0, 1, 2]], ["tin_round", 0.135, [GREEN, CREAM, RED, TEAL], [0, 2, 3]], ["packet", 0.115, [CREAM, OCHRE, WHITE], [1, 2, 3]], ["caddy", 0.19, [WHITE], [0]], ["teapot", 0.29, [BLUE, RED, GREEN], [0]], ["cup", 0.175, [BLUE, RED, GREEN], [0]]],
	"bank": [["ledger", 0.21, [WHITE], [12]], ["cashbox", 0.25, [GREEN, BLUE, RED], [12]], ["money_bag", 0.21, [WHITE], [12]], ["coins", 0.15, [WHITE], [12]], ["tin_round", 0.135, [GREEN, OCHRE], [12]]],
	"hats": [["hatbox", 0.28, [CREAM, TEAL, RED, BLUE], [13]], ["bowler", 0.3, [Color(0.1, 0.09, 0.09), Color(0.32, 0.18, 0.1), Color(0.2, 0.22, 0.26)], [13]], ["boater", 0.32, [RED, BLUE, GREEN], [13]], ["bonnet", 0.35, [PLUM, TEAL, OCHRE, CREAM], [13]]],
	"parcels": [["parcel", 0.23, [WHITE, OCHRE, CREAM], [14]], ["suitcase", 0.31, [Color(0.5, 0.26, 0.12), GREEN, BLUE, RED], [14]], ["letters", 0.19, [WHITE], [14]], ["parcel", 0.23, [CREAM, WHITE], [14]], ["cashbox", 0.25, [RED, OCHRE], [14]]],
	"clocks": [["mantel_clock", 0.255, [WHITE], [8, 9]], ["carriage_clock", 0.14, [RED, GREEN, BLUE], [8, 9]], ["wall_clock", 0.28, [WHITE], [8, 9]]],
	"flowers": [["flowerpot", 0.2, [WHITE, OCHRE], [0]], ["vase", 0.16, [CREAM, BLUE, TEAL, RED], [0]], ["watering_can", 0.3, [GREEN, RED, TEAL], [0]]],
	"vessels": [["vessel_round", 0.185, [WHITE, Color(1.0, 0.85, 0.7)], [0]], ["vessel_tall", 0.14, [WHITE, Color(0.85, 0.75, 1.0)], [0]], ["vessel_drop", 0.16, [WHITE, Color(1.0, 0.7, 0.55)], [0]], ["vase", 0.16, [BLUE, TEAL, CREAM], [0]]],
	"sleep": [["blankets", 0.29, [BLUE, RED, TEAL, OCHRE], [5]], ["bottle", 0.095, [BLUE, GREEN, TEAL], [5, 15]], ["pillow", 0.37, [WHITE, CREAM], [5]], ["tin_round", 0.135, [BLUE, CREAM], [15, 5]]],
	"laundry": [["linen", 0.25, [WHITE], [4]], ["packet", 0.115, [CREAM, WHITE, BLUE], [4]], ["flatiron", 0.2, [WHITE], [4]], ["bottle", 0.095, [BLUE, GREEN], [4]], ["blankets", 0.29, [CREAM, BLUE], [4]]],
	"teeth": [["tin_round", 0.135, [RED, CREAM, TEAL], [6]], ["bottle", 0.095, [CREAM, GREEN, BLUE], [6, 5]], ["tooth", 0.16, [WHITE], [6]], ["packet", 0.115, [CREAM, WHITE], [6]], ["vase", 0.16, [CREAM, TEAL], [6]]],
	"photos": [["frame", 0.21, [WHITE, OCHRE, RED], [10, 11]], ["cashbox", 0.25, [GREEN, RED], [10]], ["ledger", 0.21, [WHITE], [10]], ["frame", 0.21, [WHITE, OCHRE], [10, 11]]],
}
## The best pieces, close behind the glass.
const DISPLAY := {"tea": ["teapot", "tin_square", "cup", "tin_round"], "bank": ["money_bag", "coins", "cashbox"], "hats": ["bowler", "bonnet", "boater"], "parcels": ["parcel", "suitcase", "letters"], "clocks": ["mantel_clock", "carriage_clock"],
		"flowers": ["flowerpot", "vase"], "vessels": ["vessel_round", "vessel_drop", "vessel_tall"], "sleep": ["pillow", "bottle", "blankets"], "laundry": ["linen", "flatiron", "packet"], "teeth": ["tooth", "tin_round", "bottle"], "photos": ["frame"]}

var c: CityFacades


func _small_sign(text: String, xf: Transform3D, height: float, color: Color, width := 0.0, reach := 45.0) -> Label3D:
	var label := _sign(text, xf, height, color, null, width)
	label.visibility_range_end = reach
	return label


func _shop_materials() -> void:
	for key: String in CANVAS:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/canvas.gdshader")
		_ware_maps(m)
		m.set_shader_parameter("tint", CANVAS[key])
		_store("canvas_" + key, m)
	var ware := ShaderMaterial.new()
	ware.shader = load("res://assets/shaders/ware.gdshader")
	_ware_maps(ware)
	ware.set_shader_parameter("labels", load("res://assets/textures/ware_labels.png"))
	_store("ware", ware)
	var glass := ShaderMaterial.new()
	glass.shader = load("res://assets/shaders/shop_glass.gdshader")
	glass.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))
	_store("shop_glass", glass)
	var contact := ShaderMaterial.new()
	contact.shader = load("res://assets/shaders/contact.gdshader")
	_store("contact", contact)


func _ware_maps(m: ShaderMaterial) -> void:
	for map: String in ["albedo", "normal", "orm"]:
		m.set_shader_parameter(map + "_maps", load("res://assets/textures/wares_%s.png" % map))
	m.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))


## Shop front with two projecting windows full of goods. `xf`: middle of the wall at street level, facing +Z.
func _shop(xf: Transform3D, w: float, title: String, kind: String, board: String, cloth: String, bulbs := false) -> void:
	const OUT := 0.75
	var bay := w * 0.5 - 1.0
	var shelves := Shelves.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(title)
	kit.box(board, xf * MeshKit.at(Vector3(0, 2.0, 0.04)), Vector3(w, 4.0, 0.1))
	for s: float in [-1.0, 1.0]:
		var mid := s * (w * 0.5 - 0.22 - bay * 0.5)
		var b := xf * MeshKit.at(Vector3(mid, 0, 0))
		kit.box(board, b * MeshKit.at(Vector3(0, 0.33, OUT * 0.5)), Vector3(bay, 0.66, OUT))
		for i in 3:
			var panel := b * MeshKit.at(Vector3((i - 1) * bay * 0.31, 0.34, OUT))
			var half := Vector2(bay * 0.125, 0.155)
			kit.surround("gold", panel, [Vector2(-half.x, -half.y), Vector2(-half.x, half.y), Vector2(half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y)],
					[Vector2(-0.012, 0.0), Vector2(-0.007, 0.011), Vector2(0.004, 0.012), Vector2(0.011, 0.0)])
			kit.box(board, panel, Vector3(half.x * 2.0 - 0.07, half.y * 2.0 - 0.07, 0.022), 0.009)
		kit.box("walnut", b * MeshKit.at(Vector3(0, 0.675, OUT * 0.5)), Vector3(bay - 0.06, 0.03, OUT - 0.04))
		kit.box("walnut", b * MeshKit.at(Vector3(0, 1.75, 0.1)), Vector3(bay - 0.06, 2.1, 0.02))
		_painted_goods(b * MeshKit.at(Vector3(0, 1.75, 0.13)), Vector2(bay - 0.06, 2.1))
		for x: float in [-1.0, 1.0]:  # Cheeks of the shelves.
			kit.box("walnut", b * MeshKit.at(Vector3(x * (bay * 0.5 - 0.05), 1.72, 0.23)), Vector3(0.03, 2.06, 0.25), 0.006)
		kit.box("bulbs", b * MeshKit.at(Vector3(0, 2.74, 0.5)), Vector3(bay * 0.6, 0.025, 0.04), 0.01)
		kit.box("gold", b * MeshKit.at(Vector3(0, 2.755, 0.545)), Vector3(bay * 0.64, 0.05, 0.02), 0.008)
		kit.box(board, b * MeshKit.at(Vector3(0, 2.86, OUT * 0.5)), Vector3(bay, 0.2, OUT))
		kit.quad("shop_glass", b * Vector3(-bay * 0.5 + 0.04, 0.75, OUT - 0.025), b * Vector3(bay * 0.5 - 0.04, 0.75, OUT - 0.025), b * Vector3(bay * 0.5 - 0.04, 2.75, OUT - 0.025), b * Vector3(-bay * 0.5 + 0.04, 2.75, OUT - 0.025), b.basis.z)
		for x: float in [-0.5, 0.5]:
			kit.box(board, b * MeshKit.at(Vector3(x * (bay - 0.07), 1.75, OUT - 0.04)), Vector3(0.08, 2.1, 0.08), 0.012)
			var end := b * Vector3(x * (bay - 0.02), 0, 0)  # Panes at the narrow sides.
			kit.quad("shop_glass", end + b.basis * Vector3(0, 0.75, 0.36), end + b.basis * Vector3(0, 0.75, OUT - 0.08), end + b.basis * Vector3(0, 2.75, OUT - 0.08), end + b.basis * Vector3(0, 2.75, 0.36), b.basis.x * signf(x))
		kit.box("gold", b * MeshKit.at(Vector3(0, 2.38, OUT - 0.02)), Vector3(bay - 0.1, 0.035, 0.035), 0.01)
		kit.box("gold", b * MeshKit.at(Vector3(0, 0.73, OUT - 0.02)), Vector3(bay - 0.1, 0.03, 0.04), 0.01)
		for i in 4:
			kit.box("green_glass", b * MeshKit.at(Vector3((i - 1.5) * bay * 0.24, 2.57, OUT - 0.02)), Vector3(bay * 0.21, 0.3, 0.012))
		kit.solid("wood", b * MeshKit.at(Vector3(0, 1.5, OUT * 0.5)), Vector3(bay, 3.0, OUT))
		_fill_window(b, kind, bay - 0.16, shelves, rng, "canvas_cloth_wine" if s > 0.0 else "canvas_copper")
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.7, 0.42)
		lamp.light_energy = 1.5
		lamp.light_specular = 0.7
		lamp.light_size = 0.1
		lamp.omni_range = 2.5
		lamp.omni_attenuation = 0.75
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 30.0
		lamp.distance_fade_length = 10.0
		_add(lamp, "ShopLight", b * MeshKit.at(Vector3(0, 2.62, 0.52)), kit.root)
		for x: float in [-0.5, 0.5]:  # Slim columns framing the bay.
			kit.box("gold", xf * MeshKit.at(Vector3(mid + x * (bay + 0.1), 1.5, OUT * 0.55)), Vector3(0.09, 3.0, 0.12), 0.012)
	_place_goods(shelves)
	# Door between the windows, set back, with a worn step.
	kit.box("trim", xf * MeshKit.at(Vector3(0, 0.05, 0.5)), Vector3(1.5, 0.1, 0.8), 0.02)
	kit.box(board, xf * MeshKit.at(Vector3(0, 1.3, 0.12)), Vector3(1.1, 2.5, 0.09))
	kit.box(board, xf * MeshKit.at(Vector3(0, 0.46, 0.168)), Vector3(0.7, 0.5, 0.02), 0.009)
	kit.glazing("glazing_lit", xf * MeshKit.at(Vector3(0, 0.9, 0.18)), 0.76, 1.4, 3 + rng.randi() % 40)
	kit.quad("shop_glass", xf * Vector3(-0.38, 0.9, 0.187), xf * Vector3(0.38, 0.9, 0.187), xf * Vector3(0.38, 2.3, 0.187), xf * Vector3(-0.38, 2.3, 0.187), xf.basis.z)
	for y: float in [0.89, 1.6, 2.31]:
		kit.box("gold", xf * MeshKit.at(Vector3(0, y, 0.19)), Vector3(0.8, 0.04, 0.03), 0.008)
	for x: float in [-0.39, 0.0, 0.39]:
		kit.box("gold", xf * MeshKit.at(Vector3(x, 1.6, 0.19)), Vector3(0.03, 1.44, 0.03), 0.008)
	kit.box(board, xf * MeshKit.at(Vector3(0.0, 1.78, 0.215), Vector3(0, 0, 3.0)), Vector3(0.34, 0.15, 0.012), 0.004)
	_small_sign("OFFEN", xf * MeshKit.at(Vector3(0.0, 1.78, 0.224), Vector3(0, 0, 3.0)), 0.085, Color(1.0, 0.86, 0.55))
	kit.lathe("gold", xf * MeshKit.at(Vector3(0.45, 1.12, 0.165), Vector3(90, 0, 0)), [Vector2(0.05, 0), Vector2(0.045, 0.012), Vector2(0.016, 0.018), Vector2(0.016, 0.045), Vector2(0.036, 0.058), Vector2(0.038, 0.075), Vector2(0.024, 0.09), Vector2(0, 0.094)], 16)
	# Fascia with the name, lamps above it.
	kit.box(board, xf * MeshKit.at(Vector3(0, 3.42, 0.5)), Vector3(w, 0.94, 0.86))
	kit.box("gold", xf * MeshKit.at(Vector3(0, 3.0, 0.94)), Vector3(w, 0.05, 0.04), 0.012)
	kit.box("trim", xf * MeshKit.at(Vector3(0, 3.95, 0.52)), Vector3(w + 0.2, 0.15, 1.1), 0.02)
	_sign(title, xf * MeshKit.at(Vector3(0, 3.44, 0.95)), 0.46 if title.length() < 16 else 0.36, Color(1.0, 0.84, 0.52))
	if bulbs:
		for i in 18:
			for y: float in [3.09, 3.79]:
				kit.sphere("bulbs", xf * Vector3((i - 8.5) * w * 0.055, y, 0.96), 0.035, 6)
	else:
		for x: float in [-0.32, 0.0, 0.32]:
			kit.tube("gold", [xf * Vector3(x * w, 4.05, 0.6), xf * Vector3(x * w, 4.3, 0.95), xf * Vector3(x * w, 4.1, 1.3)], 0.018, 5)
			kit.lathe("board_green", xf * MeshKit.at(Vector3(x * w, 3.98, 1.3)), [Vector2(0.17, 0), Vector2(0.05, 0.13)], 10)
			kit.sphere("bulbs", xf * Vector3(x * w, 3.98, 1.3), 0.06, 8)
	_awning(xf * MeshKit.at(Vector3(0, -0.5, 0.5)), w * 0.94, cloth, 1.15)
	for x: float in [-0.5, 0.5]:
		kit.box("trim", xf * MeshKit.at(Vector3(x * w, 1.95, 0.45)), Vector3(0.34, 3.9, 0.8), 0.03)
		kit.box("trim", xf * MeshKit.at(Vector3(x * w, 0.3, 0.48)), Vector3(0.44, 0.6, 0.9), 0.03)
		kit.torus("gold", xf * MeshKit.at(Vector3(x * w, 2.75, 0.87), Vector3(90, 0, 0)), 0.1, 0.02, 16, 5)


## Striped cloth on a folding frame: it sags a little between wall and bar, the hem hangs in scallops with a braid.
func _awning(xf: Transform3D, w: float, cloth: String, reach := 1.5) -> void:
	const DOWN := 5
	const ACROSS := 3
	const HEM := 6
	const FALL := 0.75
	var stripes := int(w / 0.42) | 1
	var wide := w / stripes
	var slope := sqrt(reach * reach + FALL * FALL)
	var normal := (xf.basis * Vector3(0, reach, FALL)).normalized()
	var at := func(x: float, v: float) -> Vector3:
		var sag := sin(PI * v) * (0.045 + 0.02 * cos(x * 4.1)) + 0.012 * sin(x * TAU / wide * 0.5 + v * 3.0) * v
		return Vector3(x, 3.45 - FALL * v - sag, 0.3 + reach * v)
	var hem := func(x: float) -> Vector3:  # How far the edge hangs at x, and how it blows.
		var u := fposmod((x + w * 0.5) / (wide * 0.5), 1.0)
		return Vector3(0, -0.13 - 0.1 * sqrt(maxf(1.0 - pow(u * 2.0 - 1.0, 2.0), 0.0)), 0.022 * sin(x * 5.3) + 0.012 * sin(x * 17.0))
	for i in stripes:
		var mat: String = "canvas_" + cloth if i % 2 == 0 else "canvas_cream"
		var from := i * wide - w * 0.5
		for a in ACROSS:
			var x0 := from + wide * a / ACROSS
			var x1 := from + wide * (a + 1) / ACROSS
			for d in DOWN:
				var v0 := float(d) / DOWN
				var v1 := float(d + 1) / DOWN
				kit.quad(mat, xf * at.call(x0, v0), xf * at.call(x1, v0), xf * at.call(x1, v1), xf * at.call(x0, v1), normal + xf.basis.z * cos(PI * (v0 + v1) * 0.5) * -0.12,
						[Vector2(x0, v0 * slope), Vector2(x1, v0 * slope), Vector2(x1, v1 * slope), Vector2(x0, v1 * slope)], Vector2.ZERO)
		for a in HEM * 2:
			var x0 := from + wide * a / (HEM * 2.0)
			var x1 := from + wide * (a + 1) / (HEM * 2.0)
			var p: Vector3 = at.call(x0, 1.0)
			var q: Vector3 = at.call(x1, 1.0)
			var low0: Vector3 = p + hem.call(x0 + 0.0001)
			var low1: Vector3 = q + hem.call(x1 - 0.0001)
			kit.quad(mat, xf * p, xf * q, xf * low1, xf * low0, xf.basis * Vector3(cos(x0 * 5.3) * -0.12, 0.05, 1.0), [Vector2(x0, slope), Vector2(x1, slope), Vector2(x1, slope - low1.y + q.y), Vector2(x0, slope - low0.y + p.y)], Vector2.ZERO)
			kit.tube("canvas_cream" if i % 2 == 0 else "canvas_" + cloth, [xf * low0, xf * low1], 0.0075, 5)
	kit.tube("gold", [xf * (at.call(-w * 0.5, 1.0) + Vector3(-0.03, -0.012, -0.015)), xf * (at.call(w * 0.5, 1.0) + Vector3(0.03, -0.012, -0.015))], 0.018, 8)
	for s: float in [-0.5, 0.5]:
		kit.tube("gold", [xf * Vector3(s * w, 2.7, 0.25), xf * Vector3(s * w, 2.7, 0.3 + reach)], 0.02, 6)
		kit.sphere("gold", xf * Vector3(s * w * 1.0 + signf(s) * 0.04, 2.685, 0.285 + reach), 0.035, 10)
		var n := xf.basis.x * signf(s)
		for d in DOWN:
			var a: Vector3 = at.call(s * w, float(d) / DOWN)
			var b: Vector3 = at.call(s * w, float(d + 1) / DOWN)
			kit.quad("canvas_" + cloth, xf * a, xf * b, xf * Vector3(b.x, 2.7, b.z), xf * Vector3(a.x, 2.7, a.z), n, [Vector2(a.z, 3.45 - a.y), Vector2(b.z, 3.45 - b.y), Vector2(b.z, 0.75), Vector2(a.z, 0.75)], Vector2.ZERO)


## What stands in the windows of one shop, sorted by mesh.
class Shelves:
	var spots: Dictionary[String, Array] = {}
	var tones: Dictionary[String, PackedColorArray] = {}
	var shadows: Array[Transform3D] = []

	func put(ware: String, at: Transform3D, tone: Color, label: int, foot: Vector2) -> void:
		if not spots.has(ware):
			spots[ware] = []
			tones[ware] = PackedColorArray()
		spots[ware].append(at)
		tones[ware].append(Color(tone.r, tone.g, tone.b, (label + 0.5) / 16.0))
		shadows.append(at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(foot.x, foot.y, 1)), Vector3(0, 0.0025, 0)))


## Boards and goods of one window. `b`: middle of the window at street level.
func _fill_window(b: Transform3D, kind: String, w: float, shelves: Shelves, rng: RandomNumberGenerator, cloth: String) -> void:
	var stock: Array = STOCK[kind]
	for row in ROWS.size():
		var y := ROWS[row]
		kit.box("walnut", b * MeshKit.at(Vector3(0, y - 0.014, 0.235)), Vector3(w, 0.028, 0.25), 0.006)
		kit.box("gold", b * MeshKit.at(Vector3(0, y - 0.013, 0.363)), Vector3(w, 0.02, 0.006), 0.002)
		for x: float in [-0.3, 0.3]:  # Brackets.
			kit.tube("gold", [b * Vector3(x * w, y - 0.03, 0.34), b * Vector3(x * w, y - 0.07, 0.2), b * Vector3(x * w, y - 0.16, 0.12)], 0.006, 5)
		var x := -w * 0.5 + 0.035
		while x < w * 0.5 - 0.1:
			var ware: Array = stock[(rng.randi() + row) % stock.size()]
			var tone: Color = ware[2][rng.randi() % (ware[2] as Array).size()]
			for i in rng.randi_range(1, 2 if float(ware[1]) > 0.24 else 5):  # The same thing several times, as in any shop.
				var space: float = float(ware[1]) * rng.randf_range(0.97, 1.08)
				if x + space > w * 0.5 - 0.02:
					break
				_stand_ware(shelves, b * MeshKit.at(Vector3(x + space * 0.5, y, 0.232 + rng.randf_range(-0.018, 0.022)), Vector3(0, _turn_of(ware[0], rng), 0)), ware, tone, rng)
				x += space
			x += rng.randf_range(0.0, 0.09) if rng.randf() < 0.75 else rng.randf_range(0.12, 0.22)  # Something has been sold.
	# Window floor: a step under cloth with folds at the front, the best pieces on it and before it.
	kit.box(cloth, b * MeshKit.at(Vector3(0, 0.755, 0.42)), Vector3(w * 0.96, 0.13, 0.2), 0.02)
	kit.box(cloth, b * MeshKit.at(Vector3(0, 0.694, 0.52)), Vector3(w * 0.99, 0.008, 0.36), 0.003)
	for i in int(w / 0.05):
		var x := (i + 0.5) * 0.05 - w * 0.48
		kit.lathe(cloth, b * MeshKit.at(Vector3(x, 0.694, 0.518)), [Vector2(0.02 + 0.006 * sin(i * 2.3), 0), Vector2(0.012, 0.12)], 6)
	var best: Array = DISPLAY[kind]
	for row in 2:
		var x := -w * 0.5 + 0.06 + rng.randf() * 0.05
		var n := rng.randi() % best.size()
		while true:
			var name: String = best[n % best.size()]
			var ware: Array = stock.filter(func(s: Array) -> bool: return s[0] == name)[0]
			var space: float = float(ware[1]) * rng.randf_range(1.08, 1.3)
			if x + space > w * 0.5 - 0.03:
				break
			var tone: Color = ware[2][rng.randi() % (ware[2] as Array).size()]
			_stand_ware(shelves, b * MeshKit.at(Vector3(x + space * 0.5, 0.698 if row == 0 else 0.82, 0.605 if row == 0 else 0.425), Vector3(0, _turn_of(name, rng) * 1.6, 0)), ware, tone, rng)
			x += space
			n += 1


## Handles, hats and hour hands all want to be seen from the front, but nobody has used a ruler.
func _turn_of(ware: String, rng: RandomNumberGenerator) -> float:
	if ware in ["teapot", "cup", "vase", "flowerpot", "watering_can", "boater", "bonnet", "bowler"]:
		return rng.randf_range(-38.0, 38.0) + (180.0 if rng.randf() < 0.25 else 0.0)
	return rng.randfn(0.0, 6.0)


func _stand_ware(shelves: Shelves, at: Transform3D, ware: Array, tone: Color, rng: RandomNumberGenerator) -> void:
	var name: String = ware[0]
	var size := rng.randf_range(0.93, 1.07)
	var shade := rng.randf_range(0.84, 1.12)
	tone = Color(tone.r * shade * rng.randf_range(0.96, 1.04), tone.g * shade, tone.b * shade * rng.randf_range(0.94, 1.06))
	var labels: Array = ware[3]
	var box := (load("res://assets/models/wares/%s.res" % name) as Mesh).get_aabb().size
	var stands := name in ["bowler", "boater", "bonnet"]
	var foot := Vector2(0.17, 0.17) if stands else Vector2(minf(box.x, 0.24), minf(box.z, 0.2)) * 1.75
	shelves.put(name, at.scaled_local(Vector3.ONE * size), tone, labels[rng.randi() % labels.size()], foot)
	if name == "flowerpot" or (name == "vase" and rng.randf() < 0.6):
		var before := kit.chunk
		kit.chunk = "fine_" + kit.chunk
		c.blooms(at * Vector3(0, 0.13 if name == "flowerpot" else 0.19, 0), Vector2(0.13, 0.13), 20, at.basis, 0.17)
		kit.chunk = before


func _place_goods(shelves: Shelves) -> void:
	for ware: String in shelves.spots:
		var list: Array[Transform3D] = []
		list.assign(shelves.spots[ware])
		var node := _scatter("Ware" + ware.to_pascal_case(), load("res://assets/models/wares/%s.res" % ware), "ware", list)
		node.customs = shelves.tones[ware]
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_scatter("Contact", quad, "contact", shelves.shadows).visibility_range_end = SEEN * 0.6


func _scatter(node_name: String, mesh: Mesh, mat: String, spots: Array[Transform3D]) -> Scatter:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	var node := Scatter.new()
	node.multimesh = multi
	node.placements = Scatter.pack(spots)
	node.material_override = mats[mat]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = SEEN
	node.visibility_range_end_margin = 3.0
	return _add(node, node_name, Transform3D.IDENTITY, kit.root) as Scatter


## Picture of full shelves that takes over at a distance.
func _painted_goods(xf: Transform3D, size: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.set_surface_override_material(0, mats["shop_glow"])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_begin = SEEN - 2.0
	_add(node, "PaintedGoods", xf, kit.root)
