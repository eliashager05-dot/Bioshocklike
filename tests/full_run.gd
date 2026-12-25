extends "res://tests/run_tests.gd"
## The whole game as somebody at the desk plays it: start menu, options, station, flight, city, night, Crown, both endings.
## Only keys and mouse, no teleports, no gifts, real fights. Loading and continuing go through the menus.
## Run: godot --path . --fixed-fps 60 --disable-vsync res://tests/full_run.tscn [-- from=<chapter>]   (also with --headless)
## Chapters: menu, station, silo, journey, square, city, archive, night, crown, trial, verdict. Reaching one leaves a save to start from; it then runs to the end.

const FOLDER := "user://full_run"

var deaths := 0
var reloads := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	SaveGame.path = "user://full_run_save.json"
	for ending: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + ending))
	_sandbox("full_run")
	var from := "menu"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("from="):
			from = argument.trim_prefix("from=")
	if not from in ["menu", "station"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("%s/%s.json" % [FOLDER, from]), ProjectSettings.globalize_path(SaveGame.path))
	Events.player_died.connect(func() -> void:
		deaths += 1
		print("      (died at %v)" % player.global_position))
	await get_tree().process_frame
	get_tree().current_scene = null  # The game becomes the scene; this node only sits beside it.
	get_tree().change_scene_to_file("res://world/main.tscn")
	await _meet()
	var chapters := {"menu": ["menu", "station", "silo", "journey"], "station": ["station", "silo", "journey"], "silo": ["silo", "journey"]}.get(from, [from]) as Array
	if from == "station":
		await _click_button("Neues Spiel")
	elif from != "menu":
		_check(await _click_button("Fortsetzen"), "continues from the start menu")
		await _meet()
	for i in chapters.size():
		var began := Engine.get_physics_frames()
		print("\n==== %s" % chapters[i])
		await call("_chapter_" + (chapters[i] as String))
		_release_all()
		print("---- %s: %.1f min, health %.0f, %s, deaths so far %d" % [chapters[i], (Engine.get_physics_frames() - began) / 3600.0,
				player.health.current if is_instance_valid(player) else 0.0, _purse(), deaths])
		if failures > 12:
			break
	print("\n%d checks, %d failed, %d deaths, %d reloads" % [checks, failures, deaths, reloads])
	get_tree().quit(failures)


func _purse() -> String:
	if not is_instance_valid(player):
		return ""
	return ", ".join(player.weapons.owned.map(func(w: WeaponData) -> String:
		return "%s %d+%d" % [w.title, player.weapons.magazines[w], player.weapons.reserve.get(w.ammo_type, 0)])) + ", %d shards" % player.progress.fragments


## Waits for the next copy of the game after a load, a start or an ending.
func _meet() -> void:
	var old := main.get_instance_id() if is_instance_valid(main) else 0
	for i in 1200:
		await get_tree().physics_frame
		var scene := get_tree().current_scene
		if scene and scene.get_instance_id() != old and scene.get("player") != null:
			main = scene
			break
	player = main.get("player")
	level = main.get("level") as WeatherStation
	await _ticks(20)


func _keep(chapter: String) -> void:
	await _until(func() -> bool: return not SaveGame.get("_wanted"), 20.0)
	if SaveGame.exists():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveGame.path), ProjectSettings.globalize_path("%s/%s.json" % [FOLDER, chapter]))


# --- what the tests did by hand -----------------------------------------------------------------

func _restart(load_save := false) -> void:
	assert(load_save)
	reloads += 1
	await _until(func() -> bool: return not SaveGame.get("_wanted"), 20.0)
	await _tap("pause")
	_check(await _click_button("Letzten Speicherstand laden"), "loads through the pause menu")
	await _meet()
	_check(not get_tree().paused and _free(), "the game runs on after loading")
	print("      paused ", get_tree().paused, ", mouse ", Input.mouse_mode, ", window in front ", get_window().has_focus())


func _free() -> bool:
	return DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _place(position: Vector3, yaw_degrees := 0.0) -> void:
	await _go(position)
	await _look(yaw_degrees)


func _toughen(_health: float) -> void:
	pass


func _enrich() -> void:
	pass


func _parapets() -> void:
	pass


func _balustrade() -> void:
	pass


func _faces(_city: City) -> void:
	pass


func _clear_out(names: Array) -> void:
	_check(await _hunt(names, 240.0), "beats %s (health %.0f, %s)" % [", ".join(names), player.health.current, _purse()])


func _fight(names: Array, seconds: float, _quiet := false) -> bool:
	return await _hunt(names, maxf(seconds, 120.0))


