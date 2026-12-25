class_name CityGardens
extends CityAvenue
## Second district: the Hanging Gardens. Palm house with the memory tree in the middle, grove in the west,
## pond in the east, cable car in the north, and the underside of the city below the gardener's shed.

const G := Vector3(107, 2, -100)
const GR := 38.0
const STATION := Vector3(107, 2, -141)


func _gardens() -> void:
	kit.chunk = "garden_deck"
	_round_deck(G, GR, 40.0)
	_lawns()
	c.balustrade(G, GR - 0.6, [Vector2(0, 5.6), Vector2(180, 9.0), Vector2(90, 2.6)], true)
	_walk_bridge(Vector3(107, 0, -21.8), Vector3(107, 2, -62.8), 6.6, 1.5)
	_palm_house()
	_grove()
	_pond()
	_shed()
	_underside()
	_station()
	_dress_gardens()
	_garden_people()
	city.garden_zone = _zone("GardenZone", G + Vector3(0, 2, 33), Vector3(20, 5, 6), &"ReverbHall", 0.02)


## Paved disc on a keel with matching collision.
func _round_deck(center: Vector3, r: float, depth: float) -> void:
	c.island(center, r, depth, 9)
	for i in 28:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 28.0), center + _polar(i * 360.0 / 28.0, r * 0.5, -0.25)), Vector3(r * 0.24, 0.5, r))


## Gravel everywhere, meadows between the paths.
func _lawns() -> void:
	kit.lathe("gravel", MeshKit.at(G + Vector3.UP * 0.012), [Vector2(GR - 1.2, 0), Vector2(0, 0)], 64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for sector: Vector2 in [Vector2(14, 80), Vector2(100, 164), Vector2(196, 346)]:
		kit.chunk = "lawn%d" % int(sector.x)
		var steps := int((sector.y - sector.x) / 11.0)
		kit.lathe("grass", MeshKit.at(G), [Vector2(33.0, 0.06), Vector2(17.0, 0.06)], steps * 4, false, sector.x, sector.y)
		for r: Vector2 in [Vector2(33.0, 0.0), Vector2(17.0, 1.0)]:
			kit.lathe("marble", MeshKit.at(G), [Vector2(r.x + 0.12, 0), Vector2(r.x + 0.12, 0.09), Vector2(r.x - 0.12, 0.09), Vector2(r.x - 0.12, 0)], steps * 4, false, sector.x, sector.y)
		for deg: float in [sector.x, sector.y]:
			kit.box("marble", Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), G + _polar(deg, 25.0, 0.045)), Vector3(0.24, 0.09, 16.0))
		for i in steps:
			var deg := sector.x + (i + 0.5) * (sector.y - sector.x) / steps
			kit.solid("grass", Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), G + _polar(deg, 25.0, 0.01)), Vector3(deg_to_rad((sector.y - sector.x) / steps) * 29.0, 0.1, 16.0))
		for i in int((sector.y - sector.x) * 80.0):  # Tufts and daisies.
			var p := G + _polar(rng.randf_range(sector.x + 0.5, sector.y - 0.5), sqrt(rng.randf_range(17.4 * 17.4, 32.6 * 32.6)), 0.05)
			var side := _polar(rng.randf() * 360.0, rng.randf_range(0.4, 0.75), 0.0)
			var shade := rng.randf_range(0.75, 1.1)
			kit.card(p - Vector3.UP * 0.02, side, Vector3.UP * rng.randf_range(0.08, 0.2), 4, Vector3.UP, Color(0.72, 0.68, 0.45) * shade, 0.5)
			if i % 21 == 0:
				var way := _polar(rng.randf() * 360.0, 0.09, 0.03)
				kit.card(p + Vector3.UP * 0.17 - way * 0.5, way.cross(Vector3.UP).normalized() * 0.09, way, 9, Vector3.UP, CityFacades.PETALS["petals_white" if i % 42 else "petals_yellow"], 0.4)


## Arched bridge the player can walk on.
func _walk_bridge(a: Vector3, b: Vector3, width: float, rise: float) -> void:
	kit.chunk = "walk_bridge"
	c.bridge(a, b, width, 4, rise)
	const PARTS := 24
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in PARTS:
		var u := float(i) / PARTS
		var v := float(i + 1) / PARTS
		var p := a.lerp(b, u) + Vector3.UP * rise * 4.0 * u * (1.0 - u)
		var q := a.lerp(b, v) + Vector3.UP * rise * 4.0 * v * (1.0 - v)
		var turn := Basis.looking_at(q - p)
		var length := p.distance_to(q) * 1.04
		kit.solid("stone", Transform3D(turn, (p + q) * 0.5) * MeshKit.at(Vector3(0, -0.17, 0)), Vector3(width, 0.5, length))
		for s: float in [-1.0, 1.0]:
			kit.solid("stone", Transform3D(Basis.IDENTITY, (p + q) * 0.5 + side * s * width * 0.48 + Vector3.UP * 1.3), Vector3(0.5, 2.6, length))


# --- plants -------------------------------------------------------------------------------------

