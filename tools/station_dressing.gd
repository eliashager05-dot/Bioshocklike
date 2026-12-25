class_name StationDressing
extends LevelBuilder
## Everything in the weather station that people used, hung up or left behind. Lights and gameplay stay in build_station.

const INK := Color(0.12, 0.06, 0.03)
const GILT := Color(0.95, 0.76, 0.45)


func _dressing_materials() -> void:
	_plain("card", Color(0.56, 0.48, 0.34), 0.9)
	_plain("photo", Color(0.2, 0.15, 0.1), 0.45)
	_plain("photo_light", Color(0.5, 0.42, 0.31), 0.5)
	_plain("warning", Color(0.42, 0.05, 0.035), 0.7)
	_plain("sea_blue", Color(0.06, 0.11, 0.16), 0.7)
	_plain("tile_green", Color(0.03, 0.11, 0.075), 0.12)
	_tinted("fine_wood", "wood", Color(1.5, 0.75, 0.48))


func _circle(xf: Transform3D, r: float, mat: String, depth := 0.01) -> void:
	kit.cylinder(mat, xf * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), r, depth, 24)


## Things on a wall take a transform facing +Z.
func _frame(xf: Transform3D, w: float, h: float, art: String, title := "") -> void:
	kit.box("fine_wood", xf * MeshKit.at(Vector3(0, 0, 0.012)), Vector3(w + 0.05, h + 0.05, 0.024))
	_picture_frame(xf, w, h, "fine_wood", 0.065, 0.062)
	if art in ["map", "chart", "note"]:
		kit.box("card", xf * MeshKit.at(Vector3(0, 0, 0.046)), Vector3(w, h, 0.006))
	else:
		_art(xf * MeshKit.at(Vector3(0, 0, 0.03)), w, h, art)
	match art:
		"map":
			for i in 9:  # Contour lines around the summit.
				var ring := PackedVector3Array()
				for j in 25:
					var a := TAU * j / 24.0
					var r := (0.05 + i * 0.045) * (1.0 + 0.18 * sin(a * 3.0 + i * 0.4) + 0.09 * cos(a * 5.0))
					ring.append(xf * Vector3(clampf(sin(a) * r * 1.35, -0.47, 0.47) * w, clampf(cos(a) * r, -0.45, 0.45) * h, 0.052))
				kit.tube("photo", ring, 0.0045, 3)
			for i in 8:
				kit.sphere("warning" if i else "brass", xf * Vector3(sin(i * 2.3) * w * 0.36, cos(i * 1.7) * h * 0.34, 0.07), 0.014, 6)
			kit.tube("warning", [xf * Vector3(sin(2.3) * w * 0.36, cos(1.7) * h * 0.34, 0.066), xf * Vector3(0, h * 0.04, 0.066), xf * Vector3(sin(4.6) * w * 0.36, cos(3.4) * h * 0.34, 0.066)],  0.007, 4)
		"chart":
			for i in 7:
				kit.box("photo", xf * MeshKit.at(Vector3(0, (i / 6.0 - 0.5) * h * 0.8, 0.051)), Vector3(w * 0.88, 0.002, 0.002))
			var line := PackedVector3Array()
			for i in 25:  # The pressure falls every year, a little earlier.
				var t := i / 24.0
				line.append(xf * Vector3((t - 0.5) * w * 0.88, h * (0.24 - 0.42 * t * t + 0.07 * sin(t * 31.0)), 0.054))
			kit.tube("warning", line, 0.008, 4)
	if title:
		var label := _sign(title, xf * MeshKit.at(Vector3(0, -h * 0.5 - 0.1, 0.03)), 0.05, GILT)
		label.visibility_range_end = 12.0


func _placard(xf: Transform3D, w: float, h: float, head: String, body: String, ground := "card", ink := INK) -> void:
	kit.box("iron", xf * MeshKit.at(Vector3(0, 0, 0.008)), Vector3(w + 0.03, h + 0.03, 0.016), 0.004)
	kit.box(ground, xf * MeshKit.at(Vector3(0, 0, 0.018)), Vector3(w, h, 0.006))
	for part: Array in [[head, 0.27, 0.13], [body, -0.12, 0.08]]:
		var label := _sign(part[0], xf * MeshKit.at(Vector3(0, h * part[1], 0.023)), w * part[2], ink, null, w * 0.9)
		label.visibility_range_end = 18.0
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.sphere("brass", xf * Vector3(x * w * 0.47, y * h * 0.46, 0.02), 0.008, 6)


func _gauge(xf: Transform3D, r: float, hand: float, mount := "fine_wood") -> void:
	_circle(xf * MeshKit.at(Vector3(0, 0, 0.02)), r * 1.35, mount, 0.04)
	kit.torus("brass", xf * MeshKit.at(Vector3(0, 0, 0.05), Vector3(90, 0, 0)), r, r * 0.13, 28, 6)
	_circle(xf * MeshKit.at(Vector3(0, 0, 0.045)), r * 0.97, "dial", 0.012)
	for i in 11:
		kit.box("black", xf * MeshKit.at(Vector3(0, 0, 0.053), Vector3(0, 0, -135 + i * 27.0)) * MeshKit.at(Vector3(0, r * 0.76, 0)), Vector3(0.006, r * 0.16, 0.002))
	kit.box("warning", xf * MeshKit.at(Vector3(0, 0, 0.056), Vector3(0, 0, hand)) * MeshKit.at(Vector3(0, r * 0.3, 0)), Vector3(0.008, r * 0.8, 0.002))
	kit.sphere("brass", xf * Vector3(0, 0, 0.056), r * 0.09, 8)


func _radiator(xf: Transform3D, ribs: int) -> void:
	for i in ribs:
		var x := (i - (ribs - 1) * 0.5) * 0.11
		kit.box("iron", xf * MeshKit.at(Vector3(x, 0.42, 0.11)), Vector3(0.075, 0.66, 0.16), 0.03)
	for y: float in [0.16, 0.68]:
		kit.tube("iron", [xf * Vector3(-ribs * 0.055, y, 0.11), xf * Vector3(ribs * 0.055 + 0.16, y, 0.11)], 0.028, 8)
	kit.tube("iron", [xf * Vector3(ribs * 0.055 + 0.16, 0.0, 0.11), xf * Vector3(ribs * 0.055 + 0.16, 0.72, 0.11)], 0.024, 8)
	kit.solid("metal", xf * MeshKit.at(Vector3(0, 0.4, 0.11)), Vector3(ribs * 0.11, 0.8, 0.2))


func _armchair(xf: Transform3D) -> void:
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.36, 0.02)), Vector3(0.62, 0.22, 0.62), 0.07)
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.74, -0.33), Vector3(-10, 0, 0)), Vector3(0.74, 0.86, 0.18), 0.08)
	for s: float in [-1.0, 1.0]:
		kit.box("leather", xf * MeshKit.at(Vector3(s * 0.38, 0.4, 0.0)), Vector3(0.17, 0.46, 0.72), 0.07)
		kit.cylinder("leather", xf * MeshKit.at(Vector3(s * 0.39, 0.62, 0.02), Vector3(90, 0, 0)), 0.1, 0.72, 14, 0.03)
		kit.box("leather", xf * MeshKit.at(Vector3(s * 0.36, 0.94, -0.27), Vector3(-10, 0, 0)), Vector3(0.11, 0.42, 0.2), 0.05)
		for z: float in [-0.3, 0.3]:
			kit.cylinder("fine_wood", xf * MeshKit.at(Vector3(s * 0.36, 0.07, z)), 0.03, 0.14, 8)
	for i in 9:
		kit.sphere("brass", xf * Vector3((i % 3 - 1) * 0.18, 0.66 + 0.17 * (i / 3), -0.215 - 0.03 * (i / 3)), 0.012, 6)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.5, -0.02)), Vector3(0.9, 1.0, 0.8))


