class_name CityParlours
extends CityHeights
## Furnishing of the rooms along the avenue: mahogany, wallpaper, drapes, lamps, counters. Rooms are 12.6 m wide
## and reach from 9.5 to 18.5 m beside the middle of the street; `side` is -1 (north) or +1 (south).

const ROOM := 6.25
const NEAR := 9.55
const FAR := 18.45


## Panelling, pilasters, beams and lamps for a whole room. `skip` holds back-wall x offsets without a pilaster.
func _parlour(x: float, side: float, skip: Array = []) -> void:
	for s: float in [-1.0, 1.0]:
		var wall := x + s * ROOM
		kit.panelling(Z, wall, -s, minf(side * NEAR, side * FAR), maxf(side * NEAR, side * FAR), [], 1.45, "mahogany")
		kit.cornice(Z, wall, -s, minf(side * NEAR, side * FAR), maxf(side * NEAR, side * FAR), 4.28, "mahogany")
		for i in 4:
			_pilaster(MeshKit.at(Vector3(wall, 0.05, side * (NEAR + 0.25 + i * 2.8)), Vector3(0, -s * 90.0, 0)))
		for i in 3:
			_sconce(MeshKit.at(Vector3(wall, 2.55, side * (NEAR + 1.65 + i * 2.8)), Vector3(0, -s * 90.0, 0)))
	var back := MeshKit.at(Vector3(x, 0.05, side * FAR), Vector3(0, 0.0 if side < 0.0 else 180.0, 0))
	kit.panelling(X, side * FAR, -side, x - ROOM, x + ROOM, [], 1.45, "mahogany")
	kit.cornice(X, side * FAR, -side, x - ROOM, x + ROOM, 4.28, "mahogany")
	for i in 5:
		if i not in skip:
			_pilaster(back * MeshKit.at(Vector3((i - 2) * 3.0, 0, 0)))
	# Coffered ceiling.
	var middle := side * (NEAR + FAR) * 0.5
	kit.box("mahogany", MeshKit.at(Vector3(x, 4.27, middle)), Vector3(ROOM * 2.0, 0.04, FAR - NEAR))
	for i in 5:
		kit.box("mahogany", MeshKit.at(Vector3(x, 4.13, side * (NEAR + 0.25 + i * 2.1))), Vector3(ROOM * 2.0, 0.26, 0.24), 0.03)
	for i in 5:
		kit.box("mahogany", MeshKit.at(Vector3(x + (i - 2) * 3.0, 4.15, middle)), Vector3(0.2, 0.2, FAR - NEAR), 0.03)
		for j in 5:
			kit.lathe("gold", MeshKit.at(Vector3(x + (i - 2) * 3.0, 3.99, side * (NEAR + 0.25 + j * 2.1)), Vector3(180, 0, 0)), [Vector2(0.13, 0), Vector2(0.09, 0.04), Vector2(0.0, 0.07)], 10)


## Fluted half column against a wall; faces +Z.
func _pilaster(xf: Transform3D, h := 4.0) -> void:
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, h * 0.5, 0.07)), Vector3(0.42, h, 0.14), 0.01)
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, 0.3, 0.1)), Vector3(0.54, 0.6, 0.2), 0.02)
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, 1.45, 0.1)), Vector3(0.5, 0.1, 0.2), 0.02)
	for i in 4:
		kit.box("mahogany", xf * MeshKit.at(Vector3((i - 1.5) * 0.095, 2.5, 0.15)), Vector3(0.05, 1.9, 0.03), 0.01)
	kit.box("gold", xf * MeshKit.at(Vector3(0, 3.5, 0.09)), Vector3(0.46, 0.05, 0.18), 0.01)
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, 3.72, 0.12)), Vector3(0.56, 0.36, 0.24), 0.05)
	for s: float in [-1.0, 1.0]:
		kit.cylinder("gold", xf * MeshKit.at(Vector3(s * 0.2, 3.72, 0.25), Vector3(90, 0, 0)), 0.09, 0.05, 12)


