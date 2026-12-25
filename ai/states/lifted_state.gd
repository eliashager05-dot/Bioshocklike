class_name LiftedState
extends EnemyState
## In the grip of the player's own power: hangs in the air, and once thrown, everything it meets hurts.

const LONGEST := 3.0

var goal := Vector3.ZERO  ## Kept up to date by whoever holds it.
var push := Vector3.ZERO
var by: Player

var _free := false
var _since := 0.0


func enter() -> void:
	_free = false
	enemy.leaping = true
	enemy.weightless = true
	enemy.set_charge(0.0)
	enemy.animate("shock", 0.15, true)
	goal = enemy.global_position + Vector3.UP * 1.3


func exit() -> void:
	enemy.leaping = false
	enemy.weightless = false


func let_go(velocity: Vector3) -> void:
	if _free:
		return
	_free = true
	_since = 0.0
	push = velocity
	enemy.weightless = false
	if velocity != Vector3.ZERO:
		enemy.velocity = velocity


func tick(delta: float) -> StringName:
	if not _free:
		enemy.velocity = ((goal - enemy.global_position) * 6.0).limit_length(9.0)
		if time > LONGEST:
			let_go(Vector3.ZERO)
		return &""
	_since += delta
	if _since > 0.08 and (enemy.is_on_floor() or enemy.is_on_wall()) or _since > 4.0:
		_land()
		return &"stunned" if not enemy.is_dead() else &""
	return &""


func _land() -> void:
	var speed := push.length()
	var at := enemy.global_position + Vector3.UP
	enemy.stun_left = 1.4
	enemy.leaping = false
	Sfx.play_at("land", at, 2.0)
	if speed < 1.0:
		return
	Sfx.play_at("impact_wood", at, 3.0)
	var struck: Array[Enemy] = [enemy]
	for i in enemy.get_slide_collision_count():
		var other := enemy.get_slide_collision(i).get_collider() as Enemy
		if other and other not in struck:
			struck.append(other)
	for body in struck:
		var damage := Damage.new(speed * 3.6, Damage.Type.PHYSICAL, by)
		damage.position = at
		damage.direction = push.normalized()
		damage.stun = 1.2
		if damage.apply_to(body) and is_instance_valid(by):
			Events.hit_confirmed.emit(false, body.is_dead())
