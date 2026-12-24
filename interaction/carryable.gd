class_name Carryable
extends RigidBody3D
## Physics prop the player can pick up and throw. Later also a telekinesis target.

@export var interactable: Interactable
@export var impact_sound := "impact_wood"

var _quiet_until := 0


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 2
	interactable.interacted.connect(_on_interacted)
	body_entered.connect(_on_hit)
	_quiet_until = Time.get_ticks_msec() + 1500


func _on_interacted(actor: Node3D) -> void:
	if actor is Player:
		(actor.get_node("Interactor") as Interactor).pick_up(self)


func _on_hit(_body: Node) -> void:
	var now := Time.get_ticks_msec()
	var speed := linear_velocity.length()
	if speed > 0.9 and now > _quiet_until:
		_quiet_until = now + 180
		Sfx.play_at(impact_sound, global_position, clampf(speed * 2.5 - 18.0, -18.0, 0.0), 0.15)
		if speed > 2.5:
			Events.noise_made.emit(global_position, 12.0, self)
