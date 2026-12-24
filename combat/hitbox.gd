class_name Hitbox
extends Area3D
## Damage zone of a body part, usually below a BoneAttachment3D. Lives on the "hitbox" layer.

const LAYER := 32

@export var health: Health
@export var multiplier := 1.0
@export var weak_point := false


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
