extends "res://tests/virtual_player.gd"
## Plays the real game headlessly with key and mouse events and checks movement, interaction and the
## complete critical path of the level. Exit code = number of failed checks.
## Run: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

var level: WeatherStation
var failures := 0
var checks := 0
var _busy := false  ## The arsenal tests stage their enemies themselves.


func _ready() -> void:
	get_tree().set_meta("automation", true)
	_sandbox("test")
	if "city" in OS.get_cmdline_user_args():  # Only the last level.
		get_tree().set_meta("start_level", "res://world/city.scn")
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	get_tree().current_scene = self
	await _ticks(30)
	player = main.get("player")
	level = main.get("level") as WeatherStation
	if "city" in OS.get_cmdline_user_args():
		_busy = true
		await _city(player.weapons.owned.size())
		print("\n%d checks, %d failed" % [checks, failures])
		get_tree().quit(failures)
		return
	if "night" in OS.get_cmdline_user_args():  # Straight to the way back.
		_busy = true
		get_tree().set_meta("start_level", "res://world/city.scn")
		await _restart()
		var city := main.get("level") as City
		city.stage = City.Stage.REVEALED
		city.car.far = true
		city.car.position = city.car.stops[1]
		city.car.allow(true)
		city.night.fall()
		city.night.wake_archive()
		await _night_walk()
		print("\n%d checks, %d failed" % [checks, failures])
		get_tree().quit(failures)
		return
	if "crown" in OS.get_cmdline_user_args():
		_busy = true
		get_tree().set_meta("start_level", "res://world/crown.scn")
		await _restart()
		await _crown_walk()
		print("\n%d checks, %d failed" % [checks, failures])
		get_tree().quit(failures)
		return
	if "devices" in OS.get_cmdline_user_args():
		await _test_devices()
		print("\n%d checks, %d failed" % [checks, failures])
		get_tree().quit(failures)
		return
	if "menu" in OS.get_cmdline_user_args():
		await _test_menu()
		print("\n%d checks, %d failed" % [checks, failures])
		get_tree().quit(failures)
		return
	if "systems" in OS.get_cmdline_user_args():
		await _test_systems()
		await _test_robustness()
		await _test_windows()
		print("\n%d checks, %d failed" % [checks, failures])
		get_tree().quit(failures)
		return
	await _test_devices()
	await _test_movement()
	await _test_menu()
	await _test_combat()
	await _test_arsenal()
	await _test_systems()
	await _test_robustness()
	await _test_windows()
	await _test_playthrough()
	await _test_journey()
	print("\n%d checks, %d failed" % [checks, failures])
	get_tree().quit(failures)


func _check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", text])


func _place(position: Vector3, yaw_degrees := 0.0) -> void:
	player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position))
	await _ticks(20)


## Walks to a point like somebody at the keyboard: looks there with the mouse and holds the key. Returns false when stuck.
func _walk_to(target: Vector3, seconds := 12.0, radius := 0.25) -> bool:
	var reached := false
	var last := player.global_position
	var aside := 0
	for i in int(seconds * 60.0):
		if i % 45 == 44:  # Somebody strolling the same way: step around them.
			aside = 30 if player.global_position.distance_to(last) < 0.1 and Input.is_action_pressed("move_forward") else 0
			last = player.global_position
		aside -= 1
		if aside > 0:
			_press("move_right")
		else:
			_release("move_right")
		var offset := target - player.global_position
		offset.y = 0.0
		if offset.length() < radius:
			reached = true
			break
		var hunter := _visible_hunter() if not _busy else null
		if hunter:
			_release("move_forward")
			await _fight([String(hunter.name)], 20.0)
		if _turn(atan2(-offset.x, -offset.z), 0.0) < 40.0:
			_press("move_forward")
		else:
			_release("move_forward")  # Turn first, then walk.
		await get_tree().physics_frame
	_release("move_forward")
	_release("move_right")
	await _ticks(12)
	if not reached:
		print("      stuck at %v on the way to %v" % [player.global_position, target])
		print("      locked %s, paused %s, crouching %s, hands free %s, seated %s, health %.0f, float %.1f, press %.1f, velocity %v" % [player.controls_locked, get_tree().paused, player.is_crouching, player.hands_free(),
				player.is_seated(), player.health.current, player.get("_float_left"), player.get("_press_left"), player.velocity])
		print("      touching: ", range(player.get_slide_collision_count()).map(func(i: int) -> String: return str(player.get_slide_collision(i).get_collider())))
	return reached


func _use(target: Vector3, ticks := 3) -> void:
	await _ticks(6)
	await _aim(target)
	await _ticks(4)
	await _hold("interact", ticks)
	await _ticks(3)


## What the mouse and every single key do, through the overlay.
func _test_devices() -> void:
	print("-- mouse and keyboard")
	await _place(Vector3(-2.5, 0.05, 11.2), 0.0)
	player.view.pitch = 0.0
	var middle := get_viewport().get_visible_rect().size * 0.5
	await _slide_mouse(Vector2(200, 100))
	_check(absf(rad_to_deg(player.view.yaw) + 200.0 * Settings.mouse_sensitivity) < 0.5, "moving the mouse sideways turns the view (%.1f degrees)" % rad_to_deg(player.view.yaw))
	_check(rad_to_deg(player.view.pitch) < -5.0, "moving the mouse down looks down (%.1f degrees)" % rad_to_deg(player.view.pitch))
	var blocking: Array = []
	for control: Control in main.find_children("*", "Control", true, false):
		if control.is_visible_in_tree() and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			blocking.append(control)
	_check(blocking.is_empty(), "nothing on the overlay takes the mouse while playing %s" % [blocking])
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "crouch", "interact", "fire", "cast", "reload"]:
		var worked := false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				var press := event.duplicate() as InputEvent
				press.set("pressed", true)
				if press is InputEventMouseButton:
					press.position = middle
				Input.parse_input_event(press)
				await _ticks(2)
				worked = Input.is_action_pressed(action)
				var release := press.duplicate() as InputEvent
				release.set("pressed", false)
				Input.parse_input_event(release)
				await _ticks(2)
				break
		_check(worked, "key or button for %s works" % action)
	await _tap("pause")
	var yaw := player.view.yaw
	await _slide_mouse(Vector2(200, 0))
	_check(is_equal_approx(player.view.yaw, yaw), "the view stays still while the menu is open")
	await _tap("pause")
	await _ticks(60)


func _slide_mouse(way: Vector2) -> void:
	for i in 10:
		_move_mouse(way / 10.0)
		await get_tree().process_frame
	await get_tree().process_frame


func _test_movement() -> void:
	print("-- movement")
	await _place(Vector3(-2.5, 0.05, 11.2), 0.0)
	_check(player.is_on_floor(), "stands on the hall floor")
	_check((player.get_node("Footsteps") as Footsteps).surface_below() == "stone", "tile floor reports surface 'stone'")
	_press("move_forward")
	await _ticks(60)
	_check(absf(player.ground_speed() - player.config.walk_speed) < 0.15, "walk speed %.2f m/s" % player.ground_speed())
	_press("sprint")
	await _ticks(60)
	_check(absf(player.ground_speed() - player.config.sprint_speed) < 0.3, "sprint speed %.2f m/s" % player.ground_speed())
	_release("sprint")
	_release("move_forward")
	await _ticks(30)
	_check(player.ground_speed() < 0.05, "comes to rest after releasing input")

	var floor_y := player.global_position.y
	var peak := 0.0
	_press("jump")
	for i in 60:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y - floor_y)
	_release("jump")
	_check(absf(peak - player.config.jump_height) < 0.12, "jump height %.2f m" % peak)
	_check(player.is_on_floor(), "lands again")

	await _place(Vector3(7.6, 0.05, -1.5), -90.0)
	(level.get_node("Crate") as Node3D).global_position = Vector3(2, 0.4, 9)
	await _ticks(10)
	await _place(Vector3(7.3, 0.05, -1.5), -90.0)
	await _hold("move_forward", 60)
	_check(player.global_position.x < 8.1, "crawlway blocks a standing player")
	_press("crouch")
	await _ticks(30)
	await _hold("move_forward", 25)
	_release("crouch")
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
	await _look(180.0)
	_press("move_forward")
	for i in 110:
		await get_tree().physics_frame
		airborne = 0 if player.grounded else airborne + 1
		stayed = stayed and airborne < 3
	_release("move_forward")
	_check(stayed and player.global_position.y < 2.0, "walks down the stairs without hopping")

	var crate := level.get_node("Crate") as Carryable
	crate.global_position = Vector3(2, 0.4, 9)
	crate.linear_velocity = Vector3.ZERO
	await _place(Vector3(2, 0.05, 10.4), 0.0)
	await _use(crate.global_position)
	var interactor := player.get_node("Interactor") as Interactor
	await _look(rad_to_deg(player.view.yaw))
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
	await _restart()  # Earlier parts have been inside the house.
	await _tap("pause")
	_check(get_tree().paused, "escape pauses the game")
	await _tap("pause")
	_check(not get_tree().paused, "escape resumes the game")
	var hud := main.get_children().filter(func(n: Node) -> bool: return n is Hud)[0] as Hud
	var column := (hud.get("_menu") as Control).get_child(0).get_child(0) as Control
	await _place(level.spawn.global_position)
	await _quest("Geh zu dem verlassenen Haus")
	await _place(Vector3(0.2, 0.05, 10))
	await _quest("Stell im Maschinenraum den Strom an")
	_check(column.get_combined_minimum_size().y < 1060.0, "the menu fits on the screen (%.0f of 1080)" % column.get_combined_minimum_size().y)
	level.circuit.energize()
	await _quest("Die Schleuse braucht Druck")
	level.pressure.energize()
	await _quest("Die Schleuse hat Druck")
	level.set("_revealed", true)
	await _quest("Zur Rakete fehlt die Brücke")
	level.launch.energize()
	await _quest("Geh über die Brücke")
	for place: Array in [["ascent", "Mach die Startprüfung"], ["city", "Finde deine Mutter"], ["crown", ""]]:
		get_tree().set_meta("start_level", "res://world/%s.scn" % place[0])
		await _restart()
		await _quest(place[1])
	get_tree().remove_meta("start_level")
	await _restart()


## The pause menu names the current errand.
func _quest(beginning: String) -> void:
	await _ticks(10)
	await _tap("pause")
	var hud := main.get_children().filter(func(n: Node) -> bool: return n is Hud)[0] as Hud
	var part := hud.get("_menu_goal") as Control
	var text := (part.get_child(1) as Label).text
	_check(get_tree().paused and part.is_visible_in_tree() and not text.is_empty() and text.begins_with(beginning), "the menu shows the errand: %s" % text)
	await _tap("pause")


func _test_playthrough() -> void:
	print("-- playthrough")
	var crate := level.get_node("Crate") as Carryable
	crate.global_transform = Transform3D(Basis.IDENTITY, Vector3(7.45, 0.36, -1.5))
	crate.linear_velocity = Vector3.ZERO
	crate.angular_velocity = Vector3.ZERO
	player.teleport(level.spawn.global_transform)
	await _ticks(30)
	await _station()
	await _study()


