class_name MemoryTree
extends Node3D
## The great tree in the palm house. It blooms for anybody who misses something, so it blooms for the player.

@export var lights: Array[Light3D] = []
@export var blossoms: MeshInstance3D
@export var petals: GPUParticles3D
@export var reach := 9.0

var bloom := 0.0

var _material: StandardMaterial3D
var _spoken := false


func _ready() -> void:
	_material = blossoms.get_surface_override_material(0).duplicate()
	blossoms.set_surface_override_material(0, _material)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	var near := player != null and player.global_position.distance_to(global_position) < reach
	bloom = move_toward(bloom, 1.0 if near else 0.0, delta * 0.35)
	var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.0013)
	_material.emission_energy_multiplier = lerpf(0.15, 3.2, bloom) * pulse
	for light in lights:
		light.light_energy = lerpf(0.25, 2.6, bloom) * pulse
	petals.emitting = bloom > 0.4
	if near and not _spoken and bloom > 0.8:
		_spoken = true
		Sfx.play_at("vessel_open", global_position + Vector3.UP * 3.0, -6.0)
		Events.subtitle_requested.emit("FLÜSTERN", "Elian. Elian. Elian.", 4.0)
