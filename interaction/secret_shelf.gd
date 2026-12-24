class_name SecretShelf
extends Node3D
## A bookcase that slides aside when its trigger (one odd book) is pulled.

@export var body: AnimatableBody3D
@export var trigger: Interactable
@export var slide := Vector3(1.6, 0.0, 0.0)


func _ready() -> void:
	trigger.interacted.connect(_on_pulled)


func _on_pulled(_actor: Node3D) -> void:
	trigger.enabled = false
	trigger.prompt = ""
	Sfx.play_at("lever", global_position + Vector3.UP, -8.0)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(0.5)
	tween.tween_callback(func() -> void: Sfx.play_at("stone_slide", global_position, 0.0, 0.0))
	tween.tween_property(body, "position", body.position + slide, 2.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func save_state() -> Variant:
	return not trigger.enabled


func load_state(state: Variant) -> void:
	if state:
		trigger.enabled = false
		body.position += slide
