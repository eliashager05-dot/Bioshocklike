class_name TelekinesisAbility
extends Ability
## "Stoß und Zug", the power Elian was born with. First cast pulls a loose object or an enemy into the air, second cast
## hurls it. Holding is free, throwing costs. Iron that nobody holds on to comes off: armour plates, ceiling anchors.

@export var reach := 15.0
@export var hold_distance := 2.4
@export var enemy_distance := 4.2
@export var throw_speed := 21.0
@export var grab_degrees := 9.0

var held: RigidBody3D
var victim: Enemy

var _halo: Node3D


func current_cost() -> float:
	return cost if is_instance_valid(held) or is_instance_valid(victim) else 0.0


func execute(caster: Player, hand: Vector3) -> bool:
	if is_instance_valid(victim):
		var enemy := victim
		_let_go((_crosshair(caster, 22.0, enemy) - enemy.global_position - Vector3.UP).normalized() * throw_speed * 0.8 + Vector3.UP * 2.0)
		Sfx.play_at("push", hand, 0.0)
		return true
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
	if target is Tearable:
		var piece := target as Tearable
		if not piece.loose:
			Sfx.play_ui("cast_empty", -10.0)
			Events.notice_requested.emit(piece.held_notice)
			return false
		caster.view.add_trauma(0.4)
		target = piece.come_off()
		if target == null:
			Sfx.play_at("pull", hand, 0.0)
			return true
	elif target is Enemy:
		victim = target as Enemy
		victim.lift(caster)
		_attach_halo(victim, Vector3.UP * 1.2)
		Sfx.play_at("pull", victim.global_position, 0.0)
		return true
	if target == null:
		Sfx.play_ui("cast_empty", -10.0)
		return false
	held = target as RigidBody3D
	held.sleeping = false
	held.angular_damp = 4.0
	held.add_collision_exception_with(caster)
	_attach_halo(held, Vector3.ZERO)
	Sfx.play_at("pull", held.global_position, 0.0)
	return true


func update(caster: Player, _hand: Vector3, _delta: float) -> void:
	if victim != null:
		var here := caster.view.camera.global_position + caster.view.forward() * enemy_distance + Vector3.DOWN * 0.9
		if not is_instance_valid(victim) or not victim.hold_at(here):
			_let_go(Vector3.ZERO)
		return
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
	_let_go(Vector3.ZERO)


func _attach_halo(to: Node3D, at: Vector3) -> void:
	_halo = Fx.halo()
	to.add_child(_halo)
	_halo.position = at


func _let_go(push: Vector3) -> void:
	if is_instance_valid(victim):
		victim.let_go(push)
		if is_instance_valid(_halo):
			_halo.queue_free()
	victim = null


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
func _crosshair(caster: Player, distance: float, ignore: CollisionObject3D, extra := 0) -> Vector3:
	var from := caster.view.camera.global_position
	var to := from + caster.view.forward() * distance
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | extra, [caster.get_rid(), ignore.get_rid()])
	query.collide_with_areas = extra != 0
	var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
	return to if hit.is_empty() else hit.position


## Whatever is closest to the crosshair with a clear line of sight: loose objects, torn iron or somebody light enough.
func _find(caster: Player) -> Node3D:
	var best: Node3D = null
	var best_angle := deg_to_rad(grab_degrees)
	for body: RigidBody3D in caster.get_tree().get_nodes_in_group("carryable"):
		var angle := _angle(caster, body.global_position)
		if not body.freeze and angle < best_angle and _in_sight(caster, body.global_position, body):
			best = body
			best_angle = angle
	for piece: Tearable in caster.get_tree().get_nodes_in_group("tearable"):
		var angle := _angle(caster, piece.global_position)
		if angle < best_angle and piece.is_visible_in_tree() and _in_sight(caster, piece.global_position, null):
			best = piece
			best_angle = angle
	for enemy: Enemy in caster.get_tree().get_nodes_in_group("enemies"):
		var chest := enemy.global_position + Vector3.UP * 1.2
		var angle := _angle(caster, chest)
		if angle < best_angle and enemy.can_be_lifted() and _in_sight(caster, chest, null):
			best = enemy
			best_angle = angle
	return best


func _angle(caster: Player, point: Vector3) -> float:
	var to := point - caster.view.camera.global_position
	return INF if to.length() > reach else caster.view.forward().angle_to(to)


func _in_sight(caster: Player, point: Vector3, wanted: Object) -> bool:
	var from := caster.view.camera.global_position
	# Iron on a wall touches it, so the ray stops a little earlier.
	var to := point if wanted else point + (from - point).normalized() * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | (4 if wanted else 0), [caster.get_rid()])
	var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == wanted
