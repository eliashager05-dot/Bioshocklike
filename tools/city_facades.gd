class_name CityFacades
extends CityKit
## Street fronts seen from close by. Four families of houses, each with its own windows, cornice, roof and
## ornament, so no two neighbours along the avenue look alike. Local frame: middle of the front edge, +Z = street.

enum Style { BRICK, PALACE, GABLE, NOUVEAU }

const STOREY := 4.0


## Rectangular or arched sash window with surround, curtains, glazing bars. `xf` sits at the sill centre.
func sash(xf: Transform3D, w: float, h: float, head := "flat", trim := "trim", shutters := "", flowers := false, lit := false) -> void:
	var glass := "window_lit" if lit else "window_dark"
	var arched := head == "arch"
	var spring := h - w * 0.5 if arched else h
	k.quad(glass, xf * Vector3(-w * 0.5, 0, 0.02), xf * Vector3(w * 0.5, 0, 0.02), xf * Vector3(w * 0.5, spring, 0.02), xf * Vector3(-w * 0.5, spring, 0.02), xf.basis.z)
	if arched:
		for i in 8:
			var a := PI * i / 8.0
			var b := PI * (i + 1) / 8.0
			var p := Vector3(cos(a) * w * 0.5, spring + sin(a) * w * 0.5, 0.02)
			var q := Vector3(cos(b) * w * 0.5, spring + sin(b) * w * 0.5, 0.02)
			k.triangle(glass, xf * Vector3(0, spring, 0.02), xf * p, xf * q, xf.basis.z, xf.basis.z, xf.basis.z)
			var turn := (a + b) * 0.5
			k.box(trim, xf * Transform3D(Basis(Vector3.BACK, turn), Vector3(cos(turn) * (w * 0.5 + 0.08), spring + sin(turn) * (w * 0.5 + 0.08), 0.09)), Vector3(0.18, p.distance_to(q) * 1.25, 0.2))
	# Curtains, drawn differently in every window.
	var drawn := rng.randf_range(0.16, 0.4)
	for s: float in [-1.0, 1.0]:
		var edge := s * w * 0.5
		var inner := s * w * (0.5 - drawn)
		k.quad("curtain", xf * Vector3(edge, 0.04, 0.028), xf * Vector3(lerpf(edge, inner, 0.55), 0.04, 0.028), xf * Vector3(inner, spring, 0.028), xf * Vector3(edge, spring, 0.028), xf.basis.z)
	if rng.randf() < 0.3:
		k.quad("curtain", xf * Vector3(-w * 0.5, spring * 0.62, 0.032), xf * Vector3(w * 0.5, spring * 0.62, 0.032), xf * Vector3(w * 0.5, spring, 0.032), xf * Vector3(-w * 0.5, spring, 0.032), xf.basis.z)
	# Frame and bars.
	for s: float in [-1.0, 1.0]:
		k.box(trim, xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.08), spring * 0.5, 0.09)), Vector3(0.18, spring, 0.2))
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, h * 0.5, 0.05)), Vector3(0.06, h, 0.05))
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, spring * 0.56, 0.055)), Vector3(w, 0.08, 0.06))
	k.box(trim, xf * MeshKit.at(Vector3(0, -0.09, 0.14)), Vector3(w + 0.55, 0.16, 0.32))
	match head:
		"flat":
			k.box(trim, xf * MeshKit.at(Vector3(0, h + 0.16, 0.1)), Vector3(w + 0.5, 0.32, 0.22))
			hip(trim, xf * MeshKit.at(Vector3(0, h + 0.02, 0.2), Vector3(0, 0, 0)), Vector2(0.24, 0.12), Vector2(0.38, 0.16), 0.42)
		"hood":
			k.box(trim, xf * MeshKit.at(Vector3(0, h + 0.14, 0.1)), Vector3(w + 0.4, 0.28, 0.2))
			k.box(trim, xf * MeshKit.at(Vector3(0, h + 0.35, 0.2)), Vector3(w + 0.8, 0.13, 0.42))
			for s: float in [-1.0, 1.0]:
				k.box(trim, xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.24), h + 0.1, 0.17)), Vector3(0.14, 0.4, 0.3))
		"gable":
			k.box(trim, xf * MeshKit.at(Vector3(0, h + 0.14, 0.1)), Vector3(w + 0.4, 0.28, 0.2))
			for s: float in [-1.0, 1.0]:
				var tilt := atan2(0.5, w * 0.5 + 0.35)
				k.box(trim, xf * Transform3D(Basis(Vector3.BACK, -s * tilt), Vector3(s * (w * 0.25 + 0.18), h + 0.56, 0.2)), Vector3((w * 0.5 + 0.42) / cos(tilt), 0.12, 0.42))
			k.triangle(trim, xf * Vector3(-w * 0.5 - 0.3, h + 0.28, 0.12), xf * Vector3(w * 0.5 + 0.3, h + 0.28, 0.12), xf * Vector3(0, h + 0.78, 0.12), xf.basis.z, xf.basis.z, xf.basis.z)
			k.box(trim, xf * MeshKit.at(Vector3(0, h + 0.3, 0.2)), Vector3(w + 0.8, 0.09, 0.42))
	if shutters:
		for s: float in [-1.0, 1.0]:
			var leaf := xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.2 + w * 0.25), spring * 0.5, 0.06), Vector3(0, s * 7.0, 0))
			k.box(shutters, leaf, Vector3(w * 0.48, spring, 0.06))
			for i in 7:
				k.box(shutters, leaf * MeshKit.at(Vector3(0, (i - 3) * spring * 0.125, 0.04), Vector3(28, 0, 0)), Vector3(w * 0.38, spring * 0.09, 0.02))
	if flowers:
		window_box(xf * MeshKit.at(Vector3(0, 0.0, 0.3)), w + 0.2)


