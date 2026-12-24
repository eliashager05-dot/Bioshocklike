class_name BreakerLever
extends Node3D
## One-shot main breaker. Holding the key throws the lever and energizes the circuit.

@export var handle: Node3D
@export var interactable: Interactable
@export var circuit: PowerCircuit
@export var thrown_angle := 110.0


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	if circuit.energized:
		interactable.enabled = false
		interactable.prompt = "Hauptschalter: EIN"
		handle.rotation.x += deg_to_rad(thrown_angle)


func _on_interacted(actor: Node3D) -> void:
	interactable.enabled = false
	interactable.prompt = "Hauptschalter: EIN"
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(handle, "rotation:x", handle.rotation.x + deg_to_rad(thrown_angle), 0.45)
	tween.tween_callback(func() -> void:
		Sfx.play_at("lever", global_position, 2.0)
		if actor is Player:
			(actor as Player).view.add_trauma(0.45)
		circuit.energize())
