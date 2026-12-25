class_name CityHeights
extends CityDressing
## What fills the space above the street: lettering on the roofs, flags, the suspended railway, close islets.

const RAIL_HEIGHT := 13.0


## Name of a house in lettering on an iron scaffold above the cornice.
func _roof_sign(xf: Transform3D, text: String, w: float, size: float) -> void:
	for i in 7:
		var x := (i / 6.0 - 0.5) * w
		kit.box("iron", xf * MeshKit.at(Vector3(x, size * 0.7, 0)), Vector3(0.07, size * 1.7, 0.07))
		kit.tube("iron", [xf * Vector3(x, size * 1.2, 0), xf * Vector3(x, 0, -1.2)], 0.03, 4)
	kit.box("board", xf * MeshKit.at(Vector3(0, size * 0.8, 0.02)), Vector3(w, size * 1.15, 0.05))
	for y: float in [0.15, 1.45]:
		kit.box("iron", xf * MeshKit.at(Vector3(0, size * y, 0)), Vector3(w, 0.08, 0.08))
		for i in int(w / 0.4):
			kit.sphere("bulbs", xf * Vector3((i + 0.5) * 0.4 - w * 0.5, size * y, 0.09), 0.05, 6)
	_sign(text, xf * MeshKit.at(Vector3(0, size * 0.8, 0.07)), size, Color(1.0, 0.86, 0.55))


## Tall cloth flag with the ring of the city and a gold fringe.
func _banner(xf: Transform3D, w: float, h: float, cloth := "cloth_wine") -> void:
	const PARTS := 9
	var depth := func(t: float) -> float: return 0.12 + 0.07 * sin(t * 7.0)
	kit.tube("gold", [xf * Vector3(-w * 0.62, 0, 0.1), xf * Vector3(w * 0.62, 0, 0.1)], 0.045, 8)
	for s: float in [-1.0, 1.0]:
		kit.sphere("gold", xf * Vector3(s * w * 0.63, 0, 0.1), 0.1, 10)
		kit.tube("iron", [xf * Vector3(s * w * 0.4, 0, 0.1), xf * Vector3(s * w * 0.4, 0.1, -0.05)], 0.03, 5)
	for i in PARTS:
		var u := float(i) / PARTS
		var v := float(i + 1) / PARTS
		for s: float in [-1.0, 1.0]:
			kit.quad(cloth, xf * Vector3(-w * 0.5, -u * h, depth.call(u)), xf * Vector3(w * 0.5, -u * h, depth.call(u)), xf * Vector3(w * 0.5, -v * h, depth.call(v)), xf * Vector3(-w * 0.5, -v * h, depth.call(v)),
					(xf.basis.z + Vector3.UP * 0.35 * cos(u * 7.0)) * s)
	kit.box("gold", xf * MeshKit.at(Vector3(0, -h, depth.call(1.0))), Vector3(w * 1.02, 0.12, 0.03))
	for i in int(w / 0.12):
		kit.box("gold", xf * MeshKit.at(Vector3((i + 0.5) * 0.12 - w * 0.5, -h - 0.14, depth.call(1.0))), Vector3(0.05, 0.22, 0.015))
	kit.torus("gold", xf * MeshKit.at(Vector3(0, -h * 0.4, 0.2), Vector3(90, 0, 0)), w * 0.29, 0.045, 32, 6)
	for s: float in [-0.44, 0.44]:
		kit.box("gold", xf * MeshKit.at(Vector3(s * w, -h * 0.5, 0.13)), Vector3(0.04, h * 0.97, 0.18))


# --- suspended railway --------------------------------------------------------------------------

