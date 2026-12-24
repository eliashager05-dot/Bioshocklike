extends Node
## Fire-and-forget sounds (autoload "Sfx"). Sounds live in res://assets/audio as <name>.res or
## numbered variants <name>_0.res, <name>_1.res ... which are picked at random.

const DIR := "res://assets/audio/"
const MIX: SoundMix = preload("res://data/sound_mix.tres")

var _banks: Dictionary[String, Array] = {}
var _last: Dictionary[String, int] = {}


func get_stream(sound: String) -> AudioStream:
	if not _banks.has(sound):
		var bank: Array[AudioStream] = []
		if ResourceLoader.exists(DIR + sound + ".res"):
			bank.append(load(DIR + sound + ".res"))
		var i := 0
		while ResourceLoader.exists("%s%s_%d.res" % [DIR, sound, i]):
			bank.append(load("%s%s_%d.res" % [DIR, sound, i]))
			i += 1
		if bank.is_empty():
			push_warning("Unknown sound: " + sound)
		_banks[sound] = bank
	var streams: Array = _banks[sound]
	if streams.is_empty():
		return null
	var pick := randi() % streams.size()
	if streams.size() > 1 and pick == _last.get(sound, -1):
		pick = (pick + 1) % streams.size()
	_last[sound] = pick
	return streams[pick]


## Speech has a volume slider of its own.
static func bus_of(sound: String) -> StringName:
	return &"Voices" if "voice" in sound else &"SFX"


func play_at(sound: String, position: Vector3, volume_db := 0.0, pitch_spread := 0.06) -> void:
	var stream := get_stream(sound)
	var scene := get_tree().current_scene
	if stream == null or scene == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db + MIX.offset(sound)
	player.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	player.unit_size = 6.0
	player.max_distance = 80.0
	player.area_mask = 16  # "zones" layer: picks up room reverb.
	player.bus = bus_of(sound)
	scene.add_child(player)
	player.global_position = position
	player.finished.connect(player.queue_free)
	player.play()


func play_ui(sound: String, volume_db := 0.0) -> void:
	var stream := get_stream(sound)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db + MIX.offset(sound)
	player.bus = bus_of(sound)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
