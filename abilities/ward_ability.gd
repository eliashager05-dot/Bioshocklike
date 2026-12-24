class_name WardAbility
extends Ability
## A second face in front of the first. It swallows damage; when it breaks, runs out or is thrown away by a second
## cast, everything it swallowed goes back as a shock wave.

@export var strength := 70.0
@export var seconds := 8.0
@export var wave_radius := 5.5
@export var wave_base := 12.0  ## Damage of an unused ward.
@export var wave_return := 0.9  ## Share of the swallowed damage added to the wave.


func current_cost() -> float:
	return cost


func execute(caster: Player, _hand: Vector3) -> bool:
	var old := caster.get_node_or_null("Ward") as Ward
	if old:
		old.release()
		return false
	var ward := Ward.new()
	ward.name = "Ward"
	ward.data = self
	caster.add_child(ward)
	return true
