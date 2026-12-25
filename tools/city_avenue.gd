class_name CityAvenue
extends CityParlours
## First district of world/city.scn: the Abendallee with its shops, the mask maker, a café, house number
## nine and the square in front of the bridge. The street runs along +X; north (-Z) leads to the gardens.

const FRONT := 9.0  ## Distance of the house fronts from the middle of the street.
const DEPTH := 10.0
const FLOOR := 4.6
const NORTH := -1.0
const SOUTH := 1.0

var city: City
var crown_wings: Array[AnimatableBody3D] = []


func _avenue() -> void:
	kit.chunk = "avenue_deck"
	_barge(Vector3(110, 0, 0), Vector2(92, 44), 46.0)
	_street()
	_west_gate()
	_house_rows()
	_mask_shop()
	_cafe()
	_house_nine()
	_bridge_square()
	_belvedere()
	_dress_avenue()
	_sky_rail()
	_islets()
	_avenue_people()


# --- helpers ------------------------------------------------------------------------------------

func _resident(node_name: String, model: String, p: Vector3, yaw: float, tint: Color, speaker: String, lines: Array,
		chatter: Array = [], masked: Array = []) -> Citizen:
	var who := _citizen(level, node_name, "citizen_" + model, p, yaw, tint, speaker, PackedStringArray(lines))
	who.chatter = PackedStringArray(chatter)
	who.lines_masked = PackedStringArray(masked)
	return who


func _take(node_name: String, xf: Transform3D, size: Vector3, prompt: String, stat: String, amount: float, notice: String) -> Pickup:
	var pickup := _add(Pickup.new(), node_name, xf) as Pickup
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, pickup) as StaticBody3D
	body.collision_layer = 8
	_shape(body, size + Vector3.ONE * 0.08, Vector3.UP * size.y * 0.5)
	pickup.interactable = _usable(body, prompt)
	pickup.upgrade = stat
	pickup.upgrade_amount = amount
	pickup.notice = notice
	return pickup


## Usable body without a visible part of its own.
func _spot(node_name: String, xf: Transform3D, size: Vector3, prompt: String, parent: Node = null, hold := 0.0) -> Interactable:
	var body := _add(StaticBody3D.new(), node_name, xf, parent) as StaticBody3D
	body.collision_layer = 8
	_shape(body, size)
	return _usable(body, prompt, hold)


func _sloped(mat: String, center: Vector3, top: Vector2, bottom: Vector2, y0: float, y1: float) -> void:
	var ring := func(size: Vector2, y: float) -> Array[Vector3]:
		var s := size * 0.5
		return [center + Vector3(-s.x, y, s.y), center + Vector3(s.x, y, s.y), center + Vector3(s.x, y, -s.y), center + Vector3(-s.x, y, -s.y)]
	var a: Array[Vector3] = ring.call(top, y0)
	var b: Array[Vector3] = ring.call(bottom, y1)
	for i in 4:
		var j := (i + 1) % 4
		var out := (a[i] + a[j]) * 0.5 - center
		var normal := Vector3(out.x, 0, out.z).normalized() * (y0 - y1) + Vector3.DOWN * (top - bottom).length() * 0.35
		kit.quad(mat, a[i], a[j], b[j], b[i], normal)


## Rectangular floating foundation: deck, marble rim, stepped keel, vessels on chains.
func _barge(center: Vector3, size: Vector2, depth: float) -> void:
	kit.block("paving", MeshKit.at(center + Vector3(0, -0.3, 0)), Vector3(size.x, 0.6, size.y), "stone")
	kit.box("marble", MeshKit.at(center + Vector3(0, -1.7, 0)), Vector3(size.x + 2.0, 2.4, size.y + 2.0), 0.2)
	var last := size + Vector2(1, 1)
	var y := -2.9
	for step: Array in [["copper", 0.94, 0.16], ["iron", 0.8, 0.34], ["copper", 0.5, 0.6], ["iron", 0.16, 1.0]]:
		var next := size * float(step[1])
		_sloped(step[0], center, last, next, y, -depth * step[2])
		y = -depth * step[2]
		last = next
		if step[2] < 0.9:
			for z: float in [-0.5, 0.5]:
				kit.tube("gold", [center + Vector3(-next.x * 0.5, y, z * next.y), center + Vector3(next.x * 0.5, y, z * next.y)], 0.4, 6)
			for x: float in [-0.5, 0.5]:
				kit.tube("gold", [center + Vector3(x * next.x, y, -next.y * 0.5), center + Vector3(x * next.x, y, next.y * 0.5)], 0.4, 6)
	for i in 10:
		var top := center + Vector3((i / 9.0 - 0.5) * size.x * 0.9, -4.0, (0.42 if i % 2 else -0.42) * size.y)
		var drop := 12.0 + 7.0 * (i % 3)
		kit.tube("iron", [top, top + Vector3.DOWN * drop], 0.12, 5)
		c.hanging_vessel(top + Vector3.DOWN * drop, 1.6 + 0.4 * (i % 2))


## Straight balustrade with a tall invisible wall, so nobody jumps off the city.
func _parapet(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var count := maxi(2, int(length / 0.42))
	var way := (to - from).normalized()
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	for i in count + 1:
		var p := from.lerp(to, float(i) / count)
		if i % 9 == 0 or i == count:
			kit.box("marble", Transform3D(turn, p + Vector3.UP * 0.58), Vector3(0.5, 1.16, 0.5), 0.03)
			kit.sphere("gold", p + Vector3.UP * 1.3, 0.17, 12)
		else:
			kit.lathe("marble", MeshKit.at(p), [Vector2(0.12, 0.12), Vector2(0.07, 0.2), Vector2(0.13, 0.42), Vector2(0.06, 0.72), Vector2(0.11, 0.86)], 9)
	var middle := (from + to) * 0.5
	kit.box("marble", Transform3D(turn, middle + Vector3.UP * 0.06), Vector3(0.42, 0.14, length))
	kit.box("marble", Transform3D(turn, middle + Vector3.UP * 0.95), Vector3(0.36, 0.16, length), 0.03)
	kit.solid("stone", Transform3D(turn, middle + Vector3.UP * 1.3), Vector3(0.4, 2.6, length))


## House whose ground floor can be entered: walls, floor, ceiling, and ordinary storeys on top.
## `openings` are cut into the street front, positions relative to the middle of the house.
func _open_house(x: float, side: float, w: float, floors: int, inner: String, floor_mat: String, openings: Array[Rect2],
		style := CityFacades.Style.PALACE, wall := "ashlar") -> void:
	var front := side * (FRONT + 0.25)
	var back := side * (FRONT + DEPTH - 0.25)
	var moved: Array[Rect2] = []
	for o in openings:
		moved.append(Rect2(o.position + Vector2(x, 0), o.size))
	var near_mat := wall if side > 0.0 else inner
	var far_mat := inner if side > 0.0 else wall
	kit.wall(X, front, x - w * 0.5, x + w * 0.5, 0.0, FLOOR, near_mat, far_mat, moved)
	kit.wall(X, back, x - w * 0.5, x + w * 0.5, 0.0, FLOOR, inner if side > 0.0 else "cream", "cream" if side > 0.0 else inner)
	var z0 := minf(front, back) + 0.25
	var z1 := maxf(front, back) - 0.25
	kit.wall(Z, x - w * 0.5 + 0.25, z0, z1, 0.0, FLOOR, "cream", inner)
	kit.wall(Z, x + w * 0.5 - 0.25, z0, z1, 0.0, FLOOR, inner, "cream")
	var middle := side * (FRONT + DEPTH * 0.5)
	kit.block(floor_mat, MeshKit.at(Vector3(x, 0.02, middle)), Vector3(w - 0.4, 0.06, DEPTH - 0.1), "wood" if floor_mat in ["floorboards", "parquet"] else "stone")
	kit.block("cream", MeshKit.at(Vector3(x, FLOOR - 0.15, middle)), Vector3(w - 0.4, 0.3, DEPTH - 0.4))
	for s: float in [-1.0, 1.0]:
		kit.cornice(Z, x + s * (w * 0.5 - 0.5), -s, z0, z1, FLOOR - 0.3, "marble")
	kit.cornice(X, back - side * 0.25, -side, x - w * 0.5 + 0.5, x + w * 0.5 - 0.5, FLOOR - 0.3, "marble")
	kit.chunk += "_front"
	c.town_house(Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), Vector3(x, 0, side * FRONT)), w, DEPTH, floors - 1, style, wall, FLOOR)


# --- street -------------------------------------------------------------------------------------

func _street() -> void:
	kit.chunk = "street"
	kit.box("flagstone", MeshKit.at(Vector3(112.4, 0.0, 0)), Vector3(87.0, 0.02, 11.9))
	kit.box("flagstone", MeshKit.at(Vector3(107, 0.0, -13.9)), Vector3(17.0, 0.02, 16.0))
	for s: float in [-1.0, 1.0]:  # Raised pavements along the houses.
		for part: Vector2 in ([Vector2(69, 156)] if s > 0.0 else [Vector2(69, 98.3), Vector2(115.7, 156)]):
			kit.block("marble", MeshKit.at(Vector3((part.x + part.y) * 0.5, 0.0, s * 7.5)), Vector3(part.y - part.x, 0.16, 3.2), "stone", 0.03)
			kit.box("mosaic", MeshKit.at(Vector3((part.x + part.y) * 0.5, 0.081, s * 7.62)), Vector3(part.y - part.x - 0.4, 0.012, 2.5))
	for part: Array in [[69.0, 84.0, 1.0], [84.0, 99.0, 1.0], [99.0, 114.0, 1.0], [114.0, 129.0, 1.0], [129.0, 144.0, 1.0], [144.0, 156.0, 1.0], [69.0, 84.0, -1.0], [84.0, 98.3, -1.0], [115.7, 130.0, -1.0], [130.0, 143.0, -1.0], [143.0, 156.0, -1.0]]:
		_kerb(part[0], part[1], (part[2] as float) * 5.86, part[2])
	kit.chunk = "fine_street"
	for x: float in [79.0, 96.5, 121.0, 134.0, 150.0]:
		_manhole(Vector3(x, 0.01, -2.1 if int(x) % 2 else 1.6))
	for x: float in [74.5, 90.0, 127.5, 141.0]:
		_medallion(Vector3(x, 0.011, 0), 1.7)
	kit.chunk = "street"
	for i in 9:
		var x := 69.5 + i * 9.5
		_litter(Vector3(x, 0.02, -5.2), Vector3(x + 9.0, 0.02, -3.0), 13)
		_litter(Vector3(x, 0.02, 3.0), Vector3(x + 9.0, 0.02, 5.2), 13, ["petals_yellow", "petals_white", "petals"])
		_litter(Vector3(x, 0.012, -3.0), Vector3(x + 9.0, 0.012, 3.0), 8)
	for i in 7:
		for z: float in [-5.6, 5.6]:
			var p := Vector3(74 + i * 12.6, 0, z)
			if z < 0.0 and p.x > 97.0 and p.x < 117.0:
				continue
			kit.lathe("copper", MeshKit.at(p), [Vector2(0.32, 0), Vector2(0.28, 0.35), Vector2(0.1, 0.6), Vector2(0.075, 3.4), Vector2(0.2, 3.55)], 16)
			_vessel_lamp(kit, p + Vector3.UP * 3.5, 0.3, i % 2 == (0 if z < 0.0 else 1))
			kit.solid("metal", MeshKit.at(p + Vector3.UP * 1.5), Vector3(0.45, 3.0, 0.45))
	for p: Vector3 in [Vector3(80.5, 0, 5.4), Vector3(118.4, 0, 5.4), Vector3(131, 0, -5.4), Vector3(143.5, 0, 5.4), Vector3(143.5, 0, -5.4)]:
		_tub_tree(p)
	for x: float in [84.0, 100.0, 127.0, 140.0]:  # Bunting from house to house.
		_bunting(Vector3(x, 8.6, -FRONT), Vector3(x + 2.5, 8.8, FRONT))
	for b: Array in [[Vector3(80.6, 0, -4.2), 0.0], [Vector3(93.0, 0, 4.2), 180.0], [Vector3(137.2, 0, 4.2), 180.0], [Vector3(146.0, 0, 10.6), 60.0], [Vector3(150.8, 0, -18.6), 0.0]]:
		_bench(MeshKit.at(b[0], Vector3(0, b[1], 0)))
	_plum_cart(Vector3(120.5, 0, -3.8))


