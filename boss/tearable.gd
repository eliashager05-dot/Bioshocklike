class_name Tearable
extends Node3D
## A piece of iron that holds something together: armour plates, ceiling anchors. Weapons wear it down, and the
## player's own power rips it off, as long as whoever holds it is not paying attention.

signal torn(piece: Tearable)

@export var size := Vector3(0.5, 0.5, 0.3)
@export var strength := 90.0
@export var makes_debris := true  ## Leaves something that can be thrown.
@export var held_notice := "Er hält das Eisen fest. Warte, bis er es wirft."

var loose := true  ## The power can only take what nobody is holding.
var health := Health.new()

var _gone := false


func _ready() -> void:
	add_to_group("tearable")
	health.name = "Health"
	health.maximum = strength
	add_child(health)
	health.died.connect(func(_damage: Damage) -> void: come_off())
	var box := Hitbox.new()
	box.health = health
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	box.add_child(shape)
	add_child(box)


func is_gone() -> bool:
	return _gone


## Comes off and returns the loose piece, if it leaves one.
func come_off() -> Carryable:
	if _gone:
		return null
	_gone = true
	remove_from_group("tearable")
	Sfx.play_at("impact_metal", global_position, 6.0)
	Fx.sparks(global_position, Vector3.UP, Color(1.0, 0.7, 0.35))
	Fx.vapour(global_position, Vector3.UP, 12)
	var debris: Carryable = Scrap.piece(self, Vector3(minf(size.x, 0.62), minf(size.y, 0.6), minf(size.z, 0.2))) if makes_debris else null
	visible = false
	for box: Hitbox in find_children("*", "Hitbox", false, false):
		box.set_deferred("collision_layer", 0)
	torn.emit(self)
	return debris
