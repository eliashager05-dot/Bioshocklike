class_name CityFacades
extends CityKit
## Street fronts seen from close by. Four families of houses, each with its own windows, cornice, roof and
## ornament, so no two neighbours along the avenue look alike. Local frame: middle of the front edge, +Z = street.

enum Style { BRICK, PALACE, GABLE, NOUVEAU }

const STOREY := 4.0


const ARCHITRAVE: PackedVector2Array = [Vector2(-0.03, 0.02), Vector2(-0.03, 0.09), Vector2(0.03, 0.09), Vector2(0.05, 0.13), Vector2(0.11, 0.13), Vector2(0.13, 0.2), Vector2(0.19, 0.2), Vector2(0.21, 0.0)]
const CROWN: PackedVector2Array = [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0.2, 0.14), Vector2(0.27, 0.22), Vector2(0.3, 0.3), Vector2(0.72, 0.32), Vector2(0.72, 0.5), Vector2(0.76, 0.52), Vector2(0.77, 0.62), Vector2(0.84, 0.74), Vector2(0.95, 0.84), Vector2(0.97, 0.92), Vector2(1.0, 0.92), Vector2(1.0, 1.0), Vector2(0.0, 1.06)]
const STRING: PackedVector2Array = [Vector2(0, 0), Vector2(0.45, 0.14), Vector2(0.5, 0.36), Vector2(0.86, 0.46), Vector2(1.0, 0.62), Vector2(1.0, 0.8), Vector2(0.0, 1.0)]
const SCROLL: PackedVector2Array = [Vector2(0, 0), Vector2(0.12, 0.0), Vector2(0.24, 0.07), Vector2(0.3, 0.2), Vector2(0.27, 0.36), Vector2(0.3, 0.52), Vector2(0.42, 0.64), Vector2(0.62, 0.7), Vector2(0.82, 0.68), Vector2(0.96, 0.75), Vector2(1.0, 0.88), Vector2(0.96, 1.0), Vector2(0, 1.0)]