func _palm(base: Vector3, h: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * h
	var trunk := PackedVector3Array()
	for i in 7:
		var u := i / 6.0
		trunk.append(base + Vector3.UP * h * u + lean * u * u)
	for i in 6:
		kit.tube("bark", [trunk[i], trunk[i + 1]], lerpf(0.16, 0.09, i / 6.0), 8)
	var crown := trunk[6]
	kit.sphere("bark", crown, 0.17, 8)
	var fronds := 11
	for f in fronds:
		var a := TAU * f / fronds + rng.randf() * 0.3
		var out := Vector3(sin(a), 0, cos(a))
		var side := out.cross(Vector3.UP)
		var reach := h * 0.2 + rng.randf_range(1.3, 1.9)
		var lift := rng.randf_range(0.35, 0.95)
		var spine := PackedVector3Array()
		for i in 9:
			var u := i / 8.0
			spine.append(crown + out * reach * u + Vector3.UP * (lift * sin(u * 2.2) * reach * 0.6 - u * u * u * reach * 0.75))
		for i in 8:  # The frond: two wings of the picture, drooping to both sides.
			for s: float in [-1.0, 1.0]:
				var n := (Vector3.UP + side * s * 0.4).normalized()
				kit.frond(spine[i], spine[i + 1], side * s * reach * 0.42 + Vector3.DOWN * reach * 0.13, i / 8.0, (i + 1) / 8.0, n)


func _flowers(center: Vector3, spread: Vector2, count: int, colors: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var p := center + Vector3(rng.randf_range(-0.5, 0.5) * spread.x, 0, rng.randf_range(-0.5, 0.5) * spread.y)
		var h := rng.randf_range(0.25, 0.65)
		var key: String = colors[rng.randi() % colors.size()]
		var side := _polar(i * 47.0, 1.0, 0.0)
		kit.card(p, side * h * 0.8, Vector3.UP * h, 6, Vector3.UP, Color(0.6, 0.6, 0.6), 0.8)
		var out := (Vector3.UP + _polar(i * 71.0, 0.5, 0.0)).normalized()
		var wide := out.cross(side).normalized() * rng.randf_range(0.16, 0.24)
		var up := out.cross(wide)
		kit.card(p + Vector3.UP * h * 0.95 - up * 0.5, wide, up, CityFacades.BLOSSOM.get(key, 10), out, CityFacades.PETALS.get(key, Color.WHITE), 0.8)


# --- palm house ---------------------------------------------------------------------------------

func _palm_house() -> void:
	kit.chunk = "palm_house"
	const R := 13.0
	const RIBS := 24
	var profile := PackedVector2Array([Vector2(R, 0.9), Vector2(R, 4.6), Vector2(R * 0.97, 6.2), Vector2(R * 0.87, 8.2), Vector2(R * 0.7, 10.0), Vector2(R * 0.48, 11.4), Vector2(R * 0.22, 12.2)])
	var door := func(deg: float) -> bool: return absf(angle_difference(deg_to_rad(deg), 0.0)) < deg_to_rad(11.0) or absf(angle_difference(deg_to_rad(deg), PI)) < deg_to_rad(11.0)
	for i in RIBS:
		var deg := (i + 0.5) * 360.0 / RIBS
		var rib := PackedVector3Array()
		for p in profile:
			rib.append(G + _polar(deg, p.x, p.y))
		if not door.call(deg):
			rib.insert(0, G + _polar(deg, R, 0.0))
			kit.solid("metal", MeshKit.at(G + _polar(deg, R, 1.5)), Vector3(0.3, 3.0, 0.3))
		kit.tube("copper", rib, 0.09, 6)
		var mid := deg + 180.0 / RIBS
		var thin := PackedVector3Array()
		for p in profile:
			thin.append(G + _polar(mid, p.x, p.y))
		kit.tube("gold", thin.slice(1), 0.03, 4)
		if door.call(mid):
			continue
		var wall := Transform3D(Basis(Vector3.UP, deg_to_rad(mid)), G + _polar(mid, R * 0.992, 0.45))
		kit.box("marble", wall, Vector3(TAU * R / RIBS * 1.01, 0.9, 0.5), 0.03)
		kit.solid("stone", wall * MeshKit.at(Vector3(0, 1.4, 0)), Vector3(TAU * R / RIBS * 1.05, 3.8, 0.3))
	for y in range(1, profile.size()):
		kit.torus("copper", MeshKit.at(G + Vector3.UP * profile[y].y), profile[y].x, 0.07, 72, 6)
	# Panes: clear, with greenish ones scattered in between.
	kit.lathe("green_glass", MeshKit.at(G), profile, 48)
	for deg: float in [0.0, 180.0]:
		var portal := Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), G + _polar(deg, R, 0.0))
		for s: float in [-1.0, 1.0]:
			kit.block("marble", portal * MeshKit.at(Vector3(s * 2.25, 2.0, 0)), Vector3(0.7, 4.0, 1.4), "stone", 0.05)
		kit.box("marble", portal * MeshKit.at(Vector3(0, 4.2, 0)), Vector3(5.6, 0.7, 1.6), 0.05)
		_sign("PALMENHAUS" if deg == 0.0 else "SEILBAHN", portal * MeshKit.at(Vector3(0, 4.2, 0.82)), 0.36, Color(0.16, 0.1, 0.05))
	c.bell(G + Vector3.UP * 12.1, 2.6, 5.4)
	# Beds between the ring path and the glass, and around the tree.
	for sector: Vector2 in [Vector2(16, 78), Vector2(84, 164), Vector2(196, 276), Vector2(282, 344)]:
		kit.lathe("marble", MeshKit.at(G), [Vector2(8.3, 0), Vector2(8.3, 0.42), Vector2(8.6, 0.42), Vector2(8.6, 0.3)], 24, false, sector.x, sector.y)
		kit.lathe("marble", MeshKit.at(G), [Vector2(8.3, 0), Vector2(8.3, 0.42)], 24, true, sector.x, sector.y)
		kit.lathe("soil", MeshKit.at(G), [Vector2(12.7, 0.34), Vector2(8.5, 0.3)], 24, false, sector.x, sector.y)
		var step := (sector.y - sector.x) / 6.0
		for i in 6:
			var deg := sector.x + (i + 0.5) * step
			kit.solid("stone", Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), G + _polar(deg, 10.6, 0.6)), Vector3(deg_to_rad(step) * 10.6 * 1.05, 1.2, 4.4))
			_palm(G + _polar(deg, 11.0 - 0.9 * (i % 2), 0.3), 3.6 + 2.6 * absf(sin(deg)), int(deg))
			_flowers(G + _polar(deg, 9.3, 0.3), Vector2(2.0, 1.6), 22, ["petals", "sailcloth", "violet"] if i % 2 else ["cream", "petals"], int(deg) + 5)
			kit.chunk = "fine_palm%d" % (int(deg) / 45)
			for p: Vector3 in [Vector3(9.4, 0.6, 26), Vector3(10.6, -0.5, 40), Vector3(11.8, 0.45, 40)]:  # What grows in the shade.
				c.blooms(G + _polar(deg + step * p.y * 0.5, p.x, 0.31), Vector2(1.7, 1.2), int(p.z), Basis.IDENTITY, 0.34, ["leaves", "violet"] if i % 2 else ["leaves"])
			kit.chunk = "palm_house"
	_memory_tree()
	_paper(G + Vector3(-3.4, 0.86, 6.9), 160.0, "gardener_note")
	kit.lathe("copper", MeshKit.at(G + Vector3(-3.4, 0, 6.9)), [Vector2(0.3, 0), Vector2(0.24, 0.08), Vector2(0.05, 0.16), Vector2(0.05, 0.8), Vector2(0.3, 0.84), Vector2(0, 0.85)], 18)
	kit.solid("metal", MeshKit.at(G + Vector3(-3.4, 0.42, 6.9)), Vector3(0.4, 0.84, 0.4))
	for deg: float in [45.0, 135.0, 225.0, 315.0]:
		_glow(G + _polar(deg, 9.6, 3.6), Color(0.62, 1.0, 0.5), 0.9, 8.0)
	_zone("ZonePalmHouse", G + Vector3.UP * 5.0, Vector3(24, 10, 24), &"ReverbHall", 0.22)


## The tree that is fed with grief: braided trunk, dark crown, and blossoms that open for the player.
func _memory_tree() -> void:
	var tree := _add(MemoryTree.new(), "MemoryTree", MeshKit.at(G)) as MemoryTree
	kit.lathe("marble", MeshKit.at(G), [Vector2(3.5, 0), Vector2(3.5, 0.5), Vector2(3.1, 0.55), Vector2(3.05, 0.35)], 48)
	kit.lathe("soil", MeshKit.at(G), [Vector2(3.1, 0.36), Vector2(0, 0.6)], 32)
	for i in 10:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 10.0), G + _polar(i * 36.0, 1.8, 0.7)), Vector3(2.3, 1.4, 3.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1911
	var ends: Array[Vector3] = []
	for strand in 7:
		var points := PackedVector3Array()
		for i in 12:
			var u := i / 11.0
			var a := TAU * strand / 7.0 + u * 2.6
			var r := lerpf(0.75, 0.3, smoothstep(0.0, 0.45, u)) + 2.7 * pow(u, 3.0)
			points.append(G + Vector3(sin(a) * r, 0.4 + 6.0 * u - 0.4 * u * u, cos(a) * r))
		for i in 11:
			kit.tube("bark", [points[i], points[i + 1]], lerpf(0.24, 0.07, i / 11.0), 7)
			kit.sphere("bark", points[i + 1], lerpf(0.24, 0.07, i / 11.0), 7)
		ends.append(points[11])
		ends.append(points[9])
	for i in 7:  # Roots over the edge of the bed.
		var a := TAU * i / 7.0 + 0.3
		var root := PackedVector3Array()
		for n in 11:
			var u := n / 10.0
			var turn := a + 0.32 * sin(u * 4.4 + i) * u
			root.append(G + Vector3(sin(turn), 0, cos(turn)) * lerpf(0.5, 2.95, u) + Vector3.UP * (0.47 + 0.75 * pow(1.0 - u, 3.0) + 0.06 * sin(u * 9.0 + i * 2.0) - 0.16 * u))
		for n in 10:
			var thick := lerpf(0.2, 0.05, n / 9.0)
			kit.tube("bark", [root[n], root[n + 1]], thick, 9)
			kit.sphere("bark", root[n + 1], thick, 9)
	kit.chunk = "fine_tree_bed"
	for i in 14:
		c.blooms(G + _polar(i * 25.7 + 8.0, 1.5 + 0.95 * (i % 2), 0.42), Vector2(1.0, 0.9), 26, Basis.IDENTITY, 0.24, ["leaves", "petals_white"] if i % 3 else ["leaves", "violet"])
	kit.chunk = "palm_house"
	for p in ends:
		c.foliage(p + Vector3.UP * 0.35, 1.15, 1100)
	# Vessels in the branches, each with a name tag nobody reads.
	for i in 16:
		var p: Vector3 = ends[i % ends.size()] + Vector3(rng.randf_range(-0.9, 0.9), -0.5, rng.randf_range(-0.9, 0.9))
		var drop := rng.randf_range(0.5, 1.5)
		kit.tube("gold", [p, p + Vector3.DOWN * drop], 0.008, 4)
		c.hanging_vessel(p + Vector3.DOWN * drop, 0.1)
	var blossoms := _add(Node3D.new(), "Blossoms", Transform3D.IDENTITY, tree)
	var k := kit.part(blossoms)
	for i in 230:
		var end := ends[rng.randi() % ends.size()] - G
		var out := Vector3(rng.randfn(), rng.randfn() * 0.8 - 0.1, rng.randfn()).normalized()
		var p := end + Vector3.UP * 0.35 + out * rng.randf_range(1.0, 1.35)
		var side := out.cross(Vector3.UP).normalized()
		var up := side.cross(out)
		for petal in 5:
			var a := TAU * petal / 5.0
			var d := side * cos(a) + up * sin(a)
			var e := side * cos(a + 0.6) + up * sin(a + 0.6)
			k.triangle("blossom", p, p + d * 0.13 + out * 0.03, p + e * 0.1 + out * 0.03, out, out, out)
	k.flush()
	tree.blossoms = blossoms.get_child(0) as MeshInstance3D
	for i in 3:
		var light := _glow(G + _polar(i * 120.0, 2.2, 4.8), Color(0.78, 0.6, 1.0), 0.3, 9.0, i == 0)
		tree.lights.append(light)
	var petals := GPUParticles3D.new()
	petals.amount = 60
	petals.lifetime = 7.0
	petals.emitting = false
	petals.visibility_aabb = AABB(Vector3(-5, -7, -5), Vector3(10, 9, 10))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 3.0
	process.gravity = Vector3(0, -0.35, 0)
	process.initial_velocity_min = 0.05
	process.initial_velocity_max = 0.25
	process.angle_max = 360.0
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.35
	petals.process_material = process
	var flake := QuadMesh.new()
	flake.size = Vector2(0.07, 0.05)
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.86, 0.72, 1.0)
	look.emission_enabled = true
	look.emission = Color(0.5, 0.32, 0.85)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	flake.material = look
	petals.draw_pass_1 = flake
	_add(petals, "Petals", MeshKit.at(Vector3(0, 6.2, 0)), tree)
	tree.petals = petals


