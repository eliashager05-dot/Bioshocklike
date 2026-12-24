class_name EnemyState
extends RefCounted
## One behaviour. tick() returns the name of the next state, or &"" to stay.

var enemy: Enemy
var time := 0.0


func enter() -> void:
	pass


func exit() -> void:
	pass


func tick(_delta: float) -> StringName:
	return &""