## The line comes from its western station over the square, turns into the avenue, passes the belvedere and climbs to
## the station on the eastern islet. Where there is no street below, it hangs from cables between floating piers.
func _sky_rail() -> void:
	kit.chunk = "sky_rail"
	const Y := RAIL_HEIGHT
	const HANG := 4.6  ## Height of the rail above the platform of a station.
	const WEST := Vector3(75.5, 25.4, -208.0)
	const EAST := Vector3(188, 58, -196)  ## The islet of the same place in _islets().
	var knots: Array[Vector3] = [WEST + Vector3(-0.6, HANG, -6.0), WEST + Vector3(0.6, HANG, 6.0), Vector3(80, 28.6, -176), Vector3(96, 17, -60), Vector3(100, Y, -24), Vector3(102.5, Y, -12), Vector3(108, Y, -6), Vector3(115, Y, -4),
			Vector3(132, Y, -4), Vector3(143, Y, -4.4), Vector3(151, Y + 0.4, -9), Vector3(158, 15.5, -20), Vector3(177, 29, -60), Vector3(197, 48.5, -115), EAST + Vector3(7.2, HANG - 0.6, 28.0), EAST + Vector3(4.8, HANG, 18.5), EAST + Vector3(1.8, HANG, 6.8)]
	var line := PackedVector3Array()
	for i in knots.size() - 1:
		var parts := maxi(4, int(knots[i].distance_to(knots[i + 1]) / 2.4))
		for j in parts:
			line.append(knots[i].cubic_interpolate(knots[i + 1], knots[maxi(i - 1, 0)], knots[mini(i + 2, knots.size() - 1)], float(j) / parts))
	line.append(knots[-1])
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var side := (b - a).cross(Vector3.UP).normalized() * 0.42
		var basis := Basis.looking_at(b - a)
		var mid := (a + b) * 0.5
		var length := a.distance_to(b) * 1.04
		kit.box("copper", Transform3D(basis, mid + Vector3.UP * 0.9), Vector3(0.5, 0.12, length))
		for s: float in [-1.0, 1.0]:
			kit.box("copper", Transform3D(basis, mid + side * s + Vector3.UP * 0.12), Vector3(0.12, 0.26, length))
			kit.tube("iron", [a + side * s + Vector3.UP * 0.12, mid + side * s * 0.5 + Vector3.UP * 0.9, b + side * s + Vector3.UP * 0.12], 0.045, 4)
		if i % 2 == 0:
			kit.box("iron", Transform3D(basis, a + Vector3.UP * 0.14), Vector3(0.9, 0.1, 0.12))
	for leg: Array in [[Vector3(98.9, 0, -20.4), Vector3(100.9, 0, -20.4)], [Vector3(117.6, 0, -6.5), Vector3(117.6, 0, -4.0)], [Vector3(133.8, 0, -6.5), Vector3(133.8, 0, -4.0)], [Vector3(146.4, 0, -8.4), Vector3(147.6, 0, -6.2)]]:
		_rail_mast(leg[0], leg[1])
	# Stations at both ends.
	var stop := _quarter_node("RailWest", WEST, 77)
	stop.island(Vector3.ZERO, 15.0, 20.0, 4)
	stop.balustrade(Vector3.ZERO, 14.2, [Vector2(4.0, 13.0)])
	stop.tower(Vector3(-8.6, 0, -3.0), 3.2, 24.0, 3, 8, 4.0)
	stop.house(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(5.6, 0, -2.0)), 9.0, 6.0, 3)
	for deg: float in [40.0, 75.0, 110.0, 250.0, 290.0, 325.0]:
		stop.foliage(_polar(deg, 12.0, 1.5), 1.4, 60)
	stop.k.flush()
	kit.chunk = "sky_rail_west"
	_rail_station(WEST, line[0], line[4], "STERNWARTE")
	kit.chunk = "sky_rail_east"
	_rail_station(EAST, line[-1], line[-5], "OBERSTADT")
	# Piers: the nearest point of the line to each of these depths, west and east of the avenue.
	for span: Array in [["west", 0, 4, [-196.0, -145.0, -54.0, -30.0]], ["east", 10, 17, [-25.0, -66.0, -112.0, -160.0]]]:
		kit.chunk = "sky_rail_" + (span[0] as String)
		var tops: Array[Vector3] = []
		var stands := PackedInt32Array()
		for z: float in span[3]:
			var best := -1
			for i in range(1, line.size() - 1):
				var west := line[i].x < 105.0
				if west == (span[0] == "west") and (best < 0 or absf(line[i].z - z) < absf(line[best].z - z)):
					best = i
			stands.append(best)
		for n in stands.size():
			var i := stands[n]
			tops.append(_rail_pier(line[i], line[i + 1] - line[i - 1], n))
		for n in stands.size() - 1:
			_rail_cables(line, stands[n], stands[n + 1], tops[n], tops[n + 1])
	var car := _drifter("SkyCar", Drifter.Mode.PATH, 96.0, 0.23)
	car.path = line.slice(2, line.size() - 2)  # Stops inside the stations, short of the buffers.
	var k := kit.part(car)
	k.box("paint_red", MeshKit.at(Vector3(0, -2.15, 0)), Vector3(1.9, 0.95, 7.4), 0.14)
	k.box("cream_flat", MeshKit.at(Vector3(0, -1.2, 0)), Vector3(1.8, 1.0, 7.2), 0.05)
	k.box("copper", MeshKit.at(Vector3(0, -0.62, 0)), Vector3(2.05, 0.2, 7.7), 0.08)
	k.box("gold", MeshKit.at(Vector3(0, -1.68, 0)), Vector3(1.96, 0.07, 7.46), 0.02)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			k.box("window_dark", MeshKit.at(Vector3(s * 0.905, -1.18, (i - 2.5) * 1.14)), Vector3(0.02, 0.74, 0.92))
		k.box("window_dark", MeshKit.at(Vector3(0, -1.18, s * 3.61)), Vector3(1.4, 0.74, 0.02))
		k.sphere("bulbs", Vector3(0, -2.0, s * 3.72), 0.14, 10)
		k.tube("iron", [Vector3(0, -0.55, s * 2.3), Vector3(0, 0.3, s * 2.3)], 0.09, 8)
		k.box("iron", MeshKit.at(Vector3(0, 0.36, s * 2.3)), Vector3(0.9, 0.22, 1.1), 0.05)
		for x: float in [-0.42, 0.42]:
			for z: float in [-0.35, 0.35]:
				k.cylinder("gold", MeshKit.at(Vector3(x, 0.38, s * 2.3 + z), Vector3(0, 0, 90)), 0.2, 0.08, 14)
	k.flush()




