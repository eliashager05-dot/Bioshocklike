class_name CityDressing
extends SkylineBuilder
## Shops and street furniture of the avenue: windows full of goods, signs, posters, flower beds, kiosks, monument.
## Large pieces (suspended railway, close islets) live in city_heights.gd.

var c: CityFacades


## Colours shared by the districts of the city and the Crown.
func load_district_materials() -> void:
	mats["porcelain"] = mats["model/porcelain"]
	mats["lash"] = mats["model/hair"]
	mats["lips"] = mats["model/paint"]
	mats["linen_flat"] = _plain("linen_flat", Color(0.62, 0.55, 0.44), 0.9)
	var pond := _plain("pond", Color(0.015, 0.045, 0.035, 0.93), 0.1)
	pond.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pond.metallic_specular = 0.22
	pond.normal_enabled = true
	pond.normal_scale = 0.12
	pond.normal_texture = load("res://assets/textures/snow_normal.png")
	_store("pond", pond)
	_plain("plum", Color(0.13, 0.03, 0.12), 0.35)
	_surface("soil", "stucco", 0.6, Color(0.18, 0.115, 0.072))
	_plain("violet", Color(0.34, 0.2, 0.55), 0.8)
	_plain("patina_dark", Color(0.02, 0.05, 0.045), 0.6)
	_tinted("night_marble", "ashlar", Color(0.36, 0.33, 0.42), 2.4, {shine = -0.3, worn = Color(0.75, 0.66, 0.55), grime = 0.35})
	_tinted("night_floor", "tiles", Color(0.42, 0.4, 0.52), 1.4)
	_glowing("blossom", Color(0.72, 0.55, 1.0), 0.3)
	(mats["blossom"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_store("blossom", mats["blossom"])
	_glass_glow("shelf_amber", Color(1.0, 0.46, 0.13), 0.85, 6.0)
	_glass_glow("shelf_violet", Color(0.5, 0.33, 0.95), 1.3, 6.0)
	_glowing("green_lamp", Color(0.12, 0.42, 0.2), 0.8)
	var pane := _plain("green_glass", Color(0.55, 0.85, 0.6, 0.09), 0.05)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	_store("green_glass", pane)
	_glass_glow("heart_glow", Color(1.0, 0.55, 0.22), 1.7, 0.4)


## Splits long rows into pieces of 24 metres, so what is out of sight is not drawn.
func _cell(prefix: String, x: float) -> void:
	kit.chunk = "%s%d" % [prefix, int(x / 24.0)]


func _small_sign(text: String, xf: Transform3D, height: float, color: Color, width := 0.0, reach := 45.0) -> Label3D:
	var label := _sign(text, xf, height, color, null, width)
	label.visibility_range_end = reach
	return label


func _glow(pos: Vector3, color: Color, energy: float, reach: float, shadows := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = shadows
	light.shadow_bias = 0.06
	light.distance_fade_enabled = true
	light.distance_fade_begin = 42.0
	light.distance_fade_shadow = 24.0
	return _add(light, "Glow", MeshKit.at(pos)) as OmniLight3D


## Porcelain face; the avenue knows how to mould it.
func _face(_k: MeshKit, _xf: Transform3D, _size := 1.0, _smile := 0.0, _detail := 16) -> void:
	pass


## Printed sheet in a thin frame: headline, picture, small print.
func _poster(xf: Transform3D, size: Vector2, head: String, body: String, ground := "cream_flat", ink := Color(0.4, 0.03, 0.02), motif := "") -> void:
	kit.box("board", xf * MeshKit.at(Vector3(0, 0, 0.015)), Vector3(size.x + 0.1, size.y + 0.1, 0.03))
	kit.box(ground, xf * MeshKit.at(Vector3(0, 0, 0.034)), Vector3(size.x, size.y, 0.012))
	var line := "board" if ground == "cream_flat" else "gold"
	for s: float in [-1.0, 1.0]:
		kit.box(line, xf * MeshKit.at(Vector3(0, s * size.y * 0.455, 0.042)), Vector3(size.x * 0.88, 0.018, 0.004))
		kit.box(line, xf * MeshKit.at(Vector3(s * size.x * 0.44, 0, 0.042)), Vector3(0.018, size.y * 0.91, 0.004))
	_small_sign(head, xf * MeshKit.at(Vector3(0, size.y * 0.32, 0.046)), size.x * 0.115, ink, size.x * 0.84)
	_small_sign(body, xf * MeshKit.at(Vector3(0, -size.y * 0.34 if motif else -size.y * 0.12, 0.046)), size.x * (0.066 if motif else 0.09), ink, size.x * 0.8)
	var art := xf * MeshKit.at(Vector3(0, -size.y * 0.02, 0.045))
	var r := size.x * 0.24
	match motif:
		"scale":
			kit.box(line, art, Vector3(0.025, r * 1.7, 0.008))
			kit.box(line, art * MeshKit.at(Vector3(0, r * 0.75, 0), Vector3(0, 0, 9)), Vector3(r * 2.3, 0.028, 0.008))
			for s: float in [-1.0, 1.0]:
				kit.cylinder(line, art * MeshKit.at(Vector3(s * r * 1.05, r * (0.05 + s * 0.17), 0), Vector3(90, 0, 0)), r * 0.42, 0.008, 18)
		"sun":
			for i in 16:
				kit.box("petals_yellow" if i % 2 else "sail_red", art * MeshKit.at(Vector3.ZERO, Vector3(0, 0, i * 22.5)) * MeshKit.at(Vector3(0, r * 0.85, 0)), Vector3(0.03, r * 0.7, 0.006))
			kit.cylinder("sail_red", art * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), r * 0.5, 0.01, 24)
		"vessel":
			kit.lathe("vessel", (art * MeshKit.at(Vector3(0, -r * 0.8, 0))).scaled_local(Vector3(1, 1, 0.08)), [Vector2(r * 0.3, 0), Vector2(r * 0.75, r * 0.6), Vector2(r * 0.6, r * 1.2), Vector2(r * 0.2, r * 1.5)], 18)
			kit.box(line, art * MeshKit.at(Vector3(0, r * 0.85, 0)), Vector3(r * 0.7, r * 0.2, 0.012))
		"face":
			kit.cylinder("cloth_wine", art * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), r * 1.05, 0.006, 28)
			_face(kit, (art * MeshKit.at(Vector3(0, 0, 0.004))).scaled_local(Vector3(1, 1, 0.3)), r * 9.0, 1.0, 14)


# --- monument -----------------------------------------------------------------------------------

## The founder without a face. He looks west, towards everyone who arrives.
func _monument(p: Vector3) -> void:
	kit.chunk = "monument"
	const SCALE := 4.3
	const TOP := 3.7
	var turned := MeshKit.at(p, Vector3(0, 22.5, 0))
	for i in 3:
		var r := 3.1 - i * 0.38
		kit.lathe("trim", turned, [Vector2(r, i * 0.2), Vector2(r, i * 0.2 + 0.2), Vector2(r - 0.4, i * 0.2 + 0.2)], 8)
	kit.lathe("trim", turned, [Vector2(2.1, 0.6), Vector2(2.05, 1.0), Vector2(1.75, 1.1), Vector2(1.65, 2.9), Vector2(1.95, 3.1), Vector2(2.1, 3.3), Vector2(2.1, TOP), Vector2(0, TOP)], 8)
	kit.torus("gold", MeshKit.at(p + Vector3.UP * 1.08), 1.78, 0.06, 32, 6)
	kit.torus("gold", MeshKit.at(p + Vector3.UP * 3.0), 1.84, 0.05, 32, 6)
	for i in 8:
		var face := MeshKit.at(p, Vector3(0, i * 45.0, 0))
		if i % 2 == 0:
			kit.box("board", face * MeshKit.at(Vector3(0, 2.0, 1.6)), Vector3(0.98, 1.2, 0.06), 0.02)
		else:
			_face(kit, face * MeshKit.at(Vector3(0, 2.0, 1.52), Vector3(-3, 0, 0)), 4.6, 0.0, 18)
		c.urn(p + _polar(i * 45.0 + 22.5, 2.62, 0.2), 0.62)
	var plate := MeshKit.at(p, Vector3(0, -90, 0))
	_sign("DEM GRÜNDER", plate * MeshKit.at(Vector3(0, 2.3, 1.64)), 0.13, Color(1.0, 0.8, 0.45))
	_sign("Er nahm uns alles.\nWir danken ihm.", plate * MeshKit.at(Vector3(0, 1.88, 1.64)), 0.1, Color(1.0, 0.8, 0.45))
	for s: float in [0.0, 180.0]:
		_sign("NAME\nauf eigenen Wunsch\nentfernt", MeshKit.at(p, Vector3(0, s, 0)) * MeshKit.at(Vector3(0, 2.0, 1.64)), 0.1, Color(0.9, 0.7, 0.4))
	var stand := MeshKit.at(p + Vector3.UP * (TOP + 0.1), Vector3(0, 90, 0)).scaled_local(Vector3.ONE * SCALE)
	var model := (load("res://assets/models/founder.glb") as PackedScene).instantiate() as Node3D
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var figure := MeshInstance3D.new()
		figure.mesh = node.mesh
		figure.set_surface_override_material(0, mats["statue"])
		_add(figure, "Founder", stand * node.transform)
	model.free()
	var hand := stand * Vector3(0.40, 2.17, -0.25)
	kit.sphere("vessel", hand, 0.47, 18)
	for i in 4:
		kit.torus("gold", MeshKit.at(hand, Vector3(90, i * 45.0, 0)), 0.48, 0.03, 24, 5)
	for i in 8:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 8.0), p + _polar(i * 45.0, 1.35, 2.4)), Vector3(2.5, 4.8, 2.9))


