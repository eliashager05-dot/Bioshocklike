extends Node
## Can everything that offers itself be used? For each Interactable of every level: is there a place to stand, connected to the way, from which
## the player's own ray meets it first? Run: godot --headless --path . --fixed-fps 60 res://tests/reach_check.tscn

const MASK := 1 | 4 | 8
## Out of reach on purpose: behind the secret shelf, before the bridge comes down, in the frozen niche, and what only the hand of the mind can fetch.
const HIDDEN := ["Document4", "Upgrade", "Hatch", "Fuse", "WheelLever", "Weight5", "Weight10", "Weight20"]

var player: Player
var failures := 0


func _ready() -> void:
	get_tree().set_meta("automation", true)
	for run: Array in [["weather_station", ""], ["ascent", ""], ["ascent", "arrival"], ["city", ""], ["city", "night"], ["crown", ""]]:
		get_tree().set_meta("start_level", "res://world/%s.scn" % run[0])
		var main := (load("res://world/main.tscn") as PackedScene).instantiate()
		add_child(main)
		await _ticks(20)
		player = main.get("player")
		var level := main.get("level") as Node3D
		if run[1] == "arrival":
			(level as Ascent).city.visible = true
		if run[1] == "night":
			(level as City).stage = City.Stage.REVEALED
			(level as City).night.fall()
		await _ticks(10)
		_survey(level, "%s %s" % [run[0], run[1]])
		main.free()
		await _ticks(5)
	print("REACH %s" % ("OK" if failures == 0 else "%d out of reach" % failures))
	get_tree().quit(failures)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _survey(level: Node3D, title: String) -> void:
	var count := 0
	for use: Interactable in level.find_children("*", "Interactable", true, false):
		var body := use.get_parent() as CollisionObject3D
		if body == null or body.collision_layer & MASK == 0 or not body.is_visible_in_tree() or (use.prompt.is_empty() and not use.enabled):
			continue
		count += 1
		if not _reachable(use, body) and not String(level.get_path_to(body).get_name(0)) in HIDDEN:
			failures += 1
			print("OUT OF REACH  %s: %s '%s' at %v" % [title, level.get_path_to(body), use.prompt, body.global_position])
	print("%s: %d things checked" % [title, count])


func _reachable(use: Interactable, body: CollisionObject3D) -> bool:
	var space := player.get_world_3d().direct_space_state
	var map := player.get_world_3d().navigation_map
	var targets: Array[Vector3] = []
	for shape: CollisionShape3D in body.find_children("*", "CollisionShape3D", true, false):
		targets.append(shape.global_position)
		var box := shape.shape as BoxShape3D
		if box:
			for corner: Vector3 in [Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0.35, 0), Vector3(0, -0.35, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
				targets.append(shape.global_transform * (box.size * corner))
	if targets.is_empty():
		return false
	var stand := CylinderShape3D.new()
	stand.radius = 0.32
	stand.height = 1.2
	for radius: float in [0.7, 1.0, 1.3, 1.6, 1.9]:
		for step in 24:
			var a := TAU * step / 24.0
			var from := targets[0] + Vector3(sin(a) * radius, 0.4, cos(a) * radius)
			var down := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.6, 1)
			var ground := space.intersect_ray(down)
			if ground.is_empty() or (ground.normal as Vector3).y < 0.7:
				continue
			var feet: Vector3 = ground.position
			var fits := PhysicsShapeQueryParameters3D.new()
			fits.shape = stand
			fits.collision_mask = 1 | 128
			fits.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 1.1)
			if not space.intersect_shape(fits, 1).is_empty():
				continue
			var near := NavigationServer3D.map_get_closest_point(map, feet)
			if NavigationServer3D.map_get_iteration_id(map) > 0 and near != Vector3.ZERO and near.distance_to(feet) > 0.9 and near.distance_to(feet) < 6.0:
				continue  # Behind a railing or on top of furniture.
			for eye: float in [player.config.stand_height, player.config.crouch_height]:
				var head := feet + Vector3.UP * (eye - player.config.eye_offset)
				for target in targets:
					var query := PhysicsRayQueryParameters3D.create(head, head + (target - head).normalized() * player.config.reach, MASK, [player.get_rid()])
					var hit := space.intersect_ray(query)
					if not hit.is_empty() and Interactable.of(hit.collider) == use:
						return true
	return false
