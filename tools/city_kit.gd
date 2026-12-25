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


const FRONTS: PackedStringArray = ["facade_stone", "facade_cream", "facade_rose", "facade_stone", "facade_ochre", "facade_brick", "facade_sage", "facade_blue"]


## Tower within the circle `r`: round and tapering, square with a clock, eight-sided with a spire, or a domed rotunda.
func tower(base: Vector3, r: float, h: float, tiers := 3, bays := 12, _floor_height := 6.5) -> void:
	var wall := FRONTS[rng.randi() % 5]
	var kind := rng.randi() % 4
	if r > 14.0 or tiers > 4:
		kind = 0  # The great landmarks stay round.
	if h < r * 5.0:
		kind = 3
	var y := 0.0
	var radius := r
	var sides := 28 if kind in [0, 3] else (8 if kind == 2 else 4)
	for tier in tiers:
		var share := h * (0.44 if tier == 0 else 0.56 / maxf(tiers - 1, 1)) if tiers > 1 else h
		var top := radius * (0.93 if kind == 0 else 0.98)
		var xf := MeshKit.at(base + Vector3.UP * y, Vector3(0, 180.0 / sides, 0))
		k.lathe("rubble", xf, [Vector2(radius * 1.1, 0), Vector2(radius * 1.1, share * 0.03), Vector2(radius * 1.02, share * 0.045)], sides)
		if sides == 28:
			k.lathe(wall, xf, [Vector2(radius, share * 0.04), Vector2(top, share * 0.94)], sides)
		else:
			for i in sides:  # Flat fronts, each with its own windows.
				var a := TAU * (i + 0.5) / sides
				var flat := cos(PI / sides)
				var front := xf * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * radius * flat)
				var wide := radius * sin(PI / sides) * 2.0
				k.box(wall, front * MeshKit.at(Vector3(0, share * 0.49, -0.5)), Vector3(wide, share * 0.9, 1.0))
				k.box("trim", front * MeshKit.at(Vector3(wide * 0.5, share * 0.49, -0.15)), Vector3(wide * 0.12, share * 0.9, 0.6))
		var c := radius * 0.09 + 0.25  # Cornice with a gallery behind a parapet.
		k.lathe("trim", xf, [Vector2(top, share * 0.9), Vector2(top + c * 0.4, share * 0.92), Vector2(top + c * 0.5, share * 0.945), Vector2(top + c * 1.6, share * 0.965), Vector2(top + c * 1.7, share * 0.985), Vector2(top + c * 1.7, share + 1.0), Vector2(top + c * 1.3, share + 1.0), Vector2(top + c * 1.3, share), Vector2(top * 0.5, share)], sides)
		for b in bays:
			var out := Basis(Vector3.UP, TAU * (b + 0.5) / bays)
			if kind == 0:
				var lean := Basis(out.x, -atan2(radius - top, share)) * out
				k.box("trim", Transform3D(lean, base + Vector3.UP * (y + share * 0.47) + out.z * (radius + top) * 0.5), Vector3(radius * 0.085, share * 0.88, radius * 0.1))
				k.box("trim", Transform3D(out, base + Vector3.UP * (y + share * 0.9) + out.z * (top + c * 0.5)), Vector3(radius * 0.12, share * 0.05 + 0.3, c * 1.8))
			elif kind == 3:  # Columns all around.
				k.lathe("trim", MeshKit.at(base + Vector3.UP * (y + share * 0.05) + out.z * (radius + r * 0.07)), [Vector2(r * 0.075, 0), Vector2(r * 0.055, share * 0.03), Vector2(r * 0.048, share * 0.8), Vector2(r * 0.085, share * 0.86)], 8)
		if kind == 1 and tier == tiers - 1:  # A clock on every side.
			for i in 4:
				var out := Basis(Vector3.UP, i * PI * 0.5)
				var dial := Transform3D(out, base + Vector3.UP * (y + share * 0.62) + out.z * (radius * 0.72)) * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0))
				k.lathe("gold", dial, [Vector2(radius * 0.5, -0.4), Vector2(radius * 0.5, 0.25), Vector2(radius * 0.43, 0.3)], 24)
				k.lathe("window_lit", dial, [Vector2(radius * 0.43, 0.18), Vector2(0, 0.18)], 24)
				for hand: Vector2 in [Vector2(0.36, 40.0), Vector2(0.24, 165.0)]:
					k.box("iron", dial * MeshKit.at(Vector3(0, 0.26, 0), Vector3(0, hand.y, 0)) * MeshKit.at(Vector3(0, 0, -radius * hand.x * 0.5)), Vector3(radius * 0.05, 0.08, radius * hand.x))
		y += share
		if tier < tiers - 1 and radius > 2.5:
			for i in 4:  # Little turrets on the ledge.
				var spot := base + Vector3.UP * y + Basis(Vector3.UP, (i + 0.5) * PI * 0.5).z * top * 0.9
				k.lathe("trim", MeshKit.at(spot), [Vector2(radius * 0.13, 0), Vector2(radius * 0.13, radius * 0.4), Vector2(radius * 0.17, radius * 0.44)], 10)
				k.lathe("copper", MeshKit.at(spot + Vector3.UP * radius * 0.44), [Vector2(radius * 0.18, 0), Vector2(radius * 0.11, radius * 0.2), Vector2(0.0, radius * 0.62)], 10)
		radius = top * (0.8 if kind == 0 else 0.76)
	match kind:
		0, 1:
			bell(base + Vector3.UP * y, radius * 1.05, radius * 3.4)
		2:
			var spire := MeshKit.at(base + Vector3.UP * y)
			k.lathe("slate", spire, [Vector2(radius * 1.2, 0), Vector2(radius * 0.86, radius * 0.7), Vector2(radius * 0.42, radius * 2.6), Vector2(0.04, radius * 5.4)], 8)
			k.torus("gold", spire * MeshKit.at(Vector3(0, radius * 2.6, 0)), radius * 0.44, radius * 0.05, 16, 5)
			k.sphere("gold", base + Vector3.UP * (y + radius * 5.4), radius * 0.1, 8)
		3:
			dome(base + Vector3.UP * y, radius * 1.18)


