class_name PoweredSpinner
extends Node3D
## Rotates its children nodes once the circuit is live, spinning up slowly.

@export var circuit: PowerCircuit
@export var axis := Vector3.UP
@export var degrees_per_second := 20.0
@export var spin_up := 5.0
@export var loop: AudioStreamPlayer3D

var _speed := 0.0


func _ready() -> void:
	set_physics_process(circuit.energized)
	if circuit.energized and loop:
		loop.autoplay = true
		loop.ready.connect(loop.play)
	circuit.energized_changed.connect(func(_on: bool) -> void:
		set_physics_process(true)
		if loop:
			var target := loop.volume_db
			loop.volume_db = -50.0
			loop.play()
			create_tween().tween_property(loop, "volume_db", target, spin_up))


func _physics_process(delta: float) -> void:
	_speed = move_toward(_speed, degrees_per_second, absf(degrees_per_second) / spin_up * delta)
	rotate_object_local(axis.normalized(), deg_to_rad(_speed) * delta)