static func scaled(profile: PackedVector2Array, out: float, high: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in profile:
		result.append(Vector2(p.x * out, p.y * high))
	return result


## Scroll-shaped bracket; `xf` is the middle of its upper edge at the wall.
func bracket(xf: Transform3D, reach: float, high: float, wide: float, mat := "trim") -> void:
	var outline := PackedVector2Array()
	for p in SCROLL:
		outline.append(Vector2(p.x * reach, (p.y - 1.0) * high))
	k.extrude(mat, xf, outline, wide)


## Hanging garland of leaves and fruit between two rosettes. Only drawn close by.
func festoon(xf: Transform3D, w: float, drop: float, mat := "trim") -> void:
	var before := k.chunk
	k.chunk = "fine_" + before.trim_prefix("fine_")
	for i in 9:
		var u := (i + 0.5) / 9.0
		var p := Vector3((u - 0.5) * w, -drop * 4.0 * u * (1.0 - u), 0.04)
		var r := 0.05 + 0.045 * sin(u * PI)
		k.lathe(mat, xf * Transform3D(Basis(Vector3.BACK, (0.5 - u) * -1.9 + PI * 0.5), p).scaled_local(Vector3(1, 1, 0.7)), [Vector2(0.0, -w * 0.075), Vector2(r, -w * 0.02), Vector2(r * 0.9, w * 0.03), Vector2(0.0, w * 0.075)], 7)
	for s: float in [-0.5, 0.5]:
		k.lathe(mat, xf * MeshKit.at(Vector3(s * w, 0.0, 0), Vector3(90, 0, 0)), [Vector2(0.11, 0.0), Vector2(0.11, 0.05), Vector2(0.07, 0.05), Vector2(0.05, 0.09), Vector2(0, 0.1)], 8)
		k.box(mat, xf * MeshKit.at(Vector3(s * w, -drop * 0.55, 0.03), Vector3(0, 0, s * 8.0)), Vector3(0.07, drop * 1.1, 0.04))
	k.chunk = before


## Sash window in a moulded surround, with somebody's room behind it. `xf` sits at the sill centre.
func sash(xf: Transform3D, w: float, h: float, head := "flat", trim := "trim", shutters := "", flowers := false, lit := false) -> void:
	var arched := head == "arch"
	var spring := h - w * 0.5 if arched else h
	var number := int(rng.randf() * 511.0)
	k.glazing("glazing_lit" if lit or rng.randf() < 0.06 else "glazing", xf * MeshKit.at(Vector3(0, 0, 0.02)), w, h, number, arched)
	var path := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(-w * 0.5, spring)])
	if arched:
		for i in range(1, 10):
			var a := PI * (1.0 - i / 10.0)
			path.append(Vector2(cos(a) * w * 0.5, spring + sin(a) * w * 0.5))
	path.append_array([Vector2(w * 0.5, spring), Vector2(w * 0.5, 0)])
	k.surround(trim, xf, path, ARCHITRAVE)
	# Two sashes: the upper one in front, glazing bars, a rail where they meet.
	var rail := spring * 0.5
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, rail, 0.06)), Vector3(w, 0.075, 0.07))
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, 0.05, 0.045)), Vector3(w, 0.1, 0.05))
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, spring + 0.0 if arched else h - 0.035, 0.05)), Vector3(w, 0.07, 0.06))
	for s: float in [-1.0, 1.0]:
		k.box("cream_flat", xf * MeshKit.at(Vector3(s * (w * 0.5 - 0.035), spring * 0.5, 0.045)), Vector3(0.07, spring, 0.05))
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, h * 0.5, 0.04)), Vector3(0.035, h, 0.035))
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, spring * 0.75, 0.042)), Vector3(w, 0.03, 0.035))
	# Sill on two small brackets.
	k.moulding(trim, xf * MeshKit.at(Vector3(0, -0.17, 0.05)), w + 0.42, 0.1, scaled(STRING, 0.14, 0.17), 11)
	for s: float in [-1.0, 1.0]:
		bracket(xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.06), -0.16, 0.0)), 0.15, 0.3, 0.13, trim)
	match head:
		"flat":
			k.extrude(trim, xf * MeshKit.at(Vector3(0, h - 0.06, 0)), [Vector2(0, 0), Vector2(0.22, 0.0), Vector2(0.3, 0.38), Vector2(0.0, 0.38)], 0.26)
			for s: float in [-1.0, 1.0]:
				k.box(trim, xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.13), h + 0.1, 0.12)), Vector3(0.24, 0.26, 0.24))
		"arch":
			k.extrude(trim, xf * MeshKit.at(Vector3(0, h - 0.08, 0)), [Vector2(0, 0), Vector2(0.24, 0.0), Vector2(0.32, 0.42), Vector2(0.0, 0.42)], 0.28)
			for s: float in [-1.0, 1.0]:
				k.box(trim, xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.11), spring, 0.12)), Vector3(0.3, 0.14, 0.25))
		"hood":
			k.moulding(trim, xf * MeshKit.at(Vector3(0, h + 0.2, 0.05)), w + 0.46, 0.1, scaled(CROWN, 0.34, 0.3), 11)
			for s: float in [-1.0, 1.0]:
				bracket(xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.13), h + 0.26, 0.0)), 0.3, 0.52, 0.15, trim)
		"gable":
			k.moulding(trim, xf * MeshKit.at(Vector3(0, h + 0.2, 0.05)), w + 0.46, 0.1, scaled(CROWN, 0.3, 0.2), 11)
			for s: float in [-1.0, 1.0]:
				bracket(xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.13), h + 0.24, 0.0)), 0.28, 0.52, 0.15, trim)
				var tilt := atan2(0.5, w * 0.5 + 0.35)
				var long := (w * 0.5 + 0.56) / cos(tilt)
				var slope := xf * Transform3D(Basis(Vector3.BACK, -s * tilt), Vector3(s * (w * 0.25 + 0.22), h + 0.6, 0.05))
				k.moulding(trim, slope, long, 0.1, scaled(CROWN, 0.3, 0.17), 1)
				k.box(trim, slope * MeshKit.at(Vector3(0, 0.09, 0.1)), Vector3(long, 0.16, 0.3))
			k.triangle(trim, xf * Vector3(-w * 0.5 - 0.3, h + 0.38, 0.12), xf * Vector3(w * 0.5 + 0.3, h + 0.38, 0.12), xf * Vector3(0, h + 0.86, 0.12), xf.basis.z, xf.basis.z, xf.basis.z)
			k.lathe(trim, xf * MeshKit.at(Vector3(0, h + 0.54, 0.12), Vector3(90, 0, 0)), [Vector2(0.14, 0.0), Vector2(0.14, 0.05), Vector2(0.09, 0.05), Vector2(0.06, 0.1), Vector2(0, 0.11)], 10)
	if shutters:
		for s: float in [-1.0, 1.0]:
			var wide := w * 0.46
			var leaf := xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.23 + wide * 0.5), spring * 0.5, 0.07), Vector3(0, s * 5.0, 0))
			for x: float in [-1.0, 1.0]:
				k.box(shutters, leaf * MeshKit.at(Vector3(x * (wide * 0.5 - 0.035), 0, 0)), Vector3(0.07, spring, 0.06))
			for y: float in [-0.5, 0.0, 0.5]:
				k.box(shutters, leaf * MeshKit.at(Vector3(0, y * (spring - 0.09), 0)), Vector3(wide, 0.09, 0.055))
			for i in 14:
				var y := (i - 6.5) * spring * 0.066
				if absf(y) > 0.07:
					var tilted := leaf * MeshKit.at(Vector3(0, y, 0.0), Vector3(34, 0, 0))
					k.quad(shutters, tilted * Vector3(-wide * 0.44, -0.055, 0), tilted * Vector3(wide * 0.44, -0.055, 0), tilted * Vector3(wide * 0.44, 0.055, 0), tilted * Vector3(-wide * 0.44, 0.055, 0), tilted.basis.z)
			k.quad("board", leaf * Vector3(-wide * 0.45, -spring * 0.48, -0.02), leaf * Vector3(wide * 0.45, -spring * 0.48, -0.02), leaf * Vector3(wide * 0.45, spring * 0.48, -0.02), leaf * Vector3(-wide * 0.45, spring * 0.48, -0.02), leaf.basis.z)
	if flowers:
		window_box(xf * MeshKit.at(Vector3(0, 0.0, 0.3)), w + 0.2)