func _globe(p: Vector3, r: float) -> void:
	kit.lathe("fine_wood", MeshKit.at(p), [Vector2(r * 0.9, 0), Vector2(r * 0.8, 0.05), Vector2(0.06, 0.1), Vector2(0.05, 0.62 - r * 0.3), Vector2(0.12, 0.66 - r * 0.3)], 18)
	var middle := p + Vector3.UP * (0.68 + r * 0.8)
	kit.sphere("sea_blue", middle, r, 24)
	kit.torus("brass", MeshKit.at(middle, Vector3(0, 0, 67)), r * 1.07, 0.014, 36, 6)
	kit.torus("fine_wood", MeshKit.at(middle), r * 1.16, 0.03, 36, 6)
	for i in 7:  # Continents, roughly where they were.
		var d := Vector3(sin(i * 1.9), cos(i * 2.7) * 0.6, cos(i * 1.9)).normalized()
		kit.cylinder("card", Transform3D(Basis(Quaternion(Vector3.UP, d)), middle + d * (r * 0.97)), r * (0.22 + 0.1 * (i % 3)), r * 0.05, 9)
	kit.solid("wood", MeshKit.at(p + Vector3.UP * 0.6), Vector3(r * 2.0, 1.2, r * 2.0))


func _tall_clock(xf: Transform3D) -> void:
	kit.box("fine_wood", xf * MeshKit.at(Vector3(0, 0.3, 0)), Vector3(0.62, 0.6, 0.4), 0.03)
	kit.box("fine_wood", xf * MeshKit.at(Vector3(0, 1.2, 0)), Vector3(0.46, 1.3, 0.32), 0.02)
	kit.box("black", xf * MeshKit.at(Vector3(0, 1.2, 0.155)), Vector3(0.28, 1.05, 0.02))
	kit.tube("brass", [xf * Vector3(0.03, 1.7, 0.17), xf * Vector3(0.05, 0.92, 0.17)], 0.006, 5)
	_circle(xf * MeshKit.at(Vector3(0.05, 0.88, 0.172)), 0.075, "brass", 0.015)
	kit.box("fine_wood", xf * MeshKit.at(Vector3(0, 2.08, 0)), Vector3(0.6, 0.56, 0.4), 0.03)
	_gauge(xf * MeshKit.at(Vector3(0, 2.08, 0.18)), 0.18, 150.0)
	for i in 5:
		var a := deg_to_rad(-60.0 + i * 30.0)
		kit.box("brass", xf * Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 0.17, 2.4 + cos(a) * 0.17, 0.02)), Vector3(0.03, 0.2, 0.03), 0.01)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 1.2, 0)), Vector3(0.62, 2.4, 0.42))


## Glass case with instruments. Front faces +Z.
func _vitrine(xf: Transform3D, w: float, seed_value: int) -> void:
	kit.block("fine_wood", xf * MeshKit.at(Vector3(0, 0.42, 0)), Vector3(w, 0.84, 0.5), "wood", 0.02)
	for i in int(w / 0.5):
		var x := (i + 0.5) * w / int(w / 0.5) - w * 0.5
		kit.box("fine_wood", xf * MeshKit.at(Vector3(x, 0.44, 0.255)), Vector3(w / int(w / 0.5) - 0.07, 0.62, 0.02), 0.01)
		kit.sphere("brass", xf * Vector3(x, 0.52, 0.275), 0.014, 8)
	kit.box("cloth_red", xf * MeshKit.at(Vector3(0, 0.85, 0)), Vector3(w - 0.06, 0.012, 0.44))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box("brass", xf * MeshKit.at(Vector3(x * (w * 0.5 - 0.012), 1.03, z * 0.238)), Vector3(0.02, 0.36, 0.02))
	for z: float in [-1.0, 1.0]:
		kit.box("glass", xf * MeshKit.at(Vector3(0, 1.03, z * 0.24)), Vector3(w, 0.36, 0.006))
		kit.box("brass", xf * MeshKit.at(Vector3(0, 1.21, z * 0.238)), Vector3(w, 0.02, 0.02))
	kit.box("glass", xf * MeshKit.at(Vector3(0, 1.215, 0)), Vector3(w, 0.006, 0.48))
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 1.02, 0)), Vector3(w, 0.4, 0.5))
	for i in int(w / 0.42):
		var p := xf * MeshKit.at(Vector3((i + 0.5) * 0.42 - w * 0.5, 0.857, 0.02))
		match (i * 3 + seed_value) % 4:
			0:  # Wind cups.
				kit.lathe("brass", p, [Vector2(0.07, 0), Vector2(0.06, 0.02), Vector2(0.008, 0.03), Vector2(0.008, 0.2)], 14)
				for k in 4:
					var tip := Vector3(sin(k * PI * 0.5), 0, cos(k * PI * 0.5)) * 0.09 + Vector3.UP * 0.2
					kit.tube("brass", [p * Vector3(0, 0.2, 0), p * tip], 0.004, 4)
					kit.sphere("brass", p * tip, 0.024, 8)
			1:  # Drum with a pen.
				kit.box("fine_wood", p * MeshKit.at(Vector3(0, 0.02, 0)), Vector3(0.3, 0.04, 0.2), 0.008)
				kit.cylinder("dial", p * MeshKit.at(Vector3(-0.05, 0.12, 0)), 0.055, 0.15, 18)
				kit.tube("brass", [p * Vector3(0.11, 0.04, 0), p * Vector3(0.11, 0.17, 0.02), p * Vector3(0.0, 0.13, 0.05)], 0.004, 4)
			2:  # Sextant.
				kit.torus("brass", p * MeshKit.at(Vector3(0, 0.09, 0), Vector3(70, 0, 0)), 0.09, 0.01, 24, 5)
				for k in 3:
					kit.box("brass", p * MeshKit.at(Vector3(0, 0.09, 0), Vector3(70, 0, 0)) * MeshKit.at(Vector3.ZERO, Vector3(0, k * 60.0, 0)), Vector3(0.18, 0.006, 0.012))
			3:  # Rows of thermometers.
				for k in 5:
					kit.box("fine_wood", p * MeshKit.at(Vector3((k - 2) * 0.06, 0.012, 0)), Vector3(0.035, 0.02, 0.26), 0.004)
					kit.tube("glass", [p * Vector3((k - 2) * 0.06, 0.028, -0.11), p * Vector3((k - 2) * 0.06, 0.028, 0.1)], 0.005, 5)
					kit.sphere("warning", p * Vector3((k - 2) * 0.06, 0.028, 0.11), 0.008, 6)