func _tub_tree(p: Vector3) -> void:
	kit.lathe("marble", MeshKit.at(p), [Vector2(0.75, 0), Vector2(0.9, 0.6), Vector2(0.95, 0.7), Vector2(0.78, 0.7), Vector2(0.72, 0.58), Vector2(0, 0.58)], 20)
	kit.lathe("soil", MeshKit.at(p), [Vector2(0.75, 0.62), Vector2(0.4, 0.67), Vector2(0, 0.7)], 20)
	kit.tube("bark", [p + Vector3.UP * 0.5, p + Vector3(0.03, 1.2, -0.02), p + Vector3(-0.02, 1.9, 0.02), p + Vector3.UP * 2.5], 0.075, 9)
	kit.lathe("bark", MeshKit.at(p), [Vector2(0.15, 0.62), Vector2(0.1, 0.74), Vector2(0.076, 0.95)], 9)
	var before := kit.chunk
	kit.chunk = "fine_tub%d" % int(p.x / 12.0)
	c.blooms(p + Vector3.UP * 0.66, Vector2(1.1, 1.1), 34, Basis.IDENTITY, 0.16, ["leaves", "petals_white"])
	kit.chunk = before
	c.foliage(p + Vector3.UP * 3.2, 1.0, 650)
	kit.solid("stone", MeshKit.at(p + Vector3.UP * 1.2), Vector3(1.5, 2.4, 1.5))


func _bunting(a: Vector3, b: Vector3) -> void:
	var points := PackedVector3Array()
	for i in 17:
		var u := i / 16.0
		points.append(a.lerp(b, u) + Vector3.DOWN * 1.5 * 4.0 * u * (1.0 - u))
	kit.tube("gold", points, 0.015, 4)
	for i in 16:
		var p := points[i]
		var q := points[i + 1]
		var tip := (p + q) * 0.5 + Vector3(0.08 * sin(i * 1.7), -0.62, 0)
		var mat: String = ["canvas_cloth_wine", "canvas_cream", "canvas_red", "canvas_ochre"][i % 4]
		kit.quad(mat, p, q, tip, tip, Vector3.RIGHT, [Vector2(0, 0), Vector2(p.distance_to(q), 0), Vector2(0.2, 0.62), Vector2(0.2, 0.62)], Vector2.ZERO)


func _bench(xf: Transform3D) -> void:
	for z in 3:
		kit.box("walnut", xf * MeshKit.at(Vector3(0, 0.46, z * 0.16 - 0.16)), Vector3(1.9, 0.045, 0.13), 0.01)
		kit.box("walnut", xf * MeshKit.at(Vector3(0, 0.62 + z * 0.16, -0.3 - z * 0.035), Vector3(-12, 0, 0)), Vector3(1.9, 0.12, 0.04), 0.01)
	for x: float in [-0.8, 0.8]:
		kit.tube("copper", [xf * Vector3(x, 0, 0.18), xf * Vector3(x, 0.44, 0.14), xf * Vector3(x, 0.44, -0.24), xf * Vector3(x, 1.0, -0.38)], 0.03, 8)
		kit.tube("copper", [xf * Vector3(x, 0, -0.34), xf * Vector3(x, 0.44, -0.24)], 0.03, 8)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.45, -0.05)), Vector3(1.95, 0.9, 0.65))


## Full to the brim: nobody buys plums any more.
func _plum_cart(p: Vector3) -> void:
	var xf := MeshKit.at(p, Vector3(0, 12, 0))
	kit.block("walnut", xf * MeshKit.at(Vector3(0, 0.8, 0)), Vector3(2.4, 0.3, 1.2), "wood", 0.03)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.6, 0)), Vector3(2.4, 1.2, 1.2))
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.68, 0.68]:
			var wheel := xf * MeshKit.at(Vector3(x, 0.42, z), Vector3(90, 0, 0))
			kit.torus("walnut", wheel, 0.38, 0.035, 24, 6)
			for s in 4:
				kit.box("walnut", wheel * MeshKit.at(Vector3.ZERO, Vector3(0, s * 45, 0)), Vector3(0.74, 0.03, 0.04))
	for x: float in [-1.1, 1.1]:
		kit.tube("gold", [xf * Vector3(x, 0.95, -0.5), xf * Vector3(x, 2.4, -0.5)], 0.025, 8)
	_awning(xf * MeshKit.at(Vector3(0, -0.85, -0.85)), 2.6, "violet", 1.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 3:
		kit.box("floorboards", xf * MeshKit.at(Vector3(-0.78 + i * 0.78, 1.02, 0.05), Vector3(10, 0, 0)), Vector3(0.7, 0.16, 0.9), 0.02)
		for n in 150:
			kit.sphere("plum", xf * Vector3(-0.78 + i * 0.78 + rng.randf_range(-0.28, 0.28), 1.12 + rng.randf() * 0.13, 0.05 + rng.randf_range(-0.36, 0.36)), 0.042, 8)
	_sign("PFLAUMEN\numsonst", xf * MeshKit.at(Vector3(0, 0.82, 0.61)), 0.13, Color(0.9, 0.78, 0.5))


func _west_gate() -> void:
	kit.chunk = "west_gate"
	for s: float in [-1.0, 1.0]:
		kit.block("ashlar", MeshKit.at(Vector3(66.3, 5.5, s * 13.2)), Vector3(3.6, 11.0, 19.0), "stone", 0.05)
		kit.moulding("rubble", MeshKit.at(Vector3(66.3, 0, s * 13.2)), 3.6, 19.0, [Vector2(0.2, 0.0), Vector2(0.2, 0.9), Vector2(0.12, 0.98), Vector2(0.12, 1.1), Vector2(0.0, 1.2)])
		kit.moulding("trim", MeshKit.at(Vector3(66.3, 8.9, s * 13.2)), 3.6, 19.0, CityFacades.scaled(CityFacades.STRING, 0.2, 0.3))
		kit.moulding("trim", MeshKit.at(Vector3(66.3, 10.5, s * 13.2)), 3.6, 19.0, CityFacades.scaled(CityFacades.CROWN, 0.55, 0.75))
		var wall := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(68.1, 0, s * 13.2))
		for z: float in [-8.0, 0.4]:
			_arms(wall * MeshKit.at(Vector3(-s * z * 0.92 if z < 0.0 else s * 0.2, 9.85, 0.0)), 0.36)
		for z in 7:
			c.festoon(wall * MeshKit.at(Vector3((z - 3) * 2.6, 9.95, 0.03)), 1.5, 0.32, "gold")
		c.sash(wall * MeshKit.at(Vector3(s * 0.2, 2.6, 0.02)), 1.6, 3.9, "arch", "trim", "", true)
		c.sash(wall * MeshKit.at(Vector3(-s * 4.6, 2.6, 0.02)), 1.3, 3.4, "gable", "trim", "", true)
		for z: float in [-8.9, -7.2, -2.6, 2.7]:
			c.pilaster(wall * MeshKit.at(Vector3(-s * z, 1.15, 0.0)), 7.7, 0.62)
		for i in 9:  # Vases along the top.
			c.urn(Vector3(66.9, 11.3, s * (8.4 + i * 1.75)), 0.55)
		for z: float in [4.4, 6.6, 8.6]:
			kit.lathe("marble", MeshKit.at(Vector3(68.4, 1.0, s * z)), [Vector2(0.4, 0), Vector2(0.4, 0.3), Vector2(0.28, 0.5), Vector2(0.23, 8.6), Vector2(0.4, 9.0), Vector2(0.44, 9.4)], 18)
		c.bell(Vector3(66.3, 11.3, s * 5.4), 2.0, 7.5)
	kit.box("marble", MeshKit.at(Vector3(66.3, 9.6, 0)), Vector3(3.6, 3.2, 7.6))
	var front := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(68.1, 0, 0))
	kit.surround("trim", front, [Vector2(-3.75, 0), Vector2(-3.75, 7.95), Vector2(3.75, 7.95), Vector2(3.75, 0)], [Vector2(-0.02, 0.0), Vector2(-0.02, 0.12), Vector2(0.1, 0.16), Vector2(0.14, 0.26), Vector2(0.34, 0.26), Vector2(0.4, 0.16), Vector2(0.5, 0.12), Vector2(0.52, 0.0)])
	kit.moulding("trim", MeshKit.at(Vector3(66.3, 10.5, 0)), 3.6, 7.6, CityFacades.scaled(CityFacades.CROWN, 0.6, 0.75), 2)
	_arms(front * MeshKit.at(Vector3(0, 11.9, -0.2)), 0.85)
	for s: float in [-1.0, 1.0]:
		c.bracket(front * MeshKit.at(Vector3(s * 3.3, 10.6, 0)), 0.5, 1.1, 0.4)
		c.festoon(front * MeshKit.at(Vector3(s * 2.3, 10.75, 0.05)), 1.7, 0.35, "gold")
	c.bell(Vector3(66.3, 11.3, 0), 3.0, 12.0)
	kit.block("walnut", MeshKit.at(Vector3(66.6, 4.0, 0)), Vector3(0.4, 8.0, 7.4), "wood")
	for s: float in [-1.0, 1.0]:
		for y in 4:
			kit.box("gold", MeshKit.at(Vector3(66.83, 1.0 + y * 2.0, s * 1.8)), Vector3(0.06, 0.12, 3.3), 0.02)
			for z in 5:
				kit.sphere("gold", Vector3(66.86, 1.0 + y * 2.0, s * (0.4 + z * 0.7)), 0.07, 8)
		kit.torus("gold", MeshKit.at(Vector3(66.9, 2.0, s * 0.45), Vector3(0, 0, 90)), 0.2, 0.025, 24, 8)
	_sign("ANKUNFT\nRückkehr nicht vorgesehen", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(68.13, 9.6, 0)), 0.36, Color(0.2, 0.12, 0.05))
	# Lectern with the visitor's pass.
	kit.lathe("copper", MeshKit.at(Vector3(70.6, 0, -1.9)), [Vector2(0.32, 0), Vector2(0.28, 0.1), Vector2(0.06, 0.2), Vector2(0.05, 1.0)], 16)
	kit.box("walnut", MeshKit.at(Vector3(70.6, 1.03, -1.9)), Vector3(0.55, 0.05, 0.5), 0.015)
	kit.solid("wood", MeshKit.at(Vector3(70.6, 0.5, -1.9)), Vector3(0.45, 1.0, 0.45))
	_paper(Vector3(70.6, 1.06, -1.9), 90.0, "visitor_pass")


