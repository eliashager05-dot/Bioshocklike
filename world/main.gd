extends Node
## Entry point: loads a level (optionally from a save), owns player and HUD, and travels between levels.
## A level is any scene whose root has `spawn: Marker3D`. If it has adopt(player), that is called too.

const PLAYER := preload("res://player/player.tscn")
const FIRST_LEVEL := "res://world/weather_station.scn"

var level: Node3D
var _quality := Settings.quality
var player: Player


func _ready() -> void:
	var tree := get_tree()
	var data := {}
	if tree.has_meta("load_save"):
		tree.remove_meta("load_save")
		data = SaveGame.read()
	SaveGame.forget_request()
	if tree.has_meta("automation"):
		SaveGame.path = "user://test_save.json"  # Tests and captures never touch the player's own save.
	for argument in OS.get_cmdline_user_args():  # "-- --level=city" starts there, with a save file of its own.
		if argument.begins_with("--level=") and not tree.has_meta("automation"):
			tree.set_meta("start_level", "res://world/%s.scn" % argument.trim_prefix("--level="))
			SaveGame.path = "user://level_save.json"
	_enter(load(data.get("level", tree.get_meta("start_level", FIRST_LEVEL))), data)
	player = PLAYER.instantiate()
	player.transform = level.spawn.global_transform
	add_child(player)
	var hud := Hud.new()
	add_child(hud)
	Events.travel_requested.connect(_travel)
	Settings.changed.connect(_on_settings_changed)
	Events.game_finished.connect(_back_to_title)
	if not data.is_empty():  # Before the level meets the player: it looks at what they carry and remember.
		SaveGame.apply_player(player, data)
	_introduce()
	Fx.prewarm.call_deferred(player.view.camera)
	if data.is_empty() and not tree.has_meta("automation"):
		hud.show_start_menu()


func _enter(scene: PackedScene, data := {}) -> void:
	level = scene.instantiate()
	if not data.is_empty():
		SaveGame.apply_level(level, data)
	level.add_to_group("level")
	add_child(level)
	move_child(level, 0)
	Quality.apply(level, Settings.quality)


func _introduce() -> void:
	if level.has_method("adopt"):
		level.call("adopt", player)


## Fades out, swaps the level in the background and fades back in. Player and HUD stay alive.
func _travel(path: String) -> void:
	SaveGame.forget_request()
	player.controls_locked = true
	Events.fade_requested.emit(1.0, 0.9)
	ResourceLoader.load_threaded_request(path)
	await get_tree().create_timer(1.0).timeout
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	level.free()
	_enter(scene)
	player.teleport(level.spawn.global_transform)
	player.set_checkpoint(level.spawn.global_transform)
	_introduce()
	Fx.prewarm(player.view.camera)
	await get_tree().create_timer(0.5).timeout
	player.controls_locked = false
	Events.fade_requested.emit(0.0, 1.6)


func _back_to_title() -> void:
	if not get_tree().has_meta("automation"):
		get_tree().reload_current_scene()


func _on_settings_changed() -> void:
	if _quality != Settings.quality and is_instance_valid(level):
		_quality = Settings.quality
		Quality.apply(level, _quality)
