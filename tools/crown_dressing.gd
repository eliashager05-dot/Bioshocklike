class_name CrownDressing
extends CityNightBuilder
## Ornament of the two rear halls of the Crown: the clockwork and the round hall with the great vessel.

const HC := Vector3(0, 0, -61)  ## Middle of the round hall.
const HR := 21.0


# --- clockwork hall -----------------------------------------------------------------------------

func _gear(k: MeshKit, xf: Transform3D, r: float, teeth: int, mat: String) -> void:
	k.torus(mat, xf, r, r * 0.07, maxi(teeth * 2, 24), 6)
	k.cylinder(mat, xf, r * 0.16, r * 0.24, 18, 0.01)
	for i in 6:
		k.box(mat, xf * MeshKit.at(Vector3.ZERO, Vector3(0, i * 30.0, 0)), Vector3(r * 1.9, r * 0.07, r * 0.08))
	for i in teeth:
		k.box(mat, xf * MeshKit.at(Vector3.ZERO, Vector3(0, i * 360.0 / teeth, 0)) * MeshKit.at(Vector3(0, 0, r * 1.08)), Vector3(r * 2.6 / teeth, r * 0.12, r * 0.16))


func _wheel(xf: Transform3D, r: float, teeth: int, mat: String, speed: float, circuit: PowerCircuit) -> void:
	var spin := _add(Spinner.new(), "Gear", xf) as Spinner
	spin.circuit = circuit
	spin.speed = speed
	var k := kit.part(spin)
	_gear(k, Transform3D.IDENTITY, r, teeth, mat)
	k.flush()