func _sconce(xf: Transform3D) -> void:
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0, 0.02)), Vector3(0.12, 0.4, 0.04), 0.015)
	kit.tube("gold", [xf * Vector3(0, -0.08, 0.03), xf * Vector3(0, -0.14, 0.18), xf * Vector3(0, 0.0, 0.24)], 0.014, 6)
	kit.lathe("gold", xf * MeshKit.at(Vector3(0, 0, 0.24)), [Vector2(0.02, 0), Vector2(0.09, 0.03), Vector2(0.08, 0.05)], 12)
	kit.sphere("vessel", xf * Vector3(0, 0.14, 0.24), 0.105, 12)


## Brass ring with eight globes.
func _chandelier(p: Vector3, ceiling: float, r := 0.62) -> void:
	kit.tube("gold", [Vector3(p.x, ceiling, p.z), p + Vector3.UP * 0.3], 0.02, 6)
	kit.sphere("gold", p + Vector3.UP * 0.3, 0.09, 10)
	kit.torus("gold", MeshKit.at(p), r, 0.022, 32, 6)
	for i in 8:
		var q := p + _polar(i * 45.0, r, 0.0)
		if i % 2 == 0:
			kit.tube("gold", [p + Vector3.UP * 0.3, q], 0.012, 5)
		kit.lathe("gold", MeshKit.at(q), [Vector2(0.05, 0.0), Vector2(0.06, 0.04)], 10)
		kit.sphere("vessel", q + Vector3.UP * 0.12, 0.085, 10)


## Curtain gathered to one side. `xf`: top edge of the opening, faces +Z; `s` is the side it hangs on.
func _drape(xf: Transform3D, w: float, h: float, s: float, cloth := "velvet") -> void:
	const COLS := 12
	const ROWS := 9
	var at := func(u: float, v: float) -> Vector3:
		var waist := 1.0 - 0.62 * exp(-pow((v - 0.62) * 4.2, 2.0)) - 0.12 * v
		var x := s * (w * 0.5 - w * u * waist)
		return Vector3(x, -v * h, 0.07 + 0.055 * sin(u * 26.0) * (0.5 + 0.5 * waist))
	for i in COLS:
		for j in ROWS:
			var a: Vector3 = at.call(float(i) / COLS, float(j) / ROWS)
			var b: Vector3 = at.call(float(i + 1) / COLS, float(j) / ROWS)
			var d: Vector3 = at.call(float(i + 1) / COLS, float(j + 1) / ROWS)
			var e: Vector3 = at.call(float(i) / COLS, float(j + 1) / ROWS)
			var n := (b - a).cross(e - a).normalized()
			if n.z < 0.0:
				n = -n
			for t: float in [-1.0, 1.0]:
				kit.quad(cloth, xf * a, xf * b, xf * d, xf * e, xf.basis * n * t)
	var tie: Vector3 = at.call(0.2, 0.62)
	kit.torus("gold", xf * MeshKit.at(Vector3(tie.x, tie.y, 0.07)), w * 0.16, 0.025, 16, 6)


## Hanging cloth between two points of the ceiling, striped along its length.
func _swag(a: Vector3, b: Vector3, w: float, sag: float, cloths: Array) -> void:
	var across := (b - a).cross(Vector3.UP).normalized() * w
	const PARTS := 14
	for i in PARTS:
		var u := float(i) / PARTS
		var v := float(i + 1) / PARTS
		var p := a.lerp(b, u) + Vector3.DOWN * sag * 4.0 * u * (1.0 - u)
		var q := a.lerp(b, v) + Vector3.DOWN * sag * 4.0 * v * (1.0 - v)
		for j in 5:
			var low := across * (j / 5.0 - 0.5)
			var high := across * ((j + 1) / 5.0 - 0.5)
			var n := (q - p).cross(across).normalized()
			for s: float in [-1.0, 1.0]:
				kit.quad(cloths[j % cloths.size()], p + low, p + high, q + high, q + low, n * s)


