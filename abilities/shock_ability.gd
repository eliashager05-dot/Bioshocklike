class_name ShockAbility
extends Ability
## Lightning: hurts and stuns the target, jumps to others nearby, wakes machines, electrifies water.

@export var damage := 14.0
@export var stun_seconds := 3.0
@export var range_m := 16.0
@export var aim_assist_degrees := 5.0
@export var chain_range := 5.0
@export var chain_targets := 2
@export var chain_factor := 0.6


func execute(caster: Player, hand: Vector3) -> bool:
	var camera := caster.view.camera
	var from := camera.global_position
	var direction := caster.view.forward()
	var hit := find_target(caster, range_m, aim_assist_degrees)
	Sfx.play_at("shock_cast", hand, 0.0)
	if hit.is_empty():
		Fx.arc(hand, from + direction * 5.0 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5))
		return true
	Fx.arc(hand, hit.position)
	var first := _strike(caster, hit.collider, hit.position, damage, stun_seconds)
	if first:
		Events.hit_confirmed.emit(false, first.is_dead())
		_chain(caster, first, hit.position)
	return true


func _strike(caster: Player, target: Object, position: Vector3, amount: float, stun: float) -> Health:
	var packet := Damage.new(amount, Damage.Type.SHOCK, caster)
	packet.position = position
	packet.stun = stun
	return Health.of(target) if packet.apply_to(target) else null


func _chain(caster: Player, first: Health, start: Vector3) -> void:
	var struck: Array[Health] = [first]
	var position := start
	var power := 1.0
	for i in chain_targets:
		var best: Node3D = null
		var best_distance := chain_range
		for enemy: Node3D in caster.get_tree().get_nodes_in_group("enemies"):
			var health := Health.of(enemy)
			var distance := position.distance_to(enemy.global_position + Vector3.UP)
			if health and not health.is_dead() and health not in struck and distance < best_distance:
				best = enemy
				best_distance = distance
		if best == null:
			return
		power *= chain_factor
		var next := best.global_position + Vector3.UP * 1.2
		Fx.arc(position, next, 0.3)
		_strike(caster, best, next, damage * power, stun_seconds * power)
		struck.append(Health.of(best))
		position = next

