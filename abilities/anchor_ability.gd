class_name AnchorAbility
extends Ability
## "Anker", Lucan's facet: everybody around the target becomes too heavy to move.

@export var reach := 22.0
@export var aim_assist_degrees := 9.0
@export var radius := 4.0
@export var seconds := 5.0
@export var damage := 10.0


func execute(caster: Player, _hand: Vector3) -> bool:
	var hit := find_target(caster, reach, aim_assist_degrees)
	var spot: Vector3
	if hit.is_empty():
		var from := caster.view.camera.global_position
		var ground := ray(caster, from, from + caster.view.forward() * reach)
		if ground.is_empty():
			Sfx.play_ui("cast_empty", -10.0)
			return false
		spot = ground.position
	else:
		spot = hit.position
	Sfx.play_at("slam", spot, 0.0)
	for enemy: Enemy in caster.get_tree().get_nodes_in_group("enemies"):
		var way := enemy.global_position + Vector3.UP - spot
		if enemy.dormant or enemy.is_dead() or enemy.is_charmed() or way.length() > radius + 0.6:
			continue
		var packet := Damage.new(damage, Damage.Type.PHYSICAL, caster)
		packet.position = enemy.global_position + Vector3.UP * 1.6
		if packet.apply_to(enemy):
			Events.hit_confirmed.emit(false, enemy.is_dead())
		enemy.pin(seconds)
		Fx.shock_ring(enemy.global_position + Vector3.UP * 0.1, 1.3, 0.6, color)
	Fx.shock_ring(spot + Vector3.UP * 0.05, radius, 0.4, color)
	return true
