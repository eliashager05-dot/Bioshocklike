extends Node
## Walks up to every resident with lines, says hello and takes a picture, to user://capture/r_*.png.
## Run: godot --path . res://tests/capture_people.tscn -- ascent|city|crown

var main: Node
var player: Player


func _ready() -> void:
	get_tree().set_meta("automation", true)
	var area: String = OS.get_cmdline_user_args()[0]
	get_tree().set_meta("start_level", "res://world/%s.scn" % area)
	DirAccess.make_dir_recursive_absolute("user://capture")
	AudioServer.set_bus_mute(0, true)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	player = main.player
	if player.is_seated():
		player.stand(Vector3(6, 0.1, 0))
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for ui in main.find_children("*", "CanvasLayer", true, false):
		ui.visible = false
	var camera := Camera3D.new()
	camera.fov = 34.0
	add_child(camera)
	camera.make_current()
	match area:
		"ascent":
			main.level.silo.visible = false
			main.level.call("_break_through")
			main.level.set("_clock", Ascent.GLIDE_SECONDS - 1.0)
			await get_tree().create_timer(6.0).timeout
		"crown":
			main.level.marenholt.visible = true
			main.level.marenholt.process_mode = Node.PROCESS_MODE_INHERIT
	for who: Citizen in main.level.find_children("*", "Citizen", true, false):
		if who.lines.is_empty() and who.face == null:
			continue
		var ahead := -who.global_basis.z
		var eyes := 1.25 if who.pose == "sit" else 1.72
		player.global_position = who.global_position + ahead * 1.6 + Vector3.UP * (eyes - player.eye_height())
		await get_tree().create_timer(0.7).timeout
		ahead = -who.global_basis.z
		who.interactable.interact(player)
		await get_tree().create_timer(0.5).timeout
		var at := who.global_position + Vector3.UP * (eyes - 0.12)
		camera.look_at_from_position(at + ahead * 1.45 + who.global_basis.x * 0.35 + Vector3.UP * 0.1, at)
		await get_tree().create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://capture/r_%s_%s.png" % [area, who.name])
		print("r_%s_%s" % [area, who.name])
	get_tree().quit()
