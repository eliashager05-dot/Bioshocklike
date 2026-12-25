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
var distant := false  ## Never seen from close by: thin rods and small balls get by with few edges.
var solid_root: Node3D  ## Where collision goes; defaults to root.

var _tools: Dictionary[String, SurfaceTool] = {}
const NOWHERE: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _spots := NOWHERE  ## Position of the next triangle's corners on their face.
var _half := Vector2.ZERO
var seamless := false  ## Pieces of a larger surface: no worn edges where they meet.
var _bodies: Dictionary[String, StaticBody3D] = {}


func _init(target: Node3D, material_set: Dictionary, is_moving := false) -> void:
	root = target
	materials = material_set
	moving = is_moving


func part(node: Node3D) -> MeshKit:
	var made := MeshKit.new(node, materials, true)
	made.distant = distant
	return made


## Turns everything collected so far into MeshInstance3D nodes.
func flush() -> void:
	for key in _tools:
		var pair := key.split("|")
		var tool := _tools[key]
		tool.index()
		tool.optimize_indices_for_cache()  # meshoptimizer, via SurfaceTool.
		var instance := MeshInstance3D.new()
		instance.name = ("%s_%s" % [pair[0], pair[1]]).to_pascal_case()
		instance.mesh = _with_levels(tool) if "fine" not in pair[0] and pair[1] != "foliage" else tool.commit()
		instance.set_surface_override_material(0, material(pair[1]))
		if pair[1].ends_with("glass"):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "fine" in pair[0]:  # Small ornament: gone at a distance, never in the shadow maps.
			instance.visibility_range_end = 75.0
			instance.visibility_range_end_margin = 8.0
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance, true)
	_tools.clear()


## Large pieces carry simpler versions of themselves; the engine picks one by size on screen.
func _with_levels(tool: SurfaceTool) -> Mesh:
	var arrays := tool.commit_to_arrays()
	if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() < 6000:
		return tool.commit()
	var source := ImporterMesh.new()
	source.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	source.generate_lods(60.0, 25.0, [])
	return source.get_mesh()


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
	for v: Array in ([[a, na, 0], [c, nc, 2], [b, nb, 1]] if flipped else [[a, na, 0], [b, nb, 1], [c, nc, 2]]):
		tool.set_normal(v[1])
		tool.set_uv(_spots[v[2]])
		tool.set_uv2(_half)
		tool.add_vertex(v[0])


## `spots` are the positions of the corners on the face, `half` is half its size, both in metres.
func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, spots: PackedVector2Array = [], half := Vector2.ZERO) -> void:
	var n := normal.normalized()
	if spots.is_empty():
		triangle(mat, a, b, c, n, n, n)
		triangle(mat, a, c, d, n, n, n)
		return
	_half = half
	_spots = [spots[0], spots[1], spots[2]]
	triangle(mat, a, b, c, n, n, n)
	_spots = [spots[0], spots[2], spots[3]]
	triangle(mat, a, c, d, n, n, n)
	_spots = NOWHERE
	_half = Vector2.ZERO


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
			var spots := PackedVector2Array()
			for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var signs := Vector3.ZERO
				signs[axis] = s
				signs[u] = uv.x
				signs[v] = uv.y
				points.append(corner.call(signs, axis))
				spots.append(Vector2(uv.x * h[u], uv.y * h[v]))
			var n := Vector3.ZERO
			n[axis] = s
			if axis == 0 and mat.begins_with("facade"):  # Here the height comes first.
				for i in 4:
					spots[i] = Vector2(spots[i].y, spots[i].x)
				quad(mat, points[0], points[1], points[2], points[3], xf.basis * n, spots, Vector2(h[v], h[u]))
			else:
				quad(mat, points[0], points[1], points[2], points[3], xf.basis * n, spots, Vector2.ZERO if seamless else Vector2(h[u], h[v]))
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
const ROUND: PackedStringArray = ["vessel", "shelf_amber", "shelf_violet", "heart_glow"]  ## Blown glass: the profile becomes a curve.