func window_box(xf: Transform3D, w: float) -> void:
	k.box("board_green", xf * MeshKit.at(Vector3(0, 0.1, 0)), Vector3(w, 0.22, 0.26))
	blooms(xf * Vector3(0, 0.22, 0), Vector2(w * 0.95, 0.24), int(w * 26), xf.basis, 0.2)


## Dense cushion of leaves and blossoms; much cheaper than single stems.
func blooms(center: Vector3, spread: Vector2, count: int, turn := Basis.IDENTITY, lift := 0.3, colors: Array = []) -> void:
	if colors.is_empty():
		colors = [["petals", "petals_white"], ["petals_pink", "petals_white"], ["petals_yellow", "petals"], ["violet", "petals_white"]][rng.randi() % 4]
	for i in count * 2:
		var p := center + turn * Vector3(rng.randf_range(-0.5, 0.5) * spread.x, rng.randf_range(0.0, lift), rng.randf_range(-0.5, 0.5) * spread.y)
		var a := rng.randf() * TAU
		var size := rng.randf_range(0.055, 0.1)
		var side := Vector3(cos(a), rng.randf_range(-0.3, 0.3), sin(a)) * size
		var up := Vector3(-sin(a) * 0.5, 0.9, cos(a) * 0.5) * size
		var n := (Vector3.UP + turn.z * 0.6).normalized()
		k.triangle("leaves", p - side, p + side, p + up * 1.5, n, n, n)
		k.triangle("leaves", p + side * 0.4, p - up * 0.6 + side, p + side * 1.6 + up * 0.4, n, n, n)
		if i % 2 == 0:
			var top := p + up * 1.1 + turn.z * 0.03
			var flat := turn * Vector3(0.62, 0.0, 0.0) * size
			var lean := (turn * Vector3(0, 0.55, -0.34)) * size
			k.quad(colors[(i / 2) % colors.size()], top - flat, top - lean, top + flat, top + lean, n)