## Ribbed dome with round windows, a lantern and a gilded tip.
func dome(base: Vector3, r: float, mat := "copper") -> void:
	var xf := MeshKit.at(base)
	k.lathe("trim", xf, [Vector2(r, 0), Vector2(r, r * 0.3), Vector2(r * 1.1, r * 0.34), Vector2(r * 1.1, r * 0.4), Vector2(r * 0.98, r * 0.42)], 28)
	var profile := PackedVector2Array()
	for i in 9:
		var a := PI * 0.5 * i / 8.0 * 0.9
		profile.append(Vector2(cos(a) * r, r * 0.42 + sin(a) * r * 1.12))
	k.lathe(mat, xf, profile, 28)
	for i in 12:
		var rib := PackedVector3Array()
		var out := Basis(Vector3.UP, TAU * i / 12.0).z
		for p in profile:
			rib.append(base + out * p.x * 1.01 + Vector3.UP * p.y)
		k.tube("gold", rib, r * 0.022, 5)
		var eye := Basis(Vector3.UP, TAU * (i + 0.5) / 12.0)
		k.lathe("trim", Transform3D(eye, base + eye.z * r * 0.93 + Vector3.UP * r * 0.78) * MeshKit.at(Vector3.ZERO, Vector3(68, 0, 0)), [Vector2(r * 0.12, -r * 0.05), Vector2(r * 0.12, r * 0.05), Vector2(r * 0.08, r * 0.05), Vector2(r * 0.08, 0)], 10)
	var y := r * 1.52
	k.lathe("trim", xf, [Vector2(r * 0.26, y - r * 0.02), Vector2(r * 0.26, y + r * 0.06), Vector2(r * 0.16, y + r * 0.08)], 14)
	k.lathe("vessel", xf, [Vector2(r * 0.13, y + r * 0.06), Vector2(r * 0.13, y + r * 0.38)], 10)
	for i in 6:
		var out := Basis(Vector3.UP, TAU * i / 6.0).z
		k.tube("trim", [base + out * r * 0.19 + Vector3.UP * (y + r * 0.06), base + out * r * 0.19 + Vector3.UP * (y + r * 0.4)], r * 0.025, 5)
	k.lathe(mat, xf, [Vector2(r * 0.25, y + r * 0.38), Vector2(r * 0.14, y + r * 0.55), Vector2(r * 0.02, y + r * 0.95)], 14)
	k.sphere("gold", base + Vector3.UP * (y + r * 0.95), r * 0.05, 8)