# --- greenery -----------------------------------------------------------------------------------

## Raised bed between pavement and road: kerb, wrought fence, clipped hedge, a cushion of flowers.
func _flower_bed(p: Vector3, length: float, colors: Array, yaw := 0.0) -> void:
	const DEEP := 1.0
	var bed := MeshKit.at(p, Vector3(0, yaw, 0))
	_cell("beds", p.x)
	kit.box("trim", bed * MeshKit.at(Vector3(0, 0.2, 0)), Vector3(length, 0.4, DEEP), 0.04)
	kit.box("soil", bed * MeshKit.at(Vector3(0, 0.405, 0)), Vector3(length - 0.2, 0.02, DEEP - 0.2))
	kit.box("hedge", bed * MeshKit.at(Vector3(0, 0.62, 0)), Vector3(length - 0.3, 0.42, 0.34), 0.08)
	kit.solid("stone", bed * MeshKit.at(Vector3(0, 0.6, 0)), Vector3(length, 1.2, DEEP))
	_cell("fine_beds", p.x)
	c.blooms(bed * Vector3(0, 0.72, 0), Vector2(length - 0.3, 0.42), int(length * 90), bed.basis, 0.28, ["leaves"])
	for s: float in [-1.0, 1.0]:
		c.blooms(bed * Vector3(0, 0.42, s * 0.3), Vector2(length - 0.3, 0.26), int(length * 85), bed.basis * Basis(Vector3.UP, 0.0 if s > 0.0 else PI), 0.26, colors)
		var line := Vector3(0, 0.4, s * (DEEP * 0.5 - 0.06))
		var half := Vector3(length * 0.5 - 0.06, 0, 0)
		kit.tube("iron", [bed * (line - half + Vector3.UP * 0.42), bed * (line + half + Vector3.UP * 0.42)], 0.018, 5)
		var loops := int(length / 0.36)
		for i in loops:
			kit.torus("iron", bed * MeshKit.at(line + half * ((i + 0.5) / loops * 2.0 - 1.0) + Vector3.UP * 0.2, Vector3(90, 0, 0)), 0.17, 0.012, 12, 4)
		for x: float in [-1.0, 1.0]:
			kit.box("iron", bed * MeshKit.at(line + half * x + Vector3.UP * 0.26), Vector3(0.06, 0.52, 0.06))
			kit.sphere("gold", bed * (line + half * x + Vector3.UP * 0.56), 0.055, 8)