func _house_rows() -> void:
	const S := CityFacades.Style
	for lot: Array in [
			[76.0, NORTH, 4, S.BRICK, "brick", ["BLUMEN FÜR NIEMANDEN", "flowers", "board_green", "sail_red"], ["HÜTE, LEICHT", "hats", "board", "board_blue", true]],
			[122.5, NORTH, 5, S.NOUVEAU, "sage", ["VERGESSEN & SÖHNE", "vessels", "board", "cloth_wine", true], ["FOTOGRAFIE OHNE NAMEN", "photos", "board_blue", "bluegrey"]],
			[138.0, NORTH, 4, S.GABLE, "ochre", ["TEE & TROST", "tea", "board_green", "copper"], ["WÄSCHEREI REUE", "laundry", "board_blue", "sail_red"]],
			[91.5, SOUTH, 5, S.BRICK, "brick", ["UHREN, STEHEND", "clocks", "board", "cloth_wine"], ["SCHLAFWAREN", "sleep", "board_blue", "velvet", true]],
			[122.5, SOUTH, 4, S.PALACE, "bluegrey", ["FEINE GEFÄSSE", "vessels", "board_green", "sail_red", true], ["POST. NUR EINGANG", "parcels", "board", "ochre"]],
			[138.0, SOUTH, 5, S.BRICK, "rose", ["SPARKASSE FÜR KUMMER", "bank", "board", "copper"], ["ZAHNARZT UND TRÄUME", "teeth", "board_green", "sail_red", true]]]:
		kit.chunk = "house_%d_%s" % [lot[0], "n" if lot[1] < 0.0 else "s"]
		_solid_house(lot[0], lot[1], lot[2], lot[3], lot[4], lot[5], lot[6])
	# The gaps between houses: garden walls with ivy, a lantern and a blind arch.
	kit.chunk = "gaps"
	for side: float in [NORTH, SOUTH]:
		for x: float in ([83.75, 130.25] if side < 0.0 else [83.75, 99.25, 114.75, 130.25]):
			var xf := Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), Vector3(x, 0, side * 10.1))
			kit.block("brick", MeshKit.at(Vector3(x, 2.2, side * 10.5)), Vector3(2.2, 4.4, 0.8), "stone")
			kit.box("trim", MeshKit.at(Vector3(x, 4.5, side * 10.5)), Vector3(2.3, 0.25, 1.1), 0.03)
			c.sash(xf * MeshKit.at(Vector3(0, 0.95, 0)), 1.0, 2.3, "arch")
			for s: float in [-1.0, 1.0]:
				c.urn(xf * Vector3(s * 0.8, 4.6, -0.4), 0.6)
			_ivy(xf * MeshKit.at(Vector3(0, 1.4, 0)), Vector2(2.2, 3.3), int(x))
			_ivy(xf * MeshKit.at(Vector3(0, 4.4, 0.0)), Vector2(2.2, 0.7), int(x) + 1)


## Everything that is not a house: monument, greenery, kiosks, posters, flags, lights.
func _dress_avenue() -> void:
	_monument(Vector3(107, 0, -0.6))
	var mixes := [["petals", "petals_white"], ["petals_yellow", "petals"], ["petals_pink", "petals_white"], ["violet", "petals_yellow"]]
	var beds: Array = [[78.4, -5.35, 4.2], [82.9, -5.35, 3.4], [128.0, -5.35, 3.2], [140.6, -5.35, 3.6], [84.0, 5.35, 3.6], [90.2, 5.35, 3.8], [95.2, 5.35, 3.2], [121.4, 5.35, 3.4], [128.6, 5.35, 3.0], [134.2, 5.35, 3.4], [140.2, 5.35, 3.4]]
	for i in beds.size():
		_flower_bed(Vector3(beds[i][0], 0, beds[i][1]), beds[i][2], mixes[i % 4])
	kit.chunk = "kiosks"
	_sweet_stall(MeshKit.at(Vector3(101.0, 0, -11.2), Vector3(0, 35, 0)))
	_newsstand(MeshKit.at(Vector3(131.4, 0, 5.7), Vector3(0, 180, 0)))
	_street_clock(Vector3(115.2, 0, 4.9))
	_fountain(Vector3(149.6, 0, 13.4))
	var gold := Color(1.0, 0.86, 0.55)
	var red := Color(0.4, 0.03, 0.02)
	_advert_column(Vector3(114.2, 0, -7.2), [[-90.0, "WIEGE DICH TÄGLICH", "Ein leichter Bürger ist ein guter Bürger.", "cream_flat", red, "scale"], [0.0, "ABENDFEST", "Musik. Tanz. Danach nichts mehr.", "sail_red", gold, "sun"],
			[90.0, "SIE LÄCHELN JA GAR NICHT", "Gesichter nach Maß hilft.", "board_blue", gold, "face"], [180.0, "GIB ES AB", "Annahme rund um die Uhr", "board_green", gold, "vessel"]])
	_advert_column(Vector3(145.2, 0, 6.6), [[-90.0, "DIE KRONE", "Nur für Leichte", "board_blue", gold, "sun"], [180.0, "NICHT NACH UNTEN SEHEN", "Da ist nichts. Da war nie etwas.", "cream_flat", red, "vessel"], [0.0, "GIB ES AB", "Annahme rund um die Uhr", "board_green", gold, "vessel"]])
	# The belvedere: house ends with windows, advertising and ivy, tubs and benches around the fountain.
	kit.chunk = "belvedere_ends"
	for side: float in [NORTH, SOUTH]:
		var flank := MeshKit.at(Vector3(144.8, 0, side * (FRONT + DEPTH * 0.5)), Vector3(0, 90, 0))
		kit.box("trim", flank * MeshKit.at(Vector3(0, 0.4, 0.08)), Vector3(DEPTH, 0.8, 0.24), 0.03)
		for x: float in [-3.3, 3.3]:
			c.sash(flank * MeshKit.at(Vector3(x, 1.1, 0)), 1.25, 2.5, "arch", "trim", "", true, side > 0.0)
		_ivy(flank * MeshKit.at(Vector3(-1.6 * side, 0, 0.02)), Vector2(1.5, 8.0), 70 + int(side))
		_banner(flank * MeshKit.at(Vector3(0, 13.0, 0.1)), 2.2, 6.0, "board_green" if side < 0.0 else "cloth_wine")
	_poster(MeshKit.at(Vector3(144.86, 2.1, -13.6), Vector3(0, 90, 0)), Vector2(1.2, 1.75), "AUSBLICK", "Bitte nur nach oben.", "board_blue", gold, "sun")
	_poster(MeshKit.at(Vector3(144.86, 2.1, 13.7), Vector3(0, 90, 0)), Vector2(1.2, 1.75), "WASSER VERGISST", "Trinken Sie ruhig zweimal.", "board_green", gold, "vessel")
	for p: Vector3 in [Vector3(154.0, 0, 8.4), Vector3(154.0, 0, 19.6), Vector3(146.4, 0, 19.8), Vector3(154.0, 0, -8.0), Vector3(154.0, 0, -19.8)]:
		_tub_tree(p)
	for p: Vector3 in [Vector3(146.6, 0, 16.4), Vector3(152.6, 0, 17.2), Vector3(153.2, 0, 10.4), Vector3(146.4, 0, -16.4), Vector3(153.4, 0, -14.0)]:
		c.urn(p, 1.35)
		c.blooms(p + Vector3.UP * 1.35, Vector2(1.0, 1.0), 110, Basis.IDENTITY, 0.4)
		kit.solid("stone", MeshKit.at(p + Vector3.UP * 0.7), Vector3(0.9, 1.4, 0.9))
	_bench(MeshKit.at(Vector3(150.0, 0, 18.2), Vector3(0, 180, 0)))
	# Between the shops: things that stand around.
	kit.chunk = "clutter"
	for it: Array in [[Vector3(83.7, 0.08, -8.6), 0.0, "crates"], [Vector3(114.9, 0.08, 8.5), 180.0, "luggage"], [Vector3(130.3, 0.08, 8.6), 180.0, "churns"], [Vector3(130.2, 0.08, -8.6), 0.0, "luggage"], [Vector3(99.0, 0.08, 8.6), 180.0, "crates"]]:
		_clutter(MeshKit.at(it[0], Vector3(0, it[1], 0)), it[2])
	kit.chunk = "balloons"
	for it: Vector3 in [Vector3(102.1, 1.9, -10.4), Vector3(130.2, 2.1, 6.6), Vector3(152.6, 1.6, 17.2), Vector3(119.4, 1.6, -4.3), Vector3(85.9, 1.0, 5.4)]:
		_balloons(it, 11)
	# Flags on the square and along the avenue, names on the roofs.
	kit.chunk = "flags"
	for s: float in [-1.0, 1.0]:
		var flank := MeshKit.at(Vector3(107.0 + s * 8.65, 0, -14.0), Vector3(0, -s * 90.0, 0))
		_banner(flank * MeshKit.at(Vector3(0, 10.4, 0.1)), 2.4, 6.4)
		kit.box("trim", flank * MeshKit.at(Vector3(0, 0.45, 0.08)), Vector3(10.0, 0.9, 0.24), 0.03)
		for x: float in [-3.2, 0.0, 3.2]:
			c.sash(flank * MeshKit.at(Vector3(x, 1.15, 0.0)), 1.25, 2.5, "arch", "trim", "", x != 0.0, x == 0.0)
		_ivy(flank * MeshKit.at(Vector3(-3.4, 0, 0.05)), Vector2(2.4, 7.5), 40 + int(s))
		_ivy(flank * MeshKit.at(Vector3(3.6, 0, 0.05)), Vector2(2.0, 5.0), 50 + int(s))
	_poster(MeshKit.at(Vector3(115.56, 2.1, -12.4), Vector3(0, -90, 0)), Vector2(1.15, 1.7), "WIR SIND OBEN", "Unten gibt es nicht mehr.", "sail_red", gold, "sun")
	_poster(MeshKit.at(Vector3(98.44, 2.1, -15.6), Vector3(0, 90, 0)), Vector2(1.15, 1.7), "GIB ES AB", "Kummer, Schuld, Namen. Annahme rund um die Uhr.", "board_blue", gold, "vessel")
	for f: Array in [[Vector3(84.0, 11.4, -8.2), 0.0], [Vector3(84.0, 11.4, 8.2), 180.0], [Vector3(130.3, 11.4, -8.2), 0.0], [Vector3(130.3, 11.4, 8.2), 180.0], [Vector3(99.3, 11.4, 8.2), 180.0], [Vector3(114.7, 11.4, 8.2), 180.0]]:
		_banner(MeshKit.at(f[0], Vector3(0, f[1], 0)), 1.5, 5.2, "cloth_wine" if f[1] > 0.0 else "board_green")
	_roof_sign(MeshKit.at(Vector3(122.5, 24.0, -9.6)), "VERGESSEN & SÖHNE", 12.0, 1.5)
	_roof_sign(MeshKit.at(Vector3(91.5, 24.4, 9.6), Vector3(0, 180, 0)), "UHREN, STEHEND", 10.5, 1.5)
	kit.chunk = "lights"
	for x: float in [80.0, 92.0, 121.0, 128.0, 136.0]:
		_lights(Vector3(x, 7.4, -FRONT), Vector3(x + 1.5, 7.4, FRONT), 1.1)
	kit.chunk = "baskets"
	for i in 7:
		for z: float in [-5.6, 5.6]:
			var p := Vector3(74 + i * 12.6, 3.15, z)
			if z < 0.0 and p.x > 97.0 and p.x < 117.0:
				continue
			for s: float in [-1.0, 1.0]:
				kit.tube("copper", [p + Vector3(0, 0.1, 0), p + Vector3(s * 0.35, 0.28, 0), p + Vector3(s * 0.7, 0.15, 0)], 0.025, 5)
				_hanging_basket(p + Vector3(s * 0.7, 0.15, 0), 0.25)



