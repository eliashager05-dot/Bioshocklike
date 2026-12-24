class_name GantryBridge
extends Node3D
## Raised access bridge to the rocket hatch. Lowers when its circuit is energized.

@export var deck: AnimatableBody3D
@export var gate: CollisionShape3D  ## Closes the gap in the railing while the bridge is up.
@export var hatch: Interactable
@export var circuit: PowerCircuit
@export var raised_angle := 58.0
@export var duration := 7.0
@export_file("*.scn") var destination := "res://world/ascent.scn"


func _ready() -> void:
	circuit.energized_changed.connect(_lower)
	hatch.interacted.connect(func(_actor: Node3D) -> void:
		hatch.enabled = false
		Sfx.play_at("blast_door", global_position, -6.0)
		Events.travel_requested.emit(destination))
	if circuit.energized:
		deck.rotation.x = 0.0
		gate.disabled = true
	else:
		deck.rotation.x = deg_to_rad(raised_angle)


func _lower(_on: bool) -> void:
	Sfx.play_at("blast_door", global_position + Vector3.UP, 2.0, 0.0)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(deck, "rotation:x", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		gate.disabled = true
		Sfx.play_at("land", global_position, 4.0))
