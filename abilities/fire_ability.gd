class_name FireAbility
extends Ability
## A gout of flame: ignites everything living in a short cone, melts ice, sets off fuel.

@export var damage := 16.0
@export var burn := 5.0
@export var reach := 6.5
@export var cone_degrees := 24.0


func execute(caster: Player, hand: Vector3) -> bool:
	var from := caster.view.camera.global_position
	var direction := caster.view.forward()
	Sfx.play_at("fire_cast", hand, 0.0)
	Fx.fire_jet(hand, direction, reach)
	var struck: Array[Object] = []
	var hit := find_target(caster, reach, cone_degrees)
	if not hit.is_empty():
		_strike(caster, hit.collider, hit.position, direction, struck)
	for enemy: Node3D in caster.get_tree().get_nodes_in_group("enemies"):
		var center := enemy.global_position + Vector3.UP * 1.2
		if from.distance_to(center) < reach and direction.angle_to(center - from) < deg_to_rad(cone_degrees):
			var line := ray(caster, from, center + (center - from).normalized() * 0.3)
			if not line.is_empty() and Health.of(line.collider) == Health.of(enemy):
				_strike(caster, enemy, center, direction, struck)
	return true


func _strike(caster: Player, target: Object, position: Vector3, direction: Vector3, struck: Array[Object]) -> void:
	var health := Health.of(target)
	var key: Object = health if health else target
	if key in struck:
		return
	struck.append(key)
	var packet := Damage.new(damage, Damage.Type.FIRE, caster)
	packet.position = position
	packet.direction = direction
	packet.impulse = 3.0
	packet.burn = burn
	if packet.apply_to(target):
		Events.hit_confirmed.emit(false, health.is_dead())