func _solid_house(x: float, side: float, floors: int, style: CityFacades.Style, wall: String, left: Array, right: Array) -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), Vector3(x, 0, side * FRONT))
	c.town_house(xf, 13.6, DEPTH, floors, style, wall)
	kit.solid("stone", xf * MeshKit.at(Vector3(0, 4, -DEPTH * 0.5)), Vector3(13.9, 8, DEPTH + 0.3))
	kit.chunk += "_shops"
	_shop(xf * MeshKit.at(Vector3(-3.4, 0, 0.1)), 6.5, left[0], left[1], left[2], left[3], left.size() > 4)
	_shop(xf * MeshKit.at(Vector3(3.4, 0, 0.1)), 6.5, right[0], right[1], right[2], right[3], right.size() > 4)
	_trade_sign(xf * MeshKit.at(Vector3(-6.62, 4.95, 0.2)), left[1], left[0].split(" ")[0].trim_suffix(","), left[2])
	_trade_sign(xf * MeshKit.at(Vector3(6.62, 4.95, 0.2)), right[1], right[0].split(" ")[0].trim_suffix("."), right[2])



# --- mask maker ---------------------------------------------------------------------------------

## Porcelain evening face looking along +Z of `xf`. The same mould the residents wear.
func _face(k: MeshKit, xf: Transform3D, size := 1.0, smile := 0.0, detail := 16) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var r := minf(Vector2(u, v).length(), 1.0)
		var x := u * 0.083 * (1.0 - 0.26 * smoothstep(-0.12, -0.95, v))
		var y := v * 0.122
		var z := 0.092 * sqrt(maxf(1.0 - r * r, 0.0))
		z += 0.017 * exp(-pow(x / 0.0105, 2.0)) * smoothstep(0.03, -0.018, y) * smoothstep(-0.036, -0.022, y)
		z += 0.007 * exp(-(pow(x / 0.017, 2.0) + pow((y + 0.052) / 0.01, 2.0)))
		for eye: float in [-0.032, 0.032]:
			z -= 0.011 * exp(-(pow((x - eye) / 0.02, 2.0) + pow((y - 0.016) / 0.014, 2.0)))
			z += 0.005 * exp(-(pow((x - eye) / 0.013, 2.0) + pow((y - 0.013) / 0.008, 2.0)))
		return Vector3(x, y, z) * size
	for ring in detail / 2:
		for s in detail:
			var p: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(s, ring), Vector2i(s + 1, ring), Vector2i(s + 1, ring + 1), Vector2i(s, ring + 1)]:
				var a := TAU * corner.x / detail
				var r := pow(float(corner.y) / (detail / 2), 0.8)
				p.append(at.call(sin(a) * r, cos(a) * r))
			var n: Array[Vector3] = []
			for q in p:
				n.append((xf.basis * Vector3(q.x * 1.3, q.y * 0.7, q.z + 0.03 * size)).normalized())
			k.triangle("porcelain", xf * p[0], xf * p[1], xf * p[2], n[0], n[1], n[2])
			k.triangle("porcelain", xf * p[0], xf * p[2], xf * p[3], n[0], n[2], n[3])
	for s: float in [-1.0, 1.0]:
		var lash := PackedVector3Array()
		var brow := PackedVector3Array()
		for i in 5:
			var d := (i - 2) / 2.0
			var lid: Vector3 = at.call(s * (0.032 + d * 0.016) / 0.083, (0.008 - 0.004 * (1.0 - d * d)) / 0.122)
			lash.append(xf * (lid + Vector3(0, 0, 0.0015 * size)))
			var high: Vector3 = at.call(s * (0.032 + d * 0.019) / 0.083, (0.041 + 0.005 * (1.0 - d * d)) / 0.122)
			brow.append(xf * (high + Vector3(0, 0, 0.001 * size)))
		k.tube("lash", lash, 0.0016 * size, 4)
		k.tube("lash", brow, 0.0013 * size, 4)
	var mouth := PackedVector3Array()
	for i in 7:
		var d := (i - 3) / 3.0
		var lip: Vector3 = at.call(d * 0.02 / 0.083, (-0.052 + smile * 0.006 * d * d) / 0.122)
		mouth.append(xf * (lip + Vector3(0, 0, 0.001 * size)))
	k.tube("lips", mouth, 0.0036 * size, 5)
	var rim := PackedVector3Array()
	for i in 25:
		rim.append(xf * at.call(sin(TAU * i / 24.0), cos(TAU * i / 24.0)))
	k.tube("gold", rim, 0.0025 * size, 4)


func _mask_shop() -> void:
	kit.chunk = "mask_shop"
	const MX := 91.5
	var openings: Array[Rect2] = [Rect2(-0.9, 0.0, 1.8, 2.9), Rect2(-5.6, 0.75, 3.8, 2.2), Rect2(1.8, 0.75, 3.8, 2.2)]
	_open_house(MX, NORTH, 13.6, 5, "damask", "parquet", openings)
	_mask_parlour(MX)
	kit.chunk = "mask_shop"
	for o in openings:
		var there := Rect2(o.position + Vector2(MX, 0), o.size)
		if o.position.y > 0.0:
			kit.window(X, -9.25, there, 3, 2)
			kit.quad("shop_glass", Vector3(there.position.x, there.position.y, -9.2), Vector3(there.end.x, there.position.y, -9.2), Vector3(there.end.x, there.end.y, -9.2), Vector3(there.position.x, there.end.y, -9.2), Vector3.BACK)
		else:
			kit.casing("walnut", X, -9.25, there, 0.66, 0.18)
	kit.box("walnut", MeshKit.at(Vector3(MX, 3.75, -8.85)), Vector3(11.8, 0.8, 0.3), 0.03)
	_sign("GESICHTER NACH MASS", MeshKit.at(Vector3(MX, 3.78, -8.68)), 0.5, Color(1.0, 0.82, 0.48))
	_awning(MeshKit.at(Vector3(MX - 3.7, -0.15, -9.0)), 4.0, "cloth_wine", 1.1)
	_awning(MeshKit.at(Vector3(MX + 3.7, -0.15, -9.0)), 4.0, "cloth_wine", 1.1)
	# Faces for sale: shop windows, back wall, side walls.
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var p := Vector3(MX + s * 3.7 + (i - 1.5) * 0.85, 0.8, -9.95)
			kit.lathe("walnut", MeshKit.at(p), [Vector2(0.11, 0), Vector2(0.03, 0.05), Vector2(0.025, 0.42), Vector2(0.05, 0.46)], 12)
			_face(kit, MeshKit.at(p + Vector3(0, 0.62, 0.02), Vector3(-6, (i - 1.5) * 8.0, 0)), 1.15, 0.6 * (i % 3) - 0.3)
		kit.block("walnut", MeshKit.at(Vector3(MX + s * 3.7, 0.74, -9.95)), Vector3(3.9, 0.08, 0.7), "wood", 0.015)
	for row in 3:
		for i in 13:
			if absi(i - 6) < 2:
				continue
			var p := Vector3(MX + (i - 6) * 0.9, 1.65 + row * 0.62, -18.42)
			_face(kit, MeshKit.at(p, Vector3(-4, 0, sin(i * 7.0 + row) * 4.0)), 1.25, sin(i * 3.0 + row * 5.0), 12)
			kit.sphere("gold", p + Vector3(0, 0.2, 0.02), 0.012, 6)
	for s: float in [-1.0, 1.0]:
		for i in 8:
			_face(kit, Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(MX + s * 6.24, 2.0 + 0.7 * (i % 2), -17.4 + i * 0.95)), 1.3, cos(i * 2.0), 12)
	# The mould all faces are cast from: large, dark, exact.
	kit.box("walnut", MeshKit.at(Vector3(MX, 2.45, -18.44)), Vector3(1.9, 2.5, 0.1), 0.03)
	kit.box("cloth_wine", MeshKit.at(Vector3(MX, 2.45, -18.38)), Vector3(1.66, 2.26, 0.03))
	_face(kit, MeshKit.at(Vector3(MX, 2.6, -18.36)), 7.0, 0.0, 28)
	kit.box("gold", MeshKit.at(Vector3(MX, 1.42, -18.34)), Vector3(0.9, 0.14, 0.02), 0.005)
	_sign("DER ABDRUCK. Leihgabe des Hauses Vaelmont.", MeshKit.at(Vector3(MX, 1.42, -18.325)), 0.05, Color(0.1, 0.05, 0.02))
	# Counter with the three faces on offer.
	kit.block("mahogany", MeshKit.at(Vector3(MX, 0.55, -14.6)), Vector3(5.0, 1.0, 0.8), "wood", 0.03)
	kit.box("marble", MeshKit.at(Vector3(MX, 1.07, -14.6)), Vector3(5.2, 0.06, 0.95), 0.02)
	kit.panelling(X, -14.2, 1.0, MX - 2.5, MX + 2.5, [], 0.95, "mahogany")
	for i in 3:
		var stand := _add(Node3D.new(), "Face%d" % i, MeshKit.at(Vector3(MX - 1.3 + i * 1.3, 1.1, -14.5)))
		var k := kit.part(stand)
		k.lathe("gold", MeshKit.at(Vector3.ZERO), [Vector2(0.13, 0), Vector2(0.11, 0.03), Vector2(0.02, 0.06), Vector2(0.018, 0.2)], 16)
		_face(k, MeshKit.at(Vector3(0, 0.34, 0.0), Vector3(-8, 0, 0)), 1.25, [1.0, 0.3, -0.4][i], 24)
		k.flush()
		city.faces.append(_spot("Body", MeshKit.at(Vector3(0, 0.28, 0.05)), Vector3(0.42, 0.62, 0.35), ["Das zufriedene Gesicht aufsetzen", "Das dankbare Gesicht aufsetzen", "Das fraglose Gesicht aufsetzen"][i], stand))
		_sign(["zufrieden", "dankbar", "fraglos"][i], MeshKit.at(Vector3(MX - 1.3 + i * 1.3, 0.93, -14.16)), 0.08, Color(1.0, 0.82, 0.48))
	_paper(Vector3(MX + 2.2, 1.1, -14.5), 185.0, "mask_prices")
	# Workbench: slip, brushes, blanks without eyes.
	kit.block("floorboards", MeshKit.at(Vector3(MX + 5.2, 0.86, -15.6)), Vector3(1.5, 0.08, 3.6), "wood", 0.02)
	kit.solid("wood", MeshKit.at(Vector3(MX + 5.2, 0.45, -15.6)), Vector3(1.4, 0.9, 3.5))
	for z: float in [-17.2, -14.0]:
		for x: float in [4.6, 5.8]:
			kit.box("wood", MeshKit.at(Vector3(MX + x, 0.42, z)), Vector3(0.09, 0.84, 0.09), 0.01)
	for i in 5:
		kit.lathe("porcelain", MeshKit.at(Vector3(MX + 5.0 + 0.4 * (i % 2), 0.9, -17.0 + i * 0.35)), [Vector2(0.07, 0), Vector2(0.09, 0.13), Vector2(0.08, 0.14), Vector2(0.075, 0.03), Vector2(0, 0.03)], 14)
	_face(kit, MeshKit.at(Vector3(MX + 5.1, 0.92, -14.9), Vector3(-82, 20, 0)), 1.2, 0.0)
	_face(kit, MeshKit.at(Vector3(MX + 5.35, 0.92, -14.4), Vector3(-80, -50, 0)), 1.2, 0.0)
	_recorder(Vector3(MX + 5.2, 0.9, -15.3), -90.0, "lobwein")
	for x: float in [-3.2, 3.2]:
		kit.tube("gold", [Vector3(MX + x, 4.3, -13.2), Vector3(MX + x, 3.5, -13.2)], 0.02, 6)
		_vessel_lamp(kit, Vector3(MX + x, 2.95, -13.2), 0.24, false)
		_glow(Vector3(MX + x, 2.9, -13.0), Color(1.0, 0.72, 0.42), 2.6, 8.0, x > 0.0)
	_glow(Vector3(MX, 3.6, -16.4), Color(1.0, 0.66, 0.4), 1.5, 5.0)
	_zone("ZoneMasks", Vector3(MX, 2.2, -14), Vector3(12.6, 4.2, 9), &"ReverbRoom", 0.25)
	_probe(Vector3(MX, 2.2, -14), Vector3(13.0, 4.4, 9.4), Color(0.16, 0.12, 0.09))