func _filing(xf: Transform3D, columns: int) -> void:
	kit.block("fine_wood", xf * MeshKit.at(Vector3(0, 0.68, 0)), Vector3(columns * 0.5 + 0.08, 1.36, 0.5), "wood", 0.015)
	for x in columns:
		for y in 4:
			var p := Vector3((x - (columns - 1) * 0.5) * 0.5, 0.21 + y * 0.32, 0.25)
			var ajar := 0.14 if (x * 3 + y * 5) % 7 == 0 else 0.0
			kit.box("fine_wood", xf * MeshKit.at(p + Vector3(0, 0, ajar * 0.5)), Vector3(0.45, 0.28, 0.03 + ajar), 0.01)
			kit.box("brass", xf * MeshKit.at(p + Vector3(0, -0.04, ajar + 0.022)), Vector3(0.12, 0.02, 0.02), 0.006)
			kit.box("card", xf * MeshKit.at(p + Vector3(0, 0.06, ajar + 0.017)), Vector3(0.16, 0.06, 0.004))
			if ajar > 0.0:
				kit.box("dial", xf * MeshKit.at(p + Vector3(0.05, 0.16, 0.05), Vector3(8, 0, 6)), Vector3(0.24, 0.18, 0.012))


func _litter(center: Vector3, spread: float, count: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var p := center + Vector3(rng.randf_range(-spread, spread), 0.006 + i * 0.0006, rng.randf_range(-spread, spread))
		kit.box("dial" if i % 3 else "card", MeshKit.at(p, Vector3(0, rng.randf() * 360.0, 0)), Vector3(0.21, 0.002, 0.297))


# --- rooms --------------------------------------------------------------------------------------

func _dress_hall() -> void:
	kit.chunk = "hall_dress"
	var west := func(z: float, y := 0.0) -> Transform3D: return MeshKit.at(Vector3(-7.96, y, z), Vector3(0, 90, 0))
	var east := func(z: float, y := 0.0) -> Transform3D: return MeshKit.at(Vector3(7.96, y, z), Vector3(0, -90, 0))
	var north := func(x: float, y := 0.0) -> Transform3D: return MeshKit.at(Vector3(x, y, -3.96))
	var south := func(x: float, y := 0.0) -> Transform3D: return MeshKit.at(Vector3(x, y, 11.96), Vector3(0, 180, 0))
	_vitrine(MeshKit.at(Vector3(-7.62, 0, -0.6), Vector3(0, 90, 0)), 2.6, 0)
	_vitrine(MeshKit.at(Vector3(-7.62, 0, 2.1), Vector3(0, 90, 0)), 2.1, 2)
	_filing(MeshKit.at(Vector3(-6.0, 0, -3.62)), 4)
	_tall_clock(MeshKit.at(Vector3(-3.3, 0, 11.7), Vector3(0, 180, 0)))
	_radiator(south.call(-5.5), 14)
	_radiator(south.call(4.85), 14)
	_radiator(east.call(0.8), 10)
	_armchair(MeshKit.at(Vector3(-6.95, 0, 9.0), Vector3(0, 70, 0)))
	kit.lathe("fine_wood", MeshKit.at(Vector3(-7.2, 0, 10.0)), [Vector2(0.22, 0), Vector2(0.18, 0.04), Vector2(0.03, 0.08), Vector2(0.03, 0.54), Vector2(0.3, 0.57), Vector2(0.3, 0.6), Vector2(0, 0.6)], 20)
	kit.lathe("dial", MeshKit.at(Vector3(-7.15, 0.6, 10.05)), [Vector2(0.075, 0), Vector2(0.08, 0.008), Vector2(0.028, 0.01), Vector2(0.042, 0.06)], 16)
	kit.box("carpet", MeshKit.at(Vector3(-6.7, 0.008, 9.4)), Vector3(1.9, 0.012, 2.4))
	_globe(Vector3(5.1, 0, -3.4), 0.3)
	# A wind rose of brass in the floor around the machine.
	for r: float in [2.45, 3.15]:
		kit.lathe("brass", MeshKit.at(Vector3(0, 0.006, 4)), [Vector2(r + 0.035, 0), Vector2(r - 0.035, 0)], 64)
	for i in 32:
		var a := TAU * i / 32.0
		var d := Vector3(sin(a), 0, cos(a))
		var length := 0.66 if i % 4 == 0 else 0.3 if i % 2 == 0 else 0.14
		kit.box("brass", Transform3D(Basis(Vector3.UP, a), Vector3(0, 0.007, 4) + d * (3.12 - length * 0.5)), Vector3(0.05 if i % 4 == 0 else 0.025, 0.004, length))
	for i in 8:
		var a := TAU * i / 8.0
		_sign(["S", "SO", "O", "NO", "N", "NW", "W", "SW"][i], Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(sin(a) * 3.42, 0.009, 4 + cos(a) * 3.42)), 0.3, Color(0.75, 0.55, 0.3))
	# A picture rail and a painted band pull the tall plaster walls together.
	for r: Array in [[Vector3(-7.97, 0, 4), 90.0, 16.0], [Vector3(0, 0, -3.97), 0.0, 16.0], [Vector3(7.97, 0, 0.2), -90.0, 8.4], [Vector3(0, 0, 11.97), 180.0, 16.0]]:
		var xf := MeshKit.at(r[0], Vector3(0, r[1], 0))
		for y: float in ([3.06, 7.1] if r[1] < 170.0 else [7.1]):
			kit.box("fine_wood", xf * MeshKit.at(Vector3(0, y, 0.02)), Vector3(r[2], 0.09, 0.05), 0.012)
			kit.box("tile_green", xf * MeshKit.at(Vector3(0, y + 0.26, 0.002)), Vector3(r[2], 0.4, 0.006))
			for i in int(r[2] / 0.4):
				var at := xf * MeshKit.at(Vector3((i + 0.5) * 0.4 - r[2] * 0.5, y + 0.26, 0.008), Vector3(0, 0, 45))
				kit.box("brass", at, Vector3(0.15, 0.15, 0.004))
				kit.box("warning", at, Vector3(0.09, 0.09, 0.008))
	kit.chunk = "hall_fine_walls"
	_frame(west.call(8.1, 1.95), 1.7, 1.1, "map", "Kaltenhorn, 2318 m")
	for i in 5:
		_gauge(west.call(-2.9 + i * 0.62, 1.95 + 0.12 * (i % 2)), 0.17, -80.0 + i * 37.0)
	_frame(west.call(1.4, 2.0), 1.1, 0.75, "chart", "Luftdruck 1921 bis 1931")
	_frame(west.call(2.6, 2.05), 0.45, 0.6, "colleague")
	_frame(north.call(-6.6, 2.05), 0.95, 0.65, "crew_0", "Besatzung 1910")
	_frame(north.call(-5.4, 2.05), 0.95, 0.65, "crew_1", "Besatzung 1920")
	_frame(north.call(5.4, 2.05), 0.95, 0.65, "crew_2", "Besatzung 1930")
	_frame(north.call(6.7, 2.05), 0.75, 0.55, "station_front")
	_placard(north.call(3.1, 2.15), 0.62, 0.8, "NORDSCHLEUSE", "Nur mit Dampf.\nNur zu zweit.", "warning", Color(0.95, 0.85, 0.65))
	_placard(east.call(1.6, 2.0), 0.7, 0.95, "DIENSTPLAN", "Mo  Marenholt\nDi  Bruno\nMi  Marenholt\nDo  Bruno\nFr  die Familie")
	_frame(east.call(0.4, 1.95), 0.9, 0.7, "south", "Blick nach Süden")
	_frame(south.call(-7.2, 2.0), 0.8, 1.0, "chart")
	_frame(south.call(2.4, 2.1), 0.7, 0.9, "founder", "Der Stifter")
	for s: Array in [[Vector3(1.9, 0, 9.6), 0.8, 9, 3], [Vector3(-4.6, 0, -2.6), 0.7, 11, 4], [Vector3(4.6, 0, 1.2), 0.9, 8, 5]]:
		_litter(s[0], s[1], s[2], s[3])
	_model_airship(MeshKit.at(Vector3(3.7, 6.2, 7.6), Vector3(0, 34, 4)), 2.6)
	# On the gallery: rolled charts, boxes, a second chair.
	kit.chunk = "gallery_dress"
	_filing(MeshKit.at(Vector3(-7.7, 4, 4.6), Vector3(0, 90, 0)), 3)
	_armchair(MeshKit.at(Vector3(-6.9, 4, 0.6), Vector3(0, 60, 0)))
	kit.box("carpet", MeshKit.at(Vector3(-6.75, 4.008, 9.0)), Vector3(1.8, 0.012, 3.6))
	_frame(MeshKit.at(Vector3(-2.2, 5.9, -3.96)), 1.3, 0.9, "map", "Was darüber ist")
	_frame(MeshKit.at(Vector3(2.2, 5.9, -3.96)), 1.3, 0.9, "chart", "Schwere über dem Gipfel")
	var roll := RandomNumberGenerator.new()
	roll.seed = 14
	for i in 9:
		var p := Vector3(-7.7 + roll.randf() * 0.25, 4, 3.3 + roll.randf() * 0.3)
		kit.tube("dial", [p, p + Vector3(roll.randf_range(-0.15, 0.1), roll.randf_range(0.8, 1.15), roll.randf_range(-0.12, 0.12))], 0.028, 8)
	kit.lathe("leather", MeshKit.at(Vector3(-7.6, 4, 3.45)), [Vector2(0.24, 0), Vector2(0.26, 0.5)], 18)


