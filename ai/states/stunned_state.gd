class_name StunnedState
extends EnemyState
## Hit reaction: a short flinch, or a long convulsion after a shock.

func enter() -> void:
	enemy.animate("shock" if enemy.stun_electric else "hit", 0.06, true)


func tick(delta: float) -> StringName:
	enemy.stop(delta)
	if enemy.stun_electric and randf() < delta * 9.0:
		var chest := enemy.global_position + Vector3.UP * 1.25
		Fx.arc(chest, chest + Vector3(randf_range(-0.5, 0.5), randf_range(-0.9, 0.6), randf_range(-0.5, 0.5)), 0.12)
	enemy.stun_left -= delta
	if enemy.stun_left > 0.0:
		return &""
	enemy.stun_electric = false
	return &"chase"
