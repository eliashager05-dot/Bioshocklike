class_name SlamState
extends EnemyState
## Both fists into the ground. The shock wave runs along the floor, so whoever jumps is safe.

const WAVE_SPEED := 9.0

var _hit_at := 0.0
var _landed := false
var _done: Array[Node] = []


func enter() -> void:
	_landed = false
	_done.clear()
	_hit_at = enemy.data.hit_time * Settings.rules().enemy_pause
	enemy.animate("slam", 0.1, true)
	enemy._anim.speed_scale = enemy.data.hit_time / _hit_at
	Sfx.play_at(enemy.data.voice + "_voice", enemy.global_position + Vector3.UP * 2.0, 2.0, 0.05)


func exit() -> void:
	enemy.set_charge(0.0)
	enemy.finish_attack()


func tick(delta: float) -> StringName:
	enemy.stop(delta)
	if not _landed:
		if enemy.target and time < _hit_at * 0.6:
			enemy.face(enemy.target.global_position, delta)
		enemy.set_charge(0.6 * time / _hit_at)
		if time >= _hit_at:
			_land()
	else:
		_spread((time - _hit_at) * WAVE_SPEED)
	return &"chase" if time > _hit_at + 1.1 else &""


func _land() -> void:
	_landed = true
	enemy.set_charge(0.0)
	var center := enemy.global_position - enemy.global_basis.z * 0.9
	Sfx.play_at("slam", center, 4.0)
	Fx.shock_ring(center + Vector3.UP * 0.08, enemy.data.slam_radius, enemy.data.slam_radius / WAVE_SPEED, Color(1.0, 0.72, 0.4))
	Events.noise_made.emit(center, 25.0, enemy)
	var player := enemy.get_tree().get_first_node_in_group("player") as Player
	if player:
		player.view.add_trauma(clampf(1.0 - player.global_position.distance_to(center) / 14.0, 0.0, 0.8))


func _spread(radius: float) -> void:
	if radius > enemy.data.slam_radius + 0.6:
		return
	var center := enemy.global_position - enemy.global_basis.z * 0.9
	for body: Node3D in [enemy.target]:
		if body == null or body in _done or body.is_dead():
			continue
		var way := body.global_position - center
		var flat := Vector2(way.x, way.z).length()
		if absf(way.y) > 0.45 or flat > radius or flat < radius - 1.6 and radius > 1.8:
			continue
		_done.append(body)
		var damage := Damage.new(enemy.data.damage * (1.0 - 0.45 * flat / enemy.data.slam_radius), Damage.Type.MELEE, enemy)
		damage.position = body.global_position + Vector3.UP * 0.4
		damage.direction = (Vector3(way.x, 0, way.z).normalized() + Vector3.UP * 0.5).normalized()
		damage.stun = 0.5
		damage.apply_to(body)