## Balcony on brackets with a wrought railing.
func balcony(xf: Transform3D, w: float, reach := 1.1, flowers := true, stone := false) -> void:
	k.box("trim", xf * MeshKit.at(Vector3(0, -0.09, reach * 0.5)), Vector3(w, 0.18, reach))
	k.box("trim", xf * MeshKit.at(Vector3(0, -0.24, reach * 0.45)), Vector3(w - 0.2, 0.14, reach * 0.9))
	for s: float in [-0.38, 0.0, 0.38]:
		if s == 0.0 and w < 3.5:
			continue
		for step in 3:
			k.box("trim", xf * MeshKit.at(Vector3(s * w, -0.42 - step * 0.2, reach * (0.34 - step * 0.1))), Vector3(0.24, 0.22, reach * (0.68 - step * 0.2)))
	var rim: Array[Vector3] = [Vector3(-w * 0.5 + 0.06, 0, 0.0), Vector3(-w * 0.5 + 0.06, 0, reach - 0.07), Vector3(w * 0.5 - 0.06, 0, reach - 0.07), Vector3(w * 0.5 - 0.06, 0, 0.0)]
	for i in 3:
		var a := rim[i]
		var b := rim[i + 1]
		var way := b - a
		var turn := Basis(Vector3.UP, atan2(way.x, way.z))
		k.box("trim" if stone else "iron", xf * Transform3D(turn, (a + b) * 0.5 + Vector3.UP * 0.98), Vector3(0.2 if stone else 0.07, 0.1, way.length() + 0.05))
		k.box("trim" if stone else "iron", xf * Transform3D(turn, (a + b) * 0.5 + Vector3.UP * 0.1), Vector3(0.2 if stone else 0.05, 0.07, way.length()))
		var bars := maxi(2, int(way.length() / (0.26 if stone else 0.17)))
		for j in bars + 1:
			var p := a.lerp(b, float(j) / bars)
			if stone:
				k.lathe("trim", xf * MeshKit.at(p), [Vector2(0.05, 0.12), Vector2(0.09, 0.38), Vector2(0.04, 0.72), Vector2(0.07, 0.94)], 6)
			else:
				k.box("iron", xf * MeshKit.at(p + Vector3.UP * 0.53), Vector3(0.025, 0.86, 0.025))
				if j % 3 == 1:
					k.torus("gold", xf * Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), p + Vector3.UP * 0.56), 0.075, 0.013, 10, 4)
	if flowers:
		for s: float in [-0.27, 0.27]:
			window_box(xf * MeshKit.at(Vector3(s * w, 0.72, reach + 0.06)), w * 0.36)


## Cornice with dentils and brackets, wrapping the front and both flanks.
func crown_cornice(xf: Transform3D, w: float, d: float, y: float, mat: String, deep := 0.8, brackets := true) -> void:
	for step: Array in [[-0.55, 0.3, 0.12], [-0.12, 0.26, 0.55], [0.12, 0.16, 1.0]]:
		k.box(mat, xf * MeshKit.at(Vector3(0, y + step[0], -d * 0.5)), Vector3(w + deep * step[2] * 2.0, step[1], d + deep * step[2] * 2.0))
	if not brackets:
		return
	var count := int(w / 0.62)
	for i in count + 1:
		var x := (float(i) / count - 0.5) * (w - 0.3)
		var big := i % 4 == 0
		k.box(mat, xf * MeshKit.at(Vector3(x, y - (0.5 if big else 0.32), deep * 0.3)), Vector3(0.24 if big else 0.2, 0.75 if big else 0.22, deep * (0.72 if big else 0.55)))


