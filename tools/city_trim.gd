class_name CityTrim
extends CityHeights
## Ornament on what the levels already have: paving, gates, walls, plinths. Nothing here collides or stands in a path;
## tests/layout_check.tscn proves it.

const PLINTH: PackedVector2Array = [Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.18, 0.42), Vector2(0.14, 0.46), Vector2(0.14, 0.52), Vector2(0.05, 0.6), Vector2(0.05, 0.66), Vector2(0.0, 0.7)]


## Petals and confetti the wind has left, lying flat.
func _litter(from: Vector3, to: Vector3, count: int, colors: Array = ["petals_pink", "petals_white", "petals"]) -> void:
	var own := c._own(from + to)
	var before := kit.chunk
	kit.chunk = "fine_litter_%d_%d" % [int(from.x / 18.0), int(from.z / 18.0)]
	for i in count:
		var u := own.randf()
		var p := Vector3(lerpf(from.x, to.x, u), from.y + 0.012 + i % 5 * 0.0015, lerpf(from.z, to.z, own.randf()))
		var side := _polar(own.randf() * 360.0, own.randf_range(0.6, 1.3), 0.0)
		var up := side.cross(Vector3.UP)
		kit.card(p - up * 0.5, side, up, 12, Vector3.UP, CityFacades.PETALS[colors[i % colors.size()]], 0.0)
	kit.chunk = before


## Iron cover in the road: ring, star of bars, the city's scale in the middle.
func _manhole(p: Vector3, r := 0.42) -> void:
	kit.lathe("iron", MeshKit.at(p), [Vector2(r, 0.0), Vector2(r, 0.018), Vector2(r - 0.05, 0.018), Vector2(r - 0.055, 0.008), Vector2(0.0, 0.008)], 28)
	for i in 12:
		kit.box("iron", MeshKit.at(p + _polar(i * 30.0, r * 0.5, 0.012), Vector3(0, i * 30.0, 0)), Vector3(0.035, 0.016, r * 0.72))
	kit.torus("gold", MeshKit.at(p + Vector3.UP * 0.014), r * 0.42, 0.012, 20, 5)


## Kerb of single stones with joints, beside it a gutter of cobbles with grates.
func _kerb(x0: float, x1: float, z: float, s: float) -> void:
	var own := c._own(Vector3(x0, 0, z))
	var before := kit.chunk
	kit.chunk = "kerb_%d_%d" % [int(x0), int(s)]
	var x := x0
	while x < x1 - 0.3:
		var w := minf(own.randf_range(0.8, 1.35), x1 - x)
		kit.box("rubble" if own.randf() < 0.15 else "ashlar", MeshKit.at(Vector3(x + w * 0.5, 0.035, z), Vector3(0, own.randf_range(-0.3, 0.3), 0)), Vector3(w - 0.012, 0.112, 0.24), 0.015)
		x += w
	kit.box("cobbles", MeshKit.at(Vector3((x0 + x1) * 0.5, 0.012, z - s * 0.72)), Vector3(x1 - x0, 0.012, 1.2))
	kit.chunk = "fine_" + kit.chunk
	for i in int((x1 - x0) / 9.0):
		var p := Vector3(x0 + 4.0 + i * 9.0, 0.02, z - s * 0.32)
		kit.box("iron", MeshKit.at(p), Vector3(0.62, 0.014, 0.34))
		for j in 7:
			kit.box("iron", MeshKit.at(p + Vector3((j - 3) * 0.08, 0.01, 0)), Vector3(0.03, 0.014, 0.3))
	kit.chunk = before


## Inlaid medallion in the ground: rings and rays of different stone, a scale in gold.
func _medallion(p: Vector3, r: float) -> void:
	for ring: Array in [[1.0, 0.93, "marble"], [0.93, 0.7, "mosaic"], [0.7, 0.66, "gold"], [0.66, 0.0, "marble"]]:
		kit.lathe(ring[2], MeshKit.at(p), [Vector2(r * ring[0], 0.0), Vector2(r * ring[0], 0.006), Vector2(r * ring[1], 0.006)], 48)
	for i in 16:
		var out := _polar(i * 22.5, r * (0.64 if i % 2 else 0.9), 0.0)
		var side := out.normalized().cross(Vector3.UP) * r * 0.07
		var lift := Vector3.UP * (0.009 if i % 2 else 0.012)
		kit.quad("copper" if i % 2 else "gold", p + lift, p + out * 0.3 + side + lift, p + out + lift, p + out * 0.3 - side + lift, Vector3.UP)


