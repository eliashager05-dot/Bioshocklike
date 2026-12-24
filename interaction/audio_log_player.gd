class_name AudioLogPlayer
extends Node3D
## A wire recorder in the world. Plays from its position; walking away is allowed.

@export var interactable: Interactable
@export var log_data: AudioLogData
@export var speaker_out: AudioStreamPlayer3D
@export var reels: Array[Node3D] = []

var playing := false
var _run := 0


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	interactable.prompt = "Abspielen: " + log_data.title
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	for reel in reels:
		reel.rotate_object_local(Vector3.UP, delta * 2.4)


func _on_interacted(_actor: Node3D) -> void:
	Sfx.play_at("switch", global_position, -4.0)
	if playing:
		_stop()
	else:
		_play()


func _play() -> void:
	playing = true
	_run += 1
	var run := _run
	set_physics_process(true)
	interactable.prompt = "Aufnahme anhalten"
	speaker_out.stream = log_data.voice if log_data.voice else Sfx.get_stream("tape")
	speaker_out.play()
	await get_tree().create_timer(0.8, false).timeout
	for line in log_data.lines():
		if run != _run or not is_inside_tree():
			return
		var seconds := maxf(2.0, line.length() * log_data.seconds_per_character)
		Events.subtitle_requested.emit(log_data.speaker, line, seconds)
		await get_tree().create_timer(seconds + 0.25, false).timeout
	if run == _run:
		_stop()


func _stop() -> void:
	_run += 1
	playing = false
	set_physics_process(false)
	speaker_out.stop()
	Events.subtitle_requested.emit("", "", 0.0)
	interactable.prompt = "Abspielen: " + log_data.title