## What somebody up here kept seeing over the clouds, built from memory.
func _model_airship(xf: Transform3D, length: float) -> void:
	kit.chunk = "airship_model"
	var r := length * 0.14
	var profile := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		profile.append(Vector2(r * pow(sin(PI * clampf(t * 0.96 + 0.02, 0.0, 1.0)), 0.6), (t - 0.5) * length))
	var along := xf * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0))
	kit.lathe("card", along, profile, 20)
	for i in 5:
		var t := 0.16 + i * 0.17
		kit.torus("brass", along * MeshKit.at(Vector3(0, (t - 0.5) * length, 0)), r * pow(sin(PI * t), 0.6) * 1.01, 0.012, 24, 5)
	for i in 4:
		kit.box("cloth_red", xf * MeshKit.at(Vector3.ZERO, Vector3(0, 0, i * 90.0)) * MeshKit.at(Vector3(0, r * 0.75, -length * 0.42)), Vector3(0.015, r * 1.0, length * 0.13), 0.005)
	kit.box("fine_wood", xf * MeshKit.at(Vector3(0, -r * 1.25, 0.1)), Vector3(r * 0.5, r * 0.36, length * 0.3), 0.02)
	for z: float in [-0.3, 0.3]:
		kit.tube("iron", [xf * Vector3(0, r, z * length), Vector3((xf * Vector3(0, r, z * length)).x, 7.7, (xf * Vector3(0, r, z * length)).z)], 0.006, 4)


func _dress_study() -> void:
	kit.chunk = "study_dress"
	kit.box("carpet", MeshKit.at(Vector3(-12, 0.027, 6)), Vector3(2.7, 0.004, 3.7))
	# Tiled stove, the only thing up here that was ever warm.
	var stove := Vector3(-8.95, 0, 4.35)
	kit.block("tile_green", MeshKit.at(stove + Vector3(0, 0.55, 0)), Vector3(0.84, 1.1, 0.9), "stone", 0.03)
	kit.block("tile_green", MeshKit.at(stove + Vector3(0.04, 1.55, 0)), Vector3(0.7, 0.95, 0.74), "stone", 0.03)
	for y: float in [0.05, 1.1, 2.02]:
		kit.box("tile_green", MeshKit.at(stove + Vector3(0.0, y, 0)), Vector3(0.94, 0.09, 1.0), 0.03)
	for i in 9:
		kit.box("tile_green", MeshKit.at(stove + Vector3(-0.425, 0.25 + 0.27 * (i / 3), (i % 3 - 1) * 0.28)), Vector3(0.03, 0.23, 0.24), 0.012)
	for i in 6:
		kit.box("tile_green", MeshKit.at(stove + Vector3(-0.32, 1.35 + 0.36 * (i / 2), (i % 2 - 0.5) * 0.34)), Vector3(0.03, 0.31, 0.29), 0.012)
	kit.box("iron", MeshKit.at(stove + Vector3(-0.45, 0.28, 0)), Vector3(0.03, 0.3, 0.34), 0.01)
	kit.tube("iron", [stove + Vector3(0.1, 2.05, 0), stove + Vector3(0.1, 3.0, 0), stove + Vector3(0.5, 3.1, 0)], 0.09, 12)
	for i in 7:
		kit.cylinder("wood", MeshKit.at(Vector3(-8.95 + 0.0, 0.08 + 0.13 * (i / 3), 3.45 + (i % 3) * 0.15 + 0.07 * (i / 3)), Vector3(0, 0, 90)), 0.065, 0.42, 9)
	_globe(Vector3(-14.3, 0, 3.0), 0.34)
	_armchair(MeshKit.at(Vector3(-14.3, 0, 5.9), Vector3(0, 80, 0)))
	kit.chunk = "study_fine_walls"
	_frame(MeshKit.at(Vector3(-14.97, 1.95, 6.0), Vector3(0, 90, 0)), 1.35, 0.95, "valley", "Das Kaltenhorn, bevor es brummte")
	_frame(MeshKit.at(Vector3(-10.6, 1.9, 2.03)), 0.8, 1.0, "map")
	_frame(MeshKit.at(Vector3(-9.55, 2.0, 2.03)), 0.5, 0.65, "jonas", "Nr. 7")
	_frame(MeshKit.at(Vector3(-8.53, 1.95, 7.9), Vector3(0, -90, 0)), 1.0, 0.75, "chart", "Besuche, nach Gewicht")
	_frame(MeshKit.at(Vector3(-8.53, 2.0, 9.1), Vector3(0, -90, 0)), 0.55, 0.7, "crew_3")
	for w: float in [3.6, 7.3]:  # Heavy curtains, half drawn.
		kit.tube("brass", [Vector3(-14.86, 3.08, w - 0.35), Vector3(-14.86, 3.08, w + 1.45)], 0.022, 8)
		for side in 2:
			for i in 5:
				var z := w - 0.26 + i * 0.09 if side == 0 else w + 1.36 - i * 0.09
				kit.cylinder("cloth_red", MeshKit.at(Vector3(-14.86 + 0.025 * (i % 2), 1.75, z)), 0.055, 2.6, 8)
	_litter(Vector3(-11.4, 0.03, 8.9), 0.6, 7, 9)
	_litter(Vector3(-13.6, 0.0, 4.0), 0.7, 8, 10)
	# Open books and an inkwell on the desk.
	for b: Array in [[Vector3(-12.75, 0.79, 7.12), 20.0, "book_a"], [Vector3(-11.6, 0.79, 7.15), -14.0, "book_c"]]:
		var xf := MeshKit.at(b[0], Vector3(0, b[1], 0))
		kit.box(b[2], xf * MeshKit.at(Vector3(0, 0.006, 0)), Vector3(0.36, 0.012, 0.26), 0.003)
		for s: float in [-1.0, 1.0]:
			kit.box("dial", xf * MeshKit.at(Vector3(s * 0.086, 0.022, 0), Vector3(0, 0, s * -5.0)), Vector3(0.165, 0.018, 0.24), 0.004)
	kit.lathe("glass", MeshKit.at(Vector3(-12.2, 0.785, 7.12)), [Vector2(0.03, 0), Vector2(0.032, 0.03), Vector2(0.014, 0.045)], 12)