func _clear_ring(names: Array, seconds: float) -> bool:
	return await _hunt(names, seconds)


func _walk_to(target: Vector3, seconds := 12.0, radius := 0.25) -> bool:
	return await _go(target, seconds + 40.0, radius, true)


func _cast(id: String) -> void:
	var wanted: Ability = load("res://data/abilities/%s.tres" % id)
	for i in player.abilities.owned.size():
		if player.abilities.current == wanted:
			break
		await _tap("ability_next")
	_check(player.abilities.current == wanted, "Q reaches %s" % id)
	await _until(func() -> bool: return player.abilities.energy >= wanted.current_cost(), 40.0)
	await _ticks(30)
	await _tap("cast")


# The base script stages the fights of the family; here they are fought.
func _corvin(city: City) -> void:
	var night := city.night
	await _go(Vector3(107, 12, -266.5), 60.0, 0.6)
	_check(night.iron.energized and not city.car.enabled, "Corvin steps out and stops the cable car")
	_check(await _hunt(["Corvin"], 900.0), "beats Corvin with what is in the bag (%s, deaths %d)" % [_purse(), deaths])
	await _hunt(["NightCollectorIron"], 240.0)
	_check(await _until(func() -> bool: return _knows("ward") and night.corvin_left.visible, 15.0) and city.car.enabled, "a small man is left, the iron changes hands, the cable car runs again")


## Between the twins: aside when a voice comes, fire when one of them lies open.
func _duel(twins: Twins) -> void:
	var opened := false
	var last_shot := 0
	var last_switch := -60
	var left := false
	for i in 60 * 420:
		if twins.phase == Twins.Phase.DONE:
			break
		if player.is_dead():
			await _wake_up()
			await _go(Vector3(147.0, 0, 0), 60.0, 0.6)
			continue
		_release_walk()
		_release("fire")
		var threat := _threat(16.0)
		var open: Vaelmont = null
		for twin: Vaelmont in [twins.lyra, twins.lucan]:
			if twin.vulnerable:
				open = twin
				opened = true
		if open or threat:
			var goal := open.chest() if open else threat.global_position + Vector3.UP * 1.3
			var wish := _best_weapon(goal.distance_to(player.global_position))
			if wish >= 0 and player.weapons.owned[wish] != player.weapons.current and i - last_switch > 60 and not player.weapons.reloading:
				last_switch = i
				await _hold("weapon_%d" % (wish + 1), 2)
			if _steer(goal) < 3.0 and i - last_shot > 10:
				last_shot = i
				_press("fire")
		else:
			_steer((twins.lyra if twins.call("_singer") == twins.lyra else twins.lucan).chest())
		if twins.phase == Twins.Phase.SONG or twins.phase == Twins.Phase.WARN and twins.get("_time") > 0.95 * Settings.rules().enemy_pause:
			_press("move_left" if left else "move_right")
		elif not open:
			left = i % 200 < 100
			var way := Vector3(147.0, 0, 0) - player.global_position
			way.y = 0.0
			if way.length() > 1.2:
				var local := player.view.camera.global_basis.inverse() * way.normalized()
				_press("move_forward" if local.z < 0.0 else "move_back")
				if absf(local.x) > 0.5:
					_press("move_right" if local.x > 0.0 else "move_left")
		await get_tree().physics_frame
	_release_all()
	_check(opened, "the voice of one opens the other (deaths %d, %s)" % [deaths, _purse()])


func _facets(_night: CityNight) -> void:
	await _hunt(["NightGateLight0", "NightGateLight2"], 200.0)
	await _leap()


func _ysolde(crown: Crown) -> void:
	var lady := crown.ysolde
	_check(await _hunt(["FirstBearer"], 900.0), "beats the first Bearer (%s, deaths %d)" % [_purse(), deaths])
	for round in 12:
		var anchor: Tearable = null
		for piece in lady.anchors:
			if is_instance_valid(piece) and not piece.is_gone():
				anchor = piece
				break
		if anchor == null:
			break
		if player.is_dead():
			await _wake_up()
		if _threat(30.0):
			await _battle(60.0)
		var inward := (Vector3(0, 0, -61) - anchor.global_position) * Vector3(1, 0, 1)
		await _go(anchor.global_position + inward.normalized() * 5.0, 30.0, 0.7)
		for i in player.abilities.owned.size():
			if player.abilities.current is TelekinesisAbility:
				break
			await _tap("ability_next")
		await _until(func() -> bool: return anchor.is_gone() or anchor.loose or player.is_dead(), 14.0)
		if not anchor.is_gone() and not player.is_dead():
			await _aim(anchor.global_position)
			await _tap("cast")
			await _ticks(30)
			await _tap("cast")
	_check(await _until(func() -> bool: return crown.stage == Crown.Stage.GUARD and not lady.visible, 6.0), "Ysolde's crown comes down (health %.0f, deaths %d)" % [player.health.current, deaths])
	_check(await _until(func() -> bool: return _knows("weight"), 6.0), "takes over the weight")


