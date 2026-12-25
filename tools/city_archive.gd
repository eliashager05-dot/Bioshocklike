class_name CityArchive
extends CityGardens
## Third district: the Archive. One dark hall full of vessels, a calling machine at its far end,
## and Weighers who only move while nobody is looking.

const A := Vector3(107, 12, -290)
const AR := 35.0
const HALL_W := 28.0
const HALL_Z0 := -264.0  ## South front.
const HALL_Z1 := -318.0
const HALL_H := 18.0
const LANDING := Vector3(107, 12, -250)  ## Middle of the arrival platform.
const CAR_NEAR := Vector3(107, 2, -148.6)
const CAR_FAR := Vector3(107, 12, -242.4)

var vessel_mesh: ArrayMesh


func _archive() -> void:
	kit.chunk = "archive_deck"
	_round_deck(A, AR, 60.0)
	c.balustrade(A, AR - 0.6, [Vector2(0, 11.0)], true)
	_landing()
	_cable()
	_archive_shell()
	_shelves()
	_reading_desk()
	_machine()
	_archive_figures()
	city.hall = AABB(Vector3(A.x - HALL_W * 0.5, A.y - 1.0, HALL_Z1), Vector3(HALL_W, HALL_H, HALL_Z0 - HALL_Z1))


# --- cable car ----------------------------------------------------------------------------------

func _landing() -> void:
	kit.chunk = "landing"
	var s := LANDING
	kit.block("paving", MeshKit.at(s + Vector3(0, -0.3, 0)), Vector3(16, 0.6, 12.4), "stone")
	kit.box("marble", MeshKit.at(s + Vector3(0, -1.1, 0)), Vector3(16.6, 1.0, 13.0), 0.1)
	_parapet(s + Vector3(-7.7, 0, 5.9), s + Vector3(-7.7, 0, -4.4))
	_parapet(s + Vector3(7.7, 0, 5.9), s + Vector3(7.7, 0, -4.4))
	_parapet(s + Vector3(-7.7, 0, 5.9), s + Vector3(-1.9, 0, 5.9))
	_parapet(s + Vector3(1.9, 0, 5.9), s + Vector3(7.7, 0, 5.9))
	kit.solid("metal", MeshKit.at(s + Vector3(0, 1.3, 6.1)), Vector3(3.8, 2.6, 0.2))
	_hall_roof(s)
	_sign("ARCHIV", MeshKit.at(s + Vector3(0, 4.55, -4.35), Vector3(0, 180, 0)), 0.42, Color(0.16, 0.1, 0.05))
	_glow(s + Vector3(0, 3.6, 1.0), Color(0.75, 0.7, 1.0), 1.8, 9.0)