func _dress_machine_room() -> void:
	kit.chunk = "machine_dress"
	# Lockers for two people who took turns.
	for i in 3:
		var p := Vector3(8.72, 0.95, 0.05 + i * 0.52)
		kit.block("iron", MeshKit.at(p), Vector3(0.42, 1.9, 0.5), "metal", 0.012)
		kit.box("tile_green", MeshKit.at(p + Vector3(0.215, 0, 0)), Vector3(0.015, 1.8, 0.44), 0.004)
		for y in 4:
			kit.box("black", MeshKit.at(p + Vector3(0.225, 0.62 + y * 0.045, 0)), Vector3(0.006, 0.014, 0.22))
		kit.box("brass", MeshKit.at(p + Vector3(0.23, 0.05, 0.14)), Vector3(0.03, 0.12, 0.03), 0.008)
		_sign(["BRUNO", "MARENHOLT", "NR. 7"][i], MeshKit.at(p + Vector3(0.226, 0.42, 0), Vector3(0, 90, 0)), 0.05, GILT)
	# Cable trays and a pipe loop under the ceiling.
	for i in 5:
		var z := -2.2 + i * 0.07
		kit.tube("black" if i % 2 else "cloth_red", [Vector3(15.8, 2.6, -0.9 + i * 0.4), Vector3(15.8, 3.9, -0.9 + i * 0.4), Vector3(14.6, 3.95 - 0.015 * i, z), Vector3(11.0, 3.93 - 0.02 * i, z), Vector3(8.6, 3.95, z)], 0.022, 6)
	for x: float in [9.4, 11.2, 13.0, 14.6]:
		kit.box("iron", MeshKit.at(Vector3(x, 3.88, -2.06)), Vector3(0.05, 0.05, 0.46))
	kit.tube("brass", [Vector3(16.0, 3.0, 2.2), Vector3(16.0, 3.0, 5.6)], 0.05, 10)
	for z: float in [2.6, 3.6, 4.6]:
		kit.torus("brass", MeshKit.at(Vector3(16.0, 3.0, z), Vector3(90, 0, 0)), 0.06, 0.02, 14, 6)
		_gauge(MeshKit.at(Vector3(15.97, 2.5, z), Vector3(0, -90, 0)), 0.15, -40.0 + z * 26.0, "iron")
		kit.tube("brass", [Vector3(16.0, 3.0, z), Vector3(15.97, 2.66, z)], 0.014, 6)
	kit.chunk = "machine_fine"
	# Tools over the bench, each with its painted outline.
	var board := MeshKit.at(Vector3(10.5, 1.72, -2.97))
	kit.box("fine_wood", board * MeshKit.at(Vector3(0, 0, 0.02)), Vector3(1.7, 0.95, 0.04), 0.008)
	for i in 9:
		var x := -0.7 + i * 0.175
		var h := 0.34 + 0.16 * absf(sin(i * 1.7))
		kit.box("black", board * MeshKit.at(Vector3(x, 0.3 - h * 0.5, 0.042)), Vector3(0.075, h + 0.04, 0.003))
		if i == 5:
			continue  # Somebody took the wrench.
		kit.box("wood" if i % 2 else "iron", board * MeshKit.at(Vector3(x, 0.3 - h * 0.7, 0.06)), Vector3(0.032, h * 0.55, 0.026), 0.008)
		kit.box("iron", board * MeshKit.at(Vector3(x, 0.3 - h * 0.18, 0.06)), Vector3(0.075 if i % 3 == 0 else 0.022, h * 0.36, 0.02), 0.006)
	# Pictures by the bed.
	for i in 5:
		var xf := MeshKit.at(Vector3(13.75 + i * 0.3, 1.15 + 0.16 * (i % 2), -2.965), Vector3(0, 0, -5 + i * 3.0))
		kit.box("dial", xf, Vector3(0.2, 0.15, 0.004))
		kit.box("photo", xf * MeshKit.at(Vector3(0, 0.008, 0.003)), Vector3(0.18, 0.115, 0.002))
	_placard(MeshKit.at(Vector3(12.9, 1.95, -2.97)), 0.6, 0.8, "SCHLAFEN VERBOTEN", "Nummern träumen, und dann schwebt alles.", "warning", Color(0.95, 0.85, 0.65))
	_placard(MeshKit.at(Vector3(8.53, 1.9, 5.0), Vector3(0, 90, 0)), 0.55, 0.75, "KESSEL II", "Druck halten.\nNicht nachdenken.")
	_litter(Vector3(12.6, 0, -1.2), 0.9, 6, 21)


