class_name FeatherAbility
extends Ability
## "Feder", Lyra's facet: the player becomes light, leaps far and comes down slowly.

@export var rise := 7.0
@export var forward := 5.5
@export var seconds := 3.0


func execute(caster: Player, hand: Vector3) -> bool:
	if caster.is_seated():
		return false
	var way := caster.view.forward()
	way.y = 0.0
	way = way.normalized()
	caster.drift(rise, seconds)
	caster.velocity += way * forward
	Sfx.play_at("whisper", hand, 0.0)
	Fx.vapour(caster.global_position + Vector3.UP * 0.2, Vector3.UP, 34)
	return true