func _storm(crown: Crown) -> void:
	_check(await _until(func() -> bool: return crown.guard.energized, 10.0), "the last guard storms the hall")
	await _go(Vector3(0, 0, -52.0), 30.0, 1.0)
	await _ticks(100)
	await _cast("weight")
	_check(await _hunt(["Guard0", "Guard1", "Guard2", "Guard3", "Guard4", "Guard5"], 500.0), "and is crushed (%s, deaths %d)" % [_purse(), deaths])


# --- walking ------------------------------------------------------------------------------------

func _path(target: Vector3) -> PackedVector3Array:
	var map := player.get_world_3d().navigation_map
	var from := NavigationServer3D.map_get_closest_point(map, player.global_position)
	if from.distance_to(player.global_position) > 1.2:
		return PackedVector3Array()
	var path := NavigationServer3D.map_get_path(map, from, target, true)
	return PackedVector3Array() if path.is_empty() or path[-1].distance_to(Vector3(target.x, path[-1].y, target.z)) > 2.0 else path


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Walks somewhere, fights whoever attacks on the way, comes back after dying. `direct`: straight on first, around things only if stuck.
func _go(target: Vector3, seconds := 90.0, radius := 0.4, direct := false) -> bool:
	var path := PackedVector3Array() if direct and _flat(target, player.global_position) < 25.0 else _path(target)
	var next := 0
	var resting := 0
	var tries := 0
	var here := player.global_position
	var here_since := 0
	for i in int(seconds * 60.0):
		if player.is_dead():
			await _wake_up()
			path = _path(target)
			next = 0
			continue
		if player.hands_free() and player.weapons.current and _threat(9.0):
			_release("move_forward")
			await _battle(60.0)
			path = _path(target)
			next = 0
			continue
		if _flat(target, player.global_position) < radius:
			_release_walk()
			await _ticks(12)
			return true
		while next < path.size() and _flat(path[next], player.global_position) < 0.35:
			next += 1
		var point := path[next] if next < path.size() else target
		var way := point - player.global_position
		if _turn(atan2(-way.x, -way.z), 0.0) < 40.0:
			_press("move_forward")
		else:
			_release("move_forward")
		here_since += 1
		if _flat(here, player.global_position) > 0.5:
			here = player.global_position
			here_since = 0
			resting = 0
		elif here_since > 75:  # Something is in the way: jump, step aside, look for another way.
			here_since = 0
			tries += 1
			if tries > 14:
				break
			if tries % 2 == 0:
				await _tap("jump")
			await _hold("move_left" if tries % 4 < 2 else "move_right", 25)
			path = _path(target)
			next = 0
		await get_tree().physics_frame
	_release_walk()
	await _ticks(12)
	print("      stuck at %v on the way to %v (paused %s, window in front %s)" % [player.global_position, target, get_tree().paused, get_window().has_focus()])
	print("      touching: ", range(player.get_slide_collision_count()).map(func(i: int) -> String: return str(player.get_slide_collision(i).get_collider())))
	return false


func _release_walk() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump", "fire"]:
		_release(action)


func _wake_up() -> void:
	_release_all()
	await _until(func() -> bool: return not player.is_dead() and not player.controls_locked, 8.0)
	await _ticks(10)


# --- fighting -----------------------------------------------------------------------------------

func _sees(enemy: Enemy) -> bool:
	for height: float in [1.3, 1.75]:
		var query := PhysicsRayQueryParameters3D.create(player.view.camera.global_position, enemy.global_position + Vector3.UP * height * enemy.data.body_scale, 1)
		if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


## The nearest enemy that is after the player and can be seen.
func _threat(reach: float) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.dormant or enemy.is_dead() or enemy.is_charmed() or not enemy.is_hunting():
			continue
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance < reach and (best == null or distance < best.global_position.distance_to(player.global_position)) and _sees(enemy):
			best = enemy
	return best


func _rounds(weapon: WeaponData) -> int:
	return player.weapons.magazines[weapon] + player.weapons.reserve.get(weapon.ammo_type, 0)


