extends Node
## Renders the running game with HUD, document reader and every menu into user://capture. "-- menus": only the menus.
## Run: godot --path . res://tests/capture_ui.tscn


func _ready() -> void:
	get_tree().set_meta("automation", true)
	SaveGame.path = "user://capture_save.json"  # Never the player's own files.
	Settings.path = "user://capture_settings.cfg"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var main := (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().create_timer(3.5).timeout
	var player := main.get("player") as Player
	if "menus" not in OS.get_cmdline_user_args():
		await _overlay(player)
	Events.document_opened.emit(load("res://data/documents/hidden_letter.tres"))
	await _shot("22_document")
	for hud in main.get_children():
		if hud is Hud:
			hud._close_reader()
			hud._set_menu(true)
	await _shot("23_menu")
	var hud := main.get_children().filter(func(n: Node) -> bool: return n is Hud)[0] as Hud
	hud._open_options()
	await _shot("24_options")
	hud._leave_options()
	hud._set_menu(false)
	for weapon: String in ["revolver", "shotgun", "flare_gun"]:
		player.weapons.give(load("res://data/weapons/%s.tres" % weapon), 6)
	for file in ResourceLoader.list_directory("res://data/abilities"):
		player.abilities.learn(load("res://data/abilities/" + file))
	player.progress.gain(12)
	hud._toggle_satchel()
	await _shot("25_satchel")
	hud._toggle_satchel()
	Events.workshop_opened.emit()
	await _shot("26_workshop")
	hud._leave_workshop()
	Events.choice_requested.emit("CORVIN", "Er kniet. Das Eisen um seine Schultern ist nur noch Eisen. Was tust du mit dem, was von ihm übrig ist?", PackedStringArray(["Verschonen", "Seine Facette nehmen"]), func(_i: int) -> void: pass)
	await _shot("27_choice")
	hud._show_window(hud.get("_choice"), false)
	hud.show_start_menu()
	await _shot("28_start")
	get_tree().quit()


func _overlay(player: Player) -> void:
	player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(6.8, 0.05, 3.0)))
	player.view.pitch = -0.2
	player.view.lamp.visible = true
	await _shot("20_hud_lamp")
	Events.subtitle_requested.emit("BRUNO", "Heb nie etwas, ohne es anzufassen.", 9.0)
	player.view.yaw = 0.6
	await _shot("21_subtitle")


func _shot(shot_name: String) -> void:
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % shot_name)
