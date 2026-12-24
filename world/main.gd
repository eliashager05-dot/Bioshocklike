extends Node
## Entry point: loads the level (optionally with a save), spawns player and HUD, shows the start menu.

const PLAYER := preload("res://player/player.tscn")
const LEVEL := "res://world/weather_station.scn"

var level: WeatherStation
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
	level = (load(LEVEL) as PackedScene).instantiate()
	if not data.is_empty():
		SaveGame.apply_level(level, data)
	level.add_to_group("level")
	add_child(level)
	player = PLAYER.instantiate()
	player.transform = level.spawn.global_transform
	add_child(player)
	var hud := Hud.new()
	add_child(hud)
	if not data.is_empty():
		SaveGame.apply_player(player, data)
	elif not tree.has_meta("automation"):
		hud.show_start_menu()
