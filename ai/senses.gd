class_name Senses
extends Node
## Sight and hearing of one enemy. Awareness builds up over time, so brief glimpses are survivable.

signal spotted
signal heard(position: Vector3)

var enemy: Enemy
var awareness := 0.0
var sees_target := false
var last_known := Vector3.ZERO
var unseen_for := 99.0


func _ready() -> void:
	Events.noise_made.connect(_on_noise)


func _physics_process(delta: float) -> void:
	if enemy.health.is_dead() or enemy.dormant:
		return
	var target := enemy.target
	sees_target = target != null and not target.is_dead() and _can_see(target)
	if sees_target:
		var data := enemy.data
		var closeness := 1.0 - clampf(enemy.global_position.distance_to(target.global_position) / data.sight_range, 0.0, 1.0)
		var rate := lerpf(1.0, 6.0, closeness * closeness) / data.time_to_notice
		if target is Player and target.is_crouching:
			rate *= 0.45
		if target is Player and target.view.lamp.visible:
			rate *= 1.6
		var before := awareness
		awareness = minf(awareness + rate * delta, 1.0)
		if awareness >= 1.0:
			last_known = target.global_position
			unseen_for = 0.0
			if before < 1.0:
				spotted.emit()
	else:
		unseen_for += delta
		if not enemy.is_hunting():
			awareness = maxf(awareness - delta * 0.35, 0.0)


func alert(position: Vector3) -> void:
	last_known = position
	unseen_for = 0.0
	awareness = 1.0


func _can_see(target: CharacterBody3D) -> bool:
	var data := enemy.data
	var eyes: Vector3 = enemy.global_position + Vector3.UP * enemy.eye_height()
	var head: Vector3 = target.global_position + Vector3.UP * target.eye_height()
	var to: Vector3 = head - eyes
	if to.length() > data.sight_range:
		return false
	if target is Enemy:
		return enemy.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, head, 1)).is_empty()
	if to.length() > data.close_sense:
		var limit := data.sight_angle * (1.5 if enemy.is_hunting() else 1.0)
		if rad_to_deg((-enemy.global_basis.z).angle_to(Vector3(to.x, to.y * 0.4, to.z))) > limit:
			return false
	var space := enemy.get_world_3d().direct_space_state
	for point: Vector3 in [head, target.global_position + Vector3.UP * target.eye_height() * 0.55]:
		var query := PhysicsRayQueryParameters3D.create(eyes, point, 1)
		if space.intersect_ray(query).is_empty():
			return true
	return false


func _on_noise(position: Vector3, loudness: float, source: Node3D) -> void:
	if source == enemy or source is Enemy or enemy.dormant or enemy.health.is_dead():
		return
	var distance := enemy.global_position.distance_to(position)
	var reach := loudness * enemy.data.hearing
	if distance > reach:
		return
	# Walls swallow most of a sound.
	var query := PhysicsRayQueryParameters3D.create(enemy.global_position + Vector3.UP * 1.7, position + Vector3.UP * 1.2, 1)
	if not enemy.get_world_3d().direct_space_state.intersect_ray(query).is_empty() and distance > reach * 0.45:
		return
	heard.emit(position)
