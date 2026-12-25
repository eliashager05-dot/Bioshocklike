class_name WareKit
extends RefCounted
## Turns, bends and folds small goods for ware.gdshader: smooth normals, metres as texture coordinates, one surface.

enum {WOOD, PAINT, BRASS, PORCELAIN, TIN, PAPER, CLOTH, STRAW, GLOW, LABEL}

const CREASE := 0.72  ## Cosine: sharper bends keep their edge.

var _tool := SurfaceTool.new()
var _layer := WOOD
var _tint := Color.WHITE


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Material and colour of what follows. `own`: how much of the single piece's colour it takes.
func use(layer: int, tint := Color.WHITE, own := 0.0) -> WareKit:
	_layer = layer
	_tint = Color(tint.r, tint.g, tint.b, own)
	return self


func finish() -> Mesh:
	_tool.index()
	_tool.generate_tangents()
	var arrays := _tool.commit_to_arrays()
	var source := ImporterMesh.new()
	source.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	source.generate_lods(50.0, 25.0, [])
	return source.get_mesh()


func _tri(p: Array, n: Array, uv: Array) -> void:
	var cross: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if cross.length_squared() < 1e-14:
		return
	for i: int in ([0, 2, 1] if cross.dot(n[0] + n[1] + n[2]) < 0.0 else [0, 1, 2]):
		_tool.set_color(_tint)
		_tool.set_normal((n[i] as Vector3).normalized())
		_tool.set_uv(uv[i])
		_tool.set_uv2(Vector2(_layer, 0))
		_tool.add_vertex(p[i])


func _quad(p: Array, n: Array, uv: Array) -> void:
	_tri([p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]])
	_tri([p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]])


## (radius, height) turned around Y. `round`: the profile becomes a curve.
func lathe(xf: Transform3D, profile: PackedVector2Array, segments := 20, round := true, flute := 0.0) -> void:
	if round:
		profile = _curve(profile)
	var normals: Array[Vector2] = []
	for i in profile.size() - 1:
		var d := profile[i + 1] - profile[i]
		normals.append(Vector2(d.y, -d.x).normalized())
	var widest := 0.0
	for q in profile:
		widest = maxf(widest, q.x)
	var run := 0.0
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var na := normals[i]
		var nb := normals[i]
		if i > 0 and normals[i - 1].dot(normals[i]) > CREASE:
			na = (normals[i - 1] + normals[i]).normalized()
		if i < normals.size() - 1 and normals[i + 1].dot(normals[i]) > CREASE:
			nb = (normals[i + 1] + normals[i]).normalized()
		var next := run + a.distance_to(b)
		for s in segments:
			var p := []
			var n := []
			var uv := []
			for c: Array in [[s, a, na, run], [s + 1, a, na, run], [s + 1, b, nb, next], [s, b, nb, next]]:
				var t := TAU * float(c[0]) / segments
				var wave := 1.0 + flute * cos(t * 8.0)
				var out := Vector3(sin(t), 0, cos(t))
				p.append(xf * (out * (c[1] as Vector2).x * wave + Vector3.UP * (c[1] as Vector2).y))
				n.append(xf.basis * (out * (c[2] as Vector2).x + Vector3.UP * (c[2] as Vector2).y + out.cross(Vector3.UP) * flute * 8.0 * sin(t * 8.0) * -0.6))
				uv.append(Vector2(t * widest, c[3]))
			_quad(p, n, uv)
		run = next