## Ivy creeping over a wall; `xf` is the lower middle of the overgrown field, facing +Z.
func _ivy(xf: Transform3D, size: Vector2, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in int(size.x * size.y * 13) + 4:
		var u := rng.randf_range(-0.5, 0.5)
		var v := pow(rng.randf(), 1.3)
		if v > 0.66 + 0.34 * sin(u * 9.0 + seed_value) * cos(u * 23.0):
			continue
		var big := rng.randf_range(0.36, 0.62)
		var turn := Basis(Vector3.BACK, rng.randf_range(-0.7, 0.7)) * Basis(Vector3.UP, rng.randf_range(-0.45, 0.45)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.35))
		var foot := Vector3(u * size.x, v * size.y - big * 0.4, rng.randf_range(0.05, 0.16))
		kit.card(xf * foot, xf.basis * turn.x * big, xf.basis * turn.y * big, 2, (xf.basis * Vector3(rng.randf_range(-0.4, 0.4), 0.45, 1.0)).normalized(), Color(0.62, 0.62, 0.62) * rng.randf_range(0.7, 1.15), 0.35)


func _hanging_basket(p: Vector3, drop := 0.8) -> void:
	kit.tube("iron", [p, p + Vector3.DOWN * drop], 0.012, 4)
	kit.lathe("board_green", MeshKit.at(p + Vector3.DOWN * (drop + 0.3)), [Vector2(0.05, 0), Vector2(0.24, 0.12), Vector2(0.3, 0.3)], 12)
	c.blooms(p + Vector3.DOWN * (drop + 0.05), Vector2(0.62, 0.62), 60, Basis.IDENTITY, 0.25)
	c.blooms(p + Vector3.DOWN * (drop + 0.4), Vector2(0.75, 0.75), 30, Basis.IDENTITY, 0.35)


# --- shops --------------------------------------------------------------------------------------

## Shop front with two projecting windows full of goods. `xf`: middle of the wall at street level, facing +Z.
func _shop(xf: Transform3D, w: float, title: String, kind: String, board: String, cloth: String, bulbs := false) -> void:
	const OUT := 0.75
	var bay := w * 0.5 - 1.0
	kit.box(board, xf * MeshKit.at(Vector3(0, 2.0, 0.04)), Vector3(w, 4.0, 0.1))
	for s: float in [-1.0, 1.0]:
		var mid := s * (w * 0.5 - 0.22 - bay * 0.5)
		var b := xf * MeshKit.at(Vector3(mid, 0, 0))
		kit.box(board, b * MeshKit.at(Vector3(0, 0.33, OUT * 0.5)), Vector3(bay, 0.66, OUT))
		for i in 3:
			kit.box("gold", b * MeshKit.at(Vector3((i - 1) * bay * 0.31, 0.34, OUT + 0.004)), Vector3(bay * 0.27, 0.36, 0.012))
			kit.box(board, b * MeshKit.at(Vector3((i - 1) * bay * 0.31, 0.34, OUT + 0.01)), Vector3(bay * 0.24, 0.31, 0.014))
		kit.box("cream_flat", b * MeshKit.at(Vector3(0, 0.675, OUT * 0.5)), Vector3(bay - 0.06, 0.03, OUT - 0.04))
		kit.box("shop_glow", b * MeshKit.at(Vector3(0, 1.75, 0.1)), Vector3(bay - 0.06, 2.1, 0.02))
		kit.box("bulbs", b * MeshKit.at(Vector3(0, 2.72, 0.3)), Vector3(bay * 0.7, 0.04, 0.06))
		kit.box(board, b * MeshKit.at(Vector3(0, 2.86, OUT * 0.5)), Vector3(bay, 0.2, OUT))
		kit.box("cabin_glass", b * MeshKit.at(Vector3(0, 1.75, OUT - 0.03)), Vector3(bay - 0.08, 2.0, 0.01))
		for x: float in [-0.5, 0.5]:
			kit.box(board, b * MeshKit.at(Vector3(x * (bay - 0.07), 1.75, OUT - 0.04)), Vector3(0.08, 2.1, 0.08))
		kit.box("gold", b * MeshKit.at(Vector3(0, 2.38, OUT - 0.02)), Vector3(bay - 0.1, 0.035, 0.035))
		for i in 4:
			kit.box("green_glass", b * MeshKit.at(Vector3((i - 1.5) * bay * 0.24, 2.57, OUT - 0.02)), Vector3(bay * 0.21, 0.3, 0.012))
		kit.solid("wood", b * MeshKit.at(Vector3(0, 1.5, OUT * 0.5)), Vector3(bay, 3.0, OUT))
		_goods(b * MeshKit.at(Vector3(0, 0.69, 0.42)), kind, bay - 0.35, s)
		for x: float in [-0.5, 0.5]:  # Slim columns framing the bay.
			kit.box("gold", xf * MeshKit.at(Vector3(mid + x * (bay + 0.1), 1.5, OUT * 0.55)), Vector3(0.09, 3.0, 0.12))
	# Door between the windows, set back, with a worn step.
	kit.box("trim", xf * MeshKit.at(Vector3(0, 0.05, 0.5)), Vector3(1.5, 0.1, 0.8), 0.02)
	kit.box(board, xf * MeshKit.at(Vector3(0, 1.3, 0.12)), Vector3(1.1, 2.5, 0.09))
	kit.box("shop_glow", xf * MeshKit.at(Vector3(0, 1.6, 0.17)), Vector3(0.74, 1.4, 0.02))
	for y: float in [0.89, 1.6, 2.31]:
		kit.box("gold", xf * MeshKit.at(Vector3(0, y, 0.185)), Vector3(0.8, 0.04, 0.03))
	for x: float in [-0.39, 0.0, 0.39]:
		kit.box("gold", xf * MeshKit.at(Vector3(x, 1.6, 0.185)), Vector3(0.03, 1.44, 0.03))
	kit.sphere("gold", xf * Vector3(0.45, 1.12, 0.23), 0.05, 10)
	# Fascia with the name, lamps above it.
	kit.box(board, xf * MeshKit.at(Vector3(0, 3.42, 0.5)), Vector3(w, 0.94, 0.86))
	kit.box("gold", xf * MeshKit.at(Vector3(0, 3.0, 0.94)), Vector3(w, 0.05, 0.04))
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


