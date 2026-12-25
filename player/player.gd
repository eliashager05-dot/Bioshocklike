class_name Player
extends CharacterBody3D
## First-person body: movement, crouching, jumping, stair stepping.
## View (camera), interaction and footsteps are separate child nodes that read this state.

signal landed(fall_height: float)
signal jumped
signal stepped(height: float)  ## Emitted when the body snaps vertically on a stair.

@export var config: PlayerConfig
@export var health: Health
@export var weapons: WeaponRig
@export var abilities: AbilityUser

var progress := Progress.new()  ## Shards, upgrades, decisions.

var controls_locked := false
var stowed := false  ## Weapons and abilities are put away (rocket, peaceful districts).
var is_crouching := false
var is_sprinting := false
var was_grounded := true
var grounded := true  ## Use this instead of is_on_floor(): it also covers our own stair snap.

var _coyote := 0.0
var _jump_buffer := 0.0
var _peak_y := 0.0
var _height := 1.8
var _shape: CylinderShape3D
var _respawn := Transform3D.IDENTITY
var _slump := 0.0  ## Lowers the eyes while dying.
var _seat: Node3D
var _stand_at := Vector3.ZERO
var _float_left := 0.0  ## Seconds of borrowed lightness.
var _float_pull := 1.0  ## Share of gravity that is left meanwhile.
var _press_left := 0.0  ## Seconds of too much weight: on the knees, slow, no jumping.
var _crash: Damage  ## Dealt when the body meets the ground.

@onready var collision: CollisionShape3D = $Collision
@onready var view: PlayerView = $View


func _ready() -> void:
	progress.name = "Progress"
	add_child(progress)
	_shape = collision.shape.duplicate()
	collision.shape = _shape
	_height = config.stand_height
	_apply_height()
	floor_snap_length = config.step_height + 0.05
	floor_max_angle = deg_to_rad(47.0)
	_respawn = global_transform
	_peak_y = global_position.y
	health.changed.connect(func(now: float, most: float) -> void: Events.health_changed.emit(now, most))
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _seat:
		_update_crouch(delta)
		global_position = _seat.global_position
		velocity = Vector3.ZERO
		grounded = true
		_peak_y = global_position.y
		return
	var input := Vector2.ZERO
	if not controls_locked:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_update_crouch(delta)
	_update_jump(delta)

	var wish := Basis(Vector3.UP, view.yaw) * Vector3(input.x, 0.0, input.y)
	is_sprinting = (not controls_locked and Input.is_action_pressed("sprint")
			and not is_crouching and input.y < -0.3)
	var speed := config.walk_speed
	if is_crouching:
		speed = config.crouch_speed
	elif is_sprinting:
		speed = config.sprint_speed
	if _press_left > 0.0:
		speed *= 0.75
	elif _float_left > 0.0:
		speed *= 1.5
	if input.y > 0.1:
		speed *= config.backward_factor

	var rate := config.air_control
	if grounded:
		rate = config.ground_acceleration if wish.length_squared() > 0.01 else config.ground_friction
	elif _float_left > 0.0:
		rate *= 0.3  # What is light keeps its way.
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.lerp(wish * speed, 1.0 - exp(-rate * delta))
	if wish == Vector3.ZERO and horizontal.length_squared() < 0.0025:
		horizontal = Vector3.ZERO
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	was_grounded = grounded
	var before_y := global_position.y
	if was_grounded and velocity.y <= 0.0:
		Stairs.step_up(self, horizontal * delta, config.step_height)
	move_and_slide()
	grounded = is_on_floor() or (was_grounded and velocity.y <= 0.0 and _snap_down())
	_push_props()

	if grounded:
		if was_grounded:
			# Any vertical change beyond what the floor slope explains is a stair snap.
			var change := global_position.y - before_y
			if absf(change) > 0.06:
				stepped.emit(change)
		else:
			landed.emit(maxf(_peak_y - global_position.y, 0.0))
			_float_left = 0.0
			if _crash:
				var crash := _crash
				_crash = null
				view.add_trauma(0.7)
				Sfx.play_at("slam", global_position, 0.0)
				health.take(crash)
		_peak_y = global_position.y
	else:
		_peak_y = maxf(_peak_y, global_position.y)
	if global_position.y < -40.0 and not is_dead():
		teleport(_respawn)


func teleport(target: Transform3D) -> void:
	global_position = target.origin
	view.yaw = target.basis.get_euler().y
	view.pitch = 0.0
	velocity = Vector3.ZERO
	_float_left = 0.0
	_press_left = 0.0
	_crash = null
	_peak_y = target.origin.y
	reset_physics_interpolation()


## Becomes light: rises with `rise` m/s and falls slowly for a while.
func drift(rise: float, seconds: float, pull := 0.3) -> void:
	if _seat:
		return
	grounded = false
	_coyote = 0.0
	_jump_buffer = 0.0
	_crash = null
	velocity.y = maxf(velocity.y, rise)
	_float_left = seconds
	_float_pull = pull


func is_drifting() -> bool:
	return _float_left > 0.0


## Becomes heavy: down on the knees for a while.
func press(seconds: float) -> void:
	if _seat:
		return
	_float_left = 0.0
	_press_left = maxf(_press_left, seconds)


## Thrown to the ground; `damage` counts on impact.
func smash_down(damage: Damage) -> void:
	if grounded:
		health.take(damage)
		return
	_float_left = 0.0
	velocity = Vector3(0, -22.0, 0)
	_crash = damage