## From the first step in the snow to the bridge in front of the rocket.
func _station() -> void:
	var crate := level.get_node("Crate") as Carryable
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
	await _look(180.0)  # Away from the crawlway, past the gallery column.
	await _ticks(60)
	await _hold("throw", 3)
	await _ticks(60)
	_press("crouch")
	ok = await _walk_to(Vector3(7.6, 0, -1.5), 5.0, 0.15) and await _walk_to(Vector3(9.4, 0, -1.5), 5.0)
	_release("crouch")
	_check(ok, "crawls into the machine room")
	await _walk_to(Vector3(10.9, 0, -1.7))
	await _use(Vector3(11.0, 0.82, -2.45))
	_check(player.weapons.current != null and player.weapons.magazines[player.weapons.current] == 6, "picks up the revolver")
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
	await _ticks(30)
	_check(not level.blast_door.is_open and level.blast_door.panel.enabled, "north lock still refuses without pressure")
	await _pump_house()
	await _walk_to(Vector3(3.6, 0, 0.6))
	await _walk_to(Vector3(2.75, 0, -2.2))
	await _use(Vector3(2.75, 1.16, -3.25))
	await _ticks(520)
	_check(level.blast_door.is_open, "north lock opens with power")
	await _walk_to(Vector3(0, 0, -2.4))
	await _walk_to(Vector3(0.6, 0, -6.4))
	await _use(Vector3(1.42, 0.88, -6.9))
	_check(player.weapons.owned.size() == 2 and player.weapons.current.pellets > 1, "takes the shotgun from the lock")
	ok = await _walk_to(Vector3(0, 0, -10.4))
	_check(ok and absf(player.global_position.y) < 0.1, "steps onto the silo walkway")
	await _ticks(330)
	_check(level.silo_lights.all(func(l: Light3D) -> bool: return l.visible), "silo lights reveal the rocket")
	await _silo()


func _study() -> void:
	print("-- study and secret")
	await _place(Vector3(-7.0, 0.05, 6.0), 90.0)
	await _use(Vector3(-8.25, 1.1, 5.8))
	await _ticks(80)
	var ok := await _walk_to(Vector3(-9.8, 0, 6.0)) and await _walk_to(Vector3(-12.0, 0, 6.2))
	_check(ok, "enters the study")
	await _use(Vector3(-12.05, 0.8, 7.3))
	_check(player.controls_locked, "reading a document holds the player")
	await _ticks(10)
	await _tap("interact")
	await _ticks(20)
	_check(not player.controls_locked, "closing the document releases the player")
	await _walk_to(Vector3(-12.6, 0, 3.4))
	await _use(Vector3(-12.58, 1.36, 2.46))
	await _ticks(220)
	_check(await _walk_to(Vector3(-13.0, 0, 0.6)), "secret shelf opens a way into the hidden room")


func _path_x(z: float) -> float:
	return 7.0 * sin((z - 19.0) * 0.06) * smoothstep(19.0, 36.0, z)


# --- combat -------------------------------------------------------------------------------------

func _enemy(node_name: String) -> Enemy:
	return (main.get("level") as Node).get_node(node_name) as Enemy


func _put(enemy: Enemy, position: Vector3, yaw_degrees: float, passive := true) -> void:
	enemy.global_position = position
	enemy.rotation.y = deg_to_rad(yaw_degrees)
	enemy.velocity = Vector3.ZERO
	enemy.health.current = enemy.health.maximum
	enemy.senses.awareness = 0.0
	enemy.senses.unseen_for = 99.0
	enemy.stun_left = 0.0
	enemy.stun_electric = false
	enemy.route.clear()
	enemy.change_state(&"patrol")
	enemy.senses.process_mode = Node.PROCESS_MODE_DISABLED if passive else Node.PROCESS_MODE_INHERIT
	enemy.reset_physics_interpolation()


## Runs on a second copy of the level so the playthrough starts from an untouched one.
func _test_combat() -> void:
	print("-- combat")
	var first := _enemy("CollectorPump")
	var second := _enemy("CollectorHall")
	_check(second.dormant and not second.visible, "encounter enemies wait for their cue")
	_put(first, Vector3(14.6, 0.02, 9.5), 180.0)
	await _place(Vector3(14.6, 0.05, 18.0), 0.0)
	player.weapons.give(load("res://data/weapons/revolver.tres"), 12)
	await _ticks(40)
	var full := first.health.maximum
	await _aim(first.global_position + Vector3.UP * 1.35)
	await _ticks(2)
	await _hold("fire", 3)
	await _ticks(3)
	var body_damage := full - first.health.current
	_check(body_damage > 30.0 and body_damage < 40.0, "body shot takes %.0f of %.0f health" % [body_damage, full])
	_check(player.weapons.magazines[player.weapons.current] == 5, "a shot uses one round")
	_check(first.state_name == &"stunned" or first.is_hunting(), "a hit makes the enemy flinch")
	_put(first, Vector3(14.6, 0.02, 9.5), 180.0)
	await _ticks(50)
	await _aim(first.global_position + Vector3.UP * 1.79)
	await _ticks(2)
	await _hold("fire", 3)
	await _ticks(3)
	_check(full - first.health.current > body_damage * 2.0, "head shot takes %.0f" % (full - first.health.current))
	await _hold("reload", 3)
	await _ticks(150)
	_check(player.weapons.magazines[player.weapons.current] == 6 and player.weapons.reserve["revolver"] == 10, "reloading refills the cylinder from the reserve")

	_put(first, Vector3(14.6, 0.02, 9.5), 0.0, false)  # Looking away from the player.
	await _ticks(90)
	_check(not first.is_hunting(), "does not see a quiet player behind it")
	Events.noise_made.emit(Vector3(12.5, 0, 17.5), 12.0, player)
	await _ticks(3)
	_check(first.state_name == &"investigate", "investigates a noise")
	var moved := first.global_position
	await _ticks(90)
	_check(first.global_position.distance_to(moved) > 0.8, "walks towards the noise")
	_put(first, Vector3(14.6, 0.02, 9.5), 180.0, false)
	var ticks := 0
	while not first.is_hunting() and ticks < 240:
		ticks += 1
		await get_tree().physics_frame
	_check(first.is_hunting() and ticks > 8, "spots a visible player after %.1f s" % (ticks / 60.0))
	var before := player.health.current
	ticks = 0
	while player.health.current == before and ticks < 600:
		ticks += 1
		await get_tree().physics_frame
	_check(player.health.current < before, "reaches the player and strikes after %.1f s" % (ticks / 60.0))

	print("-- ability")
	player.health.heal(100.0)
	player.abilities.learn(load("res://data/abilities/shock.tres"))
	second.set("dormant", false)
	second.call("_set_dormant", false)
	_put(first, Vector3(14.6, 0.02, 9.5), 180.0)
	_put(second, Vector3(12.0, 0.02, 9.5), 180.0)
	await _place(Vector3(14.6, 0.05, 18.0), 0.0)
	await _aim(first.global_position + Vector3.UP * 1.3)
	await _ticks(2)
	await _hold("cast", 3)
	await _ticks(4)
	_check(first.stun_electric and first.health.current < full, "electricity hurts and stuns")
	_check(second.stun_electric, "electricity jumps to a second enemy")
	_check(player.abilities.energy < 76.0, "casting costs residuum")
	var shocked := first.health.current
	await _aim(first.global_position + Vector3.UP * 1.35)
	await _ticks(20)
	await _hold("fire", 3)
	await _ticks(3)
	_check(shocked - first.health.current > body_damage * 1.3, "shocked enemies take more damage")
	_put(first, Vector3(10.6, -0.12, 12.0), 180.0)
	_put(second, Vector3(16.4, 0.02, 10.0), 180.0)
	await _place(Vector3(14.6, 0.05, 18.0), 0.0)
	await _ticks(50)
	await _aim(Vector3(14.6, -0.03, 14.6))
	await _ticks(2)
	await _hold("cast", 3)
	await _ticks(4)
	_check(first.stun_electric and not second.stun_electric, "water carries the shock to whoever stands in it")
	_check(player.health.current == player.health.maximum, "a player beside the water is safe")

	var lethal := Damage.new(999.0, Damage.Type.PHYSICAL, player)
	lethal.apply_to(first)
	await _ticks(5)
	_check(first.state_name == &"dead" and first.collision_layer == 0, "enemies die")
	await _walk_to(Vector3(14.6, 0, 16.6), 3.0)
	var corpse := first.global_position - first.global_basis.z * 0.75
	corpse.y = 0.0
	_check(await _walk_to(corpse, 6.0), "a body on the floor does not block the way")
	player.set_checkpoint(Transform3D(Basis.IDENTITY, Vector3(12.5, 0.05, 1.5)))
	Damage.new(999.0, Damage.Type.MELEE, second).apply_to(player)
	await _ticks(10)
	_check(player.is_dead() and player.controls_locked, "the player can die")
	await _ticks(230)
	_check(not player.is_dead() and not player.controls_locked and player.global_position.distance_to(Vector3(12.5, 0, 1.5)) < 0.3,
			"wakes up at the last checkpoint")

	await _restart()


func _visible_hunter() -> Enemy:
	if player.weapons.current == null or player.is_dead():
		return null
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if e.is_hunting() and e.senses.sees_target and e.global_position.distance_to(player.global_position) < 9.0:
			return e
	return null


## Fights like a moderately careful human: aims at the chest, fires, backs off, reloads.
func _fight(names: Array, seconds: float, quiet := false) -> bool:
	var enemies: Array = names.map(func(n: String) -> Enemy: return _enemy(n))
	var reaction := 0
	for i in int(seconds * 60.0):
		var target: Enemy = null
		for e: Enemy in enemies:
			if e.dormant or e.health.is_dead() or player.is_dead():
				continue
			var query := PhysicsRayQueryParameters3D.create(player.view.camera.global_position, e.global_position + Vector3.UP * 1.3, 1)
			if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty() \
					and (target == null or e.global_position.distance_to(player.global_position) < target.global_position.distance_to(player.global_position)):
				target = e
		if enemies.all(func(e: Enemy) -> bool: return e.health.is_dead()):
			_release("move_back")
			return true
		_release("fire")
		if target:
			reaction += 1
			_steer(target.global_position + Vector3.UP * 1.3)
			if reaction > 30 and i % 32 == 0:
				_press("fire")
			if target.global_position.distance_to(player.global_position) < 3.0:
				_press("move_back")
			else:
				_release("move_back")
		else:
			reaction = 0
			_release("move_back")
		await get_tree().physics_frame
	_release("fire")
	_release("move_back")
	if quiet:
		return false
	for e: Enemy in enemies:
		print("      %s %s at %v, health %.0f" % [e.name, e.state_name, e.global_position, e.health.current])
	return false