func dormer(xf: Transform3D, w := 1.5, h := 1.7, roof := "copper") -> void:
	k.box("trim", xf * MeshKit.at(Vector3(0, h * 0.5, -0.7)), Vector3(w, h, 1.7))
	sash(xf * MeshKit.at(Vector3(0, 0.35, 0.15)), w * 0.52, h * 0.66, "arch")
	var barrel := PackedVector3Array()
	for i in 7:
		var a := PI * i / 6.0
		barrel.append(Vector3(cos(a) * (w * 0.5 + 0.15), h + sin(a) * w * 0.32, 0))
	for i in 6:
		var a := barrel[i]
		var b := barrel[i + 1]
		var n := xf.basis * Vector3((a.x + b.x) * 0.5, 0.6, 0)
		k.quad(roof, xf * (a + Vector3(0, 0, 0.3)), xf * (b + Vector3(0, 0, 0.3)), xf * (b + Vector3(0, 0, -1.9)), xf * (a + Vector3(0, 0, -1.9)), n)
		k.triangle(roof, xf * Vector3(0, h, 0.28), xf * (a + Vector3(0, 0, 0.28)), xf * (b + Vector3(0, 0, 0.28)), xf.basis.z, xf.basis.z, xf.basis.z)


## Bay window over several floors with its own little copper roof.
func oriel(xf: Transform3D, w: float, floors: int, wall: String) -> void:
	const OUT := 1.0
	var h := floors * STOREY
	var ring: Array[Vector3] = [Vector3(-w * 0.5, 0, 0), Vector3(-w * 0.3, 0, OUT), Vector3(w * 0.3, 0, OUT), Vector3(w * 0.5, 0, 0)]
	for i in 3:
		var a := ring[i]
		var b := ring[i + 1]
		var way := (b - a).normalized()
		var out := Vector3(-way.z, 0, way.x)
		if out.z < 0.0:
			out = -out
		var face := xf * Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), (a + b) * 0.5)
		var width := a.distance_to(b)
		k.box(wall, face * MeshKit.at(Vector3(0, h * 0.5, -0.12)), Vector3(width, h, 0.24))
		for f in floors:
			sash(face * MeshKit.at(Vector3(0, f * STOREY + 0.95, 0.0)), width * (0.5 if i == 1 else 0.46), 2.2, "flat", "trim", "", i == 1)
			k.box("trim", face * MeshKit.at(Vector3(0, f * STOREY + 0.12, 0.05)), Vector3(width + 0.12, 0.24, 0.34))
			k.box("board_green", face * MeshKit.at(Vector3(0, f * STOREY + 0.5, 0.02)), Vector3(width * 0.7, 0.4, 0.06))
		k.box("trim", face * MeshKit.at(Vector3(0, h, 0.08)), Vector3(width + 0.2, 0.3, 0.42))
		var peak := Vector3(0, h + 1.5, 0)
		k.triangle("copper", xf * (a * 1.12 + Vector3.UP * (h + 0.14)), xf * (b * 1.12 + Vector3.UP * (h + 0.14)), xf * peak, face.basis.z + Vector3.UP * 0.5, face.basis.z + Vector3.UP * 0.5, face.basis.z + Vector3.UP * 0.5)
		var foot := Vector3(0, -1.1, 0)
		k.triangle("trim", xf * a, xf * b, xf * foot, face.basis.z - Vector3.UP * 0.5, face.basis.z - Vector3.UP * 0.5, face.basis.z - Vector3.UP * 0.5)
	k.sphere("gold", xf * Vector3(0, h + 1.6, 0.05), 0.14, 10)
	k.sphere("gold", xf * Vector3(0, -1.15, 0.08), 0.16, 10)