## Sits down: the view and hands stay free, the body stays put. The marker is where the feet are.
func sit(place: Node3D) -> void:
	_stand_at = global_position
	_seat = place
	_change_place(place.global_position)
	view.turn_to(place.global_rotation.y)


## Gets up where the player sat down, or at `place` after a ride.
func stand(place := Vector3.INF) -> void:
	_seat = null
	_change_place(_stand_at if place == Vector3.INF else place)


func _change_place(target: Vector3) -> void:
	var eye := global_position + Vector3.UP * eye_height()
	is_crouching = false
	global_position = target
	velocity = Vector3.ZERO
	_peak_y = target.y
	reset_physics_interpolation()
	view.slide_from(eye)


func is_seated() -> bool:
	return _seat != null


func hands_free() -> bool:
	return not controls_locked and not stowed


func set_checkpoint(target: Transform3D) -> void:
	_respawn = target


func is_dead() -> bool:
	return health.is_dead()


func eye_height() -> float:
	return _height - config.eye_offset - _slump


func ground_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func can_stand() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var probe := CylinderShape3D.new()
	probe.radius = _shape.radius - 0.03
	probe.height = config.stand_height - config.crouch_height
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, global_position
			+ Vector3.UP * (config.crouch_height + probe.height * 0.5 + 0.02))
	query.collision_mask = 1
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _update_crouch(delta: float) -> void:
	_press_left -= delta
	var wants := (not controls_locked and Input.is_action_pressed("crouch")) or _press_left > 0.0
	if wants:
		is_crouching = true
	elif is_crouching and can_stand():
		is_crouching = false
	var target := config.crouch_height if is_crouching else config.stand_height
	if not is_equal_approx(_height, target):
		_height = lerpf(_height, target, 1.0 - exp(-config.crouch_rate * delta))
		if absf(_height - target) < 0.005:
			_height = target
		_apply_height()


func _apply_height() -> void:
	_shape.height = _height
	collision.position.y = _height * 0.5


func _update_jump(delta: float) -> void:
	if grounded:
		_coyote = config.coyote_time
	else:
		_coyote -= delta
		velocity.y -= config.gravity * (_float_pull if _float_left > 0.0 else 1.0) * delta
	_float_left -= delta
	_jump_buffer -= delta
	if not controls_locked and Input.is_action_just_pressed("jump"):
		_jump_buffer = config.jump_buffer
	if _jump_buffer > 0.0 and _coyote > 0.0 and not is_crouching:
		grounded = false
		velocity.y = sqrt(2.0 * config.gravity * config.jump_height)
		_jump_buffer = 0.0
		_coyote = 0.0
		jumped.emit()


## Engine floor snapping can miss a tick when the cylinder rim rests on a tread edge, which would
## turn walking downstairs into small hops. This keeps the feet down if walkable ground is near.
func _snap_down() -> bool:
	var reach := config.step_height + 0.05
	var from := global_position + Vector3.UP * 0.1
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (reach + 0.1), 1, [get_rid()])
	var below := get_world_3d().direct_space_state.intersect_ray(query)
	if below.is_empty() or (below.normal as Vector3).angle_to(Vector3.UP) > floor_max_angle:
		return false
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * reach, hit):
		return false
	global_position += hit.get_travel()
	velocity.y = 0.0
	return true


func _push_props() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as RigidBody3D
		if body == null or hit.get_normal().y > 0.6:
			continue
		var direction := -hit.get_normal()
		var missing := velocity.dot(direction) - body.linear_velocity.dot(direction)
		if missing > 0.0:
			body.apply_impulse(direction * minf(missing * body.mass, config.push_force),
					hit.get_position() - body.global_position)


func _on_damaged(damage: Damage) -> void:
	view.add_trauma(0.35 + damage.amount * 0.008)
	view.kick(randf_range(-1.0, 2.0), randf_range(-3.0, 3.0))
	velocity += damage.direction * 2.5
	Sfx.play_ui("player_hurt", -4.0)
	Events.player_hurt.emit(damage)


## Death is a setback, not a reload: the player wakes at the last checkpoint with the world as it was.
func _on_died(_damage: Damage) -> void:
	controls_locked = true
	Sfx.play_ui("player_death", -2.0)
	Events.player_died.emit()
	create_tween().tween_property(self, "_slump", 1.25, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(3.4, false).timeout
	_slump = 0.0
	teleport(_respawn)
	health.heal(health.maximum)
	weapons.ensure_minimum_ammo()
	controls_locked = false
	Events.player_respawned.emit()


func apply_upgrade(stat: String, amount: float) -> void:
	match stat:
		"health":
			health.maximum += amount
			health.heal(amount)
		"residuum":
			abilities.maximum += amount
			abilities.refill()
		_:
			var weapon: WeaponData = load(stat)
			weapons.power[weapon] = weapons.power.get(weapon, 1.0) + amount


func save_state() -> Dictionary:
	return {"position": global_position, "yaw": view.yaw, "lamp": view.lamp.visible, "health": health.current, "health_max": health.maximum,
			"weapons": weapons.save_state(), "abilities": abilities.save_state(), "progress": progress.save_state()}


func load_state(state: Dictionary) -> void:
	teleport(Transform3D(Basis(Vector3.UP, state.yaw), state.position + Vector3.UP * 0.03))
	set_checkpoint(Transform3D(Basis(Vector3.UP, state.yaw), state.position))
	view.lamp.visible = state.lamp
	health.maximum = state.health_max
	health.current = state.health
	Events.health_changed.emit(health.current, health.maximum)
	progress.load_state(state.get("progress", {}))
	weapons.load_state(state.weapons)
	abilities.load_state(state.abilities)
