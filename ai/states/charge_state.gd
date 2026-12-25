class_name ChargeState
extends EnemyState
## Runs in a straight line and cannot turn. Meeting a wall leaves it dazed, with its back open.

var _way := Vector3.FORWARD
var _hurt := false
var _running := false
var _blocked := 0.0
var _reach := 0.0


func enter() -> void:
	_hurt = false
	_running = false
	_blocked = 0.0
	enemy.animate("roar", 0.15, true)
	Sfx.play_at(enemy.data.voice + "_voice", enemy.global_position + Vector3.UP * 2.0, 5.0, 0.03)


func exit() -> void:
	enemy.set_charge(0.0)
	enemy.finish_attack()


func tick(delta: float) -> StringName:
	var target := enemy.target
	var warn := enemy.data.warn_seconds * 1.3 * Settings.rules().enemy_pause
	if not _running:
		enemy.stop(delta)
		if target == null or target.is_dead():
			return &"patrol"
		enemy.face(target.global_position, delta * 1.4)
		enemy.set_charge(0.7 * time / warn)
		if time >= warn:
			_running = true
			_way = target.global_position - enemy.global_position
			_way.y = 0.0
			_reach = _way.length() + 5.0
			_way = _way.normalized()
			enemy.animate("run", 0.1)
			enemy._anim.speed_scale = 1.5
		return &""
	enemy.velocity.x = _way.x * enemy.data.charge_speed
	enemy.velocity.z = _way.z * enemy.data.charge_speed
	enemy.face(enemy.global_position + _way, delta)
	_reach -= enemy.data.charge_speed * delta
	_strike(target)
	var hits_wall := false
	for i in enemy.get_slide_collision_count():
		var hit := enemy.get_slide_collision(i)
		if not hit.get_collider() is CharacterBody3D and not hit.get_collider() is RigidBody3D and hit.get_normal().dot(_way) < -0.55:
			hits_wall = true
	_blocked = _blocked + delta if hits_wall and time > warn + 0.1 else 0.0
	if _blocked > 0.06:
		return _crash()
	if _reach <= 0.0 or _drop_ahead():
		return &"chase"
	return &""


## Never runs off an edge.
func _drop_ahead() -> bool:
	var ahead := enemy.global_position + _way * 1.6 + Vector3.UP * 0.5
	return enemy.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 2.0, 1)).is_empty()


func _crash() -> StringName:
	var front := enemy.global_position + _way * 0.8 + Vector3.UP
	Sfx.play_at("slam", front, 4.0)
	Events.wall_rammed.emit(front)
	Fx.vapour(front, -_way, 40)
	for i in enemy.get_slide_collision_count():
		var reactive := Reactive.of(enemy.get_slide_collision(i).get_collider())
		if reactive:
			var ram := Damage.new(200.0, Damage.Type.MELEE, enemy)
			ram.position = front
			reactive.react(ram)
	var player := enemy.get_tree().get_first_node_in_group("player") as Player
	if player and player.global_position.distance_to(front) < 14.0:
		player.view.add_trauma(0.5)
	enemy.stun_left = 3.0
	return &"stunned"


func _strike(target: CharacterBody3D) -> void:
	if _hurt or target == null or target.is_dead():
		return
	var to := target.global_position - enemy.global_position
	if Vector2(to.x, to.z).length() > 1.5 or absf(to.y) > 1.4 or to.dot(_way) < -0.3:
		return
	_hurt = true
	var damage := Damage.new(enemy.data.damage * 1.15, Damage.Type.MELEE, enemy)
	damage.position = target.global_position + Vector3.UP * 1.1
	damage.direction = (_way + _way.cross(Vector3.UP) * signf(randf() - 0.5) * 0.7).normalized() * 2.0
	damage.apply_to(target)
	Sfx.play_at("impact_wood", damage.position, 4.0)