# --- café ---------------------------------------------------------------------------------------

func _cafe_table(p: Vector3, umbrella: bool) -> void:
	kit.lathe("copper", MeshKit.at(p), [Vector2(0.28, 0), Vector2(0.24, 0.04), Vector2(0.04, 0.1), Vector2(0.035, 0.7)], 16)
	kit.cylinder("marble", MeshKit.at(p + Vector3.UP * 0.73), 0.46, 0.04, 32, 0.012)
	kit.solid("stone", MeshKit.at(p + Vector3.UP * 0.4), Vector3(0.6, 0.8, 0.6))
	for i in 2:
		var q := p + _polar(70.0 + i * 170.0, 0.24, 0.75)
		kit.lathe("porcelain", MeshKit.at(q), [Vector2(0.075, 0), Vector2(0.08, 0.012), Vector2(0.03, 0.012), Vector2(0.045, 0.06), Vector2(0.04, 0.06), Vector2(0, 0.045)], 16)
	if umbrella:
		kit.tube("gold", [p + Vector3.UP * 0.7, p + Vector3.UP * 2.75], 0.022, 8)
		for i in 8:
			var a := _polar(i * 45.0, 1.5, 2.25)
			var b := _polar(i * 45.0 + 45.0, 1.5, 2.25)
			var mat := "canvas_red" if i % 2 else "canvas_cream"
			var n := _polar(i * 45.0 + 22.5, 0.4, 1.0)
			var top := p + Vector3.UP * 2.75
			kit.quad(mat, p + a, p + b, top, top, n, [Vector2(0, 1.5), Vector2(1.15, 1.5), Vector2(0.57, 0), Vector2(0.57, 0)], Vector2.ZERO)
			kit.quad(mat, p + a, p + b, p + b + Vector3.DOWN * 0.17, p + a + Vector3.DOWN * 0.17, n * Vector3(1, 0, 1), [Vector2(0, 1.5), Vector2(1.15, 1.5), Vector2(1.15, 1.67), Vector2(0, 1.67)], Vector2.ZERO)


func _cafe() -> void:
	kit.chunk = "cafe"
	const CX := 107.0
	var openings: Array[Rect2] = [Rect2(-5.6, 0.0, 3.2, 3.1), Rect2(-1.6, 0.0, 3.2, 3.1), Rect2(2.4, 0.0, 3.2, 3.1)]
	_open_house(CX, SOUTH, 13.6, 4, "wallpaper", "parquet", openings, CityFacades.Style.NOUVEAU, "cream")
	_cafe_parlour(CX)
	kit.chunk = "cafe"
	for o in openings:
		kit.casing("walnut", X, 9.25, Rect2(o.position + Vector2(CX, 0), o.size), 0.66, 0.16)
	kit.box("walnut", MeshKit.at(Vector3(CX, 3.75, 8.85)), Vector3(11.8, 0.8, 0.3), 0.03)
	_sign("CAFÉ ABENDROT", MeshKit.at(Vector3(CX, 3.78, 8.68), Vector3(0, 180, 0)), 0.5, Color(1.0, 0.82, 0.48))
	_awning(MeshKit.at(Vector3(CX, 0.0, 9.0), Vector3(0, 180, 0)), 12.0, "sail_red", 1.9)
	kit.block("mahogany", MeshKit.at(Vector3(CX, 0.58, 16.4)), Vector3(8.0, 1.06, 0.8), "wood", 0.03)
	kit.box("marble", MeshKit.at(Vector3(CX, 1.13, 16.4)), Vector3(8.3, 0.07, 1.0), 0.02)
	kit.panelling(X, 16.0, -1.0, CX - 4.0, CX + 4.0, [], 1.0, "mahogany")
	for shelf in 4:
		kit.box("walnut", MeshKit.at(Vector3(CX, 1.3 + shelf * 0.62, 18.32)), Vector3(9.0, 0.05, 0.34), 0.01)
		for i in 30:
			var h := 0.24 + 0.1 * absf(sin(i * 2.3 + shelf))
			kit.lathe(["vessel", "book_b", "copper", "window_lit"][(i * 7 + shelf) % 4] if (i + shelf) % 5 else "porcelain", MeshKit.at(Vector3(CX - 4.3 + i * 0.297, 1.33 + shelf * 0.62, 18.32)),
					[Vector2(0.055, 0), Vector2(0.06, h * 0.6), Vector2(0.02, h * 0.75), Vector2(0.02, h)], 8)
	kit.lathe("gold", MeshKit.at(Vector3(CX + 2.6, 1.16, 16.4)), [Vector2(0.22, 0), Vector2(0.24, 0.1), Vector2(0.2, 0.5), Vector2(0.24, 0.56), Vector2(0.1, 0.75), Vector2(0.03, 0.9)], 24)
	kit.sphere("copper", Vector3(CX + 2.6, 2.1, 16.4), 0.06, 10)
	for t: Array in [[Vector3(CX - 4.0, 0.05, 12.6), false], [Vector3(CX + 3.8, 0.05, 12.8), false], [Vector3(CX - 3.6, 0.08, 6.9), true], [Vector3(CX + 0.6, 0.0, 5.3), true], [Vector3(CX + 4.4, 0.08, 6.8), true]]:
		_cafe_table(t[0], t[1])
	for s: Array in [[Vector3(CX - 4.0, 0.05, 13.5), 180.0], [Vector3(CX - 4.0, 0.05, 11.7), 0.0], [Vector3(CX + 3.8, 0.05, 13.7), 180.0], [Vector3(CX + 4.7, 0.05, 12.8), -90.0],
			[Vector3(CX - 4.5, 0.08, 6.9), 90.0], [Vector3(CX - 2.7, 0.08, 6.9), -90.0], [Vector3(CX + 1.5, 0.0, 5.3), -90.0], [Vector3(CX + 5.3, 0.08, 6.8), -90.0], [Vector3(CX + 3.5, 0.08, 6.8), 90.0]]:
		_chair(MeshKit.at(s[0], Vector3(0, s[1], 0)))
	_paper(Vector3(CX + 3.8, 0.81, 12.7), 30.0, "evening_paper")
	for x: float in [-3.6, 3.6]:
		kit.tube("gold", [Vector3(CX + x, 4.3, 13.6), Vector3(CX + x, 3.4, 13.6)], 0.02, 6)
		_vessel_lamp(kit, Vector3(CX + x, 2.85, 13.6), 0.24, false)
		_glow(Vector3(CX + x, 2.8, 13.4), Color(1.0, 0.6, 0.32), 2.4, 8.0, x < 0.0)
	_glow(Vector3(CX, 2.6, 17.4), Color(1.0, 0.55, 0.25), 1.2, 5.0)
	_zone("ZoneCafe", Vector3(CX, 2.2, 14), Vector3(12.6, 4.2, 9), &"ReverbRoom", 0.3)
	_probe(Vector3(CX, 2.2, 14), Vector3(13.0, 4.4, 9.4), Color(0.17, 0.1, 0.075))


# --- house number nine --------------------------------------------------------------------------