func _pump_house() -> void:
	print("-- pump house")
	await _walk_to(Vector3(6.8, 0, 3.0))
	await _walk_to(Vector3(9.4, 0, 3.0))
	await _walk_to(Vector3(10.6, 0, 3.2))
	await _walk_to(Vector3(10.7, 0, 5.9))
	await _walk_to(Vector3(12.4, 0, 6.3))
	await _use(Vector3(12.5, 1.1, 7.25))
	await _ticks(80)
	_check((level.get_node("PumpDoor") as HingedDoor).is_open, "opens the pump house")
	_check(await _fight(["CollectorPump"], 40.0), "beats the first collector (health left: %.0f)" % player.health.current)
	var ok := await _walk_to(Vector3(12.5, 0, 9.3)) and await _walk_to(Vector3(9.9, 0.9, 9.3))
	_check(ok and player.global_position.y > 0.8, "climbs the control platform")
	await _walk_to(Vector3(9.3, 0.9, 9.0))
	await _use(Vector3(9.1, 2.0, 8.0), 75)
	_check(player.abilities.current != null, "opens the vessel and learns the ability")
	await _ticks(60)
	await _walk_to(Vector3(10.3, 0.9, 9.6))
	await _aim(Vector3(15.9, 1.35, 13.5))
	await _ticks(4)
	await _hold("cast", 3)
	await _ticks(10)
	_check(level.pressure.energized, "a shock closes the relay and starts the pump")
	var started := Time.get_ticks_msec()
	_check(await _fight(["CollectorGateA", "CollectorGateB"], 90.0), "survives the gate assault (health left: %.0f, rounds left: %d)"
			% [player.health.current, player.weapons.magazines[player.weapons.current] + player.weapons.reserve["revolver"]])
	print("      fight simulated in %d ms real time" % (Time.get_ticks_msec() - started))
	_check((level.get_node("PumpGate") as HingedDoor).is_open, "the collectors broke the gate open")
	if player.global_position.y > 0.5:
		await _walk_to(Vector3(10.3, 0.9, 9.4))
	await _walk_to(Vector3(12.5, 0, 9.3))
	await _walk_to(Vector3(12.45, 0, 6.2))
	await _walk_to(Vector3(10.7, 0, 5.9))
	await _walk_to(Vector3(10.6, 0, 3.2))
	await _walk_to(Vector3(9.4, 0, 3.0))
	await _walk_to(Vector3(6.8, 0, 3.0))
	_check(await _fight(["CollectorHall"], 40.0), "beats the collector in the hall")
	if player.global_position.x > 7.5:  # The fight may have pushed us back through the doorway.
		await _walk_to(Vector3(9.6, 0, 3.0))
		await _walk_to(Vector3(6.8, 0, 3.0))


# --- milestone 3 --------------------------------------------------------------------------------

func _restart(load_save := false) -> void:
	main.free()
	if load_save:
		get_tree().set_meta("load_save", true)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await _ticks(30)
	player = main.get("player")
	level = main.get("level") as WeatherStation  # Null in the ascent.


func _wake(node_name: String, position: Vector3, yaw: float, passive := true) -> Enemy:
	var enemy := _enemy(node_name)
	enemy.call("_set_dormant", false)
	_put(enemy, position, yaw, passive)
	return enemy


func _ring(degrees: float, radius: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a) * radius, 0.02, -20 + cos(a) * radius)


func _tap(action: String) -> void:
	await _hold(action, 3)
	await _ticks(3)


func _test_arsenal() -> void:
	print("-- arsenal")
	_busy = true
	var pump := _enemy("CollectorPump")
	_put(pump, Vector3(16.4, 0.02, 18.6), 180.0)
	var dummy := _wake("CollectorHall", Vector3(-3.5, 0.02, 2.0), 180.0)
	dummy.health.maximum = 400.0
	dummy.health.current = 400.0
	await _place(Vector3(-3.5, 0.05, 6.0), 0.0)
	var revolver: WeaponData = load("res://data/weapons/revolver.tres")
	var shotgun: WeaponData = load("res://data/weapons/shotgun.tres")
	var flare: WeaponData = load("res://data/weapons/flare_gun.tres")
	player.weapons.give(revolver, 12)
	player.weapons.give(shotgun, 8)
	player.weapons.give(flare, 4)
	await _tap("weapon_1")
	_check(player.weapons.current == revolver, "key 1 selects the revolver")
	await _tap("weapon_next")
	_check(player.weapons.current == shotgun, "the wheel moves on to the shotgun")
	await _ticks(50)
	await _aim(dummy.global_position + Vector3.UP * 1.25)
	seed(7)  # The spread is random, the check should not be.
	await _tap("fire")
	var near := dummy.health.maximum - dummy.health.current
	_check(near > 60.0, "shotgun at 4 m takes %.0f" % near)
	_put(dummy, Vector3(-3.5, 0.02, -3.0), 180.0)
	await _place(Vector3(-3.5, 0.05, 6.8), 0.0)
	await _ticks(40)
	await _aim(dummy.global_position + Vector3.UP * 1.25)
	seed(8)
	await _tap("fire")
	var far := dummy.health.maximum - dummy.health.current
	_check(far < near * 0.95, "shotgun at 10 m takes only %.0f" % far)
	await _tap("reload")
	await _ticks(150)
	_check(player.weapons.magazines[shotgun] == 2, "shotgun reloads both barrels")
	_put(dummy, Vector3(-3.5, 0.02, 2.0), 180.0)
	await _tap("weapon_3")
	await _ticks(50)
	await _aim(dummy.global_position + Vector3.UP * 1.3)
	await _tap("fire")
	await _ticks(25)
	var hit := dummy.health.maximum - dummy.health.current
	_check(hit > 40.0 and dummy.has_node("Burning"), "a flare hits for %.0f and sets the target on fire" % hit)
	await _ticks(90)
	_check(dummy.health.maximum - dummy.health.current > hit + 8.0, "fire keeps hurting")
	_put(dummy, Vector3(10.6, -0.12, 12.0), 180.0)
	Burning.ignite(dummy, 5.0, player)
	await _ticks(8)
	_check(not dummy.has_node("Burning"), "water puts the fire out")

	print("-- fire and telekinesis")
	player.abilities.learn(load("res://data/abilities/fire.tres"))
	player.abilities.learn(load("res://data/abilities/telekinesis.tres"))
	_check(player.abilities.current is TelekinesisAbility, "a new ability goes straight to the hand")
	await _tap("ability_next")
	_check(player.abilities.current is FireAbility, "Q switches the ability")
	_put(dummy, Vector3(-3.5, 0.02, 2.0), 180.0)
	await _place(Vector3(-3.5, 0.05, 6.5), 0.0)
	await _aim(dummy.global_position + Vector3.UP * 1.3)
	await _ticks(30)
	await _tap("cast")
	_check(dummy.has_node("Burning") and player.abilities.energy < 75.0, "the fire ability ignites an enemy")
	_put(dummy, Vector3(-3.5, 0.02, -1.0), 180.0)
	dummy.get_node("Burning").free()
	await _tap("ability_next")
	var crate := level.get_node("Crate") as Carryable
	crate.linear_velocity = Vector3.ZERO
	crate.global_position = Vector3(-2.2, 0.4, 3.6)
	await _ticks(50)
	await _aim(crate.global_position)
	await _ticks(3)
	await _tap("cast")
	await _ticks(60)
	await _look(rad_to_deg(player.view.yaw))
	await _ticks(60)
	var hold := player.view.camera.global_position + player.view.forward() * 2.4
	_check(crate.global_position.distance_to(hold) < 0.6, "telekinesis pulls a crate in front of the player")
	_put(dummy, Vector3(-3.5, 0.02, -1.0), 180.0)
	await _ticks(4)
	await _aim(dummy.global_position + Vector3.UP * 1.3)
	await _tap("cast")
	await _ticks(45)
	_check(dummy.health.current < dummy.health.maximum - 20.0, "a hurled crate takes %.0f" % (dummy.health.maximum - dummy.health.current))
	var fuel := level.get_node("Fuel") as Carryable
	crate.global_position = Vector3(3.0, 0.4, 8.0)
	fuel.global_position = Vector3(-2.8, 0.32, -0.8)
	fuel.linear_velocity = Vector3.ZERO
	_put(dummy, Vector3(-3.5, 0.02, -1.0), 180.0)
	await _place(Vector3(-3.5, 0.05, 6.8), 0.0)
	await _tap("weapon_1")
	await _ticks(50)
	var unhurt := player.health.current
	await _aim(fuel.global_position)
	await _ticks(3)
	await _tap("fire")
	await _ticks(40)
	_check(not is_instance_valid(fuel) and dummy.health.current < dummy.health.maximum - 60.0 and player.health.current == unhurt,
			"a shot fuel canister explodes and takes %.0f" % (dummy.health.maximum - dummy.health.current))

	print("-- ranged enemy")
	Damage.new(999.0, Damage.Type.PHYSICAL, player).apply_to(dummy)
	level.alarm.energized = true
	var weigher := _wake("WeigherA", _ring(120.0, 9.2), 0.0, false)
	var mask := weigher.find_child("Porcelain", true, false) as MeshInstance3D
	var living := weigher.find_child("Face", true, false) as MeshInstance3D
	_check(mask != null and living != null and living.get_blend_shape_count() >= 9, "a hunter has a living face behind the porcelain")
	await _place(_ring(75.0, 9.2), 0.0)
	weigher.senses.alert(player.global_position)
	weigher.change_state(&"chase")
	var before := player.health.current
	var bolts := 0
	var hidden := false
	var ticks := 0
	while ticks < 1500 and (bolts < 2 or not hidden or player.health.current == before):
		ticks += 1
		await get_tree().physics_frame
		if player.health.current < 60.0:
			player.health.heal(100.0)
			before = 0.0
		bolts = maxi(bolts, weigher.data.shots_per_cover - weigher.shots_left)
		hidden = hidden or (weigher.shots_left <= 0 and not weigher.senses.sees_target)
	_check(player.health.current != before, "the weigher shoots and hits a player who stands still")
	_check(hidden, "the weigher hides after its shots (%.1f s)" % (ticks / 60.0))
	_put(weigher, _ring(120.0, 9.2), 0.0)

	print("-- save and load")
	player.health.heal(200.0)
	Damage.new(15.0, Damage.Type.PHYSICAL, null).apply_to(player)
	player.apply_upgrade("health", 25.0)
	player.apply_upgrade("res://data/weapons/revolver.tres", 0.25)
	level.circuit.energize()
	level.pressure.energize()
	var door := level.get_node("PumpDoor") as HingedDoor
	door.force_open(player)
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		e.senses.process_mode = Node.PROCESS_MODE_DISABLED
		e.stun_left = 0.0
		e.change_state(&"patrol")
	await _place(Vector3(3.0, 0.05, 6.0), 40.0)
	await _ticks(90)
	(level.get_node("RevolverPickup") as Node).free()
	crate.global_position = Vector3(5.0, 0.4, 8.0)
	await _ticks(40)
	var life := player.health.current
	var stood := player.global_position
	var rounds: int = player.weapons.reserve["revolver"]
	SaveGame.forget_request()
	_check(SaveGame.is_safe(player) and SaveGame.write(level, player) and SaveGame.write(level, player), "writes a save, twice over the same file")
	await _restart(true)
	_check(player.global_position.distance_to(stood) < 0.2, "loading puts the player back")
	_check(absf(player.health.current - life) < 0.1 and player.health.maximum == 125.0, "health and its upgrade survive")
	_check(player.weapons.owned.size() == 3 and player.weapons.current == revolver and player.weapons.reserve["revolver"] == rounds
			and player.weapons.power[revolver] == 1.25, "weapons, ammunition and upgrade survive")
	_check(player.abilities.owned.size() == 2, "abilities survive")
	_check(level.circuit.energized and level.pressure.energized and (level.get_node("PumpDoor") as HingedDoor).is_open, "circuits and doors survive")
	_check(not level.has_node("RevolverPickup") and not level.has_node("CollectorHall") and level.has_node("CollectorPump"), "taken items and dead enemies stay gone")
	_check(level.get_node("Crate").global_position.distance_to(Vector3(5.0, 0.3, 8.0)) < 0.4, "moved props stay where they were")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path))

	print("-- satchel")
	await _tap("inventory")
	_check(get_tree().paused, "tab opens the satchel")
	await _tap("inventory")
	_check(not get_tree().paused, "tab closes it again")
	await _restart()
	_busy = false


## Walks the ring the short way round, following its curve.
func _round(from: float, to: float, radius := 8.95) -> bool:
	var ok := true
	var steps := maxi(ceili(absf(to - from) / 15.0), 1)
	for i in steps + 1:
		ok = ok and await _walk_to(_ring(lerpf(from, to, float(i) / steps), radius), 8.0, 0.45)
	return ok