# --- grove, pond --------------------------------------------------------------------------------

## Trees hung with vessels. Visitors come to stand next to something that used to be theirs.
func _grove() -> void:
	kit.chunk = "grove"
	var names := ["Mutter", "der Hund", "Lisbeth", "das Haus am Kanal", "Leo", "ein Lied", "der 3. Mai", "?"]
	var spots := [Vector3(-22, 0, 13), Vector3(-29, 0, 4), Vector3(-20.5, 0, -4), Vector3(-29, 0, -12), Vector3(-19, 0, -18), Vector3(-12, 0, 26), Vector3(-17, 0, 20)]
	for i in spots.size():
		var p: Vector3 = G + spots[i]
		kit.lathe("marble", MeshKit.at(p), [Vector2(1.5, 0), Vector2(1.5, 0.3), Vector2(1.3, 0.34), Vector2(1.25, 0.22), Vector2(0, 0.3)], 24)
		kit.lathe("soil", MeshKit.at(p), [Vector2(1.28, 0.25), Vector2(0.6, 0.33), Vector2(0, 0.38)], 24)
		kit.lathe("bark", MeshKit.at(p), [Vector2(0.4, 0.28), Vector2(0.27, 0.42), Vector2(0.19, 0.75)], 10)
		c.blooms(p + Vector3.UP * 0.3, Vector2(1.9, 1.9), 60, Basis.IDENTITY, 0.2, ["leaves", "violet"] if i % 2 else ["leaves", "petals_white"])
		kit.tube("bark", [p, p + Vector3(0.1, 1.3, 0.05), p + Vector3(-0.05, 2.7, 0.0)], 0.17, 8)
		c.foliage(p + Vector3.UP * 3.9, 1.7, 1100)
		kit.solid("wood", MeshKit.at(p + Vector3.UP * 1.3), Vector3(0.6, 2.6, 0.6))
		for v in 5:
			var q := p + _polar(v * 72.0 + i * 31.0, 1.35, 3.1)
			var drop := 0.5 + 0.35 * (v % 3)
			kit.tube("gold", [q, q + Vector3.DOWN * drop], 0.01, 4)
			c.hanging_vessel(q + Vector3.DOWN * drop, 0.13)
			if v == i % 5:
				var tag := MeshKit.at(q + Vector3(0, -drop - 0.72, 0), Vector3(0, 60.0 + 20.0 * i, 0))
				kit.box("paper", tag, Vector3(0.3, 0.12, 0.004))
				_sign(names[i % names.size()], tag * MeshKit.at(Vector3(0, 0, 0.004)), 0.05, Color(0.12, 0.06, 0.04))
				_sign(names[i % names.size()], tag * MeshKit.at(Vector3(0, 0, -0.004), Vector3(0, 180, 0)), 0.05, Color(0.12, 0.06, 0.04))
		if i % 2 == 0:
			_glow(p + Vector3(0, 2.2, 0), Color(1.0, 0.6, 0.28), 1.1, 6.0)
	for b: Array in [[Vector3(-24.5, 0, 8), 100.0], [Vector3(-24.5, 0, -8), 80.0]]:
		_bench(MeshKit.at(G + b[0], Vector3(0, b[1], 0)))
	for i in 7:
		var bed := G + _polar(228.0 + i * 14.0, 34.6, 0.0)
		var turn := Basis(Vector3.UP, deg_to_rad(228.0 + i * 14.0))
		kit.box("marble", Transform3D(turn, bed + Vector3.UP * 0.18), Vector3(6.6, 0.36, 1.6), 0.03)
		kit.box("soil", Transform3D(turn, bed + Vector3.UP * 0.35), Vector3(6.3, 0.06, 1.3))
		_flowers(bed + Vector3.UP * 0.36, Vector2(3.4, 3.4) * 0.45, 26, ["petals", "violet", "sailcloth"], 60 + i)
		kit.solid("stone", Transform3D(turn, bed + Vector3.UP * 0.3), Vector3(6.6, 0.6, 1.6))


func _pond() -> void:
	kit.chunk = "pond"
	var p := G + Vector3(23, 0, 11)
	kit.lathe("marble", MeshKit.at(p), [Vector2(6.6, 0), Vector2(6.6, 0.45), Vector2(6.1, 0.5), Vector2(6.0, 0.2)], 48)
	var f := _fountain_node("Pond", p, level, 6.2, 6.0)
	f.surfaces.append(_water(f, "water_pond", Vector3.UP * 0.34, 6.06, {swell = 0.0025, chop = 0.07, column = 1.0, absorb = Vector3(3.4, 1.5, 2.4), body = Color(0.03, 0.1, 0.07), murk = 2.6, caustic = 0.5}))
	kit.lathe("patina_dark", MeshKit.at(p + Vector3.UP * 0.03), [Vector2(6.1, 0), Vector2(0, 0)], 48)
	for i in 14:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 14.0), p + _polar(i * 360.0 / 14.0, 6.2, 1.1)), Vector3(2.9, 2.2, 0.7))
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in 26:
		var q := p + _polar(rng.randf() * 360.0, sqrt(rng.randf()) * 5.4, 0.355)
		var r := rng.randf_range(0.22, 0.42)
		kit.lathe("leaves", MeshKit.at(q, Vector3(0, rng.randf() * 360.0, 0)), [Vector2(r, 0.012), Vector2(0, 0)], 12, false, 14.0, 346.0)
		if i % 4 == 0:
			for k in 9:
				var out := _polar(k * 40.0, 0.15, 0.07 + 0.05 * (k % 2))
				var side := out.cross(Vector3.UP).normalized() * 0.04
				kit.quad("petals", q, q + out * 0.6 + side, q + out + Vector3.UP * 0.05, q + out * 0.6 - side, Vector3.UP + out)
	# A stone child reading a letter, moss up to the knees.
	kit.lathe("dressed", MeshKit.at(p), [Vector2(0.8, 0), Vector2(0.7, 0.5), Vector2(0.55, 0.75), Vector2(0, 0.75)], 20)
	var child := _add(Statue.new(), "StoneChild", MeshKit.at(p + Vector3.UP * 0.75, Vector3(0, 100, 0))) as Statue
	child.model = load("res://assets/models/citizen_boy.glb")
	child.material = mats["bronze"]
	child.scale = Vector3.ONE * 0.72
	_sign("DEM KIND, DAS NIEMANDEM FEHLT", MeshKit.at(p + Vector3(-6.65, 0.24, 0), Vector3(0, -90, 0)), 0.14, Color(0.16, 0.1, 0.05))
	for b: Array in [[Vector3(14.6, 0, 16), 60.0], [Vector3(20, 0, 21.5), 10.0]]:
		_bench(MeshKit.at(G + b[0], Vector3(0, b[1], 0)))
	for deg: float in [28.0, 62.0, 118.0, 152.0]:
		var q := G + _polar(deg, 28.0, 0.0)
		kit.lathe("copper", MeshKit.at(q), [Vector2(0.32, 0), Vector2(0.28, 0.35), Vector2(0.1, 0.6), Vector2(0.075, 3.4), Vector2(0.2, 3.55)], 16)
		_vessel_lamp(kit, q + Vector3.UP * 3.5, 0.3)
		kit.solid("metal", MeshKit.at(q + Vector3.UP * 1.5), Vector3(0.45, 3.0, 0.45))
	for q: Vector3 in [Vector3(16, 0, -20), Vector3(24, 0, -14), Vector3(10, 0, 27)]:
		_tub_tree(G + q)


# --- flowers, sculpture, pavilion ---------------------------------------------------------------

