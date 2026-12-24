class_name MeshKit
extends RefCounted
## Small modelling kit for baked level geometry. Shapes are appended to one mesh per
## (chunk, material) pair, so a whole room costs a handful of draw calls. Collision is collected
## into one StaticBody3D per surface type; the surface name drives footstep sounds.

const X := "x"  ## Wall running along X (its line is a Z value).
const Z := "z"  ## Wall running along Z (its line is an X value).

var root: Node3D
var materials: Dictionary
var moving := false  ## Moving parts use object-space materials so textures stick to them.
var chunk := "misc"
var solid_root: Node3D  ## Where collision goes; defaults to root.

var _tools: Dictionary[String, SurfaceTool] = {}
var _bodies: Dictionary[String, StaticBody3D] = {}


func _init(target: Node3D, material_set: Dictionary, is_moving := false) -> void:
	root = target
	materials = material_set
	moving = is_moving


func part(node: Node3D) -> MeshKit:
	return MeshKit.new(node, materials, true)


## Turns everything collected so far into MeshInstance3D nodes.
func flush() -> void:
	for key in _tools:
		var pair := key.split("|")
		var tool := _tools[key]
		tool.index()
		tool.optimize_indices_for_cache()  # meshoptimizer, via SurfaceTool.
		var instance := MeshInstance3D.new()
		instance.name = ("%s_%s" % [pair[0], pair[1]]).to_pascal_case()
		instance.mesh = tool.commit()
		instance.set_surface_override_material(0, material(pair[1]))
		if pair[1].ends_with("glass"):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "fine" in pair[0]:  # Small ornament: gone at a distance, never in the shadow maps.
			instance.visibility_range_end = 75.0
			instance.visibility_range_end_margin = 8.0
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance, true)
	_tools.clear()


func material(key: String) -> Material:
	if moving and materials.has(key + "_obj"):
		return materials[key + "_obj"]
	assert(materials.has(key), "Unknown material " + key)
	return materials[key]


static func at(position: Vector3, degrees := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * (PI / 180.0)), position)


# --- primitives ---------------------------------------------------------------------------------

func triangle(mat: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3,
		nc: Vector3) -> void:
	var cross := (c - a).cross(b - a)
	if cross.length_squared() < 1e-12:
		return
	var tool := _tool(mat)
	var flipped := cross.dot(na + nb + nc) < 0.0
	for v: Array in ([[a, na], [c, nc], [b, nb]] if flipped else [[a, na], [b, nb], [c, nc]]):
		tool.set_normal(v[1])
		tool.add_vertex(v[0])


func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var n := normal.normalized()
	triangle(mat, a, b, c, n, n, n)
	triangle(mat, a, c, d, n, n, n)


func box(mat: String, xf: Transform3D, size: Vector3, bevel := 0.0) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	var corner := func(signs: Vector3, axis: int) -> Vector3:
		var p := Vector3.ZERO
		for i in 3:
			p[i] = signs[i] * (h[i] if i == axis else h[i] - b)
		return xf * p
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var points: Array[Vector3] = []
			for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var signs := Vector3.ZERO
				signs[axis] = s
				signs[u] = uv.x
				signs[v] = uv.y
				points.append(corner.call(signs, axis))
			var n := Vector3.ZERO
			n[axis] = s
			quad(mat, points[0], points[1], points[2], points[3], xf.basis * n)
			if b <= 0.0:
				continue
			for t: float in [-1.0, 1.0]:  # Bevel strip between this axis and the next one.
				var low := Vector3.ZERO
				low[axis] = s
				low[u] = t
				low[v] = -1.0
				var high := low
				high[v] = 1.0
				var edge := Vector3.ZERO
				edge[axis] = s
				edge[u] = t
				quad(mat, corner.call(low, axis), corner.call(high, axis), corner.call(high, u),
						corner.call(low, u), xf.basis * edge)
	if b > 0.0:
		for i in 8:
			var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
			var n := (xf.basis * s).normalized()
			triangle(mat, corner.call(s, 0), corner.call(s, 1), corner.call(s, 2), n, n, n)


