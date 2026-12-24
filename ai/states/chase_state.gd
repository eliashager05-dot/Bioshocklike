class_name ChaseState
extends EnemyState
## Closes in on the target. Only one enemy strikes at a time; the others circle and wait.

var _side := 1.0
var _swap := 0.0


func enter() -> void:
	enemy.set_mood(1.0)
	_side = 1.0 if randf() < 0.5 else -1.0


func tick(delta: float) -> StringName:
	var senses := enemy.senses
	if enemy.target == null or enemy.target.is_dead():
		return &"patrol"
	if senses.unseen_for > enemy.data.memory:
		return &"investigate"
	# For a moment after losing sight, an enemy still guesses where the target ran.
	var goal := enemy.target.global_position if senses.unseen_for < 0.8 else senses.last_known
	var distance := enemy.global_position.distance_to(goal)
	if senses.unseen_for > 1.0 and distance < 1.2:
		return &"investigate"

	if enemy.may_attack():
		if senses.sees_target and distance < enemy.data.reach * 0.92 and enemy.attack_ready():
			return &"attack"
		if distance > enemy.data.reach * 0.8:
			enemy.walk_to(goal, enemy.data.run_speed if distance > 3.2 else enemy.data.search_speed * 1.25, delta)
		else:
			enemy.stop(delta)
			enemy.face(goal, delta)
			enemy.animate("idle")
		return &""

	_swap -= delta
	if _swap <= 0.0:
		_swap = randf_range(1.5, 3.5)
		_side = -_side
	var out := enemy.global_position - goal
	out.y = 0.0
	var spot := goal + out.normalized().rotated(Vector3.UP, 0.7 * _side) * enemy.data.wait_distance
	if distance > enemy.data.wait_distance + 2.0:
		enemy.walk_to(goal, enemy.data.run_speed, delta)
	else:
		enemy.walk_to(spot, enemy.data.walk_speed, delta, goal)
	return &""
