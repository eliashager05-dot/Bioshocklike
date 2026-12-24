class_name CircleState
extends EnemyState
## The weightless one: never stands still, circles out of reach and waits for a moment to leap.

var _side := 1.0
var _swap := 0.0
var _spot := Vector3.INF


func enter() -> void:
	enemy.set_mood(1.0)
	_side = 1.0 if randf() < 0.5 else -1.0
	_swap = randf_range(0.8, 1.8)
	_spot = Vector3.INF


func tick(delta: float) -> StringName:
	var target := enemy.target
	if target == null or target.is_dead():
		return &"patrol"
	var senses := enemy.senses
	if senses.unseen_for > enemy.data.memory:
		return &"investigate"
	var goal: Vector3 = target.global_position if senses.unseen_for < 1.0 else senses.last_known
	var out := enemy.global_position - goal
	out.y = 0.0
	var distance := out.length()
	if senses.sees_target and enemy.attack_ready() and distance < enemy.data.leap_range and distance > 2.0 and enemy.may_attack():
		return &"attack"
	if distance > enemy.data.leap_range or not senses.sees_target:
		enemy.walk_to(goal, enemy.data.run_speed, delta)
		return &""
	_swap -= delta
	if _swap <= 0.0:
		_swap = randf_range(0.9, 2.2)
		if randf() < 0.45:
			_side = -_side
	_spot = goal + out.normalized().rotated(Vector3.UP, 0.85 * _side) * enemy.data.wait_distance
	enemy.walk_to(_spot, enemy.data.run_speed * 0.8, delta, goal)
	return &""