func _angle() -> float:
	return fposmod(rad_to_deg(atan2(player.global_position.x, player.global_position.z + 20.0)), 360.0)


## Hunts down the named enemies: walks towards the nearest one and shoots whatever comes into view.
func _clear_ring(names: Array, seconds: float) -> bool:
	var deadline := int(seconds * 60.0)
	var spent := 0
	while spent < deadline:
		var alive := names.map(_enemy).filter(func(e: Enemy) -> bool: return not e.health.is_dead())
		if alive.is_empty():
			return true
		if player.is_dead():
			await _ticks(260)
			spent += 260
			continue
		if player.weapons.magazines[player.weapons.current] + player.weapons.reserve.get(player.weapons.current.ammo_type, 0) == 0:
			for w in player.weapons.owned:
				if player.weapons.magazines[w] + player.weapons.reserve.get(w.ammo_type, 0) > 0:
					player.weapons.equip(w)
			await _ticks(40)
		var start := Engine.get_physics_frames()
		if not await _fight(alive.map(func(e: Enemy) -> String: return String(e.name)), 4.0, true):
			var goal: Vector3 = alive[0].global_position
			if player.global_position.z > -10.0:
				await _walk_to(Vector3(0, 0, -7.6), 3.0)
				await _walk_to(Vector3(0, 0, -10.8), 3.0)
			if goal.z < -9.0:
				var there := fposmod(rad_to_deg(atan2(goal.x, goal.z + 20.0)), 360.0)
				var turn := wrapf(there - _angle(), -180.0, 180.0)
				await _walk_to(_ring(_angle() + clampf(turn, -18.0, 18.0), 8.95), 2.0, 0.45)
		spent += Engine.get_physics_frames() - start
	return false


func _silo() -> void:
	print("-- silo")
	await _ticks(60)
	_check(level.alarm.energized, "the lights wake the first wave")
	_check(await _clear_ring(["WeigherA", "WeigherB", "CollectorSilo"], 200.0), "beats the first silo wave (health left: %.0f)" % player.health.current)
	if player.global_position.z > -10.0:
		await _walk_to(Vector3(0, 0, player.global_position.z), 3.0)
		await _walk_to(Vector3(0, 0, -10.8), 3.0)
	var a := _angle()
	_check(await _round(a, 180.0) and absf(player.global_position.y) < 0.1, "walks round the rocket")
	await _use(_ring(180.0, 10.5) + Vector3.UP * 1.1, 75)
	_check(player.abilities.current is FireAbility, "opens the fire vessel")
	await _round(180.0, 270.0)
	await _ticks(60)
	await _aim(Vector3(-11.5, 1.2, -20))
	await _ticks(4)
	await _tap("cast")
	await _ticks(160)
	_check(not level.has_node("Ice"), "fire melts the ice")
	var ok := await _walk_to(Vector3(-12.2, 0, -20)) and await _walk_to(Vector3(-15.2, 0, -20.0)) and await _walk_to(Vector3(-15.9, 0, -17.6))
	_check(ok, "enters the control room")
	await _use(Vector3(-16.0, 1.0, -16.45), 75)
	_check(player.abilities.current is TelekinesisAbility, "opens the vessel in the control room")
	await _walk_to(Vector3(-15.0, 0, -22.4))
	await _use(Vector3(-14.1, 1.04, -23.3))
	_check(player.weapons.owned.size() == 3, "takes the flare gun")
	await _walk_to(Vector3(-15.0, 0, -20.0))
	await _walk_to(Vector3(-12.2, 0, -20))
	await _round(270.0, 235.0)
	var fuse := level.get_node("Fuse") as Carryable
	await _aim(fuse.global_position)
	await _ticks(4)
	await _tap("cast")
	await _ticks(80)
	_check(fuse.global_position.distance_to(player.global_position) < 3.4, "telekinesis brings the fuse across the shaft")
	for step in range(235, 65, -10):
		await _walk_to(_ring(step, 8.95), 5.0, 0.45)
		if is_instance_valid(fuse) and player.abilities.current.get("held") != fuse:
			print("      lost the fuse at %d: %v" % [step, fuse.global_position])
			break
	await _aim(_ring(74.0, 10.3) + Vector3.UP * 1.25)
	await _ticks(60)
	if is_instance_valid(fuse) and not level.launch.energized:
		await _tap("cast")
		await _ticks(30)
	_check(level.launch.energized, "the fuse closes the bridge circuit")
	_check(await _clear_ring(["LaunchA", "LaunchB", "LaunchC"], 200.0), "beats the second wave (health left: %.0f)" % player.health.current)
	await _ticks(300)
	a = _angle()
	await _round(a if a < 270.0 else a - 360.0, 90.0)
	_check(await _walk_to(Vector3(3.9, 0, -20), 6.0), "walks across the bridge")


