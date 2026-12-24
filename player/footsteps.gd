class_name Footsteps
extends Node
## Distance-based footsteps. The surface comes from the "surface" meta of the floor collider.

@export var player: Player
@export var stride := 1.55

var _travelled := 0.0


func _ready() -> void:
	player.landed.connect(_on_landed)
	player.jumped.connect(func() -> void: _play("step", -10.0))


func _physics_process(delta: float) -> void:
	var speed := player.ground_speed()
	if not player.grounded or speed < 0.4:
		_travelled = minf(_travelled, stride * 0.6)
		return
	_travelled += speed * delta
	var length := stride * (1.35 if player.is_sprinting else (0.75 if player.is_crouching else 1.0))
	if _travelled >= length:
		_travelled = 0.0
		_play("step", -20.0 if player.is_crouching else (-5.0 if player.is_sprinting else -10.0))
		if not player.is_crouching:
			Events.noise_made.emit(player.global_position, 11.0 if player.is_sprinting else 4.5, player)


func surface_below() -> String:
	var from := player.global_position + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, 1 | 4)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "stone"
	return (hit.collider as Node).get_meta("surface", "stone")


func _on_landed(fall_height: float) -> void:
	if fall_height > 0.25:
		_play("step", -4.0)
		if fall_height > 0.8:
			Sfx.play_at("land", player.global_position, -8.0)


func _play(kind: String, volume_db: float) -> void:
	Sfx.play_at("%s_%s" % [kind, surface_below()], player.global_position, volume_db, 0.1)
