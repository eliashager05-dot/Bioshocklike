class_name CircuitGate
extends Node3D
## Double gate that opens once every circuit in `needs` is on. One lamp per circuit shows what is missing.

@export var wings: Array[AnimatableBody3D] = []
@export var needs: Array[PowerCircuit] = []
@export var lamps: Array[Light3D] = []
@export var slide := 2.3

var is_open := false


func _ready() -> void:
	for i in needs.size():
		needs[i].energized_changed.connect(_on_changed.bind(i))
		_light(i)
	is_open = needs.all(func(c: PowerCircuit) -> bool: return c.energized)
	if is_open:
		for i in wings.size():
			wings[i].position.x += slide * (-1.0 if i == 0 else 1.0)


func _light(index: int) -> void:
	lamps[index].light_color = Color(0.3, 1.0, 0.45) if needs[index].energized else Color(1.0, 0.2, 0.08)


func _on_changed(_on: bool, index: int) -> void:
	_light(index)
	Sfx.play_at("breaker", lamps[index].global_position, 0.0)
	if is_open or not needs.all(func(c: PowerCircuit) -> bool: return c.energized):
		return
	is_open = true
	Sfx.play_at("blast_door", global_position + Vector3.UP * 2.0, 2.0)
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in wings.size():
		tween.tween_property(wings[i], "position:x", wings[i].position.x + slide * (-1.0 if i == 0 else 1.0), 3.2).set_delay(1.0) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