func _awning(xf: Transform3D, w: float, cloth: String, reach := 1.5) -> void:
	var stripes := int(w / 0.42) | 1
	for i in stripes:
		var x := (i + 0.5) / stripes * w - w * 0.5
		var mat := cloth if i % 2 == 0 else "sailcloth"
		var half := w / stripes * 0.5
		var a := Vector3(x - half, 3.45, 0.3)
		var b := Vector3(x + half, 3.45, 0.3)
		var down := Vector3(0, -0.75, reach)
		for s: float in [1.0, -1.0]:
			kit.quad(mat, xf * a, xf * b, xf * (b + down), xf * (a + down), xf.basis * Vector3(0, reach, 0.75) * s)
			var rim := a + down
			for j in 3:  # Scalloped hem.
				var u := Vector3(half * 2.0 * j / 3.0, 0, 0)
				var v := Vector3(half * 2.0 * (j + 1) / 3.0, 0, 0)
				kit.quad(mat, xf * (rim + u), xf * (rim + v), xf * (rim + v + Vector3.DOWN * (0.14 + 0.13 * sin(PI * (j + 1) / 3.0))), xf * (rim + u + Vector3.DOWN * (0.14 + 0.13 * sin(PI * j / 3.0))), xf.basis.z * s)
	for s: float in [-0.5, 0.5]:
		kit.tube("gold", [xf * Vector3(s * w, 2.7, 0.25), xf * Vector3(s * w, 2.7, 0.3 + reach)], 0.02, 6)
		var top := Vector3(s * w, 3.45, 0.3)
		for t: float in [-1.0, 1.0]:
			var n := xf.basis.x * t
			kit.triangle(cloth, xf * top, xf * (top + Vector3(0, -0.75, reach)), xf * (top + Vector3(0, -0.75, 0)), n, n, n)


