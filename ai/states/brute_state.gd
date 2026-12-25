class_name BruteState
extends EnemyState
## The heavy one: walks straight ahead, slams when close, charges when the way is long and clear.

var _next_charge := 0.0


func enter() -> void:
	enemy.set_mood(1.0)
	_next_charge = randf_range(0.7, 2.4) * Settings.rules().enemy_pause


func tick(delta: float) -> StringName:
	var target := enemy.target
	if target == null or target.is_dead():
		return &"patrol"
	var senses := enemy.senses
	if senses.unseen_for > enemy.data.memory:
		return &"investigate"
	var goal: Vector3 = target.global_position if senses.unseen_for < 1.5 else senses.last_known
	var distance := enemy.global_position.distance_to(goal)
	if senses.sees_target and enemy.attack_ready():
		if distance < enemy.data.reach:
			return &"attack"
		if enemy.data.projectile and time > _next_charge * 0.6 and distance > enemy.data.reach + 2.0 and randf() < 0.55:
			return &"swarm"
		if time > _next_charge and distance > enemy.data.reach + 1.0 and distance < 22.0 and _clear(goal):
			return &"charge"
	if distance > enemy.data.reach * 0.7:
		enemy.walk_to(goal, enemy.data.run_speed, delta)
	else:
		enemy.stop(delta)
		enemy.face(goal, delta)
		enemy.animate("idle")
	return &""


## A charge needs level ground and no wall in between.
func _clear(goal: Vector3) -> bool:
	if absf(goal.y - enemy.global_position.y) > 0.8:
		return false
	var query := PhysicsRayQueryParameters3D.create(enemy.global_position + Vector3.UP * 0.8, goal + Vector3.UP * 0.8, 1)
	return enemy.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