## Waits until `condition` holds. Returns false after `seconds`.
func _until(condition: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if condition.call():
			return true
		await get_tree().physics_frame
	return false


## Milestone 4: through the hatch, launch, storm, glide, and out into the city.
func _test_journey() -> void:
	print("-- journey")
	_busy = true
	await _place(Vector3(3.9, 0.05, -20), 90.0)
	var weapons := player.weapons.owned.size()
	await _use(Vector3(2.66, 1.05, -20), 75)
	var deadline := Time.get_ticks_msec() + 30000  # Loading takes real time, the test runs faster than that.
	while not main.get("level") is Ascent and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	_check(main.get("level") is Ascent, "the hatch leads into the rocket")
	var ascent := main.get("level") as Ascent
	if ascent == null:
		return
	await _ticks(120)
	_check(player.is_on_floor() and player.stowed and not player.controls_locked, "stands in the cabin, weapon put away")
	_check(weapons == 3 and player.weapons.owned.size() == weapons, "keeps the weapons on the journey")
	var rounds: Dictionary = player.weapons.magazines.duplicate()
	await _tap("fire")
	await _ticks(20)
	_check(player.weapons.magazines == rounds, "cannot shoot inside the cabin")
	await _restart(true)
	await _flight(weapons)


func _flight(weapons: int) -> void:
	var ascent := main.get("level") as Ascent
	_check(ascent != null and ascent.phase == Ascent.Phase.GROUND and player.stowed, "continuing before the launch returns to the cabin")
	if ascent == null:
		return
	await _use(ascent.seat_use.get_parent().global_position + Vector3(0, 0.8, 0.1))
	_check(not player.is_seated(), "the seat waits for the checks")
	for control: RocketControl in [ascent.gyro, ascent.valve]:
		var spot := control.interactable.get_parent() as Node3D
		var flat := Vector3(spot.global_position.x, 0, spot.global_position.z)
		await _walk_to(flat.normalized() * 1.45, 5.0)
		await _use(spot.global_position)
		_check(control.done, "uses %s" % control.name)
	await _walk_to(Vector3(1.35, 0, -0.2), 5.0)
	await _walk_to(Vector3(0.1, 0, -0.6), 5.0)
	await _use((ascent.dome_lever.interactable.get_parent() as Node3D).global_position)
	_check(ascent.dome_lever.done and ascent.seat_use.enabled, "opens the dome; the seat is ready")
	await _use(ascent.seat_use.get_parent().global_position + Vector3(0, 0.8, 0.0))
	await _ticks(90)
	_check(player.is_seated(), "sits down")
	await _hold("move_forward", 40)
	_check(player.is_seated(), "walking keys do not pull the player out of the seat")
	await _use((ascent.ignition.interactable.get_parent() as Node3D).global_position)
	_check(ascent.phase == Ascent.Phase.COUNTDOWN, "ignition starts the countdown")
	var yaw := player.view.yaw
	await _look(rad_to_deg(yaw + 0.8))
	await _ticks(10)
	_check(absf(player.view.yaw - yaw - 0.8) < 0.1, "can look around during the launch")
	_check(await _until(func() -> bool: return ascent.altitude > 60.0, 60.0), "the rocket leaves the silo")
	_check(await _until(func() -> bool: return ascent.phase == Ascent.Phase.HEAVY, 60.0), "grows too heavy inside the storm")
	await _ticks(600)
	_check(ascent.phase == Ascent.Phase.HEAVY, "waits for the player to let go")
	await _use((ascent.ballast.interactable.get_parent() as Node3D).global_position)
	_check(ascent.phase == Ascent.Phase.BREAKTHROUGH, "releases the ballast")
	_check(await _until(func() -> bool: return ascent.phase == Ascent.Phase.GLIDE, 20.0) and ascent.city.visible, "breaks through the clouds")
	_check(await _until(func() -> bool: return ascent.phase == Ascent.Phase.DOCKED and not player.is_seated(), 70.0), "docks at Aurelia")
	await _ticks(60)
	_check(player.is_on_floor(), "stands up from the seat")
	await _walk_to(Vector3(1.3, 0, -0.6), 5.0)
	await _walk_to(Vector3(1.55, 0, 0), 5.0)
	await _use((ascent.hatch_use.get_parent() as Node3D).global_position + Vector3(0, 0.0, 0))
	_check(ascent.phase == Ascent.Phase.CITY, "opens the hatch")
	await _ticks(230)
	_check(await _walk_to(Vector3(12.0, 0, 0), 15.0), "walks down the gangway into the city")
	await _doorway(ascent)
	var words := [""]
	Events.subtitle_requested.connect(func(who: String, text: String, _s: float) -> void: words[0] = who + text)
	await _use(Vector3(13.4, 1.3, -1.9))
	_check(words[0].begins_with("EMPFANGSDAME"), "a resident answers")
	await _use(Vector3(13.4, 1.3, -1.9))
	SaveGame.request()
	await _ticks(30)
	_check(FileAccess.file_exists(SaveGame.path), "saves in the city")
	var before := player.global_position
	await _restart(true)
	await _square(weapons, before)


## The hatch must let people through, not only along its middle, and nothing may be drawn across it.
func _doorway(ascent: Ascent) -> void:
	for z: float in [-0.15, 0.0, 0.15, -0.2, 0.2]:
		await _place(Vector3(1.3, 0.05, z))
		var out := await _walk_to(Vector3(4.4, 0, z), 6.0)
		_check(out and await _walk_to(Vector3(1.3, 0, z), 6.0), "passes the hatch both ways at z %.2f" % z)
	var free := AABB(Vector3(2.0, 0.1, -0.44), Vector3(0.9, 1.75, 0.88))  # Between the posts and below the lintel.
	var crossing := PackedStringArray()
	for part: MeshInstance3D in ascent.find_children("*", "MeshInstance3D", true, false):
		if part.get_parent() != ascent or not (part.global_transform * part.get_aabb()).intersects(free):
			continue
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var middle := part.global_transform * ((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
			if free.has_point(middle):
				crossing.append(part.name)
				break
	_check(crossing.is_empty(), "nothing crosses the open hatch: %s" % ", ".join(crossing))
	await _place(Vector3(12.0, 0.05, 0))


func _square(weapons: int, before: Vector3) -> void:
	var ascent := main.get("level") as Ascent
	_check(ascent != null and ascent.phase == Ascent.Phase.CITY and ascent.city.visible and not ascent.silo.visible, "continuing returns to the city")
	_check(player.global_position.distance_to(before) < 1.0 and player.is_on_floor() and player.stowed, "stands where the game was saved")
	if ascent == null:
		return
	_check(player.weapons.owned.size() == weapons, "still owns the weapons")
	var way := true
	for p: Vector3 in [Vector3(24, 0, 1.5), Vector3(28.4, 0, 2.6), Vector3(30.4, 0, 5.8), Vector3(36, 0, 8), Vector3(41.6, 0, 5.8), Vector3(44, 0, 2)]:  # Around the basin.
		way = way and await _walk_to(p, 12.0)
	way = way and await _walk_to(Vector3(57, 0, 0), 15.0) and await _walk_to(Vector3(60.5, 0, 0), 8.0, 0.8)
	_check(way, "crosses the square to the gate")
	_check(await _until(func() -> bool: return ascent.get("_weighed"), 15.0), "the scale weighs the visitor and the gate opens")
	await _ticks(220)
	await _balustrade()
	await _place(Vector3(58, 0.05, 0))
	await _walk_to(Vector3(67.0, 0, 0), 12.0, 0.5)
	await _city(weapons)
	_busy = false


## Nobody falls off: run against the balustrade all round.
func _balustrade() -> void:
	var safe := true
	for deg: float in [120.0, 150.0, 180.0, 210.0, 240.0]:
		var edge := Vector3(36 + sin(deg_to_rad(deg)) * 24.0, 0.05, cos(deg_to_rad(deg)) * 24.0)
		await _place(edge)
		await _look(deg + 180.0)
		_press("jump")
		await _hold("move_forward", 90)
		_release("jump")
		safe = safe and player.global_position.y > -0.5
	_check(safe, "the balustrade keeps the player on the square")


# --- milestone 5 --------------------------------------------------------------------------------

func _spot_of(use: Interactable) -> Vector3:
	return (use.get_parent() as Node3D).global_position


## Real faces: they blink, move their lips to what is said, and people duck when it bangs.
func _faces(city: City) -> void:
	var people := city.find_children("*", "Citizen", true, false)
	var bare: Array = people.filter(func(c: Citizen) -> bool: return c.face != null)
	_check(bare.size() > people.size() / 2 and bare.size() < people.size(), "most residents show a face, some wear a mask (%d of %d)" % [bare.size(), people.size()])
	var who: Citizen = bare.filter(func(c: Citizen) -> bool: return c.pose != "sit" and c.route.is_empty() and not c.lines.is_empty())[0]
	var skin := who.find_child("Face", true, false) as MeshInstance3D
	_check(skin and skin.get_blend_shape_count() >= 9 and who.find_child("Mask", true, false) == null, "a face has expressions and replaces the mask")
	await _place(who.global_position - who.global_basis.z * 1.5)
	who.interactable.interact(player)
	var moved := func() -> bool:
		return ["open", "wide", "round"].any(func(s: String) -> bool: return skin.get_blend_shape_value(skin.find_blend_shape_by_name(s)) > 0.3)
	_check(await _until(moved, 2.0), "lips move to the words")
	var blinked := func() -> bool: return skin.get_blend_shape_value(skin.find_blend_shape_by_name("blink")) > 0.6
	_check(await _until(blinked, 8.0), "eyes blink")
	Events.noise_made.emit(who.global_position + Vector3.FORWARD * 4.0, 40.0, player)
	await _ticks(50)
	_check(who.is_frightened() and skin.get_blend_shape_value(skin.find_blend_shape_by_name("alarm")) > 0.5, "a shot frightens people")
	_check(await _until(func() -> bool: return not who.is_frightened(), 8.0), "they calm down again")


func _load_city() -> City:
	var deadline := Time.get_ticks_msec() + 30000
	while not main.get("level") is City and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	await _ticks(60)
	return main.get("level") as City


func _city(weapons: int) -> void:
	print("-- city")
	var city := await _load_city()
	_check(city != null, "the gate leads into the city")
	if city == null:
		return
	await _ticks(90)
	_check(player.is_on_floor() and player.stowed and player.weapons.owned.size() == weapons, "arrives on the avenue, weapons put away but kept")
	_check(city.stage == City.Stage.ARRIVED and not Citizen.player_masked, "arrives without an evening face")
	await _faces(city)
	# The barrier is shut without a face.
	await _place(Vector3(107, 0.05, -14))
	await _walk_to(Vector3(107, 0, -30), 4.0)
	_check(player.global_position.z > -21.5, "nobody crosses the bridge without a face")
	await _place(Vector3(71.5, 0.05, 0))
	# On foot into the shop.
	var way := await _walk_to(Vector3(91.5, 0, -2), 12.0) and await _walk_to(Vector3(91.5, 0, -11.0), 8.0) and await _walk_to(Vector3(91.5, 0, -13.2), 5.0)
	_check(way, "walks down the avenue into the mask shop")
	await _use(_spot_of(city.faces[1]))
	_check(await _until(func() -> bool: return city.stage == City.Stage.MASKED, 15.0), "puts on an evening face")
	_check(Citizen.player_masked and not player.controls_locked, "wears the face and can move again")
	_check(await _until(func() -> bool: return city.bell_left > 0.0, 20.0), "the bell tolls")
	await _until(func() -> bool: return city.bell_left <= 0.0, 12.0)
	_check(await _until(func() -> bool: return city.get("_taken"), 5.0) and city.weeper_shoes.visible, "after the bell only his shoes are left")
	# House number 9: the room behind the clock.
	way = await _walk_to(Vector3(91.5, 0, -11.0), 6.0) and await _walk_to(Vector3(91.5, 0, 0), 10.0) and await _walk_to(Vector3(76, 0, 3), 12.0)
	_check(way, "leaves the shop")
	await _walk_to(Vector3(76, 0, 8.1), 6.0)
	await _use(Vector3(76.2, 1.15, 9.25))
	await _ticks(70)
	_check(await _walk_to(Vector3(76.0, 0, 11.5), 6.0), "enters house number 9")
	await _walk_to(Vector3(78.5, 0, 14.0), 6.0)
	await _use(Vector3(78.5, 1.35, 15.0))
	await _ticks(180)
	_check(await _walk_to(Vector3(78.5, 0, 16.8), 6.0), "finds the room behind the clock")
	var health := player.health.current
	player.health.current = 50.0
	await _walk_to(Vector3(77.6, 0, 17.4), 4.0)
	await _use(Vector3(77.2, 0.72, 18.0))
	_check(player.health.current > 50.0, "takes the jar that was left for the player")
	player.health.current = health
	# Across the bridge.
	await _place(Vector3(107, 0.05, -10))
	way = await _walk_to(Vector3(107, 0, -18.2), 5.0)
	await _ticks(150)
	_check(way and await _walk_to(Vector3(107, 0, -44), 10.0) and await _walk_to(Vector3(107, 0, -68), 12.0), "the guard opens; walks over the bridge into the gardens")
	_check(city.stage == City.Stage.GARDENS, "the errand moves on to the gardens")
	var station := Vector3(107, 2, -141)
	_check(not city.car.enabled, "the cable car is locked")
	# Way through the gardens: around the glass house on foot.
	way = await _walk_to(Vector3(107, 0, -84.5), 8.0)
	for deg: float in [45.0, 90.0, 135.0, 180.0]:
		way = way and await _walk_to(Vector3(107, 0, -100) + Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))) * 15.5, 8.0)
	way = way and await _walk_to(Vector3(107, 0, -131), 12.0) and await _walk_to(Vector3(107, 0, -139.5), 8.0)
	_check(way, "walks around the palm house to the station")
	for kilos: int in [20, 5]:
		var weight := city.find_child("Weight%d" % kilos, true, false) as Carryable
		var there := weight.global_position
		await _walk_to(Vector3(there.x, 0, station.z - 0.9), 8.0)
		await _use(there)
		_check(player.get_node("Interactor").get("carried") == weight, "lifts the memory of %d" % kilos)
		await _walk_to(station + Vector3(-4.7 + (0.4 if kilos == 5 else -0.3), 0, 0.25), 10.0, 0.15)
		await _look(0.0, -12.0)
		await _ticks(50)
		await _hold("interact", 3)
		await _ticks(90)
		_check(not city.car.enabled if kilos == 20 else city.pan.load_now == 25.0, "the scale shows %d" % int(city.pan.load_now))
	_check(await _until(func() -> bool: return city.car.enabled, 5.0) and city.stage == City.Stage.RIDE, "balanced: the cable car opens")
	await _walk_to(station + Vector3(0.0, 0, -3.2), 10.0)
	await _use(_spot_of(city.car.boardings[2]))
	await _ticks(60)
	_check(player.is_seated() and city.car.riding, "takes a seat in the gondola")
	_check(await _until(func() -> bool: return not city.car.riding, 40.0) and not player.is_seated(), "rides to the archive")
	await _ticks(60)
	_check(player.is_on_floor() and player.global_position.y > 11.8 and city.stage == City.Stage.ARCHIVE, "steps out in front of the archive")
	await _restart(true)
	await _archive()


func _archive() -> void:
	var city := await _load_city()
	_check(city != null and city.stage == City.Stage.ARCHIVE and city.car.far and Citizen.player_masked, "continuing returns to the archive with the face on")
	if city == null:
		return
	_check(player.is_on_floor() and player.global_position.distance_to(Vector3(107, 12, -250)) < 8.0, "stands where the game was saved")
	var way := await _walk_to(Vector3(107, 0, -262), 8.0) and await _walk_to(Vector3(107, 0, -290), 14.0) and await _walk_to(Vector3(107, 0, -307.6), 12.0)
	_check(way, "walks through the hall to the machine")
	var machine := city.machine
	await _walk_to(Vector3(107, 0, -308.8), 4.0)
	await _use(_spot_of(machine.lever))
	await _ticks(90)
	_check(not machine.solved, "a wrong shelf mark stays empty")
	for i in 3:
		for n in machine.code[i]:
			await _use(_spot_of(machine.knobs[i]))
	_check(machine.digits == machine.code, "dials the shelf mark from the register")
	await _use(_spot_of(machine.lever))
	_check(await _until(func() -> bool: return machine.vessel_use.enabled, 15.0), "the crane brings the vessel")
	await _walk_to(Vector3(109.6, 0, -309.4), 5.0)
	await _walk_to(Vector3(109.4, 0, -312.4), 5.0)
	await _walk_to(Vector3(108.2, 0, -312.6), 4.0, 0.3)
	await _use(_spot_of(machine.vessel_use), 110)
	_check(await _until(func() -> bool: return city.stage == City.Stage.REVEALED, 45.0), "opens the vessel and remembers")
	_check(await _until(func() -> bool: return not city.get("_busy"), 12.0) and not player.controls_locked and not Citizen.player_masked, "the face breaks, the player is free")
	await _ticks(30)
	await _restart(true)
	city = await _load_city()
	_check(city != null and city.stage == City.Stage.REVEALED and not city.machine.vessel_use.enabled, "the ending survives saving and loading")
	if city == null:
		return
	await _parapets()
	await _night_walk()