func _cable() -> void:
	kit.chunk = "cable"
	const SAG := 5.0
	for side: float in [-1.1, 1.1]:
		var line := PackedVector3Array()
		for i in 25:
			var u := i / 24.0
			line.append(CAR_NEAR.lerp(CAR_FAR, u) + Vector3(side, 5.4 - SAG * 4.0 * u * (1.0 - u), 0))
		line.insert(0, CAR_NEAR + Vector3(side, 5.6, 9.0))
		line.append(CAR_FAR + Vector3(side, 5.6, -9.0))
		kit.tube("iron", line, 0.035, 5)
	for wheel: Vector3 in [CAR_NEAR + Vector3(0, 5.6, 9.0), CAR_FAR + Vector3(0, 5.6, -9.0)]:
		kit.torus("copper", MeshKit.at(wheel), 1.1, 0.09, 40, 8)
		kit.cylinder("gold", MeshKit.at(wheel), 0.2, 0.3, 16, 0.02)
		for i in 6:
			kit.box("copper", MeshKit.at(wheel, Vector3(0, i * 30.0, 0)), Vector3(2.2, 0.06, 0.08))
	var car := _add(CableCar.new(), "CableCar", MeshKit.at(CAR_NEAR)) as CableCar
	var k := kit.part(car)
	k.box("floorboards", MeshKit.at(Vector3(0, -0.06, 0)), Vector3(2.5, 0.12, 3.6), 0.02)
	for s: float in [-1.0, 1.0]:  # Four low walls, open above.
		for side: Array in [[Vector3(s * 1.24, 0, 0), Vector3(0, 0, 3.64)], [Vector3(0, 0, s * 1.79), Vector3(2.54, 0, 0)]]:
			var along: Vector3 = side[1]
			var thick := Vector3(0.05 if along.x == 0.0 else 0.0, 0, 0.05 if along.z == 0.0 else 0.0)
			var inward := -(side[0] as Vector3).normalized() * 0.045
			k.box("cloth_red", MeshKit.at(side[0] + Vector3(0, 0.45, 0)), along + thick + Vector3(0, 0.84, 0), 0.02)
			k.box("walnut", MeshKit.at(side[0] + inward + Vector3(0, 0.45, 0)), along * 0.97 + thick + Vector3(0, 0.82, 0))
			k.box("gold", MeshKit.at(side[0] + inward * 0.5 + Vector3(0, 0.89, 0)), along + thick * 2.6 + Vector3(0, 0.05, 0), 0.015)
			k.box("gold", MeshKit.at(side[0] - inward * 0.6 + Vector3(0, 0.12, 0)), along + thick + Vector3(0, 0.05, 0))
	for x: float in [-1.22, 1.22]:
		for z: float in [-1.75, -0.6, 0.6, 1.75]:
			k.tube("gold", [Vector3(x, 0.88, z), Vector3(x, 2.5, z)], 0.028, 6)
	k.box("copper", MeshKit.at(Vector3(0, 2.56, 0)), Vector3(2.8, 0.12, 3.9), 0.04)
	k.lathe("copper", MeshKit.at(Vector3(0, 2.6, 0)), [Vector2(1.5, 0), Vector2(1.1, 0.3), Vector2(0.4, 0.55), Vector2(0.1, 0.7)], 24)
	k.tube("iron", [Vector3(0, 3.2, 0), Vector3(0, 5.3, 0)], 0.06, 8)
	k.tube("iron", [Vector3(-1.2, 5.35, 0), Vector3(1.2, 5.35, 0)], 0.06, 8)
	for z: float in [-1.42, 1.3]:  # Two facing benches.
		k.box("walnut", MeshKit.at(Vector3(0, 0.2, z)), Vector3(2.2, 0.4, 0.5), 0.02)
		k.box("leather", MeshKit.at(Vector3(0, 0.45, z)), Vector3(2.2, 0.12, 0.56), 0.05)
	k.flush()
	var marker := func(node_name: String, xf: Transform3D, parent: Node) -> Marker3D: return _add(Marker3D.new(), node_name, xf, parent) as Marker3D
	car.seat = marker.call("Seat", MeshKit.at(Vector3(0, 0.12, 0.5)), car)
	car.stops = [CAR_NEAR, CAR_FAR] as Array[Vector3]
	car.exits = [marker.call("ExitNear", MeshKit.at(STATION + Vector3(0, 0.05, -2.6)), null), marker.call("ExitFar", MeshKit.at(LANDING + Vector3(0, 0.05, 3.4)), null)] as Array[Marker3D]
	for post: Vector3 in [STATION + Vector3(1.75, 0, -4.2), LANDING + Vector3(1.75, 0, 5.2)]:
		kit.lathe("copper", MeshKit.at(post), [Vector2(0.2, 0), Vector2(0.16, 0.1), Vector2(0.06, 0.2), Vector2(0.05, 1.05), Vector2(0.14, 1.1), Vector2(0.14, 1.3), Vector2(0.05, 1.36)], 16)
		kit.sphere("glow_amber", post + Vector3.UP * 1.4, 0.05, 10)
		car.boardings.append(_spot("CallPost", MeshKit.at(post + Vector3.UP * 1.1), Vector3(0.45, 0.8, 0.45), ""))
	var hum := AudioStreamPlayer3D.new()
	hum.stream = load("res://assets/audio/cable.res")
	hum.volume_db = -14.0
	hum.unit_size = 6.0
	hum.bus = &"SFX"
	_add(hum, "Hum", MeshKit.at(Vector3(0, 4.0, 0)), car)
	car.hum = hum
	city.car = car


