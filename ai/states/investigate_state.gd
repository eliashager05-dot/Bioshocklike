class_name InvestigateState
extends EnemyState
## Goes to a suspicious place, searches there and at two spots nearby, then gives up.

var _spots: Array[Vector3] = []
var _looking := 0.0


func enter() -> void:
	enemy.set_mood(0.45)
	_looking = 0.0
	_spots = [enemy.senses.last_known]
	for i in 2:
		var a := randf() * TAU
		_spots.append(enemy.senses.last_known + Vector3(sin(a), 0, cos(a)) * randf_range(2.0, 4.5))


func tick(delta: float) -> StringName:
	if _looking > 0.0:
		_looking -= delta
		enemy.stop(delta)
		enemy.animate("search")
		if _looking <= 0.0 and _spots.is_empty():
			enemy.say(enemy.data.lines_lost)
			return &"patrol"
	elif enemy.walk_to(_spots[0], enemy.data.search_speed, delta) or time > 22.0:
		_spots.pop_front()
		_looking = randf_range(2.0, 3.2)
	return &""
