class_name Ability
extends Resource
## Base of all supernatural abilities ("Residuen"). A new ability is a new script that overrides
## execute() plus a .tres with its numbers; AbilityUser and the HUD need no change.

@export var title := ""
@export_multiline var description := ""
@export var cost := 25.0
@export var cooldown := 0.7
@export var loudness := 14.0
@export var color := Color(0.5, 0.72, 1.0)


## Performs the ability. `hand` is where effects should start. Return false to refuse (no cost).
func execute(_caster: Player, _hand: Vector3) -> bool:
	return false


## Runs every physics tick while the ability is selected.
func update(_caster: Player, _hand: Vector3, _delta: float) -> void:
	pass


## Called when another ability is selected, or when the player dies or loses control.
func cancel(_caster: Player) -> void:
	pass


## What the next cast costs right now.
func current_cost() -> float:
	return cost


## Living or reactive thing the player aims at, with a little help for living targets.
static func find_target(caster: Player, reach: float, assist_degrees: float) -> Dictionary:
	var from := caster.view.camera.global_position
	var direction := caster.view.forward()
	var hit := ray(caster, from, from + direction * reach)
	if not hit.is_empty() and (Health.of(hit.collider) != null or Reactive.of(hit.collider) != null):
		return hit
	var best_angle := deg_to_rad(assist_degrees)
	for enemy: Node3D in caster.get_tree().get_nodes_in_group("enemies"):
		var to := enemy.global_position + Vector3.UP * 1.25 - from
		var angle := direction.angle_to(to)
		if Health.of(enemy).is_dead() or to.length() > reach or angle > best_angle:
			continue
		var assisted := ray(caster, from, from + to * 1.05)
		if not assisted.is_empty() and Health.of(assisted.collider) == Health.of(enemy):
			hit = assisted
			best_angle = angle
	return hit


static func ray(caster: Player, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | Hitbox.LAYER, [caster.get_rid()])
	query.collide_with_areas = true
	return caster.get_world_3d().direct_space_state.intersect_ray(query)