## Lettering in a mahogany frame with bulbs around it. Lines: [text, y, height].
func _lit_board(xf: Transform3D, size: Vector2, lines: Array, ground := "board", ink := Color(1.0, 0.86, 0.55)) -> void:
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, 0, 0.05)), Vector3(size.x + 0.34, size.y + 0.34, 0.1), 0.03)
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0, 0.09)), Vector3(size.x + 0.06, size.y + 0.06, 0.04), 0.01)
	kit.box(ground, xf * MeshKit.at(Vector3(0, 0, 0.1)), Vector3(size.x, size.y, 0.04))
	for i in int(size.x / 0.16) + 1:
		for s: float in [-1.0, 1.0]:
			kit.sphere("bulbs", xf * Vector3(lerpf(-0.5, 0.5, i / float(int(size.x / 0.16))) * (size.x + 0.2), s * (size.y * 0.5 + 0.1), 0.115), 0.026, 6)
	for i in range(1, int(size.y / 0.16)):
		for s: float in [-1.0, 1.0]:
			kit.sphere("bulbs", xf * Vector3(s * (size.x * 0.5 + 0.1), lerpf(-0.5, 0.5, i / float(int(size.y / 0.16))) * (size.y + 0.2), 0.115), 0.026, 6)
	for line: Array in lines:
		_small_sign(line[0], xf * MeshKit.at(Vector3(line[3] if line.size() > 3 else 0.0, line[1], 0.125)), line[2], ink)


func _picture(xf: Transform3D, w: float, h: float, art := "") -> void:
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0, 0.025)), Vector3(w + 0.12, h + 0.12, 0.05), 0.02)
	kit.box("board", xf * MeshKit.at(Vector3(0, 0, 0.045)), Vector3(w + 0.03, h + 0.03, 0.02))
	kit.box("paper" if art != "sea" else "bluegrey", xf * MeshKit.at(Vector3(0, 0, 0.056)), Vector3(w, h, 0.006))
	match art:
		"portrait":  # Sitters without features.
			kit.cylinder("board", (xf * MeshKit.at(Vector3(0, -h * 0.34, 0.06), Vector3(90, 0, 0))), w * 0.3, 0.004, 20)
			kit.cylinder("porcelain", (xf * MeshKit.at(Vector3(0, h * 0.08, 0.062), Vector3(90, 0, 0))), w * 0.15, 0.004, 18)
			kit.box("board", xf * MeshKit.at(Vector3(0, h * 0.24, 0.063)), Vector3(w * 0.4, h * 0.05, 0.004))
		"sea":
			kit.box("board_blue", xf * MeshKit.at(Vector3(0, -h * 0.28, 0.06)), Vector3(w, h * 0.42, 0.004))
			kit.cylinder("petals_yellow", xf * MeshKit.at(Vector3(w * 0.2, h * 0.12, 0.06), Vector3(90, 0, 0)), h * 0.1, 0.004, 16)
			kit.box("cream_flat", xf * MeshKit.at(Vector3(-w * 0.15, -h * 0.1, 0.064), Vector3(0, 0, 18)), Vector3(w * 0.05, h * 0.3, 0.003))