# --- hall ---------------------------------------------------------------------------------------

func _archive_shell() -> void:
	kit.chunk = "archive_shell"
	var x0 := A.x - HALL_W * 0.5
	var x1 := A.x + HALL_W * 0.5
	var y0 := A.y
	var y1 := A.y + HALL_H
	var gate := Rect2(A.x - 2.2, y0, 4.4, 7.0)
	kit.wall(X, HALL_Z0, x0, x1, y0, y1, "night_marble", "ashlar", [gate], 1.4)
	kit.wall(X, HALL_Z1, x0, x1, y0, y1, "ashlar", "night_marble", [], 1.4)
	kit.wall(Z, x0, HALL_Z1, HALL_Z0, y0, y1, "ashlar", "night_marble", [], 1.4)
	kit.wall(Z, x1, HALL_Z1, HALL_Z0, y0, y1, "night_marble", "ashlar", [], 1.4)
	kit.casing("copper", X, HALL_Z0, gate, 1.7, 0.4)
	var middle := (HALL_Z0 + HALL_Z1) * 0.5
	kit.block("night_floor", MeshKit.at(Vector3(A.x, y0 + 0.02, middle)), Vector3(HALL_W - 1.0, 0.06, HALL_Z0 - HALL_Z1 + 0.6), "stone")
	kit.box("night_marble", MeshKit.at(Vector3(A.x, y1 + 0.3, middle)), Vector3(HALL_W + 1.4, 0.6, HALL_Z0 - HALL_Z1 + 1.4))
	# Front: temple of an office. Giant columns, pediment, bells on the roof.
	for x: float in [-11.6, -7.6, -4.0, 4.0, 7.6, 11.6]:
		var p := Vector3(A.x + x, y0, HALL_Z0 + 2.2)
		kit.box("night_marble", MeshKit.at(p + Vector3.UP * 0.35), Vector3(1.9, 0.7, 1.9), 0.05)
		kit.lathe("marble", MeshKit.at(p), [Vector2(0.86, 0.7), Vector2(0.88, 1.0), Vector2(0.72, 1.3), Vector2(0.6, 14.6), Vector2(0.85, 15.0), Vector2(0.95, 15.4)], 24)
		for i in 12:
			var a := TAU * i / 12.0
			kit.tube("marble", [p + Vector3(sin(a) * 0.7, 1.4, cos(a) * 0.7), p + Vector3(sin(a) * 0.6, 14.4, cos(a) * 0.6)], 0.06, 4)
		kit.solid("stone", MeshKit.at(p + Vector3.UP * 3.0), Vector3(1.7, 6.0, 1.7))
	kit.box("marble", MeshKit.at(Vector3(A.x, y0 + 16.4, HALL_Z0 + 1.8)), Vector3(28.4, 2.0, 3.6), 0.08)
	kit.box("marble", MeshKit.at(Vector3(A.x, y0 + 17.6, HALL_Z0 + 1.9)), Vector3(29.4, 0.5, 4.2), 0.08)
	for i in 7:
		kit.box("marble", MeshKit.at(Vector3(A.x, y0 + 18.3 + i * 0.75, HALL_Z0 + 1.4)), Vector3(27.0 - i * 3.9, 0.76, 2.6))
	_sign("ARCHIV DER ABGELEGTEN DINGE", MeshKit.at(Vector3(A.x, y0 + 16.4, HALL_Z0 + 3.62)), 0.95, Color(0.16, 0.1, 0.05))
	c.tower(Vector3(A.x, y1 + 0.4, HALL_Z1 + 12.0), 8.5, 26.0, 2, 10, 6.0)
	for x: float in [-10.5, 10.5]:
		c.bell(Vector3(A.x + x, y1 + 0.6, HALL_Z0 - 4.5), 2.4, 9.0)
	for z in 6:
		for s: float in [-1.0, 1.0]:
			kit.box("marble", MeshKit.at(Vector3(A.x + s * (HALL_W * 0.5 + 0.75), y0 + 8.6, HALL_Z0 - 4.0 - z * 9.2)), Vector3(0.7, 17.2, 1.4), 0.04)
	for x: float in [-3.1, 3.1]:
		_vessel_lamp(kit, Vector3(A.x + x, y0 + 0.0, HALL_Z0 + 5.0), 0.8)
		kit.solid("metal", MeshKit.at(Vector3(A.x + x, y0 + 1.2, HALL_Z0 + 5.0)), Vector3(1.4, 2.4, 1.4))
	# Inside: ribs, coffers, cold lanterns.
	for i in 9:
		var z := HALL_Z0 - 3.4 - i * 5.9
		for s: float in [-1.0, 1.0]:
			kit.block("night_marble", MeshKit.at(Vector3(A.x + s * 13.0, y0 + 9.0, z)), Vector3(0.7, 18.0, 0.7), "stone", 0.05)
			kit.box("gold", MeshKit.at(Vector3(A.x + s * 12.64, y0 + 9.0, z)), Vector3(0.03, 17.0, 0.12))
		var arc := PackedVector3Array()
		for j in 13:
			var a := PI * j / 12.0
			arc.append(Vector3(A.x + cos(a) * 12.9, y0 + 13.2 + sin(a) * 4.4, z))
		kit.tube("copper", arc, 0.2, 6)
		if i < 8:
			for s: float in [-1.0, 1.0]:  # Flags of the departments between the ribs.
				_banner(MeshKit.at(Vector3(A.x + s * 12.5, y0 + 16.6, z - 2.95), Vector3(0, -s * 90.0, 0)), 1.9, 4.2, "cloth_wine" if i % 2 else "board_green")
	for i in 5:
		var z := HALL_Z0 - 7.0 - i * 9.6
		kit.tube("iron", [Vector3(A.x, y1, z), Vector3(A.x, y0 + 9.4, z)], 0.035, 6)
		c.hanging_vessel(Vector3(A.x, y0 + 9.4, z), 0.55)
		_chandelier(Vector3(A.x, y0 + 8.6, z), y0 + 10.2, 1.5)
		var light := _glow(Vector3(A.x, y0 + 6.9, z), Color(0.92, 0.72, 0.78), 5.6, 17.0, i % 2 == 0)
		light.distance_fade_begin = 90.0
		light.distance_fade_shadow = 60.0
		city.archive_lights.append(light)
	kit.box("carpet", MeshKit.at(Vector3(A.x, y0 + 0.056, HALL_Z0 - 21.0)), Vector3(2.6, 0.012, 40.0))
	for s: float in [-1.0, 1.0]:
		kit.box("gold", MeshKit.at(Vector3(A.x + s * 1.24, y0 + 0.063, HALL_Z0 - 21.0)), Vector3(0.05, 0.006, 40.0))
	_zone("ZoneArchive", Vector3(A.x, y0 + 8.0, middle), Vector3(HALL_W - 2.0, 16.0, HALL_Z0 - HALL_Z1 - 1.0), &"ReverbHall", 0.75)
	_probe(Vector3(A.x, y0 + 7.0, middle), Vector3(HALL_W, 20.0, HALL_Z0 - HALL_Z1 + 1.0), Color(0.055, 0.05, 0.095))


