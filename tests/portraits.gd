extends Node3D
## Photographs every face in its clothes, resting and speaking, to user://capture/p_*.png.
## Run: godot --path . res://tests/portraits.tscn -- [name filter]

## Enemies: model, face (empty: none), mood.
const HUNTERS: Array = [["collector", "hunter_a", &"stern"], ["weigher", "hunter_b", &"stern"], ["light", "light_a", &"alarm"], ["bearer", "bearer_a", &"sad"]]
const CAST: Array = [
	["marenholt", "lady", &"sad", false, Color(0.34, 0.36, 0.42)], ["lobwein", "lady", &"smile", false, Color(0.75, 0.55, 0.4)], ["plum", "lady", &"smile", true, Color(0.6, 0.42, 0.66)],
	["quint", "worker", &"stern", true, Color(0.42, 0.52, 0.32)], ["weeper", "worker", &"sad", false, Color(0.35, 0.33, 0.3)], ["greeter", "woman", &"smile", false, Color(1.0, 0.86, 0.62)],
	["clerk", "man", &"stern", false, Color(0.75, 0.3, 0.28)], ["woman_a", "lady", &"smile", true, Color(0.78, 0.9, 0.82)], ["woman_b", "woman", &"smile", true, Color(0.95, 0.68, 0.62)],
	["woman_c", "lady", &"sad", true, Color(0.42, 0.42, 0.5)], ["woman_d", "woman_sit", &"smile", true, Color(0.7, 0.82, 0.9)], ["man_a", "man", &"smile", true, Color(0.62, 0.72, 0.82)],
	["man_b", "worker", &"", true, Color(0.55, 0.62, 0.5)], ["man_c", "man", &"", true, Color(0.6, 0.5, 0.42)], ["man_d", "man", &"smile", true, Color(0.92, 0.8, 0.62)], ["man_e", "man", &"", false, Color(0.4, 0.42, 0.5)]]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://capture")
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.13, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.68)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	world.environment = env
	add_child(world)
	for l: Array in [[Vector3(1.6, 2.6, -2.0), 5.0, Color(1.0, 0.82, 0.62)], [Vector3(-2.0, 1.8, -1.2), 1.5, Color(0.6, 0.74, 1.0)], [Vector3(-0.8, 2.6, 1.8), 5.0, Color(1.0, 0.75, 0.5)]]:
		var light := SpotLight3D.new()
		light.light_energy = l[1]
		light.light_color = l[2]
		light.spot_range = 8.0
		light.spot_angle = 40.0
		light.shadow_enabled = true
		add_child(light)
		light.look_at_from_position(l[0], Vector3(0, 1.4, 0))
	var camera := Camera3D.new()
	add_child(camera)
	var filter := OS.get_cmdline_user_args()
	if filter.has("enemies"):
		await _enemies(camera)
		get_tree().quit()
		return
	for who: Array in CAST:
		if not filter.is_empty() and not filter.has(who[0]):
			continue
		var model := (load("res://assets/models/citizen_%s.glb" % who[1]) as PackedScene).instantiate() as Node3D
		add_child(model)
		MaterialLibrary.dress(model)
		var face := Face.give(model, load("res://assets/models/faces/%s.glb" % who[0]), who[3])
		face.mood = who[2]
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in node.mesh.get_surface_count():
				if node.mesh.surface_get_material(i).resource_name in ["linen", "cape"]:
					var cloth := node.get_active_material(i).duplicate() as BaseMaterial3D
					cloth.albedo_color *= who[4]
					node.set_surface_override_material(i, cloth)
		var pose: String = "sit" if who[1] == "woman_sit" else ("cower" if OS.has_environment("COWER") else "idle")
		(model.find_child("AnimationPlayer", true, false) as AnimationPlayer).play(pose)
		var drop := -0.47 if pose == "sit" else 0.0
		var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
		for shot: Array in [["face", Vector3(0.22, 1.74 + drop, -0.82), 1.70, 32.0], ["talk", Vector3(-0.30, 1.72 + drop, -0.70), 1.70, 32.0], ["body", Vector3(0.9, 1.45 + drop * 0.6, -2.9), 0.95, 40.0]]:
			camera.fov = shot[3]
			camera.look_at_from_position(shot[1], Vector3(0, shot[2] + drop, 0))
			face.gaze = shot[1]
			if shot[0] == "talk":
				face.say("Aber Marta war doch hier, oder nicht?", 2.4)
			await get_tree().create_timer(1.1).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://capture/p_%s_%s.png" % [who[0], shot[0]])
		print(who[0], " bones ", skeleton.get_bone_count())
		model.free()
	get_tree().quit()


func _enemies(camera: Camera3D) -> void:
	for who: Array in HUNTERS:
		var model := (load("res://assets/models/%s.glb" % who[0]) as PackedScene).instantiate() as Node3D
		add_child(model)
		MaterialLibrary.dress(model)
		var face := Face.give(model, load("res://assets/models/faces/%s.glb" % who[1]))
		face.mood = who[2]
		face.mood_strength = 0.9
		if who[0] == "bearer":
			face.light_up(Color(1.0, 0.62, 0.36), 0.5)
		(model.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("idle")
		var high := 1.78
		for shot: Array in [["face", Vector3(0.30, high, -1.0), high - 0.04, 34.0], ["side", Vector3(-0.85, high, -0.65), high - 0.06, 34.0], ["body", Vector3(0.9, 1.45, -3.0), 1.0, 42.0], ["back", Vector3(-1.3, 1.6, 2.8), 1.0, 42.0]]:
			camera.fov = shot[3]
			camera.look_at_from_position(shot[1], Vector3(0, shot[2], -0.05))
			face.gaze = shot[1]
			await get_tree().create_timer(0.7).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://capture/p_%s_%s.png" % [who[0], shot[0]])
		model.free()