func window_box(xf: Transform3D, w: float) -> void:
	k.box("board_green", xf * MeshKit.at(Vector3(0, 0.1, 0)), Vector3(w, 0.22, 0.26))
	blooms(xf * Vector3(0, 0.22, 0), Vector2(w * 0.95, 0.24), int(w * 26), xf.basis, 0.2)


const PETALS := {"petals": Color(0.8, 0.1, 0.12), "petals_white": Color(0.95, 0.92, 0.85), "petals_pink": Color(0.95, 0.45, 0.55),
	"petals_yellow": Color(0.98, 0.68, 0.14), "violet": Color(0.45, 0.25, 0.75), "sailcloth": Color(0.95, 0.9, 0.78), "cream": Color(0.98, 0.85, 0.6), "plum": Color(0.45, 0.1, 0.3)}
const BLOSSOM := {"petals": 8, "petals_white": 9, "petals_pink": 10, "petals_yellow": 13, "violet": 11, "sailcloth": 9, "cream": 8, "plum": 10}


## Dense cushion of leaves and blossoms; much cheaper than single stems.
func blooms(center: Vector3, spread: Vector2, count: int, turn := Basis.IDENTITY, lift := 0.3, colors: Array = []) -> void:
	var own := _own(center)
	if colors.is_empty():
		colors = [["petals", "petals_white"], ["petals_pink", "petals_white"], ["petals_yellow", "petals"], ["violet", "petals_white"]][own.randi() % 4]
	var hedge: bool = colors[0] == "leaves"
	var tall := clampf(lift * 1.25, 0.16, 0.42)
	for i in maxi(3, int(count * (0.32 if hedge else 0.2))):
		var p := center + turn * Vector3(own.randf_range(-0.5, 0.5) * spread.x, own.randf_range(-0.35, 0.15) * tall, own.randf_range(-0.5, 0.5) * spread.y)
		var a := own.randf() * TAU
		var side := Vector3(cos(a), 0, sin(a)) * tall * own.randf_range(0.95, 1.3)
		var up := (Vector3.UP + turn.z * own.randf_range(0.0, 0.7) + Vector3(-sin(a), 0, cos(a)) * own.randf_range(-0.5, 0.5)).normalized() * tall
		k.card(p, side, up, 3 if hedge else [6, 1, 0][i % 3], (Vector3.UP + turn.z * 0.6).normalized(), Color(0.62, 0.62, 0.62) * own.randf_range(0.75, 1.15), 0.5)
	if hedge and colors.size() == 1:
		return
	for i in maxi(2, int(count * 0.26)):
		var key: String = colors[i % colors.size()]
		if key == "leaves":
			continue
		var size := own.randf_range(0.11, 0.17) * (1.25 if key in ["petals_yellow", "petals_pink"] else 1.0)
		var p := center + turn * Vector3(own.randf_range(-0.5, 0.5) * spread.x, own.randf_range(0.45, 0.95) * tall, own.randf_range(-0.5, 0.5) * spread.y)
		var out := (Vector3.UP * own.randf_range(0.5, 1.2) + turn.z * own.randf_range(0.3, 1.0) + turn.x * own.randf_range(-0.6, 0.6)).normalized()
		var side := out.cross(Vector3(own.randfn(), 0.2, own.randfn())).normalized() * size
		var up := out.cross(side).normalized() * size
		k.card(p - up * 0.5, side, up, BLOSSOM.get(key, 10), (out + Vector3.UP).normalized(), (PETALS.get(key, Color.WHITE) as Color) * own.randf_range(0.8, 1.1), 0.7)