func _best_weapon(distance: float) -> int:
	var best := -1
	var worth := -1.0
	for i in player.weapons.owned.size():
		var weapon := player.weapons.owned[i]
		if _rounds(weapon) == 0:
			continue
		var value := 2.0 if weapon.projectile == null else 1.5
		if weapon.pellets > 1:
			value = 3.0 if distance < 8.0 else 0.5
		if player.weapons.magazines[weapon] == 0:
			value -= 0.8
		if value > worth:
			worth = value
			best = i
	return best


## Fights whatever hunts the player and is in view, until nothing is for a while. A decent player: aims, backs off, sidesteps, uses the hand.
func _battle(seconds: float) -> void:
	var calm := 0
	var last_shot := 0
	var last_cast := -200
	var last_switch := -60
	for i in int(seconds * 60.0):
		if player.is_dead():
			await _wake_up()
			return
		var target := _threat(30.0)
		if target == null:
			_release_walk()
			calm += 1
			if calm == 30 and not player.weapons.reloading and player.weapons.magazines[player.weapons.current] < player.weapons.current.magazine:
				await _tap("reload")
			if calm > 100:
				return
			await get_tree().physics_frame
			continue
		calm = 0
		if target is Corvin and not (target as Corvin).plates.is_empty() and (target as Corvin).plates[0].loose and _sees(target):
			await _rip(target as Corvin)
			continue
		var distance := target.global_position.distance_to(player.global_position)
		var aim_at := target.global_position + Vector3.UP * (1.33 if target.data.front_armour < 1.0 else 1.45) * target.data.body_scale
		var off := _steer(aim_at)
		# Weapon.
		var wish := _best_weapon(distance)
		var rig := player.weapons
		if wish >= 0 and rig.owned[wish] != rig.current and i - last_switch > 60 and not rig.reloading:
			last_switch = i
			await _hold("weapon_%d" % (wish + 1), 2)
			continue
		_release("fire")
		if off < 3.0 and i - last_shot > 10 and distance < 26.0 and wish >= 0:
			last_shot = i
			_press("fire")
		# Hand.
		_release("cast")
		var ability := player.abilities.current
		if ability and i - last_cast > 80 and off < 3.0 and distance < 11.0 and not target.stun_electric:
			if not (ability is ShockAbility or ability is FireAbility):
				_release("fire")
				await _tap("ability_next")
				continue
			if player.abilities.energy >= ability.current_cost():
				last_cast = i
				_press("cast")
		# Feet.
		_release("move_forward")
		if distance < 5.0:
			_press("move_back")
		else:
			_release("move_back")
		var left := (i / 70) % 2 == 0
		var dodge := target.state_name in [&"charge"] or target.leaping
		if dodge:
			_release("move_back")
		_release("move_right" if left else "move_left")
		_press("move_left" if left else "move_right")
		await get_tree().physics_frame
	_release_walk()
	_release("cast")


## Tears one plate off with the own power and throws it back.
func _rip(corvin: Corvin) -> void:
	_release_walk()
	_release("fire")
	_release("cast")
	for i in player.abilities.owned.size():
		if player.abilities.current is TelekinesisAbility:
			break
		await _tap("ability_next")
	var count := corvin.plates.size()
	for i in 60:
		if player.is_dead() or corvin.is_dead() or corvin.plates.is_empty() or not corvin.plates[0].loose:
			return
		var plate := corvin.plates[0]
		for other in corvin.plates:  # The one that faces the player.
			if other.global_position.distance_to(player.global_position) < plate.global_position.distance_to(player.global_position):
				plate = other
		if _steer(plate.global_position) < 1.5 and i > 4:
			break
		await get_tree().physics_frame
	if player.abilities.energy < player.abilities.current.current_cost():
		return
	await _tap("cast")
	await _ticks(12)
	if corvin.plates.size() < count:
		if not corvin.is_dead():
			await _aim(corvin.global_position + Vector3.UP * 1.4)
		await _tap("cast")