func _dress_pump_house() -> void:
	kit.chunk = "pump_dress"
	for i in 3:
		var y := 3.6 - i * 0.24
		kit.tube("brass" if i == 1 else "iron", [Vector3(16.9, y, 8.0), Vector3(16.9, y, 19.9), Vector3(14.6, y, 20.0)], 0.07 - 0.012 * i, 10)
	for z: float in [10.8, 13.4, 16.4, 19.2]:
		kit.box("iron", MeshKit.at(Vector3(16.92, 3.36, z)), Vector3(0.24, 0.8, 0.07), 0.01)
	for z: float in [12.0, 15.2]:
		kit.tube("brass", [Vector3(16.9, 3.36, z), Vector3(16.85, 2.0, z)], 0.035, 8)
		kit.torus("cloth_red", MeshKit.at(Vector3(16.72, 1.9, z), Vector3(0, 0, 90)), 0.17, 0.022, 24, 6)
		for k in 3:
			kit.box("brass", MeshKit.at(Vector3(16.72, 1.9, z), Vector3(k * 60.0, 0, 0)), Vector3(0.014, 0.33, 0.022))
		_gauge(MeshKit.at(Vector3(16.98, 2.5, z + 0.5), Vector3(0, -90, 0)), 0.14, 60.0 - z * 9.0, "iron")
	for p: Vector3 in [Vector3(16.6, 0, 19.7), Vector3(15.95, 0, 19.8), Vector3(8.95, 0, 19.7)]:
		kit.lathe("wood", MeshKit.at(p), [Vector2(0.26, 0), Vector2(0.33, 0.22), Vector2(0.35, 0.45), Vector2(0.33, 0.68), Vector2(0.26, 0.9), Vector2(0, 0.88)], 18)
		for y: float in [0.16, 0.34, 0.56, 0.74]:
			kit.torus("iron", MeshKit.at(p + Vector3.UP * y), 0.325 if y < 0.2 or y > 0.7 else 0.348, 0.012, 20, 5)
		kit.solid("wood", MeshKit.at(p + Vector3.UP * 0.45), Vector3(0.6, 0.9, 0.6))
	# Chain hoist over the basin.
	kit.box("iron", MeshKit.at(Vector3(12.4, 4.62, 13.65)), Vector3(0.2, 0.34, 0.4), 0.03)
	for i in 14:
		kit.torus("iron", MeshKit.at(Vector3(12.4, 4.4 - i * 0.1, 13.65), Vector3(90, 90.0 * (i % 2), 0)), 0.036, 0.011, 8, 4)
	kit.tube("iron", [Vector3(12.4, 3.0, 13.65), Vector3(12.4, 2.86, 13.65), Vector3(12.5, 2.76, 13.65), Vector3(12.44, 2.66, 13.65), Vector3(12.33, 2.72, 13.65)], 0.022, 7)
	kit.chunk = "pump_fine"
	_placard(MeshKit.at(Vector3(16.99, 1.9, 13.6), Vector3(0, -90, 0)), 0.9, 1.15, "NICHT TRINKEN", "Das Wasser erinnert sich.", "warning", Color(0.95, 0.85, 0.65))
	_placard(MeshKit.at(Vector3(8.51, 2.0, 17.2), Vector3(0, 90, 0)), 0.8, 1.0, "GEFÄSSE", "Deckel zu.\nEtikett nach vorn.\nNicht zuhören.")
	_litter(Vector3(13.4, 0, 18.6), 0.8, 7, 31)


func _dress_silo(c: Vector3) -> void:
	kit.chunk = "silo_dress"
	var wall := func(deg: float, r: float, y: float) -> Transform3D:
		var a := deg_to_rad(deg)
		return Transform3D(Basis(Vector3.UP, a + PI), c + Vector3(sin(a) * r, y, cos(a) * r))
	for i in 9:  # The name of the place this leads to, one plate per bay.
		_sign("VAELMONTS"[i], wall.call(180.0 + (4 - i) * 11.25, 10.55, 8.2), 1.7, Color(0.85, 0.62, 0.32))
	for deg: float in [33.75, 56.25, 123.75, 146.25, 213.75, 236.25, 303.75, 326.25]:
		var xf: Transform3D = wall.call(deg, 10.93, 1.7)
		kit.box("iron", xf * MeshKit.at(Vector3(0, 0, 0.1)), Vector3(1.5, 1.5, 0.2), 0.02)
		for i in 6:
			_gauge(xf * MeshKit.at(Vector3((i % 3 - 1) * 0.45, 0.4 - 0.45 * (i / 3), 0.19)), 0.13, deg + i * 41.0, "black")
		for i in 7:
			kit.box("brass", xf * MeshKit.at(Vector3((i - 3) * 0.19, -0.5, 0.23), Vector3(-30 + (i * 37) % 60, 0, 0)), Vector3(0.03, 0.18, 0.03), 0.008)
		for i in 4:
			var x := (i - 1.5) * 0.16
			kit.tube("black" if i % 2 else "cloth_red", [xf * Vector3(x, 0.75, 0.08), xf * Vector3(x, 2.4, 0.06), xf * Vector3(x * 0.4, 4.4, 0.06)], 0.026, 6)
	for i in 8:  # Slack cables from the ring beam to the nose of the rocket.
		var a := TAU * (i + 0.5) / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		var line := PackedVector3Array()
		for j in 11:
			var t := j / 10.0
			line.append(c + d * lerpf(10.5, 1.5, t) + Vector3.UP * (lerpf(10.4, 5.0, t) - 2.2 * 4.0 * t * (1.0 - t) * 0.5))
		kit.tube("black", line, 0.035, 6)
	for i in 4:
		_placard(wall.call([78.0, 168.75, 191.25, 281.0 + 22.0][i], 10.93, 2.0), 0.9, 1.1, ["ABSTAND", "SCHWEIGEN", "WIEGEN", "GEHEN"][i],
				["Sie fällt nicht. Sie wird erwartet.", "Beim Betanken wird nicht gesprochen.", "Vor dem Einstieg Taschen leeren.", "Nicht laufen. Auch nicht vor sich selbst."][i], "warning" if i % 2 else "card", Color(0.95, 0.85, 0.65) if i % 2 else INK)


## `height` is the terrain function of the station, `clear` the distance to the path.
func _dress_outside(height: Callable, path: Callable) -> void:
	_dress_front()
	kit.chunk = "yard"
	# Firewood under the right window, stacked by someone with time.
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for row in 7:
		for i in 15 - row % 2:
			kit.cylinder("wood", MeshKit.at(Vector3(3.75 + i * 0.165 + 0.08 * (row % 2), -0.05 + row * 0.145, 12.98 + rng.randf_range(-0.04, 0.04)), Vector3(90, 0, rng.randf() * 60.0)), 0.078, 0.55, 8)
	kit.box("snow", MeshKit.at(Vector3(4.9, 1.0, 12.98)), Vector3(2.6, 0.16, 0.62), 0.07)
	kit.solid("wood", MeshKit.at(Vector3(4.9, 0.45, 12.98)), Vector3(2.5, 1.1, 0.6))
	# Sledge against the wall.
	var sledge := MeshKit.at(Vector3(-4.0, 0.75, 12.98), Vector3(78, 0, 0))
	for x: float in [-0.26, 0.26]:
		kit.tube("wood", [sledge * Vector3(x, 0.02, 0.75), sledge * Vector3(x, 0, -0.55), sledge * Vector3(x, 0.12, -0.8), sledge * Vector3(x, 0.3, -0.82)], 0.022, 6)
	for i in 6:
		kit.box("wood", sledge * MeshKit.at(Vector3(0, 0.16, -0.5 + i * 0.22)), Vector3(0.62, 0.02, 0.1), 0.005)
	# Icicles along the porch and the eaves.
	for i in 46:
		var p := Vector3(rng.randf_range(-3.3, 3.3), 3.78, 17.42) if i < 14 else Vector3(rng.randf_range(-8.9, 8.9), 8.12, 13.12)
		var h := rng.randf_range(0.12, 0.55)
		kit.lathe("ice" if mats.has("ice") else "glass", MeshKit.at(p + Vector3.DOWN * h), [Vector2(0.002, 0), Vector2(0.03, h)], 6)
	_placard(MeshKit.at(Vector3(1.75, 1.7, 17.02)), 1.1, 0.55, "KALTENHORN", "Wetterstation, 2318 m\nBesuch nur nach Aufforderung", "tile_green", GILT)
	# Louvred hut for the thermometers and a rain gauge, in the snow beside the path.
	var hut := Vector3(5.4, height.call(5.4, 24.5), 24.5)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.3, 0.3]:
			kit.box("dial", MeshKit.at(hut + Vector3(x, 0.7, z)), Vector3(0.07, 1.6, 0.07))
	for i in 9:
		for s: float in [-1.0, 1.0]:
			kit.box("dial", MeshKit.at(hut + Vector3(0, 1.45 + i * 0.075, s * 0.33), Vector3(s * 32.0, 0, 0)), Vector3(0.88, 0.012, 0.08))
			kit.box("dial", MeshKit.at(hut + Vector3(s * 0.44, 1.45 + i * 0.075, 0), Vector3(0, 0, -s * 32.0)), Vector3(0.08, 0.012, 0.66))
	kit.box("dial", MeshKit.at(hut + Vector3(0, 2.16, 0), Vector3(6, 0, 0)), Vector3(1.1, 0.05, 0.9), 0.01)
	kit.box("snow", MeshKit.at(hut + Vector3(0, 2.26, 0), Vector3(6, 0, 0)), Vector3(1.08, 0.18, 0.88), 0.07)
	kit.solid("wood", MeshKit.at(hut + Vector3.UP * 1.1), Vector3(0.9, 2.2, 0.7))
	# Firs with a load of snow, thinning out towards the house.
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < 46 and tries < 900:
		tries += 1
		var q := Vector2(rng.randf_range(-34.0, 34.0), rng.randf_range(22.0, 80.0))
		var off: float = absf(q.x - path.call(q.y))
		if off < 5.5 or (q.y < 30.0 and absf(q.x) < 19.0 and off < 12.0):
			continue
		if placed.any(func(o: Vector2) -> bool: return o.distance_to(q) < 3.1):
			continue
		placed.append(q)
		kit.chunk = "firs%d" % int(q.y / 16.0)
		_fir(Vector3(q.x, float(height.call(q.x, q.y)) - 0.35, q.y), rng.randf_range(4.2, 9.5), rng)


