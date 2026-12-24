extends Node
## Renders the running game with HUD, document reader and menu into user://capture.
## Run: godot --path . res://tests/capture_ui.tscn


func _ready() -> void:
	get_tree().set_meta("automation", true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var main := (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().create_timer(3.5).timeout
	var player := main.get("player") as Player
	player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(6.8, 0.05, 3.0)))
	player.view.pitch = -0.2
	player.view.lamp.visible = true
	await _shot("20_hud_lamp")
	Events.subtitle_requested.emit("ANTON REUSS", "Dritte Nacht. Marenholt sagt, es sei der Wind.", 9.0)
	player.view.yaw = 0.6
	await _shot("21_subtitle")
	Events.document_opened.emit(load("res://data/documents/hidden_letter.tres"))
	await _shot("22_document")
	for hud in main.get_children():
		if hud is Hud:
			hud._close_reader()
			hud._set_menu(true)
	await _shot("23_menu")
	get_tree().quit()


func _shot(shot_name: String) -> void:
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % shot_name)