func _dress_works(circuit: PowerCircuit) -> void:
	kit.chunk = "works_wood"
	const FRONT := -6.35
	const BACK := -31.95
	for s: float in [-1.0, 1.0]:
		var face := s * 12.68
		kit.panelling(Z, face, -s, BACK, -16.0, [], 0.95, "mahogany")
		kit.panelling(Z, face, -s, -10.4, FRONT, [], 2.2, "mahogany")
		for z: float in [-10.0, -18.6, -26.0]:  # The piers get wood, a flag and a lamp.
			var pier := MeshKit.at(Vector3(s * 12.04, 0, z), Vector3(0, -s * 90.0, 0))
			kit.box("mahogany", pier * MeshKit.at(Vector3(0, 1.5, 0.02)), Vector3(0.82, 3.0, 0.08), 0.02)
			kit.box("gold", pier * MeshKit.at(Vector3(0, 3.04, 0.03)), Vector3(0.9, 0.08, 0.12), 0.02)
			kit.box("gold", pier * MeshKit.at(Vector3(0, 8.0, 0.03)), Vector3(0.95, 0.34, 0.16), 0.04)
			_sconce(pier * MeshKit.at(Vector3(0, 2.35, 0.06)))
			_banner(pier * MeshKit.at(Vector3(0, 7.5, 0.0)), 0.78, 3.6, "cloth_wine" if z != -18.6 else "board_blue")
	# Both short walls: wood, a gilded rail, and drapery beside the gate.
	for s: float in [-1.0, 1.0]:
		kit.panelling(X, FRONT + 0.02, -1.0, 7.1 if s > 0.0 else -12.6, 12.6 if s > 0.0 else -7.1, [], 1.35, "mahogany")
		kit.panelling(X, BACK - 0.03, 1.0, 2.6 if s > 0.0 else -12.6, 6.1 if s > 0.0 else -2.6, [], 2.2, "mahogany")
		var flank := MeshKit.at(Vector3(s * 3.3, 6.0, BACK + 0.05))
		kit.tube("gold", [flank * Vector3(-0.75, 0.03, 0.1), flank * Vector3(0.75, 0.03, 0.1)], 0.045, 8)
		_drape(flank, 1.3, 5.9, s, "cloth_wine")
	# Ceiling: coffers between riveted girders.
	kit.chunk = "works_ceiling"
	kit.box("mahogany", MeshKit.at(Vector3(0, 8.96, -19.2)), Vector3(25.4, 0.08, 25.6))
	for i in 7:
		var z := -7.9 - i * 3.77
		kit.box("night_marble", MeshKit.at(Vector3(0, 8.66, z)), Vector3(25.4, 0.56, 0.42), 0.04)
		kit.box("gold", MeshKit.at(Vector3(0, 8.37, z)), Vector3(25.4, 0.05, 0.5), 0.015)
	for i in 7:
		var x := (i - 3) * 3.6
		kit.box("mahogany", MeshKit.at(Vector3(x, 8.78, -19.2)), Vector3(0.3, 0.34, 25.4), 0.03)
		for j in 6:
			kit.lathe("gold", MeshKit.at(Vector3(x + 1.8, 8.9, -9.8 - j * 3.77), Vector3(180, 0, 0)), [Vector2(0.62, 0), Vector2(0.5, 0.06), Vector2(0.16, 0.04), Vector2(0.1, 0.2), Vector2(0, 0.24)], 16)
	# The line shaft, driven by the clock, with belts down to the benches.
	kit.chunk = "works_shaft"
	for s: float in [-1.0, 1.0]:
		kit.tube("gold", [Vector3(s * 9.2, 7.75, FRONT - 0.6), Vector3(s * 9.2, 7.75, BACK + 0.6)], 0.07, 10)
		for i in 4:
			var z := -9.9 - i * 5.6
			kit.box("iron", MeshKit.at(Vector3(s * 9.2, 8.1, z)), Vector3(0.16, 0.8, 0.12), 0.02)
			_wheel(MeshKit.at(Vector3(s * 9.2, 7.75, z - 0.7), Vector3(90, 0, 0)), 0.44 + 0.14 * (i % 2), 14, "gold" if i % 2 else "copper", 1.1 * s, circuit)
		for z: float in [-17.45, -17.05]:
			kit.quad("leather", Vector3(s * 9.2, 7.75, z), Vector3(s * 9.2, 7.75, z + 0.12), Vector3(s * 11.35, 1.3, z + 0.12), Vector3(s * 11.35, 1.3, z), Vector3(s, 0.3, 0))
			kit.quad("leather", Vector3(s * 9.2, 7.75, z), Vector3(s * 9.2, 7.75, z + 0.12), Vector3(s * 11.35, 1.3, z + 0.12), Vector3(s * 11.35, 1.3, z), Vector3(-s, -0.3, 0))
	# Trains of wheels climb the wall over the gate and the two great dials.
	for g: Array in [[Vector3(-8.6, 6.9, -31.75), 1.25, 20, "gold", 0.3], [Vector3(-6.55, 7.6, -31.75), 0.72, 12, "copper", -0.52], [Vector3(-5.3, 6.75, -31.75), 0.62, 11, "gold", 0.6],
			[Vector3(9.6, 7.1, -31.75), 1.05, 18, "copper", -0.35], [Vector3(7.75, 6.7, -31.75), 0.66, 12, "gold", 0.55], [Vector3(6.35, 7.4, -31.75), 0.78, 13, "copper", -0.47], [Vector3(11.3, 6.2, -31.75), 0.6, 10, "gold", 0.6]]:
		_wheel(MeshKit.at(g[0], Vector3(90, 0, 0)), g[1], g[2], g[3], g[4], circuit)
	_great_dial(MeshKit.at(Vector3(-12.62, 5.5, -14.2), Vector3(0, 90, 0)), "SCHWERE DER STADT", 118.0, 9, circuit)
	_great_dial(MeshKit.at(Vector3(12.62, 5.5, -14.2), Vector3(0, -90, 0)), "ES IST IMMER ABEND", 198.0, 12, circuit)
	# Weights of the clock on their chains.
	kit.chunk = "works_weights"
	for w: Array in [[Vector3(-3.9, 4.3, -16.6), 0.3], [Vector3(3.8, 5.4, -21.6), 0.34], [Vector3(-3.4, 5.9, -22.4), 0.24], [Vector3(3.6, 4.9, -15.6), 0.24]]:
		var p: Vector3 = w[0]
		var r: float = w[1]
		kit.lathe("gold", MeshKit.at(p), [Vector2(0, -r * 0.4), Vector2(r * 0.8, -r * 0.2), Vector2(r, 0), Vector2(r, r * 3.4), Vector2(r * 0.7, r * 3.8), Vector2(0.03, r * 4.4)], 24)
		for y: float in [0.5, 2.8]:
			kit.torus("copper", MeshKit.at(p + Vector3.UP * r * y), r * 1.02, r * 0.08, 24, 6)
		var links := int((8.6 - p.y - r * 4.4) / 0.13)
		for i in links:
			kit.torus("iron", MeshKit.at(p + Vector3.UP * (r * 4.4 + i * 0.13), Vector3(90, 90.0 * (i % 2), 0)), 0.045, 0.013, 8, 4)
	# On the floor: a runner to the clock and on to the gate, and brass circles that count the hours.
	kit.chunk = "works_floor"
	kit.box("carpet", MeshKit.at(Vector3(0, 0.012, -10.6)), Vector3(2.6, 0.012, 8.4))
	kit.box("carpet", MeshKit.at(Vector3(0, 0.012, -27.9)), Vector3(2.6, 0.012, 8.0))
	for r: float in [3.0, 4.2]:
		kit.lathe("gold", MeshKit.at(Vector3(0, 0.014, -19.0)), [Vector2(r + 0.06, 0), Vector2(r - 0.06, 0)], 64)
	for i in 12:
		kit.box("gold", Transform3D(Basis(Vector3.UP, i * TAU / 12.0), Vector3(0, 0.014, -19.0) + _polar(i * 30.0, 3.6, 0.0)), Vector3(0.18 if i % 3 else 0.34, 0.008, 0.8))
	for s: float in [-1.0, 1.0]:
		_bench_of_tools(MeshKit.at(Vector3(s * 11.55, 0, -17.2), Vector3(0, -s * 90.0, 0)), s > 0.0)
		_chandelier(Vector3(s * 6.6, 6.0, -11.8), 8.4, 0.8)
		_chandelier(Vector3(s * 6.6, 6.0, -26.6), 8.4, 0.8)
		_glow(Vector3(s * 6.6, 5.7, -11.8), Color(1.0, 0.7, 0.42), 3.4, 10.0)
		_glow(Vector3(s * 6.6, 5.7, -26.6), Color(1.0, 0.7, 0.42), 3.4, 10.0)
	_poster(MeshKit.at(Vector3(-9.6, 2.5, FRONT), Vector3(0, 180, 0)), Vector2(1.1, 1.6), "RUHE BITTE", "Die Uhr vergisst sonst mit.", "cream_flat", Color(0.4, 0.03, 0.02), "sun")
	_picture(MeshKit.at(Vector3(-11.4, 2.6, FRONT), Vector3(0, 180, 0)), 0.9, 1.2, "visit_6")


