class_name WillAbility
extends Ability
## Borrowed will: the target fights for the player for a while. Its death or the end of the time frees it.

@export var reach := 18.0
@export var aim_assist_degrees := 8.0
@export var seconds := 12.0
@export var weary := 0.5  ## Factor for heavy enemies, who shake it off sooner.


func execute(caster: Player, hand: Vector3) -> bool:
	var hit := find_target(caster, reach, aim_assist_degrees)
	var health: Health = null if hit.is_empty() else Health.of(hit.collider)
	var enemy := health.get_parent() as Enemy if health else null
	if enemy == null or enemy.is_dead() or enemy.is_charmed():
		Sfx.play_ui("cast_empty", -10.0)
		return false
	Sfx.play_at("whisper", hand, 2.0)
	Fx.vapour(enemy.global_position + Vector3.UP * 1.7, Vector3.UP, 30)
	enemy.charm(seconds * (weary if enemy.data.stun_resistance > 0.5 else 1.0))
	return true