func _dress_gardens() -> void:
	# The bridge: flower troughs on the parapets, flags on the lantern posts.
	const FROM := Vector3(107, 0, -21.8)
	const TO := Vector3(107, 2, -62.8)
	for i in 14:
		var u := (i + 0.7) / 14.4
		var p := FROM.lerp(TO, u) + Vector3.UP * 1.5 * 4.0 * u * (1.0 - u)
		for s: float in [-1.0, 1.0]:
			kit.chunk = "fine_bridge%d" % (i / 5)
			var edge := p + Vector3(s * 3.12, 1.2, 0)
			kit.box("board_green", MeshKit.at(edge + Vector3.UP * 0.14), Vector3(0.42, 0.28, 2.2), 0.02)
			for n in 4:
				c.blooms(edge + Vector3(0, 0.24, (n - 1.5) * 0.55), Vector2(0.5, 0.6), 26, Basis(Vector3.UP, -s * PI * 0.5), 0.3, [["petals", "petals_white"], ["petals_yellow", "petals_pink"], ["violet", "petals_white"]][i % 3])
			for n in 5:  # What spills over the edge.
				c.blooms(edge + Vector3(-s * 0.27, -0.35, (n - 2) * 0.45), Vector2(0.4, 0.12), 12, Basis(Vector3.UP, -s * PI * 0.5), 0.5, ["petals_pink", "petals_white"])
			kit.box("trim", MeshKit.at(edge + Vector3(-s * 0.24, -0.62, 0)), Vector3(0.08, 0.5, 1.7), 0.02)
			kit.torus("gold", MeshKit.at(edge + Vector3(-s * 0.29, -0.62, 0), Vector3(0, 0, 90)), 0.17, 0.018, 20, 5)
	kit.chunk = "bridge_flags"
	for i in range(1, 4):
		var u := i / 4.0
		var p := FROM.lerp(TO, u) + Vector3.UP * 1.5 * 4.0 * u * (1.0 - u)
		for s: float in [-1.0, 1.0]:
			_banner(MeshKit.at(p + Vector3(s * 2.8, 3.9, 0), Vector3(0, -s * 90.0, 0)), 0.7, 2.1, "cloth_wine" if i % 2 else "board_green")
	# Borders along the lawns.
	var n := 0
	for sector: Vector2 in [Vector2(14, 80), Vector2(100, 164), Vector2(196, 346)]:
		for deg: float in [sector.x + 1.8, sector.y - 1.8]:
			for part in 3:
				_border(G + _polar(deg, 18.2 + part * 4.7, 0.06), G + _polar(deg, 22.2 + part * 4.7, 0.06), n)
				n += 1
	for deg: float in [22.0, 38.0, 54.0, 70.0, 108.0, 124.0, 140.0, 156.0, 204.0, 220.0, 322.0, 338.0]:
		_topiary(G + _polar(deg, 18.6, 0.05), n)
		n += 1
	_rose_walk()
	_sleeping_head(G + _polar(33.0, 25.2, 0.0))
	_flower_clock(G + _polar(147.0, 25.2, 0.05))
	_pavilion(G + _polar(212.0, 25.5, 0.0))
	for i in 6:  # Drifts of flowers in the grass.
		kit.chunk = "fine_drift%d" % i
		var deg: float = [30.0, 72.0, 118.0, 250.0, 283.0, 318.0][i]
		var middle := G + _polar(deg, [30.6, 21.0, 29.5, 29.5, 30.5, 21.5][i], 0.05)
		for j in 7:
			c.blooms(middle + _polar(j * 51.0, 0.75 if j else 0.0, 0.0), Vector2(1.3, 1.3), 70, Basis.IDENTITY, 0.3, [["petals_yellow", "petals_white"], ["petals", "petals_pink"], ["violet", "petals_white"]][i % 3])


## Clipped knee-high hedge with flowers on both sides.
func _border(a: Vector3, b: Vector3, index: int) -> void:
	var turn := Basis.looking_at(b - a)
	var length := a.distance_to(b)
	kit.chunk = "borders"
	kit.box("hedge", Transform3D(turn, (a + b) * 0.5 + Vector3.UP * 0.2), Vector3(0.32, 0.4, length), 0.06)
	kit.chunk = "fine_border%d" % (index / 3)
	var colors: Array = [["petals", "petals_white"], ["petals_yellow", "petals"], ["petals_pink", "petals_white"], ["violet", "petals_yellow"]][index % 4]
	c.blooms((a + b) * 0.5 + Vector3.UP * 0.32, Vector2(0.4, length), int(length * 40), turn, 0.18, ["leaves"])
	for s: float in [-1.0, 1.0]:
		c.blooms((a + b) * 0.5 + turn.x * s * 0.34, Vector2(length, 0.4), int(length * 45), Basis(turn.z * s, Vector3.UP, turn.x * s).orthonormalized(), 0.26, colors)


## Clipped figures in tubs: balls on a stem, cones, spirals.
func _topiary(p: Vector3, index: int) -> void:
	kit.chunk = "topiary"
	kit.lathe("trim", MeshKit.at(p), [Vector2(0.34, 0), Vector2(0.42, 0.45), Vector2(0.47, 0.5), Vector2(0.4, 0.52), Vector2(0, 0.46)], 16)
	kit.torus("gold", MeshKit.at(p + Vector3.UP * 0.4), 0.42, 0.018, 20, 5)
	kit.solid("stone", MeshKit.at(p + Vector3.UP * 0.9), Vector3(0.75, 1.8, 0.75))
	match index % 3:
		0:
			kit.tube("bark", [p + Vector3.UP * 0.4, p + Vector3.UP * 2.2], 0.05, 6)
			for i in 3:
				c.foliage(p + Vector3.UP * (0.95 + i * 0.72), 0.42 - i * 0.09, 130)
		1:
			kit.lathe("hedge", MeshKit.at(p), [Vector2(0.36, 0.5), Vector2(0.4, 0.65), Vector2(0.02, 2.6)], 14)
			for i in 7:
				c.foliage(p + Vector3.UP * (0.75 + i * 0.26), 0.44 - i * 0.055, 60)
		2:
			for i in 22:
				var u := i / 21.0
				kit.sphere("hedge", p + _polar(u * 1000.0, 0.27 * (1.0 - u), 0.62 + u * 1.9), 0.22 - 0.13 * u, 9)


## Five arches with climbing roses over the way to the palm house.
func _rose_walk() -> void:
	for i in 5:
		var z := 32.0 - i * 3.3
		var arch := PackedVector3Array()
		for j in 17:
			var a := PI * j / 16.0
			arch.append(G + Vector3(cos(a) * 3.1, 2.5 + sin(a) * 1.7, z))
		arch.insert(0, G + Vector3(3.1, 0, z))
		arch.append(G + Vector3(-3.1, 0, z))
		kit.chunk = "rose_walk"
		for s: float in [-0.22, 0.22]:
			var bow := PackedVector3Array()
			for q in arch:
				bow.append(q + Vector3(0, 0, s))
			kit.tube("copper", bow, 0.04, 6)
		for j in arch.size():
			kit.box("copper", MeshKit.at(arch[j]), Vector3(0.05, 0.05, 0.44))
		for s: float in [-3.1, 3.1]:
			kit.solid("metal", MeshKit.at(G + Vector3(s, 1.2, z)), Vector3(0.3, 2.4, 0.6))
			kit.lathe("trim", MeshKit.at(G + Vector3(s, 0, z)), [Vector2(0.42, 0), Vector2(0.42, 0.3), Vector2(0.36, 0.36), Vector2(0, 0.36)], 14)
		c.hanging_vessel(G + Vector3(0, 3.9, z), 0.12)
		kit.chunk = "fine_roses%d" % (i / 2)
		for j in arch.size() - 1:
			for part in 3:
				var q := arch[j].lerp(arch[j + 1], (part + 0.5) / 3.0)
				if q.y < 2.3 and part == 1:
					q.z += 0.15
				var out := (q - (G + Vector3(0, 1.6, z))).normalized()
				c.blooms(q, Vector2(0.5, 0.7), 16 if j % 16 else 45, Basis(Quaternion(Vector3.UP, out)), 0.22, ["petals", "petals_pink", "petals_white"])