## Revolves a (radius, height) profile around local Y. Set `inward` for surfaces seen from inside.
func lathe(mat: String, xf: Transform3D, profile: PackedVector2Array, segments := 24,
		inward := false, from_deg := 0.0, to_deg := 360.0) -> void:
	for p in profile.size() - 1:
		var a := profile[p]
		var b := profile[p + 1]
		var n2 := Vector2(b.y - a.y, a.x - b.x).normalized() * (-1.0 if inward else 1.0)
		for s in segments:
			var t0 := deg_to_rad(lerpf(from_deg, to_deg, float(s) / segments))
			var t1 := deg_to_rad(lerpf(from_deg, to_deg, float(s + 1) / segments))
			var d0 := Vector3(sin(t0), 0.0, cos(t0))
			var d1 := Vector3(sin(t1), 0.0, cos(t1))
			var n0 := (xf.basis * (d0 * n2.x + Vector3.UP * n2.y)).normalized()
			var n1 := (xf.basis * (d1 * n2.x + Vector3.UP * n2.y)).normalized()
			var a0 := xf * (d0 * a.x + Vector3.UP * a.y)
			var a1 := xf * (d1 * a.x + Vector3.UP * a.y)
			var b0 := xf * (d0 * b.x + Vector3.UP * b.y)
			var b1 := xf * (d1 * b.x + Vector3.UP * b.y)
			triangle(mat, a0, a1, b1, n0, n1, n1)
			triangle(mat, a0, b1, b0, n0, n1, n0)


func cylinder(mat: String, xf: Transform3D, radius: float, height: float, segments := 20,
		bevel := 0.0) -> void:
	var h := height * 0.5
	var b := minf(bevel, minf(radius, h) * 0.9)
	var profile := PackedVector2Array([Vector2(0, -h), Vector2(radius - b, -h)])
	if b > 0.0:
		profile.append(Vector2(radius, -h + b))
		profile.append(Vector2(radius, h - b))
	else:
		profile.append(Vector2(radius, h))
	profile.append(Vector2(radius - b, h))
	profile.append(Vector2(0, h))
	lathe(mat, xf, profile, segments)


func sphere(mat: String, center: Vector3, radius: float, segments := 16) -> void:
	var rings := segments / 2
	for r in rings:
		for s in segments:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(s, r), Vector2i(s + 1, r), Vector2i(s + 1, r + 1), Vector2i(s, r + 1)]:
				var theta := PI * c.y / rings
				var phi := TAU * c.x / segments
				p.append(Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi)))
			triangle(mat, center + p[0] * radius, center + p[1] * radius, center + p[2] * radius, p[0], p[1], p[2])
			triangle(mat, center + p[0] * radius, center + p[2] * radius, center + p[3] * radius, p[0], p[2], p[3])


func torus(mat: String, xf: Transform3D, radius: float, thickness: float, segments := 48,
		sides := 10) -> void:
	for s in segments:
		for k in sides:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for c: Vector2i in [Vector2i(s, k), Vector2i(s + 1, k), Vector2i(s + 1, k + 1), Vector2i(s, k + 1)]:
				var a := TAU * c.x / segments
				var b := TAU * c.y / sides
				var out := Vector3(sin(a), 0, cos(a))
				var normal := out * cos(b) + Vector3.UP * sin(b)
				p.append(xf * (out * radius + normal * thickness))
				n.append((xf.basis * normal).normalized())
			triangle(mat, p[0], p[1], p[2], n[0], n[1], n[2])
			triangle(mat, p[0], p[2], p[3], n[0], n[2], n[3])


