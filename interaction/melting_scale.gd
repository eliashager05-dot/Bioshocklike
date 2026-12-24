class_name MeltingScale
extends Node3D
## Workshop: opens the upgrade window (Hud listens to Events.workshop_opened).

@export var interactable: Interactable
@export var beam: Node3D

var _time := 0.0


func _ready() -> void:
	interactable.interacted.connect(func(_actor: Node3D) -> void:
		Sfx.play_at("melt", global_position + Vector3.UP, -4.0)
		Events.workshop_opened.emit())


func _process(delta: float) -> void:
	_time += delta
	beam.rotation.z = 0.12 * sin(_time * 0.9)