## A lit dial with a single hand. `xf` faces +Z.
func _great_dial(xf: Transform3D, title: String, hand: float, marks: int, circuit: PowerCircuit) -> void:
	kit.chunk = "works_dial"
	var face := xf * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0))
	kit.lathe("dial", face, [Vector2(1.72, 0.06), Vector2(0, 0.06)], 48)
	kit.torus("gold", face * MeshKit.at(Vector3.UP * 0.06), 1.78, 0.11, 56, 8)
	kit.torus("copper", face * MeshKit.at(Vector3.UP * 0.03), 1.98, 0.09, 56, 6)
	for i in 36:
		var a := i * 360.0 / 36.0
		var long := i % 3 == 0
		kit.box("black", xf * MeshKit.at(Vector3.ZERO, Vector3(0, 0, a)) * MeshKit.at(Vector3(0, 1.5 - (0.06 if long else 0.0), 0.075)), Vector3(0.05 if long else 0.02, 0.24 if long else 0.1, 0.01))
	for i in marks:
		var a := TAU * i / marks
		_small_sign(str(i * 100) if marks == 9 else "8", xf * MeshKit.at(Vector3(sin(a) * 1.13, cos(a) * 1.13, 0.08)), 0.2, Color(0.1, 0.05, 0.03))
	var pointer := xf * MeshKit.at(Vector3(0, 0, 0.12), Vector3(0, 0, -hand))
	kit.box("black", pointer * MeshKit.at(Vector3(0, 0.55, 0)), Vector3(0.07, 1.5, 0.02), 0.01)
	kit.torus("black", pointer * MeshKit.at(Vector3(0, 0.95, 0), Vector3(90, 0, 0)), 0.11, 0.025, 20, 6)
	kit.cylinder("gold", xf * MeshKit.at(Vector3(0, 0, 0.13), Vector3(90, 0, 0)), 0.13, 0.08, 20)
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, -2.32, 0.05)), Vector3(3.0, 0.38, 0.1), 0.02)
	_small_sign(title, xf * MeshKit.at(Vector3(0, -2.32, 0.11)), 0.2, Color(1.0, 0.82, 0.5))
	_wheel(xf * MeshKit.at(Vector3(-1.95, 1.75, 0.16), Vector3(90, 0, 0)), 0.62, 12, "gold", 0.5, circuit)
	_wheel(xf * MeshKit.at(Vector3(-2.95, 1.1, 0.16), Vector3(90, 0, 0)), 0.5, 10, "copper", -0.6, circuit)
	_wheel(xf * MeshKit.at(Vector3(2.0, -1.45, 0.16), Vector3(90, 0, 0)), 0.55, 11, "gold", -0.55, circuit)
	_glow(xf * Vector3(0, 0, 1.3), Color(1.0, 0.8, 0.55), 2.2, 6.5)


