class_name SkirmishState
extends EnemyState
## Ranged counterpart of ChaseState: find a clear shot, fire a few times, hide, repeat.

var _spot := Vector3.INF
var _think := 0.0
var _hidden_for := 0.0


func enter() -> void:
	enemy.set_mood(1.0)
	_spot = Vector3.INF
	_think = 0.0
	_hidden_for = 0.0


func tick(delta: float) -> StringName:
	var senses := enemy.senses
	var target := enemy.target
	var data := enemy.data
	if target == null or target.is_dead():
		return &"patrol"
	if senses.unseen_for > data.memory + data.cover_seconds + 3.0:
		return &"investigate"
	var distance := enemy.global_position.distance_to(target.global_position)
	var hiding := enemy.shots_left <= 0
	_think -= delta
	if hiding:
		if senses.sees_target:
			if _think <= 0.0 or _spot == Vector3.INF:
				_choose(true)
		else:
			_hidden_for += delta
		# Out of places to hide, or hidden long enough: back into the fight.
		if _hidden_for > data.cover_seconds or time > data.cover_seconds * 2.2:
			enemy.shots_left = data.shots_per_cover
			_spot = Vector3.INF
			_think = 0.0
	elif senses.sees_target and distance < data.sight_range and enemy.attack_ready():
		if distance > data.comfort_min * 0.55 or _spot == Vector3.INF:
			return &"attack"
	if not hiding and _think <= 0.0 and (not senses.sees_target or distance < data.comfort_min or distance > data.comfort_max):
		_choose(false)
	if _spot != Vector3.INF:
		var close := distance < data.comfort_min
		if enemy.walk_to(_spot, data.run_speed * 0.8 if hiding or close or not senses.sees_target else data.search_speed, delta,
				target.global_position if senses.sees_target and not hiding else Vector3.INF):
			_spot = Vector3.INF
	else:
		enemy.stop(delta)
		enemy.face(senses.last_known, delta)
		enemy.animate("idle")
		if not hiding and not senses.sees_target and time > 1.0:
			enemy.walk_to(senses.last_known, data.search_speed, delta)
	return &""


func _choose(hidden: bool) -> void:
	_think = 1.1
	var found := CoverFinder.find(enemy, enemy.target, hidden)
	if found != Vector3.INF:
		_spot = found