func _house_nine() -> void:
	kit.chunk = "house_nine"
	const HX := 76.0
	var openings: Array[Rect2] = [Rect2(-0.55, 0.0, 1.1, 2.3), Rect2(-4.9, 1.0, 1.8, 2.0), Rect2(3.1, 1.0, 1.8, 2.0)]
	_open_house(HX, SOUTH, 13.6, 4, "wallpaper", "floorboards", openings, CityFacades.Style.GABLE, "rose")
	for o in openings:
		var there := Rect2(o.position + Vector2(HX, 0), o.size)
		if o.position.y > 0.0:
			kit.window(X, 9.25, there, 2, 3)
		else:
			kit.casing("marble", X, 9.25, there, 0.66, 0.18)
	var front := MeshKit.at(Vector3(HX, 0, 9.0), Vector3(0, 180, 0))
	kit.box("trim", front * MeshKit.at(Vector3(-3.8, 0.4, 0.05)), Vector3(6.2, 0.8, 0.16), 0.02)
	kit.box("trim", front * MeshKit.at(Vector3(3.8, 0.4, 0.05)), Vector3(6.2, 0.8, 0.16), 0.02)
	for x: float in [-4.0, 4.0]:
		for s: float in [-1.0, 1.0]:
			kit.box("trim", front * MeshKit.at(Vector3(x + s * 1.02, 2.0, 0.06)), Vector3(0.22, 2.3, 0.16), 0.02)
			kit.box("shutter", front * MeshKit.at(Vector3(x + s * 1.5, 2.0, 0.05)), Vector3(0.7, 2.05, 0.07), 0.01)
			for i in 12:
				kit.box("shutter", front * MeshKit.at(Vector3(x + s * 1.5, 1.15 + i * 0.155, 0.1), Vector3(25, 0, 0)), Vector3(0.56, 0.11, 0.02))
		kit.box("trim", front * MeshKit.at(Vector3(x, 3.2, 0.12)), Vector3(2.6, 0.22, 0.34), 0.03)
		c.window_box(front * MeshKit.at(Vector3(x, 0.98, 0.1)), 1.9)
	for s: float in [-1.0, 1.0]:  # Porch.
		kit.lathe("trim", front * MeshKit.at(Vector3(s * 0.95, 0, 0.62)), [Vector2(0.17, 0), Vector2(0.17, 0.2), Vector2(0.11, 0.3), Vector2(0.095, 2.5), Vector2(0.17, 2.65)], 16)
		kit.solid("stone", front * MeshKit.at(Vector3(s * 0.95, 1.3, 0.62)), Vector3(0.24, 2.6, 0.24))
		c.urn(front * Vector3(s * 0.95, 2.9, 0.6), 0.55)
		_sconce(front * MeshKit.at(Vector3(s * 1.5, 2.3, 0.06)))
	kit.box("trim", front * MeshKit.at(Vector3(0, 2.8, 0.42)), Vector3(2.5, 0.26, 0.9), 0.03)
	kit.box("trim", front * MeshKit.at(Vector3(0, 0.05, 0.7)), Vector3(2.2, 0.1, 0.9), 0.02)
	_ivy(front * MeshKit.at(Vector3(-6.0, 0, 0.02)), Vector2(1.5, 6.5), 9)
	_ivy(front * MeshKit.at(Vector3(2.2, 0, 0.02)), Vector2(0.9, 3.4), 10)
	_door("HouseNineDoor", MeshKit.at(Vector3(HX - 0.55, 0.05, 9.25)), Vector2(1.1, 2.25), "walnut")
	kit.cylinder("porcelain", MeshKit.at(Vector3(HX + 1.05, 1.9, 8.96), Vector3(90, 0, 0)), 0.17, 0.03, 24)
	_sign("9", MeshKit.at(Vector3(HX + 1.05, 1.9, 8.93), Vector3(0, 180, 0)), 0.24, Color(0.08, 0.1, 0.3))
	# Partition to the room that is not on any list.
	kit.wall(X, 15.6, HX - 6.3, HX + 6.3, 0.05, 4.3, "wallpaper", "plaster", [Rect2(HX + 2.0, 0.05, 1.0, 2.1)], 0.24)
	kit.panelling(X, 15.48, -1.0, HX - 6.3, HX + 6.3, [Vector2(HX + 1.9, HX + 3.1)])
	kit.panelling(Z, HX - 6.3, 1.0, 9.5, 15.5)
	kit.panelling(Z, HX + 6.3, -1.0, 9.5, 15.5)
	_fill(Vector3(HX, 2.6, 12.4), 4.0, 10.0, Color(1.0, 0.8, 0.58))
	_fill(Vector3(HX, 2.6, 17.2), 1.8, 6.0, Color(0.8, 0.8, 1.0))
	# The standing clock in front of it.
	var clock := _add(SecretShelf.new(), "StandingClock", MeshKit.at(Vector3(HX + 2.5, 0.05, 15.27), Vector3(0, 180, 0))) as SecretShelf
	var body := _add(AnimatableBody3D.new(), "Body", Transform3D.IDENTITY, clock) as AnimatableBody3D
	_shape(body, Vector3(1.25, 2.6, 0.4), Vector3(0, 1.3, 0))
	var k := kit.part(body)
	k.box("walnut", MeshKit.at(Vector3(0, 0.3, 0)), Vector3(1.25, 0.6, 0.4), 0.03)
	k.box("walnut", MeshKit.at(Vector3(0, 1.15, 0)), Vector3(1.05, 1.2, 0.32), 0.03)
	k.box("walnut", MeshKit.at(Vector3(0, 2.15, 0)), Vector3(1.2, 0.95, 0.4), 0.03)
	k.box("window_dark", MeshKit.at(Vector3(0, 1.15, 0.165)), Vector3(0.6, 0.95, 0.01))
	k.tube("gold", [Vector3(0.05, 1.6, 0.18), Vector3(0.1, 0.95, 0.18)], 0.012, 6)
	k.cylinder("gold", MeshKit.at(Vector3(0.11, 0.9, 0.18), Vector3(90, 0, 0)), 0.11, 0.03, 24, 0.01)
	var dial := MeshKit.at(Vector3(0, 2.18, 0.21), Vector3(90, 0, 0))
	k.cylinder("dial", dial, 0.34, 0.02, 36)
	k.torus("gold", dial, 0.35, 0.025, 36, 8)
	for i in 12:
		k.box("black", dial * MeshKit.at(_polar(i * 30.0, 0.28, 0.012), Vector3(0, i * 30.0, 0)), Vector3(0.015, 0.005, 0.06))
	k.box("black", dial * MeshKit.at(Vector3(0, 0.016, 0), Vector3(0, 142, 0)) * MeshKit.at(Vector3(0, 0, 0.09)), Vector3(0.02, 0.005, 0.2))
	k.box("black", dial * MeshKit.at(Vector3(0, 0.02, 0), Vector3(0, 20, 0)) * MeshKit.at(Vector3(0, 0, 0.13)), Vector3(0.014, 0.005, 0.28))
	k.flush()
	clock.body = body
	clock.trigger = _spot("Pendulum", MeshKit.at(Vector3(0, 1.3, 0.24)), Vector3(0.6, 0.9, 0.1), "Das stehende Pendel anstoßen", body)
	clock.slide = Vector3(1.35, 0, 0)
	for i in 5:
		kit.box("black", MeshKit.at(Vector3(HX + 1.5, 0.053, 15.1 + i * 0.07)), Vector3(1.5 - i * 0.12, 0.003, 0.007))
	# Living room: laid for two, one chair pushed to the wall.
	kit.cylinder("walnut", MeshKit.at(Vector3(HX - 2.6, 0.78, 12.4)), 0.75, 0.05, 40, 0.015)
	kit.lathe("walnut", MeshKit.at(Vector3(HX - 2.6, 0.05, 12.4)), [Vector2(0.35, 0), Vector2(0.3, 0.06), Vector2(0.07, 0.15), Vector2(0.09, 0.7)], 20)
	kit.solid("wood", MeshKit.at(Vector3(HX - 2.6, 0.4, 12.4)), Vector3(1.0, 0.8, 1.0))
	_chair(MeshKit.at(Vector3(HX - 3.7, 0.05, 12.4), Vector3(0, 90, 0)))
	_chair(MeshKit.at(Vector3(HX - 1.5, 0.05, 12.4), Vector3(0, -90, 0)))
	_chair(MeshKit.at(Vector3(HX - 5.7, 0.05, 14.6), Vector3(0, 90, 0)) * MeshKit.at(Vector3.ZERO, Vector3(0, 0, 0)))
	kit.box("walnut", MeshKit.at(Vector3(HX - 2.45, 0.87, 12.3), Vector3(0, 20, 0)), Vector3(0.36, 0.13, 0.26), 0.015)
	kit.box("walnut", MeshKit.at(Vector3(HX - 2.4, 1.0, 12.16), Vector3(-65, 20, 0)), Vector3(0.36, 0.025, 0.26), 0.008)
	kit.cylinder("gold", MeshKit.at(Vector3(HX - 2.52, 0.95, 12.3)), 0.05, 0.05, 16)
	_paper(Vector3(HX - 2.75, 0.81, 12.75), 200.0, "house_nine")
	for i in 5:  # Portraits: every third face has been cut out.
		var p := Vector3(HX - 5.0 + i * 1.15, 2.2 + 0.15 * (i % 2), 15.44)
		_picture(MeshKit.at(p + Vector3(0, 0, 0.03), Vector3(0, 180, 0)), 0.5, 0.68, "family_%d" % (i % 3))
	kit.tube("walnut", [Vector3(HX + 5.4, 0.05, 10.3), Vector3(HX + 5.4, 1.9, 10.3)], 0.03, 8)
	kit.lathe("cloth_wine", MeshKit.at(Vector3(HX + 5.4, 0.55, 10.3)), [Vector2(0.3, 0), Vector2(0.24, 0.7), Vector2(0.2, 1.05), Vector2(0.06, 1.2)], 18)
	kit.box("cloth_red", MeshKit.at(Vector3(HX - 2.4, 0.06, 12.4)), Vector3(3.6, 0.02, 3.0))
	kit.tube("gold", [Vector3(HX - 2.6, 4.3, 12.4), Vector3(HX - 2.6, 3.2, 12.4)], 0.02, 6)
	_vessel_lamp(kit, Vector3(HX - 2.6, 2.65, 12.4), 0.24, false)
	_glow(Vector3(HX - 2.4, 2.5, 12.2), Color(1.0, 0.64, 0.36), 2.2, 7.5, true)
	# The room Elian's mother kept ready for him.
	kit.chunk = "nursery"
	kit.block("walnut", MeshKit.at(Vector3(HX - 1.2, 0.3, 17.6)), Vector3(1.9, 0.5, 0.95), "wood", 0.03)
	kit.box("sailcloth", MeshKit.at(Vector3(HX - 1.2, 0.6, 17.6)), Vector3(1.8, 0.14, 0.88), 0.05)
	kit.box("book_d", MeshKit.at(Vector3(HX - 1.5, 0.66, 17.6)), Vector3(1.2, 0.1, 0.92), 0.04)
	kit.box("sailcloth", MeshKit.at(Vector3(HX - 0.5, 0.72, 17.6), Vector3(0, 8, 0)), Vector3(0.34, 0.12, 0.6), 0.05)
	for i in 9:  # Paper boats on their way to the door.
		var p := MeshKit.at(Vector3(HX + 0.2 + i * 0.36, 0.055, 16.6 + 0.3 * sin(i * 1.6)), Vector3(0, 60 + i * 13, 0))
		for s: float in [-1.0, 1.0]:
			kit.quad("paper", p * Vector3(-0.12, 0.08, s * 0.045), p * Vector3(0.12, 0.08, s * 0.045), p * Vector3(0.07, 0, 0), p * Vector3(-0.07, 0, 0), p.basis * Vector3(0, -0.3, s))
			kit.triangle("paper", p * Vector3(-0.05, 0.04, s * 0.004), p * Vector3(0.05, 0.04, s * 0.004), p * Vector3(0, 0.15, 0), p.basis * Vector3(0, 0, s), p.basis * Vector3(0, 0, s), p.basis * Vector3(0, 0, s))
	for d: Array in [[-3.4, 1.7, "ELIAN\n1 Jahr"], [-2.3, 1.9, "MAMA\n(vor der Krone)"], [-1.1, 1.65, "die Berge"], [0.2, 1.85, "Onkel\nCassian\nfällt langsam"], [1.4, 1.6, "neunzehn"]]:
		var p := Vector3(HX + d[0], d[1], 18.47)
		kit.box("paper", MeshKit.at(p, Vector3(0, 0, sin(d[0] * 9.0) * 5.0)), Vector3(0.62, 0.46, 0.01))
		_sign(d[2], MeshKit.at(p + Vector3(0, 0, -0.012), Vector3(0, 180, sin(d[0] * 9.0) * -5.0)), 0.085, Color(0.1, 0.12, 0.4))
	kit.block("walnut", MeshKit.at(Vector3(HX + 1.2, 0.35, 18.0)), Vector3(0.6, 0.6, 0.5), "wood", 0.02)
	var jam := _take("PlumJar", MeshKit.at(Vector3(HX + 1.2, 0.66, 18.0)), Vector3(0.14, 0.2, 0.14), "Pflaumenmus, mit Schleife", "health", 20.0, "Mehr Leben: +20. Auf dem Schild steht »Für Elian, falls er kommt«.")
	var j := kit.part(jam)
	j.lathe("plum", MeshKit.at(Vector3.ZERO), [Vector2(0.065, 0), Vector2(0.07, 0.02), Vector2(0.07, 0.12), Vector2(0.055, 0.145)], 18)
	j.lathe("sailcloth", MeshKit.at(Vector3.ZERO), [Vector2(0.085, 0.13), Vector2(0.06, 0.155), Vector2(0.055, 0.17), Vector2(0, 0.172)], 18)
	j.flush()
	kit.lathe("glow_soft", MeshKit.at(Vector3(HX - 0.0, 0.75, 18.1)), [Vector2(0.03, 0), Vector2(0.05, 0.05), Vector2(0.02, 0.12)], 12)
	_glow(Vector3(HX - 0.4, 1.4, 17.2), Color(1.0, 0.6, 0.28), 1.6, 5.0, true)
	_zone("ZoneNine", Vector3(HX, 2.2, 14), Vector3(12.6, 4.2, 9), &"ReverbRoom", 0.2)
	_probe(Vector3(HX, 2.2, 12.5), Vector3(13.0, 4.4, 6.2), Color(0.13, 0.1, 0.08))
	_probe(Vector3(HX, 2.2, 17.1), Vector3(13.0, 4.4, 2.9), Color(0.1, 0.08, 0.07))


