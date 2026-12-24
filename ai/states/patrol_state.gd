class_name PatrolState
extends EnemyState
## Walks the route, pausing at each point to look around.

var _index := 0
var _pause := 0.0


func enter() -> void:
	enemy.set_mood(0.0)
	_pause = randf_range(0.2, 1.2)


func tick(delta: float) -> StringName:
	if enemy.route.is_empty():
		enemy.stop(delta)
		enemy.animate("search" if fmod(time, 9.0) > 6.0 else "idle")
		return &""
	if _pause > 0.0:
		_pause -= delta
		enemy.stop(delta)
		enemy.animate("search" if _pause > 0.3 and _index % 2 == 0 else "idle")
		return &""
	if enemy.walk_to(enemy.route[_index], enemy.data.walk_speed, delta):
		_index = (_index + 1) % enemy.route.size()
		_pause = randf_range(1.5, 4.0)
	return &""
