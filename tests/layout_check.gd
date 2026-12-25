extends Node
## The layout is finished: this compares every collision shape, walkable surface and gameplay object of all
## levels with the recorded state, so work on the look of the game cannot move anything by accident.
## Run with "-- record" to accept a deliberate change.

const LEVELS: Array[String] = ["weather_station", "ascent", "city", "crown"]
const DIR := "res://tests/layout/"


func _ready() -> void:
	var failed := 0
	for level in LEVELS:
		var root := (load("res://world/%s.scn" % level) as PackedScene).instantiate() as Node3D
		var lines := _describe(root)
		root.free()
		var path := DIR + level + ".txt"
		if "record" in OS.get_cmdline_user_args():
			DirAccess.make_dir_recursive_absolute(DIR)
			FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(lines) + "\n")
			print("%s: recorded %d entries" % [level, lines.size()])
			continue
		var known := FileAccess.get_file_as_string(path).strip_edges().split("\n")
		var missing := _without(known, lines)
		var added := _without(lines, known)
		failed += missing.size() + added.size()
		print("%s: %d entries, %d missing, %d new" % [level, lines.size(), missing.size(), added.size()])
		for i in mini(missing.size(), 12):
			print("  missing  ", missing[i])
		for i in mini(added.size(), 12):
			print("  new      ", added[i])
	print("LAYOUT ", "OK" if failed == 0 else "CHANGED")
	get_tree().quit(mini(failed, 1))


func _describe(root: Node3D) -> PackedStringArray:
	var lines := PackedStringArray()
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var node: Node = entry[0]
		var xf: Transform3D = entry[1]
		if node is Node3D and node != root:
			xf = xf * (node as Node3D).transform
		if node is CollisionShape3D:
			var body := node.get_parent()
			var filter := "%d/%d" % [body.collision_layer, body.collision_mask] if body is CollisionObject3D else ""
			lines.append("shape %s %s %s %s" % [filter, body.get_meta("surface", "-"), _form((node as CollisionShape3D).shape), _place(xf)])
		elif node is NavigationRegion3D:
			var mesh := (node as NavigationRegion3D).navigation_mesh
			lines.append("walkable %s %d %d %s" % [node.name, mesh.get_polygon_count(), mesh.vertices.size(), _place(xf)])
		elif node.get_script() and node is Node3D and node != root:
			var kind := (node.get_script() as Script).get_global_name()
			if kind not in [&"Drifter", &"Citizen", &"Interactable"]:
				lines.append("object %s %s" % [kind, _place(xf)])
		for child in node.get_children():
			stack.append([child, xf])
	lines.sort()
	return lines


func _form(shape: Shape3D) -> String:
	if shape is BoxShape3D:
		return "box %s" % _vector((shape as BoxShape3D).size)
	if shape is CylinderShape3D:
		return "cylinder %.2f %.2f" % [shape.radius, shape.height]
	if shape is CapsuleShape3D:
		return "capsule %.2f %.2f" % [shape.radius, shape.height]
	if shape is SphereShape3D:
		return "sphere %.2f" % shape.radius
	var points := PackedVector3Array()
	if shape is ConvexPolygonShape3D:
		points = (shape as ConvexPolygonShape3D).points
	elif shape is ConcavePolygonShape3D:
		points = (shape as ConcavePolygonShape3D).get_faces()
	var sum := Vector3.ZERO
	var spread := 0.0
	for p in points:
		sum += p
		spread += p.length()
	return "%s %d %s %.1f" % [shape.get_class() if shape else "none", points.size(), _vector(sum / maxf(points.size(), 1.0)), spread]


func _place(xf: Transform3D) -> String:
	return "at %s x %s y %s" % [_vector(xf.origin), _vector(xf.basis.x), _vector(xf.basis.y)]


func _vector(v: Vector3) -> String:
	return "%.2f,%.2f,%.2f" % [snappedf(v.x, 0.01) + 0.0, snappedf(v.y, 0.01) + 0.0, snappedf(v.z, 0.01) + 0.0]


func _without(a: PackedStringArray, b: PackedStringArray) -> PackedStringArray:
	var count := {}
	for line in b:
		count[line] = count.get(line, 0) + 1
	var rest := PackedStringArray()
	for line in a:
		if count.get(line, 0) > 0:
			count[line] -= 1
		else:
			rest.append(line)
	return rest