## One town house. `ground` is the height the ordinary storeys start at (0 = the house stands on the street).
func town_house(xf: Transform3D, w: float, d: float, floors: int, style: Style, wall: String, ground := 0.0) -> void:
	var h := ground + floors * STOREY + 0.9
	var base := ground if ground > 0.0 else 0.0
	k.box(wall, xf * MeshKit.at(Vector3(0, (base + h) * 0.5, -d * 0.5)), Vector3(w, h - base, d))
	var first := 0 if ground > 0.0 else 1
	var start := ground if ground > 0.0 else 0.5
	var bays := 4
	var pitch := w / bays
	# Plain sides and back.
	for s: float in [-1.0, 1.0]:
		var side := xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * w * 0.5, 0, -d * 0.5))
		for f in range(first, floors):
			for b in 2:
				sash(side * MeshKit.at(Vector3((b - 0.5) * d * 0.45, start + f * STOREY + 0.95, 0)), 1.1, 2.1)
	var back := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d))
	for f in range(first, floors):
		for b in bays:
			pane(back * MeshKit.at(Vector3((b - 1.5) * pitch, start + f * STOREY + 0.95, 0.03)), 1.2, 2.1, false)
	k.box("trim", xf * MeshKit.at(Vector3(0, start + first * STOREY + 0.05, -d * 0.5)), Vector3(w + 0.5, 0.3, d + 0.5))
	for f in range(first, floors):
		var y := start + f * STOREY + 0.95
		if f > first:
			k.box("trim", xf * MeshKit.at(Vector3(0, y - 0.75, -d * 0.5)), Vector3(w + 0.22, 0.16, d + 0.22))
		for b in bays:
			var x := (b - 1.5) * pitch
			var at := xf * MeshKit.at(Vector3(x, y, 0))
			var lit := rng.randf() < 0.1
			match style:
				Style.BRICK:
					if b in [1, 2] and f < floors - 1:
						continue  # The bay window covers the middle.
					sash(at, 1.25, 2.2, "flat", "trim", "", f == first or rng.randf() < 0.3, lit)
				Style.PALACE:
					sash(at, 1.3, 2.45 if f == first else 2.2, "gable" if f == first else ("hood" if f < floors - 1 else "flat"), "trim", "", f == floors - 1 and b % 2 == 0, lit)
				Style.GABLE:
					sash(at, 1.15, 2.1, "hood" if f == first else "flat", "trim", "shutter", rng.randf() < 0.6, lit)
				Style.NOUVEAU:
					sash(at, 1.55 if b in [1, 2] else 1.2, 2.5, "arch", "trim", "", f == first and b in [0, 3], lit)
	match style:
		Style.BRICK:
			_quoins(xf, w, start + first * STOREY, h)
			oriel(xf * MeshKit.at(Vector3(0, start + first * STOREY + 0.2, 0)), pitch * 1.7, floors - first - 1, wall)
			balcony(xf * MeshKit.at(Vector3(0, start + (floors - 1) * STOREY + 0.62, 0)) * MeshKit.at(Vector3(0, 0.1, 0)), pitch * 1.75, 0.9, true)
			crown_cornice(xf, w, d, h + 0.3, "copper", 0.9)
			k.box(wall, xf * MeshKit.at(Vector3(0, h + 0.95, -0.35)), Vector3(w - 0.4, 0.9, 0.5))
			hip(wall, xf * MeshKit.at(Vector3(0, h + 1.35, -0.35)), Vector2(5.0, 0.5), Vector2(3.2, 0.5), 0.9)
			k.box("trim", xf * MeshKit.at(Vector3(0, h + 1.45, -0.3)), Vector3(w - 0.2, 0.14, 0.7))
			k.box("trim", xf * MeshKit.at(Vector3(0, h + 2.32, -0.33)), Vector3(3.5, 0.14, 0.7))
			for x: float in [-0.46, 0.46]:
				urn(xf * Vector3(x * w, h + 1.5, -0.35), 0.8)
			for x: float in [-0.3, 0.22]:
				chimney(xf * MeshKit.at(Vector3(x * w, h + 0.4, -d * 0.62)), wall)
		Style.PALACE:
			for b in bays + 1:
				var x := (b - 2.0) * (pitch - 0.1)
				var from := start + first * STOREY + 0.3
				k.box("trim", xf * MeshKit.at(Vector3(x, (from + h) * 0.5 - 0.3, 0.1)), Vector3(0.5, h - from - 0.8, 0.26))
				k.box("trim", xf * MeshKit.at(Vector3(x, from + 0.25, 0.14)), Vector3(0.66, 0.5, 0.36))
				k.box("trim", xf * MeshKit.at(Vector3(x, h - 0.95, 0.16)), Vector3(0.72, 0.16, 0.44))
				for s: float in [-1.0, 1.0]:  # Scrolls of the capital.
					k.cylinder("trim", xf * MeshKit.at(Vector3(x + s * 0.27, h - 1.12, 0.22), Vector3(90, 0, 0)), 0.13, 0.2, 10)
			balcony(xf * MeshKit.at(Vector3(0, start + first * STOREY + 0.55, 0)), pitch * 2.0 + 0.8, 1.15, true, true)
			crown_cornice(xf, w, d, h + 0.25, "trim", 0.85)
			_mansard(xf, w, d, h + 0.45, 3.0, 3)
		Style.GABLE:
			_quoins(xf, w, start + first * STOREY, h)
			balcony(xf * MeshKit.at(Vector3(-pitch, start + (first + 1) * STOREY + 0.62, 0)), pitch * 1.5, 1.0)
			balcony(xf * MeshKit.at(Vector3(pitch, start + first * STOREY + 0.62, 0)), pitch * 1.5, 1.0)
			crown_cornice(xf, w, d, h + 0.2, "trim", 0.55, false)
			hip("copper", xf * MeshKit.at(Vector3(0, h + 0.35, -d * 0.5)), Vector2(w, d), Vector2(w * 0.5, 0.6), 3.2)
			var step_h := 1.05
			for i in 5:  # Stepped gable with a round window.
				var width := w * (0.86 - i * 0.17)
				k.box(wall, xf * MeshKit.at(Vector3(0, h + 0.4 + (i + 0.5) * step_h, -0.25)), Vector3(width, step_h, 0.5))
				k.box("trim", xf * MeshKit.at(Vector3(0, h + 0.4 + (i + 1) * step_h, -0.25)), Vector3(width + 0.24, 0.14, 0.74))
				if i < 4:
					for s: float in [-1.0, 1.0]:
						k.sphere("trim", xf * Vector3(s * (width * 0.5 - 0.12), h + 0.62 + (i + 1) * step_h, -0.25), 0.17, 8)
			round_window(xf * MeshKit.at(Vector3(0, h + 2.5, 0.0)), 0.85)
			k.lathe("gold", xf * MeshKit.at(Vector3(0, h + 5.7, -0.25)), [Vector2(0.18, 0), Vector2(0.05, 0.3), Vector2(0.16, 0.55), Vector2(0.03, 0.8), Vector2(0.01, 1.9)], 8)
		Style.NOUVEAU:
			for b in bays - 1:  # Vines of plaster climbing between the windows.
				var x := (b - 1.0) * pitch
				var stem := PackedVector3Array()
				for i in 15:
					var u := i / 14.0
					stem.append(xf * Vector3(x + 0.16 * sin(u * 15.0 + b), lerpf(start + first * STOREY + 0.4, h - 0.6, u), 0.07))
				k.tube("gold", stem, 0.05, 6)
				for i in range(1, 14):
					var p := stem[i]
					for s: float in [-1.0, 1.0]:
						var tip := p + xf.basis * Vector3(s * 0.34, 0.24, 0.05)
						k.triangle("copper", p, p + xf.basis * Vector3(s * 0.12, 0.27, 0.06), tip, xf.basis.z, xf.basis.z, xf.basis.z)
						k.triangle("copper", p, p + xf.basis * Vector3(s * 0.24, 0.0, 0.06), tip, xf.basis.z, xf.basis.z, xf.basis.z)
			balcony(xf * MeshKit.at(Vector3(0, start + first * STOREY + 0.62, 0)), pitch * 2.0, 1.2)
			for s: float in [-1.0, 1.0]:
				balcony(xf * MeshKit.at(Vector3(s * pitch * 1.5, start + (floors - 1) * STOREY + 0.62, 0)), pitch * 0.85, 0.8)
			crown_cornice(xf, w, d, h + 0.2, "gold", 0.6, false)
			_mansard(xf, w, d, h + 0.4, 2.6, 2)
			var corner := xf * Vector3(w * 0.5 - 1.5, h + 0.3, -1.4)  # Corner turret with an onion.
			k.lathe(wall, MeshKit.at(corner), [Vector2(1.55, 0), Vector2(1.5, 3.2)], 16)
			k.lathe("trim", MeshKit.at(corner), [Vector2(1.5, 3.0), Vector2(1.85, 3.25), Vector2(1.85, 3.45), Vector2(1.2, 3.5)], 16)
			for i in 6:
				sash(MeshKit.at(corner) * Transform3D(Basis(Vector3.UP, TAU * i / 6.0), Vector3.ZERO) * MeshKit.at(Vector3(0, 0.8, 1.48)), 0.7, 1.7, "arch")
			bell(corner + Vector3.UP * 3.45, 1.5, 4.6)


