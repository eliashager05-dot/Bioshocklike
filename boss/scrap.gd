class_name Scrap
extends RefCounted
## Loose iron made at run time: plates, gears and blades for Corvin's armour and swarm and for the player's shield.

static var _materials: Dictionary[String, Material] = {}
static var _gear: ArrayMesh


static func metal(name: String) -> Material:
	if not _materials.has(name):
		_materials[name] = load("res://assets/materials/%s.tres" % name)
	return _materials[name]


## A toothed wheel of radius 1, lying flat.
static func gear() -> ArrayMesh:
	if _gear:
		return _gear
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var teeth := 12
	var rim := PackedVector2Array()
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4.0)
		var r := 1.0 if i % 4 in [1, 2] else 0.8
		rim.append(Vector2(sin(a), cos(a)) * r)
	for side: float in [-1.0, 1.0]:
		for i in rim.size():
			var a := rim[i]
			var b := rim[(i + 1) % rim.size()]
			var inner_a := a.normalized() * 0.3
			var inner_b := b.normalized() * 0.3
			var quad := [a, b, inner_b, inner_a]
			for k: int in ([0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]):
				var p: Vector2 = quad[k]
				tool.set_normal(Vector3(0, side, 0))
				tool.set_uv(p)
				tool.add_vertex(Vector3(p.x, side * 0.09, p.y))
	for ring: PackedVector2Array in [rim]:
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			var out := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
			for corner: Array in [[a, -0.09], [b, 0.09], [b, -0.09], [a, -0.09], [a, 0.09], [b, 0.09]]:
				tool.set_normal(out)
				tool.set_uv(Vector2((corner[0] as Vector2).angle(), corner[1]))
				tool.add_vertex(Vector3((corner[0] as Vector2).x, corner[1], (corner[0] as Vector2).y))
	tool.generate_tangents()
	_gear = tool.commit()
	return _gear


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func show_mesh(parent: Node3D, mesh: Mesh, material: String, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = metal(material)
	node.transform = xf
	parent.add_child(node)
	return node


## A bolted plate with a gear or a blade on it, facing +Z.
static func dress_plate(parent: Node3D, size: Vector3, kind: int) -> void:
	show_mesh(parent, box(Vector3(size.x, size.y, size.z * 0.4)), "patina_dark" if kind % 2 else "copper_obj")
	show_mesh(parent, box(Vector3(size.x * 0.82, size.y * 0.16, size.z * 0.6)), "brass_obj", Transform3D(Basis(Vector3.BACK, 0.35 * (kind % 3 - 1)), Vector3(0, size.y * 0.2, 0.02)))
	var wheel := minf(size.x, size.y) * 0.34
	var flat := Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * wheel)
	show_mesh(parent, gear(), "gold_obj" if kind % 2 else "iron_obj", Transform3D(flat, Vector3(size.x * 0.14 * (1 if kind % 2 else -1), -size.y * 0.14, size.z * 0.32)))
	for x: float in [-0.42, 0.42]:
		for y: float in [-0.42, 0.42]:
			var bolt := SphereMesh.new()
			bolt.radius = 0.025
			bolt.height = 0.05
			bolt.radial_segments = 8
			bolt.rings = 4
			show_mesh(parent, bolt, "brass_obj", Transform3D(Basis.IDENTITY, Vector3(size.x * x, size.y * y, size.z * 0.22)))


## The same plate as a loose thing that can be carried, pulled and thrown.
static func piece(from: Node3D, size: Vector3) -> Carryable:
	var body := Carryable.new()
	body.mass = 14.0
	body.collision_layer = 4
	body.collision_mask = 1 | 4 | 64
	body.impact_sound = "impact_metal"
	body.set_meta("surface", "metal")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(size.x, size.y, maxf(size.z * 0.5, 0.12)) * 0.9
	body.add_child(shape)
	var use := Interactable.new()
	use.prompt = "Schrott aufheben"
	body.interactable = use
	body.add_child(use)
	dress_plate(body, size, from.get_index())
	var scene := from.get_tree().current_scene
	scene.add_child(body)
	body.global_transform = from.global_transform.orthonormalized()
	body.reset_physics_interpolation()
	body.create_tween().tween_callback(body.queue_free).set_delay(40.0)
	return body
