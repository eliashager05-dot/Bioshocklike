class_name CityDressing
extends CityShops
## Shops and street furniture of the avenue: windows full of goods, signs, posters, flower beds, kiosks, monument.
## Large pieces (suspended railway, close islets) live in city_heights.gd.


## Colours shared by the districts of the city and the Crown.
func load_district_materials() -> void:
	mats["porcelain"] = mats["model/porcelain"]
	mats["lash"] = mats["model/hair"]
	mats["lips"] = mats["model/paint"]
	mats["linen_flat"] = _plain("linen_flat", Color(0.62, 0.55, 0.44), 0.9)
	_tinted("basin", "tiles", Color(0.62, 0.86, 0.84), 1.1, {grime = 0.15, wear = 0.0})  # Floor of the fountains.
	_shop_materials()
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
				kit.box("petals_yellow" if i % 2 else "paint_red", art * MeshKit.at(Vector3.ZERO, Vector3(0, 0, i * 22.5)) * MeshKit.at(Vector3(0, r * 0.85, 0)), Vector3(0.03, r * 0.7, 0.006))
			kit.cylinder("paint_red", art * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), r * 0.5, 0.01, 24)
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
	_sign("DEM ERSTEN VAELMONT", plate * MeshKit.at(Vector3(0, 2.3, 1.64)), 0.13, Color(1.0, 0.8, 0.45))
	_sign("Er hob uns.\nWir danken ihm.", plate * MeshKit.at(Vector3(0, 1.88, 1.64)), 0.1, Color(1.0, 0.8, 0.45))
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
			kit.lathe("paint_red", top, [Vector2(0.258, 0.02), Vector2(0.25, 0.11)], 18)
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
	kit.box("paint_red", xf * MeshKit.at(Vector3(0, 0.78, 0)), Vector3(2.9, 0.86, 1.3), 0.04)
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
			kit.quad("canvas_red" if i % 2 else "canvas_cream", xf * (p - half), xf * (p + half), xf * (q + half), xf * (q - half), xf.basis * Vector3(0, sin((a + b) * 0.5), cos((a + b) * 0.5)))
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
			kit.sphere("petals" if (i + j) % 3 else "petals_yellow", stick * Vector3(0, 0.08, 0), 0.055, 8)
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
		_poster(xf * MeshKit.at(Vector3(x, 1.5, -0.56), Vector3(0, 180, 0)), Vector2(0.92, 1.5), "SCHLAF GUT" if x < 0.0 else "ABENDFEST", "Träume bitte vorher abgeben." if x < 0.0 else "Musik. Tanz. Danach nichts mehr.", "board_blue" if x < 0.0 else "paint_red", Color(1.0, 0.86, 0.55), "face" if x < 0.0 else "sun")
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


# --- water --------------------------------------------------------------------------------------

const MIRROR_LAYER := 1 << 19  ## Only water looks into the probes of the fountains.


## Basin of water around `p` (height of the surface). `look` sets parameters of water.gdshader.
func _water(parent: Node3D, key: String, at: Vector3, radius: float, look: Dictionary) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/water.gdshader")
	m.set_shader_parameter("ripple_map", load("res://assets/textures/water_normal.png"))
	m.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))
	m.set_shader_parameter("rim", radius)
	for name: String in look:
		m.set_shader_parameter(name, look[name])
	_store(key, m)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := clampi(int(radius / 0.14), 6, 34)
	const SIDES := 96
	tool.set_normal(Vector3.UP)
	tool.add_vertex(Vector3.ZERO)
	for r in rings:
		for s in SIDES:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(_polar(s * 360.0 / SIDES, radius * (r + 1) / rings, 0.0))
	for r in rings:
		for s in SIDES:
			var a := 1 + r * SIDES + s
			var b := 1 + r * SIDES + (s + 1) % SIDES
			if r == 0:
				for i: int in [0, b, a]:
					tool.add_index(i)
			else:
				for i: int in [a - SIDES, b, a, a - SIDES, b - SIDES, b]:
					tool.add_index(i)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.set_surface_override_material(0, mats[key])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.layers = 1 | MIRROR_LAYER
	node.extra_cull_margin = 0.1
	return _add(node, "Water" + key.to_pascal_case(), MeshKit.at(at), parent) as MeshInstance3D


## The node that keeps water, mirror and spray of one place together. `p`: middle on the ground, `level_y`: main surface.
func _fountain_node(node_name: String, p: Vector3, parent: Node, radius: float, eye: float) -> Fountain:
	var f := _add(Fountain.new(), node_name, MeshKit.at(p), parent) as Fountain
	var probe := ReflectionProbe.new()
	probe.size = Vector3(radius * 2.0 + 2.0, eye * 2.0 + 4.0, radius * 2.0 + 2.0)
	probe.blend_distance = 0.0
	probe.max_distance = 900.0
	probe.reflection_mask = MIRROR_LAYER
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	f.probe = _add(probe, "Mirror", MeshKit.at(Vector3.UP * eye), f) as ReflectionProbe
	return f


