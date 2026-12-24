class_name Watcher
extends Node3D
## A motionless Weigher. It only ever turns while nobody is looking, and always ends up facing the player.

@export var model: PackedScene
@export var reach := 26.0

var _player: Player
var _head := 0.9


func _ready() -> void:
	var figure := model.instantiate()
	add_child(figure)
	MaterialLibrary.dress(figure)
	var anim := figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	anim.play("idle")
	anim.advance(randf())
	anim.speed_scale = 0.25


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var way := _player.global_position - global_position
	if way.length() > reach or is_seen():
		return
	rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), delta * 2.4)


func is_seen() -> bool:
	var camera := _player.view.camera
	var to_me := global_position + Vector3.UP * _head - camera.global_position
	return to_me.normalized().dot(-camera.global_basis.z) > 0.45