# --- bridge square and belvedere ----------------------------------------------------------------

func _bridge_square() -> void:
	kit.chunk = "bridge_square"
	for ring: Vector2 in [Vector2(5.2, 0.3), Vector2(3.0, 0.2)]:
		kit.lathe("copper", MeshKit.at(Vector3(107, 0.018, -13.5)), [Vector2(ring.x + ring.y, 0), Vector2(ring.x, 0)], 48)
	_parapet(Vector3(98.6, 0, -21.6), Vector3(103.4, 0, -21.6))
	_parapet(Vector3(110.6, 0, -21.6), Vector3(115.4, 0, -21.6))
	for x: float in [103.4, 110.6]:
		kit.block("marble", MeshKit.at(Vector3(x, 2.0, -21.2)), Vector3(1.0, 4.0, 1.0), "stone", 0.05)
		_vessel_lamp(kit, Vector3(x, 4.0, -21.2), 0.42)
		_post(Vector3(x, 0.0, -21.2), 1.0, 4.0)
	for s: float in [-1.0, 1.0]:  # Bare flanks of the neighbouring houses.
		for z: float in [-17.6, -13.8]:
			_tub_tree(Vector3(107.0 + s * 6.9, 0, z))
	# Barrier: a gilded grille that swings up for proper faces.
	var barrier := _add(AnimatableBody3D.new(), "Barrier", MeshKit.at(Vector3(104.1, 0.1, -20.6))) as AnimatableBody3D
	_shape(barrier, Vector3(5.8, 2.6, 0.16), Vector3(2.9, 1.3, 0))
	var k := kit.part(barrier)
	for y: float in [0.35, 1.2]:
		k.box("gold", MeshKit.at(Vector3(2.9, y, 0)), Vector3(5.8, 0.09, 0.09), 0.02)
	for i in 20:
		k.cylinder("gold", MeshKit.at(Vector3(0.15 + i * 0.29, 0.8, 0)), 0.016, 1.0, 6)
		k.sphere("gold", Vector3(0.15 + i * 0.29, 1.35, 0), 0.035, 8)
	k.box("paint_red", MeshKit.at(Vector3(2.9, 0.78, 0.03)), Vector3(1.9, 0.5, 0.02))
	_sign("NUR MIT GESICHT", MeshKit.at(Vector3(2.9, 0.78, 0.05)), 0.16, Color(1.0, 0.85, 0.55), barrier)
	k.flush()
	city.barrier = barrier
	city.bridge_zone = _zone("BridgeZone", Vector3(107, 1.5, -18.0), Vector3(7.5, 3.0, 4.6), &"ReverbHall", 0.02)


func _belvedere() -> void:
	kit.chunk = "belvedere"
	_parapet(Vector3(155.4, 0, -21.4), Vector3(155.4, 0, -4.6))
	_parapet(Vector3(155.4, 0, 4.6), Vector3(155.4, 0, 21.4))
	_parapet(Vector3(145.6, 0, -21.4), Vector3(155.4, 0, -21.4))
	_parapet(Vector3(145.6, 0, 21.4), Vector3(155.4, 0, 21.4))
	# Gate to the Crown, closed for everybody who is still somebody.
	for z: float in [-4.6, 4.6]:
		kit.block("marble", MeshKit.at(Vector3(155.2, 3.4, z)), Vector3(1.8, 6.8, 1.8), "stone", 0.06)
		c.bell(Vector3(155.2, 6.8, z), 1.1, 4.2)
		_gate_pillar(Vector3(155.2, 0, z))
	for s: float in [-1.0, 1.0]:  # Two wings that swing outwards once the twins are gone.
		var wing := _add(AnimatableBody3D.new(), "CrownWing", MeshKit.at(Vector3(155.4, 0, s * 3.75))) as AnimatableBody3D
		_shape(wing, Vector3(0.3, 6.0, 3.8), Vector3(0, 3.0, -s * 1.9))
		var w := kit.part(wing)
		for i in 11:
			var z := s * (i * 0.36)
			var top := 3.4 + 1.6 * cos(z * 0.42)
			w.cylinder("gold", MeshKit.at(Vector3(0, top * 0.5, z - s * 3.75)), 0.03, top, 8)
			w.sphere("gold", Vector3(0, top + 0.08, z - s * 3.75), 0.07, 8)
		for y: float in [0.3, 2.4]:
			w.box("gold", MeshKit.at(Vector3(0, y, -s * 1.87)), Vector3(0.09, 0.11, 3.7), 0.02)
		w.box("paint_red", MeshKit.at(Vector3(-0.15, 1.6, -s * 3.1)), Vector3(0.03, 0.9, 1.28))
		_sign(["ZUR\nZutritt nur", "KRONE\nfür Leichte"][0 if s < 0.0 else 1], MeshKit.at(Vector3(-0.18, 1.6, -s * 3.1), Vector3(0, -90, 0)), 0.2, Color(1.0, 0.85, 0.55), wing)
		w.flush()
		crown_wings.append(wing)
	c.island(Vector3(171, 0, 0), 10.0, 17.0, 4)
	kit.block("paving", MeshKit.at(Vector3(159.5, -0.3, 0)), Vector3(8.0, 0.6, 7.6), "stone")
	for z: float in [-3.7, 3.7]:
		_parapet(Vector3(156.2, 0, z), Vector3(163.0, 0, z))
	kit.box("marble", MeshKit.at(Vector3(159.5, -1.0, 0)), Vector3(8.0, 1.0, 8.4))
	c.bell(Vector3(171, 0.0, 6.5), 1.4, 5.5)
	c.bridge(Vector3(172, 0, -8), Vector3(270, 34, -278), 12.0, 9, 9.0)
	# Street organ.
	var organ := MeshKit.at(Vector3(148.2, 0, -12.5), Vector3(0, 20, 0))
	kit.block("walnut", organ * MeshKit.at(Vector3(0, 1.0, 0)), Vector3(1.9, 1.3, 0.8), "wood", 0.04)
	kit.box("cloth_wine", organ * MeshKit.at(Vector3(0, 1.0, 0.41)), Vector3(1.6, 1.0, 0.02))
	for i in 13:
		var h := 0.5 + 0.45 * sin(PI * (i + 0.5) / 13.0)
		kit.cylinder("gold", organ * MeshKit.at(Vector3((i - 6) * 0.135, 1.65 + h * 0.5, 0.18)), 0.05, h, 10)
	for x: float in [-0.7, 0.7]:
		kit.torus("walnut", organ * MeshKit.at(Vector3(x, 0.36, 0), Vector3(90, 0, 0)), 0.34, 0.04, 24, 6)
	kit.torus("gold", organ * MeshKit.at(Vector3(1.05, 1.1, 0), Vector3(0, 0, 90)), 0.2, 0.02, 20, 6)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = load("res://assets/audio/organ.res")
	sound.autoplay = true
	sound.volume_db = -13.0
	sound.unit_size = 7.0
	sound.max_distance = 95.0
	sound.bus = &"SFX"
	sound.area_mask = 16
	_add(sound, "Organ", organ * MeshKit.at(Vector3(0, 1.6, 0)))
	# Telescope at the south-eastern corner, aimed at the Great Scale.
	var scope := _add(Telescope.new(), "Telescope", MeshKit.at(Vector3(147.4, 0, -20.2))) as Telescope
	kit.lathe("copper", MeshKit.at(Vector3(147.4, 0, -20.2)), [Vector2(0.3, 0), Vector2(0.24, 0.1), Vector2(0.07, 0.25), Vector2(0.06, 1.2), Vector2(0.12, 1.3)], 18)
	var aim := Transform3D(Basis.looking_at(Vector3(-1, 0.02, -0.75)), Vector3(147.4, 1.45, -20.2))
	kit.cylinder("gold", aim * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 0.09, 0.9, 20, 0.01)
	kit.cylinder("walnut", aim * MeshKit.at(Vector3(0, 0, 0.55), Vector3(90, 0, 0)), 0.05, 0.3, 16, 0.01)
	kit.torus("gold", aim * MeshKit.at(Vector3(0, 0, -0.45), Vector3(90, 0, 0)), 0.1, 0.015, 24, 6)
	kit.solid("metal", MeshKit.at(Vector3(147.4, 0.7, -20.2)), Vector3(0.4, 1.4, 0.4))
	scope.interactable = _spot("Body", MeshKit.at(Vector3(0, 1.4, 0)), Vector3(0.6, 0.6, 0.9), "Durchs Fernrohr sehen", scope)
	scope.sight = Vector3(-330, 60, -440)
	scope.lines = PackedStringArray(["Die Große Waage. Links die Stadt, rechts alles, was sie abgegeben hat. Die rechte Schale steht tiefer.",
			"In der rechten Schale brennt Licht. Dort wohnt laut Stadtplan niemand."])


## Panels, a mask, a lantern and two flags on the pillars of the gate to the Crown.
func _gate_pillar(p: Vector3) -> void:
	kit.box("trim", MeshKit.at(p + Vector3.UP * 0.45), Vector3(2.3, 0.9, 2.3), 0.06)
	kit.box("trim", MeshKit.at(p + Vector3.UP * 6.55), Vector3(2.4, 0.4, 2.4), 0.08)
	kit.torus("gold", MeshKit.at(p + Vector3.UP * 6.95), 1.05, 0.08, 32, 6)
	for i in 4:
		var face := MeshKit.at(p, Vector3(0, i * 90.0, 0)) * MeshKit.at(Vector3(0, 0, 0.9))
		kit.box("board_green", face * MeshKit.at(Vector3(0, 3.4, 0.02)), Vector3(1.25, 4.6, 0.04))
		for s: float in [-1.0, 1.0]:
			kit.box("gold", face * MeshKit.at(Vector3(s * 0.62, 3.4, 0.04)), Vector3(0.05, 4.6, 0.04))
			kit.box("gold", face * MeshKit.at(Vector3(0, 3.4 + s * 2.3, 0.04)), Vector3(1.29, 0.05, 0.04))
		_face(kit, face * MeshKit.at(Vector3(0, 4.7, 0.05)), 4.0, 0.0, 14)
		kit.torus("gold", face * MeshKit.at(Vector3(0, 4.7, 0.05), Vector3(90, 0, 0)), 0.52, 0.035, 28, 6)
		if i != 3:
			_banner(face * MeshKit.at(Vector3(0, 3.8, 0.02)), 0.9, 2.3)


# --- people -------------------------------------------------------------------------------------

