class_name RoomZone
extends Area3D
## Marks an interior. Gives 3D sounds the room's reverb and tells the level the player is inside.

signal player_entered
signal player_left


func _ready() -> void:
	body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			player_entered.emit())
	body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			player_left.emit())