func _curved(profile: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([profile[0]])
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var before := profile[i - 1] if i > 0 else a * 2.0 - b
		var after := profile[i + 2] if i < profile.size() - 2 else b * 2.0 - a
		for s in 4:
			var q := a.cubic_interpolate(b, before, after, (s + 1) / 4.0)
			result.append(Vector2(maxf(q.x, 0.0), q.y))
	return result


func lathe(mat: String, xf: Transform3D, profile: PackedVector2Array, segments := 24,
		inward := false, from_deg := 0.0, to_deg := 360.0) -> void:
	if distant:
		var widest := 0.0
		for p in profile:
			widest = maxf(widest, p.x)
		if widest < 3.0:
			segments = mini(segments, 8)
	var round := mat in ROUND and not distant and profile.size() > 2
	if round:
		profile = _curved(profile)
	for p in profile.size() - 1:
		var a := profile[p]
		var b := profile[p + 1]
		var n2 := Vector2(b.y - a.y, a.x - b.x).normalized() * (-1.0 if inward else 1.0)
		var drawn := mat.begins_with("facade") and b.y > a.y
		var na := n2
		var nb := n2
		if round:  # Blown glass has no edges between one ring and the next.
			var turn := -1.0 if inward else 1.0
			var before := a - profile[p - 1] if p > 0 else b - a
			var after := profile[p + 2] - b if p < profile.size() - 2 else b - a
			na = (Vector2(b.y - a.y, a.x - b.x).normalized() + Vector2(before.y, -before.x).normalized()).normalized() * turn
			nb = (Vector2(b.y - a.y, a.x - b.x).normalized() + Vector2(after.y, -after.x).normalized()).normalized() * turn
		var around := deg_to_rad(to_deg - from_deg) * maxf(a.x, b.x)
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
			if drawn:  # Unrolled, so that the front is drawn on it once around.
				var h := absf(b.y - a.y) * 0.5
				var u0 := (float(s) / segments - 0.5) * around
				var u1 := (float(s + 1) / segments - 0.5) * around
				_half = Vector2(around * 0.5, h)
				_spots = [Vector2(u0, -h), Vector2(u1, -h), Vector2(u1, h)]
				triangle(mat, a0, a1, b1, n0, n1, n1)
				_spots = [Vector2(u0, -h), Vector2(u1, h), Vector2(u0, h)]
				triangle(mat, a0, b1, b0, n0, n1, n0)
				_spots = NOWHERE
				_half = Vector2.ZERO
				continue
			if round:
				var m := xf.basis
				triangle(mat, a0, a1, b1, (m * (d0 * na.x + Vector3.UP * na.y)).normalized(), (m * (d1 * na.x + Vector3.UP * na.y)).normalized(), (m * (d1 * nb.x + Vector3.UP * nb.y)).normalized())
				triangle(mat, a0, b1, b0, (m * (d0 * na.x + Vector3.UP * na.y)).normalized(), (m * (d1 * nb.x + Vector3.UP * nb.y)).normalized(), (m * (d0 * nb.x + Vector3.UP * nb.y)).normalized())
				continue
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
	if distant and radius < 2.5:
		segments = mini(segments, 8)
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
	if distant and thickness < 1.0:
		sides = 4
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
	if distant and radius < 1.0:
		segments = mini(segments, 4)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var up := (b - a).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		var basis := Basis(side, up, side.cross(up))
		lathe(mat, Transform3D(basis, a), PackedVector2Array([Vector2(radius, 0),
				Vector2(radius, a.distance_to(b))]), segments)
		if i > 0 and segments > 4:
			sphere(mat, a, radius * 1.02, segments)



## Sweeps a profile of (outward, height) points around a rectangle of w x d, with mitred corners: cornices, plinths, ledges.
func moulding(mat: String, xf: Transform3D, w: float, d: float, profile: PackedVector2Array, sides := 15) -> void:
	for i in profile.size() - 1:
		var p := profile[i]
		var q := profile[i + 1]
		if p.distance_squared_to(q) < 1e-8:
			continue
		for side in 4:
			if not sides & (1 << side):
				continue
			var turn := xf * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
			var half := (w if side % 2 == 0 else d) * 0.5
			var out := (d if side % 2 == 0 else w) * 0.5
			var n := turn.basis * Vector3(0, p.x - q.x, q.y - p.y)
			quad(mat, turn * Vector3(-half - p.x, p.y, out + p.x), turn * Vector3(half + p.x, p.y, out + p.x),
					turn * Vector3(half + q.x, q.y, out + q.x), turn * Vector3(-half - q.x, q.y, out + q.x), n)


## Sweeps a profile of (away from the path, off the wall) points along a path in the XY plane of `xf`: window surrounds.
func surround(mat: String, xf: Transform3D, path: PackedVector2Array, profile: PackedVector2Array) -> void:
	var outs := PackedVector2Array()
	for i in path.size():
		var before := (path[i] - path[maxi(i - 1, 0)]).normalized()
		var after := (path[mini(i + 1, path.size() - 1)] - path[i]).normalized()
		if i == 0:
			before = after
		elif i == path.size() - 1:
			after = before
		var middle := (before + after).normalized()
		outs.append(Vector2(-middle.y, middle.x) / maxf(middle.dot(after), 0.3))
	for i in path.size() - 1:
		var flat := (path[i + 1] - path[i]).normalized()
		var side := Vector2(-flat.y, flat.x)
		for j in profile.size() - 1:
			var p := profile[j]
			var q := profile[j + 1]
			var lean := Vector2(p.y - q.y, q.x - p.x)
			var n := Vector3(side.x * lean.x, side.y * lean.x, lean.y)
			var at_point := func(k: int, r: Vector2) -> Vector3:
				var flat_point := path[k] + outs[k] * r.x
				return xf * Vector3(flat_point.x, flat_point.y, r.y)
			quad(mat, at_point.call(i, p), at_point.call(i + 1, p), at_point.call(i + 1, q), at_point.call(i, q), xf.basis * n)



## Picture from the leaf atlas (tools/generate_foliage.gd). `foot` is the middle of its lower edge, `side` its full
## width, `up` its full height; `n` is the direction the whole plant faces there, so that a crown is lit as one volume.
func card(foot: Vector3, side: Vector3, up: Vector3, cell: int, n: Vector3, tint := Color(0.62, 0.62, 0.62), sway := 1.0) -> void:
	var tool := _tool("foliage")
	var corner := Vector2(cell % 4, cell / 4) * 0.25
	for v: Array in [[-0.5, 0.0], [0.5, 1.0], [0.5, 0.0], [-0.5, 0.0], [-0.5, 1.0], [0.5, 1.0]]:
		tool.set_normal((n + side.normalized() * (v[0] as float) * 0.7 + up.normalized() * ((v[1] as float) - 0.5) * 0.5).normalized())
		tool.set_uv(corner + Vector2(0.5 + v[0], 1.0 - v[1]) * 0.246 + Vector2(0.002, 0.002))
		tool.set_uv2(Vector2.ZERO)
		tool.set_color(Color(tint, clampf(sway * (0.35 + 0.65 * v[1]), 0.0, 1.0)))
		tool.add_vertex(foot + side * v[0] + up * v[1])


## Bough of a fir from `root` over `middle` to `tip`, `side` its full width. `snowy` picks the picture that carries snow.
func bough(root_at: Vector3, middle: Vector3, tip: Vector3, side: Vector3, snowy: bool, n: Vector3) -> void:
	var tool := _tool("fir")
	var left := 0.5 if snowy else 0.0
	var spine: Array[Vector3] = [root_at, middle, tip]
	for i in 2:
		for v: Array in [[-0.5, 0], [0.5, 1], [0.5, 0], [-0.5, 0], [-0.5, 1], [0.5, 1]]:
			var step: int = i + (v[1] as int)
			tool.set_normal((n + side.normalized() * (v[0] as float) * 0.5).normalized())
			tool.set_uv(Vector2(left + 0.005 + (0.5 + (v[0] as float)) * 0.49, 0.995 - step * 0.495))
			tool.set_uv2(Vector2.ZERO)
			tool.set_color(Color(0.62, 0.66, 0.72, step * 0.25))
			tool.add_vertex(spine[step] + side * (v[0] as float))


## Piece of a palm frond between two points of its spine, `u`..`v` along the picture, one wing reaching to `wing`.
func frond(a: Vector3, b: Vector3, wing: Vector3, u: float, v: float, n: Vector3) -> void:
	var tool := _tool("foliage")
	var corner := Vector2(0.25, 0.25)
	for w: Array in [[a, 0.0, u], [b + wing, 1.0, v], [a + wing, 1.0, u], [a, 0.0, u], [b, 0.0, v], [b + wing, 1.0, v]]:
		tool.set_normal(n)
		tool.set_uv(corner + Vector2(0.5 + (w[1] as float) * 0.5, 1.0 - (w[2] as float) * 0.97) * 0.246 + Vector2(0.002, 0.002))
		tool.set_uv2(Vector2.ZERO)
		tool.set_color(Color(0.6, 0.62, 0.55, 0.3 + (w[2] as float) * 0.7))
		tool.add_vertex(w[0])


## Solid slab with the outline given as (z, y) points, `w` wide along X: brackets, consoles, stair strings.
func extrude(mat: String, xf: Transform3D, outline: PackedVector2Array, w: float) -> void:
	var order := Geometry2D.triangulate_polygon(outline)
	for s: float in [-0.5, 0.5]:
		var n := xf.basis.x * s
		for i in range(0, order.size(), 3):
			triangle(mat, xf * Vector3(s * w, outline[order[i]].y, outline[order[i]].x), xf * Vector3(s * w, outline[order[i + 1]].y, outline[order[i + 1]].x),
					xf * Vector3(s * w, outline[order[i + 2]].y, outline[order[i + 2]].x), n, n, n)
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(outline) else 1.0
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		var n := Vector3(0, -(q.x - p.x), q.y - p.y) * turn
		quad(mat, xf * Vector3(-w * 0.5, p.y, p.x), xf * Vector3(w * 0.5, p.y, p.x), xf * Vector3(w * 0.5, q.y, q.x), xf * Vector3(-w * 0.5, q.y, q.x), xf.basis * n)


## Pane for the glazing shader. `xf` sits at the middle of the sill and faces +Z; `number` picks curtains and room.
func glazing(mat: String, xf: Transform3D, w: float, h: float, number: int, arched := false) -> void:
	var outline := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0)])
	if arched:
		for i in 11:
			var a := PI * i / 10.0
			outline.append(Vector2(cos(a) * w * 0.5, h - w * 0.5 + sin(a) * w * 0.5))
	else:
		outline.append_array([Vector2(w * 0.5, h), Vector2(-w * 0.5, h)])
	_half = Vector2(w * 0.5 + 8.0 * (number % 512), h)
	for i in range(1, outline.size() - 1):
		_spots = [outline[0], outline[i], outline[i + 1]]
		var n := xf.basis.z.normalized()
		triangle(mat, xf * Vector3(outline[0].x, outline[0].y, 0), xf * Vector3(outline[i].x, outline[i].y, 0), xf * Vector3(outline[i + 1].x, outline[i + 1].y, 0), n, n, n)
	_spots = NOWHERE
	_half = Vector2.ZERO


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
	seamless = true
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
	seamless = false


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
	# Moulded architrave on both faces, a small cornice above it.
	var tall := o.size.y + (0.0 if sill else 0.0)
	for s: float in [-1.0, 1.0]:
		var front := facing(axis, top_u, o.position.y, line + s * thickness * 0.5, s)
		var r := o.size.x * 0.5
		surround(mat, front, [Vector2(-r, 0), Vector2(-r, tall), Vector2(r, tall), Vector2(r, 0)], [Vector2(0.0, -0.02), Vector2(0.0, 0.018),
				Vector2(width * 0.3, 0.026), Vector2(width * 0.36, 0.012), Vector2(width * 0.62, 0.016), Vector2(width * 0.72, 0.04), Vector2(width * 1.02, 0.042), Vector2(width * 1.06, -0.04)])
		if width > 0.12:
			moulding(mat, front * at(Vector3(0, tall + width * 0.95, -0.02)), o.size.x + width * 2.5, 0.0, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.045, 0.03), Vector2(0.05, 0.05), Vector2(0.1, 0.055), Vector2(0.1, 0.09), Vector2(0.13, 0.12), Vector2(0.0, 0.14)], 11)


