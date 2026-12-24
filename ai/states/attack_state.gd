class_name AttackState
extends EnemyState
## One committed strike with the hook. It can be dodged: the enemy stops turning before it lands.

var _landed := false


func enter() -> void:
	_landed = false
	enemy.animate("attack", 0.08, true)
	Sfx.play_at("collector_attack", enemy.global_position + Vector3.UP * 1.6, -2.0)


func exit() -> void:
	enemy.finish_attack()


func tick(delta: float) -> StringName:
	enemy.stop(delta)
	var target := enemy.target
	if target and time < enemy.data.hit_time * 0.7:
		enemy.face(target.global_position, delta)
	if not _landed and time >= enemy.data.hit_time:
		_landed = true
		Sfx.play_at("swing", enemy.global_position + Vector3.UP * 1.2, -4.0)
		_strike(target)
	return &"chase" if time >= enemy.data.attack_seconds else &""


func _strike(target: CharacterBody3D) -> void:
	if target == null or target.is_dead():
		return
	var to := target.global_position - enemy.global_position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() > enemy.data.reach + 0.25 or absf(to.y) > 1.3:
		return
	if flat.length() > 0.5 and (-enemy.global_basis.z).angle_to(flat) > deg_to_rad(48.0):
		return
	var damage := Damage.new(enemy.data.damage, Damage.Type.MELEE, enemy)
	damage.position = target.global_position + Vector3.UP * 1.2
	damage.direction = flat.normalized()
	damage.apply_to(target)
