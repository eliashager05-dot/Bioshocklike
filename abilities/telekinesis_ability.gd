class_name TelekinesisAbility
extends Ability
## First cast pulls a loose object into the air, second cast hurls it. Holding is free, throwing costs.

@export var reach := 15.0
@export var hold_distance := 2.4
@export var throw_speed := 21.0
@export var grab_degrees := 9.0

var held: RigidBody3D

var _halo: Node3D


func current_cost() -> float:
	return cost if is_instance_valid(held) else 0.0


func execute(caster: Player, hand: Vector3) -> bool:
	if is_instance_valid(held):
		var body := held
		_release(caster)
		var way := _crosshair(caster, 22.0, body, Hitbox.LAYER | 64) - body.global_position
		# Aim at what the crosshair covers and compensate the drop on the way there.
		body.linear_velocity = way.normalized() * throw_speed + Vector3.UP * 4.9 * way.length() / throw_speed
		if body is Carryable:
			(body as Carryable).thrown_by = caster
		Sfx.play_at("push", hand, 0.0)
		return true
	var target := _find(caster)
	if target == null:
		Sfx.play_ui("cast_empty", -10.0)
		return false
	held = target
	held.sleeping = false
	held.angular_damp = 4.0
	held.add_collision_exception_with(caster)
	_halo = Fx.halo()
	held.add_child(_halo)
	Sfx.play_at("pull", held.global_position, 0.0)
	return true


func update(caster: Player, _hand: Vector3, _delta: float) -> void:
	if held == null:
		return
	if not is_instance_valid(held) or held.freeze:
		held = null
		return
	var goal := _crosshair(caster, hold_distance, held)
	goal -= caster.view.forward() * (0.3 if goal.distance_to(caster.view.camera.global_position) < hold_distance - 0.01 else 0.0)
	var offset := goal - held.global_position
	if offset.length() > reach + 3.0:
		_release(caster)
		return
	held.linear_velocity = (offset * 8.0).limit_length(16.0)


func cancel(caster: Player) -> void:
	if is_instance_valid(held):
		_release(caster)
	held = null


func _release(caster: Player) -> void:
	var body := held
	held = null
	body.angular_damp = 0.0
	if is_instance_valid(_halo):
		_halo.queue_free()
	caster.get_tree().create_timer(0.4, false).timeout.connect(func() -> void:
		if is_instance_valid(body) and is_instance_valid(caster) and body != held:
			body.remove_collision_exception_with(caster))


## First solid point under the crosshair within `distance`, or the point at that distance.
func _crosshair(caster: Player, distance: float, ignore: RigidBody3D, extra := 0) -> Vector3:
	var from := caster.view.camera.global_position
	var to := from + caster.view.forward() * distance
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | extra, [caster.get_rid(), ignore.get_rid()])
	query.collide_with_areas = extra != 0
	var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
	return to if hit.is_empty() else hit.position


## Closest loose object to the crosshair with a clear line of sight.
func _find(caster: Player) -> RigidBody3D:
	var from := caster.view.camera.global_position
	var best: RigidBody3D = null
	var best_angle := deg_to_rad(grab_degrees)
	for body: RigidBody3D in caster.get_tree().get_nodes_in_group("carryable"):
		var to := body.global_position - from
		var angle := caster.view.forward().angle_to(to)
		if body.freeze or to.length() > reach or angle > best_angle:
			continue
		var query := PhysicsRayQueryParameters3D.create(from, body.global_position, 1 | 4, [caster.get_rid()])
		var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider == body:
			best = body
			best_angle = angle
	return best