## Watchmaker's bench. `xf`: the wall is behind it, it faces +Z.
func _bench_of_tools(xf: Transform3D, busy: bool) -> void:
	kit.chunk = "works_bench"
	kit.block("mahogany", xf * MeshKit.at(Vector3(0, 0.45, 0)), Vector3(2.4, 0.9, 0.8), "wood", 0.02)
	kit.box("walnut", xf * MeshKit.at(Vector3(0, 0.93, 0.02)), Vector3(2.6, 0.07, 0.95), 0.015)
	for i in 6:
		var p := Vector3((i % 3 - 1) * 0.78, 0.3 + 0.36 * (i / 3), 0.41)
		kit.box("mahogany", xf * MeshKit.at(p), Vector3(0.68, 0.28, 0.03), 0.01)
		kit.torus("gold", xf * MeshKit.at(p + Vector3(0, 0, 0.03), Vector3(90, 0, 0)), 0.05, 0.012, 14, 5)
	kit.chunk = "works_bench_fine"
	kit.box("mahogany", xf * MeshKit.at(Vector3(0, 1.62, -0.36)), Vector3(2.4, 1.2, 0.05), 0.01)
	for i in 9:  # Hand tools on the board.
		var p := Vector3(-1.0 + i * 0.25, 1.75, -0.31)
		var length := 0.28 + 0.12 * absf(sin(i * 2.1))
		kit.tube("walnut", [xf * p, xf * (p + Vector3.DOWN * length * 0.45)], 0.018, 6)
		kit.tube("steel" if mats.has("steel") else "iron", [xf * (p + Vector3.DOWN * length * 0.45), xf * (p + Vector3.DOWN * length)], 0.009, 5)
	for i in 7:
		_gear(kit, xf * MeshKit.at(Vector3(-0.95 + i * 0.31, 0.985 + 0.012 * (i % 2), 0.12 - 0.22 * (i % 3) * 0.6), Vector3(0, i * 13.0, 0)), 0.07 + 0.035 * (i % 3), 10, "gold" if i % 2 else "copper")
	kit.lathe("gold", xf * MeshKit.at(Vector3(0.95, 0.97, -0.12)), [Vector2(0.1, 0), Vector2(0.09, 0.02), Vector2(0.012, 0.03), Vector2(0.012, 0.36)], 14)
	kit.lathe("green_glass", xf * MeshKit.at(Vector3(0.95, 1.3, -0.05)), [Vector2(0.17, 0), Vector2(0.13, 0.1), Vector2(0.03, 0.13)], 18)
	kit.sphere("window_lit", xf * Vector3(0.95, 1.32, -0.05), 0.05, 8)
	if busy:  # A face of glass, half its wheels already inside.
		kit.lathe("glass", xf * MeshKit.at(Vector3(0.35, 0.97, 0.05)), [Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0.12, 0.42), Vector2(0, 0.45)], 20)
		_gear(kit, xf * MeshKit.at(Vector3(0.35, 1.1, 0.05), Vector3(70, 0, 0)), 0.11, 12, "gold")
	_small_sign("Nicht nachfragen, wofür die übrigen Räder sind.", xf * MeshKit.at(Vector3(0, 2.12, -0.32)), 0.075, Color(1.0, 0.82, 0.5))


# --- the round hall -----------------------------------------------------------------------------