## Fir with drooping boughs; most of them carry snow on their upper side.
func _fir(p: Vector3, h: float, order: RandomNumberGenerator) -> void:
	for i in int(5 + h * 0.55) * 23:  # The places of all further trees hang on this many draws; they must not move.
		order.randf()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p)
	kit.tube("bark", [p, p + Vector3.UP * h * 0.5, p + Vector3.UP * h * 0.94], h * 0.016, 7)
	var tiers := int(6 + h * 1.15)
	for t in tiers:
		var u := float(t) / tiers
		var y := h * (0.12 + 0.86 * u)
		var r := h * 0.235 * pow(1.0 - u, 0.8) + 0.12
		var turn := rng.randf() * TAU
		var count := 9 if u < 0.7 else 6
		for i in count:
			var a := turn + TAU * (i + rng.randf_range(-0.25, 0.25)) / count
			var d := Vector3(sin(a), 0, cos(a))
			var reach := r * rng.randf_range(0.78, 1.15)
			var root := p + Vector3.UP * (y + r * 0.2)
			var middle := p + d * reach * 0.55 + Vector3.UP * (y + r * 0.1)
			var tip := p + d * reach + Vector3.UP * (y - r * rng.randf_range(0.2, 0.42))
			kit.bough(root, middle, tip, Vector3(d.z, rng.randf_range(-0.3, 0.3), -d.x) * reach * 0.8, rng.randf() < 0.62, (d + Vector3.UP * 0.9).normalized())
	for i in 3:  # The leader.
		var d := Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 0.12
		kit.bough(p + Vector3.UP * h * 0.9, p + Vector3.UP * h * 0.96 + d, p + Vector3.UP * h * 1.03, Vector3(d.z, 0, -d.x) * 3.0, i == 0, (d * 8.0 + Vector3.UP).normalized())
	kit.solid("wood", MeshKit.at(p + Vector3.UP * 1.5), Vector3(0.5, 3.0, 0.5))