## What is on offer. Local origin: middle of the shop window floor; about 0.6 m deep.
func _goods(xf: Transform3D, kind: String, w: float, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + int(side)
	for step in 2:  # A stepped riser under cloth.
		kit.box("velvet" if side > 0.0 else "cloth_wine", xf * MeshKit.at(Vector3(0, 0.11 + step * 0.24, -0.1 - step * 0.12)), Vector3(w * (1.0 - step * 0.1), 0.22 + step * 0.02, 0.36 - step * 0.1))
	var spots: Array[Vector3] = []
	for i in 5:
		spots.append(Vector3((i - 2) * 0.21, 0.0, 0.17))
	for i in 4:
		spots.append(Vector3((i - 1.5) * 0.23, 0.23, -0.02))
	for i in 5:
		spots.append(Vector3((i - 2) * 0.18, 0.48, -0.21))
	for i in spots.size():
		var here := xf * MeshKit.at(Vector3(spots[i].x * w, spots[i].y, spots[i].z), Vector3(0, rng.randf_range(-25, 25), 0))
		_ware(here, kind, i, rng.randf(), rng.randf())


func _ware(here: Transform3D, kind: String, i: int, q: float, q2: float) -> void:
	match kind:
		"flowers":
			kit.lathe(["ochre", "porcelain", "copper"][i % 3], here, [Vector2(0.06, 0), Vector2(0.085, 0.16), Vector2(0.07, 0.17)], 10)
			c.blooms(here * Vector3(0, 0.2, 0), Vector2(0.24, 0.2), 26, Basis.IDENTITY, 0.24)
		"hats":
			var stand := 0.12 + q * 0.12
			var tall := 0.17 if i % 3 == 0 else 0.1
			var tilted := here * MeshKit.at(Vector3(0, stand, 0), Vector3(12, 0, 0))
			kit.lathe("gold", here, [Vector2(0.06, 0), Vector2(0.012, 0.02), Vector2(0.012, stand)], 8)
			kit.lathe(["board", "cream_flat", "bluegrey", "cloth_wine"][i % 4], tilted, [Vector2(0.17, 0.02), Vector2(0.1, 0.0), Vector2(0.095, tall), Vector2(0.0, tall + 0.015)], 14)
			kit.lathe("gold", tilted, [Vector2(0.103, 0.012), Vector2(0.101, 0.035)], 14)
		"clocks":
			var h := 0.18 + q * 0.12
			var face := here * MeshKit.at(Vector3(0, h * 0.62, 0.048), Vector3(90, 0, 0))
			kit.box("walnut", here * MeshKit.at(Vector3(0, h * 0.5, 0)), Vector3(0.17, h, 0.09), 0.015)
			kit.cylinder("dial", face, 0.065, 0.01, 16)
			kit.torus("gold", face, 0.067, 0.008, 16, 5)
			kit.box("black", here * MeshKit.at(Vector3(0, h * 0.62 + 0.02, 0.056)), Vector3(0.007, 0.045, 0.003))
		"sleep":
			kit.box(["cream_flat", "linen_flat", "petals_white"][i % 3], here * MeshKit.at(Vector3(0, 0.05, 0), Vector3(0, 0, q * 8.0)), Vector3(0.3, 0.1, 0.2), 0.045)
			if i % 2:
				kit.box("bluegrey", here * MeshKit.at(Vector3(0, 0.14, 0)), Vector3(0.28, 0.08, 0.19), 0.035)
		"photos":  # Everyone in them is blank.
			var tilt := here * MeshKit.at(Vector3(0, 0.13, 0), Vector3(-14, 0, 0))
			kit.box("gold", tilt, Vector3(0.19, 0.25, 0.02), 0.006)
			kit.box("paper", tilt * MeshKit.at(Vector3(0, 0, 0.011)), Vector3(0.15, 0.21, 0.004))
			kit.box("board", tilt * MeshKit.at(Vector3(0, -0.055, 0.014)), Vector3(0.09, 0.08, 0.003), 0.0)
			kit.cylinder("porcelain", tilt * MeshKit.at(Vector3(0, 0.025, 0.014), Vector3(90, 0, 0)), 0.03, 0.004, 12)
		"vessels":
			var r := 0.06 + q * 0.035
			kit.lathe("vessel" if i % 3 else "bluegrey", here, [Vector2(r * 0.6, 0.02), Vector2(r, r * 1.2), Vector2(r * 0.8, r * 2.3), Vector2(r * 0.35, r * 2.9)], 12)
			kit.lathe("gold", here, [Vector2(r * 0.7, 0), Vector2(r * 0.6, 0.025)], 12)
			kit.lathe("gold", here, [Vector2(r * 0.4, r * 2.85), Vector2(r * 0.4, r * 3.2), Vector2(0, r * 3.6)], 12)
		"parcels":
			var s := Vector3(0.16 + q * 0.1, 0.12 + q2 * 0.12, 0.15)
			var middle := here * MeshKit.at(Vector3(0, s.y * 0.5, 0))
			kit.box("ochre", middle, s, 0.008)
			kit.box("cream_flat", middle, Vector3(0.012, s.y + 0.006, s.z + 0.006))
			kit.box("cream_flat", middle, Vector3(s.x + 0.006, 0.012, s.z + 0.006))
			kit.sphere("sail_red", here * Vector3(0, s.y + 0.005, 0), 0.02, 6)
		"tea":
			if i % 4 == 0:
				kit.lathe("porcelain", here, [Vector2(0.05, 0), Vector2(0.1, 0.06), Vector2(0.085, 0.13), Vector2(0.03, 0.16), Vector2(0.015, 0.19)], 14)
				kit.tube("porcelain", [here * Vector3(0.09, 0.05, 0), here * Vector3(0.14, 0.1, 0), here * Vector3(0.155, 0.14, 0)], 0.013, 6)
			else:
				var h := 0.16 + q * 0.1
				kit.box(["board_green", "sail_red", "gold", "board_blue"][i % 4], here * MeshKit.at(Vector3(0, h * 0.5, 0)), Vector3(0.12, h, 0.12), 0.008)
				kit.box("cream_flat", here * MeshKit.at(Vector3(0, h * 0.5, 0.061)), Vector3(0.08, h * 0.4, 0.003))
		"laundry":
			for j in 3 + i % 3:
				kit.box(["petals_white", "cream_flat", "bluegrey"][(i + j) % 3], here * MeshKit.at(Vector3(0, 0.02 + j * 0.036, 0)), Vector3(0.2, 0.034, 0.17), 0.012)
		"bank":
			kit.lathe("linen_flat", here, [Vector2(0.075, 0), Vector2(0.1, 0.06), Vector2(0.07, 0.15), Vector2(0.025, 0.18), Vector2(0.05, 0.22)], 10)
			for j in 5:
				kit.cylinder("gold", here * MeshKit.at(Vector3(0.13, 0.008 + j * 0.012, 0.02)), 0.028, 0.01, 10)
		"teeth":
			kit.lathe("porcelain", here, [Vector2(0.03, 0.02), Vector2(0.055, 0.1), Vector2(0.06, 0.17), Vector2(0.03, 0.2), Vector2(0, 0.18)], 10)
			kit.lathe("gold", here, [Vector2(0.05, 0), Vector2(0.03, 0.03)], 10)


## Sign on a wrought bracket that sticks out over the pavement, with the trade modelled on top.
func _trade_sign(xf: Transform3D, kind: String, text: String, board := "board") -> void:
	kit.tube("iron", [xf * Vector3(0, 0.9, 0), xf * Vector3(0, 0.98, 0.7), xf * Vector3(0, 0.9, 1.5)], 0.025, 6)
	kit.tube("iron", [xf * Vector3(0, 0.35, 0), xf * Vector3(0, 0.6, 0.35), xf * Vector3(0, 0.95, 0.6)], 0.018, 6)
	kit.torus("gold", xf * MeshKit.at(Vector3(0, 0.62, 0.17), Vector3(0, 0, 90)), 0.13, 0.014, 14, 5)
	for z: float in [0.55, 1.35]:
		kit.tube("iron", [xf * Vector3(0, 0.95, z), xf * Vector3(0, 0.55, z)], 0.01, 4)
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0.3, 0.95)), Vector3(0.07, 0.54, 1.16), 0.02)
	kit.box(board, xf * MeshKit.at(Vector3(0, 0.3, 0.95)), Vector3(0.09, 0.46, 1.08), 0.01)
	for s: float in [-1.0, 1.0]:
		_small_sign(text, xf * MeshKit.at(Vector3(s * 0.05, 0.3, 0.95), Vector3(0, s * 90.0, 0)), 0.2 if text.length() < 9 else 0.15, Color(1.0, 0.84, 0.5))
	var top := xf * MeshKit.at(Vector3(0, 1.0, 0.95))
	match kind:
		"hats":
			kit.lathe("board", top, [Vector2(0.42, 0.04), Vector2(0.25, 0.0), Vector2(0.24, 0.42), Vector2(0.27, 0.46), Vector2(0, 0.47)], 18)
			kit.lathe("sail_red", top, [Vector2(0.258, 0.02), Vector2(0.25, 0.11)], 18)
		"clocks":
			kit.cylinder("dial", top * MeshKit.at(Vector3(0, 0.4, 0), Vector3(0, 0, 90)), 0.38, 0.12, 24)
			kit.torus("gold", top * MeshKit.at(Vector3(0, 0.4, 0), Vector3(0, 0, 90)), 0.39, 0.05, 24, 6)
		"teeth":
			kit.sphere("porcelain", top * Vector3(0, 0.42, 0), 0.22, 12)
			for z: float in [-0.11, 0.11]:
				kit.lathe("porcelain", top * MeshKit.at(Vector3(0, 0.02, z)), [Vector2(0.02, 0), Vector2(0.1, 0.25), Vector2(0.13, 0.4)], 10)
		"tea":
			kit.lathe("porcelain", top, [Vector2(0.1, 0.02), Vector2(0.26, 0.2), Vector2(0.32, 0.42), Vector2(0.29, 0.42), Vector2(0.2, 0.2)], 18)
			kit.torus("porcelain", top * MeshKit.at(Vector3(0, 0.26, 0.34), Vector3(0, 0, 90)), 0.11, 0.03, 14, 6)
		"flowers":
			c.blooms(top * Vector3(0, 0.05, 0), Vector2(0.4, 0.8), 90, Basis.IDENTITY, 0.45)
		"vessels":
			kit.lathe("vessel", top, [Vector2(0.1, 0), Vector2(0.24, 0.25), Vector2(0.2, 0.5), Vector2(0.08, 0.62)], 14)
			kit.lathe("gold", top, [Vector2(0.1, 0.6), Vector2(0.1, 0.7), Vector2(0, 0.8)], 12)
		"sleep":
			for a in 9:
				var turn := a * 0.4 + 0.75
				kit.sphere("gold", top * Vector3(0, 0.36 + sin(turn) * 0.27, cos(turn) * 0.27), 0.05 + 0.035 * sin(a * PI / 8.0), 8)
		"photos":
			kit.box("board", top * MeshKit.at(Vector3(0, 0.24, 0)), Vector3(0.36, 0.4, 0.44), 0.03)
			kit.cylinder("gold", top * MeshKit.at(Vector3(0, 0.24, 0.3), Vector3(90, 0, 0)), 0.12, 0.2, 14)


