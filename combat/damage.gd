class_name Damage
extends RefCounted
## One packet of harm. Everything that hurts, shocks or burns goes through this.

enum Type { PHYSICAL, MELEE, SHOCK, FIRE }

var amount := 0.0
var type := Type.PHYSICAL
var source: Node3D
var position := Vector3.ZERO
var direction := Vector3.ZERO
var impulse := 0.0  ## Push on physics props, in Ns.
var stun := 0.0  ## Seconds of loss of control, if the target can be stunned.
var burn := 0.0  ## Seconds the target keeps burning afterwards.
var over_time := false  ## Damage ticks do not make the target flinch.
var critical := false  ## Set by weak-point hitboxes.


func _init(p_amount := 0.0, p_type := Type.PHYSICAL, p_source: Node3D = null) -> void:
	amount = p_amount
	type = p_type
	source = p_source


## Delivers damage to whatever was hit: hitboxes, bodies with Health, Reactive objects and props.
## Returns true if something living was hurt.
func apply_to(target: Object) -> bool:
	if not is_instance_valid(target):
		return false
	var reactive := Reactive.of(target)
	if reactive:
		reactive.react(self)
	if target is RigidBody3D and impulse > 0.0:
		var body := target as RigidBody3D
		body.apply_impulse(direction * impulse, position - body.global_position)
	var health := Health.of(target)
	if health == null or health.is_dead():
		return false
	if target is Hitbox:
		amount *= (target as Hitbox).multiplier
		critical = (target as Hitbox).weak_point
	health.take(self)
	if burn > 0.0 and not health.is_dead():
		Burning.ignite(health.get_parent(), burn, source)
	return true
