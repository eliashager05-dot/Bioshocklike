class_name Interactor
extends Node
## Finds the Interactable the player looks at, runs press/hold input, and carries physics props.

const MASK := 1 | 4 | 8

@export var player: Player

var focus: Interactable
var carried: RigidBody3D

var _hold := 0.0
var _hold_spent := false


func _physics_process(delta: float) -> void:
	if carried != null:
		_update_carry(delta)
		return
	_set_focus(null if player.controls_locked else _find_focus())
	if focus == null or not focus.enabled:
		_reset_hold()
		return
	if not Input.is_action_pressed("interact"):
		_reset_hold()
		_hold_spent = false
	elif focus.hold_time <= 0.0:
		if Input.is_action_just_pressed("interact"):
			focus.interact(player)
	elif not _hold_spent:
		_hold += delta
		Events.hold_progressed.emit(clampf(_hold / focus.hold_time, 0.0, 1.0))
		if _hold >= focus.hold_time:
			_hold_spent = true
			_reset_hold()
			focus.interact(player)


func pick_up(body: RigidBody3D) -> void:
	if player.abilities.current:
		player.abilities.current.cancel(player)
	_set_focus(null)
	carried = body
	body.add_collision_exception_with(player)
	body.angular_damp = 8.0
	body.sleeping = false
	Events.focus_changed.emit("[E] Ablegen   [Linksklick] Werfen", true)


func drop(impulse := Vector3.ZERO) -> void:
	var body := carried
	carried = null
	Events.focus_changed.emit("", false)
	if not is_instance_valid(body):
		return
	body.angular_damp = 0.0
	body.linear_velocity = body.linear_velocity.limit_length(3.0) + impulse
	# Re-enable collision with the player only after the prop has cleared the body.
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(body) and body != carried:
			body.remove_collision_exception_with(player))


func _update_carry(_delta: float) -> void:
	if not is_instance_valid(carried) or player.controls_locked:
		drop()
		return
	var target := (player.view.camera.global_position
			+ player.view.forward() * player.config.carry_distance)
	var offset := target - carried.global_position
	if offset.length() > 2.2 or Input.is_action_just_pressed("interact"):
		drop()
	elif Input.is_action_just_pressed("throw"):
		drop(player.view.forward() * player.config.throw_speed)
	else:
		carried.linear_velocity = (offset * 14.0).limit_length(9.0)


func _find_focus() -> Interactable:
	var camera := player.view.camera
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from,
			from + player.view.forward() * player.config.reach, MASK, [player.get_rid()])
	query.collide_with_areas = false
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	return null if hit.is_empty() else Interactable.of(hit.collider)


func _set_focus(next: Interactable) -> void:
	var prompt := "" if next == null else next.prompt
	var old_prompt: String = get_meta("prompt", "")
	if next == focus and prompt == old_prompt:
		return
	if next != focus:
		_reset_hold()
	focus = next
	set_meta("prompt", prompt)
	if focus == null or prompt.is_empty():
		Events.focus_changed.emit("", false)
	elif not focus.enabled:
		Events.focus_changed.emit(prompt, false)
	else:
		var key := "[E halten] " if focus.hold_time > 0.0 else "[E] "
		Events.focus_changed.emit(key + prompt, true)


func _reset_hold() -> void:
	if _hold > 0.0:
		_hold = 0.0
		Events.hold_progressed.emit(0.0)