## Floating pier under a stretch of the line without ground: a portal of lattice girders on a keel of its own.
## Returns the top of the portal, where the cables rest.
func _rail_pier(at_line: Vector3, way: Vector3, number: int) -> Vector3:
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	const HALF := 2.7
	const DEEP := 13.0
	const HIGH := 8.5
	var foot := at_line + Vector3.DOWN * DEEP
	kit.lathe("trim", MeshKit.at(foot), [Vector2(3.9, -0.9), Vector2(4.3, -0.5), Vector2(4.3, 0.0), Vector2(3.6, 0.25), Vector2(0, 0.25)], 28)
	kit.torus("gold", MeshKit.at(foot + Vector3.DOWN * 0.55), 4.3, 0.09, 32, 6)
	c.keel(foot + Vector3.DOWN * 0.8, 3.7, 11.0)
	for s: float in [-1.0, 1.0]:
		var base := foot + turn.x * s * (HALF + 0.35)
		var head := at_line + turn.x * s * HALF + Vector3.UP * HIGH
		kit.box("trim", Transform3D(turn, base + Vector3.UP * 0.6), Vector3(1.2, 0.8, 1.2), 0.08)
		var bays := 12
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var off := (turn.x * e.x + turn.z * e.y) * 0.3
			var next := (turn.x * -e.y + turn.z * e.x) * 0.3
			kit.tube("copper", [base + off * 1.3, head + off * 0.7], 0.075, 6)
			for i in bays:
				var low := base.lerp(head, float(i) / bays)
				var high := base.lerp(head, float(i + 1) / bays)
				kit.tube("copper", [low + off * lerpf(1.3, 0.7, float(i) / bays), high + next * lerpf(1.3, 0.7, float(i + 1) / bays)], 0.03, 4)
		kit.box("copper", Transform3D(turn, head + Vector3.UP * 0.1), Vector3(0.75, 0.22, 0.75), 0.04)
		kit.lathe("gold", MeshKit.at(head + Vector3.UP * 0.2), [Vector2(0.28, 0), Vector2(0.3, 0.12), Vector2(0.1, 0.3), Vector2(0.16, 0.5), Vector2(0, 0.95)], 14)
		kit.sphere("vessel", at_line + turn.x * s * (HALF + 0.15) + Vector3.UP * 0.2 + turn.x * s * 0.6, 0.24, 12)
	for y: float in [1.25, HIGH - 0.5]:  # The lower beam carries the rail, the upper one ties the legs.
		var mid := at_line + Vector3.UP * y
		for t: float in [-0.22, 0.22]:
			kit.box("copper", Transform3D(turn, mid + turn.z * t), Vector3(HALF * 2.0 + 0.5, 0.22, 0.12), 0.02)
		for i in 7:
			kit.box("copper", Transform3D(turn, mid + turn.x * ((i - 3) * 0.8)), Vector3(0.1, 0.12, 0.44))
	kit.tube("gold", [at_line + turn.x * -HALF * 0.95 + Vector3.UP * 3.0, at_line + turn.x * -1.2 + Vector3.UP * 1.45], 0.06, 6)
	kit.tube("gold", [at_line + turn.x * HALF * 0.95 + Vector3.UP * 3.0, at_line + turn.x * 1.2 + Vector3.UP * 1.45], 0.06, 6)
	if number % 2 == 0:
		kit.torus("gold", Transform3D(turn, at_line + Vector3.UP * (HIGH - 0.5)) * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 0.8, 0.07, 28, 6)
	return at_line + Vector3.UP * (HIGH + 0.1)