## Leaded window: glass, mullions and an invisible collider.
func window(axis: String, line: float, o: Rect2, columns := 2, rows := 5) -> void:
	casing("dressed", axis, line, o, 0.66, 0.2, true)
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
			var pitch := length / stiles
			for i in stiles:  # Raised fields with a bead around them.
				if pitch < 0.3:
					break
				var u := cursor + pitch * (i + 0.5)
				put.call(u, height * 0.56, pitch - 0.26, height * 0.5, 0.05, 0.018)
				var r := pitch * 0.5 - 0.05
				var front := facing(axis, u, height * 0.56, face + inward * 0.03, inward)
				var up := height * 0.4 - 0.045
				surround(mat, front, [Vector2(-r, -up), Vector2(-r, up), Vector2(r, up), Vector2(r, -up), Vector2(-r, -up)], [Vector2(0, 0.025), Vector2(-0.012, 0.024), Vector2(-0.03, 0.0)])
		cursor = gap.y


func cornice(axis: String, face: float, inward: float, from: float, to: float, y: float,
		mat := "plaster") -> void:
	var run := absf(to - from)
	var front := facing(axis, (from + to) * 0.5, y, face, inward)
	moulding(mat, front, run, 0.0, [Vector2(0, -0.34), Vector2(0.025, -0.34), Vector2(0.03, -0.3), Vector2(0.03, -0.24), Vector2(0.06, -0.22), Vector2(0.08, -0.17), Vector2(0.13, -0.115),
			Vector2(0.2, -0.09), Vector2(0.2, -0.065), Vector2(0.25, -0.045), Vector2(0.28, -0.035), Vector2(0.28, 0.0)], 1)
	for i in int(run / 0.17):  # Dentils.
		box(mat, front * at(Vector3((i + 0.5) * 0.17 - int(run / 0.17) * 0.085, -0.265, 0.045)), Vector3(0.085, 0.075, 0.045))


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



## Place on a wall face, looking away from the wall (+Z) towards `out` (1 or -1).
static func facing(axis: String, u: float, y: float, line: float, out: float) -> Transform3D:
	var yaw := (0.0 if out > 0.0 else PI) if axis == X else out * PI * 0.5
	return Transform3D(Basis(Vector3.UP, yaw), _on_wall(axis, u, y, line))

static func _on_wall(axis: String, u: float, y: float, line: float) -> Vector3:
	return Vector3(u, y, line) if axis == X else Vector3(line, y, u)


static func _wall_size(axis: String, along: float, height: float, depth: float) -> Vector3:
	return Vector3(along, height, depth) if axis == X else Vector3(depth, height, along)
