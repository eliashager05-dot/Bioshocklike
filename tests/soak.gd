extends "res://tests/run_tests.gd"
## Endurance: travels through all levels again and again with fights in between and watches memory, objects and orphans.
## Run: godot --headless --fixed-fps 60 --path . res://tests/soak.tscn [-- rounds=6]

const LEVELS := ["weather_station", "ascent", "city", "crown"]


func _ready() -> void:
	get_tree().set_meta("automation", true)
	_busy = true
	var rounds := 6
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("rounds="):
			rounds = int(argument.trim_prefix("rounds="))
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	get_tree().current_scene = self
	await _ticks(30)
	player = main.get("player")
	for turn in rounds:
		for title: String in LEVELS:
			Events.travel_requested.emit("res://world/%s.scn" % title)
			await _ticks(20)
			await _until(func() -> bool: return is_instance_valid(main.get("level")) and (main.get("level") as Node).scene_file_path.ends_with(title + ".scn") and not player.controls_locked, 30.0)
			if title != "ascent":
				await _brawl()
		await _ticks(240)
		print("ROUND %d  objects %d  nodes %d  orphans %d  resources %d  memory %.1f MB" % [turn, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), OS.get_static_memory_usage() / 1048576.0])
	get_tree().quit()


func _brawl() -> void:
	player.stowed = false
	player.health.maximum = 1e5
	player.health.current = 1e5
	for path: String in ["shotgun", "flare_gun"]:
		player.weapons.give(load("res://data/weapons/%s.tres" % path), 40)
	for path: String in ["fire", "shock", "ward", "will"]:
		player.abilities.learn(load("res://data/abilities/%s.tres" % path))
	var enemies: Array[Enemy] = []
	for i in 4:
		var enemy := await _spawn(["collector", "weigher", "light", "bearer"][i], player.global_position - player.global_basis.z * 5.0 + Vector3(i - 1.5, 0.1, 0), 180.0, false)
		enemy.senses.alert(player.global_position)
		enemies.append(enemy)
	for i in 16:
		player.abilities.energy = 100.0
		player.abilities.select(player.abilities.owned[i % player.abilities.owned.size()])
		await _tap("cast")
		await _hold("fire", 4)
		await _ticks(20)
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead():
			Damage.new(99999.0, Damage.Type.FIRE, player).apply_to(enemy)
	await _ticks(30)