## Balcony on brackets with a wrought railing.
func balcony(xf: Transform3D, w: float, reach := 1.1, flowers := true, stone := false) -> void:
	k.box("trim", xf * MeshKit.at(Vector3(0, -0.04, reach * 0.5)), Vector3(w, 0.08, reach))
	k.moulding("trim", xf * MeshKit.at(Vector3(0, -0.3, reach * 0.45)), w - 0.3, reach * 0.9 - 0.15, scaled(CROWN, 0.16, 0.27), 11)
	k.box("trim", xf * MeshKit.at(Vector3(0, -0.2, reach * 0.45)), Vector3(w - 0.3, 0.2, reach * 0.88))
	for s: float in [-0.38, 0.0, 0.38]:
		if s == 0.0 and w < 3.5:
			continue
		bracket(xf * MeshKit.at(Vector3(s * w, -0.28, 0)), reach * 0.8, 0.85, 0.26)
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


## Classical cornice: architrave, frieze with ornament, dentils, scroll brackets, a projecting crown.
func crown_cornice(xf: Transform3D, w: float, d: float, y: float, mat: String, deep := 0.8, brackets := true) -> void:
	var middle := xf * MeshKit.at(Vector3(0, y, -d * 0.5))
	k.moulding(mat, middle * MeshKit.at(Vector3(0, -1.05, 0)), w, d, scaled(STRING, deep * 0.22, 0.2))
	k.moulding(mat, middle * MeshKit.at(Vector3(0, -0.4, 0)), w, d, scaled(CROWN, deep, 0.62))
	k.box(mat, middle * MeshKit.at(Vector3(0, 0.2, 0)), Vector3(w + deep * 1.96, 0.05, d + deep * 1.96))
	var before := k.chunk
	k.chunk = "fine_" + before.trim_prefix("fine_")
	var teeth := int(w / 0.21)
	for i in teeth:  # Dentils under the crown.
		k.box(mat, xf * MeshKit.at(Vector3(((i + 0.5) / teeth - 0.5) * w, y - 0.44, deep * 0.12)), Vector3(0.12, 0.15, deep * 0.24))
	k.chunk = before
	if not brackets:
		return
	var count := maxi(4, int(w / 1.15))
	for i in count + 1:
		var x := (float(i) / count - 0.5) * (w - 0.3)
		bracket(xf * MeshKit.at(Vector3(x, y - 0.2, 0)), deep * 0.68, 0.72, 0.2, mat)
		if i < count:
			var step := (w - 0.3) / count
			k.lathe(mat, xf * MeshKit.at(Vector3(x + step * 0.5, y - 0.68, 0.0), Vector3(90, 0, 0)), [Vector2(0.15, 0.0), Vector2(0.15, 0.05), Vector2(0.1, 0.06), Vector2(0.07, 0.11), Vector2(0, 0.12)], 8)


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
	if ground == 0.0:
		var before := k.chunk
		k.chunk += "_flanks"
		for s: float in [-1.0, 1.0]:
			_flank(xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * w * 0.5, 0, -d * 0.5)), d, 3, start + STOREY - 0.2)
			for f in range(first, floors):  # Between the two windows of each storey.
				for b in 3:
					k.box("trim", xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * w * 0.5, 0, -d * 0.5)) * MeshKit.at(Vector3((b - 1) * d * 0.45, start + f * STOREY + 1.9, 0.0)), Vector3(0.5, 2.5, 0.1), 0.02)
		_flank(back, w, 4, start + STOREY - 0.2)
		k.chunk = before
	for f in range(first, floors):
		for b in bays:
			plain_window(back * MeshKit.at(Vector3((b - 1.5) * pitch, start + f * STOREY + 0.95, 0.0)), 1.2, 2.1, (b + f) % 3 == 0)
	k.moulding("trim", xf * MeshKit.at(Vector3(0, start + first * STOREY - 0.15, -d * 0.5)), w, d, scaled(CROWN, 0.34, 0.4))
	for f in range(first, floors):
		var y := start + f * STOREY + 0.95
		if f > first:
			k.moulding("trim", xf * MeshKit.at(Vector3(0, y - 0.86, -d * 0.5)), w, d, scaled(STRING, 0.15, 0.24))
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
				pilaster(xf * MeshKit.at(Vector3(x, from, 0)), h - 0.85 - from)
				if b < bays:
					festoon(xf * MeshKit.at(Vector3(x + pitch * 0.5, start + (first + 1) * STOREY + 0.52, 0.02)), 1.5, 0.3)
			balcony(xf * MeshKit.at(Vector3(0, start + first * STOREY + 0.55, 0)), pitch * 2.0 + 0.8, 1.15, true, true)
			crown_cornice(xf, w, d, h + 0.25, "trim", 0.85)
			_mansard(xf, w, d, h + 0.45, 3.0, 3)
		Style.GABLE:
			_quoins(xf, w, start + first * STOREY, h)
			balcony(xf * MeshKit.at(Vector3(-pitch, start + (first + 1) * STOREY + 0.62, 0)), pitch * 1.5, 1.0)
			balcony(xf * MeshKit.at(Vector3(pitch, start + first * STOREY + 0.62, 0)), pitch * 1.5, 1.0)
			crown_cornice(xf, w, d, h + 0.2, "trim", 0.55, false)
			hip("rooftile", xf * MeshKit.at(Vector3(0, h + 0.35, -d * 0.5)), Vector2(w, d), Vector2(w * 0.5, 0.6), 3.2)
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
			_mansard(xf, w, d, h + 0.4, 2.6, 2, "copper")
			var corner := xf * Vector3(w * 0.5 - 1.5, h + 0.3, -1.4)  # Corner turret with an onion.
			k.lathe(wall, MeshKit.at(corner), [Vector2(1.55, 0), Vector2(1.5, 3.2)], 16)
			k.lathe("trim", MeshKit.at(corner), [Vector2(1.5, 3.0), Vector2(1.85, 3.25), Vector2(1.85, 3.45), Vector2(1.2, 3.5)], 16)
			for i in 6:
				sash(MeshKit.at(corner) * Transform3D(Basis(Vector3.UP, TAU * i / 6.0), Vector3.ZERO) * MeshKit.at(Vector3(0, 0.8, 1.48)), 0.7, 1.7, "arch")
			bell(corner + Vector3.UP * 3.45, 1.5, 4.6)


