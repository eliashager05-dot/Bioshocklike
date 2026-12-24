class_name PowerCircuit
extends Node
## Shared on/off state for everything wired together. Consumers listen to `energized_changed`.

signal energized_changed(on: bool)

@export var energized := false


func energize() -> void:
	if not energized:
		energized = true
		energized_changed.emit(true)


func save_state() -> Variant:
	return energized


func load_state(state: Variant) -> void:
	energized = state
