class_name CityKit
extends RefCounted
## Building blocks of Vesperine, on top of MeshKit: bell towers, town houses, floating keels, bridges,
## airships. Everything is real geometry, so the skyline holds up from two kilometres and from the street.

var k: MeshKit
var rng := RandomNumberGenerator.new()


func _init(target: MeshKit, seed_value: int) -> void:
	k = target
	rng.seed = seed_value


## Round-headed window pane on a wall; `xf` sits at the sill centre and faces +Z.
func pane(xf: Transform3D, w: float, h: float, framed := true, bars := false) -> void:
	var mat := "window_lit" if rng.randf() < 0.34 else "window_dark"
	var r := w * 0.5
	var n := xf.basis.z
	var spring := h - r
	k.quad(mat, xf * Vector3(-r, 0, 0), xf * Vector3(r, 0, 0), xf * Vector3(r, spring, 0), xf * Vector3(-r, spring, 0), n)
	for i in 6:
		var a := PI * i / 6.0
		var b := PI * (i + 1) / 6.0
		k.triangle(mat, xf * Vector3(0, spring, 0), xf * Vector3(cos(a) * r, spring + sin(a) * r, 0),
				xf * Vector3(cos(b) * r, spring + sin(b) * r, 0), n, n, n)
		if framed:
			var outer := r * 1.28
			k.quad("marble", xf * Vector3(cos(a) * r, spring + sin(a) * r, 0.05), xf * Vector3(cos(a) * outer, spring + sin(a) * outer, 0.05),
					xf * Vector3(cos(b) * outer, spring + sin(b) * outer, 0.05), xf * Vector3(cos(b) * r, spring + sin(b) * r, 0.05), n)
	if framed:
		k.box("marble", xf * MeshKit.at(Vector3(0, -0.06 * w, 0.06 * w)), Vector3(w * 1.4, 0.12 * w, 0.24 * w))
	if bars:
		k.box("walnut", xf * MeshKit.at(Vector3(0, h * 0.49, 0.03)), Vector3(0.07, h * 0.98, 0.06))
		for y: float in [0.03, 0.36, 0.68]:
			k.box("walnut", xf * MeshKit.at(Vector3(0, y * h, 0.03)), Vector3(w * (1.0 if y < 0.6 else 0.96), 0.07, 0.06))


## Copper bell with ribs, a glowing vessel and a finial. This silhouette is the signature of the city.
func bell(base: Vector3, r: float, h: float) -> void:
	var xf := MeshKit.at(base)
	var profile := PackedVector2Array([Vector2(r * 1.1, 0), Vector2(r * 1.12, h * 0.04), Vector2(r * 0.96, h * 0.1), Vector2(r * 0.86, h * 0.22),
			Vector2(r * 0.8, h * 0.36), Vector2(r * 0.66, h * 0.5), Vector2(r * 0.42, h * 0.6), Vector2(r * 0.26, h * 0.64)])
	k.lathe("copper", xf, profile, 28)
	for i in 8:
		var a := TAU * i / 8.0
		var rib := PackedVector3Array()
		for p in profile:
			rib.append(base + Vector3(sin(a) * p.x * 1.01, p.y, cos(a) * p.x * 1.01))
		k.tube("gold", rib, r * 0.025, 5)
	var v := h * 0.64
	k.lathe("gold", xf, [Vector2(r * 0.3, v), Vector2(r * 0.3, v + h * 0.02), Vector2(r * 0.16, v + h * 0.03)], 16)
	k.lathe("vessel", xf, [Vector2(r * 0.12, v + h * 0.02), Vector2(r * 0.22, v + h * 0.07), Vector2(r * 0.22, v + h * 0.15), Vector2(r * 0.1, v + h * 0.2)], 16)
	for i in 6:
		var a := TAU * i / 6.0
		k.tube("gold", [base + Vector3(sin(a) * r * 0.24, v, cos(a) * r * 0.24), base + Vector3(sin(a) * r * 0.24, v + h * 0.19, cos(a) * r * 0.24)], r * 0.018, 4)
	k.lathe("copper", xf, [Vector2(r * 0.28, v + h * 0.19), Vector2(r * 0.1, v + h * 0.25), Vector2(r * 0.03, v + h * 0.36)], 12)
	k.sphere("gold", base + Vector3.UP * h, r * 0.05, 8)
	k.tube("gold", [base + Vector3.UP * (v + h * 0.35), base + Vector3.UP * h], r * 0.02, 5)


