class_name LeapState
extends EnemyState
## Crouches as a warning, then flies in an arc onto the place where the target stood. Stepping aside is enough.

enum Phase { WARN, AIR, REST }

var _phase := Phase.WARN
var _since := 0.0
var _hurt := false


func enter() -> void:
	_phase = Phase.WARN
	_since = 0.0
	_hurt = false
	enemy.animate("crouch", 0.12, true)
	Sfx.play_at(enemy.data.voice + "_voice", enemy.global_position + Vector3.UP * 1.5, 0.0, 0.1)


func exit() -> void:
	enemy.leaping = false
	enemy.set_charge(0.0)
	enemy.finish_attack()


func tick(delta: float) -> StringName:
	var target := enemy.target
	_since += delta
	match _phase:
		Phase.WARN:
			enemy.stop(delta)
			if target == null or target.is_dead():
				return &"patrol"
			enemy.face(target.global_position, delta * 1.5)
			var warn := enemy.data.warn_seconds * Settings.rules().enemy_pause
			enemy.set_charge(0.5 * _since / warn)
			if _since >= warn:
				_jump(target)
		Phase.AIR:
			_strike(target)
			if _since > 0.2 and enemy.is_on_floor() or _since > 2.5:
				_phase = Phase.REST
				_since = 0.0
				enemy.leaping = false
				enemy.animate("idle", 0.2)
		Phase.REST:
			enemy.stop(delta * 0.6)
			if _since > 0.65:
				return &"chase"
	return &""


func _jump(target: CharacterBody3D) -> void:
	_phase = Phase.AIR
	_since = 0.0
	enemy.leaping = true
	enemy.set_charge(0.0)
	enemy.animate("leap", 0.05, true)
	Sfx.play_at("swing", enemy.global_position + Vector3.UP, 0.0)
	var seconds := enemy.data.leap_seconds
	var way := target.global_position - enemy.global_position
	enemy.velocity = Vector3(way.x, 0, way.z) / seconds
	enemy.velocity.y = way.y / seconds + 0.5 * enemy.data.gravity * seconds


func _strike(target: CharacterBody3D) -> void:
	if _hurt or target == null or target.is_dead():
		return
	var to := target.global_position + Vector3.UP * 0.9 - (enemy.global_position + Vector3.UP * 0.9)
	if to.length() > 1.35:
		return
	_hurt = true
	var damage := Damage.new(enemy.data.damage, Damage.Type.MELEE, enemy)
	damage.position = target.global_position + Vector3.UP * 1.3
	damage.direction = Vector3(enemy.velocity.x, 0, enemy.velocity.z).normalized()
	damage.apply_to(target)
	Sfx.play_at("impact_wood", target.global_position + Vector3.UP, -2.0)
	enemy.velocity.x *= -0.35
	enemy.velocity.z *= -0.35
