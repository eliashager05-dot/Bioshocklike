class_name Spinner
extends Node3D
## Turns around an axis while its circuit is on (or always, without one). Speeds up slowly.

@export var circuit: PowerCircuit
@export var axis := Vector3.UP
@export var speed := 0.4  ## Radians per second.

var _now := 0.0


func _process(delta: float) -> void:
	_now = move_toward(_now, speed if circuit == null or circuit.energized else 0.0, absf(speed) * delta * 0.4)
	rotate_object_local(axis, _now * delta)
