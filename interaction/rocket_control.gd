class_name RocketControl
extends Node3D
## One control in the rocket cabin: a handle that moves once, a lamp that turns green.

signal used

@export var handle: Node3D
@export var interactable: Interactable
@export var lamp: Light3D
@export var travel := Vector3.ZERO  ## Rotation of the handle in degrees.
@export var sound := "switch"
@export var done_prompt := ""

var done := false

var _attention := false


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)


func call_attention() -> void:
	_attention = true


func _process(_delta: float) -> void:
	if lamp:
		if done:
			lamp.light_color = Color(0.3, 1.0, 0.45)
			lamp.light_energy = 0.25
		elif interactable.enabled:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.012 if _attention else 0.004))
			lamp.light_energy = pulse * (1.6 if _attention else 0.4)
		else:
			lamp.light_energy = 0.0


func _on_interacted(_actor: Node3D) -> void:
	done = true
	_attention = false
	interactable.enabled = false
	interactable.prompt = done_prompt
	Sfx.play_at(sound, global_position, 0.0)
	create_tween().tween_property(handle, "rotation_degrees", handle.rotation_degrees + travel, 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	used.emit()