## Finds and beats the named enemies. Loots what they leave and picks up what is needed on the way.
func _hunt(names: Array, seconds: float) -> bool:
	var end := Engine.get_physics_frames() + int(seconds * 60.0)
	var won := false
	while Engine.get_physics_frames() < end:
		var alive: Array = names.map(func(n: String) -> Node: return main.get("level").get_node_or_null(n)).filter(
				func(e: Node) -> bool: return e is Enemy and not (e as Enemy).is_dead())
		if alive.is_empty():
			won = true
			break
		if player.is_dead():
			await _wake_up()
			continue
		if _threat(30.0):
			await _battle(40.0)
			continue
		await _supply(12.0)
		alive = alive.filter(func(e: Node) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead() and not (e as Enemy).dormant)
		if alive.is_empty():
			await _ticks(20)
			continue
		alive.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
		var prey := alive[0] as Enemy
		if _sees(prey) and prey.global_position.distance_to(player.global_position) < 14.0:  # Has not noticed yet.
			await _aim(prey.global_position + Vector3.UP * 1.4)
			await _tap("fire")
			continue
		await _approach(prey)
	_release_all()
	if won:
		await _supply(12.0)
	else:
		for enemy_name: String in names:
			var enemy := main.get("level").get_node_or_null(enemy_name) as Enemy
			if enemy and not enemy.is_dead():
				print("      %s %s at %v, health %.0f; player at %v" % [enemy.name, enemy.state_name, enemy.global_position, enemy.health.current, player.global_position])
	return won


## A few steps towards an enemy, until it comes into view.
func _approach(prey: Enemy) -> void:
	var path := _path(prey.global_position)
	var next := 0
	for i in 150:
		if not is_instance_valid(prey) or prey.is_dead() or player.is_dead() or _threat(30.0):
			break
		while next < path.size() and _flat(path[next], player.global_position) < 0.35:
			next += 1
		var way := (path[next] if next < path.size() else prey.global_position) - player.global_position
		if _turn(atan2(-way.x, -way.z), 0.0) < 40.0:
			_press("move_forward")
		else:
			_release("move_forward")
		await get_tree().physics_frame
	_release("move_forward")


## Picks up what lies around: rounds, loot, shards, and bandages if hurt.
func _supply(reach: float) -> void:
	for round in 12:
		var best: Interactable = null
		var near := reach
		for use: Interactable in main.get("level").find_children("*", "Interactable", true, false):
			if not use.enabled or not use.get_parent() is Node3D or use.has_meta("tried"):
				continue
			var owner_pickup := use.get_parent().get_parent() as Pickup
			var loot := use.prompt == "Durchsuchen"
			if not loot and (owner_pickup == null or owner_pickup.ability or not owner_pickup.is_visible_in_tree()):
				continue
			if owner_pickup and owner_pickup.healing > 0.0 and player.health.current > player.health.maximum * 0.7:
				continue
			var there := (use.get_parent() as Node3D).global_position
			var distance := there.distance_to(player.global_position)
			if distance < near and absf(there.y - player.global_position.y) < 2.4:
				var path := _path(there)
				if not path.is_empty() and _flat(path[-1], there) < 1.4 and path.size() < 14:
					best = use
					near = distance
		if best == null or _threat(30.0) or player.is_dead():
			return
		best.set_meta("tried", true)
		var spot := (best.get_parent() as Node3D).global_position
		await _go(_beside(spot), 20.0, 0.3)
		if is_instance_valid(best):
			await _use_it(best)


## A place to stand from which something can be reached.
func _beside(spot: Vector3) -> Vector3:
	var map := player.get_world_3d().navigation_map
	var close := NavigationServer3D.map_get_closest_point(map, Vector3(spot.x, player.global_position.y, spot.z))
	var way := player.global_position - spot
	way.y = 0.0
	return close if _flat(close, spot) > 0.7 else close + way.normalized() * 0.9