## House seen from afar: a drawn front on a real body, with a roof of one of six kinds. `xf` is the middle of the front edge; front is +Z.
func house(xf: Transform3D, w: float, d: float, floors: int, _shop := false) -> void:
	var wall := FRONTS[rng.randi() % FRONTS.size()]
	const FLOOR := 3.9
	var h := floors * FLOOR + 0.5
	k.box("rubble", xf * MeshKit.at(Vector3(0, 0.3, -d * 0.5)), Vector3(w + 0.3, 0.6, d + 0.3))
	k.box(wall, xf * MeshKit.at(Vector3(0, h * 0.5, -d * 0.5)), Vector3(w, h, d))
	var crown := PackedVector2Array()
	for p in CityFacades.CROWN:
		crown.append(Vector2(p.x * 0.75, p.y * 0.9))
	k.moulding("trim", xf * MeshKit.at(Vector3(0, h - 0.55, -d * 0.5)), w, d, crown)
	k.box("trim", xf * MeshKit.at(Vector3(0, h + 0.3, -d * 0.5)), Vector3(w + 1.4, 0.1, d + 1.4))
	for s: float in [-1.0, 1.0]:
		k.box("trim", xf * MeshKit.at(Vector3(s * (w * 0.5 - 0.3), h * 0.5, 0.02)), Vector3(0.7, h - 0.6, 0.3))
	if rng.randf() < 0.45 and floors > 3:  # Bay window with its own cap.
		var x := rng.randf_range(-0.2, 0.2) * w
		var y1 := (floors - 1) * FLOOR
		k.box(wall, xf * MeshKit.at(Vector3(x, (4.4 + y1) * 0.5, 0.4)), Vector3(3.0, y1 - 4.4, 1.6))
		k.lathe("copper", xf * MeshKit.at(Vector3(x, y1, 0.3)), [Vector2(1.9, 0), Vector2(1.6, 0.5), Vector2(0.7, 1.3), Vector2(0.05, 2.4)], 12)
		k.lathe("trim", xf * MeshKit.at(Vector3(x, 4.4, 0.3)), [Vector2(0.1, -1.4), Vector2(0.9, -0.8), Vector2(1.7, 0)], 12)
	var middle := xf * MeshKit.at(Vector3(0, h + 0.3, -d * 0.5))
	var tile: String = ["slate", "copper", "rooftile"][rng.randi() % 3]
	match rng.randi() % 6:
		0, 1:  # Mansard with dormers.
			var roof := rng.randf_range(2.8, 4.0)
			hip(tile, middle, Vector2(w + 0.2, d + 0.2), Vector2(w - 2.0, d - 2.0), roof)
			k.moulding("copper", middle * MeshKit.at(Vector3(0, roof - 0.1, 0)), w - 2.0, d - 2.0, [Vector2(0, 0), Vector2(0.25, 0.1), Vector2(0.25, 0.3), Vector2(0, 0.35)])
			for i in maxi(2, int(w / 3.4)):
				var x := ((i + 0.5) / maxi(2, int(w / 3.4)) - 0.5) * (w - 1.0)
				k.box("trim", middle * MeshKit.at(Vector3(x, 1.2, d * 0.5 - 0.7)), Vector3(1.4, 2.0, 1.4))
				k.box("window_lit" if rng.randf() < 0.3 else "window_dark", middle * MeshKit.at(Vector3(x, 1.2, d * 0.5 + 0.0)), Vector3(0.85, 1.4, 0.06))
				k.lathe(tile, middle * MeshKit.at(Vector3(x, 2.2, d * 0.5 - 0.6)), [Vector2(1.05, 0), Vector2(0.5, 0.7), Vector2(0, 0.95)], 8)
		2:  # Steep hipped roof.
			hip(tile, middle, Vector2(w + 0.6, d + 0.6), Vector2(maxf(w - d, 0.6), 0.3), d * 0.62)
			k.tube("gold", [middle * Vector3(-maxf(w - d, 0.6) * 0.5, d * 0.62, 0), middle * Vector3(maxf(w - d, 0.6) * 0.5, d * 0.62, 0)], 0.12, 5)
		3:  # Curved gable to the street.
			hip(tile, middle, Vector2(w + 0.2, d + 0.2), Vector2(0.4, d - 0.4), w * 0.55)
			for step: Vector3 in [Vector3(0.96, 0.0, 0.2), Vector3(0.7, 0.2, 0.18), Vector3(0.42, 0.38, 0.16), Vector3(0.18, 0.54, 0.12)]:
				k.box("trim", middle * MeshKit.at(Vector3(0, (step.y + step.z * 0.5) * w, d * 0.5 - 0.1)), Vector3(step.x * w, step.z * w, 0.5))
			k.sphere("gold", middle * Vector3(0, w * 0.7, d * 0.5 - 0.1), 0.35, 8)
		4:  # Dome over the corner or the middle.
			hip(tile, middle, Vector2(w + 0.2, d + 0.2), Vector2(w - 2.6, d - 2.6), 1.6)
			dome(middle * Vector3(0, 1.5, 0), minf(w, d) * 0.3, "copper" if rng.randf() < 0.7 else "gold")
		5:  # Roof garden behind a parapet.
			k.moulding("trim", middle, w - 0.4, d - 0.4, [Vector2(0.1, 0), Vector2(0.1, 0.9), Vector2(0.2, 0.95), Vector2(0.2, 1.1), Vector2(-0.2, 1.1), Vector2(-0.2, 0)])
			k.box("grass", middle * MeshKit.at(Vector3(0, 0.15, 0)), Vector3(w - 1.0, 0.1, d - 1.0))
			for i in 3:
				foliage(middle * Vector3((i - 1) * w * 0.28, 1.6, rng.randf_range(-0.2, 0.2) * d), 1.3, 40)
	for i in 2:
		var at := middle * MeshKit.at(Vector3((0.34 if i else -0.36) * w, 2.2, -d * 0.22))
		k.box("brick", at, Vector3(0.9, 4.4, 0.7))
		k.box("trim", at * MeshKit.at(Vector3(0, 2.2, 0)), Vector3(1.2, 0.25, 1.0))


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