func _quoins(xf: Transform3D, w: float, from: float, to: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in int((to - from) / 0.62):
			k.box("trim", xf * MeshKit.at(Vector3(s * (w * 0.5 - (0.3 if i % 2 else 0.2)), from + 0.4 + i * 0.62, 0.0)), Vector3(0.7 if i % 2 else 0.5, 0.52, 0.22))


func _mansard(xf: Transform3D, w: float, d: float, y: float, h: float, dormers: int) -> void:
	hip("copper", xf * MeshKit.at(Vector3(0, y, -d * 0.5)), Vector2(w + 0.1, d + 0.1), Vector2(w - 2.4, d - 2.4), h)
	k.box("trim", xf * MeshKit.at(Vector3(0, y + h + 0.05, -d * 0.5)), Vector3(w - 2.1, 0.18, d - 2.1))
	var crest := int((w - 2.4) / 0.45)
	for i in crest:
		k.lathe("gold", xf * MeshKit.at(Vector3((i + 0.5) / crest * (w - 2.4) - (w - 2.4) * 0.5, y + h + 0.1, -1.25)), [Vector2(0.03, 0), Vector2(0.06, 0.25), Vector2(0.0, 0.55)], 5)
	for i in dormers:
		dormer(xf * MeshKit.at(Vector3((i - (dormers - 1) * 0.5) * w / dormers * 0.95, y + 0.25, -0.1)))
	for x: float in [-0.36, 0.36]:
		chimney(xf * MeshKit.at(Vector3(x * w, y + h * 0.4, -d * 0.7)), "brick")


func chimney(xf: Transform3D, wall: String) -> void:
	k.box(wall, xf * MeshKit.at(Vector3(0, 1.5, 0)), Vector3(1.3, 3.0, 0.75))
	k.box("trim", xf * MeshKit.at(Vector3(0, 3.0, 0)), Vector3(1.55, 0.2, 1.0))
	for x: float in [-0.36, 0.0, 0.36]:
		k.cylinder("ochre", xf * MeshKit.at(Vector3(x, 3.4, 0)), 0.13, 0.7, 8)


func urn(p: Vector3, size: float, mat := "trim", planted := true) -> void:
	k.lathe(mat, MeshKit.at(p).scaled_local(Vector3.ONE * size), [Vector2(0.26, 0), Vector2(0.26, 0.12), Vector2(0.1, 0.22), Vector2(0.1, 0.34), Vector2(0.34, 0.62), Vector2(0.38, 0.9), Vector2(0.46, 1.0), Vector2(0.4, 1.0), Vector2(0, 0.92)], 16)
	if planted:
		blooms(p + Vector3.UP * size, Vector2(0.75, 0.75) * size, 34, Basis.IDENTITY, 0.35 * size)


func round_window(xf: Transform3D, r: float) -> void:
	k.cylinder("window_dark", xf * MeshKit.at(Vector3(0, 0, 0.0), Vector3(90, 0, 0)), r, 0.06, 24)
	k.torus("trim", xf * MeshKit.at(Vector3(0, 0, 0.05), Vector3(90, 0, 0)), r, 0.12, 24, 6)
	for i in 4:
		k.box("cream_flat", xf * MeshKit.at(Vector3(0, 0, 0.05), Vector3(0, 0, i * 45.0)), Vector3(r * 2.0, 0.05, 0.05))