## Nobody falls off anywhere.
func _parapets() -> void:
	var lost: Array[Vector3] = []
	for run: Array in [
			[Vector3(100, 0.05, -14), 0.0], [Vector3(114, 0.05, -14), 0.0], [Vector3(150, 0.05, 6), -90.0], [Vector3(150, 0.05, 6), 180.0], [Vector3(150, 0.05, -10), 0.0], [Vector3(148, 0.05, 0), -90.0],
			[Vector3(107, 2.6, -40), 90.0], [Vector3(107, 2.6, -40), -90.0],
			[Vector3(75, 2.1, -100), 90.0], [Vector3(80, 2.1, -124), 45.0], [Vector3(132, 2.1, -76), -135.0], [Vector3(134, 2.1, -122), -45.0], [Vector3(82, 2.1, -76), 135.0],
			[Vector3(147.6, 2.1, -100), -90.0], [Vector3(147.6, 2.1, -100), 0.0], [Vector3(148.6, -5.0, -80), -90.0], [Vector3(146, -5.0, -79), 180.0], [Vector3(145, -5.0, -80), 90.0],
			[Vector3(101, 2.1, -141), 90.0], [Vector3(113, 2.1, -141), -90.0], [Vector3(107, 2.1, -143), 0.0],
			[Vector3(101, 12.1, -250), 90.0], [Vector3(113, 12.1, -250), -90.0], [Vector3(107, 12.1, -247), 180.0],
			[Vector3(85, 12.1, -274), 90.0], [Vector3(129, 12.1, -274), -90.0], [Vector3(80, 12.1, -300), 60.0], [Vector3(130, 12.1, -312), -40.0]]:
		await _place(run[0], run[1])
		var floor_y: float = run[0].y
		await _look(run[1])
		_press("sprint")
		_press("jump")
		await _hold("move_forward", 150)
		_release("jump")
		_release("sprint")
		if player.global_position.y < floor_y - 1.2:
			lost.append(run[0])
			print("      fell at %v, now %v" % [run[0], player.global_position])
	_check(lost.is_empty(), "every parapet of the city holds")


# --- milestone 6: new enemies, abilities, progression, difficulty --------------------------------

func _spawn(kind: String, position: Vector3, yaw: float, passive := true) -> Enemy:
	var enemy := Enemy.new()
	enemy.data = load("res://data/enemies/%s.tres" % kind)
	enemy.position = position
	main.get("level").add_child(enemy)
	await _ticks(2)
	_put(enemy, position, yaw, passive)
	return enemy


func _hit(enemy: Enemy, amount: float, from: Node3D) -> float:
	var before := enemy.health.current
	var damage := Damage.new(amount, Damage.Type.PHYSICAL, from)
	damage.apply_to(enemy)
	return before - enemy.health.current


## Upgrades change shared resources, so they are checked on a level of their own and undone afterwards.
func _test_systems() -> void:
	print("-- systems")
	_busy = true
	player.abilities.learn(load("res://data/abilities/will.tres"))
	player.abilities.learn(load("res://data/abilities/ward.tres"))
	# Difficulty.
	var lost: Array[float] = []
	for index in 3:
		Settings.difficulty = index
		player.health.current = 100.0
		Damage.new(20.0, Damage.Type.MELEE, null).apply_to(player)
		lost.append(100.0 - player.health.current)
	Settings.difficulty = 1
	_check(lost[0] < lost[1] and lost[1] < lost[2] and is_equal_approx(lost[1], 20.0), "difficulty scales damage: %s" % str(lost))
	Settings.set("effects_volume", 0.5)
	Settings.apply()
	_check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")) + 6.0) < 0.1, "the effects slider moves only its own bus")
	Settings.set("effects_volume", 1.0)
	Settings.apply()
	# The Weightless leaps; stepping aside is enough.
	player.health.current = 100.0
	await _place(Vector3(0, 0.05, 11.0), 0.0)
	var light := await _spawn("light", Vector3(0, 0.05, 4.5), 180.0, false)
	light.senses.alert(player.global_position)
	light.change_state(&"chase")
	_check(await _until(func() -> bool: return light.leaping, 8.0), "the Weightless leaps")
	_check(await _until(func() -> bool: return player.health.current < 100.0, 8.0), "and hits somebody who stands still")
	player.health.current = 100.0
	await _until(func() -> bool: return light.leaping, 10.0)
	await _hold("move_right", 40)
	_check(player.health.current >= 100.0 or light.state_name != &"dead", "it can be sidestepped (%.0f)" % player.health.current)
	light.queue_free()
	# The Bearer: armour in front, vessels behind, dazed by walls.
	player.health.current = 100.0
	await _place(Vector3(0, 0.05, 11.0), 0.0)
	player.health.maximum = 500.0
	player.health.current = 500.0
	var bearer := await _spawn("bearer", Vector3(0, 0.05, -1.0), 180.0)
	var front := _hit(bearer, 40.0, player)
	bearer.rotation.y = 0.0
	var back := _hit(bearer, 40.0, player)
	_check(front < back * 0.5, "the Bearer is armoured in front (%.0f against %.0f)" % [front, back])
	bearer.rotation.y = PI
	bearer.senses.process_mode = Node.PROCESS_MODE_INHERIT
	bearer.senses.alert(player.global_position)
	bearer.change_state(&"chase")
	_check(await _until(func() -> bool: return bearer.state_name == &"charge", 10.0), "it charges from afar")
	var dazed := false
	for spot: Vector3 in [Vector3(3.6, 0.05, 6.0), Vector3(0, 0.05, 11.0), Vector3(-5.0, 0.05, 9.0), Vector3(3.6, 0.05, 10.0), Vector3(0, 0.05, 11.0)]:
		await _until(func() -> bool: return bearer._state.get("_running") == true, 8.0)  # Its way is fixed now.
		player.teleport(Transform3D(Basis.IDENTITY, spot))
		if await _until(func() -> bool: return bearer.state_name != &"charge", 5.0) and bearer.state_name == &"stunned":
			dazed = true
			break
	_check(dazed, "and is dazed when it meets a wall (%s, %s)" % [bearer.state_name, bearer.global_position.snapped(Vector3.ONE * 0.1)])
	bearer.queue_free()
	await _ticks(3)
	player.health.maximum = 100.0
	player.health.current = 100.0
	# Borrowed will.
	await _place(Vector3(3.4, 0.05, 11.0), 30.0)
	var friend := await _spawn("collector", Vector3(1.0, 0.05, 7.0), 0.0)
	var other := await _spawn("collector", Vector3(3.4, 0.05, 4.4), 180.0)
	player.abilities.select(load("res://data/abilities/will.tres"))
	player.abilities.refill()
	await _aim(friend.global_position + Vector3.UP * 1.3)
	await _ticks(4)
	await _tap("cast")
	_check(friend.is_charmed(), "the borrowed will takes hold")
	friend.senses.process_mode = Node.PROCESS_MODE_INHERIT
	await _ticks(240)
	_check(await _until(func() -> bool: return other.health.current < other.health.maximum, 12.0), "it attacks one of its own")
	other.senses.process_mode = Node.PROCESS_MODE_INHERIT
	_check(await _until(func() -> bool: return other.is_dead() or friend.is_dead() or not friend.is_charmed(), 25.0), "until it dies or the time is up")
	friend.queue_free()
	other.queue_free()
	await _ticks(3)
	# The second face.
	var near := await _spawn("collector", Vector3(1.2, 0.05, 9.4), 0.0)
	player.health.current = 80.0
	player.abilities.select(load("res://data/abilities/ward.tres"))
	player.abilities.refill()
	await _ticks(60)
	await _tap("cast")
	_check(player.has_node("Ward"), "the second face appears")
	Damage.new(30.0, Damage.Type.MELEE, near).apply_to(player)
	_check(is_equal_approx(player.health.current, 80.0), "it swallows a hit")
	await _ticks(60)
	await _tap("cast")
	await _ticks(4)
	_check(not player.has_node("Ward") and near.health.current < near.health.maximum - 30.0, "and gives it back (%.0f left)" % near.health.current)
	near.queue_free()
	# Shards and the melting scale.
	var progress := player.progress
	var stronger: UpgradeData = null
	for upgrade in progress.catalog:
		if upgrade.id == "ward_strength":
			stronger = upgrade
	var ward: WardAbility = load("res://data/abilities/ward.tres")
	_check(not progress.buy(stronger), "without shards nothing can be bought")
	progress.gain(12)
	_check(progress.buy(stronger) and is_equal_approx(ward.strength, 105.0) and progress.fragments == 7, "an upgrade costs shards and works")
	Events.workshop_opened.emit()
	_check(get_tree().paused, "the melting scale opens")
	await _tap("pause")
	_check(not get_tree().paused, "and closes")
	var state := player.save_state()
	player.load_state(state)
	_check(is_equal_approx(ward.strength, 105.0) and player.progress.fragments == 7, "loading does not add upgrades twice")
	var answered := [-1]
	Events.choice_requested.emit("Probe", "Text", PackedStringArray(["A", "B"]), func(index: int) -> void: answered[0] = index)
	var hud := main.get_children().filter(func(n: Node) -> bool: return n is Hud)[0] as Hud
	_check(await _click((hud.get("_choice_list") as Node).get_child(1) as Button), "the mouse clicks the answer")
	_check(answered[0] == 1 and not get_tree().paused, "a decision is answered once")
	_busy = false
	await _restart()
	_check(is_equal_approx(ward.strength, 70.0), "a new game starts without upgrades")


func _enrich() -> void:
	player.progress.gain(8)


## Only the story and the way are checked here, not how well somebody fights.
func _toughen(health: float) -> void:
	player.health.maximum = health
	player.health.current = health


## Strikes down everything awake near the player, so the walk only checks the story and the way.
func _clear_out(names: Array) -> void:
	for enemy_name: String in names:
		var enemy := main.get("level").get_node_or_null(enemy_name) as Enemy
		if enemy and not enemy.is_dead():
			Damage.new(9999.0, Damage.Type.FIRE, player).apply_to(enemy)
	await _ticks(5)


## Milestone 6: from the revelation back through the dark city to the gate of the Crown.
func _night_walk() -> void:
	print("-- night")
	var city := main.get("level") as City
	var night := city.night
	_check(player.hands_free() and player.weapons.owned.size() >= 2, "the weapons are back in the hands")
	await _until(func() -> bool: return night.archive.energized, 6.0)
	_check(night.archive.energized and not night.gardens.energized, "only the archive is awake")
	_check(get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool: return not e.dormant).size() == 3, "three hunters in the archive")
	_check(night.corvin.dormant and not night.corvin_left.visible, "Corvin waits outside")
	_toughen(5000.0)
	await _place(Vector3(107, 12.1, -307.5), 0.0)
	var weigher := _enemy("NightWeigherB")
	var from := weigher.global_position
	weigher.senses.alert(player.global_position)
	weigher.change_state(&"chase")
	await _ticks(360)
	_check(weigher.global_position.distance_to(from) > 1.0 or player.health.current < 5000.0, "they find their way through the shelves")
	await _clear_out(["NightWeigherA", "NightWeigherB", "NightLightA"])
	await _walk_to(Vector3(103.0, 0, -308.0), 6.0, 0.6)
	await _use(Vector3(102.4, 13.6, -308.4), 75)
	_check(player.abilities.owned.any(func(a: Ability) -> bool: return a is WillAbility), "takes the sermon from Graz")
	# A name on a vessel: giving it back.
	await _place(Vector3(115.3, 12.1, -289.0), -90.0)
	var plum := city.get_node("MemoryPlum") as MemoryVessel
	await _use(plum.global_position + Vector3.UP * 0.3)
	var hud := main.get_children().filter(func(n: Node) -> bool: return n is Hud)[0] as Hud
	_check(get_tree().paused, "asks what should become of the memory")
	if get_tree().paused:
		_check(await _click((hud.get("_choice_list") as Node).get_child(0) as Button), "the mouse clicks the answer")
	await _ticks(5)
	_check("plum" in player.progress.returned and plum.decided, "gives it back")
	await _corvin(city)
	await _place(Vector3(108.0, 12.1, -246.4), 0.0)
	await _use(_spot_of(city.car.boardings[1]))
	_check(await _until(func() -> bool: return city.stage == City.Stage.RETURN, 40.0), "the cable car brings the player back")
	_check(night.gardens.energized, "the gardens wake up")
	await _ticks(90)
	await _clear_out(["NightLightB", "NightLightC", "NightCollectorA", "NightWeigherC"])
	await _walk_to(Vector3(111.8, 0, -132.0), 10.0, 0.5)
	await _use(Vector3(112.0, 3.2, -130.4), 75)
	_check(player.abilities.owned.any(func(a: Ability) -> bool: return a is WardAbility), "carries Corvin's iron")
	await _ticks(60)
	await _restart(true)
	city = await _load_city()
	night = city.night
	_check(city.stage == City.Stage.RETURN and night.gardens.energized and player.hands_free() and "plum" in player.progress.returned, "saving keeps night, decisions and weapons")
	_toughen(5000.0)
	await _clear_out(["NightLightB", "NightLightC", "NightCollectorA", "NightWeigherC"])
	await _place(Vector3(107, 2.1, -64), 0.0)
	_check(await _walk_to(Vector3(107, 0, -14), 20.0), "crosses the bridge back to the avenue")
	_check(city.stage == City.Stage.ALLEY and night.avenue.energized, "the avenue is waiting")
	await _ticks(60)
	await _clear_out(["NightCollectorB", "NightCollectorC", "NightLightD", "NightWeigherD"])
	await _place(Vector3(136, 0.1, 0), -90.0)
	await _walk_to(Vector3(143, 0, 0), 8.0)
	await _twins(city)
	_check(city.stage == City.Stage.OPEN, "without their song the gate opens")
	_check(await _until(func() -> bool: return _knows("feather") and _knows("anchor"), 8.0), "takes over feather and anchor")
	_check(player.progress.risen >= 5, "the city has risen (%d)" % player.progress.risen)
	await _facets(night)
	await _ticks(60)
	_check(await _to_crown(), "walks through to the Crown")
	if main.get("level") is Crown:
		await _crown_walk()