## A colossal face asleep in the lawn. Children are allowed to climb on it, but there are none.
func _sleeping_head(p: Vector3) -> void:
	kit.chunk = "sleeping_head"
	var tilt := Transform3D(Basis(Vector3.UP, deg_to_rad(-52.0)) * Basis(Vector3.RIGHT, deg_to_rad(-38.0)), p + Vector3.UP * 1.75)
	_sculpted_head(tilt * MeshKit.at(Vector3(0, -0.25, -0.15), Vector3(0, 180, 0)), "woman_a", 23.0)
	for i in 90:  # Grass and ivy have grown into hair.
		var a := deg_to_rad(-100.0 + 200.0 * fmod(i * 0.618, 1.0))
		var r := lerpf(0.68, 1.0, fmod(i * 0.377, 1.0))
		if cos(a) * r > 0.42 + 0.12 * sin(a * 7.0) or r > 0.95:
			c.foliage(tilt * Vector3(sin(a) * r * 2.1, cos(a) * r * 3.05, 2.3 * sqrt(1.0 - r * r) - 0.05), 0.33, 40)
	kit.solid("stone", tilt * MeshKit.at(Vector3(0, 0, -0.4)), Vector3(3.6, 4.6, 1.8))
	for i in 26:
		var q := p + _polar(i * 13.8, 2.5 + 0.35 * sin(i * 2.7), 0.05)
		c.foliage(q + Vector3.UP * 0.12, 0.34 + 0.1 * sin(i * 1.9), 45)
	kit.chunk = "fine_head"
	for i in 20:
		c.blooms(p + _polar(i * 18.0, 3.1, 0.05), Vector2(0.9, 0.9), 34, Basis.IDENTITY, 0.28, ["petals_white", "violet"])
	kit.chunk = "sleeping_head"
	var plate := MeshKit.at(p + Vector3(-3.4, 0.0, 1.4), Vector3(0, -60, 0))
	kit.box("walnut", plate * MeshKit.at(Vector3(0, 0.4, -0.05)), Vector3(0.08, 0.8, 0.06))
	kit.box("board_green", plate * MeshKit.at(Vector3(0, 0.85, 0), Vector3(-20, 0, 0)), Vector3(1.1, 0.5, 0.05), 0.01)
	_small_sign("DIE SCHLAFENDE\nWecken verboten", plate * MeshKit.at(Vector3(0, 0.85, 0.03), Vector3(-20, 0, 0)), 0.11, Color(1.0, 0.84, 0.5))


## Head of one of the citizens as a sculpture: eyes shut, glazed white. `xf` is the middle of the head, looking along -Z.
func _sculpted_head(xf: Transform3D, who: String, size: float) -> void:
	var source := (load("res://assets/models/faces/%s.glb" % who) as PackedScene).instantiate()
	var mesh := (source.find_child("Face", true, false) as MeshInstance3D).mesh as ArrayMesh
	var middle := Vector3(0, 1.712, 0.0)
	var weights := {&"blink": 1.0, &"smile": 0.25}
	for surface in mesh.get_surface_count():
		var part := mesh.surface_get_material(surface).resource_name
		if not (part.begins_with("face_skin") or part.begins_with("face_brows")):
			continue
		var arrays := mesh.surface_get_arrays(surface)
		var spots := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var normals := (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		var shapes := mesh.surface_get_blend_shape_arrays(surface)
		for shape in mesh.get_blend_shape_count():
			var weight: float = weights.get(mesh.get_blend_shape_name(shape), 0.0)
			if weight == 0.0:
				continue
			var moved: PackedVector3Array = shapes[shape][Mesh.ARRAY_VERTEX]
			var turned: PackedVector3Array = shapes[shape][Mesh.ARRAY_NORMAL]
			var own := 1.0 if mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED else 0.0
			for i in spots.size():
				spots[i] += (moved[i] - own * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]) * weight
				normals[i] += (turned[i] - own * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i]) * weight
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, order.size(), 3):
			var a := order[i]
			var b := order[i + 1]
			var d := order[i + 2]
			if spots[a].z > 0.075:  # The back of the head lies in the ground.
				continue
			kit.triangle("statue" if part.begins_with("face_skin") else "copper", xf * ((spots[a] - middle) * size), xf * ((spots[b] - middle) * size), xf * ((spots[d] - middle) * size),
					(xf.basis * normals[a]).normalized(), (xf.basis * normals[b]).normalized(), (xf.basis * normals[d]).normalized())
	source.free()


## Floral clock: twelve hours in bloom, the hands grown over.
func _flower_clock(p: Vector3) -> void:
	kit.chunk = "flower_clock"
	var dial := Transform3D(Basis(Vector3.UP, deg_to_rad(-33.0)) * Basis(Vector3.RIGHT, deg_to_rad(14.0)), p + Vector3.UP * 0.55)
	kit.lathe("trim", MeshKit.at(p), [Vector2(3.5, 0), Vector2(3.5, 0.3), Vector2(3.2, 0.34), Vector2(3.1, 0.1)], 40)
	kit.lathe("soil", dial, [Vector2(3.05, -0.1), Vector2(3.0, 0.02), Vector2(0, 0.05)], 36)
	kit.torus("trim", dial * MeshKit.at(Vector3(0, 0.05, 0)), 2.95, 0.09, 40, 6)
	for i in 12:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 12.0), p + _polar(i * 30.0, 2.9, 0.5)), Vector3(1.7, 1.0, 1.2))
	kit.chunk = "fine_clock"
	for ring: Array in [[0.5, 6, "petals_yellow"], [1.05, 10, "petals"], [1.6, 14, "petals_white"], [2.6, 24, "violet"]]:
		for i: int in ring[1]:
			c.blooms(dial * _polar(i * 360.0 / ring[1], ring[0], 0.03), Vector2(0.72, 0.62), 26, dial.basis, 0.14, [ring[2]])
	for i in 12:
		var hour := dial * MeshKit.at(Vector3(0, 0.16, 0), Vector3(0, i * 30.0, 0))
		kit.box("gold", hour * MeshKit.at(Vector3(0, 0, 2.1)), Vector3(0.12, 0.08, 0.62 if i % 3 == 0 else 0.4), 0.02)
	for hand: Vector2 in [Vector2(20, 1.6), Vector2(138, 1.1)]:
		var h := dial * MeshKit.at(Vector3(0, 0.24, 0), Vector3(0, hand.x, 0))
		kit.box("copper", h * MeshKit.at(Vector3(0, 0, hand.y * 0.5)), Vector3(0.12, 0.05, hand.y), 0.02)
		c.blooms(h * Vector3(0, 0.02, hand.y * 0.6), Vector2(0.4, 0.9), 30, h.basis, 0.12, ["leaves", "petals_white"])


## Bandstand with music stands for a band that has forgotten how to play.
func _pavilion(p: Vector3) -> void:
	kit.chunk = "pavilion"
	var turn := MeshKit.at(p, Vector3(0, 22.5, 0))
	kit.lathe("trim", turn, [Vector2(3.9, 0), Vector2(3.9, 0.22), Vector2(3.6, 0.22), Vector2(3.6, 0.44), Vector2(3.3, 0.44)], 8)
	kit.lathe("mosaic", turn * MeshKit.at(Vector3(0, 0.44, 0)), [Vector2(3.35, 0), Vector2(0, 0)], 8)
	for i in 4:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 8.0), p + Vector3.UP * 0.11), Vector3(3.2, 0.22, 7.2))
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 8.0), p + Vector3.UP * 0.33), Vector3(2.9, 0.22, 6.65))
	for i in 8:
		var foot := p + _polar(i * 45.0 + 22.5, 3.1, 0.44)
		kit.lathe("trim", MeshKit.at(foot), [Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0.11, 0.42), Vector2(0.1, 2.9), Vector2(0.24, 3.1)], 14)
		kit.torus("gold", MeshKit.at(foot + Vector3.UP * 2.85), 0.12, 0.025, 14, 5)
		kit.solid("stone", MeshKit.at(foot + Vector3.UP * 1.5), Vector3(0.3, 3.0, 0.3))
		var next := p + _polar(i * 45.0 + 67.5, 3.1, 0.44)
		var bow := PackedVector3Array()
		for j in 9:
			var u := j / 8.0
			bow.append(foot.lerp(next, u) + Vector3.UP * (2.5 + 0.55 * sin(PI * u)))
		kit.tube("gold", bow, 0.03, 5)
		kit.box("trim", Transform3D(Basis(Vector3.UP, deg_to_rad(i * 45.0 + 45.0)), (foot + next) * 0.5 + Vector3.UP * 3.2), Vector3(2.5, 0.3, 0.3), 0.03)
		for j in 7:
			kit.sphere("bulbs", foot.lerp(next, (j + 0.5) / 7.0) + _polar(i * 45.0 + 45.0, 0.18, 3.05), 0.035, 6)
		if i % 2:
			var rail := foot.lerp(next, 0.5)
			kit.tube("gold", [foot + Vector3.UP * 0.9, next + Vector3.UP * 0.9], 0.03, 6)
			for j in 10:
				var q := foot.lerp(next, (j + 0.5) / 10.0)
				kit.tube("iron", [q, q + Vector3.UP * 0.9], 0.014, 4)
			kit.solid("metal", Transform3D(Basis(Vector3.UP, deg_to_rad(i * 45.0 + 45.0)), rail + Vector3.UP * 0.5), Vector3(2.3, 1.0, 0.1))
	kit.lathe("copper", turn, [Vector2(3.7, 3.75), Vector2(3.6, 3.9), Vector2(3.1, 4.5), Vector2(2.0, 5.3), Vector2(0.9, 5.7), Vector2(0.5, 6.2), Vector2(0.12, 6.4), Vector2(0.05, 7.3)], 8)
	kit.lathe("cream_flat", turn, [Vector2(0, 4.0), Vector2(3.6, 3.78)], 8)
	kit.sphere("gold", p + Vector3.UP * 7.35, 0.14, 10)
	c.hanging_vessel(p + Vector3.UP * 3.5, 0.2)
	for i in 5:
		var stand := MeshKit.at(p + _polar(i * 34.0 - 68.0 + 32.0, 1.7, 0.44), Vector3(0, i * 34.0 - 36.0, 0))
		kit.tube("gold", [stand.origin, stand.origin + Vector3.UP * 1.05], 0.014, 5)
		kit.box("gold", stand * MeshKit.at(Vector3(0, 1.15, 0), Vector3(25, 0, 0)), Vector3(0.46, 0.32, 0.015))
		kit.box("paper", stand * MeshKit.at(Vector3(0, 1.17, -0.015), Vector3(25, 0, 0)), Vector3(0.4, 0.28, 0.006))
	_glow(p + Vector3.UP * 3.0, Color(1.0, 0.66, 0.36), 1.0, 6.0)