## Tapering round tower with tiers of arched windows.
func tower(base: Vector3, r: float, h: float, tiers := 3, bays := 12, floor_height := 6.5) -> void:
	var wall := "ashlar" if rng.randf() < 0.6 else "rose"
	var y := 0.0
	var radius := r
	for tier in tiers:
		var share := h * (0.44 if tier == 0 else 0.56 / maxf(tiers - 1, 1)) if tiers > 1 else h
		var top := radius * 0.93
		var xf := MeshKit.at(base + Vector3.UP * y)
		k.lathe("stone", xf, [Vector2(radius * 1.1, 0), Vector2(radius * 1.1, share * 0.03), Vector2(radius * 1.02, share * 0.045)], 28)
		k.lathe(wall, xf, [Vector2(radius, 0), Vector2(top, share)], 28)
		k.lathe("marble", xf, [Vector2(top, share * 0.955), Vector2(top * 1.13, share * 0.985), Vector2(top * 1.13, share), Vector2(top * 0.6, share * 1.005)], 28)
		var floors := maxi(1, int(share * 0.86 / floor_height))
		for b in bays:
			var a := TAU * b / bays
			var out := Basis(Vector3.UP, a)
			var mid := base + Vector3.UP * (y + share * 0.5) + out.z * (radius + top) * 0.5
			var lean := Basis(out.x, atan2(radius - top, share) * -1.0) * out
			k.box("marble", Transform3D(lean, mid), Vector3(radius * 0.075, share * 0.95, radius * 0.09))
			var c := Basis(Vector3.UP, a + PI / bays)
			for f in floors:
				var fy := share * 0.07 + (f + 0.18) * (share * 0.86 / floors)
				var at_radius := lerpf(radius, top, fy / share) + 0.05
				var w := TAU * at_radius / bays * 0.42
				pane(Transform3D(c, base + Vector3.UP * (y + fy) + c.z * at_radius * cos(PI / 28.0)), w, minf(floor_height * 0.66, w * 2.4), f % 2 == 0 or r < 16.0)
		y += share
		radius = top * 0.8
	bell(base + Vector3.UP * y, radius * 1.05, radius * 3.4)


## Town house with pilasters, arched windows and a copper mansard. `xf` is the middle of the front edge; front is +Z.
func house(xf: Transform3D, w: float, d: float, floors: int, shop := false) -> void:
	var wall: String = ["ashlar", "rose", "cream", "ashlar"][rng.randi() % 4]
	const FLOOR := 4.0
	var h := floors * FLOOR + 1.0
	k.box(wall, xf * MeshKit.at(Vector3(0, h * 0.5, -d * 0.5)), Vector3(w, h, d))
	k.box("stone", xf * MeshKit.at(Vector3(0, 0.45, -d * 0.5)), Vector3(w + 0.3, 0.9, d + 0.3))
	for y: float in [FLOOR + 0.55, h]:
		k.box("marble", xf * MeshKit.at(Vector3(0, y - 0.12, -d * 0.5)), Vector3(w + 0.5, 0.24, d + 0.5))
		k.box("marble", xf * MeshKit.at(Vector3(0, y + 0.12, -d * 0.5)), Vector3(w + 0.9, 0.24, d + 0.9))
	var bays := maxi(2, int(w / 3.1))
	var sides: Array = [[xf, w, bays], [xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d)), w, bays]]
	var side_bays := maxi(1, int(d / 3.6))
	for s: float in [-1.0, 1.0]:
		sides.append([xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * w * 0.5, 0, -d * 0.5)), d, side_bays])
	for side: Array in sides:
		var face: Transform3D = side[0]
		var pitch: float = side[1] / side[2]
		for b in int(side[2]) + 1:
			k.box("marble", face * MeshKit.at(Vector3(-side[1] * 0.5 + b * pitch, h * 0.5 + 0.3, 0.02)), Vector3(0.42, h - 0.7, 0.3))
		for b in int(side[2]):
			for f in floors:
				if shop and f == 0 and side == sides[0]:
					continue
				var at := face * MeshKit.at(Vector3(-side[1] * 0.5 + (b + 0.5) * pitch, 1.25 + f * FLOOR + (0.5 if f else 0.0), 0.03))
				pane(at, 1.35, 2.5 if f == 0 else 2.2, true, shop)
	# Mansard and little bell in the middle.
	var roof := 2.6 + rng.randf() * 1.6
	hip("copper", xf * MeshKit.at(Vector3(0, h + 0.24, -d * 0.5)), Vector2(w + 0.3, d + 0.3), Vector2(w - 2.2, maxf(d - 2.2, 1.0)), roof)
	if rng.randf() < 0.5:
		bell(xf * Vector3(rng.randf_range(-0.25, 0.25) * w, h + roof, -d * 0.5), 1.5, 5.5)
	else:
		for x: float in [-0.3, 0.3]:
			k.box("stone", xf * MeshKit.at(Vector3(x * w, h + roof * 0.8, -d * 0.7)), Vector3(1.0, 2.4, 0.8))