func _make_vessel(glow: String) -> ArrayMesh:
	var holder := Node3D.new()
	var k := kit.part(holder)
	k.lathe("gold", Transform3D.IDENTITY, [Vector2(0.09, 0), Vector2(0.1, 0.03), Vector2(0.06, 0.05)], 14)
	k.lathe(glow, Transform3D.IDENTITY, [Vector2(0.06, 0.05), Vector2(0.115, 0.13), Vector2(0.11, 0.26), Vector2(0.05, 0.34)], 16)
	k.lathe("gold", Transform3D.IDENTITY, [Vector2(0.085, 0.32), Vector2(0.05, 0.38), Vector2(0.0, 0.44)], 14)
	k.flush()
	var mesh := ArrayMesh.new()
	for part: MeshInstance3D in holder.get_children():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.mesh.surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, part.get_surface_override_material(0))
	holder.free()
	return mesh


## Shelves along the walls up to the vault and freestanding rows on both sides of the nave.
func _shelves() -> void:
	kit.chunk = "shelves"
	var y0 := A.y + 0.05
	var amber: Array[Transform3D] = []
	var violet: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var put := func(p: Vector3) -> void:
		if rng.randf() < 0.06:
			return
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.15)), p)
		(violet if rng.randf() < 0.3 else amber).append(xf)
	for s: float in [-1.0, 1.0]:
		var wall_x := A.x + s * 13.0
		for shelf in 17:
			var y := y0 + 0.35 + shelf * 0.72
			kit.box("walnut", MeshKit.at(Vector3(wall_x, y - 0.03, (HALL_Z0 + HALL_Z1) * 0.5)), Vector3(0.5, 0.05, HALL_Z0 - HALL_Z1 - 2.6))
			for i in 98:
				put.call(Vector3(wall_x + s * -0.02, y, HALL_Z0 - 1.9 - i * 0.52))
		# Freestanding rows: 1 to 4 on the left, 5 to 8 on the right when coming in.
		for row in 4:
			var z := HALL_Z0 - 11.5 - row * 9.0
			var x := A.x + s * 7.6
			kit.solid("wood", MeshKit.at(Vector3(x, y0 + 2.6, z)), Vector3(6.4, 5.2, 0.9))
			for end: float in [-3.2, 3.2]:
				kit.box("walnut", MeshKit.at(Vector3(x + end, y0 + 2.6, z)), Vector3(0.14, 5.2, 0.95), 0.02)
			kit.box("walnut", MeshKit.at(Vector3(x, y0 + 5.25, z)), Vector3(6.8, 0.16, 1.1), 0.03)
			kit.box("walnut", MeshKit.at(Vector3(x, y0 + 0.1, z)), Vector3(6.6, 0.2, 1.0), 0.03)
			for shelf in 7:
				var y := y0 + 0.25 + shelf * 0.7
				kit.box("walnut", MeshKit.at(Vector3(x, y - 0.03, z)), Vector3(6.3, 0.05, 0.86))
				for i in 11:
					for face: float in [-0.24, 0.24]:
						put.call(Vector3(x + (i - 5) * 0.55, y, z + face))
			var number := row + 1 + (0 if s < 0.0 else 4)
			var plate := Vector3(x - s * 3.3, y0 + 3.4, z)
			kit.box("gold", MeshKit.at(plate), Vector3(0.04, 0.6, 0.8), 0.01)
			_sign("REIHE\n%d" % number, MeshKit.at(plate + Vector3(-s * 0.026, 0, 0), Vector3(0, -s * 90.0, 0)), 0.2, Color(0.1, 0.05, 0.02))
	for set: Array in [["VesselsAmber", amber, "shelf_amber"], ["VesselsViolet", violet, "shelf_violet"]]:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _make_vessel(set[2])
		var node := Scatter.new()
		node.placements = Scatter.pack(set[1])
		node.multimesh = multi
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(node, set[0])
	for x: float in [-5.4, 5.4]:  # Rolling ladders.
		var foot := Vector3(A.x + x * 2.1, y0, HALL_Z0 - 25.0 - x)
		var top := foot + Vector3(signf(x) * 1.2, 7.6, 0)
		for z: float in [-0.26, 0.26]:
			kit.tube("walnut", [foot + Vector3(0, 0, z), top + Vector3(0, 0, z)], 0.035, 6)
		for i in 20:
			var p := foot.lerp(top, (i + 0.7) / 20.5)
			kit.tube("walnut", [p + Vector3(0, 0, -0.26), p + Vector3(0, 0, 0.26)], 0.018, 5)


