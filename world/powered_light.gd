class_name PoweredLight
extends Node3D
## Lamp driven by a PowerCircuit, with a stuttering start-up like an old filament grid.

@export var circuit: PowerCircuit
@export var light: Light3D
@export var bulb: MeshInstance3D
@export var delay := 0.0
@export var energy := 2.0
@export var unstable := false  ## Keeps flickering occasionally once lit.

var _level := 0.0
var _material: StandardMaterial3D


func _ready() -> void:
	if bulb:
		_material = bulb.get_surface_override_material(0).duplicate()
		bulb.set_surface_override_material(0, _material)
	_set_level(1.0 if circuit.energized else 0.0)
	circuit.energized_changed.connect(_on_energized)


func _on_energized(_on: bool) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	for i in 3:
		tween.tween_callback(func() -> void:
			if i == 0:
				Sfx.play_at("lamp_on", global_position, -12.0, 0.15))
		tween.tween_method(_set_level, 0.0, randf_range(0.3, 0.9), 0.04)
		tween.tween_method(_set_level, 0.5, 0.05, randf_range(0.05, 0.16))
	tween.tween_method(_set_level, 0.1, 1.0, 0.7).set_ease(Tween.EASE_OUT)
	if unstable:
		tween.tween_callback(_flicker_later)


func _flicker_later() -> void:
	var tween := create_tween()
	tween.tween_interval(randf_range(1.5, 7.0))
	for i in randi_range(1, 4):
		tween.tween_callback(_set_level.bind(randf_range(0.1, 0.6)))
		tween.tween_interval(randf_range(0.03, 0.09))
		tween.tween_callback(_set_level.bind(1.0))
		tween.tween_interval(randf_range(0.03, 0.12))
	tween.tween_callback(_flicker_later)


func _set_level(level: float) -> void:
	_level = level
	light.light_energy = energy * level
	light.visible = level > 0.01
	if _material:
		_material.emission_energy_multiplier = 5.0 * level