# --- shed and underside -------------------------------------------------------------------------

func _shed() -> void:
	kit.chunk = "shed"
	var s := G + Vector3(33.8, 0, 0)
	for z: float in [-2.0, 2.0]:
		kit.block("floorboards", MeshKit.at(s + Vector3(0, 1.4, z)), Vector3(4.6, 2.8, 0.14), "wood")
	for z: float in [-1.35, 1.35]:
		kit.block("floorboards", MeshKit.at(s + Vector3(-2.3, 1.4, z)), Vector3(0.14, 2.8, 1.4), "wood")
		kit.block("floorboards", MeshKit.at(s + Vector3(2.3, 1.4, z)), Vector3(0.14, 2.8, 1.4), "wood")
	for side: float in [-1.0, 1.0]:
		kit.box("copper", MeshKit.at(s + Vector3(0, 3.1, side * 1.15), Vector3(side * 24.0, 0, 0)), Vector3(5.2, 0.07, 2.75))
	kit.solid("metal", MeshKit.at(s + Vector3(0, 2.9, 0)), Vector3(4.8, 0.2, 4.4))
	_sign("GERÄTE. Bitte nicht nach unten sehen.", MeshKit.at(s + Vector3(-2.38, 2.42, 0), Vector3(0, -90, 0)), 0.13, Color(0.95, 0.78, 0.45), null, 1.6)
	kit.block("floorboards", MeshKit.at(s + Vector3(0.6, 0.85, -1.65)), Vector3(2.6, 0.07, 0.55), "wood")
	_recorder(s + Vector3(0.9, 0.89, -1.65), 0.0, "quint")
	for i in 5:  # Spades and rakes along the wall.
		kit.tube("walnut", [s + Vector3(-1.4 + i * 0.5, 0.05, 1.7), s + Vector3(-1.35 + i * 0.5, 1.6 + 0.1 * (i % 2), 1.9)], 0.018, 6)
		kit.box("iron", MeshKit.at(s + Vector3(-1.4 + i * 0.5, 0.18, 1.7), Vector3(-6, 0, 0)), Vector3(0.2, 0.28, 0.02), 0.005)
	_glow(s + Vector3(0, 2.4, 0), Color(1.0, 0.62, 0.32), 1.0, 5.0)


## What carries the flowers: vessels on chains, a man with a ledger, and a row of shoes beside a hatch.
func _underside() -> void:
	kit.chunk = "underside"
	var x := G.x + 41.6
	kit.block("iron", MeshKit.at(Vector3(G.x + 40.0, 1.9, G.z)), Vector3(5.6, 0.2, 2.4), "metal", 0.02)
	kit.railing("iron", Vector3(x - 2.0, 2.0, G.z - 1.2), Vector3(x + 1.2, 2.0, G.z - 1.2), 1.05, 2.4)
	kit.railing("iron", Vector3(x + 1.2, 2.0, G.z - 1.2), Vector3(x + 1.2, 2.0, G.z + 1.2), 1.05, 2.4)
	kit.solid("metal", MeshKit.at(Vector3(x - 1.6, 3.2, G.z + 1.25)), Vector3(1.0, 2.4, 0.12))
	const STEPS := 34
	for i in STEPS:
		var y := 2.0 - (i + 1) * 0.21
		var z := G.z + 1.2 + (i + 0.5) * 0.36
		kit.block("iron", MeshKit.at(Vector3(x, y - 0.05, z)), Vector3(2.2, 0.1, 0.4), "metal")
	var foot := Vector3(x, 2.0 - STEPS * 0.21, G.z + 1.2 + STEPS * 0.36)
	for s: float in [-1.12, 1.12]:
		kit.tube("iron", [Vector3(x + s, 1.9, G.z + 1.2), Vector3(x + s, foot.y - 0.1, foot.z)], 0.07, 6)
		kit.tube("iron", [Vector3(x + s, 3.0, G.z + 1.2), Vector3(x + s, foot.y + 1.0, foot.z)], 0.035, 6)
		for i in 9:
			var u := i / 8.0
			var p := Vector3(x + s, lerpf(1.9, foot.y, u), lerpf(G.z + 1.2, foot.z, u))
			kit.tube("iron", [p, p + Vector3.UP * 1.05], 0.022, 5)
			kit.solid("metal", MeshKit.at(p + Vector3(signf(s) * 0.06, 1.3, 0)), Vector3(0.1, 3.6, 1.7))
	var floor_y := foot.y - 0.1
	var mid := Vector3(x - 1.0, floor_y, foot.z + 5.0)
	kit.block("iron", MeshKit.at(mid + Vector3(0, -0.1, 0)), Vector3(8.0, 0.2, 10.0), "metal", 0.02)
	for a: Array in [[Vector3(-4, 0, -5), Vector3(-0.2, 0, -5)], [Vector3(2.2, 0, -5), Vector3(4, 0, -5)], [Vector3(4, 0, -5), Vector3(4, 0, 5)], [Vector3(4, 0, 5), Vector3(-4, 0, 5)], [Vector3(-4, 0, 5), Vector3(-4, 0, -5)]]:
		kit.railing("iron", mid + a[0], mid + a[1], 1.05, 2.6)
	for p: Vector3 in [Vector3(-4, 0, -5), Vector3(4, 0, -5), Vector3(-4, 0, 5), Vector3(4, 0, 5)]:
		kit.tube("iron", [mid + p, mid + p + Vector3(-3.0 if p.x > 0.0 else -1.0, 6.2, 0)], 0.06, 6)
	# Hatch: two leaves, a wheel, scratches.
	for s: float in [-1.0, 1.0]:
		kit.box("copper", MeshKit.at(mid + Vector3(s * 0.62 - 0.6, 0.03, 1.0)), Vector3(1.2, 0.06, 2.4), 0.02)
		for z: float in [0.2, 1.0, 1.8]:
			kit.box("iron", MeshKit.at(mid + Vector3(s * 0.62 - 0.6, 0.07, z)), Vector3(1.1, 0.04, 0.09), 0.01)
	kit.torus("gold", MeshKit.at(mid + Vector3(-0.6, 0.72, 2.7), Vector3(90, 0, 0)), 0.24, 0.022, 24, 6)
	kit.tube("iron", [mid + Vector3(-0.6, 0, 2.7), mid + Vector3(-0.6, 0.72, 2.7)], 0.035, 8)
	_sign("AUSGANG", MeshKit.at(mid + Vector3(-0.6, 0.09, 2.38), Vector3(-90, 0, 0)), 0.2, Color(0.95, 0.75, 0.4))
	for i in 22:
		var p := mid + Vector3(-3.4 + (i % 11) * 0.28 + (0.0 if i < 11 else 0.05), 0, -3.9 + (0.0 if i < 11 else 0.55))
		for s: float in [-1.0, 1.0]:
			_shoe(kit, MeshKit.at(p + Vector3(s * 0.055, 0, 0), Vector3(0, 180, 0)) * Transform3D(Basis.from_scale(Vector3.ONE * (0.6 if i % 7 == 3 else 0.9)), Vector3.ZERO))
	kit.block("walnut", MeshKit.at(mid + Vector3(3.1, 0.78, 2.6)), Vector3(0.9, 0.06, 1.7), "wood", 0.015)
	for z: float in [1.9, 3.3]:
		kit.box("walnut", MeshKit.at(mid + Vector3(3.1, 0.39, z)), Vector3(0.8, 0.76, 0.06))
	_paper(mid + Vector3(3.0, 0.82, 2.3), -90.0, "ballast_book")
	_recorder(mid + Vector3(3.15, 0.81, 3.05), -90.0, "ballast_man")
	for i in 8:  # Ballast on chains, close enough to touch.
		var top := mid + Vector3(-6.5 - 2.6 * (i % 2), 4.0, -9.0 + i * 3.4)
		kit.tube("iron", [top, top + Vector3.DOWN * (3.0 + i % 3)], 0.05, 5)
		c.hanging_vessel(top + Vector3.DOWN * (3.0 + i % 3), 0.75)
	_glow(mid + Vector3(-5.0, 0.6, 0.0), Color(1.0, 0.5, 0.2), 3.0, 12.0)
	_glow(mid + Vector3(2.4, 2.6, 2.6), Color(1.0, 0.62, 0.32), 1.6, 6.0, true)
	var phial := _take("ResidueVessel", MeshKit.at(mid + Vector3(-3.3, 0.0, 4.2)), Vector3(0.3, 0.5, 0.3), "Vergessenes Gefäß", "residuum", 20.0, "Mehr Residuum: +20. Darin war ein Winken.")
	var k := kit.part(phial)
	k.lathe("gold", MeshKit.at(Vector3.ZERO), [Vector2(0.12, 0), Vector2(0.13, 0.05), Vector2(0.08, 0.08)], 16)
	k.lathe("glow_violet", MeshKit.at(Vector3.ZERO), [Vector2(0.07, 0.08), Vector2(0.12, 0.17), Vector2(0.11, 0.3), Vector2(0.05, 0.38)], 16)
	k.lathe("gold", MeshKit.at(Vector3.ZERO), [Vector2(0.1, 0.36), Vector2(0.06, 0.42), Vector2(0.01, 0.5)], 14)
	k.flush()
	_zone("ZoneUnderside", mid + Vector3(0, 1.5, 0), Vector3(9, 5, 11), &"ReverbHall", 0.3)


