extends Node
## Looks for unfinished spots: visits points all over the walkable area of a level and saves what stands there.
## Run: godot --path . res://tests/capture_tour.tscn -- level=city [count=36] [seed=1] [night] [close]
## "close" walks up to the nearest wall first. Pictures go to user://capture/tour_<level>_<number>.jpg.
## "at=x,y,z,tx,ty,tz;…" photographs these views (eye, target) instead.

var main: Node
var player: Player


func _ready() -> void:
	get_tree().set_meta("automation", true)
	DirAccess.make_dir_recursive_absolute("user://capture")
	AudioServer.set_bus_mute(0, true)
	var wish := {"level": "city", "count": "36", "seed": "1"}
	for argument in OS.get_cmdline_user_args():
		wish[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	seed(int(wish.seed))
	get_tree().set_meta("start_level", "res://world/%s.scn" % wish.level)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().create_timer(1.5).timeout
	player = main.get("player")
	var level := main.get("level") as Node3D
	if "night" in wish and level is City:
		(level as City).stage = City.Stage.REVEALED
		(level as City).night.fall()
	if level is Ascent and "silo" not in wish:  # Docked, hatch open, sun up.
		level.call("_settle")
		(level as Ascent).city.visible = true
		(level as Ascent).clouds.visible = true
	for hunter: Node in get_tree().get_nodes_in_group("enemies"):
		hunter.process_mode = Node.PROCESS_MODE_DISABLED
	(main.find_children("*", "Hud", true, false)[0] as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 72.0
	add_child(camera)
	camera.make_current()
	player.visible = false
	var views: PackedStringArray = (wish.at as String).split(";") if "at" in wish else PackedStringArray()
	for i in views.size():
		var v := views[i].split_floats(",")
		var from := Vector3(v[0], v[1], v[2])
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.global_position = from
		camera.look_at_from_position(from, Vector3(v[3], v[4], v[5]))
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("user://capture/tour_%s_%02d.jpg" % [wish.level, i], 0.94)
	if not views.is_empty():
		get_tree().quit()
		return
	var spots := _spots(level, int(wish.count))
	var space := level.get_world_3d().direct_space_state
	for i in spots.size():
		var feet := spots[i]
		player.global_position = feet + Vector3.UP * 0.05
		var eye := feet + Vector3.UP * 1.65
		var turn := randf() * TAU
		var way := Vector3(sin(turn), 0, cos(turn))
		if "close" in wish:
			var best := 1e6
			for d in 16:
				var ray := Vector3(sin(d * TAU / 16), 0, cos(d * TAU / 16))
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + ray * 30.0, 1))
				if not hit.is_empty() and eye.distance_to(hit.position) < best:
					best = eye.distance_to(hit.position)
					way = ray
			if best < 30.0:
				eye += way * maxf(best - 1.1, 0.0)
				way = way.rotated(Vector3.UP, 0.5)
		camera.global_transform = Transform3D(Basis.looking_at((way + Vector3.UP * randf_range(-0.15, 0.3)).normalized()), eye)
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("user://capture/tour_%s_%02d.jpg" % [wish.level, i], 0.92)
		print("%02d  feet %v  way %v" % [i, feet.snappedf(0.1), way.snappedf(0.01)])
	get_tree().quit()


## Points of the navigation mesh, spread evenly: each new one is the farthest of many draws from those already chosen.
func _spots(level: Node3D, count: int) -> Array[Vector3]:
	var corners: Array[Vector3] = []
	for region: NavigationRegion3D in level.find_children("*", "NavigationRegion3D", true, false):
		var mesh := region.navigation_mesh
		var points := mesh.get_vertices()
		for i in mesh.get_polygon_count():
			var middle := Vector3.ZERO
			for index in mesh.get_polygon(i):
				middle += points[index]
			corners.append(region.global_transform * (middle / mesh.get_polygon(i).size()))
	var chosen: Array[Vector3] = []
	while chosen.size() < mini(count, corners.size()):
		var best := corners[0]
		var far := -1.0
		for i in 40:
			var p: Vector3 = corners[randi() % corners.size()]
			var near := 1e6
			for other in chosen:
				near = minf(near, p.distance_to(other))
			if near > far:
				far = near
				best = p
		chosen.append(best)
	return chosen