## Roof or plinth with sloped sides.
func hip(mat: String, xf: Transform3D, low: Vector2, high: Vector2, h: float) -> void:
	var corners := func(size: Vector2, y: float) -> Array[Vector3]:
		var s := size * 0.5
		return [Vector3(-s.x, y, s.y), Vector3(s.x, y, s.y), Vector3(s.x, y, -s.y), Vector3(-s.x, y, -s.y)]
	var a: Array[Vector3] = corners.call(low, 0.0)
	var b: Array[Vector3] = corners.call(high, h)
	for i in 4:
		var j := (i + 1) % 4
		var middle := (a[i] + a[j]) * 0.5
		var n := Vector3(middle.x, 0, middle.z).normalized() * h + Vector3.UP * ((low - high).length() * 0.35)
		k.quad(mat, xf * a[i], xf * a[j], xf * b[j], xf * b[i], xf.basis * n)
	k.quad(mat, xf * b[0], xf * b[1], xf * b[2], xf * b[3], xf.basis.y)


## Floating foundation: paved deck, stepped iron keel, and the vessels that carry it on chains.
func island(center: Vector3, r: float, depth: float, vessels := 7) -> void:
	var xf := MeshKit.at(center)
	k.lathe("paving", xf, [Vector2(r, 0), Vector2(0, 0)], 64)
	k.lathe("marble", xf, [Vector2(r + 1.4, -3.0), Vector2(r + 1.4, -1.2), Vector2(r + 2.0, -0.7), Vector2(r + 2.0, -0.05), Vector2(r, 0.0)], 64)
	k.lathe("copper", xf, [Vector2(r * 0.86, -depth * 0.2), Vector2(r * 0.97, -depth * 0.13), Vector2(r + 0.2, -5.0), Vector2(r + 1.4, -3.0)], 64)
	k.lathe("iron", xf, [Vector2(r * 0.66, -depth * 0.36), Vector2(r * 0.84, -depth * 0.3), Vector2(r * 0.86, -depth * 0.2)], 48)
	k.lathe("copper", xf, [Vector2(r * 0.4, -depth * 0.62), Vector2(r * 0.56, -depth * 0.5), Vector2(r * 0.64, -depth * 0.36)], 48)
	k.lathe("iron", xf, [Vector2(r * 0.05, -depth), Vector2(r * 0.14, -depth * 0.84), Vector2(r * 0.34, -depth * 0.68), Vector2(r * 0.4, -depth * 0.62)], 32)
	k.torus("gold", xf * MeshKit.at(Vector3(0, -depth * 0.2, 0)), r * 0.87, r * 0.012 + 0.15, 64, 6)
	k.torus("gold", xf * MeshKit.at(Vector3(0, -depth * 0.5, 0)), r * 0.565, r * 0.01 + 0.15, 48, 6)
	for i in 16:
		var a := TAU * i / 16.0
		var rib := PackedVector3Array()
		for p: Vector2 in [Vector2(r + 1.2, -3.2), Vector2(r * 0.97, -depth * 0.14), Vector2(r * 0.85, -depth * 0.3), Vector2(r * 0.56, -depth * 0.5), Vector2(r * 0.34, -depth * 0.68), Vector2(r * 0.08, -depth * 0.95)]:
			rib.append(center + Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
		k.tube("iron", rib, r * 0.012 + 0.12, 6)
	for i in vessels:
		var a := TAU * i / vessels + 0.4
		var ring := r * (0.72 if i % 2 else 0.5)
		var top := center + Vector3(sin(a) * ring, -depth * 0.34, cos(a) * ring)
		var size := r * rng.randf_range(0.035, 0.06) + 0.6
		var drop := depth * rng.randf_range(0.35, 0.75)
		k.tube("iron", [top, top + Vector3.DOWN * drop], size * 0.07, 5)
		hanging_vessel(top + Vector3.DOWN * drop, size)
	hanging_vessel(center + Vector3.DOWN * depth, r * 0.09 + 0.8)


func hanging_vessel(top: Vector3, size: float) -> void:
	var xf := MeshKit.at(top)
	k.lathe("gold", xf, [Vector2(size * 0.75, -size * 0.7), Vector2(size * 0.6, -size * 0.25), Vector2(size * 0.1, 0)], 14)
	k.lathe("vessel", xf, [Vector2(size * 0.6, -size * 3.0), Vector2(size * 0.95, -size * 2.3), Vector2(size * 0.95, -size * 1.2), Vector2(size * 0.7, -size * 0.7)], 14)
	k.lathe("gold", xf, [Vector2(0, -size * 3.9), Vector2(size * 0.3, -size * 3.5), Vector2(size * 0.66, -size * 3.0)], 14)
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(sin(a), 0, cos(a))
		k.tube("gold", [top + d * size * 0.72 + Vector3.DOWN * size * 0.7, top + d * size + Vector3.DOWN * size * 1.7, top + d * size * 0.64 + Vector3.DOWN * size * 3.0], size * 0.05, 5)


## Rings of houses growing towards the middle, leaving `clear` metres free in the centre.
func quarter(center: Vector3, r: float, clear: float, tallest: int, gaps: PackedFloat32Array = []) -> void:
	var ring := r - 15.0
	while ring > clear + 6.0:
		var count := maxi(5, int(TAU * ring / 17.0))
		for i in count:
			var a := TAU * (i + 0.5 * (int(ring) % 2)) / count
			var street := false
			for gap in gaps:
				street = street or absf(angle_difference(a, deg_to_rad(gap))) * ring < 9.0
			if street or rng.randf() < 0.07:
				continue
			var nearness := 1.0 - (ring - clear) / maxf(r - clear, 1.0)
			var floors := maxi(2, int(lerpf(2.0, tallest, nearness * nearness) + rng.randf_range(-0.6, 1.4)))
			var xf := Transform3D(Basis(Vector3.UP, a), center + Vector3(sin(a), 0, cos(a)) * (ring + 5.5))
			if rng.randf() < 0.13:
				tower(xf * Vector3(0, 0, -5.5), 4.5, floors * 5.5 + 9.0, 2, 8, 5.0)
			else:
				house(xf, TAU * ring / count * rng.randf_range(0.72, 0.9), 11.0, floors)
		ring -= 25.0


## Balustrade on a circle, with openings given as [centre degrees, half width degrees].
func balustrade(center: Vector3, r: float, gaps: Array[Vector2], solid := false) -> void:
	var count := int(TAU * r / 1.1)
	for i in count:
		var a := TAU * i / count
		var open := false
		for gap in gaps:
			open = open or absf(angle_difference(a, deg_to_rad(gap.x))) < deg_to_rad(gap.y)
		if open:
			continue
		var xf := Transform3D(Basis(Vector3.UP, a), center + Vector3(sin(a), 0, cos(a)) * r)
		k.lathe("marble", xf, [Vector2(0.13, 0.12), Vector2(0.07, 0.2), Vector2(0.13, 0.42), Vector2(0.06, 0.72), Vector2(0.11, 0.86)], 10)
		var step := TAU * r / count
		k.box("marble", xf * MeshKit.at(Vector3(0, 0.06, 0)), Vector3(step * 1.03, 0.14, 0.42))
		k.box("marble", xf * MeshKit.at(Vector3(0, 0.95, 0)), Vector3(step * 1.03, 0.16, 0.36))
		if i % 8 == 0:
			k.box("marble", xf * MeshKit.at(Vector3(0, 0.58, 0)), Vector3(0.5, 1.16, 0.5), 0.03)
			k.sphere("gold", xf * Vector3(0, 1.3, 0), 0.19, 12)
		if solid:
			k.solid("stone", xf * MeshKit.at(Vector3(0, 1.2, 0)), Vector3(step * 1.2, 2.4, 0.4))


## Arched bridge with a hanging chain on both sides.
func bridge(a: Vector3, b: Vector3, width: float, arches := 6, rise := 6.0) -> void:
	var length := a.distance_to(b)
	var forward := (b - a) / length
	var side := forward.cross(Vector3.UP).normalized()
	var point := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.UP * rise * 4.0 * t * (1.0 - t)
	const PARTS := 24
	for i in PARTS:
		var p: Vector3 = point.call(float(i) / PARTS)
		var q: Vector3 = point.call(float(i + 1) / PARTS)
		var basis := Basis.looking_at(q - p)
		k.box("marble", Transform3D(basis, (p + q) * 0.5 + Vector3.DOWN * 0.9), Vector3(width, 1.8, p.distance_to(q) * 1.02))
		k.box("paving", Transform3D(basis, (p + q) * 0.5 + Vector3.UP * 0.03), Vector3(width - 1.0, 0.1, p.distance_to(q) * 1.02))
		for s: float in [-1.0, 1.0]:
			k.box("marble", Transform3D(basis, (p + q) * 0.5 + side * s * width * 0.48 + Vector3.UP * 0.6), Vector3(0.5, 1.2, p.distance_to(q) * 1.02))
	for i in arches:
		var p: Vector3 = point.call(float(i) / arches)
		var q: Vector3 = point.call(float(i + 1) / arches)
		var span := p.distance_to(q)
		for s: float in [-1.0, 0.0, 1.0]:
			var arc := PackedVector3Array()
			for j in 11:
				var u := j / 10.0
				arc.append(p.lerp(q, u) + side * s * width * 0.42 + Vector3.DOWN * (1.8 + span * 0.42 * (1.0 - sin(PI * u))))
			k.tube("copper", arc, 0.35 + width * 0.02, 6)
		if i > 0:
			for s: float in [-1.0, 1.0]:
				var foot := p + side * s * width * 0.5
				var f := clampf(width / 11.0, 0.45, 1.0)  # Small bridges carry small lanterns.
				k.box("marble", MeshKit.at(foot + Vector3.UP * span * 0.18), Vector3(1.6 * f, span * 0.42, 1.6 * f))
				k.sphere("vessel", foot + Vector3.UP * (span * 0.38 + 1.1 * f), 1.1 * f, 14)
				k.lathe("gold", MeshKit.at(foot + Vector3.UP * (span * 0.38 + 1.8 * f)), [Vector2(1.0 * f, 0), Vector2(0.5 * f, 0.7 * f), Vector2(0.05, 1.8 * f)], 14)
				hanging_vessel(foot + Vector3.DOWN * span * 0.42, 1.2)
	for i in arches:
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = point.call(float(i) / arches) + side * s * width * 0.5
			var q: Vector3 = point.call(float(i + 1) / arches) + side * s * width * 0.5
			var lift := length / arches * 0.38
			var chain := PackedVector3Array()
			for j in 11:
				var u := j / 10.0
				chain.append(p.lerp(q, u) + Vector3.UP * (lift * (1.0 - 3.2 * u * (1.0 - u)) if i > 0 and i < arches - 1 else lift * (u if i == 0 else 1.0 - u)))
			k.tube("gold", chain, 0.16, 5)


## Airship pointing along -Z, built around the local origin.
func airship(length: float, cloth: String) -> void:
	var lying := MeshKit.at(Vector3.ZERO, Vector3(-90, 0, 0))
	var r := length * 0.135
	var profile := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		profile.append(Vector2(r * pow(sin(PI * pow(t, 0.86)), 0.62) if i > 0 and i < 20 else 0.0, (t - 0.5) * length))
	k.lathe(cloth, lying, profile, 32)
	for i in 12:
		var a := TAU * i / 12.0
		var rib := PackedVector3Array()
		for p in profile:
			rib.append(lying * Vector3(sin(a) * p.x * 1.006, p.y, cos(a) * p.x * 1.006))
		k.tube("gold", rib, length * 0.0018, 4)
	for t: int in [4, 8, 12, 16]:
		k.torus("gold", lying * MeshKit.at(Vector3(0, profile[t].y, 0)), profile[t].x * 1.004, length * 0.0035, 32, 5)
	var belly := -r * 1.18
	k.box("walnut", MeshKit.at(Vector3(0, belly, -length * 0.05)), Vector3(r * 0.5, r * 0.36, length * 0.34), 0.2)
	k.box("gold", MeshKit.at(Vector3(0, belly - r * 0.19, -length * 0.05)), Vector3(r * 0.54, r * 0.05, length * 0.35), 0.05)
	for s: float in [-1.0, 1.0]:
		for i in 12:
			var z := -length * 0.05 + (i - 5.5) * length * 0.026
			k.box("window_lit", MeshKit.at(Vector3(s * r * 0.252, belly + r * 0.03, z)), Vector3(0.05, r * 0.15, length * 0.016))
		for z: float in [-0.18, 0.08]:
			k.tube("iron", [Vector3(s * r * 0.22, belly + r * 0.15, z * length), Vector3(s * r * 0.4, -r * 0.88, z * length)], 0.12, 5)
		k.tube("iron", [Vector3(s * r * 0.2, belly, length * 0.1), Vector3(s * r * 0.95, belly * 0.95, length * 0.13)], 0.18, 6)
		k.lathe("copper", MeshKit.at(Vector3(s * r * 0.95, belly * 0.95, length * 0.13), Vector3(90, 0, 0)), [Vector2(0, -r * 0.3), Vector2(r * 0.13, -r * 0.2), Vector2(r * 0.13, r * 0.2), Vector2(0, r * 0.3)], 12)
		for turn: float in [0.0, 60.0, 120.0]:
			k.box("walnut", MeshKit.at(Vector3(s * r * 0.95, belly * 0.95, length * 0.13 + r * 0.32), Vector3(0, 0, turn)), Vector3(r * 0.7, r * 0.06, 0.08))
	for turn: float in [0.0, 90.0, 180.0, 270.0]:
		var fin := Transform3D(Basis(Vector3.BACK, deg_to_rad(turn)), Vector3.ZERO)
		for face: float in [-1.0, 1.0]:
			k.quad("cloth_red", fin * Vector3(face * 0.1, r * 0.35, length * 0.27), fin * Vector3(face * 0.1, r * 1.15, length * 0.38),
					fin * Vector3(face * 0.1, r * 1.05, length * 0.48), fin * Vector3(face * 0.1, r * 0.1, length * 0.49), fin.basis.x * face)


## Leaf canopy: twigs on a lumpy ball, shaded as one soft volume.
func foliage(center: Vector3, r: float, leaves: int) -> void:
	var own := _own(center)
	var lumps: Array[Vector3] = [Vector3.ZERO]
	for i in 8:
		lumps.append(Vector3(own.randfn(), own.randfn() * 0.75, own.randfn()).normalized() * r * own.randf_range(0.42, 0.6))
	for lump in lumps:
		k.sphere("hedge", center + lump * 0.92, r * 0.36, 8)
	var size := clampf(r * 0.62, 0.26, 0.8)
	for i in maxi(26, int(leaves * 0.24)):
		var lump := lumps[i % lumps.size()]
		var out := Vector3(own.randfn(), own.randfn() + 0.25, own.randfn()).normalized()
		var p := center + lump + out * r * own.randf_range(0.26, 0.42)
		var n := (p - center).normalized()
		var up := (out * 0.75 + Vector3(own.randfn(), own.randfn(), own.randfn()) * 0.4 + Vector3.UP * 0.2).normalized()
		var side := up.cross(Vector3(own.randfn(), own.randfn(), own.randfn())).normalized()
		var big := size * own.randf_range(0.8, 1.25)
		var depth := clampf((p - center).length() / r, 0.4, 1.0)
		k.card(p - up * big * 0.45, side * big, up * big, i % 2, n, Color(0.62, 0.62, 0.62) * depth * own.randf_range(0.85, 1.15), 1.0)


## Randomness of its own for things that nobody can touch: the rest of the level stays where it is.
func _own(p: Vector3) -> RandomNumberGenerator:
	var own := RandomNumberGenerator.new()
	own.seed = hash(p.snappedf(0.01))
	return own