func _dress_round_hall() -> void:
	const SEGMENTS := 24
	const H := 13.0
	var w := TAU * HR / SEGMENTS
	for i in range(1, SEGMENTS):
		var deg := i * 360.0 / SEGMENTS
		var inward := Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), HC + _polar(deg, HR, 0.0))  # Faces the middle.
		kit.chunk = "round_wood%d" % (i / 6)
		kit.box("mahogany", inward * MeshKit.at(Vector3(0, 0.72, 0.04)), Vector3(w - 1.05, 1.1, 0.08), 0.01)
		for j in 5:
			kit.box("mahogany", inward * MeshKit.at(Vector3((j - 2) * (w - 1.3) / 5.0, 0.74, 0.09)), Vector3((w - 1.3) / 5.0 - 0.16, 0.8, 0.03), 0.012)
		kit.box("gold", inward * MeshKit.at(Vector3(0, 1.3, 0.1)), Vector3(w - 1.05, 0.06, 0.24), 0.015)
		if i % 2:  # Under every window a row of what the heart was fed with.
			for t: float in [-1.0, 1.0]:
				_drape(inward * MeshKit.at(Vector3(t * 1.22, 11.3, 0.02)), 1.15, 9.8, t, "cloth_wine" if i % 4 == 1 else "velvet")
			kit.tube("gold", [inward * Vector3(-1.9, 11.34, 0.12), inward * Vector3(1.9, 11.34, 0.12)], 0.06, 8)
			kit.chunk = "round_fine%d" % (i / 6)
			for j in 5:
				var p := inward * Vector3((j - 2) * 0.36, 1.33, 0.16)
				var size := 0.11 + 0.03 * ((i * 3 + j) % 3)
				kit.lathe("window_lit" if (i + j * 2) % 3 else "vessel", MeshKit.at(p), [Vector2(size * 0.5, 0), Vector2(size * 0.8, size * 0.7), Vector2(size * 0.75, size * 1.6), Vector2(size * 0.35, size * 2.1)], 12)
				kit.lathe("gold", MeshKit.at(p), [Vector2(size * 0.45, size * 2.0), Vector2(size * 0.4, size * 2.35), Vector2(0, size * 2.6)], 10)
				kit.box("paper", inward * MeshKit.at(Vector3((j - 2) * 0.36, 1.2, 0.225)), Vector3(0.16, 0.07, 0.004))
		else:
			_fringe(inward * MeshKit.at(Vector3(0, 3.6, 0.06)), 1.7)
	# Four of those who gave everything, cast in bronze.
	kit.chunk = "round_statues"
	for s: Array in [[30.0, "citizen_woman", "DIE ERSTE\ngab ihren Namen"], [150.0, "citizen_man", "DER ZWEITE\ngab seine Tochter"], [210.0, "citizen_lady", "DIE DRITTE\ngab den Rückweg"], [330.0, "citizen_worker", "DER VIERTE\ngab, was übrig war"]]:
		var base := Transform3D(Basis(Vector3.UP, deg_to_rad(s[0] + 180.0)), HC + _polar(s[0], 19.3, 0.0))
		kit.solid("stone", base * MeshKit.at(Vector3(0, 1.6, 0)), Vector3(1.4, 3.2, 1.4))
		kit.box("night_marble", base * MeshKit.at(Vector3(0, 0.18, 0)), Vector3(1.6, 0.36, 1.6), 0.05)
		kit.box("night_marble", base * MeshKit.at(Vector3(0, 0.85, 0)), Vector3(1.25, 1.1, 1.25), 0.04)
		kit.box("gold", base * MeshKit.at(Vector3(0, 1.42, 0)), Vector3(1.42, 0.12, 1.42), 0.03)
		kit.box("gold", base * MeshKit.at(Vector3(0, 0.88, 0.63)), Vector3(0.95, 0.5, 0.03), 0.01)
		_small_sign(s[2], base * MeshKit.at(Vector3(0, 0.88, 0.655)), 0.11, Color(0.12, 0.06, 0.02))
		var figure := _add(Statue.new(), "Donor%d" % int(s[0]), base * MeshKit.at(Vector3(0, 1.48, 0), Vector3(0, 180, 0))) as Statue
		figure.model = load("res://assets/models/%s.glb" % s[1])
		figure.material = mats["bronze"]
		figure.scale = Vector3.ONE * 1.28
		_glow(base * Vector3(0, 3.4, 1.7), Color(1.0, 0.72, 0.45), 1.8, 4.5)
	# Columns: gilded leaves above, a wreath of small vessels to light them.
	kit.chunk = "round_columns"
	for i in 8:
		var p := HC + _polar(22.5 + i * 45.0, 14.4, 0.0)
		for j in 16:
			var a := j * 22.5
			var top := 11.7 if j % 2 else 12.1
			var out := _polar(a, 1.0, 0.0)
			kit.tube("gold", [p + out * 0.6 + Vector3.UP * 11.0, p + out * 0.68 + Vector3.UP * (top - 0.3), p + out * 0.95 + Vector3.UP * top, p + out * 1.06 + Vector3.UP * (top - 0.16)], 0.075, 6)
		for y: float in [2.2, 10.9]:
			kit.torus("gold", MeshKit.at(p + Vector3.UP * y), 0.7, 0.06, 28, 6)
		for j in 12:  # Fluting.
			var out := _polar(j * 30.0, 1.0, 0.0)
			kit.tube("gold", [p + out * 0.70 + Vector3.UP * 2.3, p + out * 0.625 + Vector3.UP * 10.8], 0.018, 4)
		for j in 4:
			_sconce(Transform3D(Basis(Vector3.UP, deg_to_rad(22.5 + i * 45.0 + j * 90.0)), p + _polar(22.5 + i * 45.0 + j * 90.0, 0.68, 3.0)))
	# A crown of lights around the vessel, hung from its own ribs.
	kit.chunk = "round_crown"
	for ring: Array in [[7.4, 10.4, 36], [5.4, 12.0, 24]]:
		var middle := HC + Vector3.UP * float(ring[1])
		for y: float in [0.0, 0.34]:
			kit.torus("gold", MeshKit.at(middle + Vector3.UP * y), ring[0], 0.06, 72, 6)
		for i in int(ring[2]):
			var q := middle + _polar(i * 360.0 / ring[2], ring[0], 0.0)
			kit.tube("gold", [q, q + Vector3.UP * 0.34], 0.02, 5)
			kit.lathe("gold", MeshKit.at(q + Vector3.UP * 0.34), [Vector2(0.1, 0), Vector2(0.02, 0.5 if i % 3 == 0 else 0.16)], 6)
			kit.sphere("vessel", q + Vector3.DOWN * 0.12, 0.1, 8)
		for i in 6:
			var deg := i * 60.0 + 30.0
			kit.tube("gold", [middle + _polar(deg, ring[0], 0.34), HC + _polar(deg, 6.4, 15.4)], 0.025, 5)
	# Inlay between the brass circles: a star of ten points, one for each visit.
	kit.chunk = "round_inlay"
	for i in range(1, 11):  # The place of the eleventh lies under the carpet.
		var a := i * 360.0 / 11.0
		var tip := HC + _polar(a, 12.6, 0.013)
		var foot := HC + _polar(a, 6.8, 0.013)
		var side := _polar(a + 90.0, 0.85, 0.0)
		var waist := HC + _polar(a, 8.2, 0.013)
		kit.triangle("marble", foot, waist + side, tip, Vector3.UP, Vector3.UP, Vector3.UP)
		kit.triangle("night_marble", foot, tip, waist - side, Vector3.UP, Vector3.UP, Vector3.UP)
		kit.tube("gold", [foot, waist + side, tip, waist - side, foot], 0.022, 4)
	kit.chunk = "round_carpet"
	kit.box("carpet", MeshKit.at(HC + Vector3(0, 0.02, 12.4)), Vector3(2.6, 0.012, 16.0))
	_dress_passage()