# --- cable car station --------------------------------------------------------------------------

func _weight(p: Vector3, kilos: float, memory: String) -> void:
	var body := _prop("Weight%d" % int(kilos), MeshKit.at(p), kilos, "metal", "impact_metal", "%s (%d)" % [memory, int(kilos)])
	body.returns_home = true
	var r := 0.1 + kilos * 0.0035
	var h := 0.2 + kilos * 0.006
	_shape(body, Vector3(r * 1.9, h, r * 1.9))
	var k := kit.part(body)
	k.lathe("gold", MeshKit.at(Vector3(0, -h * 0.5, 0)), [Vector2(0, 0), Vector2(r, 0), Vector2(r * 1.05, h * 0.1), Vector2(r * 0.92, h * 0.16)], 20)
	k.lathe("glow_soft", MeshKit.at(Vector3(0, -h * 0.5, 0)), [Vector2(r * 0.8, h * 0.16), Vector2(r * 0.95, h * 0.4), Vector2(r * 0.85, h * 0.7)], 20)
	k.lathe("gold", MeshKit.at(Vector3(0, -h * 0.5, 0)), [Vector2(r * 0.95, h * 0.7), Vector2(r * 0.8, h * 0.82), Vector2(r * 0.25, h * 0.88), Vector2(r * 0.2, h), Vector2(0, h)], 20)
	for i in 4:
		k.tube("gold", [_polar(i * 90.0 + 45.0, r * 0.98, -h * 0.36), _polar(i * 90.0 + 45.0, r * 1.02, 0.0), _polar(i * 90.0 + 45.0, r * 0.94, h * 0.22)], 0.008, 5)
	k.box("paper", MeshKit.at(Vector3(0, 0.0, r * 1.06)), Vector3(r * 1.3, h * 0.34, 0.006))
	k.flush()
	_sign(str(int(kilos)), MeshKit.at(Vector3(0, 0.0, r * 1.06 + 0.005)), h * 0.3, Color(0.1, 0.05, 0.03), body)


func _station() -> void:
	kit.chunk = "station"
	var s := STATION
	kit.block("paving", MeshKit.at(s + Vector3(0, -0.3, 0)), Vector3(16, 0.6, 10.4), "stone")
	kit.box("marble", MeshKit.at(s + Vector3(0, -1.1, 0)), Vector3(16.6, 1.0, 11.0), 0.1)
	for x: float in [-7.4, 0.0, 7.4]:
		kit.tube("copper", [s + Vector3(x, -1.4, -5.0), s + Vector3(x, -6.0, -2.0), s + Vector3(x, -9.0, 6.0)], 0.4, 8)
	_parapet(s + Vector3(-7.7, 0, 1.6), s + Vector3(-7.7, 0, -4.9))
	_parapet(s + Vector3(7.7, 0, 1.6), s + Vector3(7.7, 0, -4.9))
	_parapet(s + Vector3(-7.7, 0, -4.9), s + Vector3(-1.9, 0, -4.9))
	_parapet(s + Vector3(1.9, 0, -4.9), s + Vector3(7.7, 0, -4.9))
	kit.solid("metal", MeshKit.at(s + Vector3(0, 1.3, -5.1)), Vector3(3.8, 2.6, 0.2))
	_hall_roof(s)
	_sign("SEILBAHN ZUM ARCHIV", MeshKit.at(s + Vector3(0, 4.55, 4.35)), 0.42, Color(0.16, 0.1, 0.05))
	city.pan = _passenger_scale(s + Vector3(-4.7, 0, -1.6), 25, "FAHRGAST")
	# Shelf with the memories.
	kit.block("walnut", MeshKit.at(s + Vector3(4.9, 0.42, -2.2)), Vector3(3.4, 0.84, 0.8), "wood", 0.03)
	kit.box("walnut", MeshKit.at(s + Vector3(4.9, 1.5, -2.62)), Vector3(3.4, 1.4, 0.06))
	_sign("ABGEGEBENE GEWICHTE\nnach Gebrauch zurückstellen", MeshKit.at(s + Vector3(4.9, 1.85, -2.58)), 0.13, Color(0.95, 0.78, 0.45))
	_weight(s + Vector3(3.75, 1.02, -2.2), 5.0, "Ein Streit")
	_weight(s + Vector3(4.45, 1.02, -2.2), 8.0, "Ein Sommer")
	_weight(s + Vector3(5.2, 1.02, -2.2), 12.0, "Ein Name")
	_weight(s + Vector3(6.0, 1.04, -2.2), 20.0, "Ein Kind")
	_paper(s + Vector3(3.3, 0.86, -2.0), 10.0, "cable_rules")
	_glow(s + Vector3(-4.7, 3.6, -0.6), Color(1.0, 0.72, 0.42), 2.0, 6.5)
	_glow(s + Vector3(4.9, 3.4, -0.8), Color(1.0, 0.72, 0.42), 1.8, 6.5)
	_zone("ZoneStation", s + Vector3(0, 2.2, 0), Vector3(15, 4.4, 9), &"ReverbHall", 0.16)