## Upholstered treatment chair with a footrest, facing +Z.
func _treatment_chair(xf: Transform3D) -> void:
	kit.lathe("gold", xf, [Vector2(0.34, 0), Vector2(0.3, 0.05), Vector2(0.09, 0.1), Vector2(0.08, 0.42), Vector2(0.2, 0.46)], 20)
	kit.box("cloth_wine", xf * MeshKit.at(Vector3(0, 0.54, 0.02)), Vector3(0.62, 0.17, 0.6), 0.06)
	var back := xf * MeshKit.at(Vector3(0, 0.98, -0.3), Vector3(-12, 0, 0))
	kit.box("cloth_wine", back, Vector3(0.58, 0.8, 0.15), 0.06)
	kit.box("gold", back * MeshKit.at(Vector3(0, 0, -0.08)), Vector3(0.64, 0.86, 0.05), 0.02)
	kit.box("cloth_wine", back * MeshKit.at(Vector3(0, 0.54, 0.02)), Vector3(0.32, 0.2, 0.14), 0.06)
	for i in 3:
		for j in 3:
			kit.sphere("gold", back * Vector3((i - 1) * 0.16, (j - 1) * 0.2, 0.078), 0.014, 6)
	for s: float in [-1.0, 1.0]:
		kit.box("cloth_wine", xf * MeshKit.at(Vector3(s * 0.36, 0.78, 0.0)), Vector3(0.11, 0.09, 0.5), 0.035)
		kit.tube("gold", [xf * Vector3(s * 0.36, 0.74, 0.18), xf * Vector3(s * 0.32, 0.5, 0.2)], 0.016, 6)
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0.2, 0.52), Vector3(-25, 0, 0)), Vector3(0.44, 0.03, 0.26), 0.01)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.7, 0)), Vector3(0.75, 1.4, 0.8))


func _till(xf: Transform3D) -> void:
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0.13, 0)), Vector3(0.44, 0.26, 0.4), 0.03)
	kit.box("gold", xf * MeshKit.at(Vector3(0, 0.36, -0.06), Vector3(-18, 0, 0)), Vector3(0.4, 0.26, 0.24), 0.04)
	kit.box("board", xf * MeshKit.at(Vector3(0, 0.54, -0.1)), Vector3(0.38, 0.16, 0.14), 0.03)
	kit.box("dial", xf * MeshKit.at(Vector3(0, 0.55, -0.028)), Vector3(0.28, 0.09, 0.006))
	for i in 5:
		for j in 3:
			kit.sphere("dial", xf * Vector3((i - 2) * 0.07, 0.29 + j * 0.055, 0.11 - j * 0.02), 0.02, 6)


## Round boxes in a stack.
func _hat_boxes(p: Vector3, count: int, seed_value: int) -> void:
	var y := 0.0
	for i in count:
		var r := 0.24 - i * 0.025
		var h := 0.2 + 0.04 * ((i + seed_value) % 3)
		var mat: String = ["cream_flat", "bluegrey", "cloth_wine", "ochre", "velvet"][(i * 2 + seed_value) % 5]
		kit.cylinder(mat, MeshKit.at(p + Vector3(0.02 * (i % 2), y + h * 0.5, 0)), r, h, 20, 0.01)
		kit.cylinder(mat, MeshKit.at(p + Vector3(0.02 * (i % 2), y + h - 0.02, 0)), r + 0.012, 0.055, 20, 0.008)
		kit.torus("gold", MeshKit.at(p + Vector3(0.02 * (i % 2), y + h - 0.055, 0)), r + 0.006, 0.006, 20, 4)
		y += h


# --- mask maker, additional furnishing -----------------------------------------------------------

