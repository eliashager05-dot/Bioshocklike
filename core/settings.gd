extends Node
## Player preferences (autoload "Settings"), persisted in user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"

var mouse_sensitivity := 0.12  ## Degrees per pixel.
var pad_sensitivity := 150.0  ## Degrees per second at full deflection.
var invert_y := false
var fov := 78.0  ## Vertical-hold FOV in degrees.
var head_bob := 0.7  ## 0 disables head bob entirely.
var camera_shake := 1.0
var master_volume := 0.8
var music_volume := 1.0
var ambience_volume := 1.0
var effects_volume := 1.0
var voice_volume := 1.0
var difficulty := 1  ## Index into LEVELS.
var quality := 2  ## 0 low, 1 medium, 2 high; see Quality.
var fullscreen := false

const LEVELS: Array[DifficultyData] = [preload("res://data/difficulty/easy.tres"), preload("res://data/difficulty/normal.tres"),
		preload("res://data/difficulty/hard.tres")]
const BUSES := {"Music": "music_volume", "Ambience": "ambience_volume", "SFX": "effects_volume", "Voices": "voice_volume"}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in _keys():
			set(key, file.get_value("settings", key, get(key)))
	apply()


## The factors of the chosen difficulty.
func rules() -> DifficultyData:
	return LEVELS[clampi(difficulty, 0, LEVELS.size() - 1)]


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	for bus: String in BUSES:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(get(BUSES[bus]), 0.0001)))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		if fullscreen and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not fullscreen and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	changed.emit()


func save() -> void:
	var file := ConfigFile.new()
	for key in _keys():
		file.set_value("settings", key, get(key))
	file.save(PATH)


func _keys() -> PackedStringArray:
	return ["mouse_sensitivity", "pad_sensitivity", "invert_y", "fov", "head_bob",
		"camera_shake", "master_volume", "music_volume", "ambience_volume", "effects_volume", "voice_volume", "difficulty", "quality", "fullscreen"]