## Two carrying cables between piers, with hangers down to the rail.
func _rail_cables(line: PackedVector3Array, from: int, to: int, top_a: Vector3, top_b: Vector3) -> void:
	var step := 1 if to > from else -1
	var count := absi(to - from)
	var flat := (top_b - top_a) * Vector3(1, 0, 1)
	var across := flat.normalized().cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var cable := PackedVector3Array()
		for n in count + 1:
			var u := float(n) / count
			var rail := line[from + n * step]
			var gap := lerpf(8.6, 8.6, u) - 6.6 * 4.0 * u * (1.0 - u)  # Lowest two metres above the rail.
			var p := rail + Vector3.UP * gap + across * s * lerpf(2.7, 0.75, 4.0 * u * (1.0 - u))
			cable.append(p)
			if n % 2 == 1 and n < count:
				kit.tube("iron", [p, rail + across * s * 0.42 + Vector3.UP * 0.25], 0.028, 4)
				kit.sphere("gold", p, 0.075, 6)
		kit.tube("copper", cable, 0.06, 6)


## Open hall of iron and glass around the end of the line; `last` is its end, `inner` a point a little way out.
func _rail_station(ground: Vector3, last: Vector3, inner: Vector3, title: String) -> void:
	var way := ((inner - last) * Vector3(1, 0, 1)).normalized()
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	var xf := Transform3D(turn, Vector3(last.x, ground.y, last.z))  # +Z points out along the line.
	var top := last.y - ground.y + 1.3
	const LONG := 11.0
	const WIDE := 3.3
	kit.box("trim", xf * MeshKit.at(Vector3(0, 0.15, LONG * 0.5 - 1.0)), Vector3(WIDE * 2.0 + 1.6, 0.3, LONG + 2.0), 0.05)
	for s: float in [-1.0, 1.0]:  # Platforms on both sides of the car.
		kit.box("marble", xf * MeshKit.at(Vector3(s * 2.45, 0.75, LONG * 0.5 - 1.0)), Vector3(1.9, 0.9, LONG + 0.6), 0.05)
	for i in 5:
		var z := -1.0 + i * LONG / 4.0
		var arch := PackedVector3Array()
		for j in 13:
			var a := PI * j / 12.0
			arch.append(xf * Vector3(cos(a) * WIDE, top + sin(a) * 1.9, z))
		kit.tube("copper", arch, 0.09, 6)
		for s: float in [-1.0, 1.0]:
			kit.lathe("copper", xf * MeshKit.at(Vector3(s * WIDE, 0.3, z)), [Vector2(0.26, 0), Vector2(0.22, 0.5), Vector2(0.11, 0.7), Vector2(0.1, top - 0.6), Vector2(0.22, top - 0.3)], 12)
		kit.box("copper", xf * MeshKit.at(Vector3(0, top + 0.05, z)), Vector3(WIDE * 2.0, 0.18, 0.2), 0.02)
		kit.tube("gold", [xf * Vector3(0, top + 1.9, z), xf * Vector3(0, top + 0.1, z)], 0.04, 5)
	for j in 12:  # Roof: glass between copper ribs.
		var a := PI * j / 12.0
		var b := PI * (j + 1) / 12.0
		var p := Vector3(cos(a) * WIDE, top + sin(a) * 1.9, 0)
		var q := Vector3(cos(b) * WIDE, top + sin(b) * 1.9, 0)
		var n := Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5) * 1.6, 0)
		var mat := "copper" if j in [0, 1, 10, 11] else "window_dark"
		for t: float in [1.0, -1.0]:
			kit.quad(mat, xf * (p + Vector3(0, 0, -1.4)), xf * (q + Vector3(0, 0, -1.4)), xf * (q + Vector3(0, 0, LONG - 0.6)), xf * (p + Vector3(0, 0, LONG - 0.6)), turn * n * t)
		kit.tube("copper", [xf * (p + Vector3(0, 0, -1.4)), xf * (p + Vector3(0, 0, LONG - 0.6))], 0.045, 5)
	# Buffer stop at the very end of the rail.
	kit.box("iron", xf * MeshKit.at(Vector3(0, top - 0.75, -0.25)), Vector3(1.3, 1.5, 0.3), 0.05)
	for x: float in [-0.35, 0.35]:
		kit.cylinder("gold", xf * MeshKit.at(Vector3(x, top - 1.1, 0.05), Vector3(90, 0, 0)), 0.17, 0.35, 14, 0.03)
	kit.box("board_green", xf * MeshKit.at(Vector3(0, top + 1.1, LONG - 0.5)), Vector3(4.4, 0.85, 0.14), 0.03)
	_sign(title, xf * MeshKit.at(Vector3(0, top + 1.1, LONG - 0.42)), 0.5, Color(1.0, 0.86, 0.55))


