class_name Explosion
extends RefCounted
## Radial fire damage with falloff. Walls protect; props fly; volatile objects chain.


static func create(context: Node3D, position: Vector3, radius: float, amount: float, source: Node3D) -> void:
	Fx.explosion(position, radius)
	Sfx.play_at("explosion", position, 6.0, 0.08)
	Events.noise_made.emit(position, 45.0, source if source else context)
	var tree := context.get_tree()
	var player := tree.get_first_node_in_group("player") as Player
	if player:
		player.view.add_trauma(clampf(1.3 - player.global_position.distance_to(position) / (radius * 3.0), 0.0, 0.9))
	var space := context.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	query.shape = ball
	query.transform.origin = position
	# The world is asked separately: its many wall shapes would otherwise crowd out living targets.
	query.collision_mask = 2 | 4 | 64
	var hits := space.intersect_shape(query, 64)
	query.collision_mask = 1
	hits.append_array(space.intersect_shape(query, 256))
	var bodies: Array[Node3D] = []
	for hit in hits:
		if hit.collider is Node3D and hit.collider not in bodies:
			bodies.append(hit.collider)
	for body in bodies:
		if body == context or (Health.of(body) == null and Reactive.of(body) == null and not body is RigidBody3D):
			continue
		var center := body.global_position + (Vector3.UP if body is CharacterBody3D else Vector3.ZERO)
		var ray := PhysicsRayQueryParameters3D.create(position, center, 1)
		var block := space.intersect_ray(ray)
		if not block.is_empty() and block.collider != body:
			continue
		var distance := position.distance_to(center)
		var damage := Damage.new(amount * clampf(1.15 - distance / radius, 0.15, 1.0), Damage.Type.FIRE, source)
		damage.position = center
		damage.direction = (center - position + Vector3.UP * 0.4).normalized()
		damage.impulse = 60.0 * clampf(1.2 - distance / radius, 0.1, 1.0)
		damage.burn = 2.5
		damage.stun = 0.5
		damage.apply_to(body)
