class_name Reactive
extends Node
## Lets world objects answer to damage types (shock a relay, ignite oil, electrify water) without
## weapons or abilities knowing about them.

signal triggered(damage: Damage)

@export var types: Array[Damage.Type] = [Damage.Type.SHOCK]


static func of(target: Object) -> Reactive:
	if target is Node:
		for child in (target as Node).get_children():
			if child is Reactive:
				return child
	return null


func react(damage: Damage) -> void:
	if damage.type in types:
		triggered.emit(damage)