# --- street furniture ---------------------------------------------------------------------------

## Round column for posters. Sheets: [degrees, headline, text, ground, ink, motif].
func _advert_column(p: Vector3, sheets: Array) -> void:
	kit.lathe("trim", MeshKit.at(p), [Vector2(0.86, 0), Vector2(0.86, 0.3), Vector2(0.72, 0.42)], 24)
	kit.lathe("board_green", MeshKit.at(p), [Vector2(0.68, 0.42), Vector2(0.68, 3.0)], 24)
	kit.lathe("copper", MeshKit.at(p), [Vector2(0.72, 2.95), Vector2(0.95, 3.1), Vector2(0.95, 3.22), Vector2(0.8, 3.5), Vector2(0.3, 3.95), Vector2(0.12, 4.05), Vector2(0.05, 4.7)], 24)
	kit.sphere("gold", p + Vector3.UP * 4.72, 0.11, 10)
	for i in 16:
		kit.sphere("bulbs", p + _polar(i * 22.5, 0.94, 3.02), 0.035, 6)
	for sheet: Array in sheets:
		_poster(MeshKit.at(p + _polar(sheet[0], 0.69, 1.72), Vector3(0, sheet[0], 0)), Vector2(0.86, 1.3), sheet[1], sheet[2], sheet[3], sheet[4], sheet[5])
	kit.solid("wood", MeshKit.at(p + Vector3.UP * 1.7), Vector3(1.35, 3.4, 1.35))


## Sweets stall on wheels with a striped roof and a crown of light bulbs.
func _sweet_stall(xf: Transform3D) -> void:
	kit.box("sail_red", xf * MeshKit.at(Vector3(0, 0.78, 0)), Vector3(2.9, 0.86, 1.3), 0.04)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.9, 0)), Vector3(2.9, 1.8, 1.3))
	for i in 5:
		kit.box("cream_flat", xf * MeshKit.at(Vector3((i - 2) * 0.55, 0.78, 0.655)), Vector3(0.44, 0.6, 0.02))
		kit.torus("gold", xf * MeshKit.at(Vector3((i - 2) * 0.55, 0.78, 0.67), Vector3(90, 0, 0)), 0.15, 0.016, 18, 5)
	kit.box("walnut", xf * MeshKit.at(Vector3(0, 1.24, 0.05)), Vector3(3.1, 0.07, 1.55), 0.02)
	for x: float in [-1.0, 1.0]:
		var wheel := xf * MeshKit.at(Vector3(x, 0.42, 0.72), Vector3(90, 0, 0))
		kit.torus("gold", wheel, 0.4, 0.035, 24, 6)
		for s in 5:
			kit.box("gold", wheel * MeshKit.at(Vector3.ZERO, Vector3(0, s * 36, 0)), Vector3(0.78, 0.025, 0.03))
	for x: float in [-1.35, 1.35]:
		for z: float in [-0.5, 0.6]:
			kit.tube("gold", [xf * Vector3(x, 1.2, z), xf * Vector3(x, 2.75, z)], 0.03, 8)
	for i in 14:  # Striped barrel roof.
		var x := (i - 6.5) * 0.24
		for j in 6:
			var a := PI * j / 6.0
			var b := PI * (j + 1) / 6.0
			var p := Vector3(x, 2.72 + sin(a) * 0.5, cos(a) * 0.95 + 0.05)
			var q := Vector3(x, 2.72 + sin(b) * 0.5, cos(b) * 0.95 + 0.05)
			var half := Vector3(0.12, 0, 0)
			for s: float in [-1.0, 1.0]:
				kit.quad("sail_red" if i % 2 else "sailcloth", xf * (p - half), xf * (p + half), xf * (q + half), xf * (q - half), xf.basis * Vector3(0, sin((a + b) * 0.5), cos((a + b) * 0.5)) * s)
	kit.box("gold", xf * MeshKit.at(Vector3(0, 2.98, 1.0)), Vector3(3.22, 0.74, 0.08), 0.02)
	kit.box("board", xf * MeshKit.at(Vector3(0, 2.98, 1.02)), Vector3(3.1, 0.62, 0.1), 0.02)
	_sign("KANDIERTES GESTERN", xf * MeshKit.at(Vector3(0, 2.98, 1.08)), 0.25, Color(1.0, 0.84, 0.5))
	for i in 15:
		for y: float in [2.7, 3.26]:
			kit.sphere("bulbs", xf * Vector3((i - 7) * 0.21, y, 1.07), 0.03, 6)
	var jug := xf * MeshKit.at(Vector3(0, 3.2, 0.1))
	kit.lathe("vessel", jug, [Vector2(0.14, 0), Vector2(0.34, 0.35), Vector2(0.28, 0.7), Vector2(0.1, 0.86)], 16)
	kit.lathe("gold", jug, [Vector2(0.13, 0.84), Vector2(0.13, 0.98), Vector2(0, 1.12)], 14)
	for i in 7:  # Jars and glazed apples.
		var jar := xf * MeshKit.at(Vector3((i - 3) * 0.38, 1.28, -0.28))
		kit.lathe("green_glass", jar, [Vector2(0.11, 0), Vector2(0.13, 0.08), Vector2(0.13, 0.3), Vector2(0.09, 0.36)], 12)
		kit.lathe(["petals", "petals_yellow", "violet", "petals_pink", "plum"][i % 5], jar, [Vector2(0.1, 0.02), Vector2(0.115, 0.1), Vector2(0.11, 0.24), Vector2(0, 0.27)], 12)
		kit.lathe("gold", jar, [Vector2(0.1, 0.35), Vector2(0.1, 0.4), Vector2(0, 0.44)], 12)
		for j in 2:
			var stick := xf * MeshKit.at(Vector3((i - 3) * 0.38 + j * 0.16 - 0.08, 1.28, 0.34 + 0.12 * j))
			kit.sphere("sail_red" if (i + j) % 3 else "petals_yellow", stick * Vector3(0, 0.08, 0), 0.055, 8)
			kit.tube("cream_flat", [stick * Vector3(0, 0.1, 0), stick * Vector3(0.02, 0.24, 0.02)], 0.007, 4)
	_poster(xf * MeshKit.at(Vector3(1.0, 1.72, 0.75), Vector3(-6, 0, 0)), Vector2(0.72, 0.8), "HEUTE", "Sommerferien 3\nErster Kuss 5\nMutters Stimme 9")


