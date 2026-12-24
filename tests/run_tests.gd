extends Node
## Plays the real game headlessly through the Input API and checks movement, interaction and the
## complete critical path of the level. Exit code = number of failed checks.
## Run: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

var main: Node
var player: Player
var level: WeatherStation
var failures := 0
var checks := 0
var _busy := false  ## The arsenal tests stage their enemies themselves.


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
	await _test_combat()
	await _test_arsenal()
	await _test_playthrough()
	await _test_journey()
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
		var hunter := _visible_hunter() if not _busy else null
		if hunter:
			Input.action_release("move_forward")
			await _fight([String(hunter.name)], 20.0)
			Input.action_press("move_forward")
		player.view.yaw = atan2(-offset.x, -offset.z)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _ticks(12)
	if not reached:
		print("      stuck at %v on the way to %v" % [player.global_position, target])
		print("      touching: ", range(player.get_slide_collision_count()).map(func(i: int) -> String: return str(player.get_slide_collision(i).get_collider())))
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


# --- combat -------------------------------------------------------------------------------------

func _enemy(node_name: String) -> Enemy:
	return level.get_node(node_name) as Enemy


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


func _aim(point: Vector3) -> void:
	var offset := point - player.view.camera.global_position
	player.view.yaw = atan2(-offset.x, -offset.z)
	player.view.pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())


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
	_aim(first.global_position + Vector3.UP * 1.35)
	await _ticks(2)
	await _hold("fire", 3)
	await _ticks(3)
	var body_damage := full - first.health.current
	_check(body_damage > 30.0 and body_damage < 40.0, "body shot takes %.0f of %.0f health" % [body_damage, full])
	_check(player.weapons.magazines[player.weapons.current] == 5, "a shot uses one round")
	_check(first.state_name == &"stunned" or first.is_hunting(), "a hit makes the enemy flinch")
	_put(first, Vector3(14.6, 0.02, 9.5), 180.0)
	await _ticks(50)
	_aim(first.global_position + Vector3.UP * 1.79)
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
	_aim(first.global_position + Vector3.UP * 1.3)
	await _ticks(2)
	await _hold("cast", 3)
	await _ticks(4)
	_check(first.stun_electric and first.health.current < full, "electricity hurts and stuns")
	_check(second.stun_electric, "electricity jumps to a second enemy")
	_check(player.abilities.energy < 76.0, "casting costs residuum")
	var shocked := first.health.current
	_aim(first.global_position + Vector3.UP * 1.35)
	await _ticks(20)
	await _hold("fire", 3)
	await _ticks(3)
	_check(shocked - first.health.current > body_damage * 1.3, "shocked enemies take more damage")
	_put(first, Vector3(10.6, -0.12, 12.0), 180.0)
	_put(second, Vector3(16.4, 0.02, 10.0), 180.0)
	await _place(Vector3(14.6, 0.05, 18.0), 0.0)
	await _ticks(50)
	_aim(Vector3(14.6, -0.03, 14.6))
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
			Input.action_release("move_back")
			return true
		Input.action_release("fire")
		if target:
			reaction += 1
			_aim(target.global_position + Vector3.UP * 1.3)
			if reaction > 30 and i % 32 == 0:
				Input.action_press("fire")
			if target.global_position.distance_to(player.global_position) < 3.0:
				Input.action_press("move_back")
			else:
				Input.action_release("move_back")
		else:
			reaction = 0
			Input.action_release("move_back")
		await get_tree().physics_frame
	Input.action_release("fire")
	Input.action_release("move_back")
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
	_aim(Vector3(15.9, 1.35, 13.5))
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
	_aim(dummy.global_position + Vector3.UP * 1.25)
	seed(7)  # The spread is random, the check should not be.
	await _tap("fire")
	var near := dummy.health.maximum - dummy.health.current
	_check(near > 60.0, "shotgun at 4 m takes %.0f" % near)
	_put(dummy, Vector3(-3.5, 0.02, -3.0), 180.0)
	await _place(Vector3(-3.5, 0.05, 6.8), 0.0)
	await _ticks(40)
	_aim(dummy.global_position + Vector3.UP * 1.25)
	seed(7)
	await _tap("fire")
	var far := dummy.health.maximum - dummy.health.current
	_check(far < near * 0.8, "shotgun at 10 m takes only %.0f" % far)
	await _tap("reload")
	await _ticks(150)
	_check(player.weapons.magazines[shotgun] == 2, "shotgun reloads both barrels")
	_put(dummy, Vector3(-3.5, 0.02, 2.0), 180.0)
	await _tap("weapon_3")
	await _ticks(50)
	_aim(dummy.global_position + Vector3.UP * 1.3)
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
	_aim(dummy.global_position + Vector3.UP * 1.3)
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
	_aim(crate.global_position)
	await _ticks(3)
	await _tap("cast")
	await _ticks(60)
	player.view.pitch = 0.0
	await _ticks(60)
	var hold := player.view.camera.global_position + player.view.forward() * 2.4
	_check(crate.global_position.distance_to(hold) < 0.6, "telekinesis pulls a crate in front of the player")
	_put(dummy, Vector3(-3.5, 0.02, -1.0), 180.0)
	await _ticks(4)
	_aim(dummy.global_position + Vector3.UP * 1.3)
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
	_aim(fuel.global_position)
	await _ticks(3)
	await _tap("fire")
	await _ticks(40)
	_check(not is_instance_valid(fuel) and dummy.health.current < dummy.health.maximum - 60.0 and player.health.current == unhurt,
			"a shot fuel canister explodes and takes %.0f" % (dummy.health.maximum - dummy.health.current))

	print("-- ranged enemy")
	Damage.new(999.0, Damage.Type.PHYSICAL, player).apply_to(dummy)
	level.alarm.energized = true
	var weigher := _wake("WeigherA", _ring(120.0, 9.2), 0.0, false)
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
	var press := InputEventAction.new()
	press.action = "inventory"
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(get_tree().paused, "tab opens the satchel")
	Input.parse_input_event(press.duplicate())
	await get_tree().process_frame
	await get_tree().process_frame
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
	_aim(Vector3(-11.5, 1.2, -20))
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
	_aim(fuse.global_position)
	await _ticks(4)
	await _tap("cast")
	await _ticks(80)
	_check(fuse.global_position.distance_to(player.global_position) < 3.4, "telekinesis brings the fuse across the shaft")
	for step in range(235, 65, -10):
		await _walk_to(_ring(step, 8.95), 5.0, 0.45)
		if is_instance_valid(fuse) and player.abilities.current.get("held") != fuse:
			print("      lost the fuse at %d: %v" % [step, fuse.global_position])
			break
	_aim(_ring(74.0, 10.3) + Vector3.UP * 1.25)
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
	ascent = main.get("level") as Ascent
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
	player.view.yaw = yaw + 0.8
	await _ticks(10)
	_check(absf(player.view.yaw - yaw - 0.8) < 0.1, "can look around during the launch")
	_check(await _until(func() -> bool: return ascent.altitude > 60.0, 60.0), "the rocket leaves the silo")
	_check(await _until(func() -> bool: return ascent.phase == Ascent.Phase.HEAVY, 60.0), "grows too heavy inside the storm")
	await _ticks(600)
	_check(ascent.phase == Ascent.Phase.HEAVY, "waits for the player to let go")
	await _use((ascent.ballast.interactable.get_parent() as Node3D).global_position)
	_check(ascent.phase == Ascent.Phase.BREAKTHROUGH, "releases the ballast")
	_check(await _until(func() -> bool: return ascent.phase == Ascent.Phase.GLIDE, 20.0) and ascent.city.visible, "breaks through the clouds")
	_check(await _until(func() -> bool: return ascent.phase == Ascent.Phase.DOCKED and not player.is_seated(), 70.0), "docks at Vesperine")
	await _ticks(60)
	_check(player.is_on_floor(), "stands up from the seat")
	await _walk_to(Vector3(1.3, 0, -0.6), 5.0)
	await _walk_to(Vector3(1.55, 0, 0), 5.0)
	await _use((ascent.hatch_use.get_parent() as Node3D).global_position + Vector3(0, 0.0, 0))
	_check(ascent.phase == Ascent.Phase.CITY, "opens the hatch")
	await _ticks(230)
	_check(await _walk_to(Vector3(12.0, 0, 0), 15.0), "walks down the gangway into the city")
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
	ascent = main.get("level") as Ascent
	_check(ascent != null and ascent.phase == Ascent.Phase.CITY and ascent.city.visible and not ascent.silo.visible, "continuing returns to the city")
	_check(player.global_position.distance_to(before) < 1.0 and player.is_on_floor() and player.stowed, "stands where the game was saved")
	if ascent == null:
		return
	_check(player.weapons.owned.size() == weapons, "still owns the weapons")
	var title := [false]
	Events.title_requested.connect(func(_a: String, _b: String) -> void: title[0] = true)
	var way := await _walk_to(Vector3(24, 0, 5)) and await _walk_to(Vector3(46, 0, 5), 20.0) and await _walk_to(Vector3(57, 0, 0), 15.0) and await _walk_to(Vector3(60.5, 0, 0), 8.0, 0.8)
	_check(way, "crosses the square to the gate")
	_check(await _until(func() -> bool: return title[0], 8.0), "the scale closes the milestone")
	# Nobody falls off: run against the balustrade all round.
	var safe := true
	for deg: float in [120.0, 150.0, 180.0, 210.0, 240.0]:
		var edge := Vector3(36 + sin(deg_to_rad(deg)) * 24.0, 0.05, cos(deg_to_rad(deg)) * 24.0)
		await _place(edge)
		player.view.yaw = deg_to_rad(deg + 180.0)
		Input.action_press("jump")
		await _hold("move_forward", 90)
		Input.action_release("jump")
		safe = safe and player.global_position.y > -0.5
	_check(safe, "the balustrade keeps the player on the square")
	_busy = false