## Floating foundation: paved deck, an arcaded retaining wall, lattice girders, and a cluster of copper keels like
## bells hung upside down. The vessels that carry it all hang between them.
func island(center: Vector3, r: float, depth: float, vessels := 7) -> void:
	var xf := MeshKit.at(center)
	k.lathe("paving", xf, [Vector2(r, 0), Vector2(0, 0)], 64)
	k.lathe("trim", xf, [Vector2(r + 1.0, -2.0), Vector2(r + 1.1, -1.5), Vector2(r + 1.6, -1.0), Vector2(r + 2.0, -0.7), Vector2(r + 2.0, -0.05), Vector2(r, 0.0)], 64)
	var skirt := clampf(depth * 0.14, 3.5, 16.0)
	k.lathe("facade_stone" if skirt > 5.0 else "ashlar", xf, [Vector2(r + 0.4, -skirt - 2.0), Vector2(r + 1.0, -2.0)], 64)
	k.lathe("trim", xf, [Vector2(r - 2.0, -skirt - 3.4), Vector2(r + 0.8, -skirt - 3.0), Vector2(r + 1.4, -skirt - 2.4), Vector2(r + 0.4, -skirt - 2.0)], 64)
	k.lathe("iron", xf, [Vector2(0, -skirt - 3.4), Vector2(r - 2.0, -skirt - 3.4)], 48)
	var count := maxi(16, int(TAU * r / 13.0))
	for i in count:  # Buttresses, with a lamp under every second one.
		var out := Basis(Vector3.UP, TAU * i / count)
		k.box("ashlar", Transform3D(out, center + out.z * (r + 1.0) + Vector3.DOWN * (skirt * 0.5 + 2.0)), Vector3(1.6, skirt, 1.6))
		k.lathe("trim", MeshKit.at(center + out.z * (r + 1.2) + Vector3.DOWN * (skirt + 2.2)), [Vector2(0.05, -3.0), Vector2(0.5, -1.6), Vector2(1.1, 0)], 8)
	# Lattice under the deck: two rings of girders tied by crosses.
	var y0 := -skirt - 3.4
	var y1 := y0 - depth * 0.13
	var bays := maxi(14, int(r * 0.5))
	for ring: Vector2 in [Vector2(r * 0.93, r * 0.8), Vector2(r * 0.6, r * 0.5)]:
		k.torus("copper", xf * MeshKit.at(Vector3(0, y1, 0)), ring.y, r * 0.008 + 0.2, bays * 2, 5)
		for i in bays:
			var a := Basis(Vector3.UP, TAU * i / bays).z
			var b := Basis(Vector3.UP, TAU * (i + 1) / bays).z
			k.tube("iron", [center + a * ring.x + Vector3.UP * y0, center + b * ring.y + Vector3.UP * y1], r * 0.004 + 0.12, 4)
			k.tube("iron", [center + b * ring.x + Vector3.UP * y0, center + a * ring.y + Vector3.UP * y1], r * 0.004 + 0.12, 4)
	for i in 8:
		var a := Basis(Vector3.UP, TAU * i / 8.0).z
		k.tube("copper", [center + a * r * 0.8 + Vector3.UP * y1, center + a * r * 0.32 + Vector3.UP * (y1 - depth * 0.05)], r * 0.01 + 0.2, 5)
	keel(center + Vector3.UP * (y0 + 0.5), r * 0.4, depth + y0)
	var around := 5 if r > 25.0 else 3
	for i in around:
		var out := Basis(Vector3.UP, TAU * (i + 0.3) / around).z
		keel(center + out * r * 0.6 + Vector3.UP * (y0 + 0.5), r * rng.randf_range(0.17, 0.25), depth * rng.randf_range(0.36, 0.58))
	for i in vessels:
		var a := TAU * i / vessels + 0.4
		var spread := r * (0.86 if i % 2 else 0.42)
		var top := center + Vector3(sin(a) * spread, y1, cos(a) * spread)
		var size := r * rng.randf_range(0.03, 0.05) + 0.6
		var drop := depth * rng.randf_range(0.12, 0.42)
		k.tube("iron", [top, top + Vector3.DOWN * drop], size * 0.07, 5)
		hanging_vessel(top + Vector3.DOWN * drop, size)