func _avenue_people() -> void:
	city.mask_maker = _resident("MaskMaker", "lady", Vector3(91.5, 0.05, -15.9), 180.0, Color(0.5, 0.55, 0.66), "FRAU LOBWEIN",
			["Drei Gesichter habe ich für Sie bereit. Das zufriedene, das dankbare, das fraglose. Alle kosten nichts, was Sie bemerken werden.",
			"Halten Sie still. Man sieht Ihnen an, dass Sie etwas denken.", "Ihre Maße? Die habe ich schon. Alle meine Gesichter haben Ihre Maße."], [],
			["Nicht dran kratzen. Darunter ist es genau wie vorher, nur wärmer."])
	city.mask_maker.bows = true
	city.guard = _resident("Guard", "man", Vector3(111.4, 0, -19.2), 110.0, Color(0.72, 0.2, 0.2), "BRÜCKENWART",
			["Mit bloßem Gesicht kommt hier niemand durch. Die Maskenmacherin ist gleich dort drüben, »Gesichter nach Maß«."], [],
			["Guten Weg. In den Gärten bitte an nichts Bestimmtes denken. Die Pflanzen merken das."])
	city.weeper = _resident("Weeper", "worker", Vector3(97.6, 0.08, -7.4), 180.0, Color(0.35, 0.33, 0.3), "WEINENDER MANN",
			["Kennen Sie mich? Bitte. Irgendjemand hier muss mich doch kennen. Ich habe zwanzig Jahre in Nummer vierzehn gewohnt.",
			"Meine Frau hat mich heute gesiezt. Sie war gestern auf der Waage.", "Ich gebe es nicht ab. Hören Sie? Es ist meins. Es tut weh, und es ist meins."],
			["Wie hieß sie. Wie hieß sie. Mit M. Es war mit M.", "Ich war hier. Ich habe hier gewohnt.", "Seht doch her. Seht doch einmal her."])
	city.weeper.bows = false
	var shoes := _add(Node3D.new(), "Shoes", MeshKit.at(Vector3(97.6, 0.08, -7.4)))
	var k := kit.part(shoes)
	for s: float in [-1.0, 1.0]:
		_shoe(k, MeshKit.at(Vector3(s * 0.11, 0, 0), Vector3(0, s * 5.0, 0)))
	k.lathe("linen_flat", MeshKit.at(Vector3(0.5, 0.0, 0.12)), [Vector2(0.16, 0), Vector2(0.16, 0.01), Vector2(0.1, 0.012), Vector2(0.098, 0.09), Vector2(0, 0.095)], 24)
	k.flush()
	_sign("Nr. 14: frei", MeshKit.at(Vector3(0, 0.004, 0.42), Vector3(-90, 0, 0)), 0.07, Color(0.2, 0.05, 0.04), shoes)
	city.weeper_shoes = shoes
	_resident("PlumSeller", "lady", Vector3(121.0, 0, -5.2), 180.0, Color(0.6, 0.42, 0.66), "PFLAUMENFRAU",
			["Nehmen Sie, nehmen Sie. Früher kam ein Junge, jeden Abend, immer mit nassen Händen. Dann hat seine Mutter mich gefragt, welcher Junge.",
			"Ich verkaufe sie nicht. Ich stelle sie nur hin. Falls er wiederkommt."])
	_resident("Pram", "woman", Vector3(87.2, 0, 1.8), -70.0, Color(0.92, 0.78, 0.8), "DAME MIT KINDERWAGEN",
			["Psst. Er schläft.", "Nein, bitte nicht hineinsehen. Ich sehe auch nie hinein."])
	_pram(MeshKit.at(Vector3(88.3, 0, 1.4), Vector3(0, 20, 0)))
	_resident("GossipA", "lady", Vector3(128.8, 0, 3.4), -80.0, Color(0.55, 0.75, 0.72), "DAME IN GRÜN",
			["Wir unterhalten uns nur. Es geht um nichts. Darin sind wir sehr geübt."],
			["Haben Sie den in Nummer vierzehn gesehen? Der weint. Auf offener Straße.", "Mein Mann ist jetzt ganz leicht. Er grüßt sogar.", "Heute sind wir wieder ein Stück gesunken. Ich meine: Heute ist ein schöner Abend."])
	_resident("GossipB", "man", Vector3(130.1, 0, 3.2), 95.0, Color(0.85, 0.72, 0.5), "HERR MIT WESTE",
			["Sinken? Wer sagt sinken? Das Herz ist nur ein wenig müde."], ["Man hört, die Sieben ist da. Hundert Jahre soll er uns tragen.", "Nicht hinsehen. Einfach lächeln. Das macht ja schon das Gesicht."])
	var waiter := _resident("Waiter", "worker", Vector3(107, 0.05, 17.4), 0.0, Color(0.95, 0.95, 0.92), "KELLNER",
			["Einmal wie immer? Verzeihung. Ich sollte nicht wissen, was Sie immer nehmen.", "Unser Kaffee ist aus Erinnerung. Aus der an Kaffee."])
	waiter.interactable.prompt = "Bestellen"
	for seat: Array in [["GuestA", Vector3(102.5, 0.08, 6.9), -90.0, Color(0.62, 0.7, 0.85), "ZEITUNGSLESER", ["Hier steht, alles ist gut. Es steht jeden Tag hier. Das beruhigt mich jeden Tag."], ["Alles ist gut. Seite eins. Alles ist gut."]],
			["GuestB", Vector3(112.3, 0.08, 6.8), 90.0, Color(0.8, 0.5, 0.42), "HERR AM TISCH", ["Ich sitze hier, bis mir einfällt, auf wen ich warte."], []],
			["GuestE", Vector3(104.3, 0.08, 6.9), 90.0, Color(0.92, 0.72, 0.7), "DAME MIT KUCHEN", ["Er liest mir jeden Tag dieselbe Seite vor. Ich finde sie jeden Tag sehr gelungen."], ["Lesen Sie noch einmal, bitte. Ich habe es schon wieder vergessen."], "woman_sit"],
			["GuestF", Vector3(110.5, 0.08, 6.8), -90.0, Color(0.66, 0.78, 0.6), "DAME AM TISCH", ["Er sagt, er wartet auf jemanden. Ich sitze ihm seit dem Frühling gegenüber."], [], "woman_sit"],
			["GuestC", Vector3(103.0, 0.05, 13.5), 0.0, Color(0.5, 0.52, 0.45), "STAMMGAST", ["Früher haben wir hier gesungen. Dann hat jemand das Lied abgegeben."], ["Mmh, mh, mhh... nein. Weg."]],
			["GuestD", Vector3(110.8, 0.05, 13.7), 0.0, Color(0.7, 0.66, 0.8), "HERR MIT TASSE", ["Die Tasse ist leer, seit ich hier bin. Ich möchte niemanden stören."], []]]:
		var guest := _resident(seat[0], seat[7] if seat.size() > 7 else "man", seat[1], seat[2], seat[3], seat[4], seat[5], seat[6])
		guest.pose = "sit"
	_couple(level, "BenchA", MeshKit.at(Vector3(93.0, 0, 4.2), Vector3(0, 180, 0)), [Color(0.6, 0.72, 0.9), Color(0.72, 0.6, 0.5)],
			["Wir sitzen hier, weil die Bank frei war. Seit wann er neben mir sitzt, weiß ich nicht."], ["Verzeihung, sind Sie mit der Dame bekannt? Sie trägt meinen Ring."])
	_couple(level, "BenchB", MeshKit.at(Vector3(137.2, 0, 4.2), Vector3(0, 180, 0)), [Color(0.95, 0.85, 0.62), Color(0.5, 0.62, 0.6)],
			["Er war einmal sehr eifersüchtig. Jetzt ist er sehr freundlich. Ich vermisse es ein wenig."], ["Ein schöner Hut, nicht wahr? Ich sage es ihr jede Stunde zum ersten Mal."], ["Ein schöner Hut, gnädige Frau.", "Ach. Das hat noch nie jemand gesagt."])
	_couple(level, "BenchC", MeshKit.at(Vector3(80.6, 0, -4.2)), [Color(0.78, 0.6, 0.78)], ["Der Platz neben mir ist besetzt. Von wem, fällt mir gleich ein."], [])
	_resident("OrganGrinder", "worker", Vector3(149.6, 0, -13.0), 200.0, Color(0.5, 0.2, 0.22), "LEIERKASTENMANN",
			["Ein Walzer. Der einzige, den ich noch habe. Die anderen musste ich abgeben, sie waren in Moll."])
	_resident("CrownGazer", "woman", Vector3(153.4, 0, 9.5), -110.0, Color(0.85, 0.85, 0.95), "FRAU AM GELÄNDER",
			["Dort oben in der Krone wohnen die Vaelmonts. Fräulein Lyra hört man manchmal singen. Danach ist wieder jemand fort.", "Mein Sohn ist dort. Falls ich einen Sohn habe."])
	for w: Array in [["WalkA", "man", 0.55, [Vector3(74, 0, 2.6), Vector3(100, 0, 3.4), Vector3(113, 0, 3.4), Vector3(126, 0, 0.4)]], ["WalkB", "woman", 0.02, [Vector3(142, 0, -1.6), Vector3(113, 0, -4.8), Vector3(103, 0, -5.4), Vector3(86, 0, -2.4)]],
			["WalkC", "lady", 0.3, [Vector3(118, 0, 0.0), Vector3(136, 0, 1.2), Vector3(150, 0, 2.0), Vector3(148, 0, -6.0)]], ["WalkD", "man", 0.12, [Vector3(106, 0, -11), Vector3(102.6, 0, -5), Vector3(98, 0, 0), Vector3(84, 0, -1)]]]:
		var stroller := _resident(w[0], w[1], w[3][0], 0.0, Color.from_hsv(w[2], 0.28, 0.85), "SPAZIERGÄNGER" if w[1] == "man" else "SPAZIERGÄNGERIN",
				[["Guten Abend. Guten Abend. Das ist alles, was ich noch kann.", "Ein wunderbarer Abend. Der wievielte? Der erste, natürlich.", "Ich gehe nur. Ankommen macht schwer.", "Entschuldigung, wohne ich hier?"][int(w[2] * 100.0) % 4]])
		stroller.route.assign(w[3])


func _shoe(k: MeshKit, xf: Transform3D) -> void:
	k.lathe("leather", xf * MeshKit.at(Vector3(0, 0.045, 0.1)) * Transform3D(Basis.from_scale(Vector3(1, 0.9, 2.2)), Vector3.ZERO), [Vector2(0.045, -0.045), Vector2(0.05, -0.01), Vector2(0.035, 0.03), Vector2(0, 0.036)], 14)
	k.lathe("leather", xf * MeshKit.at(Vector3(0, 0.0, 0.0)) * Transform3D(Basis.from_scale(Vector3(1, 1, 1.35)), Vector3.ZERO), [Vector2(0.044, 0), Vector2(0.046, 0.05), Vector2(0.038, 0.1), Vector2(0.032, 0.1), Vector2(0.03, 0.04), Vector2(0, 0.03)], 14)


func _pram(xf: Transform3D) -> void:
	kit.box("book_d", xf * MeshKit.at(Vector3(0, 0.62, 0)), Vector3(0.95, 0.34, 0.48), 0.09)
	kit.lathe("book_d", xf * MeshKit.at(Vector3(0.24, 0.76, 0), Vector3(90, 0, 0)), [Vector2(0.36, -0.24), Vector2(0.36, 0.24)], 14, false, 0.0, 180.0)
	kit.box("sailcloth", xf * MeshKit.at(Vector3(-0.1, 0.8, 0)), Vector3(0.6, 0.05, 0.4), 0.02)
	kit.tube("gold", [xf * Vector3(-0.45, 0.7, -0.2), xf * Vector3(-0.8, 1.02, -0.2), xf * Vector3(-0.8, 1.02, 0.2), xf * Vector3(-0.45, 0.7, 0.2)], 0.018, 8)
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.27, 0.27]:
			kit.torus("gold", xf * MeshKit.at(Vector3(x, 0.24, z), Vector3(90, 0, 0)), 0.22, 0.016, 24, 6)
	kit.solid("metal", xf * MeshKit.at(Vector3(0, 0.5, 0)), Vector3(1.3, 1.0, 0.6))