func _mask_parlour(x: float) -> void:
	kit.chunk = "mask_parlour"
	_parlour(x, -1.0, [2])
	kit.box("carpet", MeshKit.at(Vector3(x, 0.062, -11.9)), Vector3(2.6, 0.016, 4.2))
	# Arch around the mould, velvet on both sides.
	var arch := PackedVector3Array()
	for i in 17:
		var a := PI * i / 16.0
		arch.append(Vector3(x + cos(a) * 1.55, 2.45 + sin(a) * 1.35, -18.32))
	arch.insert(0, Vector3(x + 1.55, 0.1, -18.32))
	arch.append(Vector3(x - 1.55, 0.1, -18.32))
	for r: Vector2 in [Vector2(0.13, 0.0), Vector2(0.07, 0.12)]:
		kit.tube("mahogany" if r.y == 0.0 else "gold", PackedVector3Array(Array(arch).map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, r.y))), r.x * (1.0 if r.y == 0.0 else 0.4), 8)
	for s: float in [-1.0, 1.0]:
		_drape(MeshKit.at(Vector3(x + s * 1.18, 3.55, -18.3)), 0.8, 3.4, s)
		for t: float in [-1.0, 1.0]:  # Curtains of the shop windows.
			_drape(MeshKit.at(Vector3(x + s * 3.7 + t * 1.45, 3.35, -9.62), Vector3(0, 180, 0)), 1.0, 3.1, -t)
		kit.tube("gold", [Vector3(x + s * 1.6, 3.38, -9.7), Vector3(x + s * 5.8, 3.38, -9.7)], 0.03, 8)
	# Fitting platform with three chairs.
	kit.block("mahogany", MeshKit.at(Vector3(x - 5.35, 0.2, -13.5)), Vector3(1.7, 0.32, 4.9), "wood", 0.02)
	kit.box("carpet", MeshKit.at(Vector3(x - 5.35, 0.366, -13.5)), Vector3(1.55, 0.012, 4.75))
	for i in 3:
		_treatment_chair(MeshKit.at(Vector3(x - 5.45, 0.37, -15.1 + i * 1.6), Vector3(0, 90, 0)))
	_lit_board(MeshKit.at(Vector3(x - 6.2, 3.38, -13.5), Vector3(0, 90, 0)), Vector2(3.5, 0.62), [["GESICHTER GEGLÄTTET", 0.0, 0.3]])
	_lit_board(MeshKit.at(Vector3(x + 6.2, 3.38, -13.5), Vector3(0, -90, 0)), Vector2(3.5, 0.62), [["FALTEN IN ZAHLUNG", 0.0, 0.3]], "board_blue")
	# Counter: cloth swags, till, boxes, busts.
	for i in 4:
		_swag(Vector3(x - 2.4 + i * 1.2, 0.98, -14.13), Vector3(x - 1.2 + i * 1.2, 0.98, -14.13), 0.02, 0.24, ["gold"])
		kit.torus("gold", MeshKit.at(Vector3(x - 1.8 + i * 1.2, 0.5, -14.12), Vector3(90, 0, 0)), 0.2, 0.018, 24, 5)
	_till(MeshKit.at(Vector3(x - 2.15, 1.1, -14.62), Vector3(0, 10, 0)))
	_hat_boxes(Vector3(x + 3.3, 0.05, -14.5), 4, 1)
	_hat_boxes(Vector3(x + 3.85, 0.05, -14.2), 3, 2)
	_hat_boxes(Vector3(x - 3.3, 0.05, -17.6), 5, 3)
	_hat_boxes(Vector3(x + 2.6, 0.05, -17.8), 4, 4)
	for s: float in [-1.0, 1.0]:
		var bust := Vector3(x + s * 2.2, 0.05, -11.6)
		kit.lathe("mahogany", MeshKit.at(bust), [Vector2(0.24, 0), Vector2(0.22, 0.08), Vector2(0.06, 0.2), Vector2(0.05, 1.0), Vector2(0.16, 1.05)], 18)
		kit.lathe("cream_flat", MeshKit.at(bust + Vector3.UP * 1.05).scaled_local(Vector3(1.35, 1, 0.8)), [Vector2(0.15, 0), Vector2(0.17, 0.12), Vector2(0.18, 0.3), Vector2(0.05, 0.38), Vector2(0.045, 0.5)], 18)
		_face(kit, MeshKit.at(bust + Vector3(0, 1.68, 0.06)), 1.3, s, 20)
		kit.solid("wood", MeshKit.at(bust + Vector3.UP * 0.8), Vector3(0.4, 1.6, 0.4))
	for i in 2:
		_swag(Vector3(x - 6.1 + i * 6.1, 4.0, -9.9 - i * 1.2), Vector3(x + i * 6.1, 4.0, -11.1 + i * 1.2), 0.9, 0.42, ["cloth_wine", "sailcloth"])
	_chandelier(Vector3(x, 3.2, -12.6), 4.1)
	_glow(Vector3(x - 4.6, 2.9, -13.5), Color(1.0, 0.62, 0.32), 1.6, 5.5)