func _fringe(xf: Transform3D, w: float) -> void:
	kit.box("gold", xf, Vector3(w * 1.02, 0.1, 0.05))
	for i in int(w / 0.12):
		kit.box("gold", xf * MeshKit.at(Vector3((i + 0.5) * 0.12 - w * 0.5, -0.14, 0)), Vector3(0.05, 0.22, 0.015))


## The short way from the gate to the vessel.
func _dress_passage() -> void:
	kit.chunk = "passage"
	for s: float in [-1.0, 1.0]:
		kit.panelling(Z, s * 2.6, -s, -40.2, -33.3, [], 1.5, "mahogany")
		for i in 3:
			var z := -34.3 - i * 2.4
			_pilaster(MeshKit.at(Vector3(s * 2.6, 0, z), Vector3(0, -s * 90.0, 0)))
			if i < 2:
				_picture(MeshKit.at(Vector3(s * 2.57, 2.65, z - 1.2), Vector3(0, -s * 90.0, 0)), 0.9, 1.25, "visit_%d" % (absi(int(z * 1.7 + s * 2.5)) % 10))
				_sconce(MeshKit.at(Vector3(s * 2.57, 3.75, z - 1.2), Vector3(0, -s * 90.0, 0)))
	kit.box("carpet", MeshKit.at(Vector3(0, 0.012, -36.6)), Vector3(2.6, 0.012, 8.0))