func _rail_mast(foot: Vector3, under: Vector3) -> void:
	var reach := under - foot
	var way := reach.normalized()
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	kit.box("trim", Transform3D(turn, foot + Vector3.UP * 0.35), Vector3(1.1, 0.7, 1.1), 0.06)
	kit.box("board_green", Transform3D(turn, foot + Vector3.UP * 1.0), Vector3(0.62, 0.7, 0.62), 0.05)
	for s: float in [-0.17, 0.17]:
		for t: float in [-0.17, 0.17]:
			kit.box("copper", Transform3D(turn, foot + turn * Vector3(s, 7.6, t)), Vector3(0.09, 13.0, 0.09))
		for i in 14:
			var y := 1.4 + i * 0.92
			kit.tube("copper", [foot + turn * Vector3(s, y, -0.17), foot + turn * Vector3(s, y + 0.9, 0.17)], 0.025, 4)
			kit.tube("copper", [foot + turn * Vector3(-0.17, y, s), foot + turn * Vector3(0.17, y + 0.9, s)], 0.025, 4)
	kit.torus("gold", MeshKit.at(foot + Vector3.UP * 1.38), 0.34, 0.05, 18, 6)
	var top := foot + Vector3.UP * (RAIL_HEIGHT + 1.1)
	kit.box("copper", Transform3D(turn, top + reach * 0.5), Vector3(0.24, 0.24, reach.length() + 0.9), 0.03)
	var brace := PackedVector3Array()
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		brace.append(top + reach * 0.9 * (1.0 - cos(a)) + Vector3.DOWN * 2.6 * (1.0 - sin(a)))
	kit.tube("copper", brace, 0.06, 6)
	kit.sphere("gold", top + Vector3.UP * 0.35, 0.2, 10)
	kit.sphere("gold", top + reach + way * 0.5, 0.14, 10)
	for s: float in [-1.0, 1.0]:  # Two lanterns on every mast.
		var arm := foot + turn * Vector3(s * 0.8, 4.4, 0)
		kit.tube("copper", [foot + Vector3.UP * 4.6, arm + Vector3.UP * 0.7, arm + Vector3.UP * 0.35], 0.035, 6)
		kit.sphere("vessel", arm + Vector3.UP * 0.1, 0.22, 12)
		kit.lathe("copper", MeshKit.at(arm + Vector3.UP * 0.25), [Vector2(0.24, 0), Vector2(0.05, 0.2)], 12)
	kit.solid("metal", Transform3D(turn, foot + Vector3.UP * 1.6), Vector3(0.9, 3.2, 0.9))


# --- close islets -------------------------------------------------------------------------------

## Pieces of the city that hover right above the roofs, big enough to read their windows.
func _islets() -> void:
	for it: Array in [  # centre, radius, seed, main tower radius, height
			[Vector3(262, 62, -46), 30.0, 71, 7.0, 58.0], [Vector3(318, 104, 66), 24.0, 72, 6.0, 46.0], [Vector3(214, 34, 88), 19.0, 73, 5.0, 38.0],
			[Vector3(188, 58, -196), 22.0, 74, 5.5, 44.0], [Vector3(30, 66, -150), 24.0, 75, 6.0, 48.0], [Vector3(-34, 58, 36), 26.0, 76, 6.0, 52.0]]:
		var q := _quarter_node("Islet", it[0], it[2])
		var r: float = it[1]
		q.island(Vector3.ZERO, r, r * 1.25, 5)
		q.balustrade(Vector3.ZERO, r - 0.8, [])
		q.tower(Vector3.ZERO, it[3], it[4], 4, 10, 4.5)
		for i in 5:
			var a := i * 72.0 + r
			if i % 2 == 0:
				q.tower(_polar(a, r * 0.6, 0.0), it[3] * 0.55, it[4] * (0.38 + 0.08 * i), 2, 8, 4.0)
			else:
				q.house(Transform3D(Basis(Vector3.UP, deg_to_rad(a)), _polar(a, r * 0.6 + 4.0, 0.0)), 11.0, 9.0, 3 + i)
		for i in 9:
			q.foliage(_polar(i * 40.0 + 9.0, r * 0.88, 1.6), 1.5, 60)
		q.k.flush()