## Round tube through a list of points, with ball joints at the bends.
func tube(mat: String, points: PackedVector3Array, radius: float, segments := 10) -> void:
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var up := (b - a).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		var basis := Basis(side, up, side.cross(up))
		lathe(mat, Transform3D(basis, a), PackedVector2Array([Vector2(radius, 0),
				Vector2(radius, a.distance_to(b))]), segments)
		if i > 0:
			sphere(mat, a, radius * 1.02, segments)


# --- collision ----------------------------------------------------------------------------------

func solid(surface: String, xf: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	solid_shape(surface, xf, shape)


func solid_shape(surface: String, xf: Transform3D, shape: Shape3D) -> void:
	if not _bodies.has(surface):
		var body := StaticBody3D.new()
		body.name = "Solid" + surface.to_pascal_case()
		body.set_meta("surface", surface)
		(solid_root if solid_root else root).add_child(body)
		_bodies[surface] = body
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = xf
	_bodies[surface].add_child(node, true)


## Visible box with matching collision.
func block(mat: String, xf: Transform3D, size: Vector3, surface := "stone", bevel := 0.0) -> void:
	box(mat, xf, size, bevel)
	solid(surface, xf, size)


# --- architecture -------------------------------------------------------------------------------

## Two-skin wall centred on `line`, with rectangular openings given as Rect2(along, y, width, height).
func wall(axis: String, line: float, from: float, to: float, y0: float, y1: float, mat_minus: String,
		mat_plus: String, openings: Array[Rect2] = [], thickness := 0.5) -> void:
	var us: Array[float] = [from, to]
	for o in openings:
		us.append_array([o.position.x, o.end.x])
	us.sort()
	for i in us.size() - 1:
		if us[i + 1] - us[i] < 0.001:
			continue
		var middle := (us[i] + us[i + 1]) * 0.5
		var spans: Array[Vector2] = [Vector2(y0, y1)]
		for o in openings:
			if middle > o.position.x and middle < o.end.x:
				var next: Array[Vector2] = []
				for span in spans:
					if o.position.y > span.x + 0.001:
						next.append(Vector2(span.x, minf(o.position.y, span.y)))
					if o.end.y < span.y - 0.001:
						next.append(Vector2(maxf(o.end.y, span.x), span.y))
				spans = next
		for span in spans:
			var width := us[i + 1] - us[i]
			var height := span.y - span.x
			for side: float in [-1.0, 1.0]:
				var offset := side * thickness * 0.25
				var center := _on_wall(axis, middle, (span.x + span.y) * 0.5, line + offset)
				var size := _wall_size(axis, width, height, thickness * 0.5)
				box(mat_minus if side < 0.0 else mat_plus, at(center), size)
			solid("stone", at(_on_wall(axis, middle, (span.x + span.y) * 0.5, line)),
					_wall_size(axis, width, height, thickness))


## Moulded casing around an opening, slightly proud of both wall faces.
func casing(mat: String, axis: String, line: float, o: Rect2, thickness := 0.62, width := 0.14,
		sill := false) -> void:
	var cy := o.position.y + o.size.y * 0.5
	for u: float in [o.position.x - width * 0.35, o.end.x + width * 0.35]:
		box(mat, at(_on_wall(axis, u, cy, line)), _wall_size(axis, width, o.size.y, thickness), 0.02)
	var top_u := o.position.x + o.size.x * 0.5
	box(mat, at(_on_wall(axis, top_u, o.end.y + width * 0.3, line)),
			_wall_size(axis, o.size.x + width * 2.6, width * 1.3, thickness + 0.08), 0.03)
	if sill:
		box(mat, at(_on_wall(axis, top_u, o.position.y - width * 0.3, line)),
				_wall_size(axis, o.size.x + width * 2.4, width, thickness + 0.16), 0.03)


## Leaded window: glass, mullions and an invisible collider.
func window(axis: String, line: float, o: Rect2, columns := 2, rows := 5) -> void:
	casing("stone", axis, line, o, 0.66, 0.2, true)
	var center := o.get_center()
	box("glass", at(_on_wall(axis, center.x, center.y, line)), _wall_size(axis, o.size.x, o.size.y, 0.012))
	for c in range(1, columns):
		box("iron", at(_on_wall(axis, o.position.x + o.size.x * c / columns, center.y, line)),
				_wall_size(axis, 0.045, o.size.y, 0.07), 0.01)
	for r in range(1, rows):
		box("iron", at(_on_wall(axis, center.x, o.position.y + o.size.y * r / rows, line)),
				_wall_size(axis, o.size.x, 0.035, 0.06), 0.01)
	solid("stone", at(_on_wall(axis, center.x, center.y, line)), _wall_size(axis, o.size.x, o.size.y, 0.2))


## Wood panelling along a wall face. `gaps` are (from, to) ranges left free for doors.
func panelling(axis: String, face: float, inward: float, from: float, to: float,
		gaps: Array[Vector2] = [], height := 1.15, mat := "wood") -> void:
	var cursor := from
	var sorted := gaps.duplicate()
	sorted.sort()
	sorted.append(Vector2(to, to))
	for gap: Vector2 in sorted:
		var length := gap.x - cursor
		if length > 0.05:
			var mid := (cursor + gap.x) * 0.5
			var put := func(u: float, y: float, w: float, h: float, depth: float, bevel: float) -> void:
				box(mat, at(_on_wall(axis, u, y, face + inward * depth * 0.5)), _wall_size(axis, w, h, depth), bevel)
			put.call(mid, height * 0.5, length, height, 0.03, 0.0)
			put.call(mid, 0.09, length, 0.18, 0.06, 0.015)
			put.call(mid, height, length, 0.07, 0.085, 0.02)
			var stiles := maxi(1, int(round(length / 0.8)))
			for i in stiles + 1:
				put.call(clampf(cursor + length * i / stiles, cursor + 0.05, gap.x - 0.05),
						height * 0.55, 0.1, height * 0.8, 0.055, 0.012)
		cursor = gap.y


func cornice(axis: String, face: float, inward: float, from: float, to: float, y: float,
		mat := "plaster") -> void:
	for step: Vector2 in [Vector2(0.10, 0.26), Vector2(0.2, 0.14), Vector2(0.28, 0.06)]:
		box(mat, at(_on_wall(axis, (from + to) * 0.5, y - step.y * 0.5, face + inward * step.x * 0.5)),
				_wall_size(axis, to - from, step.y, step.x), 0.012)


func railing(mat: String, from: Vector3, to: Vector3, height := 1.05, blocker := 1.3) -> void:
	var length := from.distance_to(to)
	var posts := maxi(1, int(round(length / 1.1)))
	var up := Vector3.UP * height
	for i in posts + 1:
		var p := from.lerp(to, float(i) / posts)
		cylinder(mat, at(p + up * 0.5), 0.028, height, 8)
		sphere(mat, p + up, 0.05, 10)
	tube(mat, [from + up, to + up], 0.032)
	for k: float in [0.35, 0.68]:
		tube(mat, [from + up * k, to + up * k], 0.014, 6)
	var direction := (to - from).normalized()
	var basis := Basis.looking_at(direction, Vector3.UP)
	solid("metal", Transform3D(basis, (from + to) * 0.5 + Vector3.UP * blocker * 0.5),
			Vector3(0.08, blocker, length))


func _tool(mat: String) -> SurfaceTool:
	var key := chunk + "|" + mat
	if not _tools.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = tool
	return _tools[key]


static func _on_wall(axis: String, u: float, y: float, line: float) -> Vector3:
	return Vector3(u, y, line) if axis == X else Vector3(line, y, u)


static func _wall_size(axis: String, along: float, height: float, depth: float) -> Vector3:
	return Vector3(along, height, depth) if axis == X else Vector3(depth, height, along)