## Round shield with a sleeping face, framed by leaves: the arms of the city. `xf` faces +Z.
func _arms(xf: Transform3D, r: float) -> void:
	kit.lathe("marble", xf * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), [Vector2(r * 1.25, -0.05), Vector2(r * 1.25, r * 0.12), Vector2(r * 1.12, r * 0.2), Vector2(r, r * 0.12), Vector2(0, r * 0.1)], 32)
	kit.torus("gold", xf * MeshKit.at(Vector3(0, 0, r * 0.15), Vector3(90, 0, 0)), r * 1.05, r * 0.05, 40, 8)
	var skin := xf * Transform3D(Basis.IDENTITY.scaled(Vector3(0.72, 0.9, 0.45)), Vector3(0, 0, r * 0.08))
	kit.lathe("trim", skin * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), [Vector2(r, 0), Vector2(r * 0.93, r * 0.36), Vector2(r * 0.7, r * 0.7), Vector2(r * 0.35, r * 0.93), Vector2(0, r)], 28, true)
	for s: float in [-1.0, 1.0]:
		var lid := PackedVector3Array()
		var brow := PackedVector3Array()
		for i in 7:
			var u := i / 6.0
			var x := s * r * (0.12 + 0.3 * u)
			var z := r * 0.08 + r * 0.45 * sqrt(maxf(1.0 - pow(x / (r * 0.72), 2.0), 0.0))
			lid.append(xf * Vector3(x, r * (0.14 - 0.07 * sin(u * PI)), z * 0.985))
			brow.append(xf * Vector3(x, r * (0.34 + 0.07 * sin(u * PI)), z * 0.94))
		kit.tube("walnut", lid, r * 0.018, 5)
		kit.tube("trim", brow, r * 0.035, 5)
	kit.lathe("trim", xf * MeshKit.at(Vector3(0, r * 0.18, r * 0.5), Vector3(172, 0, 0)), [Vector2(r * 0.03, 0), Vector2(r * 0.09, r * 0.36), Vector2(0, r * 0.4)], 8)
	kit.tube("cloth_wine", [xf * Vector3(-r * 0.15, -r * 0.42, r * 0.44), xf * Vector3(-r * 0.06, -r * 0.385, r * 0.49), xf * Vector3(0, -r * 0.4, r * 0.5), xf * Vector3(r * 0.06, -r * 0.385, r * 0.49), xf * Vector3(r * 0.15, -r * 0.42, r * 0.44)], r * 0.035, 6)
	for s: float in [-1.0, 1.0]:  # Laurel.
		for i in 9:
			var a := s * (0.35 + i * 0.29)
			var p := Vector3(sin(a) * r * 1.42, -cos(a) * r * 1.42, r * 0.05)
			for t: float in [-0.5, 0.5]:
				var leaf := xf * Transform3D(Basis(Vector3.BACK, a + PI * (0.5 if s > 0.0 else -0.5) + t * 1.1 * s), p)
				kit.lathe("gold", leaf.scaled_local(Vector3(1, 1, 0.4)), [Vector2(0, 0), Vector2(r * 0.075, r * 0.13), Vector2(0, r * 0.34)], 6)


