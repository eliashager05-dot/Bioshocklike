class_name Volatile
extends Reactive
## Makes a prop explode when shot, burnt or shocked. Replaces the plain Reactive on fuel canisters.

@export var radius := 3.6
@export var amount := 95.0

var _lit := false


func _init() -> void:
	types = [Damage.Type.PHYSICAL, Damage.Type.FIRE, Damage.Type.SHOCK]


func react(damage: Damage) -> void:
	if _lit:
		return
	_lit = true
	super(damage)
	var body := get_parent() as Node3D
	body.add_child(Fx.flames(0.4))
	# A short fuse lets chains ripple instead of going off in one frame.
	await get_tree().create_timer(0.12 if damage.type == Damage.Type.FIRE else 0.35, false).timeout
	if is_instance_valid(body) and body.is_inside_tree():
		Explosion.create(body, body.global_position, radius, amount, damage.source if is_instance_valid(damage.source) else null)
		body.queue_free()