# --- café, additional furnishing -----------------------------------------------------------------

func _cafe_parlour(x: float) -> void:
	kit.chunk = "cafe_parlour"
	_parlour(x, 1.0, [1, 2, 3])
	# The menu, in lights.
	var menu := MeshKit.at(Vector3(x - 6.17, 2.62, 13.6), Vector3(0, 90, 0))
	_lit_board(menu, Vector2(4.3, 2.1), [["HEUTE", 0.8, 0.3], ["Kaffee, wie früher", 0.42, 0.22, -0.5], ["3", 0.42, 0.26, 1.7], ["Kuchen ohne Anlass", 0.1, 0.22, -0.5], ["5", 0.1, 0.26, 1.7],
			["Eis vom letzten Sommer", -0.22, 0.22, -0.35], ["4", -0.22, 0.26, 1.7], ["Zweite Tasse, für niemanden", -0.54, 0.2, -0.2], ["2", -0.54, 0.26, 1.7], ["Wer sich erinnert, zahlt doppelt.", -0.86, 0.13]], "cream_flat", Color(0.36, 0.03, 0.02))
	for s: float in [-1.0, 1.0]:  # Two giant cups on the frame.
		var cup := menu * MeshKit.at(Vector3(s * 2.55, -1.0, 0.3)).scaled_local(Vector3.ONE * 1.7)
		kit.lathe("porcelain", cup, [Vector2(0.3, 0), Vector2(0.32, 0.03), Vector2(0.1, 0.03), Vector2(0.2, 0.16), Vector2(0.24, 0.36), Vector2(0.21, 0.36), Vector2(0.12, 0.1)], 24)
		kit.torus("porcelain", cup * MeshKit.at(Vector3(0.0, 0.2, 0.26), Vector3(0, 0, 90)), 0.08, 0.022, 14, 6)
		kit.lathe("gold", cup, [Vector2(0.241, 0.34), Vector2(0.242, 0.365)], 24)
		for i in 3:
			kit.sphere("petals_white", cup * Vector3(0.05 * (i - 1), 0.42 + 0.09 * i, 0.02), 0.14 - 0.035 * i, 12)
	# Bar: brass rail, stools, till, cakes under glass, mirror behind the shelves.
	kit.box("window_dark", MeshKit.at(Vector3(x, 2.35, 18.41)), Vector3(9.0, 2.3, 0.02))
	kit.box("mahogany", MeshKit.at(Vector3(x, 3.66, 18.3)), Vector3(9.5, 0.36, 0.36), 0.04)
	for s: float in [-1.0, 1.0]:
		_pilaster(MeshKit.at(Vector3(x + s * 4.72, 0.05, 18.42), Vector3(0, 180, 0)))
	kit.tube("gold", [Vector3(x - 4.0, 0.28, 15.75), Vector3(x + 4.0, 0.28, 15.75)], 0.03, 8)
	for i in 5:
		kit.torus("gold", MeshKit.at(Vector3(x - 3.2 + i * 1.6, 0.62, 15.93), Vector3(90, 0, 0)), 0.24, 0.02, 24, 5)
		if i == 2:
			continue
		var stool := Vector3(x - 3.2 + i * 1.6, 0.05, 15.2)
		kit.lathe("gold", MeshKit.at(stool), [Vector2(0.2, 0), Vector2(0.17, 0.04), Vector2(0.035, 0.08), Vector2(0.03, 0.68)], 16)
		kit.cylinder("cloth_wine", MeshKit.at(stool + Vector3.UP * 0.74), 0.2, 0.12, 20, 0.04)
		kit.solid("wood", MeshKit.at(stool + Vector3.UP * 0.4), Vector3(0.35, 0.8, 0.35))
	_till(MeshKit.at(Vector3(x - 2.9, 1.17, 16.5), Vector3(0, 180, 0)))
	for i in 3:
		var cake := Vector3(x - 1.7 + i * 0.75, 1.17, 16.35)
		kit.lathe("porcelain", MeshKit.at(cake), [Vector2(0.12, 0), Vector2(0.03, 0.04), Vector2(0.03, 0.12), Vector2(0.24, 0.14), Vector2(0.24, 0.155), Vector2(0, 0.155)], 20)
		kit.cylinder(["ochre", "petals_pink", "board"][i], MeshKit.at(cake + Vector3.UP * 0.22), 0.17, 0.13, 20, 0.02)
		kit.torus("petals_white", MeshKit.at(cake + Vector3.UP * 0.285), 0.13, 0.022, 20, 6)
		for j in 6:
			kit.sphere("petals", cake + _polar(j * 60.0, 0.12, 0.31), 0.022, 6)
	# Posters, pictures, palms.
	var east := x + 6.17
	_poster(MeshKit.at(Vector3(east, 2.6, 11.2), Vector3(0, -90, 0)), Vector2(1.15, 1.6), "LEICHT IST RECHT", "Die Waage lügt nicht. Sie vergisst nur.", "sail_red", Color(1.0, 0.86, 0.55), "scale")
	_poster(MeshKit.at(Vector3(east, 2.6, 16.8), Vector3(0, -90, 0)), Vector2(1.15, 1.6), "LÄCHELN GENÜGT", "Gesichter nach Maß, gleich gegenüber", "board_green", Color(1.0, 0.86, 0.55), "face")
	_picture(MeshKit.at(Vector3(east, 2.75, 14.0), Vector3(0, -90, 0)), 1.5, 0.95, "sea")
	for p: Vector3 in [Vector3(x - 5.6, 0.05, 10.2), Vector3(x + 5.6, 0.05, 17.6), Vector3(x + 5.6, 0.05, 10.2)]:
		c.urn(p, 0.85)
		for i in 9:  # Potted palm.
			var out := _polar(i * 40.0, 1.0, 0.0)
			var side := out.cross(Vector3.UP) * 0.07
			var last := p + Vector3.UP * 0.9
			for j in range(1, 5):
				var u := j / 4.0
				var next := p + Vector3.UP * (0.9 + 1.1 * sin(u * 2.3)) + out * 0.75 * u
				for t: float in [-1.0, 1.0]:
					kit.quad("leaves", last - side * (1.2 - u), last + side * (1.2 - u), next + side * (1.0 - u), next - side * (1.0 - u), (Vector3.UP + out * 0.4) * t)
				last = next
		kit.solid("wood", MeshKit.at(p + Vector3.UP * 0.6), Vector3(0.6, 1.2, 0.6))
	for t: Vector3 in [Vector3(x - 4.0, 0.8, 12.6), Vector3(x + 3.8, 0.8, 12.8)]:  # Candles.
		kit.lathe("gold", MeshKit.at(t), [Vector2(0.07, 0), Vector2(0.015, 0.02), Vector2(0.03, 0.07)], 12)
		kit.cylinder("cream_flat", MeshKit.at(t + Vector3.UP * 0.14), 0.014, 0.14, 8)
		kit.sphere("bulbs", t + Vector3.UP * 0.225, 0.014, 6)
	kit.box("carpet", MeshKit.at(Vector3(x, 0.062, 13.2)), Vector3(3.0, 0.016, 3.2))
	_chandelier(Vector3(x, 3.15, 12.2), 4.1, 0.75)
	_glow(Vector3(x - 4.6, 3.0, 13.6), Color(1.0, 0.66, 0.34), 1.5, 5.0)