## Looks at something until the prompt appears, then uses it. Reports things that cannot be focused.
func _use_it(use: Interactable, ticks := 3) -> bool:
	var interactor := player.get_node("Interactor") as Interactor
	var body := use.get_parent() as Node3D
	var shape := body.find_children("*", "CollisionShape3D", false, false)
	var middle := (shape[0] as Node3D).global_position if not shape.is_empty() else body.global_position
	for offset: Vector3 in [Vector3.ZERO, Vector3.UP * 0.12, Vector3.DOWN * 0.12, Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
		await _aim(middle + offset)
		await _ticks(2)
		if interactor.focus == use:
			await _hold("interact", ticks)
			await _ticks(4)
			return true
		if not is_instance_valid(use):
			return false
	print("      cannot focus %s '%s' at %v from %v, sees %s" % [body.get_parent().name, use.prompt, middle, player.global_position, interactor.focus])
	return false


# --- chapters -----------------------------------------------------------------------------------

func _chapter_menu() -> void:
	var hud := _hud()
	_check(get_tree().paused and hud.get("_start").visible, "the start menu waits")
	_check(DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the pointer is free")
	_check(hud.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Fortsetzen"), "nothing to continue yet")
	await _tap("pause")
	await _tap("inventory")
	_check(get_tree().paused and hud.get("_start").visible and not hud.get("_menu").visible, "Esc and Tab do not get past the start menu")
	for index: int in [2, 0, 1]:
		_check(await _choose("Schwierigkeit", index) and Settings.difficulty == index, "chooses difficulty %d" % index)
	_check(await _click_button("Einstellungen") and hud.get("_options").visible, "the settings open over the start menu")
	await _tap("pause")
	_check(not hud.get("_options").visible and hud.get("_start").visible, "Esc leads back to the start menu")
	_check(await _click_button("Neues Spiel"), "starts a new game")
	await _ticks(20)
	_check(not get_tree().paused and _free() and not hud.get("_start").visible, "the game begins and takes the mouse")
	await _ticks(200)
	_check((hud.get("_fade") as ColorRect).color.a < 0.05, "the picture fades in")
	# Options.
	await _tap("pause")
	_check(get_tree().paused and hud.get("_menu").visible, "Esc opens the menu")
	_check(await _click_button("Einstellungen") and hud.get("_options").visible, "and from there the settings")
	var screen := hud.get_viewport().get_visible_rect()
	for control: Control in (hud.get("_menu") as MenuBoard).column.find_children("*", "Control", true, false) + (hud.get("_options") as MenuBoard).column.find_children("*", "Control", true, false):
		if control.is_visible_in_tree() and not screen.encloses(control.get_global_rect()):
			_check(false, "%s fits on the screen (%s)" % [control, control.get_global_rect()])
	for entry: Array in [["Mausempfindlichkeit", "mouse_sensitivity"], ["Sichtfeld", "fov"], ["Kopfbewegung", "head_bob"], ["Kameraerschütterung", "camera_shake"],
			["Gesamtlautstärke", "master_volume"], ["Musik", "music_volume"], ["Umgebung", "ambience_volume"], ["Effekte", "effects_volume"], ["Stimmen", "voice_volume"]]:
		var slider := _setting(entry[0]) as HSlider
		var before: float = Settings.get(entry[1])
		var worked := await _click(slider, Vector2(0.25, 0.5))
		var low: float = Settings.get(entry[1])
		worked = await _click(slider, Vector2(0.75, 0.5)) and worked
		var high: float = Settings.get(entry[1])
		_check(worked and low < high and is_equal_approx(slider.value, high), "%s goes from %.2f to %.2f" % [entry[0], low, high])
		Settings.set(entry[1], before)
		slider.value = before
	Settings.apply()
	for index: int in [0, 1, 2]:
		_check(await _choose("Grafik", index) and Settings.quality == index, "chooses picture quality %d" % index)
		await _ticks(10)
		if DisplayServer.get_name() != "headless":
			_check(is_equal_approx(get_viewport().scaling_3d_scale, Quality.SCALE[index]), "and the picture follows")
	_check(await _click(_setting("Y-Achse umkehren")) and Settings.invert_y, "turns the vertical axis round")
	if DisplayServer.get_name() != "headless":
		_check(await _click(_setting("Vollbild")) and Settings.fullscreen, "full screen on")
		await _ticks(40)
		_check(get_window().mode == Window.MODE_FULLSCREEN, "fills the screen")
		_check(await _click(_setting("Vollbild")) and not Settings.fullscreen, "full screen off")
		await _ticks(40)
		_check(get_window().mode == Window.MODE_WINDOWED, "back in the window")
	_check(await _click_button("Zurück") and not hud.get("_options").visible and hud.get("_menu").visible, "back to the menu")
	var no_save := _find_button("Noch kein Speicherstand")
	_check(no_save and no_save.disabled, "says that there is nothing to load yet")
	_check(await _click_button("Weiter"), "closes the menu with the mouse")
	await _ticks(10)
	_check(not get_tree().paused and _free(), "and goes on")
	var file := ConfigFile.new()
	_check(file.load(Settings.path) == OK and file.get_value("settings", "invert_y") == true, "options are on the disk")
	var pitch := player.view.pitch
	_move_mouse(Vector2(0, 40))
	await _ticks(3)
	_check(player.view.pitch > pitch + 0.01, "down is up now")
	await _tap("pause")
	await _click_button("Einstellungen")
	await _click(_setting("Y-Achse umkehren"))
	await _tap("pause")
	_check(get_tree().paused and hud.get("_menu").visible, "Esc goes back one page")
	await _tap("pause")
	_check(not Settings.invert_y and not get_tree().paused, "and back, closed with Esc")
	pitch = player.view.pitch
	_move_mouse(Vector2(0, 40))
	await _ticks(3)
	_check(player.view.pitch < pitch - 0.01, "down is down again")
	await _look(0.0)
	var lamp := player.view.lamp.visible
	await _tap("lamp")
	_check(player.view.lamp.visible != lamp, "F switches the lamp")
	await _tap("inventory")
	_check(get_tree().paused and hud.get("_satchel").visible, "Tab opens the empty satchel")
	await _tap("pause")
	_check(not get_tree().paused and not hud.get("_satchel").visible and not hud.get("_menu").visible, "Esc closes it")
	await _tap("debug_overlay")
	_check((hud.get("_debug") as Label).visible, "F3 shows the numbers")
	await _tap("debug_overlay")


func _chapter_station() -> void:
	await _station()
	await _keep("silo")


func _chapter_silo() -> void:
	if _flat(player.global_position, Vector3(0, 0, -20)) < 8.0:  # Still on the bridge.
		await _go(_ring(90.0, 8.95), 20.0, 0.4, true)
	await _satchel_round()
	await _study()
	for use_name: String in ["Upgrade", "Document4"]:
		var use := (main.get("level").get_node(use_name) as Node).find_children("*", "Interactable", true, false)[0] as Interactable
		await _go(_spot_of(use) + Vector3(0.9 if use_name == "Document4" else 0.0, 0, 0.9 if use_name == "Upgrade" else 0.0), 10.0, 0.3, true)
		_check(await _use_it(use), "%s in the hidden room" % use_name)
	await _ticks(20)
	await _tap("interact")
	await _ticks(20)
	_check(player.health.maximum > 100.0 and not player.controls_locked, "stronger, and the paper is put away")
	await _leave_study()
	_check(await _go(_ring(90.0, 8.95)), "walks back to the rocket")
	await _board()
	await _keep("journey")


func _leave_study() -> void:
	for spot: Vector3 in [Vector3(-13.0, 0, 0.6), Vector3(-12.6, 0, 3.4), Vector3(-12.0, 0, 6.2), Vector3(-9.8, 0, 6.0), Vector3(-7.0, 0, 6.0)]:
		await _go(spot, 15.0, 0.3, true)


## From the bridge through the hatch into the cabin.
func _board() -> void:
	_check(await _go(Vector3(3.9, 0, -20), 20.0, 0.3, true), "over the bridge")
	# Changes their mind halfway: load while the next level is on its way.
	await _use(Vector3(2.66, 1.05, -20), 75)
	await _ticks(20)
	await _tap("pause")
	_check(await _click_button("Letzten Speicherstand laden"), "loads while the screen goes dark")
	await _meet()
	await _ticks(240)
	_check(main.get("level") is WeatherStation and not player.controls_locked and (_hud().get("_fade") as ColorRect).color.a < 0.05, "back in the silo, nothing arrives late")
	if _flat(player.global_position, Vector3(0, 0, -20)) > 8.0:
		if player.global_position.x < -8.5 and player.global_position.z > -4.0:  # The last save was in the hidden room.
			await _leave_study()
		await _go(_ring(90.0, 8.95))
	await _go(Vector3(3.9, 0, -20), 60.0, 0.3, true)
	await _use(Vector3(2.66, 1.05, -20), 75)
	var deadline := Time.get_ticks_msec() + 40000  # Loading takes real time.
	while not main.get("level") is Ascent and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	_check(main.get("level") is Ascent, "the hatch leads into the rocket")
	level = null
	await _ticks(120)


## Weapons and abilities by satchel, number keys and wheel.
func _satchel_round() -> void:
	var rig := player.weapons
	var hand := player.abilities
	_check(rig.owned.size() == 3 and hand.owned.size() == 3, "carries three weapons and three abilities (%d, %d)" % [rig.owned.size(), hand.owned.size()])
	for weapon in rig.owned.duplicate():
		await _tap("inventory")
		var button := _find_button("> " + weapon.title) if rig.current == weapon else _find_button(weapon.title)
		_check(await _click(button) and rig.current == weapon and not get_tree().paused and _free(), "takes the %s from the satchel" % weapon.title)
	for ability in hand.owned.duplicate():
		await _tap("inventory")
		var button := _find_button("> " + ability.title) if hand.current == ability else _find_button(ability.title)
		_check(await _click(button) and hand.current == ability and not get_tree().paused, "chooses %s in the satchel" % ability.title)
	for i in rig.owned.size():
		await _tap("weapon_%d" % (i + 1))
		_check(rig.current == rig.owned[i], "key %d" % (i + 1))
	for action: String in ["weapon_next", "weapon_previous"]:
		var order: Array = []
		for i in rig.owned.size():
			await _tap(action)
			order.append(rig.owned.find(rig.current))
		_check(order == ([0, 1, 2] if action == "weapon_next" else [1, 0, 2]), "%s goes round: %s" % [action, order])
	var before := rig.magazines.duplicate()
	await _ticks(30)
	await _tap("inventory")
	await _click(_find_button("> " + rig.current.title))
	await _ticks(60)
	_check(rig.magazines == before, "clicking in the satchel does not fire")


func _chapter_journey() -> void:
	var weapons := player.weapons.owned.size()
	await _flight(weapons)


func _chapter_square() -> void:
	await _square(player.weapons.owned.size(), player.global_position)


# The base script runs on from one part to the next; here every part ends where the next chapter begins.
func _square(weapons: int, before: Vector3) -> void:
	await _keep("square")
	await super(weapons, before)


func _city(weapons: int) -> void:
	await _load_city()
	await _keep("city")
	await super(weapons)


func _archive() -> void:
	await _keep("archive")
	await super()


func _night_walk() -> void:
	await _keep("night")
	await super()


func _crown_walk() -> void:
	await _keep("crown")
	await super()


func _crown_trial() -> void:
	await _keep("trial")
	var crown := main.get("level") as Crown
	_check(crown != null and crown.supply.energized and (crown.get_node("Gate") as CircuitGate).is_open and (crown.get_node("Bells") as BellPuzzle).solved, "saving keeps the open locks")
	_check(await _go(Vector3(0, 0, -47.0), 60.0, 0.6), "walks into the round hall")
	_check(crown.stage == Crown.Stage.TRIAL and not crown.boss.dormant and crown.ysolde.awake, "Ysolde and the first Bearer are awake")
	await _ysolde(crown)
	await _storm(crown)
	_check(await _until(func() -> bool: return crown.stage == Crown.Stage.VERDICT and crown.cassian.visible, 8.0), "Cassian steps out")
	await _ticks(60)
	await _supply(12.0)
	await _go(Vector3(2.0, 0.05, -53.9), 60.0)
	_check(await _use_it(crown.cassian.interactable), "speaks with Cassian")
	await _keep("verdict")
	await _verdict()


func _chapter_verdict() -> void:
	await _verdict()


## Hesitates once, sees one ending, continues from the start menu, and sees the other.
func _verdict() -> void:
	for ending: String in ["Öffnen", "Ihren Platz"]:
		var crown := main.get("level") as Crown
		_check(crown != null and crown.stage == Crown.Stage.VERDICT and crown.valve.enabled, "stands before the decision")
		for answer: String in ["Noch nicht", ending]:
			await _go(Vector3(0, 0.05, -55.4), 60.0, 0.3)
			_check(await _use_it(crown.valve, 75) and get_tree().paused, "the main valve asks")
			await _tap("pause")
			_check(get_tree().paused and _hud().get("_choice").visible, "Esc does not slip past the question")
			_check(await _click_button(answer), "answers '%s'" % answer)
			await _ticks(5)
			_check(not get_tree().paused and crown.stage == (Crown.Stage.OVER if answer == ending else Crown.Stage.VERDICT), "and it counts")
		await _ticks(600)
		await _tap("pause")  # A pause in the middle of the last words must not lose any of them.
		await _ticks(300)
		await _tap("pause")
		var old := main.get_instance_id()
		_check(await _until(func() -> bool: return not is_instance_id_valid(old), 90.0), "the ending '%s' is told to the last line" % ending)
		await _meet()
		_check(get_tree().paused and _hud().get("_start").visible, "back at the start menu")
		_check(DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the pointer is free again")
		if ending == "Öffnen":
			_check(await _click_button("Fortsetzen"), "continues to the other ending")
			await _meet()
	_check(await _click_button("Neues Spiel"), "starts all over again")
	await _ticks(60)
	_check(main.get("level") is WeatherStation and player.weapons.owned.is_empty() and player.is_on_floor(), "at the beginning, with empty hands")


func _chapter_city() -> void:
	await _city(player.weapons.owned.size())


func _chapter_archive() -> void:
	await _archive()


func _chapter_night() -> void:
	await _night_walk()


func _chapter_crown() -> void:
	await _crown_walk()


func _chapter_trial() -> void:
	await _crown_trial()


func _to_crown() -> bool:
	await _go(Vector3(156, 0, 0), 60.0, 0.6)
	await _look(-90.0)
	_press("move_forward")
	var deadline := Time.get_ticks_msec() + 40000
	while not main.get("level") is Crown and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	_release("move_forward")
	await _ticks(120)
	return main.get("level") is Crown and player.global_position.y > -1.0