## Upside-down bell of riveted copper: windows in its shoulder, golden hoops, a vessel at the tip.
func keel(top: Vector3, r: float, h: float) -> void:
	var xf := MeshKit.at(top)
	k.lathe("facade_stone", xf, [Vector2(r * 0.96, -h * 0.16), Vector2(r * 0.96, 0)], 24)
	var profile := PackedVector2Array([Vector2(r * 0.07, -h * 0.94), Vector2(r * 0.16, -h * 0.84), Vector2(r * 0.4, -h * 0.68), Vector2(r * 0.66, -h * 0.5), Vector2(r * 0.86, -h * 0.34), Vector2(r * 1.06, -h * 0.2), Vector2(r * 1.06, -h * 0.16), Vector2(r * 0.95, -h * 0.15)])
	k.lathe("copper", xf, profile, 24)
	for i in 10:
		var out := Basis(Vector3.UP, TAU * i / 10.0).z
		var rib := PackedVector3Array()
		for p in profile:
			rib.append(top + out * p.x * 1.015 + Vector3.UP * p.y)
		k.tube("iron", rib, r * 0.022, 5)
	for hoop: Vector2 in [Vector2(1.07, 0.18), Vector2(0.67, 0.5), Vector2(0.41, 0.68)]:
		k.torus("gold", xf * MeshKit.at(Vector3(0, -h * hoop.y, 0)), r * hoop.x, r * 0.03, 28, 5)
	for i in 10:
		var out := Basis(Vector3.UP, TAU * (i + 0.5) / 10.0)
		k.sphere("vessel", top + out.z * r * 0.8 + Vector3.DOWN * h * 0.42, r * 0.045, 6)
	hanging_vessel(top + Vector3.DOWN * h * 0.93, r * 0.16 + 0.3)


func hanging_vessel(top: Vector3, size: float) -> void:
	var xf := MeshKit.at(top)
	k.lathe("gold", xf, [Vector2(size * 0.75, -size * 0.7), Vector2(size * 0.6, -size * 0.25), Vector2(size * 0.1, 0)], 14)
	k.lathe("vessel", xf, [Vector2(size * 0.6, -size * 3.0), Vector2(size * 0.95, -size * 2.3), Vector2(size * 0.95, -size * 1.2), Vector2(size * 0.7, -size * 0.7)], 14)
	k.lathe("gold", xf, [Vector2(0, -size * 3.9), Vector2(size * 0.3, -size * 3.5), Vector2(size * 0.66, -size * 3.0)], 14)
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(sin(a), 0, cos(a))
		k.tube("gold", [top + d * size * 0.72 + Vector3.DOWN * size * 0.7, top + d * size + Vector3.DOWN * size * 1.7, top + d * size * 0.64 + Vector3.DOWN * size * 3.0], size * 0.05, 5)


