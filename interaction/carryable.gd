class_name Carryable
extends RigidBody3D
## Physics prop the player can pick up, throw, or move with telekinesis. Fast hits hurt.

@export var interactable: Interactable
@export var impact_sound := "impact_wood"

@export var returns_home := false  ## Quest items reappear where they lay if they fall into the shaft.

var thrown_by: Node3D  ## Set by whoever threw it; cleared once it has come to rest.

var _quiet_until := 0
var _speed := Vector3.ZERO
var _home := Transform3D.IDENTITY


func _ready() -> void:
	add_to_group("carryable")
	_home = global_transform
	contact_monitor = true
	max_contacts_reported = 2
	interactable.interacted.connect(_on_interacted)
	body_entered.connect(_on_hit)
	_quiet_until = Time.get_ticks_msec() + 1500


func _physics_process(_delta: float) -> void:
	if thrown_by and linear_velocity.length() < 1.0:
		thrown_by = null
	_speed = linear_velocity
	if returns_home and global_position.y < -6.0:
		global_transform = _home
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		reset_physics_interpolation()
	elif global_position.y < -44.0:
		queue_free()


func _on_interacted(actor: Node3D) -> void:
	if actor is Player:
		(actor.get_node("Interactor") as Interactor).pick_up(self)


func _on_hit(body: Node) -> void:
	var speed := maxf(linear_velocity.length(), _speed.length())
	if thrown_by and speed > 6.0 and body != thrown_by:
		var damage := Damage.new(clampf(speed * (1.6 + mass * 0.12), 12.0, 85.0), Damage.Type.PHYSICAL, thrown_by)
		damage.position = global_position
		damage.direction = _speed.normalized()
		damage.stun = 0.9
		var health := Health.of(body)
		if damage.apply_to(body):
			Events.hit_confirmed.emit(false, health.is_dead())
			thrown_by = null
		var volatile := Reactive.of(self)
		if volatile is Volatile:
			volatile.react(damage)
	var now := Time.get_ticks_msec()
	if speed > 0.9 and now > _quiet_until:
		_quiet_until = now + 180
		Sfx.play_at(impact_sound, global_position, clampf(speed * 2.5 - 18.0, -18.0, 0.0), 0.15)
		if speed > 2.5:
			Events.noise_made.emit(global_position, 12.0, self)


func save_state() -> Variant:
	return transform


func load_state(state: Variant) -> void:
	transform = state
