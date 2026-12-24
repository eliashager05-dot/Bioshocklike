extends Node
## Plays the real game headlessly through the Input API and checks movement, interaction and the
## complete critical path of the level. Exit code = number of failed checks.
## Run: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

var main: Node
var player: Player
var level: WeatherStation
var failures := 0
var checks := 0


func _ready() -> void:
	get_tree().set_meta("automation", true)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	get_tree().current_scene = self
	await _ticks(30)
	player = main.get("player")
	level = main.get("level")
	await _test_movement()
	await _test_menu()
	await _test_playthrough()
	print("\n%d checks, %d failed" % [checks, failures])
	get_tree().quit(failures)


func _check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", text])


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _hold(action: String, ticks: int) -> void:
	Input.action_press(action)
	await _ticks(ticks)
	Input.action_release(action)


func _place(position: Vector3, yaw_degrees := 0.0) -> void:
	player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position))
	await _ticks(20)


## Walks to a point using only player input. Returns false when stuck.
func _walk_to(target: Vector3, seconds := 12.0, radius := 0.25) -> bool:
	Input.action_press("move_forward")
	var reached := false
	for i in int(seconds * 60.0):
		var offset := target - player.global_position
		offset.y = 0.0
		if offset.length() < radius:
			reached = true
			break
		player.view.yaw = atan2(-offset.x, -offset.z)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _ticks(12)
	if not reached:
		print("      stuck at %v on the way to %v" % [player.global_position, target])
	return reached


func _use(target: Vector3, ticks := 3) -> void:
	await _ticks(12)
	var offset := target - player.view.camera.global_position
	player.view.yaw = atan2(-offset.x, -offset.z)
	player.view.pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())
	await _ticks(6)
	await _hold("interact", ticks)
	await _ticks(3)


func _test_movement() -> void:
	print("-- movement")
	await _place(Vector3(-2.5, 0.05, 11.2), 0.0)
	_check(player.is_on_floor(), "stands on the hall floor")
	_check((player.get_node("Footsteps") as Footsteps).surface_below() == "stone", "tile floor reports surface 'stone'")
	Input.action_press("move_forward")
	await _ticks(60)
	_check(absf(player.ground_speed() - player.config.walk_speed) < 0.15, "walk speed %.2f m/s" % player.ground_speed())
	Input.action_press("sprint")
	await _ticks(60)
	_check(absf(player.ground_speed() - player.config.sprint_speed) < 0.3, "sprint speed %.2f m/s" % player.ground_speed())
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _ticks(30)
	_check(player.ground_speed() < 0.05, "comes to rest after releasing input")

	var floor_y := player.global_position.y
	var peak := 0.0
	Input.action_press("jump")
	for i in 60:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y - floor_y)
	Input.action_release("jump")
	_check(absf(peak - player.config.jump_height) < 0.12, "jump height %.2f m" % peak)
	_check(player.is_on_floor(), "lands again")

	await _place(Vector3(7.6, 0.05, -1.5), -90.0)
	(level.get_node("Crate") as Node3D).global_position = Vector3(2, 0.4, 9)
	await _ticks(10)
	await _place(Vector3(7.3, 0.05, -1.5), -90.0)
	await _hold("move_forward", 60)
	_check(player.global_position.x < 8.1, "crawlway blocks a standing player")
	Input.action_press("crouch")
	await _ticks(30)
	await _hold("move_forward", 25)
	Input.action_release("crouch")
	await _ticks(20)
	_check(player.global_position.x > 7.9 and player.is_crouching, "stays crouched under the low ceiling")
	await _hold("move_forward", 90)
	await _ticks(20)
	_check(player.global_position.x > 8.9 and not player.is_crouching, "stands up on the far side")

	await _place(Vector3(7.1, 0.05, 11.4), 0.0)
	var climbed := await _walk_to(Vector3(7.0, 4, 3.0), 8.0)
	_check(climbed and absf(player.global_position.y - 4.0) < 0.1, "climbs the stairs to the gallery")
	var stayed := true
	var airborne := 0  # A single unsupported tick on a tread edge is invisible; a hop is not.
	Input.action_press("move_forward")
	player.view.yaw = PI
	for i in 110:
		await get_tree().physics_frame
		airborne = 0 if player.grounded else airborne + 1
		stayed = stayed and airborne < 3
	Input.action_release("move_forward")
	_check(stayed and player.global_position.y < 2.0, "walks down the stairs without hopping")

	var crate := level.get_node("Crate") as Carryable
	crate.global_position = Vector3(2, 0.4, 9)
	crate.linear_velocity = Vector3.ZERO
	await _place(Vector3(2, 0.05, 10.4), 0.0)
	await _use(crate.global_position)
	var interactor := player.get_node("Interactor") as Interactor
	player.view.pitch = 0.0
	await _ticks(40)
	_check(interactor.carried == crate and crate.global_position.y > 0.8, "picks up a crate")
	await _hold("throw", 3)
	await _ticks(10)
	_check(interactor.carried == null and crate.linear_velocity.length() > 3.0, "throws the crate")
	player.global_position.y = -60.0
	await _ticks(20)
	_check(player.global_position.y > -20.0, "falling out of the world respawns the player")


func _test_menu() -> void:
	print("-- menu")
	var press := InputEventAction.new()
	press.action = "pause"
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(get_tree().paused, "escape pauses the game")
	Input.parse_input_event(press.duplicate())
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not get_tree().paused, "escape resumes the game")


