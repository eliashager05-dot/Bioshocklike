class_name Statue
extends Node3D
## A figure frozen in its idle pose and cast in one material.

@export var model: PackedScene
@export var material: Material


func _ready() -> void:
	var figure := model.instantiate()
	add_child(figure)
	for node: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		node.material_override = material
	var anim := figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	anim.play("idle")
	anim.advance(0.0)
	anim.pause()
