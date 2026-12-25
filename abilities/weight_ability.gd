class_name WeightAbility
extends Ability
## "Last", Ysolde's facet: everything in the whole room becomes heavier than it can bear.

@export var radius := 24.0
@export var damage := 150.0
@export var seconds := 4.0


func execute(caster: Player, _hand: Vector3) -> bool:
	var center := caster.global_position
	Sfx.play_ui("toll", 0.0)
	Sfx.play_at("slam", center, 6.0)
	caster.view.add_trauma(0.9)
	for i in 3:
		Fx.shock_ring(center + Vector3.UP * (0.1 + i * 0.05), radius * (0.4 + 0.3 * i), 0.5 + 0.25 * i, color)
	for enemy: Enemy in caster.get_tree().get_nodes_in_group("enemies"):
		var way := enemy.global_position - center
		if enemy.dormant or enemy.is_dead() or enemy.is_charmed() or way.length() > radius or absf(way.y) > 5.0:
			continue
		enemy.pin(seconds)
		var packet := Damage.new(damage, Damage.Type.PHYSICAL, caster)
		packet.position = enemy.global_position + Vector3.UP * 1.8
		if packet.apply_to(enemy):
			Events.hit_confirmed.emit(false, enemy.is_dead())
		Fx.shock_ring(enemy.global_position + Vector3.UP * 0.1, 1.6, 0.5, color)
	for body: RigidBody3D in caster.get_tree().get_nodes_in_group("carryable"):
		if not body.freeze and body.global_position.distance_to(center) < radius:
			body.apply_central_impulse(Vector3.DOWN * body.mass * 6.0)
	return true