func _cast(id: String) -> void:
	player.abilities.select(load("res://data/abilities/%s.tres" % id))
	await _ticks(40)
	player.abilities.energy = player.abilities.maximum
	await _tap("cast")


## Milestone 6: the Crown, from the foyer to the last word.
func _crown_walk() -> void:
	print("-- crown")
	var crown := main.get("level") as Crown
	_check(crown != null and player.hands_free() and player.weapons.owned.size() >= 2, "arrives in the Crown, armed")
	for ability: String in ["shock", "fire", "telekinesis"]:
		var spare := crown.get_node_or_null("Spare" + ability.capitalize())
		if spare:
			await _walk_to(Vector3(4.6, 0, (spare as Node3D).position.z), 8.0)
			await _use((spare as Node3D).global_position + Vector3.UP * 0.25, 75)
	_check(["shock", "fire", "telekinesis"].all(func(a: String) -> bool: return player.abilities.owned.has(load("res://data/abilities/%s.tres" % a))),
			"nobody stands before the locks without the tools")
	_toughen(9000.0)
	# Workshop.
	_enrich()
	await _walk_to(Vector3(-4.0, 0, -3.8), 8.0)
	await _use(crown.get_node("MeltingScale").global_position + Vector3.UP * 0.9)
	_check(get_tree().paused, "the melting scale opens its window")
	await _tap("pause")
	get_tree().paused = false
	await _ticks(5)
	# Lock two before lock one: nothing happens.
	_check(await _walk_to(Vector3(0, 0, -8.5), 12.0), "enters the clockwork")
	await _walk_to(Vector3(7.0, 0, -11.5), 8.0)
	await _walk_to(Vector3(9.4, 0, -14.2), 8.0)
	await _aim(Vector3(12.4, 1.5, -14.2))
	await _cast("shock")
	await _ticks(40)
	_check(not crown.spark.energized, "without the wheel the coil stays dead")
	await _place(Vector3(-8.4, 0.05, -14.2), 90.0)
	await _aim(Vector3(-11.6, 1.2, -14.2))
	await _cast("fire")
	await _ticks(260)
	_check(crown.get_node_or_null("Ice") == null, "fire melts the ice off the lever")
	_check(await _walk_to(Vector3(-11.0, 0, -14.2), 8.0), "reaches the lever")
	await _use(crown.get_node("WheelLever").global_position + Vector3.UP * 0.15, 75)
	await _ticks(60)
	_check(crown.supply.energized, "the water wheel turns")
	await _place(Vector3(9.4, 0.05, -14.2), -90.0)
	await _aim(Vector3(12.4, 1.5, -14.2))
	await _cast("shock")
	await _ticks(20)
	_check(crown.spark.energized, "lightning closes the coil")
	_check(crown.ambush.energized, "and the noise calls the guards")
	await _ticks(240)
	_check(_enemy("AmbushCollector").is_hunting(), "they attack")
	await _clear_out(["AmbushLightA", "AmbushLightB", "AmbushWeigher", "AmbushCollector"])
	# Lock three.
	for kilos: int in [10, 5]:
		var weight := crown.find_child("Weight%d" % kilos, true, false) as Carryable
		await _place(Vector3(weight.global_position.x, 0.05, -22.5), 0.0)
		await _aim(weight.global_position)
		await _cast("telekinesis")
		await _ticks(90)
		var there := weight.global_position
		_check(there.distance_to(player.global_position) < 4.5, "telekinesis brings down %d" % kilos)
		player.abilities.current.cancel(player)
		await _ticks(90)
		await _place(Vector3(weight.global_position.x, 0.05, weight.global_position.z + 1.3), 0.0)
		await _use(weight.global_position)
		_check(player.get_node("Interactor").get("carried") == weight, "picks it up")
		await _walk_to(Vector3(4.0, 0, -26.4), 8.0)
		await _walk_to(Vector3(-7.4 + (0.35 if kilos == 5 else -0.35), 0, -26.75), 12.0, 0.15)
		await _look(0.0, -12.0)
		await _ticks(50)
		await _hold("interact", 3)
		await _ticks(100)
	_check(crown.weight.energized, "fifteen: the scale agrees (%d)" % int(crown.pan.load_now))
	# The melody.
	var bells := crown.get_node("Bells") as BellPuzzle
	await _place(Vector3(10.0, 0.05, -8.6), 180.0)
	for index: int in [1, 0, 1, 3, 0, 4, 2]:  # One wrong start, then the song.
		var bell := _spot_of(bells.bells[index])
		await _walk_to(Vector3(bell.x, 0, bell.z - 1.2), 8.0, 0.2)
		await _use(bell)
	await _ticks(100)
	_check(bells.solved and bells.reward.all(func(n: Node3D) -> bool: return n.visible), "the melody opens the secret")
	await _ticks(260)
	var gate := crown.get_node("Gate") as CircuitGate
	_check(gate.is_open, "all three lamps are green")
	# Saved in between.
	await _ticks(60)
	await _restart(true)
	await _crown_trial()


func _crown_trial() -> void:
	var crown := main.get("level") as Crown
	_check(crown != null and crown.supply.energized and (crown.get_node("Gate") as CircuitGate).is_open and (crown.get_node("Bells") as BellPuzzle).solved, "saving keeps the open locks")
	_toughen(9000.0)
	await _place(Vector3(0, 0.05, -29.5), 0.0)
	_check(await _walk_to(Vector3(0, 0, -47.0), 15.0), "walks into the round hall")
	_check(crown.stage == Crown.Stage.TRIAL and not crown.boss.dormant and crown.ysolde.awake, "Ysolde and the first Bearer are awake")
	await _ticks(420)
	var met := func() -> bool: return crown.boss.is_hunting() and crown.boss.global_position.distance_to(player.global_position) < 4.0
	_check(await _until(met, 14.0), "and comes around the vessel (%s)" % crown.boss.state_name)
	await _place(Vector3(0, 0.05, -78), 180.0)
	await _until(func() -> bool: return not crown.boss.state_name in [&"charge", &"slam", &"stunned"], 8.0)
	_check(await _until(met, 30.0), "from any side (%s at %v)" % [crown.boss.state_name, crown.boss.global_position])
	await _ysolde(crown)
	_check(crown.boss == null or crown.boss.is_dead(), "the Bearer lets go")
	await _storm(crown)
	_check(await _until(func() -> bool: return crown.stage == Crown.Stage.VERDICT and crown.cassian.visible, 8.0), "Cassian steps out")
	await _place(Vector3(2.0, 0.05, -53.9), 0.0)
	await _use(crown.cassian.global_position + Vector3.UP * 1.3)
	var hud := main.get_children().filter(func(n: Node) -> bool: return n is Hud)[0] as Hud
	var finished := [false]
	Events.game_finished.connect(func() -> void: finished[0] = true)
	for answer: int in [1, 0]:  # First hesitate, then open it.
		await _ticks(30)
		await _place(Vector3(0, 0.05, -55.6), 0.0)
		await _use(_spot_of(crown.valve), 75)
		_check(get_tree().paused, "the main valve asks")
		if get_tree().paused:
			_check(await _click((hud.get("_choice_list") as Node).get_child(answer) as Button), "the mouse clicks the answer")
		await _ticks(5)
		_check(crown.stage == (Crown.Stage.VERDICT if answer == 1 else Crown.Stage.OVER), "one can still hesitate" if answer == 1 else "or open it")
	_check(await _until(func() -> bool: return finished[0], 80.0), "the ending is told to the last line")


func _knows(id: String) -> bool:
	return player.abilities.owned.has(load("res://data/abilities/%s.tres" % id))


## Corvin on the terrace: iron only comes off while his swarm flies.
func _corvin(city: City) -> void:
	var night := city.night
	var corvin := night.corvin
	await _place(Vector3(107, 12.1, -274.0), 180.0)
	await _walk_to(Vector3(107, 0, -266.5), 10.0, 0.5)
	_check(night.iron.energized and not corvin.dormant and not city.car.enabled, "Corvin steps out and stops the cable car")
	await _ticks(60)
	var before := corvin.health.current
	var shot := Damage.new(100.0 / Settings.rules().damage_to_enemies, Damage.Type.FIRE, player)
	shot.apply_to(corvin)
	_check(before - corvin.health.current < 20.0, "his armour swallows most of a hit (%.0f)" % (before - corvin.health.current))
	player.abilities.select(load("res://data/abilities/telekinesis.tres"))
	await _place(Vector3(107, 12.1, -263.0), 180.0)
	for i in 3:
		var count := corvin.plates.size()
		for attempt in 3:
			if not corvin.state_name in [&"swarm", &"stunned"]:
				corvin.change_state(&"swarm")
			await _until(func() -> bool: return corvin.plates[0].loose, 3.0)
			await _aim(corvin.plates[0].global_position)
			await _tap("cast")
			await _ticks(12)
			if corvin.plates.size() < count:
				break
			print("      missed: %s, loose %s" % [corvin.state_name, corvin.plates[0].loose])
		_check(corvin.plates.size() < count, "the power rips off a plate (%d)" % corvin.plates.size())
		await _ticks(25)
		await _tap("cast")
		await _ticks(110)
	_check(night.corvin.helpers.energized, "his heart fails, and he calls for help")
	await _clear_out(["Corvin", "NightCollectorIron"])
	_check(await _until(func() -> bool: return night.corvin_left.visible, 4.0) and city.car.enabled, "a small man is left, and the cable car runs again")
	_check(await _until(func() -> bool: return _knows("ward"), 8.0) and player.progress.risen >= 2, "takes over the iron, and Aurelia rises")
	_check(night.faithful.all(func(c: Citizen) -> bool: return c.visible), "people start to kneel")


