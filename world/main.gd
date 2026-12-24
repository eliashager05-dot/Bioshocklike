extends Node
## Entry point: loads the level, spawns player and HUD.

const PLAYER := preload("res://player/player.tscn")
const LEVEL := "res://world/weather_station.scn"

var level: WeatherStation
var player: Player


func _ready() -> void:
	level = (load(LEVEL) as PackedScene).instantiate()
	add_child(level)
	player = PLAYER.instantiate()
	player.transform = level.spawn.global_transform
	add_child(player)
	add_child(Hud.new())
