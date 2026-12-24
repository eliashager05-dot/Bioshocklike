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