func _reading_desk() -> void:
	kit.chunk = "desk"
	var p := Vector3(A.x - 5.4, A.y + 0.05, HALL_Z0 - 5.0)
	kit.block("walnut", MeshKit.at(p + Vector3(0, 0.55, 0)), Vector3(1.0, 1.1, 4.0), "wood", 0.04)
	kit.box("walnut", MeshKit.at(p + Vector3(0.1, 1.13, 0)), Vector3(1.3, 0.06, 4.3), 0.02)
	for i in 4:
		kit.box(["book_a", "book_b", "book_c", "book_d"][i], MeshKit.at(p + Vector3(-0.25, 1.2 + i * 0.075, 1.5), Vector3(0, i * 9.0 - 12.0, 0)), Vector3(0.36, 0.07, 0.5), 0.01)
	kit.box("leather", MeshKit.at(p + Vector3(0.22, 1.18, -0.2), Vector3(0, 0, -5)), Vector3(0.62, 0.05, 0.9), 0.01)
	_paper(p + Vector3(0.22, 1.215, -0.2), 90.0, "archive_register")
	_paper(p + Vector3(0.25, 1.17, -1.45), 70.0, "founder_plan")
	_recorder(p + Vector3(0.2, 1.165, 0.95), 90.0, "cassian_archive")
	kit.lathe("gold", MeshKit.at(p + Vector3(-0.2, 1.16, -0.9)), [Vector2(0.12, 0), Vector2(0.03, 0.04), Vector2(0.02, 0.45)], 14)
	kit.lathe("green_lamp", MeshKit.at(p + Vector3(-0.2, 1.56, -0.9)), [Vector2(0.24, 0), Vector2(0.15, 0.14), Vector2(0.05, 0.17)], 20)
	_glow(p + Vector3(0.0, 1.55, -0.6), Color(1.0, 0.85, 0.55), 1.6, 5.0, true)
	_sign("ANNAHME UND AUSKUNFT", MeshKit.at(p + Vector3(0.505, 0.6, 0), Vector3(0, 90, 0)), 0.17, Color(0.95, 0.78, 0.45))