## Large scale with a dial. The load has to match `target`.
func _passenger_scale(p: Vector3, target: int, title: String) -> BalancePan:
	var pan := _add(BalancePan.new(), "PassengerScale", MeshKit.at(p)) as BalancePan
	kit.block("walnut", MeshKit.at(p + Vector3(0, 0.35, 0)), Vector3(2.3, 0.7, 1.7), "wood", 0.04)
	kit.block("copper", MeshKit.at(p + Vector3(0, 0.74, 0)), Vector3(2.0, 0.08, 1.5), "metal", 0.02)
	for side: Array in [[Vector3(0, 0.84, -0.72), Vector3(2.0, 0.14, 0.05)], [Vector3(0, 0.84, 0.72), Vector3(2.0, 0.14, 0.05)], [Vector3(-0.98, 0.84, 0), Vector3(0.05, 0.14, 1.5)], [Vector3(0.98, 0.84, 0), Vector3(0.05, 0.14, 1.5)]]:
		kit.block("gold", MeshKit.at(p + side[0]), side[1], "metal", 0.01)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 4
	_shape(area, Vector3(1.9, 1.2, 1.4), Vector3(0, 1.3, 0))
	_add(area, "Area", Transform3D.IDENTITY, pan)
	pan.area = area
	kit.lathe("copper", MeshKit.at(p + Vector3(0, 0, -1.5)), [Vector2(0.4, 0), Vector2(0.34, 0.2), Vector2(0.14, 0.5), Vector2(0.11, 2.2)], 18)
	kit.solid("metal", MeshKit.at(p + Vector3(0, 1.5, -1.5)), Vector3(0.6, 3.0, 0.5))
	var beam := _add(Node3D.new(), "Beam", MeshKit.at(Vector3(0, 3.3, -1.5)), pan)
	var b := kit.part(beam)
	b.tube("gold", [Vector3(-1.5, 0, 0), Vector3(0, 0.16, 0), Vector3(1.5, 0, 0)], 0.05, 8)
	for x: float in [-1.5, 1.5]:
		b.sphere("gold", Vector3(x, 0, 0), 0.09, 10)
		b.tube("gold", [Vector3(x, 0, 0), Vector3(x, -0.6, 0)], 0.012, 5)
		b.lathe("copper", MeshKit.at(Vector3(x, -0.75, 0)), [Vector2(0, 0), Vector2(0.2, 0.04), Vector2(0.3, 0.14)], 18)
	b.flush()
	pan.beam = beam
	var face := p + Vector3(0, 2.45, -1.26)
	kit.cylinder("dial", MeshKit.at(face, Vector3(90, 0, 0)), 0.62, 0.08, 40)
	kit.torus("gold", MeshKit.at(face, Vector3(90, 0, 0)), 0.64, 0.05, 40, 8)
	for i in 9:
		var a := deg_to_rad(110.0 - 27.5 * i)
		kit.box("black", MeshKit.at(face + Vector3(-sin(a) * 0.54, cos(a) * 0.54, 0.045), Vector3(0, 0, rad_to_deg(a))), Vector3(0.014, 0.08, 0.004))
		_sign(str(i * 5), MeshKit.at(face + Vector3(-sin(a) * 0.42, cos(a) * 0.42, 0.046)), 0.1, Color(0.5, 0.03, 0.02) if i * 5 == target else Color(0.08, 0.05, 0.03))
	_sign("%s\n%d" % [title, target], MeshKit.at(face + Vector3(0, -0.26, 0.046)), 0.09, Color(0.5, 0.03, 0.02))
	var needle := _add(Node3D.new(), "Needle", MeshKit.at(Vector3(0, 2.45, -1.2)), pan)
	var n := kit.part(needle)
	n.box("black", MeshKit.at(Vector3(0, 0.2, 0)), Vector3(0.02, 0.5, 0.008))
	n.sphere("gold", Vector3.ZERO, 0.035, 8)
	n.flush()
	pan.needle = needle
	pan.target = target
	return pan


## Open iron and glass roof shared by both cable car stations.
func _hall_roof(s: Vector3) -> void:
	for x: float in [-7.0, -2.6, 2.6, 7.0]:
		for z: float in [-4.2, 4.2]:
			kit.lathe("copper", MeshKit.at(s + Vector3(x, 0, z)), [Vector2(0.24, 0), Vector2(0.24, 0.3), Vector2(0.12, 0.5), Vector2(0.1, 4.0), Vector2(0.2, 4.2)], 14)
			kit.solid("metal", MeshKit.at(s + Vector3(x, 2.0, z)), Vector3(0.35, 4.0, 0.35))
	for z: float in [-4.2, 4.2]:
		kit.box("marble", MeshKit.at(s + Vector3(0, 4.55, z)), Vector3(15.0, 0.7, 0.24), 0.03)
	for i in 9:
		var x := -7.0 + i * 1.75
		var arc := PackedVector3Array()
		for j in 9:
			var a := PI * j / 8.0
			arc.append(s + Vector3(x, 4.8 + sin(a) * 1.9, cos(a) * 4.2))
		kit.tube("copper", arc, 0.05, 5)
	kit.lathe("green_glass", Transform3D(Basis(Vector3.BACK, -PI * 0.5), s + Vector3(-7.0, 4.8, 0)) * Transform3D(Basis.from_scale(Vector3(1.9 / 4.2, 1, 1)), Vector3.ZERO), [Vector2(4.2, 0), Vector2(4.2, 14.0)], 24, false, 0.0, 180.0)


func _garden_people() -> void:
	_resident("Quint", "worker", G + Vector3(-3.0, 0, 5.4), 200.0, Color(0.42, 0.52, 0.32), "OBERGÄRTNER QUINT",
			["Nicht zu nah an den Baum, bitte. ... Doch. Gehen Sie ruhig. Er hängt an ihrer Leitung, und er zittert, seit Sie hier sind.",
			"Was unter den Blumen ist? Hinter dem Geräteschuppen, im Osten, ist eine Treppe. Ich habe Ihnen das nicht gesagt.",
			"Meine Mutter hieß Anna. Da. Hören Sie die Bretter?"], ["Ein Schluck Heimweh für dich. Und einer für dich."])
	_resident("GroveWoman", "lady", G + Vector3(-26.2, 0, -10.6), 100.0, Color(0.4, 0.42, 0.55), "FRAU UNTER DEM BAUM",
			["Ich komme jeden Tag zu diesem Gefäß. Ich weiß nicht, was darin ist. Aber es ist warm, wenn ich komme.", "Auf dem Schild steht Lisbeth. Kennen Sie eine Lisbeth? Ich heiße so."])
	var sitter := _resident("GroveSitter", "man", G + Vector3(-24.5, 0, 8.05), -80.0, Color(0.6, 0.6, 0.5), "HERR AUF DER BANK",
			["Hören Sie, wie sie klingen, wenn der Wind geht? Das da hinten ist meine Hochzeit."], ["Kling. Kling. Das war der Tanz."])
	sitter.pose = "sit"
	_couple(level, "PondBench", MeshKit.at(G + Vector3(20, 0, 21.5), Vector3(0, 10, 0)), [Color(0.9, 0.66, 0.7), Color(0.55, 0.6, 0.72)],
			["Hier haben wir uns verlobt. Steht auf dem Kärtchen in meiner Tasche."], ["Ich soll sie jeden Sonntag hierher begleiten. Es ist immer sehr nett, sie kennenzulernen."])
	_resident("PondWoman", "woman", G + Vector3(14.8, 0, 9.0), -100.0, Color(0.95, 0.8, 0.62), "DAME AM TEICH",
			["Ein hübsches Denkmal. Das Herz hatte einmal ein Kind, sagt man. Man hat es ihr abgenommen, damit sie ruhiger trägt."])
	_resident("StationMaster", "worker", STATION + Vector3(2.7, 0, 1.6), 150.0, Color(0.72, 0.2, 0.2), "SEILBAHNWART",
			["Ihr Übergewicht muss auf die Schale, dann hebt die Kabine ab. Fünfundzwanzig, steht auf Ihrem Schein. Die Familie fährt ohne, aber Sie sind ja nur die Sieben.",
			"Nehmen Sie, was Sie wollen. Die meisten nehmen den Streit und das Kind. Dann ist man schnell fertig.", "Oder drei kleine Dinge. Das dauert länger und tut weniger weh."])
	var keeper := _resident("BallastKeeper", "worker", Vector3(G.x + 42.6, 2.0 - 34 * 0.21 - 0.1, G.z + 1.2 + 34 * 0.36 + 6.6), 60.0, Color(0.3, 0.3, 0.33), "BALLASTWÄRTER",
			["Sie sollten nicht hier sein. Andererseits: Wer soll das schon.", "Die Schuhe? Man ist leichter ohne. Drei Handbreit am Tag sinkt sie. Irgendetwas muss hinaus.",
			"Einer hat gewinkt. Schreiben Sie das auf, wenn Sie schreiben können. Ich darf es nicht."])
	keeper.bows = false
	for w: Array in [["GardenA", "woman", 0.93, [Vector3(4, 0, 24), Vector3(-14, 0, 14), Vector3(-15, 0, -8)]], ["GardenB", "man", 0.6, [Vector3(15, 0, 4), Vector3(18, 0, -6), Vector3(12, 0, -24), Vector3(2, 0, -30)]]]:
		var stroller := _resident(w[0], w[1], G + w[3][0], 0.0, Color.from_hsv(w[2], 0.25, 0.85), "BESUCHERIN" if w[1] == "woman" else "BESUCHER",
				["Es riecht nach meiner Großmutter. Oder nach einer Großmutter."] if w[1] == "woman" else ["Ich gieße hier meine Langeweile aus. Sehen Sie, wie sie wächst?"])
		for p: Vector3 in w[3]:
			stroller.route.append(G + p)