## Window of a back yard: moulded frame, sill, glazing bars, sometimes one shutter hanging.
func plain_window(xf: Transform3D, w: float, h: float, shutters := false) -> void:
	k.glazing("glazing_lit" if rng.randf() < 0.12 else "glazing", xf * MeshKit.at(Vector3(0, 0, 0.02)), w, h, rng.randi() % 512)
	k.surround("trim", xf, [Vector2(-w * 0.5, 0), Vector2(-w * 0.5, h), Vector2(w * 0.5, h), Vector2(w * 0.5, 0)], ARCHITRAVE)
	k.moulding("trim", xf * MeshKit.at(Vector3(0, -0.16, 0.0)), w + 0.4, 0.06, scaled(STRING, 0.14, 0.16), 11)
	k.box("cream_flat", xf * MeshKit.at(Vector3(0, h * 0.5, 0.045)), Vector3(0.05, h, 0.04))
	for y: float in [0.03, 0.5, 0.75, 0.98]:
		k.box("cream_flat", xf * MeshKit.at(Vector3(0, h * y, 0.045)), Vector3(w, 0.06, 0.045))
	if shutters:
		for s: float in [-1.0, 1.0]:
			var leaf := xf * MeshKit.at(Vector3(s * (w * 0.5 + 0.5), h * 0.5, 0.06), Vector3(0, s * 6.0, 0))
			k.box("shutter", leaf, Vector3(0.52, h, 0.05), 0.01)
			for y: float in [-0.24, 0.24]:
				k.box("shutter", leaf * MeshKit.at(Vector3(0, y * h, 0.02)), Vector3(0.36, h * 0.38, 0.05), 0.012)