# --- calling machine ----------------------------------------------------------------------------

func _machine() -> void:
	kit.chunk = "machine"
	var y0 := A.y + 0.05
	var m := Vector3(A.x, y0, HALL_Z0 - 46.0)
	for step in 3:
		kit.block("night_marble", MeshKit.at(m + Vector3(0, 0.09 + step * 0.18, -2.4 + step * -0.25)), Vector3(12.0 - step * 1.2, 0.18, 9.0 - step * 1.0), "stone", 0.02)
	var top := m + Vector3(0, 0.54, 0)
	var machine := _add(RetrievalMachine.new(), "CallingMachine", MeshKit.at(top)) as RetrievalMachine
	# Desk with drums.
	kit.block("walnut", MeshKit.at(top + Vector3(0, 0.45, 0)), Vector3(2.6, 0.9, 0.8), "wood", 0.04)
	kit.box("copper", MeshKit.at(top + Vector3(0, 1.02, -0.08), Vector3(24, 0, 0)), Vector3(2.5, 0.4, 0.6), 0.03)
	kit.solid("metal", MeshKit.at(top + Vector3(0, 1.0, -0.1)), Vector3(2.4, 0.3, 0.5))
	for i in 3:
		var x := (i - 1) * 0.62 - 0.22
		var drum := _add(Node3D.new(), "Drum%d" % i, MeshKit.at(Vector3(x, 1.2, 0.06)), machine)
		var k := kit.part(drum)
		k.cylinder("dial", MeshKit.at(Vector3.ZERO, Vector3(0, 0, 90)), 0.19, 0.24, 40)
		for s: float in [-0.135, 0.135]:
			k.cylinder("gold", MeshKit.at(Vector3(s, 0, 0), Vector3(0, 0, 90)), 0.215, 0.035, 40, 0.01)
		for digit in 10:
			var turn := Basis(Vector3.RIGHT, -TAU * digit / 10.0 - deg_to_rad(28.0))  # The chosen digit looks up at the reader.
			_sign(str(digit), Transform3D(turn, turn * Vector3(0, 0, 0.192)), 0.13, Color(0.07, 0.04, 0.03), drum)
		k.flush()
		machine.drums.append(drum)
		machine.knobs.append(_spot("Knob%d" % i, MeshKit.at(Vector3(x, 1.2, 0.1)), Vector3(0.4, 0.46, 0.4), "%s weiterdrehen" % ["Reihe", "Schrank", "Fach"][i], machine))
		var mark := MeshKit.at(top + Vector3(x, 1.2, 0.06), Vector3(-28, 0, 0))
		for s: float in [-0.085, 0.085]:
			kit.box("gold", mark * MeshKit.at(Vector3(0, s, 0.205)), Vector3(0.27, 0.012, 0.012))
		_sign(["REIHE", "SCHRANK", "FACH"][i], MeshKit.at(top + Vector3(x, 0.72, 0.405)), 0.085, Color(0.95, 0.78, 0.45))
	var arm := _add(Node3D.new(), "Lever", MeshKit.at(Vector3(1.02, 1.05, 0.1)), machine)
	var l := kit.part(arm)
	l.tube("gold", [Vector3.ZERO, Vector3(0, 0.55, 0)], 0.025, 8)
	l.sphere("cloth_red", Vector3(0, 0.6, 0), 0.065, 14)
	l.flush()
	machine.lever_arm = arm
	machine.lever = _spot("LeverBody", MeshKit.at(Vector3(1.02, 1.35, 0.1)), Vector3(0.28, 0.75, 0.3), "Gefäß abrufen", machine)
	# Frame behind it: rails, organ of pneumatic tubes, and the crane.
	for s: float in [-1.0, 1.0]:
		kit.block("copper", MeshKit.at(top + Vector3(s * 4.4, 5.2, -4.2)), Vector3(0.5, 10.4, 0.5), "metal", 0.04)
		for i in 9:
			var h := 6.0 + 3.5 * sin(PI * (i + 1) / 10.0)
			kit.cylinder("gold" if i % 2 else "copper", MeshKit.at(top + Vector3(s * (1.7 + i * 0.28), h * 0.5, -4.8)), 0.11, h, 12)
	kit.box("copper", MeshKit.at(top + Vector3(0, 10.2, -4.2)), Vector3(9.4, 0.5, 0.6), 0.05)
	kit.box("gold", MeshKit.at(top + Vector3(0, 9.9, -4.2)), Vector3(8.6, 0.08, 0.2))
	kit.lathe("night_marble", MeshKit.at(top + Vector3(0, 0, -2.6)), [Vector2(0.8, 0), Vector2(0.75, 0.15), Vector2(0.45, 0.3), Vector2(0.4, 0.85), Vector2(0.6, 1.0), Vector2(0.6, 1.08), Vector2(0, 1.08)], 32)
	kit.solid("stone", MeshKit.at(top + Vector3(0, 0.54, -2.6)), Vector3(1.0, 1.08, 1.0))
	kit.torus("gold", MeshKit.at(top + Vector3(0, 1.09, -2.6)), 0.5, 0.025, 36, 6)
	var home := _add(Node3D.new(), "Home", MeshKit.at(Vector3(0, 1.1, -2.6)), machine)
	var carriage := _add(Node3D.new(), "Carriage", MeshKit.at(Vector3(3.6, 6.2, -1.6)), home)
	var g := kit.part(carriage)
	g.tube("iron", [Vector3(0, 0.95, 0), Vector3(0, 9.0, 0)], 0.02, 5)
	g.lathe("copper", MeshKit.at(Vector3(0, 0.62, 0)), [Vector2(0.3, 0.1), Vector2(0.26, 0.22), Vector2(0.08, 0.32), Vector2(0.03, 0.4)], 20)
	for i in 4:
		var d := _polar(i * 90.0 + 45.0, 1.0, 0.0)
		g.tube("gold", [d * 0.28 + Vector3.UP * 0.72, d * 0.34 + Vector3.UP * 0.4, d * 0.27 + Vector3.UP * 0.02], 0.018, 6)
	g.flush()
	var vessel := _add(Node3D.new(), "FirstVessel", Transform3D.IDENTITY, carriage)
	var v := kit.part(vessel)
	v.lathe("gold", Transform3D.IDENTITY, [Vector2(0.2, 0), Vector2(0.22, 0.05), Vector2(0.14, 0.09)], 24)
	v.lathe("glow_blue", Transform3D.IDENTITY, [Vector2(0.13, 0.09), Vector2(0.24, 0.24), Vector2(0.22, 0.46), Vector2(0.1, 0.6)], 28)
	v.lathe("gold", Transform3D.IDENTITY, [Vector2(0.17, 0.57), Vector2(0.1, 0.66), Vector2(0.02, 0.74)], 24)
	v.box("paper", MeshKit.at(Vector3(0, 0.33, 0.245), Vector3(-4, 0, 0)), Vector3(0.2, 0.13, 0.006))
	v.flush()
	_sign("Nr. 7", MeshKit.at(Vector3(0, 0.33, 0.25), Vector3(-4, 0, 0)), 0.08, Color(0.08, 0.05, 0.12), vessel)
	var shine := OmniLight3D.new()
	shine.light_color = Color(0.5, 0.7, 1.0)
	shine.light_energy = 2.2
	shine.omni_range = 7.0
	_add(shine, "Shine", MeshKit.at(Vector3(0, 0.4, 0.5)), vessel)
	machine.carriage = carriage
	machine.vessel = vessel
	machine.vessel_use = _spot("VesselBody", MeshKit.at(Vector3(0, 1.45, -2.6)), Vector3(0.6, 0.8, 0.6), "Dein Gefäß öffnen", machine, 1.4)
	city.machine = machine
	_glow(top + Vector3(0, 3.2, 1.6), Color(1.0, 0.75, 0.45), 2.0, 7.0, true)
	# The founder without a face, five times life size, holding up nothing.
	var statue := _add(Statue.new(), "Founder", MeshKit.at(Vector3(A.x, y0 + 1.0, HALL_Z1 + 2.6), Vector3(0, 180, 0))) as Statue
	statue.model = load("res://assets/models/citizen_woman.glb")
	statue.material = mats["bronze"]
	statue.scale = Vector3.ONE * 5.6
	kit.box("night_marble", MeshKit.at(Vector3(A.x, y0 + 0.5, HALL_Z1 + 2.6)), Vector3(6.0, 1.0, 3.6), 0.05)
	_glow(Vector3(A.x, y0 + 2.6, HALL_Z1 + 5.4), Color(0.55, 0.5, 1.0), 3.0, 14.0).distance_fade_begin = 90.0
	_glow(Vector3(A.x, y0 + 11.6, HALL_Z1 + 6.4), Color(0.9, 0.7, 0.55), 3.4, 9.0).distance_fade_begin = 90.0
	kit.solid("stone", MeshKit.at(Vector3(A.x, y0 + 4.0, HALL_Z1 + 3.0)), Vector3(10.0, 8.0, 3.4))