func _newsstand(xf: Transform3D) -> void:
	kit.box("board_green", xf * MeshKit.at(Vector3(0, 0.55, 0)), Vector3(2.3, 1.1, 1.1), 0.03)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 1.3, 0)), Vector3(2.3, 2.6, 1.1))
	kit.box("board_green", xf * MeshKit.at(Vector3(0, 1.8, -0.5)), Vector3(2.3, 1.5, 0.1))
	for x: float in [-1.12, 1.12]:
		kit.box("board_green", xf * MeshKit.at(Vector3(x, 1.8, -0.1)), Vector3(0.08, 1.5, 0.8))
	c.hip("copper", xf * MeshKit.at(Vector3(0, 2.55, 0)), Vector2(2.9, 1.9), Vector2(1.0, 0.3), 0.85)
	kit.box("board", xf * MeshKit.at(Vector3(0, 2.42, 0.84)), Vector3(2.7, 0.4, 0.08), 0.02)
	_sign("ABENDBLATT", xf * MeshKit.at(Vector3(0, 2.42, 0.89)), 0.27, Color(1.0, 0.84, 0.5))
	for i in 5:  # Stacks and hanging papers.
		var stack := xf * MeshKit.at(Vector3((i - 2) * 0.42, 1.1, 0.26))
		var h := 0.1 + 0.04 * (i % 3)
		kit.box("paper", stack * MeshKit.at(Vector3(0, h * 0.5, 0)), Vector3(0.32, h, 0.42))
		kit.box("board", stack * MeshKit.at(Vector3(0, h + 0.002, -0.12)), Vector3(0.26, 0.004, 0.05))
	for i in 6:
		var sheet := xf * MeshKit.at(Vector3((i - 2.5) * 0.36, 1.95, -0.43))
		kit.box("paper", sheet, Vector3(0.3, 0.42, 0.01))
		kit.box("board", sheet * MeshKit.at(Vector3(0, 0.14, 0.007)), Vector3(0.25, 0.06, 0.003))
		for j in 5:
			kit.box("bluegrey", sheet * MeshKit.at(Vector3(0, 0.06 - j * 0.05, 0.007)), Vector3(0.24, 0.012, 0.003))
	for x: float in [-0.56, 0.56]:
		_poster(xf * MeshKit.at(Vector3(x, 1.5, -0.56), Vector3(0, 180, 0)), Vector2(0.92, 1.5), "SCHLAF GUT" if x < 0.0 else "ABENDFEST", "Träume bitte vorher abgeben." if x < 0.0 else "Musik. Tanz. Danach nichts mehr.", "board_blue" if x < 0.0 else "sail_red", Color(1.0, 0.86, 0.55), "face" if x < 0.0 else "sun")
	_poster(xf * MeshKit.at(Vector3(0, 0.55, 0.56)), Vector2(1.5, 0.8), "ALLES IST GUT", "Steht heute auf jeder Seite.")


## Four dials with hours but without hands.
func _street_clock(p: Vector3) -> void:
	kit.lathe("board_green", MeshKit.at(p), [Vector2(0.38, 0), Vector2(0.38, 0.25), Vector2(0.22, 0.45), Vector2(0.13, 0.8), Vector2(0.09, 3.6), Vector2(0.2, 3.75)], 16)
	kit.torus("gold", MeshKit.at(p + Vector3.UP * 0.82), 0.15, 0.03, 18, 6)
	kit.box("board_green", MeshKit.at(p + Vector3.UP * 4.3), Vector3(1.02, 1.1, 1.02), 0.08)
	c.hip("copper", MeshKit.at(p + Vector3.UP * 4.85), Vector2(1.3, 1.3), Vector2(0.2, 0.2), 0.7)
	kit.sphere("gold", p + Vector3.UP * 5.65, 0.13, 10)
	for i in 4:
		var face := MeshKit.at(p + Vector3.UP * 4.3, Vector3(0, i * 90.0, 0)) * MeshKit.at(Vector3(0, 0, 0.52))
		kit.cylinder("dial", face * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 0.42, 0.03, 24)
		kit.torus("gold", face * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 0.43, 0.035, 24, 6)
		for h in 12:
			kit.box("black", face * MeshKit.at(Vector3.ZERO, Vector3(0, 0, h * 30.0)) * MeshKit.at(Vector3(0, 0.34, 0.02)), Vector3(0.025, 0.09 if h % 3 else 0.13, 0.006))
	kit.solid("metal", MeshKit.at(p + Vector3.UP * 1.5), Vector3(0.6, 3.0, 0.6))