## Fluted pilaster on a moulded base, with a capital of leaves and scrolls.
func pilaster(xf: Transform3D, h: float, wide := 0.5, mat := "trim") -> void:
	k.box(mat, xf * MeshKit.at(Vector3(0, 0.22, 0.13)), Vector3(wide + 0.2, 0.44, 0.34))
	k.moulding(mat, xf * MeshKit.at(Vector3(0, 0.44, 0.08)), wide + 0.1, 0.24, [Vector2(0.08, 0.0), Vector2(0.09, 0.05), Vector2(0.06, 0.09), Vector2(0.03, 0.11), Vector2(0.05, 0.15), Vector2(0.0, 0.2)], 11)
	var top := h - 0.55
	k.box(mat, xf * MeshKit.at(Vector3(0, (0.44 + top) * 0.5, 0.075)), Vector3(wide, top - 0.44, 0.19))
	for i in 4:
		k.lathe(mat, xf * MeshKit.at(Vector3((i - 1.5) * wide * 0.23, 0.72, 0.165)), [Vector2(wide * 0.082, 0), Vector2(wide * 0.082, top - 0.86)], 5, false, -90.0, 90.0)
	k.moulding(mat, xf * MeshKit.at(Vector3(0, top - 0.05, 0.075)), wide, 0.19, [Vector2(0, 0), Vector2(0.04, 0.02), Vector2(0.04, 0.06), Vector2(0, 0.08)], 11)
	for row in 2:  # Two rows of curling leaves.
		var leaves := 3 if row == 0 else 4
		for i in leaves:
			var x := (i - (leaves - 1) * 0.5) * wide / leaves * 1.02
			var foot := top + 0.02 + row * 0.15
			k.extrude(mat, xf * MeshKit.at(Vector3(x, foot, 0.12)), [Vector2(0, 0), Vector2(0.07, 0.0), Vector2(0.09, 0.14), Vector2(0.17, 0.22), Vector2(0.15, 0.27), Vector2(0.06, 0.24), Vector2(0, 0.2)], wide / leaves * 0.72)
	for s: float in [-1.0, 1.0]:
		k.lathe(mat, xf * MeshKit.at(Vector3(s * wide * 0.5, top + 0.4, 0.1), Vector3(90, 0, 0)), [Vector2(0.0, 0.13), Vector2(0.04, 0.17), Vector2(0.05, 0.12), Vector2(0.11, 0.14), Vector2(0.12, 0.0)], 10)
	k.box(mat, xf * MeshKit.at(Vector3(0, top + 0.5, 0.14)), Vector3(wide + 0.3, 0.1, 0.4))