## `count` jets thrown from `nozzle` (radius, height) with `speed` (outwards, up) in metres per second until they reach
## the height `floor_y`. Adds the water in the air and the spray. Returns how far from the middle they land.
func _jets(f: Fountain, key: String, count: int, turn: float, nozzle: Vector2, speed: Vector2, floor_y: float, wide: float) -> float:
	var drop := nozzle.y - floor_y
	var flight := (speed.y + sqrt(speed.y * speed.y + 19.62 * drop)) / 9.81
	const PARTS := 26
	const SIDES := 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in count:
		var out := _polar(turn + j * 360.0 / count, 1.0, 0.0)
		var across := Vector3.UP.cross(out).normalized()
		var first := j * (PARTS + 1) * (SIDES + 1)
		for i in PARTS + 1:
			var u := float(i) / PARTS
			var t := flight * u
			var middle := out * (nozzle.x + speed.x * t) + Vector3.UP * (nozzle.y + speed.y * t - 4.905 * t * t - 0.01 * u)
			var way := (out * speed.x + Vector3.UP * (speed.y - 9.81 * t)).normalized()
			var up := way.cross(across).normalized()
			var r := lerpf(0.021, 0.036, u) * wide
			for s in SIDES + 1:
				var a := TAU * s / SIDES
				var n := across * cos(a) + up * sin(a)
				tool.set_normal(n)
				tool.set_uv(Vector2(float(s) / SIDES, t))
				tool.set_uv2(Vector2(u, j))
				tool.add_vertex(middle + n * r)
		for i in PARTS:
			for s in SIDES:
				var a := first + i * (SIDES + 1) + s
				for k: int in [a, a + SIDES + 1, a + 1, a + 1, a + SIDES + 1, a + SIDES + 2]:
					tool.add_index(k)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/water_jet.gdshader")
	m.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))
	m.set_shader_parameter("thickness", wide)
	m.render_priority = 1  # In front of the surface they fall into.
	_store(key + "_jet", m)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.set_surface_override_material(0, mats[key + "_jet"])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.extra_cull_margin = 0.2
	_add(node, "Jets", Transform3D.IDENTITY, f)
	var spray := GPUParticles3D.new()
	spray.amount = count * 80
	spray.lifetime = 0.85
	spray.preprocess = 1.0
	spray.randomness = 0.3
	spray.local_coords = true
	spray.fixed_fps = 60
	var reach := nozzle.x + speed.x * flight
	spray.visibility_aabb = AABB(Vector3(-reach - 1.0, -0.5, -reach - 1.0), Vector3(reach * 2.0 + 2.0, nozzle.y - floor_y + 2.0, reach * 2.0 + 2.0))
	var process := ShaderMaterial.new()
	process.shader = load("res://assets/shaders/water_drops.gdshader")
	for it: Array in [["jets", float(count)], ["jet_turn", deg_to_rad(turn)], ["nozzle", Vector2(nozzle.x, drop)], ["throw_speed", speed], ["flight", flight]]:
		process.set_shader_parameter(it[0], it[1])
	spray.process_material = process
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var drop_look := ShaderMaterial.new()
	drop_look.shader = load("res://assets/shaders/water_drop.gdshader")
	drop_look.render_priority = 2
	card.material = drop_look
	spray.draw_pass_1 = card
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	f.spray = _add(spray, "Spray", MeshKit.at(Vector3.UP * floor_y), f) as GPUParticles3D
	return reach


func _fountain(p: Vector3) -> void:
	const TOP := 0.5
	kit.lathe("trim", MeshKit.at(p), [Vector2(2.7, 0), Vector2(2.7, 0.5), Vector2(2.8, 0.62), Vector2(2.35, 0.62), Vector2(2.3, 0.02)], 40)
	kit.lathe("basin", MeshKit.at(p + Vector3.UP * 0.03), [Vector2(2.34, 0), Vector2(0, 0)], 40)
	kit.lathe("trim", MeshKit.at(p), [Vector2(0.72, 0.02), Vector2(0.7, 0.3), Vector2(0.6, 0.6), Vector2(0.28, 0.85), Vector2(0.24, 1.6), Vector2(0.5, 1.85), Vector2(1.35, 2.1), Vector2(1.45, 2.22), Vector2(1.3, 2.2), Vector2(0.4, 2.05), Vector2(0.18, 2.2), Vector2(0.16, 2.8), Vector2(0.62, 3.05), Vector2(0.68, 3.14), Vector2(0.2, 3.06)], 32)
	var f := _fountain_node("Fountain", p, level, 2.4, 5.0)
	var reach := _jets(f, "street", 8, 22.5, Vector2(1.42, 2.2), Vector2(0.71, 0.0), TOP, 1.25)
	f.surfaces.append(_water(f, "water_street", Vector3.UP * TOP, 2.32, {jets = 8.0, jet_reach = reach, column = 0.65, chop = 0.14}))
	f.surfaces.append(_water(f, "water_bowl", Vector3.UP * 2.185, 1.34, {column = 0.2, swell = 0.003, chop = 0.12}))
	kit.sphere("vessel", p + Vector3.UP * 3.5, 0.3, 16)
	kit.lathe("gold", MeshKit.at(p + Vector3.UP * 3.1), [Vector2(0.26, 0), Vector2(0.16, 0.16)], 16)
	for i in 8:
		var turn := MeshKit.at(p, Vector3(0, i * 45.0, 0))
		_face(kit, turn * MeshKit.at(Vector3(0, 1.75, 0.52), Vector3(-4, 0, 0)), 1.7, 0.0, 10)
		var lip := turn * MeshKit.at(Vector3.ZERO, Vector3(0, 22.5, 0))  # Spout the water leaves from.
		kit.tube("gold", [lip * Vector3(0, 2.165, 1.24), lip * Vector3(0, 2.18, 1.42)], 0.045, 10)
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