func _fountain(p: Vector3) -> void:
	kit.lathe("trim", MeshKit.at(p), [Vector2(2.7, 0), Vector2(2.7, 0.5), Vector2(2.8, 0.62), Vector2(2.35, 0.62), Vector2(2.3, 0.2)], 40)
	kit.lathe("pond", MeshKit.at(p + Vector3.UP * 0.48), [Vector2(2.34, 0), Vector2(0, 0)], 40)
	kit.lathe("trim", MeshKit.at(p), [Vector2(0.7, 0.2), Vector2(0.6, 0.6), Vector2(0.28, 0.85), Vector2(0.24, 1.6), Vector2(0.5, 1.85), Vector2(1.35, 2.1), Vector2(1.45, 2.22), Vector2(1.3, 2.2), Vector2(0.4, 2.05), Vector2(0.18, 2.2), Vector2(0.16, 2.8), Vector2(0.62, 3.05), Vector2(0.68, 3.14), Vector2(0.2, 3.06)], 32)
	kit.lathe("pond", MeshKit.at(p + Vector3.UP * 2.17), [Vector2(1.32, 0), Vector2(0, 0)], 32)
	kit.sphere("vessel", p + Vector3.UP * 3.5, 0.3, 16)
	kit.lathe("gold", MeshKit.at(p + Vector3.UP * 3.1), [Vector2(0.26, 0), Vector2(0.16, 0.16)], 16)
	for i in 8:
		var turn := MeshKit.at(p, Vector3(0, i * 45.0, 0))
		_face(kit, turn * MeshKit.at(Vector3(0, 1.75, 0.52), Vector3(-4, 0, 0)), 1.7, 0.0, 10)
		var arc := PackedVector3Array()
		for j in 7:
			var u := j / 6.0
			arc.append(p + _polar(i * 45.0 + 22.5, 1.42 + 0.42 * u, 2.2 - 1.7 * u * u))
		kit.tube("ice", arc, 0.03, 5)
		kit.solid("stone", turn * MeshKit.at(Vector3(0, 0.45, 2.2)), Vector3(2.2, 0.9, 0.9))
	kit.solid("stone", MeshKit.at(p + Vector3.UP * 1.5), Vector3(1.4, 3.0, 1.4))


## Chain of light bulbs from house to house.
func _lights(a: Vector3, b: Vector3, sag := 1.4) -> void:
	var points := PackedVector3Array()
	for i in 13:
		var u := i / 12.0
		points.append(a.lerp(b, u) + Vector3.DOWN * sag * 4.0 * u * (1.0 - u))
	kit.tube("iron", points, 0.012, 4)
	for i in 26:
		var u := (i + 0.5) / 26.0
		kit.sphere("bulbs", a.lerp(b, u) + Vector3.DOWN * (sag * 4.0 * u * (1.0 - u) + 0.08), 0.055, 6)


## Suitcases, crates, milk churns: what stands around in front of shops.
func _clutter(xf: Transform3D, kind: String) -> void:
	match kind:
		"luggage":
			for i in 4:
				var s: Vector3 = [Vector3(0.8, 0.46, 0.28), Vector3(0.62, 0.38, 0.4), Vector3(0.5, 0.24, 0.36), Vector3(0.3, 0.3, 0.3)][i]
				var trunk := xf * MeshKit.at([Vector3(0, 0.23, 0), Vector3(0.78, 0.19, 0.05), Vector3(0.76, 0.5, 0.05), Vector3(-0.62, 0.15, 0.1)][i], Vector3(0, i * 11.0 - 12.0, 0))
				kit.box(["leather", "board_blue", "ochre", "cloth_wine"][i], trunk, s, 0.03)
				for x: float in [-0.3, 0.3]:
					kit.box("gold", trunk * MeshKit.at(Vector3(x * s.x, 0, 0)), Vector3(0.04, s.y + 0.01, s.z + 0.01))
		"crates":
			for i in 4:
				var s := 0.5 if i < 3 else 0.4
				var crate := xf * MeshKit.at([Vector3(0, 0.25, 0), Vector3(0.66, 0.25, 0.05), Vector3(0.3, 0.75, 0), Vector3(-0.6, 0.2, 0.1)][i], Vector3(0, i * 13.0, 0))
				for y: float in [-0.33, 0.0, 0.33]:
					kit.box("floorboards", crate * MeshKit.at(Vector3(0, y * s, 0)), Vector3(s, s * 0.28, s * 0.9))
				for x: float in [-0.46, 0.46]:
					kit.box("walnut", crate * MeshKit.at(Vector3(x * s, 0, 0)), Vector3(0.04, s, s * 0.94))
				if i > 0:
					for j in 14:
						kit.sphere(["petals", "petals_yellow", "plum"][i - 1], crate * Vector3((j % 4 - 1.5) * s * 0.22, s * 0.5, (j / 4 - 1.5) * s * 0.2), 0.055, 7)
		"churns":
			for i in 3:
				kit.lathe("bluegrey", xf * MeshKit.at(Vector3(i * 0.42 - 0.4, 0, 0.1 * (i % 2))), [Vector2(0.17, 0), Vector2(0.17, 0.42), Vector2(0.09, 0.56), Vector2(0.09, 0.66), Vector2(0.13, 0.68), Vector2(0, 0.72)], 14)
	kit.solid("wood", xf * MeshKit.at(Vector3(0.1, 0.35, 0)), Vector3(1.5, 0.7, 0.55))