## Snow the wind has left at a wall: a long, uneven back that runs out flat on both sides.
func _drift(p: Vector3, wide: float, tall: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(p.x * 31.0 + p.z * 7.0)
	noise.frequency = 0.45
	var at := func(u: float, v: float) -> Vector3:
		var ridge := 0.12 * sin(u * 3.0 + p.x)
		var x := u * wide
		var z := v * (0.75 + wide * 0.22) + noise.get_noise_2d(u * 6.0, 9.0) * 0.12
		var y := tall * pow(maxf(cos(clampf(u, -1.0, 1.0) * PI * 0.5), 0.0), 1.4) * exp(-pow((v - ridge) * 2.0, 2.0))
		y *= 1.0 + noise.get_noise_2d(x * 5.0 + p.x, z * 5.0) * 0.55
		return p + Vector3(x, y - 0.06 - 0.25 * smoothstep(0.75, 1.0, maxf(absf(u), absf(v))), z)
	const N := 22
	var spots: Array[Vector3] = []
	for i in N + 1:
		for j in N + 1:
			spots.append(at.call(i * 2.0 / N - 1.0, j * 2.0 / N - 1.0))
	var normal := func(i: int, j: int) -> Vector3:
		var dx := spots[mini(i + 1, N) * (N + 1) + j] - spots[maxi(i - 1, 0) * (N + 1) + j]
		var dz := spots[i * (N + 1) + mini(j + 1, N)] - spots[i * (N + 1) + maxi(j - 1, 0)]
		return dz.cross(dx).normalized()
	for i in N:
		for j in N:
			var a := i * (N + 1) + j
			var n: Array[Vector3] = [normal.call(i, j), normal.call(i + 1, j), normal.call(i + 1, j + 1), normal.call(i, j + 1)]
			kit.triangle("snow", spots[a], spots[a + N + 1], spots[a + N + 2], n[0], n[1], n[2])
			kit.triangle("snow", spots[a], spots[a + N + 2], spots[a + 1], n[0], n[2], n[3])


## What a mountain mason gives a government building: string courses, a corbelled eave, carved bargeboards, buttresses.
func _dress_front() -> void:
	kit.chunk = "front"
	const STRING: PackedVector2Array = [Vector2(0, 0), Vector2(0.07, 0.03), Vector2(0.08, 0.08), Vector2(0.14, 0.11), Vector2(0.16, 0.16), Vector2(0.16, 0.22), Vector2(0.0, 0.27)]
	var hall := MeshKit.at(Vector3(0, 0, 12.5))
	for y: float in [3.98, 7.62]:
		for part: Vector2 in ([Vector2(-8.5, -3.1), Vector2(3.1, 8.2)] if y < 5.0 else [Vector2(-8.5, 8.5)]):
			if y < 5.0:  # Interrupted by the tall windows.
				for piece: Vector2 in ([Vector2(part.x, -6.75), Vector2(-4.35, part.y)] if part.x < 0.0 else [Vector2(part.x, 3.65), Vector2(6.05, part.y)]):
					kit.moulding("dressed", hall * MeshKit.at(Vector3((piece.x + piece.y) * 0.5, y, 0)), piece.y - piece.x, 0.0, STRING, 11)
			else:
				kit.moulding("dressed", hall * MeshKit.at(Vector3((part.x + part.y) * 0.5, y, 0)), part.y - part.x, 0.0, STRING, 11)
	for s: float in [-1.0, 1.0]:
		# Keystones and little pediments above the tall windows.
		var x := -5.55 if s < 0.0 else 4.85
		kit.extrude("dressed", hall * MeshKit.at(Vector3(x, 6.42, 0.06)), [Vector2(0, 0), Vector2(0.14, 0), Vector2(0.2, 0.5), Vector2(0, 0.5)], 0.3)
		for i in 5:
			for t: float in [-1.0, 1.0]:
				kit.box("dressed", hall * MeshKit.at(Vector3(x + t * (0.34 + i * 0.27), 6.78 - i * i * 0.012, 0.06), Vector3(0, 0, -t * (6.0 + i * 5.0))), Vector3(0.23, 0.42, 0.16), 0.02)
		# Buttresses with sloped caps.
		var bx := -7.65 if s < 0.0 else 7.0
		for step: Array in [[0.0, 2.6, 0.42], [2.6, 5.4, 0.26]]:
			var deep: float = step[2]
			kit.box("stone", hall * MeshKit.at(Vector3(bx, ((step[0] as float) + (step[1] as float)) * 0.5 - 0.15, deep * 0.5)), Vector3(0.72, (step[1] as float) - (step[0] as float) + 0.3, deep), 0.03)
			kit.extrude("dressed", hall * MeshKit.at(Vector3(bx, step[1], 0)), [Vector2(0, 0), Vector2(deep + 0.05, 0), Vector2(deep + 0.05, 0.06), Vector2(0, 0.42)], 0.8)
			kit.extrude("snow", hall * MeshKit.at(Vector3(bx, (step[1] as float) + 0.05, 0)), [Vector2(0, 0.35), Vector2(deep + 0.04, 0.0), Vector2(deep + 0.02, 0.12), Vector2(0, 0.5)], 0.76)
	_bargeboards(Vector3(0, 8.3, 13.12), 9.1, 4.2, 16)
	_bargeboards(Vector3(0, 3.9, 17.42), 3.4, 1.7, 7)
	# Round window with the scale of the weather service in the big gable, a lamp bracket below it.
	var eye := MeshKit.at(Vector3(0, 9.9, 12.52))
	kit.cylinder("black", eye * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 0.8, 0.05, 32)
	kit.torus("dressed", eye * MeshKit.at(Vector3(0, 0, 0.03), Vector3(90, 0, 0)), 0.88, 0.13, 40, 8)
	kit.torus("brass", eye * MeshKit.at(Vector3(0, 0, 0.06), Vector3(90, 0, 0)), 0.5, 0.025, 32, 6)
	for i in 8:
		kit.box("brass", eye * MeshKit.at(Vector3(0, 0, 0.05), Vector3(0, 0, i * 22.5)), Vector3(1.6, 0.03, 0.03))
	for i in 12:
		kit.box("dressed", eye * MeshKit.at(Vector3(0, 0, 0.03), Vector3(0, 0, i * 30.0)) * MeshKit.at(Vector3(0, 1.12, 0)), Vector3(0.44, 0.3, 0.14), 0.02)
	# Corbels under the eaves of hall and porch.
	for i in 27:
		var x := -8.32 + i * 0.64
		if absf(x) > 0.3:
			kit.extrude("dressed", hall * MeshKit.at(Vector3(x, 8.1, 0)), [Vector2(0, -0.26), Vector2(0.1, -0.24), Vector2(0.2, -0.12), Vector2(0.24, 0.0), Vector2(0, 0)], 0.2)
	# Porch: heavy brackets beside the door, a drip mould over it.
	var porch := MeshKit.at(Vector3(0, 0, 17.0))
	for s: float in [-1.0, 1.0]:
		kit.extrude("dressed", porch * MeshKit.at(Vector3(s * 1.05, 2.28, 0)), [Vector2(0, 0), Vector2(0.1, 0.02), Vector2(0.16, 0.16), Vector2(0.32, 0.3), Vector2(0.62, 0.38), Vector2(0.62, 0.5), Vector2(0, 0.5)], 0.22)
		for i in 7:
			kit.box("dressed", MeshKit.at(Vector3(s * 2.86, -0.1 + i * 0.58, 16.86)), Vector3(0.6 if i % 2 else 0.38, 0.54, 0.38), 0.03)
	# Snow blown against the walls.
	for heap: Array in [[Vector3(-6.2, -0.1, 12.9), 2.2, 0.8], [Vector3(-3.2, -0.12, 14.6), 0.7, 0.7], [Vector3(3.25, -0.12, 15.6), 0.6, 0.55], [Vector3(1.9, -0.25, 17.35), 0.7, 0.32], [Vector3(-2.2, -0.25, 17.4), 0.9, 0.42], [Vector3(9.4, -0.3, 20.75), 1.3, 0.7], [Vector3(15.9, -0.3, 20.8), 1.7, 0.9]]:
		var wide: float = heap[1]
		var tall: float = heap[2]
		_drift(heap[0], wide * 1.35, tall * 0.72)
	# Pump house: string course, corbels and a plinth.
	for wall: Array in [[MeshKit.at(Vector3(12.75, 0, 20.5)), 9.5], [Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(17.5, 0, 13.75)), 13.5]]:
		var xf: Transform3D = wall[0]
		var long: float = wall[1]
		kit.moulding("dressed", xf * MeshKit.at(Vector3(0, 4.55, 0)), long, 0.0, STRING, 11)
		for i in int(long / 0.62):
			kit.extrude("dressed", xf * MeshKit.at(Vector3((i + 0.5) * 0.62 - long * 0.5, 5.3, 0)), [Vector2(0, -0.24), Vector2(0.08, -0.22), Vector2(0.17, -0.1), Vector2(0.2, 0.0), Vector2(0, 0)], 0.2)


## Boards along a gable with a sawn edge, rafter ends and a carved king post. `foot` is the middle of the eave line.
func _bargeboards(foot: Vector3, half: float, rise: float, scallops: int) -> void:
	var slope := sqrt(half * half + rise * rise)
	var angle := atan2(rise, half)
	for s: float in [-1.0, 1.0]:
		var run := Transform3D(Basis(Vector3.BACK, -s * angle), foot + Vector3(s * half * 0.5, rise * 0.5, 0))
		kit.box("wood", run * MeshKit.at(Vector3(0, -0.12, 0.02)), Vector3(slope + 0.1, 0.34, 0.07), 0.012)
		kit.box("wood", run * MeshKit.at(Vector3(0, 0.03, 0.07)), Vector3(slope + 0.14, 0.09, 0.09), 0.012)
		for i in scallops:
			var x := ((i + 0.5) / scallops - 0.5) * slope
			kit.cylinder("wood", run * MeshKit.at(Vector3(x, -0.3, 0.02), Vector3(90, 0, 0)), slope / scallops * 0.42, 0.05, 12, 0.008)
			kit.cylinder("brass", run * MeshKit.at(Vector3(x, -0.24, 0.05), Vector3(90, 0, 0)), 0.035, 0.03, 8)
	kit.box("wood", MeshKit.at(foot + Vector3(0, rise - 0.75, 0.06)), Vector3(0.16, 1.5, 0.12), 0.015)
	kit.lathe("wood", MeshKit.at(foot + Vector3(0, rise - 1.78, 0.06)), [Vector2(0.0, 0), Vector2(0.07, 0.08), Vector2(0.03, 0.17), Vector2(0.1, 0.28), Vector2(0.07, 0.34)], 12)
	kit.box("wood", MeshKit.at(foot + Vector3(0, rise * 0.62, 0.03)), Vector3(half * 0.78, 0.14, 0.1), 0.015)