## The twins: only the voice of one opens the other.
func _twins(city: City) -> void:
	var twins := city.night.twins
	_check(twins.phase == Twins.Phase.INTRO and twins.lyra.visible and twins.lucan.visible, "the twins appear")
	await _ticks(30)
	Damage.new(200.0, Damage.Type.PHYSICAL, player).apply_to(twins.lyra)
	_check(twins.lyra.health.current == twins.lyra.toughness, "bullets drift away")
	_check(not SaveGame.is_safe(player), "nothing is saved during a duel")
	await _duel(twins)
	_check(twins.phase == Twins.Phase.DONE and (twins.lyra.silent and twins.lucan.silent), "one dies, the other falls silent")


## Stands between the two and steps aside when the voice comes.
func _duel(twins: Twins) -> void:
	var opened := false
	var lifted := false
	var deadline := 70 * 60
	while twins.phase != Twins.Phase.DONE and deadline > 0:
		deadline -= 1
		lifted = lifted or player.is_drifting()
		for twin: Vaelmont in [twins.lyra, twins.lucan]:
			if twin.vulnerable:
				opened = true
				if deadline % 20 == 0:
					Damage.new(40.0, Damage.Type.PHYSICAL, player).apply_to(twin)
		if deadline % 120 == 0 and twins.phase == Twins.Phase.REST:
			await _place(Vector3(147.0, 0.1, 0.0), 0.0)
		await get_tree().physics_frame
	_check(opened, "the voice of one opens the other")
	_check(lifted, "Lyra lifts whoever does not step aside")
	_check(twins.helpers.energized, "at half strength they call for the light ones")


## Feather and anchor at work.
func _facets(night: CityNight) -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.dormant and not enemy.is_dead() and not enemy.name.begins_with("NightGateLight"):
			Damage.new(9999.0, Damage.Type.FIRE, player).apply_to(enemy)
	var light := _enemy("NightGateLight0")
	await _place(Vector3(140.0, 0.1, 0.0), -90.0)
	player.abilities.select(load("res://data/abilities/anchor.tres"))
	await _ticks(60)
	player.abilities.refill()
	light.global_position = Vector3(146.0, 0.1, 0.0)
	await _aim(light.global_position + Vector3.UP * 1.2)
	await _tap("cast")
	await _ticks(5)
	var spot := light.global_position
	await _ticks(180)
	_check(light.is_dead() or light.global_position.distance_to(spot) < 0.3, "the anchor nails it to the ground (%s, %v to %v, %.1f)" % [light.state_name, spot, light.global_position, light.stun_left])
	await _clear_out(["NightGateLight0", "NightGateLight2"])
	await _leap()


func _leap() -> void:
	await _place(Vector3(128.0, 0.1, 0.0), -90.0)
	await _look(-90.0)
	var from := player.global_position
	await _cast("feather")
	var top := 0.0
	for i in 200:
		top = maxf(top, player.global_position.y)
		await get_tree().physics_frame
	_check(top > 3.0 and player.is_on_floor() and player.global_position.x - from.x > 6.0, "the feather carries far (%.1f m high, %.1f m wide)" % [top, player.global_position.x - from.x])


## Ysolde cannot be hurt; the crown above her can be torn down.
func _ysolde(crown: Crown) -> void:
	var lady := crown.ysolde
	Damage.new(500.0, Damage.Type.PHYSICAL, player).apply_to(lady)
	_check(lady.health.current == lady.toughness, "bullets fall down in front of her")
	await _place(Vector3(0, 0.05, -73.5), 0.0)
	await _ticks(40)
	_check(player.is_crouching, "whoever comes near has to kneel")
	player.abilities.select(load("res://data/abilities/telekinesis.tres"))
	for anchor: Tearable in lady.anchors.duplicate():
		if anchor.is_gone():
			continue
		var left := lady.left
		var inward := (Vector3(0, 0, -61) - anchor.global_position) * Vector3(1, 0, 1)
		var place := anchor.global_position + inward.normalized() * 6.0
		await _place(Vector3(place.x, 0.05, place.z), 0.0)
		await _until(func() -> bool: return anchor.is_gone() or anchor.loose, 14.0)
		if not anchor.is_gone():
			await _aim(anchor.global_position)
			await _tap("cast")
			await _ticks(10)
		_check(anchor.is_gone() and lady.left < left, "an anchor comes off (%d left)" % lady.left)
		await _ticks(45)
		await _tap("cast")
		if lady.left == 2:
			_check(crown.support[0].energized and not crown.support[1].energized, "she calls the first helpers")
	_check(await _until(func() -> bool: return crown.stage == Crown.Stage.GUARD and not lady.visible, 6.0), "her own weight pulls the crown down on her")
	_check(await _until(func() -> bool: return _knows("weight"), 6.0), "takes over the weight")


func _storm(crown: Crown) -> void:
	_check(await _until(func() -> bool: return crown.guard.energized, 8.0), "the last guard storms the hall")
	await _place(Vector3(0, 0.05, -50.0), 180.0)
	await _ticks(150)
	for i in 4:
		if crown.stage == Crown.Stage.VERDICT:
			break
		await _cast("weight")
		await _ticks(130)
	_check(crown.guards.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).is_dead()), "and is crushed")


## The level change frees the old city while the walk is still running, so the player simply holds "forward".
func _to_crown() -> bool:
	await _look(-90.0)
	_press("move_forward")
	var there := await _until(func() -> bool: return main.get("level") is Crown, 25.0)
	_release("move_forward")
	await _ticks(120)
	return there and player.global_position.y > -1.0


## Awkward moments: windows on top of each other, dying while reading, leaving in the middle of a journey.
func _test_windows() -> void:
	print("-- awkward moments")
	_busy = true
	var hud := _hud()
	var reader := hud.get("_reader") as Control
	var menu := hud.get("_menu") as Control
	var paper: DocumentData = load("res://data/documents/" + ResourceLoader.list_directory("res://data/documents")[0])
	await _place(Vector3(0, 0.05, 6.0), 0.0)
	# Reading while the window loses the focus: the menu comes up over the paper.
	Events.document_opened.emit(paper)
	await _ticks(30)
	get_tree().remove_meta("automation")
	hud.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	get_tree().set_meta("automation", true)
	_check(menu.visible and reader.visible and get_tree().paused, "losing the focus pauses, also while reading")
	await _tap("interact")
	_check(reader.visible, "E does not reach through the menu")
	await _tap("inventory")
	_check(not hud.get("_satchel").visible, "neither does Tab")
	await _tap("pause")
	_check(not menu.visible and reader.visible and not get_tree().paused, "Esc closes the menu first")
	await _tap("pause")
	await _ticks(20)
	_check(not reader.visible and not player.controls_locked and not get_tree().paused, "then the paper")
	# Words wait during a pause.
	Events.subtitle_requested.emit("PROBE", "Ein Satz von zwei Sekunden.", 2.0)
	await _tap("pause")
	await _ticks(240)
	_check(not (hud.get("_subtitle") as RichTextLabel).text.is_empty(), "a sentence is still there after a long pause")
	await _tap("pause")
	await _ticks(150)
	_check((hud.get("_subtitle") as RichTextLabel).text.is_empty(), "and goes when its time is up")
	# The melting scale saves however it is left.
	var kept := [false]
	Events.saved.connect(func() -> void: kept[0] = true, CONNECT_ONE_SHOT)
	Events.workshop_opened.emit()
	await _ticks(5)
	await _tap("pause")
	await _ticks(60)
	_check(kept[0] and not get_tree().paused, "Esc leaves the melting scale and keeps what was bought")
	# Killed while reading.
	player.set_checkpoint(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 6.0)))
	Events.document_opened.emit(paper)
	await _ticks(20)
	Damage.new(999.0, Damage.Type.MELEE, null).apply_to(player)
	await _ticks(10)
	_check(not reader.visible, "the paper falls from dead hands")
	await _tap("interact")
	await _tap("inventory")
	await _ticks(20)
	_check(player.controls_locked and not get_tree().paused, "the dead neither walk nor open satchels")
	await _tap("pause")
	await _ticks(300)
	_check(get_tree().paused and player.is_dead(), "dying waits as well")
	await _tap("pause")
	await _ticks(230)
	_check(not player.is_dead() and not player.controls_locked, "and then the player wakes up")
	# Keys held while a window opens and let go behind it.
	_press("move_forward")
	await _ticks(20)
	await _tap("inventory")
	_release("move_forward")
	await _ticks(5)
	await _tap("inventory")
	await _ticks(30)
	_check(player.ground_speed() < 0.05, "a key let go behind a window does not stick")
	# Something in the hand on the way to another level.
	var crate := level.get_node("Crate") as Carryable
	crate.linear_velocity = Vector3.ZERO
	crate.global_position = Vector3(0, 0.4, 4.6)
	await _place(Vector3(0, 0.05, 6.0), 0.0)
	await _use(crate.global_position)
	var interactor := player.get_node("Interactor") as Interactor
	_check(interactor.carried == crate, "carries a crate")
	Events.travel_requested.emit("res://world/ascent.scn")
	await _ticks(30)
	await _tap("pause")
	_check(get_tree().paused, "the menu opens during a journey")
	var deadline := Time.get_ticks_msec() + 40000
	while not main.get("level") is Ascent and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	await _tap("pause")
	await _ticks(90)
	_check(main.get("level") is Ascent and not get_tree().paused and not player.controls_locked and interactor.carried == null, "arrives with empty hands and can move")
	await _walk_to(Vector3(0.5, 0, 0.9), 3.0)
	_check(player.is_on_floor(), "stands in the cabin")
	_busy = false
	await _restart()


## Milestone 7: a damaged save falls back to the one before, options are remembered, figures react.
func _test_robustness() -> void:
	print("-- robustness")
	var level_node := main.get("level") as Node
	var real := SaveGame.path
	SaveGame.path = "user://broken_save.json"
	SaveGame.write(level_node, player)
	SaveGame.write(level_node, player)
	var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_string("{ \"version\": 3, \"lev")
	file.close()
	_check(not SaveGame.read().is_empty(), "a damaged save falls back to the previous one")
	for ending: String in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + ending))
	_check(not SaveGame.exists(), "without any save there is nothing to continue")
	SaveGame.path = real
	_check(Settings._keys().has("quality") and Quality.TITLES.size() == 3, "three picture settings are remembered")
	await _place(Vector3(0, 0.05, 6.0), 0.0)
	var enemy := await _spawn("collector", Vector3(1.0, 0.05, 1.0), 180.0)
	# Attachments follow the finished pose; the skeleton itself only reports the clip.
	var head := enemy.find_children("*", "BoneAttachment3D", true, false).filter(func(a: BoneAttachment3D) -> bool: return a.bone_name == "head")[0] as Node3D
	enemy.animate("idle")
	await _ticks(30)
	var language := enemy.get("_language") as BodyLanguage
	language.gaze = enemy.global_position + Vector3(6.0, 1.7, 1.0)
	enemy.set_physics_process(false)
	await _ticks(60)
	var facing := -head.global_basis.z
	_check(facing.normalized().x > 0.5, "the head turns towards what it looks at (%.2f)" % facing.normalized().x)
	language.gaze = Vector3.INF
	await _ticks(60)
	var before := head.global_position
	language.hit(Vector3(0, 0, -1), enemy.global_position + Vector3.UP * 1.4, 6.0)
	await _ticks(6)
	var pushed := (head.global_position - before).z
	_check(pushed < -0.02, "a hit pushes the body along (%.2f m)" % pushed)
	enemy.queue_free()
	await _ticks(3)
