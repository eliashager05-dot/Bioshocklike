class_name SwarmState
extends EnemyState
## Everything that circles around the body is thrown at the target, piece after piece. Moving sideways is enough.

const PIECES := 7
const BEAT := 0.24

var _thrown := 0
var _warn := 1.0


func enter() -> void:
	_thrown = 0
	_warn = 1.1 * Settings.rules().enemy_pause
	enemy.animate("roar", 0.15, true)
	Sfx.play_at("generator", enemy.global_position + Vector3.UP * 2.0, 2.0)


func exit() -> void:
	enemy.set_charge(0.0)
	enemy.finish_attack()


func tick(delta: float) -> StringName:
	enemy.stop(delta)
	var target := enemy.target
	if target == null or target.is_dead():
		return &"patrol"
	enemy.face(target.global_position, delta)
	enemy.set_charge(minf(time / _warn, 1.0) * 0.8)
	while _thrown < PIECES and time > _warn + _thrown * BEAT:
		_throw(target)
	return &"chase" if time > _warn + PIECES * BEAT + 1.3 else &""


func _throw(target: CharacterBody3D) -> void:
	var a := _thrown * 2.4
	_thrown += 1
	var from := enemy.global_position + Vector3(sin(a) * 1.2, 1.9 + 0.5 * cos(a), cos(a) * 1.2)
	var goal: Vector3 = target.global_position + Vector3.UP * target.eye_height() * 0.75
	Projectile.launch(enemy.data.projectile, from, goal - from, enemy, 1 | 2 | 4 | (Hitbox.LAYER if target is Enemy else 0))
	Sfx.play_at("swing", from, 0.0, 0.2)