## Dense town on a deck: rings of houses growing towards the middle, leaving `clear` metres free in the centre.
func quarter(center: Vector3, r: float, clear: float, tallest: int, gaps: PackedFloat32Array = []) -> void:
	var ring := r - 3.0
	var row := 0
	while ring > clear + 8.0:
		var deep := rng.randf_range(9.0, 11.5)
		var count := maxi(5, int(TAU * ring / rng.randf_range(10.5, 13.5)))
		for i in count:
			var a := TAU * (i + 0.5 * (row % 2)) / count
			var street := false
			for gap in gaps:
				street = street or absf(angle_difference(a, deg_to_rad(gap))) * ring < 6.0
			var xf := Transform3D(Basis(Vector3.UP, a), center + Vector3(sin(a), 0, cos(a)) * ring)
			if street or rng.randf() < 0.05:
				if rng.randf() < 0.6:
					foliage(xf * Vector3(0, 3.4, -4.0), 2.6, 60)
					k.tube("walnut", [xf * Vector3(0, 0, -4), xf * Vector3(0, 3, -4)], 0.3, 6)
				continue
			var nearness := 1.0 - (ring - clear) / maxf(r - clear, 1.0)
			var floors := maxi(2, int(lerpf(2.4, tallest + 1.0, pow(nearness, 1.4)) + rng.randf_range(-1.0, 1.6)))
			if rng.randf() < 0.1:
				tower(xf * Vector3(0, 0, -5.0), 4.2, floors * 4.6 + 10.0, 2, 8)
			else:
				house(xf, TAU * (ring - deep * 0.5) / count * rng.randf_range(0.9, 1.02), deep, floors)
		ring -= deep + rng.randf_range(4.5, 7.0)
		row += 1


## Lower terrace growing out of the rim of an island at `deg`: a half round deck with houses, trees and a keel of its own.
func terrace(center: Vector3, r: float, deg: float, size: float, down: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(deg))
	var p := center + out.z * (r + size * 0.35) + Vector3.DOWN * down
	k.lathe("paving", MeshKit.at(p), [Vector2(size, 0), Vector2(0, 0)], 32)
	k.lathe("trim", MeshKit.at(p), [Vector2(size + 0.3, -1.6), Vector2(size + 0.9, -0.8), Vector2(size + 0.9, 1.0), Vector2(size + 0.5, 1.0), Vector2(size + 0.5, 0)], 32)
	k.lathe("facade_stone", MeshKit.at(p), [Vector2(size * 0.92, -9.0), Vector2(size + 0.3, -1.6)], 32)
	keel(p + Vector3.DOWN * 8.5, size * 0.88, size * 2.1)
	for i in 5:
		var a := (i - 2) * 0.52
		var turn := out * Basis(Vector3.UP, a)
		house(Transform3D(turn, p + turn.z * (size - 2.5)), size * 0.44, 7.0, 2 + rng.randi() % 3)
	tower(p + out.z * size * 0.1, 3.4, down + rng.randf_range(12.0, 26.0), 2, 8)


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
		var long := p.distance_to(q)
		for s: float in [-1.0, 1.0]:  # Parapet: plinth, panel with a golden ring, coping, a pier at every joint.
			var rail := Transform3D(basis, (p + q) * 0.5 + side * s * width * 0.48)
			k.box("ashlar", rail * MeshKit.at(Vector3(0, 0.6, 0)), Vector3(0.36, 1.2, long * 1.02))
			k.box("trim", rail * MeshKit.at(Vector3(0, 0.12, 0)), Vector3(0.62, 0.26, long * 1.02))
			k.box("trim", rail * MeshKit.at(Vector3(0, 1.2, 0)), Vector3(0.6, 0.1, long * 1.02))
			k.box("trim", rail * MeshKit.at(Vector3(0, 1.28, 0)), Vector3(0.5, 0.08, long * 1.02))
			k.box("trim", rail * MeshKit.at(Vector3(0, 0.7, -long * 0.5)), Vector3(0.68, 1.4, 0.62))
			k.lathe("trim", rail * MeshKit.at(Vector3(0, 1.4, -long * 0.5)), [Vector2(0.34, 0), Vector2(0.3, 0.06), Vector2(0.12, 0.12), Vector2(0.2, 0.3), Vector2(0.14, 0.46), Vector2(0, 0.52)], 12)
			for t: float in [-1.0, 1.0]:
				var face := rail * Transform3D(Basis(Vector3.UP, t * PI * 0.5), Vector3(t * 0.18, 0.68, 0))
				var wide := long * 0.5 - 0.7
				k.surround("trim", face, [Vector2(-wide, -0.32), Vector2(-wide, 0.32), Vector2(wide, 0.32), Vector2(wide, -0.32), Vector2(-wide, -0.32)], [Vector2(-0.05, 0), Vector2(-0.04, 0.045), Vector2(0.03, 0.045), Vector2(0.05, 0)])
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