## Ground floor of a side wall: plinth, corner stones, blind arches with a window or a niche in turn. `xf` is the foot of the wall's middle.
func _flank(xf: Transform3D, w: float, bays: int, top: float) -> void:
	k.box("trim", xf * MeshKit.at(Vector3(0, 0.36, 0.03)), Vector3(w + 0.1, 0.72, 0.16), 0.02)
	k.extrude("trim", xf * MeshKit.at(Vector3(0, 0.72, 0.0)), [Vector2(0, 0), Vector2(0.13, 0.0), Vector2(0.13, 0.05), Vector2(0.08, 0.13), Vector2(0, 0.17)], w + 0.1)
	_quoins(xf, w, 0.62, top)
	var pitch := (w - 1.6) / bays
	for b in bays:
		var at := xf * MeshKit.at(Vector3((b - (bays - 1) * 0.5) * pitch, 1.12, 0))
		if b % 2 == (bays + 1) % 2 or bays == 4 and b in [0, 3]:
			sash(at, 1.15, 2.3, "arch", "trim", "", true)
		else:  # Niche with a vase.
			var path := PackedVector2Array([Vector2(-0.5, 0.0), Vector2(-0.5, 1.8)])
			for i in 9:
				path.append(Vector2(-cos(PI * (i + 1) / 10.0) * 0.5, 1.8 + sin(PI * (i + 1) / 10.0) * 0.5))
			path.append_array(PackedVector2Array([Vector2(0.5, 1.8), Vector2(0.5, 0.0)]))
			k.surround("trim", at, path, ARCHITRAVE)
			k.box("trim", at * MeshKit.at(Vector3(0, -0.07, 0.1)), Vector3(1.5, 0.14, 0.3), 0.02)
			k.box("trim", at * MeshKit.at(Vector3(0, -0.2, 0.05)), Vector3(1.2, 0.14, 0.16), 0.02)
			k.lathe("trim", at.translated_local(Vector3(0, 0, 0.06)).scaled_local(Vector3(1, 1, 0.45)), [Vector2(0.16, 0), Vector2(0.17, 0.06), Vector2(0.07, 0.14), Vector2(0.1, 0.24), Vector2(0.27, 0.6), Vector2(0.25, 0.88), Vector2(0.15, 1.02), Vector2(0.22, 1.12), Vector2(0, 1.1)], 16)
			festoon(at * MeshKit.at(Vector3(0, 1.72, 0.03)), 0.7, 0.2)
	for b in bays - 1:
		pilaster(xf * MeshKit.at(Vector3((b - (bays - 2) * 0.5) * pitch, 0.86, 0)), top - 0.86)


func _quoins(
xf: Transform3D, w: float, from: float, to: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in int((to - from) / 0.62):
			k.box("trim", xf * MeshKit.at(Vector3(s * (w * 0.5 - (0.3 if i % 2 else 0.2)), from + 0.4 + i * 0.62, 0.0)), Vector3(0.7 if i % 2 else 0.5, 0.56, 0.22))


func _mansard(xf: Transform3D, w: float, d: float, y: float, h: float, dormers: int, roof := "slate") -> void:
	hip(roof, xf * MeshKit.at(Vector3(0, y, -d * 0.5)), Vector2(w + 0.1, d + 0.1), Vector2(w - 2.4, d - 2.4), h)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.tube("copper", [xf * Vector3(sx * (w * 0.5 + 0.05), y, -d * 0.5 + sz * (d * 0.5 + 0.05)), xf * Vector3(sx * (w * 0.5 - 1.2), y + h, -d * 0.5 + sz * (d * 0.5 - 1.2))], 0.09, 6)
	k.moulding("copper", xf * MeshKit.at(Vector3(0, y + h - 0.12, -d * 0.5)), w - 2.4, d - 2.4, scaled(CROWN, 0.22, 0.3))
	var crest := int((w - 2.4) / 0.45)
	for i in crest:
		k.lathe("gold", xf * MeshKit.at(Vector3((i + 0.5) / crest * (w - 2.4) - (w - 2.4) * 0.5, y + h + 0.1, -1.25)), [Vector2(0.03, 0), Vector2(0.06, 0.25), Vector2(0.0, 0.55)], 5)
	for i in dormers:
		dormer(xf * MeshKit.at(Vector3((i - (dormers - 1) * 0.5) * w / dormers * 0.95, y + 0.25, -0.1)))
	for x: float in [-0.36, 0.36]:
		chimney(xf * MeshKit.at(Vector3(x * w, y + h * 0.4, -d * 0.7)), "brick")


func chimney(xf: Transform3D, wall: String) -> void:
	k.box(wall, xf * MeshKit.at(Vector3(0, 1.5, 0)), Vector3(1.3, 3.0, 0.75))
	k.moulding("trim", xf * MeshKit.at(Vector3(0, 2.7, 0)), 1.3, 0.75, scaled(CROWN, 0.18, 0.36))
	k.box("trim", xf * MeshKit.at(Vector3(0, 3.02, 0)), Vector3(1.6, 0.06, 1.05))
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