func _archive_figures() -> void:
	for place: Array in [[-3.4, -16.0], [3.4, -16.0], [-3.4, -34.0], [3.4, -34.0], [-6.3, -42.5], [6.3, -42.5]]:
		var p := Vector3(A.x + place[0], A.y + 0.05, HALL_Z0 + place[1])
		kit.lathe("night_marble", MeshKit.at(p), [Vector2(0.75, 0), Vector2(0.75, 0.2), Vector2(0.65, 0.28), Vector2(0, 0.28)], 28)
		kit.solid("stone", MeshKit.at(p + Vector3.UP * 1.0), Vector3(1.0, 2.2, 1.0))
		var watcher := _add(Watcher.new(), "Watcher", MeshKit.at(p + Vector3.UP * 0.28, Vector3(0, 90.0 if place[0] > 0.0 else -90.0, 0))) as Watcher
		watcher.model = load("res://assets/models/weigher.glb")
	_resident("Archivist", "man", Vector3(A.x - 6.7, A.y + 0.05, HALL_Z0 - 5.0), -90.0, Color(0.25, 0.25, 0.32), "ARCHIVAR",
			["Eine Sieben. Ich habe seit neunzehn Jahren keine Nummer mehr hier gehabt. Das Buch der Nummern liegt dort auf dem Pult.",
			"Reihe, Schrank, Fach. Dann der Hebel. Wenn die Lampen schwanken, sind Sie das. Das ist normal.",
			"Die Figuren? Das sind keine Figuren. Bitte nicht zu lange wegsehen."], [],
			["Ein schönes Gesicht. Darunter sind Sie trotzdem die Akte Nummer sieben.", "Reihe, Schrank, Fach. Es steht im Buch der Nummern. Dann der Hebel.",
			"Die Figuren? Das sind keine Figuren. Bitte nicht zu lange wegsehen."])