## Dresses a plain rectangular face: plinth, panels in relief, a frieze. `xf` at its lower middle, facing +Z.
func _dress_wall(xf: Transform3D, w: float, h: float, mat: String, panels: int) -> void:
	kit.moulding("rubble", xf * MeshKit.at(Vector3(0, 0, -0.1)), w, 0.2, PLINTH, 1)
	var pitch := w / panels
	for i in panels:
		var middle := xf * MeshKit.at(Vector3((i - (panels - 1) * 0.5) * pitch, 1.3, 0.0))
		var iw := pitch - 0.9
		var ih := h - 2.6
		kit.surround("trim", middle, [Vector2(-iw * 0.5, 0), Vector2(-iw * 0.5, ih), Vector2(iw * 0.5, ih), Vector2(iw * 0.5, 0), Vector2(-iw * 0.5, 0)],
				[Vector2(-0.16, 0.0), Vector2(-0.13, 0.05), Vector2(-0.05, 0.05), Vector2(-0.02, 0.1), Vector2(0.05, 0.1), Vector2(0.08, 0.0)])
		kit.box(mat, middle * MeshKit.at(Vector3(0, ih * 0.5, 0.005)), Vector3(iw - 0.3, ih - 0.3, 0.02))


## Soft light without shadow or shine: daylight that has found its way into a room.
func _fill(p: Vector3, energy: float, reach: float, color: Color) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.0
	light.omni_range = reach
	light.omni_attenuation = 0.8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 35.0
	_add(light, "Fill", MeshKit.at(p))


## Bunch of balloons on strings, tied to something at `knot`.
func _balloons(knot: Vector3, count: int) -> void:
	var own := c._own(knot)
	var hung: Array[Vector3] = []
	for i in count * 12:
		if hung.size() >= count:
			break
		var p := knot + Vector3(own.randf_range(-0.62, 0.62), own.randf_range(1.25, 2.35), own.randf_range(-0.62, 0.62))
		if hung.any(func(o: Vector3) -> bool: return o.distance_to(p) < 0.36):
			continue
		hung.append(p)
		var mat: String = ["balloon_red", "balloon_cream", "balloon_gold", "balloon_teal", "balloon_red"][own.randi() % 5]
		var r := own.randf_range(0.19, 0.24)
		var way := (p - knot).normalized()
		var side := way.cross(Vector3.RIGHT).normalized()
		var body := Transform3D(Basis(side.cross(way), way, side).orthonormalized(), p)
		kit.sphere(mat, p, r, 18)
		kit.lathe(mat, body, [Vector2(0.02, -r * 1.42), Vector2(0.03, -r * 1.36), Vector2(0.012, -r * 1.3), Vector2(r * 0.4, -r * 1.06), Vector2(r * 0.8, -r * 0.6)], 16)
		kit.tube("cream", [knot, knot.lerp(p, 0.5) + Vector3(0, -0.06, 0), body * Vector3(0, -r * 1.4, 0)], 0.004, 3)


## Square gate post in dressed stone: plinth, sunk panels with a golden ring, cornice. `p` is its foot, the core stands already.
func _post(p: Vector3, wide: float, high: float) -> void:
	var xf := MeshKit.at(p)
	kit.moulding("trim", xf, wide, wide, [Vector2(0.12, 0.0), Vector2(0.12, 0.42), Vector2(0.07, 0.47), Vector2(0.06, 0.56), Vector2(0.0, 0.62)])
	kit.moulding("trim", xf * MeshKit.at(Vector3(0, high - 0.5, 0)), wide, wide, CityFacades.scaled(CityFacades.CROWN, 0.24, 0.5))
	kit.moulding("trim", xf * MeshKit.at(Vector3(0, high - 0.78, 0)), wide, wide, CityFacades.scaled(CityFacades.STRING, 0.07, 0.12))
	for i in 4:
		var face := xf * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO) * MeshKit.at(Vector3(0, 0, wide * 0.5))
		var r := wide * 0.5 - 0.16
		kit.surround("trim", face, [Vector2(-r, 0.85), Vector2(-r, high - 1.0), Vector2(r, high - 1.0), Vector2(r, 0.85), Vector2(-r, 0.85)], [Vector2(-0.05, 0.0), Vector2(-0.035, 0.04), Vector2(0.03, 0.045), Vector2(0.05, 0.0)])
		kit.torus("gold", face * MeshKit.at(Vector3(0, high * 0.62, 0.02), Vector3(90, 0, 0)), r * 0.62, 0.025, 28, 6)
		c.festoon(face * MeshKit.at(Vector3(0, high * 0.62 - r * 0.8, 0.02)), r * 1.5, 0.2, "gold")