func _curve(profile: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([profile[0]])
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var before := profile[i - 1] if i > 0 else a * 2.0 - b
		var after := profile[i + 2] if i < profile.size() - 2 else b * 2.0 - a
		for s in 3:
			var q := a.cubic_interpolate(b, before, after, (s + 1) / 3.0)
			result.append(Vector2(maxf(q.x, 0.0), q.y))
	return result


## Box with rounded edges: the bevels share the normals of the faces, so light runs softly over them.
func box(xf: Transform3D, size: Vector3, bevel := 0.004) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	var corner := func(sign: Vector3, axis: int) -> Vector3:
		var p := Vector3.ZERO
		for i in 3:
			p[i] = sign[i] * (h[i] if i == axis else h[i] - b)
		return xf * p
	var face := func(sign: Vector3, axis: int) -> Vector3:
		var n := Vector3.ZERO
		n[axis] = sign[axis]
		return xf.basis * n
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var p := []
			var uv := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var sign := Vector3.ZERO
				sign[axis] = s
				sign[u] = q.x
				sign[v] = q.y
				p.append(corner.call(sign, axis))
				var at := Vector2(q.x * h[u], q.y * h[v])
				uv.append(Vector2(at.y, at.x) if v != 1 else at)  # Grain and weave run upright.
			var n: Vector3 = face.call(Vector3.ONE * s, axis)
			_quad(p, [n, n, n, n], uv)
			for t: float in [-1.0, 1.0]:
				var low := Vector3.ZERO
				low[axis] = s
				low[u] = t
				low[v] = -1.0
				var high := low
				high[v] = 1.0
				var na: Vector3 = face.call(low, axis)
				var nu: Vector3 = face.call(low, u)
				var l := h[v]
				_quad([corner.call(low, axis), corner.call(high, axis), corner.call(high, u), corner.call(low, u)], [na, na, nu, nu],
						[Vector2(0, -l), Vector2(0, l), Vector2(b, l), Vector2(b, -l)])
	for i in 8:
		var sign := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		_tri([corner.call(sign, 0), corner.call(sign, 1), corner.call(sign, 2)], [face.call(sign, 0), face.call(sign, 1), face.call(sign, 2)], [Vector2.ZERO, Vector2(b, 0), Vector2(0, b)])


## Cushion: a box whose faces are blown up, with a seam around the middle. `puff` 0..1.
func cushion(xf: Transform3D, size: Vector3, puff := 0.6, cells := 7) -> void:
	for side: float in [-1.0, 1.0]:
		var at := func(i: int, j: int) -> Vector3:
			var u := float(i) / cells * 2.0 - 1.0
			var v := float(j) / cells * 2.0 - 1.0
			var full := pow(maxf((1.0 - u * u * u * u) * (1.0 - v * v * v * v), 0.0), 0.5)
			var pinch := 1.0 - puff * 0.16 * (1.0 - full)
			var fold := 0.05 * sin(u * 5.0 + v * 3.0 + side) * full
			return Vector3(u * size.x * 0.5 * (pinch + 0.03 * absf(u * v)), side * size.y * 0.5 * (full + fold * 0.6), v * size.z * 0.5 * (pinch + 0.03 * absf(u * v)))
		var normal := func(i: int, j: int) -> Vector3:
			var dx: Vector3 = at.call(mini(i + 1, cells), j) - at.call(maxi(i - 1, 0), j)
			var dz: Vector3 = at.call(i, mini(j + 1, cells)) - at.call(i, maxi(j - 1, 0))
			return xf.basis * (dz.cross(dx) * side)
		for i in cells:
			for j in cells:
				var p := []
				var n := []
				var uv := []
				for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var q: Vector3 = at.call(c.x, c.y)
					p.append(xf * q)
					n.append(normal.call(c.x, c.y))
					uv.append(Vector2(q.x, q.z))
				_quad(p, n, uv)


## Round bar along points; `radii` one per point or a single one.
func tube(points: PackedVector3Array, radii: PackedFloat32Array, segments := 8, closed := false, smooth := true) -> void:
	if smooth and not closed and points.size() > 3:
		var soft := PackedVector3Array([points[0]])
		var widths := PackedFloat32Array([radii[0]])
		for i in points.size() - 1:
			for s in 4:
				var u := (s + 1) / 4.0
				soft.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], u))
				widths.append(lerpf(radii[mini(i, radii.size() - 1)], radii[mini(i + 1, radii.size() - 1)], u))
		points = soft
		radii = widths
	var count := points.size()
	var side := Vector3.ZERO
	var rings: Array = []
	var run := 0.0
	for i in count:
		var way := (points[(i + 1) % count] - points[(i - 1 + count) % count]).normalized() if closed else (points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.FORWARD).normalized()
		side = (side - way * side.dot(way)).normalized()
		var up := side.cross(way)
		if i > 0:
			run += points[i].distance_to(points[i - 1])
		var r := radii[mini(i, radii.size() - 1)]
		var ring := []
		for s in segments + 1:
			var a := TAU * s / segments
			var n := side * cos(a) + up * sin(a)
			ring.append([points[i] + n * r, n, Vector2(a * r, run)])
		rings.append(ring)
	for i in (count if closed else count - 1):
		var one: Array = rings[i]
		var two: Array = rings[(i + 1) % count]
		for s in segments:
			_quad([one[s][0], one[s + 1][0], two[s + 1][0], two[s][0]], [one[s][1], one[s + 1][1], two[s + 1][1], two[s][1]], [one[s][2], one[s + 1][2], two[s + 1][2], two[s][2]])
	if not closed:
		for end: Array in [[0, points[0] - points[1]], [count - 1, points[-1] - points[-2]]]:
			var n: Vector3 = (end[1] as Vector3).normalized()
			var ring: Array = rings[end[0]]
			for s in segments:
				_tri([points[end[0]], ring[s][0], ring[s + 1][0]], [n, n, n], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func ring(xf: Transform3D, radius: float, thick: float, segments := 24) -> void:
	var points := PackedVector3Array()
	for i in segments:
		var a := TAU * i / segments
		points.append(xf * Vector3(sin(a) * radius, 0, cos(a) * radius))
	tube(points, [thick], 6, true)


## Printed paper, flat (`bend` 0) or glued around a round tin of that radius. `xf`: its middle, facing +Z.
func label(xf: Transform3D, size: Vector2, bend := 0.0) -> void:
	var keep := _layer
	_layer = LABEL
	var parts := 1 if bend <= 0.0 else 8
	for i in parts:
		var p := []
		var n := []
		var uv := []
		for c: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var u := c.x / parts
			var x := (u - 0.5) * size.x
			if bend > 0.0:
				var a := x / bend
				p.append(xf * Vector3(sin(a) * bend, (c.y - 0.5) * size.y, (cos(a) - 1.0) * bend))
				n.append(xf.basis * Vector3(sin(a), 0, cos(a)))
			else:
				p.append(xf * Vector3(x, (c.y - 0.5) * size.y, 0))
				n.append(xf.basis * Vector3.BACK)
			uv.append(Vector2(u, 1.0 - c.y))
		_quad(p, n, uv)
	_layer = keep
