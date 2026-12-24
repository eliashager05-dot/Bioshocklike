class_name Health
extends Node
## Hit points for any body. Add as a child; `resistances` maps Damage.Type to a factor.

signal changed(current: float, maximum: float)
signal damaged(damage: Damage)
signal died(damage: Damage)

@export var maximum := 100.0
@export var resistances: Dictionary[Damage.Type, float] = {}

var guard := Callable()  ## Optional: receives the damage packet first and may lower its amount.

var current := 0.0


func _ready() -> void:
	current = maximum


static func of(target: Object) -> Health:
	if target is Hitbox:
		return (target as Hitbox).health
	if target is Node:
		for child in (target as Node).get_children():
			if child is Health:
				return child
	return null


func is_dead() -> bool:
	return current <= 0.0


func take(damage: Damage) -> void:
	if is_dead():
		return
	damage.amount *= resistances.get(damage.type, 1.0)
	if get_parent() is Player:
		damage.amount *= Settings.rules().damage_to_player
	elif is_instance_valid(damage.source) and damage.source is Player:
		damage.amount *= Settings.rules().damage_to_enemies
	if guard.is_valid():
		guard.call(damage)
		if damage.amount <= 0.0:
			return
	current = maxf(current - damage.amount, 0.0)
	changed.emit(current, maximum)
	damaged.emit(damage)
	if current <= 0.0:
		died.emit(damage)


func heal(amount: float) -> void:
	current = minf(current + amount, maximum)
	changed.emit(current, maximum)
