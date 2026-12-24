class_name ShootState
extends EnemyState
## Raises the light gun, glows as a warning, then fires one slow bolt that can be dodged.

var _fired := false
var _aim := 1.0


func enter() -> void:
	_fired = false
	_aim = enemy.data.aim_seconds * Settings.rules().enemy_pause
	enemy.animate("aim", 0.15, true)
	Sfx.play_at("bolt_charge", enemy.global_position + Vector3.UP * 1.4, -3.0)


func exit() -> void:
	enemy.finish_attack()
	enemy.set_charge(0.0)


func tick(delta: float) -> StringName:
	enemy.stop(delta)
	var target := enemy.target
	if target == null or target.is_dead():
		return &"patrol"
	if not _fired:
		enemy.face(target.global_position, delta * 1.6)
		enemy.set_charge(time / _aim)
		if time >= _aim:
			_fired = true
			_fire(target)
	return &"chase" if time >= _aim + 0.65 else &""


func _fire(target: CharacterBody3D) -> void:
	enemy.shots_left -= 1
	enemy.set_charge(0.0)
	enemy.animate("shoot", 0.03, true)
	var from := enemy.global_position + enemy.global_basis * Vector3(0.22, 1.38, -0.75)
	var goal: Vector3 = target.global_position + Vector3.UP * target.eye_height() * 0.8
	var lead := from.distance_to(goal) / enemy.data.projectile.speed * 0.55
	goal += Vector3(target.velocity.x, 0, target.velocity.z) * lead
	Projectile.launch(enemy.data.projectile, from, goal - from, enemy, 1 | 2 | 4 | (Hitbox.LAYER if target is Enemy or enemy.is_charmed() else 0))
	Sfx.play_at("bolt_fire", from, 2.0)
	Fx.sparks(from, (goal - from).normalized(), enemy.data.projectile.color)