func _test_playthrough() -> void:
	print("-- playthrough")
	var crate := level.get_node("Crate") as Carryable
	crate.global_transform = Transform3D(Basis.IDENTITY, Vector3(7.45, 0.36, -1.5))
	crate.linear_velocity = Vector3.ZERO
	crate.angular_velocity = Vector3.ZERO
	player.teleport(level.spawn.global_transform)
	await _ticks(30)
	_check(player.is_on_floor(), "spawns on the snow")
	_check((player.get_node("Footsteps") as Footsteps).surface_below() == "snow", "path reports surface 'snow'")
	var ok := true
	for z: float in [62, 52, 42, 32, 24, 19]:
		ok = ok and await _walk_to(Vector3(_path_x(z), 0, z), 12.0, 0.6)
	ok = ok and await _walk_to(Vector3(0, 0, 17.9))
	_check(ok, "walks the whole path up to the station")
	await _use(Vector3(0.2, 1.1, 16.75))
	await _ticks(80)
	_check((level.get_node("FrontDoor") as HingedDoor).is_open, "opens the front door")
	_check(await _walk_to(Vector3(0.2, 0, 10)), "enters the hall")

	await _walk_to(Vector3(-3.4, 0, 1.0))
	await _walk_to(Vector3(2.75, 0, -2.2))
	await _use(Vector3(2.75, 1.16, -3.25))
	await _ticks(30)
	_check(not level.blast_door.is_open and level.blast_door.panel.enabled, "north lock refuses without power")

	await _walk_to(Vector3(6.9, 0, 3.0))
	await _use(Vector3(8.25, 1.1, 2.9))
	var machine_door := level.get_node("MachineDoor") as HingedDoor
	_check(machine_door.locked and not machine_door.is_open, "machine room door is bolted from the inside")
	await _walk_to(Vector3(6.0, 0, -0.6))
	await _walk_to(Vector3(5.9, 0, -1.5), 4.0, 0.15)
	await _use(crate.global_position)
	await _ticks(30)
	_check((player.get_node("Interactor") as Interactor).carried == crate, "lifts the crate away from the crawlway")
	player.view.pitch = 0.0
	player.view.yaw = PI  # Away from the crawlway, past the gallery column.
	await _ticks(60)
	await _hold("throw", 3)
	await _ticks(60)
	Input.action_press("crouch")
	ok = await _walk_to(Vector3(7.6, 0, -1.5), 5.0, 0.15) and await _walk_to(Vector3(9.4, 0, -1.5), 5.0)
	Input.action_release("crouch")
	_check(ok, "crawls into the machine room")
	await _walk_to(Vector3(14.6, 0, 0))
	await _use(Vector3(15.6, 1.3, 0), 60)
	await _ticks(60)
	_check(level.circuit.energized, "holding the main breaker restores power")
	await _ticks(260)
	_check((level.get_node("PanelLight") as PoweredLight).light.visible, "lamps are burning")
	await _walk_to(Vector3(9.3, 0, 1.6))
	await _walk_to(Vector3(9.4, 0, 3.0))
	await _use(Vector3(8.25, 1.1, 3.0))
	await _ticks(80)
	_check(machine_door.is_open, "unbolts the machine room door from the inside")
	_check(await _walk_to(Vector3(6.8, 0, 3.0)), "returns to the hall through the door")

	await _walk_to(Vector3(3.6, 0, 0.6))
	await _walk_to(Vector3(2.75, 0, -2.2))
	await _use(Vector3(2.75, 1.16, -3.25))
	await _ticks(520)
	_check(level.blast_door.is_open, "north lock opens with power")
	await _walk_to(Vector3(0, 0, -2.4))
	ok = await _walk_to(Vector3(0, 0, -10.4))
	_check(ok and absf(player.global_position.y) < 0.1, "steps onto the silo walkway")
	await _ticks(330)
	_check(level.silo_lights.all(func(l: Light3D) -> bool: return l.visible), "silo lights reveal the rocket")
	ok = true
	for i in range(1, 17):
		var a := TAU * i / 16.0
		ok = ok and await _walk_to(Vector3(sin(a) * 9.6, 0, -20 + cos(a) * 9.6), 8.0, 0.5)
	_check(ok and absf(player.global_position.y) < 0.1, "can circle the rocket on the walkway")

	print("-- study and secret")
	await _place(Vector3(-7.0, 0.05, 6.0), 90.0)
	await _use(Vector3(-8.25, 1.1, 5.8))
	await _ticks(80)
	ok = await _walk_to(Vector3(-9.8, 0, 6.0)) and await _walk_to(Vector3(-12.0, 0, 6.2))
	_check(ok, "enters the study")
	await _use(Vector3(-12.05, 0.8, 7.3))
	_check(player.controls_locked, "reading a document holds the player")
	await _ticks(10)
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _ticks(4)
	var release := InputEventAction.new()
	release.action = "interact"
	Input.parse_input_event(release)
	await _ticks(20)
	_check(not player.controls_locked, "closing the document releases the player")
	await _walk_to(Vector3(-12.6, 0, 3.4))
	await _use(Vector3(-12.58, 1.36, 2.46))
	await _ticks(220)
	_check(await _walk_to(Vector3(-13.0, 0, 0.6)), "secret shelf opens a way into the hidden room")
	Input.action_release("interact")


func _path_x(z: float) -> float:
	return 7.0 * sin((z - 19.0) * 0.06) * smoothstep(19.0, 36.0, z)
